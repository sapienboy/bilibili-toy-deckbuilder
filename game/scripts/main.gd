extends "res://scripts/canvas.gd"
## State transitions, autosaves and audio live here. Views only paint and register actions.
const VERSION = 2
const SaveSlots=preload("res://scripts/save_slots.gd")
const SLOT="user://voyage.json"
var slots=SaveSlots.new()
var _preserve_backup={}
const SETTINGS = "user://logbook.json"
const Registry=preload("res://scripts/registry.gd")
const Reliquary=preload("res://scripts/reliquary.gd")
var score=preload("res://scripts/score.gd").new()
var office
var album_room=preload("res://scripts/listening_room.gd").new()
var needle=preload("res://scripts/needle.gd").new()
var hd
var _touch_mode=false
var office_tab=0
var read_hints=false
var office_hero=0
var office_sea=0
var reel_id=0
var reel_frame=0
var frame_time=0.0
var picks=[-1,-1,-1]
var puzzle_sent=false
const LEVELS = ["旅人", "领航", "险途"]
var book = preload("res://scripts/book.gd").new()
var v
var fight
var cards
var board
var intel=preload("res://scripts/intel.gd").new()
var relics=preload("res://scripts/relic_rack.gd").new()
var intercepts=preload("res://scripts/intercept_view.gd").new()
var panels
var library
var notices
var screen = "home"
var modal = ""
var selected = -1
var crew = 0
var difficulty = 1
var overlay_page = 0
var overlay_index = -1
var cat_tab = 0
var cat_hero = 0
var cat_page = 0
var cat_rank = -1
var scout_slot = 0
var prior_action = ""
var cat_item = ""
var _relic_id = -1
var port_tip = {}
var _modal_stack = []
var _pressed = []
var scrub_index=-1
var down_at=Vector2.ZERO
var finger_pos=Vector2.ZERO
var pointer_id=-2
var sliding=false
var lifting=false
var aim_hover=-1
var _before_pick=-1
var _until = 0.0
var _transition = -1.0
var _flash = ""
var _flash_until = 0.0
var _checkpoint = {}
var _record = {}
var _battle_result = {}
var _can_continue = false
var _progress_error = false
var _failed_files={}
var _closing=false
var sailing_seconds:float = 0.0
var _foreground=true
var _init_ok = false
var _screen_update = 0.0
var _activated = false
var muted = false
var loudness = 2
var music_level=2
var fx_level=2
var _bed
var _bed_name=""
var _duck=0.
var _pans=[]
var _buses=[]
var _cue_gain=-5.0
const Soundstage=preload("res://scripts/soundstage.gd")
var _crossfade=1.0
var _bed_gain=-15.
var _music_name = ""
var _music
var _old_music
var _solo
var _voices = []
var _voice_index = 0
var _sounds = {}
var _mix = 1.0

func _ready():
	init_canvas()
	get_window().focus_entered.connect(func(): _foreground=true)
	get_window().focus_exited.connect(func(): _foreground=false;release_pointer())
	resized.connect(release_pointer)
	var native = not OS.has_feature("web")
	if native: DisplayServer.window_set_min_size(Vector2i(480,340))
	if native and get_parent()==get_tree().root and DisplayServer.get_name()!="headless":
		get_tree().auto_accept_quit=false
		get_window().close_requested.connect(_quit_game)
	for i in 2:
		var m=AudioStreamPlayer.new()
		add_child(m)
		if i==0: _music=m
		else: _old_music=m
	for i in 6:
		var a=AudioStreamPlayer.new()
		add_child(a)
		if DisplayServer.get_name()!="headless":
			var bus=AudioServer.bus_count
			var channel="Foley%d_%d"%[get_instance_id(),i]
			AudioServer.add_bus()
			AudioServer.set_bus_name(bus,channel)
			var spatial=AudioEffectPanner.new()
			AudioServer.add_bus_effect(bus,spatial)
			_pans.append(spatial)
			_buses.append(channel)
			a.bus=channel
		_voices.append(a)
	_bed=AudioStreamPlayer.new()
	add_child(_bed)
	_solo=AudioStreamPlayer.new()
	add_child(_solo)
	_record=_read(SETTINGS)
	muted=_record.get("muted",false)
	loudness=clampi(int(_record.get("volume",2)),0,3)
	music_level=clampi(int(_record.get("music_level",2)),0,3)
	fx_level=clampi(int(_record.get("fx_level",2)),0,3)
	_motion=_record.get("motion",true)
	if _record.get("print_type",false)==true:set_typeface(true)
	var saved=slots.read(self,0)
	_checkpoint=saved.snapshot
	_can_continue=not saved.entry.empty
	if saved.entry.get("previous",false):note("自动档已从上次备份恢复")
	elif saved.entry.broken:note("自动档无法读取，请查看其他存档")
	v=load("res://scripts/voyage.gd").new()
	fight=load("res://scripts/fight.gd").new()
	cards=load("res://scripts/cards_view.gd").new()
	board=load("res://scripts/battle_view.gd").new()
	panels=load("res://scripts/pages.gd").new()
	library=load("res://scripts/archive.gd").new()
	notices=preload("res://scripts/license_view.gd").new()
	add_child(notices)
	office=load("res://scripts/office.gd").new()
	if DisplayServer.get_name()!="headless":
		hd=preload("res://scripts/hd_stage.gd").new()
		hd.setup(self)
	_init_ok=true
	if native:
		_activated=true
		update_music()
	queue_redraw()

func _profile_path(path:String)->String:
	return path

func _read(path):
	# The settings have one fallback. Voyage files are validated in full by
	# SaveSlots before deciding whether a backup is newer than usable data.
	var candidates=[path,path+".bak"] if path==SETTINGS else [path]
	for key in candidates:
		var file=_profile_path(key)
		if not FileAccess.file_exists(file):continue
		var json=JSON.new()
		if json.parse(FileAccess.get_file_as_string(file))==OK and json.data is Dictionary:
			if key!=path:_preserve_backup[path]=true
			return json.data
		if path!=SETTINGS:return {"broken":true}
	return {}

func _failed_write(key):
	_failed_files[key]=true
	_progress_error=true
	return false

func _write(key,data):
	var path=_profile_path(key)
	var incoming=path+".new"
	var file=FileAccess.open(incoming,FileAccess.WRITE)
	if not file:return _failed_write(key)
	var encoded=JSON.stringify(data,"",false,true)
	file.store_string(encoded)
	file.flush()
	var complete=file.get_error()==OK
	file.close()
	if not complete or FileAccess.get_file_as_string(incoming)!=encoded:return _failed_write(key)
	var previous=path+(".rejected" if _preserve_backup.has(key) else ".bak")
	var replacing=FileAccess.file_exists(path)
	if replacing and DirAccess.rename_absolute(path,previous)!=OK:return _failed_write(key)
	if DirAccess.rename_absolute(incoming,path)!=OK:
		if replacing:DirAccess.rename_absolute(previous,path)
		return _failed_write(key)
	_preserve_backup.erase(key)
	_failed_files.erase(key)
	_progress_error=not _failed_files.is_empty()
	return true

func _valid_save(data) -> bool:
	if not data is Dictionary or data.get("version")!=VERSION:return false
	if not data.get("voyage") is Dictionary or not data.get("fight",{}) is Dictionary:return false
	if not (data.get("hero") is int or data.get("hero") is float):return false
	return int(data.hero) in range(4) and not data.voyage.is_empty()

func save_run():
	if screen!="run":return
	_checkpoint=SaveSlots.snapshot(self)
	_can_continue=not _checkpoint.is_empty()
	var ok=_write(SLOT,_checkpoint)
	if not _can_continue and ok!=false:_erase_backup()

func _erase_backup():
	var path=_profile_path(SLOT+".bak")
	if FileAccess.file_exists(path):DirAccess.remove_absolute(path)

func clock_text():
	return "%02d:%02d" % [floori(sailing_seconds/60.0),int(sailing_seconds)%60]

func save_settings():
	_record["muted"]=muted
	_record["volume"]=loudness
	_record["music_level"]=music_level
	_record["fx_level"]=fx_level
	_record["motion"]=_motion
	_record["print_type"]=print_type
	_write(SETTINGS,_record)

func card_open(hero:int,index:int)->bool:
	return Registry.card_open(_record,hero,index)

func relic_open(id:int)->bool:
	return Registry.relic_open(_record,id)

func _record_clear(result:Dictionary):
	if result.get("outcome","")!="win" or not book.is_boss(result.enemy):return
	var receipt=Registry.award(_record,crew,v.d.map_id,result.enemy)
	if receipt.is_empty():return
	save_settings()
	_modal("receipt")

func _reel(id:int):
	if id not in range(3):return
	if id==2 and not _record.get("true_ending",false):return
	if id==1 and not _record.get("seen_1",false) and screen!="run":return
	reel_id=id
	reel_frame=0
	frame_time=t
	_modal("reel")
	_record["seen_"+str(id)]=true
	save_settings()
	update_music()

func _next_frame():
	if modal!="reel":return
	reel_frame+=1
	frame_time=t
	if reel_frame>=office.frame_count(reel_id):
		close_overlay()
		update_music()
	else:sound("card",-7,.82)

func _puzzle():
	if not _record.get("true_ready",false):return
	picks=[-1,-1,-1]
	puzzle_sent=false
	_modal("puzzle")

func _stream(key:String):
	if not _sounds.has(key):
		var filename="res://assets/audio/"+key+".ogg"
		if not ResourceLoader.exists(filename): return null
		var s=load(filename)
		s.loop = key in ["route","harbor","eclipse","letter","moor","storm","subsea"] or key.begins_with("boss") or key.begins_with("field")
		_sounds[key]=s
	return _sounds[key]

func _stop_audio():
	for player in _voices+[_solo,_music,_old_music,_bed]:
		if is_instance_valid(player):
			player.stop()
			player.stream=null
	_music_name=""
	_bed_name=""

func _quit_game():
	if _closing or OS.has_feature("web"):return
	_closing=true
	release_pointer()
	if screen=="run":
		if not _battle_result.is_empty():_settle_battle()
		elif v.d.stage!="ending":save_run()
		if _failed_files.has(SLOT):
			_closing=false
			note("航程保存失败，请检查存储空间或另存一份")
			return
	set_process(false)
	set_process_input(false)
	_activated=false
	_stop_audio()
	_sounds.clear()
	# Give the mixer one final buffer before the scene and its buses go away.
	await get_tree().create_timer(.20,true,false,true).timeout
	get_tree().quit()

func _exit_tree():
	needle.reset()
	_stop_audio()
	for i in _buses:
		var index=AudioServer.get_bus_index(i)
		if index>0:AudioServer.remove_bus(index)
	_buses.clear()

func _volume_db() -> float:
	if muted or loudness==0: return -80.0
	return [-80.0,-14.0,-7.0,-1.5][loudness]

func _fx_db()->float:
	return _volume_db()+[-80.,-7.,.0,3.0][fx_level]

func sound(key:String,db:float=0,rate:float=1,pan:float=0.):
	if muted or loudness==0 or fx_level==0 or not _activated: return
	var stream=_stream(key)
	if stream==null: return
	var player=_voices[_voice_index]
	if _voice_index<_pans.size():_pans[_voice_index].pan=clampf(pan,-.87,.87)
	_voice_index=(_voice_index+1)%_voices.size()
	player.stream=stream
	player.pitch_scale=rate
	player.volume_db=_fx_db()+db
	if key in ["evolve","heavy","leviathan","guardbreak","victory","tide","cannon"]:
		_duck=maxf(_duck,4.1 if key in ["evolve","victory"] else 2.5)
	if key.begins_with("headhit"):_duck=maxf(_duck,3.5)
	player.play()

func update_music():
	if not _activated: return
	if muted or loudness==0:
		_stop_audio()
		return
	var cue=Soundstage.pick(self)
	var track=cue.track
	var bed=cue.bed
	_cue_gain=cue.gain
	_bed_gain=cue.bed_gain
	if _bed_name!=bed:
		_bed.stop()
		_bed_name=bed
		_bed.stream=_stream(bed)
		_bed.volume_db=-65.
		if _bed.stream:_bed.play()
	if music_level==0:
		_music.stop()
		_old_music.stop()
		_music_name=""
		return
	if not _stream(track): track="route"
	if _music_name==track: return
	_music_name=track
	_crossfade=maxf(.05,cue.ramp)
	var prior=_old_music
	_old_music=_music
	_music=prior
	_music.stop()
	_music.stream=_stream(track)
	_mix=0
	_music.volume_db=-80
	if _music.stream: _music.play()

func _process(delta):
	if not _init_ok:return
	t+=delta
	if screen=="run" and v.d.stage!="ending" and _foreground and modal not in ["pause","options","save","load","restore_slot","overwrite","abandon","licenses"] and not _modal_stack.any(func(f):return f[0]=="pause"):
		sailing_seconds+=minf(delta,.5)
	_mix=minf(1.0,_mix+delta/_crossfade)
	_duck=move_toward(_duck,0.,delta*7.5)
	var master=_volume_db()+[-80.,-8.,.0,3.0][music_level]+_cue_gain-_duck-(4.0 if modal in ["pause","options","help"] else 0.)
	_music.volume_db=master+linear_to_db(maxf(.0001,sin(_mix*PI*.5)))
	_bed.volume_db=lerpf(_bed.volume_db,_fx_db()+_bed_gain-_duck,clampf(delta*4.1,0.,1.))
	if _old_music.playing:
		_old_music.volume_db=master+linear_to_db(maxf(.0001,cos(_mix*PI*.5)))
		if _mix>=1: _old_music.stop()
	_screen_update+=delta
	if _screen_update>=1.0/48.0:
		_screen_update=0
		queue_redraw()
	if not _battle_result.is_empty() and t>=_until:_settle_battle()

func _settle_battle():
	var result=_battle_result
	_battle_result={}
	if not v.finish_battle(result):
		note("战报无法核对，请读档重试")
		return
	_record_clear(result)
	enter_stage()
	if result.outcome=="win":score.transition(self,"win",crew)

func _draw():
	if not _init_ok: return
	if notices!=null and modal!="licenses" and notices.visible:notices.hide()
	begin_canvas()
	if hd!=null and (screen!="run" or v.d.stage!="battle"):hd.stop()
	_help_layer=not modal.is_empty()
	match screen:
		"home": panels.home(self)
		"crew": panels.crew_page(self)
		"archive":
			if modal!="listening":library.paint(self)
		"run":
			if v.d.stage=="battle":
				board.paint(self,fight,scrub_index if scrub_index>=0 else selected)
				if modal=="":
					if not intercepts.active():
						_reply_target(scrub_index if scrub_index>=0 else selected)
						intel.paint(self,fight.view())
					intercepts.paint(self,fight.view())
				if lifting and scrub_index>=0:draw_held()
			else:
				panels.run_page(self,v.info())
				if v.d.stage!="ending":relics.peek(self)
	_help_layer=false
	if modal!="":
		hits.clear()
		box(Rect2(0,0,w,h),Color("020c19da"),Color.TRANSPARENT,0)
		if modal in SaveSlots.PAGES:slots.paint(self)
		elif modal=="listening":album_room.paint(self)
		elif modal in ["office","receipt","puzzle","reel"]:office.paint(self)
		elif modal in ["ability","scout","introduction"]: panels.sheet(self,modal)
		else: library.overlay(self,modal)
	if _transition>t and _motion:
		draw_rect(Rect2(0,0,w,h),Color(INK,clampf((_transition-t)*3.0,0,0.55)))
	if _flash_until>t and not _flash.is_empty():
		var area=Rect2(w*.18,h*.085,w*.64,62)
		var on_desk=modal in ["save","load"]
		if on_desk:area=Rect2(70,1436,760,83) if portrait else Rect2(290,793,1020,57)
		elif _on_board():area=Rect2(119,775,662,65) if portrait else Rect2(534,450,532,54)
		elif screen=="run" and modal=="":area=Rect2(121,1295,658,65) if portrait else Rect2(484,573,632,55)
		box(area,Color("081e32f2"),GOLD,16)
		txt(area.grow(-10),_flash,32 if on_desk and portrait else 24,IVORY)
	if _progress_error:
		txt(Rect2(0,h-32,w,30),"存档未写入。请检查存储空间，先别退出。",19,RED)
	if not _touch_mode:
		var style=crew if screen in ["run","crew"] else (cat_hero if screen=="archive" and cat_tab==0 else -1)
		needle.set_hero(style,lifting or aim_hover>=0)

func note(message:String):
	_flash=message
	_flash_until=t+2.4

func release_pointer():
	intercepts.dragging=false
	_pressed=[]
	pointer_id=-2
	scrub_index=-1
	sliding=false
	lifting=false
	aim_hover=-1

func at(point:Vector2):
	var surface=super.at(point)
	if not _init_ok or not _on_board() or lifting or intercepts.active():return surface
	if not surface.is_empty() and surface[1]!="hand":return surface
	var raised=board.raised_at((point-offset)/maxf(.001,zoom),not surface.is_empty())
	return raised if not raised.is_empty() else surface

func _release_height()->float:
	var edge=931. if portrait else 608.
	if scrub_index>=0:
		# Clicking the raised artwork is still selection. A tiny movement
		# near the lip is never an order to play it.
		edge=minf(edge,(down_at.y-offset.y)/maxf(.001,zoom)-34.)
	return edge

func _inside_field(point:Vector2) -> bool:
	if point.x<0 or point.x>w or point.y<(115. if portrait else 72.):return false
	if point.y>=_release_height():return false
	if scrub_index>=0:
		var control=super.at(offset+point*zoom)
		if control and control[1] not in ["aim","intent","reply"]:return false
	return true

func _on_board()->bool:
	return screen=="run" and v.d.stage=="battle" and modal=="" and _battle_result.is_empty()

# A small, deliberate target around the courier's torso. Pulling a card just
# past the hand always plays the front, including under the courier's feet.
func _reply_zones(state:Dictionary)->Array:
	var stage=board._character_positions(self,862. if portrait else 590.,book.is_boss(state.enemy),false,state)
	var figure=stage[0]
	var area=Rect2(figure.position+figure.size*Vector2(.15,.13),figure.size*Vector2(.7,.68))
	var width=320. if portrait else 300.
	if portrait and state.has_squad:width=267.
	var start=390. if portrait and book.is_boss(state.enemy) else (265. if portrait else (187. if book.is_boss(state.enemy) else 200.))
	var tag=Rect2(clampf(area.get_center().x-width*.5,12.,w-width-12.),maxf(start,figure.position.y-35.),width,44.)
	return [area,tag]

func _over_reply(index:int,point:Vector2)->bool:
	if not _on_board() or index<0 or fight.reply_info(index).is_empty():return false
	for area in _reply_zones(fight.view()):
		if area.has_point(point):return true
	return false

func _reply_target(index:int):
	if not _on_board() or index<0:return
	var info=fight.reply_info(index)
	if info.is_empty():return
	var state=fight.view()
	var sites=_reply_zones(state)
	var tag=sites[1]
	var hot=_over_reply(index,finger_pos) if lifting else hover(sites[0]) or hover(tag)
	var color=(GOLD if hot else ACCENTS[state.hero]) if info.enabled else MUTED
	var copy=("松手回函  " if lifting and hot else "回函  ")+info.line if info.enabled else info.reason
	box(tag,Color("071829ef"),color,10,2 if hot else 1)
	txt(tag.grow(-5),copy,22 if portrait else 20,color,1,true)
	if lifting or hot:
		var c=sites[0].get_center()
		var radius=sites[0].size.x*.45
		for j in 4:
			var a=j*PI*.5+.36
			draw_arc(c,radius,a,a+.80,20,Color(color,.90 if hot else .56),3. if hot else 2.,true)
		if hot:dot(c,4.,color)
	hit(sites[0],"reply",index)
	hit(tag,"reply",index)

func _aim_at(location:Vector2)->int:
	if not _on_board():return -1
	var target=at(location)
	return target[2] if target and target[1] in ["aim","intent"] else -1

func _aim(index:int,announce=true)->bool:
	if not _on_board() or not fight.has_method("aim"):return false
	if not fight.aim(index):return false
	if announce:
		if score.has_method("target"):score.target(self,fight.view())
		else:sound("woodbell",-9,1.10+index*.06)
	save_run()
	queue_redraw()
	return true

func _cycle_target(step:int):
	if not _on_board() or t<_until:return
	var state=fight.view()
	var choices=state.get("targets",[])
	if choices.size()<2:return
	intel.clear()
	var start=intercepts.recipient(state) if intercepts.armed else state.target
	for n in range(1,choices.size()):
		var index=posmod(start+step*n,choices.size())
		if choices[index].alive:
			if intercepts.armed:
				intercepts.proposal=index
				aim_hover=-1
				queue_redraw()
			else:
				_aim(index)
			return

func _pointer_down(id:int,location:Vector2):
	if pointer_id!=-2 or not _battle_result.is_empty() or t<_until:return
	if not _activated:
		_activated=true
		update_music()
	var target=at(location)
	if not target or target[1] not in ["power","intent","aim"]:intel.clear()
	if not target:
		if screen=="run" and modal in ["owned","relic_detail"] and not library.folio_bounds(self).has_point((location-offset)/zoom):
			act("back")
		elif intercepts.active():intercepts.cancel()
		return
	pointer_id=id
	down_at=location
	_pressed=target
	_before_pick=selected
	finger_pos=(location-offset)/zoom
	if target[1]=="hand" and modal=="":
		scrub_index=target[2]
	queue_redraw()

func _at_mail(point:Vector2)->bool:
	return scrub_index>=0 and _on_board() and board.mail_zone(self).has_point(point) and fight._can_mail()

func _pointer_move(id:int,location:Vector2):
	if id==pointer_id or (id==-1 and pointer_id==-2):
		aim_hover=_aim_at(location)
		if intercepts.active() and aim_hover>=0:intercepts.proposal=aim_hover
	if id==pointer_id and not _pressed.is_empty() and _pressed[1]=="intercept":
		finger_pos=(location-offset)/zoom
		if (location-down_at).length()>maxf(7.,12.*zoom):
			intercepts.dragging=true
			if aim_hover>=0:intercepts.proposal=aim_hover
			selected=-1
		queue_redraw()
		return
	if id!=pointer_id or scrub_index<0:return
	var movement=location-down_at
	finger_pos=(location-offset)/zoom
	if movement.length()<maxf(6,10*zoom) and not sliding:return
	sliding=true
	# A vertical lift keeps the original slot even when crossing another row.
	var vertical=absf(movement.y)>maxf(13,29*zoom) and absf(movement.y)>absf(movement.x)*.52
	if not lifting and vertical and (movement.y<0 or (portrait and fight._can_mail())):
		lifting=true
	if not lifting and _at_mail(finger_pos):
		# On a direct sideways drag the pointer may have scrubbed past other cards.
		scrub_index=_pressed[2]
		lifting=true
	if _inside_field(finger_pos):lifting=true
	if not lifting:
		var target=at(location)
		if target and target[1]=="hand":scrub_index=target[2]
	queue_redraw()

func _pointer_up(id:int,location:Vector2):
	if id!=pointer_id:return
	_pointer_move(id,location)
	var target=at(location)
	var original=_pressed
	if intercepts.dragging:
		var delivery=intercepts.drop(self,finger_pos,target)
		release_pointer()
		intercepts.cancel()
		if delivery>=-1 and _on_board():act("intercept_to",delivery)
		queue_redraw()
		return
	var i=scrub_index
	var aimed=aim_hover
	var drag=lifting
	var slide=sliding
	var to_mail=drag and _at_mail(finger_pos)
	var in_field=_inside_field(finger_pos)
	var to_self=drag and in_field and _over_reply(i,finger_pos)
	release_pointer()
	if original.is_empty():return
	if i>=0 and screen=="run" and modal=="" and v.d.stage=="battle":
		if to_mail:
			selected=i
			act("mail")
		elif drag:
			if in_field:
				selected=i
				if book.card(fight.view().hand[i]).cost<=fight.view().energy:
					if to_self:act("reply",i)
					else:
						if aimed>=0:_aim(aimed,false)
						act("play")
				else: note("能量不足，牌已收回")
			else:selected=_before_pick
		elif slide:
			selected=i
			sound("card",-5)
		else:act("hand",i)
	elif target and original[1]==target[1] and original[2]==target[2]:
		act(target[1],target[2])
	queue_redraw()

func draw_held():
	var s=fight.view()
	if scrub_index>=s.hand.size():return
	var id=s.hand[scrub_index]
	var mailing=_at_mail(finger_pos)
	var valid=mailing or book.card(id).cost<=s.energy
	var firing=not mailing and _inside_field(finger_pos)
	var to_self=firing and _over_reply(scrub_index,finger_pos)
	if to_self:return
	var tone=RED if not valid else (JADE if firing else GOLD)
	var cutoff=_release_height()
	shade(Rect2(0,cutoff-130,w,130),Color(tone,0),Color(tone,.20))
	line(Vector2(0,cutoff),Vector2(w,cutoff),tone,3)
	var sz=board.hand_size(self)
	var pos=finger_pos-Vector2(sz.x/2,sz.y*.78)
	if mailing:
		var zone=board.mail_zone(self)
		pos=Vector2(zone.get_center().x-sz.x*.5,zone.position.y-sz.y-17.)
	pos.x=clampf(pos.x,12,w-sz.x-12)
	pos.y=clampf(pos.y,85,h-sz.y-12)
	cards.paint(self,id,Rect2(pos,sz),true,not valid,false)
	var tip="能量不足" if not valid else ("松手打出" if firing else "向上拖出  ·  松手取消")
	if mailing:tip="松手预览寄信"
	if firing and valid and s.get("targets",[]).size()>1:
		var focused=aim_hover if aim_hover>=0 else s.target
		if focused in range(s.targets.size()):tip="打向  "+s.targets[focused].name
	var region=Rect2(clampf(pos.x+sz.x*.5-155,8,w-318),pos.y-71,310,54)
	box(region,INK,tone,15)
	txt(region,tip,25,tone,1,true)

func _input(event):
	if not _init_ok:return
	if event is InputEventKey and event.pressed and not event.echo and pointer_id==-2:
		if modal in SaveSlots.PAGES:
			match event.keycode:
				KEY_ESCAPE:act("back")
				KEY_ENTER,KEY_KP_ENTER:
					if modal in ["overwrite","restore_slot"]:act("slot_confirm")
				KEY_0,KEY_1,KEY_2,KEY_3,KEY_4:
					if modal in ["save","load"]:act("slot_pick",event.keycode-KEY_0)
			return
		if event.keycode in [KEY_F5,KEY_F9] and modal in ["","pause"] and not intercepts.active():
			get_viewport().set_input_as_handled()
			if event.keycode==KEY_F5:act("quick_save")
			else:act("quick_load")
			return
	if screen=="run" and v.d.stage=="battle" and modal=="" and _motion:
		var press=(event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventKey and event.pressed and not event.echo)
		if press and board.skip_intro(t):
			release_pointer()
			_until=t
			queue_redraw()
			return
	if event is InputEventScreenTouch:
		if not _touch_mode:needle.reset()
		_touch_mode=true
		if event.canceled:
			if event.index==pointer_id: release_pointer()
		elif event.pressed:_pointer_down(event.index,event.position)
		else:_pointer_up(event.index,event.position)
	elif event is InputEventScreenDrag:_pointer_move(event.index,event.position)
	elif event is InputEventMouseMotion:
		_touch_mode=false
		_pointer_move(-1,event.position)
	elif event is InputEventMouseButton:
		_touch_mode=false
		if event.button_index==MOUSE_BUTTON_RIGHT:
			if event.pressed:
				if pointer_id!=-2:release_pointer()
				elif intercepts.active():intercepts.cancel()
				elif modal!="":act("back")
				elif _on_board():
					selected=-1
					board.dismiss_hover(self)
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if event.pressed and pointer_id==-2:
				var step=-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1
				if modal=="help" and overlay_index!=-2:
					var page=overlay_page+step
					if page in range(library.MANUAL.size()):act("overlay_page",page)
				else:_cycle_target(step)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:_pointer_down(-1,event.position)
			else:_pointer_up(-1,event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if pointer_id!=-2:
			if event.keycode==KEY_ESCAPE:release_pointer()
			return
		if intercepts.armed and _on_board():
			match event.keycode:
				KEY_F,KEY_ESCAPE:act("intercept_cancel")
				KEY_R:act("intercept_keep")
				KEY_I:act("intent",intercepts.recipient(fight.view()))
				KEY_TAB:_cycle_target(-1 if event.shift_pressed else 1)
				KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:act("intercept_to",intercepts.recipient(fight.view()))
				KEY_M:act("sound")
			return
		match event.keycode:
			KEY_F:
				if _on_board():act("intercept")
			KEY_L:
				if modal=="owned":act("back")
				elif modal=="" and screen=="run" and v.d.stage!="ending":act("owned")
			KEY_LEFT,KEY_RIGHT:
				if modal=="help":
					var page=overlay_page+(-1 if event.keycode==KEY_LEFT else 1)
					if page in range(library.MANUAL.size()):act("overlay_page",page)
				elif modal=="listening":act("album_step",-1 if event.keycode==KEY_LEFT else 1)
				elif modal=="owned":
					var last=ceili(v.d.relics.size()/float(library.relic_page_size(self)))-1
					var page=mini(last,overlay_page)+(-1 if event.keycode==KEY_LEFT else 1)
					if page>=0 and page<=last:act("overlay_page",page)
			KEY_TAB:_cycle_target(-1 if event.shift_pressed else 1)
			KEY_ESCAPE:
				if modal=="" and relics.dismiss(self):queue_redraw()
				elif not intel.pinned.is_empty():intel.clear()
				elif _on_board() and selected>=0:
					selected=-1
					board.dismiss_hover(self)
					queue_redraw()
				elif _on_board() and board.dismiss_hover(self):pass
				else:act("back")
			KEY_I:
				if _on_board():act("intent",fight.view().target)
			KEY_P:
				if _on_board() and not fight.view().powers.is_empty():
					act("power",(intel.pin_slot+1)%fight.view().powers.size() if intel.pinned=="power" else 0)
			KEY_M: act("sound")
			KEY_R:
				if _on_board() and selected>=0:act("reply",selected)
			KEY_Q:
				if screen=="run" and v.d.stage=="battle" and modal=="":act("ability")
			KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:
				if modal=="listening":act("album_phase",1-album_room.side)
				elif modal=="reel":act("next_frame")
				elif modal=="receipt":act("back")
				elif modal=="" and screen=="run" and v.d.stage=="battle" and selected>=0: act("play")
			KEY_E:
				if modal=="" and screen=="run" and v.d.stage=="battle": act("end")
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0:
				if modal=="" and screen=="run" and v.d.stage=="battle":
					var idx=9 if event.keycode==KEY_0 else event.keycode-KEY_1
					if idx<fight.view().hand.size(): act("hand",idx)
			KEY_F11:
				if not OS.has_feature("web"):
					var win=get_window()
					win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

func _voyage_seed()->int:
	return randi_range(1,1999999999)

func start_run():
	crew=clampi(crew,0,3)
	v=load("res://scripts/voyage.gd").new()
	sailing_seconds=0
	v.start(crew,difficulty,_voyage_seed())
	v.d.unlocks=Registry.snapshot(_record,crew)
	screen="run"
	modal=""
	_modal_stack.clear()
	enter_stage()
	if not _record.get("seen_0",false):_reel(0)

func restore():
	if not _can_continue:return
	var world=SaveSlots.decode(self,_checkpoint)
	if not _resume_world(world):
		note("续航记录异常，请尝试其他存档")

func _resume_world(world:Dictionary)->bool:
	if world.is_empty():return false
	release_pointer()
	intercepts.reset()
	intel.clear()
	relics.dismiss(self)
	_battle_result.clear()
	_modal_stack.clear()
	overlay_page=0
	overlay_index=-1
	v=world.voyage
	fight=world.fight
	board=preload("res://scripts/battle_view.gd").new()
	crew=int(v.d.hero)
	sailing_seconds=world.seconds
	difficulty=int(v.d.difficulty)
	screen="run"
	modal=""
	selected=-1
	_flash_until=-1
	_until=t+.16
	update_music()
	_transition=t+.17
	return true

func enter_stage():
	intercepts.reset()
	intel.clear()
	selected=-1
	overlay_page=0
	overlay_index=-1
	_store_marks()
	_until=t+.18
	_transition=t+.20
	if v.d.stage=="battle":
		var f=v.info()
		board=load("res://scripts/battle_view.gd").new()
		fight.start(v.d,f.enemy,f.elite,f.battle_seed)
		score.begin(self,fight.view())
	elif v.d.stage=="region" and v.d.chapter==3 and not _record.get("seen_1",false):
		_reel(1)
	elif v.d.stage=="ending":
		var outcome=v.info()
		_record["runs"]=int(_record.get("runs",0))+1
		if outcome.get("won",false): _record["wins"]=int(_record.get("wins",0))+1
		var unlocked=_record.get("unlocked",[])
		if outcome.get("won",false) and not outcome.title in unlocked: unlocked.append(outcome.title)
		if outcome.get("won",false):
			var album=_record.get("album",{})
			var latest={"name":outcome.title,"text":outcome.text,"who":crew,
				"route":v.d.history.duplicate(),"letters":v.d.letters.duplicate(),
				"duration":clock_text(),"level":difficulty}
			album[str(outcome.ending_id)]=latest
			_record["album"]=album
			if Registry.completed(v.d):
				_record["true_ready"]=true
				if not _record.get("true_ending",false):
					_record["messenger"]=crew
					_record["last_letter"]=latest.duplicate(true)
		_record["unlocked"]=unlocked
		_record["last"]=outcome.title
		save_settings()
	if v.d.stage!="battle":score.transition(self,str(v.info().kind),crew)
	update_music()
	save_run()

func _play(action,arg=-1):
	if screen!="run" or v.d.stage!="battle":return
	var before=fight.view().duplicate(true)
	var ok=false
	if action in ["play","reply"]:
		if selected<0 or selected>=before.hand.size():return
		if action=="reply":
			var info=fight.reply_info(selected)
			if info.is_empty():return
			if not info.enabled:
				note(info.reason)
				return
		ok=fight.play(selected,action=="reply")
	elif action=="redirect":
		if not intercepts.available(before):return
		if arg==-1 and not before.intercept.can_keep:
			note("自拆后至少要留1点生命")
			return
		if arg>=0 and not before.intercept.can_send:
			note("转投需要最后一枚是"+SUITS[before.intercept.suit]+"戳")
			return
		ok=fight.intercept(arg)
		if ok:
			intercepts.fired(self,before,arg)
			if arg>=0:before.target=arg
	elif action=="mail":
		ok=fight.mail(selected)
	elif action=="art":
		ok=fight.ability(arg)
	else:
		ok=fight.end_turn()
	if not ok:
		note("暂时不能这样出牌")
		return
	var now=fight.view()
	var index=arg if action in ["art","redirect"] else selected
	score.cue(self,before,now,action,index)
	if now.phase>before.phase:update_music()
	selected=-1
	_until=t+(.14 if action=="play" else .38)
	if action=="end" and _motion and before.get("has_squad",false):
		_until=t+.58
	if _motion: board.feedback(before,now,action,t,index)
	if now.outcome!="":
		_battle_result=now.duplicate(true)
		_until=t+(.94 if _motion else .26)
	else: save_run()

func _modal(name:String):
	_modal_stack.append([modal,overlay_page,overlay_index])
	modal=name
	overlay_page=0
	overlay_index=-1
func close_overlay():
	var last=_modal_stack.pop_back() if not _modal_stack.is_empty() else ["",0,-1]
	modal=last[0]
	overlay_page=last[1]
	overlay_index=last[2]

func _store_marks():
	var found=_record.get("stamps",[])
	var changed=false
	for stamp in v.d.get("postmarks",[]):
		var present=false
		for known in found:
			if int(known.map_id)==int(stamp.map_id) and known.kind==stamp.kind:
				present=true
				break
		if not present:
			found.append(stamp.duplicate(true))
			changed=true
	if changed:
		_record["stamps"]=found
		save_settings()

func act(action:String,arg:int=-1):
	if not _activated:
		_activated=true
		update_music()
	if t<_until or not _battle_result.is_empty():return
	var prev=screen
	var old_modal=modal
	if intercepts.armed:
		if action=="aim":action="intercept_to"
		elif action=="intent":intercepts.cancel()
		elif action=="back":action="intercept_cancel"
		elif action not in ["intercept","intercept_to","intercept_keep","intercept_cancel","sound"]:return
	if action not in ["power","intent","aim"]:intel.clear()
	if not action in ["play","reply","hand","end","sound","crew","aim","intent","power","art","confirm_mail","intercept_to","intercept_keep","album_call"]: sound("click",-10)
	match action:
		"quit":
			if screen=="home" and modal=="options":_quit_game()
		"save","load":slots.open(self,action)
		"slot_mode":slots.open(self,"save" if arg==0 else "load")
		"slot_pick":slots.pick(self,arg)
		"slot_confirm":slots.confirm(self)
		"quick_save":
			if not slots.store(self,1) and not slots.can_save(self):note("出海后才可快速存档")
		"quick_load":slots.quick_load(self)
		"intercept":
			if _on_board() and intercepts.available(fight.view()):
				if intercepts.armed:intercepts.cancel()
				else:
					intercepts.armed=true
					intercepts.proposal=aim_hover
				selected=-1
		"intercept_cancel":intercepts.cancel()
		"intercept_to","intercept_keep":
			if _on_board():_play("redirect",-1 if action=="intercept_keep" else arg)
		"power","intent":
			if _on_board():
				relics.dismiss(self)
				intel.toggle(action,arg)
		"aim":
			if _on_board():
				if fight.view().targets.size()>1:
					intel.clear()
					_aim(arg)
				else:intel.toggle("intent",0)
		"manual_index":
			if modal=="help":overlay_index=-1 if overlay_index==-2 else -2
		"back":
			if modal=="help" and overlay_index==-2:overlay_index=-1
			elif modal!="": close_overlay()
			elif screen=="run" and v.d.stage!="ending": _modal("pause")
			else: screen="home"
		"read_hints":
			if modal=="office" and office_tab==2:read_hints=not read_hints
		"office":
			read_hints=false
			office_tab=arg if arg in range(3) else 0
			office_hero=crew if screen!="archive" else cat_hero
			office_sea=clampi(int(v.d.get("map_id",0)),0,5)
			_modal("office")
		"office_tab":
			read_hints=false
			office_tab=arg
		"office_hero":office_hero=arg
		"office_sea":office_sea=arg
		"office_card":
			var h=int(_record.last_receipt.hero) if modal=="receipt" else office_hero
			if card_open(h,arg):
				cat_item=book.collection_ids(h)[arg]
				_modal("card")
		"receipt":
			if _record.has("last_receipt"):_modal("receipt")
		"reel":_reel(arg)
		"next_frame":_next_frame()
		"puzzle":_puzzle()
		"move_seal":
			if modal=="puzzle" and arg in range(9):
				var row=floori(arg/3.0)
				picks[row]=arg%3
				puzzle_sent=false
				sound("stamp",-6)
		"deliver":
			if modal=="puzzle" and -1 not in picks:
				if Registry.delivered(picks):
					_record["true_ending"]=true
					save_settings()
					sound("bell",-4)
					close_overlay()
					_reel(2)
				else:
					puzzle_sent=true
					sound("card",-4,.66)
		"new": screen="crew"
		"introduction","ability": _modal(action)
		"scout":
			scout_slot=0
			_modal("scout")
		"slot": scout_slot=arg
		"recruit":
			if v.scout_cards(scout_slot):
				close_overlay()
				sound("bell",0)
				save_run()
				note("收到回信 · "+v.info().options[scout_slot].label)
		"art":
			if modal=="ability":
				close_overlay()
				_play("art",arg)
		"crew":
			crew=arg
			if not muted and loudness>0 and fx_level>0:
				_solo.stop()
				_solo.stream=_stream("hero"+str(crew))
				_solo.volume_db=_fx_db()-5
				if _solo.stream: _solo.play()
		"difficulty": difficulty=arg
		"start":
			if _can_continue: _modal("replace")
			else: start_run()
		"confirm_start": start_run()
		"resume": restore()
		"archive":
			screen="archive"
			cat_page=0
			cat_item=""
		"listen":
			if screen=="archive" and modal=="" and book.is_boss(arg):
				album_room.pick(arg,t)
				_modal("listening")
		"album_step":
			if modal=="listening":
				album_room.next(arg,t)
				update_music()
		"album_phase":
			if modal=="listening":
				album_room.switch_to(arg,t)
				update_music()
		"album_call":
			if modal=="listening":album_room.call_voice(self)
		"tab": cat_tab=arg; cat_page=0; cat_item=""
		"filter_hero": cat_hero=arg; cat_page=0
		"rank": cat_rank=arg; cat_page=0
		"catalog_page": cat_page=maxi(0,arg)
		"catalog_card":
			if card_open(cat_hero,arg):
				cat_item=book.collection_ids(cat_hero)[arg]
				_modal("card")
			else:
				var sea=Foundation.award_sea(arg)
				if sea>=0:note("等"+book.hero(cat_hero).name+"闯过"+v.region(sea).name+"，这封信就能拆了")
		"sound":
			muted=not muted if loudness!=0 else false
			if loudness==0: loudness=2
			update_music()
			if not muted:sound("bell",-5)
			save_settings()
		"volume":
			loudness=(loudness+1)%4
			muted=loudness==0
			_solo.stop()
			for voice in _voices: voice.stop()
			update_music()
			save_settings()
		"music_level","fx_level":
			if action=="music_level":music_level=(music_level+1)%4
			else:
				fx_level=(fx_level+1)%4
				_solo.stop()
				for voice in _voices:voice.stop()
			update_music()
			if action=="fx_level":sound("woodbell",-5)
			save_settings()
		"motion":
			_motion=not _motion
			save_settings()
		"typeface":
			set_typeface(not print_type)
			save_settings()
		"help","deck","pause","journal","abandon","options","owned","buffs","licenses": _modal(action)
		"card_detail": cat_item=v.info().options[arg].card; _modal("card")
		"my_card": cat_item=v.d.deck[arg]; _modal("card")
		"relic_detail": _relic_id=arg; _modal("relic_detail")
		"port":
			port_tip=v.d.rows[int(arg/10.0)][arg%10]
			_modal("port")
		"mail":
			if _on_board() and fight._can_mail():
				if selected>=0:_modal("send")
				else:note("先点一张手牌，或直接拖到信封")
		"confirm_mail": close_overlay(); _play("mail")
		"overlay_page": overlay_page=maxi(0,arg); overlay_index=-1
		"inspect": overlay_index=arg if overlay_index!=arg else -1
		"home":
			if screen=="run":
				save_run()
				if _failed_files.has(SLOT):
					note("保存失败，请检查存储空间后重试")
					return
			screen="home"
			modal=""
		"finish":
			screen="home"
			modal=""
		"retire":
			if _write(SLOT,{})==false:
				note("未能放弃本局，原进度已保留")
				return
			_can_continue=false
			_checkpoint={}
			_erase_backup()
			screen="home"
			modal=""
		"hand":
			if selected==arg: _play("play")
			else:
				selected=arg
				sound("card",-7)
		"play","end": _play(action)
		"reply":
			if _on_board() and selected==arg:_play(action)
		"choose":
			var options=v.info().options
			if arg>=0 and arg<options.size():
				var opt=options[arg]
				if opt.get("enabled",true) and v.act(opt.action,opt.get("arg",-1)):
					enter_stage()
	if screen!=prev:
		if prev=="crew":_solo.stop()
		_modal_stack.clear()
		_transition=t+.22
		_until=t+.2
		update_music()
	if modal!=old_modal:
		relics.dismiss(self)
		_until=t+.12
		if old_modal in ["reel","listening"] or modal=="listening":update_music()
	queue_redraw()
