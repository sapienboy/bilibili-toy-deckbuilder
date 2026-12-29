extends "res://tests/voyage_pilot.gd"
## 同一读牌规则用于新旧牌面。只用当前手牌、可见牌顶、已打出的牌和敌招。
## 本脚本只负责打牌，不影响供给、选路或后续航程的随机数。

class ReadOrder extends "res://tests/hand_order.gd":
	var slot=-1
	var previous_cost=-1
	var margins=[]

	func choose_slot(w:Dictionary,i:int):
		slot=i
		memo.clear() # 同名副本的免费标记和留手位置可能不同。
		margins.clear()
		for j in seen.size():
			if j==i or unavailable(w,j) or j==w.kindled:continue
			for fx in seen[j].fx:
				if fx[2]=="left":
					margins.append(fx)
					break

	func _ok(test:String,w,x:Dictionary)->bool:
		var color=seen[slot].suit
		match test:
			"reprise":return prior.size()>=2 and prior[-2]==color and prior[-1]!=color
			"other":return not prior.is_empty() and prior[-1]!=color
			"used":return w.art_used
			"early":return w.played<2
			"under_fire":return w.hits>=2 and w.per_hit>0
			"unbroken":return w.turn>1 and w.last_attack.get("loss",0)==0
			"full_guard":return w.turn>1 and w.last_attack.get("loss",0)==0 and w.last_attack.get("hits",0)>0
			"returned":return w.get("returned_blade",false)
			"at_anchor":return w.get("bank",0)>0
			"reading":return not margins.is_empty()
			"two_pages":return margins.size()>=2
			"on_credit":return w.future+w.extra+w.delay+w.slow+w.returning.size()>0
			"on_show":return x.face>=0
			"no_show":return x.face<0
			"saved_fare":return x.chips>0
			"top_free":return x.face==0
			"top_paid":return x.face>0
			"on_tail":return w.played>0 and previous_cost==0
			"vacant":return x.hand<=1
		return super._ok(test,w,x)

func _init(who:int,route:String,policy:String):
	super(who,route,policy)
	order=ReadOrder.new()

func observe(w:Dictionary,i:int):
	var c=order.seen[i]
	colors.append(c.suit)
	names.append(c.id.trim_suffix("+"))
	hit_cards.append("伤" in c.text or "追斩" in c.text)
	paid+=c.cost
	free+=int(c.cost==0)
	order.previous_cost=c.cost

# 只看界面明确显示的伤害、抵挡和得盾。随机、换顶、抽牌后再读牌面的效果
# 不试瞄。顺爪抽到哪张、是否响铃，都等实际抽到再决定下一张。
func _public_preview(f,w,c,i:int,mixed:bool)->Dictionary:
	if hero==3 and mixed:return {}
	for fx in c.fx:
		if fx[0] in ["coin","twocoin","read_coin","plan","fare","roll","sink","swap","stash","show_top","page_draw","blade_draw","cheap_draw"]:return {}
		if fx[0]=="draw" and c.fx.any(func(op):return op[0] in ["echo_left","echo_right","pages","page_ink"] or op[2] in ["top_free","top_paid","reading"]):return {}
	return f.outlook(i,w.target)

func _dearest(w,omit:int)->int:
	var pos=-1
	for j in w.hand.size():
		if j==omit or HandOrder.unavailable(w,j):continue
		if pos<0 or order.seen[j].cost>order.seen[pos].cost:pos=j
	return pos

# 只数确定会留在手中的牌。收回和置顶都不会直接打出那张牌。
func _adjust(w,c,x):
	for fx in c.fx:
		if not order._ok(fx[2],w,x):continue
		var n=fx[1]
		match fx[0]:
			"recall","reel":
				var id=w.recent_blade if fx[0]=="recall" else w.get("last_sword","")
				if id!="":x.hand+=1
			"batter":x.guard-=mini(3,x.guard)
			"haul":order._draw_value(x,1+(n if x.cargo>=2 else 0))
			"unload":
				var spent=mini(2,x.cargo)
				x.cargo-=spent
				x.guard+=n*spent
			"pages":x.guard+=order.margins.size()*n
			"page_ink":x.stock+=order.margins.size()*n
			"stash":
				var pos=_dearest(w,order.slot)
				if pos>=0:
					x.removed=pos
					x.face=book.card(w.hand[pos]).cost
					x.hand-=1
			"sink":x.face=-1 # 新亮的牌要等出完再看。
			"market_guard":x.guard+=maxi(0,x.face)*n
			"market_hit":x.attack+=maxi(0,x.face)*n
			"change":x.guard+=mini(2,x.chips)*n

func _remaining(w,i:int,removed:int,energy:int)->Array:
	var available=[]
	for j in w.hand.size():
		if j==i or j==removed or HandOrder.unavailable(w,j):continue
		var other=order.seen[j]
		if other.cost<=energy:available.append(other)
	return available

# 下张能否换色、折返或合印，只按明牌算。未翻开的牌不列入手牌预算。
func _sequence(w,c,x,mixed:bool,available:Array)->float:
	var follow=0.
	var suit=c.suit
	for other in available:
		if mixed and hero==0 and other.suit==w.stamps[1]:follow=maxf(follow,6.)
		if w.stamps.size()==1 and w.stamps[0]!=suit and other.suit!=suit and other.suit!=w.stamps[0]:
			follow=maxf(follow,4.)
		if not colors.is_empty() and other.suit==colors.back() and other.suit!=suit and _profile(other).has("reprise"):
			follow=maxf(follow,4.)
		if c.cost==0 and _profile(other).has("on_tail"):follow=maxf(follow,3.)
		if suit==0 and not _profile(c).has("ex") and not _profile(c).has("returnhand") and _has_any(_profile(other),["recall","reel"]):
			follow=maxf(follow,3.)
	if w.stamps.is_empty() and x.energy>=0:
		var cost=[100,100,100]
		for other in available:cost[other.suit]=mini(cost[other.suit],other.cost)
		if cost[(suit+1)%3]+cost[(suit+2)%3]<=x.energy:follow=maxf(follow,2.)
	return follow

# 一手能付齐三色时，先处理不需要的牌顶，再把高费牌留给顺爪。
# 只比较手中实价与当前明牌。新翻出的费用和可能的回能不计入这手预算。
func _market(w,c,x,mixed:bool,available:Array)->float:
	var tags=_profile(c)
	if not _has_any(tags,["sink","price","stash"]):return 0.
	var costs=[100,100,100]
	var expensive=false
	for j in w.hand.size():
		if j==order.slot or HandOrder.unavailable(w,j):continue
		var other=order.seen[j]
		expensive=expensive or other.cost>=2
		if j!=x.removed:costs[other.suit]=mini(costs[other.suit],other.cost)
	var needs=0
	for i in 3:
		if i!=c.suit and i not in w.stamps:needs+=costs[i]
	var fits=c.suit not in w.stamps and (w.stamps.size()<2 or mixed) and needs<=x.energy
	var benefit=5. if fits else 0.
	if mixed and tags.has("stash") and expensive:benefit+=8.
	if mixed and tags.has("price") and order.face>0:benefit+=5.
	if tags.has("sink"):
		if fits and expensive and available.any(func(next):return _profile(next).has("stash")):benefit+=8.
		if order.face>0 and available.any(func(next):return _profile(next).has("price")):
			benefit-=5.*order.face
	if tags.has("price") and order.face>=2:benefit+=4.
	if tags.has("stash") and not mixed and order.face>=2:benefit-=5.
	return benefit

func _special(w,c,x,mixed:bool,available:Array,guard:int)->float:
	var benefit=0.
	match hero:
		0:
			var last=w.get("last_sword","") if _profile(c).has("reel") else w.recent_blade
			if last!="" and _has_any(_profile(c),["borrow","recall","reel"]):
				var blade=book.card(last)
				if blade.cost<=x.energy:benefit+=2.+float(blade.cost==0)
			if c.suit==0:benefit+=1.
			benefit+=1.2*maxi(0,x.stock-resource)
		1:
			benefit+=minf(3.,strike_count+1.)*maxi(0,x.stock-resource)
			if guard>0:benefit+=minf(strike_count,3.)*1.35
			var bank=w.get("bank",0)
			for power in w.powers:bank+=power.values.get("mooring",0)
			for fx in c.fx:
				if fx[0] in ["bank","mooring"]:bank+=fx[1]
			# 先留够挨打的盾，只有余量可以压舱。
			var spare=maxi(0,guard-danger)
			benefit+=.8*mini(24-x.cargo,mini(spare,bank))
			if guard>0 and available.any(func(next):return _has_any(_profile(next),["bash","slam","batter"])):
				benefit+=minf(3.,guard*.45)
		2:
			benefit+=2.*(x.stock-resource)
			if c.suit==2 and 2 not in colors:benefit+=2.*book.values.ink
			if not order.margins.is_empty():
				var copies=[int(mixed),0]
				for fx in c.fx:
					if fx[0]=="echo_left":copies[0]+=fx[1]
					if fx[0]=="echo_right":copies[1]+=fx[1]
				for side in 2:
					var note=order.margins[-side]
					# 抄下的穿盾和护盾已在试瞄中，额外只数现在能用的能量或抽牌。
					if note[0]=="future":benefit+=5.*copies[side]*note[1]
					if note[0]=="fresh":benefit+=2.*copies[side]*note[1]
		3:
			benefit+=_market(w,c,x,mixed,available)
			if c.cost==0:benefit+=3.
			if not order.cap_reached and x.stock+int(c.cost==0)>=4:benefit+=5.
			if mixed:benefit+=4.
			var known=order.face
			for fx in c.fx:
				match fx[0]:
					"sink":
						benefit+=1. if known>=0 else 0.
						known=-1
					# 按牌面顺序先报价再抽。抽走以后不再假设新牌顶的费用。
					"price":benefit+=minf(8-order.chips,maxi(0,known)*fx[1])
					"draw","fare","plan","show_top","cheap_draw","bell":known=-1
					"stash":
						if x.removed>=0:
							known=book.card(w.hand[x.removed]).cost
							var price=order.seen[x.removed].cost
							benefit+=3. if mixed or price>x.energy else -1.
							if available.any(func(next):return _has_any(_profile(next),["price","top_paid"])) and price>0:benefit+=2.
	return benefit

func _score(f,w,c,i:int)->float:
	order.choose_slot(w,i)
	var x=order.evaluate(w,c)
	_adjust(w,c,x)
	var color=c.suit
	var mixed=w.stamps.size()==2 and w.stamps[0]!=w.stamps[1] and color not in w.stamps
	var shown=_public_preview(f,w,c,i,mixed)
	var attack=x.attack
	var guard=x.guard-w.block
	var target=w.targets[w.target] if not w.targets.is_empty() else {"hp":w.foe_hp,"block":w.foe_block}
	var current=w.life_bar.health if w.target==0 and w.has("life_bar") else target.hp
	var lethal=attack>=current+target.block
	if not shown.is_empty():
		attack=shown.loss+.55*shown.armor+shown.spill
		guard=shown.shield if shown.shield>0 else mini(0,guard)
		lethal=shown.loss>=current
		if "自身倒下" in shown.text:return -INF
	var available=_remaining(w,i,x.removed,x.energy)
	var extra=x.bonus-x.kept+order.link(w,c,x)
	extra+=_sequence(w,c,x,mixed,available)+_special(w,c,x,mixed,available,guard)
	if c.kind=="power" and w.turn<=2:extra+=6.
	if c.cost==0:extra+=3.
	if guard>0 and danger>0:extra+=2.
	var score=.82*attack+minf(maxi(0,danger),guard+x.intercept)*1.44+extra+c.rank*.4
	score+=_seal(w,color)+_reply_score(w,c,color,x)+_rule(w,c,color,x.hits,guard)
	score/=1.+maxi(0,c.cost-1)*.39
	if cue in ["摆锤","落砂","裁时"] and not lethal:score+=_clock_fit(w,c,x,color)
	if cue=="风祷":score+=_wind_fit(w,c,x,color)
	if cue=="追邮":score+=_charge_fit(w,c,x)
	score+=_opening_order(w,c,x,color)+Hazard.score(self,w,i,c,x)
	if lethal:score+=50.
	return score

func move(f,w:Dictionary)->String:
	_inspect(w)
	var target=_target(w)
	if target!=w.target:return TARGETS[target]
	if w.pattern in ["hymn","hush","wind","sunwing"] and w.intent=="已打断":return "."
	if cue=="摆锤" and w.dial_ok and w.targets[1].alive and w.played>=w.ticks:return "."
	order.read(self,w,f.ability_info() if hero==3 else {})
	for i in w.hand.size():order.seen[i]=f.hand_card(i)
	var chosen=-1
	var best=-INF
	for i in w.hand.size():
		if not f.can_use(i):continue
		var score=_score(f,w,order.seen[i],i)
		if score>best:
			best=score
			chosen=i
	return "." if best<0. or chosen<0 else HAND[chosen]
