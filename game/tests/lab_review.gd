extends SceneTree
const PanelDesk=preload("res://lab/editor.gd")
var app
var out=""
var vp
var failures=0
var checks=0

func _initialize():call_deferred("review")

func check(ok:bool,why:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",why)

func shot(label:String=""):
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	if label!="":
		var im=vp.get_texture().get_image()
		check(im.save_png(out+"/"+label+".png")==OK,label)

func click(action:String,index:int=-999):
	var buttons=app.hits.filter(func(b):return b[1]==action and (index==-999 or b[2]==index))
	check(buttons.size()==1,"button "+str([action,index,buttons.size()]))
	if buttons.is_empty():return
	var pos=app.offset+buttons[0][0].get_center()*app.zoom
	push_mouse(pos)
	await shot()

func push_mouse(pos:Vector2):
	var hover=InputEventMouseMotion.new()
	hover.position=pos
	vp.push_input(hover,true)
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=pos
		e.pressed=down
		e.button_index=MOUSE_BUTTON_LEFT
		vp.push_input(e,true)

func press(code:int,ctrl=false):
	for down in [true,false]:
		var key=InputEventKey.new()
		key.keycode=code
		key.ctrl_pressed=ctrl
		key.pressed=down
		vp.push_input(key,true)
	await shot()

func change(index:int,n:int):
	await click("number",index)
	check(app.number.visible and app.editing!="" and app.number.has_focus(),"numeric field not active")
	app.number.text=str(n)
	await press(KEY_ENTER)

func flow():
	await change(1,19)
	check(app.model.book.card("0_00").fx[0][1]==19,"first card value refused")
	await click("inc",0)
	check(app.model.book.card("0_00").cost==2,"fee not applied")
	await click("level",1)
	await click("dec",0)
	check(app.model.book.card("0_00+").cost==0 and app.model.book.card("0_00").cost==2,"linked upgrades")
	await press(KEY_Z,true)
	check(app.model.book.card("0_00+").cost==1,"undo")
	await press(KEY_Y,true)
	await click("tab",1)
	await click("item",2)
	await change(0,11)
	await click("pin")
	await click("tab",2)
	await change(0,99)
	await change(1,5)
	await change(2,7)
	await click("tab",3)
	await change(0,150)
	await change(1,18)
	check(app.model.changes.size()==9 and app.model.game.relic==2,"did not prepare test")
	await shot("ready")
	await click("history")
	check(app.dialog=="history","missing diff")
	await shot("changes")
	await click("log",1)
	await click("wipe")
	await click("confirm")
	check(app.model.changes.is_empty(),"clear")
	await press(KEY_Z,true)
	check(app.model.changes.size()==9,"undo all")
	await press(KEY_F,true)
	app.reading.text="燕尾"
	app.reading.text_changed.emit("燕尾")
	await shot()
	check(app.found.is_empty(),"crossed shelf")
	await press(KEY_ESCAPE)
	await click("tab",0)
	await click("level",0)
	var copy=app.model.document()
	await shot("card")
	var shared=out+"/friend.json"
	app._export(shared)
	check(FileAccess.file_exists(shared),"export")
	await click("dec",1)
	check(app.model.book.card("0_00").fx[0][1]==18,"pre-import")
	app.files(PackedStringArray([shared]))
	await shot("import")
	check(app.dialog=="load" and app.model.book.card("0_00").fx[0][1]==18,"changed before accepting file")
	await click("confirm")
	check(app.model.document()==copy,"drop and apply")
	await click("number",0)
	app.number.text="7.5"
	await press(KEY_ENTER)
	check(app.editing!="" and app.model.document()==copy,"invalid fraction accepted")
	await press(KEY_ESCAPE)
	check(app.editing=="","invalid amount trapped input")
	await click("play")
	if not app._in_scene():
		check(false,"no trial")
		return
	var game=app.scene
	var f=game.fight
	check(f.s.hand[0]=="0_00" and f.s.energy==5 and f.s.hp==99 and f.s.foe_hp==150,"live fight failed")
	var before=f.save_data()
	game._motion=false
	game.board.skip_intro(game.t)
	game._until=0.
	await shot("fight")
	var button=game.hits.filter(func(b):return b[1]=="hand" and b[2]==0)
	check(button.size()==1,"no first hand button")
	if not button.is_empty():
		push_mouse(game.position+game.offset+button[0][0].get_center()*game.zoom)
		await shot()
		check(game.selected==0,"child control uses wrong offset")
		await press(KEY_ENTER)
	check(f.s.foe_hp==131 and f.s.energy==3,"首张刃牌不触发朱砂印")
	await shot("first")
	await press(KEY_F7)
	check(game.fight.s==before,"trial rerolled")
	var retry=game.fight
	game._motion=false
	game.board.skip_intro(game.t)
	game._until=0.
	var guard=retry.s.hand.find("0_01")
	check(guard>=0 and retry.play(guard) and retry.play(0),"试战先潮后刃")
	check(retry.s.foe_hp==120 and retry.s.energy==2,"朱砂印只追加一次")
	await click("desk")
	check(not app._in_scene() and app.model.document()==copy,"roundtrip values")
	await click("sail")
	check(app._in_scene() and not app.scene.solo and app.scene.screen=="home","no normal launch")
	if app._in_scene():
		var file=app.scene._profile_path("user://voyage.json")
		check(file.begins_with(app.profiles) and file!=app.scene.SLOT,"profile leaked")
		await shot("sail")
		app.scene.difficulty=1
		app.scene.start_run()
		app.scene._motion=false
		for i in 2:
			app.scene._until=0.
			app.scene.act("choose",0)
			await shot()
		var start=app.scene.v.save_data()
		check(start.stage=="map" and start.hp==99 and start.seed_value==6193,"test voyage start "+start.stage)
		await press(KEY_F8)
		check(FileAccess.file_exists(file),"missing game file")
		await click("sail")
		var prior=app.scene
		check(prior._can_continue,"profile wasn't read")
		prior.restore()
		await shot("voyage")
		check(prior.v.d==start,"reloaded a different day")
		await press(KEY_F8)
		await click("dec",1)
		await click("sail")
		check(app.scene._profile_path(app.scene.SLOT)!=file and not app.scene._can_continue,"different tuning shares save")
		await press(KEY_F8)
		await click("undo")
		await click("sail")
		check(app.scene._can_continue,"returning to previous profile")
		await press(KEY_F8)
	check(not app._in_scene(),"F8")
	await click("only")
	check(app.found==["card/0_00"],"modified selection")
	await click("only")
	await click("tab",3)
	await click("filter",3)
	check(app.found.size()==18,"keeper filter")
	await click("field",1)
	check(app.field_start==6,"second enemy panel")
	await shot("moves")
	await click("tab",2)
	await click("field",1)
	check(app.field_start==6,"hero skill panel")
	await shot("abilities")

func review():
	out=OS.get_cmdline_user_args()[0]
	vp=SubViewport.new()
	vp.size=Vector2i(1600,900)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	app=PanelDesk.new()
	app.remember_draft=false
	app.profiles=out+"/profiles-"+str(OS.get_process_id())+"/"
	app.size=vp.size
	vp.add_child(app)
	await shot("start")
	await flow()
	app._select_section(1,"relic/81")
	await shot("relic")
	vp.size=Vector2i(1920,1080)
	app.size=vp.size
	app._select_section(2,"hero/1")
	await shot("hero")
	vp.size=Vector2i(2560,1440)
	app.size=vp.size
	app._select_section(3,"enemy/16")
	await shot("boss")
	print("Workshop ",checks," checks, ",failures," errors")
	vp.queue_free()
	await process_frame
	quit(1 if failures else 0)
