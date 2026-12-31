extends RefCounted
## 只看这次摆出来的牌。相同花色、同为攻击，甚至同样用舱，都可以是不同选择。

# 只有明确是收益的数值才能直接比较。打几段、付什么代价、能否反复用都要保留。
const GAINS=["a","b","pierce","hold","open","draw","blade_draw","page_draw","feather","fuel","burn"]

static func _covers(a:Dictionary,b:Dictionary)->bool:
	if a.cost!=b.cost or a.suit!=b.suit or a.kind!=b.kind:return false
	if a.fx.size()!=b.fx.size() or a.fx.is_empty():return false
	for i in a.fx.size():
		var x=a.fx[i]
		var y=b.fx[i]
		if x==y:continue
		if x[0]!=y[0] or x[0] not in GAINS or x[1]<y[1]:return false
		# 留手和主动打出是两种时机。其他条件相异也照留，除非同样收益无条件可得。
		if x[2]!=y[2] and (x[2]!="" or y[2]=="left"):return false
	return true

static func _replaceable(book,a:Dictionary,b:Dictionary)->bool:
	if not _covers(a,b):return false
	if a.id.ends_with("+") or b.id.ends_with("+"):return a.id.ends_with("+")==b.id.ends_with("+")
	# 原牌很像，升级后却走向不同的时机或用途时，两张都留。
	return _covers(book.card(a.id+"+"),book.card(b.id+"+"))

static func _overlap(book,cards:Array)->Array:
	for i in 3:
		for j in i:
			if _replaceable(book,cards[i],cards[j]):return [j,i]
			if _replaceable(book,cards[j],cards[i]):return [i,j]
	# 三张都靠同一道条件才能拿到额外收益，如都在等敌人连击。
	for effect in cards[0].fx:
		var gate=effect[2]
		if gate=="" or not cards[1].fx.any(func(e):return e[2]==gate):continue
		if gate=="other" and cards.any(func(c):return c.suit!=cards[0].suit):continue
		if gate=="on_tail" and cards.any(func(c):return c.cost==0):continue
		if cards[2].fx.any(func(e):return e[2]==gate):return [2,1,0]
	return []

# 只在原签的同品级、同已见范围内换一位。沿用已掷出的签，不推进航程的随机序列。
# 主动换牌时 pools 只有玩家指定的位置，其余两张必须留在原位。
static func refine(book,ids:Array,pools:Dictionary,roll:int):
	var cards=ids.map(func(id):return book.card(id))
	for i in _overlap(book,cards):
		if not pools.has(i):continue
		var original=cards[i]
		var only_suit=cards.filter(func(c):return c.suit==original.suit).size()==1
		var suffix="+" if ids[i].ends_with("+") else ""
		var viable=[]
		for base in pools[i]:
			var id=base+suffix
			if id in ids:continue
			cards[i]=book.card(id)
			if only_suit and cards[i].suit!=original.suit:continue
			if _overlap(book,cards).is_empty():viable.append(id)
		if not viable.is_empty():
			ids[i]=viable[roll%viable.size()]
			return
		cards[i]=original
