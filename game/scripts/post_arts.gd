extends RefCounted
## Per-pilot controls. Unlike playing a card, using an art never adds a stamp,
## advances the clock or counts as the first card of a round.
const COLORS = ["刃","潮","星"]
const STYLES = ["出剑","回鞘","引星"]
const STANCE_COST = [2,1,1]

static func setup(s:Dictionary,run:Dictionary={}):
	s.merge({
		"talent":int(run.get("talent",-1)), "awakening":int(run.get("awakening",-1)),
		"art_used":false, "art_count":0, "stance":-1, "stanced":false, "bridge":false,
		"cargo":0, "repairs":0, "dream":0, "dream_age":0, "wager":-1,
		"win_bet":false, "luck":0, "bets":0, "last_wager":-1, "known_top":"",
		"contract":str(run.get("delivery",{}).get("objective",""))
	},false)
	if not run.is_empty() and s.hero==1 and s.talent==0:
		s.cargo=6

static func valid(s:Dictionary)->bool:
	for key in ["art_used","stanced","bridge","win_bet"]:
		if not (s[key] is bool):return false
	for key in ["talent","awakening","art_count","stance","cargo","repairs","dream","dream_age",
			"wager","luck","bets","feather","ash","chips","engine","converter","hedge"]:
		if not (s[key] is int):return false
	if not (s.known_top is String and s.contract is String):return false
	if s.talent not in [-1,0,1] or s.awakening not in [-1,0,1]:return false
	if s.stance not in [-1,0,1,2] or s.wager not in [-1,0,1] or s.last_wager not in [-1,0,1]:return false
	if s.cargo not in range(25) or s.repairs not in range(3):return false
	if s.dream not in range(37) or s.dream_age not in range(3):return false
	if s.art_count<0 or s.luck<0 or s.bets<0:return false
	return true

static func reset(s:Dictionary):
	s.art_used=false
	s.stance=-1
	s.stanced=false
	s.bridge=false
	s.wager=-1
	s.win_bet=false

static func _option(label:String,desc:String,enabled:bool)->Dictionary:
	return {"label":label,"desc":desc,"enabled":enabled}

static func _link(stamps:Array,suit:int)->String:
	# Both hints and the battle engine use the actual stamp inventory, not the
	# original card color. This also covers unsent stamps from earlier rounds.
	if stamps.size()!=2:return ""
	var set_of_three=stamps+[suit]
	for i in 3:
		var count=set_of_three.count(i)
		if count>=2:
			return ("连成纯" if count==3 else "连成")+COLORS[i]+"邮。"
	return "连成截击。"

static func _cannon(s:Dictionary)->int:
	return s.cargo+floori(s.cargo/4.0)*2

static func _alarm(s:Dictionary)->int:
	return 7 if s.talent==1 else 4

static func _guess(f)->Dictionary:
	var s=f.s
	var pile=s.draw if not s.draw.is_empty() else s.discard
	var total=pile.size()
	var zeros=0
	var known=not s.draw.is_empty() and s.known_top!="" and s.draw.back()==s.known_top
	var cost=-1
	if known:
		cost=f.book.card(s.known_top).cost
		zeros=int(cost==0)
		total=1
	else:
		for id in pile:
			zeros+=int(f.book.card(id).cost==0)
	var pct=roundi(zeros*100.0/maxi(1,total))
	var paid_pct=100-pct if total>0 else 0
	var streak=mini(s.luck,4)
	# A common result should bring less than a deliberate top-deck setup.
	# Players see both the odds and the adjusted reward before betting.
	var paid_guard=(3+mini(2,streak)) if known or paid_pct<=50 else 1
	var price=0 if s.talent==1 and s.bets==0 else 1
	var prices=[price,price]
	if s.luck>0 and s.last_wager>=0:
		prices[s.last_wager]+=1
	return {"zero":pct,"paid":paid_pct, "count":total, "zeros":zeros,
		"guard":paid_guard, "strike":(8 if known else f.book.values.guess)+streak*2,
		"known":known, "cost":cost, "price":price, "prices":prices}

static func info(f)->Dictionary:
	var s=f.s
	var active=s.outcome=="" and not s.art_used
	var summary=""
	var detail=""
	var opts=[]
	match s.hero:
		0:
			var ready=false
			for i in s.hand.size():
				if f.can_use(i):ready=true
			var tag="待出剑"
			if s.stance>=0: tag=STYLES[s.stance]+"待发"
			elif s.art_used: tag="已出剑"
			elif not ready: tag="无可出牌"
			elif s.resource==0: tag="出刃蓄锋"
			summary="锋%d/4 · %s"%[s.resource,tag]
			detail="每出一张刃牌获得1锋。剑式改变下一张牌的花色，牌面效果不变。集戳、被动和敌招按新花色计算。"
			if s.stance>=0:
				detail="已选"+STYLES[s.stance]+"。下张按"+COLORS[s.stance]+"色出牌，本轮不用就会失效。"+_link(s.stamps,s.stance)
			opts=[
				_option("出剑","花2锋。下张牌改为刃，追加6点伤害。"+("另返1锋。" if s.talent==0 else "")+_link(s.stamps,0),active and ready and s.resource>=2),
				_option("回鞘","花1锋。下张牌改为潮，获得4点护盾。"+("留住剩盾。" if s.talent==1 else "")+_link(s.stamps,1),active and ready and s.resource>=1),
				_option("引星","花1锋。下张牌改为星，多抽1张牌。"+_link(s.stamps,2),active and ready and s.resource>=1)
			]
		1:
			var load_amount=mini(10,mini(s.block,24-s.cargo))
			var cost=6 if s.awakening==1 else 8
			summary="舱%d/24 · 急救余%d次"%[s.cargo,2-s.repairs]
			detail="每轮选一项。压舱最多移走10盾，入舱后不再挡伤。舱量跨轮保留，炮击按舱量打伤害，每满4舱多打2伤。每战可急救两次。"
			var shot_desc="消耗全部舱量，造成%d点伤害。"%_cannon(s)
			if s.awakening==0:shot_desc="造成%d点伤害，保留%d舱。"%[_cannon(s),mini(8,floori(s.cargo/2.0))]
			var heal_desc="花%d舱。回复%d点生命，获得4点护盾。剩%d次。"%[cost,mini(4,s.max_hp-s.hp),2-s.repairs]
			if s.awakening==1: heal_desc+="剩盾保留。"
			opts=[
				_option("压舱","转%d盾入舱，本轮剩%d盾。"%[load_amount,s.block-load_amount]+("加2棘且留棘。" if s.talent==1 else ""),active and load_amount>0),
				_option("起锚炮",shot_desc,active and s.cargo>0),
				_option("急救",heal_desc,active and s.cargo>=cost and s.repairs<2)
			]
		2:
			var deposit=mini(s.resource,mini(6,floori((36-s.dream)/2.0)))
			var restore=floori(s.dream/3.0)
			summary="梦%d · 余%d轮"%[s.dream,3-s.dream_age] if s.dream>0 else "墨%d · 未封梦"%s.resource
			detail="每轮选一项。封入2至6墨，获得双倍梦值，上限36。每轮开始增加%d，满三轮自动破裂，造成梦值%s的穿盾伤害。续梦不重置梦龄。"%[_alarm(s),"全额" if s.awakening==1 else "一半"]
			if s.dream_age==2:
				var power=mini(s.dream+_alarm(s),36)
				if s.awakening!=1:power=floori(power/2.0)
				detail="还剩本轮！若梦值不再变化，下轮自动破裂，造成%d点穿盾伤害。续梦不会重置梦龄。"%power
			var seal="封%d墨，梦值增至%d。"%[deposit,s.dream+deposit*2] if deposit>=2 else "需要至少2墨，且当前梦值不超过32。"
			if s.talent==0 and deposit>=2: seal+="另得%d盾。"%deposit
			var wake="结束梦境，造成%d点穿盾伤害。"%s.dream
			if s.awakening==0:wake+="返%d墨。"%restore
			opts=[
				_option("续梦" if s.dream>0 else "封梦",seal,active and deposit>=2),
				_option("惊醒",wake,active and s.dream>0),
				_option("回梦","结束梦境，转回%d墨并得%d盾。"%[restore,restore],active and restore>0)
			]
		3:
			var chance=_guess(f)
			var available=active and s.resource>=chance.price and chance.count>0 and s.hand.size()<f.book.HAND_LIMIT
			summary="%d铃 · 零费%d%%"%[s.resource,chance.zero] if chance.count>0 else "%d铃 · 无可翻牌"%s.resource
			var note="剩余%d张中%d张零费。"%[chance.count,chance.zeros]
			if chance.known: note="牌顶是「"+f.book.card(s.known_top).name+"」，%d费。"%chance.cost
			elif chance.count==0: note="已无牌可翻。"
			elif s.draw.is_empty(): note="洗回弃牌堆，"+note
			if s.hand.size()>=f.book.HAND_LIMIT: note="手牌已满。"+note
			detail=note+"猜中拿到这张牌并得1筹。连猜同类多花1铃。猜错%s，连中清零。已连中%d次。"%["也收牌" if s.awakening==0 else "弃掉翻出的牌",s.luck]
			opts=[
				_option("猜零费","%d铃 · 命中率%d%%，打%d伤。"%[chance.prices[0],chance.zero,chance.strike]+("返1铃多抽1张。" if s.talent==0 else ""),available and chance.zero>0 and s.resource>=chance.prices[0]),
				_option("猜付费","%d铃 · 命中率%d%%，猜中得%d盾。已知牌顶或概率不超过50%%时，护盾更多。"%[chance.prices[1],chance.paid,chance.guard],available and chance.paid>0 and s.resource>=chance.prices[1]),
				_option("收摊","清空连中，打%d伤并抽1张，不花铃。"%(s.luck*4),active and s.luck>0)
			]
	if s.art_used and s.stance<0:
		summary="已用 · "+summary.split(" · ")[0]
		if s.hero==3 and s.wager>=0:
			summary="连中%d · %d筹"%[s.luck,s.chips] if s.win_bet else "猜错 · %d筹"%s.chips
	return {"title":f.book.art(s.hero).name,"summary":summary,"detail":detail,"options":opts}

static func begin(f):
	var s=f.s
	if s.hero!=2 or s.outcome!="" or s.dream<=0:return
	s.dream=mini(36,s.dream+_alarm(s))
	s.dream_age+=1
	if s.dream_age>=3:
		var n=s.dream if s.awakening==1 else floori(s.dream/2.0)
		s.dream=0
		s.dream_age=0
		f._damage(n,true)
		if s.awakening==1:f._draw(1)
		s.log="梦种破裂%d伤 · "%n+s.log
	elif s.dream_age==2:
		s.log="梦种下轮破裂 · "+s.log

static func combo(f,pure:bool,three_colors:bool):
	var s=f.s
	if s.outcome!="" or s.hero!=0:return
	if pure and s.awakening==0:
		f._flash()
	if three_colors and s.awakening==1 and not s.bridge:
		s.bridge=true
		s.energy+=1
		f._draw(1)

static func settle_stance(f):
	var s=f.s
	if s.hero!=0 or s.stance<0:return
	if s.outcome=="":
		match s.stance:
			0:
				f._damage(6)
				if s.talent==0:f._gain(1)
			1:
				f._shield(4)
				if s.talent==1:s.hold=maxi(s.hold,1)
			2:
				f._draw(1)
	s.stance=-1

static func use(f,index:int)->bool:
	if index<0 or index>=3:return false
	if not info(f).options[index].enabled:return false
	var s=f.s
	s.art_used=true
	s.art_count+=1
	s.combo=""
	match s.hero:
		0:
			s.stance=index
			s.resource-=STANCE_COST[index]
			s.log=STYLES[index]+"就绪 · 本轮下一张改为"+COLORS[index]+"牌。"
		1:
			if index==0:
				var amount=mini(10,mini(s.block,24-s.cargo))
				s.block-=amount
				s.cargo+=amount
				if s.talent==1:
					f._gain(2)
					s.stay=maxi(s.stay,1)
				s.log="压舱%d · 本轮剩%d盾，舱量%d。"%[amount,s.block,s.cargo]
			elif index==1:
				var n=_cannon(s)
				s.cargo=mini(8,floori(s.cargo/2.0)) if s.awakening==0 else 0
				f._damage(n)
				s.log="起锚炮%d伤 · 剩余舱量%d。"%[n,s.cargo]
			else:
				var hp=s.hp
				s.cargo-=6 if s.awakening==1 else 8
				s.repairs+=1
				f._heal(4)
				f._shield(4)
				if s.awakening==1:s.hold=maxi(s.hold,1)
				s.log="急救 · 回%d血，得4盾，剩%d次。"%[s.hp-hp,2-s.repairs]
		2:
			if index==0:
				var amount=mini(s.resource,mini(6,floori((36-s.dream)/2.0)))
				s.resource-=amount
				s.dream+=amount*2
				if s.talent==0:f._shield(amount)
				s.log="封入%d墨 · 梦值%d，余%d轮。"%[amount,s.dream,3-s.dream_age]
			else:
				var dream=s.dream
				var returned=floori(dream/3.0)
				s.dream=0
				s.dream_age=0
				if index==1:
					f._damage(dream,true)
					if s.awakening==0:f._gain(returned)
					s.log="梦醒 · %d穿盾伤害。"%dream
				else:
					f._gain(returned)
					f._shield(returned)
					s.log="梦回墨海 · 回%d墨，得%d盾。"%[returned,returned]
		3:
			if index==2:
				var n=s.luck*4
				s.luck=0
				s.last_wager=-1
				f._damage(n)
				f._draw(1)
				s.log="收摊 · 结清连中，打出%d伤害。"%n
			else:
				_bet(f,index)
	return true

static func _bet(f,index:int):
	var s=f.s
	var chance=_guess(f)
	s.resource-=chance.prices[index]
	s.bets+=1
	s.wager=index
	f._draw(1)
	var id=s.hand.back()
	var card=f.book.card(id)
	s.win_bet=(card.cost==0)==(index==0)
	var face="「%s」%d费"%[card.name,card.cost]
	if s.win_bet:
		s.luck+=1
		s.last_wager=index
		s.chips=mini(8,s.chips+1)
		if index==0:
			f._damage(chance.strike)
			if s.talent==0:
				f._gain(1)
				f._draw(1)
		else:f._shield(chance.guard)
		if s.awakening==1 and s.luck%2==0:f._bell()
		s.log=face+" · 连中%d次，现有%d筹。"%[s.luck,s.chips]
	else:
		s.luck=0
		s.last_wager=-1
		if s.awakening!=0:s.spent.append(s.hand.pop_back())
		if s.talent==1:f._shield(3)
		s.log=face+" · 猜错，"+("仍收牌。" if s.awakening==0 else "弃置。")
		if s.hedge>0:
			s.log+="保险回%d能。"%s.hedge
			s.energy+=s.hedge
			s.hedge=0

static func buffs(s:Dictionary) -> Array:
	var result=[]
	if s.art_used:result.append("本轮已用战技。")
	match s.hero:
		0:
			if s.stance>=0:result.append(STYLES[s.stance]+" · 本轮下一张牌改为"+COLORS[s.stance]+"色。")
		1:
			result.append("压舱 · 舱量%d/24，急救还可用%d次。"%[s.cargo,2-s.repairs])
		2:
			if s.dream>0:result.append("梦种 · 梦值%d，余%d轮，轮初长%d。"%[s.dream,3-s.dream_age,_alarm(s)])
		3:
			if s.luck>0:result.append("连中 · 已押中%d次，收摊可打%d伤。"%[s.luck,s.luck*4])
	return result
