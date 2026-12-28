extends RefCounted
## 难度抽样专用。只按这手已见的牌、当前敌人意图、战技面板和公开航线决策。
## 不做预演，不读下一招、牌堆顺序、种子、待开奖励或奇遇编号。分数仅给动作排序。
const Book=preload("res://scripts/book.gd")
const HandOrder=preload("res://tests/hand_order.gd")
const Hazard=preload("res://tests/hazard_choice.gd")
const Gifts=preload("res://scripts/keeper_gifts.gd")
const HAND="abcdefghij"
const TARGETS="0<>"
const SUITS=["刃","潮","星"]
var book=Book.new()
var order=HandOrder.new()
var patience=0.
var comparison=""
var extra_draw=false
var _last_deck=[]
var _ingredients={}
var _profiles={}
var heard_bell=false
var saw_follow=false
var plan:bool
var rush:bool
var strike:bool
const RANDOM_SEED=20261227
var random_hand:bool
var chooser=RandomNumberGenerator.new()
var hero:int
var colors=[]
var names=[]
var hit_cards=[]
var previous_count=0
var master_sea=-1
var guard_grade=0
var round_sets=0
var long_chain=false
var paid=0
var free=0
var round_no=-1
var resource=0
var danger=0
var strike_count=0
var cue=""
var detail=""
var talent=-1
var awakening=-1
var letter=false
var send_first=false

func _init(who:int,_route:String,policy:String):
	hero=who
	plan=policy in ["plan","tempo"]
	patience=1. if policy=="plan" else (.65 if policy=="basic" else 0.)
	rush=policy=="rush"
	strike=policy=="strike"
	random_hand=policy=="random"
	chooser.seed=RANDOM_SEED

func embark(d:Dictionary):
	round_no=-1
	extra_draw=15 in d.relics
	colors.clear()
	master_sea=d.map_id if d.difficulty==5 else -1
	guard_grade=int(d.page.elite)
	var quick=0
	for id in d.get("deck",[]):quick+=int(book.card(id).cost==0)
	long_chain=hero==3 or quick>=2
	talent=d.talent
	awakening=d.awakening
	send_first=letter and (d.mail_count<3 or not d.delivery.is_empty())

# Every source is paired with a use for it on an owned or offered card.
const LINKS=[
	[["feather","alt","bird","uncage"],["winged","plume_guard","plume_gap","plume_heal","plume_draw","wing","stitch","flock","fletch"]],
	[["flash","fletch","fuel"],["uncage","follow"]],
	[["ballast","store","boiler","stow"],["heavyhold","launch","pump","steam","raft","surge","double","tines"]],
	[["fire","burn","lit","fog"],["spentash","feed","cinder","kindle","wash","soot","lotus"]],
	[["coinbag","pocket","credit"],["spare_chips","stake","bank_chip","cover_chip","ante","raise","deal"]],
	[["plan","fare","show_top","roll","swap"],["shown","read_coin","clock_turn"]],
	[["bud","feed"],["mature","asleep","mirror","wake","ripen"]],
	[["suit0"],["borrow"]],
	[["expensive"],["stow"]],
	[["open","plume_gap"],["crack","frag","quill"]],
	[["b","slow","hold"],["bash","slam","ram","store","safe"]]
]

func _profile(c:Dictionary)->Dictionary:
	if _profiles.has(c.id):return _profiles[c.id]
	var result={}
	result["suit"+str(c.suit)]=1
	for fx in c.fx:
		result[fx[0]]=1
		if fx[2]!="":result[fx[2]]=1
		if fx[0]=="vigil":result["hold"]=1
	if c.cost==0:result["free_card"]=1
	if c.cost>=2:result["expensive"]=1
	_profiles[c.id]=result
	return result

func _has_any(tags:Dictionary,options:Array)->bool:
	for tag in options:
		if tags.has(tag):return true
	return false

func _fit(c:Dictionary,deck:Array)->float:
	if _last_deck!=deck:
		_last_deck=deck.duplicate()
		_ingredients.clear()
		for id in deck:
			for tag in _profile(book.card(id)):_ingredients[tag]=_ingredients.get(tag,0)+1
	var tags=_profile(c)
	var value=0.
	for pair in LINKS:
		if _has_any(tags,pair[0]) and _has_any(_ingredients,pair[1]):value+=1.35
		if _has_any(tags,pair[1]):
			value+=1.35 if _has_any(_ingredients,pair[0]) else -.65
	for i in 3:
		if tags.has(["edge","sea","sky"][i]) and _ingredients.get("suit"+str(i),0)>=2:value+=.7
	if tags.has("freeplay") and _ingredients.get("free_card",0)>=2:value+=1.
	if _has_any(tags,["draw","fresh","returnhand","future","e","bell"]):value+=1.55
	if tags.has("left"):value+=.65
	if tags.has("expensive") and _ingredients.get("expensive",0)*3>=deck.size():value-=2.
	if _has_any(tags,[["flash","fletch","fuel","wing"],["thorn","shell","hold","fuel"],
		["dye","mirror","bud","fuel"],["run","zero","cash","streak"]][hero]):value+=1.25
	return clampf(value,-2.,5.)

func _build(c:Dictionary,deck:Array)->float:
	# Judge the printed effects. A word like “只能” does not grant energy.
	var tags=_profile(c)
	var draws=_has_any(tags,["draw","fresh","inkling","returnhand"])
	var energy=_has_any(tags,["e","future","swing","steam","kindle","stitch","clock_turn","hedge","bank_chip"])
	var value=c.rank*2.+float(c.cost==0)*1.5+float(draws)+float(energy)
	if not plan and comparison!="cards":return value
	var i=int(c.id.trim_suffix("+").get_slice("_",1))
	value+=_fit(c,deck)
	if c.id.ends_with("+"):value+=2.
	if c.cost>=2:value-=1.8
	if c.kind=="power":value+=1.2
	if _has_any(tags,["weak","heal"]):value+=2.
	if hero==3 and c.cost==0:value+=3.
	if i<4:value+=[[0,3,2,1],[1,2,3,0],[2,3,3,0],[3,3,2,0]][hero][i]
	# Keep a two-cost finisher for a long cat turn. Removing both starter
	# copies can otherwise leave a deck of draws with no way to close.
	if hero==3 and i==3 and deck.count("3_03")+deck.count("3_03+")==1:value+=8.
	if deck.count(c.id)>=2 and c.rank>0:value-=1.
	return value

func _trinket(id:int)->float:
	if not plan and comparison!="relics":
		return 8. if id in [0,2,5,6,9,15] else (6. if id in range(36+6*hero,42+6*hero) else 4.)
	if id in [[37,40],[43,44,47],[49,50],[57,58]][hero]:return 15.
	if id in [0,5,8,9,11,16,32,61,62,67,69,77]:return 14.
	if id in [1,2,3,6,7,10,12,15,17,18,19,21,24,25,33,35,64,68]:return 11.
	if id in range(36+6*hero,42+6*hero):return 10.
	if hero==3 and id in [13,20]:return 13.
	return 7.

# All keeper offerings share a category. Compare their trigger requirements
# with the current deck, never the number assigned to their border.
func _gift_value(id:int,d:Dictionary)->float:
	var gift=book.relic(id)
	var value=6.
	var sizes=[0,0,0]
	var cheap=0
	var heavy=0
	var kept=0
	var back=0
	var multi=0
	for key in d.deck:
		var c=book.card(key)
		var tags=_profile(c)
		sizes[c.suit]+=1
		cheap+=int(c.cost==0)
		heavy+=int(c.cost>=2)
		kept+=int(tags.has("left"))
		back+=int(_has_any(tags,["returnhand","stow"]))
		multi+=int(_has_any(tags,["hit","rain","multi","flash","tines"]))
	var line=gift.text
	var total=float(maxi(1,d.deck.size()))
	for i in 3:
		if SUITS[i]+"牌" in line or SUITS[i]+"邮" in line:
			value+=clampf(6.*sizes[i]/total-1.8,-1.5,1.5)
	if "三色" in line or "异色" in line:
		value+=clampf(10.*sizes.min()/total-1.7,-2.,1.6)
	if "同色" in line:value+=clampf(7.*sizes.max()/total-2.5,0.,1.6)
	if ("回复" in line and "生命" in line) or "回血" in line:value+=1. if d.hp*2<d.max_hp else .35
	if "留盾" in line or "保留" in line and "护盾" in line:value+=1.5 if hero==1 else .35
	if "零费" in line and not ("没有零费" in line or "未用过零费" in line):value+=minf(2.,cheap*.55)-1.
	if not plan and comparison!="relics":return value
	if "至少2费" in line or "至少2能" in line or "花2能" in line:
		value+=minf(1.5,heavy*.7) if heavy else -4.
	if "轮末" in line:value+=minf(2.,kept*.85) if kept else -1.
	if "收回" in line:value+=minf(2.,back*.95) if back else -1.
	if "命中" in line or "每段牌击" in line:value+=minf(2.,multi*.6)
	if "第4张" in line or "第2张牌若比" in line:value+=minf(1.8,cheap*.5)
	if "没有零费" in line or "未用过零费" in line:value-=minf(2.,cheap*.6)
	if "寄" in line and (d.chapter>=2 or not d.mail_count):value-=2.
	if "每轮" in line and ("得" in line or "抽" in line):value+=.55
	return value

# At a fork the pilot receives only the visible icon and its own supplies.
# A label, event id, actual enemy, formation, drop, keeper and sea name are
# never inputs. Equal choices follow the order in which the map offers them.
func _node(life:float,gold:int,chapter:int,icon:String)->float:
	match icon:
		"boss":return 20.
		"camp":return 14. if life<.72 else 5.
		"chest":return 12.
		"shop":return 10. if gold>=60 else (6. if gold>=30 else 2.)
		"event":return 8. if plan else 6.
		"freight":return 13. if letter else 6.
		"dock":return 6.
		"elite":return 9. if plan and life>.83 and chapter<3 else 2.
	return 5.5

func _port(d,p,o)->float:
	var ratio=float(d.hp)/d.max_hp
	match o.action:
		"voy_last_path":
			if d.max_hp-d.hp>=17:return float(o.arg==1)
			var heavy=0
			for key in d.deck:heavy+=int(book.card(key).cost>=2)
			return float(o.arg==(2 if plan and heavy*4>=d.deck.size() else 0))
		"voy_last_rest":
			if o.arg==0:return 10. if d.max_hp-d.hp>=8 else 1.
			return 7. if o.arg==1 else 4.
		"voy_last_knock","voy_last_open":return 1.
		"voy_region":return 1.
		"voy_node":return _node(ratio,d.gold,d.chapter,o.get("service",o.kind))
		"voy_challenge":
			if o.arg==1:return 10. if d.hp+10<=d.max_hp else 0.
			return 4. if o.arg==2 and plan else 2.
		"voy_camp":
			if o.arg==0:return 11. if ratio<(.74 if plan else .82) else 1.
			return 7. if o.arg==1 else 5.
		"voy_relic":return _gift_value(o.arg,d) if Gifts.valid(o.arg) else _trinket(o.arg)
		"voy_card","voy_deck":
			var c=book.card(o.card)
			var value=_build(c,d.deck)
			# Spending a feather or ash on healing competes with attacks.
			# Prioritize it when wounded, not merely on seeing the verb.
			if plan and ratio<.5 and _has_any(_profile(c),["lotus","plume_heal"]):value+=2.
			if p.kind=="erase":
				# Keep a way to play each color. A lean deck with no tide
				# cannot even start a three-suit cut against a counterattack.
				if plan:
					var count=_ingredients.get("suit"+str(c.suit),0)
					if count<=1:value+=24.
					elif count==2:value+=5.
				return -value
			if p.kind=="upgrade" and plan:
				value+=float("盾" in c.text)*1.6+float("抽" in c.text)*.7
			return value
		"voy_skip":return (7. if d.deck.size()<16 else 10.) if plan else (4. if d.deck.size()>18 else 0.)
		"voy_buy":
			if o.kind=="relic":return _trinket(o.relic)
			if o.kind=="card":return _build(book.card(o.card),d.deck)-(7. if plan else 3.)
			if o.kind=="upgrade":return 9. if plan else 4.
			return 4. if plan and d.deck.size()>=10 else -1.
		"voy_stamp":
			if letter:return float(o.arg==d.chapter-1)
			if not plan:return float(o.arg==0)
			if d.chapter==3:return float(o.arg==2)
			var pick=2 if d.gold<36 else (1 if d.deck.size()>13 else 0)
			return float(o.arg==pick)
		"voy_talent":
			var build=[[1,1],[1,1],[0,0],[1,0]][hero]
			if plan and hero==3 and d.chapter==1:
				var free_cards=0
				for id in d.deck:free_cards+=int(book.card(id).cost==0)
				# Light Paw needs successful zero-cost bets to pay for itself.
				build[0]=0 if 3*free_cards>=d.deck.size() else 1
			if comparison in ["first","second","talents"]:
				var other=comparison=="talents" or d.chapter==(1 if comparison=="first" else 2)
				return float(o.arg==int(other))
			return float(o.arg==build[d.chapter-1]) if plan else float(o.arg==0)
		"voy_event":
			# Only weigh what the current choice discloses. No hidden id or follow-up lookup.
			if letter and "船票" in o.label and "带它走" in o.label:return 7.
			if letter and "心灯的油" in o.label:return 6.
			var loss=o.desc.begins_with("失去")
			var paid=o.desc.begins_with("付")
			if not plan:
				if loss:return 1. if ratio<.8 else 2.
				if paid:return 3. if d.gold>=70 else 1.5
				return 4.
			var benefit=4.
			if "回复" in o.desc and "生命" in o.desc:benefit=9. if ratio<.65 else (5. if ratio<.85 else 1.)
			elif "生命上限" in o.desc:benefit=6.
			elif "升级" in o.desc:benefit=6.
			elif "移除" in o.desc:benefit=5. if d.deck.size()>10 else 3.
			elif "信物" in o.desc or "传说" in o.desc:benefit=8.
			elif "史诗" in o.desc:benefit=7.
			elif "获得" in o.desc and "邮贝" in o.desc:benefit=5. if d.gold<35 else 3.
			if loss:benefit-=5. if ratio<.7 else 2.
			if paid:benefit-=3. if d.gold<45 else 1.
			return benefit
		"voy_bounty":
			if ratio<.82 and p.get("payout",-1)==1 and o.arg==1:return 10.
			if "信物" in o.desc:return 9.
			if "升级" in o.desc:return 7.
			return 3.
		"voy_freight":return float(o.arg==(0 if plan else 2))
		"voy_dock":return 5. if o.arg==0 and d.gold>35 else float(o.arg==2)
		"voy_receive":return 3. if o.arg==0 else 1.
		"voy_leave":return 0.
	return 1.

func pick(d:Dictionary,p:Dictionary)->Dictionary:
	var best=-INF
	var chosen={}
	for o in p.options:
		if not o.enabled or o.action=="voy_cancel":continue
		var value=_port(d,p,o)
		if value>best:
			best=value
			chosen=o
	return chosen

func _inspect(w):
	if round_no!=w.turn:
		round_no=w.turn
		round_sets=w.combo_count
		previous_count=colors.size()
		names.clear()
		hit_cards.clear()
		paid=0
		free=0
		colors.clear()
		heard_bell=false
		saw_follow=false
	saw_follow=saw_follow or "追斩" in w.log
	heard_bell=heard_bell or "响铃" in w.log
	resource=int(w.resource.get_slice(" ",1).get_slice("/",0))
	if strike:return
	var leader=w if w.targets.is_empty() else w.targets[0]
	cue=leader.intent.get_slice(" ",0)
	detail=w.mechanic if w.targets.is_empty() else leader.trait
	# Only the active move at each living target's inspection mark.
	danger=-w.block-w.cut
	strike_count=0
	for actor in ([w] if w.targets.is_empty() else w.targets):
		if not actor.get("alive",true) or actor.per_hit<=0:continue
		danger+=actor.per_hit*actor.hits
		strike_count+=actor.hits

func _target(w)->int:
	if strike or w.targets.is_empty():return w.target
	if not plan:
		# 普通读招者会尝试打掉首个发光部位，打破后回本体。
		# 守门人变体没有部位，也不做伤害预算或绕去打另一个部位。
		if not w.has_squad and w.targets.size()>1 and w.targets[1].alive:return 1
		return w.target
	if w.has_squad:
		# 风祷没能压下时，祭司本人的威胁远高于同阵的残血随从。
		if cue=="风祷" and comparison!="prior_elites" and w.targets[0].alive:return 0
		var choice=w.target
		var best=-1.
		for i in w.targets.size():
			var t=w.targets[i]
			if not t.alive:continue
			var score=(5.+t.per_hit*t.hits)/(t.hp+t.block+1.)
			if "复仇" in t.intent or "续线" in t.intent:score+=.25
			if i==0 and comparison!="prior_hazards" and not w.get("threat",{}).get("met",true):
				score+=.22 if "盾" in w.threat.counter else .08
			if score>best:
				best=score
				choice=i
		return choice
	# Parts have visible descriptions. A late detour rarely repays its damage.
	if w.enemy in range(11,17) and w.foe_hp*2>w.foe_max:
		var part=[1,2,1,2,2,2][w.enemy-11]
		# A deck with cheap follow-ups can profit from going well past
		# the mark. A costlier deck makes better use of the extra slot.
		if w.enemy==14 and long_chain:part=1
		if w.targets[part].alive:return part
	return 0

# Reachability of an exact printed cost using just the visible hand. A
# draw, an uncertain refund or a card on top of the deck is never assumed.
func _can_spend(w,amount:int,omit:int=-1)->bool:
	if amount<0 or amount>w.energy:return false
	var totals=1
	for i in w.hand.size():
		if i==omit or HandOrder.unavailable(w,i):continue
		totals|=totals<<book.card(w.hand[i]).cost
	return (totals & (1<<amount))!=0

func _clock_fit(w,c,x:Dictionary,color:int)->float:
	match cue:
		"摆锤":
			if w.dial_ok:return 0.
			if w.played+1<w.ticks and x.energy<=0 and w.hand.size()>1:
				if not w.hand.any(func(id):return book.card(id).cost==0):return -28.
			if w.played+1==w.ticks and w.stamps.size()==2 and w.stamps[0]!=w.stamps[1] and color not in w.stamps:return 12.
		"落砂":
			var gap=w.ticks-paid
			if gap<0:return 0.
			if c.cost==gap:return 18.
			if not _can_spend(w,gap):return 0.
			if c.cost>gap:return -85.
			return 8. if _can_spend(w,gap-c.cost,w.hand.find(c.id)) else -30.
		"裁时":
			var gap=w.energy-w.ticks
			if gap<0:return 0.
			var spare=x.energy
			if spare==w.ticks:return 15.
			if gap==0 and w.played>0:return -85.
			if c.cost>gap and _can_spend(w,gap):return -40.
	return 0.

func _knocks(w,x:Dictionary,color:int)->int:
	# A blade postmark strengthens an existing hit. The next draw and a wager are
	# unknown. Only printed attacks and our visible suit/stock count here.
	var hits=maxi(int(x.attack>0),x.hits)
	if plan and comparison!="prior_hazards":hits=x.get("strikes",hits)
	if hero==0:
		hits+=int(w.stance==0)
		hits+=floori((x.stock+int(color==0))/4.)
	return hits

func _opening_order(w,c,x:Dictionary,color:int)->float:
	match w.pattern:
		"hymn":
			if plan:
				var needed=w.phase+1-w.impacts
				if needed<=0:return 0.
				var hits=_knocks(w,x,color)
				if hits==needed:return 32.
				if hits>needed:return -9.
				# The courier can fill a missing beat with a sword form
				# or a loaded cannon without spending another card.
				if hero in [0,1]:return 18.*hits
				return 0.
			if w.impacts+x.hits==w.phase+1:return 22.
			if w.impacts+x.hits>w.phase+1 and w.impacts<w.phase+1:return -9.
		"hush":
			var gain=maxi(-8,mini(15,x.guard-w.block))
			gain+=x.intercept
			return gain
		"sunwing":
			if w.played+1>=w.phase+1:return 19. if color not in colors else -12.
			if w.hand.filter(func(id):return book.card(id).suit==c.suit).size()>1:return 4.
		"wind":
			var tail=colors.slice(maxi(0,colors.size()-w.wind_goal+1))
			return 13. if color not in tail else -8.
	return 0.

func _seal(w,color:int)->float:
	# Only value an available follow-up. Unspent sets survive a turn.
	if w.stamps.size()<2:return .55 if color not in w.stamps else .25
	var group=w.stamps+[color]
	var value=0.
	if group.count(2)>=2:value=1.5 if w.draw+w.discard>0 else .5
	elif group.count(1)>=2:value=1.5 if danger>2 else .8
	elif group.count(0)>=2:value=1.7
	else:value=(3. if danger>4 else 1.5)+float(hero==0 and awakening==1)*4.
	if group.count(color)==3:value*=2.
	return value

func _reply_score(w,c,color:int,x:Dictionary)->float:
	var reply=w.get("response",{})
	if reply.is_empty():return 0.
	match reply.title:
		"合钳":return 8. if color==0 else -2.
		"追风":return 12. if colors and color!=colors.back() else -4.
		"牵线":
			if colors and colors.back()==color and w.stamps.size()<2 and x.energy<=0:return -6.
		"回拨":
			if x.energy==0 and w.played+1==w.last_attack.get("rhythm",0):return -3.
		"汲潮":
			if x.hand<2 and w.stars>0 and x.attack<12:return -5.
		"烫鳞":
			if (w.enemy==110 and colors and colors.back()==color) or (w.enemy!=110 and w.ban==color):return -5.
	return 0.

# Only a visible instruction changes these priorities. Remember our own inputs,
# not the encounter's internal challenge counters.
func _sea_rule(w,c,color:int,hit:bool,block:int)->float:
	if master_sea<0:return 0.
	# Rank, sea, elite emblem and current phase are public. The current hint
	# tells us whether this rule applies now; some patrols have a different one.
	var grade=w.phase+1 if book.is_boss(w.enemy) else guard_grade
	match master_sea:
		0:
			if "带盾命中" in detail and (w.block==0 and block>0 or w.block>0 and hit):return 3.
		1:
			if "收帆" not in detail:return 0.
			if grade==0:return 3. if hit_cards and hit not in hit_cards else 0.
			var last_hit=grade==3
			if hit_cards.is_empty():return 3. if hit!=last_hit else 0.
			if hit==last_hit and hit_cards.back()!=last_hit:return 3.
		2:
			if not names or "借脸" not in detail:return 0.
			var name=c.id.trim_suffix("+")
			var repeats=name in names
			if grade==0:repeats=names.back()==name
			if grade==2:repeats=names[0]==name
			return -5. if repeats else 0.
		3:
			if "回摆" not in detail or previous_count==0 or w.energy!=c.cost:return 0.
			var count=colors.size()+1
			var safe=count!=previous_count
			if grade==1:safe=(count-previous_count)%2!=0
			if grade==2:safe=count>previous_count if previous_count<=2 else count<previous_count
			if grade==3:safe=absi(count-previous_count)==1
			return 2. if safe else -4.
		4:
			if "三色" in detail and w.stamps.size()==2:
				return 3. if w.stamps.count(color)==2 or color not in w.stamps and w.stamps[0]!=w.stamps[1] else 0.
		5:
			if "叩关" in detail and "叩关已解" not in detail and hit:return 3.
	return 0.

func _signature(w,c:Dictionary,x:Dictionary)->float:
	# The final plate reads the printed suits *left* in hand. A stance
	# changes an outgoing mark, never a remaining card's printed color.
	var suits=[]
	var out=HandOrder.available_copy(w,c.id)
	for i in w.hand.size():
		if i==out or i==x.removed:continue
		var printed=book.card(w.hand[i]).suit
		if printed>=0 and printed not in suits:suits.append(printed)
	var known=""
	if x.removed>=0 and _profile(c).has("swap"):known=w.get("known_top","")
	if _profile(c).has("borrow"):known=w.get("recent_blade","")
	if known!="":
		var printed=book.card(known).suit
		if printed>=0 and printed not in suits:suits.append(printed)
	var change=suits.size()-w.kept_suits.size()
	if change>=0:return 3.+change*w.per_hit
	# Unknown draws can rescue a missing color, but never guarantee one.
	var draws=x.hand>w.hand.size()-1-int(x.removed>=0)
	return change*(w.per_hit+5.)*(.70 if draws else 1.)

func _last_beacon(w,slot:int)->bool:
	if w.enemy!=109 or slot not in range(w.hand.size()):return false
	var suit=book.card(w.hand[slot]).suit
	if suit<0:return false
	if "留一张"+SUITS[suit]+"牌" not in w.mechanic:return false
	for i in w.hand.size():
		if i!=slot and book.card(w.hand[i]).suit==suit:return false
	return true

# Two distinct stamps may already be present at the start of the turn.
# Pay for all three cards from the visible hand, without counting any refund
# or future draw. Set aside cards which move a second card or add a stamp.
func _can_reseal(w,c,x:Dictionary)->bool:
	if x.tears_stamp or x.removed>=0 or c.fx.any(func(op):return op[0]=="stamp"):return false
	var omit=HandOrder.available_copy(w,c.id)
	var cheapest=[w.energy+1,w.energy+1,w.energy+1]
	for i in w.hand.size():
		if i==omit or w.hand[i]=="wet":continue
		# In this branch the first card completes a set, releasing a lock.
		var card=book.card(w.hand[i])
		if card.fx.any(func(op):return op[0] in ["stamp","swap","stow"]):continue
		cheapest[card.suit]=mini(cheapest[card.suit],card.cost)
	cheapest.sort()
	return c.cost+cheapest[0]+cheapest[1]<=w.energy

func _stars_rule(w,c,color:int)->float:
	# Check whether the visible response would still hold at the end of
	# this action. A stamp printed on a card arrives before the final one.
	var x=order.evaluate(w,c)
	var ready=false
	var next_ready=false
	match w.enemy:
		15:
			if not w.targets[1].alive:return 4. if w.stars>0 and w.stamps.size()==2 and not x.tears_stamp else 0.
			if not w.targets[2].alive:return 0.
			var marks=w.stamps.duplicate()
			ready=marks.size()==2 and marks[0]!=marks[1]
			if x.tears_stamp:marks.pop_back()
			for fx in c.fx:
				if fx[0]=="stamp":
					for i in fx[1]:
						marks.append(color)
						if marks.size()==3:marks.clear()
			marks.append(color)
			next_ready=marks.size()==2 and marks[0]!=marks[1]
			if plan and ready and not next_ready and _can_reseal(w,c,x):return 0.
		108:
			ready=w.played>=2 and paid>0 and paid%2==0
			next_ready=w.played>=1 and paid+c.cost>0 and (paid+c.cost)%2==0
			if w.played==0 and c.cost==1:return 3.
		109:
			if _last_beacon(w,w.hand.find(c.id)) or _last_beacon(w,x.removed):
				return -38. if x.hand<w.hand.size() else -22.
			return 4. if "留一张"+SUITS[c.suit]+"牌" in w.mechanic else 1.
	if ready and not next_ready:return -34.
	if not ready and next_ready:return 15.
	return 0.

func _rule(w,c,color:int,hits:int,block:int)->float:
	var first=colors[0] if colors else -1
	var last=colors.back() if colors else -1
	var fresh=color not in colors
	var count=w.played+1
	var value=0.
	if w.enemy in [15,108,109]:return _stars_rule(w,c,color)
	match cue:
		"压印","涂日","落款":
			var progress=w.mechanic_progress
			if comparison=="last_unread":return 0.
			if cue=="压印":
				if progress.get("met",false):return 0.
				if hits>0 and color not in w.get("ink_colors",[]):value=11.
				if hits>0 and order.evaluate(w,c).attack>=w.foe_block:value=maxf(12.,value)
			elif cue=="涂日":
				if w.pure_stamp:return 0.
				if w.stamps.count(color)==2 and not order.evaluate(w,c).tears_stamp:return 17.
				if last>=0 and color!=last:value=10.
				elif last>=0:value=-23. if progress.get("met",false) else -6.
			else:
				value=_signature(w,c,order.evaluate(w,c))
				if color==last and w.hand.count(c.id)>=2:value-=15.
		"已打断":
			if plan and "最后2张同色" in detail and last!=color:value=-25.
		"钟鸣","沉击":value=8. if hits>0 and w.target==0 else 0.
		"三叠钟","锯浪":value=hits*4.
		"禁声潮":value=block*1.1
		"俯冲","灯阵","寒灯":value=9. if fresh else -3.
		"裂日":value=9. if first>=0 and first!=color else 0.
		"剪风","缚手":value=10. if last==color else 0.
		"操丝":
			if not w.order.is_empty():value=10. if color==w.order[0] else 0.
		"换面":
			if count>w.phase:
				var correct=(first==color)==(w.turn%2==1)
				value=7. if correct else -5.
				# A mismatch gives up protection the current hand has earned.
				if plan and not correct and (first==last)==(w.turn%2==1) and w.played>w.phase:
					value-=16.
		"穿针":
			if fresh and SUITS[color] in detail.left(5):value=10.
		"摆锤":
			if count>w.ticks and w.targets[1].alive and w.dial_ok:value=-12.
			elif count==w.ticks:value=6.
		"落砂":
			if paid+c.cost==w.ticks:value=7.
			elif paid+c.cost>w.ticks:value=-12.
		"裁时":
			if w.energy-c.cost==w.ticks:value=6.
			elif w.energy==w.ticks and c.cost>0 and w.played>0:value=-12.
		"逆鳞","烛焰":
			if color==w.ban:value=-21. if plan and w.scales==0 else -7.
		"冻鳞","碎镜":
			if color==last:value=-22. if plan and w.scales==0 else -8.
		"齐射","迷风","引火":
			if not colors:value=9. if color==2 else -5.
		"亮相":
			if 1 not in colors:value=15. if color==1 else -2.*hits
		"捶打":value=7. if fresh and color==1 else 0.
		"反击":value=-3.*hits
		"角毒":value=-5. if color==w.ban else 0.
		"弦刺","铁羽":value=-7. if c.cost==w.energy else 0.
		"上弦":value=-7. if count==3 and w.energy==c.cost else 0.
		"掠帆":value=-4. if count>2 else 0.
		"宫火":value=10. if color==2 and c.cost==w.energy else 0.
		"结霜","窥梦":
			var start=0 if cue=="结霜" else 2
			if start not in colors:value=6. if color==start else 0.
			elif color==1:value=6.
	if w.played>=5 and ("留戳" in detail or "不留残戳" in detail) and w.stamps.is_empty() and w.energy<=c.cost:value-=7.
	return value

func _charge_fit(w,c,x:Dictionary)->float:
	if x.tears_stamp:return -9.
	if w.stamps.size()==2:return 9.
	if w.stamps.is_empty() and w.combo_count>round_sets:
		# 不假设一定抽到零费牌，只数手里能否再付一组。
		var costs=[]
		for i in w.hand.size():
			if not HandOrder.unavailable(w,i):costs.append(book.card(w.hand[i]).cost)
		costs.erase(c.cost)
		costs.sort()
		if costs.size()<2 or costs[0]+costs[1]>x.energy:return -26.
	return 0.

func _wind_fit(w,c,x:Dictionary,color:int)->float:
	var goal=-1
	for i in 3:
		if "以"+SUITS[i]+"牌收尾" in detail or "以"+SUITS[i]+"收尾" in detail:
			goal=i
			break
	if goal<0:return 0.
	var last_ok=not colors.is_empty() and colors.back()==goal
	var omitted=false
	var follow=false
	var finishing=false
	var available=false
	for i in w.hand.size():
		if HandOrder.unavailable(w,i):continue
		var id=w.hand[i]
		if id==c.id and not omitted:
			omitted=true
			continue
		var other=book.card(id)
		if other.cost<=x.energy:
			follow=true
			if other.suit==goal:finishing=true
		if other.suit==goal and other.cost<=w.energy:available=true
	# 留一张付得起的收尾牌。手中只有一张时先出其他颜色。
	if color==goal:
		if plan and follow and not finishing and w.stance<0 and x.energy>0:return -20.
		return 15.
	if finishing:return 2.
	if not x.tears_stamp and w.stamps.size()==2 and w.stamps[0]!=w.stamps[1] and color not in w.stamps:return -3.
	if last_ok:return -23.
	if available:return -18.
	return 0.

# Estimate only printed effects. Unknown draws and coin flips have no guaranteed payoff.
func _value(w,c)->float:
	var color=w.stance if w.stance>=0 else c.suit
	var x=order.evaluate(w,c)
	var hits=x.hits
	var attack=x.attack
	var block=x.guard-w.block+x.intercept
	var extra=x.bonus-x.kept+order.link(w,c,x)
	var gain=maxi(0,x.stock-resource)
	if strike:return attack+float(c.cost==0)*4.+c.rank
	match hero:
		0:
			if color==0:gain+=1
			if resource+gain>=4:attack+=10
			extra+=gain*1.2
		1:
			extra+=gain*minf(3.,strike_count+1.)
			if block>0:extra+=minf(strike_count,3.)*1.35
		2:
			if color==2 and color not in colors:gain+=3
			extra+=gain*2.
		3:
			if c.cost==0:gain+=1
			extra+=gain*2.2
			if resource+gain>=4 and not order.cap_reached:extra+=4.
	if c.kind=="power":extra+=6. if w.turn<=2 else 1.
	# Spent shield also loses its future use for a cannon or a retained turn.
	var score=attack*.82+minf(maxi(0,danger),block)*1.44+extra+c.rank*.4
	if block>0 and danger>0:score+=2.
	if not x.tears_stamp:score+=_seal(w,color)
	# 基础打法也会照着眼前的意图做一件事（如破钟甲、跟面具、停在刻度）。
	# 选择部位、覆海变招、寄信、按角色构筑仍属于完整规划。
	if not plan and (book.is_boss(w.enemy) or guard_grade>0):
		score+=_rule(w,c,color,hits,block)
	if plan:
		score+=_reply_score(w,c,color,x)
		score+=_rule(w,c,color,hits,block)
		if not x.tears_stamp or master_sea!=4:score+=_sea_rule(w,c,color,attack>0,block)
		var live=w.targets[w.target] if not w.targets.is_empty() else {}
		var threshold=live.get("hp",w.foe_hp)+live.get("block",w.foe_block)
		if attack>=threshold and threshold>0:score+=40.
		if block>0 and hero==1 and w.block==0 and w.energy>=2:score+=2.
		if hero==2 and color==2 and color not in colors:score+=2.
		if hero==3 and c.cost==0:score+=3.
		if hero==3 and c.art==3 and w.played<2 and w.hand.size()>1:score-=4.
	if c.cost==0:score+=3.
	score/=1.+maxi(0,c.cost-1)*.39
	if plan and cue in ["摆锤","落砂","裁时"] and attack<w.foe_hp+w.foe_block:
		score+=_clock_fit(w,c,x,color)
	score+=_opening_order(w,c,x,color)
	if cue=="蓄势" and "打出星牌" in detail and color==2 and w.per_hit>0:score+=13.
	if cue=="蓄势" and "连出两张同色" in detail and (c.cost>=2 or (colors and color==colors.back())):score+=7.
	if cue=="盾撞" and w.foe_block>7 and "信箱盾" in detail and x.attack>0:score+=minf(w.foe_block,x.attack)
	if plan and comparison!="prior_elites" and cue=="风祷":score+=_wind_fit(w,c,x,color)
	if comparison!="prior_elites" and cue=="追邮":score+=_charge_fit(w,c,x)
	return score

func _art(f,w,slot:int)->int:
	if w.art_used:return -1
	var opts=f.ability_info().options
	var lead=order.evaluate(w,book.card(w.hand[slot])) if slot>=0 else {}
	if plan and w.pattern=="hymn" and w.impacts<w.phase+1:
		var needed=w.phase+1-w.impacts
		if needed==1 and hero==1 and opts[1].enabled:return 1
		if slot>=0:
			var suit=book.card(w.hand[slot]).suit
			var hits=_knocks(w,lead,suit)
			if hits==needed:return -1
			if hero==0 and suit==0 and hits+1==needed and opts[0].enabled:return 0
	if comparison!="last_unread" and hero==0 and slot>=0:
		if cue=="压印" and lead.hits>0 and not w.mechanic_progress.met:
			for suit in [1,2,0]:
				if suit not in w.get("ink_colors",[]) and opts[suit].enabled:return suit
		if cue=="涂日" and not w.pure_stamp:
			if not lead.tears_stamp and w.stamps.size()==2 and w.stamps[0]==w.stamps[1] and opts[w.stamps[0]].enabled:return w.stamps[0]
			if colors:
				for suit in [1,2,0]:
					if suit!=colors.back() and opts[suit].enabled:return suit
		if cue=="落款" and opts[2].enabled and w.hand.size()<5:return 2
	if plan and lead.get("pre_art",false) and (hero!=1 or w.cargo<w.foe_hp+w.foe_block):
		return -1
	match hero:
		0:
			if slot<0:return -1
			var c=book.card(w.hand[slot])
			# 三色截击是剑式说明里的基本操作。两枚异色已在手，缺色且敌人要打才补。
			if not lead.tears_stamp and w.stamps.size()==2 and w.stamps[0]!=w.stamps[1]:
				var missing=3-w.stamps[0]-w.stamps[1]
				if missing!=c.suit and opts[missing].enabled and ((danger>=4 and lead.energy>0) or awakening==1):return missing
			if opts[1].enabled and danger>3 and not (resource==3 and c.suit==0) and (plan or c.suit!=0):return 1
			if opts[0].enabled and (w.foe_hp<=8 or talent==0 and resource==2):return 0
		1:
			if opts[1].enabled and w.cargo>=w.foe_hp+w.foe_block and w.target==0:return 1
			if opts[2].enabled and w.hp<=w.max_hp-4 and (danger>=3 or slot<0):return 2
			if plan and lead.get("art_first",false) and opts[0].enabled and w.cargo<16 and danger<=0:return 0
			if opts[1].enabled and (w.cargo>=12 or w.foe_hp<=9):return 1
			if opts[0].enabled and slot<0 and danger+mini(w.block,10)<=0:return 0
			if opts[1].enabled and slot<0 and w.cargo>=6 and w.hp>=w.max_hp-3:return 1
		2:
			if opts[1].enabled and (w.foe_hp<=w.dream or w.dream_age>=2 or w.dream>=24):return 1
			if plan and lead.get("art_first",false) and opts[0].enabled and w.dream==0 and resource<w.foe_hp:return 0
			if opts[0].enabled and slot<0 and w.dream_age<2 and resource<w.foe_hp and (w.dream==0 or talent==0 and danger>0):return 0
		3:
			if plan and opts[2].enabled and lead.get("art_first",false):return 2
			if plan and lead.get("reveals",false) and order.face<0:return -1
			var best=-1
			var chance=0
			for i in 2:
				if not opts[i].enabled:continue
				var pct=int(opts[i].desc.split("命中率")[1].get_slice("%",0))
				if pct>chance:
					chance=pct
					best=i
			if chance>=(70 if plan else 85) or best>=0 and plan and talent==1 and w.art_count==0:return best
			if opts[2].enabled and (slot<0 or w.luck>=2):return 2
	return -1

# When the ink target changes, the other enemies may announce different
# attacks. Commit to a target until a card, art, mail or end of turn.
var aimed_for_action=false
func move(f,w:Dictionary)->String:
	# 随手出牌不读敌招、牌效和战技。每打完一张从手牌左端重看，能付费就打，
	# 没有能出的牌才结束回合。选路、补给和战后选牌沿用 basic 的同一套偏好。
	if rush or random_hand:
		var playable=[]
		for i in w.hand.size():
			if not f.can_use(i):continue
			if rush:return HAND[i]
			playable.append(i)
		# 随机组只在所有可负担的牌位间等概率抽取，不会主动跳过。
		if playable.is_empty():return "."
		return HAND[playable[chooser.randi_range(0,playable.size()-1)]]
	_inspect(w)
	order.read(self,w,f.ability_info() if hero==3 else {})
	var target=w.target if aimed_for_action else _target(w)
	aimed_for_action=target!=w.target
	if aimed_for_action:return TARGETS[target]
	if not strike and w.pattern in ["hymn","hush","wind","sunwing"] and w.intent=="已打断":return "."
	if not strike and cue=="摆锤" and w.dial_ok:
		# The relaxed window also covers one *fewer* card. A successful
		# reading at its lower edge is not a reason to waste the turn.
		if not plan:return "."
		if w.targets[1].alive and w.played>=w.ticks:return "."
	# Optional single-decision checks. Never change the main panel's policy
	# after seeing which individual voyages failed.
	if comparison=="shear" and cue=="已打断" and "最后2张同色可打断剪风" in detail:return "."
	if comparison=="judge" and cue=="裁时" and w.energy==w.ticks and w.played>0:return "."
	var chosen=-1
	var best=-INF
	for i in w.hand.size():
		if not f.can_use(i):continue
		var card=book.card(w.hand[i])
		var score=_value(w,card)
		if plan and comparison!="prior_hazards":
			score+=Hazard.score(self,w,i,card,order.evaluate(w,card))
		if score>best:
			best=score
			chosen=i
	if not strike and best<0.:chosen=-1
	var hot=w.get("kindled",-1)
	if plan and comparison!="prior_hazards" and hot>=0 and f.can_mail(hot):
		if Hazard.send(self,w,hot,best):return HAND[hot].to_upper()
	var art=-1 if strike else _art(f,w,chosen)
	if art>=0:return str(art+1)
	# Sending still spends one energy. Do not undo a solved balance
	# simply because the last payable card looks unhelpful.
	if plan and cue=="裁时" and w.played>0 and w.energy==w.ticks:
		return "." if chosen<0 else HAND[chosen]
	if plan and comparison!="prior_hazards" and Hazard.keep_postage(w):
		return "." if chosen<0 else HAND[chosen]
	if send_first and w.can_mail and w.energy>0 and (w.played==0 or w.energy==1):
		var send=-1
		var worst=INF
		for i in w.hand.size():
			if not f.can_mail(i) or _last_beacon(w,i):continue
			var candidate=book.card(w.hand[i])
			var value=_value(w,candidate)+2.*order.evaluate(w,candidate).kept
			if value<worst:
				worst=value
				send=i
		if send>=0:return HAND[send].to_upper()
	if plan and w.can_mail and w.hand and w.energy==1 and (chosen<0 or danger<=0 and best<7.):
		var index=chosen if chosen>=0 else 0
		while index<w.hand.size() and not f.can_mail(index):index+=1
		if index<w.hand.size() and not _last_beacon(w,index) and order.evaluate(w,book.card(w.hand[index])).kept<=0.:
			return HAND[index].to_upper()
	if chosen<0:return "."
	return HAND[chosen]

# Lowercase plays a hand slot. Uppercase mails it through the player's postage action.
static func valid_key(w:Dictionary,key:String)->bool:
	if key.length()!=1:return false
	if key in TARGETS or key in ".123":return true
	return HAND.find(key.to_lower()) in range(w.hand.size())

func apply(f,w:Dictionary,key:String)->bool:
	if not valid_key(w,key):return false
	if key in TARGETS:return f.aim(TARGETS.find(key))
	if key==".":return f.end_turn()
	if key in "123":return f.ability(int(key)-1)
	if key in HAND.to_upper():return f.mail(HAND.find(key.to_lower()))
	var i=HAND.find(key)
	if i not in range(w.hand.size()):return false
	observe(w,i)
	return f.play(i)

# A main-scene replay submits its move through UI actions instead. Keep both
# paths on the same memory of this turn's public cards.
func observe(w:Dictionary,i:int):
	var c=book.card(w.hand[i])
	colors.append(w.stance if w.stance>=0 else c.suit)
	names.append(c.id.trim_suffix("+"))
	hit_cards.append("伤" in c.text or "追斩" in c.text)
	paid+=c.cost
	free+=int(c.cost==0)
