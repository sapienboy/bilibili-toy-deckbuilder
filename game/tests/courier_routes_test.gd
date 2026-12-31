extends "res://tests/courier_balance.gd"
## 在一场普通战与三个指定守门战中重排手牌，其余出牌沿用读牌器。海图只往前看两站的图标和连线。
## 两次航程都从新档开始。每次重排都从战前存档分出一条照常出牌的旁路，核对起手、信物及战损。
## 这是发现解法后的操作回放，不估算首次通关率。按键对应当下手牌位置，点为结束回合。

func _weight(node:Dictionary,life:float,coins:int)->float:
	match node.get("service",node.kind):
		"camp":return 15. if life<.72 else 8.
		"event":return 9.
		"shop":return 11. if coins>=55 else 6.
		"freight","dock":return 7.
		"elite":return 3. if life>.8 else -12.
		"chest":return 14.
		"boss":return 0.
	return 4.

func _value(rows,j:int,col:int,life:float,gold:int,depth:int)->float:
	var here=rows[j][col]
	var score=_weight(here,life,gold)
	if depth>0 and not here.next.is_empty():
		var next=-INF
		var damage=.15 if here.kind=="fight" else (.4 if here.kind=="elite" else 0.)
		for dest in here.next:next=maxf(next,_value(rows,j+1,dest,life-damage,gold,depth-1))
		score+=next*.60
	return score

func _pick(v,pilot,page:Dictionary,starter:bool)->Dictionary:
	if page.kind!="map":return super._pick(v,pilot,page,starter)
	var d=v.d
	# 两条旧档都选了第七站篝火。锁定可见岔路，避免上一战战损变化
	# 让自动选路改进商店，导致后续海域和守门人一起换掉。
	if d.chapter==1 and d.floor==6:
		for o in page.options:
			if o.enabled and page.rows[d.floor][o.arg].kind=="camp":return o
		return _fail("第七站已无法按原路线抵达篝火")
	var best=-INF
	var pick={}
	for o in page.options:
		if not o.enabled:continue
		var w=_value(page.rows,d.floor,o.arg,float(d.hp)/d.max_hp,d.gold,2)
		if w>best:
			pick=o
			best=w
	return pick

# 守门战记录原路线败北时的敌方余血、重排后的我方余血与回合数。
# 第三章第七站两组都击败了对手，比较进入下一站前的我方余血。
const INPUTS={
	"0/3/7":["dcaa.edfa.aaaa",28,38,3],
	"0/2":["cba.bacb.dbcc.ddaa.a.ddca.eda.aa",35,21,8],
	"0/3":["becabb.ddce.babaad.aad.eedc.eedc.aac",138,19,7],
	"3/3":["bbdfafeaca.geidcdb.gfccdd.dbba.dccb.dd.beca.abbb.baacdbaaca.chiddc.aacdd",13,7,11]
}
var manual=""
var path=0
var replays=0
func _move(pilot,f,w:Dictionary,left:bool)->String:
	if manual=="":return super._move(pilot,f,w,left)
	pilot._inspect(w)
	pilot.order.read(pilot,w,f.ability_info() if w.hero==3 else {})
	for i in w.hand.size():pilot.order.seen[i]=f.hand_card(i)
	if path>=manual.length():return "?"
	path+=1
	return manual[path-1]

func _fight(v,pilot,page:Dictionary,left:bool)->Dictionary:
	var h=v.d.hero
	var act=v.d.chapter
	var key="%d/%d"%[h,act]
	var boss=v.book.is_boss(page.enemy)
	if not boss:key+="/%d"%(v.d.floor+1)
	if not INPUTS.has(key):return super._fight(v,pilot,page,left)
	var other=Voyage.new()
	if not other.load_data(v.save_data()) or other.d!=v.d:return _fail("对照开战状态不符")
	var old=super._fight(other,reader.new(h,"","plan"),other.info(),false)
	if old.is_empty():return {}
	var input=INPUTS[key]
	manual=input[0]
	path=0
	var replay=super._fight(v,pilot,page,false)
	if replay.is_empty():return {}
	if replay.hands.front()!=old.hands.front() or replay.deck!=old.deck or replay.relics!=old.relics:return _fail("战前状态不符")
	if path!=manual.length() or not replay.won:return _fail("输入记录不符")
	if not boss:
		if not old.won or old.after!=input[1] or replay.after!=input[2] or replay.rounds!=input[3]:
			return _fail("第七站战损变化 "+str([old.after,replay.after,replay.rounds]))
		if replay.after<=old.after or not replay.get("shifts",[]).is_empty():return _fail("普通战未保住下站要用的血")
		print("同档对照 ",replay.name," · 照常余血 ",old.after,"，重排后余血 ",replay.after)
		replays+=1
		manual=""
		return replay
	if old.won or old.remaining!=input[1] or replay.after!=input[2] or replay.rounds!=input[3]:
		return _fail("战损变化 "+str([h,act,old.remaining,replay.after,replay.rounds]))
	if replay.settled!=replay.max_hp or replay.shifts.size()!=1:return _fail("两管或战后回复不符")
	print("同档对照 ",replay.name," · 照常余敌血 ",old.remaining,"，重排后 ",replay.rounds," 轮胜，余血 ",replay.after)
	replays+=1
	manual=""
	return replay

func _initialize():
	reader=preload("res://tests/courier_reader.gd")
	var results=[]
	for h in [0,3]:
		var row=_sail(h,126 if h==0 else 2029,"draft")
		if row.is_empty():
			quit(1)
			return
		if not row.won or row.route.size()!=30:_fail("航程未正常结案")
		results.append(row)
		print("投递员 ",h," · 三章战斗损失 ",row.chapters.map(func(ch):return ch.loss))
	if replays!=INPUTS.size():_fail("缺少战前存档对照")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("report="):
			var file=FileAccess.open(arg.trim_prefix("report="),FileAccess.WRITE)
			if not file:_fail("无法保存报告")
			else:
				file.store_string(JSON.stringify(results))
				file.close()
	quit(int(errors!=0))
