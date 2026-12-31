extends SceneTree
## 先用固定种子及出牌策略实走本次平潮首章直到第一次获胜，再定位 18 个战后场景展示四件信物。
## 后一组直接指定待选顺序，使用真实首胜登记，不代表航程掉率。
## 导航、详情、确认及领取均经真实输入。测试档只存在内存，不读写用户档案。
## godot --path game --audio-driver Dummy --script res://tests/keeper_stage_review.gd -- <绝对目录>
const Stage=preload("res://scripts/keeper_stage.gd")
const Words=preload("res://scripts/keeper_afterword.gd")
const Last=preload("res://scripts/last_letter.gd")
const Rules=preload("res://scripts/foundation.gd")
const Gifts=preload("res://scripts/keeper_gifts.gd")
const Tide=preload("res://scripts/tide_archive.gd")
const Relics=preload("res://scripts/reliquary.gd")
const Pilot=preload("res://tests/courier_reader.gd")
const DEPARTURE=10082
const DESKS=[Vector2i(1920,1080),Vector2i(2560,1440)]

class Plates extends "res://scripts/relic_portraits.gd":
	var portrait=-1
	var emblems={}
	func afterword(host,r:Rect2,boss:int)->bool:
		var ok=super.afterword(host,r,boss)
		if ok and r==Stage.PORTRAIT:portrait=boss
		return ok
	func round_plate(host,c:Vector2,r:float,id:int)->bool:
		var ok=super.round_plate(host,c,r,id)
		if ok and Gifts.valid(id):emblems[id]=c
		return ok

class Desk extends "res://scripts/main.gd":
	var labels=[]
	var missing={}
	var copy=[]
	var detail=[]
	var cover=-1
	var bounds=Rect2()
	func _read(path):return {"muted":true} if path==SETTINGS else {}
	func _write(_path,_value):return true
	func _erase_backup():pass
	func _draw():
		labels.clear()
		copy.clear()
		detail.clear()
		cover=-1
		relic_plates.portrait=-1
		relic_plates.emblems.clear()
		super._draw()
	func relic_art(r:Rect2,id:int):
		if modal=="relic_detail" and not _help_layer:cover=id
		super.relic_art(r,id)
	func print_line(face:Font,r:Rect2,text:String,fs:float):
		var px=maxi(1,roundi(fs))
		var w=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		if w>r.size.x:
			px=maxi(1,floori(px*r.size.x/w))
			w=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		for ch in text:
			var code=ch.unicode_at(0)
			if code>127 and not face.has_char(code) and not font.has_char(code):missing[ch]=1
		labels.append({"line":text,"box":r,"px":px,"width":w,"parent":bounds})
	func _typeset(face:Font,r:Rect2,text:String,fs:float,color:Color,align:int):
		print_line(face,r,text,fs)
		super._typeset(face,r,text,fs,color,align)
	func txt(r:Rect2,text:String,fs:float,color:Color,align:int=1,bold:bool=false):
		if text!="" and not bold:print_line(font,r,text,fs)
		if modal=="relic_detail" and not _help_layer:detail.append(text)
		super.txt(r,text,fs,color,align,bold)
	# Both plain paragraphs and tinted item text pass through this layout.
	func wrap_terms(r:Rect2,text:String,fs:float,color:Color,align:int,bold:bool,terms):
		copy.append(text)
		if modal=="relic_detail" and not _help_layer:detail.append(text)
		bounds=r
		super.wrap_terms(r,text,fs,color,align,bold,terms)
		bounds=Rect2()

var p:Desk
var vp:SubViewport
var out=""
var spot=""
var tests=0
var errors=0
var prints=0
var least=999
var seen={}
var inspected={}

func _initialize():call_deferred("run")

func check(ok:bool,why:String)->bool:
	tests+=1
	if not ok:
		errors+=1
		if errors<=18:printerr("FAIL ",spot," ",why)
	return ok

func key(code:int):
	var e=InputEventKey.new()
	e.keycode=code
	for down in [true,false]:
		e.pressed=down
		vp.push_input(e,true)

func at(action:String,arg:int)->Vector2:
	for h in p.hits:
		if h[1]==action and h[2]==arg:return h[0].get_center()*p.zoom+p.offset
	return Vector2(-1,-1)

func click(action:String,arg:int):
	var point=at(action,arg)
	if not check(point.x>=0,"没有按钮 "+action+" "+str(arg)):return
	var e=InputEventMouseButton.new()
	e.position=point
	e.button_index=MOUSE_BUTTON_LEFT
	for down in [true,false]:
		e.pressed=down
		vp.push_input(e,true)

func frame(save=false,suffix=""):
	var original=p.v.save_data()
	p.t+=.33
	p.queue_redraw()
	await RenderingServer.frame_post_draw
	check(p.v.d==original,"阅读改变航程")
	if not save:return
	var image=vp.get_texture().get_image()
	if not check(image!=null and image.get_size()==vp.size,"视口未绘制"):return
	var art=Rect2i(Vector2i(p.offset+Stage.PORTRAIT.position*p.zoom),Vector2i(Stage.PORTRAIT.size*p.zoom))
	var thumb=image.get_region(art)
	thumb.resize(32,40,Image.INTERPOLATE_BILINEAR)
	if suffix=="":
		var fingerprint=hash(thumb.get_data())
		check(not seen.has(fingerprint),"画像重复 "+str(seen.get(fingerprint,"")))
		var low=1.
		var high=0.
		for x in range(3,30,3):
			for y in range(3,38,3):
				var value=thumb.get_pixel(x,y).get_luminance()
				low=minf(low,value)
				high=maxf(high,value)
		check(high-low>.15,"画像空白")
		seen[fingerprint]=spot
	if not out.is_empty():
		if check(image.save_png(out.path_join(spot+suffix+".png"))==OK,"截图失败"):prints+=1

func present(order:int,res:int):
	var id=Rules.KEEPER_ORDER[order]
	var zone=floori(order/3.)
	var h=(order+res)%4
	p.release_pointer()
	p._modal_stack.clear()
	p._motion=res==0
	p._touch_mode=true
	p.screen="run"
	p.modal=""
	p.crew=h
	p.overlay_index=-1
	p._until=0.
	p._transition=-1.
	p.v.start(h,5,3701+id)
	var d=p.v.d
	d.map_id=zone
	d.chapter=1+floori(zone/2.)
	d.keepers[zone]=id
	d.letters=Tide.STAMPS.slice(0,d.chapter-1)
	d.queue=[["letter"]]
	p._record={"rank_clears":{str(h):4}}
	p._record_clear({"outcome":"win","enemy":id})
	check(p.modal=="receipt" and id in p._record.bosses,"展示档首胜未登记")
	p.close_overlay()
	p.v._relic_page("boss")
	var note=Words.page(id)
	check(d.page.get("enemy")==id and d.page.get("source")=="boss" and d.page.title==note.title and d.page.text==note.text,"守门人赠礼没有接上手记")
	check(d.page.get("bequest",false)==(d.chapter==3),"赠礼与下一程不符")
	check(d.page.options.size()==3 and d.page.options.all(func(o):return o.relic in Gifts.pool(id)),"赠礼不属于此守门人")
	# 两次各选3件，顺次错开一个位置，覆盖四件。其余内容保留实际赠礼页。
	var options=[]
	for i in 3:
		var relic=Gifts.pool(id)[res+i]
		var item=p.book.relic(relic)
		options.append(p.v._opt(item.name,item.text,"relic",relic,true,{"kind":"relic","relic":relic}))
	d.page.options=options
	return p.v.info()

func detail_matches(option:Dictionary):
	# 主场景和浮窗会在同一帧绘制。只接受顶层详情实际画出的图、规则及独立短篇。
	var clip="「"+Relics.fragment(option.relic)+"」"
	check(p.modal=="relic_detail" and p._relic_id==option.relic and p.cover==option.relic,"没有展开对应信物原图 "+str(option.relic))
	var origin="镇海  ·  "+p.book.enemy(Relics.keeper(option.relic)).name+"专属"
	check(origin in p.detail,"未标镇海或写错赠礼出处 "+str(option.relic))
	check(option.desc in p.detail and clip in p.detail and not p.labels.any(func(row):return "才可查阅" in row.line),"详情未显示本件正文 "+str(option.relic))

func first_receipt():
	spot="1080_first"
	p.screen="run"
	p.crew=1
	p.difficulty=1
	p._motion=false
	p._record={}
	p.v.start(1,1,DEPARTURE)
	var pilot=Pilot.new(1,"","plan")
	var boss=-1
	var pool=[]
	# 固定种子与公开选牌规则，取本次实际抽到的海域、泊位、手牌和守门人。
	# 每一战都从开局走到结算，中途不替换牌、生命、随机序列和战报。
	for step in 90:
		var d=p.v.d
		var page=p.v.info()
		if page.kind=="region":
			if not check(page.options.size()==1 and step==0,"开章应当只有一片指定海域"):return
		if d.stage!="battle":
			var pick=pilot.pick(d,page)
			if not check(not pick.is_empty() and p.v.act(pick.action,pick.arg),"首航停在 "+page.title):return
			continue
		if p.book.is_boss(page.enemy):
			boss=page.enemy
			pool=Gifts.pool(boss)
			if not check(d.floor+1==d.stations and boss in p.book.boss_pool(d.map_id),"守门人或站点不对"):return
			check(pool.size()==Gifts.COUNT and not pool.any(func(g):return p.relic_open(g)),"首胜前已打开密匣")
		p.fight.start(d,page.enemy,page.elite,page.battle_seed)
		pilot.embark(d)
		for turn in 420:
			var state=p.fight.view()
			if not state.outcome.is_empty():break
			var token="." if state.get("life_bar",{}).get("down",false) else pilot.move(p.fight,state)
			if not check(pilot.apply(p.fight,state,token),"首胜出牌 "+token):return
		if not check(p.fight.s.outcome=="win","首航落败，第%d站"%[d.floor+1]):return
		p._battle_result=p.fight.view()
		p._settle_battle()
		if boss>=0:break
	if not check(boss>=0 and p.modal=="receipt" and p._record.get("bosses",[])==[boss] and p.v.info().kind=="card","初胜登记"):return
	print("首胜 ",DEPARTURE," ",p.v.region(p.v.d.map_id).name," ",p.book.enemy(boss).name," 余血 ",p.v.d.hp)
	await frame()
	key(KEY_ESCAPE)
	await frame()
	p.act("choose",1)
	await frame()
	var original=p.v.save_data()
	if not check(original.page.get("enemy")==boss and original.page.kind=="relic","首胜没有接入赠礼"):return
	var opts=original.page.options
	var offered=opts.map(func(o):return o.relic)
	for mode in 3:
		if mode>0:
			p.act("home")
			await frame()
			# 最后一遍仅有导入的航程，本地档案并没有这位首领的首胜。
			if mode==2:p._record={}
			p.act("resume")
			await frame()
			if not check(p.screen=="run" and p.v.d==original,"重读赠礼丢失选项"):return
		for id in pool:
			check(p.library._relic_visible(p,id)==(mode<2 or id in offered),"错误放行或封锁 "+str(id))
		for i in 3:
			click("relic_detail",opts[i].relic)
			await frame(i==0,["_earned","_resume","_import"][mode])
			detail_matches(opts[i])
			key(KEY_ESCAPE)
			await frame()
			check(p.v.d==original,"打开详情改动领取记录")
	click("inspect",0)
	await frame()
	click("choose",0)
	await frame()
	check(p.v.info().kind=="letter" and p.v.d.relics.back()==offered[0],"领取后没有接上开信")
	for id in pool:
		check(not p.relic_open(id) and p.library._relic_visible(p,id)==(id==offered[0]),"领取后泄露同组其他礼物")

func proof(info:Dictionary):
	var all=Rect2(0,0,p.w,p.h)
	for i in p.hits.size():
		var hit=p.hits[i]
		check(all.encloses(hit[0]),"热区出界 "+str(hit))
		var pick=p.at(hit[0].get_center()*p.zoom+p.offset)
		check(pick and pick[1]==hit[1] and pick[2]==hit[2],"按钮遮挡 "+str(hit))
		for j in i:check(not hit[0].intersects(p.hits[j][0]),"热区交叠")
	check(info.text in p.copy and p.labels.any(func(d):return d.line==info.title),"标题或故事缺失")
	check(p.relic_plates.portrait==info.enemy,"没有画出对应守门人")
	check(p.labels.any(func(d):return "带往下一程" in d.line)==info.bequest,"末章语气")
	for i in 3:
		var item=info.options[i]
		check(at("inspect",i).x>0 and at("relic_detail",item.relic).x>0,"无法选中或查阅")
		var emblem=p.relic_plates.emblems.get(item.relic,Vector2(-1,-1))
		var target=p.at(emblem*p.zoom+p.offset)
		check(target and target[1]=="relic_detail" and target[2]==item.relic,"图标缺失或不在对应选项内 "+str(item.relic))
		check(item.desc in p.copy and p.labels.any(func(d):return d.line==item.label),"信物内容有误")
	for ln in p.labels:
		if not ln.parent.has_area():continue
		least=mini(least,ln.px)
		check(ln.width<=ln.box.size.x+1. and ln.px>=19,"正文字太小 "+ln.line)
		check(ln.parent.grow(3.).encloses(ln.box),"文字出框 "+ln.line)
		check(not Stage.PORTRAIT.intersects(ln.box),"文字遮住画像")

func example(order:int,res:int):
	spot="%d_%03d"%[vp.size.y,Rules.KEEPER_ORDER[order]]
	var info=present(order,res)
	var snapshot=p.v.save_data()
	await frame(order==0,"_ready")
	check(not p.hits.any(func(hit):return hit[1]=="choose"),"未选中就能收下")
	var chosen=(order+res)%3
	var option=info.options[chosen]
	if res==0:click("inspect",chosen)
	else:key(KEY_1+chosen)
	await frame(true)
	proof(info)
	check(p.overlay_index==chosen and at("choose",chosen).x>0,"选中状态")
	for i in 3:
		var item=info.options[i]
		if i==chosen and res==1:key(KEY_I)
		elif i!=chosen:
			var pos=p.relic_plates.emblems[item.relic]*p.zoom+p.offset
			var press=InputEventMouseButton.new()
			press.position=pos
			press.button_index=MOUSE_BUTTON_LEFT
			for down in [true,false]:
				press.pressed=down
				vp.push_input(press,true)
		else:click("relic_detail",item.relic)
		await frame(order==0 and i==chosen,"_detail")
		detail_matches(item)
		inspected[item.relic]=true
		key(KEY_ESCAPE)
		await frame()
		check(p.modal=="" and p.overlay_index==chosen and p.v.d==snapshot,"返回详情丢选择或改奖励")
	if order==0:
		key(KEY_ESCAPE)
		await frame()
		check(p.modal=="" and p.overlay_index<0,"Esc 无法撤选")
		key(KEY_UP)
		await frame()
		check(p.overlay_index==2,"向上回绕")
		key(KEY_DOWN)
		await frame()
		check(p.overlay_index==0,"向下回绕")
		key(KEY_1+chosen)
		await frame()
		check(p.overlay_index==chosen and p.v.d==snapshot,"重复选择结算")
	var quote=p.v.region(p.v.d.map_id).quote
	if res==0:click("choose",chosen)
	else:key(KEY_ENTER)
	await frame()
	check(p.v.d.relics==[option.relic],"多收或错收信物")
	check(p.v.info().kind=="letter" and quote in p.v.info().text,"没有接回守门人的开信动作")

func validate():
	var titles=[]
	check(Words.NOTES.size()==18 and Last.WAY.size()==3,"篇数")
	for id in Rules.KEEPER_ORDER:
		var info=Words.page(id)
		check(not info.is_empty() and info.title not in titles,"缺篇或同题")
		titles.append(info.title)
		check(info.text.length() in range(35,73),"篇幅 "+str(id))
		for word in ["真结局","隐藏","第四章","下一局","奖励","测试","档位"]:check(not word in info.text,"泄露 "+word)
	for prose in Last.WAY+[Last.ARRIVAL,Last.REST,Last.BEAST,Last.LOST,Last.WON]:
		check(prose.length() in range(35,73),"篇幅 "+prose)

func run():
	validate()
	if DisplayServer.get_name()!="headless":
		var args=OS.get_cmdline_user_args()
		if args:
			out=args[0]
			DirAccess.make_dir_recursive_absolute(out)
		vp=SubViewport.new()
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		vp.size=DESKS[0]
		root.add_child(vp)
		p=Desk.new()
		p.relic_plates=Plates.new()
		vp.add_child(p)
		p.set_process(false)
		p.set_anchors_preset(Control.PRESET_TOP_LEFT)
		p.t=4.
		if check(p.relic_plates.has_method("afterword"),"画像接口缺失"):
			var count=1 if "--short" in args else Rules.KEEPER_ORDER.size()
			for res in DESKS.size():
				seen.clear()
				vp.size=DESKS[res]
				p.size=vp.size
				p.set_typeface(res==1)
				await process_frame
				if res==0:await first_receipt()
				for i in count:await example(i,res)
				check(seen.size()==count,"画像未覆盖")
			check(inspected.size()==count*Gifts.COUNT,"信物未覆盖")
		check(p.missing.is_empty(),"缺字 "+"".join(p.missing.keys()))
		vp.queue_free()
		await process_frame
		print("校样 ",prints," 张，正文最小字号 ",least)
	print("守门人手记 ",tests," 项核对，",errors," 项失败")
	quit(int(errors>0))
