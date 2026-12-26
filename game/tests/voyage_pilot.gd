extends RefCounted
## 难度抽样专用。只按这手已见的牌、当前敌人意图、战技面板和公开航线决策。
## 不做预演，不读下一招、牌堆顺序、种子、待开奖励或奇遇编号。分数仅给动作排序。
const Book=preload("res://scripts/book.gd")
const HAND="abcdefghij"
const REPLY="klmnopqrst"
const TARGETS="0<>"
const SUITS=["刃","潮","星"]
var book=Book.new()
var plan:bool
var rush:bool
var hero:int
var seas:String
var colors=[]
var names=[]
var hit_cards=[]
var previous_count=0
var master_sea=-1
var guard_grade=0
var paid=0
var free=0
var round_no=-1
var resource=0
var danger=0
var through=0
var strike_count=0
var cue=""
var detail=""
var talent=-1
var awakening=-1
var letter=false
var send_first=false

func _init(who:int,route:String,policy:String):
	hero=who
	seas=route
	plan=policy=="plan"
	rush=policy=="rush"

func embark(d:Dictionary):
	round_no=-1
	colors.clear()
	master_sea=d.map_id if d.difficulty==5 else -1
	guard_grade=int(d.page.elite)
	talent=d.talent
	awakening=d.awakening
	send_first=letter and (d.mail_count<3 or not d.delivery.is_empty())

# 选牌按角色各自公开的牌面组合。优先轻牌、弱化和可轮转的牌，避免把起手塞满高费。
func _build(c:Dictionary,deck:Array)->float:
	var value=c.rank*2.+float(c.cost==0)*1.5+float("抽" in c.text)+float("能" in c.text)
	if not plan:return value
	var i=int(c.id.trim_suffix("+").get_slice("_",1))
	var preferred=[
		[5,6,8,22,26,29,30,32,41,42,44,45,46,47,48,49,51],
		[4,8,10,14,17,22,26,27,29,30,34,36,40,42,43,45,47,48,50],
		[5,6,10,15,17,21,22,25,27,30,31,34,36,37,38,40,41,45,49,51],
		[5,6,7,12,16,17,18,22,24,25,26,27,31,32,38,39,44,45,46,50,51]
	]
	if i in preferred[hero]:value+=4.
	if c.id.ends_with("+"):value+=2.
	if c.cost>=2:value-=1.8
	if c.kind=="power":value+=1.2
	if "虚弱" in c.text or "回复" in c.text or "回" in c.text and "血" in c.text:value+=2.
	if hero==3 and c.cost==0:value+=3.
	if i<4:value+=[[0,3,2,1],[1,2,3,0],[2,3,3,0],[3,3,2,0]][hero][i]
	# Keep a two-cost finisher for a long cat turn. Removing both starter
	# copies can otherwise leave a deck of draws with no way to close.
	if hero==3 and i==3 and deck.count("3_03")+deck.count("3_03+")==1:value+=8.
	if deck.count(c.id)>=2 and c.rank>0:value-=1.
	return value

func _trinket(id:int)->float:
	if not plan:
		return 8. if id in [0,2,5,6,9,15] else (6. if id in range(36+6*hero,42+6*hero) else 4.)
	if id in [[37,40],[43,44,47],[49,50],[57,58]][hero]:return 15.
	if id in [0,5,8,9,11,16,32,61,62,67,69,77]:return 14.
	if id in [1,2,3,6,7,10,12,15,17,18,19,21,24,25,33,35,64,68]:return 11.
	if id in range(36+6*hero,42+6*hero):return 10.
	if hero==3 and id in [13,20]:return 13.
	return 7.

func _port(d,p,o)->float:
	var ratio=float(d.hp)/d.max_hp
	match o.action:
		"voy_region":return 10. if int(seas[d.chapter-1])==o.arg else -10.
		"voy_node":
			match o.kind:
				"boss":return 20.
				"camp":return 14. if ratio<.72 else (8. if d.map_id==3 else 5.)
				"chest":return 12.
				"shop":return 10. if d.gold>=60 else (6. if d.gold>=30 else 2.)
				"event":
					if letter and o.label=="托运":return 13.
					return 8. if plan and not o.has("dock") else 6.
				"elite":return 9. if plan and ratio>.83 and d.chapter<3 and not o.has("formation") else 2.
			return 5.5
		"voy_challenge":
			if o.arg==1:return 10. if d.hp+10<=d.max_hp else 0.
			return 4. if o.arg==2 and plan else 2.
		"voy_camp":
			if o.arg==0:return 11. if ratio<(.74 if plan else .82) else 1.
			return 7. if o.arg==1 else 5.
		"voy_relic":return _trinket(o.arg)
		"voy_card","voy_deck":
			var c=book.card(o.card)
			var value=_build(c,d.deck)
			if p.kind=="erase":return -value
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
			var pick=2 if d.gold<36 else (1 if d.deck.size()>13 and d.map_id!=3 else 0)
			return float(o.arg==pick)
		"voy_talent":
			var build=[[1,1],[1,1],[0,0],[1,0]][hero]
			return float(o.arg==build[d.chapter-1]) if plan else float(o.arg==0)
		"voy_event":
			# 同价同序。没进过的奇遇不拿效果表当攻略。
			if letter and "船票" in o.label and "带它走" in o.label:return 7.
			if letter and "心灯的油" in o.label:return 6.
			if "失去" in o.desc:return 1. if ratio<.8 else 2.
			if "邮贝" in o.desc:return 3. if d.gold>=70 else 1.5
			return 4.
		"voy_bounty":
			if ratio<.82 and "包扎" in o.label:return 10.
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
		previous_count=colors.size()
		names.clear()
		hit_cards.clear()
		paid=0
		free=0
		colors.clear()
	resource=int(w.resource.get_slice(" ",1).get_slice("/",0))
	if rush:return
	var leader=w if w.targets.is_empty() else w.targets[0]
	cue=leader.intent.get_slice(" ",0)
	detail=w.mechanic if w.targets.is_empty() else leader.trait
	through=maxi(0,int(leader.intent.get_slice("首击穿盾",1))-w.cut) if plan and "首击穿盾" in leader.intent else 0
	# Only the active move at each living target's inspection mark.
	danger=-w.block-w.cut
	strike_count=0
	for actor in ([w] if w.targets.is_empty() else w.targets):
		if not actor.get("alive",true) or actor.per_hit<=0:continue
		danger+=actor.per_hit*actor.hits
		strike_count+=actor.hits

func _target(w)->int:
	if not plan or w.targets.is_empty():return w.target
	if w.has_squad:
		var choice=w.target
		var best=-1.
		for i in w.targets.size():
			var t=w.targets[i]
			if not t.alive:continue
			var score=(5.+t.per_hit*t.hits)/(t.hp+t.block+1.)
			if "复仇" in t.intent or "续线" in t.intent:score+=.25
			if score>best:
				best=score
				choice=i
		return choice
	# Parts have visible descriptions. A late detour rarely repays its damage.
	if w.foe_hp*2>w.foe_max:
		var part=[1,2,1,2,2,2][w.enemy-11]
		# A cat can play well beyond one extra card. Removing the pendulum
		# prevents overload for the whole battle; a wider clock window cannot.
		if w.enemy==14 and hero==3:part=1
		if w.targets[part].alive:return part
	return 0

func _seal(w,color:int)->float:
	if through>0 and w.stamps and color not in w.stamps:
		if w.stamps.size()==1:return 2.+through*.35
		if w.stamps[0]!=w.stamps[1]:return 10.+through
	if w.stamps.size()<2:
		return 1.3 if color not in w.stamps else 0.
	var group=w.stamps+[color]
	if group.count(2)>=2:return 7. if w.energy<=2 else 4.
	if group.count(1)>=2:return 5. if danger>2 else .5
	if group.count(0)>=2:return 4. if danger<5 else 2.
	return (10. if danger>4 else 2.)+float(hero==0 and awakening==1)*4.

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

func _rule(w,c,color:int,hits:int,block:int)->float:
	var first=colors[0] if colors else -1
	var last=colors.back() if colors else -1
	var fresh=color not in colors
	var count=w.played+1
	var value=0.
	match cue:
		"钟鸣","沉击":value=8. if hits>0 and w.target==0 else 0.
		"三叠钟","锯浪":value=hits*4.
		"禁声潮":value=block*1.1
		"俯冲","灯阵","寒灯":value=9. if fresh else -3.
		"裂日":value=9. if first>=0 and first!=color else 0.
		"剪风","缚手":value=10. if last==color else 0.
		"操丝":
			if not w.order.is_empty():value=10. if color==w.order[0] else 0.
		"换面":
			if count>w.phase:value=7. if (first==color)==(w.turn%2==1) else -5.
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
		"鲸歌","吞星","吞梦","吞日":
			if w.stars>0:
				if w.enemy==109 and ("出"+SUITS[color]+"牌" in detail or "张"+SUITS[color]+"牌" in detail):value=9.
				if w.enemy==108 and (paid%2)+c.cost>=2:value=5.
				if w.enemy==15 and w.stamps.size()==2:value=4.
		"逆鳞","烛焰":
			if color==w.ban:value=-7.
		"冻鳞","碎镜":
			if color==last:value=-8.
		"齐射","迷风","引火":
			if not colors:value=9. if color==2 else -5.
		"亮相","捶打":value=7. if fresh and color==1 else 0.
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
	if w.played>=5 and "留戳" in detail and w.stamps.is_empty() and w.energy<=c.cost:value-=7.
	return value

# Estimate only printed effects. Unknown draws and coin flips have no guaranteed payoff.
func _value(w,c)->float:
	var color=w.stance if w.stance>=0 else c.suit
	var hits=0
	var attack=0
	var block=0
	var extra=0.
	var gain=0
	for fx in c.fx:
		var n=int(fx[1])
		if fx[2]!="":
			match fx[2]:
				"first":
					if w.played>0:continue
				"safe":
					if w.block==0:continue
				"late":
					if w.played<2:continue
				"att":
					if strike_count==0:continue
				"edge","sea","sky":
					if not colors or colors.back()!=["edge","sea","sky"].find(fx[2]):continue
				_:continue
		match fx[0]:
			"a","pierce","hit","multi","rain":
				var repeat={"hit":2,"multi":3,"rain":5}.get(fx[0],1)
				attack+=n*repeat
				hits+=repeat
			"b":block+=n
			"fuel":gain+=n
			"heal":extra+=minf(w.max_hp-w.hp,n)*2.
			"pay":extra-=n*1.7
			"draw":extra+=minf(2,n)*1.6 if w.hand.size()<9 else 0.
			"e","bell":extra+=6.*n
			"weak":extra+=6. if danger>6 else 2.
			"open","temp","pow","future","stamp":extra+=3.
			"flash":attack+=10*n
			"slam","ram":attack+=w.block*n
			"bash":attack+=floori(w.block*.5)
			"thorn","flare","red","swipe","rage","spend","burn":attack+=n*resource
			"lit":attack+=n*ceili(resource*.5)
			"dye":gain+=mini(n,resource)
			"silk","shell":block+=n*resource
			"dream":block+=floori(resource*.5)
			"run":attack+=n*w.played
			"tail":block+=n*w.played
			"free":attack+=n*free
			"full":attack+=n*(w.hand.size()-1)
			"bag":block+=n*(w.hand.size()-1)
			"ballast","hold","stay","fare","plan":extra+=1.5
	if rush:return attack+float(c.cost==0)*4.+c.rank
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
			if resource+gain>=4:extra+=4.
	if c.kind=="power":extra+=6. if w.turn<=2 else 1.
	var score=attack*.82+minf(maxi(0,danger),block)*1.44+extra+c.rank*.4
	if block>0 and danger>0:score+=2.
	score+=_seal(w,color)
	if plan:
		score+=_rule(w,c,color,hits,block)
		score+=_sea_rule(w,c,color,attack>0,block)
		var live=w.targets[w.target] if not w.targets.is_empty() else {}
		var threshold=live.get("hp",w.foe_hp)+live.get("block",w.foe_block)
		if attack>=threshold and threshold>0:score+=40.
		if block>0 and hero==1 and w.block==0 and w.energy>=2:score+=2.
		if hero==2 and color==2 and color not in colors:score+=2.
		if hero==3 and c.cost==0:score+=3.
		if hero==3 and c.art==3 and w.played<2 and w.hand.size()>1:score-=4.
	if c.cost==0:score+=3.
	return score/(1.+maxi(0,c.cost-1)*.39)

func _art(f,w,slot:int)->int:
	if w.art_used:return -1
	var opts=f.ability_info().options
	match hero:
		0:
			if slot<0:return -1
			var c=book.card(w.hand[slot])
			if plan and w.stamps.size()==2 and w.stamps[0]!=w.stamps[1]:
				var missing=3-w.stamps[0]-w.stamps[1]
				if missing!=c.suit and opts[missing].enabled and (danger>=4 or awakening==1):return missing
			if opts[1].enabled and danger>3 and not (resource==3 and c.suit==0):return 1
			if opts[0].enabled and (w.foe_hp<=8 or talent==0 and resource==2):return 0
		1:
			if opts[1].enabled and w.cargo>=w.foe_hp+w.foe_block and w.target==0:return 1
			if opts[2].enabled and w.hp<=w.max_hp-4 and (danger>=3 or slot<0):return 2
			if opts[1].enabled and (w.cargo>=12 or w.foe_hp<=9):return 1
			if opts[0].enabled and slot<0 and danger+mini(w.block,10)<=0:return 0
			if opts[1].enabled and slot<0 and w.cargo>=6 and w.hp>=w.max_hp-3:return 1
		2:
			if opts[1].enabled and (w.foe_hp<=w.dream or w.dream_age>=2 or w.dream>=24):return 1
			if opts[0].enabled and slot<0 and w.dream_age<2 and resource<w.foe_hp and (w.dream==0 or talent==0 and danger>0):return 0
		3:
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

func move(f,w:Dictionary)->String:
	_inspect(w)
	var target=_target(w)
	if target!=w.target:return TARGETS[target]
	if plan and w.intercept.get("can_send",false) and (w.intercept.amount>=4 or w.stamps.size()==1):return "~"
	var chosen=-1
	var best=-INF
	for i in w.hand.size():
		var card=book.card(w.hand[i])
		if card.cost>w.energy:continue
		var score=_value(w,card)
		if score>best:
			best=score
			chosen=i
	if plan and best<0.:chosen=-1
	var art=-1 if rush else _art(f,w,chosen)
	if art>=0:return str(art+1)
	if send_first and w.can_mail and w.energy>0 and (w.played==0 or w.energy==1):
		var send=0
		var worst=INF
		for i in w.hand.size():
			var value=_value(w,book.card(w.hand[i]))
			if value<worst:
				worst=value
				send=i
		return HAND[send].to_upper()
	if plan and w.can_mail and w.hand and w.energy==1 and (chosen<0 or danger<=0 and best<7.):
		return HAND[chosen if chosen>=0 else 0].to_upper()
	if chosen<0:return "."
	if plan and hero==0 and resource>=2 and f.reply_info(chosen).get("enabled",false) and w.hp>14 and w.foe_hp<=10:
		return REPLY[chosen]
	return HAND[chosen]

# Replay language extends level_review with ~ (redirect to current target) and @ (keep).
func apply(f,w:Dictionary,key:String)->bool:
	if key=="~":return f.intercept(w.target)
	if key=="@":return f.intercept(-1)
	if key in TARGETS:return f.aim(TARGETS.find(key))
	if key==".":return f.end_turn()
	if key in "123":return f.ability(int(key)-1)
	if key in HAND.to_upper():return f.mail(HAND.find(key.to_lower()))
	var reply=key in REPLY
	var i=REPLY.find(key) if reply else HAND.find(key)
	if i not in range(w.hand.size()):return false
	var c=book.card(w.hand[i])
	colors.append(w.stance if w.stance>=0 else c.suit)
	names.append(c.id.trim_suffix("+"))
	hit_cards.append(not reply and ("伤" in c.text or "追斩" in c.text))
	paid+=c.cost
	free+=int(c.cost==0)
	return f.play(i,reply)
