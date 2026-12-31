extends "res://tests/courier_balance.gd"
## 平潮 126。钟伯从出海走完30站。最后一站从同一战前存档重排一次。
## 字母为当时手牌位置，句点为结束回合。第一管空后用稳舵把盾存到下一管。
const TRACE="aaea.cadb.cc.adbca.aa.cbbba.cec.acb"
var active=false
var cursor=0
var prepared=false
var ran=false

func _move(pilot,f,w:Dictionary,left:bool)->String:
	if not active:return super._move(pilot,f,w,left)
	if cursor>=TRACE.length():return "?"
	# 手动重放也按刚抽到的手牌刷新读牌器（含费用和锁定位置）。
	pilot._inspect(w)
	pilot.order.read(pilot,w,{})
	for i in w.hand.size():pilot.order.seen[i]=f.hand_card(i)
	var key=TRACE[cursor]
	cursor+=1
	if w.get("life_bar",{}).get("down",false):
		if w.turn!=5 or w.foe_hp!=177 or w.hp!=53:_fail("首管没有停在第二管边界")
		if key!=".":
			if key!="a" or w.hand[0]!="1_01" or w.energy!=1:_fail("第五轮没有在锁血后稳舵")
			prepared=true
		elif w.bank!=4 or w.block!=8:_fail("稳舵没有准备压舱")
	if w.turn==6 and w.played==0 and (w.cargo!=6 or w.phase!=2 or w.life_bar.health!=177):
		_fail("第二管生命或压舱没有正确交接")
	if cursor==TRACE.length() and (w.hp!=33 or w.life_bar.health!=23 or w.turn!=8 or w.hand[1]!="1_30"):
		_fail("鱼骨锯收尾前状态已变")
	return key

func _fight(v,pilot,page:Dictionary,left:bool)->Dictionary:
	if v.d.chapter!=3 or not v.book.is_boss(page.enemy):return super._fight(v,pilot,page,left)
	var other=Voyage.new()
	if not other.load_data(v.save_data()) or other.d!=v.d:return _fail("对照开战状态不符")
	var baseline=super._fight(other,reader.new(1,"","plan"),other.info(),false)
	if baseline.is_empty():return {}
	active=true
	var replay=super._fight(v,pilot,page,false)
	active=false
	if replay.is_empty():return {}
	if baseline.hands[0]!=replay.hands[0] or baseline.deck!=replay.deck or baseline.relics!=replay.relics:
		return _fail("开手、信物或牌组不一致")
	if not replay.won or replay.settled!=v.d.max_hp or not prepared or cursor!=TRACE.length():
		return _fail("未完成重放")
	if not baseline.won or baseline.after!=28 or baseline.rounds!=9 or replay.after!=33 or replay.rounds!=8:
		return _fail("两路战损需要重查")
	print("同档对照 · 照常9轮余28，稳舵压舱后8轮余33，结算后 ",replay.settled)
	ran=true
	return replay

func _initialize():
	reader=preload("res://tests/courier_reader.gd")
	var result=_sail(1,126,"draft")
	if not ran or not result.get("won",false):_fail("没有正常结案")
	quit(int(errors!=0))
