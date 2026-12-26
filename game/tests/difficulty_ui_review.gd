extends SceneTree
## Godot --path game --audio-driver Dummy --script res://tests/difficulty_ui_review.gd -- "校样目录"
## 内存档只预置四人的通关记录，选人、预览和出海走正式输入。
const Trials=preload("res://scripts/sea_trials.gd")
const CLEARS={"0":2,"1":0,"2":4,"3":5}
class Desk extends "res://scripts/main.gd":
	var words=[]
	var missing={}
	var small=[]
	func _read(path):return {"muted":true} if path==SETTINGS else {}
	func _write(_path,_data):return true
	func _erase_backup():pass
	func _draw():
		words.clear()
		missing.clear()
		small.clear()
		super._draw()
	func observe(face:Font,r:Rect2,text:String,fs:float):
		if (screen=="crew" and modal=="") or modal=="trial_rules":
			words.append(text)
			var size=maxi(1,roundi(fs))
			var width=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
			if width>r.size.x:size=floori(size*r.size.x/width)
			if size<19:small.append(text)
			for c in text:
				if c.unicode_at(0)>127 and not face.has_char(c.unicode_at(0)) and not font.has_char(c.unicode_at(0)):
					missing[c]=true
	func _typeset(face:Font,r:Rect2,text:String,fs:float,color:Color,align:int):
		observe(face,r,text,fs)
		super._typeset(face,r,text,fs,color,align)
	func txt(r:Rect2,text:String,fs:float,color:Color,align:int=1,bold:bool=false):
		if not bold:observe(font,r,text,fs)
		super.txt(r,text,fs,color,align,bold)

var p:Desk
var viewport:SubViewport
var dest=""
var checks=0
var errors=0
var wide=false

func _initialize():call_deferred("_run")

func check(ok:bool,why:String):
	checks+=1
	if not ok:
		errors+=1
		if errors<=12:printerr("FAIL ",("wide " if wide else "phone "),why)

func button(name:String,arg:int=-1)->Vector2:
	for hit in p.hits:
		if hit[1]==name and (arg<0 or hit[2]==arg):
			return hit[0].get_center()*p.zoom+p.offset
	return Vector2(-1,-1)

func frame():
	p._process(.45)
	p.queue_redraw()
	await RenderingServer.frame_post_draw
	if p.modal=="trial_rules":
		check(p.missing.is_empty() and p.small.is_empty(),"航途中介绍缺字或小字")
		return
	if p.screen!="crew" or p.modal!="":return
	check(p.missing.is_empty(),"缺字 "+str(p.missing.keys()))
	check(p.small.is_empty(),"小字 "+str(p.small))
	var bounds=Rect2(0,0,p.w,p.h)
	for hit in p.hits:
		var top=p.at(hit[0].get_center()*p.zoom+p.offset)
		check(bounds.encloses(hit[0]) and top and top[1]==hit[1] and top[2]==hit[2],"按钮越界或被遮挡 "+str(hit))
	check(not p.portrait and p.w==1600. and p.h==900.,"选角未横排")
	check(not p.words.has(p.LEVELS[0]),"旧档位露出")
	check(p.words.has("难度介绍"),"缺少难度介绍入口或标题")
	for rank in range(1,6):
		var read_only=rank>p.level_cap(p.crew) or p.preview_level>0
		check(p.LEVELS[rank] in p.words,"档名不见了 "+str(rank))
		check((button("difficulty",rank).x<0)==read_only,"解锁档错误 "+str(rank))
		if read_only:check(button("preview_level",rank).x>=0,"不能切换介绍页")
	if p.preview_level:
		check(button("start").x<0,"查看规则时误留出海入口")
		for line in Trials.rules(p.preview_level):
			check(line in p.words,"规则缺失 "+line)
		check(button("preview_level",0).x>=0,"规则没有返回入口")
	else:
		check("生命 "+str(p.book.hero(p.crew).hp) in p.words,"生命与人物不符")
		for line in Trials.rules(p.difficulty):check(not line in p.words,"细则溢出介绍页 "+line)
	for word in p.words:
		check(not ("真结局" in word or "剧情" in word or "终幕" in word or "第四封" in word),"选人时泄露后事 "+word)
	check(("已选  "+p.LEVELS[p.difficulty]) in p.words,"所选海况丢失")

func capture(name:String):
	if dest=="":return
	var image=viewport.get_texture().get_image()
	var prefix="wide_" if wide else "phone_"
	check(image.get_size()==viewport.size and image.save_png(dest.path_join(prefix+name+".png"))==OK,"截图失败")

func press(name:String,arg:int=-1):
	var where=button(name,arg)
	check(where.x>=0,"找不到 "+name+" "+str(arg))
	if where.x<0:return
	for down in [true,false]:
		var e
		if wide:
			e=InputEventMouseButton.new()
			e.button_index=MOUSE_BUTTON_LEFT
		else:
			e=InputEventScreenTouch.new()
			e.index=1
		e.position=where
		e.pressed=down
		viewport.push_input(e,true)
	await frame()

func key(code:int):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.pressed=down
		viewport.push_input(e,true)
	await frame()

func cases():
	viewport.size=Vector2i(1600,900) if wide else Vector2i(844,390)
	p.size=viewport.size
	await frame()
	await press("new")
	check(p.screen=="crew" and p.difficulty==1,"新航程未从第一档开始")
	p._record["rank_clears"]=CLEARS.duplicate()
	await frame()
	for hero in 4:
		await press("crew",hero)
		var wins=CLEARS[str(hero)]
		var cap=mini(5,wins+1)
		check(p.crew==hero and p.level_cap(hero)==cap and p.level_wins(hero)==wins,"四人进度串档")
		check(p.difficulty in range(1,cap+1) and p.preview_level==0,"切换人物没有清理预览")
		await press("difficulty",cap)
		check(p.difficulty==cap and p.preview_level==0,"最高可选档不符")
		if hero==0:
			capture("crew")
			await press("introduction")
			check(p.modal=="introduction","初始牌说明失效")
			await press("back")
		if cap<5:
			await press("preview_level",5)
			check(p.preview_level==5 and p.difficulty==cap and button("start").x<0,"预览改变已选档或允许越级")
			if hero==0:
				for rank in [2,4,1,3,5]:
					await press("preview_level",rank)
					check(p.preview_level==rank and p.difficulty==cap,"切换介绍时实选被改动")
			if hero==1:
				capture("locked")
				await press("preview_level",0)
				check(p.preview_level==0 and button("start").x>=0,"没有返回原档")
		if hero==2:
			await press("preview_level",5)
			check(p.preview_level==5 and p.difficulty==5,"已解锁第五档预览")
			await press("preview_level",0)
	for rank in range(1,6):
		await press("difficulty",rank)
		await press("preview_level",rank)
		check(p.preview_level==rank and p.difficulty==rank and p.words.has("已通关"),"已过档位和规则错位")
		await press("preview_level",0)
	if wide:
		await key(KEY_LEFT)
		check(p.crew==2,"左键换人")
		await key(KEY_RIGHT)
		check(p.crew==3,"右键换人")
		await key(KEY_4)
		check(p.difficulty==4,"数字键选档")
		await key(KEY_I)
		check(p.preview_level==4,"键盘预览")
		await key(KEY_2)
		check(p.preview_level==2 and p.difficulty==4,"键盘切换介绍时实选被改动")
		await key(KEY_ESCAPE)
		check(p.preview_level==0 and p.screen=="crew","Esc 应先收起预览")
		await key(KEY_ENTER)
	else:await press("start")
	check(p.screen=="run" and p.v.d.hero==3 and p.v.d.difficulty==(4 if wide else 5),"出海未采用所选难度")
	if p.modal=="reel":p.act("back")
	await frame()
	var saved=p.v.save_data()
	p.act("pause")
	await frame()
	await press("trial_rules")
	check(p.modal=="trial_rules" and button("difficulty").x<0,"回看时不应改档")
	for line in Trials.rules(p.difficulty):check(line in p.words,"航途中介绍不同 "+line)
	if wide:capture("at_sea")
	await press("back")
	check(p.modal=="pause" and p.v.save_data()==saved,"回看影响了航程")

func _run():
	if DisplayServer.get_name()=="headless":
		printerr("请使用图形渲染器。")
		quit(1)
		return
	var args=OS.get_cmdline_user_args()
	if args.size():
		dest=args[0]
		if DirAccess.make_dir_recursive_absolute(dest)!=OK:
			quit(1)
			return
	viewport=SubViewport.new()
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	for landscape in [true,false]:
		wide=landscape
		p=Desk.new()
		viewport.add_child(p)
		p.set_process(false)
		p.set_anchors_preset(Control.PRESET_TOP_LEFT)
		await cases()
		p.queue_free()
		await process_frame
	print("试航选人  四人五档、鼠标、触屏和键盘  %d 项核对  %d 项失败"%[checks,errors])
	viewport.queue_free()
	await process_frame
	quit(int(errors>0))
