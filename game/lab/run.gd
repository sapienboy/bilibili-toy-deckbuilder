extends "res://scripts/main.gd"
## A full voyage uses a profile per set of tuning values. A rehearsal
## keeps all state in memory. Neither one opens the production profile.
const Practice=preload("res://lab/practice.gd")
var solo=true
var bench={}
var folder=""
var sandbox_files={}
var completed={}
var accepting=true
signal leave_requested
signal score_ready

func configure(model,practice:bool,data_root:String="user://tuning/voyages/"):
	solo=practice
	bench=model.game.duplicate()
	folder=data_root+model.signature()+"/"
	if not solo:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))

func _ready():
	super()
	# This scene is a child so the game must not change the editor window.
	if solo:begin_practice()
	else:
		_pick_courier(bench.hero)
		_record["seen_0"]=true

func _profile_path(path:String)->String:
	return folder+path.get_file()

func _read(path):
	if solo:return sandbox_files.get(path,{}).duplicate(true)
	return super(path)

func _write(path,data):
	if not solo:return super(path,data)
	sandbox_files[path]=data.duplicate(true)
	return true

func _erase_backup():
	if not solo:super()

func _voyage_seed()->int:
	return bench.seed

func begin_practice():
	release_pointer()
	_modal_stack.clear()
	modal=""
	_battle_result.clear()
	completed={}
	crew=bench.hero
	difficulty=bench.rank
	screen="run"
	v=make_voyage()
	fight=make_fight()
	Practice.stage(v,bench)
	enter_stage()

func _settle_battle():
	if not solo:
		super()
		return
	completed=_battle_result.duplicate(true)
	_battle_result={}
	score_ready.emit()
	queue_redraw()

func _quit_game():
	leave_requested.emit()

func act(action:String,arg:int=-1):
	if not accepting:return
	if solo:
		if action in ["home","retire","finish","quit"]:
			leave_requested.emit()
			return
		if action in ["chart","save","load","save_slot","load_slot","quick_save","quick_load"]:
			note("单场试战不记航程。按 F7 从头再试。")
			return
		if not completed.is_empty():return
	super(action,arg)

func _input(event):
	if not accepting or not completed.is_empty():return
	if event is InputEventKey:
		if event.keycode in [KEY_F7,KEY_F8]:return
		if solo and event.keycode in [KEY_F5,KEY_F9,KEY_G] and event.pressed:
			note("单场试战不记航程。按 F7 从头再试。")
			return
	if event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag:
		if event.position.y<position.y and pointer_id==-2 and not itinerary.drawing:return
		event=make_input_local(event)
	super(event)

func before_leaving()->bool:
	if not solo and screen=="run":
		if not _battle_result.is_empty():_settle_battle()
		elif v.d.stage!="ending":save_run()
		if _failed_files.has(SLOT):
			note("试航进度保存失败，请检查存储空间。")
			return false
	accepting=false
	release_pointer()
	_stop_audio()
	return true
