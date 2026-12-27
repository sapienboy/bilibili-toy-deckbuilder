extends RefCounted
## 海图只认印记。未靠岸前，敌阵、故事编号和掉落口袋留在航程内部。
const NAMES={"fight":"交锋","elite":"精英","event":"奇遇","camp":"休整","shop":"商店","chest":"宝匣","boss":"守门人"}
const MARKS=["fight","elite","event","camp","shop","chest","dock","freight"]
const PORTS=preload("res://scripts/foundation.gd").KEEPER_ORDER

# Separate from the card and encounter stream. No UI operation advances it.
static func roll(seed_value:int,chapter:int,size:int,salt:int=0)->int:
	var bag=RandomNumberGenerator.new()
	bag.seed=(seed_value+1)*1000003+chapter*1493377+salt*18337
	return bag.randi_range(0,size-1)

static func sea(seed_value:int,chapter:int)->int:
	return (chapter-1)*2+roll(seed_value,chapter,2)

static func visible(node:Dictionary)->Dictionary:
	var kind=str(node.get("kind","event"))
	var plate={"kind":kind,"label":NAMES.get(kind,"泊位"),"desc":"","next":node.get("next",[]).duplicate()}
	if kind=="boss":
		plate.emblem=int(node.get("emblem",node.get("enemy",-1)))
	elif kind=="event" and (node.has("dock") or node.has("service")):
		plate.service=node.get("service","dock" if node.get("dock",0)==0 else "freight")
		plate.label="船坞" if plate.service=="dock" else "托运"
	for key in ["action","arg","enabled","detour"]:
		if node.has(key):plate[key]=node[key]
	return plate

static func mask(page:Dictionary)->Dictionary:
	if page.get("kind")=="region":
		for opt in page.options:
			opt.erase("enemy")
			opt.erase("risk")
			opt.desc=opt.get("boon","")
	elif page.get("kind")=="map":
		for row in page.rows:
			for j in row.size():row[j]=visible(row[j])
		for i in page.options.size():page.options[i]=visible(page.options[i])
	return page

static func index(node:Dictionary)->int:
	if node.kind=="boss":return MARKS.size()+PORTS.find(int(node.get("emblem",-1)))
	return MARKS.find(node.get("service",node.kind))
