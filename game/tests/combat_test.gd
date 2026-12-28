extends SceneTree
## Deterministic invariant and integration checks for the headless engine.
## godot --headless --path game --script res://tests/combat_test.gd
const Book = preload("res://scripts/book.gd")
const Fight = preload("res://scripts/fight.gd")
const Foes = preload("res://scripts/foes.gd")
var book = Book.new()
var total = 0
var errors = 0

func _init():
	_catalogue()
	_every_card()
	_mail()
	_energy_ring()
	_relics()
	_statuses()
	_postmarks()
	_bosses()
	_persistence()
	_counter_progress()
	_forecasts()
	_effects_panel()
	if "--focused" not in OS.get_cmdline_user_args():_long_battle()
	print("combat checks: ",total,", failures: ",errors)
	quit(1 if errors else 0)

func expect(condition:bool, message:String):
	total += 1
	if not condition:
		errors += 1
		if errors<20:
			printerr("FAIL: ",message)

func config(h:int=0,relics:Array=[]) -> Dictionary:
	return {"hero":h, "max_hp":book.hero(h).hp, "hp":book.hero(h).hp, "deck":book.starter(h),
		"relics":relics, "chapter":1, "difficulty":1,"wins":0}

func start(h:int=0,enemy:int=0,relics:Array=[]) -> RefCounted:
	var f = Fight.new()
	f.start(config(h,relics),enemy,false,29139)
	return f

func all_cards(f):
	var state = f.s
	var ids = state.draw+state.hand+state.discard+state.gone+state.spent
	ids.sort()
	return ids

func _catalogue():
	var titles = []
	var profiles = []
	var longest=0
	for h in 4:
		var cards = book.collection_ids(h)
		var ranks = [0,0,0,0,0]
		expect(cards.size()==72,"72 cards per hero")
		expect(book.starter(h).size()==10,"ten cards per starting deck")
		for i in cards.size():
			var c = book.card(cards[i])
			expect(c.hero==h and c.suit in range(3) and c.art==i,"hero/suit/art "+cards[i])
			expect(c.name not in titles,"unique name "+c.name)
			titles.append(c.name)
			var identity = [c.cost,c.suit,c.text]
			expect(identity not in profiles,"unique base effect "+c.name)
			profiles.append(identity)
			ranks[c.rank]+=1
			var up = book.card(cards[i]+"+")
			expect(up.text!=c.text or up.cost<c.cost,"upgrade changes "+cards[i])
			expect(up.rank==c.rank and up.suit==c.suit,"upgrade identity "+cards[i])
			longest = max(longest,max(up.text.length(),c.text.length()))
		expect(ranks==[4,23,23,17,5],"4/23/23/17/5 rarities")
		for id in book.starter(h):
			expect(book.card(id).rank==0,"starting rank")
	print("catalogue: ",titles.size()," base cards, ",profiles.size()," distinct profiles, longest text ",longest)

func _every_card():
	for h in 4:
		for base in book.collection_ids(h):
			for suffix in ["","+"]:
				var id = base+suffix
				var f = start(h,15)
				f.s.hand[0] = id
				var old = f.save_data()
				var deck = all_cards(f)
				var forecast = f.preview(0)
				expect(forecast!="" and f.preview(0)==forecast and old==f.save_data(),"pure preview "+id)
				expect(f.play(0),"playable "+id)
				expect(f.s.energy>=0 and f.s.hand.size()<=Book.HAND_LIMIT and f.s.stamps.size()<=2,"bounded "+id)
				expect(all_cards(f)==deck,"card count on play "+id)
				expect(f.end_turn() and f.s.outcome=="","turn end "+id)
				expect(all_cards(f)==deck,"card count on round "+id)
				var copy = Fight.new()
				expect(copy.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"load card "+id)
				expect(copy.s==f.s,"state roundtrip "+id)

func _mail():
	var d = config()
	var f = start()
	var pile = all_cards(f)
	var orig = f.save_data()
	expect(not f.mail(-1) and not f.mail(20) and f.save_data()==orig,"invalid mail")
	expect(f.view().can_mail and f.mail_preview(0)!="","mail preview")
	expect(f.s.hand[0]=="0_00","intro starts with red")
	expect(f.mail(0),"mail first card")
	expect(f.s.energy==2 and f.s.block==3 and f.s.played==0 and f.s.stamps.is_empty(),"mail costs and timing")
	expect(f.s.sent=="0_00" and f.s.gone==["0_00"] and all_cards(f)==pile,"mail card set")
	expect(not f.mail(0) and not f.view().can_mail,"mail once")
	var copy=Fight.new()
	expect(copy.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"mail JSON")
	expect(not copy.mail(0) and copy.s==f.s,"mailed state survives restore")
	f.end_turn()
	expect(not f.view().can_mail and f.s.gone==["0_00"] and all_cards(f)==pile,"mail stays away")
	d.mail_id=f.s.sent
	d.mail_stars=0
	d.wins=1
	d.relics=[0,15]
	f.start(d,0,false,15)
	expect(f.s.delivered=="0_00" and f.s.hand[0]=="0_00" and f.s.hand.size()==6,"delivery before bonus draw")
	expect(f.s.energy==5 and f.s.sent=="" and f.view().can_mail and all_cards(f)==pile,"delivery with relic and fresh mail")
	f.end_turn()
	expect(f.s.energy==3,"delivery bonus once")
	d.deck[0]="0_00+"
	f.start(d,0,false,17)
	expect(f.s.delivered=="0_00+" and f.s.hand[0]=="0_00+" and all_cards(f).count("0_00+")==1,"follow upgrade")
	d.mail_stars=1
	f.start(d,0,false,16)
	expect(f.s.delivered=="0_00" and f.s.hand[0]=="0_00","match exact original despite previous upgrade")
	d.deck=["0_01","0_03"]
	d.relics=[]
	f.start(d,15,false,18)
	expect(f.s.hand.size()==2 and f.s.delivered=="" and f.s.energy==4,"deleted mail grants energy without copy")
	expect(not f.mail(0) and not f.view().can_mail,"last boss cannot send")
	f.start(d,16,false,18)
	expect(not f.view().can_mail and not f.mail(0),"other final boss")
	var g = start(3)
	g.s.energy=0
	expect(not g.mail(0) and not g.view().can_mail,"energy needed even if mailing a free card")
	var c = start(1)
	c.mail(1)
	expect(c.s.resource==2,"mailed shield counts as first shield")
	d.deck=[]
	d.mail_id="other"
	f.start(d,0,false,19)
	expect(f.s.hand.is_empty() and not f.view().can_mail and f.s.energy==3,"absent deck and invalid id")

func _energy_ring():
	var d=config(0,[0,15])
	d.mail_id="0_00"
	d.mail_stars=0
	d.wins=1
	var f=Fight.new()
	f.start(d,0,false,15)
	expect(f.view().energy_capacity==5,"three base, relic and letter")
	var snapshot=f.save_data()
	f.preview(0)
	expect(f.s==snapshot,"energy preview is read-only")
	expect(f.mail(0) and f.view().energy_capacity==5 and f.s.energy==4,"spending leaves an empty slot")
	var legacy=f.save_data()
	legacy.erase("energy_capacity")
	var restored=Fight.new()
	expect(restored.load_data(legacy) and restored.view()==f.view(),"recover pre-ring mail and relic opener")
	var kept=restored.save_data()
	for bad in [-1,"5",null,[]]:
		var damaged=kept.duplicate(true)
		damaged.energy_capacity=bad
		expect(not restored.load_data(damaged) and restored.s==kept,"malformed capacity cannot corrupt live state")
	expect(restored.end_turn() and restored.view().energy_capacity==3,"new turn forgets the previous high mark")

func _relics():
	var f = start(0,0,[0,6,15,16])
	expect(f.s.energy==4 and f.s.block==10 and f.s.hand.size()==6 and f.s.open==1,"opener relics 0/6/15/16")
	f = start(0,0,[1,2,9,17])
	f.play(0)
	expect(f.s.foe_hp==f.s.foe_max-6-3-3,"red + first hit")
	f.play(0)
	expect(f.s.block==5+3,"teal shield")
	f.play(0)
	expect(f.s.hand.size()==4,"star draw")
	f=start(0,0,[3,11,18])
	f.s.hp-=15
	f.play(0)
	f.play(0)
	f.play(0)
	expect(f.s.cut==0 and f.s.postmark==[3,2] and f.s.hp==f.s.max_hp-11 and f.s.hand.size()==4,"mirror, pearl, hourglass")
	f=start(0,0,[4,7,21,23])
	expect(f.s.block==3,"whistle first round")
	f.s.block=100
	f.end_turn()
	expect(f.s.energy==4 and f.s.block==9,"carry armor and energy, clean hit")
	f.s.block=100
	f.end_turn()
	expect(f.s.block==12,"shuffle plus carry")
	f=start(0,0,[5,14])
	f.s.hp=20
	f.s.foe_hp=1
	f.play(0)
	expect(f.s.hp==24 and f.s.bonus_gold==5 and f.s.outcome=="win","victory rewards")
	f=start(0,0,[8,10])
	f._injury(40)
	expect(f.s.hp==36,"emergency heal")
	f._injury(3)
	expect(f.s.hp==33,"emergency heal once")
	f._injury(70)
	expect(f.s.hp==1 and f.s.block==15 and f.s.outcome=="","escape fatal")
	f._injury(70)
	expect(f.s.outcome=="lose","escape once")
	f=start(0,0,[12])
	f.end_turn()
	f.end_turn()
	expect(f.s.energy==4,"bird three turns")
	f=start(3,0,[13,20])
	f.play(0)
	expect(f.s.foe_hp==f.s.foe_max-2-4,"first zero")
	f.s.hand=["3_00","3_00","3_00"]
	for i in 3: f.play(0)
	expect(f.s.foe_hp==f.s.foe_max-2*4-4-8-7,"four cards and pure red")
	f=start(0,2,[19,22])
	expect(f.s.foe_hp==f.s.foe_max-4 and f.s.foe_block>0,"opening needle pierces")
	f.s.hand=["0_03"]
	f.play(0)
	expect(f.s.energy==2,"expensive refund")

func _statuses():
	var f = start()
	var snapshot = f.save_data()
	expect(not f.play(-1) and not f.play(999) and snapshot==f.save_data(),"out-of-range play")
	f.s.energy=0
	snapshot=f.save_data()
	expect(not f.play(1) and f.save_data()==snapshot,"cannot overspend")
	f.s.energy=3
	f.s.foe_hp=1
	f.play(0)
	snapshot=f.save_data()
	expect(not f.play(0) and not f.end_turn() and not f.mail(0) and snapshot==f.save_data(),"nothing after victory")
	f=start()
	f.s.hp=1
	f.end_turn()
	expect(f.s.outcome=="lose" and not f.play(0) and not f.end_turn(),"terminal loss")
	f=start()
	f.s.resource=3
	f.play(0)
	expect(f.s.resource==0 and f.s.foe_hp==f.s.foe_max-6-7 and f.s.block==2,"sword passive")
	f=start(1,1)
	f.s.hand=["1_00","1_01"]
	f.play(1)
	f.play(0)
	expect(f.s.resource==2 and f.s.cargo==2,"helm grants first thorns and empty anchor loads two")
	f.end_turn()
	expect(f.s.resource==1 and f.s.foe_hp==f.s.foe_max-5-4,"captain reflects each hit, decays")
	f=start(2)
	f.play(2)
	expect(f.s.resource==2,"witch first star")
	f.s.foe_hp=2
	f.s.foe_block=9
	f.end_turn()
	expect(f.s.hp==f.s.max_hp and f.s.outcome=="win","ink precedes enemy action")
	f=start(3)
	f.s.resource=1
	f.s.hand=["3_00","3_00","3_00"]
	f.play(0)
	f.play(0)
	f.play(0)
	expect(f.s.energy==4 and f.s.resource==0 and f.s.hand.size()==1,"cat bell")
	f=start()
	f.s.hand=["0_20","0_20","0_20"]
	f.s.draw=book.starter(0)
	for i in 3: f.play(0)
	f._draw(10)
	expect(f.s.hand.size()==10,"no hand overflow")

func _postmarks():
	var f = start()
	f.play(0)
	f.play(0)
	expect(f.s.stamps==[0,1],"stamp sequence")
	f.end_turn()
	expect(f.s.stamps==[0,1],"stamps persist")
	f.s.hand=["0_02","0_01"]
	f.play(0)
	expect(f.s.stamps.is_empty() and f.s.cut==0 and f.s.postmark==[3,1] and f.s.combo=="截击","mixed mark waits for the next card")
	f.play(0)
	expect(f.s.combo=="" and f.s.stamps==[1] and f.s.cut==3,"one energy earns three cut")
	f=start()
	for suit in [1,1,2]:f._stamp(suit)
	expect(f.s.block==0 and f.s.postmark==[1,1],"two blue")
	f.s.hand=["0_01","0_00","0_00"]
	f.play(0)
	expect(f.s.block==9,"first printed shield carries the mark")
	f=start()
	for i in 3:f._stamp(2)
	expect(f.s.energy==3 and f.s.hand.size()==5 and f.s.postmark==[2,2],"three stars")
	f.play(0)
	expect(f.s.hand.size()==6 and f.s.energy==2 and f.view().combo_count==1 and not f.view().has("tide"),"pure star, two draws without energy")
	f=start()
	for suit in [0,1,0]:f._stamp(suit)
	expect(f.s.foe_hp==f.s.foe_max and f.s.postmark==[0,1],"blade waits")
	f.play(0)
	expect(f.s.foe_hp==f.s.foe_max-10 and not f.s.has("tide_bursts") and f.s.flashes==0,"only first printed hit")
	f=start()
	for i in 3:f._stamp(i)
	f.end_turn()
	expect(f.s.hp<f.s.max_hp and f.s.foe_hp==f.s.foe_max and f.s.cut==0 and f.s.postmark==[3,1],"unclaimed interception survives without blocking now")

func _bosses():
	for enemy in range(11,17):
		var f = start(0,enemy)
		expect(f.s.phase==1,"phase one "+str(enemy))
		f.s.foe_hp=floori(f.s.foe_max/2.0)
		f.end_turn()
		expect(f.s.phase==2 and f.s.pturn==1,"phase change "+str(enemy))
		expect(f.view().mechanic!="" and f.view().next_intent!="","forecast "+str(enemy))
		f.end_turn()
		expect(f.s.phase==2 and f.s.pturn==2,"phase change once "+str(enemy))
	var f=start(0,11)
	f.end_turn()
	expect(f.s.foe_block==13 and Foes.attack(f.s)>0,"bell prepares")
	f._damage(13)
	expect(Foes.attack(f.s)==0,"bell break")
	f=start(0,12)
	f.end_turn()
	Foes.record_suit(f.s,0)
	Foes.record_suit(f.s,0)
	expect(Foes.attack(f.s)>0,"bird requires different colors")
	Foes.record_suit(f.s,2)
	expect(Foes.attack(f.s)==0,"bird interrupted")
	f=start(0,13)
	var before=Foes.attack(f.s)
	Foes.record_suit(f.s,f.s.order[0])
	expect(Foes.attack(f.s)<before,"mask weakened")
	f.end_turn()
	expect(f.s.energy==3,"mask energy saved")
	f=start(0,14)
	f.s.played=f.s.ticks
	before=Foes.attack(f.s)
	f.s.played+=1
	expect(Foes.attack(f.s)>before,"dial overload")
	f=start(0,15)
	f.end_turn()
	f.end_turn()
	expect(f.s.stars==3 and Foes.attack(f.s)>0,"captured stars")
	for i in 9: f._stamp(1)
	expect(f.s.stars==0 and Foes.attack(f.s)==0,"whale counter")
	f=start(0,16)
	before=Foes.attack(f.s)
	Foes.record_suit(f.s,Foes.forbidden(f.s))
	expect(Foes.attack(f.s)>before,"dragon scales")

func _persistence():
	for h in 4:
		for e in 17:
			var f=Fight.new()
			var cfg=config(h,[5,9,16,18])
			var original = cfg.duplicate(true)
			f.start(cfg,e,e<11,2147483647)
			expect(cfg==original,"run state not mutated")
			var snapshot=f.save_data()
			var wrong=snapshot.duplicate(true)
			wrong.hand[0]="invalid"
			expect(not f.load_data(wrong) and not f.load_data({}) and f.s==snapshot,"reject corrupt save")
			var deck=all_cards(f)
			for move in 12:
				if f.s.outcome!="": break
				var other=Fight.new()
				expect(other.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"decode checkpoint")
				var k=f.s.hand.size()-1
				if move==2 and f.view().can_mail:
					f.mail(k)
					other.mail(k)
				elif f._can_play(k):
					f.play(k)
					other.play(k)
				else:
					f.end_turn()
					other.end_turn()
				expect(f.save_data()==other.save_data(),"repeatable next step")
				expect(all_cards(f)==deck,"deck conservation")

func _counter_progress():
	for i in range(11,17):
		var f=start(0,i)
		var key=Fight.METRICS[i-10]
		match i:
			11:
				f.end_turn()
				f._damage(f.s.foe_block)
			12:
				f.end_turn()
				Foes.record_suit(f.s,0)
				Foes.record_suit(f.s,2)
			13:
				Foes.record_suit(f.s,f.s.order.front())
			14:
				f.s.played=f.s.ticks
			15:
				f.end_turn()
				f.end_turn()
				for j in 9: f._stamp(j%3)
				expect(f.view().total_3colors==3,"three colors count")
			16:
				f.s.played=1
		expect(f.view()[key]==0,"counter before resolution "+str(i))
		f.end_turn()
		expect(f.view()[key]==1,"challenge counter "+str(i))
		var copy=Fight.new()
		expect(copy.load_data(f.save_data()) and copy.view()[key]==1,"retain counter "+str(i))
	var f=start(0,14)
	f.s.foe_hp=1
	f.s.played=2
	f.play(0)
	expect(f.s.outcome=="win" and f.view().on_schedule==1,"killing blow on target")

func _forecasts():
	for h in 4:
		for enemy in 17:
			for relics in [[],[8,10],[0,6,9,16,21]]:
				var f=start(h,enemy,relics)
				if h==2 and enemy%2==0:
					f.s.resource=f.s.foe_max
				if h==1 and enemy%2==1:
					f.s.resource=100
				if relics.has(10):
					f.s.hp=1
				elif enemy%3==0:
					f.s.hp=ceili(f.s.max_hp*0.5)
				var before=f.save_data()
				var loss=f.view().incoming
				expect(loss==f.view().incoming and before==f.save_data(),"incoming preview is pure")
				f.end_turn()
				expect(loss==maxi(0,before.hp-f.s.hp),"incoming preview matches damage "+str(enemy))

func _long_battle():
	# Stress arbitrary builds with mixed upgrades, a changing relic subset, real
	# postmark effects and repeatable save/restore halfway through the encounter.
	var rng=RandomNumberGenerator.new()
	rng.seed=17202931
	for sample in 96:
		var hero=sample%4
		var d=config(hero)
		d.deck=[]
		d.difficulty=sample%3
		d.chapter=3
		for j in 17:
			var index=rng.randi_range(0,51)
			d.deck.append("%d_%02d"%[hero,index]+("+" if j%3==0 else ""))
		for r in 24:
			if rng.randi_range(0,2)==1:
				d.relics.append(r)
		var f=Fight.new()
		f.start(d,11+sample%6,false,rng.randi())
		var pile=all_cards(f)
		for k in 250:
			if f.s.outcome!="": break
			if k%11==0:
				var copy=Fight.new()
				expect(copy.load_data(JSON.parse_string(JSON.stringify(f.save_data()))) and f.s==copy.s,"stress round trip")
				f=copy
			var legal=[]
			for j in f.s.hand.size():
				if f._can_play(j): legal.append(j)
			if k==0 and f.view().can_mail:
				f.mail(0)
			elif not legal.is_empty():
				var pick=legal[rng.randi_range(0,legal.size()-1)]
				f.preview(pick)
				f.play(pick)
			else:
				f.end_turn()
			expect(f.s.hand.size()<=Book.HAND_LIMIT and f.s.stamps.size()<=2 and f.s.energy>=0 and all_cards(f)==pile,"stress conservation")
		expect(f.s.outcome!="","battle terminates even if the deck is exhausted")

func _effects_panel():
	for h in 4:
		var f = start(h,0,[8,10])
		f.s.open=2
		f.s.weak=2
		f.s.future=1
		f.s.speed=4
		f.s.rust=2
		f.s.mist=3
		f.s.chime=6
		var before=f.save_data()
		var labels=f.view().buffs
		expect(labels[0].begins_with(["追斩","棘甲","墨潮","铃尾"][h]),"resource label")
		expect("提高50%" in " ".join(labels) and "下降25%" in " ".join(labels),"percentage format")
		expect("能量+1" in " ".join(labels),"energy format")
		labels.clear()
		expect(not f.view().buffs.is_empty() and before==f.save_data(),"view labels are read-only")
		f.mail(0)
		expect("已寄往下一战" in " ".join(f.view().buffs),"pending mail reminder")
