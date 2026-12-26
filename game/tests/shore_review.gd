extends SceneTree
## 实机校样。内存存档，默认不落图，-- 后可传校样目录。--all 另渲染全部奇遇和回音。
const Voyage=preload("res://scripts/voyage.gd")
const Stories=Voyage.Shore.ENTRIES
const Echoes=preload("res://scripts/shore_echoes_a.gd").LINES+preload("res://scripts/shore_echoes_b.gd").LINES

class Post extends "res://scripts/main.gd":
	var words=[]
	var sizes={}
	var missing={}
	var paragraph=""
	func _read(path):return {"muted":true} if path==SETTINGS else {}
	func _write(_path,_data):return true
	func _erase_backup():pass
	func _draw():
		words.clear()
		sizes.clear()
		missing.clear()
		super._draw()
	func record(face:Font,r:Rect2,text:String,fs:float):
		if text.is_empty():return
		words.append(text)
		var f=roundi(fs)
		var width=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,f).x
		if width>r.size.x:f=floori(f*r.size.x/width)
		sizes[text]=mini(sizes.get(text,999),mini(f,floori(r.size.y)))
		if paragraph!="":sizes[paragraph]=mini(sizes.get(paragraph,999),sizes[text])
		for ch in text:
			if ch.unicode_at(0)>127 and not font.has_char(ch.unicode_at(0)):missing[ch]=true
	func wrap(r:Rect2,text:String,fs:float,color:Color,align:int=0,bold:bool=false):
		paragraph=text
		super.wrap(r,text,fs,color,align,bold)
		paragraph=""
	func _typeset(face:Font,r:Rect2,text:String,fs:float,color:Color,align:int):
		record(face,r,text,fs)
		super._typeset(face,r,text,fs,color,align)
	func txt(r:Rect2,text:String,fs:float,color:Color,align:int=1,bold:bool=false):
		if not bold:record(font,r,text,fs)
		super.txt(r,text,fs,color,align,bold)

var p:Post
var vp:SubViewport
var target=""
const SIZES={"wide":Vector2i(1600,900),"tablet":Vector2i(1280,800),"phone":Vector2i(844,390)}
var device="wide"
var prefix=""
var spot=""
var checks=0
var errors=0
var frames=0
var smallest=999
var samples={}

func _initialize():
	call_deferred("run")

func check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		if errors<18:printerr("FAIL ",prefix,spot," ",why)
		errors+=1
	return ok

func gather():
	# 灯鱼直接用 A 线首站。其他样本定位到生成的泊位，省略前置战斗。
	for seed_value in range(111,311):
		var v=Voyage.new()
		v.start(0,0,seed_value)
		v.act("voy_region",0)
		v.act("voy_relic",37 if seed_value==111 else v.info().options.front().arg)
		if seed_value==111:samples[16]=[v.save_data(),1]
		for row in v.d.rows.size():
			for col in v.d.rows[row].size():
				var n=v.d.rows[row][col]
				var id=n.get("event",-2) if n.kind!="shop" else -1
				if id not in [-1,0,1] or samples.has(id):continue
				var located=Voyage.new()
				located.load_data(v.save_data())
				located.d.ticket=1
				for i in row:
					located.d.path.append(0 if i==0 else located.d.rows[i-1][located.d.path.back()].next.front())
				located.d.floor=row
				located._map_page()
				samples[id]=[located.save_data(),col]
		if samples.size()==4:break
	check(samples.size()==4,"找不到升级、移除或商店样本")

func frame(tag:String=""):
	if tag!="":spot=tag
	p.t+=.54
	p.queue_redraw()
	await RenderingServer.frame_post_draw
	frames+=1
	check(not p.portrait and p.w==1600 and p.h==900 and p.size==Vector2(vp.size),"横屏画布错误 "+device)
	check(p.missing.is_empty(),"缺字 "+str(p.missing.keys()))
	for h in p.hits:
		var top=p.at(h[0].get_center()*p.zoom+p.offset)
		check(Rect2(0,0,p.w,p.h).encloses(h[0]) and top and top[1]==h[1] and top[2]==h[2],"控件越界或遮挡 "+str(h))
	if tag!="" and target!="":
		var image=vp.get_texture().get_image()
		check(image.get_size()==vp.size and image.save_png(target.path_join(prefix+tag+".png"))==OK,"校样保存失败")

func center(action:String,arg:int=-1)->Vector2:
	for h in p.hits:
		if h[1]==action and (arg<0 or arg==h[2]):return h[0].get_center()*p.zoom+p.offset
	check(false,"找不到控件 "+action+" "+str(arg))
	return Vector2(-10,-10)

func move(index:int):
	var e=InputEventMouseMotion.new()
	e.position=center("choose",index)
	vp.push_input(e,true)

func click(action:String,arg:int=-1):
	var point=center(action,arg)
	for down in [true,false]:
		var e
		if device!="wide":
			e=InputEventScreenTouch.new()
			e.index=1
		else:
			e=InputEventMouseButton.new()
			e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		e.position=point
		vp.push_input(e,true)

func escape():
	var k=InputEventKey.new()
	k.keycode=KEY_ESCAPE
	for down in [true,false]:
		k.pressed=down
		vp.push_input(k,true)
	await frame()

func legible(text:String,minimum:int=22):
	var size=p.sizes.get(text,0)
	check(size>=minimum,"文字缺失或过小 %s [%d]"%[text,size])
	smallest=mini(smallest,size)

func words()->String:
	return "".join(p.words).replace("\n","")

func load_chart(id:int):
	p.v=Voyage.new()
	check(p.v.load_data(samples[id][0]),"海图未恢复")
	p.enter_stage()
	await frame("01_chart" if id==16 else "")

func hover_options(id:int,tag:String):
	var info=p.v.info()
	var before=p.v.save_data()
	var original=words()
	check(original.contains(info.text.replace("\n","")),"奇遇正文截断")
	legible(info.text)
	for i in 3:
		var o=info.options[i]
		if not o.enabled:continue
		move(i)
		await frame(tag if i==1 else "")
		check(p.hover(p.at(center("choose",i))[0]),"鼠标未移入选项")
		check(words()==original and p.v.save_data()==before,"悬停泄露额外文字或改变航程")
		legible(o.label)
		if not o.desc.is_empty():legible(o.desc)
		var rule=Stories[id][2][i]
		check(not original.contains(Echoes[id][i]) and not original.contains(p.v._event_desc(rule[1],rule[2])),"选择前出现结果")

func lamp():
	await load_chart(16)
	var data=p.v.save_data()
	var node=data.rows[0][1]
	check(node.get("event")==16 and not words().contains(Stories[16][0]),"首站提前露出灯鱼")
	legible(node.desc)
	var previewed=false
	for h in p.hits.duplicate():
		if h[1]!="port":continue
		var n=data.rows[floori(h[2]/10.)][h[2]%10]
		if not n.has("event"):continue
		click("port",h[2])
		await frame("02_future")
		check(p.modal=="port" and not words().contains(Stories[n.event][0]),"远处泊位预览暴露真名")
		legible(n.desc)
		previewed=true
		await escape()
		check(p.modal=="" and p.v.save_data()==data,"关闭预览改变航程")
		break
	check(previewed,"未预览远处奇遇")
	click("choose",1)
	await frame()
	if not check(p.v.info().get("event_id")==16,"未进入蓝火求救"):return
	await hover_options(16,"03_lamp")
	var event=p.v.save_data()
	click("choose",1)
	await frame("04_after")
	check(p.v.d.light and p.v.d.gold==data.gold-29 and p.v.d.floor==1,"船票或灯鱼结算错误")
	legible(Stories[16][0],18)
	legible(Echoes[16][1])
	# 不足额且恰好致死的专用样本，不能让禁用项透露结果。
	p.v.load_data(event)
	p.v.d.hp=7
	p.v.d.gold=28
	p.v._event_page(16)
	await frame("05_blocked")
	legible("失去7生命 · 暂不可选")
	legible("付29邮贝 · 暂不可选")
	check(p.hits.filter(func(h):return h[1]=="choose").map(func(h):return h[2])==[2,3],"禁用选项仍能点或离开键失效")
	click("choose",3)
	await frame()
	check(p.v.d.stage=="map" and not p.v.d.light and not p.v.info().has("shore_line"),"离开误触发灯鱼")

func craft(id:int):
	await load_chart(id)
	click("choose",samples[id][1])
	await frame()
	if not check(p.v.info().get("event_id")==id,"未进入改牌奇遇"):return
	var kind="upgrade" if id==0 else "erase"
	var before=p.v.save_data()
	await hover_options(id,kind+"_offer")
	for commit in [false,true]:
		click("choose",0)
		await frame()
		click("inspect",0)
		await frame("" if commit else kind+"_preview")
		check(p.overlay_index==0 and p.v.d.journal==before.journal and not words().contains(Echoes[id][0]),"选牌前泄露或提前结算")
		click("choose",0 if commit else p.v.info().options.size()-1)
		await frame(kind+"_after" if commit else "")
		if not commit:check(p.v.save_data()==before,"取消选牌未恢复")
	legible(Echoes[id][0])
	legible(p.v.info().get("shore_effect",""),18)
	check(p.v.load_data(before),"恢复同档失败")
	await frame()
	click("choose",1)
	await frame(kind+"_reward")
	check(p.v.info().kind==("relic" if id==0 else "card") and words().contains(Echoes[id][1]),"选牌或信物页缺少回音")
	legible(Echoes[id][1])

func all_sizes():
	# 只校验排版，统一放到第一站，逐场从足额、可疗伤的同档选三个分支。
	var minima={"正文":999,"按钮":999,"回音":999,"收讫":999}
	for id in Stories.size():
		spot="奇遇 "+str(id)
		p.v.load_data(samples[16][0])
		p.v.d.hp=26
		p.v.d.gold=120
		p.v.d.light=id in [17,18]
		var node=p.v.d.rows[0][1]
		node.event=id
		node.desc=Voyage.shore_hint(0,id)
		p.v._map_page()
		if not check(p.v.act("voy_node",1),"排版样本进站失败"):return
		await frame()
		var start=p.v.save_data()
		legible(start.page.text,20)
		minima["正文"]=mini(minima["正文"],p.sizes.get(start.page.text,0))
		check(words().contains(start.page.text.replace("\n","")),"正文被截断")
		for o in start.page.options:
			legible(o.label,22)
			minima["按钮"]=mini(minima["按钮"],p.sizes.get(o.label,0))
			if o.desc!="":legible(o.desc,22)
		for i in 3:
			spot="回音 %d / %d"%[id,i]
			if not check(p.v.load_data(start) and p.v.act("voy_event",i),"无法选择"):return
			if p.v.d.stage=="deckpick":p.v.act("voy_deck",p.v.info().options.front().arg)
			await frame()
			var line=Echoes[id][i]
			legible(line,22)
			minima["回音"]=mini(minima["回音"],p.sizes.get(line,0))
			var effect=p.v.info().get("shore_effect","")
			if effect!="":
				legible(effect,18)
				minima["收讫"]=mini(minima["收讫"],p.sizes.get(effect,0))
	print(prefix,"全部 60 场、180 条最小字号 ",minima,"，缩放 ",p.zoom)

func shop():
	await load_chart(-1)
	click("choose",samples[-1][1])
	await frame("shop")
	var before=p.v.save_data()
	check(p.v.info().kind=="shop" and words().contains("邮贝"),"商店价签不可见")
	click("card_detail")
	await frame("shop_card")
	check(p.modal=="card","商店卡牌预览打不开")
	await escape()
	check(p.modal=="" and p.v.save_data()==before,"退出商店预览误购买")
	click("choose",p.v.info().options.size()-1)
	await frame()
	check(p.v.d.stage=="map" and p.v.d.gold==before.gold,"离开商店扣费")

func office():
	var before=p.v.save_data()
	await escape()
	click("office",2)
	await frame("office_closed")
	for step in 4:
		var visible=step%2==1
		check(p.modal=="office" and p.office_tab==2 and p.read_hints==visible and words().contains("拓片晾在窗下")==visible,"回信提示收放错误")
		for word in ["三封信，各盖","救一回灯鱼","三场","覆海","第五档","真结局","第四封","夜班放映室","终幕"]:
			check(not words().contains(word),"信箱提前泄露 "+word)
		legible("收好拓片" if visible else "拓下小字")
		if step==3:break
		click("read_hints")
		await frame()
	await frame("office_open")
	await escape()
	click("office",2)
	await frame()
	check(not p.read_hints and words().contains("拓下小字") and not words().contains("救一回灯鱼"),"重新打开仍剧透")
	await escape()
	await escape()
	check(p.modal=="" and p.v.save_data()==before,"办公室返回改变航程")

func run():
	var args=OS.get_cmdline_user_args()
	if args.size() and not args[0].begins_with("--"):target=args[0]
	if target!="":check(DirAccess.make_dir_recursive_absolute(target)==OK,"不能创建校样目录")
	check(DisplayServer.get_name()!="headless","请用真实渲染运行")
	gather()
	if errors:
		quit(1)
		return
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	p=Post.new()
	vp.add_child(p)
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.screen="run"
	p.crew=0
	for label in SIZES:
		device=label
		var dim=SIZES[label]
		vp.size=dim
		p.size=dim
		prefix=label+"_"
		await lamp()
		for id in [0,1]:await craft(id)
		await shop()
		await office()
		if "--all" in args:await all_sizes()
	vp.queue_free()
	await process_frame
	print("奇遇实机 ",frames," 帧，最小抽查字号 ",smallest,"，",checks," 项核对，",errors," 项失败")
	quit(int(errors>0))
