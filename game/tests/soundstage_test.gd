extends SceneTree
## 音频调度的真实场景测试。所有读写驻留内存，输出只送往本进程的静音验收总线。
const Stage=preload("res://scripts/soundstage.gd")
class StageProbe extends "res://scripts/main.gd":
	var calls=[]
	var trigger=[]
	func _read(path):
		return {"muted":true} if path==SETTINGS else {}
	func _write(_path,_data):pass
	func _erase_backup():pass
	func sound(key:String,db:float=0.,rate:float=1.,pan:float=0.):
		calls.append(key)
		var lane=_voice_index
		super.sound(key,db,rate,pan)
		if key.begins_with("headhit") or key=="leviathan":
			var player=_voices[lane]
			trigger.append([key,player.playing and player.stream==_stream(key),player.pitch_scale,player.volume_db])

var app
var strict=false
var checks=0
var errors=0
var missing=[]
var missing_fields=[]
var require_fields=false
var real_calls=0
var fresh_count=0
var signatures={}
var actions=0
var turns=0
var changed=[]
var bus=-1
func _check(test:bool,label:String):
	checks+=1
	if not test:
		errors+=1
		if errors<20:printerr(label)

func _initialize():call_deferred("_run")
func _load():
	bus=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"SoundstageReview")
	AudioServer.set_bus_mute(bus,true)
	app=StageProbe.new()
	root.add_child(app)
	app.set_process(false)
	for player in app._voices+[app._music,app._old_music,app._solo,app._bed]:
		player.bus="SoundstageReview"
	app._motion=false
	app.muted=false
	app._activated=true

var selection_only=false

func _inspect(stream,key:String) -> PackedVector2Array:
	# 解码前 2.4 秒。按短窗记录响度起伏和相邻采样变化，不写入音频文件。
	var samples=PackedVector2Array()
	var voice=stream.instantiate_playback()
	voice.start(0.)
	var power=0.
	var frames=roundi(AudioServer.get_mix_rate()*.075)
	for j in 32:
		var block=voice.mix_audio(1.,frames)
		var energy=0.
		var spectral=0.
		for i in range(1,block.size(),4):
			energy+=block[i].length_squared()
			spectral+=(block[i]-block[i-1]).length_squared()
		var rms=sqrt(energy/maxi(1,block.size()/2))
		power+=rms*rms
		samples.append(Vector2(rms,sqrt(spectral/maxf(.000001,energy))))
	voice.stop()
	_check(power>.001,"silent opening "+key)
	var scale=maxf(.00001,sqrt(power/32.))
	for k in samples.size():
		samples[k]=Vector2(samples[k].x/scale,samples[k].y*3.)
	return samples

func _compare(group:String,names:Array):
	var shortest=100.
	var closest=""
	for i in names.size():
		var a=signatures[names[i]]
		for j in i:
			var b=signatures[names[j]]
			var err=0.
			for n in a.size():err+=a[n].distance_squared_to(b[n])
			var contrast=sqrt(err/a.size())
			_check(contrast>.06,"near-identical openings "+names[i]+" "+names[j])
			if contrast<shortest:
				shortest=contrast
				closest=names[i]+" / "+names[j]
	if names.size()>1:print(group,"  ",names.size()," clips. Minimum normalized envelope distance ",snappedf(shortest,.001)," for ",closest)

func _library():
	var music=["route","harbor","letter","eclipse"]
	var signs=[]
	var fields=[]
	var titles=[]
	var orders=[]
	for chapter in 3:
		var beginnings=[]
		var changes=[]
		for sea in range(chapter*2,chapter*2+2):
			for id in app.book.boss_pool(sea):
				var tracks=Stage.pair(id)
				var title=Stage.title(id)
				_check(title!="" and title not in titles,"missing theme title "+str(id))
				titles.append(title)
				_check(tracks.size()==2 and tracks[0]!=tracks[1],"phase has no contrast")
				_check(tracks[0] not in beginnings and tracks[1] not in changes,"same chapter repeat "+title)
				beginnings.append(tracks[0])
				changes.append(tracks[1])
				for member in tracks:
					if member not in music:music.append(member)
				tracks.sort()
				_check(tracks not in orders,"reversed duo "+title)
				orders.append(tracks)
				var call=app.score.call_sign(id)
				if call=="":missing.append("headhit"+str(id))
				else:
					var expected="leviathan" if id==15 else "headhit"+str(id)
					_check(call==expected and not signs.has(call),"incorrect or duplicate keeper identity "+str(id))
					if call.begins_with("headhit"):fresh_count+=1
					signs.append(call)
	_check(orders.size()==18 and music.size()==17,"core catalogue incomplete")
	if strict:
		_check(signs.size()==18 and fresh_count==17 and signs.count("leviathan")==1,"release requires 17 new signatures and one whale")
	var field_routes=[]
	for hero in 4:
		var field=Stage.field(hero)
		if field.begins_with("field"):fields.append(field)
		else:
			missing_fields.append("field"+str(hero))
			_check(field==["harbor","route","letter","eclipse"][hero],"ordinary battle missing fallback")
		_check(not field_routes.has(field),"two couriers share an ordinary battle track")
		field_routes.append(field)
	for key in music+fields+signs+["moor","storm","subsea"]:
		var stream=app._stream(key)
		_check(stream!=null,"missing audio "+key)
		if stream==null:continue
		if not selection_only:_check(stream.loop==(key not in signs),"incorrect loop "+key)
		signatures[key]=_inspect(stream,key)
	_compare("Music",music+fields)
	_compare("Ambience",["moor","storm","subsea"])
	_compare("Keeper arrivals",signs)
	_check(not strict or missing.is_empty(),"unavailable requested cues "+str(missing))
	_check(not require_fields or missing_fields.is_empty(),"optional original field files missing "+str(missing_fields))
	print("Ordinary battles ",field_routes,". Separate unreleased file diagnostic ",missing_fields)

func _current(check_live:bool=true)->Dictionary:
	var choice=Stage.pick(app)
	_check(choice.track in signatures and choice.bed in signatures,"undeclared track or ambience")
	_check(choice.gain<0 and choice.gain>=-9 and choice.bed_gain<=-10 and choice.ramp>=.25,"out-of-range mix")
	if check_live and not selection_only:
		_check(app._music_name==choice.track and app._music.stream==app._stream(choice.track),"music routing "+choice.track)
		_check(app._bed_name==choice.bed and app._bed.stream==app._stream(choice.bed),"bed routing "+choice.bed)
		_check(app._music.playing and app._bed.playing,"channel stopped unexpectedly")
	return choice

func _pages():
	app.screen="run"
	var zones=[]
	for zone in 6:
		app.v.start(zone%4,0,5+zone)
		app.v.d.chapter=1+floori(zone/2.)
		app.v._region_page()
		app.v._depart(zone)
		app.v._map_page()
		app.update_music()
		var chart=_current()
		var tag=chart.track+"/"+chart.bed
		_check(tag not in zones,"repeated seascape "+tag)
		zones.append(tag)
		app.v._make_shop()
		app.update_music()
		var cue=_current()
		var player=app._music
		app._process(.18)
		var before=app._mix
		app.v._deck_page("upgrade","shop",0,2)
		app.update_music()
		_check(_current()==cue,"workshop changed shop music")
		_check(app.v.act("voy_cancel"),"shop cancel")
		app.update_music()
		_check(_current()==cue and player==app._music and app._mix==before,"return to shop restarted track")
		app.v._letter_page()
		app.update_music()
		_check(_current().track=="letter","letter interrupted")
	for i in 3:
		app.modal="reel"
		app.reel_id=i
		app.update_music()
		var cue=_current()
		var player=app._music
		app.reel_frame+=1
		app.update_music()
		_check(_current()==cue and player==app._music and cue.track in ["letter","eclipse"],"new melody during reel")
	app.modal=""

func _encounter(hero:int,zone:int,enemy:int,elite:bool):
	app._battle_result={}
	app.screen="run"
	app.crew=hero
	app.v.start(hero,0,9415+enemy*58+hero)
	var d=app.v.d
	d.map_id=zone
	d.chapter=1+floori(zone/2.)
	d.wins=3
	# 确定性战斗夹具。用升级过的起始牌和现有信物保证能撑到第二幕，不直接指定敌人生命或阶段。
	d.relics=[1,3,9,10,16,17,19,20]
	for i in d.deck.size():d.deck[i]+="+"
	app.v._battle(enemy,elite)
	app.calls=[]
	app.trigger=[]
	app.enter_stage()

func _fields():
	for zone in 6:
		for hero in 4:
			var levels=[]
			for elite in [false,true]:
				var enemy=app.book.elite_pool(zone)[0] if elite else app.book.foe_pool(zone)[0]
				_encounter(hero,zone,enemy,elite)
				var music=_current()
				_check(music.track==Stage.field(hero) and not music.track.begins_with("boss"),"wrong field theme")
				levels.append(music.gain)
				var p=app._music
				app._play("end")
				app.update_music()
				_check(_current()==music and app._music==p,"ordinary turn broke continuity")
			_check(levels[1]>levels[0],"elite entrance lacks additional emphasis")

func _elapsed(milliseconds:int):
	# 资源解码可能占去上一帧的大部分时间。用真实经过时长，避免场景树计时器把上一帧计入等待。
	var deadline=Time.get_ticks_msec()+milliseconds
	while Time.get_ticks_msec()<deadline:await process_frame

func _guardians():
	app._motion=true
	app.hide()
	for zone in 6:
		for id in app.book.boss_pool(zone):
			_encounter(id%4,zone,id,false)
			var ingress=_current()
			var player=app._music
			var herald=app.score.call_sign(id)
			await _elapsed(235)
			_check(ingress.track==Stage.pair(id)[0],"wrong entrance "+str(id))
			if herald!="":
				_check(app.calls==[herald],"arrival must stand alone "+str(id)+" "+str(app.calls))
				_check(app.trigger.size()==1 and app.trigger[0][1],"arrival stream not playing "+str(id))
				if app.trigger.size()==1 and app.trigger[0][1]:real_calls+=1
			app.calls=[]
			for step in 110:
				var state=app.fight.view()
				if state.phase>1 or state.outcome!="":break
				var index=-1
				if state.foe_hp*2>state.foe_max:
					for i in state.hand.size():
						if app.book.card(state.hand[i]).cost<=state.energy:
							index=i
							break
				app.selected=index
				app._play("play" if index>=0 else "end")
				turns+=int(index<0)
				actions+=1
			if app.fight.s.phase!=2:
				_check(false,"did not reach a real phase change for "+str(id))
				continue
			var second=_current()
			_check(second.track==Stage.pair(id)[1] and second.track!=ingress.track,"phase routing "+str(id))
			changed.append(id)
			if not selection_only:
				_check(player==app._old_music and app._old_music.playing,"incoming theme replaced old voice abruptly")
				app._process(second.ramp*.5)
				var midpoint=app._mix
				app.update_music()
				_check(absf(midpoint-.5)<.02 and app._mix==midpoint,"repeated update reset the crossfade")
				app._process(second.ramp*.55)
				_check(not app._old_music.playing and app._music.playing,"overlap survived crossfade")
			await _elapsed(755)
			if herald!="":
				_check(app.calls.count(herald)==1 and "evolve" not in app.calls,"duplicate generic phase effect at "+str(id))
				_check(app.trigger.size()==2 and app.trigger[1][0]==herald and app.trigger[1][1],"phase stream did not play "+str(id))
				if app.trigger.size()==2 and app.trigger[1][1]:
					real_calls+=1
					_check(absf(app.trigger[1][2]-app.trigger[0][2])>.04,"phase has no recognizable speed change "+str(id))
			else:_check("evolve" in app.calls,"missing phase fallback")
	_check(changed.size()==18,"not every keeper reached phase two")
	if strict:_check(real_calls==36,"not all 36 arrivals were heard by the audio mixer")
	print("Real keeper stream starts ",real_calls,"/36. New ",fresh_count,", reused leviathan ",int(app.score.call_sign(15)=="leviathan"))

func _run():
	require_fields="--require-new-fields" in OS.get_cmdline_user_args()
	strict="--strict-audio" in OS.get_cmdline_user_args() or require_fields
	selection_only="--selection-only" in OS.get_cmdline_user_args()
	_load()
	app.hide()
	_library()
	await process_frame
	_pages()
	_fields()
	await process_frame
	await process_frame
	await _guardians()
	print("Soundstage: ",changed.size()," phase changes in ",actions," actions, ",turns," turn endings. ",checks," checks, ",errors," errors. Unavailable additions ",missing)
	app._stop_audio()
	app._sounds.clear()
	await create_timer(.20).timeout
	app.queue_free()
	await process_frame
	await process_frame
	AudioServer.remove_bus(bus)
	quit(1 if errors else 0)
