extends SceneTree
## 以真实按钮浏览玩法手册。桌面鼠标、平板与手机横屏触控，手书和印本各一遍。
## Godot --path game --audio-driver Dummy --script res://tests/manual_review.gd -- "截图绝对目录"
const Archive=preload("res://scripts/archive.gd")
const SIZES={"wide":Vector2i(1600,900),"tablet":Vector2i(1280,800),"phone":Vector2i(844,390)}
const MIN_TYPE=15 # 与 screen_test.gd 的小字提示一致，单位为画布字号。

class Reader extends "res://scripts/main.gd":
	var headings=[]
	var body=[]
	var missing={}
	var entries={}
	var reading=false
	var writing=false

	func _read(path):return {"muted":true} if path==SETTINGS else {}
	func _write(_path,_data):return true
	func _erase_backup():pass

	func _draw():
		headings.clear()
		body.clear()
		entries.clear()
		reading=false
		writing=false
		super._draw()

	func collect(face:Font,r:Rect2,text:String,fs:float)->Dictionary:
		var f=maxi(1,roundi(fs))
		var width=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,f).x
		if width>r.size.x:
			f=maxi(1,floori(f*r.size.x/width))
			width=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,f).x
		for c in text:
			if not face.has_char(c.unicode_at(0)) and not font.has_char(c.unicode_at(0)):
				missing[c]=true
		return {"rect":r,"text":text,"size":f,"width":width}

	func _typeset(face:Font,r:Rect2,text:String,fs:float,color:Color,align:int):
		if modal=="help" and overlay_index==-2:
			index_label(face,r,text,fs)
		elif modal=="help" and overlay_page in range(Archive.MANUAL.size()):
			if text==Archive.MANUAL[overlay_page][0]:
				headings.append(collect(face,r,text,fs))
				reading=true
		super._typeset(face,r,text,fs,color,align)

	func index_label(face:Font,r:Rect2,text:String,fs:float):
		for section in Archive.MANUAL:
			if text.contains(section[0]):
				entries[section[0]]=collect(face,r,text,fs)

	func wrap(r:Rect2,text:String,fs:float,color:Color,align:int=0,bold:bool=false):
		# 跳过封面及插画内的小字。正文调用原换行函数，从 txt 记录最终逐行输出。
		if reading:
			body.append({"rect":r,"rows":[]})
			writing=true
		super.wrap(r,text,fs,color,align,bold)
		writing=false

	func txt(r:Rect2,text:String,fs:float,color:Color,align:int=1,bold:bool=false):
		if modal=="help" and overlay_index==-2 and not bold:index_label(font,r,text,fs)
		if writing and not text.is_empty() and r.has_area():
			body.back().rows.append(collect(font,r,text,fs))
		super.txt(r,text,fs,color,align,bold)

var vp:SubViewport
var p:Reader
var output=""
var errors=0
var checks=0
var prefix=""
var device="wide"
var location=""
var summary=[]
var visited=0
var min_body=999
var min_pixels=999.0

func _initialize():
	call_deferred("run")

func check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		errors+=1
		if errors<=25:printerr("FAIL ",prefix," ",location," ",why)
	return ok

func frame():
	p._process(.45)
	await RenderingServer.frame_post_draw

func point(cmd:String,arg:int=-1)->Vector2:
	for h in p.hits:
		if h[1]==cmd and (arg<0 or h[2]==arg):
			return h[0].get_center()*p.zoom+p.offset
	return Vector2(-1,-1)

func press(cmd:String,arg:int=-1)->bool:
	var pos=point(cmd,arg)
	if not check(pos.x>=0,"没有按钮 %s %d"%[cmd,arg]):return false
	for down in [true,false]:
		var e
		if device!="wide":
			e=InputEventScreenTouch.new()
			e.index=1
		else:
			e=InputEventMouseButton.new()
			e.button_index=MOUSE_BUTTON_LEFT
		e.position=pos
		e.pressed=down
		vp.push_input(e,true)
	await frame()
	return true

func key(code:int):
	for down in [true,false]:
		var e=InputEventKey.new()
		e.keycode=code
		e.pressed=down
		vp.push_input(e,true)
	await frame()

func normalized(text:String)->String:
	return text.replace("\n","").replace("\r","").replace(" ","").replace("\t","")

func inspect_rules():
	location="随船本子与海图"
	var pages=Archive.MANUAL
	var expected={
		0:["接下差事","三章","每章两片海","随机","启航","走十站","第十站是守门人"],
		5:["精英","史诗或传说","「闯关」挑升级牌","「护送」多得14邮贝，不选牌","每章一次","同品质","72张常规牌","常备60张","另有4张牌"],
		6:["按1至3","回车开船","靠岸","只画图标","第三章免押"],
		7:["头两章","154件","收到才记进图鉴","至少一张传说","随机展示三件，只能选一件","镇海","只在这位守门人","另添一件共用信物","下趟起"],
		8:["按 L 查看随身信物，左右键翻页"]
	}
	for index in expected:
		for text in expected[index]:
			check(text in pages[index][1],"第%d节缺少规则 %s"%[index+1,text])
	var last_name=p.book.enemy(112).name
	for page in pages:
		for private_text in ["第四章","第4章","第三章直接盖戳","签收出海","选一片走","自选海域",last_name]:
			check(not (private_text in page[0]+page[1]),"漏出未发生的内容或误报第三章结算 "+page[0])

func inspect_page(index:int):
	var data=Archive.MANUAL[index]
	var expected=data[1]
	if index==2 and expected.is_empty():expected=p.fight.rules()
	var canvas=Rect2(0,0,p.w,p.h)
	var bounds=p.library.folio_bounds(p)
	var label="%s_%02d"%[prefix,index+1]
	location="%02d %s"%[index+1,data[0]]
	visited+=1
	if output!="":
		var image=vp.get_texture().get_image()
		check(image.get_size()==vp.size and image.save_png(output.path_join(label+".png"))==OK,"截图失败")
	check(p.modal=="help" and p.overlay_page==index,"页码错误")
	check(point("back").x>=0,"没有返回入口")
	check(point("manual_index").x>=0,"缺少目录入口")
	for h in p.hits:
		var actual=p.at(h[0].get_center()*p.zoom+p.offset)
		check(canvas.encloses(h[0]) and actual and actual[1]==h[1] and actual[2]==h[2],"按钮越界或被挡 "+str(h))
		if h[1]=="overlay_page":check(h[2] in range(Archive.MANUAL.size()),"翻页越界")
	if index>0:check(point("overlay_page",index-1).x>=0,"缺少上页")
	if index+1<Archive.MANUAL.size():check(point("overlay_page",index+1).x>=0,"缺少下页")
	check(p.headings.size()==1,"未绘制节标题")
	for title in p.headings:
		check(title.size>=MIN_TYPE and title.width<=title.rect.size.x+1 and bounds.encloses(title.rect),"节标题溢出或过小")
	var text=""
	var page_min=999
	var lines=0
	for block in p.body:
		check(bounds.encloses(block.rect),"正文区域越过书页")
		for row in block.rows:
			text+=row.text
			lines+=1
			page_min=mini(page_min,row.size)
			var occupied=Rect2(row.rect.position.x,row.rect.get_center().y-row.size*.5,row.width,row.size)
			check(block.rect.grow(1).encloses(occupied),"正文越界 "+row.text)
			for hit in p.hits:check(not hit[0].intersects(occupied),"正文与按钮相交 "+row.text)
	check(lines>0 and normalized(text)==normalized(expected),"正文漏字或截断，预期 %d 字，绘制 %d 字"%[normalized(expected).length(),normalized(text).length()])
	check(p.missing.is_empty(),"缺字 "+str(p.missing.keys()))
	p.missing.clear()
	if lines:
		check(page_min>=MIN_TYPE,"正文字号过小 "+str(page_min))
		min_body=mini(min_body,page_min)
		min_pixels=minf(min_pixels,page_min*p.zoom)
	summary.append({"page":label,"title":data[0],"characters":normalized(text).length(),"lines":lines,
		"size":page_min if lines else 0,"px":snappedf(page_min*p.zoom,.01) if lines else 0})

func directory():
	location="目录"
	if not check(Archive.MANUAL.size()>=12,"第 12 节缺失"):return
	if not await press("manual_index"):return
	if not check(p.modal=="help" and p.overlay_index==-2,"目录未打开"):return
	if output!="":
		check(vp.get_texture().get_image().save_png(output.path_join(prefix+"_index.png"))==OK,"目录截图失败")
	for i in Archive.MANUAL.size():
		var title=Archive.MANUAL[i][0]
		var pos=point("overlay_page",i)
		var hit=p.at(pos)
		check(Rect2(Vector2.ZERO,vp.size).has_point(pos) and hit and hit[1]=="overlay_page" and hit[2]==i,"目录入口被遮挡 "+title)
		if check(p.entries.has(title),"目录缺少标题 "+title):
			var item=p.entries[title]
			check(item.size>=MIN_TYPE and item.width<=item.rect.size.x+1,"目录题签过小或溢出 "+title)
	check(p.missing.is_empty(),"目录缺字 "+str(p.missing.keys()))
	p.missing.clear()
	await key(KEY_ESCAPE)
	check(p.modal=="help" and p.overlay_index!=-2 and p.overlay_page==1,"Esc 未从目录返回原页")
	await press("manual_index")
	await press("overlay_page",11)
	check(p.modal=="help" and p.overlay_index!=-2 and p.overlay_page==11 and p.headings.size()==1,"目录未直达第 12 节")
	await key(KEY_LEFT)
	check(p.overlay_page==10,"左键未回到第 11 节")
	await key(KEY_RIGHT)
	check(p.overlay_page==11,"右键未返回第 12 节")

func read_book(printed:bool):
	prefix=device+("_print" if printed else "_hand")
	location="打开手册"
	min_body=999
	min_pixels=999.
	if p.print_type!=printed:
		await press("options")
		await press("typeface")
		await press("back")
	check(p.print_type==printed and p.font.resource_path.ends_with("TideSerif.ttf" if printed else "TideKai.ttf"),"字体切换无效")
	await press("help")
	if not check(p.modal=="help" and p.overlay_page==0,"首页未打开"):return
	p.missing.clear()
	await frame()
	for i in Archive.MANUAL.size():
		if i>0:
			if not await press("overlay_page",i):break
			if not check(p.overlay_page==i,"下页跳转失败"):break
		inspect_page(i)
	# 逐页返回，也验证关闭后重新打开会回到第一页。
	for j in range(p.overlay_page-1,-1,-1):
		if not await press("overlay_page",j):break
		if not check(p.overlay_page==j,"上页跳转失败"):break
	await press("back")
	check(p.screen=="home" and p.modal=="","未回标题")
	await press("help")
	check(p.modal=="help" and p.overlay_page==0,"再次打开没有回到首页")
	if Archive.MANUAL.size()>1:await press("overlay_page",1)
	await directory()
	await key(KEY_ESCAPE)
	check(p.screen=="home" and p.modal=="" and p._modal_stack.is_empty(),"Esc 未返回")
	print(prefix," 正文最小字号 ",min_body,"，实际约 %.2f px"%min_pixels)

func run():
	if DisplayServer.get_name()=="headless":
		printerr("请用图形渲染器运行手册验收。")
		quit(1)
		return
	var args=OS.get_cmdline_user_args()
	if args.size():output=args[0]
	if output!="" and DirAccess.make_dir_recursive_absolute(output)!=OK:
		printerr("不能创建截图目录 ",output)
		quit(1)
		return
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	p=Reader.new()
	vp.add_child(p)
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	inspect_rules()
	for label in SIZES:
		device=label
		var dim=SIZES[label]
		vp.size=dim
		p.size=dim
		await frame()
		check(not p.portrait and p.w==1600 and p.h==900 and p.size==Vector2(dim),"横屏画布错误 "+device)
		for printed in [false,true]:await read_book(printed)
	check(visited==SIZES.size()*2*Archive.MANUAL.size(),"未遍历全部页面")
	if output!="":
		var report=FileAccess.open(output.path_join("manual.json"),FileAccess.WRITE)
		if check(report!=null,"无法写入字号记录"):
			report.store_string(JSON.stringify(summary,"  "))
			report.close()
	print("手册  ",Archive.MANUAL.size()," 节，",visited," 页，",checks," 项核对，",errors," 项失败")
	vp.queue_free()
	await process_frame
	quit(int(errors>0))
