extends "res://tests/interaction_review.gd"
## 定点校样。只用临时战局，固定站位、指定手牌与目标，不写玩家存档。
func _cases():
	await display_case("wide")
	await intro(2,11,["2_00","2_03","2_02","2_07","2_04"])
	var s=p.fight.s
	s.resource=4
	s.talent=1
	s.awakening=0
	p.v.d.talent=1
	p.v.d.awakening=0
	p.fight._previews.clear()
	await frame("ink")
	check(p.board._ready_cards.has(1) and p.board._ready_cards.has(3),"extra conditions missing")
	move(p.board._end_zone(p).get_center()*p.zoom+p.offset)
	await frame("hold")
	check(p.board._ready_cards.get(4)=="留手","end of turn marker")
	move(pos("hand",1))
	await frame("",.03)
	await frame("preview")
	check(p.board._forecast.get("damage",0)>0,"hover preview missing")
	var intent=p.fight.view().targets[0].duplicate(true)
	var before=p.fight.save_data()
	button(pos("hand",1),true)
	for idx in [0,1,2]:
		var node=p.board._aim.slots[idx]
		move(node.hits[0].get_center()*p.zoom+p.offset)
		await frame("",.05)
		check(p.board._forecast.get("target",-1)==idx,"drag target "+str(idx))
		check(p.fight.view().targets[0]==intent,"enemy move changed")
	await frame("drag",.01)
	button(pos("hand",1) if pos("hand",1).x>0 else Vector2(840,810),false)
	await frame()
	check(before==p.fight.save_data(),"drag cancel changed state")
	move(Vector2.ONE)
	await frame()
	click("draw_pile")
	await frame("draw")
	check(p.modal=="draw_pile" and p.library.deck_contents(p).size()==s.draw.size(),"draw pile")
	click("discard_pile")
	await frame("discard")
	check(p.modal=="discard_pile" and p.library.deck_contents(p).size()==s.discard.size(),"discard pile")
	key(KEY_ESCAPE)
	await frame()
	key(KEY_B)
	await frame("buffs")
	check(p.modal=="buffs" and "余梦" in "".join(p.words),"no status")
	key(KEY_ESCAPE)
	await frame()
	click("deck")
	await frame()
	click("growth")
	await frame("growth")
	check(p.modal=="growth" and "夜长" in "".join(p.words) and "余梦" in "".join(p.words),"growth menu")
	key(KEY_ESCAPE)
	await frame()
	key(KEY_ESCAPE)
	await frame()
	var intact=p.fight.save_data().duplicate(true)
	key(KEY_Q)
	await frame("skill")
	check(p.modal=="ability" and p.fight.save_data()==intact,"Q should only explain the seal")
	key(KEY_Q)
	await frame()
	await intro(0,30,["0_04","0_00","0_02","0_05","0_01"])
	s=p.fight.s
	s.sides[0].hp=2
	s.sides[0].block=0
	p.fight.aim(1)
	await frame("squad")
	key(KEY_1)
	await frame()
	key(KEY_ENTER)
	await frame("",.02)
	var lane=p.board.departures.lanes.get(1,{})
	check(not lane.is_empty(),"missing side fall")
	if not lane.is_empty():
		await frame("side_fall",lane.start+.26-p.t)
		await frame("side_clear",.35)
		check(not p.board._aim.slots[1].has("pose") and p.board._aim.slots[0].has("pose"),"wrong lane hidden")
	await intro(0,0,["0_04","0_00","0_02","0_05","0_01"])
	s=p.fight.s
	s.foe_hp=3
	s.foe_block=0
	p.fight._previews.clear()
	await frame()
	key(KEY_1)
	await frame()
	key(KEY_ENTER)
	await frame("",.01)
	if p.board.departures.lanes.has(0):
		var start=p.board.departures.lanes[0].start
		await frame("fall",start+.25-p.t)
		await frame("end",.25)
		check(p.board._actor_pose.target.get("exit_alpha",1.)==0.,"no fade")
	else:check(false,"missing defeat")
	for device in ["tablet","phone"]:
		await display_case(device)
		await intro(1,3,["1_00","1_01","1_02","1_03","1_04"])
		click("draw_pile",-1,true)
		await frame("draw")
		check(p.modal=="draw_pile","touch draw pile")

func intro(h:int,foe:int,ids:Array):
	await setup(h,foe)
	p.fight.s.hand=ids.duplicate()
	p.fight._previews.clear()
	p.board.sheets.reset()
	move(Vector2(3,3))
	await frame("",.03)
	await frame("",.6)
