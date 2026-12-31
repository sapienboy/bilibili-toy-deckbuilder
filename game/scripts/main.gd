extends "res://scripts/canvas.gd"
## State transitions, autosaves and audio live here. Views only paint and register actions.
const VERSION = 2
const SaveSlots=preload("res://scripts/save_slots.gd")
const SLOT="user://voyage.json"
var slots=SaveSlots.new()
var _preserve_backup={}
var _web_saves
const SETTINGS = "user://logbook.json"
const Registry=preload("res://scripts/registry.gd")
const Reliquary=preload("res://scripts/reliquary.gd")
var score=preload("res://scripts/score.gd").new()
var office
var album_room=preload("res://scripts/listening_room.gd").new()
var needle=preload("res://scripts/needle.gd").new()
var hd
var _touch_mode=false
var _hold_start=-1.
var _reading_card=false
var office_tab=0
var read_hints=false
var office_hero=0
var office_sea=0
var reel_id=0
var reel_frame=0
var frame_time=0.0
var picks=[-1,-1,-1]
var puzzle_sent=false
const Trial=preload("res://scripts/sea_trials.gd")
const LEVELS=Trial.NAMES
var preview_level=0
var _chosen_ranks=[0,0,0,0]
var new_rank=0
var book = preload("res://scripts/book.gd").new()
var v
var fight
var cards
var board
var intel=preload("res://scripts/intel.gd").new()
var relics=preload("res://scripts/relic_rack.gd").new()
var relic_terms=preload("res://scripts/relic_terms.gd").new()
var itinerary=preload("res://scripts/route_ink.gd").new()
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
var _activated = false
var muted = false
var loudness = 2
var music_level=2
var fx_level=2
var _bed
var _bed_name=""
var _duck=0.
var _duck_target=0.
var _variants={}
const ALTERNATES={
	"click":["click","click2","click3"],
	"papermix":["papermix","papermix2","papermix3"],
	"impact":["impact","impact2","impact3"]
}
const FOREGROUND=["hero0","hero1","hero2","hero3","leviathan","returning","cannon","lucky","mirror","victory","hull"]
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

var video=preload("res://scripts/display_modes.gd").new()
var rotated_for_touch=false

# Keep device rotation independent of the layout and combat renderer.


func _fit_display():
	var extent=get_viewport_rect().size
	if minf(extent.x,extent.y)<1.:return
	var sideways=extent.y>extent.x and _touch_host()
	var area=Vector2(extent.y,extent.x) if sideways else extent
	if rotated_for_touch!=sideways or size!=area:
		release_pointer()
	rotated_for_touch=sideways
	pivot_offset=Vector2.ZERO
	rotation=PI*.5 if sideways else 0.
	size=area
	position=Vector2(extent.x,0) if sideways else Vector2.ZERO
	queue_redraw()

func _attach_display():
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	if not get_viewport().size_changed.is_connected(_fit_display):
		get_viewport().size_changed.connect(_fit_display)
	_fit_display()

func make_voyage():
	return preload("res://scripts/voyage.gd").new()

func make_fight():
	return preload("res://scripts/stage_fight.gd").new()

func _ready():
	init_canvas()
	get_window().focus_entered.connect(func(): _foreground=true)
	get_window().focus_exited.connect(func(): _foreground=false;release_pointer();itinerary.cancel())
	resized.connect(release_pointer)
	resized.connect(itinerary.cancel)
	if get_parent()==get_tree().root:
		Engine.max_fps=60
		_attach_display()
	var native = not OS.has_feature("web")
	if native and not _touch_host():DisplayServer.window_set_min_size(Vector2i(640,360))
	if native and get_parent()==get_tree().root and DisplayServer.get_name()!="headless":
		get_tree().auto_accept_quit=false
		get_window().close_requested.connect(_quit_game)
	for i in 2:
		var m=AudioStreamPlayer.new()
		add_child(m)
		if i==0: _music=m
		else: _old_music=m
	for i in 10:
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
	if OS.has_feature("web"):_web_saves=JavaScriptBridge.get_interface("WhalefallSaves")
	_record=_read(SETTINGS)
	if native and not _touch_host() and (get_tree().current_scene==self or scene_file_path=="res://main.tscn") and DisplayServer.get_name()!="headless":video.attach(get_window(),_record)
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
	v=make_voyage()
	fight=make_fight()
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
		var encoded=null
		if _web_saves!=null:encoded=_web_saves.read(file.trim_suffix(".bak"),file.ends_with(".bak"))
		if encoded==null:
			if not FileAccess.file_exists(file):continue
			encoded=FileAccess.get_file_as_string(file)
		elif encoded=="":continue
		var json=JSON.new()
		if json.parse(encoded)==OK and json.data is Dictionary:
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
	if _web_saves!=null:
		var backup=path+".bak"
		var prior=FileAccess.get_file_as_string(backup) if FileAccess.file_exists(backup) else ""
		_web_saves.commit(path,encoded,prior,_preserve_backup.has(key),key==SLOT and data.is_empty())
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
	if id==2 and (not Registry.has_final(_record) or not _record.get("true_ending",false)):return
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
	if not Registry.has_final(_record):return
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
	if score.has_method("silence"):score.silence()
	_duck_target=0.
	_duck=0.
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

# 对话、音量滑块和战斗共享这组播放器。先复用空位，不能把尚未听到的
# 合印、登场或着地切走。仅在连续输入挤满整组时，才换掉最接近尾声的弱音。
func _room_for(key:String,db:float)->int:
	var first=_voice_index
	var rank=INF
	var index=-1
	for i in _voices.size():
		var lane=(first+i)%_voices.size()
		var current=_voices[lane]
		if not current.playing or not current.stream:return lane
		if current.get_meta("feature",false):continue
		var left=maxf(0.,current.stream.get_length()-current.get_playback_position())/maxf(.2,current.pitch_scale)
		var cost=current.volume_db+minf(8.,left*40.)
		if cost<rank:
			rank=cost
			index=lane
	if key not in FOREGROUND and not key.begins_with("headhit") and _fx_db()+db<rank-5.:return -1
	return index

func sound(key:String,db:float=0,rate:float=1,pan:float=0.):
	if muted or loudness==0 or fx_level==0 or not _activated:return
	var channel=_room_for(key,db)
	if channel<0:return
	var sample=key
	if ALTERNATES.has(key):
		var options=ALTERNATES[key]
		var i=int(_variants.get(key,0))
		sample=options[i]
		_variants[key]=(i+1)%options.size()
	var stream=_stream(sample)
	if stream==null:return
	var player=_voices[channel]
	if channel<_pans.size():_pans[channel].pan=clampf(pan,-.87,.87)
	_voice_index=(channel+1)%_voices.size()
	player.stream=stream
	player.set_meta("feature",key in FOREGROUND or key.begins_with("headhit"))
	player.pitch_scale=rate
	# Keep the two boost controls from compounding at their highest settings.
	player.volume_db=_fx_db()+db-(1.75 if loudness==3 and fx_level==3 else 0.)
	if key.begins_with("headhit") or key in FOREGROUND:
		_duck_target=maxf(_duck_target,4.0)
	elif key in ["evolve","heavy","guardbreak","shards","interrupt","tide"] or key in preload("res://scripts/keeper_fall.gd").LANDING:
		_duck_target=maxf(_duck_target,2.6)
	elif key in ["sweep","blade","haul","brush","gust","slash","anchor","ink","shield","fin","parry"]:
		_duck_target=maxf(_duck_target,1.45)
	player.play()

func _choose_sound(opt:Dictionary,before_gold:int,before_hp:int):
	# 打开工匠的选牌页不扣费。等结算真的改变了邮贝，再听到钱响。
	if v.d.stage=="deckpick":
		sound("folio",-10.)
	elif opt.action=="voy_deck":
		sound("tear" if opt.get("kind","")=="erase" else "press",-7.3)
		if v.d.gold!=before_gold:sound("coin",-13.8,.94,.16)
	elif v.d.gold!=before_gold:
		sound("coin",-8.7,1.06 if v.d.gold>before_gold else .94,.12)
	elif v.d.hp>before_hp:
		sound("fresh",-7.6,.91)
	else:
		match opt.action:
			"voy_card":sound("card",-7.,.92)
			"voy_relic":sound("sweet",-7.8)
			"voy_event","voy_stamp","voy_receive","voy_freight":sound("stamp",-8.4)
			"voy_talent":sound("spirit",-7.6)
			_:sound("click",-8.6)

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
	if fx_level==0:
		_bed.stop()
		_bed_name=""
	elif _bed_name!=bed:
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
	# Fast attack, a short soft recovery. The music clock keeps running.
	_duck=lerpf(_duck,_duck_target,1.-exp(-delta*(64. if _duck<_duck_target else 9.)))
	_duck_target=move_toward(_duck_target,0.,delta*14.)
	var master=_volume_db()+[-80.,-8.,.0,3.0][music_level]+_cue_gain-_duck-(4.0 if modal in ["pause","options","help"] else 0.)
	_music.volume_db=master+linear_to_db(maxf(.0001,sin(_mix*PI*.5)))
	_bed.volume_db=lerpf(_bed.volume_db,_fx_db()+_bed_gain-_duck,clampf(delta*4.1,0.,1.))
	if _old_music.playing:
		_old_music.volume_db=master+linear_to_db(maxf(.0001,cos(_mix*PI*.5)))
		if _mix>=1: _old_music.stop()
	# The engine sets the upper bound. Avoid a second timer which can
	# discard every other draw when the frame interval is just below 1/60.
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
	relic_terms.clear_layer()
	pocket=pocket and screen=="run" and v.d.stage=="battle"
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
				if modal=="":intel.paint(self,fight.view())
				if lifting and scrub_index>=0:draw_held()
				elif modal=="" and (not sliding or _reading_card) and _hold_start>=0 and scrub_index>=0 and _touch_mode and t-_hold_start>=.34:draw_magnified()
			else:
				panels.run_page(self,v.info())
				if v.d.stage!="ending":relics.peek(self)
	_help_layer=false
	if modal!="":
		relic_terms.clear_layer()
		hits.clear()
		box(Rect2(0,0,w,h),Color("020c19da"),Color.TRANSPARENT,0)
		if modal=="chart":panels.atlas.chart(self,itinerary.preview)
		elif modal in SaveSlots.PAGES:slots.paint(self)
		elif modal=="trial_rules":preload("res://scripts/couriers.gd").at_sea(self)
		elif modal=="listening":album_room.paint(self)
		elif modal in ["office","receipt","puzzle","reel"]:office.paint(self)
		elif modal in ["ability","scout","introduction"]: panels.sheet(self,modal)
		else: library.overlay(self,modal)
	relic_terms.hover_note(self)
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
	_hold_start=-1.
	_reading_card=false
	_pressed=[]
	pointer_id=-2
	scrub_index=-1
	sliding=false
	lifting=false
	aim_hover=-1

func at(point:Vector2):
	var surface=super.at(point)
	if not _init_ok or not _on_board() or lifting:return surface
	if not surface.is_empty() and surface[1]!="hand":return surface
	var logical=(point-offset)/maxf(.001,zoom)
	if not _touch_mode and pointer_id==-2 and logical.distance_squared_to(mouse)<=1 and board.lift_index>=0 and cards.keeps_word(self,board.lift_index,board.lift_rect):
		return [board.lift_rect,"hand",board.lift_index]
	var raised=board.raised_at(logical,not surface.is_empty())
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
		if control and control[1] not in ["aim","intent"]:return false
	return true

func _on_board()->bool:
	return screen=="run" and v.d.stage=="battle" and modal=="" and _battle_result.is_empty()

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
	for n in range(1,choices.size()):
		var index=posmod(state.target+step*n,choices.size())
		if choices[index].alive:
			_aim(index)
			return

func _pointer_down(id:int,location:Vector2):
	if pointer_id!=-2 or not _battle_result.is_empty() or t<_until:return
	if not _activated:
		_activated=true
		update_music()
	var target=at(location)
	if not target or target[1] not in ["power","intent","aim","condition","postmark"]:intel.clear()
	if not target:
		if screen=="run" and modal in ["owned","relic_detail"] and not library.folio_bounds(self).has_point((location-offset)/zoom):
			act("back")
		return
	pointer_id=id
	down_at=location
	_pressed=target
	_before_pick=selected
	finger_pos=(location-offset)/zoom
	if target[1]=="hand" and modal=="":
		if id>=0:_hold_start=t
		scrub_index=target[2]
	queue_redraw()

func _pointer_move(id:int,location:Vector2):
	if id==pointer_id or (id==-1 and pointer_id==-2):
		aim_hover=_aim_at(location)
	if id!=pointer_id or scrub_index<0:return
	var movement=location-down_at
	finger_pos=(location-offset)/zoom
	if movement.length()<maxf(6,10*zoom) and not sliding:return
	sliding=true
	# A vertical lift keeps the original slot even when crossing another row.
	var vertical=absf(movement.y)>maxf(13,29*zoom) and absf(movement.y)>absf(movement.x)*.52
	if not lifting and vertical and movement.y<0:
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
	var i=scrub_index
	var aimed=aim_hover
	var drag=lifting
	var slide=sliding
	var reading=_reading_card and not lifting
	var in_field=_inside_field(finger_pos)
	release_pointer()
	if original.is_empty():return
	if i>=0 and screen=="run" and modal=="" and v.d.stage=="battle":
		if drag:
			if in_field:
				selected=i
				if fight.can_use(i):
					if aimed>=0:_aim(aimed,false)
					if _motion:
						var origin=_held_area(true).get_center()
						board.sheets.release_at(i,origin,t)
					act("play")
				else:
					var reason=fight.Marks.reason(fight.s,i)
					if reason.is_empty():note("能量不足，牌已收回")
					else:selected=i
			else:selected=_before_pick
		elif reading:
			selected=_before_pick
		elif slide:
			selected=i
			sound("card",-5)
		elif id==-1 and selected==i and target and target[1]=="hand" and target[2]!=i and cards.keeps_word(self,i,board.lift_rect):
			# A term over another card can be inspected again without
			# accidentally playing the selected card underneath the pointer.
			selected=i
		else:act("hand",i)
	elif target and original[1]==target[1] and original[2]==target[2]:
		act(target[1],target[2])
	queue_redraw()

func draw_magnified():
	# Hold the whole printed card above the finger, without recomposing its
	# type, changing the fixed swipe lanes or blocking a subsequent drag.
	if pointer_id<0 or scrub_index<0 or scrub_index>=fight.s.hand.size():return
	_reading_card=true
	var sheet=board.hand_size(self)
	var factor=clampf(.86/maxf(.001,zoom),1.47,1.94)
	var x=clampf(finger_pos.x,sheet.x*factor*.5+22,w-sheet.x*factor*.5-22)
	var pos=Vector2(x-sheet.x*factor*.5,590.-sheet.y*factor)
	var area=Rect2(pos,sheet*factor)
	box(area.grow(14.),Color("0b0c22ba"),Color.TRANSPARENT,22.)
	set_print_transform(offset+pos*zoom,0.,Vector2.ONE*zoom*factor)
	cards.paint_hand(self,fight.s.hand[scrub_index],Rect2(Vector2.ZERO,sheet),scrub_index,false,false,false,board._ready_cards.get(scrub_index,""),board._ready_rows.get(scrub_index,[]),board._ready_branches.get(scrub_index,{}))
	set_print_transform(offset,0.,Vector2.ONE*zoom)
	cards.read_notes(self,fight.s.hand[scrub_index],area,scrub_index)

func _held_area(firing:bool)->Rect2:
	var size=board.hand_size(self)
	var pos=finger_pos-Vector2(size.x/2,size.y*.78)
	if firing:
		# 拖得越高，牌越让到指尖侧面，留出部位标签、出招和鼠标落点。
		var weight=1.-smoothstep(340.,580.,finger_pos.y)
		var offset_x=-size.x*.81 if finger_pos.x>size.x*1.55 else size.x*.81
		pos.x+=weight*offset_x
		pos.y=lerpf(pos.y,clampf(finger_pos.y-size.y*.35,238.,317.),weight)
	pos.x=clampf(pos.x,12,w-size.x-12)
	pos.y=clampf(pos.y,85,h-size.y-12)
	return Rect2(pos,size)

func draw_held():
	var s=fight.view()
	if scrub_index>=s.hand.size():return
	var id=s.hand[scrub_index]
	var valid=fight.can_use(scrub_index)
	var firing= _inside_field(finger_pos)
	var tone=RED if not valid else (JADE if firing else GOLD)
	var cutoff=_release_height()
	var lip=minf(586.,cutoff)
	shade(Rect2(0,lip-72,w,72),Color(tone,0),Color(tone,.10))
	line(Vector2(423,lip),Vector2(w-423,lip),Color(tone,.65),1.7)
	var area=_held_area(firing)
	var sz=area.size
	var pos=area.position
	cards.paint_hand(self,id,area,scrub_index,true,not valid,false,board._ready_cards.get(scrub_index,""),board._ready_rows.get(scrub_index,[]),board._ready_branches.get(scrub_index,{}))
	var tip="能量不足" if not valid else ("松手打出" if firing else "向上拖出  ·  松手取消")
	if id=="wet":tip="湿信 · 集齐三色可洗去"
	elif s.get("sealed",-1)==scrub_index:tip="锁住 · 集戳可解"
	if firing and valid:
		var focused=aim_hover if aim_hover>=0 else s.target
		var object_name=s.targets[focused].name if focused in range(s.targets.size()) else book.enemy(s.enemy).name
		tip=object_name+"  ·  "+fight.preview_on(scrub_index,focused)
	var width=clampf(_width(tip,25)+48,243,561)
	var region=Rect2(clampf(pos.x+sz.x*.5-width*.5,8,w-width-8),maxf(12.,pos.y-65),width,51)
	box(region,INK,tone,15)
	txt(region,tip,25,tone,1,true)

func _input(event):
	if not _init_ok:return
	if rotated_for_touch and (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse):
		event=make_input_local(event)
	if itinerary.input(self,event):
		get_viewport().set_input_as_handled()
		queue_redraw()
		return
	if event is InputEventKey and event.pressed and not event.echo and pointer_id==-2:
		if event.keycode==KEY_G and itinerary.available(self) and modal not in ["reel","licenses"] and not itinerary.drawing:
			act("back" if modal=="chart" else "chart")
			get_viewport().set_input_as_handled()
			return
		if modal=="chart":
			if event.keycode==KEY_ESCAPE:act("back")
			return
		if screen=="crew" and modal=="":
			match event.keycode:
				KEY_LEFT,KEY_RIGHT:act("crew",posmod(crew+(-1 if event.keycode==KEY_LEFT else 1),4))
				KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:
					var rank=event.keycode-KEY_0
					act("difficulty" if preview_level==0 and rank<=level_cap(crew) else "preview_level",rank)
				KEY_I:act("preview_level",difficulty if preview_level==0 else 0)
				KEY_ENTER,KEY_KP_ENTER:
					if preview_level==0:act("start")
				KEY_ESCAPE:act("back")
				_:
					if event.keycode not in [KEY_M,KEY_F11]:return
			if event.keycode not in [KEY_M,KEY_F11]:return
		if modal in SaveSlots.PAGES:
			match event.keycode:
				KEY_ESCAPE:act("back")
				KEY_ENTER,KEY_KP_ENTER:
					if modal in ["overwrite","restore_slot"]:act("slot_confirm")
				KEY_0,KEY_1,KEY_2,KEY_3,KEY_4:
					if modal in ["save","load"]:act("slot_pick",event.keycode-KEY_0)
			return
		if event.keycode in [KEY_F5,KEY_F9] and modal in ["","pause"]:
			get_viewport().set_input_as_handled()
			if event.keycode==KEY_F5:act("quick_save")
			else:act("quick_load")
			return
	if screen=="run" and v.d.stage=="battle" and modal=="" and _motion:
		var press=(event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventKey and event.pressed and not event.echo)
		var in_scene=board._cast.arrivals.active(t)
		if press and board.skip_intro(t):
			_until=maxf(t,board.turn_ready)
			queue_redraw()
			if not in_scene:
				release_pointer()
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
				elif modal=="" and screen=="run" and v.d.stage=="deckpick":panels._get_counter().deck_step(self,step)
				else:_cycle_target(step)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:_pointer_down(-1,event.position)
			else:_pointer_up(-1,event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if pointer_id!=-2:
			if event.keycode==KEY_ESCAPE:release_pointer()
			return
		if screen=="run" and v.d.stage=="map" and modal in ["","port"]:
			var chart=preload("res://scripts/atlas.gd")
			if event.keycode in [KEY_1,KEY_2,KEY_3] and chart.port_choice(self,event.keycode-KEY_1):return
			if event.keycode in [KEY_ENTER,KEY_KP_ENTER] and chart.port_choice(self,-1):return
		if modal=="" and screen=="run" and v.d.stage=="choice" and v.d.page.kind=="fourth" and preload("res://scripts/last_chapter_page.gd").key(self,v.info(),event.keycode):return
		if modal=="" and screen=="run" and v.d.stage=="choice" and panels._get_counter().keeper_key(self,event.keycode):return
		if modal=="" and screen=="run" and v.d.stage=="deckpick" and panels._get_counter().deck_key(self,event.keycode):return
		match event.keycode:
			KEY_L:
				if modal=="owned":act("back")
				elif modal=="" and screen=="run" and v.d.stage!="ending":act("owned")
			KEY_LEFT,KEY_RIGHT:
				if modal=="help":
					var page=overlay_page+(-1 if event.keycode==KEY_LEFT else 1)
					if page in range(library.MANUAL.size()):act("overlay_page",page)
				elif modal=="listening":act("album_step",-1 if event.keycode==KEY_LEFT else 1)
				elif modal in library.PILE_NAMES or modal=="deck":
					var page=overlay_page+(-1 if event.keycode==KEY_LEFT else 1)
					if page>=0 and page*10<library.deck_contents(self).size():act("overlay_page",page)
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
			KEY_B:
				if _on_board():act("buffs")
			KEY_P:
				if _on_board() and not fight.view().powers.is_empty():
					act("power",(intel.pin_slot+1)%fight.view().powers.size() if intel.pinned=="power" else 0)
			KEY_M: act("sound")
			KEY_Q:
				if modal=="ability":act("back")
				elif screen=="run" and v.d.stage=="battle" and modal=="":act("ability")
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
			KEY_F11:video.choose(self,-1)

func _voyage_seed()->int:
	return randi_range(1,1999999999)

func level_wins(hero:int)->int:
	return Trial.wins(_record,hero)

func level_cap(hero:int)->int:
	return Trial.cap(_record,hero)

func _pick_courier(index:int):
	crew=clampi(index,0,3)
	preview_level=0
	var last=_chosen_ranks[crew]
	difficulty=last if Trial.allowed(_record,crew,last) else level_cap(crew)

func start_run():
	if preview_level!=0 or not Trial.allowed(_record,crew,difficulty):return
	new_rank=0
	crew=clampi(crew,0,3)
	v=make_voyage()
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
		note("无法读取自动存档，请选择其他存档")

func _restart_encounter():
	if screen!="home" or modal!="retry" or not _can_continue:return
	# The voyage owns the entry deck, cargo, hp and encounter seed.
	# Re-entering must never reroll a route or settle a reward.
	var world=SaveSlots.decode(self,_checkpoint)
	if world.is_empty() or world.voyage.d.stage!="battle":
		close_overlay()
		note("战斗存档损坏，请读取其他存档")
		return
	var d=world.voyage.d
	var opening=make_fight()
	opening.start(d,d.page.enemy,d.page.elite,d.page.battle_seed)
	world.fight=opening
	if _resume_world(world):
		board.arm_arrival()
		score.begin(self,fight.view())
		save_run()

func _resume_world(world:Dictionary)->bool:
	if world.is_empty():return false
	score.reset_board()
	itinerary.reset()
	new_rank=0
	preview_level=0
	release_pointer()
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
	itinerary.reset()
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
		board.arm_arrival()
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
			if Trial.clear(_record,v.d):
				_chosen_ranks[crew]=level_cap(crew)
				if difficulty<Trial.LAST:new_rank=difficulty+1
			if Registry.completed(v.d) and level_wins(crew)==Trial.LAST:
				if not Registry.has_final(_record):_record["true_ending"]=false
				_record["dawn_seal"]=crew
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
	if action=="play" and (selected<0 or selected>=before.hand.size()):return
	if action=="play":
		var reason=fight.Marks.reason(fight.s,selected)
		if reason!="":return # The selected hand already opens its own explanation.
		# 数字键选定后，指向敌人按回车，实际落点与预览一致。
		if aim_hover>=0 and aim_hover!=fight.s.target and fight.can_use(selected):
			_aim(aim_hover,false)
			before=fight.view().duplicate(true)
	var filming=_motion and fight.has_method("start_contacts")
	if filming:fight.start_contacts(action=="end")
	var ok=false
	if action=="play":
		ok=fight.play(selected)
	elif action=="end":
		ok=fight.end_turn()
	var contacts=fight.take_contacts() if filming else []
	if not ok:
		note("暂时不能这样出牌")
		return
	var now=fight.view()
	var index=selected
	if filming and not fight.seal_cue.is_empty():now.seal_cue=fight.seal_cue.duplicate(true)
	if now.phase>before.phase:update_music()
	selected=-1
	_until=t+(.14 if action=="play" else .38)
	var cues={}
	if _motion:cues=board.feedback(before,now,action,t,index,contacts)
	else:board.figures.still(before,now,t,action)
	score.cue(self,before,now,action,index,maxf(0.,board.turn_ready-t) if _motion else 0.,cues)
	if action=="end":_until=maxf(t,board.turn_ready) if _motion else t
	if now.outcome!="":
		_battle_result=now.duplicate(true)
		_until=maxf(t+.94,board.departures.until+.06) if _motion else t+.26
	else: save_run()

func _modal(name:String):
	_modal_stack.append([modal,overlay_page,overlay_index])
	modal=name
	overlay_page=0
	overlay_index=-1
func close_overlay():
	if modal=="chart":itinerary.reset()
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
	if action not in ["power","intent","aim","condition","postmark"]:intel.clear()
	if action in ["deck","chart","draw_pile","discard_pile","help","scout","owned","catalog_page","overlay_page"]:
		sound("folio",-11.2,1.05)
	elif action in ["power","intent","postmark","condition","inspect","card_detail","relic_detail"]:
		sound("click",-11.9,1.06)
	elif action not in ["choose","play","hand","end","sound","volume","fx_level","crew","aim","art","album_call","move_seal","deliver"]:
		sound("click",-8.8)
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
		"power","intent","condition","postmark":
			if _on_board():
				relics.dismiss(self)
				intel.toggle(action,arg)
		"aim":
			if _on_board():
				if fight.view().targets.size()>1:
					intel.clear()
					_aim(arg)
				else:intel.toggle("intent",0)
		"chart":
			if itinerary.available(self) and modal!="chart" and pointer_id==-2:itinerary.open(self)
		"pen","undo_ink","clear_ink":itinerary.tool(self,action)
		"video":
			if modal in ["pause","options"] and video.host:_modal("video")
		"res_pick":
			if modal=="video":video.choose(self,arg)
		"trial_rules":
			if modal=="pause" and screen=="run":_modal("trial_rules")
		"manual_index":
			if modal=="help":overlay_index=-1 if overlay_index==-2 else -2
		"back":
			if screen=="crew" and modal=="" and preview_level>0:preview_level=0
			elif modal=="help" and overlay_index==-2:overlay_index=-1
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
			if modal=="puzzle" and -1 not in picks and Registry.has_final(_record):
				if Registry.delivered(picks):
					_record["true_ending"]=true
					save_settings()
					sound("bell",-4)
					close_overlay()
					_reel(2)
				else:
					puzzle_sent=true
					sound("card",-4,.66)
		"new":
			screen="crew"
			_pick_courier(crew)
		"introduction": _modal(action)
		"ability":
			if _on_board() and modal=="":_modal("ability")
		"scout":
			scout_slot=0
			_modal("scout")
		"slot": scout_slot=arg
		"recruit":
			if v.scout_cards(scout_slot):
				close_overlay()
				sound("bell",0)
				save_run()
				note("已换成「"+v.info().options[scout_slot].label+"」")
		"crew":
			_pick_courier(arg)
			if not muted and loudness>0 and fx_level>0:
				_solo.stop()
				_solo.stream=_stream("hero"+str(crew))
				_solo.volume_db=_fx_db()-5
				if _solo.stream: _solo.play()
		"preview_level":
			if screen=="crew" and modal=="" and arg in range(6):preview_level=arg
		"difficulty":
			if screen=="crew" and modal=="" and Trial.allowed(_record,crew,arg):
				difficulty=arg
				_chosen_ranks[crew]=arg
				preview_level=0
		"start":
			if screen!="crew" or preview_level or not Trial.allowed(_record,crew,difficulty):return
			if _can_continue: _modal("replace")
			else: start_run()
		"confirm_start":
			if screen=="crew" and modal=="replace":start_run()
		"resume": restore()
		"retry_battle":
			if screen=="home" and modal=="" and _can_continue and _checkpoint.has("fight") and _checkpoint.voyage.stage=="battle":_modal("retry")
		"confirm_retry":_restart_encounter()
		"archive":
			screen="archive"
			cat_page=0
			cat_item=""
		"listen":
			if screen=="archive" and modal=="" and arg in album_room.KEEPER:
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
			if score.has_method("silence"):score.silence()
			muted=not muted if loudness!=0 else false
			if loudness==0: loudness=2
			update_music()
			if not muted:sound("bell",-5)
			save_settings()
		"volume":
			loudness=(loudness+1)%4
			muted=loudness==0
			if score.has_method("silence"):score.silence()
			_solo.stop()
			for voice in _voices: voice.stop()
			update_music()
			save_settings()
		"music_level","fx_level":
			if action=="music_level":music_level=(music_level+1)%4
			else:
				fx_level=(fx_level+1)%4
				if score.has_method("silence"):score.silence()
				_duck=0.
				_duck_target=0.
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
		"help","deck","pause","journal","abandon","options","owned","buffs","growth","licenses": _modal(action)
		"draw_pile","discard_pile","played_pile","removed_pile":
			if screen=="run" and v.d.stage=="battle":
				if modal in library.PILE_NAMES:
					modal=action
					overlay_page=0
				else:_modal(action)
		"shore_detail":
			if screen!="run" or not modal.is_empty() or arg<0:return
			var offers=v.event_offer(floori(arg/3.0))
			if arg%3 not in range(offers.size()):return
			var prize=offers[arg%3]
			if prize.kind=="card":
				cat_item=prize.id
				_modal("card")
			else:
				_relic_id=prize.id
				_modal("relic_detail")
		"card_detail": cat_item=v.info().options[arg].card; _modal("card")
		"my_card":
			var cards_here=library.deck_contents(self)
			if arg in range(cards_here.size()):
				cat_item=cards_here[arg]
				_modal("card")
		"relic_detail": _relic_id=arg; _modal("relic_detail")
		"port":
			port_tip=v.d.rows[int(arg/10.0)][arg%10]
			_modal("port")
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
		"choose":
			var options=v.info().options
			if arg>=0 and arg<options.size():
				var opt=options[arg]
				var gold=v.d.gold
				var health=v.d.hp
				if opt.get("enabled",true) and v.act(opt.action,opt.get("arg",-1)):
					_choose_sound(opt,gold,health)
					if opt.action=="voy_event" and v.d.has("errand") and v.d.errand.picks.size()==3:
						var found=_record.get("shore_gifts",[])
						if not found is Array:found=[]
						for item in v.d.relics:
							if item in range(186,190) and item not in found:
								found.append(item)
								_record["shore_gifts"]=found
								save_settings()
					enter_stage()
	if screen!=prev:
		if prev=="crew":
			preview_level=0
			_solo.stop()
		_modal_stack.clear()
		_transition=t+.22
		_until=t+.2
		update_music()
	if modal!=old_modal:
		relics.dismiss(self)
		_until=t+.12
		if old_modal in ["reel","listening"] or modal=="listening":update_music()
	queue_redraw()
