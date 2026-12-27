extends SceneTree
## 旧版残存的泊位与首胜收条只为展示。支线从新航程实走，所有存取仅用内存。
const Mist=preload("res://scripts/mist_chart.gd")
const Slots=preload("res://scripts/save_slots.gd")
const Gifts=preload("res://scripts/reliquary.gd").Gifts
const Words=preload("res://scripts/foundation.gd")
const Coast=preload("res://scripts/shore_return.gd")
const Pilot=preload("res://tests/voyage_pilot.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/fight.gd")
const VOYAGES=[9,1,4,20]

class Reader extends "res://scripts/main.gd":
	var copy=""
	var figures=[]
	var remembers=[]
	var moons=0
	func _tex(key:String):
		var image=super._tex(key)
		if image!=null and key.ends_with("_story") and not _help_layer:remembers.append(key)
		return image
	func _read(path):return {"muted":true} if path==SETTINGS else {}
	var ledger={}
	func _write(path,data):
		if path==SETTINGS:ledger=data.duplicate(true)
		return true
	func _erase_backup():pass
	func _draw():
		copy=""
		figures.clear()
		remembers.clear()
		moons=0
		super._draw()
	func txt(r:Rect2,text:String,fs:float,color:Color,align:int=1,bold:bool=false):
		if not _help_layer:copy+=text
		super.txt(r,text,fs,color,align,bold)
	func brush(r:Rect2,text:String,fs:float,color:Color,align:int=1):
		if not _help_layer:copy+=text
		if text=="月" and not _help_layer:moons+=1
		super.brush(r,text,fs,color,align)
	func enemy_art(r:Rect2,id:int,ink=null):
		if not _help_layer:figures.append(id)
		super.enemy_art(r,id,ink)

var p:Reader
var vp:SubViewport
var output=""
var checks=0
var failures=0
var visited=[]

func _initialize():
	call_deferred("run")

func check(ok:bool,where:String)->bool:
	checks+=1
	if ok:return true
	failures+=1
	if failures<=15:printerr("FAIL ",where)
	return false

func frame(photo:String=""):
	p._process(.4)
	await RenderingServer.frame_post_draw
	if not photo.is_empty() and not output.is_empty():
		var img=vp.get_texture().get_image()
		check(img.get_size()==vp.size and img.save_png(output.path_join(photo+".png"))==OK,photo)

func keeper_page(open:bool,zone:int):
	var heroes=p.book.boss_pool(zone)
	var first=heroes[0]
	p._record={}
	if open:p.Registry.award(p._record,0,zone,first)
	p.cat_page=zone
	await frame(("first_win" if open else "unknown") if zone==0 else "")
	for id in heroes:
		var foe=p.book.enemy(id)
		check(id in p.figures and foe.name in p.copy,"守门人姓名 "+str(id))
		var show=open and id==first
		for field in ["skill","counter","phase2"]:
			if not foe[field].is_empty():
				check((foe[field] in p.copy)==show,"首胜范围 "+str([zone,id,show,field]))
		if not show:check(foe.trait not in p.copy,"首胜前招式 "+str(id))
	if not open:
		p.act("office",1)
		await frame()
		p.act("office_sea",zone)
		await frame("office" if zone==0 else "")
		for id in heroes:
			check(id in p.figures and p.book.enemy(id).trait not in p.copy,"邮局未解封 "+str(id))
		p.close_overlay()

func catalogue():
	p.screen="archive"
	p.cat_tab=2
	for zone in 6:
		await keeper_page(false,zone)
		await keeper_page(true,zone)
	p._record={}
	for page in range(6,20):
		p.cat_page=page
		await frame("elites" if page==6 else "")
		check(p.figures.size()==3,"生灵图鉴页 "+str(page))
		for id in p.figures:
			var foe=p.book.enemy(id)
			check(foe.name in p.copy and foe.trait in p.copy,"原有敌招被误遮 "+str(id))
	p.cat_tab=1
	p.cat_page=floori((Gifts.LIMIT-1)/float(p.library.relic_page_size(p)))
	check(p.library._catalog_relics(p)==range(Gifts.LIMIT),"奇遇信物不留空位")
	if Words.RELICS>Gifts.LIMIT:
		var first=Gifts.LIMIT
		var last=Words.RELICS-1
		p._record={"shore_gifts":[last,first,last]}
		check(p.library._catalog_relics(p)==range(Gifts.LIMIT)+[first,last],"奇遇实收去重")
		await frame("collection")
		for id in range(first,Words.RELICS):
			var held=id in [first,last]
			check((p.book.relic(id).name in p.copy)==held and p.library._relic_visible(p,id)==held,"只给已收到的奇遇信物留位置 "+str(id))
		p.act("relic_detail",last)
		await frame("shore_gift")
		check("奇遇" in p.copy and p.book.relic(last).text in p.copy and "守门人" not in p.copy,"奇遇误认作首胜信物")
		p.close_overlay()
		p.act("relic_detail",first+1)
		await frame()
		check("还没收到" in p.copy and "守门人" not in p.copy and p.book.relic(first+1).name not in p.copy,"旧点击记录显示了未收下的奇遇信物")
		p.close_overlay()
	p._record={}

func summary(kind:String):
	var entry=Slots._entry(p,{},{"voyage":p.v,"seconds":12,"fight":p.fight},false)
	check(entry.title==kind and "抢先" not in p.slots.desk._event(entry),"读档摘要 "+kind)

# 在当前海图上优先靠普通奇遇。只按可见图标挑路，出牌和其他站用固定的公开规则。
static func sail(serial:int,hero:int,earlier:Array):
	var v=Voyage.new()
	var pilot=Pilot.new(hero,"","plan")
	v.start(hero,1,serial)
	for step in 185:
		var d=v.d
		var page=v.info()
		if d.stage=="ending":return null
		if d.stage=="battle":
			var f=Fight.new()
			f.start(d,page.enemy,page.elite,page.battle_seed)
			pilot.embark(d)
			for tick in 420:
				var state=f.view()
				if state.outcome!="":break
				if not pilot.apply(f,state,pilot.move(f,state)):return null
			if f.s.outcome!="win" or not v.finish_battle(f.view()):return null
			continue
		var pick={}
		if page.kind=="event" and Coast.is_page(page.event_id):
			var n=Coast.choices(d).size()
			if n==2:return v
			earlier.append(v.save_data())
			pick=page.options[(hero+n)%3]
		elif d.stage=="map" and Coast.choices(d).size()<d.chapter:
			for opt in page.options:
				if opt.enabled and opt.kind=="event" and not opt.has("service"):
					pick=opt
					break
		if pick.is_empty():pick=pilot.pick(d,page)
		if pick.is_empty() or not v.act(pick.action,pick.arg):return null
	return null

func press(action:String,arg:int):
	for hit in p.hits:
		if hit[1]!=action or hit[2]!=arg:continue
		var pos=hit[0].get_center()*p.zoom+p.offset
		var mouse=InputEventMouseButton.new()
		mouse.position=pos
		mouse.button_index=MOUSE_BUTTON_LEFT
		for down in [true,false]:
			mouse.pressed=down
			vp.push_input(mouse,true)
		return
	check(false,"找不到按钮 "+action+" "+str(arg))

func episode(page:Dictionary):
	var id=page.event_id
	visited.append(id)
	check(p.remembers==["kite_story" if id<63 else "shore_story"],"缺少这一站的绘本 "+str(id))
	check(p.moons==(2 if id==61 else 0),"半张功课上的墨迹 "+str(id))
	check(page.text in p.copy,"奇遇正文没有完整显示 "+str(id))
	for i in 4:
		var options=p.hits.filter(func(h):return h[1]=="choose" and h[2]==i)
		if options.size()!=1:
			check(false,"选项数量不符 "+str([id,i]))
			continue
		var center=options[0][0].get_center()*p.zoom+p.offset
		check(p.at(center)==options[0] and page.options[i].label in p.copy,"奇遇选项被挡住 "+str([id,i]))

func earned():
	var collected=[]
	p._record={}
	for thread in 4:
		var serial=VOYAGES[thread]
		var earlier=[]
		var v=sail(serial,thread,earlier)
		if v==null or v.d.page.get("event_id")!=Coast.FIRST+3*thread+2:
			check(false,"支线没有走到第三次相遇 "+str(serial))
			continue
		check(earlier.size()==2,"前两次相逢缺页 "+str(serial))
		check(earlier.map(func(d):return d.chapter)==[1,2] and v.d.chapter==3,"三次相遇须分属三章 "+str(serial))
		for choice in earlier:
			var memory=Voyage.new()
			if not check(memory.load_data(choice),"前两次相逢不能重读 "+str(serial)):continue
			p._resume_world({"voyage":memory,"fight":Fight.new(),"seconds":0.})
			await frame("episode_%d"%choice.page.event_id)
			episode(choice.page)
		var prize=Coast.GIFT+thread
		var original=v.save_data()
		for branch in [2,0,1]:
			var trip=Voyage.new()
			if not trip.load_data(original):
				check(false,"未能重读待选奇遇 "+str(serial))
				break
			p._resume_world({"voyage":trip,"fight":Fight.new(),"seconds":0.})
			await frame("choice_%d"%prize if branch==1 else "")
			if branch==1:episode(trip.d.page)
			check(not p.relic_open(prize) and not p.library._relic_visible(p,prize),"靠岸前支线信物已开")
			check(trip.d.page.text in p.copy and p.book.relic(prize).text not in p.copy,"叙述不全或效果早于选择 "+str(serial))
			press("choose",branch)
			await frame("receipt_%d"%prize if branch==1 else "")
			check(trip.d.errand.picks.size()==3 and trip.d.errand.picks.back()==branch,"没有记录实际决定 "+str(serial))
			check(trip.d.page.shore_line in p.copy and Voyage.new().load_data(trip.save_data()),"落定后重读 "+str(serial))
			if branch==1:
				collected.append(prize)
				check(p.book.relic(prize).name in p.copy and prize in trip.d.relics,"收条上没有本次物件 "+str(prize))
				check(p.ledger.get("shore_gifts")==collected,"本机登记丢失 "+str(prize))
				# 只带航程到另一台机器。能读随身这一件，但本机的图鉴仍留给亲手接过的物件。
				var saved=p._record
				p._record={}
				check(p.library._relic_visible(p,prize) and not p.relic_open(prize),"跨设备读档遮住随身信物或改写了本机收藏")
				check(p.library._catalog_relics(p)==range(Coast.GIFT),"随身信物被当作本机入册记录")
				p._record=saved
			else:
				check(trip.d.relics==original.relics,"别的做法也收到信物")
			var key=p.book.thread_card(thread,thread)
			check(trip.d.deck==(original.deck+[key] if branch==0 else original.deck),"支线牌随决定归属 "+str(serial))
			if branch==0:check(p.book.card(key).name in p.copy,"漏抄支线牌名 "+str(serial))
			check(p.relic_open(prize)==(branch==1) and p.library._relic_visible(p,prize)==(branch==1),"选择与档案不符 "+str(prize))
			check(p._record.get("shore_gifts",[])==collected,"误收同组信物 "+str(prize))
		p.act("home")
		await frame()
		p.act("archive")
		await frame()
		p.act("tab",1)
		await frame()
		p.act("catalog_page",23)
		await frame("book_%d"%prize)
		check(p.library._catalog_relics(p)==range(Gifts.LIMIT)+collected,"图鉴页序 "+str(prize))
		for id in range(Coast.GIFT,Words.RELICS):
			check((id in collected)==(p.book.relic(id).name in p.copy),"入册页内容 "+str(id))
	check(collected.size()==4,"四件信物实收")

func previews():
	p.screen="run"
	p.v.start(0,1,111)
	var d=p.v.d
	check(d.stage=="region" and d.page.options.size()==1,"已定海域")
	summary("准备启航")
	p.act("choose",0)
	await frame()
	p.act("choose",0)
	await frame()
	if d.stage!="map":
		check(false,"未抵达海图 "+d.stage)
		return
	summary("航海图")
	var value=d.rng
	var found=p.panels.atlas.port_choice(p,0)
	check(found and p.modal=="port","按站号预览")
	await frame("next")
	check("回车启航" in p.copy and p.figures.is_empty(),"下一站通用提示")
	p.close_overlay()
	p.act("port",(d.rows.size()-1)*10)
	await frame("keeper")
	check("守门人" in p.copy and "还在前头" in p.copy and p.figures.is_empty(),"不能从远处直达守门人")
	var raw={"label":"抢先显示敌名","desc":"抢先显示招式","enemy":0,"formation":[0,1,2],"event":16,"bounty":8}
	for kind in ["fight","elite","event","camp","shop","chest","boss"]:
		for id in (Words.KEEPER_ORDER if kind=="boss" else [p.book.elite_pool(0)[0] if kind=="elite" else 0]):
			raw.kind=kind
			raw.enemy=id
			var previous=raw.duplicate(true)
			p.port_tip=raw
			var foe=p.book.enemy(id)
			await frame("old_"+kind if kind in ["fight","elite","event"] else "")
			check(Mist.NAMES[kind] in p.copy and p.figures.is_empty(),"靠岸前只看类别 "+str(id))
			check("抢先" not in p.copy and foe.name not in p.copy and foe.trait not in p.copy and "蓝火求救" not in p.copy,"旧泊位漏出内容 "+str(id))
			check(raw==previous and d.rng==value,"翻页改变航程 "+str(id))
	p.close_overlay()
	# 模拟早期存档在战前页存着完整副标题。开始战斗后可以显示已经见到的敌人。
	d.stage="choice"
	d.page={"kind":"story","enemy":11,"title":"抢先显示招式"}
	summary("准备应战")
	p.fight.start(d,11,false,111)
	d.stage="battle"
	d.page.kind="battle"
	summary(p.book.enemy(11).name)

func run():
	if DisplayServer.get_name()=="headless":
		printerr("需要真实渲染器")
		quit(1)
		return
	var args=OS.get_cmdline_user_args()
	if args.size()>0:
		output=args[0]
		check(DirAccess.make_dir_recursive_absolute(output)==OK,"截图目录")
	vp=SubViewport.new()
	vp.size=Vector2i(1920,1080)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	p=Reader.new()
	vp.add_child(p)
	p.set_process(false)
	p.size=vp.size
	p._motion=false
	await frame()
	await earned()
	check(visited==range(Coast.FIRST,Coast.LAST),"支线十二幅未逐页实绘 "+str(visited))
	await catalogue()
	await previews()
	print("MIST ARCHIVE  ",checks," checks / ",failures," failed")
	vp.queue_free()
	await process_frame
	quit(int(failures>0))
