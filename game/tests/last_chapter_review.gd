extends SceneTree
## 展示跳关，不代表完整通关。定位至刚盖第三枚邮戳和胜后收据，存档只在内存。
## 三条进门路线和三种休息选择均按实际控件走。正文、画面、点击不依赖真实用户档。
## godot --path game --audio-driver Dummy --script res://tests/last_chapter_review.gd -- <绝对目录>
const Page=preload("res://scripts/last_chapter_page.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Fourth=preload("res://scripts/fourth.gd")
const Last=preload("res://scripts/last_letter.gd")
const Tide=preload("res://scripts/tide_archive.gd")
const SIZES=[Vector2i(1920,1080),Vector2i(2560,1440)]

class Desk extends "res://scripts/main.gd":
	var draft=false
	var lines=[]
	var paragraph=""
	var missing={}
	var stage_seen=""
	var lane=-1
	var text_frame=Rect2()
	func _read(path):return {"muted":true} if path==SETTINGS else {}
	func _write(_path,_value):return true
	func _erase_backup():pass
	func enter_stage():
		if draft and v.d.stage=="battle":return
		super.enter_stage()
	func _draw():
		lines.clear()
		paragraph=""
		stage_seen=""
		lane=-1
		super._draw()
	func picture(r:Rect2,tag:String,index:int=0,cols:int=1,rows:int=1,fit=false,pad:float=0,tint:Color=Color.WHITE,anchor:Vector2=Vector2(.5,.5)):
		if tag in Page.SUBJECTS:
			stage_seen=tag
			lane=index
			if draft:
				shade(r,Color("b7bdbd"),Color("625e59"))
				return
		super.picture(r,tag,index,cols,rows,fit,pad,tint,anchor)
	func measure(face:Font,box:Rect2,content:String,fs:float):
		if screen!="run" or v.d.get("page",{}).get("kind")!="fourth" or modal!="":return
		for ch in content:
			var cp=ch.unicode_at(0)
			if cp>127 and not face.has_char(cp) and not font.has_char(cp):missing[ch]=true
		var width=face.get_string_size(content,HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(fs)).x
		var size=floori(fs*minf(1.,box.size.x/maxf(width,1.)))
		lines.append({"box":box,"text":content,"px":size,"para":text_frame})
	func _typeset(face:Font,r:Rect2,content:String,fs:float,color:Color,align:int):
		measure(face,r,content,fs)
		super._typeset(face,r,content,fs,color,align)
	func txt(r:Rect2,content:String,fs:float,color:Color,align:int=1,bold:bool=false):
		if not bold:measure(font,r,content,fs)
		super.txt(r,content,fs,color,align,bold)
	func wrap(r:Rect2,content:String,fs:float,color:Color,align:int=0,bold:bool=false):
		text_frame=r
		paragraph=content
		super.wrap(r,content,fs,color,align,bold)
		text_frame=Rect2()

var vp:SubViewport
var p:Desk
var spot=""
var directory=""
var entrance_only=false
var tests=0
var errors=0
var saved=0
var smallest=128
var smallest_sign=128
var frames={}

func _initialize():call_deferred("run")

func check(ok:bool,reason:String)->bool:
	tests+=1
	if not ok:
		errors+=1
		if errors<=14:printerr("FAIL ",spot," ",reason)
	return ok

func key(code:int):
	var event=InputEventKey.new()
	event.keycode=code
	for down in [true,false]:
		event.pressed=down
		vp.push_input(event,true)

func pick(i:int):
	for hit in p.hits:
		if hit[1]!="choose" or hit[2]!=i:continue
		var event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=hit[0].get_center()*p.zoom+p.offset
		for down in [true,false]:
			event.pressed=down
			vp.push_input(event,true)
		return
	check(false,"没有选项 "+str(i))

func frame():
	var original=p.v.save_data()
	p.t+=.4
	p.queue_redraw()
	await RenderingServer.frame_post_draw
	check(p.v.d==original,"阅读改变航程")

func proof(step:int,file:String):
	spot="%d_%s"%[vp.size.y,file]
	await frame()
	var info=p.v.info()
	if not check(info.get("kind")=="fourth" and info.get("step")==step,"页面与预期不符"):return
	var restored=Voyage.new()
	check(restored.load_data(p.v.save_data()) and restored.info()==info,"存档续读丢失本页")
	var all=Rect2(0,0,p.w,p.h)
	check(p.stage_seen==["huaihua","belowstairs","knock","stillmorning"][step],"叙事画面错页")
	check(p.lane==(p.v.d.path[0] if step==1 else 0),"选路与画面不符")
	check(info.text==p.paragraph and p.lines.any(func(line):return line.text==info.title),"标题或正文漏印")
	var drawn=""
	for entry in p.lines:
		if entry.para.has_area():
			drawn+=entry.text
			smallest=mini(smallest,entry.px)
			check(entry.px>=22 and entry.para.grow(5.).encloses(entry.box),"正文出框或过小 "+entry.text)
		if entry.box.position.x>=Page.SIGN.position.x and entry.box.position.y>=Page.SIGN.position.y:
			smallest_sign=mini(smallest_sign,entry.px)
			check(entry.px>=19,"选项过小 "+entry.text)
	check(drawn==info.text.replace("\n",""),"正文被截断")
	for i in info.options.size():
		var opt=info.options[i]
		check(p.lines.any(func(line):return line.text==opt.label),"选项漏印 "+opt.label)
		check(opt.desc.is_empty() or p.lines.any(func(line):return line.text==opt.desc),"说明漏印 "+opt.desc)
		check(p.hits.any(func(hit):return hit[1]=="choose" and hit[2]==i)==opt.enabled,"选项可用性不符")
	for i in p.hits.size():
		var hit=p.hits[i]
		check(all.encloses(hit[0]),"热区出界")
		check(p.at(hit[0].get_center()*p.zoom+p.offset)==hit,"点击被挡")
		for j in i:check(not hit[0].intersects(p.hits[j][0]),"按钮交叠")
	var image=vp.get_texture().get_image()
	if not check(image and image.get_size()==vp.size,"视口尺寸错误"):return
	if not p.draft:
		# 比对整张叙事窗，标题、按钮不得混进指纹。三条路和战后归来各有独立画稿。
		var panel=Rect2i(Vector2i(p.offset+Vector2(80,118)*p.zoom),Vector2i(Vector2(1440,404)*p.zoom))
		var img=image.get_region(panel)
		img.resize(44,16,Image.INTERPOLATE_BILINEAR)
		var key="%d_%d_%d"%[vp.size.y,step,p.lane]
		for name in frames:
			if not name.begins_with(str(vp.size.y)+"_") or name==key:continue
			var diff=0
			for x in 44:
				for y in 16:
					var delta=img.get_pixel(x,y)-frames[name].get_pixel(x,y)
					if absf(delta.r)+absf(delta.g)+absf(delta.b)>.18:diff+=1
			check(diff>166,"第四章叙事复用 "+name+" / "+key)
		frames[key]=img
		if step==2:
			var eye=image.get_pixelv(Vector2i(p.offset+Vector2(.70*p.w,78+.436*p.w*761./2066.)*p.zoom))
			check(eye.r>eye.b+.05,"铜兽右眼丢失或遮盖")
	if not directory.is_empty() and check(image.save_png(directory.path_join(spot+".png"))==OK,"截图失败"):saved+=1

func begin(route:int,res:int):
	p.release_pointer()
	p._modal_stack.clear()
	p._motion=res==0
	p.modal=""
	p.screen="run"
	p.overlay_index=-1
	p._until=0.
	p._transition=-1.
	p.crew=(route+res)%4
	p.difficulty=5
	p.v.start(p.crew,5,4200+route)
	p.v.d.history=[0,2,4]
	p.v.d.keepers=[11,12,13,14,15,16]
	p.v.d.talent=0
	p.v.d.awakening=0
	p.v.d.letters=Tide.STAMPS.duplicate()
	p.v.d.hp=17
	p.v._fourth()

func disabled_review(res:int):
	# 全部升过且恰够六张牌的展示牌组。此时只能小睡。
	begin(0,res)
	p.v.d.deck=p.v.d.deck.slice(0,6).map(func(id):return id.trim_suffix("+")+"+")
	await frame()
	key(KEY_1)
	key(KEY_ENTER)
	await frame()
	var before=p.v.save_data()
	for i in [1,2]:
		check(not p.hits.any(func(h):return h[1]=="choose" and h[2]==i),"禁用项仍可点击")
		key(KEY_1+i)
		check(p.overlay_index==-1,"禁用项仍可预选")
	key(KEY_UP)
	check(p.overlay_index==0,"未绕开禁用项")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	check(p.modal=="pause" and p.v.d==before,"撤选后第二次 Esc 未返回菜单")
	await frame()
	key(KEY_ESCAPE)
	check(p.modal=="" and p.v.d==before,"返回后休整内容改变")

func route_review(route:int,res:int):
	begin(route,res)
	var d=p.v.d
	if route==0:
		await proof(0,"0_arrival")
		check(d.map_id==6 and d.chapter==4 and Last.ARRIVAL in d.page.text,"登岸文字")
		var before=p.v.save_data()
		key(KEY_LEFT)
		check(p.overlay_index==2,"向左回到末项")
		key(KEY_RIGHT)
		check(p.overlay_index==0,"向右绕回")
		key(KEY_ESCAPE)
		key(KEY_ENTER)
		check(p.overlay_index==-1 and p.modal=="" and d==before,"撤选未生效")
	else:await frame()
	if res==0:pick(route)
	else:
		key(KEY_1+route)
		check(p.overlay_index==route,"数字键预选错误")
		key(KEY_ENTER)
	await proof(1,"1_way%d"%route)
	if not check(Last.WAY[route] in d.page.text and Last.REST in d.page.text,"沿途分支错误"):return
	var hp=d.hp
	var cards=d.deck.size()
	var before=p.v.save_data()
	if res==0:pick(route)
	else:
		key(KEY_1+route)
		key(KEY_SPACE)
	if route>0:
		if not check(d.stage=="deckpick","休整没有转入选牌"):return
		await frame()
		key(KEY_ESCAPE)
		await frame()
		check(d.page==before.page and d.deck==before.deck and d.hp==hp,"取消改写航程")
		pick(route)
		await frame()
		key(KEY_1)
		key(KEY_ENTER)
	else:check(d.hp>hp,"休息未恢复生命")
	if route==1:check(d.upgrades==1 and d.deck.size()==cards,"升级张数")
	if route==2:check(d.erasures==1 and d.deck.size()==cards-1,"移除张数")
	check(d.page.get("step")==2 and Last.BEAST in d.page.text,"未见印")
	if route==0 and not entrance_only:
		await proof(2,"2_beast")
		if res==0:pick(0)
		else:key(KEY_ENTER)
		if not check(d.stage=="battle" and d.page.enemy==112,"叩门未进入押日兽战斗"):return
		# 这里只跳转到胜后画面，实战结算另验。
		Fourth.won(p.v)
		await proof(3,"3_receipt")
		check(Last.WON in d.page.text,"印底结语")
		if res==0:pick(0)
		else:key(KEY_ENTER)
		check(d.stage=="ending" and d.page.won,"扶稳手后没有接回结局")

func run():
	if DisplayServer.get_name()=="headless":
		printerr("须在图形环境运行")
		quit(1)
		return
	var args=OS.get_cmdline_user_args()
	entrance_only="--entrance" in args
	if args:
		directory=args[0]
		DirAccess.make_dir_recursive_absolute(directory)
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.size=SIZES[0]
	root.add_child(vp)
	p=Desk.new()
	p.draft="--draft" in args
	vp.add_child(p)
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.t=4.
	if not p.draft:
		for id in Page.SUBJECTS:check(p._tex(id)!=null,"第四章缺图 "+id)
		if not entrance_only:check(p._tex("dayseal")!=null,"缺图 dayseal")
	if errors==0 and check(p.v.has_method("_fourth"),"航程接口缺失"):
		for res in SIZES.size():
			vp.size=SIZES[res]
			p.size=vp.size
			p.set_typeface(res==1)
			await process_frame
			for route in 3:await route_review(route,res)
			await disabled_review(res)
		if not p.draft and not entrance_only:check(frames.size()==12,"六幅原画在两档分辨率未全部抵达")
		check(p.missing.is_empty(),"缺字 "+"".join(p.missing.keys()))
	print("第四章", "（灰版）" if p.draft else ""," ",saved," 张，正文 ",smallest,"，签条 ",smallest_sign)
	vp.queue_free()
	await process_frame
	print(tests," 项核对，",errors," 项失败")
	quit(int(errors>0))
