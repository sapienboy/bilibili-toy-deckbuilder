extends SceneTree
## 续读退役 A 线，核验首胜奖励与低档终幕封锁。新档通关见 trial_campaign.gd。
## Godot 4.5.1 --path game --audio-driver Dummy --script res://tests/first_voyage_review.gd -- "截图绝对目录"
## 用真实渲染器。时钟按帧推进，计时不代表真人体验。只经视口输入操作。
## 可省略目录以跳过写图。--mirror 对调桌面和手机段落，平板仍用触屏。
class TestPost extends "res://tests/archived_post.gd":
	var memory={}
	func _voyage_seed()->int:return 111
	func _read(path):return JSON.parse_string(memory[path]) if path in memory else {}
	func _write(path,data):
		memory[path]=JSON.stringify(data,"",false,true)
		return true
	func _erase_backup():pass

const Review=preload("res://tests/level_review.gd")
const Route=Review.ROUTES["A"]
const SIZES={"wide":Vector2i(1600,900),"tablet":Vector2i(1280,800),"phone":Vector2i(844,390)}
var device="wide"
var touches={"tablet":0,"phone":0}
var vp:SubViewport
var p:TestPost
var output=""
var place="标题"
var checks=0
var errors=0
var taps=0
var clicks=0
var keys=0
var drags=0
var fights=[]
var receipts=[]
var awards=[]
var relics=[]
var arts=0
var max_hand=0
var mirrors=false
var manual_voyage={}
var manual_fight={}
var manual_raw=""
const MANUAL=2

func _initialize():
	call_deferred("_run")

func check(ok:bool,reason:String)->bool:
	checks+=1
	if ok:return true
	errors+=1
	if errors==1:
		printerr("FAIL ",place,"  ",reason,"  ",p.screen,"/",p.v.d.get("stage",""),"/",p.modal)
		printerr("可点击项 ",p.hits)
		shot("failed")
		quit(1)
	return false

func shot(label:String):
	if output.is_empty():return
	var image=vp.get_texture().get_image()
	var name=device+"_"+label+".png"
	check(image.get_size()==vp.size and image.save_png(output.path_join(name))==OK,"截图写入失败 "+name)

# 仅推进正式 _process。等待转场、战报结算和首领过场，不改输入锁或战果。
func frame():
	for j in 12:
		p._process(.5)
		await RenderingServer.frame_post_draw
		if p.t>=p._until and p._battle_result.is_empty() and not p.hits.is_empty():return
	check(false,"等待界面就绪超时")

func orient(mobile:bool,tablet:bool=false):
	device="tablet" if tablet else ("phone" if mobile!=mirrors else "wide")
	vp.size=SIZES[device]
	p.size=vp.size
	await frame()
	check(not p.portrait and p.w==1600 and p.h==900 and p.size==Vector2(vp.size),"横屏画布错误 "+device)

func boot(memory:Dictionary={}):
	if p!=null:
		p.queue_free()
		await process_frame
	p=TestPost.new()
	p.memory=memory
	vp.add_child(p)
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.size=vp.size
	await frame()
	check(p.screen=="home" and p.modal=="","未进入标题")

func center(cmd:String,arg:int=-1)->Vector2:
	for h in p.hits:
		if h[1]!=cmd or (arg>=0 and h[2]!=arg):continue
		var point=h[0].get_center()*p.zoom+p.offset
		var top=p.at(point)
		if Rect2(Vector2.ZERO,vp.size).has_point(point) and top and top[1]==cmd and top[2]==h[2]:
			return point
	return Vector2(-1,-1)

func pointer(point:Vector2,down:bool):
	var e
	if device!="wide":
		e=InputEventScreenTouch.new()
		e.index=1
		taps+=int(down)
		touches[device]+=int(down)
	else:
		e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		clicks+=int(down)
	e.position=point
	e.pressed=down
	vp.push_input(e,true)

func move(point:Vector2):
	var e
	if device!="wide":
		e=InputEventScreenDrag.new()
		e.index=1
	else:
		e=InputEventMouseMotion.new()
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if p.pointer_id==-1 else 0
	e.position=point
	vp.push_input(e,true)

func click(cmd:String,arg:int=-1):
	var point=center(cmd,arg)
	if not check(point.x>=0,"不可点击 %s %d"%[cmd,arg]):
		await process_frame
		return
	if device=="wide":move(point)
	pointer(point,true)
	pointer(point,false)
	await frame()

func key(code:int):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	vp.push_input(e,true)
	e.pressed=false
	vp.push_input(e,true)
	keys+=1
	await frame()

func reel(id:int,last:String=""):
	for i in p.office.frame_count(id):
		if not check(p.modal=="reel" and p.reel_id==id and p.reel_frame==i,"过场页序错误"):return
		if last!="" and i==p.office.frame_count(id)-1:shot(last)
		if i==1 and device=="wide":await key(KEY_ENTER)
		else:await click("next_frame")
	check(p.modal!="reel","过场未合卷")

func depart(first:bool):
	if first:
		# v2 可自选首海。保留当时选完海、尚未领信物的存档，续读不能随新海图改道。
		var legacy=preload("res://tests/archived_voyage.gd").new()
		legacy._start_chart(Route.start[0],0,Route.start[2])
		if not check(legacy.act("voy_region",Route.seas[0]),"旧版首海未选定"):return
		legacy.d.version=2
		legacy.d.erase("old_course")
		p.memory[p.SLOT]=JSON.stringify({"hero":0,"chapter":1,"floor":0,"version":2,"voyage":legacy.d})
		await boot(p.memory.duplicate(true))
		await click("resume")
		p._reel(0)
		await frame()
	else:
		await click("new")
		await click("crew",Route.start[0])
		await click("difficulty",1)
		shot("02_courier")
		await click("start")
	if not check(p.screen=="run" and p.v.d.stage==("choice" if first else "region"),"签收后未进入航程"):return
	var d=p.v.d
	check([d.hero,d.difficulty,d.seed_value]==[0,0 if first else 1,111],"出海设置不符")
	if first:
		check(d.old_course and d.history==[Route.seas[0]] and d.page.kind=="relic","续读未保留旧海与起航信物")
		await orient(true)
		await reel(0,"03_prologue")
		await orient(false)
		check(d.unlocks=={"seas":[],"bosses":[]},"空白档存在解锁")
	else:
		check(p.modal=="","下一局重复播放序章")
		check(d.unlocks=={"seas":Route.seas,"bosses":receipts},"下一局未继承首胜")
		check(d.wins==0 and d.letters.is_empty() and d.mail_count==0,"新航程残留上局进度")
		for card in awards:check(card in p.book.reward_ids(d.hero,d.unlocks),"缺少新信笺 "+card)
		for item in relics:check(item in p.Reliquary.pool(d.hero,d.unlocks),"缺少新信物 "+str(item))
		var sea=preload("res://scripts/mist_chart.gd").sea(d.seed_value,1)
		check(p.v.info().options.size()==1 and sea!=Route.seas[0],"新航程应按种子指定不同的首海")
		await choose("r"+str(sea))
		check(d.history==[sea] and d.page.kind=="relic","新航程启航没有抵达指定海域")

func resume_battle():
	var voyage=p.v.save_data()
	var state=p.fight.view().duplicate(true)
	await click("pause")
	check(p.modal=="pause","暂停失败")
	await click("home")
	check(p.screen=="home" and p._can_continue,"返回邮局后没有续读")
	# 丢弃整个场景，唯有内存中的存档 JSON 能跨场景保留。
	await boot(p.memory.duplicate(true))
	if not mirrors:shot("06_resume")
	await click("resume")
	check(p.screen=="run" and p.modal=="" and p.v.save_data()==voyage,"续读后航程不一致")
	check(p.fight.view()==state,"续读后战斗不一致")

func load_manual():
	var previous=p._read(p.SETTINGS)
	await click("pause")
	await click("load")
	if not check(p.modal=="load","暂停页无法读档"):return
	if mirrors and place=="1.6":shot("06_resume")
	await click("slot_pick",MANUAL)
	check(p.modal=="restore_slot","读取手动档缺少确认")
	await click("slot_confirm")
	if not check(p._on_board() and p.selected==-1,"读取后没有回到战场"):return
	check(p.v.save_data()==manual_voyage and p.fight.save_data()==manual_fight,"读档未还原完整航程与战斗")
	check(p.memory[p.SaveSlots.FILES[MANUAL]]==manual_raw,"读取手动档改写了原档")
	check(p._read(p.SETTINGS)==previous,"读档篡改局外记录")
	check(p._read(p.SLOT).get("fight",{}).get("sent","")==manual_fight.sent,"读档未更新自动档")
	print(place,"  手动一恢复  第 ",p.v.d.chapter," 章第 ",p.v.d.floor+1," 站，目标 ",p.fight.view().target,"，已寄 ",manual_fight.sent)

func manual_roundtrip(index:int):
	# 先在选中搭档、寄过牌的状态存档，再按路线试打下一张牌。
	manual_voyage=p.v.save_data()
	manual_fight=p.fight.save_data()
	check(manual_fight.sent!="" and p.fight.view().target==1,"手动档场景有误")
	await click("pause")
	await click("save")
	check(p.modal=="save" and center("slot_pick",0).x<0,"不应覆盖自动档")
	await click("slot_pick",MANUAL)
	if p.modal=="overwrite":await click("slot_confirm")
	manual_raw=p.memory.get(p.SaveSlots.FILES[MANUAL],"")
	check(manual_raw!="" and p.modal=="save","写入手动档失败")
	await click("back")
	await click("back")
	check(p._on_board() and p.fight.save_data()==manual_fight,"存档后战斗被改动")
	await click("hand",index)
	await click("play")
	var after=p.fight.save_data()
	check(after.total_played==manual_fight.total_played+1,"存档后试打失败")
	# 取消覆盖不得改写手动档，也不能撤回已打出的牌。
	await click("pause")
	await click("save")
	await click("slot_pick",MANUAL)
	check(p.modal=="overwrite","已有手动档缺少覆盖确认")
	await click("back")
	await click("back")
	await click("back")
	check(p.fight.save_data()==after and p.memory[p.SaveSlots.FILES[MANUAL]]==manual_raw,"取消覆盖未保留两份进度")
	await load_manual()

func revisit():
	place="下一局读取首章手动档"
	var record=p._record.duplicate(true)
	await load_manual()
	check(p._record==record and not p.Registry.has_final(p._record) and p._record.wins==1,"手动档回退了结局进度")
	check(p.Registry.snapshot(p._record,0)=={"seas":Route.seas,"bosses":receipts},"手动档回退了局外首胜")
	check(p.v.d.unlocks=={"seas":[],"bosses":[]},"旧手动档引入后续航程的奖励")
	await click("pause")
	await click("home")
	await boot(p.memory.duplicate(true))
	await click("resume")
	check(p.v.save_data()==manual_voyage and p.fight.save_data()==manual_fight,"重启未续读最后一次手动载入的战局")
	check(not p.Registry.has_final(p._record) and p._record.wins==1 and p.Registry.snapshot(p._record,0).bosses==receipts,"重启后局外奖励丢失")

func choose(token:String):
	var action="voy_"+Review.COMMANDS[token[0]]
	var arg=-1 if token.length()==1 else token.substr(1).to_int()
	var options=p.v.info().options
	for i in options.size():
		var opt=options[i]
		if opt.action!=action or opt.arg!=arg or not opt.enabled:continue
		if p.v.d.stage=="deckpick":
			while center("inspect",i).x<0:
				var page=p.overlay_page+1
				if not check(center("overlay_page",page).x>=0,"找不到待核对的牌 "+token):return
				await click("overlay_page",page)
				if not check(p.overlay_page==page,"翻页无效"):return
			await click("inspect",i)
			check(p.overlay_index==i,"选错牌")
		if place=="2.4" and token=="$1":shot("08_shop")
		if place=="2.4" and token=="k0":shot("09_remove")
		await click("choose",i)
		return
	check(false,"缺少路线选项 "+token)

func drag(index:int,first:bool):
	var start=center("hand",index)
	if not check(start.x>=0,"无可拖手牌"):return
	# 手牌前方的空地打出正面，保留当前目标。
	var release=(Vector2(780,570) if first else Vector2(473,605))*p.zoom+p.offset
	check(p._aim_at(release)<0,"拖牌落点会误选目标")
	pointer(start,true)
	move(release)
	await frame()
	check(p.lifting and p.scrub_index==index,"拖牌错位")
	if first:
		shot("05_drag")
		var before=p.fight.save_data()
		move(start)
		pointer(start,false)
		await frame()
		check(p.fight.save_data()==before and p.selected==-1,"拖回后仍然消耗手牌")
		pointer(start,true)
		move(release)
		await frame()
	pointer(release,false)
	drags+=1
	await frame()

func receipt(enemy:int):
	if not check(p.modal=="receipt","首胜未显示回执"):return
	var note=p._record.last_receipt
	check([note.hero,note.sea,note.boss]==[0,p.v.d.map_id,enemy],"回执归属有误")
	check(note.cards.size()==2 and note.relic>=60,"首胜奖励不足")
	check(p.v.d.unlocks=={"seas":[],"bosses":[]},"当局提前开放首胜奖励")
	receipts.append(enemy)
	for n in note.cards:
		var id=p.book.collection_ids(0)[n]
		check(p.card_open(0,n) and not p.card_open(1,n),"角色信笺解锁异常")
		check(id not in p.book.reward_ids(0,p.v.d.unlocks),"当局已可选新信笺")
		awards.append(id)
	check(p.relic_open(note.relic) and note.relic not in p.Reliquary.pool(0,p.v.d.unlocks),"信物解锁异常")
	relics.append(note.relic)
	if receipts.size()==1:
		shot("07_receipt")
		await click("office_card",note.cards[0])
		check(p.modal=="card","回执不能查看新信笺")
		await click("back")
		check(p.modal=="receipt","未返回回执")
	await click("back")

func battle(sequence:String):
	if not check(p.v.d.stage=="battle","未遇敌"):return
	var enemy=p.fight.view().enemy
	if not check(enemy==Route.foes[fights.size()],"遭遇错误"):return
	fights.append(enemy)
	print(place," ",p.book.enemy(enemy).name," ",sequence)
	# 等新战场的摄像机和光照完成两帧交换，再拍摄手牌和敌人。
	await frame()
	await frame()
	if enemy==1:
		if device=="wide":await key(KEY_I)
		else:await click("intent",0)
		check(p.intel.pinned=="intent","无法查看意图")
		if device=="wide":await key(KEY_ESCAPE)
		else:await click("intent",0)
		check(p.intel.pinned.is_empty(),"意图未收起")
	if enemy==105:shot("10_keeper")
	var second=false
	for j in sequence.length():
		var cmd=sequence[j]
		if not check(p._on_board(),"战斗提前结束 "+sequence.substr(0,j)):return
		var s=p.fight.view()
		max_hand=maxi(max_hand,s.hand.size())
		if s.phase==2 and not second:
			second=true
			if enemy==15:shot("12_whale")
		if cmd in "0<>":
			var slot="0<>".find(cmd)
			await click("aim",slot)
			check(p.fight.view().target==slot,"目标错误")
			if enemy==2:await resume_battle()
		elif cmd==".":
			if device!="wide":await click("end")
			else:await key(KEY_E)
		elif cmd in "123":
			if device!="wide":await click("ability")
			else:await key(KEY_Q)
			await click("art",int(cmd)-1)
			check(p.fight.view().art_used or p.fight.view().outcome=="win","战技没有生效")
			arts+=1
		else:
			var index=Review.HAND.find(cmd.to_lower())
			if not check(index in range(s.hand.size()),"没有对应手牌 "+cmd):return
			if cmd==cmd.to_upper():
				await click("hand",index)
				await click("mail")
				check(p.modal=="send","缺少寄信确认")
				await click("confirm_mail")
				check(p.fight.view().sent==s.hand[index],"寄出的牌不符")
				if enemy==2:await manual_roundtrip(Review.HAND.find(sequence[j+1]))
			else:
				if j==0 or (j%3)==1:await drag(index,enemy==1 and j==0)
				elif device!="wide":
					await click("hand",index)
					await click("play")
				else:
					await key(KEY_1+index)
					await key(KEY_ENTER)
				check(p.fight.view().plays==s.plays+1,"出牌失败 "+sequence.substr(0,j+1))
	check(p.v.d.stage!="battle" and p.v.d.wins==fights.size(),"战报未结算")
	if p.book.is_boss(enemy):
		check(second,"未经历第二幕")
		await receipt(enemy)

func voyage():
	for chapter in Route.chart.size():
		var stops=Route.chart[chapter].split("/")
		if chapter==2:
			await reel(1,"11_interlude")
			await orient(false)
		for stop in stops.size():
			place="%d.%d"%[chapter+1,stop]
			if place=="1.1":shot("04_map")
			if place=="1.3" or place=="2.0":await orient(true)
			if place=="1.8":await orient(false)
			if place=="2.4":await orient(false,true)
			var d=p.v.d
			var legacy_departure=chapter==0 and stop==0
			var expected="choice" if legacy_departure else ("region" if stop==0 else "map")
			if not check(d.chapter==chapter+1 and d.stage==expected and (stop==0 or d.floor==stop-1),"站点错误"):return
			for token in stops[stop].split(" ",false):
				if legacy_departure and token.begins_with("r"):
					if not check(d.map_id==int(token.substr(1)),"旧档首海与记录不符"):return
					continue
				if token.begins_with("!"):await battle(token.substr(1))
				else:await choose(token)
				if errors:return
		print("第 ",chapter+1," 章结束  ",p.v.d.letters,"  已胜 ",p.v.d.wins," 场")

func fourth_letter():
	place="回寄第四封"
	var d=p.v.d
	if not check(d.stage=="ending" and p.v.info().won,"未通关"):return
	check(d.history==Route.seas and fights==Route.foes and d.medals==Route.medals and d.cargo_log==Route.cargo,"路线、委托或托运偏离")
	var totals=[d.wins,d.elites,d.turns,d.plays,arts,max_hand,d.mail_count,d.hp,d.max_hp,d.gold,d.deck.size(),d.relics.size(),d.seen_events.size(),d.purchase_count,d.upgrades,d.erasures]
	check(totals==Route.summary,"战报偏离 "+str(totals))
	check(d.letters==["归岸","放海","守灯"] and d.light and d.ship==["红帆","夜灯"],"三封信或援助有误")
	check(not p.Registry.has_final(p._record) and p.level_wins(0)==0,"旧档不能跳级或开启第四封")
	check(not p._can_continue and p._read(p.SLOT).is_empty(),"结案后仍有续读")
	print(p.v.info().title,"  ",d.letters,"  ",totals)
	shot("13_ending")
	await click("journal")
	await click("back")
	await orient(true)
	check(center("puzzle").x<0,"旧档应封住第四封")
	p.act("puzzle")
	check(p.modal=="","旧档越过终幕锁")
	await click("finish")
	await boot(p.memory.duplicate(true))
	check(not p.Registry.has_final(p._record) and p._record.wins==1 and not p._can_continue,"重开后结局丢失或重复")
	await orient(false)
	await click("office")
	for card in awards:check(center("office_card",p.book.collection_ids(0).find(card)).x>=0,"扩建遗漏信笺 "+card)
	await click("office_tab",1)
	for j in relics.size():
		await click("office_sea",Route.seas[j])
		check(center("relic_detail",relics[j]).x>=0,"扩建遗漏信物")
	await click("office_tab",2)
	shot("16_office")
	check(center("reel",2).x<0 and center("puzzle").x<0,"旧档重开后不得直接播放终幕")
	await click("back")
	check(p.screen=="home" and p.modal=="","扩建未返回标题")

func _run():
	if DisplayServer.get_name()=="headless":
		printerr("须启用真实渲染器")
		quit(1)
		return
	var args=OS.get_cmdline_user_args()
	mirrors=args.has("--mirror")
	for arg in args:
		if arg!="--mirror":output=arg
	if output!="" and DirAccess.make_dir_recursive_absolute(output)!=OK:
		printerr("无法创建截图目录 ",output)
		quit(1)
		return
	vp=SubViewport.new()
	device="phone" if mirrors else "wide"
	vp.size=SIZES[device]
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	await boot()
	check(not p._can_continue and p._record.is_empty(),"初始档非空")
	shot("01_home")
	await depart(true)
	if not errors:await voyage()
	if not errors:await fourth_letter()
	if not errors:
		place="再次启程"
		await depart(false)
		if not errors:await revisit()
	if not errors:
		check(clicks>0 and keys>0 and drags>0 and touches.tablet>0 and touches.phone>0,"输入方式覆盖不全")
	print("首航实测  核对 ",checks," 项  鼠标 ",clicks,"  触屏 ",taps,"  按键 ",keys,"  拖牌 ",drags,"  解锁 ",awards,"  信物 ",relics,"  失败 ",errors)
	vp.queue_free()
	# 加速回放已结束，等 Dummy 音频线程释放最后一组 Ogg 播放实例。
	await create_timer(.2).timeout
	quit(int(errors>0))
