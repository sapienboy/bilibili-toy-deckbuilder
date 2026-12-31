extends RefCounted
## 航程的全部可变状态都在 d 中。只有合法操作推进随机流，读取画面、取消服务和读档都不会刷新奖池。

const Fourth=preload("res://scripts/fourth.gd")
const Tide = preload("res://scripts/tide_archive.gd")
const Patrol=preload("res://scripts/patrol_route.gd")
const Mist=preload("res://scripts/mist_chart.gd")
const Lantern=preload("res://scripts/lampfish.gd")
const CourierFight=preload("res://scripts/fight.gd")
const Return=preload("res://scripts/shore_return.gd")
const Shore = preload("res://scripts/shore_events.gd")
const Book = preload("res://scripts/book.gd")
const Offers=preload("res://scripts/offer_variety.gd")
const Formation = preload("res://scripts/formation.gd")
const SAVE_VERSION=3
const Trial=preload("res://scripts/sea_trials.gd")
const MIN_DECK = 6
const RANK_NAMES = ["初始","普通","稀有","史诗","传说"]
const LABELS = {"fight":"遭遇","elite":"精英","camp":"休整","shop":"商店","event":"奇遇","chest":"宝藏","boss":"首领"}
const STAGES = ["region","map","battle","choice","deckpick","ending"]
const CHAPTER_NAME = ["第一章","第二章","第三章"]
const STATIONS=preload("res://scripts/foundation.gd").STATIONS
const Gifts=preload("res://scripts/keeper_gifts.gd")
const Afterword=preload("res://scripts/keeper_afterword.gd")
const Reliquary = preload("res://scripts/reliquary.gd")
const Quality = preload("res://scripts/relic_qualities.gd")
# 周旋、渡口、纸船、休整、三条自由航段。只决定宽度，站序、岔路及地点另行洗牌。
const SPANS = [[2,2,2,2,2,3,3],[3,2,2,3,3,3,2],[1,2,3,2,3,2,3]]
const LONG_SPANS=[[2,2,2,2,2,3,3,2,3],[3,2,3,3,3,3,2,3,2],[2,2,3,2,3,2,3,3,2]]
const JUNCTIONS = ["watch","pass","dock","inn","shore","cape","reef","company","binder"]
const LOCKSMITH=36
const BOUNTIES = [
	["漂流汇票","汇票已经泡软。只有背面的戳还认得出，盖着“凭此票，到渡口换一回手艺”。","upgrade",22],
	["走方郎中","船医用帆布搭了一个棚。他往你怀里塞了卷干净的绷带，又摸出一封没有拆过的信。","heal",21],
	["剪水铺","磨剪子的人指了指你的邮袋。“系在旧事上的死结，有的要解，有的呀，剪掉就行。”","erase",24],
	["金漆锁匣","三把小钥匙拴在一根丝线上。你刚拿起一把，另外两把就开始往水里沉。","card",54],
	["守卫的酬金","守卫在沙地上摆出一列旧物，又往旁边放下一支金笔。“我只欠你一次人情。”","upgrade",48]
]
const LEGACY_WIDTHS = [2,3,3,3,2,1,0]
const FREIGHT = preload("res://scripts/drift.gd")

var book = Book.new()
var d: Dictionary = {}
var _shore_cache={}

# Before automatic routing, the player picked a sea for its perk. Keep that
# bargain only on a chart started under the old choice rules.
func legacy_perk(zone:int)->bool:
	return not Trial.current(d) and d.map_id==zone

func region(id:int) -> Dictionary:
	if id==Fourth.MAP:return Fourth.zone()
	var zone = Tide.ZONES[id].duplicate(true)
	if Trial.current(d):zone.boon=""
	if d.has("keepers") and d.keepers[id]>=0:
		zone.boss=d.keepers[id]
	if zone.boss>=100:
		var alternative=Tide.OTHER_KEEPERS[zone.boss-100]
		zone.witness=alternative[0]
		zone.quote=alternative[1]
		zone.lost=alternative[2]
	zone.risk = book.enemy(zone.boss).trait
	return zone

func archives() -> Array:
	return Tide.dossier()

func fragment(id:int) -> String:
	if id in range(24,preload("res://scripts/foundation.gd").RELICS):
		return Reliquary.fragment(id)
	return Tide.FRAGMENTS[id] if id>=0 and id<Tide.FRAGMENTS.size() else ""

func _mark(map_index:int, kind:String) -> Dictionary:
	if kind=="commission":
		var data = Tide.QUESTS[map_index]
		return {"map_id":map_index,"kind":kind,"title":data.title,"text":data.clue}
	var data = Tide.SEALS[map_index][kind]
	return {"map_id":map_index,"kind":kind,"title":data[0],"text":data[1]}

func postmarks() -> Array:
	var out=[]
	for map_index in 6:
		for kind in ["fight","elite","event","camp","shop","chest","boss","commission"]:
			out.append(_mark(map_index,kind))
	return out

func start(hero:int, difficulty:int, seed_value:int):
	_start_chart(hero,clampi(difficulty,Trial.FIRST,Trial.LAST),seed_value,false,7)

# Rank zero can only be replayed from a retired chart or an archived test.
func _start_chart(hero:int, difficulty:int, seed_value:int, archived:bool=false, rules:int=6):
	hero = clampi(hero,0,3)
	difficulty = clampi(difficulty,0,Trial.LAST)
	var life = int(book.hero(hero).hp) + (10 if difficulty==0 else 0)
	var serial = posmod(seed_value,2147483647)
	d = {
		"version":SAVE_VERSION, "rules":rules, "seed_value":serial, "rng":maxi(1,serial),
		"unlocks":{"seas":[],"bosses":[]},
		"talent":-1,"awakening":-1,"stations":STATIONS if rules==7 else 8,
		"keepers":[-1,-1,-1,-1,-1,-1], "crossing_at":-1, "dock_at":-1, "topology":-1,
		"delivery":{},"ship":[],"cargo_log":[],"scouted_chapter":0,
		"hero":hero, "hp":life, "max_hp":life, "gold":Trial.GOLD[difficulty],
		"deck":book.starter(hero).duplicate(), "relics":[], "difficulty":difficulty,
		"chapter":1, "map_id":-1, "floor":0, "stage":"region", "history":[],
		"letters":[], "journal":[], "postmarks":[], "wins":0, "elites":0, "turns":0,
		"print_version":73, "plays":0, "combo_count":0,
		"contract":{}, "medals":[], "report":"", "shop_relic_chapter":0,
		"light":false, "ticket":0, "star_gift":false, "seen":[], "seen_events":[],
		"rows":[], "path":[], "queue":[], "page":{}, "stock":[],
		"reward":"", "previous":{}, "purchase_count":0, "upgrades":0, "erasures":0
	}
	if difficulty==0 or archived:
		d.old_course=true
		d.rules=6
	_region_page()

func info() -> Dictionary:
	if d.is_empty():
		return {}
	var page=d.page.duplicate(true)
	return Mist.mask(page) if Trial.current(d) else page

func save_data() -> Dictionary:
	return d.duplicate(true)

func _integers(value):
	match typeof(value):
		TYPE_FLOAT:
			return int(value)
		TYPE_STRING:
			# Saved journeys contain old hand-written port descriptions and log entries.
			return value.replace("遗物","信物")
		TYPE_ARRAY:
			var items = []
			for item in value:
				items.append(_integers(item))
			return items
		TYPE_DICTIONARY:
			var entries = {}
			for key in value:
				entries[key] = _integers(value[key])
			return entries
	return value

func load_data(data:Dictionary) -> bool:
	_shore_cache.clear()
	for k in ["version","difficulty","hero"]:
		if not Trial.whole_number(data.get(k)):return false
	if not Trial.whole_number(data.get("rules",6)) or int(data.get("rules",6)) not in [6,7]:return false
	if int(data.get("rules",6))==7 and not Return.raw_shape(data):return false
	var state = _integers(data)
	if state.has("route_ink") and not preload("res://scripts/route_ink.gd").valid(state.route_ink):state.erase("route_ink")
	if state.get("version")==2:
		if state.get("difficulty") not in [0,1,2]:return false
		state.version=SAVE_VERSION
		state.rules=6
		state.difficulty=Trial.legacy_rank(state.difficulty)
		state.old_course=true
	if not state.get("old_course",false) is bool:return false
	if state.get("old_course",false):
		if state.difficulty not in [0,1,4]:return false
		if state.get("rules",6)!=6:return false
	elif state.difficulty==0:return false
	if state.get("version") != SAVE_VERSION or state.get("stage") not in STAGES:
		return false
	# 旧航程只保留已经留下的痕迹，不再生成保送起手或补能。
	if state.has("print_version") and state.print_version!=73:return false
	var migrating=not state.has("print_version")
	if migrating:
		if state.get("relics") is Array:
			for i in state.relics.size():state.relics[i]=Gifts.restore_id(state.relics[i])
		if state.get("page") is Dictionary:
			var page=state.page
			if page.get("kind")=="relic" and page.get("source")=="boss" and page.get("enemy") in Gifts.KEEPERS and page.get("options") is Array:
				var eligible=Gifts.pool(page.enemy)
				var old=[]
				for opt in page.options:
					if not opt is Dictionary or opt.get("arg")!=opt.get("relic") or opt.get("arg") in old:return false
					if Gifts.owner(Gifts.restore_id(opt.get("arg")))!=page.enemy:return false
					old.append(opt.arg)
					eligible.erase(opt.arg)
				for opt in page.options:
					if not Gifts.valid(opt.arg):
						if eligible.is_empty():return false
						opt.arg=eligible.pop_front()
						opt.relic=opt.arg
		if state.get("mail_count",0) is int:state.old_marks=clampi(state.get("mail_count",0),0,3)
		state.print_version=73
	if state.has("old_marks") and state.old_marks not in range(4):return false
	for field in ["mail_id","mail_stars","mail_count"]:state.erase(field)
	state.merge({"scouted_chapter":0,"postmarks":[],"plays":0,"combo_count":0,
		"contract":{},"medals":[],"report":"","shop_relic_chapter":0},false)
	state.merge({"unlocks":{"seas":[],"bosses":[]}},false)
	state.erase("tide")
	state.erase("bursts")
	if not state.unlocks is Dictionary or not state.unlocks.get("seas") is Array or not state.unlocks.get("bosses") is Array:
		return false
	for sea in state.unlocks.seas:
		if sea not in range(6):return false
	for boss_id in state.unlocks.bosses:
		if not (boss_id is int) or not book.is_boss(boss_id):return false
	# 旧航线保留本章地图、奖励和已走过的路，换海后再发新航图。
	if state.get("chapter") is int and state.get("rows") is Array:
		var old_chart = state.rows.size()==6
		# 早期存档使用固定守门人。旧海图照走，未选过的下一对海域仍会重新抽签。
		if not state.has("keepers"):
			state.keepers=[-1,-1,-1,-1,-1,-1]
			for i in clampi(state.chapter*2,0,6):
				state.keepers[i]=11+i
		var fixed_route=state.rows.size()==8
		state.merge({"crossing_at":5 if fixed_route else -1,"dock_at":3 if fixed_route else -1,"topology":-1},false)
		if not state.has("talent") and state.chapter>1 and state.get("journal") is Array:
			state.journal.append("沿用旧海图 · 已补上先前章节的第一项本领")
		state.merge({"talent":0 if state.chapter>1 else -1,"awakening":0 if state.chapter>2 else -1,
			"stations":6 if old_chart else (8 if fixed_route else STATIONS),"delivery":{},"ship":[],"cargo_log":[]},false)
	for k in ["seed_value","rng","hero","hp","max_hp","gold","difficulty","chapter","map_id","floor",
			"wins","elites","turns","ticket","purchase_count","upgrades","erasures",
			"plays","combo_count","shop_relic_chapter","dock_at","crossing_at","topology"]:
		if typeof(state.get(k)) != TYPE_INT:
			return false
	for k in ["deck","relics","history","letters","journal","rows","path","queue","stock","seen","seen_events","medals","postmarks","ship","cargo_log"]:
		if typeof(state.get(k)) != TYPE_ARRAY:
			return false
	for k in ["star_gift","light"]:
		if not (state.get(k) is bool):
			return false
	for k in ["report","reward"]:
		if not (state.get(k) is String):
			return false
	for k in ["page","previous","contract","delivery"]:
		if not (state.get(k) is Dictionary):
			return false
	if state.get("stations") not in [Fourth.STOPS,6,8,STATIONS] or (state.stations==Fourth.STOPS)!=(state.chapter==4) or state.get("talent") not in [-1,0,1] or state.get("awakening") not in [-1,0,1]:
		return false
	if state.scouted_chapter not in range(4) or state.topology not in [-1,0,1,2]:return false
	if not (state.get("keepers") is Array) or state.keepers.size()!=6:return false
	for i in 6:
		if state.keepers[i] not in book.boss_pool(i) and not (state.keepers[i]==-1 and i>=state.chapter*2):
			return false
	if state.stage!="region" and state.stations>=8:
		if state.dock_at not in range(state.stations-2) or state.crossing_at not in range(state.dock_at+1,state.stations-1):
			return false
	if not state.delivery.is_empty():
		if state.delivery.get("index") not in range(3) or state.stations<8 or state.stage=="region" or state.floor not in range(state.dock_at+1,state.crossing_at+1):
			return false
		if state.delivery.index==1 and state.delivery.get("field","")=="total_3colors":
			# 旧单已约定合印一次。读档不能临时把要求改为出六张。
			state.delivery=FREIGHT.job(1,state.chapter)
			state.delivery.merge({"field":"total_3colors","objective":"合印一次","goal":1},true)
		else:state.delivery=FREIGHT.job(state.delivery.index,state.chapter)
	if state.cargo_log.size()>3 or state.ship.size()!=state.cargo_log.count("sent"):
		return false
	for receipt in state.cargo_log:
		if receipt not in ["sent","lost","dock"]:
			return false
	for part in state.ship:
		if part not in FREIGHT.PARTS:
			return false
	if state.hero not in range(4) or state.chapter not in range(1,5) or state.difficulty not in range(Trial.LAST+1):
		return false
	if (state.chapter>1)!=(state.talent>=0) or (state.chapter>2)!=(state.awakening>=0):
		return false
	if state.hp < 0 or state.hp > state.max_hp or state.gold < 0 or state.deck.size() < MIN_DECK or state.floor not in range(state.stations+1):
		return false
	if (state.map_id==Fourth.MAP)!=(state.chapter==4) or state.map_id not in range(-1,7) or (state.stage != "region" and state.map_id < 0):
		return false
	if state.rng<=0 or state.rng>=2147483647 or state.max_hp<=0 or (state.hp==0 and state.stage!="ending"):
		return false
	if not state.contract.is_empty():
		if state.stage!="battle" or state.map_id not in range(6) or state.contract.get("field")!=Tide.QUESTS[state.map_id].field:
			return false
		state.contract = _quest(state.map_id,state.keepers[state.map_id],state)
	for mark in state.postmarks:
		if not (mark is Dictionary) or mark.get("map_id") not in range(6) or (mark.get("kind")!="commission" and not LABELS.has(mark.get("kind"))):
			return false
		mark.merge(_mark(mark.map_id,mark.kind),true)
	for id in state.deck+state.seen:
		if not book.is_card(id,state.hero):
			return false
	var gift_owners=[]
	for id in state.relics:
		if Gifts.valid(id):
			var keeper=Gifts.owner(id)
			var coast=state.keepers.find(keeper)
			if not Trial.current(state) or coast not in state.history or keeper in gift_owners:return false
			if coast==state.map_id:
				if state.floor!=state.stations-1 or state.path.size()!=state.stations:return false
				if state.chapter==3 and not Fourth.open_to(state):return false
				var at_letter=state.stage=="choice" and state.page.get("kind") in ["letter","talent"]
				if not at_letter and not (state.stage=="deckpick" and state.previous.get("source")=="letter"):return false
			gift_owners.append(keeper)
		elif Return.is_gift(id):continue
		elif id not in Reliquary.pool(state.hero,state.unlocks):
			return false
	if not Lantern.valid(state,book) or not Return.valid(state,book):return false
	if Trial.current(state) and not Return.seen(state):return false
	if not _valid_route(state) or not _valid_page(state,state.page):
		return false
	if Trial.current(state) and not Return.unique_route(state):return false
	if state.stage=="deckpick":
		var back = state.previous
		if not back.has_all(["page","source","index","fee","kind"]) or not (back.page is Dictionary):
			return false
		if back.source not in ["camp","shop","event","letter","drift","bounty","fourth"] or not (back.index is int) or not (back.fee is int):
			return false
		if (back.source=="fourth")!=(state.chapter==4):return false
		if (back.source=="event")!=(back.page.kind=="event"):return false
		if back.source=="event":
			if back.index not in range(3) or back.kind!=state.page.kind:return false
			var choice=Return.entry(state,back.page.event_id)[2][back.index]
			if back.kind!=choice[1] or back.fee!=choice[3] or not back.page.options[back.index].enabled:return false
		if state.chapter==4 and (back.fee!=0 or back.index not in [1,2] or back.kind!=["","upgrade","erase"][back.index]):return false
		if back.kind not in ["upgrade","erase"] or not _valid_page(state,back.page):
			return false
		if back.source!="camp" and back.index not in range(back.page.options.size()):
			return false
	_seal_old_pages(state)
	# 按书签里已经亮出的编号重读说明，保留原价、售出标记和抽取顺序。
	var shown=[state.page]
	if state.stage=="deckpick":shown.append(state.previous.page)
	for page in shown:
		if not migrating and page.kind not in ["card","shop","upgrade","erase","relic","talent"]:continue
		for o in page.options:
			if not o is Dictionary or not o.has("action"):continue
			if o.action=="voy_talent":
				var opt=book.talent(state.hero,page.get("tier",state.chapter),o.arg)
				o.label=opt.name
				o.desc=opt.text
			elif o.action=="voy_relic" or (o.action=="voy_buy" and o.has("relic")):
				var kit=book.relic(o.relic)
				if not o.get("sold",false):o.label=kit.name
				o.desc=kit.text
			elif o.action in ["voy_card","voy_buy","voy_deck"] and book.is_card(o.get("card"),state.hero):
				var card=book.card(o.card)
				if not o.get("sold",false):o.label=card.name
				o.desc=book.card(o.card.trim_suffix("+")+"+").text if page.kind=="upgrade" else card.text
	d = state
	# 未下船的旧书签可能还存了两张海图或详细战术。
	if Trial.current(d) and d.stage=="region":_region_page()
	if d.stage=="choice" and d.page.kind=="story" and d.page.options.any(func(o):return o.action=="voy_challenge"):_boss_page()
	return true

# 存档不仅含人物数值，也包含未结算的选择。先验证所有稍后会作为下标读取的数据。
func _valid_route(state:Dictionary) -> bool:
	if state.history.size() != mini(state.chapter,3)-int(state.stage=="region"):
		return false
	for i in state.history.size():
		if state.history[i] not in [i*2,i*2+1]:
			return false
	for stamp in state.letters:
		if stamp not in Tide.STAMPS:
			return false
	if state.chapter==4:return Fourth.valid(state)
	if state.has("seal_lifted"):return false
	if state.letters.size()!=state.chapter-1+int((state.stage=="ending" and state.hp>0) or state.page.get("kind")=="talent"):
		return false
	if state.stage=="region":
		return state.map_id==-1 and state.rows.is_empty() and state.path.is_empty()
	if state.history.back()!=state.map_id or state.rows.size()!=state.stations or state.path.size()>state.stations:
		return false
	if state.stage=="map" and (state.floor>=state.stations or state.path.size()!=state.floor):
		return false
	if state.stage not in ["map","ending"] and state.queue.is_empty():
		return false
	for task in state.queue:
		if not (task is Array) or task.is_empty() or task[0] not in ["map","complete","card","relic","letter","next","ending","talent","freight","bounty","fourth"]:
			return false
		if task[0]=="fourth" and (state.chapter!=3 or not Fourth.open_to(state)):return false
		if Trial.current(state) and task==["relic","boss"]:
			if state.chapter>=3 and not Fourth.open_to(state):return false
			if state.stage!="choice" or state.page.get("kind")!="card" or state.path.size()!=state.stations or state.floor!=state.stations-1:return false
			if state.queue!=[["relic","boss"],["letter"],["fourth" if state.chapter==3 else "next"]]:return false
		if task[0]=="bounty" and (task.size()!=2 or task[1] not in range(BOUNTIES.size())):
			return false
		if task[0]=="card" and (task.size()!=2 or task[1] not in [0,1,2,3,12,13,14]):
			return false
		if task[0]=="freight" and (task.size()!=3 or task[1] not in [-1,0,1,2] or not (task[2] is bool)):
			return false
		if task[0]=="relic" and (task.size()!=2 or task[1] not in ["boss","elite","star","event","chest","starter"]):
			return false
	var widths = []
	for row in state.rows:
		if not (row is Array) or row.size() not in [1,2,3]:
			return false
		widths.append(row.size())
	widths.append(0)
	if widths[state.stations-1]!=1:
		return false
	var known = book.enemy_ids()
	for i in state.stations:
		var row = state.rows[i]
		if i<state.path.size() and state.path[i] not in range(widths[i]):
			return false
		var links=[]
		for node in row:
			if not (node is Dictionary) or not LABELS.has(node.get("kind")) or not (node.get("next") is Array):
				return false
			if not (node.get("desc") is String) or not (node.get("label") is String):
				return false
			if (i==state.stations-1)!=(node.kind=="boss"):
				return false
			if node.kind=="boss" and node.get("enemy")!=state.keepers[state.map_id]:
				return false
			if node.kind in ["fight","elite"] and (node.get("enemy") not in known or book.is_boss(node.enemy)):
				return false
			if i==0 and node.kind=="elite" and Trial.current(state):return false
			if node.has("event") and (node.kind!="event" or node.has("dock")):return false
			if node.kind=="event":
				if node.has("dock"):
					if i!=state.dock_at or node.dock not in [0,1]:
						return false
				elif node.get("event") not in range(Return.LAST):
					return false
				elif Trial.current(state) and not Return.scheduled(state,node.event):return false
				elif not Trial.current(state) and Return.is_page(node.event):return false
			if node.has("bounty") and node.bounty not in range(BOUNTIES.size()):
				return false
			if i==state.crossing_at and (node.kind not in ["fight","elite"] or not node.get("crossing",false)):
				return false
			if node.has("formation"):
				if i!=state.crossing_at and (state.stations!=STATIONS or node.kind not in ["fight","elite"] or not node.get("company",false)):return false
				if not node.formation is Array or node.formation.size()<2:return false
				if node.formation!=Formation.lineup(state.map_id,node.enemy,node.kind=="elite"):return false
			if node.next.is_empty() and i<state.stations-1:
				return false
			for index in node.next:
				if index not in range(widths[i+1]):
					return false
				if index not in links:links.append(index)
		if links.size()!=widths[i+1]:
			return false
	if not state.delivery.is_empty() and (state.path.size()<=state.dock_at or state.rows[state.dock_at][state.path[state.dock_at]].get("dock")!=1):
		return false
	for lot in state.stock:
		if not (lot is Dictionary) or not (lot.get("sold") is bool) or not (lot.get("price") is int):
			return false
		if lot.get("kind") not in ["card","relic","upgrade","erase"]:
			return false
		if lot.kind=="card" and (not book.is_card(lot.get("card"),state.hero) or book.is_thread_card(lot.get("card"))):
			return false
		if lot.kind=="relic" and lot.get("relic") not in Reliquary.pool(state.hero,state.unlocks):
			return false
	return true

func _valid_page(state:Dictionary, page:Dictionary) -> bool:
	for key in ["title","subtitle","text","kind"]:
		if not (page.get(key) is String):
			return false
	if not (page.get("options") is Array):
		return false
	if state.stage in ["map","battle","ending","region"] and page.kind!=state.stage:return false
	if page.kind=="event" and state.stage not in ["choice","deckpick"]:return false
	if state.chapter==4:
		if state.stage!="deckpick" or page.kind=="fourth":return Fourth.page_valid(state,page)
		if page.kind!=state.previous.get("kind") or not page.kind in ["upgrade","erase"]:return false
		for item in page.options:
			if not item is Dictionary or item.get("action","") not in ["voy_deck","voy_cancel"]:return false
	elif page.kind=="fourth":return false
	if state.stage=="battle":
		if state.floor>=state.rows.size() or state.path.size()!=state.floor+1:return false
		var here=state.rows[state.floor][state.path.back()]
		if page.get("formation")!=here.get("formation"):return false
		return page.get("enemy") in book.enemy_ids() and page.enemy==here.get("enemy") and page.get("elite")== (here.kind=="elite") and page.get("battle_seed") is int
	if state.stage=="ending":
		return page.get("won") is bool and page.get("ending_id") in range(-1,8)
	if state.stage=="map" and (page.get("rows")!=state.rows or page.get("path")!=state.path):
		return false
	if not (page.get("shore_line","") is String) or not (page.get("shore_effect","") is String):
		return false
	if (page.kind=="event")!=page.has("event_id"):return false
	if page.kind=="event":
		if page.event_id not in range(Return.LAST):return false
		if Trial.current(state) and not Return.event_page(state,page):return false
		if not Trial.current(state) and Return.is_page(page.event_id):return false
	if page.kind=="talent" and (page.get("tier")!=state.chapter or state.chapter==3 or page.options.size()!=2):
		return false
	var aged_page=state.stations!=STATIONS and not page.has("bequest") and not page.has("enemy")
	if Trial.current(state) and page.kind=="letter" and state.chapter==3:
		if state.queue!=[["fourth" if Fourth.open_to(state) and state.stations==STATIONS else "ending"]]:return false
	if Trial.current(state) and page.kind=="relic" and page.get("source","")=="boss" and not aged_page:
		if not page.has("enemy") or page.get("bequest")!=(state.chapter==3):return false
	var exclusive=page.kind=="relic" and page.get("source","")=="boss" and page.has("enemy")
	var offered=[]
	if exclusive:
		if not Trial.current(state) or state.map_id not in range(6) or page.enemy!=state.keepers[state.map_id]:return false
		if page.options.size()!=3 or state.floor!=state.stations-1 or state.path.size()!=state.stations:return false
		if state.chapter==3 and not Fourth.open_to(state):return false
		if state.queue!=[["letter"],["fourth" if state.chapter==3 else "next"]]:return false
		for previous in state.relics:
			if Gifts.owner(previous)==page.enemy:return false
	var valid = false
	for o in page.options:
		if not (o is Dictionary) or not o.has_all(["label","desc","action","arg","enabled"]):
			return false
		if not (o.arg is int) or not (o.enabled is bool) or not (o.label is String) or not (o.desc is String):
			return false
		if o.has("card") and (not book.is_card(o.card,state.hero) or (book.is_thread_card(o.card) and page.kind not in ["upgrade","erase"])):
			return false
		if exclusive:
			if o.action!="voy_relic" or not o.enabled or not o.has("relic") or o.arg!=o.relic:return false
			if o.arg not in Gifts.pool(page.enemy) or o.arg in offered:return false
			offered.append(o.arg)
		elif o.has("relic") and o.relic not in Reliquary.pool(state.hero,state.unlocks):
			return false
		match o.action:
			"voy_region":
				if o.arg not in [2*state.chapter-2,2*state.chapter-1] or o.get("map_id")!=o.arg or o.get("enemy")!=state.keepers[o.arg]:
					return false
			"voy_node":
				if state.stage!="map" or o.arg not in range(state.rows[state.floor].size()) or not (o.get("detour") is bool):
					return false
				var node=state.rows[state.floor][o.arg]
				if Trial.current(state):
					var shortcut=state.floor>0 and o.arg not in state.rows[state.floor-1][state.path.back()].next
					if shortcut!=o.detour or (shortcut and state.ticket<1):return false
				for key in ["kind","event","enemy","dock","bounty","formation"]:
					if o.get(key)!=node.get(key):
						return false
			"voy_buy":
				if o.arg not in range(state.stock.size()):
					return false
			"voy_deck":
				if o.arg not in range(state.deck.size()) or o.get("card")!=state.deck[o.arg]:
					return false
			"voy_challenge","voy_event","voy_camp","voy_stamp":
				if o.action=="voy_event" and page.kind!="event":return false
				if o.arg not in range(3):
					return false
			"voy_dock","voy_freight":
				if o.arg not in range(3):
					return false
			"voy_bounty":
				if page.get("payout")==3 and Trial.current(state) and state.stations==STATIONS and o.arg==0:
					if o.get("price")!=LOCKSMITH or o.enabled!=(state.gold>=LOCKSMITH):return false
				if o.arg not in range(3) or page.get("payout") not in range(BOUNTIES.size()):
					return false
			"voy_talent":
				if page.kind!="talent" or o.arg not in range(2):
					return false
			"voy_receive":
				if o.arg not in range(2) or page.get("job") not in range(-1,3) or not (page.get("settled") is bool):
					return false
			"voy_relic":
				if o.get("relic")!=o.arg:
					return false
			"voy_card":
				if not o.has("card"):
					return false
			"voy_cancel","voy_skip","voy_leave":
				pass
			_:
				return false
		valid = valid or o.enabled
	return valid

# 31 位 Park–Miller 状态，连乘也不越出 JSON 精确整数区间。
func _roll(n:int) -> int:
	d.rng = (d.rng * 48271) % 2147483647
	return d.rng % maxi(1,n)

func _choose(items:Array):
	return items[_roll(items.size())]

func _mixed(items:Array) -> Array:
	var pool = items.duplicate()
	var result = []
	while pool.size() > 0:
		result.append(pool.pop_at(_roll(pool.size())))
	return result

func _log_entry(where:String, what:String):
	d.journal.append("%s · %s" % [where,what])

func _postmark():
	var kind = d.rows[d.floor][d.path.back()].kind
	for mark in d.postmarks:
		if mark.map_id==d.map_id and mark.kind==kind:
			return
	var entry = _mark(d.map_id,kind)
	d.postmarks.append(entry)
	_log_entry("邮戳「%s」"%entry.title,entry.text)

func _opt(label:String, desc:String, action:String, arg:int=-1, enabled:bool=true, extras:Dictionary={}) -> Dictionary:
	var o = {"label":label,"desc":desc,"action":"voy_"+action,"arg":arg,"enabled":enabled}
	o.merge(extras,true)
	return o

func _foot(label:String, action:String) -> Dictionary:
	return _opt(label,"",action,-1,true,{"foot":true})

func _show(stage:String, title:String, subtitle:String, text:String, options:Array, kind:String="", extras:Dictionary={}):
	_shore_cache.clear()
	d.stage = stage
	d.page = {"title":title,"subtitle":subtitle,"text":text,"options":options,"kind":kind}
	d.page.merge(extras,true)

func _chapter_label() -> String:
	if d.chapter==4:return "第四章 · "+Fourth.Story.TITLE
	return CHAPTER_NAME[d.chapter-1] + " · " + Tide.CHAPTERS[d.chapter-1]

func _region_page():
	var options = []
	for id in [2*d.chapter-2, 2*d.chapter-1]:
		if d.keepers[id]<0:
			d.keepers[id]=_choose(book.boss_pool(id))
		var z = region(id)
		var keeper = book.enemy(z.boss)
		options.append(_opt(z.name, keeper.name+" · "+z.boon,"region",id,true,{
			"map_id":id,"enemy":z.boss,"risk":z.risk,"boon":z.boon,"kind":"region","subtitle":z.subtitle
		}))
	if Trial.current(d):
		var chosen=Mist.sea(d.seed_value,d.chapter)
		options=[options[chosen%2]]
		options[0].desc=options[0].boon
		options[0].erase("risk")
	_show("region","潮头来信",_chapter_label(),Tide.INTRO[d.chapter-1],options,"region")

func _depart(id:int):
	d.map_id = id
	d.history.append(id)
	d.floor = 0
	d.path = []
	d.stock = []
	d.stations = STATIONS if Trial.current(d) else 8
	d.delivery = {}
	d.rows = _chart()
	_log_entry(CHAPTER_NAME[d.chapter-1],"驶向"+Tide.ZONES[id].name)
	if legacy_perk(5):
		d.max_hp += 8
		d.hp = mini(d.max_hp,d.hp+18)
		_log_entry("龙门","生命上限增加8，回复18点生命")
	if d.chapter == 1:
		d.queue = [["map"]]
		_relic_page("starter")
	else:
		_map_page()

func _next_ports(width:int, col:int, following:int) -> Array:
	# 三岔路的两翼不横跨整个航道。中泊位总能抵达，多出来的边决定两侧能否直达。
	if following<=2 or width==1:return range(following)
	if col==0:return [0,1]
	if col==width-1:return [1,2]
	return _choose([[0,1],[1,2],[0,1,2]]).duplicate()

func _when() -> String:
	return "第%d站"%(d.crossing_at+1)

# Hints describe the place, never who will be there or what they offer.
const SHORE_SIGHTS=[
	["檐下一盏灯","石桥背面","沿街木窗","雨巷尽头"],
	["半幅云帆","背风的摊子","檐角风铃","高处的栈桥"],
	["垂帘一角","台下微光","后台脚步","锣声远处"],
	["长针影里","窗边水汽","月台尽头","钟声落处"],
	["鲸骨深处","星光浅滩","草甸小径","水中微光"],
	["雨脚初歇","云下石阶","风过龙门","一叶归舟"]
]

static func shore_hint(map_id:int,event_id:int)->String:
	return SHORE_SIGHTS[posmod(map_id,6)][posmod(event_id+map_id,4)]

static func _price_on_slip(fee:int)->String:
	if fee>0:return "付%d邮贝"%fee
	if fee<0:return "失去%d生命"%(-fee)
	return ""

func _seal_choices(state:Dictionary,page:Dictionary):
	if page.get("kind")!="event":return
	var id=page.event_id
	var event=Return.entry(state,id)
	var entries=event[2]
	page.title=event[0]
	for option in page.options:
		if option.action=="voy_event":
			option.label=entries[option.arg][0]
			option.desc=_shore_desc(state,id,option.arg)
	page.text=event[1]
	if id in [16,17,18] and page.options.size()>=3:
		var parcel=Lantern.keepsake(state,book)
		page.text=Lantern.scene(state,book,id,page.text,page.options,parcel)

func _seal_old_pages(state:Dictionary):
	# Legacy saves include copies of the chart and a return page when a
	# player was halfway through having a card rewritten at an encounter.
	for row in state.rows:
		for node in row:
			if node.kind=="event" and not node.has("dock"):
				node.desc=shore_hint(state.map_id,node.event)
	if state.stage=="map":
		state.page.rows=state.rows
		for option in state.page.options:
			if option.action=="voy_node" and option.get("kind")=="event" and not option.has("dock"):
				option.desc=("近道 · " if option.detour else "")+shore_hint(state.map_id,option.event)
	elif state.stage=="deckpick":
		_seal_choices(state,state.previous.page)
	else:
		_seal_choices(state,state.page)

func _port(kind:String, row:int, _col:int, who:int=-1) -> Dictionary:
	var z = Tide.ZONES[d.map_id]
	var node = {"kind":kind,"label":LABELS[kind],"desc":"","next":[]}
	match kind:
		"fight","elite","boss":
			node.enemy = who
			node.desc = book.enemy(who).name
			if row==d.crossing_at:
				node.crossing = true
				# The crossing uses the already-drawn leader. Building its party
				# is deterministic and never touches navigation or reward RNG.
				node.formation=Formation.lineup(d.map_id,who,kind=="elite")
				node.desc+="等%d敌"%node.formation.size()
				node.label = "护送" if kind=="fight" else "闯关"
				node.desc += " · 多得14邮贝，不选牌" if kind=="fight" else " · 精英，选一张升级牌，无信物"
			elif kind=="elite":
				if _roll(100)<36:
					node.bounty=4
					node.desc+=" · 史诗保底，另选信物、升级或邮贝"
				else:
					node.desc += " · 史诗保底，另有信物"
			elif kind=="boss":
				node.desc += " · " + book.enemy(who).trait
			elif _roll(100)<42:
				node.bounty=_roll(3)
				node.desc+=" · 选牌、%s或邮贝"%["升级","疗伤","删牌"][node.bounty]
			else:
				node.desc+=" · 战后选牌"
			if kind=="elite" and Trial.current(d):
				var prize="牌和信物均保底史诗"
				if node.has("formation"):prize="升级牌保底史诗，无信物"
				elif node.has("bounty"):prize="史诗牌，另选信物、升级或邮贝"
				node.desc=prize
		"camp":
			node.desc = z.camp+" · 回复、升级或精简"
		"shop":
			node.desc = z.shop+" · 购买卡牌、信物或服务"
		"chest":
			if _roll(100)<45:
				node.bounty=3
				node.desc = z.treasure+(" · 花36贝开匣，或选升级牌、54邮贝" if Trial.current(d) else " · 选信物、升级牌或54邮贝")
			else:
				node.desc = z.treasure+" · 信物三选一"
		"event":
			if row==d.dock_at and who<0:
				node.dock=-who-1
				node.label=["船坞","托运"][node.dock]
				node.desc=["旧船零件 · 改牌或换邮贝","远航契约 · "+_when()+"兑现，有失约风险"][node.dock]
			else:
				node.event = who
				node.desc = shore_hint(d.map_id,who)
	return node

func _shore_pool() -> Array:
	var home=Tide.ZONES[d.map_id].events.duplicate()
	var free=range(19,24)
	for i in range(24,Shore.ENTRIES.size()):
		if i>=48:free.append(i)
		elif (i-24)>>2==d.map_id:home.append(i)
	for i in d.seen_events:
		free.erase(i)
		home.erase(i)
	# 首次相遇与两次来访由玩家是否救过灯鱼决定。其他旧事有本地和流动两袋。
	var pool=[]
	if d.chapter==1:pool.append(Return.start_id(d.seed_value) if Trial.current(d) else 16)
	elif Return.next(d)>=0:pool.append(Return.next(d))
	if d.chapter==2:pool.append(12+d.hero)
	if not home.is_empty():pool.append(home.pop_at(_roll(home.size())))
	if not free.is_empty():pool.append(free.pop_at(_roll(free.size())))
	return pool+_mixed(home+free)

func _chart() -> Array:
	if Trial.current(d) and d.stations==STATIONS:return Patrol.chart(self)
	# 旧存档下个海域仍沿用旧海图和抽签次序。
	# 在三种岔路宽度中先抽一种，再选择可兑现的纸船航程和中后段的安全港。
	d.topology=_roll(SPANS.size())
	var expanded=d.stations==STATIONS
	var limit=d.stations-1
	var sizes=LONG_SPANS[d.topology] if expanded else SPANS[d.topology]
	var pairs=[]
	for start in range(limit-1):
		for finish in range(start+1,mini(limit,start+5)):
			pairs.append([start,finish])
	var pair=_choose(pairs)
	d.dock_at=pair[0]
	d.crossing_at=pair[1]
	var safe=range(3,limit)
	safe.erase(d.dock_at)
	safe.erase(d.crossing_at)
	var order=_mixed([0,4,5,6,7,8] if expanded else [0,4,5,6])
	# 哨所是一整排战斗。把它与后面的岔口调换，保留交战的机会，
	# 同时让启程和每次换海都能先走一条不交手的路。
	if Trial.current(d) and d.dock_at!=0 and order.back() in [0,7]:
		for j in order.size():
			if order[j] not in [0,7]:
				var watch=order.back()
				order[-1]=order[j]
				order[j]=watch
				break
	var rest_at=_choose(safe)
	var escort=_roll(100)<80
	var normals=_mixed(book.foe_pool(d.map_id))
	var elites=_mixed(book.elite_pool(d.map_id))
	var stories=_shore_pool()
	var rows=[]
	var first_fought=false
	for i in limit:
		var route=order.pop_back() if i not in [d.dock_at,d.crossing_at,rest_at] else (2 if i==d.dock_at else (1 if i==d.crossing_at else 3))
		var width=sizes[route]
		var shape=[]
		var guaranteed=""
		match JUNCTIONS[route]:
			"watch":
				shape=["fight"]
				if width>=2:shape.append("elite")
				if width==3:shape.append("fight")
			"pass":
				shape=["fight","elite"]
			"company":
				# One crossing follows a consignment. This separate branch
				# lets a courier choose a solo duel or a coordinated patrol.
				shape=["fight","fight"]
				if width==3:shape.append("elite")
			"binder":
				shape=["binder",_choose(["shop","camp","event"])]
				if width==3:
					shape.append("shop" if "shop" not in shape else "event")
					guaranteed="event" if "event" in shape and (stories[0] in range(12,19) or Return.is_page(stories[0])) else "binder"
			"dock":
				shape=["dock","freight" if escort else _choose(["shop","camp","chest"])]
				if width==3:
					shape.append("chest" if "chest" not in shape else "shop")
					if escort:guaranteed="freight"
			"inn":
				shape=["camp","shop"]
				if width==3:shape.append("chest")
				guaranteed="camp"
			_:
				shape=["event","elite" if _roll(100)<28 else "fight"]
				if width==3:
					var other=_choose(["event","shop","chest","camp","fight" if shape[1]=="elite" else "elite"])
					shape.append(other)
				if (stories[0] in range(12,19) or Return.is_page(stories[0])):guaranteed="event"
		if Trial.current(d) and (i==0 or (expanded and not first_fought)) and "elite" in shape:
			shape[shape.find("elite")]="fight" if route in [0,1,7] or "fight" not in shape else "chest"
		if route in [0,1,7]:first_fought=true
		shape=_mixed(shape)
		if width==3 and not guaranteed.is_empty():
			shape.erase(guaranteed)
			shape.insert(1,guaranteed)
		# 避免把两个同类事件中更重要的那个放到只有一条支路能抵达的角落。
		var main_event=stories.pop_front() if guaranteed=="event" and width==3 else -1
		var row=[]
		var joined=shape.find("fight") if route==7 else -1
		for j in width:
			var kind=shape[j]
			var who=-1
			match kind:
				"fight":
					if normals.is_empty():normals=_mixed(book.foe_pool(d.map_id))
					who=normals.pop_back()
				"elite":
					if elites.is_empty():elites=_mixed(book.elite_pool(d.map_id))
					who=elites.pop_back()
				"event":
					who=main_event if j==1 and main_event>=0 else stories.pop_front()
				"dock","freight":
					who=-1 if kind=="dock" else -2
					kind="event"
			if kind=="binder":
				row.append({"kind":"chest","label":"旧信摊","desc":"花36贝开匣，或选升级牌、54邮贝","bounty":3,"next":[]})
				continue
			var stop=_port(kind,i,j,who)
			if joined==j:
				stop.company=true
				stop.formation=Formation.lineup(d.map_id,who,false)
				stop.label="结阵"
				stop.desc=book.enemy(who).name+"等%d敌 · "%stop.formation.size()+stop.desc.get_slice(" · ",1)
			row.append(stop)
		rows.append(row)
	# 一片海至多一只免钱的信物箱。挪成铺子或客栈时，不挤掉同排已有的去处。
	if Trial.current(d):
		var free_box=false
		for i in rows.size():
			var band=rows[i]
			for j in band.size():
				if band[j].kind!="chest" or band[j].has("bounty"):continue
				if not free_box:
					free_box=true
					continue
				if not band.any(func(n):return n.kind=="shop"):band[j]=_port("shop",i,j)
				elif not band.any(func(n):return n.kind=="camp"):band[j]=_port("camp",i,j)
				else:
					var pool=book.foe_pool(d.map_id)
					var who=pool[Mist.roll(d.seed_value,d.chapter,pool.size(),18+i)]
					band[j]={"kind":"fight","enemy":who,"next":[],"label":LABELS.fight,"desc":""}
	# 每片海用最早出现的一处宝匣。余下的改道，保留至少两排不交战的泊位。
	# 保留原航程的抽签步数。新增巡逻使用海图自己的种子，不动战斗与奖励的随机流。
	if Trial.current(d):
		var quiet=rows.filter(func(b):return not b.any(func(n):return n.has("enemy"))).size()
		var kept_chest=false
		for i in rows.size():
			var band=rows[i]
			for j in band.size():
				if band[j].kind!="chest":continue
				if not kept_chest:
					kept_chest=true
					continue
				var calm=not band.any(func(n):return n.has("enemy"))
				var quiet_slots=band.filter(func(n):return not n.has("enemy")).size()
				if not band.any(func(n):return n.kind=="fight") and quiet_slots>1 and (not calm or quiet>2):
					if calm:quiet-=1
					var pool=book.foe_pool(d.map_id)
					var who=pool[Mist.roll(d.seed_value,d.chapter,pool.size(),218+i)]
					band[j]={"kind":"fight","enemy":who,"next":[],"label":LABELS.fight,"desc":""}
				elif not band.any(func(n):return n.kind=="shop"):band[j]=_port("shop",i,j)
				elif not band.any(func(n):return n.kind=="camp"):band[j]=_port("camp",i,j)
				else:band[j]=_port("event",i,j,stories.pop_front())
	rows.append([_port("boss",limit,0,region(d.map_id).boss)])
	for i in limit:
		for j in rows[i].size():
			rows[i][j].next=_next_ports(rows[i].size(),j,rows[i+1].size())
	return rows

func _map_page():
	Patrol.prepare(self)
	var z = Tide.ZONES[d.map_id]
	var row = d.rows[d.floor]
	var legal = range(row.size()) if d.floor == 0 else d.rows[d.floor-1][d.path.back()].next
	var options = []
	var detours = false
	for i in row.size():
		var node = row[i]
		if not legal.has(i) and d.ticket == 0:
			continue
		var extra = node.duplicate(true)
		extra.detour = not legal.has(i)
		if extra.detour:
			detours = true
		extra.erase("label")
		extra.erase("desc")
		options.append(_opt(node.label, ("近道 · " if extra.detour else "") + node.desc, "node",i,true,extra))
	var prompt = "" if Trial.current(d) else z.boon
	if detours:
		prompt = "近道券能去没连线的泊位"
	if not d.delivery.is_empty():
		prompt = _when()+"托运 · "+d.delivery.objective
	_show("map",z.name,_chapter_label()+" · %d/%d" % [d.floor+1,d.stations],prompt,options,"map",{
		"rows":d.rows,"path":d.path,"allow_detour":detours
	})

func _land(option:Dictionary):
	if option.detour:
		d.ticket -= 1
	d.path.append(option.arg)
	d.queue = [["complete"]]
	d.reward = ""
	match option.kind:
		"fight","elite":
			_battle(option.enemy,option.kind=="elite")
		"boss":
			_boss_page()
		"camp":
			_camp()
		"shop":
			_make_shop()
		"event":
			if option.has("dock"):
				_drift(option.dock)
			else:
				_event_page(Return.arrive(d,option.event) if Trial.current(d) else option.event)
		"chest":
			if option.has("bounty"):_bounty(option.bounty)
			else:_relic_page("chest")

func _advance():
	# 所有奖励都在队列里，读档后仍能回到相同的下一步。
	var task = d.queue.pop_front()
	match task[0]:
		"map":
			_map_page()
		"complete":
			_postmark()
			d.floor += 1
			_map_page()
		"relic":
			_relic_page(task[1])
		"bounty":
			_bounty(task[1])
		"card":
			_card_page(task[1])
		"letter":
			_letter_page()
		"talent":
			_talent_page()
		"freight":
			_receipt(task[1],task[2])
		"next":
			_crossing()
			d.erase("route_ink")
			d.chapter += 1
			d.stations = STATIONS if Trial.current(d) else 8
			d.map_id = -1
			d.dock_at=-1
			d.crossing_at=-1
			d.topology=-1
			d.rows = []
			d.path = []
			d.floor = 0
			_region_page()
		"fourth":
			_fourth()
		"ending":
			_ending(true)

func _crossing():
	d.hp=d.max_hp

func _win_recovery():
	d.hp=d.max_hp

func _fourth():
	Fourth.enter(self)

func _quest(zone:int, keeper:int, source:Dictionary={}) -> Dictionary:
	var current=Trial.current(d if source.is_empty() else source)
	var task=Tide.QUESTS[zone].duplicate(true)
	if keeper in range(100,112):
		task.objective=[
			"恰好命中，打断三叠钟1次" if current else "以多段命中打断钟鸣1次",
			"用盾和截击打断禁声潮1次" if current else "筑盾封声1次",
			"用新色收尾打断裂日1次" if current else "首尾异色打断俯冲1次","同色剪断风翼1次",
			"按奇偶轮对色2次","成功引线2次","凑准费用2次","符合剩余能量要求2次",
			"消耗牌费清空胃星1次" if not current else "出两张以上、花偶数费清星1次","用引路色清空胃星1次" if not current else "留下引路色清星1次","出足张数且避开同色满2轮","有出牌且避开禁色满2轮"
		][keeper-100]
	return task

func _boss_page():
	var z = region(d.map_id)
	var boss = book.enemy(z.boss)
	d.report = ""
	var opts = [_opt("直接开战","不花邮贝","challenge",0)]
	var price = _price(Trial.LAMP[d.difficulty])
	var can_heal = d.hp < d.max_hp and d.gold >= price
	var heal_label="回复12点生命后应战"
	if not can_heal:
		heal_label="生命已满" if d.hp==d.max_hp else "邮贝不足，无法回复生命"
	opts.append(_opt("回血后开战",heal_label,"challenge",1,can_heal,{"price":price}))
	var quest = _quest(d.map_id,z.boss)
	var benefit = quest.benefit
	var stake = _stake()
	if d.map_id==2 and not _usable("upgrade"):
		benefit = "另得30邮贝"
	var desc = "开战后查看要求。完成并获胜可得"+benefit.trim_prefix("另得")
	if stake>0:
		desc += "，并退还押金"
	opts.append(_opt("接委托并开战",desc,"challenge",2,d.gold>=stake,{"price":stake} if stake>0 else {}))
	_show("choice",boss.name,_chapter_label()+" · 首领",z.witness,opts,"story",{"enemy":z.boss})

func _stake() -> int:
	return 0 if d.chapter==3 else 15

func _conclude_quest(view:Dictionary):
	if d.contract.is_empty():
		return
	var quest = d.contract
	d.contract = {}
	var count = int(view.get(quest.field,0))
	var success = view.outcome=="win" and count>=quest.goal
	var status = "达成" if success else "未达成"
	d.report = "委托"+status
	_log_entry(quest.title,"%s · %d/%d"%[status,count,quest.goal])
	if not success:
		if _stake()>0:
			_log_entry("押金","扣除%d邮贝"%_stake())
		return
	d.gold += _stake()
	d.medals.append(d.map_id)
	var entry = _mark(d.map_id,"commission")
	d.postmarks.append(entry)
	_log_entry("稀有邮戳「%s」"%entry.title,entry.text)
	var benefit = quest.benefit
	match d.map_id:
		0:
			d.max_hp+=4
			d.hp+=4
		1:
			d.gold+=30
		2:
			var indices = []
			for i in d.deck.size():
				if not d.deck[i].ends_with("+"):
					indices.append(i)
			if not indices.is_empty():
				var index = _choose(indices)
				benefit = "升级"+book.card(d.deck[index]).name
				d.deck[index]+="+"
				d.upgrades+=1
			else:
				d.gold+=30
				benefit="另得30邮贝"
		3:
			d.hp=mini(d.hp+14,d.max_hp)
	d.report+=" · "+benefit
	if _stake()>0:
		_log_entry("返还押金",benefit)

func _battle(id:int, elite:bool):
	_show("battle",book.enemy(id).name,_chapter_label(),"",[],"battle",{
		"enemy":id,"elite":elite,"battle_seed":_roll(2147483647),"crossing":d.floor==d.crossing_at and d.stations>=8
	})
	if d.page.crossing or (d.floor in range(d.rows.size()) and not d.path.is_empty() and d.rows[d.floor][d.path.back()].get("company",false)):
		var here=d.rows[d.floor][d.path.back()]
		if here.has("formation"):d.page.formation=here.formation.duplicate()

func finish_battle(view:Dictionary) -> bool:
	if d.get("stage") != "battle" or view.get("outcome","") not in ["win","lose"]:
		return false
	var enemy = int(d.page.enemy)
	if int(view.get("enemy",enemy)) != enemy or not view.has("hp"):
		return false
	if view.outcome=="win" and view.hp<=0:
		return false
	if view.outcome=="win" and d.page.has("formation") and view.has("targets"):
		if not view.targets is Array or view.targets.size()!=d.page.formation.size():return false
		for i in view.targets.size():
			var slot=view.targets[i]
			if not slot is Dictionary or slot.get("id")!=d.page.formation[i] or slot.get("hp")!=0 or slot.get("alive")!=false:return false
	d.hp = clampi(int(view.hp),0,d.max_hp)
	d.turns += maxi(0,int(view.get("turn",0)))
	d.plays += maxi(0,int(view.get("plays",0)))
	d.combo_count += maxi(0,int(view.get("combo_count",0)))
	_conclude_quest(view)
	if view.outcome=="lose":
		d.hp = 0
		d.queue = []
		if not d.delivery.is_empty():
			_log_entry("托运中断", d.delivery.title)
			d.delivery={}
		_ending(false)
		return true
	var boss = book.is_boss(enemy) or enemy==Fourth.ENEMY
	if boss:_win_recovery()
	if enemy==Fourth.ENEMY:
		d.wins+=1
		Fourth.won(self)
		return true
	var elite = d.page.elite
	var crossing = d.page.get("crossing",false)
	d.wins += 1
	d.elites += int(elite)
	var coins = (36 if boss else (29 if elite else 18)) + _roll(6)
	if crossing and not elite:
		coins+=14
	coins += int(view.get("bonus_gold",0)) + (6 if legacy_perk(1) else 0)
	d.gold += coins
	d.reward = "获得%d邮贝" % coins
	if boss and d.hp==d.max_hp:d.reward+=" · 生命已回满"
	if legacy_perk(0):
		var heal = mini(d.max_hp-d.hp,3)
		d.hp += heal
		if heal > 0:
			d.reward += " · 回信港回复%d生命" % heal
	_log_entry("击退"+book.enemy(enemy).name, d.reward)
	if boss and not d.report.is_empty():
		d.reward = d.report+"。"+d.reward
	if boss:
		if d.chapter<3:
			d.queue = [["card",2],["relic","boss"],["letter"],["next"]]
		elif Fourth.open_to(d):
			d.queue = [["card",2],["relic","boss"],["letter"],["fourth"]]
		else:
			d.queue = [["letter"],["ending"]]
	else:
		if legacy_perk(4) and not d.star_gift:
			d.star_gift = true
			d.queue.push_front(["relic","star"])
		if crossing:
			if elite:
				d.queue.push_front(["card",3])
			if not d.delivery.is_empty():
				var success = FREIGHT.fulfilled(d.delivery,view)
				d.queue.push_front(["freight",d.delivery.index,success])
				d.delivery={}
			elif not elite:
				d.queue.push_front(["freight",-1,true])
		else:
			var payout=d.rows[d.floor][d.path.back()].get("bounty",-1)
			if payout>=0:
				d.queue.push_front(["bounty",payout])
			elif elite:
				d.queue.push_front(["relic","elite"])
			if payout<0 or elite:
				d.queue.push_front(["card",1 if elite else 0])
	_advance()
	return true

func _bounty(index:int):
	var slip=BOUNTIES[index]
	var standard=_opt("翻看散页","卡牌三选一","bounty",0)
	if index>=3:standard=_opt("认领信物","信物三选一，保底史诗" if index==4 and Trial.current(d) else "信物三选一","bounty",0)
	if index==3 and Trial.current(d) and d.stations==STATIONS:
		standard=_opt("请人开匣","花%d邮贝，信物三选一"%LOCKSMITH,"bounty",0,d.gold>=LOCKSMITH,{"price":LOCKSMITH})
	var desc=_event_desc(slip[2],9) if index!=3 else "升级牌三选一，保底史诗"
	var service=_opt(["升级卡牌","回复生命","移除卡牌","收下金笺","借笔一用"][index],desc,"bounty",1,_usable(slip[2]))
	var cash=_opt("折成邮资","获得%d邮贝"%slip[3],"bounty",2)
	var line=slip[1]
	if standard.has("price"):
		line="摊主把锁匣搁在膝头。“匣子是捡来的，白送。锁得费我半天工夫。”他伸出手，掌心躺着一枚弯了腰的铜钥匙。"
	if index<3 and not d.reward.is_empty():line=d.reward+"。"+line
	_show("choice",slip[0],"领一份酬劳",line,[standard,service,cash],"bounty",{"payout":index})

func _choose_bounty(which:int):
	var index=d.page.payout
	var slip=BOUNTIES[index]
	if which==1 and slip[2] in ["upgrade","erase"]:
		_deck_page(slip[2],"bounty",0,which)
		return
	_log_entry(slip[0],d.page.options[which].label)
	if which==0:
		if index==3 and Trial.current(d) and d.stations==STATIONS:_pay(LOCKSMITH)
		d.queue.push_front(["card",0] if index<3 else ["relic","chest" if index==3 else "elite"])
	elif which==1 and index==3:
		d.queue.push_front(["card",3])
	elif which==1:
		d.hp=mini(d.max_hp,d.hp+9)
	else:
		d.gold+=slip[3]
	_advance()

func _rank(tier:int) -> int:
	var n = _roll(100)
	var table = [[56,85,98],[20,61,92],[0,30,79]][tier]
	if Trial.current(d):
		table=[[66,93,99],[32,77,97],[10,54,92]][tier]
	if n<table[0]:
		return 1
	if n<table[1]:
		return 2
	if n<table[2]:
		return 3
	return 4

func _card_pool(rank:int, avoid:Array) -> Array:
	# 优先展示本局尚未出现的牌，再允许重复。升级、数量不影响卡池大小。
	var fresh = []
	var all = []
	for id in book.reward_ids(d.hero,d.get("unlocks",{})):
		if book.card(id).rank != rank or id in avoid:
			continue
		all.append(id)
		if id not in d.seen:
			fresh.append(id)
	return all if fresh.is_empty() else fresh

func _draw_card(rank:int, avoid:Array) -> String:
	var chosen = _choose(_card_pool(rank,avoid))
	if chosen not in d.seen:
		d.seen.append(chosen)
	return chosen

func _card_page(tier:int):
	var event = tier>=10
	var minimum = tier-10 if event else 1
	if not event and tier>=1:
		minimum = 4 if tier==2 and (Trial.current(d) or d.chapter>=2) else 3
	if legacy_perk(2):
		minimum = maxi(minimum,3)
	var options = []
	var chosen = []
	var pools = {}
	var priority = _roll(3)
	for i in 3:
		var rank = _rank(0 if event else (1 if tier==3 else tier))
		if i == priority:
			rank = maxi(rank,minimum)
		pools[i]=_card_pool(rank,chosen)
		chosen.append(_choose(pools[i]))
	if tier==3:
		for i in 3:chosen[i]+="+"
	if Trial.current(d):Offers.refine(book,chosen,pools,d.rng)
	for i in 3:
		var id=chosen[i]
		var base=id.trim_suffix("+")
		if base not in d.seen:d.seen.append(base)
		var card = book.card(id)
		options.append(_opt(card.name,card.text,"card",i,true,{"card":id,"kind":"card"}))
	options.append(_foot("跳过 · 得8邮贝","skip"))
	var title = "拾回散页" if event else ["战后选牌","精英战利品","首领战利品","闯关 · 选一张升级牌"][tier]
	if tier==3 and d.floor!=d.crossing_at:title="金笺 · 选一张升级牌"
	var text = "选一张加入牌组，或跳过得8邮贝。"
	if minimum>1:
		text += "本次至少有一张%s牌。" % RANK_NAMES[minimum]
	if not event:
		text = (d.reward+"。" if not d.reward.is_empty() else "")+text
	_show("choice",title,_chapter_label(),text,options,"card")

func scout_pool(slot:int) -> Array:
	if d.get("stage")!="choice" or d.page.kind!="card" or slot not in range(3):
		return []
	if d.scouted_chapter==d.chapter:return []
	if d.page.options.size()<3 or d.page.options.slice(0,3).any(func(o):return not o.has("card")):return []
	var old=book.card(d.page.options[slot].card)
	var taken=[]
	for option in d.page.options:
		if option.has("card"):taken.append(option.card.trim_suffix("+"))
	return _card_pool(old.rank,taken)

func scout_cards(slot:int) -> bool:
	var pool=scout_pool(slot)
	if pool.is_empty():return false
	var item=d.page.options[slot]
	var old=book.card(item.card)
	var ids=d.page.options.slice(0,3).map(func(o):return o.card)
	ids[slot]=_choose(pool)+("+" if item.card.ends_with("+") else "")
	if Trial.current(d):Offers.refine(book,ids,{slot:pool},d.rng)
	var chosen=ids[slot].trim_suffix("+")
	if chosen not in d.seen:d.seen.append(chosen)
	item.card=ids[slot]
	var replacement=book.card(item.card)
	item.label=replacement.name
	item.desc=replacement.text
	d.scouted_chapter=d.chapter
	_log_entry("更换候选牌",old.name+" 换成 "+replacement.name)
	return true

func _relic_pool(source:String="") -> Array:
	if source=="boss" and Trial.current(d):return _mixed(Gifts.pool(region(d.map_id).boss))
	var pool=[]
	var special=[]
	for i in Reliquary.pool(d.hero,d.get("unlocks",{})):
		if i in d.relics:continue
		pool.append(i)
		if i in range(36,60):special.append(i)
	if not special.is_empty() and _roll(100)<46:
		var hero_item=_choose(special)
		pool.erase(hero_item)
		pool=_mixed(pool)
		pool.insert(_roll(mini(pool.size()+1,3)),hero_item)
	else:
		pool=_mixed(pool)
	return Quality.arrange(pool,source,d.chapter) if Trial.current(d) else pool

func _relic_page(source:String):
	var ids = _relic_pool(source)
	if ids.size() < 3:
		d.gold += 55
		_log_entry("信物已满","折现55邮贝")
		_advance()
		return
	var options = []
	for i in 3:
		var id = ids[i]
		var item = book.relic(id)
		options.append(_opt(item.name,item.text,"relic",id,true,{"relic":id,"kind":"relic"}))
	if source=="boss" and Trial.current(d):
		var enemy=region(d.map_id).boss
		var scene=Afterword.page(enemy)
		_show("choice",scene.title,"镇海信物 · 三选一",scene.text,options,"relic",{
			"source":"boss","enemy":enemy,"bequest":d.chapter==3})
		return
	var z = Tide.ZONES[d.map_id]
	var title = {"starter":"打点行装","elite":"守卫的藏品","boss":"守门人的赠礼","chest":z.treasure,"event":"失物招领","star":"星海的馈赠"}[source]
	var text = {
		"starter":Tide.KEEPSAKE[d.hero],
		"elite":"守卫向你低下头，递来一把小小的钥匙。",
		"boss":"通往下一片海的门打开了。门槛上，留着三件洗去尘埃的旧物。",
		"chest":"一只旧箱子搁在浅水里。箱盖上用小刀刻着“来人取一件，给后来者留两件”。",
		"event":"一张湿漉漉的收条浮了起来。这回，收件人一栏清清楚楚地写着你的名字。",
		"star":"你听见鲸的肋骨轻响。幼时枕边遗失的东西，正从它梦里一件一件地浮出来。"
	}[source]
	_show("choice",title,"挑一件信物，随船到归港",text,options,"relic",{"source":source})

func _price(raw:int) -> int:
	return ceili(raw*0.8) if legacy_perk(1) else raw

func _make_shop():
	var rarity = maxi(2,_rank(1))
	var card_id = _draw_card(rarity,[])
	var relics = _relic_pool("shop")
	d.stock = [{"kind":"card","card":card_id,"price":_price([0,21,32,48,67][rarity]),"sold":false}]
	if not relics.is_empty() and d.shop_relic_chapter!=d.chapter:
		d.stock.append({"kind":"relic","relic":relics[0],"price":_price(Trial.MERCHANT[d.difficulty]),"sold":false})
	else:
		# 每片海的商队只带一件信物。后续摊位改售一张独立的史诗牌。
		d.stock.append({"kind":"card","card":_draw_card(3,[card_id]),"price":_price(45),"sold":false})
	var service = "upgrade" if legacy_perk(3) or _roll(2)==0 else "erase"
	d.stock.append({"kind":service,"price":_price(27 if service=="upgrade" else 32),"sold":false})
	_shop_page()

func _usable(kind:String) -> bool:
	if kind == "erase":
		return d.deck.size() > MIN_DECK
	if kind == "upgrade":
		for id in d.deck:
			if not id.ends_with("+"):
				return true
		return false
	if kind=="heal":
		return d.hp<d.max_hp
	return true

func _shop_page():
	var opts = []
	for i in d.stock.size():
		var lot = d.stock[i]
		var extras = {"price":lot.price,"kind":lot.kind,"sold":lot.sold}
		var item
		match lot.kind:
			"relic":
				item = book.relic(lot.relic)
				extras.relic = lot.relic
			"card":
				item = book.card(lot.card)
				extras.card = lot.card
			"upgrade":
				item = {"name":"升级卡牌","text":"选择一张牌升级。"}
			"erase":
				item = {"name":"移除卡牌","text":"从这趟航程的牌组里移除一张牌。"}
		var buyable = not lot.sold and lot.price<=d.gold and _usable(lot.kind)
		opts.append(_opt("已售出" if lot.sold else item.name,item.text,"buy",i,buyable,extras))
	opts.append(_foot("离开商店","leave"))
	var sale = " · 全场八折" if legacy_perk(1) else ""
	_show("choice",Tide.ZONES[d.map_id].shop,"商店 · %d邮贝%s"%[d.gold,sale],"每件商品只能购买一次。升级或移除卡牌时，确认后扣费。",opts,"shop")

func _buy(i:int):
	var lot = d.stock[i]
	if lot.kind=="upgrade" or lot.kind=="erase":
		_deck_page(lot.kind,"shop",lot.price,i)
		return
	d.gold -= lot.price
	d.purchase_count += 1
	lot.sold = true
	if lot.kind=="relic":
		d.relics.append(lot.relic)
		d.shop_relic_chapter=d.chapter
		_log_entry("购入信物",book.relic(lot.relic).name)
	else:
		d.deck.append(lot.card)
		_log_entry("购入卡牌",book.card(lot.card).name)
	_shop_page()

func _camp():
	var rest = ceili(d.max_hp*(Trial.REST[d.difficulty]/100.))
	var upgrade_desc = "选择一张牌升级"
	if legacy_perk(3):
		upgrade_desc += "，并回复8生命"
	var opts = [
		_opt("回复生命","回复%d点生命"%rest if _usable("heal") else "生命已满","camp",0,_usable("heal"),{"amount":rest}),
		_opt("升级卡牌",upgrade_desc,"camp",1,_usable("upgrade")),
		_opt("移除卡牌","移除一张牌，至少保留6张","camp",2,_usable("erase"))
	]
	if not _usable("heal") and not _usable("upgrade") and not _usable("erase"):
		opts.append(_foot("继续航行","leave"))
	_show("choice",Tide.ZONES[d.map_id].camp,"休整 · 任选一项","只能选一项。升级或移除前，可以先查看牌组。",opts,"camp")

func _deck_page(kind:String, source:String, fee:int=0, index:int=-1):
	d.previous = {"page":d.page,"source":source,"fee":fee,"kind":kind,"index":index}
	var options = []
	for i in d.deck.size():
		var id = d.deck[i]
		if kind == "upgrade" and id.ends_with("+"):
			continue
		var card = book.card(id)
		var extras = {"card":id,"kind":kind}
		var text = card.text
		if kind=="upgrade":
			extras.upgraded = id+"+"
			text = book.card(id+"+").text
		options.append(_opt(card.name,text,"deck",i,true,extras))
	options.append(_foot("返回","cancel"))
	var title = "选择要升级的牌" if kind=="upgrade" else "选择要移除的牌"
	var note = "每张牌只能升级一次" if kind=="upgrade" else "从这趟航程的牌组里移除"
	if fee>0:
		note += " · 消耗%d邮贝"%fee
	elif fee<0:
		note += " · 消耗%d点生命"%(-fee)
	if kind=="upgrade" and legacy_perk(3):
		note += " · 另回复8生命"
	_show("deckpick",title,note,"",options,kind)

func _pay(amount:int):
	if amount > 0:
		d.gold -= amount
	elif amount < 0:
		d.hp += amount

func _commit_card(index:int):
	var back = d.previous
	d.previous = {}
	_pay(back.fee)
	var before_heal=d.hp
	var id = d.deck[index]
	if back.kind=="upgrade":
		d.deck[index] += "+"
		d.upgrades += 1
		_log_entry("升级",book.card(id).name)
		if legacy_perk(3):
			d.hp = mini(d.max_hp,d.hp+8)
	else:
		d.deck.remove_at(index)
		d.erasures += 1
		_log_entry("移除",book.card(id).name)
	match back.source:
		"fourth":
			Fourth.prepared(self,back.index)
			return
		"shop":
			d.stock[back.index].sold = true
			d.purchase_count += 1
			_shop_page()
			return
		"event","bounty":
			_log_entry(back.page.title,back.page.options[back.index].label)
		"drift":
			if back.page.options[back.index].action=="voy_dock":
				d.cargo_log.append("dock")
			_log_entry(back.page.title,back.page.options[back.index].label)
		"letter":
			_stamp(back.index)
	_advance()
	if back.source=="event":
		var result=("升级" if back.kind=="upgrade" else "移除")+"「"+book.card(id).name+"」"
		if back.fee:result=_price_on_slip(back.fee)+"，"+result
		if d.hp>before_heal:result+="，回复%d点生命"%(d.hp-before_heal)
		_remember_shore(back.page.event_id,back.index,result)

# The map stays sealed. At the pier the player can weigh the immediate cost
# against the reward, without seeing the next story or the named keepsake.
func _shore_desc(state:Dictionary,id:int,index:int)->String:
	var e=Return.entry(state,id)[2][index]
	var cost=_price_on_slip(e[3])
	var amount=e[2]
	if e[1]=="card" and not Trial.current(state) and state.map_id==2:amount=maxi(amount,3)
	var gain=_event_desc(e[1],amount,state)
	if e[1]=="heal" and state.hp==state.max_hp and e[3]>=0:gain="生命已满"
	if e[1]=="erase" and state.deck.size()<=MIN_DECK:gain="牌组至少要留%d张"%MIN_DECK
	if e[1]=="upgrade" and not state.deck.any(func(card):return not card.ends_with("+")):gain="所有牌都已升级"
	if e[1]=="relic":
		var available=0
		for item in Reliquary.pool(state.hero,state.get("unlocks",{})):
			if item not in state.relics:available+=1
			if available==3:break
		if available<3:gain="信物不足3件，改得55邮贝"
	return (cost+"，" if cost else "")+gain

func _event_desc(kind:String, value:int, state:Dictionary={}) -> String:
	if state.is_empty():state=d
	match kind:
		"heal":
			return "回复%d点生命"%value
		"max":
			return "生命上限和当前生命各加%d点"%value
		"gold":
			return "获得%d邮贝"%value
		"card":
			return "选1张牌，至少1张%s或更高"%RANK_NAMES[value] if value<4 else "选1张牌，至少1张传说"
		"relic":
			return "从3件信物中选1件"
		"upgrade":
			return "选择1张牌升级"+("，回复8点生命" if not Trial.current(state) and state.map_id==3 else "")
		"erase":
			return "从牌组中移除1张牌"
		"rescue":
			return "救下灯鱼，让它跟船"
		"detour":
			return "获得18邮贝和1张近道券"
		"thread_keep":
			return "接下这份托付"
		"thread_card","thread_relic":
			var prize=_keepsake(state.hero,kind,value)
			return "「%s」%s"%[prize.name,prize.text]
	return ""

# 只给本次靠岸已经摆出来的选项。固定回礼与发奖共用物件编号，
# 三选一则用航程副本走实际发牌逻辑；不提前推进随机数或记录已见。
func _keepsake(hero:int,kind:String,story:int)->Dictionary:
	if kind=="thread_card":
		var key=book.thread_card(hero,story)
		var card=book.card(key)
		return {"kind":"card","id":key,"name":card.name,"text":card.text}
	var id=Return.GIFT+story
	var item=book.relic(id)
	return {"kind":"relic","id":id,"name":item.name,"text":item.text}

func event_offer(index:int)->Array:
	if d.get("stage")!="choice" or d.page.get("kind")!="event":return []
	var id=d.page.event_id
	if id not in range(12,19) and not Return.is_page(id):return []
	var choices=Return.entry(d,id)[2]
	if index not in range(choices.size()):return []
	var line=choices[index]
	var kind=line[1]
	if kind in ["thread_card","thread_relic"]:return [_keepsake(d.hero,kind,line[2])]
	if kind not in ["card","relic"]:return []
	if _shore_cache.has(index):return _shore_cache[index].duplicate(true)
	var scratch=get_script().new()
	scratch.d=d.duplicate(true)
	var offers=[]
	if kind=="card":
		scratch._card_page(10+line[2])
		for opt in scratch.d.page.options:
			if opt.has("card"):offers.append({"kind":"card","id":opt.card,"name":opt.label,"text":opt.desc})
	else:
		var pool=scratch._relic_pool("event")
		if pool.size()>=3:
			for key in pool.slice(0,3):
				var item=book.relic(key)
				offers.append({"kind":"relic","id":key,"name":item.name,"text":item.text})
	_shore_cache[index]=offers
	return offers.duplicate(true)

func preview_relic(id:int)->bool:
	if d.get("stage")!="choice" or d.page.get("kind")!="event":return false
	for i in d.page.options.size():
		for offer in event_offer(i):
			if offer.kind=="relic" and offer.id==id:return true
	return false

func _event_page(id:int):
	if id not in d.seen_events:
		d.seen_events.append(id)
	var ev=Return.entry(d,id)
	var opts = []
	for i in ev[2].size():
		var e = ev[2][i]
		var fee = e[3]
		var desc = _shore_desc(d,id,i)
		var enabled=Return.is_page(id) or _usable(e[1])
		if fee>0:
			enabled = enabled and d.gold>=fee
		if fee<0:
			enabled = enabled and d.hp>-fee
		opts.append(_opt(e[0],desc,"event",i,enabled))
	opts.append(_foot("悄悄离开","leave"))
	var passage=ev[1]
	if id in [16,17,18]:
		var parcel=Lantern.keepsake(d,book)
		passage=Lantern.scene(d,book,id,passage,opts,parcel)
	_show("choice",ev[0],"奇遇 · "+Tide.ZONES[d.map_id].name,passage,opts,"event",{"event_id":id})

func _remember_shore(id:int,index:int,effect:String,note:String=""):
	var line=note
	if not Return.is_page(id):
		line=preload("res://scripts/shore_echoes_a.gd").LINES[id][index] if id<30 else preload("res://scripts/shore_echoes_b.gd").LINES[id-30][index]
	_log_entry(Return.entry(d,id)[0],line)
	if not effect.is_empty():_log_entry("奇遇结果",effect)
	if d.stage=="map":
		d.page.shore_line=line
		d.page.shore_effect=effect
	elif d.page.kind in ["card","relic"]:
		d.page.text=line

func _resolve_event(i:int):
	var id=d.page.event_id
	var ev=Return.entry(d,id)
	var choice = ev[2][i]
	var kind = choice[1]
	var amount = choice[2]
	var fee = choice[3]
	if kind=="upgrade" or kind=="erase":
		_deck_page(kind,"event",fee,i)
		return
	_pay(fee)
	if d.page.event_id in [16,17,18]:
		var parcel=Lantern.keepsake(d,book)
		Lantern.choose(d,d.page.event_id,i,parcel)
	var cost=_price_on_slip(fee)
	var decision=d.page.options[i].label
	_log_entry(ev[0],decision+(" · "+cost if not cost.is_empty() else ""))
	var life=d.hp
	var note=Return.take(d,id,i) if Return.is_page(id) else ""
	var prize=""
	match kind:
		"thread_card":
			var card=_keepsake(d.hero,kind,amount).id
			d.deck.append(card)
			prize="卡牌「"+book.card(card).name+"」已加入牌组"
		"thread_relic":
			var relic=_keepsake(d.hero,kind,amount).id
			d.relics.append(relic)
			prize="获得信物「"+book.relic(relic).name+"」"
		"gold":
			d.gold += amount
		"max":
			d.hp += amount
			d.max_hp += amount
		"heal":
			d.hp = mini(d.max_hp,d.hp+amount)
		"detour":
			d.ticket += maxi(1,amount)
			d.gold += 18
		"rescue":
			d.light = true
		"relic":
			d.queue.push_front(["relic","event"])
		"card":
			d.queue.push_front(["card",10+amount])
	# 错过整个第二章，第三章首次靠岸可以补上托付，结局仍在本泊位。
	if Return.is_page(id) and d.chapter==3 and d.errand.picks.size()==2:
		_log_entry(ev[0],note)
		_event_page(id+1)
		return
	_advance()
	var result=prize
	match kind:
		"gold":result="获得%d邮贝"%amount
		"max":result="生命上限和当前生命各加%d点"%amount
		"heal":result="回复%d点生命"%(d.hp-life) if d.hp>life else "生命已满"
		"detour":result="获得18邮贝和%d张近道券"%maxi(1,amount)
		"rescue":result="灯鱼已跟船"
		"thread_keep":result="已接下托付"
	if cost and result:result=cost+"，"+result
	_remember_shore(id,i,result,note)

func _drift(branch:int):
	var text = FREIGHT.arrive(d)
	var options = []
	var title = FREIGHT.VOYAGES[d.chapter-1][0]
	if branch==0:
		options.append(_opt("补好船底","付16邮贝，升级一张牌","dock",0,d.gold>=16 and _usable("upgrade")))
		options.append(_opt("卸下压舱物","付18邮贝，移除一张牌","dock",1,d.gold>=18 and _usable("erase")))
		options.append(_opt("交换剩下的木料","获得12邮贝","dock",2))
		_show("choice",title,"旧船坞 · 当场交割",text,options,"drift")
	else:
		for i in 3:
			var job=FREIGHT.job(i,d.chapter)
			options.append(_opt(job.title,job.objective+"，"+job.benefit,"freight",i))
		_show("choice",title,_when()+"挑战 · 失约损失6生命，最低留1点",text,options,"drift")

func _dock_action(i:int):
	if i<2:
		_deck_page("upgrade" if i==0 else "erase","drift",[16,18][i],i)
	else:
		d.gold+=12
		d.cargo_log.append("dock")
		_log_entry("船坞","换得12邮贝")
		_advance()

func _accept_freight(i:int):
	d.delivery = FREIGHT.job(i,d.chapter)
	_log_entry(_when()+" · "+d.delivery.title, d.delivery.objective)
	_advance()

func _receipt(i:int, fulfilled:bool):
	var opts=[]
	var text=d.reward+"。"
	d.reward=""
	var label = "纸船靠岸"
	if i<0:
		text+=" 纸船从你身边经过。新装上的船舷浸进水里，一滴水也没漏。"
	elif fulfilled:
		var piece=FREIGHT.PARTS[d.chapter-1]
		d.ship.append(piece)
		d.cargo_log.append("sent")
		label="送达 · "+piece
		text+=" "+FREIGHT.ARRIVALS[d.chapter-1]
		if d.ship.size()==3:
			text+=" 三件旧物齐了。父亲的回信终于有了回家的船。"
			_log_entry("纸船归航","那封回信写着“看见了。是你点的灯。”")
		_log_entry(label,FREIGHT.JOBS[i][0])
		var kind=["upgrade","erase","max"][i]
		opts.append(_opt("收下谢礼",FREIGHT.JOBS[i][3],"receive",0,_usable(kind)))
	else:
		var amount=mini(d.hp-1,6)
		d.hp-=amount
		d.cargo_log.append("lost")
		label="错过潮水"
		text+=" 纸船没赶上渡口。你想去追，却被潮水打回岸边。失去%d点生命。"%amount
		_log_entry("托运失约",FREIGHT.JOBS[i][0]+" · 失去%d生命"%amount)
	opts.append(_opt("继续航行" if opts.is_empty() else "改领邮资", "驶往下一站" if opts.is_empty() else "获得20邮贝","receive",1))
	_show("choice",label,"纸船航线 · "+_when(),text,opts,"drift",{"job":i,"settled":i>=0 and fulfilled})

func _collect_freight(index:int):
	if index==1:
		if d.page.settled:
			d.gold+=20
			_log_entry("托运酬劳","获得20邮贝")
		_advance()
	elif d.page.job==2:
		d.max_hp+=4
		d.hp+=4
		_log_entry("托运酬劳","生命与上限各增加4")
		_advance()
	else:
		_deck_page("upgrade" if d.page.job==0 else "erase","drift",0,0)

func _talent_page():
	var options = []
	var tier = d.chapter
	for i in 2:
		var branch = book.talent(d.hero,tier,i)
		options.append(_opt(branch.name,branch.text,"talent",i))
	_show("choice","成长 · "+("领悟" if tier==1 else "觉醒"),"挑一样，带到这趟船归港",
		FREIGHT.LESSONS[tier-1][d.hero],options,"talent",{"tier":tier})

func _choose_talent(index:int):
	if d.chapter==1:
		d.talent=index
	else:
		d.awakening=index
	_log_entry("领悟" if d.chapter==1 else "觉醒",book.talent(d.hero,d.chapter,index).name)
	_advance()

func _letter_page():
	var z = region(d.map_id)
	var text = z.quote+"\n"+[Tide.FIRST,Tide.SECOND,Tide.THIRD][d.chapter-1][d.hero]
	var opts = []
	for i in 3:
		var line = Tide.CHOICES[d.chapter-1][i]
		var desc = line[1]
		if d.chapter<3:
			var effect = ["升级一张牌" if _usable("upgrade") else "获得28邮贝", "移除一张牌" if _usable("erase") else "获得28邮贝", "获得42邮贝"][i]
			desc += " "+effect
		opts.append(_opt(Tide.STAMPS[i]+" · "+line[0], desc,"stamp",i))
	var subtitle = "选一枚戳，定下这封信的去处"
	if d.chapter<3:
		subtitle += " · 生命已回满"
	else:
		subtitle += " · 前两封 "+" / ".join(d.letters)
		if not d.report.is_empty():
			text = d.report+"。"+text
	_show("choice",_chapter_label(),subtitle,text,opts,"letter")

func _stamp(i:int):
	d.letters.append(Tide.STAMPS[i])
	_log_entry(Tide.CHAPTERS[d.chapter-1],Tide.STAMPS[i]+" · "+Tide.CHOICES[d.chapter-1][i][0])
	_postmark()
	if d.chapter<3:
		d.queue.push_front(["talent"])

func _post(i:int):
	if d.chapter<3:
		if i==2:
			d.gold += 42
		else:
			var job = ["upgrade","erase"][i]
			if _usable(job):
				_deck_page(job,"letter",0,i)
				return
			d.gold += 28
	_stamp(i)
	_advance()

func _ending(won:bool):
	var z = region(d.map_id)
	var idx = -1
	var title = "灯火将息"
	var subtitle = z.name+" · "+book.enemy(d.page.enemy).name if not won else "三封信已寄达"
	var text=""
	if won:
		d.floor = d.stations
		idx = Tide.ending_index(d.letters,d.light)
		title = Tide.EPILOGUES[idx][0]
		text = Tide.ending_text(idx,d.hero,d.history)
		subtitle = "终局 · "+" / ".join(d.letters)
	else:
		text=z.lost+"\n\n"+[
			"阿翎先摸了摸信袋。里头干干的。她这才低下头，去看自己那只握剑的手。",
			"钟伯把点名册摊在膝头，照例念一声，等一声。最后那个名字，他多等了一会儿。",
			"砚璃伏在柜台上打了个盹。梦里有个小姑娘踮起脚，把伞朝她这边歪了歪。",
			"橘九摘下斗笠，里头竟游着一尾小鱼。它把斗笠往水里一扣。“你这趟倒是送到了。”"
		][d.hero]
		_log_entry(book.enemy(d.page.enemy).name,book.enemy(d.page.enemy).trait)
	_log_entry("归档",title)
	_show("ending",title,subtitle,text,[],"ending",{"won":won,"ending_id":idx})

func act(action:String, arg:int=-1) -> bool:
	if d.is_empty():
		return false
	var option = {}
	for candidate in d.page.options:
		if candidate.action==action and candidate.arg==arg and candidate.enabled:
			option = candidate
			break
	if option.is_empty():
		return false
	match action:
		"voy_last_path","voy_last_rest","voy_last_knock","voy_last_open":
			Fourth.act(self,action,arg)
		"voy_region":
			if Trial.current(d) and arg!=Mist.sea(d.seed_value,d.chapter):return false
			_depart(arg)
		"voy_node":
			_land(option)
		"voy_challenge":
			if arg == 1:
				_pay(option.price)
				d.hp = mini(d.hp+12,d.max_hp)
				_log_entry("首领战前","点亮一盏灯")
			elif arg == 2:
				d.contract = _quest(d.map_id,region(d.map_id).boss)
				_pay(_stake())
				_log_entry("委托「%s」"%d.contract.title,d.contract.objective)
			_battle(region(d.map_id).boss,false)
		"voy_bounty":
			_choose_bounty(arg)
		"voy_card":
			d.deck.append(option.card)
			_log_entry("收下卡牌",book.card(option.card).name)
			_advance()
		"voy_relic":
			d.relics.append(arg)
			_log_entry("收下信物",book.relic(arg).name)
			_advance()
		"voy_skip":
			d.gold += 8
			_log_entry("跳过选牌","获得8邮贝")
			_advance()
		"voy_camp":
			if arg==0:
				d.hp = mini(d.max_hp,d.hp+option.amount)
				_log_entry(d.page.title,"回复生命")
				_advance()
			else:
				_deck_page("upgrade" if arg==1 else "erase","camp")
		"voy_buy":
			_buy(arg)
		"voy_deck":
			_commit_card(arg)
		"voy_cancel":
			d.stage = "choice"
			d.page = d.previous.page
			d.previous = {}
		"voy_event":
			_resolve_event(arg)
		"voy_stamp":
			_post(arg)
		"voy_talent":
			_choose_talent(arg)
		"voy_dock":
			_dock_action(arg)
		"voy_freight":
			_accept_freight(arg)
		"voy_receive":
			_collect_freight(arg)
		"voy_leave":
			_advance()
		_:
			return false
	return true
