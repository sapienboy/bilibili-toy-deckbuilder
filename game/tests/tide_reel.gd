extends "res://tests/desk_demo.gd"
## --resolution 1920x1080 --fixed-fps 60 --write-movie LAST.avi
## Default: two regular fights reached on the current chart. Only normal
## gameplay is recorded. Use -- --verify for a fast headless replay, or
## -- --entries and -- --legacy for the separate studio and migration cuts.
const RATE=60
const Formations=preload("res://scripts/formation.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/fight.gd")
const HAND="abcdefghij"
const HEROES=[0,3]
const SEEDS=[3,27]
const SHOTS=["ed2cc.","2gfh<bggb"]
const CARDS=[
	["0_49+","0_71","0_42+","0_37"],
	["3_48+","3_25+","3_70","3_46+","3_49","3_75","3_03"]
]
# Each port is an action and argument, not an index into a private deck.
# ! marks a completed fight. Letters select the current hand slot, capitals
# send a card. 1..3 use arts, 0<> aim, and a dot passes the turn.
const ITINERARIES=[
"""
region:1 relic:39
node:1 event:0
node:2 event:2 card:1
node:1 !bba.2bca. bounty:0 skip:-1
node:2 relic:19
node:0 !b2ba.2ccd.2aca.2dbb.c card:0 relic:3
node:0 !<b2ca receive:1
node:0 buy:1 buy:2 deck:8 buy:0 leave:-1
node:1 bounty:1 card:1
node:1 event:0
node:0 challenge:2 !>c2cc.d2.d2abB.eba.c2c.2ea card:1 relic:84 stamp:1 deck:8 talent:1
region:2
node:1 bounty:0 relic:13
node:1 !eadC.a2adb.2ac card:2
node:1 event:0
node:1 event:0
node:1 camp:0
node:1 freight:0
node:0 event:1 deck:9
node:0 !adaA.2accc.c bounty:0 skip:-1
node:1 !<adcc.2aca.ed receive:1
node:0 challenge:1 !bc2d.2dba.2caa.bda.2adaa.2ebd.a card:0 relic:144 stamp:1 deck:0 talent:1
region:5
node:0 bounty:0 relic:40
node:0 !e2aa.2bdbab.cd1e card:2
node:1 event:0
node:0 dock:0 deck:13
node:1 event:0
node:2 event:1 deck:15
node:0 !c2aca.<dcbc.2cf receive:1
node:0
""",
"""
region:1 relic:57
node:1 event:0
node:2 relic:7
node:2 bounty:0 relic:58
node:0 !<ba2aB.cca3c.a receive:1
node:1 bounty:0 relic:2
node:0 !cc2abbc.2dcaB.bbb.2badb.2cba.2e card:0 relic:15
node:1 event:1
node:1 buy:1 buy:2 deck:10 leave:-1
node:2 !fe2ec.bdcd2a. card:2 relic:32
node:0 challenge:1 !b2aebbaA.ac.bbd3.2bab.bd1fdecc. card:2 relic:130 stamp:0 deck:0 talent:1
region:2
node:0 bounty:0 relic:9
node:1 event:0
node:0 !<2cbae.e2be card:2
node:0 !2bbcdbaa.fd3.b2f card:0 relic:1
node:0 dock:0 deck:14
node:1 !>2e<bd.eda3dd.aa2a card:2
node:1 buy:1 buy:2 deck:13 leave:-1
node:1 !2ehde.1 skip:-1
node:1 buy:2 deck:1 leave:-1
node:0 challenge:2 !<2adaabc.ec2bae.2cfbc.a2h card:0 relic:93 stamp:1 deck:8 talent:0
region:4
node:1 event:0
node:1 event:1
node:0 !2deaa.2dgd bounty:0 skip:-1 relic:4
node:1 buy:1 leave:-1
node:2 !2gfbafcebbE.2d card:2
node:2 relic:20
node:1 event:0
node:0
"""
]
var sizes={}
var checked_draw=false
var checked_discard=false
var checked_hit=false
var hz=RATE

func move_card(f,key:String)->bool:
	if key==".":return f.end_turn()
	if key in "0<>":return f.aim("0<>".find(key))
	if key in "123":return f.ability(int(key)-1)
	if key in HAND:return f.play(HAND.find(key))
	return key in HAND.to_upper() and f.mail(HAND.find(key.to_lower()))

func encounter(v):
	var page=v.info()
	var f=Fight.new()
	f.start(v.d,page.enemy,page.elite,page.battle_seed)
	return f

func travel(index:int):
	var v=Voyage.new()
	v.start(HEROES[index],1,SEEDS[index])
	for row in ITINERARIES[index].replace("\n"," ").split(" ",false):
		if row.begins_with("!"):
			if v.d.stage!="battle":return null
			var f=encounter(v)
			for key in row.substr(1):
				if not move_card(f,key):return null
			if f.s.outcome!="win" or not v.finish_battle(f.view()):return null
		else:
			if not v.act("voy_"+row.get_slice(":",0),int(row.get_slice(":",1))):return null
	if v.d.stage!="battle" or v.book.is_boss(v.d.page.enemy):return null
	return v

func prepare(index:int):
	var v=travel(index)
	if v==null:
		expect(false,"itinerary changed for seed "+str(SEEDS[index]))
		return null
	var f=encounter(v)
	var card_no=0
	var trace=[]
	for key in SHOTS[index]:
		if key in HAND:
			var slot=HAND.find(key)
			if slot not in range(f.s.hand.size()) or f.s.hand[slot]!=CARDS[index][card_no]:
				print("Hand ",f.s.hand," at ",key)
				expect(false,"changed card "+CARDS[index][card_no])
				return null
			card_no+=1
		if not move_card(f,key):
			expect(false,"unplayable shot "+key)
			return null
		trace.append(f.s.hand.size())
	expect(card_no==CARDS[index].size(),"missing play")
	expect(f.s.turn==2 and f.s.outcome=="" if index==0 else f.s.outcome=="win" and 10 in trace,"changed outcome")
	print("Voyage ",SEEDS[index]," · ",v.d.chapter,".",v.d.floor+1," ",v.d.page.title," counts ",trace," result ",f.s.outcome)
	return v
class Timecode extends "res://scripts/score.gd":
	var cadence=60
	func _now_ms()->int:return roundi(Engine.get_process_frames()*1000./cadence)
class Player extends Recording:
	var memory={}
	func _read(file):
		if memory.has(file):return JSON.parse_string(memory[file])
		return {"rank_clears":{"3":3},"volume":3,"music_level":2,"fx_level":2,"motion":true} if file==SETTINGS else {}
	func _write(file,data):
		memory[file]=JSON.stringify(data,"",false,true)
		return true

func one():
	app._process(1./hz)
	app.queue_redraw()
	await RenderingServer.frame_post_draw
	ticks+=1

func pause(seconds:float):
	for i in roundi(seconds*hz):await one()

func go(where:Vector2,duration:float):
	var start=app.cursor if app.cursor.x>0 else where+Vector2(0.,41.)
	var length=maxi(1,roundi(duration*hz))
	for i in length:
		var u=smoothstep(0.,1.,(i+1.)/length)
		point(start.lerp(where,u)+Vector2(0.,-sin(u*PI)*16.))
		await one()

# The visual entrance is independent of the voyage and encounter RNGs.
func show_pose(form:int):
	var rolls=RandomNumberGenerator.new()
	for n in 96:
		rolls.seed=n
		if rolls.randi_range(0,3)==form:
			app.board._cast.arrivals._rng.seed=n
			return
	expect(false,"cannot find entry")

func field(hero:int,enemy:int,sea:int=0,party:bool=false,form:int=-1):
	app.release_pointer()
	app.cursor=Vector2(-200,-200)
	app._modal_stack.clear()
	app._battle_result.clear()
	app.intel.clear()
	app.screen="run"
	app.modal=""
	app.crew=hero
	app.difficulty=1
	app.v.start(hero,1,5)
	var d=app.v.d
	d.map_id=sea
	d.chapter=1+floori(sea/2.)
	d.stage="battle"
	d.page={"kind":"battle","title":app.book.enemy(enemy).name,"battle_seed":5,"enemy":enemy,"elite":enemy in range(30,48)}
	if party:d.page.formation=Formations.lineup(sea,enemy,d.page.elite)
	app.enter_stage()
	if form>=0:show_pose(form)
	print("Cut at ",ticks," hero ",hero," enemy ",enemy)
	await pause(2.68 if app.book.is_boss(enemy) else (1.30 if form>=0 else 1.02))
	if form>=0:expect(app.board._cast.arrivals.variation==form,"wrong arrival")

func strike(id:int,dragged:bool=false):
	var code="%d_%02d"%[app.crew,id]
	var slot=app.fight.s.hand.find(code)
	expect(slot>=0,"missing "+code)
	if slot<0:return
	var before=app.fight.s.total_played
	if dragged:
		await go(pos("hand",slot),.27)
		await pause(.38)
		app._pointer_down(-1,screen_pos(app.cursor))
		await go(app.cursor+Vector2(0,-106),.11)
		await go(Vector2(805,468),.237)
		await pause(.087)
		app._pointer_up(-1,screen_pos(app.cursor))
	else:
		await go(pos("hand",slot),.21)
		await pause(.17)
		app.act("hand",slot)
		await pause(.14)
		app.act("play")
	point(Vector2(-999.,-999.))
	await pause(.87)
	expect(app.fight.s.total_played==before+1,"card did not resolve "+code)

func enemy_turn():
	var turn=app.fight.s.turn
	await click("end",-2,.24)
	point(Vector2(-999.,-999.))
	await pause(1.04)
	expect(app.fight.s.turn==turn+1,"missing opponent")

func parade():
	# The same two opening card choices must never depend on a pose.
	var scenes=[[0,0],[10,3],[3,2],[30,0]]
	for h in 4:
		for style in 4:
			var index=(h+style)%4
			var pair=scenes[index]
			await field(h,pair[0],pair[1],index==3,style)
			print("Entry shot ",[h,style,ticks])
	await field(1,14,3,false,1)
	await field(0,16,5,false,2)
	await end_roll()

func dragon_checkpoint():
	var old=Mark.open("K3.8")
	app.release_pointer()
	app.cursor=Vector2(-999.,-999.)
	app.intel.clear()
	app.v=app.make_voyage()
	expect(app.v.load_data(old.voyage.save_data()),"chart migration")
	var d=app.v.d
	app.fight=app.make_fight()
	app.fight.start(d,d.page.enemy,d.page.elite,d.page.battle_seed)
	app.crew=d.hero
	app.difficulty=d.difficulty
	for code in ">2becbcdbeaeaaba.cbd3d.1daf.":
		expect(Mark.move(app.fight,code),"turn "+code)
	expect(app.fight.s.phase==2 and app.fight.s.sides[1].hp==0,"reach second act")
	app.save_run()
	var actual=app.slots.decode(app,app._read(app.SLOT))
	expect(app._resume_world(actual),"resume dragon")
	await pause(1.12)

func fade(to:float,seconds:float):
	var before=app.cover
	var frames=maxi(1,roundi(seconds*hz))
	for i in frames:
		app.cover=lerpf(before,to,smoothstep(.0,1.,(i+1.)/frames))
		await one()

func check_fan():
	if app.v.d.stage!="battle" or app.fight.s.outcome!="":return
	var motion=app.board.sheets
	var hand=app.fight.s.hand
	var n=hand.size()
	expect(motion._layout==hand and motion._starts.is_empty(),"incomplete hand at "+str(ticks))
	for i in n:
		var a=motion._centres.get(i,Vector2.ZERO)
		var b=motion._centres.get(n-1-i,Vector2.ZERO)
		expect(absf(a.x+b.x-app.w)<1.1,"hand off centre "+str(n))
	sizes[n]=true

func open_scene(index:int,route):
	app.release_pointer()
	app.cursor=Vector2(-999,-999)
	app._modal_stack.clear()
	app.intel.clear()
	app.modal=""
	app.screen="run"
	app.crew=HEROES[index]
	app.difficulty=1
	app.v=route
	app.fight=app.make_fight()
	app.enter_stage()
	var form=[1,2][index]
	show_pose(form)
	print("Scene ",index," @",ticks," ",app.v.info().title," · ",app.fight.s.hand)
	await fade(0.,.22)
	await pause(1.08)
	expect(app.board._cast.arrivals.variation==form,"entry")
	check_fan()

func film_art():
	await click("ability",-2,.24)
	await pause(.28)
	expect(app.modal=="ability","art page")
	await go(pos("art",1),.25)
	await pause(.77)
	app._pointer_down(-1,screen_pos(app.cursor))
	await pause(.066)
	app._pointer_up(-1,screen_pos(app.cursor))
	point(Vector2(-999,-999))
	await pause(.64)
	expect(app.modal=="" and app.fight.s.art_used,"art did not resolve")
	check_fan()

func film_play(key:String,id:String,read:float,rest:float):
	var slot=HAND.find(key)
	var old=app.fight.view()
	if slot not in range(old.hand.size()) or old.hand[slot]!=id:
		expect(false,"hand changed before "+id)
		return
	var item=app.book.card(id)
	await go(pos("hand",slot),.20)
	await pause(read)
	expect(app.board.lift_index==slot,"wrong face under cursor "+item.name)
	var start=app.cursor
	app._pointer_down(-1,screen_pos(start))
	await go(start+Vector2(0,-104),.15)
	await go(Vector2(808,462),.28)
	await pause(.084)
	expect(app.lifting and app.scrub_index==slot,"drag changed slot "+item.name)
	var draw=app.fight.s.draw.size()
	app._pointer_up(-1,screen_pos(app.cursor))
	print("Release ",ticks," ",item.name," · slot ",slot+1," · hand ",old.hand.size()," → ",app.fight.s.hand.size())
	point(Vector2(-999,-999))
	expect(app.fight.s.total_played==old.plays+1,"failed to play "+item.name)
	await one()
	if app.fight.s.draw.size()<draw and not app.board.sheets._starts.is_empty():checked_draw=true
	if app.fight.s.foe_hp<old.foe_hp or app.fight.s.foe_block<old.foe_block:checked_hit=true
	await pause(rest)
	check_fan()

func film_turn():
	var turn=app.fight.s.turn
	var remaining=app.fight.s.hand.size()
	await click("end",-2,.27)
	point(Vector2(-999,-999))
	checked_discard=remaining>0 and app.board.sheets._out.size()>=remaining
	print("End turn ",ticks," · ",remaining," cards")
	await pause(1.42)
	expect(app.fight.s.turn==turn+1 and app.fight.s.hand.size()>=5,"no return hand")
	check_fan()

func film():
	var scenes=[prepare(0),prepare(1)]
	if invalid:
		app.free()
		quit(1)
		return
	# The two sequences start after launch. Enable the in-game sound
	# mix before the entrance, just as an ordinary departure does.
	app._activated=true
	for index in 2:
		await open_scene(index,scenes[index])
		if index==0:
			await go(pos("intent",0),.26)
			await pause(1.20)
			point(Vector2(-999,-999))
			await pause(.25)
		var card_no=0
		for key in SHOTS[index]:
			if invalid:break
			if key=="2":await film_art()
			elif key==".":await film_turn()
			elif key=="<":
				await click("aim",1,.31)
				await pause(.48)
				expect(app.fight.s.target==1,"aim at the escort")
				point(Vector2(-999,-999))
			else:
				var id=CARDS[index][card_no]
				var read=.38
				var rest=.80
				match id:
					"0_49+","3_48+":read=.81;rest=1.06
					"0_37","3_75":read=1.17;rest=1.03
					"0_42+","3_25+":read=.60;rest=.90
					"3_70":read=.54;rest=1.38
					"3_49":read=.86;rest=1.18
					"3_03":read=.57;rest=.95
				var finish=index==1 and card_no==CARDS[index].size()-1
				await film_play(key,id,read,.58 if finish else rest)
				card_no+=1
		if invalid:break
		expect(app.fight.s.outcome==("" if index==0 else "win"),"unexpected settlement")
		await fade(1.,.29)
	for n in range(4,11):expect(sizes.has(n),"no centred hand of "+str(n))
	expect(checked_draw and checked_discard and checked_hit,"missing real deal, discard or impact")
	expect(ticks>=28*hz and ticks<=45*hz,"edit duration")
	print("Reel frames ",ticks," at ",hz," fps, seconds ",float(ticks)/hz," sizes ",sizes.keys()," failures ",invalid)
	app.free()
	quit(int(invalid>0))

func run():
	if "--verify" in OS.get_cmdline_user_args():
		for i in 2:prepare(i)
		quit(int(invalid>0))
		return
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var args=OS.get_cmdline_user_args()
	if "--probe" in args:hz=15
	app=Player.new()
	app.score=Timecode.new()
	app.score.cadence=hz
	var normal="--entries" not in args and "--legacy" not in args
	if normal:app.cover=1.
	root.add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.set_process(false)
	app.set_process_input(false)
	await one()
	if normal:
		await film()
		return
	if "--entries" in OS.get_cmdline_user_args():
		await parade()
		return
	await field(0,0)
	await strike(2,true)
	await strike(0)
	await go(pos("intent",0),.25)
	await pause(.73)
	await enemy_turn()
	await field(1,30)
	await strike(3)
	await enemy_turn()
	await field(2,3,2)
	await strike(0)
	await enemy_turn()
	await field(3,30,0,true)
	await strike(0)
	await strike(2)
	await enemy_turn()
	await field(0,16,5)
	await strike(1)
	await enemy_turn()
	print("Recorded encounter sequence to ",ticks," frames")
	await dragon_checkpoint()
	var run=app.v.save_data()
	expect(app.fight.s.turn==4 and app.fight.s.total_played>0,"bad checkpoint")
	await click("pause")
	await pause(.45)
	await click("home")
	await pause(.61)
	expect(app.screen=="home" and app._can_continue,"home")
	await click("retry_battle")
	await pause(.56)
	await click("confirm_retry")
	point(Vector2(-999.,-999.))
	await pause(2.80)
	expect(app.fight.s.turn==1 and app.fight.s.phase==1 and app.fight.s.total_played==0 and app.v.save_data()==run,"retry")
	await end_roll()

func end_roll():
	for i in 20:
		app.cover=(i+1)/20.
		await one()
	print("Reel frames ",ticks," failures ",invalid)
	app.free()
	quit(1 if invalid else 0)
