extends SceneTree
## One deterministic decision per card face. This is a rules comparison, not a run simulator.
const Fight=preload("res://scripts/stage_fight.gd")
const Book=preload("res://scripts/book.gd")
const Enemy=preload("res://scripts/targeting.gd")
const Orders=preload("res://scripts/hazard_orders.gd")
const Board=preload("res://scripts/battle_view.gd")
const Slots=preload("res://scripts/save_slots.gd")
var checks=0
var errors=0
var book=Book.new()

func check(ok:bool,reason:String):
	checks+=1
	if ok:return
	if errors<15:printerr("FAIL ",reason)
	errors+=1

func fixture(h:int,id:int=11,items:Array=[]):
	var f=Fight.new()
	var hp=book.hero(h).hp
	f.start({"hero":h,"hp":hp,"max_hp":hp,"chapter":1,"rules":7,"difficulty":1,"wins":1,
		"deck":book.starter(h),"relics":items},id,false,8115+h)
	return f

func faces():
	for h in 4:
		var f=fixture(h)
		var initial=f.save_data()
		for n in 76:
			for suffix in ["","+"]:
				var code="%d_%02d"%[h,n]+suffix
				var c=book.card(code)
				var active=c.fx.filter(func(op):return op[0]!="ex")
				check(active.size() in [1,2] and c.text.length()<=42,code+" should be concise")
				for term in ["寄牌","寄出","邮资","寄信","猜费","猜中","梦龄","烬","碎梦","续梦","封梦","回梦","惊醒","押中","回鞘","引星","急救"]:
					check(term not in c.text,code+" "+term)
				f.s=initial.duplicate(true)
				f._previews.clear()
				f.s.hand[0]=code
				f.s.energy=4
				f.s.energy_capacity=4
				f.s.resource=3 if h!=2 else 7
				f.s.cargo=8 if h==1 else 0
				f.s.feather=3 if h==0 else 0
				f.s.chips=3 if h==3 else 0
				f.s.foe_block=5
				f.s.ward=0
				var old=f.save_data()
				var intent=f.view().intent
				var report=f.outlook(0,0).duplicate()
				var side=f.outlook(0,2)
				check(f.save_data()==old and f.view().intent==intent and f.take_contacts().is_empty(),code+" hover changed battle")
				check(not report.is_empty() and report.target==0 and side.target==2,code+" target")
				check(f.play(0),code+" refused")
				check(report.loss==old.foe_hp-f.s.foe_hp and report.shield==maxi(0,f.s.block-old.block),code+" preview changed on play "+str(report))
				var copy=Fight.new()
				check(copy.load_data(f.save_data()) and copy.s==f.s,code+" round trip")
				if h==2:check(f.s.ash==0 and f.s.dream==0 and f.s.dream_age==0,code+" retired resource")

func piles():
	var f=fixture(0)
	f.s.hand=["0_00","0_01","0_04","0_07"]
	f.s.draw=["0_10","0_03","0_03"]
	f.s.discard=["0_22"]
	var old=f.save_data()
	var draw=f.pile("draw_pile")
	check(draw==["0_03","0_03","0_10"] and f.pile("discard_pile")==["0_22"],"pile contents")
	draw.clear()
	check(f.save_data()==old,"destructive viewing")
	check(f.condition_ready(2) and not f.condition_ready(1),"opening card trigger")
	check(f.play(0) and not f.condition_ready(1) and f.condition_ready(0),"previous suit trigger")
	check(f.pile("played_pile")==["0_00"] and f.pile("discard_pile")==["0_22"],"spent should not be discarded twice")
	f.s.sealed=0
	f._previews.clear()
	check(not f.condition_ready(0) and not f.can_use(0),"locked highlight")
	var o=fixture(3)
	o.s.draw=["3_08"]
	o.s.hand=["3_08"]
	for color in 3:o._stamp(color)
	var snapshot=o.save_data()
	check(o.s.art_count==1 and o.hand_card(1).cost==0 and o.hand_card(0).cost==1,"only the pulled copy is free")
	check(o.end_turn() and not o.s.has("gratis"),"discount ends this turn")
	o.s.hand=["3_00","3_00"]
	check(o.play(0) and o.s.energy==3 and not o.s.has("postmark") and not o.s.cut,"no delayed refund")
	check(snapshot.gratis==[1],"saved discount mutated")
	var w=fixture(2)
	w.s.resource=6
	w.s.sides[0].hp=2
	w.s.hand[0]="2_03"
	var frame=w.view()
	for i in [1,2,0,2,1]:
		var receipt=w.outlook(0,i)
		check(receipt.target==i and w.view()==frame,"aim changed enemy attack")
	check(w.outlook(0,1).spill_loss==6,"second strike redirects")

func keywords():
	for id in Orders.ROSTER:
		var key=Orders.ROSTER[id][1]
		check(Orders.KEYWORDS.get(key,"") in ["易伤","虚弱","锁牌","着火","湿信"],"wrong keyword")
	for tag in ["flap","claw","dragon","sword","buff","hymn","mask","guard"]:
		var unit={"per_hit":6,"hits":3,"intent":"试招 6×3","alive":true}
		check(Enemy.strike_number(unit)=="6×3" and Enemy.order_word(unit,tag)=="连击",tag+" multihit")
		unit.hits=1
		check(Enemy.strike_number(unit)=="6" and Enemy.order_word(unit,tag)=="攻击",tag+" hit")

func departure():
	var f=fixture(0,0)
	f.s.hp=1
	f.s.block=0
	var before=f.view()
	f.start_contacts(true)
	f.end_turn()
	var board=Board.new()
	board.feedback(before,f.view(),"end",8.,-1,f.take_contacts())
	check(f.s.outcome=="lose" and board.departures.lanes.has(-1) and not board.departures.lanes.has(0),"player defeat")
	var g=fixture(0,11)
	g.s.foe_hp=50
	g.s.block=200
	before=g.view()
	g.end_turn()
	board=Board.new()
	board.feedback(before,g.view(),"end",9.)
	check(g.s.phase==2 and board.departures.lanes.is_empty(),"phase transition is not defeat")
	g.s.foe_block=0
	g.s.foe_hp=1
	g.s.hand=["0_00"]
	before=g.view()
	g.play(0)
	board.feedback(before,g.view(),"play",10.,0)
	check(board.departures.visible(10.,0) and not board.departures.visible(12.,0) and board.departures.lanes.size()==1,"boss versus parts")

func _init():
	faces()
	piles()
	keywords()
	departure()
	print("Clarity | 608 printed faces | ",checks," checks, ",errors," failures")
	quit(int(errors>0))
