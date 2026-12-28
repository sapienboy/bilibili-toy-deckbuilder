extends RefCounted
## The decision maker only sees the public hand, current orders and ability text.
## Weigh a second printed action, never run an action on a clone or consult a draw pile.
const HAND_LIMIT=preload("res://scripts/foundation.gd").HAND_LIMIT
const Post=preload("res://scripts/postmarks.gd")
const CardLinks=preload("res://scripts/card_links.gd")
var card_book
var hero=0
var plan=false
var factor=0.
var prior=[]
var free=0
var resource=0
var danger=0
var active=false
var attack_in_progress=false
var wing=0
var ash=0
var chips=0
var face=-1
var cash=false
var follow=false
var rang=false
var cap_reached=false
var refund=0
var growth=4
var full_burst=false
var recent_cost=-1
var open_slots=0
var seen=[]
var memo={}

static func unavailable(w:Dictionary,i:int)->bool:
	return i==w.get("sealed",-1) or w.hand[i]=="wet"

# A seal belongs to one visible slot, not to every copy of a card.
static func available_copy(w:Dictionary,id:String)->int:
	for i in w.hand.size():
		if w.hand[i]==id and not unavailable(w,i):return i
	return -1

func _visible(line:String,label:String)->int:
	for token in line.split(" "):
		if token.begins_with(label):return token.trim_prefix(label).to_int()
	return 0

func read(p,w,ability:Dictionary):
	card_book=p.book
	hero=p.hero
	plan=p.plan
	resource=p.resource
	danger=p.danger
	prior=p.colors
	free=p.free
	growth=7 if p.talent==1 else 4
	full_burst=p.awakening==1
	recent_cost=-1
	if not w.get("recent_blade","").is_empty():recent_cost=p.book.card(w.recent_blade).cost
	active=w.art_used
	attack_in_progress=(w if w.targets.is_empty() else w.targets[0]).per_hit>0
	wing=_visible(w.status,"羽")
	ash=_visible(w.status,"烬")
	chips=_visible(w.status,"筹")
	face=-1
	if hero==3 and not w.get("known_top","").is_empty():
		face=p.book.card(w.known_top).cost
	refund=0
	cap_reached=false
	if hero==3:
		for line in w.buffs:
			if line.begins_with("借运 ·"):refund=line.get_slice("返还",1).to_int()
			if line.begins_with("铃尾 ·") and "已用完" in line:cap_reached=true
	cash=hero==3 and active and ability.summary.begins_with("已用")
	follow=p.saw_follow
	rang=p.heard_bell
	# Near a kill, a delayed attack may never happen. If a crew member would
	# fall this turn, prioritise a way through the current attack.
	var horizon=clampf((w.foe_hp+w.foe_block-w.get("delay",0))/23.,.0,1.)
	if w.has_squad:horizon=maxf(.63,horizon)
	if danger>=w.hp:horizon*=.15
	factor=p.patience*horizon
	open_slots=maxi(0,HAND_LIMIT-5-int(p.extra_draw)-w.get("returning",[]).size()-w.get("extra",0))
	seen.clear()
	memo.clear()
	for id in w.hand:seen.append(p.book.card(id))

func _ok(test:String,w,x:Dictionary)->bool:
	match test:
		"":return true
		"first":return w.played==0
		"edge","sea","sky":return not prior.is_empty() and prior.back()==["edge","sea","sky"].find(test)
		"fin":return w.stamps.size()==2
		"low":return w.hp*2<=w.max_hp
		"kill":
			if w.targets.is_empty():return w.foe_hp*2<=w.foe_max
			var target=w.targets[w.target]
			return target.hp*2<=target.max_hp
		"late":return w.played>=2
		"hurt":return w.last_attack.get("loss",0)>0
		"att":return attack_in_progress
		"idle":return not attack_in_progress
		"crack":return x.crack
		"foil":return (w.foe_block if w.targets.is_empty() else w.targets[w.target].block)>0
		"rich":return x.stock>=2
		"heavy":return x.stock>=5
		"bare":return x.guard==0
		"safe":return x.guard>0
		"cross":return w.three_this_turn
		"dry":return x.energy<=0
		"tiny":return x.hand<3
		"stance":return w.stance>=0
		"in_form":return w.stance>=0
		"no_form":return w.stance<0
		"swinging":return w.stance>=0 or active
		"winged":return x.wing>=2
		"follow":return follow
		"loaded":return x.cargo>=4
		"heavyhold":return x.cargo>=8
		"emptyhold":return x.cargo==0
		"spiked":return x.stock>=3
		"anchored","woke":return active
		"asleep":return x.dream>0
		"spentash":return x.ash>=3
		"mature":return x.dream>0 and w.dream_age>=1
		"betok":return active and not cash and w.win_bet
		"betfail":return active and not cash and not w.win_bet
		"freeplay":return free>0
		"bigrack":return x.hand>=4
		"bellrang":return rang
		"before_art":return not active
		"no_dream":return x.dream==0
		"no_feather":return x.wing==0
		"full_edge":return x.stock==3
		"spare_chips":return x.chips>=2
		"cash":return cash
		"streak":return w.luck>0
		"shown":return x.face>=0
	return false

func _later(w,code:String,n:int,cost:int)->float:
	match code:
		"future":return factor*n*(5.4 if w.get("future",0)<1 else 2.7)
		"fresh":return factor*mini(n,open_slots)*(2.45 if w.get("future",0)>0 else 1.92)
		"slow":return factor*minf(n,maxf(0.,15.-w.get("slow",0)))*.64
		"wait":return factor*mini(n,w.foe_hp)*.74
		"returnhand":return factor*(1.6+float(cost<=1)) if open_slots else .0
	return 0.

func _draw_value(x:Dictionary,n:int):
	var draws=mini(n,mini(HAND_LIMIT-x.hand,x.available))
	if draws<=0:return
	# A draw with no energy can still find a zero-cost card; it does not
	# guarantee either a free play or the printed damage of a known card.
	x.bonus+=draws*(1.75 if x.energy>0 else (.95 if hero==3 else .54))
	x.hand+=draws
	x.available-=draws
	x.face=-1

func evaluate(w,c:Dictionary)->Dictionary:
	if memo.has(c.id):return memo[c.id]
	var color=w.stance if w.stance>=0 else c.suit
	var x={"stock":resource,"wing":wing,"cargo":w.cargo,"ash":ash,"chips":chips,
		"dream":w.dream,"guard":w.block,"energy":w.energy-c.cost,"hand":w.hand.size()-1,
		"available":w.draw+w.discard,
		"face":face,"crack":"破绽" in w.foe_status,"attack":0,"hits":0,"strikes":0,"bonus":0.,"kept":0.,
		"art_first":false,"pre_art":false,"reveals":false,"tears_stamp":false,"stamp_count":1,"next_hit":0,"removed":-1}
	var weakened=plan and w.get("weakened",0)>0
	var stamp=w.get("postmark",[])
	var ready=not stamp.is_empty()
	x.intercept=0
	if c.cost>0:x.energy+=refund
	for fx in c.fx:
		var code=fx[0]
		var n=int(fx[1])
		var gate=fx[2]
		if gate=="left":
			x.kept+=_later(w,code,n,c.cost)
			continue
		if gate in ["anchored","woke","cash","stance","in_form"]:x.art_first=true
		if gate=="before_art":x.pre_art=true
		if not _ok(gate,w,x):continue
		var before=x.attack
		var held=x.guard
		var contacts=x.hits
		match code:
			"a","pierce","hit","multi","rain":
				var count={"hit":2,"multi":3,"rain":5}.get(code,1)
				x.attack+=n*count
				x.hits+=count
			"b":x.guard+=n
			"heal":x.bonus+=mini(w.max_hp-w.hp,n)*2.
			"pay":x.bonus-=100. if w.hp<=n else n*1.7
			"bridge_toll":
				if w.stamps.size()==2:
					x.tears_stamp=true
					x.bonus-=2.
				else:x.bonus-=100. if w.hp<=n else n*1.7
			"draw":_draw_value(x,n)
			"e":x.energy+=n
			"borrow":
				if recent_cost<0:_draw_value(x,n)
				else:
					x.energy+=1
					x.hand+=1
					x.bonus+=2.1 if recent_cost<=x.energy else .5
			"bell":
				x.energy+=n
				_draw_value(x,n)
			"fuel":x.stock+=n
			"weak":x.bonus+=6. if danger>6 else 2.
			"open":
				x.crack=true
				x.bonus+=3.
			"stamp":
				x.stamp_count+=n
				x.bonus+=2.5
			"temp","pow","hold","stay":x.bonus+=2.5
			"vigil":
				x.art_first=true
				x.bonus+=4. if active else 1.5
			"fresh","future","slow","wait","returnhand":x.bonus+=_later(w,code,n,c.cost)
			"flash":
				x.attack+=7*n
				x.guard+=2*n
				x.hits+=n
			"uncage":
				if follow:
					x.wing=mini(6,x.wing+n)
					x.attack+=7
					x.guard+=2
					x.hits+=1
				else:x.bonus+=6. if danger>6 else 2.
			"next":x.next_hit+=n
			"slam":
				x.hits+=int(x.guard>0)
				x.attack+=x.guard
				x.guard=mini(x.guard,preload("res://scripts/fight.gd").SHIELD_AFTER_SLAM)
			"ram":
				x.hits+=int(x.guard>0)
				x.attack+=x.guard*n
				x.guard=0
			"bash":
				x.hits+=int(x.guard>=2)
				x.attack+=floori(x.guard*.5)
			"thorn","flare","red","swipe":x.attack+=n*x.stock
			"rage","spend","burn":
				x.attack+=n*x.stock
				x.bonus-=x.stock*(.80 if hero==2 else .2)
				x.stock=0
			"lit":
				var amount=ceili(x.stock*.5)
				x.attack+=n*amount
				x.stock-=amount
			"dye":x.stock+=mini(n,x.stock)
			"silk","shell":x.guard+=n*x.stock
			"dream":x.guard+=floori(x.stock*.5)
			"run":x.attack+=n*w.played
			"tail":x.guard+=n*w.played
			"free":x.attack+=n*free
			"full":x.attack+=n*x.hand
			"bag":x.guard+=n*x.hand
			"alt":
				if not prior.is_empty() and prior.back()!=color:x.wing+=n
			"feather":x.wing=mini(6,x.wing+n)
			"sword":x.attack+=n*prior.count(0)
			"wing":x.guard+=n*x.wing
			"flock":
				x.attack+=n*x.wing
				x.wing=0
			"stitch":
				if x.wing>=2:
					x.wing-=2
					x.energy+=n
			"plume_gap","plume_guard","plume_draw","plume_heal","fletch":
				var fee=2 if code=="plume_guard" else 1
				if x.wing<fee:continue
				x.wing-=fee
				match code:
					"plume_guard":x.guard+=n
					"plume_draw":x.bonus+=_later(w,"fresh",n,c.cost)
					"plume_heal":x.bonus+=mini(n,w.max_hp-w.hp)*2.
					"fletch":x.attack+=10*n
					"plume_gap":
						x.crack=true
						x.bonus+=3.
			"ballast":x.cargo=mini(24,x.cargo+n)
			"stow":
				var slot=CardLinks.heaviest(card_book,w.hand,available_copy(w,c.id),w.get("sealed",-1))
				if slot<0 or seen[slot].cost==0:
					x.cargo=mini(24,x.cargo+1)
					continue
				var fare=seen[slot].cost
				x.cargo=mini(24,x.cargo+n*fare)
				x.hand-=1
				x.removed=slot
				x.bonus+=_later(w,"returnhand",1,fare)
				if x.energy>=fare:
					x.bonus-=3. if x.hand>1 else 6.
					if danger>0 and "盾" in seen[slot].text:x.bonus-=minf(8.,danger)
			"tines":
				if x.cargo>0:
					x.cargo-=1
					x.attack+=n*2
					x.hits+=2
			"maw":
				var armor=w.foe_block if w.targets.is_empty() else w.targets[w.target].block
				if armor>0:x.attack+=armor
				else:
					x.attack+=n*x.stock
					x.stock=0
				x.hits+=int(x.attack>0)
			"store":
				var moved=mini(24-x.cargo,mini(x.guard,n))
				x.guard-=moved
				x.cargo+=moved
			"pump","steam":
				if x.cargo<4:continue
				x.cargo-=4
				if code=="steam":x.energy+=n
				else:x.guard+=n
			"launch":
				x.attack+=x.cargo*n
				x.cargo=0
			"double":x.stock+=floori(x.cargo/4.)*n
			"surge":
				if x.cargo>=6:
					x.cargo-=6
					x.attack+=3*n
					x.hits+=3
			"drain":
				x.cargo=mini(24,x.cargo+x.stock*n)
				x.stock=0
			"raft":x.attack+=floori(x.cargo/4.)*n
			"fire":x.ash+=n
			"lotus":
				if x.ash>=3:
					x.ash-=3
					x.bonus+=mini(w.max_hp-w.hp,n)*2.
				else:x.stock+=6
			"soot":x.attack+=x.ash*n
			"wash":
				var taken=mini(n,x.ash)
				x.ash-=taken
				x.stock+=taken
			"bud":x.dream=mini(36,x.dream+n)
			"ripen":
				if x.dream==0:x.stock+=n
				else:
					x.dream=mini(36,x.dream+growth)
					if w.dream_age>=2:
						x.attack+=x.dream if full_burst else floori(x.dream*.5)
						x.dream=0
						if full_burst:
							x.pre_art=true
							_draw_value(x,1)
			"cinder","kindle":
				if x.ash<3:continue
				x.ash-=3
				if code=="kindle":x.energy+=n
				else:_draw_value(x,n)
			"feed":
				var fed=mini(floori((36-x.dream)*.5),mini(x.ash,n))
				x.ash-=fed
				x.dream+=fed*2
			"lucid":x.guard+=floori(x.dream/6.)*n
			"mirror":x.attack+=floori(x.dream/6.)*n
			"wake":
				if x.dream>=6:
					x.stock+=floori(x.dream/6.)*n
					x.dream=0
			"plan","fare","show_top","roll":
				x.reveals=true
				x.bonus+=1.5
			"swap":
				var slot=CardLinks.heaviest(card_book,w.hand,available_copy(w,c.id),w.get("sealed",-1))
				if slot<0 or w.draw==0:continue
				x.removed=slot
				var price=seen[slot].cost
				x.bonus+=1.8 if price>x.energy else -.75
				if x.face>=0:x.bonus+=1. if x.face<=x.energy else -1.
				x.face=price
				x.reveals=true
			"loose_silver":
				if rang:x.guard+=n
				else:
					x.attack+=n
					x.hits+=1
			"clock_turn":
				if x.face>=0:
					x.face=-1
					x.energy+=1
				else:x.bonus+=_later(w,"future",n,c.cost)
			"swing":
				if x.energy>0 and x.hand>0:x.bonus+=2.5*n
			"coinbag":x.chips=mini(8,x.chips+n)
			"pocket":x.chips=mini(8,x.chips+floori(x.hand*.5)*n)
			"raise":x.guard+=x.chips*n
			"ante":
				x.attack+=x.chips*n
				x.chips=0
			"bank_chip","cover_chip","deal":
				if x.chips<1:continue
				x.chips-=1
				if code=="deal":_draw_value(x,n)
				else:x.bonus+=_later(w,"future" if code=="bank_chip" else "slow",n,c.cost)
			"stake":
				if x.chips>=2:
					x.chips-=2
					x.energy+=n
					_draw_value(x,n)
			"read_coin","coin":
				if code=="coin" or x.face<0:x.bonus+=n*.38+minf(n,maxi(0,danger))*.49
				elif x.face==0:x.attack+=n
				else:x.guard+=n
			"chain":x.attack+=w.luck*n
			"worth":x.guard+=w.luck*n
		if ready and stamp[0]==Post.TIDE and x.guard>held:
			x.guard+=Post.value(stamp)
			ready=false
		if ready and stamp[0]==Post.BLADE and x.attack>before and code not in ["flash","uncage","frag","fletch"]:
			x.attack+=Post.value(stamp)
			ready=false
		# Apply the visible penalty per hit of this play, never to
		# deferred damage, thorns or the next turn's printed promise.
		if x.attack>before:
			var hits=maxi(1,x.hits-contacts)
			# One "a" followed by a live "lit" or "run" is two impacts.
			x.strikes+=hits
			if weakened:x.attack=before+maxi(1,floori(.75*(x.attack-before)/hits))*hits
	if ready and c.cost>0:
		if stamp[0]==Post.STAR:_draw_value(x,Post.value(stamp))
		if stamp[0]==Post.THREE:x.intercept=Post.cut(stamp,c.cost)
	# One unit of stock can be saved for an art. Paying that unit is a real
	# choice even if the printed action refunds energy or converts it to damage.
	x.bonus+=(x.wing-wing)*.67+(x.cargo-w.cargo)*.43+(x.ash-ash)*.54+(x.dream-w.dream)*.41+(x.chips-chips)*.95
	x.bonus+=(x.energy-w.energy+c.cost)*(5.3 if x.hand else 1.1)
	memo[c.id]=x
	return x

func link(w,first,x:Dictionary)->float:
	if not plan:return 0.
	var color=w.stance if w.stance>=0 else first.suit
	var offer=0.
	var used=available_copy(w,first.id)
	var clears=w.stamps.size()+x.stamp_count-int(x.tears_stamp)>=3
	for i in seen.size():
		if i==used or i==x.removed or w.hand[i]=="wet":continue
		if i==w.get("sealed",-1) and not clears:continue
		var next=seen[i]
		if next.cost>x.energy:continue
		var value=0.
		if next.cost>w.energy-first.cost:value+=1.25
		for fx in next.fx:
			if fx[0] in ["a","hit","multi","rain","pierce"] and x.next_hit>0:value+=x.next_hit*.55
			if fx[0]=="uncage" and not follow and (x.stock+int(color==0)>=4 or first.fx.any(func(effect):return effect[0]=="flash")):value+=3.5
			if fx[0]=="borrow" and color==0 and first.kind!="power" and not first.fx.any(func(effect):return effect[0] in ["returnhand","ex"]):value+=3.
			var gate=fx[2]
			if gate in ["edge","sea","sky"] and color==["edge","sea","sky"].find(gate):value+=2.6
			elif gate=="shown" and x.reveals:value+=2.5
			elif gate=="freeplay" and first.cost==0 and not free:value+=2.
			elif gate=="loaded" and x.cargo>=4 and w.cargo<4:value+=2.5
			elif gate=="heavyhold" and x.cargo>=8 and w.cargo<8:value+=2.
			elif gate=="winged" and x.wing>=2 and wing<2:value+=2.
			elif gate=="spentash" and x.ash>=3 and ash<3:value+=2.
			elif gate=="crack" and x.crack and "破绽" not in w.foe_status:value+=2.
			if fx[0] in ["bash","ram","slam"] and x.guard>w.block:value+=minf(3.,(x.guard-w.block)*.4)
			if fx[0]=="read_coin" and x.reveals:value+=1.75
			if fx[0]=="bank_chip" and x.chips>chips and chips==0:value+=1.75
		if w.stamps.size()==1 and w.stamps[0]!=color and next.suit!=color and next.suit!=w.stamps[0] and danger>0:
			value+=2.
		offer=maxf(offer,value)
	return minf(offer,5.)
