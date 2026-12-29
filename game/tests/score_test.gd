extends SceneTree
## 拦截宿主的 sound 调用，校验音色、动作时刻、声像和转场。不会发声或读写用户存档。
const Score=preload("res://scripts/score.gd")
const Fight=preload("res://scripts/fight.gd")
const Voyage=preload("res://scripts/voyage.gd")
const FX=preload("res://scripts/battle_fx.gd")
const Stage=preload("res://scripts/stagecraft.gd")
const Formation=preload("res://scripts/formation.gd")
var errors=0
var checks=0
var mix=Score.new()
var host
var fallbacks={}
var sources={}
var bursts=[0,0,0,0]
var simulated=0
var diff_ms=[]

class Recorder extends Node:
	var book=preload("res://scripts/book.gd").new()
	var v={"d":{"seed_value":721,"chapter":1,"map_id":0,"floor":1,
		"stage":"battle","page":{"kind":"battle","battle_seed":1453,"elite":false}}}
	var _motion=true
	var screen="run"
	var modal=""
	var start=0
	var played=[]
	func reset():
		start=Time.get_ticks_msec()
		played=[]
	func sound(key:String,db:float=0,rate:float=1,pan:float=0):
		played.append({"ms":Time.get_ticks_msec()-start,"key":key,"db":db,"rate":rate,"pan":pan})

func _check(ok:bool,reason:String):
	checks+=1
	if not ok:
		if errors<15:printerr(reason)
		errors+=1

func _initialize():call_deferred("run")

func _keys(notes:Array) -> Array:
	var out=[]
	for beat in notes:out.append(beat.key)
	return out

func _test_notes(notes:Array):
	_check(notes.size() in range(1,Score.CAP+1),"unbounded layers")
	for n in notes:
		_check(n.at>=0 and n.at<.85,"late sound")
		_check(n.db>=-19. and n.db<=-4.,"unsafe gain")
		_check(n.rate>=.75 and n.rate<1.23 and absf(n.pan)<=.45,"invalid pitch or pan")
		var sound=mix._resolve(n.key)
		_check(sound!="","unavailable sound "+n.key)
		if sound!=n.key:fallbacks[n.key]=sound
		if not sources.has(sound):
			var resource=load("res://assets/audio/"+sound+".ogg")
			_check(resource is AudioStream and resource.get_length()>0,"unreadable sound "+sound)
			sources[sound]=true

func _fixture() -> Dictionary:
	return {"hero":0,"enemy":11,"hp":38,"foe_hp":76,"turn":1,"hand":["0_00","0_01"],"foe_block":0,
		"block":0,"phase":1,"combo_count":0,"impacts":0,"outcome":""}

func _current(old:Dictionary,changes:Dictionary) -> Dictionary:
	var out=old.duplicate(true)
	out.merge(changes,true)
	return out

func _plan(old:Dictionary,changes:Dictionary,action:String="play",index:int=0) -> Array:
	var now=_current(old,changes)
	var notes=mix._notes(host,old,now,action,index)
	_test_notes(notes)
	return notes

func _sim():
	# 四位投递员各走到第三戳，音色跟着这一组邮戳走。
	for hero in 4:
		var v=Voyage.new()
		v.start(hero,1,1841+hero)
		for enemy in v.book.enemy_ids():
			var f=Fight.new()
			var elite=enemy in range(30,48)
			f.start(v.d,enemy,elite,7517+hero*47+enemy)
			var view=f.view()
			var boss=v.book.is_boss(enemy)
			_test_notes(mix._opening(view,boss,elite))
			_test_notes(mix._notes(host,view,view,"art",0))
			for i in 14:
				var prior=f.view()
				if prior.outcome!="":break
				var index=-1
				for j in prior.hand.size():
					if f.can_use(j):
						index=j
						break
				var outcome=f.play(index) if index>=0 else f.end_turn()
				_check(outcome,"combat simulation action rejected")
				if not outcome:break
				var after=f.view()
				var notes=mix._notes(host,prior,after,"play" if index>=0 else "end",index)
				_test_notes(notes)
				simulated+=1
				if after.combo_count>prior.combo_count:
					var release="parry" if "截" in after.combo else ("tide" if "潮" in after.combo else ("spirit" if "星" in after.combo else "burst"))
					if after.art_count>prior.art_count:
						release=["returning","cannon","mirror","lucky"][hero]
						_check(notes.any(func(note):return note.key==release and is_equal_approx(note.at,Score.IMPRINT)),"imprint missed its frame")
					_check(release in _keys(notes),"missing actual postmark "+release)
					bursts[hero]+=1
				if after.phase>prior.phase and after.outcome=="":
					var cue=mix.call_sign(enemy)
					_check((cue if cue!="" else "evolve") in _keys(notes),"phase transition absent")
	_check(0 not in bursts,"a hero never completed a set")
	_check(simulated>2000,"insufficient real combat coverage")

func _contacts():
	_check(Score.FIRST==FX.HIT and Score.COMBO==FX.COMBO and Score.FOE_HIT==FX.ENEMY,"contact times disagree with stage")
	_check(Score.ART_HIT==FX.TECH and Score.FOLLOW==FX.FOLLOW and Score.REFLECT==FX.COUNTER,"secondary beats disagree")
	_check(Score.CHANGE==Stage.DELAY,"phase cue no longer matches curtain")
	var a=_fixture()
	a.foe_block=8
	var sounds=_keys(_plan(a,{"foe_block":4,"impacts":1}))
	_check("parry" in sounds and not "guardbreak" in sounds and not "impact" in sounds,"partial armor damage")
	sounds=_keys(_plan(a,{"foe_block":0,"impacts":1}))
	_check(sounds.count("guardbreak")==1 and not "impact" in sounds,"shield-only break")
	sounds=_keys(_plan(a,{"foe_hp":65,"foe_block":0,"impacts":1}))
	_check(sounds.count("guardbreak")==1 and "blade" in sounds,"break and damage")
	sounds=_keys(_plan(a,{"foe_hp":40,"impacts":1}))
	_check(not "guardbreak" in sounds and not "heavy" in sounds and not "parry" in sounds,"piercing damaged shield")
	sounds=_keys(_plan(a,{"foe_hp":40,"foe_block":10,"impacts":1}))
	_check(not "guardbreak" in sounds,"enemy refreshed guard mistaken for a break")
	a.foe_block=0
	sounds=_keys(_plan(a,{"foe_hp":40,"impacts":1}))
	_check("heavy" in sounds,"heavy body hit")
	sounds=_keys(_plan(a,{"block":15}))
	_check("brace" in sounds and not "impact" in sounds and not "shield" in sounds,"raising guard must not sound like a blow")
	sounds=_keys(_plan(a,{"hand":["0_00","0_00","0_03"]}))
	_check("draw" in sounds and not "impact" in sounds,"draw-only action")
	var seq=_plan(a,{"foe_hp":46,"impacts":7})
	var hits=[]
	for n in seq:
		if n.pan>0:hits.append(n.at)
	_check(hits.size()==4,"hit count should follow visual cap")
	for i in hits.size():_check(is_equal_approx(hits[i],FX.HIT+FX.FOLLOW*i),"cadence changed")
	a.block=16
	a.foe_block=10
	var r={"kind":"slash","hits":3,"per_hit":4,"loss":0}
	sounds=_keys(_plan(a,{"block":0,"foe_block":0,"last_attack":r},"end"))
	_check("shield" in sounds and not "impact" in sounds and not "guardbreak" in sounds,"expired shields counted as break")
	r.hits=4
	r.loss=8
	r.per_hit=6
	sounds=_keys(_plan(a,{"block":0,"hp":30,"last_attack":r},"end"))
	_check("shield" in sounds and sounds.count("guardbreak")==1 and "impact" in sounds,"mixed blocked/exposed volley")
	r.interrupted=true
	r.hits=0
	r.loss=0
	sounds=_keys(_plan(a,{"last_attack":r},"end"))
	_check("interrupt" in sounds and not "impact" in sounds and not "parry" in sounds,"interrupted attack sounded harmful")
	r.interrupted=false
	r.kind="charge"
	sounds=_keys(_plan(a,{"last_attack":r},"end"))
	_check("tide" in sounds and not "impact" in sounds and not "shield" in sounds,"charge sounded like hit")
	r.ink=76
	r.ink_kill=true
	sounds=_keys(_plan(a,{"foe_hp":0,"last_attack":r,"outcome":"win"},"end"))
	_check("silt" in sounds and not "parry" in sounds and not "slash" in sounds,"ink kill caused phantom reply")
	var state=_fixture()
	sounds=_keys(_plan(state,{"combo_count":1,"combo":"纯潮邮"}))
	_check("stamp" in sounds and "tide" in sounds,"two layers of a tide set")
	for hero in 4:
		state.hero=hero
		state.hand=["%d_00"%hero]
		for pairing in [["截击","parry"],["纯刃邮","burst"],["纯星邮","spirit"],["潮邮","tide"]]:
			sounds=_keys(_plan(state,{"combo_count":1,"combo":pairing[0],"foe_hp":63,"impacts":1}))
			_check(sounds.count(pairing[1])==1,"incorrect postmark "+str(pairing)+" "+str(sounds))

func _formations():
	var patrols=0
	var fittings=0
	for zone in 6:
		for hero in 4:
			for group in 3:
				var v=Voyage.new()
				v.start(hero,1,10000+zone*52+hero*47)
				v.d.map_id=zone
				v.d.chapter=1+floori(zone*.5)
				var elite=group==1
				var enemy=[v.book.foe_pool(zone)[0],v.book.elite_pool(zone)[0],11+zone][group]
				v.d.page.formation=Formation.lineup(zone,enemy,elite)
				var f=Fight.new()
				f.start(v.d,enemy,elite,25410+hero+zone*83)
				var view=f.view()
				_check(view.targets.size()==(2 if group==0 else 3),"formation not initialized")
				# 指定次要目标，单独打碎它。战报会自动回到首领，声音必须留在原来的槽位。
				var index=1+hero%(view.targets.size()-1)
				_check(f.aim(index),"cannot select secondary slot")
				f.s.sides[index-1].hp=1
				var broke=false
				for turn in 3:
					for step in 6:
						var old=f.view()
						if old.outcome!="":break
						var i=-1
						for k in old.hand.size():
							if f.can_use(k):
								i=k
								break
						if i<0:break
						_check(f.play(i),"cannot play at selected enemy")
						var after=f.view()
						var notes=mix._notes(host,old,after,"play",i)
						_test_notes(notes)
						if after.targets[index].hp==0:
							var stamp=Score.COMBO if after.combo_count>old.combo_count else Score.FIRST
							var sample="shards" if group==2 else "fall"
							for n in notes:
								if n.key==sample and is_equal_approx(n.at,stamp+.045) and is_equal_approx(n.pan,mix._seat(index)):
									broke=true
							_check(broke,"break marker drifted after target switched")
							break
					if broke:break
					var before=f.view()
					if f.end_turn():
						var after=f.view()
						_test_notes(mix._notes(host,before,after,"end",-1))
						if after.targets[index].hp==0:break
				if broke:
					if group==2:fittings+=1
					else:patrols+=1
	_check(patrols>33 and fittings>16,"insufficient secondary kills")
	print("Formation break cues ",patrols," squad enemies, ",fittings," guardian mechanisms.")

func _group_actions():
	var old=_fixture()
	var units=[
		{"kind":"main","id":30,"hp":76,"block":14},
		{"kind":"ally","id":0,"hp":11,"block":0},
		{"kind":"ally","id":1,"hp":9,"block":0}
	]
	old.enemy=30
	old.foe_block=14
	old.targets=units
	old.target=1
	var under=units.duplicate(true)
	under[1].hp=0
	under[0].block=0
	var sound=_plan(old,{"targets":under,"foe_block":0,"target":0,"impacts":1})
	_check("fall" in _keys(sound) and not "guardbreak" in _keys(sound),"withdrawn ward was called a broken shield")
	var acts=[
		{"kind":"smash","hits":1,"per_hit":5,"loss":0,"index":0},
		{"kind":"volley","hits":2,"per_hit":5,"loss":10,"index":1},
		{"kind":"slash","hits":1,"per_hit":4,"loss":4,"index":2}
	]
	var report={"actions":acts,"loss":14,"ink":0}
	old.block=5
	var notes=_plan(old,{"hp":24,"last_attack":report},"end")
	var heard=[]
	for note in notes:
		if note.pan<0:heard.append(roundi(note.at*1000))
	_check(heard==[260,350,415,440],"squad strikes off the stage beat "+str(heard))
	old.hero=2
	report.ink=11
	report.ink_kill=true
	report.ink_target=1
	acts.remove_at(1)
	var reply=_plan(old,{"targets":under,"last_attack":report,"hp":34},"end")
	_check("silt" in _keys(reply) and "impact" in _keys(reply),"ink knockout silenced surviving attackers")
	report.actions=[{"index":2,"kind":"charge","hits":0,"per_hit":0,"healed":5,"loss":0}]
	report.ink=0
	report.ink_kill=false
	var heal=_keys(_plan(old,{"last_attack":report},"end"))
	_check("spirit" in heal and not "impact" in heal,"ally healing sounded like an attack")
	host.reset()
	mix.target(host,old)
	mix.target(host,old)
	_check(host.played.size()==1 and is_equal_approx(host.played.front().pan,mix._seat(1)),"duplicate focus sound")
	var gone=_current(old,{"targets":under})
	mix.target(host,gone)
	_check(host.played.size()==1,"defeated target acknowledged")
	var fixture=_fixture()
	mix.cue(host,fixture,_current(fixture,{"foe_hp":47}),"play",0)
	var prior=mix._waiting
	old.target=2
	mix.target(host,old)
	_check(mix._waiting==prior,"retargeting canceled in-flight damage")
	host.modal="pause"
	var before=host.played.size()
	await create_timer(.28).timeout
	_check(host.played.size()==before and mix._waiting==0,"effects escaped through pause menu")
	host.modal=""

func _check_call(call:Dictionary):
	_check(call.rate>=.75 and call.rate<=1.22 and call.db>=-19. and call.db<=-4.,"mix gain or rate exceeded")
	_check(absf(call.pan)<=.45,"excessive pan")

func _sync(sample:String,target:int):
	var key=mix._resolve(sample)
	var closest=5000
	for call in host.played:
		if call.key!=key:continue
		# 对比起声时刻，而非发给音频设备的调用时刻。不含操作系统的输出延迟。
		var heard=call.ms+roundi(Score.ATTACK_MS.get(key,15)/call.rate)
		closest=mini(closest,absi(heard-target))
	_check(closest<=64,"sync "+sample+" @"+str(target)+" mismatch "+str(host.played))
	diff_ms.append(closest)

func _timing(old:Dictionary,now:Dictionary,action:String,key:String,target:int):
	host.reset()
	mix.cue(host,old,now,action,0)
	await create_timer(.82).timeout
	_sync(key,target)
	for call in host.played:_check_call(call)
	_check(mix._waiting==0,"leftover audio")
	_check(not process_frame.is_connected(mix._drain),"idle process listener")

func _voice_level(key:String) -> float:
	var stream=load("res://assets/audio/"+key+".ogg")
	if stream==null:return -100.
	var player=stream.instantiate_playback()
	var hz=AudioServer.get_mix_rate()
	player.start(0.)
	var buf=player.mix_audio(1.,floori(hz*stream.get_length()))
	player.stop()
	var stride=roundi(hz*.005)
	var sum=0.
	var peak=0.
	var short_power=0.
	var start=-1
	var tail=0.
	var frames=[]
	for i in buf.size():
		var s=buf[i]
		var power=.5*s.length_squared()
		peak=maxf(peak,maxf(absf(s.x),absf(s.y)))
		if i>=buf.size()-stride*2:tail+=power
		sum+=power
		if (i+1)%stride==0:
			frames.append(sum/stride)
			if start<0 and frames.size()>=4:
				var hot=0
				for j in 4:hot+=int(frames[-1-j]>.0003981)
				if hot>=2:start=(frames.size()-2)*5
			sum=0.
	var window=0.
	for k in frames.size():
		window+=frames[k]
		if k>=16:window-=frames[k-16]
		short_power=maxf(short_power,window/16.)
	_check(start>=0 and absi(start-Score.ATTACK_MS[key])<=26,"onset calibration shifted "+key+" "+str(start))
	_check(peak<.995 and peak>.05,"silent or clipping arrival "+key)
	_check(tail/(stride*2)<.00032,"abrupt sample tail "+key)
	return linear_to_db(sqrt(short_power))+clampf(-5.5+Score.TRIM[key],-19.,-4.)

func _keeper_voices():
	var signs=[]
	var tells=[]
	var levels=[]
	for zone in 6:
		for enemy in host.book.boss_pool(zone):
			var old=_fixture()
			old.enemy=enemy
			var sample="leviathan" if enemy==15 else "headhit"+str(enemy)
			_check(mix.call_sign(enemy)==sample and sample not in signs,"missing or repeated voice "+str(enemy))
			signs.append(sample)
			var intro=mix._opening(old,true,false)
			_check(_keys(intro)==[sample],"double entrance "+str(enemy))
			_check(Score.ATTACK_MS.has(sample) and Score.TRIM.has(sample),"unmeasured arrival "+str(enemy))
			if mix.call_sign(enemy)==sample:levels.append(_voice_level(sample))
			var hit={"last_attack":{"kind":"slash","hits":2,"per_hit":7,"loss":14,"reflected":0},"hp":24}
			var attack=_plan(old,hit,"end")
			var tell=Score.WINDUP[enemy]
			_check(tell not in tells and _keys(attack).has(tell[0]),"attack identity "+str(enemy))
			_check(not sample in _keys(attack),"full theme repeated on attack "+str(enemy))
			tells.append(tell)
			hit.phase=2
			var shift=_plan(old,hit,"end")
			_check(_keys(shift).count(sample)==1 and not "evolve" in _keys(shift),"phase stacked "+str(enemy))
			_check(shift.back().at>=Score.CHANGE and not is_equal_approx(shift.back().rate,1.),"unmarked transformation "+str(enemy))
	_check(signs.size()==18 and tells.size()==18 and levels.size()==18,"incomplete keeper cues")
	if not levels.is_empty():
		_check(levels.max()-levels.min()<7.0,"arrival transients too uneven")
		print("Keeper entrances, calibrated 80 ms range ",snappedf(levels.min(),.1)," to ",snappedf(levels.max(),.1)," dBFS before master and dynamic ducking.")

func _timed_checks():
	var old=_fixture()
	var now=_current(old,{"foe_hp":62,"impacts":3})
	await _timing(old,now,"play","blade",160)
	_sync("impact",225)
	_sync("slash",290)
	var right=false
	for call in host.played:
		if call.key=="blade" and call.pan>0:right=true
	_check(right,"missing right enemy impact")
	now.combo_count=1
	now.combo="刃邮"
	await _timing(old,now,"play","burst",240)
	await _timing(old,now,"art","blade",220)
	now.last_attack={"kind":"dragon","hits":4,"loss":14,"per_hit":6,"reflected":8}
	now.phase=2
	now.hp-=14
	await _timing(old,now,"end","impact",260)
	_sync("slash",500)
	var marker=mix.call_sign(old.enemy)
	_sync(marker if marker!="" else "evolve",566)
	var left=false
	for call in host.played:
		if call.key=="impact" and call.pan<0:left=true
	_check(left,"missing left hero impact")
	old.hero=2
	old.hand=["2_00"]
	now=_current(old,{"combo":"星邮","combo_count":1})
	await _timing(old,now,"play","stamp",165)
	_sync("spirit",240)
	print("Targeted transient differences in milliseconds ",diff_ms)

func _transitions():
	# 真实次序是进入奖励页，随后同帧收到战斗胜利。短途与守门人共用这一流程。
	for enemy in [0,30,11,101,111]:
		var old=_fixture()
		old.enemy=enemy
		var boss=host.book.is_boss(enemy)
		host.v.d.stage="battle"
		host.v.d.page={"kind":"battle","battle_seed":14530+enemy,"elite":enemy==30}
		host.reset()
		mix.begin(host,old)
		var opened=mix._waiting
		mix.begin(host,old)
		_check(mix._waiting==opened,"duplicate opening")
		await create_timer(.34).timeout
		var sign_key=mix.call_sign(enemy)
		if sign_key!="":
			_check(_keys(host.played)==[sign_key],"boss sound was masked or not heard")
		else:_check(mix._resolve("draw") in _keys(host.played),"no opening draw")
		if enemy==11:
			# Same seed, same page. Resuming has no second entrance. Explicit restart has exactly one.
			host.reset()
			mix.reset_board()
			await create_timer(.16).timeout
			_check(host.played.is_empty() and mix._waiting==0,"restoring a hand played an entrance")
			mix.begin(host,old)
			mix.begin(host,old)
			await create_timer(.28).timeout
			_check(_keys(host.played)==[sign_key],"same-seed retry lost or doubled its call")
		var now=_current(old,{"foe_hp":0,"impacts":1,"outcome":"win"})
		mix.cue(host,old,now,"play",0)
		# 最短战报停留为 260ms，奖励页应与最后一击分开核对。
		await create_timer(.26).timeout
		host.v.d.stage="choice"
		host.v.d.page={"kind":"card"}
		host.reset()
		mix.transition(host,"card",0)
		mix.transition(host,"win",0)
		mix.transition(host,"win",0)
		mix.transition(host,"card",0)
		await create_timer(.32).timeout
		var played=_keys(host.played)
		_check(played.count("victory")==int(boss),"victory played outside boss reward")
		if boss:_check(played==["victory"],"boss reward collision or stale battle effect "+str(played))
		else:_check(mix._resolve("draw") in played,"ordinary reward missing")
	for kind in ["region","relic","shop","card","letter","bounty","talent","drift","event"]:
		host.v.d.page={"kind":kind}
		_test_notes(mix._pages(kind,0))
		host.reset()
		mix.transition(host,kind,0)
		mix.transition(host,kind,0)
		await create_timer(.31).timeout
		_check(host.played.size() in [1,2],"page cue missing or repeated "+kind+" "+str(host.played))

func _cancel_and_pressure():
	host.v.d.stage="battle"
	host.v.d.page={"kind":"battle","battle_seed":8812}
	var old=_fixture()
	var now=_current(old,{"foe_hp":36,"impacts":4,"combo_count":1,"combo":"刃邮"})
	host._motion=false
	host.reset()
	mix.cue(host,old,now,"play",0)
	_check(host.played.size() in [1,2] and mix._waiting==0,"low-motion hit was delayed")
	_check(mix._resolve("burst") in _keys(host.played),"low-motion postmark was muted")
	host._motion=true
	host.reset()
	for i in 42:
		mix.cue(host,old,now,"play",0)
		_check(mix._waiting<=Score.CAP,"pending beats not capped")
	host.screen="home"
	var before=host.played.size()
	await create_timer(.12).timeout
	_check(host.played.size()==before and mix._waiting==0,"stale sounds after leaving battle")
	host.screen="run"
	mix.cue(host,old,now,"play",0)
	before=host.played.size()
	host.v.d.page.battle_seed=8813
	await create_timer(.53).timeout
	_check(host.played.size()==before and mix._waiting==0,"stale sounds after changing encounter")
	host.reset()
	for i in 9:
		mix.cue(host,old,_current(old,{"foe_hp":58,"impacts":4,"plays":i}),"play",0)
		await create_timer(.145).timeout
	await create_timer(.36).timeout
	_check(host.played.size()>=9 and host.played.size()<23,"rapid fire main accents lost or decorations piled up: "+str(host.played.size()))
	var last={}
	for call in host.played:
		_check_call(call)
		_check(call.ms-last.get(call.key,-1000)>=31,"same source doubled")
		last[call.key]=call.ms
	_check(mix._waiting==0 and not process_frame.is_connected(mix._drain),"pending cue leak")

func run():
	host=Recorder.new()
	root.add_child(host)
	await process_frame
	_sim()
	_contacts()
	_keeper_voices()
	_formations()
	await process_frame
	await process_frame
	await _group_actions()
	await _timed_checks()
	await _transitions()
	await _cancel_and_pressure()
	print("Score ",checks," checks, ",errors," errors, ",simulated," fight actions, ",bursts," postmark completions, ",sources.size()," sources. Fallbacks ",fallbacks)
	host.queue_free()
	await process_frame
	quit(1 if errors>0 else 0)
