extends SceneTree
## godot --headless --path game --script res://tests/shore_secrets_test.gd
## voyage_test._transactions 校验每一种费用与奖励的结算，这里锁定改版前的整张表，并比较新旧档的操作结果。
const Voyage=preload("res://scripts/voyage.gd")
const Stories=Voyage.Shore.ENTRIES
const Echoes=preload("res://scripts/shore_echoes_a.gd").LINES+preload("res://scripts/shore_echoes_b.gd").LINES
# 按事件与选项顺序连接「种类:份额:费用」，不锁定文案。
const PAYOUTS="b63a689c15344b7a6c60f11e3ea4d295ee19815ac7a9fc13d53eae63006c6c3a"
var seen={}
var docks={}
var branches=0
var responses=0
var cancelled=0
var shortcuts=0
var errors=0
var checks=0
var spot=""

func check(ok:bool,what:String)->bool:
	checks+=1
	if not ok:
		if errors<12:printerr("FAIL ",spot," ",what)
		errors+=1
	return ok

func price(fee:int)->String:
	if fee>0:return "付%d邮贝"%fee
	if fee<0:return "失去%d生命"%(-fee)
	return ""

func old_save(v):
	# 模拟旧档保存的三处副本，实际走一次 JSON，以免靠共享引用更新了所有页面。
	var data=v.save_data()
	for rows in [data.rows,data.page.get("rows",[])]:
		for row in rows:
			for node in row:
				if node.has("event"):node.desc=Voyage.Return.entry(v.d,node.event)[0]
	for page in [data.page,data.previous.get("page",{})]:
		for o in page.get("options",[]):
			if o.action=="voy_node" and o.has("event"):
				o.desc=("近道 · " if o.detour else "")+Voyage.Return.entry(v.d,o.event)[0]
			if o.action=="voy_event":
				var e=Stories[page.event_id][2][o.arg]
				# 上一版存档只保留花费，免费选项的说明为空。
				o.desc=price(e[3])
	var old=Voyage.new()
	if not check(old.load_data(JSON.parse_string(JSON.stringify(data))),"拒读旧档 "+data.stage):return null
	check(old.save_data()==v.save_data(),"旧档未清干净或改动了其他数据 "+data.stage)
	return old

func verify_echo(v,id:int,index:int=-1):
	var info=v.info()
	var body=info.get("shore_line","") if info.kind=="map" else info.text
	var logbook="\n".join(v.d.journal)
	for i in 3:
		var line=Echoes[id][i]
		if i==index:
			check(body==line and logbook.count(line)==1,"选择后缺对应的回音或日志重记 "+str(i))
			responses+=1
		else:
			check(not line.is_empty() and not body.contains(line) and not logbook.contains(line),"未确认的回音提前出现 "+str(i))

func encounter(v):
	var info=v.info()
	var id=info.event_id
	var story=Stories[id]
	seen[id]=true
	verify_echo(v,id)
	var copy=story[1]
	if id in [16,17,18]:copy=Voyage.Lantern.scene(v.d,v.book,id,copy,info.options.duplicate(true),Voyage.Lantern.keepsake(v.d,v.book))
	check(info.title==story[0] and info.text==copy,"靠岸后缺标题或正文 "+str(id))
	if not check(info.options.size()==4 and info.options.back().action=="voy_leave","选项或离开键缺失"):return
	var before=v.save_data()
	var old=old_save(v)
	if old==null:return
	if check(old.act("voy_leave") and old.d.stage=="map" and old.d.floor==before.floor+1,"离开未推进一站"):
		verify_echo(old,id)
		check(not old.info().has("shore_line") and not old.info().has("shore_effect"),"离开不应出现结果栏")
		for key in ["hp","max_hp","gold","ticket","light","deck","relics","rng","fish_letter","fish_name","fish_carried"]:
			check(old.d.get(key)==before.get(key),"离开时误结算 "+key)
	for i in 3:
		var e=story[2][i]
		var o=info.options[i]
		var expected=(price(e[3])+"，" if e[3] else "")+v._event_desc(e[1],e[2])
		check(o.action=="voy_event" and o.arg==i and o.label==e[0] and o.enabled,"选项与原表不符 "+str(i))
		check(not o.desc.is_empty() and o.desc==expected,"花费或收益有误 "+str(i)+" "+o.desc)
		for ending in Echoes[id]:check(not o.desc.contains(ending),"提前揭晓另一种结果")
		if not check(v.load_data(before),"新档重读失败"):return
		old=old_save(v)
		if old==null:return
		if not check(v.act("voy_event",i) and old.act("voy_event",i),"新旧档选择不一致 "+str(i)):continue
		branches+=1
		if e[1] in ["upgrade","erase"]:
			verify_echo(v,id)
			check(v.d.journal==before.journal and v.d.stage=="deckpick","预览时提前记入日志")
			old=old_save(old)
			if old==null:return
			check(old.act("voy_cancel") and old.save_data()==before,"旧档返回时泄露奖励或提前扣款")
			verify_echo(old,id)
			check(old.act("voy_event",i),"取消后无法重选")
			cancelled+=1
		check(v.save_data()==old.save_data(),"新旧档费用或奖励页不同 "+str(i))
		if e[1] in ["card","relic"]:
			check(v.info().kind==e[1],"选择后应进入奖励页")
			verify_echo(v,id,i)
		if e[1] in ["upgrade","erase","card","relic"]:
			var pick=v.info().options.front()
			check(v.act(pick.action,pick.arg) and old.act(pick.action,pick.arg) and v.save_data()==old.save_data(),"收取奖励后航程不同 "+str(i))
		check(v.d.stage=="map" and v.d.floor==before.floor+1,"结算后应推进一站")
		if id==16:
			var result=["失去7生命，灯鱼已跟船","付29邮贝，灯鱼已跟船","获得22邮贝"]
			check(v.info().get("shore_effect")==result[i],"灯鱼收据与票价不符")
		if id==17 and i==2:check(v.info().get("shore_effect")=="获得18邮贝和1张近道券","近道券收据遗漏")
		if id==18 and i==1:check(v.info().get("shore_effect")=="回复%d点生命"%(v.d.hp-before.hp),"实回生命与收据不符")
		if e[1] not in ["card","relic"]:verify_echo(v,id,i)

static func catalogue()->Dictionary:
	# 专用于旧 60 场的逐项排版和费用对照。海域、泊位和见闻池仍由正式航程签发。
	# 跳过之前的战斗，备足费用与近道券。路过的奇遇实际选择离开，避免下一格被续篇接管。
	var result={}
	for serial in range(1,301):
		for chapter in [1,2,3]:
			var v=Voyage.new()
			v.start((serial-1)%4,1,serial)
			var d=v.d
			for i in chapter-1:
				d.history.append(v.info().options.front().arg)
				d.letters.append(Voyage.Tide.STAMPS[i])
				d.chapter+=1
				d.talent=0
				if i==1:d.awakening=0
				v._region_page()
			if chapter>1 and Voyage.Return.start_id(serial)==16:
				d.seen_events=[16]
				d.light=true
			var options=v.info().options
			if options.size()!=1 or options[0].arg!=Voyage.Mist.sea(serial,chapter):return {}
			if not v.act("voy_region",options[0].arg):return {}
			if chapter==1 and not v.act("voy_relic",v.info().options.front().arg):return {}
			for floor_no in range(d.stations-1):
				d.hp=26
				d.gold=120
				d.ticket=1
				d.floor=floor_no
				v._map_page()
				var next=Voyage.Return.next(d)
				if chapter==1 and not d.seen_events.any(Voyage.Return.opening):next=Voyage.Return.start_id(serial)
				var visit=-1
				for j in d.rows[floor_no].size():
					var n=d.rows[floor_no][j]
					var slot=-4
					if n.has("event"):
						if next>=0 and n.event!=next:continue
						visit=j
						if n.event<Stories.size():slot=n.event
					elif n.has("dock"):slot=-2-n.dock
					elif n.kind=="shop":slot=-1
					if slot>=-3 and not result.has(slot):result[slot]=[v.save_data(),j]
				if result.size()==Stories.size()+3:return result
				if visit>=0:
					if not v.act("voy_node",visit) or not v.act("voy_leave"):return {}
				else:
					d.path.append(0 if floor_no==0 else d.rows[floor_no-1][d.path.back()].next.front())
	return result

func preview(data:Dictionary,col:int,expected:int):
	var v=Voyage.new()
	if not check(v.load_data(data),"海图样本读入失败 "+str(expected)):return
	var row=v.d.floor
	var info=v.info()
	var o=info.options[col]
	var node=v.d.rows[row][col]
	spot="海域%d 第%d站 %s"%[v.d.map_id,row+1,o.label]
	for i in info.rows.size():
		for public in info.rows[i]:
			check(public.desc.is_empty() and not ["event","enemy","formation","dock","bounty"].any(func(k):return public.has(k)),"海图读出未抵达的内容")
			if public.kind=="boss":check(public.emblem==v.d.keepers[v.d.map_id],"守门人徽记不符")
	check(o.arg==col and o.desc.is_empty() and not o.has("event") and not o.has("dock"),"出发前预览泄露")
	if node.has("event"):
		check(o.label=="奇遇" and o.kind=="event" and not o.has("service"),"普通奇遇类别不符")
		shortcuts+=int(o.detour)
	else:
		check(o.label==["船坞","托运"][node.dock] and o.service==["dock","freight"][node.dock],"船坞或托运标识丢失")
		docks[node.dock]=true
	var old=old_save(v)
	if old==null or not check(old.info()==info and old.act("voy_node",col),"读档后无法靠岸"):return
	if node.has("event"):
		if check(old.info().get("event_id")==expected,"预排事件被替换"):encounter(old)
	else:
		check(old.info().kind=="drift" and not old.info().options.front().desc.is_empty(),"船坞或托运条款丢失")
		old_save(old)

func lamp_descriptions():
	# 只比较显示层。重复相同选项，分别换成普通、熟悉和陌生的寄信记录。
	for hero in 4:
		var v=Voyage.new()
		v.start(hero,1,11)
		var d=v.d
		d.map_id=0
		d.hp=20
		d.gold=60
		for id in [16,17,18]:
			spot="灯鱼 %d/%d"%[hero,id]
			d.light=id!=16
			d.chapter=id-15
			for stamp in ["","%d_02"%hero,"%d_00"%hero]:
				d.mail_id=stamp if id==16 else ""
				d.fish_letter=stamp if id!=16 else ""
				v._event_page(id)
				var page=v.info()
				var stale=page.duplicate(true)
				for i in 3:
					var rule=Stories[id][2][i]
					var expected=(price(rule[3])+"，" if rule[3] else "")+v._event_desc(rule[1],rule[2])
					var personal=id==18 and i==1 and stamp=="%d_02"%hero
					var label=Voyage.Lantern.REPLY_NAMES[hero] if personal else rule[0]
					check(page.options[i].label==label and page.options[i].desc==expected,"剧情覆盖了效果 "+str(i))
					stale.options[i].label=rule[0]
					stale.options[i].desc=price(rule[3])
				v._seal_choices(d,stale)
				check(stale==page,"重读后的选项、说明或正文漂移")
		d.hp=d.max_hp
		d.fish_letter="%d_02"%hero
		v._event_page(18)
		check("生命已满" in v.info().options[1].desc,"满血时仍承诺回血")

func thread_descriptions():
	var special={"thread_keep":"接下这份托付"}
	var v=Voyage.new()
	v.start(0,1,9)
	v.d.hp=20
	for id in range(60,72):
		var step=(id-60)%3
		v.d.chapter=step+1
		v.d.map_id=2*step
		v.d.errand={"start":id-step,"picks":[0,1].slice(0,step)}
		spot="支线 "+str(id)
		var choices=Voyage.Return.entry(v.d,id)[2]
		v._event_page(id)
		for i in 3:
			var e=choices[i]
			var desc=v.info().options[i].desc
			check(not desc.is_empty() and desc==special.get(e[1],v._event_desc(e[1],e[2])),"当前选项缺失")
			if e[1] in ["thread_card","thread_relic"]:
				var gift=v.book.card(v.book.thread_card(v.d.hero,e[2])) if e[1]=="thread_card" else v.book.relic(186+e[2])
				check(gift.name in desc and gift.text in desc,"回礼效果缺失")
			else:check(v.event_offer(i).is_empty(),"提前泄露回礼")

func _init():
	lamp_descriptions()
	thread_descriptions()
	if not check(Echoes.size()==60 and Echoes.all(func(lines):return lines.size()==3),"回音表不足 60 × 3"):
		quit(1)
		return
	var payouts=[]
	for story in Stories:
		for e in story[2]:payouts.append("%s:%d:%d"%[e[1],e[2],e[3]])
	check("|".join(payouts).sha256_text()==PAYOUTS,"奇遇费用或奖励表有变动")
	var records=catalogue()
	var zones=[]
	for id in records:
		if id==-1:continue
		var pair=records[id]
		if pair[0].map_id not in zones:zones.append(pair[0].map_id)
		preview(pair[0],pair[1],id)
	check(zones.size()==6,"未遍历全部系统指定海域")
	check(seen.size()==60 and branches==180 and responses==180 and cancelled==44 and docks.size()==2 and shortcuts>0,"遗漏奇遇、选项、回音、取消、船坞或近道")
	print("奇遇 %d 场，%d 个选项，%d 条回音，%d 次取消选牌，%d 次近道，%d 项核对，%d 项失败"%[seen.size(),branches,responses,cancelled,shortcuts,checks,errors])
	quit(int(errors>0))
