extends SceneTree
## Present the same receipts to animation, sound and damage figures. The order
## carrying enemy-on-enemy damage must not create a phantom attack or counter.
const Stage=preload("res://scripts/stage_fight.gd")
const View=preload("res://scripts/battle_view.gd")
const Gauges=preload("res://scripts/impact_gauges.gd")
const Score=preload("res://scripts/score.gd")
const Aim=preload("res://scripts/targeting.gd")
const Brief=preload("res://scripts/move_brief.gd")
const Form=preload("res://scripts/formation.gd")
const Figures=preload("res://scripts/hit_figures.gd")
var book=preload("res://scripts/book.gd").new()
var errors=0
var checks=0

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		if errors<12:printerr("FAIL ",label)
		errors+=1

func receipt(leader:int,hp:int,armor:int,block:int,hero:int=0,passive:int=0,helper:int=19)->Dictionary:
	var sea=1 if leader==9 else 2
	var f=Stage.new()
	f.start({"hero":hero,"hp":90,"max_hp":90,"deck":book.starter(hero),"chapter":sea,"map_id":sea,
		"difficulty":1,"rules":7,"wins":1,"floor":5,"formation":Form.lineup(sea,leader,false),"relics":[]},leader,false,23873)
	if leader==9:f.end_turn()
	f.s.foe_hp=hp
	f.s.foe_block=armor
	f.s.sides[0].hp=helper
	f.s.resource=passive
	f.s.block=block
	if hp==0:f.s.target=1
	f._previews.clear()
	var prior=f.view()
	f.start_contacts(true)
	check(f.end_turn(),"交接失败")
	var contacts=f.take_contacts()
	var now=f.view()
	var state=f.save_data()
	var board=View.new()
	var cues=board.feedback(prior,now,"end",0.,-1,contacts)
	var event=board._events.back()
	var notes=[]
	Score.new()._enemy(notes,prior,now,hero,false,cues)
	var clock=event.gauges
	for lane in [0,1,-1]:
		var sum=Vector2i.ZERO
		for step in clock.get(lane,[]):sum+=step.delta
		var a=prior if lane<0 else prior.targets[lane]
		var b=now if lane<0 else now.targets[lane]
		check(sum==Vector2i(b.hp-a.hp,b.block-a.block),"血盾遗漏或重复 "+str([leader,lane,sum]))
	check(Gauges.pending([event],1.).is_empty(),"结算后仍留有前一轮的血条")
	check(state==f.save_data(),"演出回写了战斗")
	var figures=Figures.new()
	figures.receive(event)
	var front=prior.targets[1]
	var text=Brief.describe(null,prior,front,1)
	check(not text.body.is_empty() and text.stamp!=Brief.BLOCKED,"未看清后排的招")
	return {"view":prior,"now":now,"board":board,"notes":notes,"cue":cues,"e":event,"marks":figures.marks,
		"contacts":contacts,"word":Aim.order_word(front,""),"stamp":text.stamp}

func timed(list:Array,at:float,field:String,wanted)->bool:
	return list.any(func(item):return is_equal_approx(item.get("at",item.get("due",-9.)),at) and item.get(field)==wanted)

func former_keeper():
	var f=Stage.new()
	var setup={"hero":0,"hp":68,"max_hp":68,"deck":book.starter(0),"chapter":1,
		"map_id":1,"difficulty":1,"rules":7,"wins":1,"floor":9,"relics":[]}
	f.start(setup,102,false,1987)
	var frozen=f.save_data()
	var orders=preload("res://scripts/foes.gd")
	check(orders.sequence(f.s,1,3)[0]==17 and orders.sequence(f.s,2,2)[0]==10,"新战斗沿用旧招")
	var old=frozen.duplicate(true)
	old.erase("order_version")
	var copy=Stage.new()
	check(copy.load_data(old) and copy.save_data()==old,"旧版首招丢失")
	check(orders.sequence(copy.s,2,2)[0]==8,"换幕后突然变招")
	for prior in [true,false]:
		var raw=old.duplicate(true) if prior else frozen.duplicate(true)
		raw.pturn=3
		raw.turn=3
		raw.plan=orders.sequence(raw,1,3).duplicate()
		check(raw.plan[0]==(14 if prior else 17),"突刺应与进入战斗时一致")
		check(copy.load_data(JSON.parse_string(JSON.stringify(raw))),"第三轮无法续局")
		var same=copy.save_data()
		raw.plan[0]=17 if prior else 14
		check(not copy.load_data(raw) and same==copy.save_data(),"错版招式改变当前存档")
	frozen.order_version=123
	check(not copy.load_data(frozen),"不能接受未知版本")

func _init():
	former_keeper()
	for hp in [4,12,16,22]:
		for guard in [0,8,10,30]:
			var show=receipt(9,hp,0,guard)
			var overflow=maxi(0,16-hp)
			var expected=mini(16,hp)
			check(timed(show.e.gauges[0],Score.INTERCEPT,"delta",Vector2i(-expected,0)),"前排接招")
			check(timed(show.notes,Score.INTERCEPT,"key","point") and timed(show.marks,Score.INTERCEPT,"loss",expected),"跳字与撞击声")
			check(not show.notes.any(func(note):return note.key=="slash"),"误伤凭空多播一次反击")
			check(show.contacts.size()==(1 if not overflow else 2),"多出一击")
			if hp<=16:check(is_equal_approx(show.board.departures.lanes[0].start,Score.INTERCEPT),"前排提前倒地")
			if overflow:
				check(show.stamp=="对你造成%d点伤害"%overflow and show.word=="攻击","穿舷伤害提示")
				var final=show.cue.received[Vector2i(1,0)]
				check(is_equal_approx(final.guard,Score.THROUGH) and final.wound>=final.guard,"余力先穿过前排")
				check(show.cue.reveal>=final.wound and show.cue.reveal<.65,"次轮过早发牌或多等")
			else:
				check(show.word=="挡下" and is_equal_approx(show.cue.reveal,Score.INTERCEPT),"全挡不应再飞过来")
				check(not show.cue.received.has(Vector2i(1,0)),"前排已挡仍然击中")
	var ink=receipt(9,16,0,0,2,4)
	check(ink.view.targets[1].prior_ink==4 and ink.view.targets[1].crossfire.hp==12,"挡下的数值要解释墨伤")
	check(timed(ink.marks,.07,"loss",4) and timed(ink.marks,Score.INTERCEPT,"loss",12),"墨与穿舷分别扣血")
	var wall=receipt(9,5,16,8)
	check(timed(wall.marks,Score.INTERCEPT,"guard",true),"全盾应在前排跳盾值")
	var thorn=receipt(9,4,1,22,1,3,2)
	check(thorn.view.targets[1].prior_thorns>0,"缺少前排行动时的反伤")
	check(timed(thorn.e.gauges[0],Score.FRONT_REPLY,"delta",Vector2i(-2,-1)),"反伤不应与穿舷混在一起")
	check(timed(thorn.e.gauges[0],Score.INTERCEPT,"delta",Vector2i(-2,0)),"棘后穿舷")
	check(timed(thorn.e.gauges[1],Score.REAR_REPLY,"delta",Vector2i(-2,0)),"余力反伤")
	var stitch=receipt(8,9,0,16)
	check(stitch.word=="治疗" and timed(stitch.notes,Score.INTERCEPT,"key","spirit"),"反缝恢复")
	check(stitch.marks.is_empty() and not stitch.cue.received.has(Vector2i(1,0)),"治疗被算作对玩家攻击")
	var snapped=receipt(8,0,0,0)
	check(snapped.word=="自伤" and timed(snapped.notes,Score.INTERCEPT,"key","pin"),"缝线回弹")
	check(snapped.contacts.is_empty() and timed(snapped.marks,Score.INTERCEPT,"loss",6),"回针只能命中自己")
	var last=receipt(8,1,0,0,2,1,5)
	check(last.now.outcome=="win" and last.contacts.is_empty(),"最后一针")
	check(timed(last.marks,.07,"loss",1) and timed(last.marks,Score.INTERCEPT,"loss",5),"墨先击倒前排，再回针")
	print("Two opponents | ",checks," checks, ",errors," failures")
	quit(int(errors>0))
