extends RefCounted
## Convert resolved actions into tracks on the posed figures. Weapon light
## owns the 3D pass. Only debris use 2D paint.
const Score=preload("res://scripts/score.gd")
const Rig=preload("res://scripts/combat_pose.gd")
const BLADE=Color("#fff3ca")
const BRASS=Color("#ffce62")
const WATER=Color("#7cfff2")
const VIOLET=Color("#e4b0ff")
const FLAME=Color("#ff5836")
const MILK=Color("#fffbef")
const FROST=Color("#9be7ff")
const INK=Color("#40306f")
const HERO_TONES=[Color("#ff6c38"),Color("#41e4e5"),Color("#bc70ff"),Color("#ffb329")]
const HIT=Score.FIRST
const COMBO=Score.COMBO
const TECH=Score.ART_HIT
const ENEMY=Score.FOE_HIT
const FOLLOW=Score.FOLLOW
const COUNTER=Score.REFLECT
const Cases=preload("res://scripts/guild_skin.gd")
const Hardware=preload("res://scripts/impact_art.gd")
const Stroke=preload("res://scripts/stroke_form.gd")
var _halo:GradientTexture2D
var _props={}

# A short, damped displacement of the cast. Timings follow resolved contacts,
# including the later swings of a squad. The table and controls stay still.
static func _jolt(elapsed:float,force:float,direction:float)->Vector2:
	if elapsed<0. or elapsed>=.16:return Vector2.ZERO
	var amount=force*exp(-21.*elapsed)*(1.-smoothstep(.08,.16,elapsed))
	return Vector2(direction*sin(elapsed*95.+.41),-.50*sin(elapsed*132.+.19))*amount

func kick(p,events:Array)->Vector2:
	if not p._motion or events.is_empty():return Vector2.ZERO
	var shift=Vector2.ZERO
	for i in range(events.size()-1,maxi(-1,events.size()-4),-1):
		var e=events[i]
		var age=p.t-e.time
		if age<0. or age>.99:continue
		if e.action=="end":
			for strike in e.received:
				shift+=_jolt(age-strike.at,clampf(1.8+strike.loss*.09,1.8,4.1),-1.)
			for voice in e.voices if not e.voices.is_empty() else [e]:
				if voice.hits>0 and voice.loss==0:
					shift+=_jolt(age-(voice.time-e.time)-ENEMY,1.35,-1.)
			if e.get("pair",{}).get("loss",0)>0:shift+=_jolt(age-Score.INTERCEPT,1.6,-1.)
			if e.reply>0:
				for actor in e.voices if not e.voices.is_empty() else [e]:
					if actor.reply>0:shift+=_jolt(age-(actor.time-e.time)-actor.counter_time,2.2,1.)
			if e.ink>0:shift+=_jolt(age-.07,1.2,1.)
		elif e.attack:
			if e.get("seal_cue",{}).get("target",-1)>=0:shift+=_jolt(age-Score.IMPRINT,3.25,1.)
			var force=3.7 if e.chain or e.art else (2.35 if e.foe<0 else 1.65)
			for j in e.strikes:
				shift+=_jolt(age-e.foe_time-j*FOLLOW,force if j==0 else 1.45,1.)
			if e.get("guard_cracked",false):shift+=_jolt(age-e.hit_time,1.9,1.)
	return shift.limit_length(3.25)

func prepare(e:Dictionary,old:Dictionary,new:Dictionary)->void:
	var finishing=e.action=="end"
	var report=new.get("last_attack",{}) if finishing else {}
	e.hazard=report.get("hazard",{})
	# A fallen courier or a defeated leader is not a successful counter.
	if not e.hazard.is_empty() and not e.hazard.landed and (new.foe_hp<=0 or new.outcome!=""):e.hazard={}
	e.on_wound=not e.hazard.is_empty() and old.get("threat",{}).get("wound",false)
	e.hero=int(old.get("hero",0))
	e.kind=str(report.get("kind",old.get("attack_kind","slash")))
	e.pattern=str(old.get("pattern",""))
	e.enemy=int(old.enemy)
	e.base=int(old.get("base_enemy",old.enemy))
	e.attack_phase=int(old.get("phase",1))
	e.unleashed=e.attack_phase>1
	e.pierced=int(report.get("pierced",0))
	e.guard=int(old.block)+int(old.get("cut",0))
	e.cut=int(old.get("cut",0))
	e.counter_time=COUNTER
	e.art=e.action=="art"
	e.watch=e.action=="play" and Stroke.lantern(e.get("played",""))
	e.stance_out=int(new.get("stance",-1))
	e.luck=int(new.get("luck",0))
	e.won=bool(new.get("win_bet",false))
	e.deposit=int(new.get("cargo",0))-int(old.get("cargo",0))
	e.seed_change=int(new.get("dream",0))-int(old.get("dream",0))
	e.follows=maxi(0,int(new.get("flashes",0))-int(old.get("flashes",0)))
	e.rings=maxi(0,int(new.get("chimes",0))-int(old.get("chimes",0)))
	e.formation=old.get("has_squad",false)
	e.chain=e.action=="play" and (int(new.get("combo_count",0))>int(old.get("combo_count",0)) or not str(e.combo).is_empty())
	e.attack=e.foe<0 or e.shell<0
	e.strikes=clampi(int(new.get("impacts",0))-int(old.get("impacts",0)),1,Stroke.limit(e.get("played","")))
	e.reply=int(report.get("reflected",0))
	e.ink=int(report.get("ink",0))
	e.loss=int(report.get("loss",maxi(0,-e.hp)))
	e.interrupted=report.get("interrupted",false)
	e.ink_kill=report.get("ink_kill",false)
	e.hits=clampi(int(report.get("hits",old.get("hits",1))),0,4)
	e.power=int(report.get("per_hit",old.get("per_hit",0)))
	e.hit_time=HIT
	if e.chain:e.hit_time=COMBO
	elif e.art:e.hit_time=TECH
	elif finishing:e.hit_time=ENEMY
	e.foe_time=e.hit_time
	if finishing:
		e.hits=e.hits if e.power>0 and not e.interrupted else 0
		if e.reply>0:e.foe_time=COUNTER
		elif e.ink>0:e.foe_time=.07
		elif e.foe<0:e.foe_time=COUNTER
		if e.ink_kill and report.get("actions",[]).is_empty():e.hit_time=e.foe_time
	_target_cues(e,old,new,report)
	e.form=clampi(e.get("branch",0),0,2) if e.art else Stroke.form(e.get("played",""))
	if e.action=="play":
		var action=Stroke.PAGE.get(str(e.get("played","")).trim_suffix("+"),[])
		if not action.is_empty():
			e.posture=action[0]
			e.load_time=action[2]
			e.pressure=action[3]
	e.hero_impact=e.hit_time
	e.received=[]
	if finishing:
		e.in_flight={}
		for voice in e.voices if not e.voices.is_empty() else [e]:
			var slot=voice.target_idx if e.formation else 0
			var source=old.targets[slot] if slot<old.get("targets",[]).size() else old
			var seal={"id":voice.enemy,"pattern":voice.pattern,
				"intent":source.get("intent",""),"attack_kind":voice.kind,
				"heal":source.get("heal",0),"recipient":source.get("recipient",-1),
				"hits":voice.hits,"per_hit":voice.power,
				"until":voice.time+ENEMY+maxi(0,voice.hits-1)*FOLLOW}
			# 蓄势仍在上一轮。只给主敌保留同一招的印章和拆招标记。
			if slot==0 and not old.get("threat",{}).is_empty():
				seal.threat=old.threat.duplicate(true)
			e.in_flight[slot]=seal
			if not e.voices.is_empty():voice.in_flight={slot:seal}
		# Accumulate only *reported* losses. Re-running damage arithmetic here
		# would misreport after-hit shields, healing and debt from relics.
		var total=0
		var touched=false
		for voice in e.voices if not e.voices.is_empty() else [e]:
			var offset=voice.time-e.time
			var when=offset+Rig.first_wound(voice)
			if voice.hits>0 and not touched:
				e.hero_impact=when
				touched=true
			if voice.loss>0:
				if not total:e.hero_impact=when
				total+=voice.loss
				e.received.append({"at":when,"loss":voice.loss})
		if total!=-e.hp:e.received.clear()
	e.guard_cracked=false
	if e.action!="end" and e.shell<0:
		var guard_left=new.foe_block
		if e.target_idx<new.get("targets",[]).size():guard_left=new.targets[e.target_idx].block
		e.guard_cracked=guard_left==0
		if e.guard_cracked and e.foe<0:
			e.foe_time+=.036
			for change in e.changes:
				if change.i==e.target_idx:change.beat=e.foe_time

func _target_cues(e:Dictionary,old:Dictionary,new:Dictionary,report:Dictionary):
	# Slots never move, even when a kill changes the automatic selection.
	e.target_idx=int(old.get("target",0))
	e.ink_target=int(report.get("ink_target",e.target_idx))
	e.changes=[]
	# Receipts, not predictions. The ally might already have fallen to ink
	# or a counter by the time the second member releases its attack.
	e.pair={}
	for order in report.get("actions",[]):
		if not order.has("crossfire") and not order.has("backstitch"):continue
		var side=order.get("crossfire",order.get("backstitch",{}))
		var target=side.source if side.get("snapped",false) else side.front
		e.pair={"slot":target,"loss":side.hp,"shield":side.shield,"down":side.down,
			"heal":order.get("healed",0),"counter":Score.reply_beat(target,true)}
	var due=report.get("deferred_hit",{})
	e.deferred_target=due.get("index",-1)
	e.deferred_at=Score.NEXT_HIT
	var before=old.get("targets",[])
	var after=new.get("targets",[])
	for i in mini(before.size(),after.size()):
		var loss=int(after[i].hp)-int(before[i].hp)
		var guard=int(after[i].block)-int(before[i].block)
		if e.target_idx==i:
			e.foe=loss
			e.shell=guard
		if e.deferred_target==i:loss+=due.loss
		if loss==0 and guard==0:continue
		var down=before[i].alive and not after[i].alive and e.deferred_target!=i
		var impact=e.hit_time
		if e.action=="end":
			impact=.07 if i==e.ink_target and e.ink>0 else COUNTER
			if loss>0:
				for j in report.get("actions",[]).size():
					if report.actions[j].get("recipient",-1)==i:
						impact=Score.order_beat(report.actions[j],j)
						break
			if not e.pair.is_empty():
				if i==e.pair.slot and (e.pair.down or e.pair.heal>0 or e.pair.loss+e.pair.shield>0):
					impact=Score.INTERCEPT
				elif impact==COUNTER:impact=Score.reply_beat(i,true)
		e.changes.append({"i":i,"hp":loss,"shield":guard,"down":down,
			"part":before[i].kind=="part","beat":impact})
	if e.deferred_target>=0:
		if before.is_empty() and e.foe+due.loss!=0:
			e.changes.append({"i":0,"hp":e.foe+due.loss,"shield":0,"down":false,"part":false,
				"beat":.07 if e.ink>0 else COUNTER})
		var part=e.deferred_target<before.size() and before[e.deferred_target].kind=="part"
		e.changes.append({"i":e.deferred_target,"hp":-due.loss,"shield":0,"down":due.down,
			"part":part,"beat":Score.NEXT_HIT,"deferred":true})
	if not before.is_empty():
		e.attack=e.foe<0 or e.shell<0
		for change in e.changes:
			if change.hp<0:e.attack=true
	var voices=[]
	if e.action=="end" and before.size()>1:
		var guard=e.guard
		var cut=e.cut
		for order in report.get("actions",[]):
			var voice=e.duplicate(false)
			voice.target_idx=int(order.index)
			var offset=Score.order_beat(order,voices.size())-ENEMY
			voice.time=e.time+offset
			voice.enemy=int(order.id)
			voice.formation=before[1].kind!="part"
			voice.kind=order.kind
			voice.interrupted=order.interrupted
			voice.power=int(order.per_hit)
			voice.hits=clampi(int(order.hits),0,4) if order.per_hit>0 and not order.interrupted else 0
			voice.loss=int(order.loss)
			voice.pierced=int(order.get("pierced",0))
			voice.guard=guard
			voice.cut=cut
			voice.counter_time=Score.reply_beat(voice.target_idx,not e.pair.is_empty())-offset
			if e.pair.get("slot",-1)==voice.target_idx and e.pair.loss+e.pair.shield>0:
				voice.partner_impact=Score.INTERCEPT-offset
			for key in ["crossfire","backstitch"]:
				if order.has(key):voice[key]=order[key]
			voice.deferred_at=Score.NEXT_HIT-offset
			if voice.target_idx!=e.deferred_target:voice.deferred_target=-1
			# Piercing reaches the courier directly and leaves that much
			# more armour for the next member. Only Fight decides the bypass.
			guard=maxi(0,guard-voice.hits*voice.power+voice.pierced)
			cut=maxi(0,cut-voice.hits*voice.power)
			voice.reply=int(order.reflected)
			voice.foe=-voice.reply
			voice.ink=0
			voice.ink_kill=false
			voice.hit_time=ENEMY
			voice.foe_time=voice.counter_time if voice.reply>0 else ENEMY
			voice.healed=int(order.get("healed",0))
			voice.recipient=int(order.get("recipient",-1))
			if order.index!=0:
				var before_order=before[order.index]
				voice.pattern="guard" if str(before_order.intent).begins_with("援盾") else ""
				voice.seed_change=0
				voice.unleashed=false
			voices.append(voice)
	e.voices=voices

func cue_for(e:Dictionary,index:int)->Dictionary:
	if e.action=="end":
		for voice in e.voices:
			if voice.target_idx==index:return voice
		return {}
	if e.target_idx==index:return e
	for change in e.changes:
		if change.i==index and (change.hp<0 or change.shield<0):return e
	return {}

func falling(e:Dictionary,age:float,index:int)->bool:
	for change in e.changes:
		if change.i==index and change.down and age<change.beat+.095:return true
	return false

func _shatter(p,point:Vector2,t:float,seed_value:int):
	var u=t/.4
	if u<0 or u>1:return
	var k=(1.0-u)*(1.0-u)
	_flash(p,point,u,BRASS,1.0)
	for i in 12:
		var axis=Vector2.from_angle(i*2.3999+seed_value)
		var direction=axis.rotated(3.3*u)
		var start=point+axis*(9+_fall(u)*(34+11*(i%5)))+Vector2(0,59*u*u)
		var length=(6.0+1.8*(i%4))*k
		_triangle(p,start+direction*length,start+direction.orthogonal()*.52*length,start-direction*length,_a(BRASS if i%3 else MILK,k))
	_ring(p,point,14+_fall(u)*59,BRASS,k,3)

func paint_targeted(p,e:Dictionary,t:float,player:Vector2,foe:Vector2,aim,poses:Dictionary={}):
	if t<0 or t>1.15:return
	foe=poses.get("target",{}).get("body",foe)
	player=poses.get("player",{}).get("heart",player)
	for change in e.changes:
		if change.part and change.down:
			_shatter(p,aim.destination(change.i,foe),t-change.beat-Score.SHATTER_DELAY,change.i)

# A track describes one resolved contact. All points live in board space
# and run oldest to newest. These are real rig sockets, never an icon path.
static func _track(e:Dictionary,style:String,unit:Dictionary,target:Vector2,index:int,age:float,at:float,hit:int,enemy_side:bool)->Dictionary:
	var alt=enemy_side and Rig.secondary_socket(e.kind,hit,e.enemy)
	var tip=Rig.socket(unit,e.kind,hit) if enemy_side else unit.tip
	var source=unit.body if enemy_side else unit.heart
	var grip=source.lerp(tip,.64) if enemy_side else unit.grip
	var critical=e.art
	var weight=(1.16 if critical or e.chain else 1.)*e.get("pressure",1.)
	if enemy_side:
		if e.interrupted:weight=0.
		elif e.formation and index>0:weight=.76
		elif e.unleashed:weight=1.16
	var points=unit.get("alt_points" if alt else "points",PackedVector2Array([tip]))
	return {"style":style,"hero":e.hero,"enemy":e.enemy,"index":index,
		"source":source,"grip":grip,"tip":tip,"target":target,"points":points,
		"card_id":"" if enemy_side else str(e.get("played","")),"chain":not enemy_side and e.chain,
		"phase":int(e.get("attack_phase",2 if e.unleashed else 1)),
		"part_mask":int(unit.get("broken",0)) if enemy_side else 0,
		"follows":e.get("follows",0),"rings":e.get("rings",0),
		"deposit":e.get("deposit",0),"seed_change":e.get("seed_change",0),
		"age":age,"u":clampf(age/at,0.,1.),"impact":age-at,"weight":weight,
		"guarded":false,"enemy_side":enemy_side,"hit":hit,"critical":critical,"broken":false,
		"contact_kind":Stroke.contact(e.enemy,e.kind,e.pattern) if enemy_side else style,
		"melee":enemy_side and unit.get("melee",false),"reach":unit.get("reach",0.) if enemy_side else 0.,
		"form":e.get("form",0),"pattern":e.pattern if enemy_side else "",
		"posture":e.get("posture",""),"strokes":e.hits if enemy_side else e.strikes,
		"interrupted":enemy_side and e.interrupted,"unleashed":e.unleashed}

static func _outgoing(result:Array,e:Dictionary,age:float,unit:Dictionary,destination:Vector2):
	var index=e.target_idx
	if e.attack:
		for hit in e.strikes:
			var start=hit*FOLLOW
			if age<start or age>start+e.foe_time+.46:continue
			var line=_track(e,Stroke.HERO[e.hero],unit,destination,index,age-start,e.foe_time,hit,false)
			line.guarded=e.foe==0 and e.shell<0
			line.broken=e.guard_cracked and hit==0
			if hit%2==1 and e.hero==0 and e.form!=2:line.form=1 if e.form==0 else 0
			result.append(line)
	if age>e.hit_time+.46:return
	if e.hp>0:
		result.append(_track(e,"heal",unit,unit.heart,index,age,e.hit_time,0,false))
	if e.shield>0:
		var after=.036 if e.attack else (.069 if e.art else 0.)
		result.append(_track(e,"ward",unit,unit.guard,index,age,e.hit_time+after,0,false))
	if e.watch and unit.has("lamp"):
		var lamp=_track(e,"charge",unit,unit.lamp,index,age,e.hit_time,0,false)
		lamp.tip=unit.lamp
		lamp.grip=unit.hook
		lamp.points=unit.get("lamp_points",PackedVector2Array([unit.lamp]))
		lamp.weight=.45
		result.append(lamp)
	elif not e.attack and e.shield<=0 and e.hp<=0:
		result.append(_track(e,"charge",unit,unit.tip,index,age,e.hit_time,0,false))

static func _hazard(line:Dictionary,e:Dictionary,player:Dictionary,index:int):
	# The attacking leader owns one impression, even on a three-hit move.
	# A blocked first hit can still precede a wound from a later stroke.
	if index!=0 or e.get("hazard",{}).is_empty():return
	line.hazard=e.hazard
	if e.hazard.kind in ["lock","burn"]:return
	line.home=player.heart
	line.sole=Vector2(player.body.x,player.get("ground",554.))
	line.hazard_at=Rig.first_wound(e) if e.on_wound and e.hazard.landed else line.age-line.impact

static func _through(result:Array,e:Dictionary,age:float,unit:Dictionary,player:Dictionary,aim):
	var shot=e.crossfire
	var first=ENEMY-(Score.THROUGH-Score.INTERCEPT if shot.spill>0 else 0.)
	var contact=shot.hp+shot.shield>0
	var front=aim.destination(shot.front,unit.body)
	if contact and age<=first+.46:
		# Even a fully blocked volley still strikes the first unit.
		var lead=_track(e,"crossfire",unit,front,e.target_idx,age,first,0,true)
		lead.guarded=shot.hp==0
		lead.broken=shot.shield>0 and shot.hp>0
		lead.terminal=shot.spill==0
		result.append(lead)
	if shot.spill<=0 or (contact and age<first):return
	var blocked=Rig.stopped(e,0)
	var split=Rig.cracked(e,0)
	var beat=ENEMY+(.036 if split else 0.)
	if age>beat+.46:return
	var step=first if contact else 0.
	var line=_track(e,"crossfire",unit,player.guard if blocked else player.heart,
		e.target_idx,age-step,beat-step,0,true)
	if contact:
		line.tip=front
		line.source=front
		line.weight*=.82
		line.remainder=true
	line.guarded=blocked
	line.broken=split
	line.terminal=true
	result.append(line)

static func _incoming(result:Array,e:Dictionary,age:float,unit:Dictionary,player:Dictionary,aim):
	if age<0. or unit.is_empty():return
	var index=e.target_idx if e.formation else 0
	if e.has("crossfire"):
		_through(result,e,age,unit,player,aim)
	elif e.has("backstitch"):
		var snapped=e.backstitch.snapped
		var landing=unit.body if snapped else aim.destination(e.backstitch.front,unit.body)
		var silk=_track(e,"backstitch",unit,landing,index,age,ENEMY,0,true)
		silk.snapped=snapped
		silk.recovered=e.get("healed",0)
		silk.guarded=snapped and e.backstitch.hp==0
		result.append(silk)
	elif e.hits<=0 and age<=ENEMY+.46:
		var order=e.in_flight.get(index,{}) if e.has("in_flight") else {}
		var action="charge"
		var target=unit.body
		if e.get("healed",0)>0 and e.get("recipient",-1)>=0:
			action="heal"
			target=aim.destination(e.recipient,target)
		elif "守位" in order.get("intent","") or e.kind=="parry":
			action="ward"
		var rest=_track(e,action,unit,target,index,age,ENEMY,0,true)
		_hazard(rest,e,player,index)
		result.append(rest)
	for hit in (0 if e.has("crossfire") else e.hits):
		var elapsed=age-hit*FOLLOW
		var blocked=Rig.stopped(e,hit)
		var split=Rig.cracked(e,hit)
		var beat=ENEMY+(.036 if split else 0.)
		if elapsed<0. or elapsed>beat+.46:continue
		var target=player.guard if blocked else player.heart
		var line=_track(e,Stroke.visitor(e.kind,e.pattern),unit,target,index,elapsed,beat,hit,true)
		line.guarded=blocked
		line.broken=split
		if hit==0:_hazard(line,e,player,index)
		line.form=2 if e.kind=="pierce" or e.pattern in ["dive","spring","jaw"] else hit%2
		result.append(line)
	if e.reply>0:
		var at=e.get("counter_time",COUNTER)
		if age>=at-.16 and age<=at+.46:
			result.append(_track(e,"counter",player,unit.body,index,age-at+.16,.16,0,false))

func tracks(p,events:Array,aim,poses:Dictionary)->Array:
	var result=[]
	if not p._motion or events.is_empty() or poses.is_empty():return result
	var player=poses.player
	for i in range(maxi(0,events.size()-3),events.size()):
		var e=events[i]
		var age=p.t-e.time
		if age<0. or age>1.12:continue
		var target=aim.destination(e.target_idx,poses.target.body)
		if e.action!="end":
			_outgoing(result,e,age,player,target)
			continue
		if e.ink>0 and age<=.53:
			var ink_at=aim.destination(e.ink_target,poses.target.body)
			result.append(_track(e,"dot",player,ink_at,e.ink_target,age,.07,0,false))
		if e.ink_kill and e.voices.is_empty():continue
		for actor in e.voices if not e.voices.is_empty() else [e]:
			var source=poses.target
			if e.formation:source=aim.slots[actor.target_idx].get("pose",{}).get("target",{})
			_incoming(result,actor,p.t-actor.time,source,player,aim)
		if e.deferred_target>=0 and age>=Score.NEXT_HIT-.16 and age<Score.NEXT_HIT+.45:
			var spot=aim.destination(e.deferred_target,poses.target.body)
			var wake=["blade","wave","dot","brush"][e.hero]
			result.append(_track(e,wake,player,spot,e.deferred_target,age-Score.NEXT_HIT+.16,.16,0,false))
		if e.seed_change<0 and age>=COUNTER-.16 and age<=COUNTER+.46:
			result.append(_track(e,"dot",player,target,e.target_idx,age-COUNTER+.16,.16,0,false))
	return result

func _u(value:float)->float:
	return clampf(value,0,1)

func _fall(t:float)->float:
	return 1.0-pow(1.0-_u(t),3)

func _rise(t:float)->float:
	return _u(t)*_u(t)*(3.0-2.0*_u(t))

func _pulse(t:float)->float:
	return sin(_u(t)*PI)

func _parabola(a:Vector2,b:Vector2,u:float,height:float)->Vector2:
	return a.lerp(b,u)+Vector2(0,-4*height*u*(1-u))

func pose(e:Dictionary,t:float,tall:bool)->Array:
	# Also used by offscreen timing probes. UI poses are evaluated by the same
	# model, with residuals from the previous strike when rapid play overlaps.
	return [Rig.player_travel(e.hero,Rig.courier_beat(e,t),tall),
		Rig.enemy_travel(e.enemy,Rig.visitor_beat(e,t),tall)]

func _a(c:Color,k:float)->Color:
	return Color(c,_u(k)*c.a)

func _light(p,at:Vector2,r:float,c:Color,amount:float)->void:
	if r<.7 or amount<=.002:return
	if _halo==null:
		var ramp=Gradient.new()
		ramp.offsets=PackedFloat32Array([0,.17,.46,.77,1])
		ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.89),Color(1,1,1,.42),Color(1,1,1,.097),Color(1,1,1,0)])
		_halo=GradientTexture2D.new()
		_halo.width=128
		_halo.height=128
		_halo.fill=GradientTexture2D.FILL_RADIAL
		_halo.fill_from=Vector2(.5,.5)
		_halo.fill_to=Vector2(.5,0)
		_halo.gradient=ramp
	p.draw_texture_rect(_halo,Rect2(at-Vector2.ONE*r,Vector2.ONE*r*2),false,_a(c,amount))

func _spark(p,at:Vector2,r:float,c:Color,angle:float=0.0)->void:
	if r<.9:return
	var axis=Vector2.from_angle(angle)
	var n=axis.orthogonal()
	p.line(at-axis*r,at+axis*r,c,maxf(1,r*.16))
	p.line(at-n*r*.72,at+n*r*.72,c,maxf(1,r*.16))
	p.dot(at,r*.21,c)

func _ray(p,a:Vector2,b:Vector2,c:Color,width:float,k:float)->void:
	if k<=0 or width<=.05 or a.distance_squared_to(b)<.45:return
	p.line(a,b,_a(c,k*.16),width*2.1)
	p.line(a,b,_a(c,k*.81),width)
	p.line(a,b,_a(MILK,k),maxf(width*.24,1.2))

func _triangle(p,a:Vector2,b:Vector2,c:Vector2,col:Color)->void:
	if absf((b-a).cross(c-a))>.42:p.poly(PackedVector2Array([a,b,c]),col)

func _ring(p,at:Vector2,r:float,col:Color,alpha:float,width:float=3.0)->void:
	if r<1 or alpha<.005:return
	p.draw_arc(at,r,0,TAU,42,_a(col,alpha),maxf(.9,width),true)

func _petal(p,at:Vector2,axis:Vector2,length:float,radius:float,base:Color,face:Color,k:float)->void:
	if radius<.4 or length<1.2 or k<.01:return
	var cross=axis.orthogonal()*radius
	var mid=at+axis*length*.55
	var tip=at+axis*length
	_triangle(p,at,mid+cross,tip,_a(base,k))
	_triangle(p,at,mid-cross,tip,_a(face,k))
	p.line(at,tip,_a(MILK,k*.77),1.1)

func _particles(p,at:Vector2,t:float,c:Color,amount:int,scale:float=1.0,water:bool=false)->void:
	if t<0 or t>1:return
	var fade=(1.0-t)*(1.0-t*.3)
	var u=_fall(t)
	for j in amount:
		var angle=j*2.39996+.7
		var dir=Vector2.from_angle(angle)
		if water:dir.y=-absf(dir.y)-.04
		var reach=scale*(43.0+fposmod(float(j)*79.31,117.0))
		var point=at+dir*reach*u+Vector2(0,118*t*t-64*t)
		var col=MILK if j%3==0 else c
		if j%4==1:_spark(p,point,(5+j%8)*fade,_a(col,fade),angle+t)
		elif j%4==2:p.dot(point,(3.3+j%5)*fade,_a(col,fade))
		else:p.line(point-dir*(.4+22*fade),point,_a(col,fade),maxf(1,fade*(2+j%6)))

func _flash(p,at:Vector2,t:float,c:Color,power:float=1.0)->void:
	if t<0 or t>1:return
	var k=1.0-t
	_light(p,at,139*power,c,k*k*.85)
	_ring(p,at,22+91*_fall(t)*power,c,k*k*.87,k*8)
	_spark(p,at,87*k*k*power,_a(MILK,k),-.19)

func _edge(p,at:Vector2,t:float,c:Color,angle:float,size:float)->void:
	if t<0 or t>1:return
	var k=1-t
	var along=Vector2.from_angle(angle)
	var normal=along.orthogonal()
	var a=at-along*size*(.32+.68*_fall(t))
	var b=at+along*size*(1.2-.27*t)
	var tip=at+normal*29*k
	_triangle(p,a,b,tip,_a(c,k*.90))
	_triangle(p,a,b,at-normal*12*k,_a(c,k*.72))
	_ray(p,a,b,c,7*k,k)

func _sweep(p,at:Vector2,r:float,u:float,phase:float,arc:float,c:Color,power:float,alpha:float)->void:
	if u<0 or u>1.35 or r<2:return
	var q=clampf(u,0,1)
	for j in 13:
		var v=q-(j+1)/13.0*.60
		if v<0:break
		var a=at+Vector2.from_angle(phase+v*arc)*r
		var b=at+Vector2.from_angle(phase+(v+.60/13.0)*arc)*r
		var curve=sin((j+1)/14.0*PI)
		_ray(p,a,b,c,power*(.15+.85*curve),alpha*(1-j/14.0))

func _prop(p,key:String,at:Vector2,angle:float,size:float,k:float,projection:float=1.0)->void:
	if size<1.2 or k<.015:return
	if not _props.has(key):
		var body=""
		match key:
			"lotus":
				body="""
				<defs><linearGradient id="blush" x2=".3" y2="1">
				<stop stop-color="#fff8ff"/><stop offset=".21" stop-color="#f8c7fa"/>
				<stop offset=".51" stop-color="#cc78ed"/><stop offset=".81" stop-color="#7151b0"/><stop offset="1" stop-color="#1b2346"/>
				</linearGradient></defs>
				<path d="M72 138C15 116 21 79 40 53Q61 31 72 5Q84 31 103 54C124 78 129 116 72 138Z" fill="url(#blush)" stroke="#512765" stroke-width="3.6"/>
				<path d="M72 133C69 107 38 71 72 12Q61 61 83 87T72 133Z" fill="#ffe4ff" opacity=".68"/>
				<path d="M72 137Q8 99 61 42M72 137Q129 92 90 50M72 137Q102 87 80 37" stroke="#fbe5ff" stroke-width="2.4" opacity=".69" fill="none"/>
				<path d="M72 131Q63 83 71 52M71 139Q88 87 113 76" fill="none" stroke="#94edf1" stroke-width="2.6"/>
				"""
			"coin":body=Cases._coin()
			"fish":body=_fish()
			"feather","letter":body=Hardware.plate(key)
		var image=Image.new()
		var svg='<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" stroke-linecap="round" stroke-linejoin="round">'
		var drawing=Cases.COMMON+body
		if image.load_svg_from_string(svg+drawing+'</svg>',2.0)!=OK:return
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_props[key]=ImageTexture.create_from_image(image)
	var extent=Vector2(size*projection,size)
	p.draw_set_transform(p.offset+at*p.zoom,angle,Vector2.ONE*p.zoom)
	p.draw_texture_rect(_props[key],Rect2(-extent*.5,extent),false,_a(Color.WHITE,k))
	p.draw_set_transform(p.offset,0,Vector2.ONE*p.zoom)

func _lotus(p,at:Vector2,r:float,turn:float,k:float)->void:
	if k<.035 or r<2:return
	_light(p,at,r*1.62,VIOLET,k*.71)
	for ring in 2:
		for j in 8:
			var angle=turn+j*PI*.25+ring*PI*.125
			var axis=Vector2.from_angle(angle)
			var length=r*(1.02-ring*.36)
			_prop(p,"lotus",at+axis*length*.461,angle+PI*.5,length,k*(.86+ring*.13))
			var f=at+axis*length
			p.dot(f,r*.031,_a(MILK,k))
	_ring(p,at,r*.27,BRASS,k*.73,1.8)
	p.dot(at,r*.20,_a(INK,k))
	p.dot(at,r*.105,_a(WATER,k))
	_spark(p,at,r*.36,_a(MILK,k),turn)

func _coin(p,at:Vector2,r:float,turn:float,k:float)->void:
	if r<1 or k<.01:return
	var axis=Vector2.from_angle(turn*.23)
	var ratio=.13+.87*absf(cos(turn))
	var side=at+axis*(r*.17*sin(turn))
	_light(p,at,r*2.4,BRASS,k*.56)
	_prop(p,"coin",side,turn*.23,r*2,k*.75,ratio)
	_prop(p,"coin",at,turn*.23,r*2,k,ratio)
	if ratio>.45:
		_spark(p,at+axis*r*ratio*.59-axis.orthogonal()*r*.54,r*.46,_a(MILK,k))

func _ward(p,at:Vector2,t:float,c:Color,rupture:bool=false)->void:
	if t<0 or t>1:return
	var k=1-t
	var center=at+Vector2(83,0)
	var reach=58+43*_fall(t*2.2)
	var stroke=_a(c,k)
	_light(p,center,reach*1.45,c,k*.61)
	for j in 7:
		var phase=-1.34+j*.384
		var a=at+Vector2.from_angle(phase)*reach*1.37
		var b=at+Vector2.from_angle(phase+.356)*reach*1.37
		var tip=at+Vector2.from_angle(phase+.177)*reach*1.075
		var offset=Vector2.ZERO
		if rupture:
			offset=Vector2.from_angle(phase+PI)*(29+79*absf(sin(j*57.3)))*_fall(t)
			offset.y+=112*t*t
		_triangle(p,a+offset,b+offset,tip+offset,_a(c,k*.63))
		p.line(a+offset,b+offset,_a(MILK,k),3.7)
		p.line(a+offset,tip+offset,stroke,2.0)
	if not rupture:p.draw_arc(at,reach*1.18,-1.25,1.25,28,stroke,4*k+1,true)
	else:_particles(p,center,t,c,14,.92)

static func _fish()->String:
	return """
	<path d="M7 70Q34 30 75 44L102 61 132 32 126 72 136 104 101 85Q52 125 7 70Z" fill="url(#honey)" stroke="#5b2516" stroke-width="4"/>
	<path d="M21 56Q39 40 69 49Q50 55 55 73Q40 69 21 56ZM45 92Q66 76 60 100L84 89 86 105 96 82" fill="#d46f21"/>
	<path d="M37 51Q53 70 37 89M73 59Q80 71 65 79M87 64Q99 74 80 81M108 73L126 48M111 74L124 94" fill="none" stroke="#883615" stroke-width="3"/>
	<circle cx="27" cy="67" r="7" fill="#502316"/><circle cx="24" cy="65" r="2.8" fill="#fff9bd"/>
	"""
