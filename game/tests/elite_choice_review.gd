extends "res://tests/difficulty_panel.gd"
## godot --headless --path game --script res://tests/elite_choice_review.gd -- report=<file>
## Join the four couriers at the same visible decisions in the rank-four
## panel. Restore both forks, including the route RNG, through Voyage.load_data.
## Never transfer rewards or choices between the two journeys.
const RANK=4
const STARTS=[157,126,141,111]

func _record(v)->Dictionary:
	var d=v.d
	return {"hp":d.hp,"limit":d.max_hp,"gold":d.gold,"tickets":d.ticket,
		"deck":d.deck.duplicate(),"relics":d.relics.duplicate(),"mail":d.mail_id}

func _options(p)->Dictionary:
	var options={}
	if p.kind!="map":return options
	for o in p.options:
		if not o.enabled or o.kind not in ["fight","elite"]:continue
		if not options.has(o.kind) or (options[o.kind].detour and not o.detour):options[o.kind]=o
	return options

func _play_fight(v,pilot)->Dictionary:
	var p=v.info()
	var f=MeasuredFight.new()
	f.start(v.d,p.enemy,p.elite,p.battle_seed)
	pilot.embark(v.d)
	var b=_fight(pilot,f,v.d,"")
	if b.is_empty() or not v.finish_battle(f.view()):return _fail("unresolved encounter")
	b.erase("measure")
	b["used"]={}
	for id in f.cards:b.used[id]=f.cards[id].get("plays",0)
	if b.elite:
		b["orders"]=[]
		for t in f.turns:
			if t.has("elite_force"):b.orders.append([t.turn,t.pattern,t.elite_force,t.loss])
	b["formation"]=p.get("formation",[p.enemy])
	b["deal"]=p.battle_seed
	return b

func _advance_with(v,pick:Dictionary,logbook:Array)->bool:
	if pick.is_empty():return false
	logbook.append([v.d.chapter,v.d.floor+1,pick.action,pick.arg,pick.label])
	return v.act(pick.action,pick.arg)

func _fork(hero:int,start:int)->Dictionary:
	var v=Voyage.new()
	v.start(hero,RANK,start)
	var pilot=Pilot.new(hero,"","plan")
	var logbook=[]
	for step in 80:
		var p=v.info()
		if v.d.stage=="ending" or v.d.chapter>1:break
		if v.d.stage=="battle":
			var b=_play_fight(v,pilot)
			if b.is_empty():return {}
			logbook.append([b.chapter,b.station,b.name,b.actions])
			continue
		var visible=_options(p)
		if visible.has_all(["fight","elite"]):
			return {"state":v.save_data(),"prefix":logbook,"suggested":pilot.pick(v.d,p).label}
		if not _advance_with(v,pilot.pick(v.d,p),logbook):return _fail("blocked before the fork")
	return _fail("no reachable pair before the first keeper")

func _branch(saved:Dictionary,kind:String)->Dictionary:
	var v=Voyage.new()
	if not v.load_data(saved) or v.save_data()!=saved:return _fail("save did not round-trip")
	var pilot=Pilot.new(saved.hero,"","plan")
	var choice=_options(v.info()).get(kind,{})
	if choice.is_empty():return _fail("branch unavailable")
	var row={"node":choice.label,"detour":choice.detour,"path":[],"fights":[],"cleared":false}
	if not _advance_with(v,choice,row.path):return _fail("branch denied")
	return _finish_chapter(v,pilot,row,kind,saved.floor)

func _finish_chapter(v,pilot,row:Dictionary,kind:String,floor_at:int)->Dictionary:
	for step in 80:
		if v.d.stage=="ending" or v.d.chapter!=1:return _fail("premature end")
		var p=v.info()
		if v.d.stage=="battle":
			var initial=_record(v)
			var b=_play_fight(v,pilot)
			if b.is_empty():return {}
			row.fights.append(b)
			if row.fights.size()==1:
				if b.elite!=(kind=="elite") or b.boss:return _fail("wrong first opponent")
				row.battle_end=_record(v)
			if b.boss:row.entry=initial
			if b.boss or not b.won:
				row.cleared=b.boss and b.won
				row.exit=_record(v)
				return row
			continue
		if not row.has("rewarded") and v.d.floor>floor_at:
			row.rewarded=_record(v)
			row.rewards=row.path.slice(1)
			if row.has("declined"):
				var skipped=row.declined.rewarded
				if skipped.gold!=row.rewarded.gold+8 or skipped.hp!=row.rewarded.hp or skipped.relics!=row.rewarded.relics:
					return _fail("declining the upgrade changed more than the card and coins")
				if row.rewarded.deck!=skipped.deck+[row.card]:return _fail("wrong reward card")
		var choice=pilot.pick(v.d,p)
		# At a crossing the upgrade is the sole direct prize. Repeat from
		# the award page, after the *same* win, and take eight coins instead.
		if kind=="elite" and row.fights[0].formation.size()==3 and v.d.floor==floor_at and p.kind=="card" and choice.action=="voy_card":
			var saved=v.save_data()
			var alt=Voyage.new()
			if not alt.load_data(saved) or alt.save_data()!=saved:return _fail("reward save changed")
			var other=row.duplicate(true)
			var skip=alt.info().options.filter(func(o):return o.action=="voy_skip" and o.enabled)
			if skip.size()!=1 or not _advance_with(alt,skip[0],other.path):return _fail("cannot decline card")
			row.card=choice.card
			row.declined=_finish_chapter(alt,Pilot.new(saved.hero,"","plan"),other,"decline",floor_at)
			if row.declined.is_empty() or v.save_data()!=saved:return _fail("alternate contaminated reward")
		if not _advance_with(v,choice,row.path):return _fail("blocked after the fork")
	return _fail("action limit")

func _pair(hero:int,start:int)->Dictionary:
	cursor="%d/%d/%d/%s"%[hero,RANK,start,assigned(start)]
	var fork=_fork(hero,start)
	if fork.is_empty():return {}
	var d=fork.state
	if d.rules!=7 or d.difficulty!=RANK or d.floor==0:return _fail("unexpected course or elite at first station")
	var copy=d.duplicate(true)
	var row={"hero":hero,"rank":RANK,"rules":d.rules,"seed":start,"sea":assigned(start),
		"chapter":d.chapter,"station":d.floor+1,"prefix":fork.prefix,"suggested":fork.suggested,
		"hp":d.hp,"gold":d.gold,"deck":d.deck,"relics":d.relics,"mail":d.mail_id,"tickets":d.ticket}
	for kind in ["fight","elite"]:
		var b=_branch(d,kind)
		if b.is_empty():return {}
		if d!=copy:return _fail("branch mutated the common save")
		row[kind]=b
	if row.fight.fights[0].deal!=row.elite.fights[0].deal:return _fail("different encounter seed")
	# Classify the fork only after both battles have played.
	row.crossing=row.elite.fights[0].formation.size()==3
	if row.fight.has("entry") and row.elite.has("entry") and row.fight.fights.back().id!=row.elite.fights.back().id:
		return _fail("keeper mismatch")
	if row.crossing:
		if row.fight.fights[0].formation.size()!=2 or row.elite.fights[0].formation.size()!=3:
			return _fail("wrong team sizes")
		if row.elite.fights[0].won and not row.elite.has("declined"):return _fail("no upgrade control")
	print(cursor," at ",row.station," | ordinary ",row.fight.fights[0].name," -> ",row.fight.fights.back().name," ",row.fight.cleared,
		" | elite ",row.elite.fights[0].name," -> ",row.elite.fights.back().name," ",row.elite.cleared)
	return row

func _initialize():
	args["effects"]=true
	for start in STARTS:
		for hero in 4:
			var row=_pair(hero,start)
			if not row.is_empty():records.append(row)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("report="):
			var out=FileAccess.open(arg.trim_prefix("report="),FileAccess.WRITE)
			if out:out.store_string(JSON.stringify(records))
			else:_fail("cannot write report")
		else:_fail("unknown option")
	print("Elite comparison ",records.size()," pairs, ",errors," errors")
	quit(1 if errors or records.size()!=STARTS.size()*4 else 0)
