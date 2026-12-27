extends RefCounted
## Public ranks are 1..5. Index zero is reserved for a chart started on
## the retired rules, and cannot be selected or earn a ranked clear.
const FIRST=1
const LAST=5
const Words=preload("res://scripts/foundation.gd")
const Orders=preload("res://scripts/enemy_orders.gd")
const NAMES=Words.TRIAL_NAMES
const GOLD=[62,45,40,37,34,32]
const PREVIOUS_CROSSING=[34,22,20,19,17,15]
const CROSSING=[34,14,13,12,11,10]
const REST=[30,25,24,23,22,20]
const LAMP=[24,28,29,30,32,33]
const MERCHANT=[67,81,83,85,87,89]
const HP=[.84,1.,1.05,1.1,1.15,1.18]
const STRIKE=[.88,1.16,1.29,1.40,1.54,1.62]
const LATE=[.88,1.3224,1.392,1.47,1.615,1.69]
const PARTNER=[.8,1.,1.07,1.15,1.23,1.27]
# 新航程把主要压力留给危招和构筑。旧档继续按原海图的倍率。
const SEAS_HP=[.84,1.,1.02,1.04,1.06,1.08]
const SEAS_STRIKE=[.88,1.16,1.19,1.22,1.25,1.28]
const SEAS_LATE=[.88,1.3224,1.34,1.36,1.39,1.41]
const SEAS_PARTNER=[.8,1.,1.04,1.08,1.12,1.16]
const PURSUIT=[0,4,4,5,5,5]
# Only the leader's first strike in a round can slip through armour.
# Cut and block have separate budgets. Multiple attacks only pierce once.
const PIERCE=[0,2,3,4,5,6]
const PREVIOUS_PIERCE=[0,0,2,4,6,8]
const ELITE_PRESSURE=6
# 星海按剩星逐颗结算。放掉一颗就少一份，不设额外的重击门槛。
const STAR_PIERCE=4
const STAR_CHARGE=3
# 精英首招按 30–47 排列。轮换花色按第一轮算，后续意图随轮次更新。
const ELITE_OPENINGS=[
	"护盾不低于敌甲","集戳且不留余戳","留1能",
	"最多出2张","命中3次","星牌收尾",
	"连出两张同色","打齐三色","打出潮牌",
	"出奇数张","用战技","手里留2张",
	"不留残戳","先星后潮","集戳后再命中",
	"末张避开刃","隔张不重色","星牌收尾"]

static func elite_opening(id:int)->String:
	return ELITE_OPENINGS[id-30] if id in range(30,48) else ""

static func current(state:Dictionary)->bool:
	return Orders.current(state)

static func crossing(state:Dictionary)->int:
	return CROSSING[state.difficulty] if current(state) else PREVIOUS_CROSSING[state.difficulty]

# The opening and every repeat use the same visible counter. Split the six
# extra damage across hits, but only the leader's first hit can pierce.
static func elite_force(s:Dictionary)->int:
	if not s.get("elite",false) or not current(s) or s.foe_hp<=0:return -1
	var countered=false
	match s.plan[3]:
		"reef":countered=s.block>=s.foe_block
		"tax":countered=Orders.paid_postage(s)
		"steel":countered=s.energy>=1
		"plunder":countered=s.played<=2
		"jaw":countered=s.impacts>=3
		"pray":countered=s.last==Orders.thread(s)
		"redthread":countered=Orders.repeats(s)>0
		"lantern":countered=s.seen.size()==3
		"stage":countered=not Orders.can_parry(s)
		"parity":countered=s.played>0 and s.played%2==s.turn%2
		"dirge":countered=s.art_used
		"inspect":countered=s.hand.size()>=2
		"siphon":countered=s.stamps.is_empty()
		"veil":countered=Orders.has_pair(s,2,1)
		"lure":countered=s.combo_strike
		"horn":countered=s.last!=Orders.ban(s)
		"rime":countered=Orders.echoes(s)==0
		"lamp":countered=s.last==2
		_:return -1
	return 0 if countered else floori(float(ELITE_PRESSURE)/maxi(1,s.plan[1]))

static func piercing(s:Dictionary)->int:
	if s.get("enemy",-1)==112:return preload("res://scripts/day_seal.gd").piercing(s)
	if s.get("old_course",false):return 0
	if not current(s):return PREVIOUS_PIERCE[s.difficulty]
	return PIERCE[s.difficulty]+exposure(s)+(ELITE_PRESSURE if elite_force(s)>0 else 0)

# 守门人只在本招没有拆开时追加首段穿盾。仍先截击，连打不重复计。
static func exposure(s:Dictionary)->int:
	if s.get("base_enemy",-1)<11 or not current(s) or s.foe_hp<=0:return 0
	const Form=preload("res://scripts/formation.gd")
	match s.plan[3]:
		"bell":return 14 if s.foe_block>0 and not Form.broken(s,1) else 0
		"wind":return 14 if s.seen.size()<Form.wind_goal(s) else 0
		"hymn","hush","sunwing","shear":return 0 if Orders.goal_hit(s) else 14
		"mask":return 14 if s.need<s.order.size() and not Form.broken(s,1) else 0
		"dial":return 14 if not Form.clock_met(s) and not Form.broken(s,1) else 0
		"twins","stitch","sand","trial":return 0 if Orders.goal_hit(s) else 14
		"star","swallow","eclipse","lullaby":
			if Form.broken(s,2):return 0
			return STAR_PIERCE*s.stars
		"dragon":
			if Form.broken(s,2):return 0
			if s.scales==0 and (s.phase==1 or s.seen.size()>=2):return 0
		"blizzard":
			if Orders.goal_hit(s) and (s.last==Orders.thread(s) or s.art_used):return 0
		"ember":
			if s.scales==0 and s.seen.size()>=s.phase:return 0
		_:return 0
	return 20+4*clampi(s.scales-1,0,3)

static func charge(s:Dictionary)->int:
	if s.base_enemy<13:return 14 if s.phase==1 else 18
	if s.base_enemy<15:return 10 if s.phase==1 else 14
	if s.base_enemy==15:return STAR_CHARGE*s.stars
	return 15 if s.phase==1 else 18

static func health(s:Dictionary)->float:
	return (SEAS_HP if current(s) else HP)[s.difficulty]

static func partner(s:Dictionary)->float:
	return (SEAS_PARTNER if current(s) else PARTNER)[s.difficulty]

static func strike(rank:int,chapter:int,archived:bool,modern:bool=false)->float:
	if modern and not archived:return SEAS_LATE[rank] if chapter>=2 else SEAS_STRIKE[rank]
	# Old high seas used one value across chapters.
	if archived and rank==4:return 1.46
	return LATE[rank] if chapter>=2 else STRIKE[rank]

static func whole_number(n)->bool:
	return n is int or (n is float and is_finite(n) and n==int(n))

# The same rows are used by all couriers, before sailing and at sea.
# Each pair is a left-hand label and its text. Never put story gates here.
static func entries(rank:int,old:bool=false,version:int=7)->Array:
	if rank==0 or old:
		return [
			["旧航程","这趟仍照出海时的规矩走。"],
			["行装","初始%d邮贝，回血花%d，信物花%d"%[GOLD[rank],LAMP[rank],MERCHANT[rank]]],
			["调养","休整回生命上限的%d%%，渡海回%d%%"%[REST[rank],PREVIOUS_CROSSING[rank]]]]
	var rows=[
		["行装","初始%d邮贝，回血花%d，买信物花%d"%[GOLD[rank],LAMP[rank],MERCHANT[rank]]+("。折帆集回血和商店八折" if version!=7 else "")],
		["调养","按生命上限回复，休整%d%%，过章%d%%"%[REST[rank],CROSSING[rank] if version==7 else PREVIOUS_CROSSING[rank]]]]
	if rank>1:
		var life=SEAS_HP if version==7 else HP
		var aide=SEAS_PARTNER if version==7 else PARTNER
		var early=SEAS_STRIKE if version==7 else STRIKE
		var late=SEAS_LATE if version==7 else LATE
		rows.append(["敌阵","比平潮多%d%%生命，援敌伤害多%d%%"%[roundi(100*(life[rank]-1)),roundi(100*(aide[rank]-1))]])
		rows.append(["主敌","较平潮，首章伤害多%d%%，往后多%d%%"%[roundi(100*(early[rank]/early[1]-1)),roundi(100*(late[rank]/late[1]-1))]])
	var through=PIERCE[rank] if version==7 else PREVIOUS_PIERCE[rank]
	if through>0:
		rows.append(["穿盾",("首击穿盾%d点，精英、首领可追加，截击可挡" if version==7 else "主敌每轮首击最多穿盾%d点，截击可挡")%through])
	else:
		rows.append(["穿盾","主敌首击无穿盾加成"])
	rows.append(["潮甲","首章起，每轮出第4张牌后精英和首领获得护盾" if version==7 else "二章起，精英和首领在第4张牌后起盾"])
	rows.append(["追击","六海有余戳时，第6至10张每张至多加%d攻"%PURSUIT[rank]])
	if rank==LAST:rows.append(["变招","六海添新招。走完三章，还有一程。" if version==7 else "六海添新招，点招式细看。"])
	return rows

static func rules(rank:int,old:bool=false,version:int=7)->Array:
	var result=[]
	for row in entries(rank,old,version):result.append(row[1])
	return result

static func legacy_rank(old:int)->int:
	return 4 if old==2 else old

static func wins(record:Dictionary,hero:int)->int:
	if hero not in range(4):return 0
	var table=record.get("rank_clears",{})
	if not table is Dictionary:return 0
	var n=table.get(str(hero),0)
	if whole_number(n) and int(n) in range(LAST+1):return int(n)
	return 0

static func cap(record:Dictionary,hero:int)->int:
	return mini(LAST,wins(record,hero)+1)

static func allowed(record:Dictionary,hero:int,rank:int)->bool:
	return hero in range(4) and rank>=FIRST and rank<=cap(record,hero)

static func clear(record:Dictionary,d:Dictionary)->bool:
	if d.get("stage")!="ending" or not d.get("page",{}).get("won",false) or d.get("old_course",false):return false
	var h=d.get("hero",-1)
	var rank=d.get("difficulty",-1)
	if current(d) and rank==LAST and (d.get("chapter")!=4 or not d.get("seal_lifted",false)):return false
	if not allowed(record,h,rank) or rank!=wins(record,h)+1:return false
	if not record.get("rank_clears") is Dictionary:record.rank_clears={}
	record.rank_clears[str(h)]=rank
	return true
