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
	if id not in range(Foundation.RELICS):return false
	return id<Foundation.COMMON_RELICS or Relics.KEEPERS[id-Foundation.COMMON_RELICS] in snapshot(logbook,0).bosses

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

static func criteria(d:Dictionary)->Array:
	var letters=d.get("letters",[])
	var distinct=0
	for stamp in STAMPS:
		if stamp in letters:distinct+=1
	return [distinct,mini(3,int(d.get("mail_count",0))),int(d.get("light",false) or not d.get("ship",[]).is_empty())]

static func completed(d:Dictionary)->bool:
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
