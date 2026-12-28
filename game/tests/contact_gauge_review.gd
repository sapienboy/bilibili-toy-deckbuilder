extends "res://tests/order_motion_review.gd"
## Real client input at 1080p. The inherited test supplies only encounter
## and seed. The observer is also compared to an ordinary, unobserved Fight.
const Rules=preload("res://scripts/fight.gd")

func _act(action:String,index:int=-1):
	var plain=Rules.new()
	plain.s=p.fight.save_data()
	var ok=false
	match action:
		"end":ok=plain.end_turn()
		"play":ok=plain.play(index)
	check(ok,"invalid control")
	p.act(action)
	check(plain.s==p.fight.save_data() and plain.view()==p.fight.view(),"observation changed results")
	check(not p.fight._rolling and p.fight._contacts.is_empty(),"action still being observed")
	return p.board._events.back() if p._motion else {}

func _card(n:int):
	var pos=p.fight.s.hand.find("%d_%02d"%[p.crew,n])
	if not check(pos>=0,"missing starter"):return {}
	p.act("hand",pos)
	await frame(p.t+.16)
	return _act("play",pos)

func _life(event:Dictionary,when:float,hp:int,name:String=""):
	await frame(event.time+when,name)
	check(visible("%d / %d"%[hp,p.fight.s.max_hp]),"life at %.3f should be %d"%[when,hp])

func _claw():
	await scene(0,0)
	var e=_act("end")
	check(p.fight.s.hp==59 and p.fight.s.foe_block==7,"claw settlement")
	await _life(e,.03,68)
	check(not visible("盾+7"),"premature shield")
	await _life(e,.254,68,"claw_before")
	check(not visible("钳击 9"),"premature combat log")
	await _life(e,.267,59,"claw_contact")
	check(visible("-9") and visible("盾+7") and visible("钳击 9"),"missed claw or shield")
	var center=p.board._actor_pose.target.body
	for line in p.lines:
		if line[0]=="盾+7":
			var offset=line[1].get_center()-center
			check(offset.length()<96. and offset.y< -50.,"guard left in empty lane or covering face")

func _squad():
	await scene(3,30,0,true)
	for n in [0,2]:
		await _card(n)
		await frame(p.t+1.3)
	var e=_act("end")
	check(p.fight.s.hp==32 and e.voices.size()==3,"squad settlement")
	await _life(e,.03,57)
	await _life(e,.257,57)
	await _life(e,.267,38,"team_1")
	check(visible("-19"),"leader receipt")
	await _life(e,.348,38)
	await _life(e,.356,35,"team_2")
	check(visible("-22"),"guard receipt")
	await _life(e,.438,35)
	await _life(e,.447,32,"team_3")
	check(visible("-25"),"last receipt")

func _part():
	await scene(0,11)
	p.act("aim",2)
	for n in [2,0,0]:
		var before=p.fight.view().targets[2]
		var e=await _card(n)
		var after=p.fight.view().targets[2]
		if before.hp!=after.hp:
			await frame(e.time+e.foe_time-.008)
			check(visible("%d/%d"%[before.hp,before.max_hp]),"premature part loss")
			await frame(e.time+e.foe_time+.008)
			check(visible("已破" if after.hp==0 else "%d/%d"%[after.hp,after.max_hp]),"late part loss")
		await frame(e.time+1.2)
	check(p.fight.view().targets[2].hp==0,"missing part break")
	var e=_act("end")
	await _life(e,.03,68)
	await _life(e,.267,57,"broken_contact")

func _ink():
	await scene(2,3,2)
	# 空梦时刺墨不再直接施墨。先刺墨打5，再用点梦，轮末先结算2墨。
	await _card(0)
	await frame(p.t+1.3)
	await _card(2)
	await frame(p.t+1.3)
	var e=_act("end")
	check(e.ink==2 and e.loss==13,"ink settlement")
	await _life(e,.03,64)
	check(visible("65 / 70"),"early ink")
	check(p.board.figures.active(p.t,true).is_empty(),"ink printed before the tick")
	await _life(e,.079,64)
	check(visible("63 / 70"),"missing ink")
	var ink=p.board.figures.active(p.t,true)
	check(ink.size()==1 and ink[0].loss==2 and ink[0].has("origin"),"missing ink at the struck actor")
	await _life(e,.267,51,"ink_contact")
	await frame(e.time+.39)
	p.act("motion")
	await frame(e.time+.41)
	check(not p._motion and p.board._events.is_empty(),"motion-off did not flush")
	_act("end")
	await frame(p.t+.005)
	check(visible("%d / 64"%p.fight.s.hp) and p.board._events.is_empty(),"motion-off delayed")

func _quiet():
	await scene(0,0)
	p.act("motion")
	await frame(p.t+.2)
	var before=p.fight.s.foe_hp
	await _card(0)
	await frame(p.t+.02,"still_hit")
	var digits=p.board.figures.active(p.t,false)
	check(digits.size()==1 and digits[0].loss==before-p.fight.s.foe_hp and digits[0].has("origin"),"damage missing in reduced motion")
	check(p.board._events.is_empty(),"quiet numbers should not queue motion")
	await frame(p.t+1.)
	check(p.board.figures.marks.is_empty(),"quiet numbers did not fade out")

func run():
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var args=OS.get_cmdline_user_args()
	if args:
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.size=Vector2i(1920,1080)
	root.add_child(vp)
	p=Post.new()
	vp.add_child(p)
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.size=vp.size
	p.t=2.
	await _claw()
	await _squad()
	await _part()
	await _ink()
	await _quiet()
	print("Contact gauges ",checks," checks, ",failures," failures")
	await finish_review()
