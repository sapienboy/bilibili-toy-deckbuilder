extends RefCounted
const Orders = preload("res://scripts/enemy_orders.gd")
const Formation = preload("res://scripts/formation.gd")
## [raw damage per hit, hits, armor at start of round, behavior]
## These patterns also power the next-turn forecast. Nothing here rolls dice.
const HP = [42,39,43,40,42,45,41,40,42,41,41,142,136,172,166,288,284]
const PATTERNS = [
	[[8,1,0,"claw"],[5,1,7,"guard"],[13,1,0,"claw"]],
	[[4,2,0,"flap"],[0,0,6,"buff"],[13,1,0,"dive"]],
	[[7,1,8,"sword"],[13,1,0,"sword"],[8,1,5,"guard"]],
	[[7,1,0,"drain"],[10,1,0,"spark"],[5,2,0,"spark"]],
	[[8,1,0,"buff"],[8,1,0,"buff"],[12,1,0,"sword"]],
	[[0,0,8,"buff"],[11,1,0,"bind"],[4,3,0,"string"]],
	[[8,1,0,"wipe"],[5,2,0,"flap"],[14,1,0,"sky"]],
	[[7,1,0,"venom"],[10,1,0,"fang"],[5,2,0,"fang"]],
	[[7,1,0,"sword"],[8,1,3,"parry"],[13,1,0,"sword"]],
	[[3,3,0,"claw"],[15,1,0,"smash"],[5,1,0,"claw"]],
	[[7,1,5,"guard"],[6,2,0,"saw"],[5,1,7,"guard"]],
	[[12,1,0,"claw"],[20,1,13,"bell"],[6,2,0,"claw"]],
	[[4,3,0,"flap"],[22,1,0,"wind"],[14,1,0,"dive"]],
	[[10,1,0,"mask"],[5,2,5,"mask"],[13,1,0,"mask"]],
	[[17,1,0,"dial"],[14,1,5,"dial"],[23,1,0,"dial"]],
	[[15,1,0,"star"],[6,3,6,"star"],[16,1,0,"swallow"]],
	[[13,1,6,"dragon"],[15,1,0,"dragon"],[18,1,0,"dragon"]]
]
const FINALES = [
	[[25,1,18,"bell"],[6,3,0,"claw"],[17,1,0,"claw"]],
	[[25,1,0,"wind"],[5,3,0,"flap"],[24,1,0,"wind"]],
	[[13,1,0,"mask"],[6,2,5,"mask"],[15,1,0,"mask"]],
	[[19,1,0,"dial"],[21,1,0,"dial"],[26,1,3,"dial"]],
	[[21,1,0,"star"],[19,1,0,"swallow"],[7,3,4,"star"]],
	[[17,1,0,"dragon"],[15,1,5,"dragon"],[21,1,0,"dragon"]]
]
const NAMES = {
	"claw":"钳击", "guard":"盾撞", "flap":"刃羽", "buff":"蓄势", "dive":"突刺",
	"sword":"斩击", "drain":"麻痹", "spark":"放电", "bind":"封线",
	"string":"提线", "wipe":"抹印", "sky":"星陨", "venom":"毒牙", "fang":"缠咬",
	"parry":"反击", "smash":"捶打", "saw":"飞轮", "bell":"钟鸣", "wind":"俯冲",
	"mask":"操丝", "dial":"摆锤", "star":"鲸歌", "swallow":"吞星", "dragon":"逆鳞"
}
const SUITS = ["刃", "潮", "星"]
const SAFE_PLAYS = 5
const MAX_EXCESS = 5
const STAR_FORCE = 6

# The shield appears after card four. Finishing on four cards wastes none of
# the player's damage; playing on can still pay off with pierce, ink or utility.
static func surge_guard(s:Dictionary) -> int:
	if s.foe_hp==0 or (s.enemy==16 and Formation.broken(s,2)):return 0
	if s.difficulty==0 or s.chapter<2 or not (s.elite or s.base_enemy>=11) or s.plan[3]=="bell":
		return 0
	return (12 if s.base_enemy>=11 else 8) + 4*(s.chapter-2)

# An unfinished group exposes the courier only while playing a long turn.
# Count cards, not extra stamps or arts. Recompute from live state so a set
# completed by a reply or an intercepted letter closes the window too.
static func pursuit_rate(s:Dictionary) -> int:
	if s.difficulty==0 or s.chapter<2 or (not s.elite and s.base_enemy<11):return 0
	return 4 if s.difficulty==1 else 5

static func pursuit(s:Dictionary) -> int:
	if s.played<=SAFE_PLAYS or s.stamps.is_empty() or s.plan[1]<=0:return 0
	var budget=mini(MAX_EXCESS,s.played-SAFE_PLAYS)*pursuit_rate(s)
	# One shared budget. A redirected segment also takes its share away.
	return floori(budget/float(s.plan[1]))

static func _new_stars(s:Dictionary,phase:int,step:int,held:int) -> int:
	var limit=1 if Formation.broken(s,1) else 5
	return mini(limit,held+(2 if phase==2 and step%3==1 else 1))

static func _song(s:Dictionary,stars:int,hits:int) -> int:
	if s.difficulty==0 or Formation.broken(s,2):return 0
	return floori(STAR_FORCE*stars/float(hits))

static func max_health(s: Dictionary) -> int:
	var chapter_scale = 1.0 if s.base_enemy >= 11 else [1.0,1.62,2.21][s.chapter-1]
	if s.base_enemy>=13 and s.difficulty>=1:
		chapter_scale *= 1.14
	var elite_scale = 1.39 if s.elite else 1.0
	var hp=HP[s.base_enemy]
	if s.enemy>=100:hp=Orders.LIEGES[s.enemy-100][0]
	elif s.enemy>=17:hp=Orders.PATROLS[s.enemy-17][0]
	return roundi(hp*chapter_scale*elite_scale*[0.84,1.0,1.15][s.difficulty])

static func sequence(s: Dictionary, phase: int, step: int) -> Array:
	var pattern = FINALES[s.base_enemy-11] if phase==2 and s.base_enemy>=11 else PATTERNS[s.base_enemy]
	if s.enemy>=100:pattern=Orders.LIEGES[s.enemy-100][phase]
	elif s.enemy>=17:pattern=Orders.PATROLS[s.enemy-17][1]
	return pattern[(step-1)%pattern.size()]

static func begin(s: Dictionary):
	s.pturn += 1
	if s.base_enemy>=11 and s.phase==1 and s.foe_hp*2<=s.foe_max:
		s.phase = 2
		s.pturn = 1
		s.stars = 0
	s.plan = sequence(s,s.phase,s.pturn).duplicate()
	s.foe_block = s.plan[2] + (4 if s.elite and s.turn==1 else 0)
	s.order = [(s.turn+1)%3]
	if s.phase==2:
		s.order.append(s.turn%3)
	s.need = 0
	s.ticks = [3,2,4][(s.pturn-1)%3] if s.phase==2 else 3
	if s.base_enemy==15:
		s.stars = _new_stars(s,s.phase,s.pturn,s.stars)
	Orders.prepare(s)
	Formation.begin(s)

static func record_suit(s: Dictionary, suit: int):
	if not s.seen.has(suit):
		s.seen.append(suit)
	if s.enemy==13 and s.need<s.order.size() and suit==s.order[s.need]:
		s.need += 1
	if s.enemy==16 and suit==forbidden(s):
		if Formation.broken(s,1) and not s.grace:s.grace=true
		else:s.scales += 1

static func forbidden(s: Dictionary) -> int:
	return Orders.ban(s)

static func amount(s: Dictionary, raw: int, hits: int, plus: int=0, weakness: int=-1) -> int:
	if raw<=0:
		return 0
	var chapter_scale = 1.0 if s.base_enemy>=11 else [1.0,1.33,1.68][s.chapter-1]
	if s.difficulty==1 and s.chapter>=2:
		chapter_scale *= 1.14
	var scale = chapter_scale * [0.88,1.16,1.46][s.difficulty] * (1.30 if s.elite else 1.0)
	var calm = 9 if s.base_enemy>=11 else 6
	if s.base_enemy>=15 and s.difficulty>0:calm=4
	var tide = maxi(0, s.turn+plus-calm)
	var impact = roundi(raw*scale) + s.rage + int(ceil(tide*2.0/max(1,hits)))
	var weak_turns = s.weak if weakness<0 else weakness
	if weak_turns>0:
		impact = floori(impact*0.75)
	return maxi(1,impact)

static func attack(s: Dictionary) -> int:
	if s.foe_hp==0 and Formation.squad(s):return 0
	var raw = s.plan[0]
	var offset = 0
	match s.plan[3]:
		"bell":
			if s.foe_block<=0 or Formation.broken(s,1):
				return 0
		"wind":
			if s.seen.size()>=Formation.wind_goal(s):
				return 0
		"mask":
			if s.need<s.order.size() and not Formation.broken(s,1):
				raw += 7 if s.plan[1]==1 else 4
		"dial":
			offset = -10 if Formation.clock_met(s) else (0 if Formation.broken(s,1) else maxi(0,s.played-s.ticks)*5)
		"star":
			offset = _song(s,s.stars,s.plan[1])
		"swallow":
			if s.stars==0:
				return 0
			offset = (2 if Formation.broken(s,2) else 5)*s.stars
		"dragon":
			offset = s.scales*(3 if Formation.broken(s,2) else (5 if s.phase==1 else 7))
	var total=Orders.tweak(s,maxi(0,amount(s,raw,s.plan[1])+offset))
	if total>0:total+=pursuit(s)
	return Formation.main_attack(s,total,s.plan[3])

static func describe(plan:Array,dmg:int) -> String:
	if dmg==0:
		return "蓄势" if plan[0]==0 else "已打断"
	var label=NAMES.get(plan[3],Orders.NAMES.get(plan[3],"攻击"))
	return label+" "+str(dmg)+("×"+str(plan[1]) if plan[1]>1 else "")

static func shifting(s:Dictionary)->bool:
	return s.base_enemy>=11 and s.phase==1 and s.foe_hp>0 and s.foe_hp*2<=s.foe_max

static func upcoming(s:Dictionary)->Array:
	var shifts=shifting(s)
	return sequence(s, 2 if shifts else s.phase, 1 if shifts else s.pturn+1)

static func forecast(s: Dictionary) -> String:
	if Formation.squad(s) and s.foe_hp==0:return "搭档继续行动"
	var a = upcoming(s)
	if a[3]=="bell" and Formation.broken(s,1):return "钟槌已毁"
	var weak_turns=maxi(0,s.weak-1)
	if 32 in s.relics and s.turn+1 in [2,4]:weak_turns+=1
	var dmg = amount(s,a[0],a[1],1,weak_turns)
	# Start the next order with no cards played or scales touched. Unspent
	# stamps persist, but cannot trigger a pursuit before the sixth card.
	var shifts=shifting(s)
	var phase=2 if shifts else s.phase
	if s.base_enemy==15:
		var held=0 if shifts or s.plan[3] in ["swallow","eclipse","lullaby"] else s.stars
		var stars=_new_stars(s,phase,1 if shifts else s.pturn+1,held)
		if a[3]=="star":dmg+=_song(s,stars,a[1])
		else:dmg+=(2 if Formation.broken(s,2) else 5)*stars
	if a[3]=="blizzard" and phase==2:dmg+=6
	if s.plan[3]=="buff" and Orders.can_buff(s) and dmg>0:
		dmg += 1
	dmg=Formation.main_attack(s,dmg,a[3])
	var special = Orders.is_warning(a)
	return describe(a,dmg) + ("*" if special else "")

static func hint(s: Dictionary, book) -> String:
	var text=_counter(s,book)
	var rate=pursuit_rate(s)
	if rate>0 and s.played>=SAFE_PLAYS-1 and s.foe_hp>0:
		text+="第%d张起留戳每张至多+%d攻，上限%d，集齐即消。"%[SAFE_PLAYS+1,rate,MAX_EXCESS*rate]
	return text

static func _counter(s: Dictionary, book) -> String:
	if s.plan[3]=="star" and _song(s,1,s.plan[1])>0:
		var method="集齐三戳释1星。"
		if s.enemy==108:method="每2费释1星，已出%d费。"%s.paid_sum
		if s.enemy==109:method="出%s牌释1星。"%SUITS[Orders.beacon(s)]
		return "胃中%d星，每星每段+%d攻。"%[s.stars,_song(s,1,s.plan[1])]+method
	var targeted=Orders.counter_text(s)
	if targeted!="":return targeted
	if s.base_enemy<11:
		if s.enemy>=17:
			var label=Orders.NAMES.get(upcoming(s)[3],"")
			return "下轮出「"+label+"」。"+book.enemy(s.enemy).trait if label!="" else book.enemy(s.enemy).trait
		match s.plan[3]:
			"bind": return "封线若让你失血，下轮少抽2张。"
			"drain": return "麻痹若让你失血，下轮少1能。"
			"parry": return "刀阵开启，每次牌击都会被反弹2伤。"
			"venom": return "毒牙伤到生命时，追加3点穿盾毒伤。"
			"wipe": return "振翼将清空未结算邮戳，尽快集齐。"
		return book.enemy(s.enemy).trait
	match s.base_enemy:
		11:
			if Formation.broken(s,1):return "钟槌已毁，钟鸣永久打断。"
			if s.plan[3]=="bell":
				return "钟甲已裂，本轮巨浪被打断。" if s.foe_block<=0 else "震潮将至！打破剩余%d钟甲即可打断。"%s.foe_block
			return "钟鸣时需破甲，留好高伤牌。"
		12:
			if s.plan[3]=="wind":
				var goal=Formation.wind_goal(s)
				return "风翼尽断！本轮俯冲被打断。" if s.seen.size()>=goal else "本轮打出%d色牌打断俯冲，已有%d色。"%[goal,s.seen.size()]
			return "俯冲轮打出不同颜色的牌能折断风翼。"
		13:
			if s.need>=s.order.size():
				return "傀儡线已断！免除追击和锁能。"
			var required = []
			for i in range(s.need,s.order.size()):
				required.append(SUITS[s.order[i]])
			if Formation.broken(s,1) and Formation.broken(s,2):return "双面已破。按%s出牌仍可完成断线委托。"%("、".join(required))
			if Formation.broken(s,1):return "追击已解除。依次出%s免去锁能。"%("、".join(required))
			if Formation.broken(s,2):return "不再锁能。打出%s可免追击。"%("、".join(required))
			return "依次出%s，可削弱攻击并避免下轮少1能。"%"、".join(required)
		14:
			if Formation.broken(s,2) or Formation.broken(s,1):
				var range_tip="%d至%d张"%[s.ticks-1,s.ticks+1] if Formation.broken(s,2) else "%d张"%s.ticks
				return "出%s减10攻，%s。已出%d张。"%[range_tip,"多出不加攻" if Formation.broken(s,1) else "每超一张加5攻",s.played]
			return "恰好出%d张减10攻，每超一张加5攻。已出%d张。"%[s.ticks,s.played]
		15:
			return "胃中%d星，每次连招消1星。%s"%[s.stars,"清空可打断吞星！" if s.plan[3]=="swallow" else ("吞星时每星加2攻。" if Formation.broken(s,2) else "吞星时每星加5攻。")]
		16:
			var price=3 if Formation.broken(s,2) else (5 if s.phase==1 else 7)
			var free="首张已免，" if s.get("grace",false) else "首张免，"
			return "逆鳞为%s，%s每次加%d攻。已触%d次。"%[SUITS[forbidden(s)],free if Formation.broken(s,1) else "",price,s.scales]
	return ""
