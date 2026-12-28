extends SceneTree
## Run through public moves, restart the program and reopen the encounter.
## Only storage is replaced. The normal serializer, rank checks, voyage, battle,
## menu confirmation and quick slot all run unchanged.
const Bookmark=preload("res://tests/route_bookmark.gd")
const Slots=preload("res://scripts/save_slots.gd")
const Mist=preload("res://scripts/mist_chart.gd")
class Desk extends "res://scripts/main.gd":
	var bag:Dictionary
	func _write(file,data):
		bag[file]=JSON.stringify(data,"",false,true)
		return true
	func _read(file):
		# This storage-only fixture recreates many scenes in a single frame.
		# Keep music off from _ready, before the native audio mixer starts.
		if file==SETTINGS and not bag.has(file):return {"muted":true}
		return JSON.parse_string(bag[file]) if bag.has(file) else {}
	func _erase_backup():pass

var p
var memory={}
var tests=0
var failures=0

func _initialize():
	call_deferred("_run")

func expect(ok:bool,why:String)->bool:
	tests+=1
	if not ok:
		failures+=1
		push_error(why)
	return ok

func boot():
	if is_instance_valid(p):p.free()
	p=Desk.new()
	p.bag=memory
	root.add_child(p)
	p.set_process(false)
	p._motion=false
	p.muted=true

func go(action:String,arg:int=-1):
	p.t+=2.
	p.act(action,arg)

func compare_opening(v,f,duration:float):
	expect(p.screen=="run" and p.modal=="" and p.v.d.stage=="battle","bad scene")
	expect(p.v.save_data()==v,"route, cargo, entry HP, collection or RNG changed")
	expect(p.fight.save_data()==f,"opening opponents, hp, hand or seed changed")
	expect(p.fight.view().turn==1 and p.fight.s.phase==1,"retained turn or phase")
	expect(p.selected==-1 and p.intel.pinned=="" and not p.lifting,"stale aim or hand")
	expect(p.sailing_seconds==duration,"lost sailing time")

func retry():
	go("retry_battle")
	expect(p.modal=="retry","missing confirmation")
	go("confirm_retry")

func dragon(first_target:int):
	memory.clear()
	boot()
	p._record.rank_clears={"3":3}
	p.save_settings()
	# Migrate an actual 0.6 voyage at the gate. Rebuild the first hand and
	# all later moves with the current card rules, including the price of mail.
	var stage=Bookmark.open("K3.8")
	if not expect(p.v.load_data(stage.voyage.save_data()),"dragon itinerary"):return
	p.crew=p.v.d.hero
	p.screen="run"
	p.sailing_seconds=101.75
	p.enter_stage()
	var v=p.v.save_data()
	var opening=p.fight.save_data()
	expect(not opening.has("tide") and not v.has("bursts"),"retired meter restored")
	var trace=">bce2dbcdcbab.eeaa2ac.3aabd.gcba1f.cad3." if first_target==2 else "<b2cadacbcbbd.2ebc.c2be.2bbbbaa.3acea."
	for code in trace:expect(dragon_action(code),"bad input "+code)
	var halfway=p.fight.save_data()
	expect(halfway.phase==2 and p.fight.view().turn==6,"missing second phase")
	expect(halfway.sides[first_target-1].hp==0 and halfway.sides[2-first_target].hp>0,"wrong broken part")
	p.sailing_seconds=152.125
	go("quick_save")
	expect(p.slots.store(p,2),"manual")
	var quick=memory[Slots.FILES[1]]
	var manual=memory[Slots.FILES[2]]
	go("pause")
	go("home")
	expect(p.screen=="home" and p._can_continue,"pause > home")
	var original=memory[p.SLOT]
	boot()
	go("retry_battle")
	go("back")
	expect(p.modal=="" and p.screen=="home" and memory[p.SLOT]==original,"cancel replaced the checkpoint")
	go("resume")
	expect(p.fight.save_data()==halfway,"exact resume")
	go("home")
	retry()
	compare_opening(v,opening,152.125)
	expect(memory[Slots.FILES[1]]==quick and memory[Slots.FILES[2]]==manual,"other slots altered")
	var ledger=memory[p.SETTINGS]
	boot()
	go("resume")
	compare_opening(v,opening,152.125)
	go("quick_load")
	go("slot_confirm")
	expect(p.fight.save_data()==halfway,"quick save lost the second phase")
	go("home")
	retry()
	compare_opening(v,opening,152.125)
	for code in trace:expect(dragon_action(code),"repeat "+code)
	expect(p.fight.save_data()==halfway,"replay changed draws, phase or boss attack")
	expect(memory[p.SETTINGS]==ledger,"duplicate unlock or entry in logbook")
	var forged=Slots.snapshot(p)
	forged.fight.rules=7
	expect(Slots.decode(p,forged).is_empty(),"mixed voyage and encounter rules")

func dragon_action(code:String):
	return Bookmark.move(p.fight,code)

func fresh(hero:int):
	memory.clear()
	boot()
	# Both assigned coastlines, each with an ordinary berth in column one.
	var serial=1 if hero%2==0 else 223
	p.v.start(hero,1,serial)
	p.screen="run"
	p.crew=hero
	p.save_run()
	go("home")
	go("retry_battle")
	expect(p.modal=="" and p.screen=="home","non-battle restart shown")
	go("resume")
	var intro=p.v.info()
	var coast=Mist.sea(serial,1)
	if not expect(intro.options.size()==1 and intro.options[0].arg==coast,"one assigned chart after resume"):return
	if not expect(p.v.act(intro.options[0].action,coast),"follow the assigned chart"):return
	var token=p.v.info().options[0]
	expect(p.v.act(token.action,token.arg),"choose trinket")
	var port=p.v.info().options.filter(func(o):return o.get("kind","")=="fight")
	if not expect(not port.is_empty(),"route to non-elite"):return
	expect(not port[0].has("enemy") and not port[0].has("formation"),"encounter shown before landing")
	if not expect(p.v.act(port[0].action,port[0].arg),"reach first encounter"):return
	p.enter_stage()
	var v=p.v.save_data()
	var initial=p.fight.save_data()
	expect(initial.rules==7 and not initial.elite and v.map_id==coast and initial.enemy==v.rows[0][port[0].arg].enemy,"first battle rules and actual opponent")
	go("hand",0)
	go("play")
	go("end")
	expect(p.fight.s.turn>1,"expected a real second turn")
	go("home")
	boot()
	retry()
	compare_opening(v,initial,0.)
	go("confirm_retry")
	expect(p.fight.save_data()==initial,"stray confirm")

func _run():
	for hero in 4:fresh(hero)
	for part in [1,2]:dragon(part)
	p.free()
	await create_timer(.20,true,false,true).timeout
	print("Restart encounter  ",tests," checks  ",failures," failures")
	quit(1 if failures else 0)
