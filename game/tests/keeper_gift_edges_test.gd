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
	check(f.play(0) and f.s.foe_hp==hp-10,"shield strike")
	check(f.play(0) and f.s.foe_hp==hp-10,"shield only once")
	check(f.play(0) and f.s.repeat==1,"third card arms the following attack")
	var saved=f.save_data()
	var copy=Fight.new()
	check(copy.load_data(saved) and copy.s==saved,"trigger flags")
	f=deal([80,165])
	f.s.foe_block=1
	check(f.play(0) and f.s.open==2 and f.s.energy==4,"break")
	f.s.foe_block=1
	check(f.play(0) and f.s.open==2 and f.s.energy==3,"no second break reward")
	f=deal([92],0,"0_64")
	check(f.s.hand.size()==7 and f.s.draw.size()==7,"find power")
	f=deal([128],0,"0_03")
	check(f.s.hand.size()==7 and f.s.draw.size()==7,"find heavy")
	f=deal([128])
	check(f.s.hand.size()==5 and f.s.draw.size()==9,"no eligible")
	f=deal([102])
	f.s.hand=["0_01"]
	check(f.play(0) and f.s.hand.size()==3,"last card")
	f=deal([180,182],3,"3_05")
	check(f.play(0) and f.s.hand.size()==7 and f.s.energy==5,"first remove")
	check(f.play(0) and f.s.hand.size()==6 and f.s.energy==5,"remove once")
	f=deal([144],0,"0_03")
	check(f.play(0) and f.s.pow==2,"multihit")
	f=deal([121,122])
	f.s.block=100
	hp=f.s.foe_hp
	check(f.end_turn() and f.s.block==16 and f.s.foe_hp==hp-16,"clean and retain")
	f=deal([116,135])
	check(f.end_turn() and f.s.energy==5 and f.s.block==24,"bank and convert")
	f=deal([168,169])
	check(f.end_turn() and f.s.block==15 and f.s.hand.size()==7,"last hand")
	f=deal([79])
	f.s.block=160
	for i in 3:check(f.end_turn() and f.s.block>0,"retain through turn "+str(i+1))
	check(f.end_turn() and f.s.block==0,"retain ends")

func _init():
	play_tests()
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
		s.played=2 if trigger=="second_card" else 3
		s.energy=0 if trigger=="end_empty" else 2
		if trigger=="empty":s.hand=[]
		if trigger in ["second","even"]:s.turn=2
		elif trigger=="third_round":s.turn=3
		var test=f.book.card("0_03")
		var card=test.duplicate(true)
		if trigger=="first_light":card.cost=0
		if trigger=="power":card=f.book.card("0_64")
		if trigger=="first_remove":card=f.book.card("3_05")
		var color={"first_tide":1,"first_star":2}.get(trigger,0)
		var prior={"last":0 if trigger in ["first_double","same"] else 1,"shield":0,"multi":true,"health":500}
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
