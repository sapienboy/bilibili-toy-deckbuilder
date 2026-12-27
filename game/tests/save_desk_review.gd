extends SceneTree
## Stress the tickets on the production canvas, then click through Main with
## in-memory snapshots. This review never opens the player's settings or saves.
## Use --audio-driver Dummy with a renderer. After -- pass an optional PNG folder.
class Desk extends "res://scripts/canvas.gd":
	var library=preload("res://scripts/archive.gd").new()
	var desk=preload("res://scripts/save_desk.gd").new()
	var v={"d":{"stage":"battle"}}
	var screen="run"
	var entries=[]
	var mode="load"
	var chosen=-1
	var missing={}
	var small={}
	var words=[]
	func _ready():
		init_canvas()
	func _draw():
		begin_canvas()
		words.clear()
		scene_art(Rect2(0,0,w,h),-1)
		draw_rect(Rect2(0,0,w,h),Color("020c19da"))
		mouse=Vector2(-1,-1)
		desk.paint(self,mode,entries,chosen)
	func _check(r:Rect2,message:String,fs:float):
		words.append(message)
		for c in message:
			if not font.has_char(c.unicode_at(0)):missing[c]=1
		var sz=roundi(fs)
		if _width(message,sz)>r.size.x:sz=floori(sz*r.size.x/_width(message,sz))
		if sz<19:small[message]=sz
	func txt(r:Rect2,message:String,fs:float,color:Color,align:int=1,bold:bool=false):
		_check(r,message,fs)
		super.txt(r,message,fs,color,align,bold)
	func brush(r:Rect2,message:String,fs:float,color:Color,align:int=1):
		_check(r,message,fs)
		super.brush(r,message,fs,color,align)

class Post extends "res://scripts/main.gd":
	var files={}
	func _voyage_seed()->int:return 1
	func _read(path):
		if path==SETTINGS:return {"muted":true,"motion":false,"seen_0":true}
		return JSON.parse_string(files[path]) if files.has(path) else {}
	func _write(path,data):
		files[path]=JSON.stringify(data,"",false,true)
		return true
	func _erase_backup():pass

const SIZES={"wide":Vector2i(1600,900),"tablet":Vector2i(1280,800),"phone":Vector2i(844,390),"phone_740":Vector2i(740,360)}
var device="wide"
var p
var vp:SubViewport
var out=""
var checks=0
var errors=0
var frames=0
var prefix=""

func _initialize():
	call_deferred("_run")

func check(ok:bool,why:String):
	checks+=1
	if not ok:
		errors+=1
		if errors<16:printerr("FAIL ",prefix," ",p.modal if p is Post else p.mode," ",why)

func sample(i:int)->Dictionary:
	return {"empty":false,"broken":false,"hero":i%4,"chapter":[1,2,2,1,3][i],"station":[8,10,10,1,4][i],
		"region":["回信港","倒悬戏台","无昼钟庭","折帆集","鲸骨星海"][i],
		"title":["航海图","戏偶女王","钟表巨人","准备启航","闯关 · 选一张升级牌"][i],
		"clock":"122:43","hp":139,"max_hp":174,"turn":[0,15,109,0,0][i],
		"stamp":"先前存档" if i==3 else "12月27日 01:08","level":preload("res://scripts/sea_trials.gd").NAMES[i+1],
		"seed":2147483647,"previous":i==2}

func shot(mode:String,picks:Array,tab:int=-1,chosen:int=-1,label:String=""):
	p.mode=mode
	p.chosen=chosen
	var state=p.entries.duplicate(true)
	p.queue_redraw()
	await RenderingServer.frame_post_draw
	frames+=1
	check(not p.portrait and p.w==1600 and p.h==900 and p.size==Vector2(vp.size),"wrong landscape canvas")
	check(state==p.entries,"paint modified entries")
	var expected=[["back",-1]]
	if tab>=0:expected.append(["slot_mode",tab])
	if chosen>=0:expected.append(["slot_confirm",-1])
	for i in picks:expected.append(["slot_pick",i])
	var bounds=Rect2(0,0,p.w,p.h)
	for j in p.hits.size():
		var hit=p.hits[j]
		var r=hit[0]
		check(bounds.encloses(r),"off screen "+str(hit))
		check(p.at(r.get_center()*p.zoom+p.offset)==hit,"blocked "+str(hit))
		check(expected.has(hit.slice(1)),"unexpected "+str(hit))
		expected.erase(hit.slice(1))
		check(minf(r.size.x,r.size.y)>=102,"small touch target "+str(hit))
		for k in j:check(not r.intersects(p.hits[k][0]),"overlap "+str(hit))
	check(expected.is_empty(),"missing "+str(expected))
	if out!="" and label!="":
		var dest=out.path_join(prefix+"_"+label+".png")
		var image=vp.get_texture().get_image()
		check(image.get_size()==vp.size and image.save_png(dest)==OK,"saving "+dest)

func _frame(expected:String,label:String="",step:float=.45):
	p.t+=step
	p.queue_redraw()
	await RenderingServer.frame_post_draw
	frames+=1
	check(not p.portrait and p.w==1600 and p.h==900 and p.size==Vector2(vp.size),"wrong live canvas")
	check(p.modal==expected,"expected modal "+expected+", got "+p.modal)
	if p.modal in p.SaveSlots.PAGES:
		for h in p.hits:
			check(h[1] in ["back","slot_pick","slot_mode","slot_confirm"],"underlying click leaked")
			check(p.at(h[0].get_center()*p.zoom+p.offset)==h,"live target blocked")
	if out!="" and label!="":
		var dest=out.path_join(prefix+"_"+label+".png")
		var image=vp.get_texture().get_image()
		check(image.get_size()==vp.size and image.save_png(dest)==OK,"saving "+dest)

func _tap(action:String,arg:int=-1):
	for h in p.hits:
		if h[1]!=action or (arg>=0 and h[2]!=arg):continue
		var pos=h[0].get_center()*p.zoom+p.offset
		for down in [true,false]:
			var event
			if device!="wide":
				event=InputEventScreenTouch.new()
				event.index=1
			else:
				event=InputEventMouseButton.new()
				event.button_index=MOUSE_BUTTON_LEFT
			event.position=pos
			event.pressed=down
			vp.push_input(event,true)
		check(p.pointer_id==-2,"pointer held after "+action)
		return
	check(false,"missing "+action+" "+str(arg))

func _key(code:int):
	var event=InputEventKey.new()
	event.keycode=code
	for down in [true,false]:
		event.pressed=down
		vp.push_input(event,true)

func _journey(label:String):
	device=label
	var dim=SIZES[label]
	prefix=label+"_live"
	vp.size=dim
	p=Post.new()
	vp.add_child(p)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.size=dim
	p.set_process(false)
	p.crew=1
	p.start_run()
	# 种子 1 分到回信港。取第一件行装，再沿可见的交锋图标进站。
	check(p.v.info().options.size()==1 and p.v.info().options[0].arg==0,"unexpected departure")
	for i in 2:
		p.t+=1
		p.act("choose",0)
	for i in p.v.info().options.size():
		if p.v.info().options[i].kind=="fight":
			p.t+=1
			p.act("choose",i)
			break
	await _frame("")
	check(p.v.d.stage=="battle","first fight unavailable")
	var opening=p.fight.save_data().duplicate(true)
	_tap("pause")
	await _frame("pause","pause")
	_tap("save")
	await _frame("save","save")
	var before=p.files.duplicate()
	_key(KEY_0)
	await _frame("save")
	check(p.files==before,"auto slot writable by number key")
	_tap("slot_pick",2)
	await _frame("save","stored")
	var file=p.SaveSlots.FILES[2]
	check(p.files.has(file) and not p.slots.entries[2].empty,"manual save missing")
	var written=p.files.duplicate()
	_tap("slot_pick",2)
	await _frame("overwrite","overwrite",2.6)
	_key(KEY_ESCAPE)
	await _frame("save")
	check(p.files==written,"cancel overwrote a slot")
	_tap("slot_mode",1)
	await _frame("load","load")
	_tap("slot_pick",0)
	await _frame("restore_slot")
	_tap("back")
	await _frame("load")
	_tap("back")
	await _frame("pause")
	_tap("load")
	await _frame("load")
	_key(KEY_2)
	await _frame("restore_slot","restore")
	_tap("slot_confirm")
	await _frame("")
	check(p.fight.save_data()==opening,"manual reload changed opening hand")
	_key(KEY_F5)
	await _frame("")
	check(p.files.has(p.SaveSlots.FILES[1]),"F5 failed")
	_key(KEY_E)
	await _frame("","",1.0)
	var advanced=p.fight.save_data().duplicate(true)
	check(advanced!=opening,"ending turn did not change battle")
	_key(KEY_F9)
	await _frame("restore_slot")
	_key(KEY_ESCAPE)
	await _frame("")
	check(p.fight.save_data()==advanced,"F9 cancel restored a slot")
	_tap("pause")
	await _frame("pause")
	_tap("save")
	await _frame("save")
	_tap("slot_pick",2)
	await _frame("overwrite")
	_tap("slot_confirm")
	await _frame("save","replaced")
	check(p.slots.entries[2].turn==p.fight.s.turn,"stale manual entry after overwrite")
	_key(KEY_ESCAPE)
	await _frame("pause")
	_key(KEY_F9)
	await _frame("restore_slot","quick")
	_key(KEY_ENTER)
	await _frame("")
	check(p.fight.save_data()==opening,"F9 failed to roll battle back one turn")
	_tap("pause")
	await _frame("pause")
	_tap("home")
	await _frame("")
	check(p.screen=="home","return home")
	_tap("load")
	await _frame("load","home",2.6)
	_tap("slot_pick",2)
	await _frame("restore_slot")
	_key(KEY_ENTER)
	await _frame("")
	check(p.screen=="run" and p.fight.save_data()==advanced,"home did not load the later manual save")
	p.queue_free()
	await process_frame

func _run():
	if DisplayServer.get_name()=="headless":
		printerr("Use a renderer for the save desk review.")
		quit(1)
		return
	var args=OS.get_cmdline_user_args()
	if args.size():
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	p=Desk.new()
	vp.add_child(p)
	for label in SIZES:
		device=label
		var dim=SIZES[label]
		vp.size=dim
		p.size=dim
		for printed in [false,true]:
			prefix=label+("_print" if printed else "_ink")
			p.set_typeface(printed)
			p.screen="run"
			p.v.d.stage="battle"
			p.entries=[sample(0),sample(1),sample(2),sample(3),sample(4)]
			await shot("load",[0,1,2,3,4],0,-1,"full")
			check("上次备份" in p.words,"backup not tagged")
			p.entries[3]={"empty":true,"broken":false}
			p.entries[4]={"empty":true,"broken":true}
			await shot("save",[1,2,3,4],1,-1,"save")
			check("只读" in p.words and "存档损坏" in p.words,"missing disabled/broken state")
			await shot("overwrite",[],-1,1,"overwrite")
			await shot("overwrite",[],-1,4,"broken")
			await shot("restore_slot",[],-1,2,"restore")
			await shot("restore_slot",[],-1,0)
			await shot("load",[0,1,2],0)
			p.screen="home"
			await shot("load",[0,1,2],-1,-1,"home")
			p.screen="run"
			p.v.d.stage="ending"
			await shot("load",[0,1,2])
			p.v.d.stage="choice"
			var titles=["闯关 · 选一张升级牌","租给昨天的钥匙","第三章 · 鲸的回信","选择要移除的牌","选择要升级的牌"]
			for i in 5:
				var entry=sample(i)
				entry.title=titles[i]
				entry.turn=0
				entry.region=["倒悬戏台","无昼钟庭","鲸骨星海","归墟龙门","鲸骨星海"][i]
				p.entries[i]=entry
			await shot("load",[0,1,2,3,4],0,-1,"long")
			var text=" ".join(p.words)
			for title in titles:check(title in text,"truncated event "+title)
			await shot("restore_slot",[],-1,0,"long_confirm")
	check(p.missing.is_empty(),"missing glyphs "+str(p.missing))
	check(p.small.is_empty(),"small type "+str(p.small))
	p.queue_free()
	await process_frame
	for label in SIZES:await _journey(label)
	print("Save desk | ",frames," frames, ",checks," checks, ",errors," errors.")
	vp.queue_free()
	await process_frame
	quit(int(errors>0))
