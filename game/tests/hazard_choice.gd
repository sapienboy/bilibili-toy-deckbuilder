extends RefCounted
## 只读本轮亮出的条件、手牌和已经打出的颜色。这里没有敌人表、牌堆或战斗实例。
## 拆招与保命、击杀竞争同一个机会。锁、湿信能再解，不能为它们放弃救命的盾。
const Hand=preload("res://tests/hand_order.gd")
const RISK={"open":8.,"weak":6.,"lock":5.,"clog":4.,"burn":8.}
const SUITS=["刃","潮","星"]

# 只有本张打出后手里已有、仍付得起的牌才算收尾办法。
static func _follow(p,w,slot:int,x,suit:int,release:bool)->bool:
	for i in w.hand.size():
		if i==slot or i==x.removed or w.hand[i]=="wet":continue
		if i==w.get("sealed",-1) and not release:continue
		var c=p.book.card(w.hand[i])
		if c.cost<=x.energy and (suit<0 or c.suit==suit):return true
	return false

static func _counter(p,w,slot:int,c,x,color:int,ends:Array,set_made:bool,mixed:bool,t)->float:
	var goal=t.counter
	var last=-1 if p.colors.is_empty() else p.colors.back()
	var n=w.played+1
	var same=color==last
	if t.wound:
		# 不读预扣血。首击穿盾还在，单独加盾不能保护这次伤口。
		if not t.pending:return 0.
		if mixed:return 1.
		if p.through>0:return 0.
		var leader=w if w.targets.is_empty() else w.targets[0]
		return float(x.guard>w.block and x.guard+w.cut>=leader.hits*leader.per_hit)
	if goal.begins_with("不留残戳") or goal=="最多留一枚残戳":
		if ends.is_empty() or goal=="最多留一枚残戳" and ends.size()==1:return 1. if not t.met else 0.
		if "留两枚同色戳" in goal and ends.size()==2 and ends[0]==ends[1]:return 1.
		if ends.size()==2 and _follow(p,w,slot,x,-1,set_made):return .25
		return -1. if t.met else 0.
	for i in 3:
		if goal=="以"+SUITS[i]+"牌收尾" or goal==SUITS[i]+"牌收尾":
			if color==i:return 1. if not t.met else 0.
			if _follow(p,w,slot,x,i,set_made):return .4
			return -1.5 if t.met else 0.
		if goal=="打出"+SUITS[i]+"牌":return float(not t.met and color==i)
	if goal=="最后两张同色" or goal=="连出两张同色":
		if same:return 1. if not t.met else 0.
		if _follow(p,w,slot,x,color,set_made):return .6
		return -1.5 if t.met and goal=="最后两张同色" else 0.
	if goal.begins_with("出一张至少2费"):
		return float(not t.met and (c.cost>=2 or "同色" in goal and same))
	match goal:
		"击破敌盾","破盾或命中两次","击破钟甲或撞钟槌":
			if t.met or w.target!=0:return 0.
			if goal=="破盾或命中两次" and w.impacts+x.hits>=2:return 1.
			if c.fx.any(func(fx):return fx[0]=="pierce"):return 0.
			return minf(1.,float(x.attack)/maxi(1,w.foe_block))
		"首张出星牌":return float(w.played==0 and color==2)
		"相邻两张不重色":return -1. if t.met and same else 0.
		"打出两种花色","打齐三色":return float(not t.met and color not in p.colors)
		"先刃后潮，可隔牌","先星后潮":
			if t.met:return 0.
			var first=2 if goal=="先星后潮" else 0
			if first in p.colors:return float(color==1)
			if color==first and _follow(p,w,slot,x,1,set_made):return .9
		"至少留1能","留1能":return -1.5 if t.met and x.energy<1 else 0.
		"用完能量":return float(not t.met and x.energy==0)
		"避开恰好3张":
			if n==3:return 0. if _follow(p,w,slot,x,-1,set_made) else -1.3
			return float(n==4)
		"手里至多留2张":return float(x.hand<=2)-float(t.met)
		"手里留2张":return float(x.hand>=2)-float(t.met)
		"战技或集戳":return float(not t.met and set_made)
		"命中3次":return .4*mini(x.hits,maxi(0,3-w.impacts))
		"最多出2张":return -1. if n==3 else 0.
		"出奇数张","出偶数张，至少2张":
			var odd=goal=="出奇数张"
			if (n%2==1)==odd:return .6
			if not _follow(p,w,slot,x,-1,set_made):return -1. if t.met else -.5
		"隔张不重色":return -1. if t.met and p.colors.size()>=2 and color==p.colors[-2] else 0.
	# 对表盘、星鲸、面具等已有专门读法的招式不重复计价。
	return 0.

static func score(p,w,slot:int,c,x)->float:
	var t=w.get("threat",{})
	var sealed=w.get("sealed",-1)
	var hot=w.get("kindled",-1)
	if t.is_empty() and sealed<0 and hot<0 and "wet" not in w.hand:return 0.
	var color=w.stance if w.stance>=0 else c.suit
	var marks=w.stamps.duplicate()
	if x.tears_stamp and marks:marks.pop_back()
	var made=false
	var mixed=false
	for _k in x.stamp_count:
		marks.append(color)
		if marks.size()!=3:continue
		made=true
		mixed=0 in marks and 1 in marks and 2 in marks
		marks.clear()
	var bonus=0.
	if made and sealed>=0:
		# 本轮已无余能时，解锁只可能救下留到轮末的牌。
		var released=p.book.card(w.hand[sealed])
		if released.cost<=x.energy:bonus+=4.
		elif released.fx.any(func(fx):return fx[2]=="left"):bonus+=2.
	if mixed and "wet" in w.hand:bonus+=3. if x.energy>0 else .8
	if t.is_empty():return bonus
	if hot>=0 and (hot==slot or hot==x.removed):
		if t.pending:bonus+=6.
		return bonus
	var swing=_counter(p,w,slot,c,x,color,marks,made,mixed,t)
	var price=RISK.get(t.kind,4.)
	# 不为防止下一轮的麻烦牺牲当前这一轮。
	if p.danger>=w.hp:price*=.22
	return bonus+price*swing

static func send(p,w,slot:int,best:float)->bool:
	var t=w.get("threat",{})
	if t.get("kind")!="burn" or p._last_beacon(w,slot):return false
	if w.foe_hp<=12:return true
	if p.danger>=w.hp and p.danger-3>=w.hp:return false
	# 还有足够费用完成防御，或者这一能本来只能打出小牌时，才花邮资反灼。
	return best<12. and (p.danger<=3 or w.energy>=2)

static func keep_postage(w:Dictionary)->bool:
	# Using a card and mailing a card both spend energy. Never spend
	# the requested reserve on an optional delivery after deciding to stop.
	var t=w.get("threat",{})
	if not t.get("met",false):return false
	if t.counter in ["留1能","至少留1能"]:return w.energy==1
	return t.counter=="手里留2张" and w.hand.size()<=2
