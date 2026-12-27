extends SceneTree
## 音频调度的真实场景测试。所有读写驻留内存，输出只送往本进程的静音验收总线。
const Stage=preload("res://scripts/soundstage.gd")
const Meter=preload("res://tests/sound_bus.gd")
const Route=preload("res://tests/seal_stage_route.gd")
const ROSTER=preload("res://scripts/foundation.gd").KEEPER_ORDER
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
var real_calls=0
var fresh_count=0
var signatures={}
var actions=0
var turns=0
var changed=[]
var meter=Meter.new()
var loops=0
var seam_max=0.
var seam_name=""
func _check(test:bool,label:String):
	checks+=1
	if not test:
		errors+=1
		if errors<20:printerr(label)

func _initialize():call_deferred("_run")
func _load():
	meter.open(_check)
	app=StageProbe.new()
	root.add_child(app)
	app.set_process(false)
	meter.route(app)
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

func _loop(stream,key:String):
	# 在引擎混音速率下跨过真实接缝。允许乐句短暂留白，但不能在循环后停住。
	var hz=AudioServer.get_mix_rate()
	var duration=stream.get_length()
	_check(stream.loop and duration>2.4,"not a loopable cue "+key)
	if not stream.loop or duration<=2.4:return
	var voice=stream.instantiate_playback()
	voice.start(duration-.2)
	var buf=voice.mix_audio(1.,roundi(.75*hz))
	var before=0.
	var after=0.
	var join=0.
	var near=0.
	for i in range(1,buf.size()):
		var time=i/hz-.2
		var v=buf[i]
		var step=maxf(absf(v.x-buf[i-1].x),absf(v.y-buf[i-1].y))
		if absf(time)<.006:join=maxf(join,step)
		elif absf(time)<.1:near=maxf(near,step)
		if time<0.:before+=v.length_squared()
		else:after+=v.length_squared()
	_check(voice.is_playing() and voice.get_loop_count()==1,"decoder did not wrap "+key)
	_check(absf(voice.get_playback_position()-.55)<.04,"decoder skipped a beat "+key)
	_check(before>.001 and after>.001,"silent end or restart "+key)
	_check(join<.35 and join<maxf(.09,near*3.),"sample jump at loop "+key+" "+str(join))
	if join>seam_max:
		seam_max=join
		seam_name=key
	voice.stop()
	loops+=1

func _library():
	var music=["route","harbor","letter","eclipse","boss112"]
	var signs=[]
	var titles=[]
	var orders=[]
	var beginnings=[]
	var changes=[]
	for chapter in 3:
		for sea in range(chapter*2,chapter*2+2):
			for id in app.book.boss_pool(sea):
				var tracks=Stage.pair(id)
				var title=Stage.title(id)
				_check(title!="" and title not in titles,"missing theme title "+str(id))
				titles.append(title)
				_check(tracks.size()==2 and tracks[0]!=tracks[1],"phase has no contrast")
				if tracks.size()!=2:continue
				_check(tracks[0]=="boss"+str(id),"wrong opening assignment "+str(id))
				_check(tracks[0] not in beginnings and tracks[1] not in changes,"shared theme within an act "+title)
				_check(id in ROSTER and tracks[1]!="boss112","last theme leaked "+str(id))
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
	_check(orders.size()==18 and beginnings.size()==18 and changes.size()==18,"incomplete keeper catalogue")
	for id in ROSTER:
		var cue="boss"+str(id)
		_check(beginnings.count(cue)==1 and changes.count(cue)==1,"both acts need each keeper track exactly once: "+cue)
	_check(Stage.pair(112).is_empty() and not Stage.title(112).is_empty(),"private closing track")
	if strict:
		_check(signs.size()==18 and fresh_count==17 and signs.count("leviathan")==1,"release requires 17 new signatures and one whale")
	var field_routes=[]
	for hero in 4:
		var field=Stage.field(hero)
		_check(field=="field"+str(hero) and field not in music,"missing original field cue "+str(hero))
		_check(not field_routes.has(field),"two couriers share an ordinary battle track")
		field_routes.append(field)
		if field not in music:music.append(field)
	_check(music.size()==27,"expected 4 navigation, 4 field, 18 keeper and 1 closing cue")
	var decoded=[]
	for key in music+signs+["moor","storm","subsea"]:
		var stream=app._stream(key)
		_check(stream!=null,"missing audio "+key)
		if stream==null:continue
		_check(stream.loop==(key not in signs),"incorrect loop "+key)
		if not selection_only and key not in signs:_loop(stream,key)
		signatures[key]=_inspect(stream,key)
		if key in music:decoded.append(key)
	_compare("Music",decoded)
	_compare("Ambience",["moor","storm","subsea"])
	_compare("Keeper arrivals",signs)
	_check(not strict or missing.is_empty(),"unavailable requested cues "+str(missing))
	if not selection_only:
		_check(loops==30,"missing decoded loops")
		print("Loop checks ",loops,". Largest adjacent change ",snappedf(seam_max,.0001)," on ",seam_name)
	print("Ordinary battles ",field_routes)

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
	# Three starter-deck fixtures need a different shuffle to survive to the actual change of music.
	var offset={108:45,16:24,109:2}.get(enemy,0)
	app.v.start(hero,0,9415+enemy*58+hero+offset)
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

# These keepers now defeat the old left-to-right attack probe before
# the transition. Fixed legal plays include defence, arts and targeting.
# Read the actual encounter and never set monster hp or phase in an audio test.
const HEAVY_ROUTES={
	101:"aa1a.b.aaa2.cc1b.3a.be1b.",
	106:"b.aba.bb1A.a.2aba.d.ba1.cf.2a.",
	14:">ab.bab.ea.bab.bc.cab.ab.cac.bc.abc.",
	107:"aab2.ecac3.2aab.eadacd2.3dacab.",
	15:">aa2.abb3.2fccad.2baac.3bbaaac.2eeccca.bcc3c.2fbadda.ba2cc.2ada.",
	108:"ba.d2c.b3a.2da.c2c.ba.2bb.a2b.2aa.c2c.",
	109:"dca1.aba2.baa.caa.dda.bc1b.3ddb.adb.",
	16:">edeb2d.2baa.2cac.2cbd.2cb.2dda.2dce.a2.aa.",
	110:"eba1.cba.2acb.bba1.acb.2daa.ab1.bab.",
	111:"d2abc.b2bbad.3ebdebd.2babaa.cd3dacc.aacd.2caabcd.bbcd3.2cabdb."
}

func _go(action:String,index:int=-1):
	app.t=maxf(app.t+.3,app._until+.02)
	app.act(action,index)

func _album():
	# Walk every publicly selectable side. An invalid action must not
	# expose a title, a recording or a new entry from the last chapter.
	var room=app.album_room
	_check(room.KEEPER==ROSTER and room.NOTES.size()==18 and not room.NOTES.has(112),"album roster")
	app.screen="archive"
	app.modal=""
	app._modal_stack.clear()
	app.update_music()
	var record=app._record.duplicate(true)
	_go("listen",112)
	_check(app.modal=="" and room.keeper!=112 and _current().track=="letter","private album entry opened")
	if app.modal!="":_go("back")
	_go("listen",ROSTER[0])
	for id in ROSTER:
		_check(app.modal=="listening" and room.keeper==id and room.side==0,"album navigation")
		for side in 2:
			_go("album_phase",side)
			_check(_current().track==Stage.pair(id)[side] and app._music_name!="boss112","wrong album stream")
		_go("album_phase",2)
		_check(room.side==1 and room.keeper==id and room.NOTES.has(id),"invalid third side")
		_go("album_step",1)
	_check(room.keeper==ROSTER[0] and room.side==0,"album did not wrap")
	_go("back")
	_check(app.modal=="" and _current().track=="letter" and app._record==record,"album changed progression or track")

func _ramp(seconds:float):
	# Advance the game's actual fade against elapsed audio time. Use the
	# exact last fraction, so a midpoint assertion is independent of FPS.
	var start=Time.get_ticks_usec()
	var advanced=0.
	while advanced<seconds:
		await process_frame
		var elapsed=minf(seconds,(Time.get_ticks_usec()-start)*.000001)
		app._process(elapsed-advanced)
		advanced=elapsed
		meter.sample()

func _controls():
	# _album walks 36 entries without real-time delays. Its stacked UI
	# clicks are not part of this field entrance. Drain before measuring.
	app._stop_audio()
	await _elapsed(225)
	app._motion=false
	app.loudness=3
	app.music_level=3
	app.fx_level=3
	_encounter(0,0,0,false)
	meter.begin("low-motion field")
	app.sound("bell",-5.)
	await _ramp(.8)
	meter.finish([Meter.MUSIC,Meter.BED,Meter.FOLEY,Meter.MIX])
	var player=app._music
	var handle=player.get_stream_playback()
	var pos=player.get_playback_position()
	var gain=player.volume_db
	var seconds=app.sailing_seconds
	_go("pause")
	meter.begin("pause")
	await _ramp(.28)
	_check(app.modal=="pause" and seconds==app.sailing_seconds,"pause advanced the run")
	_check(player==app._music and handle==player.get_stream_playback() and player.get_playback_position()>pos,"pause restarted or halted the track")
	_check(absf(gain-player.volume_db-4.)<.05,"pause did not attenuate music by 4 dB")
	meter.finish([Meter.MUSIC,Meter.MIX])
	_go("back")
	meter.begin("resume")
	await _ramp(.25)
	_check(app.modal=="" and handle==app._music.get_stream_playback() and absf(gain-player.volume_db)<.05,"resume did not restore the same cue")
	meter.finish([Meter.MUSIC,Meter.MIX])
	_go("music_level")
	_check(app.music_level==0 and not app._music.playing and not app._old_music.playing,"zero music left a voice")
	await _elapsed(215)
	meter.begin("effects only")
	app.sound("woodbell",-4.)
	await _ramp(.34)
	meter.finish([Meter.FOLEY,Meter.BED,Meter.MIX],[Meter.MUSIC])
	_go("music_level")
	_go("fx_level")
	_check(app.fx_level==0 and app._music.playing,"effects toggle stopped music")
	meter.begin("settle after toggles")
	await _ramp(.86)
	meter.finish([Meter.MUSIC,Meter.MIX])
	meter.begin("music only")
	var index=app._voice_index
	app.sound("bell",-4.)
	await _ramp(.3)
	_check(index==app._voice_index,"muted cue occupied a player")
	meter.finish([Meter.MUSIC,Meter.MIX],[Meter.FOLEY,Meter.BED])
	_go("sound")
	_check(app.muted and app._music_name=="" and app._bed_name=="","master mute did not release streams")
	await _elapsed(240)
	meter.begin("muted")
	await _ramp(.25)
	meter.finish([],[Meter.FOLEY,Meter.MUSIC,Meter.BED,Meter.MIX])
	_go("sound")
	for control in ["music_level","fx_level","fx_level"]:_go(control)
	app.loudness=2
	app.update_music()
	_check(not app.muted and app.fx_level==2 and app.music_level==2 and _current().track==Stage.field(0),"sound controls did not restore")

func _last_encounter():
	# Restore real, replayable hands. No synthetic phase assignments.
	var entry=Route.opening()
	if entry.is_empty():
		_check(false,"missing closing voyage")
		return
	app._motion=false
	app._modal_stack.clear()
	app.modal=""
	app.screen="run"
	app.crew=0
	app.difficulty=5
	app._record.merge(entry.record,true)
	app._record.rank_clears={"0":4}
	app.v=app.make_voyage()
	app.fight=app.make_fight()
	_check(app.v.load_data(entry.voyage),"closing save rejected")
	app.enter_stage()
	for index in [1,0,0]:_go("choose",index)
	if app.v.d.stage!="battle":
		_check(false,"last encounter did not start")
		return
	var music=app._music
	var handle=music.get_stream_playback()
	var gains=[]
	var beds=[]
	var seen=[]
	var seconds=-1.
	for turn in Route.MOVES.size():
		var phase=app.fight.s.phase
		if phase not in seen:
			seen.append(phase)
			var cue=_current()
			_check(cue.track=="boss112" and cue.bed=="subsea","closing theme or bed changed")
			_check(app._music==music and handle==music.get_stream_playback(),"restarted closing theme")
			gains.append(cue.gain)
			beds.append(cue.bed_gain)
			meter.begin("closing phase "+str(phase))
			await _ramp(.73 if phase==1 else .32)
			meter.finish([Meter.MUSIC,Meter.MIX])
			_check(music.get_playback_position()>seconds,"closing position did not advance")
			seconds=music.get_playback_position()
			# A cold battle restore must also select the right live cue.
			var state=app.fight.save_data()
			var restored=app.make_fight()
			if not restored.load_data(state):
				_check(false,"battle restore failed")
				return
			app.fight=restored
			app.update_music()
			_check(handle==music.get_stream_playback() and _current()==cue,"restored phase lost its cue")
		for ch in Route.MOVES[turn]:
			var before=app.fight.s.total_played
			if ch in "123":
				app._play("art",int(ch)-1)
				_check(app.fight.s.art_used,"unavailable art in closing route")
			else:
				app.selected="abcdefghij".find(ch)
				app._play("play")
				_check(app.fight.s.total_played==before+1,"unavailable card in closing route")
		if turn<Route.MOVES.size()-1:app._play("end")
	_check(seen==[1,2,3] and app.fight.s.outcome=="win","not all closing phases played")
	_check(gains.size()==3 and gains[0]<gains[1] and gains[1]<gains[2],"closing music did not come forward")
	_check(beds.size()==3 and beds[0]>beds[1] and beds[1]>beds[2],"closing water depth did not change")
	_check(app._music==music and handle==music.get_stream_playback(),"victory interrupted the last action")

func _guardians():
	app._motion=true
	app.hide()
	for zone in 6:
		for id in app.book.boss_pool(zone):
			_encounter(id%4,zone,id,false)
			var ingress=_current()
			var player=app._music
			var herald=app.score.call_sign(id)
			meter.begin("entrance "+str(id))
			await _ramp(ingress.ramp)
			meter.finish([Meter.MUSIC,Meter.FOLEY,Meter.MIX])
			_check(ingress.track==Stage.pair(id)[0],"wrong entrance "+str(id))
			if herald!="":
				_check(app.calls==[herald],"arrival must stand alone "+str(id)+" "+str(app.calls))
				_check(app.trigger.size()==1 and app.trigger[0][1],"arrival stream not playing "+str(id))
				if app.trigger.size()==1 and app.trigger[0][1]:real_calls+=1
			app.calls=[]
			meter.begin("transition "+str(id))
			for step in 110:
				var state=app.fight.view()
				if state.phase>1 or state.outcome!="":break
				if HEAVY_ROUTES.has(id):
					var guide=HEAVY_ROUTES[id]
					if step>=guide.length():break
					var key=guide[step]
					if key==".":app._play("end")
					elif key in "0<>":_check(app.fight.aim("0<>".find(key)),"guardian target")
					elif key in "123":app._play("art",int(key)-1)
					else:
						app.selected="abcdefghij".find(key.to_lower())
						app._play("play" if key==key.to_lower() else "mail")
					turns+=int(key==".")
					actions+=1
					continue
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
				await _ramp(second.ramp*.5)
				var midpoint=app._mix
				app.update_music()
				_check(absf(midpoint-.5)<.02 and app._mix==midpoint,"repeated update reset the crossfade")
				await _ramp(second.ramp*.55)
				_check(not app._old_music.playing and app._music.playing,"overlap survived crossfade")
			else:await _ramp(.755)
			meter.finish([Meter.MUSIC,Meter.FOLEY,Meter.MIX])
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
	strict="--strict-audio" in OS.get_cmdline_user_args() or "--require-new-fields" in OS.get_cmdline_user_args()
	selection_only="--selection-only" in OS.get_cmdline_user_args()
	_load()
	app.hide()
	_library()
	await process_frame
	_pages()
	_fields()
	_album()
	await process_frame
	await process_frame
	if not selection_only:await _controls()
	await _guardians()
	if not selection_only:await _last_encounter()
	meter.report()
	print("Soundstage: ",changed.size()," phase changes in ",actions," actions, ",turns," turn endings. ",checks," checks, ",errors," errors. Unavailable additions ",missing)
	app._stop_audio()
	app._sounds.clear()
	await create_timer(.20).timeout
	app.queue_free()
	await process_frame
	await process_frame
	meter.close()
	quit(1 if errors else 0)
