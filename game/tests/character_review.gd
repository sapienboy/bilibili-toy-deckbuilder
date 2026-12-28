extends SceneTree
## Curated character design checks. No action search or random policy.
## The same JSON save serves all variants of an action. We never assign
## combat gauges, enemy plans, HP, card zones, or trigger flags after start().
const Fight=preload("res://scripts/fight.gd")
const Book=preload("res://scripts/book.gd")
const Registry=preload("res://scripts/registry.gd")
const SEED=4181
const ART={"a":0,"b":1,"c":2}
const NEW_RANKS=[2,3,2,3,2,3,2,3,3,4,3,4]
const EXHAUST=[
	[54,58,59,61],[54,60,61],[54,61],[52,54,55,58]
]
var b=Book.new()
var checks=0
var failures=0
var seen={}
var relic_seen={}
var talent_seen={}
var cases=0
var plays=0
var actions=0
var label=""

func _init():
	_catalogue()
	for plus in [false,true]:
		_blades(plus)
		_hold(plus)
		_dream(plus)
		_bells(plus)
	_arts()
	_talents()
	_long_turn()
	_keeper_items()
	_relic_interactions()
	check(seen.size()==96,"48 cards and 48 upgrades")
	check(talent_seen.size()==16,"every talent branch")
	check(relic_seen.size()==78,"36 common, 24 personal and 18 earned relics")
	print("Character review: ",seen.size(),"/96 new card faces, ",talent_seen.size(),"/16 talents, ",relic_seen.size(),"/78 relics, ",cases," fixtures, ",plays," card plays, ",actions," actions, ",checks," checks, ",failures," failures.")
	quit(int(failures>0))

func check(ok:bool,why:String):
	checks+=1
	if not ok:
		failures+=1
		if failures<=80:printerr("FAIL ",label,"  ",why)

func _id(h:int,n:int)->String:
	return "%d_%02d"%[h,absi(n)]+("+" if n<0 else "")

func _catalogue():
	var names=[]
	var profiles=[]
	for h in 4:
		label=b.hero(h).name
		var ids=b.collection_ids(h)
		var ranks=[0,0,0,0,0]
		check(ids.size()==72 and b.reward_ids(h).size()==60,"base/earned split")
		for id in ids:
			var card=b.card(id)
			var improved=b.card(id+"+")
			ranks[card.rank]+=1
			check(card.name not in names,"duplicate name "+card.name)
			names.append(card.name)
			var profile=[card.cost,card.suit,card.text]
			check(profile not in profiles,"duplicate face "+card.name)
			profiles.append(profile)
			check(card.hero==h and card.art==ids.find(id),"art belongs to owner "+id)
			check(card.name+"+"==improved.name and card.suit==improved.suit and card.art==improved.art,"upgraded identity")
			check(card.fx!=improved.fx or card.cost!=improved.cost or card.grants!=improved.grants,"unchanged upgrade "+id)
			if card.art in range(52,64):check(card.rank==NEW_RANKS[card.art-52] and card.rank==improved.rank,"earned rarity")
		check(ranks==[4,23,23,17,5],"rarities after all sea clears")
		for sea in 6:
			var initial={}
			var keeper=b.boss_pool(sea)[2]
			var frozen=Registry.snapshot(initial,h)
			Registry.award(initial,h,sea,keeper)
			check(b.reward_ids(h,frozen)==b.ids(h)+ids.slice(64,72),"frozen pool")
			check(b.reward_ids(h,Registry.snapshot(initial,h))==b.ids(h)+ids.slice(52+2*sea,54+2*sea)+ids.slice(64,72),"earned pair")
			check(b.reward_ids((h+1)%4,Registry.snapshot(initial,(h+1)%4))==b.reward_ids((h+1)%4),"other hero remains locked")

# The first N draws are authored for each exercise. To keep the ordinary
# shuffle, run a marker deck through start() once, then arrange the input deck
# by the observed permutation. The pilot receives all unused starter cards.
# Negative input numbers mean upgraded versions of the named card.
func _deal(h:int,order:Array,opts:Dictionary={}):
	cases+=1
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
	var enemy=cfg.get("enemy",[11,13,15][cfg.chapter-1])
	cfg.deck=b.collection_ids(h).slice(0,requested.size())
	check(cfg.deck.size()==requested.size(),"marker capacity")
	var probe=Fight.new()
	probe.start(cfg,enemy,false,SEED)
	var pile=probe.s.draw.duplicate()
	pile.reverse()
	var sequence=probe.s.hand+pile
	for i in sequence.size():
		cfg.deck[b.card(sequence[i]).art]=requested[i]
	var f=Fight.new()
	f.start(cfg,enemy,false,SEED)
	var remaining=f.s.draw.duplicate()
	remaining.reverse()
	check(f.s.hand+remaining==requested,"prescribed deal")
	return f

func _copy(f):
	var restored=Fight.new()
	check(restored.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"restore checkpoint")
	check(restored.s==f.s,"checkpoint contents")
	return restored

func _live(s:Dictionary)->int:
	return s.hand.size()+s.draw.size()+s.discard.size()

func _physical(s:Dictionary)->Array:
	var cards=s.hand+s.draw+s.discard+s.spent+s.gone+s.get("singed",[])
	cards.erase("wet")
	cards.sort()
	return cards

func _execute(f,op)->bool:
	if op is int:return f.play(f.s.hand.find(_id(f.s.hero,op)))
	if op=="end":return f.end_turn()
	if op=="send":return f.mail(0)
	return f.ability(ART[op])

func _step(f,op)->bool:
	var old=f.save_data()
	if op is int:
		plays+=1
		var i=old.hand.find(_id(old.hero,op))
		if i<0:
			check(false,"missing "+str(op)+" in "+str(old.hand))
			return false
		check(f.preview(i)!="","empty preview")
		check(f.save_data()==old,"preview side effects")
	elif op in ART:
		check(f.ability_info().options[ART[op]].enabled,"unavailable art "+op)
		check(f.save_data()==old,"ability menu side effects")
	var shadow=_copy(f)
	var ok=_execute(f,op)
	actions+=1
	check(ok,"failed action "+str(op)+" energy "+str(old.energy))
	if not ok:return false
	check(_execute(shadow,op) and shadow.s==f.s,"same action after reload "+str(op))
	var s=f.s
	check(s.energy>=0 and s.hand.size()<=Book.HAND_LIMIT,"energy and hand bounds")
	check(s.feather in range(7) and s.cargo in range(25) and s.dream in range(37) and s.ash in range(13) and s.chips in range(9),"resource bounds")
	check(s.bells<=2,"automatic bell budget")
	check(s.known_top=="" or (not s.draw.is_empty() and s.draw.back()==s.known_top),"valid declared top")
	check(_physical(old)==_physical(s),"card identities and multiplicity across all piles")
	var spent=s.spent.duplicate()
	var stowed=s.gone.count("1_21")+s.gone.count("1_21+")
	for id in s.returning:
		if not b.card(id).fx.any(func(fx):return fx[0]=="returnhand"):
			check(stowed>0 and b.card(id).cost>0,"a paid reservation requires a berth")
			stowed-=1
		check(id in spent,"each reservation belongs to a spent card")
		spent.erase(id)
	if op is int or op=="send":
		var recall=op is int and old.hero==0 and absi(op)==44 and Fight.Links.last_blade(old)!=""
		var hold=op is int and old.hero==1 and absi(op)==21 and s.returning.size()>old.returning.size()
		check(_live(s)==_live(old)-1+int(recall)-int(hold),"only declared transfers may move an additional sheet")
	if op in ART:
		check(s.art_used and s.played==old.played and s.stamps==old.stamps and _live(s)<=_live(old),"art does not manufacture cards or stamps")
		var after=f.save_data()
		for i in 3:check(not f.ability(i) and after==f.s,"second art in a turn")
	return true

func _sequence(f,ops:Array):
	for op in ops:
		if not _step(f,op):break
	return f

func _expect(f,expected:Dictionary,prior:Dictionary={}):
	for key in expected:
		var val
		if key=="damage":val=prior.foe_hp-f.s.foe_hp
		elif key=="drawn":val=prior.draw.size()-f.s.draw.size()
		elif key=="hand_count":val=f.s.hand.size()
		elif key.begins_with("d_"):
			var field=key.substr(2)
			val=f.s[field]-prior[field]
		else:val=f.s[key]
		check(val==expected[key],"%s expected %s, got %s"%[key,str(expected[key]),str(val)])

# Run the named card after its enabling decisions and repeat with the
# contrasting decisions from the same opening. Check deltas from that play.
func _new(h:int,n:int,plus:bool,ops:Array,expect:Dictionary,contrast:Dictionary,order:Array=[],opts:Dictionary={},opposite:Array=[]):
	var card=-n if plus else n
	var id=_id(h,card)
	label=b.card(id).name
	if order.is_empty():
		order=[n]
		for op in ops:
			if op is int:order.append(op)
	else:order=order.duplicate()
	check(n in order,"fixture includes target")
	order[order.find(n)]=card
	var opening=_deal(h,order,opts)
	var used=_copy(opening)
	for path in 2:
		var f=used if path==0 else opening
		_sequence(f,ops if path==0 else opposite)
		var before=f.save_data()
		if _step(f,card):
			_expect(f,expect if path==0 else contrast,before)
			check((id in f.s.gone)==(n in EXHAUST[h]),"exhaustion")
			check((id in f.s.spent)==(n not in EXHAUST[h]),"ordinary use")
			seen[id]=true
	return used

func _blades(u:bool):
	_new(0,52,u,[49],{"d_block":9 if u else 8,"d_feather":1,"d_flashes":1,"damage":7},{"d_flashes":0,"d_feather":1,"block":7 if u else 6})
	_new(0,53,u,[7],{"damage":9 if u else 7,"open":3,"feather":1},{"open":2 if u else 0,"feather":0})
	_new(0,54,u,[0,"b"],{"drawn":2 if u else 1,"feather":2,"d_block":4,"last":1},{"drawn":1 if u else 0,"feather":0,"last":2})
	_new(0,55,u,[7],{"damage":22 if u else 18,"d_impacts":3,"feather":0,"returning":["0_55+"] if u else []},{"damage":14 if u else 12,"d_impacts":2,"feather":1,"returning":[_id(0,-55 if u else 55)]},[55,11,7,1,2],{},[11,"b"])
	_new(0,56,u,[0,1,"c"],{"d_block":8 if u else 7,"feather":1,"resource":3,"last":2},{"feather":1 if u else 0,"resource":0})
	_new(0,57,u,[0],{"block":3 if u else 2,"feather":1,"d_energy":-1,"drawn":0,"combo":"星邮"},{"block":0,"feather":0,"stamps":[2,2]})
	var wait=_new(0,58,u,[7],{"drawn":2 if u else 1,"future":1},{"drawn":1 if u else 0,"future":1})
	_step(wait,"end")
	_expect(wait,{"energy":4,"future":0})
	var courier=_new(0,59,u,[28],{"damage":8 if u else 7,"repeat":1,"flashes":1},{"repeat":1 if u else 0},[28,59,0],{"relics":[36]})
	var prior=courier.save_data()
	_step(courier,0)
	_expect(courier,{"damage":12,"repeat":0,"postmark":[0,2]},prior)
	_new(0,60,u,[7],{"damage":14 if u else 12,"foe_block":1,"feather":4 if u else 3,"flashes":1},{"damage":14 if u else 12,"foe_block":8,"feather":2 if u else 0},[],{"enemy":2})
	var folded=_new(0,61,u,[7],{"feather":6,"speed":2,"inkling":1},{"feather":4,"speed":2,"inkling":1},[61,7,46,28])
	prior=folded.save_data()
	var swallows=_copy(folded)
	_step(folded,46)
	_expect(folded,{"damage":8,"drawn":0,"flashes":0,"weak":1},prior)
	_step(swallows,28)
	_expect(swallows,{"damage":17,"drawn":1,"flashes":1,"feather":5},prior)
	_new(0,62,u,[0,6,11],{"d_block":15 if u else 11,"d_flashes":1,"damage":7},{"cut":0,"d_flashes":0},[62,0,6,11,2],{},[0,2])
	_new(0,63,u,[7],{"damage":39 if u else 35,"feather":0,"d_impacts":4,"flashes":1},{"damage":29 if u else 27,"d_impacts":3},[],{"relics":[0]})

func _hold(u:bool):
	var anchor=_new(1,52,u,[26,"a"],{"cargo":10 if u else 9,"slow":5,"extra":1},{"cargo":5 if u else 4,"slow":5,"extra":1 if u else 0})
	_step(anchor,"end")
	_expect(anchor,{"block":5,"slow":0,"hand_count":6})
	var prior=anchor.save_data()
	_step(anchor,"b")
	_expect(anchor,{"cargo":0,"d_foe_block":-13,"damage":1 if u else 0},prior)
	_new(1,53,u,[60],{"damage":19 if u else 15,"hold":1},{"hold":0},[],{"relics":[0,6]})
	_new(1,54,u,[1],{"cargo":7 if u else 5,"block":1,"drawn":1},{"cargo":2 if u else 0,"block":0,"drawn":1})
	_new(1,55,u,[33,"a"],{"cargo":11,"d_resource":2,"block":10 if u else 8,"hold":1},{"resource":2,"hold":1 if u else 0})
	_new(1,56,u,[1,30],{"resource":1,"d_cargo":0,"d_block":7 if u else 6},{"resource":3,"cargo":4,"block":7 if u else 6})
	_new(1,57,u,[33,"b"],{"damage":12,"block":8},{"damage":12 if u else 4,"block":8},[],{},[33])
	_new(1,58,u,[1],{"drawn":3 if u else 2,"cargo":6,"block":0},{"drawn":3 if u else 2,"cargo":0})
	_new(1,59,u,[26,"a"],{"damage":14 if u else 12,"d_resource":1,"cargo":5},{"damage":11 if u else 9,"resource":0})
	var rib=_new(1,60,u,[2],{"cargo":11,"rust":1},{"cargo":9,"rust":1})
	_step(rib,"end")
	_expect(rib,{"resource":4 if u else 2})
	var roll=_new(1,61,u,[26,"a"],{"stay":3,"converter":4,"dock":1},{"converter":4,"dock":1})
	_step(roll,"end")
	_expect(roll,{"block":5,"cargo":6 if u else 1,"resource":4,"stay":2})
	_new(1,62,u,[2,10,"a"],{"damage":29 if u else 24,"cargo":2,"d_impacts":5,"cut":0},{"damage":14 if u else 12,"d_impacts":2})
	_new(1,63,u,[10],{"damage":25 if u else 23,"resource":3,"block":25 if u else 23},{"damage":20 if u else 18,"resource":2})

func _dream(u:bool):
	_new(2,52,u,[2,"a"],{"d_resource":3 if u else 2,"ash":2,"extra":1,"dream":4},{"resource":5 if u else 4,"ash":2,"extra":1 if u else 0})
	_new(2,53,u,[6,"end"],{"dream":8,"dream_age":0,"d_block":10 if u else 8,"block":12 if u else 10},{"dream":0,"d_block":8 if u else 6,"block":10 if u else 8},[6,0,1,2,3,53],{},["end"])
	_new(2,54,u,[14],{"damage":4 if u else 2,"d_resource":3,"ash":3},{"resource":3 if u else 0})
	_new(2,55,u,[6,"a"],{"dream":25 if u else 23,"damage":8 if u else 6,"foe_block":8},{"damage":2,"dream":11 if u else 9,"foe_block":8},[],{"enemy":2})
	_new(2,56,u,[6,14,"end"],{"d_block":8 if u else 7,"block":10 if u else 9,"d_resource":3,"ash":0},{"ash":0 if u else 3,"d_resource":3 if u else 0},[6,14,1,2,3,56],{},[14,"end"])
	_new(2,57,u,[6],{"damage":14 if u else 11,"resource":2,"ash":0,"dream":10},{"dream":0,"damage":8 if u else 5})
	_new(2,58,u,[6,"end","end"],{"dream_age":0,"dream":19 if u else 17},{"dream":7 if u else 5},[6,0,1,2,3,0,1,2,3,1,58],{},["end","end"])
	var dew=_new(2,59,u,[6,"a"],{"block":9 if u else 7,"resource":4,"dream":0,"stay":1},{"dream":4,"resource":5,"stay":1},[],{},[6])
	_step(dew,"end")
	_expect(dew,{"resource":4,"stay":0})
	_new(2,60,u,[6,"a",5],{"damage":22 if u else 18,"resource":0,"ash":3 if u else 1,"dream":14},{"damage":12 if u else 10,"dream":4,"resource":5,"ash":2 if u else 0},[],{},[6])
	var tides=_new(2,61,u,[14],{"mist":2,"converter":2,"ash":7},{"ash":4,"resource":2})
	_step(tides,"end")
	_expect(tides,{"ash":6,"resource":6})
	_new(2,62,u,[14],{"damage":10 if u else 7,"foe_block":5,"ash":2 if u else 0,"d_energy":0},{"foe_block":8,"d_energy":-1},[],{"enemy":2})
	_new(2,63,u,[14],{"dream":18 if u else 16,"damage":9 if u else 6,"ash":0,"foe_block":8},{"dream":12 if u else 10,"damage":6 if u else 3},[],{"enemy":2})

func _bells(u:bool):
	_new(3,52,u,[0,"a"],{"drawn":1,"chips":0,"resource":1,"block":5 if u else 4},{"drawn":0,"chips":0},[0,52,1,1,2,0])
	_new(3,53,u,[0,"a","end","c"],{"damage":9 if u else 7,"d_foe_block":-9,"block":0,"chips":0},{"damage":0,"d_foe_block":-9 if u else -7,"block":2,"chips":3},[0,1,1,2,3,0,53,1,2,3,2,1],{"relics":[54]},[0,"a","end"])
	_new(3,54,u,[0],{"known_top":"3_01","chimes":0,"resource":3,"chips":int(u)},{"known_top":"3_01","resource":2,"chips":int(u)},[0,54,2,1,3,0,1])
	_new(3,55,u,[0,0],{"drawn":4,"chimes":1,"energy":3},{"drawn":1,"chimes":1})
	_new(3,56,u,[0,"a"],{"drawn":1,"win_bet":false,"block":11 if u else 10},{"drawn":1 if u else 0,"chips":2},[0,56,1,1,2,3,0],{"relics":[54]})
	_new(3,57,u,[16,"a"],{"damage":8 if u else 7,"d_chips":0 if u else -2,"d_chimes":1},{"d_chips":0,"chimes":0},[16,57,1,1,2,2,0],{"relics":[54]})
	var clock=_new(3,58,u,[0],{"chips":2 if u else 1,"known_top":"3_00","resource":2},{"known_top":"3_00","resource":1},[0,58,1,1,2,2,0])
	_step(clock,"a")
	_expect(clock,{"win_bet":true,"chips":3 if u else 2,"known_top":""})
	var swapped=_new(3,59,u,[0],{"known_top":"3_03","d_resource":0,"drawn":0,"block":11 if u else 7},{"known_top":"3_03","drawn":0},[0,59,2,3,1,1,0])
	check(swapped.s.hand.back()=="3_01" and "3_03" not in swapped.s.hand,"old top enters hand, costly sheet goes on top")
	_step(swapped,2)
	check(swapped.s.hand.back()=="3_03","ring retrieves the exact top")
	_step(swapped,"a")
	_expect(swapped,{"win_bet":true,"hedge":0,"energy":1})
	_new(3,60,u,[0],{"chips":1,"drawn":2 if u else 1,"known_top":"3_01" if u else "3_02"},{"chips":2,"known_top":"3_01" if u else "3_02"},[0,60,1,1,2,0,2,1])
	_new(3,61,u,[2],{"damage":30 if u else 24,"chips":0,"chimes":1,"d_impacts":4},{"damage":30 if u else 24,"chips":0},[],{"relics":[54]})
	_new(3,62,u,[0,"a"],{"drawn":2,"damage":3,"block":7 if u else 6},{"drawn":2 if u else 0,"damage":0},[0,62,1,1,2,0])
	_new(3,63,u,[0,"a"],{"damage":30 if u else 28,"d_impacts":4,"chips":0},{"damage":22 if u else 20,"d_impacts":3},[0,63,1,1,2,0],{"relics":[54]})

# These alternatives begin at a genuine, shared decision checkpoint. The
# first branch spends now; the second leaves the same active ability unused.
func _duel(h:int,order:Array,prefix:Array,left:Array,right:Array,opts:Dictionary={}) -> Array:
	label=b.hero(h).name+" timing "+str(cases)
	var start=_sequence(_deal(h,order,opts),prefix)
	return [_sequence(_copy(start),left),_sequence(_copy(start),right)]

func _arts():
	var t=_duel(0,[1,42,0],[1,42],["a",0],[0])
	_expect(t[0],{"resource":2,"flashes":0,"cut":0,"postmark":[3,1]})
	_expect(t[1],{"resource":0,"flashes":1,"cut":0,"postmark":[3,1]})
	check(t[0].s.foe_hp-t[1].s.foe_hp==1 and t[1].s.block-t[0].s.block==2,"waiting reaches the edge threshold")
	t=_duel(0,[0,1,0],[0,1],["c",0],[0])
	check(t[0].s.cut==0 and t[0].view().incoming==9 and t[1].view().incoming==9,"conversion reserves protection for the next card")
	check(t[1].s.foe_hp==t[0].s.foe_hp and t[1].s.postmark==[0,1] and t[0].s.postmark==[3,1],"next-turn blade or interception")

	t=_duel(1,[33,1],[33,1],["a","end","b"],["end","b"])
	_expect(t[0],{"hp":64,"foe_block":0,"cargo":0})
	_expect(t[1],{"hp":74,"foe_block":10,"cargo":0})
	check(t[0].view().incoming==0 and t[1].view().incoming>10,"a dangerous deposit buys next-turn interruption")
	t=_duel(1,[33,1],[33,1],["a"],[])
	check(t[0].view().incoming-t[1].view().incoming==10,"deposit leaves four shield, retaining all prevents ten more")

	t=_duel(2,[6],[6],["a","end","b"],["end","b"])
	check(t[1].s.foe_hp-t[0].s.foe_hp==5 and t[1].s.resource==3,"depositing early versus keeping ink")
	t=_duel(2,[6,36,-35],[6,36],["a",-35],[-35],{"enemy":0,"relics":[0]})
	check(t[0].s.foe_hp==16 and t[1].s.outcome=="win","leaving the ink in place can finish now")

	t=_duel(3,[0,58,6,53,2,0,1,2],[0,58],["a",6],[6])
	check(t[0].s.foe_hp+8==t[1].s.foe_hp and t[0].s.chips==t[1].s.chips+1,"a certain guess buys immediate pressure")
	check(t[0].s.chimes==0 and t[1].s.chimes==1 and t[0].s.energy+1==t[1].s.energy,"saving the bell buys energy")
	var again=_duel(3,[0,58,6,53,2,0,1,2],[0,58,"a",6],["end","c"],["end"])
	check(again[0].s.luck==0 and again[1].s.luck==1,"settling clears the streak")
	check(again[1].s.foe_block-again[0].s.foe_block==4,"one correct prediction settles for four")
	check("收摊可打4伤" in " ".join(again[1].view().buffs),"cash-out tip matches settlement")

# Compare alternative path choices at a chapter boundary with the same deck,
# intent, seed, prior talent and operations. Only one advancement changes.
func _twins(h:int,tier:int,order:Array,ops:Array,opts:Dictionary={}) -> Array:
	var trials=[]
	for i in 2:
		var cfg={"chapter":tier+1,"talent":i if tier==1 else 0,"awakening":i if tier==2 else -1}
		cfg.merge(opts,true)
		var advance=b.talent(h,tier,i)
		label=advance.name
		var f=_deal(h,order,cfg)
		check(advance.name in " ".join(f.view().buffs),"talent listed")
		talent_seen[advance.name]=true
		trials.append(_sequence(f,ops))
	return trials

func _talents():
	var t=_twins(0,1,[5,4],[5,"a",4])
	check(t[0].s.resource==2 and t[1].s.resource==1,"refund after stance")
	t=_twins(0,1,[5,1,1],[5,"b",1,1,"end"])
	check(t[1].s.block==3 and t[0].s.block==2,"carry excess in addition to the seal's next-round shield %d/%d"%[t[1].s.block,t[0].s.block])
	t=_twins(0,2,[0,0,0],[0,0,0])
	check(t[0].s.flashes==1 and t[1].s.flashes==0 and t[1].s.foe_hp-t[0].s.foe_hp==7,"three red stamps")
	t=_twins(0,2,[0,1,2],[0,1,2])
	check(t[1].s.energy==1 and t[0].s.energy==0 and t[1].s.hand.size()==t[0].s.hand.size()+1,"bridge gives back a card and energy")

	t=_twins(1,1,[1,26],[1,26,"a","end"])
	_expect(t[0],{"cargo":16,"resource":1})
	_expect(t[1],{"cargo":10,"resource":4})
	t=_twins(1,2,[60],[60,"b"])
	check(t[0].s.cargo==7 and t[1].s.cargo==0 and t[0].s.foe_hp==t[1].s.foe_hp,"same shot, partial reserve")
	t=_twins(1,2,[60],[60,"end"])
	for branch in t:
		var before=branch.s.hp
		check(branch.s.last_attack.loss==38 and before==36 and not branch.s.last_attack.actions[0].has("pierced"),"opening song with two unreleased stars")
		check(_step(branch,"c") and branch.s.hp-before==4 and branch.s.hp==40,"heal four")
	_expect(t[0],{"repairs":1,"cargo":7,"hold":0,"block":4})
	_expect(t[1],{"repairs":1,"cargo":9,"hold":1,"block":4})

	t=_twins(2,1,[6],[6,"a","end"])
	check(t[0].s.hp-t[1].s.hp==5 and t[1].s.dream-t[0].s.dream==3,"protection now versus growth")
	t=_twins(2,2,[6],[6,"a","end","b"])
	check(t[0].s.resource==6 and t[1].s.resource==0,"return one third after a voluntary wake")
	t=_twins(2,2,[6],[6,"a","end","end","end"],{"enemy":1})
	check(t[0].s.dream==0 and t[1].s.dream==0 and t[0].s.foe_hp-t[1].s.foe_hp==13,"automatic full versus half")
	check(t[1].s.hand.size()==6 and t[0].s.hand.size()==5,"additional card after ripening")

	var faces=[0,1,1,2,2,0,1]
	t=_twins(3,1,faces,[0,"a"])
	check(t[0].s.win_bet and t[1].s.win_bet and t[0].s.hand.size()-t[1].s.hand.size()==1 and t[0].s.resource==t[1].s.resource,"first wager refund versus free entry")
	t=_twins(3,1,faces,[0,"b"])
	check(not t[1].s.win_bet and t[1].s.block==3 and t[0].s.block==0 and t[1].s.resource-t[0].s.resource==1,"first prediction at no cost, miss protection")
	t=_twins(3,2,faces,[0,"b"],{"talent":1})
	check(t[0].s.hand.size()==5 and t[1].s.hand.size()==4 and t[0].s.luck==0,"keep a missed card, not the streak")
	t=_twins(3,2,[58,0,1,2,3,0,54,1,2,3,0,1,2],[58,"a","end",54,"b"],{"talent":1})
	check(t[1].s.luck==2 and t[0].s.luck==2 and t[1].s.chimes==1 and t[0].s.chimes==0,"reward for two different correct guesses")
	check(t[1].s.energy==t[0].s.energy+1 and t[1].s.hand.size()==t[0].s.hand.size()+1,"streak grants one energy and card")

func _long_turn():
	label="橘九 / explicit versus passive rings"
	var opts={"chapter":3,"talent":0,"awakening":1,"relics":[54,58]}
	var queue=[-50,-26,-40,-39,-54,-6,58,24,5,10,16,32,17,36,55]
	var f=_deal(3,queue,opts)
	var total=_live(f.s)
	_sequence(f,[-50,-26,-40])
	_expect(f,{"bells":0,"chimes":6,"block":29,"hand_count":9})
	_step(f,-39)
	_expect(f,{"bells":1,"chimes":7,"hand_count":10})
	_step(f,-54)
	_expect(f,{"bells":2,"chimes":8})
	_step(f,-6)
	_expect(f,{"bells":2,"chimes":8,"resource":3})
	for op in queue.slice(6):
		_step(f,op)
	check(f.s.energy>0 and f.s.turn==1 and f.s.played==queue.size(),"a long, legal turn")
	check(_live(f.s)==total-queue.size() and f.s.bells==2 and f.s.chimes==10,"explicit triggers still limited by the deck")
	print("Orange courier after ",f.s.played," plays in turn 1: energy ",f.s.energy,", rings ",f.s.chimes," (automatic ",f.s.bells,"), ",_live(f.s)," drawable out of ",total,".")
	# Spend the remaining starter cards in a fixed priority order, allowing no
	# search and no replacement turn. The bound is the original physical deck.
	for i in total-queue.size():
		var chosen=-1
		for index in [2,1,0,3]:
			if _id(3,index) in f.s.hand and b.card(_id(3,index)).cost<=f.s.energy:
				chosen=index
				break
		if chosen<0:break
		_step(f,chosen)
	check(_live(f.s)==3 and f.s.played==total-3 and f.s.turn==1,"no recycling during a long turn")
	check(f.s.energy==0 and f.s.block==73 and _live(f.s)+f.s.played==total,"measured long-turn ceiling")
	print("End of authored turn: ",f.s.played," cards, ",_live(f.s)," still in hand or draw pile, ",f.s.energy," energy, ",f.s.block," block.")
	# The first three cards are identical. Would taking nine extra support
	# actions before the same attack buy more survival or damage this round?
	var stack=[-50,-26,-40,61,-39,-54,-6,58,24,5,10,16,32]
	var support=[-39,-54,-6,58,24,5,10,16,32]
	var t=_duel(3,stack,[-50,-26,-40],[61],support,opts)
	var before_late=t[1].save_data()
	_step(t[1],61)
	var rapid=t[0].save_data()
	var extended=t[1].save_data()
	var fast_damage=rapid.foe_max-rapid.foe_hp
	var late_damage=before_late.foe_hp-extended.foe_hp
	print("Same attack on play ",rapid.played," or ",extended.played,": net card damage ",fast_damage," vs ",late_damage,", block ",rapid.block," vs ",extended.block,", energy ",rapid.energy," vs ",extended.energy,".")
	check(rapid.played==4 and extended.played==13,"two deliberate turn lengths")
	check(fast_damage==36 and late_damage==17 and before_late.foe_block==16,"16 from the guard, 3 from smaller hand")
	var early=_sequence(_copy(t[0]),support)
	# One more support card changes the two stamps. Cashing them in for
	# a complete set on the sixth card also brings the two stars back.
	var stop=_sequence(_copy(t[0]),[support[0]])
	var press=_sequence(_copy(stop),[support[1]])
	check(stop.s.stamps==[0,2] and stop.s.stars==0 and stop.s.block==37 and stop.view().per_hit==20,"two different leftover stamps release two stars")
	check(press.s.stamps.is_empty() and press.s.stars==2 and press.view().per_hit==38,"sixth card spent the remaining stamps")
	check("预计0星" in stop.view().next_intent and "预计4星" in press.view().next_intent,"forecast ignored stamp carry")
	_step(stop,"end")
	_step(press,"end")
	check(stop.s.hp==57 and stop.s.stars==0 and stop.view().per_hit==8,"correct stop survives the next deal")
	check(press.s.hp==57 and press.s.stars==4 and press.view().per_hit==20,"reopened song did not settle")
	check(rapid.foe_hp==early.s.foe_hp and before_late.foe_hp==before_late.foe_max,"support cards do not inflict damage for a full hand")
	check(early.s.chips==8 and extended.chips==6,"early strike leaves two extra chips")
	check(early.s.played==extended.played and early.s.foe_max-early.s.foe_hp==36 and extended.foe_max-extended.foe_hp==17,"same 13 cards, attack first")
	print("Same 13 cards, early vs late attack: net damage ",fast_damage," vs ",late_damage,", chips ",early.s.chips," vs ",extended.chips,".")
	_step(t[0],"end")
	_step(t[1],"end")
	_step(early,"end")
	check(rapid.stars==2 and extended.stars==2 and rapid.block==33 and extended.block==54,"neither four nor thirteen leaves a pair")
	check(t[0].s.last_attack.per_hit==38 and t[1].s.last_attack.per_hit==58,"long play increases the strike before armor")
	for trial in [t[0],t[1],early]:
		var attack=trial.s.last_attack
		var expected_loss=5 if attack.per_hit==38 else 4
		check(trial.s.hp==57-expected_loss and attack.loss==expected_loss and not attack.actions[0].has("pierced"),"the song spends shield before life")
		check(trial.view().hits==3 and trial.view().per_hit==20,"the next song strengthens every segment")
	check(t[0].s.stars==4 and t[1].s.stars==4 and early.s.stars==4,"two stars carry into the next song")
	check(t[0].s.draw.size()==5 and t[1].s.draw.size()==8 and early.s.draw.size()==8 and [t[0],t[1],early].all(func(x):return x.s.hand.count("wet")==1),"remaining draw pile after the next deal")
	check(early.s.hp==53 and early.s.energy==t[1].s.energy and early.s.gone.size()==t[1].s.gone.size(),"early 13 keeps its next-turn preparation")
	_expect(t[0],{"energy":3,"hand_count":5})
	_expect(t[1],{"energy":4,"hand_count":6})
	_expect(early,{"energy":4,"hand_count":6})
	check(t[0].s.gone.size()==3 and t[1].s.gone.size()==10,"seven more cards leave combat on the extended path")
	print("Next turn: hand ",t[0].s.hand.size()," vs ",t[1].s.hand.size(),", energy ",t[0].s.energy," vs ",t[1].s.energy,", cards removed ",t[0].s.gone.size()," vs ",t[1].s.gone.size(),".")
	label="橘九 / 十张手牌、同名牌与下轮收回"
	var packed=_deal(3,[-50,-26,-40,28,28,14,14,11,11,11,11,11,11,11,11],opts)
	_sequence(packed,[-50,-26,-40,28,28,14,14])
	var order=["3_28","3_28","3_14","3_14"]
	check(packed.s.returning==order and packed.s.hand.count("3_11")>=2,"four spent reservations and retained bags")
	var forged=packed.save_data()
	forged.returning.append("3_28")
	check(not Fight.new().load_data(forged),"cannot return the same spent copy twice")
	var draw=packed.s.draw.duplicate()
	draw.reverse()
	_step(packed,"end")
	check(packed.s.hand==order+["wet"]+draw.slice(0,5) and packed.s.hand.size()==Book.HAND_LIMIT,"reserve first and draw only to ten")
	check(packed.s.draw.back()==draw[5] and packed.s.returning.is_empty() and packed.s.extra==0,"leave the next physical card in the pile")

func _keeper_items():
	label="钟芯 / 起锚炮"
	var opts={"chapter":2,"talent":0,"relics":[60],"enemy":2}
	var direct=_deal(1,[0,1,2],opts)
	check(direct.s.foe_block==8 and direct.s.cargo==6,"eight armor before the cannon")
	_step(direct,"b")
	_expect(direct,{"block":6,"resource":2,"foe_block":0})
	_step(direct,0)
	_expect(direct,{"block":6})
	label="钟芯 / 新增潮甲"
	var late=_deal(3,[0,0,19,19,-3],{"chapter":3,"talent":0,"awakening":1,"relics":[60]})
	_sequence(late,[0,0,19,19])
	_expect(late,{"foe_block":16,"block":0})
	_step(late,-3)
	_expect(late,{"foe_block":0,"block":6})
	label="沉日罗盘 / 投递斩杀"
	var seal=_deal(0,[-42,-40,-2,1,1,1,2,0,-28,-46,-22],{"relics":[16,17,19,74,15,2,13]})
	_sequence(seal,[-42,-40,-2,"end",-28,-46,-22])
	_expect(seal,{"phase":2,"foe_block":0,"foe_hp":8,"broken_bell":0})
	_step(seal,"send")
	_expect(seal,{"outcome":"win","broken_bell":1,"foe_hp":0})

# Same opening, same operation sequence, exactly one extra relic. Compare
# pre- and post-unlock behavior through public input, not direct effect calls.
func _relic(id:int,h:int,order:Array,ops:Array,delta:Dictionary,opts:Dictionary={}):
	label=b.relic(id).name
	var without=_sequence(_deal(h,order,opts),ops)
	var with_item=opts.duplicate(true)
	with_item.relics=opts.get("relics",[])+[id]
	var tested=_sequence(_deal(h,order,with_item),ops)
	_expect(tested,delta,without.s)
	relic_seen[id]=true

func _relic_interactions():
	_relic(0,0,[],[],{"d_energy":1})
	_relic(1,0,[5],[5],{"drawn":1})
	_relic(2,0,[0],[0],{"damage":3})
	_relic(3,0,[0,0,1,0],[0,0,1,0],{"damage":4},{"relics":[0]})
	_relic(4,0,[1,1,1],[1,1,1,"end"],{"d_block":1})
	_relic(5,0,[-42,-40],[-42,-40],{"outcome":"win","d_hp":4},{"hp":24,"enemy":0,"relics":[16]})
	_relic(6,0,[],[],{"d_block":10})
	_relic(7,0,[],["end","end"],{"d_block":3})
	_relic(8,0,[],["end"],{"d_hp":8},{"hp":39})
	_relic(9,0,[1],[1],{"d_block":3})
	_relic(10,0,[],["end"],{"hp":1,"outcome":"","d_hp":1},{"hp":10})
	_relic(11,0,[0,1,2],[0,1,2],{"d_hp":4},{"hp":54})
	_relic(12,0,[],["end","end"],{"d_energy":1})
	_relic(13,0,[6],[6],{"damage":4})
	_relic(14,0,[-42,-40],[-42,-40],{"outcome":"win","d_bonus_gold":5},{"enemy":0,"relics":[16]})
	_relic(15,0,[],[],{"hand_count":6,"drawn":1})
	_relic(16,0,[0],[0],{"damage":3,"d_open":1})
	_relic(17,0,[0],[0],{"damage":3})
	_relic(18,0,[0,0,1],[0,0,1],{"drawn":1})
	_relic(19,0,[3],[3],{"d_energy":1})
	_relic(20,0,[6,0,1,0],[6,0,1,0],{"damage":7})
	_relic(21,0,[],[],{"d_block":3})
	_relic(22,0,[],[],{"damage":4,"foe_block":8},{"enemy":2})
	_relic(23,0,[],["end"],{"d_energy":1})
	_relic(24,0,[0,1,0],[0,1,0],{"d_block":3})
	_relic(25,0,[6],[6],{"d_block":5})
	_relic(26,1,[1,1],[1,1],{"damage":4,"foe_block":8},{"enemy":2})
	_relic(27,0,[0,0,1],[0,0,1],{"drawn":2})
	_relic(28,0,[0,1,2],[0,1,2],{"d_next":4})
	_relic(29,0,[1,1,1],[1,1,1,"end"],{"damage":5})
	_relic(30,1,[],["b"],{"d_block":3,"d_next":3},{"chapter":2,"talent":0})
	_relic(31,0,[],["send"],{"d_block":2,"drawn":1})
	_relic(32,1,[],["end"],{"d_weak":1})
	_relic(33,0,[-42,-40],[-42,-40],{"outcome":"win","d_hp":6},{"hp":24,"enemy":0,"relics":[16]})
	_relic(33,0,[-42,-40],[-42,-40],{"outcome":"win","d_hp":0},{"hp":34,"enemy":0,"relics":[16]})
	_relic(34,0,[-4,-2,-49],[-4,-2,-49],{"outcome":"win","d_bonus_gold":2},{"enemy":0,"relics":[0,17]})
	var nine=[-50,-26,-40,-39,-54,-6,58,24,5]
	_relic(35,3,nine,nine,{"d_block":5,"d_next":5},{"relics":[54]})
	_relic(36,0,[0],[0,"b"],{"d_feather":3})
	_relic(37,0,[0],[0,"b"],{"d_next":5})
	_relic(38,0,[49],[49],{"d_feather":2})
	_relic(38,0,[46],[46],{"d_feather":0})
	_relic(39,0,[7,7,1],[7,7,1],{"d_feather":-3,"d_flashes":1,"damage":7,"d_block":2})
	_relic(40,0,[0],[0,"b"],{"d_block":5})
	_relic(40,0,[0],[0,"c"],{"d_next":4})
	_relic(41,0,[3],[3],{"d_open":1})
	_relic(42,1,[1,1,1],[1,1,1],{"d_cargo":5})
	_relic(43,1,[26,1],[26,1,"a"],{"d_resource":4})
	_relic(43,1,[26],[26,"a"],{"d_resource":0})
	_relic(44,1,[33],[33,"b"],{"d_block":6})
	_relic(44,1,[26,1],[26,1,"a","end","c"],{"d_cargo":3})
	_relic(45,1,[],[],{"d_block":2,"d_resource":2},{"chapter":2,"talent":0})
	_relic(46,1,[],["send"],{"d_resource":3,"d_stay":1})
	_relic(47,1,[1,1,1],[1,1,1,"end"],{"d_cargo":3,"d_block":2})
	_relic(47,1,[1,1],[1,1,"end"],{"d_cargo":0,"d_block":0})
	_relic(48,2,[],[],{"d_dream":6})
	_relic(49,2,[6],[6,"a"],{"d_resource":2})
	_relic(50,2,[6],[6,"b"],{"d_energy":1,"d_ash":3})
	_relic(51,2,[14],[14,"end"],{"d_block":3,"d_ash":0})
	_relic(52,2,[6],[6],{"d_resource":2})
	_relic(53,2,[6,0,1,2,3,0,1],[6,"end",0,1],{"d_dream":6,"d_dream_age":-1})
	_relic(54,3,[],[],{"d_resource":1,"d_chips":2})
	_relic(55,3,[0,1,1,2,3,0],[0,"a"],{"d_chips":2})
	_relic(55,3,[0,1,1,2,3,1],[0,"b"],{"d_resource":1})
	_relic(56,3,[0,1,1,2,3,0],[0,"b"],{"d_block":6,"d_next":4})
	_relic(57,3,[1,1,1,2,3],[1,1],{"d_block":3,"d_chips":1})
	_relic(57,3,[1,0,1,2,3],[1],{"d_block":0,"d_chips":0})
	_relic(58,3,[16],[16],{"d_block":5})
	_relic(59,3,[0,1,1,2,3,0],[0,"a","end","c"],{"d_chips":2,"hand_count":7})
	_relic(60,1,[],["b"],{"d_block":6},{"chapter":2,"talent":0,"enemy":2})
	_relic(61,0,[0,1,2],[0,1,2],{"d_energy":1})
	_relic(62,0,[2,2],[2,2],{"d_weak":2})
	_relic(63,1,[],["end","end","end","end"],{"d_energy":2,"hand_count":6},{"enemy":0})
	_relic(64,0,[0,1,2],[0,1,2],{"d_cut":4})
	_relic(65,1,[1,1,1],[1,1,1,"end"],{"d_block":12})
	_relic(65,1,[1,1],[1,1,"end"],{"d_block":0})
	_relic(65,1,[0],[0,"end"],{"d_block":0})
	_relic(66,0,[0,0],[0,0],{"d_next":2,"damage":2})
	_relic(67,0,[0],[0,"b"],{"d_block":8})
	_relic(68,0,[0,0,0,1,1,3],["end",3],{"d_energy":2})
	_relic(69,0,[0,0,1],[0,0,1],{"damage":5})
	_relic(70,0,[32,32],[32,32],{"drawn":2})
	_relic(71,0,[6,11,0,1,1],[6,11,0,1,1],{"drawn":1,"hand_count":1})
	_relic(72,0,[50],[50],{"d_block":12})
	_relic(73,0,[0,0,1],[0,0,1],{"d_next":4})
	_relic(74,2,[],["send"],{"damage":10,"d_block":0})
	_relic(75,0,[],["end","end"],{"d_block":5,"hand_count":7})
	_relic(76,2,[14],[14,"end"],{"d_block":12})
	_relic(77,0,[0,0,1],[0,0,1],{"d_next":6,"d_energy":1})
