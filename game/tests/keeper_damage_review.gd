extends "res://tests/keeper_review.gd"
## Presentation fixtures only. Compare an intact body with each permanent
## break at rest, on stage and in the reveal. Real turns are verified by
## dragon_break_review; this test does not write to a profile or to the art.
## godot --path game --audio-driver Dummy --script res://tests/keeper_damage_review.gd -- D:/proof [13]
const Damage=preload("res://scripts/keeper_damage.gd")
const Props=preload("res://scripts/living_props.gd")
# Sample the missing material itself, away from the metal studs used by
# targeting. A lost mask can expose cloth, while a lost hammer exposes air.
const PIECES={
	11:[[Vector2i(91,233),Vector2i(135,252)],[Vector2i(19,169),Vector2i(99,223)]],
	12:[[Vector2i(225,83),Vector2i(47,132)],[Vector2i(226,88),Vector2i(71,112)]],
	13:[[Vector2i(74,201),Vector2i(181,205)],[Vector2i(37,201),Vector2i(181,201)]],
	14:[[Vector2i(38,193),Vector2i(161,44)],[Vector2i(39,234),Vector2i(191,78)]],
	15:[[Vector2i(44,164),Vector2i(102,215)],[Vector2i(147,145),Vector2i(109,174)]]
}

func _changed(a:Image,b:Image,pos:Vector2i)->float:
	var amount=0.
	for x in range(-3,4):
		for y in range(-3,4):
			var p=Vector2i(DETAIL_BOX.position)+pos+Vector2i(x,y)
			var diff=a.get_pixelv(p)-b.get_pixelv(p)
			amount+=maxf(absf(diff.r),maxf(absf(diff.g),absf(diff.b)))
	return amount/49.

class Outlines extends "res://scripts/targeting.gd":
	var focused=[]
	var sparks=[]
	func _part_focus(p,node:Dictionary,master:Rect2,ink:Color,strength:float,hero:int):
		focused.append(node.i)
		super._part_focus(p,node,master,ink,strength,hero)
	func _spark(p,at:Vector2,d:float,c:Color,k:float):
		sparks.append(at)
		super._spark(p,at,d,c,k)

class Reflections extends RefCounted:
	var spots=[]
	var lines=0
	func _glow(_p,at:Vector2,_r:float,_col:Color,_k:float):spots.append(at)
	func dot(at:Vector2,_r:float,_col:Color):spots.append(at)
	func line(_at:Vector2,_end:Vector2,_col:Color,_w:float):lines+=1

func _check_pose(id:int,phase:int,bits:int):
	var rig=app.board._actor_pose.target
	var first=int(not bits&1)
	var second=int(not bits&2)
	var trace=Reflections.new()
	Props.front(trace,trace,rig,id,phase)
	var expected={11:first+second+int(phase>1),12:first,13:first+second,14:second,15:4*first}
	expect(trace.spots.size()==expected[id],"wrong number of lit fittings "+str(trace.spots.size()))
	if id==14 and phase==1:expect(trace.lines==6*second,"glowing clock hands")
	if id==12:expect(trace.lines==first,"wind streak on missing sail")
	var marks=Plates.marks(id,phase)
	var a=Vector2(37,190) if marks.is_empty() else marks[0]
	var b=Vector2(153,71) if marks.is_empty() else marks[2]
	a=rig.root*Rig.mark(rig.box,a)
	b=rig.root*Rig.mark(rig.box,b)
	var expected_a=a
	var expected_b=b
	match id:
		11:
			if not second:expected_a=b if first else rig.body
			if not first:expected_b=a if second else rig.body
		12,15:
			if not first:expected_b=a
		13,14:
			if not first:expected_a=b if second else rig.body
			if not second:expected_b=a if first else rig.body
	for kind in ["claw","bell","wind","dial","swallow"]:
		for beat in 3:
			var fallback=expected_b if beat==1 or (beat==0 and kind!="claw") else expected_a
			expect(Rig.socket(rig,kind,beat).distance_to(fallback)<.02,"detached attack "+kind+" "+str(beat))
	_check_focus()

func _check_focus():
	var aim=app.board._aim
	for i in [1,2]:
		var slot=aim.slots[i]
		var enabled=slot.live and i in [aim.focus,aim.locked]
		var center=slot.rect.get_center() if slot.has("face") else slot.aim
		expect(aim.focused.count(i)==int(enabled),"stale or missing part focus")
		expect(aim.sparks.count(center)==int(enabled),"stale or missing anchor light")
		if not slot.live:expect(aim.selected_strength(i)==0.,"invisible selection")

func _states(id:int):
	var sheet=Image.create(DETAIL_SIZE*4,DETAIL_SIZE*2,false,Image.FORMAT_RGBA8)
	app.survey=id
	app._motion=false
	for phase in [1,2]:
		tracking="drawing %d phase %d"%[id,phase]
		app.survey_phase=phase
		var images=[]
		for lost in 4:
			var image=await _picture(3-lost)
			sheet.blit_rect(image,Rect2i(0,0,DETAIL_SIZE,DETAIL_SIZE),Vector2i(lost,phase-1)*DETAIL_SIZE)
			for prior in images:expect(prior.get_data()!=image.get_data(),"missing visual state")
			images.append(image)
		for i in 2:
			var at=PIECES[id][phase-1][i]
			var own=1<<i
			var other=3-own
			expect(_changed(images[0],images[own],at)>.08,"intact after break")
			expect(_changed(images[0],images[other],at)<.02,"other part lost too early")
			expect(_changed(images[own],images[3],at)<.02,"other break restored a missing part")
		var complete=await _picture(PORTRAIT)
		expect(complete.get_data()==images[0].get_data(),"state leaked to listening room")
		if phase==1:
			var book_art=await _picture(CATALOGUE)
			expect(book_art.get_data()==images[0].get_data(),"state leaked to catalogue")
	_save(sheet,str(id)+"_parts")
	app.proof_mode=-4
	app.survey=-1
	app._motion=true

func _field(id:int,bits:int):
	var name=tag+"_"+str(id)+"_"+str(bits)
	tracking=name
	var sea=Plates.sea(id)
	app.crew=1
	app.screen="run"
	app.modal=""
	app.selected=-1
	app.v.start(app.crew,1,8277)
	app.v.d.chapter=1+floori(sea*.5)
	app.v._depart(sea)
	app.v._battle(id,false)
	app.enter_stage()
	app.board._aim=Outlines.new()
	app._transition=0.
	var f=app.fight
	for i in 2:
		if bits&(1<<i):
			f.s.sides[i].hp=0
			f.s.sides[i].block=0
	f._previews.clear()
	await _frame()
	app.board.skip_intro(app.t+.1)
	app.t+=2.4
	await _frame()
	await _frame()
	for phase in [1,2]:
		if phase==2:
			f.s.phase=2
			f.s.foe_hp=floori(f.s.foe_max*.4)
			f.s.plan=f.Foes.sequence(f.s,2,1)
			f._previews.clear()
			app.board._curtain.phase(f.view(),app.t)
			app.t+=Curtain.DELAY+.54
			var cross=await _frame(true)
			expect(app.board._curtain.active(app.t),"reveal skipped")
			if bits:expect(Damage._last_key==id*100+20+bits,"reveal used wrong break")
			_save(cross,name+"_change")
			app.board.skip_intro(app.t)
			app.t+=1.41
			await _frame()
			await _frame()
		var checkpoint=f.save_data().duplicate(true)
		app.board._aim.focused.clear()
		app.board._aim.sparks.clear()
		var posed=await _frame(true)
		_save(posed,name+"_stage"+str(phase))
		_actual_sheet(id,phase)
		expect(Damage.mask(f.view())==bits,"wrong break bits")
		expect(app.board._actor_pose.target.broken==bits,"lost damage during pose")
		_check_pose(id,phase,bits)
		for i in [1,2]:
			var target=app.board._aim.slots[i]
			var result=app.at(target.aim*app.zoom+app.offset)
			var picked=result and result[1]=="aim" and result[2]==i
			expect(bool(picked)==(not bool(bits&(1<<(i-1)))),"stale part hit")
			# Keep the mouse and dragged cursor over the same physical part, even
			# when a native focus notification clears the drag between frames.
			app.mouse=target.plate.get_center()
			app.aim_hover=app._aim_at(app.mouse*app.zoom+app.offset)
			expect((app.aim_hover==i)==target.live,"nameplate hit after damage")
			app.board._aim.focused.clear()
			app.board._aim.sparks.clear()
			await _frame()
			expect((app.board._aim.focus==i)==target.live,"incorrect part selected")
			_check_focus()
		app.aim_hover=-1
		app.mouse=Vector2(-50,-50)
		expect(checkpoint==f.save_data(),"drawing modified fight")

func _start():
	var args=OS.get_cmdline_user_args()
	for id in Damage.SUBJECTS:
		if args.size()<2 or str(id) in args[1].split(","):selected.append(id)
	if selected.is_empty() or args.is_empty() or DisplayServer.get_name()=="headless":
		printerr("Choose a render directory after -- and an optional keeper ID.")
		quit(2)
		return
	folder=args[0]
	DirAccess.make_dir_recursive_absolute(folder)
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	vp.size=Vector2i(1600,900)
	root.add_child(vp)
	app=Booth.new()
	vp.add_child(app)
	app.size=vp.size
	app.t=12.
	app.set_process(false)
	app.set_process_input(false)
	for id in selected:await _states(id)
	for format_name in ["wide","phone"]:
		tag=format_name
		vp.size=Vector2i(844,390) if tag=="phone" else Vector2i(1600,900)
		app.size=vp.size
		app._touch_mode=tag=="phone"
		for id in selected:
			for bits in 4:await _field(id,bits)
	expect(captures==25*selected.size(),"incomplete visual matrix")
	print("Damage review: %d checks, %d frames, %d pictures, %d failures."%[checks,frames,captures,failures])
	vp.queue_free()
	await process_frame
	quit(int(failures>0))
