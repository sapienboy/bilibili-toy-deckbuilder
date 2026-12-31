extends "res://tests/trial_rules_test.gd"
## Hand-picked edge cases. This suite sets artificial HP, shield and
## hands. The campaign and difficulty panel play from the actual first port.
const Post=preload("res://scripts/postmarks.gd")
const Response=preload("res://scripts/keeper_reply.gd")
const Bulletin=preload("res://scripts/counter.gd")
const Seal=preload("res://scripts/day_seal.gd")
const Badges=preload("res://scripts/condition_icons.gd")
const Aim=preload("res://scripts/targeting.gd")
const Roster=preload("res://scripts/menagerie.gd")
const StampKeys=[[0,1,0],[1,1,2],[2,0,2],[2,1,0]]
const PROBE=["0_03","0_01","0_01"]

func _init():pass

func clone(f):
	var copy=Fight.new()
	check(copy.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"bookmark rejected "+str([f.s.hero,f.s.enemy,f.s.turn]))
	if copy.s.is_empty():return f
	check(copy.s==f.s and copy.view()==f.view(),"bookmark altered forecast")
	return copy

func test_postage():
	for i in 4:
		for pure in ([false,true] if i!=Post.THREE else [false]):
			for mirror in 2:
				var ready=rig(0,1,0,11)
				if mirror:ready.s.relics=[3]
				var example=ready.s
				var cash=example.energy
				var pile=example.hand.duplicate()
				for suit in StampKeys[i]:ready._stamp(i if pure else suit)
				if i==Post.THREE:
					check(not example.has("postmark") and example.stamps.is_empty(),"tricolour waits for a fourth card")
					check(example.art_count==1 and example.flashes==1 and example.echo_suit==1,"middle colour was lost")
					check(example.energy==cash and example.hand==pile,"tricolour spent a card or energy")
					var echo=clone(ready)
					echo.s.hand=["0_01","0_01"]
					check(echo.play(0) and echo.s.flashes==2,"middle colour did not repeat")
					check(echo.play(0) and echo.s.flashes==2,"echo triggered twice")
					continue
				var scale=(2 if pure else 1)*(1+mirror)
				check(example.get("postmark")==[i,scale] and example.stamps.is_empty(),"wrong waiting mark")
				check(example.foe_hp==example.foe_max and example.cut==0 and example.block==0 and example.energy==cash and example.hand==pile,"paid without next card")
				var f=clone(ready)
				var forged=f.save_data()
				forged.postmark=[i,9]
				check(not Fight.new().load_data(forged),"forged postmark multiplier")
				f.s.hand=[PROBE[i],"0_01","0_02"]
				f.s.draw=["0_01","0_01","0_01","0_01","0_01"]
				var old=f.save_data()
				var expected=Post.value(f.s.postmark)
				f.preview(0)
				check(f.s==old and not f.play(40),"preview or illegal play consumed mark")
				check(f.play(0) and not f.s.has("postmark"),"mark not collected")
				match i:
					0:check(old.foe_hp-f.s.foe_hp==10+expected,"blade repeated its bonus")
					1:check(f.s.block==5+expected,"shield bonus")
					2:check(f.s.hand.size()==2+expected and f.s.energy==2,"star refunded energy or drew twice")
				f=clone(ready)
				check(f.end_turn() and f.s.postmark==[i,scale],"mark expired across turn")
				f.s.hand=["0_11","0_03","0_01"]
				var life=f.s.hp
				f.s.block=9
				check(f.play(0) and f.s.hp==life-2 and f.s.block==9 and f.s.cut==0 and f.s.hand.size()==2+(expected if i==Post.STAR else 0) and not f.s.has("postmark"),"wrong card kept mark, or self-payment used a shield")
	var m=rig(0,1,0,11)
	for i in 3:m._stamp(0)
	var saved=m.save_data()
	m.ability_info()
	check(m.s==saved and m.s.has("postmark") and not m.has_method("mail"),"inspection spent the mark")
	m.s.hand=["0_33","0_00"]
	m.s.stamps=[1,1]
	var before=m.s.block
	check(m.play(0) and m.s.get("postmark",[])==[1,2] and m.s.block==before+7,"new mark was paid by the same card")
	for i in range(3):check(Aim.strike_number({"hits":i,"per_hit":9})==["","9","9×2"][i],"attack label")

func test_before_sailing():
	# With all five slots visible, an anchor can load cargo now, a helm
	# can bank surplus guard for next turn, or a watch draws one of the two.
	var deck=book.starter(1)
	var total=0
	for mask in 1024:
		var cards=[]
		var reserve=[]
		for i in 10:
			if mask & (1<<i):cards.append(deck[i])
			else:reserve.append(deck[i])
		if cards.size()!=5:continue
		total+=1
		var f=rig(1,1,0,11)
		f.s.hand=cards
		f.s.draw=reserve
		if not cards.has("1_00") and not cards.has("1_01"):
			check(f.play(cards.find("1_02")),"值夜没有补到起手")
		if cards.has("1_00"):
			check(f.play(cards.find("1_00")) and f.s.cargo==2,"空舱起锚 "+str(mask))
		else:
			check(f.play(cards.find("1_01")) and f.s.bank==4 and f.s.block==6,"稳舵压舱 "+str(mask))
		check(f.s.energy>=1 and not f.s.art_used,"起手消耗了额外资源 "+str(mask))
	check(total==252,"opening coverage")
	var f=rig(1,1,0,11)
	f.s.hand=["1_00","1_01","1_03"]
	check(f.play(0) and f.play(0) and f.s.cargo==2 and f.s.block==6,"先锚后舵")
	var shot=f.s.foe_hp
	check(f.play(0) and shot-f.s.foe_hp==11 and f.s.cargo==2 and f.s.block==3,"撞角应花盾，不花舱")
	var cannon=rig(1,1,0,11)
	cannon.s.hand=["1_00","1_01","1_02"]
	cannon.play(0)
	cannon.play(0)
	shot=cannon.s.foe_hp
	check(cannon.play(0) and cannon.s.art_count==1 and shot-cannon.s.foe_hp==12 and cannon.s.cargo==0,"值夜卸舱再合印")
	var advanced=rig(1,1,0,11)
	advanced.s.hand=["1_01+","1_01+"]
	check(advanced.play(0) and advanced.play(0) and advanced.s.cargo==0 and advanced.s.bank==8,"剩盾还没结算")
	advanced.s.block=3
	preload("res://scripts/courier_rhythm.gd").settle_cargo(advanced.s)
	check(advanced.s.cargo==3 and advanced.s.block==0,"压舱不能多于实际余盾")

func test_faces():
	# Each pair is shown on a 122 px comparison strip. Retained actions,
	# costs, changed timing and bonus clauses are distinct player decisions.
	var samples={
		"0_00":[["造成5点伤害","造成7点穿盾伤害"]],
		"0_32":[["先攻击，再施加破绽","先施加破绽，再攻击"],["造成6点伤害","造成7点伤害"]],
		"0_34":[["本战移除","可再次抽到"]],
		"0_48":[["费用 2","费用 1"]],
		"1_20":[["获得7点护盾","获得8点护盾"],["新增","不足4舱时，装入2舱"]],
		"1_32":[["新增","获得5点护盾"]],
		"1_33":[["获得6点护盾","获得8点护盾"],["空舱时","不足4舱时"]],
		"2_33":[["抽牌前按留手牌获得墨","抽牌后按留手牌获得墨"]],
		"3_35":[["先数手牌，再抽牌","先抽牌，再数手牌"],["获得6点护盾","获得7点护盾"]]
	}
	var longest=0
	for h in 4:
		for slot in range(76):
			var key="%d_%02d"%[h,slot]
			var one=book.card(key)
			var two=book.card(key+"+")
			var diff=Bulletin.changes(one,two)
			check(diff.size()<=3 and diff.all(func(row):return row.size()==2 and row[0]!=row[1] and "" not in row),"ambiguous change "+key)
			if key in samples:check(diff==samples[key],"upgrade comparison "+key+" "+str(diff))
			for idx in one.fx.size():
				if idx>=one.clauses.size() or one.fx[idx] not in two.fx:continue
				var same=two.fx.find(one.fx[idx])
				if same>=two.clauses.size():continue
				var line=one.clauses[idx]
				check(line==two.clauses[same] or line.trim_prefix("再")==two.clauses[same].trim_prefix("再"),"reworded unchanged action "+key)

			var shape=func(op):return [op[0],op[2]]
			check(one.cost>two.cost or one.fx.map(shape)!=two.fx.map(shape),"numeric upgrade "+key)
			check(one.name+"+"==two.name and one.rank==two.rank and one.kind==two.kind and not diff.is_empty(),"identity or changes "+key)
			for card in [one,two]:
				longest=maxi(longest,card.text.length())
				check(card.tags.size()==card.clauses.size() and not card.text.contains("{") and not card.text.contains(">>") and card.text.length()<=45,"readability "+card.id+" "+card.text)
				var f=rig(h,1,0,11)
				f.s.hand=[card.id]
				f._previews.clear()
				var old=f.save_data()
				f.preview(0)
				check(f.s==old and f.play(0),"single print "+card.id)
				check((f.s.gone.has(card.id))==(card.kind=="power" or card.tags.has("ex")),"zone "+card.id)
	print("304 upgrade pairs, longest print ",longest)

func test_contact():
	for rank in range(1,6):
		for enemy in range(113):
			if not Roster.legal(enemy) or enemy==112:continue
			var zone=maxi(0,Roster.base(enemy)-11)
			if zone>=6:continue
			var f=rig(0,rank,zone,enemy)
			f.s.block=10000
			var hp=f.s.hp
			var unit=f.view()
			f._enemy_action()
			check(f.s.hp==hp and f.s.taken==0 and not f.s.last_attack.has("pierced"),"shield bypass "+str([rank,enemy]))
			check(unit.per_hit==f.s.last_attack.per_hit and "首击穿盾" not in unit.intent,"attack mismatch")
	var f=rig(0,1,0,7)
	f.s.block=17
	f._lead_status(true)
	check(f.s.block==14 and f.s.hp==f.s.max_hp,"poison ignored guard")
	f=rig(0,1,0,8)
	f.s.plan=[8,1,3,"parry"]
	f.s.block=4
	f._strike(5,2)
	check(f.s.hp==f.s.max_hp and f.s.block==0,"parry ignored guard")
	for hero in 4:
		for id in [0,30,11,16,100,111]:
			var v=Voyage.new()
			v.start(hero,1,111)
			v._depart(v.d.page.options[0].map_id)
			v.d.path=[0]
			v._battle(id,id==30)
			check(v.finish_battle({"outcome":"win","hp":2,"enemy":id}),"settle "+str(id))
			check(v.d.hp==(v.d.max_hp if Roster.boss(id) else 2),"wrong victory heal "+str(id))
	var v=Voyage.new()
	v.start(1,1,111)
	v._battle(11,false)
	check(v.finish_battle({"outcome":"lose","hp":0,"enemy":11}) and v.d.hp==0,"defeat healed")

func second(enemy:int):
	var f=rig(0,1,Roster.base(enemy)-11,enemy)
	f.s.foe_hp=f.Life.reserve(f.s)
	f.s.block=170
	f.end_turn()
	f.s.hand=["0_00","0_01","0_02","0_01","0_00"]
	f.s.energy=3
	f.s.block=0
	f._previews.clear()
	return f

func test_keepers():
	for id in [11,100,101,12,102,103,13,104,105,14,106,107,15,108,109,16,110,111]:
		var f=second(id)
		check(f.s.phase==2,"phase not shifted")
		match f.s.base_enemy:
			11:
				var start=f.s.foe_block
				f.play(1)
				check(f.s.foe_block==start+Response.WAX,"late shield not applied")
				f.play(0)
				check(f.s.foe_block==start+Response.WAX-5,"double shield")
				f=second(id)
				start=f.s.foe_block
				f.play(0)
				check(f.s.foe_block==maxi(0,start-5),"blade did not beat claw")
			12:
				f.s.plan=[5,3,0,"flap"]
				check(f.view().hits==4,"extra sweep absent")
				f.play(0)
				f.play(0)
				check(f.view().hits==3,"alternating suits did not evade sweep")
				f.play(1)
				check(f.view().hits==4,"last pair did not restore extra strike")
			13:
				f.play(0)
				f.play(3)
				f.s.block=200
				f.end_turn()
				check(f.s.has("sealed") and f.s.last_attack.get("silk",false),"knotted line failed")
				f._stamp(2)
				check(not f.s.has("sealed"),"set did not loosen silk")
			14:
				f.s.last_attack.rhythm=1
				f.play(0)
				check(Response.active(f.s),"missed rhythm")
				f.s.block=200
				f.end_turn()
				check(f.s.last_attack.actions[0].get("bind",0)==1,"rewind did not tax next draw")
			15:
				f.s.hand=["0_01"]
				f.s.stars=2
				f.s.foe_hp-=12
				check(Response.recover(f.s)==12,"ebb amount")
				f.s.hand.append("0_00")
				check(Response.recover(f.s)==0,"two cards should stop ebb")
			16:
				f.s.block=8
				var hp=f.s.hp
				f.s.scales=1
				check(Response.after_card(f,0,0)!="" and f.s.block==3 and f.s.hp==hp,"scale guard")
				check(Response.after_card(f,0,0)=="" and f.s.block==3,"burned twice")
		if id in range(11,17):
			f.s.sides[1].hp=0
			check(Response.notice(f.s).is_empty(),"broken part kept response")
	var colors={"phase":3,"kept_suits":[0,1],"played_colors":[1,1],"last":1,"plan":[22,4]}
	check(Seal.hits(colors)==3,"same colour not overlapped")
	colors.played_colors=[2,1]
	check(Seal.hits(colors)==2,"alternating finish")

func _initialize():
	test_postage()
	test_before_sailing()
	test_faces()
	test_contact()
	test_keepers()
	print("Tide rules ",checks," checks, ",errors," failures")
	quit(int(errors>0))
