extends RefCounted
## Presentation only. Slot -1 is the courier. The delta is (health, shield).
## A turn can include a heal or a new guard after the last blow. Reconcile
## with the settled view rather than deriving damage from a monster's intent.
const Score=preload("res://scripts/score.gd")
const Pose=preload("res://scripts/combat_pose.gd")

static func _add(rows:Dictionary,slot:int,at:float,delta:Vector2i):
	if delta==Vector2i.ZERO:return
	if not rows.has(slot):rows[slot]=[]
	rows[slot].append({"at":at,"delta":delta})

static func _balance(rows:Dictionary,slot:int,at:float,total:Vector2i):
	for step in rows.get(slot,[]):
		total-=step.delta
		at=maxf(at,step.at)
	_add(rows,slot,at,total)

static func _wounds(e:Dictionary,contacts:Array)->float:
	var at=Score.FOE_HIT
	var hit_list=[]
	var actors=e.voices if not e.voices.is_empty() else [e]
	for actor in actors:
		var source=actor.target_idx if e.formation else 0
		for contact in contacts:
			if contact.source!=source:continue
			var i=contact.hit
			var beat=actor.time-e.time+Score.FOE_HIT+i*Score.FOLLOW
			var wound=beat+(.036 if Pose.cracked(actor,i) else 0.)
			at=maxf(at,wound)
			# The audio mix takes the same actor, shield and wound instants.
			e.audio_cues.received[Vector2i(source,i)]={"guard":beat,"wound":wound,"delta":contact.delta}
			_add(e.gauges,-1,beat,Vector2i(0,contact.delta.y))
			_add(e.gauges,-1,wound,Vector2i(contact.delta.x,0))
			if contact.delta.x<0:hit_list.append({"at":wound,"loss":-contact.delta.x})
	# Old fixtures only have one receipt per attacker.
	if contacts.is_empty():
		for strike in e.received:
			at=maxf(at,strike.at)
			_add(e.gauges,-1,strike.at,Vector2i(-strike.loss,0))
	elif not hit_list.is_empty():
		hit_list.sort_custom(func(a,b):return a.at<b.at)
		e.received=hit_list
		e.hero_impact=hit_list[0].at
	return at

static func prepare(e:Dictionary,old:Dictionary,new:Dictionary,contacts:Array):
	e.gauges={}
	e.audio_cues={"strikes":[],"received":{},"breaks":{}}
	var ending=e.action=="end"
	var settle=e.hit_time
	if ending:
		settle=_wounds(e,contacts)
	else:
		for contact in contacts:
			var beat=e.foe_time+mini(contact.hit,e.strikes-1)*Score.FOLLOW
			if contact.get("seal",false):beat=Score.IMPRINT
			_add(e.gauges,contact.slot,beat,Vector2i(contact.delta.x,0))
			var guard=beat-.036 if not contact.get("seal",false) and e.guard_cracked and e.foe_time>e.hit_time else beat
			_add(e.gauges,contact.slot,guard,Vector2i(0,contact.delta.y))
			e.audio_cues.strikes.append({"slot":contact.slot,"at":beat,"guard":guard,
				"delta":contact.delta,"cracked":contact.get("cracked",false),
				"through":contact.get("through",false),"seal":contact.get("seal",false)})
	var from_seal=int(new.get("seal_cue",{}).get("guard",0))
	_balance(e.gauges,-1,settle,Vector2i(e.hp,e.shield-from_seal))
	_add(e.gauges,-1,Score.IMPRINT,Vector2i(0,from_seal))
	var before=old.get("targets",[])
	var after=new.get("targets",[])
	var count=mini(before.size(),after.size())
	if ending:
		# A reflection may hit the same target as ink or the new turn's
		# delayed strike. Those land at three different instants.
		if e.ink>0:_add(e.gauges,e.ink_target,.07,Vector2i(-e.ink,0))
		var pair=e.get("pair",{})
		var ally=Vector2i.ZERO
		if not pair.is_empty():
			ally=Vector2i(pair.heal-pair.loss,-pair.shield)
			_add(e.gauges,pair.slot,Score.INTERCEPT,ally)
		for change in e.changes:
			var diff=Vector2i(change.hp,change.shield)
			var beat=change.beat
			if change.i==e.ink_target and e.ink>0 and not change.get("deferred",false):
				diff.x+=e.ink
				if diff.x<0:beat=Score.REFLECT
			if not pair.is_empty() and not change.get("deferred",false):
				if change.i==pair.slot:diff-=ally
				if diff.x<0:beat=Score.reply_beat(change.i,true)
			if diff.x==0 and diff.y!=0:beat=maxf(settle,Score.INTERCEPT) if not pair.is_empty() else settle
			_add(e.gauges,change.i,beat,diff)
	if count==0:
		var arrival=e.foe_time
		if ending and e.foe==0:arrival=settle
		_balance(e.gauges,0,arrival,Vector2i(new.foe_hp-old.foe_hp,new.foe_block-old.foe_block))
	else:
		for i in count:
			_balance(e.gauges,i,e.foe_time,Vector2i(after[i].hp-before[i].hp,after[i].block-before[i].block))
	for slot in e.gauges:
		e.gauges[slot].sort_custom(func(a,b):return a.at<b.at)

	if ending and not e.get("pair",{}).is_empty():
		e.audio_cues.falls={}
		for change in e.changes:
			if not change.down:continue
			var landing=change.beat
			for step in e.gauges.get(change.i,[]):
				if step.delta.x<0:landing=maxf(landing,step.at)
			e.audio_cues.falls[change.i]=landing

	# 多段攻击中，护甲、部件和本体可能分属三个落点。让部件的碎片和
	# 声音都等最后一次真实扣血，整组攻击的第一拍不一定会将它打碎。
	for change in e.changes:
		if not change.part or not change.down:continue
		for step in e.gauges.get(change.i,[]):
			if step.delta.x<0:change.beat=maxf(change.beat,step.at)
		e.audio_cues.breaks[change.i]=change.beat

# Sum only changes still in flight. Rapid consecutive actions can overlap.
# The input model, target selection and the save always use the live figures.
static func pending(events:Array,now:float)->Dictionary:
	var result={}
	for event in events:
		var age=now-event.time
		for slot in event.get("gauges",{}):
			for step in event.gauges[slot]:
				if step.at-age>.00001:
					result[slot]=result.get(slot,Vector2i.ZERO)+step.delta
	return result
