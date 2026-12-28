extends SceneTree
## Isolated third-chapter checkpoints and two states of the same opening hand.
## No player profile. Use real story choices, card rules, saves and camp menus.
const Book=preload("res://scripts/book.gd")
const Fight=preload("res://scripts/fight.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Stories=preload("res://scripts/shore_return.gd")
const Mist=preload("res://scripts/mist_chart.gd")
const Tide=preload("res://scripts/tide_archive.gd")
const Terms=preload("res://scripts/cards_terms.gd")
var b=Book.new()
var checks=0
var failed=0
var label=""

func check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		failed+=1
		if failed<=18:printerr("FAIL ",label," ",why)
	return ok

func catalogue():
	var previous=preload("res://scripts/mail_cards.gd").build(false)
	var names={}
	for wrong in [null,true,72,[],"","0_71","0_76","4_72","-1_74","0_072","1_72++","1_72+ ","0_7a","0_72-","0x72","x_72"]:
		check(not b.is_thread_card(wrong),"invalid ID "+str(wrong))
	for i in [-1,4]:
		check(b.thread_card(i,0)=="" and b.thread_card(0,i)=="","bounds")
	for h in 4:
		for regular in b.collection_ids(h):names[b.card(regular).name]=true
	for h in 4:
		var all=b.collection_ids(h)
		var unlocked=b.reward_ids(h,{"seas":range(6)})
		check(all.size()==72 and unlocked==all,"ordinary unlocked list")
		check(b.reward_ids(h)==all.slice(0,52)+all.slice(64),"ordinary starting list")
		for story in 4:
			var id=b.thread_card(h,story)
			label=id
			check(id=="%d_%02d"%[h,72+story] and not id in all and not id in b.starter(h),"permanent ID")
			check(not names.has(b.card(id).name),"name reused")
			names[b.card(id).name]=true
			for key in [id,id+"+"]:
				var card=b.card(key)
				check(b.is_thread_card(key) and b.is_card(key,h) and not b.is_card(key,(h+1)%4),"ownership")
				check(card.art==72+story and card.rank==3 and card.kind=="card" and key not in previous,"sheet and rarity")
			check(b.card(id).fx!=b.card(id+"+").fx and b.card(id).cost==b.card(id+"+").cost,"upgrade")

func restored(v):
	var peer=Voyage.new()
	var json=JSON.parse_string(JSON.stringify(v.save_data(),"",false,true))
	if not check(peer.load_data(json),"invalid save "+v.d.page.kind):return v
	check(peer.d.deck==v.d.deck and peer.d.mail_id==v.d.mail_id and peer.info()==v.info(),"changed on resume")
	return peer

func shoreline(h:int,story:int):
	var first=Stories.FIRST+story*3
	var seed_value=1
	while Stories.start_id(seed_value)!=first and seed_value<2048:seed_value+=1
	var v=Voyage.new()
	v.start(h,2,seed_value)
	var d=v.d
	d.chapter=3
	d.history=[Mist.sea(seed_value,1),Mist.sea(seed_value,2),Mist.sea(seed_value,3)]
	d.map_id=d.history.back()
	d.letters=Tide.STAMPS.slice(0,2)
	d.talent=0
	d.awakening=0
	for i in 6:d.keepers[i]=b.boss_pool(i)[0]
	d.seen_events=[first,first+1]
	d.errand={"start":first,"picks":[0,1]}
	d.rows=v._chart()
	var id=b.thread_card(h,story)
	label=id
	# Reconstruct a connected approach on the actual chart. The event
	# must be visited through its node before a saved choice is valid.
	var port=-1
	for row in d.rows.size():
		for col in d.rows[row].size():
			if d.rows[row][col].get("event",-1)==first+2:
				d.floor=row
				port=col
	if not check(port>=0,"missing final errand on chart"):return
	var next=port
	for i in range(d.floor-1,-1,-1):
		var prev=d.rows[i].find_custom(func(node):return next in node.next)
		if not check(prev>=0,"unreachable story node"):return
		d.path.push_front(prev)
		next=prev
	v._map_page()
	v=restored(v)
	if not check(v.act("voy_node",port) and v.d.page.get("event_id")==first+2,"land on the story"):return
	var forged=v.save_data()
	forged.path.pop_back()
	check(not Voyage.new().load_data(forged),"unvisited story page")
	check(not b.card(id).name in str(v.info()),"unread prize")
	var other=restored(v)
	check(other.act("voy_event",2) and not id in other.d.deck,"other reply granted a card")
	v=restored(v)
	check(v.act("voy_event",0) and v.d.deck.back()==id,"story delivery")
	v=restored(v)
	var fake=v.save_data()
	fake.deck.append(id+"+")
	check(not Voyage.new().load_data(fake),"duplicate prize")
	fake=v.save_data()
	fake.deck[-1]=b.thread_card(h,(story+1)%4)
	check(not Voyage.new().load_data(fake),"wrong story")
	for tier in [0,1,2,3,12,13]:
		v.d.queue=[["map"]]
		v._card_page(tier)
		check(v.d.page.options.all(func(o):return not b.is_thread_card(o.get("card"))),"mixed ordinary choice")
		fake=v.save_data()
		fake.page.options[0].card=id
		check(not Voyage.new().load_data(fake),"forged choice")
	v._make_shop()
	check(v.d.stock.all(func(lot):return not b.is_thread_card(lot.get("card"))),"mixed stock")
	fake=v.save_data()
	fake.stock[0].card=id
	check(not Voyage.new().load_data(fake),"forged stock")
	v.d.mail_id=id
	for action in [1,2]:
		v.d.queue=[["map"]]
		v._camp()
		check(v.act("voy_camp",action),"enter camp")
		v=restored(v)
		var slot=v.d.deck.size()-1
		check(v.act("voy_deck",slot),"confirm change")
		v=restored(v)
		var delivery=Fight.parcel_card(v.d.deck,id,0)
		check(delivery==(id+"+" if action==1 else ""),"upgraded parcel or receipt")
		var f=Fight.new()
		f.start(v.d,3,false,3921)
		check(f.s.receipt and f.s.delivered==delivery and f.s.hand.count(id+"+")==int(action==1),"next opening hand")

# The courier's previous parcel puts the exact sheet in hand, without modifying
# the draw order. Only the branch-specific resources below are staged.
func deal(id:String,flags:Dictionary={},enemy:int=3):
	var h=b.card(id).hero
	var deck=[id]
	for i in 14:deck.append("%d_00"%h)
	var f=Fight.new()
	f.start({"hero":h,"difficulty":2,"chapter":3,"wins":7,"rules":7,"hp":60,"max_hp":60,
		"deck":deck,"mail_id":id,"relics":[]},enemy,false,3921)
	check(f.s.hand[0]==id and f.s.hand.size()==5,"opening hand")
	f.s.merge(flags,true)
	return f

func branch(id:String,flags:Dictionary={}):
	var f=deal(id,flags)
	check(f.play(0),"play branch")
	return f

func transfer(id:String):
	label=id
	var f=deal(id)
	var before=f.save_data()
	check(f.preview(0)!="" and f.s==before,"preview changed state")
	var peer=Fight.new()
	check(peer.load_data(JSON.parse_string(JSON.stringify(before))),"battle save")
	check(f.play(0) and peer.play(0) and f.s==peer.s,"repeat after resume")
	check(f.s.spent==[id] and not f.s.hand.has(id),"physical transfer")
	check(peer.load_data(JSON.parse_string(JSON.stringify(f.save_data()))) and peer.s==f.s,"post-play save")
	f=deal(id)
	check(f.mail(0) and f.s.sent==id and f.s.gone==[id] and f.s.played==0,"forward a story card")
	check(peer.load_data(JSON.parse_string(JSON.stringify(f.save_data()))) and peer.s==f.s,"sent save")

func timing(h:int,up:bool):
	var ids=[]
	for i in 4:
		var id=b.thread_card(h,i)+("+" if up else "")
		ids.append(id)
		transfer(id)
	label="courier %d / upgraded %s"%[h,str(up)]
	var draw=2 if up and h!=3 else 1
	var f
	var g
	match h:
		0:
			f=branch(ids[0],{"stamps":[0,1],"last":1})
			g=branch(ids[0],{"last":2})
			check(f.s.hand.size()==4+draw and f.s.feather==1 and f.s.returning==[ids[0]],"kite completes stamp")
			check(g.s.feather==0 and g.s.returning==([ids[0]] if up else []),"same colour without stamp")
			f=deal(ids[1],{"resource":3})
			check(f.ability(1) and f.play(0),"turn sword inward")
			g=branch(ids[1],{"resource":3})
			check(f.s.extra==2 and g.s.extra==0 and g.s.block==f.s.block+(-2 if up else 2),"stance or shield")
			f=branch(ids[2])
			g=branch(ids[2],{"played":2,"flashes":1,"feather":1})
			check(f.s.open==1 and g.s.open==int(up) and g.s.flashes==2 and g.s.feather==0,"opening or follow-up")
			f=branch(ids[3])
			g=branch(ids[3],{"feather":1})
			check(f.s.feather==1 and g.s.feather==2 and g.s.returning==([ids[3]] if up else []),"check before feather")
			check(f.end_turn() and f.s.hand[0]==ids[3] and f.s.hand.size()==6,"single return before draw")
		1:
			f=branch(ids[0],{"block":7})
			g=branch(ids[0],{"block":7,"art_used":true})
			check(f.s.hand.size()==4+draw and f.s.block==2 and f.s.cargo==5 and g.s.block==7 and g.s.extra==1,"load or follow")
			f=branch(ids[1])
			g=branch(ids[1],{"cargo":8})
			check(f.s.slow==6 and f.s.stay==0 and g.s.slow==(6 if up else 0) and g.s.stay==1,"empty or heavy")
			f=branch(ids[2],{"cargo":8})
			g=branch(ids[2],{"cargo":8,"played":2})
			check(f.s.cargo==12 and g.s.cargo==(12 if up else 8) and f.s.foe_hp-g.s.foe_hp==(6 if up else 4),"load or fire")
			f=branch(ids[3],{"resource":4})
			g=deal(ids[3])
			check(f.s.cargo==2 and f.s.future==0,"boiler "+str([f.s.cargo,f.s.resource,f.s.future]))
			check(g.s.plan[3]=="drain" and g.end_turn() and g.s.energy==3,"regrowth offsets energy drain")
			g=deal(ids[3],{},0)
			check(g.end_turn() and g.s.energy==4,"regrowth without energy drain")
		2:
			f=branch(ids[0])
			g=branch(ids[0],{"dream":12,"dream_age":2})
			check(f.s.dream==5 and f.s.hand.size()==4+draw and g.s.dream==(17 if up else 12) and g.s.dream_age==1,"seed or extend")
			f=branch(ids[1],{"ash":3})
			g=branch(ids[1],{"ash":3,"dream":12})
			check(f.s.resource==3 and f.s.ash==0 and f.s.dream==0 and g.s.resource==0 and g.s.ash==0 and g.s.dream==18,"ash split")
			f=branch(ids[2],{"dream":12,"dream_age":1})
			g=branch(ids[2],{"played":2,"dream":12,"dream_age":1})
			check(f.s.dream==(6 if up else 0) and f.s.dream_age==0 and f.s.resource==4,"break mature dream into ink")
			check(g.s.dream==18 and g.s.dream_age==1 and g.s.resource==0,"extend instead of waking")
			f=branch(ids[2],{"dream":5})
			check(f.s.dream==(11 if up else 5) and f.s.resource==0,"small dream survives the gong")
			f=branch(ids[3],{"art_used":true})
			g=deal(ids[3])
			check(f.s.dream==5 and f.s.delay==0 and g.end_turn() and g.s.last_attack.deferred_hit.loss==7,"regrow or wait")
		3:
			var pile=["3_03","3_02","3_01","3_00"]
			f=branch(ids[0],{"draw":pile.duplicate()})
			g=branch(ids[0],{"draw":pile.duplicate(),"known_top":"3_00"})
			var after=pile[-1-draw]
			check(f.s.hand.size()==4+draw and f.s.known_top==after and g.s.known_top==after,"only reveal the new top")
			check(f.s.extra==int(up) and g.s.extra==1 and f.s.hand==g.s.hand,"read old top first")
			check(g.end_turn() and g.s.hand.size()==6 and g.s.hand.front()==after,"carry a known opening")
			f=branch(ids[1],{"wager":0,"win_bet":true,"chips":1})
			g=branch(ids[1],{"wager":0,"win_bet":false})
			check(f.s.slow==7 and f.s.chips==0 and g.s.slow==0 and g.s.chips==2,"share or replenish")
			f=branch(ids[2])
			g=branch(ids[2],{"played":2,"chips":1})
			check(f.s.resource==2 and g.s.resource==(2 if up else 0) and g.s.chips==0 and g.s.hand.size()==6,"ring or draw")
			f=branch(ids[3],{"art_used":true,"wager":-1})
			g=deal(ids[3])
			check(f.s.returning==[ids[3]] and f.s.extra==0 and g.end_turn() and g.s.hand.size()==6,"cash out or hold")

func slam():
	label="shield discharge"
	var glossary=Terms.new()
	for key in b.collection_ids(1):
		var card=b.card(key)
		if card.fx.any(func(fx):return fx[0]=="slam"):
			for id in [key,key+"+"]:
				check("至多留40盾" in b.card(id).text and "至多留40盾" in glossary.words(b.card(id)),id)
				var f=branch(id,{"block":54,"art_used":true})
				check(f.s.block==40,"cap "+id)
				if b.card(id).fx.has(["slam",1,"anchored"]):
					f=branch(id,{"block":54})
					check(f.s.block==54,"no discharge before ship art "+id)
		elif card.fx.any(func(fx):return fx[0] in ["bash","ram"]):
			check(not "留40盾" in card.text,"unrelated shield effect "+key)

func _init():
	catalogue()
	for h in 4:
		for story in 4:shoreline(h,story)
		for up in [false,true]:timing(h,up)
	slam()
	print("THREAD CARDS 4 stories x 4 couriers / 32 faces / ",checks," checks / ",failed," failed")
	quit(int(failed>0))
