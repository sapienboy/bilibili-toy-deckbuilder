extends RefCounted
## The logbook is shared across voyages on this device. A voyage captures a
## snapshot on departure; clearing a guardian never edits that snapshot.
const Relics=preload("res://scripts/reliquary.gd")
const Foundation=preload("res://scripts/foundation.gd")
const STAMPS=preload("res://scripts/tide_archive.gd").STAMPS

static func _ids(raw,allowed:Array)->Array:
	var ids=[]
	if raw is Array:
		for num in raw:
			if (num is int or num is float) and num==int(num) and int(num) in allowed and not int(num) in ids:
				ids.append(int(num))
	return ids

static func snapshot(logbook:Dictionary,hero:int)->Dictionary:
	var record=logbook.get("seas_by_hero",{})
	var zones=record.get(str(hero),[]) if record is Dictionary else []
	return {"seas":_ids(zones,range(6)),"bosses":_ids(logbook.get("bosses",[]),Relics.KEEPERS)}

static func card_open(logbook:Dictionary,hero:int,id:int)->bool:
	if hero not in range(Foundation.HEROES.size()) or id not in range(Foundation.COLLECTION_SIZE):return false
	var sea=Foundation.award_sea(id)
	return sea==-1 or sea in snapshot(logbook,hero).seas

static func relic_open(logbook:Dictionary,id:int)->bool:
	if id not in range(Foundation.RELICS) or (Relics.Gifts.reserved(id) and not Relics.Gifts.valid(id)):return false
	if id>=186:return logbook.get("shore_gifts",[]) is Array and id in logbook.get("shore_gifts",[])
	return id<Foundation.COMMON_RELICS or Relics.keeper(id) in snapshot(logbook,0).bosses

static func award(logbook:Dictionary,hero:int,sea:int,boss:int)->Dictionary:
	if hero not in range(4) or sea not in range(6):return {}
	if not boss in preload("res://scripts/menagerie.gd").guardians(sea):return {}
	var earned=snapshot(logbook,hero)
	var receipt={"hero":hero,"sea":sea,"boss":boss,"cards":[],"relic":-1}
	if sea not in earned.seas:
		earned.seas.append(sea)
		if not logbook.get("seas_by_hero") is Dictionary:logbook.seas_by_hero={}
		logbook.seas_by_hero[str(hero)]=earned.seas
		var first=Foundation.BASE_SET+sea*2
		receipt.cards=[first,first+1]
	if boss not in earned.bosses:
		earned.bosses.append(boss)
		logbook.bosses=earned.bosses
		receipt.relic=Foundation.COMMON_RELICS+Relics.KEEPERS.find(boss)
	if receipt.cards.is_empty() and receipt.relic==-1:return {}
	logbook.last_receipt=receipt
	return receipt

# A sealed letter may leave a trace. Its checklist stays out of the reading room.
static func letterbox(ready:bool,played:bool,rubbing:bool)->Array:
	if ready:
		if played:return ["柜上多了一本值夜簿，封皮还带着米香。","老梁把寅时那一栏圈了。","往下的名字，一个挨一个。","末尾留了点地方，够你再添一笔。"]
		return ["一封信抵着箱门。拆线的那头，打了个水手结。","信皮上有岸边的细沙。","翻到背面，水痕还在往上爬。","凑近灯火，收信人的名字才浮出来。"]
	if rubbing:return ["拓片晾在窗下。风一吹，纸背透出几行反字。","风把海水掀过了桅顶，那夜我才看清。","岸边有人等，海底有人等，灯下也有人等。","磨刀石上，几道刻痕还新。路上若碰见同行，搭把手。"]
	return ["箱底嵌着块旧铜板。你拿袖口擦了擦，蹭了一手绿。","左边，几道浅痕叫海盐填平了。","当中有个小小的指印。","右边还压着半张纸，墨迹朝里。"]

static func criteria(d:Dictionary)->Array:
	var letters=d.get("letters",[])
	var distinct=0
	for stamp in STAMPS:
		if stamp in letters:distinct+=1
	return [distinct,mini(3,maxi(int(d.get("upgrades",0)),int(d.get("old_marks",0)))),int(d.get("light",false) or not d.get("ship",[]).is_empty())]

const Trials=preload("res://scripts/sea_trials.gd")

static func has_final(record:Dictionary)->bool:
	var hero=record.get("dawn_seal",-1)
	return Trials.whole_number(hero) and int(hero) in range(4) and Trials.wins(record,int(hero))==Trials.LAST and record.get("true_ready") is bool and record.true_ready

static func completed(d:Dictionary)->bool:
	if Trials.current(d) and (d.get("chapter")!=4 or not d.get("seal_lifted",false)):return false
	return d.get("difficulty")==Trials.LAST and not d.get("old_course",false) and story_complete(d)

static func story_complete(d:Dictionary)->bool:
	return d.get("stage","")=="ending" and d.get("page",{}).get("won",false) and criteria(d)==[3,3,1]

# One seal travels from each envelope to the next. Always compute on copies so
# hovering, reselecting, and abandoning the puzzle cannot mutate the logbook.
const POCKETS=[[0,1,0],[2,1,1],[2,2,0]]
static func transfer(picks:Array)->Array:
	if picks.size()!=3:return []
	var result=POCKETS.duplicate(true)
	for i in 3:
		if picks[i] not in range(3):return []
	for i in 3:
		var j=(i+1)%3
		result[j][picks[j]]=POCKETS[i][picks[i]]
	return result

static func delivered(picks:Array)->bool:
	var result=transfer(picks)
	if result.is_empty():return false
	for envelope in result:
		if not (0 in envelope and 1 in envelope and 2 in envelope):return false
	return true
