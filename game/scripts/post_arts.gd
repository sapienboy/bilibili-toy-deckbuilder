extends RefCounted
const Tune=preload("res://scripts/tuning.gd")
## 三色盖齐当场合印，无主动施放、额外费用或独立冷却。旧档仍保留上回出剑的颜色。
const Rhythm=preload("res://scripts/courier_rhythm.gd")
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
	if s.has("echo_suit") and (s.hero!=0 or not s.echo_suit is int or s.echo_suit not in range(3) or s.art_count<1):return false
	if s.has("gratis"):
		if s.hero!=3 or not s.gratis is Array or s.gratis.is_empty() or s.gratis.size()>s.art_count:return false
		var last=-1
		for index in s.gratis:
			if not index is int or index<=last or index not in range(s.hand.size()) or s.hand[index]=="wet":return false
			last=index
	return true

static func reset(s:Dictionary):
	s.art_used=false
	s.stance=-1
	s.stanced=false
	s.bridge=false
	s.wager=-1
	s.win_bet=false

static func hint(s:Dictionary)->String:
	var marks=s.stamps
	if s.hero==0 and s.has("echo_suit"):return "下张用"+Rhythm.SUITS[s.echo_suit]+"再追斩"
	if marks.size()==2:
		if marks[0]==marks[1]:return "已定"+Rhythm.SUITS[marks[0]]+"邮"
		return "再出"+Rhythm.SUITS[3-marks[0]-marks[1]]+"牌合印"
	if marks.size()==1:
		return "还缺"+Rhythm.SUITS[(marks[0]+1)%3]+"、"+Rhythm.SUITS[(marks[0]+2)%3]
	return "三色合印"

static func info(f)->Dictionary:
	var s=f.s
	var entry=f.book.art(s.hero)
	var ready=s.stamps.size()==2 and s.stamps[0]!=s.stamps[1]
	var slot=-1
	var detail=entry.text
	if ready and s.hero==2:
		var note=Rhythm.margin(f)
		if not note.is_empty():
			slot=note.index
			detail+=" 当前可抄「%s」。"%note.name
	return {"title":entry.name,"detail":detail,"summary":hint(s),"slot":slot,"ready":ready,
		"options":[{"label":entry.name,"desc":detail,"enabled":false}]}

static func begin(f):
	if f.s.hero==2 and f.s.talent==1 and f.s.resource==0:f._gain(1)
	if f.s.hero==3 and f.s.talent==1 and f.s.turn==1:f._gain(2)
	if f.s.hero==3 and not f.s.draw.is_empty():f.s.known_top=f.s.draw.back()

static func combo(f,pure:bool,three_colors:bool):
	var s=f.s
	if s.outcome!="" or s.hero!=0:return
	if pure and s.awakening==0:f._flash()
	if three_colors and s.awakening==1 and not s.bridge:
		s.bridge=true
		f._draw(2)

static func settle_stance(f):
	# 从旧版读入一张已经付过锋、尚未打出的牌时，只兑现已经承诺的这一剑。
	var s=f.s
	if s.hero==0 and s.stance>=0:
		s.stance=-1
		f._damage(6)

static func chase(f,color:int,echo:int):
	var s=f.s
	if color==echo and s.outcome=="":
		f._flash(Tune.courier(0,"sword",7))
		if f._probe:f._feedback.chase=true

# 确定的收益可用于预览。未知牌顶即使在演算的副本中已被翻开，也不能报告牌名或费用。
static func seal(f,middle:int)->String:
	var s=f.s
	s.art_used=true
	s.art_count+=1
	s.three_this_turn=true
	var copy=f.book.art(s.hero).name
	var turned=0
	var public_top=not f._probe or not Rhythm.visible(f).is_empty()
	var hand_before=s.hand.size()
	match s.hero:
		0:
			s.echo_suit=middle
			f._flash()
			copy+=" · 下张出%s再追斩"%Rhythm.SUITS[middle]
			if s.talent==0:f._gain(1)
			if s.talent==1:f._shield(3)
		1:
			var cargo=mini(4,s.cargo)
			turned=cargo
			s.cargo-=cargo
			f._shield(cargo)
			var damage=mini(s.block,Tune.courier(1,"cannon",12))
			f._damage(damage)
			copy+=" · 转%d盾"%cargo
			if s.talent==1:f._gain(2)
			if s.awakening==0:s.cargo=mini(24,s.cargo+floori(cargo*.5))
			if s.awakening==1:f._shield(cargo)
		2:
			# 只抄合印牌打出前手中可见的牌，不能把刚抽到的未知牌当成情报。
			var note=f._seal_note
			if note.is_empty():
				var ink=mini(s.resource,Tune.courier(2,"splash",6))
				var locked=f.Life.down(s)
				f._damage(ink,true)
				copy+=" · 锁血，本次无伤害" if locked else " · 墨伤"
			else:
				copy+=" · "+note.name+" "+Rhythm.copy_hint(f,note,1)
				Rhythm.copy_note(f,note,1)
			if s.talent==0:f._shield(3)
			if s.awakening==0:f._gain(1)
		3:
			s.win_bet=false
			f._draw(1)
			if s.hand.size()>hand_before:
				s.bets+=1
				var index=s.hand.size()-1
				var pulled=f.book.card(s.hand[index])
				# 暗牌的费用只在真正抽到后结算，试瞄不让响铃伤害或护盾泄露牌顶。
				s.win_bet=public_top and pulled.cost==0
				if s.win_bet:
					s.chips=mini(8,s.chips+Tune.courier(3,"flip",2))
					if s.talent==0:f._draw(1)
					if s.awakening==1:f._bell()
				elif public_top:
					if not s.has("gratis"):s.gratis=[]
					s.gratis.append(index)
					if s.awakening==0:s.extra+=1
				copy+=" · 抽牌，本轮免费" if not public_top else " · "+pulled.name+("，得筹" if s.win_bet else "，本轮免费")
			else:copy+=" · 手牌已满" if hand_before>=f.book.HAND_LIMIT else " · 牌堆已空"
	var caught=s.hero!=3 or (s.hand.size()>hand_before and public_top)
	f.PowerSet.art(f,turned,caught)
	f.Rel.ability(f,0,s.energy,caught,turned)
	return copy

static func buffs(s:Dictionary)->Array:
	var result=[]
	if s.stance>=0:result.append("出剑 · 本轮下一张牌视为%s牌。"%Rhythm.SUITS[s.stance])
	if s.hero==1:result.append("船舱 · %d/24，合印最多将4舱转成盾。"%s.cargo)
	if s.has("echo_suit"):result.append("燕返 · "+hint(s)+"。")
	if s.has("gratis"):result.append("顺爪 · 抽到的牌本轮变为零费，费用显示为0。")
	return result
