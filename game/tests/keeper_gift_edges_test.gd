extends SceneTree
## 定点验证。开场找牌、破盾、打空、跨轮和首触分别比对，测试牌序只存在于内存。
const Fight=preload("res://scripts/fight.gd")
const Gifts=preload("res://scripts/keeper_gifts.gd")
var tested=0
var errors=0

func check(value:bool,reason:String):
	tested+=1
	if not value:
		errors+=1
		if errors<18:printerr("FAIL ",reason)

func deal(ids:Array,h:int=0,card:String="0_00"):
	var f=Fight.new()
	var stack=[]
	for i in 14:stack.append(card)
	f.start({"hero":h,"hp":45,"max_hp":68,"chapter":2,"difficulty":1,"wins":1,
		"rules":7,"deck":stack,"relics":ids},11,false,1922)
	return f

func play_tests():
	var f=deal([78,81])
	f.s.hand=["0_01","0_01","0_00"]
	var hp=f.s.foe_hp
	f.s.foe_block=0
	check(f.play(0) and f.s.foe_hp==hp-4,"shield strike")
	check(f.play(0) and f.s.foe_hp==hp-4,"shield only once")
	check(f.play(0) and f.s.next==6,"third card arms the following attack")
	var saved=f.save_data()
	var copy=Fight.new()
	check(copy.load_data(saved) and copy.s==saved,"trigger flags")
	f=deal([80,165])
	f.s.foe_block=1
	check(f.play(0) and f.s.open==1 and f.s.energy==3,"break")
	f.s.foe_block=1
	check(f.play(0) and f.s.open==1 and f.s.energy==2,"no second break reward")
	f=deal([92],0,"0_64")
	check(f.s.hand.size()==6 and f.s.draw.size()==8,"find power")
	f=deal([128],0,"0_03")
	check(f.s.hand.size()==6 and f.s.draw.size()==8,"find heavy")
	f=deal([128])
	check(f.s.hand.size()==5 and f.s.draw.size()==9,"no eligible")
	f=deal([102])
	f.s.hand=["0_01"]
	check(f.play(0) and f.s.hand.size()==2,"last card")
	f=deal([180,182],3,"3_05")
	check(f.play(0) and f.s.hand.size()==5 and f.s.energy==4,"first remove")
	check(f.play(0) and f.s.hand.size()==4 and f.s.energy==4,"remove once")
	f=deal([144],0,"0_03")
	check(f.play(0) and f.s.pow==0 and f.s.temp==1,"temporary multihit")
	f=deal([121,122])
	f.s.block=100
	hp=f.s.foe_hp
	check(f.end_turn() and f.s.block==6 and f.s.foe_hp==hp-6,"clean and retain")
	f=deal([116,135])
	check(f.end_turn() and f.s.energy==4 and f.s.block==12,"bank and convert")
	f=deal([168,169])
	check(f.end_turn() and f.s.block==5 and f.s.hand.size()==6,"last hand")
	f=deal([79])
	f.s.block=160
	for i in 1:check(f.end_turn() and f.s.block>0,"retain through turn "+str(i+1))
	check(f.end_turn() and f.s.block==0,"retain ends")

func ceilings():
	var f=deal([91,104,109,115,134])
	var s=f.s
	s.foe_block=0
	var hp=s.foe_hp
	for i in 3:
		Gifts.combo(f,-1)
		Gifts.played(f,f.book.card("0_00"),0,{"last":1})
	check(hp-s.foe_hp==8 and s.block==5 and s.energy==4 and s.future==1,"no trigger cascade")
	s.extra_turn.clear()
	Gifts.combo(f,-1)
	check(s.energy==4 and s.future==2 and s.block==10,"round and battle limits differ")
	f=deal([84,98])
	f.s.hand=["0_01","0_00","0_01","0_00"]
	check(f.play(0) and f.s.energy==2 and f.play(0) and f.s.energy==3,"tide then blade and pair")
	check(f.play(0) and f.play(0) and f.s.energy==1,"second pair cannot pay")
	f=deal([93,140])
	Gifts.ability(f)
	check(f.s.repeat==1 and f.s.energy==3,"one opening art")
	f.s.turn=2
	f.s.extra_turn.clear()
	Gifts.ability(f)
	check(f.s.repeat==1 and f.s.energy==4,"no additional repeat")

func _init():
	play_tests()
	ceilings()
	# Discover unintended dead timer entries when the catalogue is edited.
	var kinds={}
	for id in Gifts.ITEMS:
		var row=Gifts.ITEMS[id]
		var trigger=row[3]
		var f=deal([])
		var s=f.s
		s.relics=[id]
		s.foe_block=0
		s.hand=["0_01","0_02"]
		s.draw=["0_03","0_64","0_03","0_64","0_03"]
		s.block=30
		s.clean=true
		s.taken=1
		s.played=2 if trigger in ["second_card","pair_paid","two_empty","same_pair"] else 3
		s.energy=0 if trigger in ["end_empty","two_empty"] else 2
		if trigger=="empty":s.hand=[]
		if trigger in ["second","even","even_art"]:s.turn=2
		elif trigger in ["third_round","round_three"]:s.turn=3
		var test=f.book.card("0_03")
		var card=test.duplicate(true)
		if trigger=="first_light":card.cost=0
		if trigger=="power":card=f.book.card("0_64")
		if trigger=="first_remove":card=f.book.card("3_05")
		var color={"blade_tide":1,"first_tide":1,"first_star":2}.get(trigger,0)
		var prior={"last":0 if trigger in ["first_double","same","blade_tide","same_pair"] else 1,"shield":0,"multi":true,"health":500}
		var initial=s.duplicate(true)
		Gifts.begin(f)
		Gifts.broken_guard(f)
		Gifts.played(f,card,color,prior)
		Gifts.combo(f,-1)
		Gifts.ability(f)
		Gifts.after_attack(f)
		# Ignore bookkeeping when comparing applied effects.
		s.extra_once=[]
		s.extra_turn=[]
		check(s!=initial,"dead gift "+str(id)+" "+trigger)
		check(row[1].count("{0}")==1 and row[5]>0,"one editable benefit "+str(id))
		kinds[trigger]=true
	print("镇海信物 ",Gifts.ITEMS.size()," 件，",kinds.size()," 种触发时机，",tested," 项，",errors," 处问题")
	quit(int(errors>0))
