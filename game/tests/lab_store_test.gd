extends SceneTree
## Use an isolated disposable directory. This suite exercises the same write,
## read, window restart and recovery paths as the export. Never touch a save.
const Model=preload("res://lab/sheets.gd")
const Tune=preload("res://scripts/tuning.gd")
var checks=0
var errors=0
var home=""

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		if errors<8:printerr("FAIL ",label)
		errors+=1

func _init():
	home=ProjectSettings.globalize_path("res://../.work/lab-store-"+str(OS.get_process_id())+"/").simplify_path()
	if DirAccess.make_dir_recursive_absolute(home)!=OK:
		quit(2)
		return
	var draft=home+"draft.json"
	var plan=home+"试一剑.json"
	var original=Model.new()
	original.open(true,draft)
	check(original.set_value("hero/0/energy",7),"start")
	check(original.set_value("relic/21/0",9),"second")
	check(original.equip("relic/21"),"pin")
	check(original.equip("enemy/12"),"boss")
	check(original.pick("seed",321),"seed")
	check(original.set_value("card/0_00/fx0_a",17),"hit")
	check(original.autosave_error=="","write "+original.autosave_error)
	var stamp=original.signature()
	check(original.store_file(plan),"first export")
	var body=FileAccess.get_file_as_string(plan)
	check(not "user://" in body and not "AppData" in body and not "logbook" in body,"profile data")
	var restored=Model.new()
	restored.open(true,draft)
	check(restored.document()==original.document(),"reopen entire app")
	check(restored.signature()==stamp and restored.changes.size()==3,"draft restored")
	var different=restored.document()
	different.values["enemy/0/hp"]=499
	check(restored.load_text(JSON.stringify(different)),"change file")
	check(restored.signature()!=stamp,"profile identity unchanged")
	check(restored.store_file(plan),"overwrite own export")
	var friend=Model.new()
	friend.open(false)
	var file=friend.read_file(plan)
	check(not file.is_empty() and file==different,"friend read")
	friend.accept(file)
	check(friend.signature()==restored.signature(),"same numbers different slot")
	check(friend.load_text(body) and friend.signature()==stamp,"swap plan")
	check(friend.undo() and friend.signature()==restored.signature(),"undo import")
	check(friend.undo(true) and friend.signature()==stamp,"redo import")
	var changed=friend.document()
	for x in ["hero","relic","card","enemy","rank","seed"]:
		var bad=changed.duplicate(true)
		bad.bench.erase(x)
		bad.bench.unknown=2
		check(not friend.load_text(JSON.stringify(bad)),"missing "+x)
		check(changed==friend.document(),"partly accepted")
	for i in [0.1,-2,"tool",true,null,{},[],1000000000]:
		var bad=changed.duplicate(true)
		bad.values["relic/39/0"]=i
		check(not friend.load_text(JSON.stringify(bad)) and friend.document()==changed,"outside budget")
	var crossed=changed.duplicate(true)
	crossed.bench.hero=1
	check(not friend.load_text(JSON.stringify(crossed)),"card ownership mismatch")
	var odd=changed.duplicate(true)
	odd.values["relic/164/1"]=23
	check(not friend.load_text(JSON.stringify(odd)),"retired bonus rejected")
	check(not friend.load_text(" ".repeat(525000)),"size limit")
	var broken=FileAccess.open(draft,FileAccess.WRITE)
	broken.store_string("not-json")
	broken.close()
	var recovered=Model.new()
	recovered.open(true,draft)
	check(recovered.found_backup and recovered.signature()==stamp and recovered.game.seed==321,"fallback")
	check(recovered.set_value("hero/0/draw",6) and not recovered.found_backup,"repair draft")
	check(FileAccess.get_file_as_string(draft+".rejected")=="not-json","rejected draft lost")
	check(FileAccess.get_file_as_string(draft+".bak")==body,"valid backup lost")
	for name in ["draft.json","draft.json.bak","draft.json.rejected","试一剑.json","试一剑.json.bak"]:
		if FileAccess.file_exists(home+name):DirAccess.remove_absolute(home+name)
	DirAccess.remove_absolute(home)
	print("Offline plan: ",checks," checks, ",errors," errors")
	quit(int(errors>0))
