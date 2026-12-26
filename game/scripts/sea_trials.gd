extends RefCounted
## Public ranks are 1..5. Index zero is reserved for a chart started on
## the retired rules, and cannot be selected or earn a ranked clear.
const FIRST=1
const LAST=5
const Words=preload("res://scripts/foundation.gd")
const NAMES=Words.TRIAL_NAMES
const GOLD=[62,45,40,37,34,32]
const CROSSING=[34,22,20,19,17,15]
const REST=[30,25,24,23,22,20]
const LAMP=[24,28,29,30,32,33]
const MERCHANT=[67,81,83,85,87,89]
const HP=[.84,1.,1.05,1.1,1.15,1.18]
const STRIKE=[.88,1.16,1.29,1.40,1.54,1.62]
const LATE=[.88,1.3224,1.392,1.47,1.615,1.69]
const PARTNER=[.8,1.,1.07,1.15,1.23,1.27]
const PURSUIT=[0,4,4,5,5,5]
# Only the leader's first strike in a round can slip through armour.
# Cut and block have separate budgets. Multiple attacks only pierce once.
const PIERCE=[0,0,2,4,6,8]

static func piercing(s:Dictionary)->int:
	if s.get("old_course",false):return 0
	return PIERCE[s.difficulty]

static func strike(rank:int,chapter:int,archived:bool)->float:
	# Old high seas used one value across chapters.
	if archived and rank==4:return 1.46
	return LATE[rank] if chapter>=2 else STRIKE[rank]

static func whole_number(n)->bool:
	return n is int or (n is float and is_finite(n) and n==int(n))

# The same rows are used by all couriers, before sailing and at sea.
# Each pair is a left-hand label and its text. Never put story gates here.
static func entries(rank:int,old:bool=false)->Array:
	if rank==0 or old:
		return [
			["旧航程","这趟仍照出海时的规矩走。"],
			["行装","启程%d邮贝，点灯%d，信物%d"%[GOLD[rank],LAMP[rank],MERCHANT[rank]]],
			["调养","休整回生命上限的%d%%，渡海回%d%%"%[REST[rank],CROSSING[rank]]]]
	var rows=[
		["行装","出海%d邮贝，点灯%d，信物%d。折帆集八折"%[GOLD[rank],LAMP[rank],MERCHANT[rank]]],
		["调养","休整回生命上限的%d%%，渡海回%d%%"%[REST[rank],CROSSING[rank]]]]
	if rank>1:
		rows.append(["敌阵","比平潮多%d%%生命，援敌伤害多%d%%"%[roundi(100*(HP[rank]-1)),roundi(100*(PARTNER[rank]-1))]])
		rows.append(["主敌","较平潮，首章伤害多%d%%，往后多%d%%"%[roundi(100*(STRIKE[rank]/STRIKE[1]-1)),roundi(100*(LATE[rank]/LATE[1]-1))]])
		rows.append(["穿盾","主敌每轮首击最多穿盾%d点，截击可挡"%PIERCE[rank]])
	else:
		rows.append(["穿盾","主敌首击无穿盾加成"])
	rows.append(["潮甲","二章起，精英和首领在第4张牌后起盾"])
	rows.append(["追击","若有余戳，第6至10张每张至多加%d攻"%PURSUIT[rank]])
	if rank==LAST:rows.append(["变招","六片海各有新招，点敌人意图细看"])
	return rows

static func rules(rank:int,old:bool=false)->Array:
	var result=[]
	for row in entries(rank,old):result.append(row[1])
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
	if not allowed(record,h,rank) or rank!=wins(record,h)+1:return false
	if not record.get("rank_clears") is Dictionary:record.rank_clears={}
	record.rank_clears[str(h)]=rank
	return true
