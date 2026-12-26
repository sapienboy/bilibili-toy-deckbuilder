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
				if node.has("event"):node.desc=Stories[node.event][0]
	for page in [data.page,data.previous.get("page",{})]:
		for o in page.get("options",[]):
			if o.action=="voy_node" and o.has("event"):
				o.desc=("近道 · " if o.detour else "")+Stories[o.event][0]
			if o.action=="voy_event":
				var e=Stories[page.event_id][2][o.arg]
				o.desc=(price(e[3])+"，" if e[3] else "")+v._event_desc(e[1],e[2])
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
	check(info.title==story[0] and info.text==story[1],"靠岸后缺标题或正文")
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
		check(o.action=="voy_event" and o.arg==i and o.label==e[0] and o.enabled and o.desc==price(e[3]),"按钮泄露或费用有误 "+str(i))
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
		if e[1] not in ["card","relic"]:verify_echo(v,id,i)

func preview(data:Dictionary,row:int,col:int):
	# 定位到自然生成的泊位。跳过之前的战斗，备足费用及近道券，仅用于逐项测试。
	var v=Voyage.new()
	if not check(v.load_data(data),"海图样本读入失败"):return
	v.d.hp=26
	v.d.gold=120
	v.d.ticket=1
	for i in row:
		v.d.path.append(0 if i==0 else v.d.rows[i-1][v.d.path.back()].next.front())
	v.d.floor=row
	v._map_page()
	var o=v.info().options[col]
	spot="海域%d 第%d站 %s"%[v.d.map_id,row+1,o.desc]
	if o.has("event"):
		var hint=Voyage.shore_hint(v.d.map_id,o.event)
		check(o.label=="奇遇" and o.desc==("近道 · " if o.detour else "")+hint,"出发前预览泄露")
		shortcuts+=int(o.detour)
	else:
		check(o.label==["船坞","托运"][o.dock] and o.desc.contains(["改牌","失约"][o.dock]),"船坞或托运说明被隐藏")
		docks[o.dock]=true
	var old=old_save(v)
	if old==null or not check(old.act("voy_node",col),"读档后无法靠岸"):return
	if o.has("event"):encounter(old)
	else:
		check(old.info().kind=="drift" and not old.info().options.front().desc.is_empty(),"船坞或托运条款丢失")
		old_save(old)

func _init():
	if not check(Echoes.size()==60 and Echoes.all(func(lines):return lines.size()==3),"回音表不足 60 × 3"):
		quit(1)
		return
	var payouts=[]
	for story in Stories:
		for e in story[2]:payouts.append("%s:%d:%d"%[e[1],e[2],e[3]])
	check("|".join(payouts).sha256_text()==PAYOUTS,"奇遇费用或奖励表有变动")
	for zone in 6:
		for sample in 128:
			var v=Voyage.new()
			v.start(sample%4,1,829+2677*sample+73*zone)
			for i in floori(zone/2.0):
				v.d.history.append(i*2)
				v.d.letters.append(Voyage.Tide.STAMPS[i])
				v.d.chapter+=1
				v.d.talent=0
				if i==1:v.d.awakening=0
				v._region_page()
			v.d.light=v.d.chapter>1 and sample%2==1
			v.act("voy_region",zone)
			if v.d.chapter==1:v.act("voy_relic",v.info().options.front().arg)
			for row in v.d.rows.size():
				for col in v.d.rows[row].size():
					var n=v.d.rows[row][col]
					if n.has("event"):
						var hint=Voyage.shore_hint(zone,n.event)
						check(not hint.is_empty() and not hint.contains(Stories[n.event][0]) and n.desc==hint,"未靠岸海图暴露事件 "+str(n.event))
						if not seen.has(n.event):preview(v.save_data(),row,col)
					elif n.has("dock") and not docks.has(n.dock):preview(v.save_data(),row,col)
			if seen.size()==Stories.size() and docks.size()==2:break
	check(seen.size()==60 and branches==180 and responses==180 and cancelled==44 and docks.size()==2 and shortcuts>0,"遗漏奇遇、选项、回音、取消、船坞或近道")
	print("奇遇 %d 场，%d 个选项，%d 条回音，%d 次取消选牌，%d 次近道，%d 项核对，%d 项失败"%[seen.size(),branches,responses,cancelled,shortcuts,checks,errors])
	quit(int(errors>0))
