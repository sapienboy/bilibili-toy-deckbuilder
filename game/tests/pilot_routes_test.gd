extends "res://tests/difficulty_panel.gd"
## The pilot chooses an icon before it knows the encounter. The sampler
## groups journeys only by assigned seas and never by battle outcomes.
var checks=0

func check(ok:bool,why:String):
	checks+=1
	if not ok:_fail(why)

func _starts():
	var chart={}
	var seeds=stratified()
	check(seeds.size()==32,"not enough independent seeds")
	for serial in seeds:
		check(seeds.count(serial)==1,"seed repeated")
		var route=assigned(serial)
		chart[route]=chart.get(route,0)+1
		for hero in 4:
			var v=Voyage.new()
			v.start(hero,hero+1,serial)
			var page=v.info()
			check(page.options.size()==1 and page.options[0].arg==int(route[0]),"different opening assignment by hero")
	for route in SEAS:check(chart.get(route)==4,"unbalanced sampling "+route)

func _blind():
	# Change the hidden encounter while keeping the chart icons fixed.
	# Both the minimal public state and the noisy copy must choose alike.
	for style in ["plan","basic","rush","random"]:
		for hero in 4:
			var p=Pilot.new(hero,"",style)
			for life in [43,86]:
				for icons in [["fight","elite"],["event","fight"],["camp","shop"],["event","elite"]]:
					var d={"hp":life,"max_hp":90,"gold":62,"chapter":1}
					var page={"kind":"map","options":[]}
					for i in 2:
						page.options.append({"action":"voy_node","arg":i,"enabled":true,"kind":icons[i]})
					var chosen=p.pick(d,page).arg
					for i in 2:
						var noisy=page.duplicate(true)
						noisy.options[i].merge({"formation":[30,1,2],"enemy":30,"dock":1,"bounty":3,
							"label":"托运","event":71,"desc":"获得90邮贝和信物"})
						d.map_id=3-i
						check(p.pick(d,noisy).arg==chosen,"used undiscovered details")
			var page={"kind":"region","options":[{"action":"voy_region","arg":1,"enabled":true}]}
			check(p.pick({"hp":35,"max_hp":40},page).arg==1,"forced a historical sea")

func _clock(foe:int,hero:int,deck:Array):
	var v=Voyage.new()
	v.start(hero,1,111)
	var d=v.save_data()
	d.chapter=2
	d.map_id=3
	d.deck=deck
	var f=Fight.new()
	f.start(d,foe,false,111)
	d.page={"elite":false}
	var pilot=Pilot.new(hero,"","plan")
	pilot.embark(d)
	return [f,pilot]

func _timing():
	# Five-card booklets isolate each public clock cue. No aid is added
	# to a voyage. Break the indicated part only in this microtest.
	for part in [1,2]:
		var deck=["0_00","0_00","0_01","0_01","0_02"]
		if part==1:deck=["0_00","0_00","0_01","0_06","0_06"]
		var pair=_clock(14,0,deck)
		var f=pair[0]
		var p=pair[1]
		check(p._target(f.view())==part,"ignored deck pace")
		f._damage(f.s.sides[part-1].hp,true,part)
		for i in (2 if part==1 else 1):check(f.play(f.s.hand.find("0_00")),"winding the clock")
		var w=f.view()
		check(w.dial_ok,"clock fixture")
		check(p.move(f,w)!=".","stopped at the lower mark or after breaking the pendulum")
	var hourglass=_clock(106,1,["1_00","1_01","1_49+","1_01","1_02"])
	var hand=hourglass[0].view()
	var pilot=hourglass[1]
	check(pilot._can_spend(hand,2) and not pilot._can_spend(hand,5),"printed cost feasibility")
	var action=pilot.move(hourglass[0],hand)
	check(action in Pilot.HAND and book.card(hand.hand[Pilot.HAND.find(action)]).cost<=2,"overshot a payable target")
	var judge=_clock(107,1,["1_27","1_49","1_49","1_49","1_49"])
	var fight=judge[0]
	check(fight.play(fight.s.hand.find("1_27")),"set aside one energy")
	var now=fight.view()
	check(now.energy==now.ticks and now.can_mail and now.mechanic_progress.met,"missing mail alternative")
	check(judge[1].move(fight,now)==".","spent the exact reserve on a letter")

func _bell():
	# Same five printed cards as the two missed first-stage bells in the
	# trial log. No pile contents or suggested damage are shown to the pilot.
	for hero in [0,1]:
		var v=Voyage.new()
		v.start(hero,5,8219171)
		var d=v.save_data()
		d.map_id=0
		d.deck=["0_05","0_01","0_00","0_01","0_00"] if hero==0 else ["1_00","1_00","1_01","1_01","1_03"]
		var f=Fight.new()
		f.start(d,100,false,111)
		f.s.plan=preload("res://scripts/foes.gd").sequence(f.s,1,2).duplicate()
		f.s.foe_block=f.s.plan[2]
		d.page={"elite":false}
		var p=Pilot.new(hero,"","plan")
		p.embark(d)
		var w=f.view()
		for step in 6:
			var move=p.move(f,w)
			if move==".":
				check(w.impacts==2 and w.intent=="已打断","missed the second knock")
				break
			check(p.apply(f,w,move),"invalid bell response")
			w=f.view()
		check(w.mechanic_progress.met,"no bell counter")
	# A third blade can add a postmark hit, overshooting the target.
	var mask=Pilot.new(1,"","plan")
	var visible={"stamps":[1,0]}
	var attack={"hits":1,"attack":7,"tears_stamp":false}
	check(mask._knocks(visible,attack,0)==2 and mask._knocks(visible,attack,2)==1,"missed blade postmark")

func _wards():
	# 原记录中的一手牌。先保住能付得起的燎天羽，再按风向收尾。
	var v=Voyage.new()
	v.start(0,1,7251614)
	var d=v.save_data()
	d.map_id=1
	d.deck=["0_01","0_42","0_00","0_03","0_01"]
	d.formation=preload("res://scripts/formation.gd").lineup(1,35,true)
	d.page={"elite":true}
	var f=Fight.new()
	f.start(d,35,true,111)
	var p=Pilot.new(0,"","plan")
	p.embark(d)
	for step in 12:
		var w=f.view()
		var key=p.move(f,w)
		if key==".":
			check(w.played>=2 and f.s.last==2 and Trial.elite_force(f.s)==0,"wind turn did not end on star")
			break
		check(p.apply(f,w,key),"invalid wind move")
	check(f.s.played_colors.back()==2,"missing star finisher")
	# 追邮时若已经集好一组，按当前明牌检查再付一组的机会。
	var guard=Pilot.new(3,"","plan")
	var visible={"hand":["3_00","3_00","3_01"],"stamps":[],"combo_count":1}
	var reading={"tears_stamp":false,"energy":1}
	check(guard._charge_fit(visible,book.card("3_00"),reading)==0.,"blocked the affordable second set")
	visible.hand.pop_back()
	check(guard._charge_fit(visible,book.card("3_00"),reading)<0.,"relied on an unknown draw")

func _initialize():
	_starts()
	_blind()
	_timing()
	_bell()
	_wards()
	print("Pilot choices ",checks," checks, ",errors," errors")
	quit(1 if errors else 0)
