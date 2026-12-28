extends SceneTree
## Test fixture only. Invert the opening shuffle for a prescribed hand and
## pile. From there both branches use ordinary combat actions on the same save.
const Book=preload("res://scripts/book.gd")
const Fight=preload("res://scripts/fight.gd")
const Prints=preload("res://scripts/courier_prints.gd")
const Cards=preload("res://scripts/mail_cards.gd")
const Terms=preload("res://scripts/cards_terms.gd")
const SEED=4181
var b=Book.new()
var failed=0
var checks=0
var hands=0

func _init():
	_collection()
	_feathers()
	_counters()
	_face_up()
	_hidden()
	_wagers()
	_holding()
	_returns()
	for plus in [false,true]:
		_bridge(plus)
		_chases(plus)
		_silver(plus)
		_gold(plus)
		_clock(plus)
		_lanterns(plus)
		_upgrade_order(plus)
	print("courier pairs: %d prescribed hands, %d checks, %d failures"%[hands,checks,failed])
	quit(int(failed>0))

func check(ok:bool,label:String):
	checks+=1
	if ok:return
	failed+=1
	if failed<=18:push_error(label)

func _id(h:int,n:int,plus:bool=false)->String:
	return "%d_%02d"%[h,n]+("+" if plus else "")

func _deal(h:int,order:Array,injury:int=0,enemy:int=11):
	hands+=1
	var requested=[]
	var rest=b.starter(h)
	for n in order:
		var id=n if n is String else _id(h,n)
		requested.append(id)
		rest.erase(id.trim_suffix("+"))
	requested.append_array(rest)
	var hp=b.hero(h).hp
	var cfg={"hero":h,"hp":hp-injury,"max_hp":hp,"wins":1,"difficulty":1,"rules":7,
		"chapter":1,"relics":[],"talent":-1,"awakening":-1,
		"deck":b.collection_ids(h).slice(0,requested.size())}
	var probe=Fight.new()
	probe.start(cfg,enemy,false,SEED)
	var pile=probe.s.draw.duplicate()
	pile.reverse()
	var sequence=probe.s.hand+pile
	for i in sequence.size():
		cfg.deck[b.card(sequence[i]).art]=requested[i]
	var f=Fight.new()
	f.start(cfg,enemy,false,SEED)
	pile=f.s.draw.duplicate()
	pile.reverse()
	check(f.s.hand+pile==requested,"draw order %s"%[order])
	return f

func _copy(f):
	var twin=Fight.new()
	var data=JSON.parse_string(JSON.stringify(f.save_data(),"",false,true))
	check(twin.load_data(data),"save rejected %s"%[f.s.hand])
	check(twin.s==f.s,"checkpoint changed")
	return twin

func _play(f,n):
	var id=n if n is String else _id(f.s.hero,n)
	var slot=f.s.hand.find(id)
	var start=f.s.duplicate(true)
	f.preview(slot)
	check(f.s==start,"preview mutated "+id)
	check(f.play(slot),"could not play "+id)

func _next(f):
	var turn=f.s.turn
	check(f.end_turn() and f.s.turn==turn+1,"turn stalled")

func _collection():
	var original=Cards.build(false)
	var glossary=Terms.new()
	var used={}
	for h in [0,3]:
		var held=0
		var returned=0
		check(Prints.ROWS[h].size()>=33,"too few distinct revisions")
		for n in b.collection_ids(h).size():
			var changed=Prints.ROWS[h].has(n) or Cards.Links.ROWS[h].has(n)
			for plus in [false,true]:
				var id=_id(h,n,plus)
				var card=b.card(id)
				for key in ["id","hero","name","art","cost","suit","kind","rank"]:
					check(original[id][key]==card[key],id+" changed "+key)
				# 云间跳板 deliberately retains its printed base edition.
				if not plus:check((original[id].fx!=card.fx)==(changed and id!="3_54"),id+" revision mismatch")
				else:check(card.fx.map(func(op):return [op[0],op[2]])!=b.card(_id(h,n)).fx.map(func(op):return [op[0],op[2]]),id+" only changes numbers")
				if id=="3_54":check(original[id].text==card.text,"云间跳板 base text changed")
				if not changed:continue
				for word in glossary.words(card):
					if word in Prints.TERMS:used[word]=true
				check(not (":" in card.text or "：" in card.text or "#" in card.text),id+" unfinished text")
				if plus:check(card.fx!=b.card(_id(h,n)).fx,id+" missing upgrade")
				for op in card.fx:
					if op[0]=="returnhand":
						check(card.kind=="card" and not card.fx.any(func(x):return x[0]=="ex"),id+" illegal return")
						if not plus:returned+=1
					if op[2]=="left" and not plus:held+=1
				var f=_deal(h,[id])
				_play(f,id)
				_copy(f)
		check(held>=3 and returned>=2,"missing choices for %d"%h)
	for word in Prints.TERMS:check(used.has(word),"missing tooltip "+word)

func _upgrade_order(plus:bool):
	var letter=_id(0,11,plus)
	var f=_deal(0,[0,letter,24,1,2])
	_play(f,0)
	_play(f,letter)
	check(f.s.resource==3 and f.s.flashes==0 and f.s.hp==f.s.max_hp-2+2*int(plus),"焚信 leaves three edges for the next stroke")
	_play(f,24)
	check(f.s.foe_max-f.s.foe_hp==32 and f.s.future==1 and f.s.resource==1,"梅落一式 keeps its full payment on upgrade")
	var jump=_id(3,54,plus)
	var g=_deal(3,[0,jump,1,2,3,0,1,2])
	_play(g,0)
	_play(g,jump)
	check(g.s.resource==3 and g.s.known_top=="3_01" and g.s.chimes==0,"云间跳板 does not ring away the paid card")
	check(g.s.chips==int(plus) and ("得1筹" in b.card(jump).text)==plus and "得0筹" not in b.card(jump).text,"only the upgrade adds one chip")
	g=_copy(g)
	check(g.ability(1) and g.s.win_bet and g.s.chips==1+int(plus) and g.s.hand.back()=="3_01","both editions guarantee the same wager")
	var ring=_deal(3,[0,0,jump,1,2,0,1])
	for op in [0,0,jump]:_play(ring,op)
	check(ring.s.chimes==1 and ring.s.known_top=="" and ring.s.hand.back()=="3_01","starting from two bells still triggers the normal draw")

func _feathers():
	var guard=_deal(0,[2,0,1,3,0])
	var wing=_copy(guard)
	for n in [2,0,1]:_play(guard,n)
	for n in [1,2,0]:_play(wing,n)
	check(guard.s.postmark==[3,1] and wing.s.postmark==[3,1] and guard.s.cut==0 and wing.s.cut==0,"starter interception")
	check(guard.s.feather==1 and guard.s.slow==2,"finish with seal")
	check(wing.s.feather==2 and wing.s.slow==0,"follow star with sword")
	var gloves=_deal(0,[0,5,9,1,2])
	for n in [0,5]:_play(gloves,n)
	var sheathe=_copy(gloves)
	check(sheathe.ability(1),"use one edge")
	_play(sheathe,9)
	_play(gloves,9)
	check(gloves.s.hold==1 and gloves.s.block==10,"hold before the fourth edge")
	check(sheathe.s.hold==0 and sheathe.s.block==12,"spend one edge for immediate guard")
	var start=_deal(0,[7,3,8,17,19])
	_play(start,7)
	check(start.s.feather==2,"catch the incoming shot")
	for n in [3,8,17,19]:
		var f=_copy(start)
		_play(f,n)
		match n:
			3:check(f.s.feather==0 and f.s.block==start.s.block+5,"guard price")
			8:check(f.s.feather==1 and f.s.open==1,"expose price")
			17:check(f.s.feather==1 and f.s.extra==1 and f.s.delay==9,"suspended blade")
			19:check(f.s.feather==0 and f.s.extra==1,"count feathers before spending")
	var heal=_deal(0,[7,49],8)
	var empty=_copy(heal)
	_play(heal,7)
	_play(heal,49)
	_play(empty,49)
	check(heal.s.hp==empty.s.hp+6 and heal.s.feather==1,"healing price")

func _counters():
	var start=_deal(3,[17,2,12,38,0])
	for n in [12,38]:
		var bank=_copy(start)
		var save=_copy(start)
		_play(bank,17)
		_play(bank,2)
		_play(bank,n)
		_play(save,n)
		_play(save,17)
		_play(save,2)
		check(bank.s.chips==0 and save.s.chips==1,"chip order %d"%n)
		check(save.s.future==0 and save.s.slow==0,"no credit")
		check(bank.s.slow==6 if n==38 else bank.s.future==1,"chip purchase %d"%n)
	var fish=_deal(3,[1,0,3,2,1,0])
	check(fish.s.draw.size()+fish.s.hand.size()==b.starter(3).size(),"starter deck size")
	_play(fish,1)
	_play(fish,0)
	check(fish.s.chips==1,"tide before dart")
	var hit=_copy(fish)
	var miss=_copy(fish)
	check(hit.ability(0) and hit.s.win_bet,"starter wager")
	check(miss.ability(1) and not miss.s.win_bet,"missed wager")
	_play(hit,3)
	_play(miss,3)
	_play(fish,3)
	check(hit.s.future==1 and hit.s.chips==1,"bank only after guessing right")
	check(fish.s.future==0 and fish.s.chips==1,"no wager, no automatic bank")
	check(miss.s.future==0 and miss.s.chips==1,"no automatic bank on loss")
	for branch in [hit,miss,fish]:_next(branch)
	check(hit.s.energy==fish.s.energy+1 and miss.s.energy==fish.s.energy,"one additional energy next turn")

func _face_up():
	for top in [0,1]:
		var f=_deal(3,[17,4,8,46,13,top,2,3])
		var blind=_copy(f)
		var seed=f.s.seed
		for slot in [1,4]:check("各占一半" in f.preview(slot),"hidden coin leaked")
		_play(blind,4)
		check(blind.s.seed!=seed,"unseen coin must roll")
		_play(f,17)
		check(f.s.known_top==_id(3,top) and f.s.draw.back()==f.s.known_top,"look without drawing")
		var info=f.ability_info()
		check(f.view().known_top==f.s.known_top and b.card(f.s.known_top).name in info.detail,"HUD and wager show the same card")
		check(info.options[top].enabled and not info.options[1-top].enabled,"no impossible wager")
		check(("伤5" if top==0 else "盾+5") in f.preview(f.s.hand.find("3_04")),"visible coin result")
		var sweep=_copy(f)
		_play(f,4)
		check(f.s.seed==seed and f.s.known_top==_id(3,top),"revealed coin changed pile or RNG")
		check(f.s.block==(4 if top==0 else 9) and f.s.foe_max-f.s.foe_hp==(5 if top==0 else 0),"choose coin side")
		_play(sweep,13)
		check(sweep.s.seed==seed and sweep.s.chips==0 and sweep.s.block==(4 if top==0 else 11),"cash all chips after coin")
		_play(f,8)
		check(f.s.known_top=="" and f.s.hand.back()==_id(3,top),"use revealed card")
		check(f.view().known_top=="" and "各占一半" in f.preview(f.s.hand.find("3_13")),"stale result after drawing")
		_play(f,46)
		check(f.s.known_top==_id(3,2),"reveal next")
	var eye=_deal(3,[17,46,8,1,0,2,3,4])
	_play(eye,17)
	_play(eye,46)
	check(eye.s.hand.slice(-2)==["3_02","3_03"] and eye.s.known_top=="3_04","draw two then reveal")
	var plan=_deal(3,[18,4,1,0,0,2,3,0])
	_play(plan,18)
	check(plan.s.known_top=="3_00","bring zero to top")
	_play(plan,4)
	check(plan.s.foe_max-plan.s.foe_hp==5 and plan.s.known_top=="3_00","set up a winning coin")
	var boots=_deal(3,[17,43,3,1,0,2])
	var first=_copy(boots)
	_play(first,43)
	_play(boots,17)
	_play(boots,43)
	check(first.s.known_top=="3_03" and first.s.extra==0,"boots set the top")
	check(boots.s.known_top=="3_03" and boots.s.extra==1,"boots benefit from a prior reveal")

func _hidden():
	# Two draws and no extra star payout leave exactly five for the next round.
	# Looking at an empty pile must not reshuffle the discards.
	var f=_deal(3,[2,2,1,0,1,0,2,1,3,3,17,4])
	_play(f,2)
	_play(f,2)
	_play(f,1)
	_next(f)
	check(f.s.draw.is_empty() and not f.s.discard.is_empty(),"empty draw pile fixture")
	var discard=f.s.discard.duplicate()
	var seed=f.s.seed
	_play(f,17)
	check(f.s.seed==seed and f.s.draw.is_empty() and f.s.discard==discard,"reveal performed a shuffle")
	check(not Prints.when(f.s,"shown") and f.view().known_top=="","discard was treated as shown")
	check("各占一半" in f.preview(f.s.hand.find("3_04")),"empty deck preview leaked")
	var random=_deal(3,[17,34,48,"3_48+",2,0])
	_play(random,17)
	for id in ["3_48","3_48+"]:
		check("各占一半" in random.preview(random.s.hand.find(id)),"true coin flip leaked "+id)
	check("各占一半" not in random.preview(random.s.hand.find("3_34")),"silver still reads as random")
	var miss=_deal(3,[0,30,1,3,2,0])
	_play(miss,0)
	check(miss.ability(1) and not miss.s.win_bet,"miss before wine")
	var energy=miss.s.energy
	_play(miss,30)
	check(miss.s.energy==energy+1 and miss.s.future==0,"refund belongs to the current turn")
	var moved=_deal(3,[27,11,0,0,0])
	_play(moved,27)
	check(moved.s.known_top=="3_11","return bag to deck")
	_next(moved)
	check(moved.s.hand.size()==5 and moved.s.hand[0]=="3_11","a card on the deck is not in hand")

func _wagers():
	var f=_deal(3,[17,4,8,1,2,0,14,19,23,33,42,0,1])
	_play(f,17)
	check(f.ability(0) and f.s.luck==1 and f.s.known_top=="","take the revealed card")
	_next(f)
	for n in [14,19,23,33,42]:
		var streak=_copy(f)
		var cash=_copy(f)
		check(cash.ability(2) and cash.s.luck==0,"settle")
		_play(streak,n)
		_play(cash,n)
		match n:
			14:check(streak.s.foe_hp+streak.s.foe_block-cash.s.foe_hp-cash.s.foe_block==8,"settle before fish")
			19:check(cash.s.chips-streak.s.chips==2,"settle before sweep")
			23:check(cash.s.slow==8 and streak.s.block==cash.s.block+2,"settle or shield")
			33:check(streak.s.extra==1 and cash.s.extra==0,"draw while streak is live")
			42:check(cash.s.resource-streak.s.resource==2,"settle before theft")

func _holding():
	for choice in [[0,13,"hand",1],[0,16,"block",6],[0,20,"energy",1],
			[3,11,"hand",1],[3,27,"block",8],[3,30,"foe_hp",-4]]:
		var h=choice[0]
		var n=choice[1]
		var key=choice[2]
		var held=_deal(h,[n])
		var play=_copy(held)
		var post=_copy(held)
		_play(play,n)
		check(post.mail(0),"post instead of holding")
		for f in [held,play,post]:_next(f)
		var delta=held.s.hand.size()-post.s.hand.size() if key=="hand" else held.s[key]-post.s[key]
		check(delta==choice[3],"held benefit "+_id(h,n))
		if key=="hand":check(play.s.hand.size()==post.s.hand.size(),"played card also drew")
		elif key=="foe_hp":check(post.s.foe_hp-play.s.foe_hp==9,"played wine also dealt held damage")
		else:check(play.s[key]==post.s[key],"played card also paid held benefit "+_id(h,n))

func _returns():
	for item in [[0,12],[0,28],[3,14],[3,28]]:
		for plus in [false,true]:
			var id=_id(item[0],item[1],plus)
			var f=_deal(item[0],[id])
			var post=_copy(f)
			_play(f,id)
			check(f.s.returning==[id] and f.s.spent.count(id)==1 and id not in f.s.hand,"same-turn return "+id)
			var saved=_copy(f)
			check(post.mail(0),"mail "+id)
			for twin in [f,saved,post]:_next(twin)
			check(f.s==saved.s and f.s.returning.is_empty(),"saved return "+id)
			check(f.s.hand==[id]+post.s.hand and f.s.hand.size()==6,"return replaces a draw "+id)
			check(id not in f.s.discard and id in post.s.gone,"double ownership "+id)
	var pair=_deal(0,[12,12,13])
	_play(pair,12)
	_play(pair,12)
	pair=_copy(pair)
	_next(pair)
	check(pair.s.hand.count("0_12")==2 and pair.s.hand.size()==8,"two returns and a held draw")

func _bridge(plus:bool):
	var id=_id(0,34,plus)
	for enemy in [11,2,5]:
		var blood=_deal(0,[id,0,1,3,2],0,enemy)
		var stamp=_copy(blood)
		for op in [id,0,1]:_play(blood,op)
		for op in [0,1,id]:_play(stamp,op)
		check(blood.s.stamps.is_empty() and blood.s.postmark==[3,1] and blood.s.hp==stamp.s.hp-(0 if plus else 3),"pay to complete three colors")
		check((stamp.s.postmark==[3,1] if plus else stamp.s.stamps==[0,2]) and stamp.s.cut==0 and stamp.s.hp==stamp.s.max_hp,"remove only the last stamp before printing")
		check(stamp.s.energy==2+int(plus) and blood.s.energy==2 and id in stamp.s.gone,"bridge energy and exhaustion")
		_next(blood)
		_next(stamp)
		check(blood.s.hp-stamp.s.hp==(0 if plus else -3),"delayed mark cannot pay back life spent before it")
	var one=_deal(0,[0,id])
	_play(one,0)
	_play(one,id)
	check(one.s.stamps==[0,2] and one.s.max_hp-one.s.hp==(0 if plus else 3),"a single stamp cannot pay")

func _chases(plus:bool):
	var cage=_id(0,46,plus)
	var opener=_deal(0,[cage,49,1,6,2])
	var follow=_copy(opener)
	for op in [cage,49]:_play(opener,op)
	for op in [49,cage]:_play(follow,op)
	check(opener.s.flashes==2 and follow.s.flashes==3 and opener.s.foe_hp-follow.s.foe_hp==7,"only a prior chase enables the extra cut")
	check(opener.s.foe_max-opener.s.foe_hp==(24 if plus else 22) and follow.s.block-opener.s.block==2,"printed strike and chase shield")
	check(opener.s.weak==1 and opener.s.feather==0 and follow.s.weak==0 and follow.s.feather==2,"compare chases before the cage opens")
	_next(opener)
	_next(follow)
	check(opener.s.hp>follow.s.hp and follow.s.feather==2,"weaken now or carry two feathers")
	var natural=_deal(0,[1,42,cage])
	for op in [1,42,cage]:_play(natural,op)
	check(natural.s.weak==1 and natural.s.flashes==1 and natural.s.feather==0 and natural.s.cut==0 and natural.s.postmark==[3,1],"fourth edge comes after checking the cage")
	var fish=_id(0,55,plus)
	var strike=_deal(0,[11,7,fish,1,0])
	_play(strike,11)
	_play(strike,7)
	var turn=_copy(strike)
	check(turn.ability(1),"sheathe before fish")
	_play(turn,fish)
	_play(strike,fish)
	check(turn.s.feather==3 and turn.s.returning==[fish] and turn.s.last==1,"keep feathers and return the same edition")
	check(strike.s.feather==0 and strike.s.returning==([fish] if plus else []) and turn.s.foe_hp-strike.s.foe_hp==3*(4 if plus else 3),"trade feathers for immediate damage")
	turn=_copy(turn)
	_next(turn)
	check(turn.s.hand[0]==fish and turn.s.hand.size()==6 and turn.s.feather==3,"recover the copy before five draws")
	var prior=_deal(0,[11,7,fish,1,0])
	_play(prior,11)
	check(prior.ability(1),"apply stance to the previous card")
	_play(prior,7)
	_play(prior,fish)
	check(prior.s.returning==([fish] if plus else []) and prior.s.feather==0,"yesterday's stance does not apply to a second card")

func _silver(plus:bool):
	var id=_id(3,34,plus)
	var guard=_deal(3,[16,id,1,2,3])
	var hit=_copy(guard)
	var seed=hit.s.seed
	for op in [16,id,1]:_play(guard,op)
	for op in [id,16,1]:_play(hit,op)
	var value=11 if plus else 9
	check(guard.s.block-hit.s.block==value and guard.s.foe_hp-hit.s.foe_hp==value,"ring before or after the silver")
	for f in [guard,hit]:
		check(f.s.seed==seed and f.s.chips==5 and f.s.swing==0 and f.s.energy==2 and id in f.s.gone,"no coin toss and exactly one refund")

func _gold(plus:bool):
	var id=_id(3,40,plus)
	var known=_deal(3,[17,id,1,0,3,2,0,1])
	var blind=_copy(known)
	for op in [17,id]:_play(known,op)
	for op in [id,17]:_play(blind,op)
	check(known.s.hand.size()-blind.s.hand.size()==int(not plus),"revealed start buys only the printed extra draws")
	check(blind.s.known_top==("3_01" if plus else "3_00") and known.s.known_top=="","preview happens before the ring consumes the card")
	check(known.s.hand.slice(3)==["3_02","3_00","3_01"].slice(0,2),"draw the revealed card first")
	for f in [known,blind]:
		check(f.s.energy==4 and f.s.chimes==1 and f.s.bells==0 and id in f.s.gone,"one explicit ring, including on upgrade")

func _clock(plus:bool):
	var id=_id(3,45,plus)
	var sink=_deal(3,[17,id,3,12,1,3,2,0,1])
	var late=_copy(sink)
	var pile=sink.s.draw.duplicate()
	for op in [17,id]:_play(sink,op)
	for op in [id,17]:_play(late,op)
	check(late.s.draw==pile and late.s.known_top=="3_03" and late.s.future==2 and late.s.energy==2,"no reveal means no reordering")
	pile.push_front(pile.pop_back())
	check(sink.s.draw==pile and sink.s.known_top=="" and sink.view().known_top=="","sink exactly one without revealing the next")
	check(sink.s.future==0 and sink.s.energy==3 and sink.s.block==13+3*int(plus),"refund now, not twice")
	sink=_copy(sink)
	_next(sink)
	_next(late)
	check(late.s.energy==sink.s.energy+2 and sink.s.hand[0]=="3_02" and late.s.hand[0]=="3_03","different opening next round")
	var empty=_deal(3,[2,2,1,0,1,0,2,1,3,3,17,id])
	for op in [2,2,1]:_play(empty,op)
	_next(empty)
	_play(empty,17)
	_play(empty,id)
	check(empty.s.draw.is_empty() and empty.s.future==2 and empty.s.known_top=="","empty deck takes the delayed branch")

func _lanterns(plus:bool):
	var id=_id(3,53,plus)
	var keep=_deal(3,[16,17,2,1,0,2,0,id,1,2,3,0,2])
	_play(keep,16)
	_play(keep,17)
	check(keep.ability(0) and keep.s.luck==1 and keep.s.chips==3,"prepare a live streak")
	_next(keep)
	var cash=_copy(keep)
	_play(keep,id)
	check(keep.ability(2) and cash.ability(2),"settle the same streak at two different times")
	_play(cash,id)
	check(keep.s.chips==3 and keep.s.block==2 and cash.s.block==0 and cash.s.chips==0,"keep all chips or cash all three")
	check(keep.s.foe_hp+keep.s.foe_block-cash.s.foe_hp-cash.s.foe_block==9,"three damage per chip only after settling")
	check(cash.s.foe_block==0 and keep.s.foe_block==(0 if plus else 2),"an upgrade can break the bell while saving chips")
