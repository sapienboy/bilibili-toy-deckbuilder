extends SceneTree
## Fixed hands + two legal branches from the same save. No stat writes,
## no attack-plan overrides and no random pilot. Negative numbers mean + cards.
const Fight=preload("res://scripts/fight.gd")
const Book=preload("res://scripts/book.gd")
const Powers=preload("res://scripts/powers.gd")
const SEED=4181
const ART={"a":0,"b":1,"c":2}
var b=Book.new()
var checks=0
var failures=0
var cases=0
var faces={}
var actions=0
var label=""

func _init():
	_catalog()
	for upgraded in [false,true]:
		_blades(-1 if upgraded else 1)
		_anchor(-1 if upgraded else 1)
		_ink(-1 if upgraded else 1)
		_market(-1 if upgraded else 1)
	_check(faces.size()==64 and cases==68,"all 32 powers on both sides and four starter interactions")
	_interactions()
	print("Power set: ",cases," paired card cases, ",actions," actions, ",checks," checks, ",failures," failures.")
	quit(int(failures>0))

func _check(ok:bool,why:String):
	checks+=1
	if ok:return
	failures+=1
	if failures<=45:printerr("FAIL ",label," ",why)

func _id(h:int,n:int)->String:
	return "%d_%02d"%[h,absi(n)]+("+" if n<0 else "")

func _catalog():
	var seen=[]
	var codes=[]
	for h in 4:
		var count=0
		for i in 72:
			var id=_id(h,i)
			var c=b.card(id)
			if c.kind=="power":count+=1
			_check(c.name not in seen,"duplicate name "+c.name)
			seen.append(c.name)
			if i<64:continue
			label=c.name
			var plus=b.card(id+"+")
			_check(c.rank==[1,1,1,2,2,2,3,3][i-64],"unexpected rarity")
			_check(c.suit==plus.suit and c.rank==plus.rank and c.cost==plus.cost,"upgrade identity")
			_check(c.name+"+"==plus.name and c.art==i and plus.art==i,"art and name")
			var key=c.fx[0][0]
			_check(key not in codes and plus.fx[0][0]==key,"distinct code")
			codes.append(key)
			_check(c.grants[key]<plus.grants[key],"strict upgrade")
			for face in [c,plus]:
				_check(face.kind=="power" and face.fx.back()[0]=="ex","erased after play")
				_check(Powers.continuous(face.fx)==face.grants,"effect and icon agree")
				_check(Powers.text(face.grants)==face.passive and face.text.begins_with(face.passive) and ("打出时" in face.text)==face.id.ends_with("+"),"card and icon agree")
		_check(count==[13,15,12,12][h],"power total for "+str(h)+" = "+str(count))
	_check(codes.size()==32,"unique mechanics")

# Use the ordinary shuffle on markers, then reorder the real input deck by
# that permutation. The untouched cards from the starting deck follow.
func _deal(h:int,order:Array,opts:Dictionary={}):
	var requested=[]
	var rest=b.starter(h)
	for n in order:
		requested.append(_id(h,n))
		rest.erase(_id(h,absi(n)))
	requested.append_array(rest)
	var hp=b.hero(h).hp
	var cfg={"hero":h,"hp":hp,"max_hp":hp,"wins":1,"difficulty":1,"rules":7,
		"chapter":1,"relics":[],"talent":-1,"awakening":-1}
	cfg.merge(opts,true)
	var enemy=cfg.get("enemy",0)
	cfg.deck=b.collection_ids(h).slice(0,requested.size())
	var probe=Fight.new()
	probe.start(cfg,enemy,false,SEED)
	var pile=probe.s.draw.duplicate()
	pile.reverse()
	var sequence=probe.s.hand+pile
	for i in sequence.size():cfg.deck[b.card(sequence[i]).art]=requested[i]
	var f=Fight.new()
	f.start(cfg,enemy,false,SEED)
	var remaining=f.s.draw.duplicate()
	remaining.reverse()
	_check(f.s.hand+remaining==requested,"fixture deals in authored order")
	return f

func _copy(f):
	var restored=Fight.new()
	_check(restored.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"load checkpoint")
	_check(restored.s==f.s,"exact restoration")
	return restored

func _execute(f,op)->bool:
	if op is int:return f.play(f.s.hand.find(_id(f.s.hero,op)))
	if op=="end":return f.end_turn()
	if op=="mail":return f.mail(0)
	return f.ability(ART[op])

func _mass(s:Dictionary)->int:
	return s.draw.size()+s.discard.size()+s.hand.size()+s.gone.size()+s.spent.size()

func _act(f,op)->bool:
	var old=f.save_data()
	var shadow=_copy(f)
	if op is int:
		var i=f.s.hand.find(_id(f.s.hero,op))
		_check(i>=0,"missing card "+str(op)+" in "+str(f.s.hand))
		_check(not f.preview(i).is_empty(),"preview "+str(op))
	elif op in ART:
		_check(f.ability_info().options[ART[op]].enabled,"availability "+op)
	f.view()
	_check(old==f.s,"hovering cannot spend a trigger")
	actions+=1
	var ok=_execute(f,op)
	_check(ok,"rejected "+str(op))
	if not ok:return false
	_check(_execute(shadow,op) and shadow.s==f.s,"same action after reload "+str(op))
	var s=f.s
	_check(s.energy>=0 and s.hand.size()<=Book.HAND_LIMIT and s.bells<=2,"energy/hand/bell bounds")
	_check(s.feather in range(7) and s.cargo in range(25) and s.ash in range(13) and s.dream in range(37) and s.chips in range(9),"resource bounds")
	_check(_mass(s)==_mass(old),"no duplicated cards")
	return true

func _sequence(f,ops:Array):
	for op in ops:
		if not _act(f,op):break
	return f

func _value(s:Dictionary,key:String)->int:
	if key=="damage":return s.foe_max-s.foe_hp
	if key=="hand_size":return s.hand.size()
	return s[key]

func _pair(h:int,p:int,hand:Array,yes:Array,no:Array,key:String,hit:int,miss:int,opts:Dictionary={}):
	cases+=1
	var card=b.card(_id(h,p))
	faces[card.id]=true
	label=card.name
	var f=_deal(h,[p]+hand,opts)
	var cast=_copy(f)
	_act(cast,p)
	_check(cast.s.energy==f.s.energy-card.cost,"only printed energy charged")
	_check(cast.s.gone==[card.id] and cast.s.boons==card.grants,"single installation")
	var icons=cast.view().powers
	_check(icons.size()==1 and icons[0].text==card.passive,"single icon")
	var a=_sequence(_copy(f),yes)
	var c=_sequence(_copy(f),no)
	var va=_value(a.s,key)
	var vc=_value(c.s,key)
	_check(va==hit,"trigger "+key+" = "+str(va)+" wanted "+str(hit))
	_check(vc==miss,"control "+key+" = "+str(vc)+" wanted "+str(miss))
	_check(a.s.boons.has(card.fx[0][0]) and c.s.boons.has(card.fx[0][0]),"both branches install card")
	if "end" not in yes and "end" not in no:
		_check(card.fx[0][0] in a.s.boon_marks and card.fx[0][0] not in c.s.boon_marks,"opposite activation states")
	_copy(a)
	_copy(c)

func _blades(signum:int):
	var up=signum<0
	var p=64*signum
	# 碎印 tests only the passive. 燕尾斩 also gets one feather after a star.
	_pair(0,p,[32,18],[p,32],[p,18],"feather",3 if up else 1,int(up))
	_pair(0,p,[0,18],[p,0],[p,18],"feather",4 if up else 2,int(up))
	p=65*signum
	_pair(0,p,[11,19],[p,11,19],[p,19,11],"block",6 if up else 4,0)
	p=66*signum
	_pair(0,p,[1,0],[p,1,0],[p,0,1],"damage",16 if up else 11,9 if up else 6)
	p=67*signum
	_pair(0,p,[49,0],[p,49],[p,0],"next",6 if up else 4,0)
	p=68*signum
	_pair(0,p,[0,0,1],[p,0,"b",0],[p,0,"b",1],"block",13 if up else 10,9)
	p=69*signum
	_pair(0,p,[0,2],[p,0,"end"],[p,2,"end"],"block",3 if up else 2,0)
	p=70*signum
	_pair(0,p,[1,0,0],[p,1,0],[p,0,0],"resource",3 if up else 2,2)
	p=71*signum
	_pair(0,p,[0,0,1],[p,0,0],[p,1,0],"extra",2 if up else 1,0)

func _anchor(signum:int):
	var up=signum<0
	var p=64*signum
	_pair(1,p,[1],[p,1],[1,p],"cargo",3 if up else 2,0)
	p=65*signum
	_pair(1,p,[33],[p,33,"b"],[p,33,"a"],"resource",4 if up else 3,2)
	p=66*signum
	_pair(1,p,[34,38],[p,34,38],[38,p,34],"block",9 if up else 6,0)
	p=67*signum
	_pair(1,p,[-7,0],[p,-7,"end"],[p,0,"end"],"cargo",5 if up else 3,2)
	p=68*signum
	_pair(1,p,[33],[p,33,"b"],[p,33,"a"],"next",8 if up else 5,0)
	p=69*signum
	# A solid broadside blocks the whole opening. Merely installing two
	# powers leaves the same attacker alive, but breaks the perfect block.
	_pair(1,p,[-7,65],[p,-7,"end"],[p,65,"end"],"damage",11 if up else 8,2 if up else 0)
	p=70*signum
	_pair(1,p,[2,0,39],[p,2,0],[p,39,0],"block",12 if up else 9,0)
	p=71*signum
	# 雾港烟斗给 2 棘，珊瑚墙首次得盾再加 2 棘，牌面另给 3 棘。
	# 两路都是 7 棘。珊瑚墙装 4 舱，只有再打风暴旗才会到 10 舱。
	_pair(1,p,[34,29,39],[p,34,29,39,"end"],[p,34,29,"end"],"resource",8 if up else 5,4 if up else 3)

func _ink(signum:int):
	var up=signum<0
	var p=64*signum
	_pair(2,p,[15],[p,15],[15,p],"resource",2 if up else 1,0)
	p=65*signum
	_pair(2,p,[5,3],[p,5,3],[3,p,5],"ash",6 if up else 3,0)
	p=66*signum
	_pair(2,p,[6],[p,6,"end"],[p,6,"b","end"],"block",5 if up else 3,0)
	p=67*signum
	_pair(2,p,[8,2],[p,8,2],[2,p,8],"damage",13 if up else 11,7)
	p=68*signum
	_pair(2,p,[6],[p,6,"a"],[p,6,"b"],"hand_size",5 if up else 4,3)
	p=69*signum
	_pair(2,p,[6],[p,6,"b"],[p,6,"c"],"ash",6 if up else 4,0)
	p=70*signum
	_pair(2,p,[6],[p,6,"end","end","end"],[p,6,"b","end","end","end"],"resource",8 if up else 5,0)
	p=71*signum
	_pair(2,p,[1,2,0],[p,1,2],[p,0,2],"dream",6 if up else 4,0)

func _market(signum:int):
	var up=signum<0
	var p=64*signum
	# 泼金挥毫 always awards a chip. Only 鱼骨镖 adds a second one after 潮.
	_pair(3,p,[19,9],[p,19,9],[p,9,19],"chips",3 if up else 2,1)
	_pair(3,p,[0,9],[p,0,9],[p,9,0],"chips",4 if up else 3,1)
	p=65*signum
	_pair(3,p,[13,9],[p,13],[p,9],"next",6 if up else 4,0)
	p=66*signum
	_pair(3,p,[34,3],[p,34,"end"],[p,3,"end"],"block",6 if up else 4,0)
	p=67*signum
	_pair(3,p,[0,1,2,3,0,1],[p,0,"a"],[0,"b",p],"next",6 if up else 4,0)
	p=68*signum
	_pair(3,p,[0,1,2,3,0,1],[p,"b"],[p,"a"],"chips",3 if up else 2,1)
	p=69*signum
	_pair(3,p,[0,0,16],[p,0,0,16],[p,16],"slow",9 if up else 6,0)
	p=70*signum
	_pair(3,p,[0,1,2,3,0,1],[p,"b" if up else "a","end","c"],[p,"b" if up else "a","end",1],"extra",2 if up else 1,0)
	p=71*signum
	_pair(3,p,[10,16,0],[p,10,16],[p,0,16],"damage",6 if up else 3,2)

func _interactions():
	label="同名叠放、限次与跨轮"
	var f=_deal(0,[64,-64,1,0,18,0,0,1,18,0,1],{"relics":[0]})
	_sequence(f,[64,-64,1,0])
	var icons=f.view().powers
	_check(icons.size()==1 and icons[0].stacks==2 and icons[0].upgraded==1,"one stack for base and upgrade")
	_check(icons[0].values.swallow_pin==3 and "3羽" in icons[0].text,"stacked text uses the real total")
	_check(f.s.feather==4 and f.s.boon_marks==["swallow_pin"],"two switches only pay once")
	_sequence(f,["end",0,1])
	_check(f.s.feather==6,"next turn can activate up to six")
	f=_sequence(_deal(0,[64,1,-64,32,0],{"relics":[0]}),[64,1,-64])
	var late=_copy(f)
	_act(f,32)
	_act(late,0)
	_check(f.s.feather==2 and f.s.boons.swallow_pin==3 and f.s.boon_marks==["swallow_pin"],"late copy cannot refresh a spent benefit")
	_check(late.s.feather==3 and late.s.boon_marks==f.s.boon_marks,"only 燕尾斩's own text can add a feather")

	label="寄出与重读"
	f=_deal(0,[64,64,1])
	var legacy=f.save_data()
	legacy.erase("boons")
	legacy.erase("boon_marks")
	_check(Fight.new().load_data(legacy),"old save before acquiring powers")
	_sequence(f,["mail"])
	_check(f.view().powers.is_empty() and f.s.boons.is_empty(),"mail cannot activate a power")
	_sequence(f,[64,1])
	_check(f.s.feather==1 and f.view().powers[0].stacks==1,"exactly one identical copy omitted")
	_copy(f)
	var broken=f.save_data()
	broken.boons.swallow_pin=99
	_check(not Fight.new().load_data(broken),"reject unearned totals")
	broken=f.save_data()
	broken.boon_marks.append("swallow_pin")
	_check(not Fight.new().load_data(broken),"reject two charges of a once-per-turn rule")
	broken=f.save_data()
	broken.boon_marks.append("geese")
	_check(not Fight.new().load_data(broken),"reject a cooldown from another card")

	label="信物、自动转化与轮初结算"
	f=_sequence(_deal(0,[65,61,32],{"relics":[39]}),[65,61,32])
	_check(f.s.feather==1 and f.s.flashes==1 and f.s.block==6,"三羽簪 consumes feathers and triggers 拂衣诀")
	f=_sequence(_deal(1,[65,39,44]),[65,39,44,"end"])
	_check(f.s.cargo==3 and f.s.block==3 and f.s.resource==4,"归航残舰 spends cargo before the new hand")
	f=_sequence(_deal(2,[67,61,0,0,0,2]),[67,61,"end"])
	_check(f.s.ash==3 and f.s.foe_max-f.s.foe_hp==6 and f.s.foe_block==7,"梦海潮汐 burns ash and pierces armor")
	_act(f,2)
	_check(f.s.ash==1 and f.s.foe_max-f.s.foe_hp==6,"second ash use cannot fire again")
	f=_sequence(_deal(1,[69,-1],{"enemy":5}),[69,-1,"end"])
	_check(f.s.foe_hp==f.s.foe_max,"an enemy taking a setup turn is not a block")

	label="抽牌、鸣铃与手牌上限"
	f=_sequence(_deal(2,[-68,-33,-33,-33,-33,15,5,12]),[-68,-33,-33,-33,-33])
	_check(f.s.hand.size()==10 and not f.s.draw.is_empty(),"real hand full with cards remaining")
	var left=f.s.draw.size()
	_act(f,"a")
	_check(f.s.hand.size()==10 and f.s.draw.size()==left,"full hand neither overdraws nor discards")
	f=_sequence(_deal(3,[69,0,-26]),[69,0,-26])
	_check(f.s.chimes==2 and f.s.slow==6,"two explicit bells, one reserve shield")
	_act(f,"end")
	_check(f.s.block==6 and f.s.slow==0,"reserved shield consumed once")
