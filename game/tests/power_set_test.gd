extends SceneTree
## Fixed hands + two legal branches from the same save. No stat writes,
## no attack-plan overrides and no random pilot. Negative numbers mean + cards.
const Fight=preload("res://scripts/fight.gd")
const Book=preload("res://scripts/book.gd")
const Powers=preload("res://scripts/powers.gd")
const SEED=4181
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
	return false

func _mass(s:Dictionary)->int:
	return s.draw.size()+s.discard.size()+s.hand.size()+s.gone.size()+s.spent.size()

func _act(f,op)->bool:
	var old=f.save_data()
	var shadow=_copy(f)
	if op is int:
		var i=f.s.hand.find(_id(f.s.hero,op))
		_check(i>=0,"missing card "+str(op)+" in "+str(f.s.hand))
		_check(not f.preview(i).is_empty(),"preview "+str(op))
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
	_pair(0,p,[32,2],[p,32],[p,2],"feather",3 if up else 1,1 if up else 0)
	p=65*signum
	_pair(0,p,[11,19],[p,11,19],[p,19,11],"block",8 if up else 6,2)
	p=66*signum
	_pair(0,p,[1,0],[p,1,0],[p,0,1],"damage",15 if up else 10,8 if up else 5)
	p=67*signum
	_pair(0,p,[49,0],[p,49],[p,0],"next",6 if up else 4,0)
	p=68*signum
	_pair(0,p,[0,0,6],[p,0,6],[p,0,0],"block",14 if up else 11,0)
	p=69*signum
	_pair(0,p,[0,2],[p,0,"end"],[p,2,"end"],"block",3 if up else 2,0)
	p=70*signum
	_pair(0,p,[1,0,1],[p,1,0],[p,1,1],"resource",3 if up else 2,0)
	p=71*signum
	_pair(0,p,[0,0,1],[p,0,0],[p,1,0],"extra",2 if up else 1,0)
	p=64*signum
	_pair(0,p,[0,2],[p,0],[p,2],"feather",3 if up else 1,1 if up else 0)

func _anchor(signum:int):
	var up=signum<0
	var p=64*signum
	_pair(1,p,[1],[p,1],[1,p],"cargo",3 if up else 2,0)
	p=65*signum
	_pair(1,p,[0,2],[p,0,2],[p,0],"resource",4 if up else 3,0)
	p=66*signum
	_pair(1,p,[10,38],[p,10,38],[38,10,p],"block",9 if up else 6,0)
	p=67*signum
	_pair(1,p,[37,15],[p,37,"end"],[p,15,"end"],"cargo",5 if up else 3,0)
	p=68*signum
	_pair(1,p,[10,2,1],[p,10,2],[p,10,1],"next",8 if up else 5,0)
	p=69*signum
	_pair(1,p,[7],[p,7,"end"],[p,"end"],"damage",11 if up else 8,2 if up else 0)
	p=70*signum
	_pair(1,p,[2,0],[p,2,0],[p,2],"block",11 if up else 8,0)
	p=71*signum
	_pair(1,p,[60,10,10],[p,60,10,10,"end"],[p,10,10,"end"],"resource",6 if up else 4,2 if up else 1)

func _ink(signum:int):
	var up=signum<0
	var p=64*signum
	_pair(2,p,[15],[p,15],[15,p],"resource",3 if up else 1,1 if up else 0)
	p=65*signum
	_pair(2,p,[14,32],[p,14,32],[p,14],"block",4 if up else 2,0)
	p=66*signum
	_pair(2,p,[14],[p,14,"end"],[p,"end"],"block",5 if up else 3,0)
	p=67*signum
	_pair(2,p,[14,32],[p,14,32],[14,32,p],"damage",24 if up else 19,15)
	p=68*signum
	_pair(2,p,[5,15,5],[p,5,15],[p,5,5],"hand_size",4 if up else 3,2)
	p=69*signum
	_pair(2,p,[5,15,5],[p,5,15],[p,5,5],"slow",6 if up else 4,0)
	p=70*signum
	_pair(2,p,[5],[p,5],[5,p],"resource",4 if up else 3,2)
	p=71*signum
	_pair(2,p,[15,2,5],[p,15,2],[p,5,2],"resource",8 if up else 6,3)

func _market(signum:int):
	var up=signum<0
	var p=64*signum
	_pair(3,p,[19,9],[p,19,9],[p,9,19],"chips",2 if up else 1,0)
	p=65*signum
	_pair(3,p,[34,26],[p,34,26],[p,34],"next",6 if up else 4,0)
	p=66*signum
	_pair(3,p,[34,34],[p,34,34,"end"],[p,"end"],"block",6 if up else 4,0)
	p=67*signum
	_pair(3,p,[17,10,7,3,0,9],[p,17,10],[p,17],"next",6 if up else 4,0)
	p=68*signum
	_pair(3,p,[17,19,7,3,9,0],[p,17,19],[p,17],"chips",3 if up else 2,0)
	p=69*signum
	_pair(3,p,[8,9,40,7,9],[p,8,9,40],[p,40],"slow",9 if up else 6,0)
	p=70*signum
	_pair(3,p,[17,19,7,3,9,0],[p,17,19],[p,17],"extra",2 if up else 1,0)
	p=71*signum
	_pair(3,p,[10,10,17],[p,10,10],[p,10,17],"damage",4 if up else 2,0)
	p=64*signum
	_pair(3,p,[0,9],[p,0,9],[p,9,0],"chips",2 if up else 1,0)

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
	_check(late.s.feather==2 and late.s.boon_marks==f.s.boon_marks,"neither blade repeats a spent trigger")

	label="重读与重复安装"
	f=_deal(0,[64,64,1])
	var legacy=f.save_data()
	legacy.erase("boons")
	legacy.erase("boon_marks")
	_check(Fight.new().load_data(legacy),"old save before acquiring powers")
	var untouched=f.save_data()
	f.outlook(0)
	_check(not f.ability(0) and f.s==untouched and f.view().powers.is_empty(),"viewing a power or art cannot install it")
	_sequence(f,[64,1])
	_check(f.s.feather==1 and f.view().powers[0].stacks==1,"only the played copy was installed")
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
	f=_sequence(_deal(0,[65,11,11],{"relics":[39]}),[65,11,11])
	_check(f.s.feather==1 and f.s.flashes==1 and f.s.block==6,"三羽簪 spends three feathers exactly once")
	f=_sequence(_deal(1,[-65,-44]),[-65,-44,"end"])
	# 轮末留 1 棘，轮初第一次得盾再加 2，消耗舱又加 2。
	_check(f.s.cargo==1 and f.s.block==2 and f.s.resource==5 and f.s.boon_marks==["hook_vine"],"two cargo converted once")
	f=_sequence(_deal(2,[67,14,32,32],{"relics":[0]}),[67,14,32])
	_check(f.s.boon_marks==["firefly"] and f.s.foe_max-f.s.foe_hp==19,"ink payment adds one piercing hit")
	var hp=f.s.foe_hp
	var bonus=f.s.resource
	_check(f.s.postmark==[0,1],"two blade stamps add four damage to the next hit")
	_act(f,32)
	_check(f.s.foe_hp==hp-6-4-ceili(bonus*.5)*3 and f.s.boon_marks==["firefly"],"second ink payment cannot fire again")
	f=_sequence(_deal(1,[69,-1],{"enemy":5}),[69,-1,"end"])
	_check(f.s.foe_hp==f.s.foe_max,"an enemy taking a setup turn is not a block")

	label="抽牌、鸣铃与手牌上限"
	f=_sequence(_deal(2,[-40,-40,-40,1,2,6,6,6,6,6,6,6]),[-40,-40])
	_check(f.s.hand.size()==9,"nine cards before overdraw")
	var left=f.s.draw.size()
	_act(f,-40)
	_check(f.s.hand.size()==10 and f.s.draw.size()==left-2,"only draw the cards that fit")
	f=_sequence(_deal(3,[69,8,9,40,40,7,7]),[69,8,9,40,40])
	_check(f.s.chimes==2 and f.s.slow==6,"two explicit bells, one reserve shield")
	_act(f,"end")
	_check(f.s.block==6 and f.s.slow==0,"reserved shield consumed once")
