extends SceneTree
## Test resolved hits against the uninstrumented rules, including a real
## save_slots round trip with no player files. No display or audio device.
const Slots=preload("res://scripts/save_slots.gd")
const Stage=preload("res://scripts/stage_fight.gd")
const Rules=preload("res://scripts/fight.gd")
const View=preload("res://scripts/battle_view.gd")
const Gauges=preload("res://scripts/impact_gauges.gd")
const Score=preload("res://scripts/score.gd")
const Maps=preload("res://scripts/voyage.gd")
class Post extends "res://scripts/main.gd":
	func _read(path):return {"muted":true} if path==SETTINGS else {}
	func _write(_name,_data):return true
	func _erase_backup():pass

var checks=0
var failures=0

func _check(ok:bool,reason:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",reason)
	return ok

func _initialize():call_deferred("_run")

func _turn():
	var v=Maps.new()
	v.start(0,1,111)
	var live=Stage.new()
	var plain=Rules.new()
	for f in [live,plain]:f.start(v.d,1,false,5)
	var before=live.view()
	var board=View.new()
	live.start_contacts(true)
	live.end_turn()
	var receipt=live.take_contacts()
	plain.end_turn()
	var after=live.view()
	_check(live.save_data()==plain.save_data() and after==plain.view(),"enemy hits changed")
	board.feedback(before,after,"end",0.,-1,receipt)
	var e=board._events.back()
	if not _check(receipt.size()==2 and e.received.size()==2,"paper crane hits"):return
	for i in 2:
		var time=Score.FOE_HIT+i*Score.FOLLOW
		for side in [-1,1]:
			var due=Gauges.pending([e],time+side*.002).get(-1,Vector2i.ZERO)
			var actual=after.hp-due.x
			_check(actual==before.hp-(i+int(side>0))*before.per_hit,"single attack beat "+str(i))
	_check(Gauges.pending([e],1.).is_empty(),"stale beat")
	live.start_contacts(false)
	_check(not live.play(-1) and live.take_contacts().is_empty() and not live._rolling,"rejected action retained a receipt")

func _cards():
	var v=Maps.new()
	v.start(0,1,111)
	var live=Stage.new()
	var plain=Rules.new()
	var board=View.new()
	for f in [live,plain]:f.start(v.d,0,false,5)
	var start=live.s.foe_hp
	var first=0
	for index in 2:
		var before=live.view()
		var slot=before.hand.find("0_00")
		live.start_contacts(false)
		_check(live.play(slot) and plain.play(slot),"starter unavailable")
		var receipt=live.take_contacts()
		var after=live.view()
		_check(plain.s==live.s and plain.view()==after,"strike changed the result")
		board.feedback(before,after,"play",.14*index,slot,receipt)
		if index==0:first=live.s.foe_hp
	for sample in [[.15,start],[.18,first],[.76,live.s.foe_hp]]:
		var pending=Gauges.pending(board._events,sample[0])
		_check(live.s.foe_hp-pending.get(0,Vector2i.ZERO).x==sample[1],"overlapping cards at "+str(sample[0]))

func _pierce():
	var v=Maps.new()
	v.start(0,1,111)
	var f=Stage.new()
	var board=View.new()
	f.start(v.d,1,false,5)
	_check(f.play(f.s.hand.find("0_01")),"five shield")
	var before=f.view()
	f.start_contacts(true)
	f.end_turn()
	var after=f.view()
	board.feedback(before,after,"end",0.,-1,f.take_contacts())
	_check(before.block==5 and before.per_hit==5 and after.hp==before.hp-5,"shield fixture")
	# First hit slips two past the guard. The second breaks what remains
	# before its last three points reach the courier.
	for sample in [[.256,0,5],[.263,2,2],[.328,2,0],[.365,5,0]]:
		var due=Gauges.pending(board._events,sample[0]).get(-1,Vector2i.ZERO)
		_check(Vector2i(after.hp,after.block)-due==Vector2i(before.hp-sample[1],sample[2]),"guard at "+str(sample[0]))

func _double():
	var v=Maps.new()
	v.start(0,1,111)
	var f=Stage.new()
	for seed_value in range(1,25):
		f.start(v.d,0,false,seed_value)
		if "0_03" in f.s.hand:break
	var index=f.s.hand.find("0_03")
	if not _check(index>=0,"two-hit starter missing"):return
	var before=f.view()
	f.start_contacts(false)
	_check(f.play(index),"two-hit starter")
	var after=f.view()
	var board=View.new()
	board.feedback(before,after,"play",0.,index,f.take_contacts())
	var e=board._events.back()
	_check(e.strikes==2 and before.foe_hp-after.foe_hp==12,"two blade strikes")
	for sample in [[-.001,0],[.003,6],[.064,6],[.068,12]]:
		var due=Gauges.pending([e],e.foe_time+sample[0]).get(0,Vector2i.ZERO)
		_check(after.foe_hp-due.x==before.foe_hp-sample[1],"outgoing beat at "+str(sample[0]))

func _resume(p):
	p.v.start(0,1,157)
	var pilot=preload("res://tests/voyage_pilot.gd").new(0,"","plan")
	for step in 50:
		if p.v.d.stage=="battle":break
		var pick=pilot.pick(p.v.d,p.v.info())
		if not _check(not pick.is_empty() and p.v.act(pick.action,pick.arg),"boarding step "+str(step)):return
	if not _check(p.v.d.stage=="battle","no battle after entry"):return
	p.screen="run"
	p.enter_stage()
	p.t+=1.
	p.act("end")
	var state=p.fight.save_data()
	var raw=Slots.snapshot(p)
	var world=Slots.decode(p,JSON.parse_string(JSON.stringify(raw)))
	if not _check(not world.is_empty() and world.fight is Stage,"slot discarded live fight"):return
	_check(world.fight.s==state and world.fight.view()==p.fight.view(),"slot did not restore settled state")
	_check(p._resume_world(world) and p.board._events.is_empty(),"motion resumed in flight")
	p.t+=1.
	p.act("end")
	_check(not p.board._events.is_empty() and p.fight._contacts.is_empty() and not p.fight._rolling,"missing action after load")

func _run():
	_turn()
	_cards()
	_pierce()
	_double()
	var p=Post.new()
	root.add_child(p)
	p.set_process(false)
	_resume(p)
	p.free()
	print("Contact gauges ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
