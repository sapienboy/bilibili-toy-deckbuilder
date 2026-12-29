extends RefCounted
const Seal=preload("res://scripts/day_seal.gd")
const Master=preload("res://scripts/master_orders.gd")
## Each intent is [base attack, strikes, opening ward, behavior]. The same
## readable plan powers the preview, the fight and the counter achievement.
const SUITS = ["刃","潮","星"]
const FLAGS = ["broken_bell","broken_wing","broken_mask","on_schedule","empty_swallow","clear_scales"]
const SIGNS = ["钟声停歇","风翼折断","傀儡线断","正中刻度","星火重现","绕过逆鳞"]
const PATROLS=[
	[39,[[7,1,7,"salt"],[10,1,0,"claw"],[8,1,9,"salt"]]],
	[42,[[8,1,0,"steal"],[5,2,0,"string"],[10,1,0,"steal"]]],
	[40,[[4,3,0,"gust"],[11,1,0,"dive"],[6,2,0,"gust"]]],
	[42,[[7,1,0,"mirror"],[5,2,0,"string"],[9,1,4,"mirror"]]],
	[38,[[7,1,0,"spring"],[11,1,0,"sword"],[9,1,2,"spring"]]],
	[44,[[7,1,3,"ratchet"],[4,2,0,"saw"],[8,1,6,"ratchet"]]],
	[38,[[14,1,10,"hollow"],[6,2,0,"guard"],[16,1,13,"hollow"]]],
	[43,[[10,1,0,"frost"],[5,2,0,"spark"],[12,1,0,"frost"]]],
	[42,[[7,1,0,"crumb"],[4,2,4,"flap"],[9,1,0,"crumb"]]],
	[39,[[8,1,0,"arrow"],[5,2,0,"sword"],[9,1,3,"arrow"]]],
	[41,[[12,1,0,"snow"],[9,1,5,"fang"],[15,1,0,"snow"]]],
	[40,[[7,1,0,"cinder"],[12,1,0,"sword"],[9,1,5,"cinder"]]],
	[43,[[12,1,0,"flame"],[4,2,4,"spark"],[13,1,0,"flame"]]],
	[43,[[7,1,11,"reef"],[5,2,0,"sword"],[9,1,14,"reef"]]],
	[46,[[7,1,0,"tax"],[5,2,4,"claw"],[11,1,0,"tax"]]],
	[39,[[4,3,0,"steel"],[11,1,0,"dive"],[5,3,0,"steel"]]],
	[41,[[7,1,0,"plunder"],[5,2,0,"string"],[9,1,3,"plunder"]]],
	[46,[[13,1,0,"jaw"],[5,2,6,"saw"],[16,1,0,"jaw"]]],
	[44,[[11,1,4,"pray"],[4,3,0,"flap"],[15,1,0,"pray"]]],
	[44,[[9,1,2,"redthread"],[5,2,0,"string"],[10,1,6,"redthread"]]],
	[45,[[5,3,0,"lantern"],[11,1,6,"spark"],[6,3,0,"lantern"]]],
	[42,[[8,1,0,"stage"],[6,2,0,"sword"],[10,1,4,"stage"]]],
	[45,[[12,1,2,"parity"],[14,1,4,"parity"],[6,2,0,"saw"]]],
	[41,[[10,1,0,"dirge"],[5,2,0,"sword"],[13,1,0,"dirge"]]],
	[43,[[12,1,4,"inspect"],[6,2,6,"guard"],[14,1,0,"inspect"]]],
	[43,[[9,1,0,"siphon"],[5,2,4,"flap"],[12,1,0,"siphon"]]],
	[45,[[10,1,0,"veil"],[4,3,0,"spark"],[12,1,5,"veil"]]],
	[44,[[13,1,4,"lure"],[5,2,0,"sword"],[15,1,3,"lure"]]],
	[42,[[9,1,0,"horn"],[6,2,0,"fang"],[13,1,4,"horn"]]],
	[42,[[4,2,4,"rime"],[13,1,0,"sword"],[4,3,0,"rime"]]],
	[44,[[14,1,0,"lamp"],[5,2,2,"spark"],[17,1,0,"lamp"]]]
]
const LIEGES=[
	[140,[[12,1,0,"claw"],[23,1,7,"hymn"],[6,2,0,"claw"]],[[27,1,9,"hymn"],[17,1,0,"claw"],[28,1,8,"hymn"]]],
	[145,[[6,2,0,"claw"],[21,1,4,"hush"],[14,1,0,"guard"]],[[24,1,4,"hush"],[6,3,0,"claw"],[24,1,6,"hush"]]],
	[132,[[4,3,0,"flap"],[20,1,3,"sunwing"],[14,1,0,"dive"]],[[25,1,0,"sunwing"],[8,2,0,"flap"],[24,1,4,"sunwing"]]],
	[135,[[11,1,0,"dive"],[22,1,0,"shear"],[5,3,0,"flap"]],[[24,1,0,"shear"],[5,3,5,"flap"],[25,1,0,"shear"]]],
	[170,[[11,1,0,"twins"],[12,1,4,"twins"],[14,1,0,"twins"]],[[14,1,4,"twins"],[16,1,0,"twins"],[13,1,0,"twins"]]],
	[175,[[10,1,0,"stitch"],[11,1,6,"stitch"],[13,1,0,"stitch"]],[[13,1,0,"stitch"],[15,1,4,"stitch"],[14,1,0,"stitch"]]],
	[171,[[17,1,2,"sand"],[16,1,6,"sand"],[21,1,0,"sand"]],[[18,1,0,"sand"],[21,1,0,"sand"],[25,1,4,"sand"]]],
	[170,[[16,1,0,"trial"],[17,1,5,"trial"],[22,1,0,"trial"]],[[20,1,0,"trial"],[19,1,3,"trial"],[24,1,0,"trial"]]],
	[284,[[15,1,0,"star"],[6,3,5,"star"],[16,1,0,"eclipse"]],[[19,1,0,"star"],[21,1,0,"eclipse"],[7,3,4,"star"]]],
	[286,[[16,1,3,"star"],[6,3,0,"star"],[17,1,0,"lullaby"]],[[20,1,0,"star"],[20,1,0,"lullaby"],[7,3,0,"star"]]],
	[282,[[13,1,5,"blizzard"],[16,1,0,"blizzard"],[18,1,0,"blizzard"]],[[16,1,0,"blizzard"],[15,1,5,"blizzard"],[20,1,0,"blizzard"]]],
	[285,[[14,1,6,"ember"],[15,1,0,"ember"],[17,1,0,"ember"]],[[17,1,0,"ember"],[16,1,4,"ember"],[20,1,0,"ember"]]]
]
const NAMES={
	"salt":"结盐","steal":"窃资","gust":"迷风","mirror":"碎镜","spring":"弦刺",
	"ratchet":"上弦","hollow":"沉击","frost":"寒灯","crumb":"食星","arrow":"锁箭",
	"snow":"结霜","cinder":"引火","flame":"吹焰","reef":"礁落","tax":"追邮",
	"steel":"铁羽","plunder":"掠帆","jaw":"锯浪","pray":"风祷","redthread":"缚手",
	"lantern":"灯阵","stage":"亮相","parity":"齿噬","dirge":"丧钟","inspect":"查验",
	"siphon":"夺印","veil":"窥梦","lure":"月钩","horn":"角毒","rime":"霜斩","lamp":"宫火",
	"hymn":"三叠钟","hush":"禁声潮","sunwing":"裂日","shear":"剪风",
	"twins":"换面","stitch":"穿针","sand":"落砂","trial":"裁时",
	"eclipse":"吞日","lullaby":"吞梦","blizzard":"冻鳞","ember":"烛焰"
}
const BOSS_TIPS=[
	["震潮钟鸣","钟甲从13增至18，转阶段首轮立即敲钟。","先破钟甲，普通牌击有效，穿盾伤害不会削甲。"],
	["折风俯冲","俯冲改需三种花色，且转阶段直接俯冲。","看准俯冲轮，第一阶段出两色，第二阶段集齐三色。"],
	["挑线换面","面具从一枚变为两枚，须依次对色。","按显示顺序出牌，撕线免追伤，保住下轮能量。"],
	["三刻摆锤","目标由固定3张变成3、2、4张循环。","恰好停在目标张数减10攻。多出每张加5攻。"],
	["腹海吞星","首轮至少蓄两星，第二轮发动吞星。","收手时留两枚异色戳放2星。破星核后集戳放1星。"],
	["逆鳞天火","每张禁色加攻从5升到7。","每轮至少出一张牌，避开当轮逆鳞。"],
	["三叠钟","转幕就敲钟，恰好命中3次才能打断。","第一幕恰好命中2次。多段牌、追斩和打盾都算，多敲也会响。"],
	["封声大潮","护盾与截击起初需12点，潮水来得更勤。","第一幕需8点护盾与截击。两幕都是第3张起，每出一张多需4点。"],
	["裂日俯冲","至少出3张，仍要留一种新花色收尾。","打出至少2张，末张的花色在本轮只用这一次。"],
	["剪云坠翼","改为只看最后两张牌是否同色。","俯冲轮连打两张同色牌。第二阶段打完同色就停手。"],
	["旦暮双颜","首尾对色之外，至少要出三张牌。","奇数轮首尾同色，偶数轮首尾异色。错面会追伤并少抽牌。"],
	["丝雨穿针","引线后还须集戳，引线牌也能凑齐。","打出指定花色引线。失手会招来追伤和锁能。"],
	["落砂成刻","牌费目标轮换为3、4、2。","只算牌面费用，回能不抵扣。"],
	["逆时裁决","目标余能轮换为0、2、1。","至少打一张，再按剩余能量停手。"],
	["鲸吞日轮","首轮至少蓄两星，第二轮发动吞日。","至少打两张，合计牌费是2、4、6等正偶数，收手放2星。"],
	["沉梦夜航","从星色改为每轮轮换的引路色。","收手时手里留一张引路色牌，放2星。"],
	["缚雪逆鳞","第二阶段只打一张也会受罚。","避免相邻两张同色。第二阶段至少打两张异色牌。"],
	["烛海鳞火","双禁色交替变为三色轮转。","每出一张牌，禁色都会切换。至少打出一张并避开禁色。"]
]

# rule、met、interrupt 和 extra 来自同一判断。命中次数指攻击到目标，
# 有盾吸收也算；花费只计牌面总价。只对开战时已启用新招式的战局生效。
static func _answer(rule:String,met:bool,extra:int=0,interrupt:bool=false,tail:String="")->Dictionary:
	return {"rule":rule,"met":met,"extra":extra,"interrupt":interrupt,"tail":tail}

static func assessment(s:Dictionary)->Dictionary:
	if not s.get("tactics",false) or s.enemy>=100 or s.enemy in range(11,17) or s.foe_hp<=0 or s.get("outcome","")!="":return {}
	var tag=s.plan[3]
	var line=s.played_colors
	var played=line.size()
	var left=s.hand.size()-s.hand.count("wet")
	match tag:
		"sword":
			if s.enemy==2:return _answer("打出过刃牌，且至少有4点护盾",s.suits[0]>0 and s.block>=4,4)
			if s.enemy==8:return _answer("最后2张同色，且本轮至少花2点能量",played>=2 and line[-1]==line[-2] and s.paid_sum>=2,5)
		"claw":
			if s.enemy==9:return _answer("至少出2张，以潮牌收尾",played>=2 and line[-1]==1,2)
		"salt":return _answer("击破敌方护盾，且命中至少2次",s.foe_block<=0 and s.impacts>=2,5)
		"gust":return _answer("先出星牌，再出刃牌（可隔牌）",has_pair(s,2,0),0,true)
		"mirror":return _answer("至少出2张，相邻牌都异色",played>=2 and repeats(s)==0,4+mini(4,2*repeats(s)))
		"ratchet":return _answer("恰好出2张或4张",played in [2,4],6)
		"hollow":return _answer("击破敌方护盾，且本轮至少花2点能量",s.foe_block<=0 and s.paid_sum>=2,0,true)
		"frost":return _answer("至少出2张，首尾异色",played>=2 and line[0]!=line[-1],4,false,"下轮少1点能量")
		"arrow":return _answer("至少出2张，手牌最多留2张",played>=2 and left<=2,6)
		"snow":return _answer("刃牌后紧接潮牌",adjacent(s,0,1),7)
		"flame":
			if s.difficulty==5:return _answer("集齐一组邮戳",Master.douse(s),6)
			return _answer("至少出2张，含一张2费或更高的牌",s.heavy_count>0 and played>=2,6)
		"reef":return _answer("至少有5点护盾，且不少于敌人的护盾",s.block>=maxi(5,s.foe_block))
		"tax":return _answer("本轮集过戳，且没有余戳",paid_postage(s),0,false,"敌人获得1点力量。若这招使你失血，下轮少1点能量")
		"steel":return _answer("至少命中2次，且剩余至少1点能量",s.impacts>=2 and s.energy>=1)
		"plunder":return _answer("恰好出2张，共花至少2点能量",played==2 and s.paid_sum>=2)
		"jaw":return _answer("命中至少3次",s.impacts>=3)
		"pray":return _answer("出过两色，以%s牌收尾"%SUITS[thread(s)],s.seen.size()>=2 and s.last==thread(s))
		"redthread":return _answer("最后2张同色",played>=2 and line[-2]==line[-1],0,false,"下轮少抽2张")
		"lantern":return _answer("本轮打齐三色",s.seen.size()==3,0,true)
		"stage":return _answer("潮牌后紧接另一种花色",adjacent(s,1,0) or adjacent(s,1,2),0,false,"每次用牌命中，受到2点反伤")
		"parity":return _answer("出奇数张，至少3张" if s.turn%2 else "出偶数张，至少2张",played>=2 and played%2==s.turn%2)
		"dirge":return _answer("合印，或花至少3点能量且至少命中2次",s.art_used or (s.paid_sum>=3 and s.impacts>=2),0,false,"敌人获得1点力量")
		"inspect":return _answer("至少出2张，恰好留2张手牌",played>=2 and left==2)
		"siphon":return _answer("至少出2张，且没有余戳",played>=2 and s.stamps.is_empty(),0,false,"敌人吞掉剩余邮戳，每枚使它获得1点力量")
		"veil":return _answer("先出星牌，再出潮牌（可隔牌）",has_pair(s,2,1),0,false,"下轮少抽1张")
		"lure":return _answer("集戳后再命中一次",s.combo_strike)
		"horn":return _answer("至少出2种花色，最后1张不能是%s牌"%SUITS[ban(s)],s.seen.size()>=2 and s.last!=ban(s),0,false,"最后1张若触鳞，再受到4点毒伤")
		"rime":return _answer("至少出3张，从第3张起，不能与两张前的牌同色",played>=3 and echoes(s)==0)
		"lamp":return _answer("最后打出星牌，且前1张为刃牌或潮牌",played>=2 and line[-2]!=2 and line[-1]==2,0,true)
	return {}

static func adjacent(s:Dictionary,a:int,b:int)->bool:
	for i in range(1,s.played_colors.size()):
		if s.played_colors[i-1]==a and s.played_colors[i]==b:return true
	return false

static func reply_progress(s:Dictionary)->String:
	var tag=s.plan[3]
	match tag:
		"salt","steel","jaw":return "已命中%d次"%s.impacts
		"plunder","hollow","dirge":return "已出%d张，花了%d点能量"%[s.played,s.paid_sum]
		"arrow","inspect":return "已出%d张，手中%d张"%[s.played,s.hand.size()-s.hand.count("wet")]
		"tax","siphon","lure":return "已集%d组，余%d戳"%[s.combos,s.stamps.size()]
		"reef":return "我方%d盾，敌方%d盾"%[s.block,s.foe_block]
		"ratchet","parity":return "已出%d张"%s.played
	var seq=""
	for suit in s.played_colors:seq+=SUITS[suit]
	if seq.length()>6:seq=seq.left(1)+"…"+seq.right(4)
	return "已出"+seq if not seq.is_empty() else ""

static func current(state:Dictionary)->bool:
	return state.get("rules",6)==7 and not state.get("old_course",false)

static func paid_postage(s:Dictionary)->bool:
	# 旧航程集过戳就能交差。现行的追邮要在集戳后收好余戳。
	return s.combos>0 and (not current(s) or s.stamps.is_empty())

static func setup(s:Dictionary):
	s.merge({"played_colors":[],"paid_sum":0,"impacts":0,"heavy_count":0,
		"combo_strike":false,"last_attack":{}},false)

static func prepare(s:Dictionary):
	s.played_colors=[]
	s.paid_sum=0
	s.impacts=0
	s.heavy_count=0
	s.combo_strike=false
	if s.enemy in [106,107]:s.ticks=_ticks(s.enemy,s.phase,s.pturn)

static func _ticks(id:int,phase:int,step:int)->int:
	if id==106:return ([3,4,2] if phase==2 else [2,3,2])[(step-1)%3]
	return ([0,2,1] if phase==2 else [1,0,1])[(step-1)%3]

static func next_condition(s:Dictionary,tag:String,phase:int,step:int)->String:
	# 轮末是否涨攻，取决于玩家现在怎么收手。
	match s.plan[3]:
		"tax":
			if s.combos==0:return "本轮未集戳会加攻"
			if not paid_postage(s):return "留有余戳会加攻"
		"dirge":
			if not assessment(s).get("met",s.art_used):return "未应对时敌人加攻"
		"siphon":
			if not s.stamps.is_empty():return "本轮吞掉残戳会加攻"
		"guard":
			if s.enemy==10 and s.foe_block>0:return "本轮不破甲会加攻"
	match tag:
		"hymn":
			if current(s):return "恰好命中%d次"%(phase+1)
		"hush":
			if current(s):return "守势%d起，第3张起每张多需4点"%(8 if phase==1 else 12)
		"sunwing":
			if current(s):return "至少%d张，末张用本轮新色"%(phase+1)
		"guard":
			if s.get("patrol",false) and s.enemy==0:return "余盾越多撞得越重"
			if s.enemy==0:return "盾未破时加攻"
		"buff":
			if s.get("patrol",false):
				if s.enemy==1:return "星牌可打断磨羽"
				if s.enemy==4:return "单张至少2费或连出两张同色牌"
		"sword":
			if s.enemy==2:return "刃牌与4盾可减伤" if s.get("tactics",false) else "未出刃牌时加攻"
		"twins":return "至少%d张，首尾%s色"%[phase+1,"同" if (s.turn+1)%2 else "异"]
		"stitch":return SUITS[(s.turn+2)%3]+"牌引线"+("后集戳" if phase==2 else "")
		"sand":return "牌费合计%d"%_ticks(s.enemy,phase,step)
		"trial":return "至少一张，余%d能"%_ticks(s.enemy,phase,step)
	return ""

static func boss_index(id:int)->int:
	return (id-11) if id<17 else (id-94)

static func details(id:int)->Array:
	if id==Seal.ID:return Seal.TIPS
	return BOSS_TIPS[boss_index(id)]

static func ban(s:Dictionary,position:int=-1)->int:
	var ix=s.played if position<0 else position
	if s.enemy==111:
		return (s.turn+ix%(s.phase+1))%3
	return (s.turn+2*s.phase)%3

static func prior(s:Dictionary)->int:
	return s.played_colors[0] if not s.played_colors.is_empty() else -1

static func repeats(s:Dictionary)->int:
	var count=0
	for i in range(1,s.played_colors.size()):
		count+=int(s.played_colors[i]==s.played_colors[i-1])
	return count

static func echoes(s:Dictionary)->int:
	var count=0
	for i in range(2,s.played_colors.size()):
		count+=int(s.played_colors[i]==s.played_colors[i-2])
	return count

static func has_pair(s:Dictionary,first:int,second:int)->bool:
	var i=s.played_colors.find(first)
	return i>=0 and s.played_colors.find(second,i+1)>=0

static func thread(s:Dictionary)->int:
	return (s.turn+1)%3

static func beacon(s:Dictionary)->int:
	return 2 if s.phase==1 else (s.turn+1)%3

static func note_card(s:Dictionary,c:Dictionary,suit:int):
	s.played_colors.append(suit)
	var before=s.paid_sum
	s.paid_sum+=c.cost
	if c.cost>=2:s.heavy_count+=1
	match s.enemy:
		108:
			if s.has("opening_stars"):return
			var freed=floori(s.paid_sum/2.0)-floori(before/2.0)
			s.stars=maxi(0,s.stars-freed)
		109:
			if s.has("opening_stars"):return
			if suit==beacon(s):s.stars=maxi(0,s.stars-1)
		110:
			if s.last==suit:s.scales+=1
		111:
			if suit==ban(s,s.played):s.scales+=1

static func after_combo(s:Dictionary):
	if s.enemy==105 and thread(s) in s.played_colors:
		s.need=1

static func new_tag(s:Dictionary)->bool:
	return NAMES.has(s.plan[3])

static func guard_target(s:Dictionary)->int:
	var base=8 if s.phase==1 else 12
	return base+4*maxi(0,s.played-2) if current(s) else base

static func goal_hit(s:Dictionary)->bool:
	match s.plan[3]:
		"hymn":return s.impacts==s.phase+1 if current(s) else s.impacts>=s.phase+1
		"hush":return s.block+s.cut>=guard_target(s)
		"sunwing":return s.played>=s.phase+1 and (s.played_colors.count(s.last)==1 if current(s) else prior(s)!=s.last)
		"shear":
			if s.phase==1:return repeats(s)>0
			return s.played>=2 and s.played_colors[-1]==s.played_colors[-2]
		"twins":return s.played>=s.phase+1 and (prior(s)==s.last)==(s.turn%2==1)
		"stitch":return s.need>0 if s.phase==2 else thread(s) in s.seen
		"sand":return s.paid_sum==s.ticks
		"trial":return s.played>0 and s.energy==s.ticks
		"eclipse","lullaby":return s.stars==0
		"blizzard":return s.played>=s.phase and s.scales==0
		"ember":return s.played>0 and s.scales==0
	return false

static func achievement(s:Dictionary)->String:
	if s.enemy==Seal.ID:return "铜印松开" if Seal.solved(s) else ""
	if s.enemy>=100 and goal_hit(s):
		var i=s.base_enemy-11
		s[FLAGS[i]]+=1
		return SIGNS[i]
	return ""

# Harden the first two mistakes only. The second-phase minimum for the
# frost dragon is a separate penalty, not a third way of touching a scale.
static func _scale_force(s:Dictionary,base:int)->int:
	return base*s.scales+(2*mini(2,s.scales) if s.difficulty>0 else 0)

static func tweak(s:Dictionary,dmg:int)->int:
	var step=assessment(s)
	if not step.is_empty():
		if step.met:return 0 if step.interrupt else dmg
		# 深水巡逻按这招加伤，精英另按原有段数分摊威胁值。两者不叠同一份伤害。
		return dmg+step.extra
	var tag=s.plan[3]
	var offset=0
	match tag:
		"salt":offset=4 if s.foe_block>0 and s.impacts<2 else 0
		"gust":return 0 if prior(s)==2 else dmg
		"mirror":offset=mini(12,repeats(s)*4)
		"spring":offset=6 if s.energy==0 else 0
		"ratchet":offset=7 if s.played==3 else 0
		"hollow":return 0 if s.foe_block==0 else dmg
		"frost":offset=-3 if s.seen.size()>=2 else 0
		"crumb":offset=3*s.stamps.size()
		"arrow":offset=6 if s.hand.size()>2 else 0
		"snow":offset=-7 if has_pair(s,0,1) else 0
		"flame":offset=-6 if Master.douse(s) else 0
		"reef":offset=clampi(ceili((s.foe_block-s.block)*.5),0,7)
		"steel":offset=-2 if s.energy>=1 else 0
		"plunder":offset=mini(12,maxi(0,s.played-2)*3)
		"jaw":offset=-8 if s.impacts>=3 else 0
		"pray":offset=-7 if s.last==thread(s) else 0
		"redthread":offset=-4 if repeats(s)>0 else 0
		"lantern":return 0 if s.seen.size()==3 else dmg
		"parity":offset=-7 if s.played>0 and s.played%2==s.turn%2 else 0
		"dirge":offset=-5 if s.art_used else 0
		"inspect":offset=-6 if s.hand.size()>=2 else 0
		"veil":offset=-5 if has_pair(s,2,1) else 0
		"lure":offset=-8 if s.combo_strike else 0
		"rime":offset=mini(6,echoes(s)*2)
		"lamp":return 0 if s.last==2 else dmg
		"hymn","hush","sunwing","shear":return 0 if goal_hit(s) else dmg
		"twins","stitch":offset=0 if goal_hit(s) else 6
		"sand":offset=-10 if goal_hit(s) else mini(10,absi(s.ticks-s.paid_sum)*3)
		"trial":offset=-10 if goal_hit(s) else mini(9,absi(s.ticks-s.energy)*3)
		"eclipse","lullaby":
			if s.stars==0:return 0
			offset=5*s.stars
		"blizzard":
			offset=_scale_force(s,6)
			if s.phase==2 and s.played<2:offset+=6
		"ember":offset=_scale_force(s,5 if s.phase==1 else 7)
		_:
			if s.enemy==0 and tag=="guard" and s.foe_block>0:offset=s.foe_block if s.get("patrol",false) else 4
			if s.get("patrol",false) and tag=="buff":
				if s.enemy==1 and not can_buff(s):return 0
				if s.enemy==4 and can_buff(s):offset=8
			if s.enemy==2 and tag=="sword" and s.suits[0]==0:offset=2
			if s.enemy==9 and tag=="smash" and s.suits[1]>0:offset=-5
	return maxi(0,dmg+offset)

static func can_buff(s:Dictionary)->bool:
	if s.enemy==1:return s.suits[2]==0
	if s.enemy==5:return s.foe_block>0
	if s.enemy==4:return s.heavy_count==0 and (not s.get("patrol",false) or repeats(s)==0)
	return true

static func can_parry(s:Dictionary)->bool:
	match s.plan[3]:
		"parry":return true
		"cinder":return prior(s)!=2
		"stage":
			var step=assessment(s)
			return not step.met if not step.is_empty() else 1 not in s.played_colors
	return false

static func punish(f,hp_lost:bool):
	var s=f.s
	var step=assessment(s)
	match s.plan[3]:
		"steal":
			if s.energy>0:
				s.future-=1
				s.log+=" · 被窃1能"
		"frost":
			if not (step.get("met",s.seen.size()>=2)):
				s.future-=1
				s.log+=" · 少1能"
		"crumb":
			if not s.stamps.is_empty():
				s.stamps.clear()
				s.log+=" · 吞戳"
		"tax":
			if not paid_postage(s):
				s.rage+=1
				if hp_lost:s.future-=1
				s.log+=" · 敌攻+1"+("，少1能" if hp_lost else "")
		"redthread":
			if not step.get("met",repeats(s)>0):
				s.extra-=2
				s.log+=" · 少抽2张"
		"dirge":
			if not step.get("met",s.art_used):
				s.rage+=1
				s.log+=" · 敌攻+1"
		"siphon":
			if not s.stamps.is_empty():
				s.rage+=s.stamps.size()
				s.log+=" · 夺%d戳，敌攻+%d"%[s.stamps.size(),s.stamps.size()]
				s.stamps.clear()
		"veil":
			if not has_pair(s,2,1):
				s.extra-=1
				s.log+=" · 少抽1张"
		"horn":
			if s.last==ban(s):
				f._injury(4)
				s.log+=" · 逆鳞毒"
		"twins":
			if not goal_hit(s):
				s.extra-=1
				s.log+=" · 少抽1张"
		"stitch":
			if not goal_hit(s):
				s.future-=1
				s.log+=" · 少1能"
		"eclipse","lullaby":s.stars=0
		_:
			if s.enemy==10 and s.plan[3]=="guard" and s.foe_block>0:
				s.rage+=1
				s.log+=" · 敌攻+1"

static func counter_text(s:Dictionary)->String:
	var step=assessment(s)
	if not step.is_empty():return step.rule
	var tag=s.plan[3]
	match tag:
		"salt":return "盐甲已破，抵消4攻。" if s.foe_block==0 else "击破剩余%d点盾或命中2次，抵消4攻。已命中%d次。"%[s.foe_block,s.impacts]
		"steal":return "用完能量可削弱窃资，下轮不少能。" if s.get("hazards",false) else "用完本轮能量，否则下轮少1能。"
		"gust":return "第一张出星牌可打断纸燕齐射。"
		"mirror":return "每连出两张同色牌，敌攻+4，最多+12。已有%d对。"%repeats(s)
		"spring":return "若用完能量，这招多造成6点伤害。"
		"ratchet":return "恰好出3张，敌攻+7。已出%d张。"%s.played
		"hollow":return "护盾已破，沉击已打断。" if s.foe_block==0 else "击破剩余%d点盾可打断沉击。"%s.foe_block
		"frost":return "打出2种花色减3攻，否则下轮少1能。已有%d种。"%s.seen.size()
		"crumb":return "每枚残戳加3攻，敌人行动后残戳清空。"
		"arrow":return "手牌超2张时敌攻+6，现有%d张。"%s.hand.size()
		"snow":return "先出刃牌再出潮牌，敌攻减7。中间可出别的牌。"
		"cinder":return "首张出星牌可削弱引火并解除反击。否则每段牌伤反弹2点。" if s.get("hazards",false) else "首张出星牌可解除反击，否则每段牌伤反弹2点。"
		"flame":return "打出一张至少2费的牌，敌攻减6。"
		"reef":return "敌甲多%d点，每多2点加1攻，不足2点也算，最多加7攻。"%maxi(0,s.foe_block-s.block)
		"tax":
			if current(s):return "本轮集戳且不留余戳。否则敌攻永久+1，追邮若使你失血，下轮再少1能。"
			return "本轮未集戳，敌攻永久+1。此时追邮若使你失血，下轮再少1能。"
		"steel":return "留至少1能，敌人每段少打2伤。"
		"plunder":return "第3张起每张加3攻，最多加12。已出%d张。"%s.played
		"jaw":return "本轮累计命中3次减8攻。已命中%d次。"%s.impacts
		"pray":return "以%s收尾，风祷减7攻。"%SUITS[thread(s)]
		"redthread":return "连出2张同色牌减4攻，否则下轮少抽2张。"
		"lantern":return "打出3种花色可打断灯阵，已有%d种。"%s.seen.size()
		"stage":return "打出潮牌可停止反击，此前每段牌伤反弹2点。"
		"parity":return "出%s张牌减7攻，不出牌无效。已出%d张。"%["奇数" if s.turn%2 else "偶数",s.played]
		"dirge":return "本轮合印减5攻，否则敌攻永久+1。"
		"inspect":return "保留至少2张手牌减6攻，现有%d张。"%s.hand.size()
		"siphon":return "敌人将吞掉残戳，每枚令敌攻永久+1。"
		"veil":return "先星后潮（可隔牌）减5攻，否则下轮少抽1张。"
		"lure":return "集戳后再命中1次，切断钓线减8攻。"
		"horn":return "最后1张若是%s牌，额外受到4点毒伤。"%SUITS[ban(s)]
		"rime":
			var forbidden="下张避开%s。"%SUITS[s.played_colors[-2]] if s.played_colors.size()>=2 else ""
			return "隔一张又出同色牌，每次每段加2攻，最多加6攻。"+forbidden
		"lamp":return "以星色收尾可打断宫火。"
		"hymn":
			if current(s):
				if s.impacts>s.phase+1:return "已命中%d次，超过%d次，本轮无法再打断三叠钟。"%[s.impacts,s.phase+1]
				if s.impacts==s.phase+1:return "已命中%d次。再次命中，三叠钟将恢复。"%s.impacts
				return "恰好命中%d次可打断。已命中%d次，打盾也算。"%[s.phase+1,s.impacts]
			return "已命中%d/%d次，达标可打断三叠钟。"%[s.impacts,s.phase+1]
		"hush":
			if current(s):return "护盾与截击合计%d/%d，达标打断。第3张起，每出1张多需4点。"%[s.block+s.cut,guard_target(s)]
			return "护盾与截击合计%d/%d，达标可打断禁声潮。"%[s.block+s.cut,guard_target(s)]
		"sunwing":
			if current(s):
				var unused=""
				for i in 3:
					if i not in s.played_colors:unused+=SUITS[i]
				if goal_hit(s):return "现在结束回合可打断裂日。再出牌会重新判断末张花色。"
				if unused=="":return "三种花色都用过，本轮无法再打断裂日。"
				return "至少出%d张，最后1张用本轮没出过的花色，可打断裂日。还可用%s。"%[s.phase+1,"、".join(unused.split(""))]
			return "至少出%d张且首尾异色可打断裂日。首张%s。"%[s.phase+1,SUITS[prior(s)] if prior(s)>=0 else "未出"]
		"shear":return "最后2张同色可打断剪风。" if s.phase==2 else "连出2张同色牌可打断剪风。"
		"twins":
			var colors="按出牌时的颜色算。" if prior(s)<0 else "首张%s，末张%s。"%[SUITS[prior(s)],SUITS[s.last]]
			return "首尾%s色，至少%d张。"%["同" if s.turn%2 else "异",s.phase+1]+colors+"失手加6攻，下轮少抽1张。"
		"stitch":return "先用%s牌引线再集戳，同张也算。否则加6攻，下轮少1能。"%SUITS[thread(s)] if s.phase==2 else "打出%s牌，否则加6攻，下轮少1能。"%SUITS[thread(s)]
		"sand":return "已花%d能，恰好花%d能减10攻。每差1能加3攻，最多加10。回能不抵扣。"%[s.paid_sum,s.ticks]
		"trial":return "出牌后恰好留%d能减10攻，现有%d能。每差1能加3攻，最多加9。"%[s.ticks,s.energy]
		"eclipse":return "胃中%d星，每满2费放出1星，清空打断吞日。"%s.stars
		"lullaby":return "胃中%d星，每张%s牌放出1星，清空打断吞梦。"%[s.stars,SUITS[beacon(s)]]
		"blizzard":
			var price="前两对各+8，之后+6" if s.difficulty>0 else "每对+6"
			return "相邻同色%s。%s"%[price,"不足2张另+6。" if s.phase==2 else "已触%d次。"%s.scales]
		"ember":
			var order="下张禁%s，逐张轮换。"%SUITS[ban(s)]
			var base=5 if s.phase==1 else 7
			return order+("前两次各+%d，之后+%d。"%[base+2,base] if s.difficulty>0 else "每次+%d攻。"%base)
	if s.enemy==108 and tag=="star":
		return "胃中%d星，出牌每累计2费释1星。当前%d费。"%[s.stars,s.paid_sum]
	if s.enemy==109 and tag=="star":
		return "胃中%d星，本轮每张%s牌释放1星。"%[s.stars,SUITS[beacon(s)]]
	if s.enemy in [100,101,102,103]:
		if current(s):return "护盾可抵挡伤害。"
		return ["三叠钟要多次命中，打盾也算。","禁声潮看护盾与截击之和。","裂日时，首尾两张牌须异色。","剪风时须连出2张同色牌。"][s.enemy-100]
	if s.get("patrol",false):
		if s.enemy==0 and tag=="guard":
			return "信箱盾剩%d点，每剩1点，盾撞多1攻。"%s.foe_block if s.foe_block>0 else "信箱盾已破，盾撞不再加攻。"
		if s.enemy==1 and tag=="buff":
			return "打出星牌可打断磨羽。否则纸鹤先出击，再永久加1攻。" if can_buff(s) else "星光打乱了羽阵，出击和加攻都已打断。"
		if s.enemy==4 and tag=="buff":
			var text="单张至少2费或连出两张同色牌可卸磨刃。未卸，本击已加8攻，往后加1攻。" if can_buff(s) else "已卸磨刃，只余普通一击。"
			if s.difficulty==5:text+="本轮已露破绽。" if s.heavy_count>0 else "单张至少2费另使敌人露破绽。"
			return text
	if s.enemy==0 and tag=="guard":return "击破信箱盾，削去4点额外攻击。"
	if s.enemy==1 and tag=="buff":return "打出星牌阻止磨羽，否则敌攻永久+1。" if can_buff(s) else "星光扰乱磨羽，敌人无法加攻。"
	if s.enemy==5 and tag=="buff":return "蓄势时可破盾，阻止敌人永久加攻。"
	if s.enemy==2 and tag=="sword":return "打出1张刃牌可抵消额外2攻。" if s.suits[0]==0 else "已出刃牌，抵消额外2攻。"
	if s.enemy==4 and tag=="buff":return "单张牌达到2费可打断磨刃，否则敌攻永久+1。"
	if s.enemy==9 and tag=="smash":return "捶打时出一张潮牌可减5攻。"
	if s.enemy==10 and tag=="guard":return "本轮击破轮甲，否则敌攻永久+1。"
	return ""

static func kind(tag:String) -> String:
	if tag=="impress":return "smash"
	if tag=="rubout":return "slash"
	if tag=="sign":return "volley"
	match tag:
		"bell","hymn","hush":return "bell"
		"wind","sunwing","shear":return "wind"
		"mask","twins","stitch":return "mask"
		"dial","sand","trial":return "dial"
		"swallow","eclipse","lullaby":return "swallow"
		"dragon","ember","blizzard":return "dragon"
		"claw","sword","saw","ratchet","spring","rime","jaw":return "slash"
		"dive","flap","gust","steel","arrow","string":return "volley"
		"fang","venom","horn","lure":return "pierce"
		"smash","guard","plunder","reef","hollow","salt","parity":return "smash"
		"bind","wipe","redthread","veil","crumb","siphon","steal","tax","inspect":return "bind"
		"buff":return "charge"
		"stage","parry","mirror","cinder":return "parry"
	return "pulse"

static func progress(s:Dictionary)->Dictionary:
	if s.enemy==Seal.ID:return Seal.progress(s)
	if s.enemy<100:return {}
	var label=""
	var value=0
	var target=0
	var met=goal_hit(s)
	match s.plan[3]:
		"hymn":
			label="恰好命中" if current(s) else "命中"
			value=s.impacts
			target=s.phase+1
		"hush":
			label="守势"
			value=s.block+s.cut
			target=guard_target(s)
		"sunwing":
			label="新色收尾" if current(s) else "首尾异色"
			value=s.played
			target=s.phase+1
		"shear":
			label="末尾同色" if s.phase==2 else "同色连打"
			value=int(met)
			target=1
		"twins":
			label="首尾同色" if s.turn%2 else "首尾异色"
			value=s.played
			target=s.phase+1
		"stitch":
			label=SUITS[thread(s)]+("后集戳" if s.phase==2 else "色引线")
			value=int(thread(s) in s.seen)+int(s.phase==2 and met)
			target=s.phase
		"sand":
			label="牌费"
			value=s.paid_sum
			target=s.ticks
		"trial":
			label="余能"
			value=s.energy
			target=s.ticks
		"star","eclipse","lullaby":
			# 引路色已经写在本轮招式上，供回放与界面同步读取，不取未翻开的手牌。
			if s.enemy==109 and s.has("opening_stars"):
				return {"label":"剩星","value":s.stars,"target":0,"met":s.stars==0,"keep_suit":beacon(s)}
			label="剩星"
			value=s.stars
			target=0
			met=value==0
		"blizzard","ember":
			label="触鳞"
			value=s.scales
			target=0
		_:return {}
	return {"label":label,"value":value,"target":target,"met":met}

static func is_warning(a:Array)->bool:
	return NAMES.has(a[3]) or a[0]*a[1]>=13 or a[3] in ["buff","drain","parry","wipe","bind","venom","bell","wind","swallow","dragon","dial","mask"]
