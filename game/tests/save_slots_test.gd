extends SceneTree
## Exercise Main's real JSON, rename, recovery and quit code. A second Godot
## process writes the first set of saves and shuts down through Main._quit_game.
## Both processes redirect every profile path to one new, empty .work directory.
const Bookmark=preload("res://tests/route_bookmark.gd")
const Slots=preload("res://scripts/save_slots.gd")
const SCRIPT="res://tests/save_slots_test.gd"
const HAND=["3_02","3_49","3_70+","3_50+","3_71"]
const SAVED_MOVES=[8,5,5,3,8]

class Post extends "res://scripts/main.gd":
	var folder:String
	func _profile_path(path:String)->String:
		return folder.path_join(path.get_file())

var app
var folder:String
var keys:String
var expected={}
var checks=0
var faults=0

func _initialize():
	call_deferred("_run")

func check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		faults+=1
		if faults<18:printerr("FAIL ",why)
	return ok

func _path(index:int,suffix:String="")->String:
	return folder.path_join(Slots.FILES[index].get_file()+suffix)

func _bytes(index:int,suffix:String="")->PackedByteArray:
	return FileAccess.get_file_as_bytes(_path(index,suffix))

func _alter(index:int,text:String,suffix:String=""):
	# Corrupt an existing generation. Never manufacture a backup for a test.
	var path=_path(index,suffix)
	if not check(FileAccess.file_exists(path),"no original to alter: "+path):return
	var file=FileAccess.open(path,FileAccess.WRITE)
	if not check(file!=null,"cannot alter "+path):return
	file.store_string(text)
	file.close()

func _restart():
	if is_instance_valid(app):app.free()
	app=Post.new()
	app.folder=folder
	root.add_child(app)
	app.set_process(false)
	app._motion=false
	app.muted=true

func _go(action:String,arg:int=-1):
	app.t+=1.0
	app.act(action,arg)
	if not app._battle_result.is_empty():
		app.t+=2.0
		app._process(0.)

func _key(code:int):
	app.t+=1.0
	var event=InputEventKey.new()
	event.keycode=code
	for down in [true,false]:
		event.pressed=down
		root.push_input(event,true)

func _seconds(n:int)->float:
	# Advancing a deterministic clock keeps fractional seconds observable.
	return 1234.125+n*.5

func _reference()->bool:
	var scene=Bookmark.open("K3.8")
	if not check(not scene.is_empty(),"missing K3.8 itinerary"):return false
	keys=scene.keys
	for n in 19:
		if n>0 and not check(Bookmark.move(scene.fight,keys[n-1]),"reference move "+str(n)):return false
		expected[n]={"voyage":scene.voyage.save_data(),"fight":scene.fight.save_data(),"seconds":_seconds(n)}
	check(expected[0].fight.hand==HAND and expected[0].fight.hp==63 and expected[0].fight.foe_hp==372,"K3.8 opening")
	check(expected[1].fight.target==2 and expected[5].fight.energy==5 and expected[5].fight.energy_capacity==7,"target and energy peak")
	check(expected[3].fight.energy==3 and expected[3].fight.energy_capacity==4,"legacy opening bonus")
	check(expected[17].fight.energy==0 and expected[18].fight.energy==3,"end and start of turn")
	return faults==0

func _same(world:Dictionary,n:int,label:String):
	if not check(not world.is_empty(),label+" undecodable"):return
	var state=expected[n]
	var s=world.fight.s
	check(s.hand==state.fight.hand,label+" hand order")
	check(s.energy==state.fight.energy and s.energy_capacity==state.fight.energy_capacity,label+" energy and peak")
	check(s.target==state.fight.target and s.sides==state.fight.sides,label+" aim and parts")
	check(world.fight.save_data()==state.fight,label+" battle")
	check(world.voyage.save_data()==state.voyage,label+" voyage")
	check(world.seconds==state.seconds,label+" elapsed time")

func _live(n:int,label:String):
	if not check(app.screen=="run" and app.v.d.get("stage")=="battle",label+" not in battle"):return
	check(app.crew==3 and app.difficulty==4,label+" crew or difficulty")
	_same({"voyage":app.v,"fight":app.fight,"seconds":app.sailing_seconds},n,label)

func _slot(index:int,n:int,backup:bool=false):
	var saved=app.slots.read(app,index)
	var e=saved.entry
	var label="slot %d at move %d"%[index,n]
	if not check(not e.empty and not e.broken and e.previous==backup,label+" source"):return
	check(e.hero==3 and e.chapter==3 and e.station==8 and e.seed==157 and e.title=="天海龙",label+" identity")
	check(e.hp==expected[n].fight.hp and e.turn==expected[n].fight.turn,label+" preview")
	_same(saved.world,n,label)

func _move(n:int):
	var code=keys[n-1]
	app.sailing_seconds=_seconds(n)
	if code in "0<>":_go("aim","0<>".find(code))
	elif code==".":
		_go("end")
	elif code in "123":
		_go("ability")
		_go("art",int(code)-1)
	else:
		var reply=code in Bookmark.Review.REPLY
		var index=(Bookmark.Review.REPLY if reply else Bookmark.Review.HAND).find(code)
		_go("hand",index)
		_go("reply" if reply else "play",index)
	if n<=18:_live(n,"move "+str(n))

func _store(index:int,replace:bool=false):
	_go("save")
	_go("slot_pick",index)
	if replace:
		check(app.modal=="overwrite" and app.slots.chosen==index,"overwrite confirmation "+str(index))
		_go("slot_confirm")
	check(app.modal=="save" and not app._progress_error,"store "+str(index))
	_go("back")

func _load(index:int,n:int):
	_go("load")
	_go("slot_pick",index)
	if not check(app.modal=="restore_slot" and app.slots.chosen==index,"select slot "+str(index)):return
	_go("slot_confirm")
	check(app.modal=="" and app._modal_stack.is_empty() and app.selected==-1,"clean modal stack")
	_live(n,"loaded "+str(index))

func _writer():
	_restart()
	check(not app._can_continue,"clean start")
	app._record.rank_clears={"3":3} # A fourth-rank profile for the K archive.
	app.save_settings()
	var scene=Bookmark.open("K3.8")
	app.screen="run"
	app.v=scene.voyage
	app.fight=scene.fight
	app.crew=app.v.d.hero
	app.difficulty=app.v.d.difficulty
	app.sailing_seconds=_seconds(0)
	app.save_run()
	_live(0,"opening")
	_store(2)
	var first=_bytes(2)
	check(not FileAccess.file_exists(_path(2,".bak")),"first write has no backup")
	_key(KEY_F5)
	for n in range(1,9):
		_move(n)
		match n:
			1:_key(KEY_F5)
			3:_store(3)
			4:_store(4)
			5:
				_go("save")
				_go("slot_pick",2)
				check(app.modal=="overwrite","request overwrite")
				_key(KEY_ESCAPE)
				check(app.modal=="save" and _bytes(2)==first,"cancel preserved first generation")
				_go("slot_pick",2)
				_key(KEY_ENTER)
				_go("back")
				check(_bytes(2,".bak")==first,"backup came from actual manual save")
				_key(KEY_F5)
			8:_store(4,true)
	for i in 5:_slot(i,SAVED_MOVES[i])
	# The latest fractional time reaches disk only through the native quit path.
	app.sailing_seconds+=.25
	if faults:
		quit(1)
		return
	print("Writer passed ",checks," checks")
	# A failed native close can intentionally keep the game open. Bound the
	# child process so a regression reports failure instead of hanging a build.
	create_timer(8.).timeout.connect(func():
		printerr("FAIL native quit did not finish")
		quit(1))
	app._quit_game()

func _restart_checks():
	_restart()
	check(app._can_continue and app._record.get("muted",false),"cold start with settings")
	expected[8].seconds+=.25
	_go("resume")
	_live(8,"native quit and cold start")
	expected[8].seconds-=.25
	for i in range(1,5):_slot(i,SAVED_MOVES[i])
	_load(4,8)
	var auto=_bytes(0)
	_key(KEY_F9)
	check(app.modal=="restore_slot" and app.slots.chosen==1,"F9 confirmation")
	_key(KEY_ESCAPE)
	check(app.modal=="" and _bytes(0)==auto,"cancel F9 left automatic save intact")
	_live(8,"F9 cancelled")
	_key(KEY_F9)
	_key(KEY_ENTER)
	_live(5,"confirmed F9")
	_slot(0,5)
	_load(2,5)
	_load(3,3)

func _legacy_and_damage():
	check(not FileAccess.file_exists(_path(3,".bak")),"single-generation slot expected")
	var old=app._read(Slots.FILES[3])
	old.erase("created")
	old.fight.erase("energy_capacity")
	var legacy=JSON.stringify(old).replace("信物","遗物")
	check("遗物" in legacy,"migration fixture includes old wording")
	_alter(3,legacy)
	_slot(3,3)
	check(app.slots.read(app,3).entry.stamp=="先前存档","missing date")
	_load(3,3)
	_alter(3,"{")
	_go("load")
	check(app.slots.entries[3].broken and app.slots.entries[3].empty,"corrupt sole generation")
	_go("slot_pick",3)
	check(app.modal=="load","cannot load sole broken file")
	_go("back")
	_live(3,"single-generation failure")

	var backup=_bytes(2,".bak")
	_alter(2,"{")
	_slot(2,0,true)
	_load(2,0)
	_move(1)
	_store(2,true)
	check(_bytes(2,".bak")==backup,"malformed JSON contaminated good backup")
	_slot(2,1)

	backup=_bytes(4,".bak")
	var invalid=app._read(Slots.FILES[4])
	var bad_aim=invalid.duplicate(true)
	bad_aim.fight.target=99
	_alter(4,JSON.stringify(bad_aim))
	_slot(4,4,true)
	invalid.voyage.gold=-1
	_alter(4,JSON.stringify(invalid))
	_slot(4,4,true)
	_load(4,4)
	_move(5)
	_store(4,true)
	check(_bytes(4,".bak")==backup,"invalid world contaminated good backup")
	_slot(4,5)

	# Damage both existing files after selection and before confirmation.
	var auto=_bytes(0)
	_go("load")
	_go("slot_pick",2)
	check(app.modal=="restore_slot","valid before damage")
	_alter(2,"{")
	_alter(2,JSON.stringify(invalid),".bak")
	_go("slot_confirm")
	check(app.modal=="load" and app.slots.entries[2].broken,"both generations rejected")
	_go("back")
	check(_bytes(0)==auto,"bad restore wrote automatic save")
	_live(5,"bad restore kept running game")

func _write_failures():
	# Occupy the staging filename with an empty test-owned directory. The
	# actual FileAccess.open must fail without a permission or disk-space mock.
	var prior=_bytes(4)
	var backup=_bytes(4,".bak")
	var block=_path(4,".new")
	if not check(DirAccess.make_dir_absolute(block)==OK,"stage write blocker"):return
	_go("save")
	_go("slot_pick",4)
	_go("slot_confirm")
	check(app.modal=="overwrite" and app._progress_error,"failed write feedback")
	check(_bytes(4)==prior and _bytes(4,".bak")==backup,"write failure changed archived data")
	app.save_settings()
	check(app._progress_error,"unrelated settings success cleared slot error")
	check(DirAccess.remove_absolute(block)==OK,"remove test blocker")
	_go("slot_confirm")
	check(app.modal=="save" and not app._progress_error,"same-slot retry")
	_go("back")

	prior=_bytes(0)
	backup=_bytes(0,".bak")
	block=_path(0,".new")
	if not check(DirAccess.make_dir_absolute(block)==OK,"stage automatic blocker"):return
	_go("pause")
	_go("home")
	check(app.screen=="run" and app._progress_error,"failed save-and-return retained play")
	_go("abandon")
	_go("retire")
	check(app.screen=="run" and app._can_continue,"failed retirement retained play")
	check(_bytes(0)==prior and _bytes(0,".bak")==backup,"failed retirement damaged automatic save")
	check(DirAccess.remove_absolute(block)==OK,"remove automatic blocker")
	_go("back")
	_go("back")
	_live(5,"write failure")
	_move(6)
	check(not app._progress_error,"successful autosave cleared error")
	check(_bytes(0,".bak")==prior,"automatic rotation")
	_alter(0,"{")
	_restart()
	check(app._can_continue,"recover automatic save at startup")
	_slot(0,5,true)
	_go("resume")
	_live(5,"automatic fallback")
	_move(6)
	check(_bytes(0,".bak")==prior,"protected automatic backup")

func _no_resume(reason:String):
	check(not FileAccess.file_exists(_path(0,".bak")),reason+" retained stale backup")
	_restart()
	check(not app._can_continue and app.slots.read(app,0).entry.empty,reason+" resurrected automatic save")
	_go("resume")
	check(app.screen=="home",reason+" resumed from empty slot")
	_slot(1,5)

func _closure():
	for n in range(7,keys.length()+1):
		_move(n)
		if faults:return
	if app.modal=="receipt":_go("back")
	if not check(app.v.info().kind=="letter","K3.8 final letter"):return
	_go("choose",0)
	check(app.v.d.stage=="ending" and app.v.info().won,"authored K ending")
	_go("finish")
	_no_resume("ending")
	_load(1,5)
	_move(6)
	_go("pause")
	_go("abandon")
	_go("retire")
	check(app.screen=="home","retire a recovered run")
	_no_resume("retirement")
	_slot(4,5)

func _direct_quick_save():
	# A player can resume and press F5 before ever opening the slot list.
	# Protect the last good quick save even in the absence of a preview read.
	_load(1,5)
	_move(6)
	var backup=_bytes(1,".bak")
	_alter(1,"{")
	_restart()
	_go("resume")
	_live(6,"resumed without opening the desk")
	_key(KEY_F5)
	_slot(1,6)
	check(_bytes(1,".bak")==backup,"F5 rotated a corrupt primary over the last usable quick backup")
	# Prove the preserved backup is playable, not merely unchanged.
	_alter(1,"{")
	_key(KEY_F9)
	check(app.modal=="restore_slot" and app.slots.entries[1].previous,"F9 offered actual quick backup")
	_key(KEY_ENTER)
	_live(1,"F9 recovered protected backup")

func _run():
	var base=ProjectSettings.globalize_path("res://").path_join("../.work/save_slots").simplify_path()
	var args=OS.get_cmdline_user_args()
	var writer=args.size()==2 and args[0]=="--writer"
	var token=args[1] if writer else str(OS.get_process_id())+"_"+str(Time.get_ticks_usec())
	var parts=token.split("_")
	if not check(parts.size()==2 and parts[0].is_valid_int() and parts[1].is_valid_int(),"unsafe test folder"):
		quit(1)
		return
	folder=base.path_join(token)
	if not _reference():
		quit(1)
		return
	if writer:
		if not DirAccess.dir_exists_absolute(folder) or not DirAccess.get_files_at(folder).is_empty() or not DirAccess.get_directories_at(folder).is_empty():
			printerr("FAIL expected an empty test directory")
			quit(1)
			return
		_writer()
		return
	DirAccess.make_dir_recursive_absolute(base)
	if not check(DirAccess.make_dir_absolute(folder)==OK,"exclusive test directory"):
		quit(1)
		return
	var output=[]
	var command=["--headless","--audio-driver","Dummy","--path",ProjectSettings.globalize_path("res://"),"--script",SCRIPT,"--","--writer",token]
	var result=OS.execute(OS.get_executable_path(),command,output,true,false)
	var report="\n".join(output)
	if not check(result==0 and "Writer passed" in report and "SCRIPT ERROR" not in report and "ERROR:" not in report,report):
		quit(1)
		return
	print(report.strip_edges().get_slice("Writer passed ",1).get_slice("\n",0)," in writer process")
	_restart_checks()
	if not faults:_legacy_and_damage()
	if not faults:_write_failures()
	if not faults:_closure()
	if not faults:_direct_quick_save()
	if is_instance_valid(app):app.free()
	if faults:printerr("Profile retained at ",folder)
	else:
		for file in DirAccess.get_files_at(folder):DirAccess.remove_absolute(folder.path_join(file))
		check(DirAccess.remove_absolute(folder)==OK,"clean test directory")
	print("Save slots | K3.8 | ",checks," checks in reader, ",faults," failures")
	quit(int(faults!=0))
