extends RefCounted
const Life=preload("res://scripts/boss_life.gd")
const Tune=preload("res://scripts/tuning.gd")
const Pace=preload("res://scripts/keeper_pace.gd")
## Headless turn engine. All mutable state lives in s, including a portable RNG.
const Trial=preload("res://scripts/sea_trials.gd")
const Master=preload("res://scripts/master_orders.gd")
const Rhythm=preload("res://scripts/courier_rhythm.gd")
const Foes = preload("res://scripts/foes.gd")
const Foundation = preload("res://scripts/foundation.gd")
const Book = preload("res://scripts/book.gd")
const Arts = preload("res://scripts/post_arts.gd")
const Weave = preload("res://scripts/weave.gd")
const Rel = preload("res://scripts/reliquary.gd")
const NextHand=preload("res://scripts/next_hand.gd")
const Couriers=preload("res://scripts/courier_prints.gd")
const Links=preload("res://scripts/card_links.gd")
const Seal=preload("res://scripts/day_seal.gd")
const Harbour=preload("res://scripts/harbour_prints.gd")
const Powers = preload("res://scripts/powers.gd")
const PowerSet = preload("res://scripts/power_set.gd")
const Menagerie = preload("res://scripts/menagerie.gd")
const Orders = preload("res://scripts/enemy_orders.gd")
const Formation = preload("res://scripts/formation.gd")
const SUITS = ["刃","潮","星"]
const RESOURCE = ["锋","棘","墨","铃"]
const Marks=preload("res://scripts/encounter_marks.gd")
const Post=preload("res://scripts/postmarks.gd")
const Reply=preload("res://scripts/keeper_reply.gd")
const SHIELD_AFTER_SLAM=40
const METRICS = ["total_3colors","broken_bell","broken_wing","broken_mask","on_schedule","empty_swallow","clear_scales"]
var book = Book.new()
var s: Dictionary = {}
var _previews = {}
var _count_hits=false
# 只在一张牌的牌面结算期间存在，合印、信物、追斩都不能替它揭戳。
var _pressed=[]
var _seal_note={}
var _seal_result=""
var _card_note=""
var _printed_color=-1
var _probe=false
const Feedback=preload("res://scripts/card_feedback.gd")
var _feedback
var _losses=[]

func start(run_data:Dictionary, enemy:int, elite:bool, battle_seed:int):
	s = {
		"hero":int(run_data.hero), "hp":int(run_data.hp), "max_hp":int(run_data.max_hp),
		"chapter":int(run_data.chapter), "difficulty":int(run_data.difficulty),
		"rules":int(run_data.get("rules",6)), "old_course":run_data.get("old_course",false),
		"enemy":enemy, "base_enemy":Menagerie.base(enemy),
		"elite":not Menagerie.boss(enemy) and (elite or enemy in range(30,48)),
		"seed":posmod(battle_seed,2147483646)+1,
		"relics":[], "draw":run_data.deck.duplicate(), "discard":[], "hand":[], "spent":[], "gone":[], "returning":[],
		"stamps":[], "bonus_gold":0, "outcome":"", "phase":1, "pturn":0, "turn":0,
		"block":0, "foe_block":0, "energy":0, "resource":0, "rage":0, "pow":0,
		"weak":0, "open":0, "temp":0, "next":0, "extra":0, "future":0, "slow":0,
		"hold":0, "stay":0, "delay":0, "repeat":0, "combo_damage":0,
		"speed":0, "case":0, "inkling":0, "plate":0, "rust":0, "dock":0, "mist":0,
		"drip":0, "chime":0, "den":0, "zero":0, "swing":0, "stars":0,
		"hurt":false, "clean":false, "used":[], "triggers":0, "total_played":0,
		"print_version":73
	}
	if s.enemy==Seal.ID:
		var way=run_data.get("path",[])
		s.street=way[0] if not way.is_empty() else 0
		s.rested=way.size()>1 and way[1]==0
	# 按此战出发时的站点锁定招式。早期的战中存档没有这个字段，沿用原招。
	var course=run_data.get("rows",[])
	var pools=not course.is_empty() and course[0].any(func(n):return n.get("patrol",false))
	if not pools and Trial.current(s) and s.chapter==1 and run_data.get("floor",0)>=2 and not s.elite and enemy in [0,1,4]:
		s.patrol=true
	if Trial.current(s) and s.enemy!=Seal.ID and (s.chapter>1 or s.base_enemy>=11 or s.elite or run_data.get("floor",0)>=2):
		s.hazards=true
	if Trial.current(s):s.tactics=true
	Arts.setup(s, run_data)
	Weave.setup(s)
	PowerSet.setup(s)
	Rel.setup(s)
	Orders.setup(s)
	Foes.fresh_orders(s)
	for r in run_data.relics:
		s.relics.append(int(r))
	for metric in METRICS:
		s[metric] = 0
	s.foe_max = Foes.max_health(s)
	s.foe_hp = s.foe_max
	Formation.start(s,run_data)
	s.open = book.values.hook if _has(16) else 0
	_shuffle()
	# Offer the introductory three-color combo on the first encounter only.
	for suit in (3 if run_data.get("wins",0)==0 and s.chapter==1 else 0):
		for i in range(s.draw.size()-suit):
			var card = book.card(s.draw[i])
			if card.suit==suit and card.cost<=1:
				var last = s.draw.size()-suit-1
				var swap = s.draw[last]
				s.draw[last] = s.draw[i]
				s.draw[i] = swap
				break
	_begin()
	s.log = "拖到敌人身上出牌，拖回手里取消。" if run_data.get("wins",0)==0 else ""
	_previews.clear()

func can_use(index:int)->bool:
	return _can_play(index)

func _take(index:int)->String:
	return Marks.take(s,index)

func aim(index:int)->bool:
	if s.is_empty() or s.outcome!="" or s.sides.is_empty() or index not in range(s.sides.size()+1):
		return false
	if Formation.hp(s,index)<=0:return false
	s.target=index
	s.last_break=""
	s.combo=""
	s.log="瞄准「"+Formation.title(s,book,index)+"」"
	_previews.clear()
	return true

func _log_break():
	if not s.last_break.is_empty():
		s.log=s.last_break+(" · "+s.log if not s.log.is_empty() else "")

func rules() -> String:
	var pages=preload("res://scripts/field_notes.gd").PAGES
	return pages[1][1]+"\n"+pages[2][1]

func save_data() -> Dictionary:
	return s.duplicate(true)

func ability_info() -> Dictionary:
	return Arts.info(self)

func ability(_index:int)->bool:
	# 旧输入回放可能带主动键，明确拒绝，不消耗资源。
	return false

# 免费的是手里的这一张，不改图鉴、牌堆或同名的其他副本。
func hand_card(index:int)->Dictionary:
	var card=book.card(s.hand[index])
	if index in s.get("gratis",[]):
		var face=card.duplicate()
		face.cost=0
		return face
	return card

# 读入旧战局时把在途牌送入普通弃牌，不复制到下一场；
# 已结算的攻防和手牌保持原样。旧印法注销的预约退回本轮出牌区。
func _migrate_print(d:Dictionary)->bool:
	if d.has("last_free") and (not d.last_free is bool or d.get("hero",-1)!=3):return false
	if d.has("print_version"):return d.print_version==73
	for key in ["relics","extra_turn","extra_once","used"]:
		if d.get(key) is Array:
			for i in d[key].size():d[key][i]=Rel.Gifts.restore_id(d[key][i])
	if not d.get("gone") is Array or not d.get("discard") is Array or not d.get("returning") is Array:return false
	var sent=d.get("sent","")
	if not sent is String:return false
	if sent!="":
		if not sent in d.gone:return false
		d.gone.erase(sent)
		d.discard.append(sent)
	for k in ["sent","delivered","receipt"]:d.erase(k)
	if not d.get("hero") in range(4):return false
	# 旧版能力牌的数值和被动已换印。只按真正打出、留在移除堆里的副本
	# 恢复常驻效果。不会重放入场效果、回复生命或重新抽牌。
	for card_id in d.gone:
		if not book.is_card(card_id,d.hero):return false
	var rebuilt={}
	for power in Powers.active(book,d):
		for code in power.values:
			if code in PowerSet.TERMS:rebuilt[code]=power.values[code]
			elif code in ["bird","bilge","credit"]:d.engine=power.values[code]
			elif code=="return":d.converter=power.values[code]
			elif code in Powers.DURING:d[code]=power.values[code]
	if d.has("boons"):
		if not d.boons is Dictionary or not d.get("boon_marks") is Array:return false
		for code in d.boons:
			if not code in rebuilt:return false
		d.boons=rebuilt
	if d.hero==2:
		for k in ["dream","dream_age","ash","converter"]:d[k]=0
	if d.hero==0 and d.get("stance",-1)>0:d.stance=-1
	if d.has("recent_blade") and book.is_card(d.recent_blade,0) and book.card(d.recent_blade).fx.any(func(op):return op[0]=="ex"):d.erase("recent_blade")
	if d.hero==3:
		d.luck=0
		d.hedge=0
		d.wager=-1
		d.last_wager=-1
		d.win_bet=false
	# 只兑现仍可收回的预约。旧卡已失去该效果时仍留在本轮出牌堆。
	var berths=0
	for gone in d.gone:
		if book.is_card(gone,d.hero) and book.card(gone).fx.any(func(op):return op[0]=="stow"):berths+=1
	var reserve=[]
	for id in d.returning:
		if not book.is_card(id,d.hero):return false
		var face=book.card(id)
		if face.fx.any(func(op):return op[0]=="returnhand"):reserve.append(id)
		elif berths>0 and face.cost>0:
			berths-=1
			reserve.append(id)
	d.returning=reserve
	if d.get("log") is String and ("已寄" in d.log or "回执" in d.log or "收到「" in d.log):d.log=""
	d.print_version=73
	return true

func load_data(data: Dictionary) -> bool:
	if not Trial.whole_number(data.get("difficulty")) or not Trial.whole_number(data.get("hero")):return false
	if not data.get("old_course",false) is bool or (data.get("old_course",false) and int(data.difficulty) not in [0,1,4]):return false
	if not Trial.whole_number(data.get("rules",6)) or int(data.get("rules",6)) not in [6,7]:return false
	var saved = _restore(data)
	# Old mid-turn saves already contain the health, hand, and stamp
	# changes of the retired letter. Never pay, undo or replay that action.
	if saved.has("intercepted") and str(saved.get("log","")).begins_with("自拆"):saved.log=""
	if saved.has("intercepted") and str(saved.get("log","")).begins_with("撕去"):saved.log=""
	for key in ["reply_used","tide","tide_bursts","intercepted"]:saved.erase(key)
	saved.merge({"returning":[]})
	saved.merge({"rules":6})
	if not _migrate_print(saved):return false
	Arts.setup(saved)
	Weave.setup(saved)
	Rel.setup(saved)
	Orders.setup(saved)
	if not saved.get("enemy") is int or not Menagerie.legal(saved.enemy):return false
	saved.base_enemy=Menagerie.base(saved.enemy)
	for metric in METRICS:
		if metric not in saved:
			saved[metric] = 0
		if not (saved[metric] is int) or saved[metric]<0:
			return false
	if not _valid(saved) or not Arts.valid(saved):
		return false
	if not Master.valid(saved):return false
	if not Foes.valid_stars(saved,book):return false
	if not saved.has("energy_capacity"):
		# Old saves did not record peaks. Recover guaranteed opening bonuses
		# without counting refunded cards twice or altering playable energy.
		var known=_opening_energy(saved)
		if saved.turn==5 and 63 in saved.relics:known+=Tune.relic(63,2)
		saved.energy_capacity=maxi(known,saved.energy)
	elif not (saved.energy_capacity is int) or saved.energy_capacity<0:
		return false
	else:
		saved.energy_capacity=maxi(saved.energy_capacity,saved.energy)
	if not PowerSet.restore(saved,Powers.active(book,saved)):
		return false
	if saved.draw.is_empty() or saved.draw.back()!=saved.known_top:
		saved.known_top=""
	s = saved
	_previews.clear()
	return true

func _valid(d:Dictionary) -> bool:
	if d.has("order_version") and (d.enemy!=102 or not d.order_version is int or d.order_version!=90):return false
	if d.has("tactics") and (d.tactics!=true or not Trial.current(d)):return false
	if d.has("patrol") and (not d.patrol is bool or not Trial.current(d) or d.get("chapter")!=1 or d.get("elite")!=false or d.get("enemy") not in [0,1,4]):
		return false
	for key in ["hero","hp","max_hp","chapter","difficulty","enemy","seed","bonus_gold","phase",
			"pturn","turn","block","foe_block","foe_hp","foe_max","energy","resource","rage","pow",
			"weak","open","temp","next","extra","future","slow","hold","stay","delay","repeat",
			"combo_damage","speed","case","inkling","plate","rust","dock","mist","drip","chime","den",
			"zero","swing","stars","triggers","total_played","cut","played","last","free","combos",
			"flashes","chimes","bells","taken","scales","need","ticks"]:
		if not (d.get(key) is int): return false
	for key in ["elite","clean","hurt","used_block","first_hit"]:
		if not (d.get(key) is bool): return false
	for key in ["log","combo"]:
		if not (d.get(key) is String): return false
	for key in ["relics","used","draw","discard","hand","spent","gone","returning","stamps","seen","suits","plan","order"]:
		if not (d.get(key) is Array): return false
	if d.hero not in range(4) or not Menagerie.legal(d.enemy) or d.chapter not in range(1,5) or d.difficulty not in range(6):
		return false
	if not Post.valid(d):return false
	if (d.enemy==Seal.ID)!=(d.chapter==4):return false
	if d.enemy==Seal.ID:
		if not d.get("rested",false) is bool:return false
		if not Trial.current(d) or d.difficulty!=5 or d.get("street") not in range(3) or d.elite or d.foe_max!=Tune.foe_hp(Seal.ID,Seal.HP):return false
		if not d.get("stamp_in_ink",false) is bool or d.phase not in [1,2,3]:return false
	elif d.phase not in [1,2] or d.has("street") or d.has("rested") or d.has("stamp_in_ink"):return false
	if d.get("outcome") not in ["","win","lose"] or d.turn<1 or d.pturn<1:
		return false
	if d.hp<0 or d.hp>d.max_hp or d.foe_hp<0 or d.foe_hp>d.foe_max or d.energy<0 or d.seed<=0:
		return false
	if (d.hp==0)!=(d.outcome=="lose") or not Formation.restore(d):
		return false
	if d.hand.size()>Book.HAND_LIMIT or d.stamps.size()>2 or d.suits.size()!=3 or d.need<0 or d.need>d.order.size():
		return false
	for key in ["extra_turn","extra_once"]:
		if not d[key] is Array:return false
	for i in d.relics + d.used + d.extra_turn + d.extra_once:
		if i not in range(Foundation.RELICS) or (Rel.Gifts.reserved(i) and not Rel.Gifts.valid(i)):return false
		if (Rel.Gifts.valid(i) or Rel.Shore.is_gift(i)) and i not in d.relics:return false
	for value in d.stamps + d.order + d.seen:
		if value not in range(3): return false
	for n in d.suits:
		if not (n is int) or n<0: return false
	if not d.has("last_attack") or not Marks.valid(d,book) or not Reply.valid(d):return false
	for id in d.hand:
		if id!=Marks.Wet and not book.is_card(id,d.hero):return false
	for id in d.draw + d.discard + d.spent + d.gone:
		if not book.is_card(id,d.hero): return false
	if not d.get("three_this_turn",false) is bool:return false
	if d.enemy==Seal.ID and d.get("kept_suits")!=Seal.remaining(d.hand,book):return false
	if d.has("read_pages") and (d.hero!=2 or not d.read_pages is int or d.read_pages<1 or d.read_pages>d.played):return false
	if d.has("bank") and (d.hero!=1 or not d.bank is int or d.bank<1 or d.bank>24):return false
	if d.has("returned_blade") and (d.hero!=0 or not d.returned_blade is bool or not d.returned_blade):return false
	if d.has("recent_blade"):
		if not book.is_card(d.recent_blade,0) or Links.last_blade(d)=="" or d.played<=0:return false
		var blade=book.card(d.recent_blade)
		if blade.kind=="power" or blade.fx.any(func(op):return op[0]=="ex"):return false
	if not d.returning.is_empty():
		var unclaimed=d.spent.duplicate()
		var berths=0
		if d.hero==1:
			for gone in d.gone:
				if book.card(gone).fx.any(func(op):return op[0]=="stow"):berths+=1
		for id in d.returning:
			if id not in unclaimed:return false
			var face=book.card(id)
			if not face.fx.any(func(op):return op[0]=="returnhand"):
				if berths<=0 or face.cost<=0:return false
				berths-=1
			unclaimed.erase(id)
	if not (d.played_colors is Array and d.last_attack is Dictionary and d.combo_strike is bool):return false
	if d.last_attack.has("rewind") and (not d.last_attack.rewind is bool or d.enemy!=14 or not Trial.current(d)):return false
	if d.last_attack.has("second_order") and (d.last_attack.second_order!=true or d.phase!=2 or d.enemy not in [12,101] or not Trial.current(d)):return false
	for suit in d.played_colors:
		if suit not in range(3):return false
	for key in ["paid_sum","impacts","heavy_count"]:
		if not (d[key] is int) or d[key]<0:return false
	return d.plan==Foes.sequence(d,d.phase,d.pturn)

# JSON represents integers as doubles. No fractions are persisted by this engine.
func _restore(value):
	if value is float:
		return int(value)
	if value is Array:
		var items=[]
		for it in value:
			items.append(_restore(it))
		return items
	if value is Dictionary:
		var result={}
		for key in value:
			result[key]=_restore(value[key])
		return result
	return value

func _rand(n:int) -> int:
	# Park-Miller generator keeps every persisted number within exact JSON range.
	s.seed = (s.seed*48271)%2147483647
	return s.seed%n

func _shuffle():
	for i in range(s.draw.size()-1,0,-1):
		var j = _rand(i+1)
		var swap = s.draw[i]
		s.draw[i] = s.draw[j]
		s.draw[j] = swap

func _has(id:int) -> bool:
	return s.relics.has(id)

func _first(id:int) -> bool:
	if not _has(id) or s.used.has(id):
		return false
	s.used.append(id)
	return true

func _draw(count:int):
	for i in max(0,count):
		if s.hand.size()>=Book.HAND_LIMIT or s.outcome!="":
			break
		if s.draw.is_empty():
			if s.discard.is_empty():
				break
			s.draw = s.discard
			s.discard = []
			_shuffle()
			if _has(7):
				_shield(book.values.sail)
		s.hand.append(s.draw.pop_back())
		s.known_top=""

static func _opening_energy(d:Dictionary)->int:
	var bonus=Tune.relic(0,1) if 0 in d.relics and d.turn==1 else 0
	if 12 in d.relics and d.turn%3==0:bonus+=Tune.relic(12,1)
	return Tune.courier(d.hero,"energy",Foundation.BASE_ENERGY)+bonus+int(d.turn==1 and d.get("street",-1)==2)

# Display the high water mark of a settled turn. It never limits a refund or
# pays for a card. Observe whole actions, including bell and postmark procs.
func _track_energy():
	if s.enemy==Seal.ID:s.kept_suits=Seal.remaining(s.hand,book)
	s.energy_capacity=maxi(s.energy_capacity,s.energy)

func _begin():
	s.turn += 1
	Arts.reset(s)
	s.energy = _opening_energy(s)+s.future
	s.future = 0
	s.cut = 0
	s.erase("three_this_turn")
	s.erase("scorched")
	s.temp = 0
	Master.begin(s)
	s.played = 0
	s.last = -1
	s.erase("last_free")
	s.erase("recent_blade")
	s.erase("returned_blade")
	s.erase("read_pages")
	s.free = 0
	s.combo = ""
	s.combos = 0
	s.flashes = 0
	s.chimes = 0
	s.bells = 0
	s.taken = 0
	s.used_block = false
	s.first_hit = true
	s.seen = []
	s.suits = [0,0,0]
	s.scales = 0
	Foes.begin(s)
	if s.rust+s.mist>0:
		_gain(s.rust+s.mist)
	if s.turn==1 and s.get("street",-1)==0:_shield(14)
	if s.turn==2 and s.get("rested",false):_shield(10)
	if s.turn==1 and _has(6):
		_shield(book.values.shell)
	if _has(21) and (s.turn==1 or s.clean):
		_shield(Tune.relic(21,3))
	_shield(s.slow)
	s.slow = 0
	if _has(22) and Formation.armor(s,s.target)>0:
		_damage(book.values.needle,true)
	if s.delay>0:
		# Resolve the actual target after ink, thorns, guard and retargeting.
		# A delayed strike and a reflection can hit two different bodies.
		var at=s.target
		var prior=Formation.hp(s,at)
		_damage(s.delay,true)
		var loss=prior-Formation.hp(s,at)
		if loss>0 and s.turn>1:s.last_attack.deferred_hit={"index":at,"loss":loss,"down":prior==loss}
	s.delay = 0
	var path_draw=2 if s.turn==1 and s.get("street",-1)==1 else 0
	_draw(Marks.draw_quota(s,Tune.courier(s.hero,"draw",5) + (Tune.relic(15,1) if _has(15) else 0) + s.extra + path_draw))
	s.extra = 0
	PowerSet.begin(self)
	var stock=PowerSet.stock(s)
	Weave.begin(self)
	PowerSet.spent(self,stock)
	Arts.begin(self)
	Rel.begin(self)
	Marks.marked(s,book)
	Foes.update_stars(s,book)
	if s.enemy==Seal.ID:s.kept_suits=Seal.remaining(s.hand,book)
	s.energy_capacity=s.energy

func _heal(n:int):
	if s.outcome=="":
		s.hp = mini(s.max_hp,s.hp+n)

func _damage(n:int,piercing:bool=false,against:int=-1):
	if n<=0 or s.outcome!="" or Life.down(s):
		return
	var index=s.target if against<0 else against
	if Formation.hp(s,index)<=0:return
	if _count_hits:
		if s.get("weakened",0)>0:n=maxi(1,floori(n*.75))
		s.impacts+=1
		if s.combos>0:s.combo_strike=true
	var absorbed = 0 if piercing else mini(n,Formation.armor(s,index))
	var available=Life.current(s) if index==0 else Formation.hp(s,index)
	var loss=mini(n-absorbed,available)
	if _probe:_losses.append([index,absorbed+loss if index==0 and Life.reserve(s)>0 else n,absorbed,loss])
	_apply_enemy_loss(index,absorbed,loss,true)

# 敌人误伤同伴也要清掉援盾、移交目标并正常结案，但不能替玩家触发命中或破盾信物。
func _apply_enemy_loss(index:int,absorbed:int,loss:int,player_hit:bool):
	if absorbed+loss<=0:return
	if index==0:
		s.foe_block-=absorbed
		s.ward=maxi(0,s.ward-absorbed)
		s.foe_hp-=loss
	else:
		var member=s.sides[index-1]
		member.block-=absorbed
		member.hp-=loss
		if member.hp==0:member.block=0
	if player_hit and absorbed>0 and Formation.armor(s,index)==0:
		Rel.broken_guard(self)
	if index==0 and Life.down(s):
		# 击破的是一管生命。保留已经破坏的部位，不发击杀奖励，不把穿盾算作破甲。
		s.foe_block=0
		s.ward=0
		return
	if Formation.hp(s,index)>0:return
	Formation.defeat(s,book,index)
	if Formation.won(s):
		if _has(5):
			_heal(Tune.relic(5,4))
		if _has(14):
			s.bonus_gold += Tune.relic(14,5)
		Rel.win(self)
		s.outcome = "win"

func _injury(n:int):
	if n<=0 or s.outcome!="":return
	var absorbed=mini(n,s.block)
	s.block-=absorbed
	_lose_life(n-absorbed)

# 只有明写「失去生命」的牌直接付费。敌方伤害一律先扣护盾。
func _lose_life(n:int):
	if n<=0 or s.outcome!="":return
	# Only lost life can be mended. An emergency mask keeps its last point.
	var saved=s.hp
	s.hp = maxi(0,s.hp-n)
	s.taken+=saved-s.hp
	if s.hp==0:
		if _first(10):
			s.hp=1
			s.taken-=1
			_shield(Tune.relic(10,15))
		else:
			s.outcome = "lose"
			return
	if s.hp*2<=s.max_hp and _first(8):
		_heal(Tune.relic(8,8))

func _shield(n:int):
	if n<=0 or s.outcome!="":
		return
	s.block += n
	if s.hero==1 and not s.used_block:
		s.used_block = true
		_gain(Tune.courier(1,"thorn",2))

func _print_shield(n:int):
	if n>0 and not _pressed.is_empty() and _pressed[0]==Post.TIDE:
		n+=Post.value(_pressed)
		_pressed=[]
	_shield(n)

func _strike(base:int,times:int=1,piercing:bool=false):
	if base<=0 or s.outcome!="" or Life.down(s):
		return
	var repeat = s.repeat
	if _probe and _losses.is_empty():
		if repeat>0:_feedback.first_hit_bonus="这次牌击多打%d次"%repeat
		elif s.next>0:_feedback.first_hit_bonus="这次牌击首段多%d点伤害"%s.next
	s.repeat = 0
	for i in times+repeat:
		if s.outcome!="" or Life.down(s):
			return
		var n = base+s.pow+s.temp+s.next
		if not _pressed.is_empty() and _pressed[0]==Post.BLADE:
			n+=Post.value(_pressed)
			_pressed=[]
		s.next = 0
		if s.first_hit and _has(17):
			n += book.values.flag
		s.first_hit = false
		if s.open>0:
			n = floori(n*1.5)
		var main_hit=s.target==0
		_damage(n,piercing)
		if main_hit and s.foe_hp>0 and not Life.down(s) and Orders.can_parry(s):
			_injury(2)

func _gain(n:int):
	if n<=0 or s.outcome!="":
		return
	s.resource += n
	if s.hero==0:
		while s.resource>=4 and s.outcome=="":
			s.resource -= 4
			if _probe:_feedback.automatic="凑齐4锋，自动追斩"
			_flash()
	if s.hero==3:
		while s.resource>=4 and s.bells<2 and s.outcome=="":
			s.resource -= 4
			s.bells += 1
			if _probe:_feedback.automatic="凑齐4铃，自动响铃"
			_bell()
		if s.bells>=2:
			s.resource = mini(3,s.resource)

func _flash(base:int=-1):
	if s.outcome!="":
		return
	s.flashes += 1
	_damage((book.values.flash if base<0 else base)+s.speed)
	_shield(book.values.guard+s.case)
	_draw(s.inkling)
	PowerSet.follow(s)

func _bell():
	if s.outcome!="":
		return
	s.chimes += 1
	s.energy += Tune.courier(3,"refill",1)
	_draw(Tune.courier(3,"ring",1))
	_damage(s.chime)
	_shield(s.den)
	PowerSet.chime(s)

func _stamp(suit: int):
	if s.outcome!="":
		return
	s.stamps.append(suit)
	if s.stamps.size()<3:
		return
	var major = -1
	var amount = 1
	for i in 3:
		if s.stamps.count(i)>=2:
			major = i
			amount = 2 if s.stamps.count(i)==3 else 1
	var middle=s.stamps[1]
	s.stamps.clear()
	var pure = amount==2
	if pure and s.enemy==Seal.ID:s.stamp_in_ink=true
	s.combo = ["刃邮","潮邮","星邮","三色"][posmod(major,4)]
	if amount==2:
		s.combo = "纯"+s.combo
	if major>=0 and _first(3):
		s.mirror_group=s.triggers+1
		var factor=Tune.relic(3,2)
		amount *= factor
		s.combo += "×%d"%factor
	var previous_follow_up=s.combo_strike
	s.combos += 1
	s.triggers += 1
	if s.enemy==15 and (not s.has("opening_stars") or Formation.broken(s,1)):
		s.stars = maxi(0,s.stars-1)
	Orders.after_combo(s)
	Master.stamped(s,pure,major<0)
	Marks.set_complete(self,major<0)
	_pay_postmark(major,amount,pure,middle)
	# The mark discharge itself is not a follow-up hit.
	s.combo_strike=previous_follow_up

func _pay_postmark(major:int,amount:int,pure:bool,middle:int=-1):
	if _has(18) and s.combos==1:
		_draw(Tune.relic(18,1))
	# 同色邮留给下一张。三色直接合印，从未写入待揭的邮戳栏。
	if major>=0:_bind_mark(major,amount)
	if major<0:
		s.total_3colors+=1
		_seal_result=Arts.seal(self,middle)
		if _first(11):_heal(Tune.relic(11,4))
	_damage(s.combo_damage)
	s.combo_damage = 0
	Arts.combo(self,pure,major<0)
	Weave.combo(self,major)
	var old_feather=s.feather
	Rel.combo(self,major)
	if s.feather<old_feather:PowerSet.spent(self,old_feather)
	PowerSet.combo(self,pure,major<0)

func _bind_mark(major:int,amount:int):
	s.postmark=[posmod(major,4),amount]

func _when(test:String) -> bool:
	match test:
		"": return true
		"used":return s.art_used
		"early":return s.played<2
		"other":return s.last>=0 and s.last!=_printed_color
		"first": return s.played==0
		"edge": return s.last==0
		"sea": return s.last==1
		"sky": return s.last==2
		"fin": return s.stamps.size()==2
		"low": return s.hp*2<=s.max_hp
		"kill": return Formation.hp(s,s.target)*2<=Formation.cap(s,s.target)
		"late": return s.played>=2
		"hurt": return s.hurt
		"att": return Foes.attack(s)>0
		"idle": return Foes.attack(s)==0
		"crack": return s.open>0
		"foil": return Formation.armor(s,s.target)>0
		"rich": return s.resource>=2
		"heavy": return s.resource>=5
		"bare": return s.block==0
		"safe": return s.block>0
		"cross": return s.get("three_this_turn",false)
		"dry": return s.energy<=0
		"tiny": return s.hand.size()<3
	return Rhythm.matches(self,test) or Weave.when(s,test) or Couriers.when(s,test) or Harbour.when(s,test)

func _effect(code:String,n:int,suit:int):
	var stock=PowerSet.stock(s)
	var old_resource=s.resource
	match code:
		"a": _strike(n)
		"b": _print_shield(n)
		"hit": _strike(n,2)
		"multi": _strike(n,3)
		"rain": _strike(n,5)
		"pierce": _strike(n,1,true)
		"draw": _draw(n)
		"e": s.energy += n
		"open","weak","temp","pow","future","slow","hold","stay","next","repeat","speed","case","inkling","plate","rust","dock","mist","drip","chime","den","zero","swing":
			s[code] += n
		"fresh": s.extra += n
		"wait": s.delay += n
		"combo": s.combo_damage += n
		"steal": s.rage -= n
		"heal": _heal(n)
		"pay": _lose_life(n)
		"fuel": _gain(n)
		"stamp":
			for i in n:
				_stamp(suit)
		"red","swipe": _strike(s.resource*n)
		"silk","shell": _print_shield(s.resource*n)
		"spend","rage","burn":
			var value = s.resource
			s.resource = 0
			_strike(n*value)
		"sword": _strike(s.suits[0]*n)
		"flash":
			for i in n:
				_flash()
		"bash": _strike(floori(s.block/2.0))
		"slam":
			# A repeated blow is one discharge. Use the full value for all
			# its hits, then let later cards and carry-over use the remainder.
			_strike(s.block)
			s.block=mini(s.block,SHIELD_AFTER_SLAM)
		"ram":
			var value = s.block
			s.block = 0
			_strike(n*value)
		"thorn","flare": _strike(s.resource*n)
		"blot": _strike(floori(s.resource/2.0))
		"dream": _print_shield(floori(s.resource/2.0))
		"lit":
			var value = ceili(s.resource/2.0)
			s.resource -= value
			_strike(n*value)
		"dye": _gain(mini(s.resource,n))
		"frost": s.stay += n
		"run": _strike(s.played*n)
		"tail": _print_shield(s.played*n)
		"free": _strike(s.free*n)
		"full": _strike(s.hand.size()*n)
		"bag": _print_shield(s.hand.size()*n)
		"coin":
			if _rand(2)==0:
				_strike(n)
			else:
				_print_shield(n)
		"bell":
			for i in n:
				_bell()
		_:
			if PowerSet.TERMS.has(code):
				PowerSet.install(s,code,n)
			elif not Rhythm.apply(self,code,n) and not Weave.apply(self,code,n,suit) and not Couriers.apply(self,code,n,suit) and not Harbour.apply(self,code,n,suit) and not Links.apply(self,code,n,suit):
				push_error("Unknown card effect "+code)
	PowerSet.spent(self,stock,old_resource)

func _can_play(index:int) -> bool:
	return s.outcome=="" and Marks.can_touch(s,index) and hand_card(index).cost<=s.energy

func play(index:int) -> bool:
	if not _can_play(index):
		return false
	_previews.clear()
	_play(index)
	_track_energy()
	return true

func _apply_card_print(card:Dictionary,color:int,prior:Dictionary):
	_printed_color=color
	# Some bells draw a card before the second line. The printed condition
	# always refers to the card visible when the player committed the play.
	var face=Rhythm.visible(self) if s.hero==3 else {}
	if _probe:_feedback.prepare(self)
	for line in card.fx.size():
		var fx=card.fx[line]
		if fx[0]=="ex" or fx[2]=="left" or s.outcome!="":continue
		var allowed=false
		if fx[2] in ["top_paid","top_free","shown","no_show"]:
			allowed=Rhythm.top_matches(face,fx[2])
		elif not _probe or not _feedback.uncertain(fx[2]):
			allowed=_when(fx[2])
		if _probe:_feedback.before(self,fx,allowed,prior,face)
		if not allowed:continue
		if fx[0] in ["hit","multi","rain","surge","breach"] and (fx[0]!="surge" or s.cargo>=6):prior.multi=true
		if fx[0] in Rhythm.EFFECTS:
			var note=Rhythm.note(self,fx[0],fx[1],prior)
			if note!="":_card_note=note
		if fx[0] in ["recall","reel"]:
			Rhythm.return_blade(self,prior.sword_slot)
		elif fx[0]=="returnhand":
			# A reservation points at one *spent* copy. It only moves to the
			# next hand when this turn closes, never back into its own combo.
			s.returning.append(card.id)
		else:_effect(fx[0],fx[1],color)
		if _probe:_feedback.after(self,card,line)

func _play(index:int):
	var marks=s.impacts
	var scales_before=s.scales
	var prior={"down":Life.down(s),"chips":s.chips,"ink":s.resource,"sealed_before":s.art_used,"hand":s.hand.size(),"reserved":s.returning.size(),"combos":s.combos,"last":s.last,"shield":s.block,"health":Formation.health_total(s)}
	_count_hits=true
	s.last_break=""
	var card=hand_card(index)
	var id = _take(index)
	if "recall" in card.tags or "reel" in card.tags:
		prior.sword_slot=Rhythm.sword(s,book,"recall" in card.tags)
	_card_note=""
	_seal_result=""
	_seal_note=Rhythm.margin(self) if s.hero==2 else {}
	var return_color=s.get("echo_suit",-1)
	s.erase("echo_suit")
	var color = s.stance if s.hero==0 and s.stance>=0 else card.suit
	Orders.note_card(s,card,color)
	if s.stance>=0:s.stanced=true
	var before = Formation.health_total(s)
	var defense = s.block
	var lost = s.hp
	var old_flashes = s.flashes
	var old_bells = s.chimes
	s.energy -= card.cost
	s.combo = ""
	if card.cost>0 and s.swing>0:
		s.energy += s.swing
		s.swing = 0
	if card.cost>=2 and _first(19):
		s.energy += Tune.relic(19,1)
	# An exhausting finisher must count for victory rewards as well.
	var exhaust = card.kind=="power" or card.fx.any(func(fx): return fx[0]=="ex")
	if exhaust:
		s.gone.append(id)
	else:
		s.spent.append(id)
	var reserved_before=s.returning.size()
	_pressed=s.get("postmark",[])
	s.erase("postmark")
	var pending=_pressed
	var mark_effective=true
	_apply_card_print(card,color,prior)
	if not _pressed.is_empty() and s.outcome=="":
		match _pressed[0]:
			Post.STAR:
				var before_star=s.hand.size()
				_draw(Post.value(_pressed))
				mark_effective=s.hand.size()>before_star
				_pressed=[]
			Post.THREE:
				# 旧存档已经存下的回能仍兑现一次，新合印不会再生成它。
				s.energy+=Post.value(_pressed)
				_pressed=[]
	var mark_missed=not _pressed.is_empty()
	if _probe and not pending.is_empty() and not mark_missed and mark_effective:
		_feedback.mark=Post.NAME[pending[0]]+" · "+Post.label(pending)
	_pressed=[]
	PowerSet.after_text(self,card,color)
	Arts.settle_stance(self)
	if return_color>=0:Arts.chase(self,color,return_color)
	# Resolve hero abilities after text, so the pre-play resource can be spent.
	if color==0:
		if s.hero==0:
			_gain(Tune.courier(0,"blade",1))
		if s.drip>0:
			_gain(s.drip)
		if _has(2) and s.suits[0]==0 and s.played>0:
			_damage(book.values.seal)
	if color==1:
		_shield(s.plate)
		if _has(9) and s.suits[1]==0:
			_shield(book.values.umbrella)
	if color==2 and s.suits[2]==0:
		if _has(1):
			_draw(Tune.relic(1,1))
		if s.hero==2:
			_gain(book.values.ink)
	if card.cost==0:
		if s.hero==3:
			if "stash" in card.tags and s.bells<2 and s.resource+Tune.courier(3,"bead",1)>=4 and not Rhythm.visible(self).is_empty():
				_card_note="响铃先抽「%s」"%Rhythm.visible(self).name
			_gain(Tune.courier(3,"bead",1))
		if _has(13) and s.free==0:
			_damage(Tune.relic(13,4))
		_damage(s.zero)
		s.free += 1
	s.played += 1
	if s.hero==2 and Rhythm.has_margin(card):s.read_pages=s.get("read_pages",0)+1
	s.total_played += 1
	s.suits[color] += 1
	if s.hero==0 and color==0 and not exhaust and reserved_before==s.returning.size():
		s.recent_blade=id
	else:s.erase("recent_blade")
	s.last = color
	if s.hero==3:s.last_free=card.cost==0
	Foes.record_suit(s,color)
	if s.played==4 and _has(20):
		_damage(Tune.relic(20,7))
	_stamp(color)
	Rel.played(self,card,color,prior)
	_count_hits=false
	Master.played(s,id,s.impacts>marks)
	Foes.update_stars(s,book)
	if s.enemy==Seal.ID:s.kept_suits=Seal.remaining(s.hand,book)
	var surge=Foes.surge_guard(s) if s.played==4 and s.outcome=="" else 0
	s.foe_block+=surge
	var response=Reply.after_card(self,color,scales_before)
	if Life.down(s):
		if "ante" in card.tags and prior.chips>0:_card_note="用尽%d筹"%prior.chips
		elif "ram" in card.tags and prior.shield>0:_card_note="消耗%d点护盾"%prior.shield
		elif s.hero==2 and prior.ink>s.resource:_card_note="消耗%d墨"%(prior.ink-s.resource)
	var effects = [card.name]
	if Life.down(s):effects.append("首领锁血" if prior.down else "首领倒地")
	if _card_note!="":effects.append(_card_note)
	if response!="":effects.append(response)
	if not pending.is_empty():
		effects.append("邮戳未生效" if mark_missed else Post.label(pending))
	var dealt=before-Formation.health_total(s)
	if dealt>0:effects.append("伤%d"%dealt)
	if defense<s.block:
		effects.append("盾+%d"%(s.block-defense))
	if lost>s.hp:
		effects.append("失血%d"%(lost-s.hp))
	if s.flashes>old_flashes:
		effects.append("追斩")
	if s.chimes>old_bells:
		effects.append("响铃")
	if s.combo!="":
		effects.append(_seal_result if not _seal_result.is_empty() else s.combo)
	if surge>0:
		effects.append("潮甲+%d"%surge)
	s.log = " · ".join(effects)
	_log_break()
	if s.outcome=="win":
		_count_counter()

# Count the counter once, on the last player action of each completed round.
# Defeating a boss with the decisive card still counts, without an extra hit.
func _count_counter() -> String:
	if s.enemy>=100:
		return Orders.achievement(s)
	match s.plan[3]:
		"bell":
			if s.foe_block<=0 or Formation.broken(s,1):
				s.broken_bell += 1
				return "钟甲破裂"
		"wind":
			if s.seen.size()>=Formation.wind_goal(s):
				s.broken_wing += 1
				return "风翼折断"
		"mask":
			if s.need>=s.order.size():
				s.broken_mask += 1
				return "傀儡线断"
		"dial":
			if Formation.clock_met(s):
				s.on_schedule += 1
				return "正中刻度"
		"swallow":
			if s.stars==0:
				s.empty_swallow += 1
				return "星火重现"
		"dragon":
			if s.scales==0 and s.played>0:
				s.clear_scales += 1
				return "绕过逆鳞"
	return ""

func _receive_hits(dmg:int,hits:int,index:int)->Dictionary:
	var count=0
	var counter=0
	var hp_lost=false
	for i in hits:
		if dmg<=0 or s.outcome!="" or Formation.hp(s,index)<=0 or Life.down(s):break
		count+=1
		var sent=mini(s.cut,dmg)
		s.cut-=sent
		var old_taken=s.taken
		_injury(dmg-sent)
		hp_lost=hp_lost or s.taken>old_taken
		if s.outcome!="":break
		var thorns=s.resource if s.hero==1 else 0
		var reflected=ceili(sent/2.0)+thorns
		counter+=mini(reflected,Life.current(s)+s.foe_block) if index==0 and Life.reserve(s)>0 else reflected
		# Reflections always go back to the attacker, never to the cursor.
		_damage(reflected,false,index)
		_shield(s.dock)
	return {"count":count,"counter":counter,"hp_lost":hp_lost}

func _lead_status(hp_lost:bool):
	match s.plan[3]:
		"drain":
			if hp_lost:
				s.future -= 1
				s.log += " · 少1能"
		"buff":
			if Orders.can_buff(s):s.rage+=1
			else:s.log+=" · 蓄势打断"
		"bind":
			if hp_lost:
				s.extra -= 2
				s.log += " · 少抽2张"
		"wipe":
			if not s.stamps.is_empty() and not Master.keep_stamps(s):
				s.stamps.clear()
				s.log += " · 邮戳消散"
		"venom":
			if hp_lost:
				_injury(3)
				s.log += " · 中毒"
		"mask":
			if s.need<s.order.size() and not Formation.broken(s,2):
				s.future -= 1
				s.log += " · 少1能"
		"swallow": s.stars = 0
	Orders.punish(self,hp_lost)

func _enemy_action(shown:Dictionary={}):
	var initial_hp=s.hp
	var taken_before=s.taken
	var main=s.foe_hp>0 and not Life.down(s)
	var ambush=Marks.Orders.forecast(s,book)
	var wounded=false
	var rhythm=Reply.family(s)
	var answers=rhythm>=0 and Reply.active(s)
	var recovery=Reply.recover(s) if rhythm==4 else 0
	var dmg=Foes.attack(s) if main else 0
	var actions=[]
	var counter=0
	var engaged=false
	var reflected_kill=false
	var main_kind=Orders.kind(s.plan[3])
	s.log=""
	if main:
		var action=Seal.live_plan(s) if s.enemy==Seal.ID else Pace.live(s)
		if Formation.squad(s):shown[0]=dmg
		var stats=_receive_hits(dmg,action[1],0)
		wounded=stats.hp_lost
		engaged=stats.count>0
		counter=stats.counter
		reflected_kill=s.foe_hp==0
		var entry={"index":0,"id":s.enemy,"kind":main_kind,"hits":stats.count,
			"per_hit":dmg,"reflected":stats.counter,"interrupted":dmg==0 and s.plan[0]>0,
			"intent":Foes.describe(action,dmg,s.enemy)}
		s.log=entry.intent
		var budget=s.future
		var available=s.extra
		if s.outcome=="" and s.foe_hp>0 and not Life.down(s):
			_lead_status(stats.hp_lost)
			if answers:
				match rhythm:
					2:s.log+=" · 牵线锁牌"
					3:
						s.extra-=1
						s.log+=" · 回拨少抽1张"
					4:
						s.foe_hp=mini(Life.ceiling_hp(s),s.foe_hp+recovery)
						entry.healed=recovery
						entry.recipient=0
						s.log+=" · 汲潮回复%d生命"%recovery
		if s.future<budget:entry.drain=budget-s.future
		if s.extra<available:entry.bind=available-s.extra
		entry.loss=maxi(0,initial_hp-s.hp)
		entry.intent=s.log
		actions.append(entry)
	if Formation.squad(s):
		for i in range(1,s.sides.size()+1):
			if s.outcome!="":break
			if Formation.hp(s,i)<=0:continue
			var extra=Formation.resolve(self,i,shown)
			actions.append(extra)
			engaged=engaged or extra.hits>0
			counter+=extra.reflected
			if extra.reflected>0 and Formation.hp(s,i)==0:reflected_kill=true
			s.log+=(" · " if not s.log.is_empty() else "")+extra.intent
	if counter>0:s.log+=" · 反伤%d"%counter
	s.clean=engaged and s.taken==taken_before
	if s.outcome=="":
		if s.taken>0:s.log+=" · 失血%d"%s.taken
		elif engaged:s.log+=" · 无伤"
		Rel.after_attack(self)
		PowerSet.after_attack(self)
		# 倒刺钩等在敌方行动后才还击。回针自伤收官不会进入这里。
		if s.outcome=="win":reflected_kill=true
	var first=actions[0] if not actions.is_empty() else {"kind":main_kind,"hits":0,"per_hit":0,"interrupted":true}
	var winding=Pace.winds(s)
	s.last_attack={"kind":first.kind,"hits":first.hits,"per_hit":first.per_hit,
		"loss":maxi(0,initial_hp-s.hp),"reflected":counter,"ink":0,
		"interrupted":first.interrupted,"ink_kill":false,"reflected_kill":reflected_kill,
		"actions":actions}
	if not Life.down(s) and not ambush.is_empty():s.last_attack.hazard=Marks.contact(s,ambush,wounded)
	if Trial.current(s) and s.base_enemy==14:s.last_attack.rhythm=s.played
	if answers and rhythm==2 and s.outcome=="":s.last_attack.silk=true
	if winding and not Life.down(s):s.last_attack["rewind"]=true
	if first.has("hit_values"):s.last_attack.hit_values=first.hit_values.duplicate()

func ink_due()->int:
	var live_hp=Life.current(s) if s.target==0 else Formation.hp(s,s.target)
	return mini(s.resource+(3 if s.awakening==1 else 0),live_hp) if s.hero==2 and s.resource>0 and not Life.down(s) else 0

func _resolve_turn(shown:Dictionary={}):
	var ink=ink_due()
	var ink_target=s.target
	var killed=false
	if ink>0:
		_damage(ink,true)
		killed=Formation.hp(s,ink_target)==0
		if s.outcome!="":
			s.log="墨潮穿盾，敌人已倒下。"
			s.last_attack={"kind":Orders.kind(s.plan[3]),"hits":0,"per_hit":0,
				"loss":0,"reflected":0,"ink":ink,"interrupted":true,"ink_kill":true,
				"reflected_kill":false,"ink_target":ink_target,"actions":[]}
			return
	if Life.down(s):
		# 卡牌打空或墨伤先到，均不再发动旧招、挂异常或清戳。
		s.clean=false
		s.log="首领倒地，本轮不再行动。"
		s.last_attack={"kind":"guard","hits":0,"per_hit":0,"loss":0,"reflected":0,
			"interrupted":true,"reflected_kill":false,"actions":[]}
		if Trial.current(s) and s.base_enemy==14:s.last_attack.rhythm=s.played
	else:_enemy_action(shown)
	if Life.down(s):s.last_attack.fell=true
	s.last_attack.ink=ink
	s.last_attack.ink_target=ink_target
	s.last_attack.ink_kill=killed

# Only cards physically left in hand can grant their end-of-turn text.
# A paid card and a card moved to the deck all forfeit it.
func _pass_hand():
	Marks.pass_hand(s)
	for slot in s.hand.size():
		if slot==s.get("sealed",-1):continue
		var id=s.hand[slot]
		var card=book.card(id)
		for fx in card.fx:
			if fx[2]=="left":_effect(fx[0],fx[1],card.suit)
	s.discard.append_array(s.hand)
	s.hand.clear()
	s.erase("gratis")
	s.erase("sealed")
	var overflow=[]
	for id in s.returning:
		s.spent.erase(id)
		if s.hand.size()<Book.HAND_LIMIT:s.hand.append(id)
		else:overflow.push_front(id)
	if not overflow.is_empty():
		s.draw.append_array(overflow)
		s.known_top=s.draw.back()
	s.returning.clear()
	s.discard.append_array(s.spent)
	s.spent.clear()

func end_turn() -> bool:
	if s.outcome!="":
		return false
	_previews.clear()
	s.combo = ""
	var achievement = "" if Life.down(s) else _count_counter()
	s.last_break=""
	_resolve_turn()
	_track_energy()
	_log_break()
	if achievement!="":
		s.log = achievement + " · " + s.log
	if s.outcome!="":
		return true
	s.hurt = s.taken>0
	Rhythm.settle_cargo(s)
	if s.hold<=0:
		s.block=mini(s.block,maxi(s.get("keep_limit",0),Tune.relic(4,6) if _has(4) else 0))
	s.erase("keep_limit")
	if s.stay<=0:
		if s.hero==1:
			s.resource = PowerSet.faded_thorns(s)
		if s.hero==2:
			s.resource = maxi(0,s.resource-Tune.courier(2,"fade",2))
	s.stay = maxi(0,s.stay-1)
	s.hold = maxi(0,s.hold-1)
	s.open = maxi(0,s.open-1)
	s.weak = maxi(0,s.weak-1)
	if _has(23) and s.energy>0:
		s.future += Tune.relic(23,1)
	_pass_hand()
	var phase = s.phase
	_begin()
	if phase!=s.phase:
		var title=Seal.STEPS[s.phase-1] if s.enemy==Seal.ID else "第二阶段"
		s.log=book.enemy(s.enemy).name+" · "+title+(" · "+s.log if s.last_attack.get("hits",0)>0 else "")
	return true

# Project using the actual enemy sequence. This includes multi-hit counters,
# poison, ink finishing the enemy before it moves, and emergency relics.
func _project_loss() -> int:
	if s.outcome!="":
		return 0
	var old = s
	s = s.duplicate(true)
	# Capture the order as each actor starts. Prior ink, thorns or a fallen
	# partner may change it. Do not reveal truncated hits or projected HP.
	_previews[-3]={}
	_resolve_turn(_previews[-3])
	# When 16 HP on the nameplate can only stop 12, also tell the
	# inspector what happened before the shot. Never write this into a save.
	var rear=_previews[-3].get(1,{})
	if rear.has("crossfire") or rear.has("backstitch"):
		var acted=s.last_attack
		if acted.get("ink_target",-1)==0 and acted.ink>0:rear.prior_ink=acted.ink
		for hit in acted.get("actions",[]):
			if hit.index==0 and hit.reflected>0:rear.prior_thorns=hit.reflected
	var loss = maxi(0,old.hp-s.hp)
	_previews[-2]=s.last_attack.get("hazard",{}).duplicate()
	# A fatal exchange can end before a mark is applied. It never counts as a counter.
	if s.outcome=="lose":_previews[-2].ended=true
	s = old
	return loss


# 同一张牌可在各敌人之间滑动。缓存只在本次决策内有效，不改变锁定或敌方出招。
func outlook(index:int,target:int=-1)->Dictionary:
	if s.outcome!="" or index not in range(s.hand.size()):return {}
	if target<0:target=s.target
	if target>s.sides.size() or Formation.hp(s,target)<=0:return {}
	var key=100+index*4+target
	if _previews.has(key):return _previews[key]
	var card=hand_card(index)
	if not _can_play(index):
		var why=Marks.reason(s,index)
		return {"ready":false,"text":why if why!="" else "还差%d点能量"%(card.cost-s.energy)}
	var old=s
	var keep_color=_printed_color
	var keep_note=_seal_note
	var keep_result=_seal_result
	var keep_card_note=_card_note
	var old_count=_count_hits
	var old_pressed=_pressed
	s=old.duplicate(true)
	s.target=target
	_probe=true
	_feedback=Feedback.new()
	_losses=[]
	_play(index)
	var lines=PackedStringArray()
	var loss=0
	var armor=0
	var amount=0
	var spill=0
	var diverted=0
	for hit in _losses:
		if hit[0]!=target:
			spill+=hit[3]
			diverted+=hit[2]
		else:
			amount+=hit[1]
			armor+=hit[2]
			loss+=hit[3]
	if amount>0:
		lines.append("伤害%d"%amount)
		if armor>0:lines.append("抵挡%d"%armor)
		if loss==Formation.hp(old,target):lines.append("击破" if target>0 and not Formation.squad(old) else "击倒")
		elif armor>0:lines.append("扣血%d"%loss)
	if spill+diverted>0:lines.append("转火%d"%(spill+diverted))
	if s.block>old.block:lines.append("得盾%d"%(s.block-old.block))
	if s.hp>old.hp:lines.append("回复%d"%(s.hp-old.hp))
	if s.outcome=="lose":lines.append("自身倒下")
	var detail=Links.note(book,old,s,index)
	if detail!="":lines.append(detail)
	if _card_note!="":lines.append(_card_note)
	if Life.down(s):lines.append("锁血至下轮" if Life.down(old) else "首领倒地")
	if _seal_result!="":lines.append(_seal_result)
	if lines.is_empty():lines.append(card.text)
	var answer={"knockdown":Life.down(s) and not Life.down(old),"locked":Life.down(old),"card_note":_card_note if detail=="" else detail,"seal":_seal_result,"target":target,"damage":amount,"armor":armor,"loss":loss,"spill":spill+diverted,"spill_loss":spill,"text":" · ".join(lines),"shield":maxi(s.block-old.block,0)}
	answer.merge(_feedback.finish(self,old))
	_feedback=null
	s=old
	answer.subject=Rhythm.subject(self,index,card,_seal_result!="")
	_printed_color=keep_color
	_seal_result=keep_result
	_card_note=keep_card_note
	_seal_note=keep_note
	_pressed=old_pressed
	_count_hits=old_count
	_probe=false
	_losses=[]
	_previews[key]=answer
	return answer

func preview(index:int)->String:
	return preview_on(index,s.target)

func preview_on(index:int,target:int)->String:
	return str(outlook(index,target).get("text",""))

func condition_ready(index:int,target:int=-1)->bool:
	# Reuse the exact preview for this seat. Losing a preliminary whitelist
	# means newly added resource conversions no longer need a second registration.
	return outlook(index,target).get("ready",false)

func pile(which:String)->Array:
	# 只公开抽牌堆的构成，不暴露顺序。弃牌不含本轮尚未结算的牌。
	if which=="draw_pile":
		var cards=s.draw.duplicate()
		cards.sort()
		return cards
	if which=="discard_pile":return s.discard.duplicate()
	if which=="played_pile":return s.spent.duplicate()
	if which=="removed_pile":return s.gone+s.get("singed",[])
	return []

func _buffs(waiting:Array) -> Array:
	var entries = []
	if s.has("postmark"):entries.append(Post.explain(s.postmark))
	if s.get("fragile",0)>0:entries.append("易伤 · 本轮敌人每段攻击提高25%，向上取整。")
	if s.get("weakened",0)>0:entries.append("虚弱 · 本轮打牌造成的每段伤害降低25%，最低1点。反击、轮末墨伤不受影响。")
	if s.has("sealed"):entries.append("锁牌 · 「"+book.card(s.hand[s.sealed]).name+"」无法打出，留手也不生效。集齐一组邮戳解锁。")
	if Marks.Wet in s.hand:entries.append("湿信 · 这封信沾水了。三色集戳可洗去并补抽1张，留到轮末会散去。")
	if s.has("singed"):entries.append("已烧毁 · "+NextHand._titles(book,s.singed)+"。下一战归还。")
	if not s.sides.is_empty():
		if Formation.squad(s):
			entries.append("合击 · 点击敌人切换目标。消灭全队才能取胜。")
		else:
			entries.append("破坏部位能削弱首领。击倒本体立即获胜。")
		for i in range(1,s.sides.size()+1):
			var tip=Formation.support(s,i).trait if Formation.squad(s) else Formation.PARTS[s.enemy-11][i-1][2]
			entries.append(Formation.title(s,book,i)+" · "+(tip if Formation.hp(s,i)>0 else "已击破"))
		entries.append("多段伤害在击破后自动转向存活目标。反击回敬攻击者，墨伤落在结束时选中的目标。")
	match s.hero:
		0:
			entries.append("追斩 · 再蓄%d锋，造成%d伤并得%d盾。"%[4-s.resource,book.values.flash+s.speed,book.values.guard+s.case])
			if s.inkling>0:
				entries.append("追风 · 本战每次追斩抽%d张。"%s.inkling)
		1:
			entries.append("棘甲 · 每次受击反击%d伤。"%s.resource)
			if not s.used_block:
				entries.append("潜甲 · 本轮首次得盾加%d棘。"%Tune.courier(1,"thorn",2))
			if s.rust>0:
				entries.append("锈壳 · 本战每轮开始加%d棘。"%s.rust)
			if s.plate>0:
				entries.append("甲板 · 本战每出潮牌多得%d盾。"%s.plate)
			if s.dock>0:
				entries.append("锚泊 · 本战每次受击后得%d盾。"%s.dock)
		2:
			entries.append("墨潮 · 敌人行动前先受%d穿盾伤。"%(s.resource+(3 if s.awakening==1 and s.resource>0 else 0)))
			if s.suits[2]==0:
				entries.append("落墨 · 本轮首张星牌施%d墨。"%book.values.ink)
			if s.mist>0:
				entries.append("墨池 · 本战每轮开始施%d墨。"%s.mist)
			if s.drip>0:
				entries.append("滴墨 · 本战每出刃牌施%d墨。"%s.drip)
		3:
			if s.bells<2:
				entries.append("铃尾 · 再集%d铃回%d能抽%d张，本轮还可响%d次。"%[4-s.resource,Tune.courier(3,"refill",1),Tune.courier(3,"ring",1),2-s.bells])
			else:
				entries.append("铃尾 · 本轮集铃触发次数已用完。")
			if s.chime>0:
				entries.append("余音 · 本战每次响铃造成%d伤。"%s.chime)
			if s.den>0:
				entries.append("福音 · 本战每次响铃得%d盾。"%s.den)
			if s.zero>0:
				entries.append("摇钱树 · 本战每出零费牌造成%d伤。"%s.zero)
			if s.swing>0:
				entries.append("借运 · 下张付费牌返还%d能量。"%s.swing)
	if s.cut>0:
		entries.append("截击 · 本轮拦下至多%d伤并反弹一半。"%s.cut)
	if s.hold>0:
		entries.append("留盾 · 剩余护盾还能保留%d轮。"%s.hold)
	if s.stay>0:
		entries.append("凝结 · %s值还有%d轮不会衰减。"%[RESOURCE[s.hero],s.stay])
	if s.temp+s.pow>0:
		entries.append("力量 · 本轮每段牌击多%d伤。"%(s.temp+s.pow))
	if s.next>0:
		entries.append("下击 · 下一次牌击加%d伤。"%s.next)
	if s.future!=0:
		entries.append("调度 · 下轮能量%+d。"%s.future)
	if s.extra>0:
		entries.append("预备 · 下轮多抽%d张牌。"%s.extra)
	if s.slow>0:
		entries.append("后援 · 下轮获得%d盾。"%s.slow)
	if s.delay>0:
		entries.append("余响 · 下轮对敌造成%d穿盾伤。"%s.delay)
	if s.open>0:
		entries.append("破绽 · 敌人受到的牌击提高50%%，余%d轮。"%s.open)
	if s.weak>0:
		entries.append("虚弱 · 敌人基础攻击下降25%%，余%d轮。"%s.weak)
	if s.rage>0:
		entries.append("蓄势 · 本战敌人每段攻击增加%d伤。"%s.rage)
	if Foes.surge_guard(s)>0:
		entries.append("潮甲 · 每轮第4张牌结算后，敌人获得%d点临时盾。"%Foes.surge_guard(s))
	if _has(10):
		entries.append("替身面 · 本战已用尽。" if 10 in s.used else "替身面 · 还能抵消一次致命伤。")
	if _has(8):
		entries.append("熄灯盏 · 本战已用尽。" if 8 in s.used else "熄灯盏 · 半血以下的非致命伤可触发回血。")
	if s.contract!="":entries.insert(1,"契约 · "+s.contract)
	if s.talent>=0:entries.append(book.talent(s.hero,1,s.talent).name+" · "+book.talent(s.hero,1,s.talent).text)
	if s.awakening>=0:entries.append(book.talent(s.hero,2,s.awakening).name+" · "+book.talent(s.hero,2,s.awakening).text)
	if s.has("bank"):entries.append("压舱 · 敌人行动后，至多把%d点剩余护盾转成舱。"%s.bank)
	entries.append_array(Arts.buffs(s))
	entries.append_array(Weave.buffs(s))
	if not waiting.is_empty() or not s.returning.is_empty():
		var pending=NextHand.detail(book,waiting,s.returning)
		for i in range(pending.size()-1,-1,-1):entries.insert(1,pending[i])
	return entries

func view() -> Dictionary:
	var sword_slot=Rhythm.sword(s,book)
	var status = []
	var other = []
	if s.cut>0: status.append("截%d"%s.cut)
	if s.pow+s.temp>0: status.append("力%d"%(s.pow+s.temp))
	if s.hold>0: status.append("留盾%d"%s.hold)
	if s.future!=0: status.append("下轮能%+d"%s.future)
	if s.next>0: status.append("下击+%d"%s.next)
	if s.extra>0:status.append("下轮抽+%d"%s.extra)
	if s.returning:status.append("收回%d"%s.returning.size())
	if s.feather>0: status.append("羽%d"%s.feather)
	if s.hero==0 and s.played_colors.size()>=2:
		status.append("上两张 "+Rhythm.SUITS[s.played_colors[-2]]+"·"+Rhythm.SUITS[s.played_colors[-1]])
	if s.hero==2:
		if s.slow>0:status.append("下轮盾+%d"%s.slow)
		if s.delay>0:status.append("下轮穿盾%d"%s.delay)
	if s.has("bank"):status.append("压舱%d"%s.bank)
	if s.chips>0: status.append("筹%d"%s.chips)
	if s.weak>0: other.append("虚弱%d"%s.weak)
	if s.open>0: other.append("破绽%d"%s.open)
	if s.rage>0: other.append("力%d"%s.rage)
	if s.elite: other.append("精英")
	if s.played<4 and Foes.surge_guard(s)>0:
		other.append("再出%d张后+%d盾"%[4-s.played,Foes.surge_guard(s)])
	var gauge = RESOURCE[s.hero]+" "+str(s.resource)
	if s.hero==0: gauge+="/4"
	if s.hero==3: gauge+="/4"
	if s.hero==1: gauge+="  舱 %d"%s.cargo
	# 只有已经锁定的目标能改变轮末墨伤。鼠标试瞄只传给 outlook。
	var contact=Pace.at_contact(s,book)
	var dmg = Foes.attack(contact)
	var live=Seal.live_plan(s) if s.enemy==Seal.ID else Pace.live(contact)
	if s.outcome!="":
		_previews[-1]=0
	elif not _previews.has(-1):
		_previews[-1] = _project_loss()
	var shown=_previews.get(-3,{}) if s.outcome=="" else {}
	dmg=shown.get(0,dmg)
	var down=Life.down(s)
	var hazard={} if down else Marks.current(contact,book,_previews.get(-2,{}))
	var tactic=Foes.tactic(contact)
	var late=Foes.late_rule(contact)
	var hand_left=[]
	for i in s.hand.size():
		if not Marks.can_touch(s,i):continue
		if i==s.get("kindled",-1) and hazard.get("pending",false):continue
		hand_left.append(s.hand[i])
	var waiting=NextHand.pending(book,hand_left) if s.outcome=="" else []
	var result = {"hand":s.hand.duplicate(), "hero":s.hero,"hp":s.hp,"max_hp":s.max_hp,
		"block":s.block,"enemy":s.enemy,"base_enemy":s.base_enemy,"foe_hp":s.foe_hp,"foe_max":s.foe_max,
		"impacts":s.impacts,
		"last_sword":s.spent[sword_slot] if sword_slot>=0 else "","bank":s.get("bank",0),"returned_blade":s.get("returned_blade",false),
		"recent_blade":Links.last_blade(s),"returning":s.returning.duplicate(),"future":s.future,"extra":s.extra,"slow":s.slow,"delay":s.delay,
		"known_top":s.known_top if s.draw and s.draw.back()==s.known_top else "",
		"foe_block":s.foe_block,"energy":s.energy,"energy_capacity":s.energy_capacity,
		"turn":s.turn,"draw":s.draw.size(),
		"discard":s.discard.size(),"spent":s.spent.size(),"stamps":s.stamps.duplicate(),
		"postmark":s.get("postmark",[]).duplicate(),"gratis":s.get("gratis",[]).duplicate(),"echo_suit":s.get("echo_suit",-1),
		"resource":gauge,"status":" ".join(status),"foe_status":" ".join(other),
		"intent":Foes.describe(live,dmg,s.enemy),"next_intent":Foes.forecast(contact),
		"mechanic":Foes.hint(contact,book,tactic,late),"late_rule":late,"tactic":tactic,
		"counter":Foes.card_rule(contact),"order_complete":Orders.goal_hit(contact) if s.enemy>=100 and s.enemy<112 else false,"phase":s.phase,"log":s.log,
		"outcome":s.outcome,"bonus_gold":s.bonus_gold,"combo":s.combo,
		"incoming":_previews[-1],
		"combo_count":s.triggers,"plays":s.total_played,"flashes":s.flashes,"chimes":s.chimes,
		"marks":s.seen.duplicate(),"order":s.order.slice(s.need),"ticks":s.ticks,
		"played":s.played,"stars":s.stars,"scales":s.scales,"ban":Foes.forbidden(s),
		"move_name":Foes.move_name(s.plan[3],s.enemy),"pattern":s.plan[3],"hits":live[1],"per_hit":dmg,"cut":s.cut,"three_this_turn":s.get("three_this_turn",false),
		"attack_kind":Orders.kind(s.plan[3]),"mechanic_progress":Orders.progress(s),
		"next_danger":Orders.is_warning(Foes.upcoming(s)),"phase_warning":Foes.shifting(s),
		"last_attack":s.last_attack.duplicate(true),"threat":hazard,"response":Reply.notice(contact),
		"sealed":s.get("sealed",-1),"kindled":s.get("kindled",-1),
		"fragile":s.get("fragile",0),"weakened":s.get("weakened",0),
		"foe_weak":s.weak,"foe_open":s.open,"rage":s.rage,"singed_count":s.get("singed",[]).size(),
		"buffs":_buffs(waiting),"waiting":waiting,
		"stance":s.stance, "art_count":s.art_count,"art_used":s.art_used,
		"cargo":s.cargo,"dream":s.dream,"dream_age":s.dream_age,"luck":s.luck,"win_bet":s.win_bet,
		"talent":s.talent,"awakening":s.awakening}
	if s.enemy==Seal.ID:
		result.ink_colors=Seal.hits_by_colour(s)
		result.kept_suits=s.kept_suits.duplicate()
		result.pure_stamp=s.get("stamp_in_ink",false)
	if Menagerie.boss(s.enemy):
		result.life_bar=Life.readout(s)
		if down:
			result.intent="倒地"
			result.mechanic="本轮不再行动，也不再受伤。下轮起身，换上新的一管生命。"
			result.tactic={}
			result.response={}
			result.hits=0
			result.per_hit=0
			result.pattern="down"
			result.move_name="倒地"
			result.late_rule=""
			result.counter={}
			result.attack_kind="guard"
			result.mechanic_progress={}
	# 只标记已锁定目标的确定墨伤，临时瞄准不提前改变当前招式。
	var due=ink_due()
	result.ink_stop=s.target if due>0 and due>=(Life.current(s) if s.target==0 else Formation.hp(s,s.target)) else -1
	result.targets=Formation.describe(s,book,result,shown)
	result.powers=Powers.active(book,s)
	result.target=s.target
	result.wind_goal=Formation.wind_goal(s)
	result.dial_ok=Formation.clock_met(s)
	result.hammer_broken=s.enemy==11 and Formation.broken(s,1)
	result.has_squad=Formation.squad(s)
	result.last_break=s.last_break
	if not s.sides.is_empty():
		var locked=result.targets[s.target]
		if s.target!=0 and locked.kind=="ally":result.mechanic=locked.name+" · "+locked.trait
		if s.foe_hp==0 and Formation.squad(s):
			result.intent=locked.intent
			result.attack_kind=locked.attack_kind
			result.hits=locked.hits
			result.per_hit=locked.per_hit
			if locked.has("hit_values"):result.hit_values=locked.hit_values.duplicate()
	for metric in METRICS:
		result[metric] = s[metric]
	return result
