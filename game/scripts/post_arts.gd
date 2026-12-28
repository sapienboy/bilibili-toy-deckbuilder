extends RefCounted
const Tune=preload("res://scripts/tuning.gd")
## Per-pilot controls. Unlike playing a card, using an art never adds a stamp,
## advances the clock or counts as the first card of a round.
# 输入统一为第 0 项。动作和音色继续使用各自的出剑、开炮、落笔和摸鱼。
const FORM=[0,1,1,0]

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

# Q 与按钮共用此处的消耗、说明和实际出手条件。
static func info(f)->Dictionary:
	var s=f.s
	var entry=f.book.art(s.hero)
	var active=s.outcome=="" and not s.art_used
	var price=1
	var summary=""
	var reason=""
	match s.hero:
		0:
			price=2
			summary="2锋 · 下张变刃"
			if s.resource<2:reason="需要2锋"
			elif not range(s.hand.size()).any(func(i):return f.can_use(i)):reason="没有可打的牌"
		1:
			price=s.cargo
			summary="开炮 %d伤"%(s.cargo*Tune.courier(1,"cannon",2))
			if price==0:reason="需要装舱"
		2:
			price=4
			summary="4墨 · 穿盾%d"%Tune.courier(2,"splash",12)
			if s.resource<4:reason="需要4墨"
		3:
			price=int(s.talent!=1 or s.bets>0)
			summary="1铃 · 抽1张" if price else "免费 · 抽1张"
			if s.hand.size()>=f.book.HAND_LIMIT:reason="手牌已满"
			elif s.draw.is_empty() and s.discard.is_empty():reason="无牌可抽"
			elif s.resource<price:reason="需要1铃"
	if s.art_used:reason="下张变刃" if s.stance>=0 else "本轮已用"
	var detail=entry.text
	if s.hero==3 and price==0:detail=detail.replace("花1铃","本次免费")
	if s.hero==1 and s.awakening==0:detail=detail.replace("用尽舱","按全部舱开炮，保留一半")
	return {"title":entry.name,"summary":summary if reason=="" else reason,"detail":detail,"price":price,
		"options":[_option(entry.name,detail,active and reason=="")]}

static func begin(f):
	if f.s.hero==2 and f.s.talent==1:f._gain(1)

static func combo(f,pure:bool,three_colors:bool):
	var s=f.s
	if s.outcome!="" or s.hero!=0:return
	if pure and s.awakening==0:f._flash()
	if three_colors and s.awakening==1 and not s.bridge:
		s.bridge=true
		f._draw(2)

static func settle_stance(f):
	var s=f.s
	if s.hero!=0 or s.stance<0:return
	s.stance=-1
	if s.outcome!="":return
	f._damage(Tune.courier(0,"sword",6))
	if s.talent==0:f._gain(1)
	if s.talent==1:f._shield(6)

static func use(f,index:int)->bool:
	if index!=0:return false
	var skill=info(f)
	if not skill.options[0].enabled:return false
	var s=f.s
	s.art_used=true
	s.art_count+=1
	s.combo=""
	s.log=skill.title
	match s.hero:
		0:
			s.stance=0
			s.resource-=skill.price
			s.log="出剑 · 下张牌变为刃"
		1:
			var n=s.cargo*Tune.courier(1,"cannon",2)
			var old=s.cargo
			s.cargo=floori(old*.5) if s.awakening==0 else 0
			f._damage(n)
			if s.talent==1:f._gain(3)
			if s.awakening==1:f._shield(old)
		2:
			s.resource-=4
			f._damage(Tune.courier(2,"splash",12),true)
			if s.talent==0:f._shield(6)
			if s.awakening==0:f._gain(2)
		3:
			s.resource-=skill.price
			s.bets+=1
			f._draw(1)
			s.win_bet=f.book.card(s.hand.back()).cost==0
			if s.win_bet:
				f._damage(Tune.courier(3,"flip",6))
				if s.talent==0:f._draw(1)
				if s.awakening==1:f._bell()
			elif s.awakening==0:s.energy+=1
	return true

static func buffs(s:Dictionary)->Array:
	var result=[]
	if s.stance>=0:result.append("出剑 · 本轮下一张牌视为刃牌。")
	if s.hero==1:result.append("船舱 · %d/24，开炮时消耗。"%s.cargo)
	return result
