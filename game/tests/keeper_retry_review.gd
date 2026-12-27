extends "res://tests/tide_reel.gd"
## --path game --script res://tests/keeper_retry_review.gd -- <absolute output directory>
## The first nine berths use the reel's public moves. From the challenge on,
## every choice goes through the drawn controls. Only the profile root and
## off-screen mouse position are redirected. The desktop file I/O is real.
const Slots=preload("res://scripts/save_slots.gd")
class Desk extends "res://scripts/main.gd":
	var directory:String
	var cursor=Vector2(-999,-999)
	func _profile_path(file:String)->String:return directory.path_join(file.get_file())
	func begin_canvas():
		super.begin_canvas()
		mouse=cursor

var viewport:SubViewport
var folder:String
var directory:String
var checks=0
var moves:String
var opening:Dictionary
var voyage:Dictionary
var card_pick=-1
var gift=-1
var battle=[]

func check(ok:bool,why:String)->bool:
	checks+=1
	expect(ok,why)
	return ok

func frame(dt:float=.44,shot:String=""):
	app._process(dt)
	app.queue_redraw()
	await RenderingServer.frame_post_draw
	ticks+=1
	if not shot.is_empty():
		check(viewport.get_texture().get_image().save_png(folder.path_join(shot+".png"))==OK,"could not save "+shot)

func boot():
	if is_instance_valid(app):app.free()
	app=Desk.new()
	app.directory=directory
	viewport.add_child(app)
	app.size=viewport.size
	app.set_process(false)
	app.set_process_input(false)
	await frame()

func raw(index:int)->String:
	return FileAccess.get_file_as_string(app._profile_path(Slots.FILES[index]))

func button(where:Vector2):
	app.cursor=where
	var event=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=screen_pos(where)
	for down in [true,false]:
		event.pressed=down
		app._input(event)
	app.cursor=Vector2(-999,-999)

func tap(action:String,index:int=-2):
	if invalid:return
	var center=pos(action,index)
	var active=app.at(screen_pos(center))
	if not check(not active.is_empty() and active[1]==action and (index==-2 or active[2]==index),
		"blocked "+action+" "+str(index)+" on "+app.screen+" / "+app.modal+" by "+str(active)):return
	button(center)
	await frame(1.6 if action in ["play","art","end","confirm_mail"] else .44)
	check(app.pointer_id==-2 and not app._progress_error,"pointer or file error "+action)

func choose(action:String,arg:int):
	var opts=app.v.info().options
	for i in opts.size():
		if opts[i].action=="voy_"+action and opts[i].arg==arg:
			if action=="relic":
				var before=app.v.save_data()
				await tap("inspect",i)
				await tap("relic_detail",arg)
				check(app.modal=="relic_detail" and app.hits.all(func(h):return h[1]!="choose"),"gift detail leaks confirmation")
				await frame(.3,"gift")
				await tap("back")
				check(app.modal=="" and app.overlay_index==i and app.v.save_data()==before,"detail claimed or lost the selection")
			await tap("choose",i)
			return
	check(false,"missing choice "+action+" "+str(arg))

func gate()->bool:
	# The first campaign courier leaves with an empty collection, exactly
	# like this fresh profile. Later couriers inherit first-clear unlocks.
	var pack=JSON.parse_string(FileAccess.get_file_as_string("res://tests/trial_charts.json"))
	if not check(pack is Dictionary and pack.get("campaign",[]).size()==20,"current campaign missing"):return false
	var first=pack.campaign[0]
	var route=app.make_voyage()
	route.start(int(first.hero),int(first.rank),int(first.seed))
	var itinerary=first.chart[0].replace("/"," ").split(" ",false)
	for entry in first.encounters:
		if entry[0]==1 and entry[1]==10:battle=entry
	if not check(battle.size()==7 and app.book.is_boss(int(battle[2])),"recorded keeper missing"):return false
	for i in itinerary.size():
		var row=itinerary[i]
		if row.begins_with("h"):
			if not check(i+3<itinerary.size() and itinerary[i+1].begins_with("!") and itinerary[i+2].begins_with("c") and itinerary[i+3].begins_with("l"),"card and gift route"):return false
			moves=itinerary[i+1].trim_prefix("!")
			card_pick=int(itinerary[i+2].substr(1))
			gift=int(itinerary[i+3].substr(1))
			app.v=route
			app.crew=route.d.hero
			app.difficulty=route.d.difficulty
			app.screen="run"
			app.enter_stage()
			await frame()
			await choose("challenge",int(row.substr(1)))
			if not check(app.v.d.stage=="battle" and app.v.d.page.enemy==battle[2] and app.fight.s.hp==battle[3],"boss gate"):return false
			await frame(5.,"opening")
			voyage=app.v.save_data()
			opening=app.fight.save_data()
			return check(opening.rules==7 and voyage.stations==10 and voyage.floor==9 and opening.total_played==0,"current chart")
		if row.begins_with("!"):
			var f=encounter(route)
			for key in row.substr(1):
				if not check(move_card(f,key),"route action "+key):return false
			if not check(f.s.outcome=="win" and route.finish_battle(f.view()),"route settlement"):return false
		else:
			var action=Mark.Review.COMMANDS.get(row[0],"")
			var arg=int(row.substr(1)) if row.length()>1 else -1
			if not check(action!="" and route.act("voy_"+action,arg),"route "+row):return false
	return check(false,"challenge absent")

func same(f:Dictionary):
	check(app.screen=="run" and app.modal=="" and app.v.save_data()==voyage,"voyage, entry hp, cargo or RNG changed")
	check(app.fight.save_data()==f,"hand, target, deal, seed, or boss state changed")
	check(app.selected==-1 and app.intel.pinned=="" and not app.lifting,"stale selection")

func home(save:bool=false):
	await tap("pause")
	if save:
		await tap("save")
		await tap("slot_pick",2)
		await tap("back")
	await tap("home")
	check(app.screen=="home" and app._can_continue,"return to post office")

func restart(cancel:bool=false):
	var original=raw(0)
	await tap("retry_battle")
	if not check(app.modal=="retry","missing retry prompt"):return
	check(app.hits.all(func(h):return h[1] not in ["resume","retry_battle","load"]),"background action in retry prompt")
	if cancel:
		await frame(.3,"confirm")
		await tap("back")
		check(app.screen=="home" and app.modal=="" and raw(0)==original,"cancel touched autosave")
	else:
		await tap("confirm_retry")
		await frame(5.)
		same(opening)
		check(app.slots.read(app,0).world.fight.save_data()==opening,"retry did not replace autosave")

func play_segment(sequence:String):
	for key in sequence:
		if invalid:return
		var before=app.fight.s.total_played
		if key in "0<>":await tap("aim","0<>".find(key))
		elif key in "123":
			await tap("ability")
			await tap("art",int(key)-1)
		elif key==".":await tap("end")
		else:
			await tap("hand",HAND.find(key.to_lower()))
			if key in HAND:
				await tap("play")
				check(app.fight.s.total_played==before+1,"card did not resolve "+key)
			else:
				await tap("mail")
				await tap("confirm_mail")

func trial():
	# A different courier's 0.6 chart occupies manual slot three. It must
	# survive the entire current voyage and still decode after a cold boot.
	var old=Mark.open("C1.2")
	if not check(app.v.load_data(old.voyage.save_data()),"older chart"):return
	app.screen="run"
	app.crew=app.v.d.hero
	app.fight=encounter(app.v)
	var old_hand=app.fight.save_data()
	if not check(app.slots.store(app,4),"old manual slot"):return
	var previous=raw(4)
	if not await gate():return
	print("Gate ",voyage.seed_value," · ",voyage.page.title," · ",voyage.page.battle_seed," · ",opening.hand)
	await tap("intent",0)
	check(app.intel.pinned=="intent","intent not pinned")
	await home()
	await boot()
	await restart()
	if invalid:return
	var split=moves.find(".",moves.find(".")+1)+1
	await play_segment(moves.left(split))
	if invalid:return
	var halfway=app.fight.save_data()
	if not check(halfway.turn==3 and halfway.total_played>0 and halfway.outcome=="","mid-battle checkpoint"):return
	await frame(.4,"halfway")
	var key=InputEventKey.new()
	key.keycode=KEY_F5
	key.pressed=true
	app._input(key)
	await frame()
	await home(true)
	if invalid:return
	var other=[raw(1),raw(2),previous]
	await boot()
	await restart(true)
	await tap("resume")
	same(halfway)
	await home()
	await restart()
	if invalid:return
	check([raw(1),raw(2),raw(4)]==other,"retry wrote through to another slot")
	check(not app._record.has("last_receipt"),"unearned unlock")
	await play_segment(moves.left(split))
	same(halfway)
	await play_segment(moves.substr(split))
	if invalid:return
	await frame()
	if not check(app.modal=="receipt" and app._record.bosses==[opening.enemy],"first-clear receipt"):return
	check(app.fight.s.hp==battle[4] and app.fight.s.turn==battle[5] and app.fight.s.total_played==battle[6],"recorded keeper result")
	var ledger=app._read(app.SETTINGS)
	var reward=app.v.save_data()
	await tap("back")
	await frame(.2,"reward")
	await home()
	await boot()
	check(app.hits.all(func(h):return h[1]!="retry_battle"),"retry still offered after victory")
	await tap("resume")
	check(app.v.save_data()==reward and app.modal=="","reloaded reward changed or paid twice")
	await tap("pause")
	await tap("load")
	await tap("slot_pick",2)
	await tap("slot_confirm")
	same(halfway)
	if invalid:return
	await play_segment(moves.substr(split))
	await frame()
	if not check(app.modal=="" and app.v.save_data()==reward and app._read(app.SETTINGS)==ledger,"duplicate receipt or reward roll"):return
	await choose("card",card_pick)
	await choose("relic",gift)
	if invalid:return
	check(app.v.d.relics.count(gift)==1 and app.v.d.deck.size()==voyage.deck.size()+1,"wrong number of rewards")
	var settled=app.v.save_data()
	await home()
	await boot()
	await tap("resume")
	check(app.v.save_data()==settled and [raw(1),raw(2),raw(4)]==other,"lost rewards or old slots")
	for slot in [1,2,4]:
		var world=app.slots.read(app,slot).world
		check(not world.is_empty() and (world.voyage.d.rules==6 if slot==4 else world.fight.save_data()==halfway),"cannot restore slot "+str(slot))
	await tap("pause")
	await tap("load")
	await tap("slot_pick",4)
	await tap("slot_confirm")
	check(app.v.d.rules==6 and app.fight.save_data()==old_hand and raw(4)==previous,"old manual save changed on load")

func run():
	var args=OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path() or DisplayServer.get_name()=="headless":
		printerr("A graphics device and an absolute output directory are required.")
		quit(2)
		return
	folder=args[0].simplify_path()
	directory=folder.path_join("profile-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_recursive_absolute(directory)!=OK:
		quit(2)
		return
	viewport=SubViewport.new()
	viewport.size=Vector2i(1920,1080)
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	await boot()
	await trial()
	viewport.free()
	await create_timer(.20,true,false,true).timeout
	print("Keeper restart · ",checks," checks, ",ticks," frames, ",invalid," failures")
	quit(int(invalid>0))
