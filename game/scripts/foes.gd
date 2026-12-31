extends RefCounted
const Life=preload("res://scripts/boss_life.gd")
const Menagerie=preload("res://scripts/menagerie.gd")
const Tune=preload("res://scripts/tuning.gd")
const Pace=preload("res://scripts/keeper_pace.gd")
const Seal=preload("res://scripts/day_seal.gd")
const Trial=preload("res://scripts/sea_trials.gd")
const Master=preload("res://scripts/master_orders.gd")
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
	"impress":"压印","rubout":"涂日","sign":"落款",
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
	if s.enemy==Seal.ID or Life.down(s):return 0
	if s.foe_hp==0 or (s.enemy==16 and Formation.broken(s,2)):return 0
	if s.difficulty==0 or (s.chapter<2 and not Trial.current(s)) or not (s.elite or s.base_enemy>=11) or s.plan[3]=="bell":
		return 0
	return (12 if s.base_enemy>=11 else 8) + 4*(s.chapter-2)

# An unfinished group exposes the courier only while playing a long turn.
# Extra stamps and arts do not count as plays.
static func pursuit_rate(s:Dictionary) -> int:
	if s.enemy==Seal.ID:return 0
	if s.difficulty==0 or (s.chapter<2 and not Trial.current(s)) or (not s.elite and s.base_enemy<11):return 0
	return Trial.PURSUIT[s.difficulty]

static func pursuit(s:Dictionary) -> int:
	if s.played<=SAFE_PLAYS or s.stamps.is_empty() or s.plan[1]<=0:return 0
	var budget=mini(MAX_EXCESS,s.played-SAFE_PLAYS)*pursuit_rate(s)
	# Share the total pursuit damage between the announced hits.
	return floori(budget/float(s.plan[1]))

static func _new_stars(s:Dictionary,phase:int,step:int,held:int) -> int:
	var limit=1 if Formation.broken(s,1) else 5
	if Trial.current(s):return mini(limit,held+2)
	return mini(limit,held+(2 if phase==2 and step%3==1 else 1))

# The end-of-turn offer is reversible. Recompute from the opening count,
# never from a previous preview. Only the master reward and a broken core
# permanently release a star before the player chooses to stop.
static func stars_if_stopped(s:Dictionary,book)->int:
	if not s.has("opening_stars") or Formation.broken(s,1):return s.stars
	var ready=false
	match s.enemy:
		15:ready=s.stamps.size()==2 and s.stamps[0]!=s.stamps[1]
		108:ready=s.played>=2 and s.paid_sum>0 and s.paid_sum%2==0
		109:
			var color=Orders.beacon(s)
			for id in s.hand:
				if book.card(id).suit==color:
					ready=true
					break
	var extra=int(s.difficulty==5 and s.master.reward)
	return maxi(0,s.opening_stars-2*int(ready)-extra)

static func update_stars(s:Dictionary,book):
	if s.has("opening_stars"):s.stars=stars_if_stopped(s,book)

static func valid_stars(s:Dictionary,book)->bool:
	if not s.has("opening_stars"):return true
	if not Trial.current(s) or s.enemy not in [15,108,109]:return false
	if not s.opening_stars is int or s.opening_stars not in range(1,6) or s.stars not in range(6):return false
	if Formation.broken(s,1):return s.stars<=1
	if s.opening_stars<(3 if s.difficulty==5 else 2):return false
	return s.outcome!="" or s.stars==stars_if_stopped(s,book)

static func _song(s:Dictionary,stars:int,hits:int) -> int:
	if s.difficulty==0 or Formation.broken(s,2):return 0
	return floori(STAR_FORCE*stars/float(hits))

static func _patrol_watch(s:Dictionary)->bool:
	return s.get("hazards",false) and not s.elite and s.base_enemy<11

static func max_health(s: Dictionary) -> int:
	if s.enemy==Seal.ID:return Tune.foe_hp(Seal.ID,Seal.HP)
	var chapter_scale = 1.0 if s.base_enemy >= 11 else [1.0,1.62,2.21][s.chapter-1]
	if s.base_enemy>=13 and s.difficulty>=1:
		chapter_scale*=1.14

	var elite_scale = (1.64 if Trial.current(s) else 1.39) if s.elite else 1.0
	var hp=HP[s.base_enemy]
	if s.enemy>=100:hp=Orders.LIEGES[s.enemy-100][0]
	elif s.enemy>=17:hp=Orders.PATROLS[s.enemy-17][0]
	hp=Tune.foe_hp(s.enemy,hp)
	if _patrol_watch(s):chapter_scale*=1.08
	if s.get("tactics",false):
		if s.base_enemy>=11:chapter_scale*=1.10
		elif s.elite:chapter_scale*=1.15
		elif Menagerie.deeper(s.enemy):chapter_scale*=1.21
	return maxi(Life.count(s),roundi(hp*chapter_scale*elite_scale*Trial.health(s)))

# 战中存档保存了当前招式。旧战斗从头到尾沿用开战时的整套招，
# 不能在读档或换幕时让同一条提示突然多出伤害。
const PRIOR_GALE=[
	[[4,3,0,"flap"],[20,1,3,"sunwing"],[14,1,0,"dive"]],
	[[25,1,0,"sunwing"],[8,2,0,"flap"],[24,1,4,"sunwing"]]
]
static func fresh_orders(s:Dictionary):
	if s.enemy==102:s.order_version=90

static func sequence(s: Dictionary, phase: int, step: int) -> Array:
	if s.enemy==Seal.ID:return Seal.plan(phase,step)
	var pattern = FINALES[s.base_enemy-11] if phase==2 and s.base_enemy>=11 else PATTERNS[s.base_enemy]
	if s.enemy==102 and not s.has("order_version"):pattern=PRIOR_GALE[phase-1]
	elif s.enemy>=100:pattern=Orders.LIEGES[s.enemy-100][phase]
	elif s.enemy>=17:pattern=Orders.PATROLS[s.enemy-17][1]
	if Tune.enabled and (Tune.scanning or Tune.dirty.has("enemy/%d"%s.enemy)):
		var originals=pattern
		pattern=[]
		for j in originals.size():
			var raw=originals[j]
			if s.enemy==101 and phase==2 and Pace.enabled(s):
				# Only the first printed move is used on even steps here.
				# On odd steps the keeper takes the special swipe below.
				pattern.append(Tune.move(101,2,1,raw,Orders.NAMES[raw[3]]) if j==0 else raw)
				continue
			pattern.append(Tune.move(s.enemy,phase if s.base_enemy>=11 else 0,j,raw,NAMES.get(raw[3],Orders.NAMES.get(raw[3],"攻击"))))
	var special=Pace.sequence(s,phase,step,pattern)
	if not special.is_empty():return special
	var index=(step-1)%pattern.size()
	if s.get("patrol",false) and s.enemy in [0,1] and index<2:
		# 第三站起，盾撞和磨羽提前亮相。预告与出手共用同一套顺序。
		if index==0:return Tune.move(s.enemy,-1,0,[8,1,14,"guard"] if s.enemy==0 else [14,1,6,"buff"],"后段巡逻 · 首招")
		return pattern[0]
	return pattern[index]

static func begin(s: Dictionary):
	s.pturn += 1
	if s.enemy==Seal.ID:
		s.erase("stamp_in_ink")
	Life.enter(s)
	if s.phase==2 and Pace.armed(s):s.last_attack["second_order"]=true
	s.plan = sequence(s,s.phase,s.pturn).duplicate()
	s.foe_block = s.plan[2] + ((8 if Trial.current(s) else 4) if s.elite and s.turn==1 else 0)
	s.order = [(s.turn+1)%3]
	if s.phase==2:
		s.order.append(s.turn%3)
	s.need = 0
	s.ticks = [3,2,4][(s.pturn-1)%3] if s.phase==2 else 3
	if s.enemy==14 and s.phase==1 and Trial.current(s):s.ticks=2 if s.pturn%2 else 3
	if Pace.owed(s):s.ticks=3
	if s.base_enemy==15:
		s.stars = _new_stars(s,s.phase,s.pturn,s.stars)
	Orders.prepare(s)
	Formation.begin(s)
	Master.arrive(s)
	if s.base_enemy==15 and Trial.current(s):s.opening_stars=s.stars

static func record_suit(s: Dictionary, suit: int):
	if not s.seen.has(suit):
		s.seen.append(suit)
	if s.enemy==13 and s.need<s.order.size() and suit==s.order[s.need]:
		s.need += 1
	if s.enemy==16 and suit==forbidden(s):
		if Formation.broken(s,1) and not s.grace:s.grace=true
		else:s.scales += 1

static func forbidden(s: Dictionary) -> int:
	return -1 if Life.down(s) else Orders.ban(s)

static func amount(s: Dictionary, raw: int, hits: int, plus: int=0, weakness: int=-1) -> int:
	if raw<=0:
		return 0
	var chapter_scale = 1.0 if s.base_enemy>=11 else [1.0,1.33,1.68][s.chapter-1]
	var damage_by_rank=Trial.strike(s.difficulty,s.chapter,s.get("old_course",false),Trial.current(s))

	var scale = chapter_scale * damage_by_rank * (1.30 if s.elite else 1.0)
	if s.get("tactics",false):
		if s.elite:scale*=1.08
		elif s.base_enemy>=11:scale*=1.05
		elif Menagerie.deeper(s.enemy):scale*=Trial.OFFSHORE_STRIKE[clampi(s.chapter-1,0,2)]
	var calm = 9 if s.base_enemy>=11 else 6
	if s.base_enemy>=15 and s.difficulty>0:calm=4
	var growth=2.
	if s.get("hazards",false):
		if _patrol_watch(s):
			scale*=1.04
			calm=3
		elif s.elite:calm=4
		else:calm=mini(calm,5)
		growth=4. if s.base_enemy>=11 else 3.
	var tide = maxi(0, s.turn+plus-calm)
	var impact = roundi(raw*scale) + s.rage + int(ceil(tide*growth/max(1,hits)))
	var weak_turns = s.weak if weakness<0 else weakness
	if weak_turns>0:
		impact = floori(impact*0.75)
	return maxi(1,impact)

# 精英的危招随航程加压。先按原本的段数分摊，再结算截击。
# 避免三段攻击重复加成，或打断招式后凭空冒出一段伤害。
# -1 表示当前没有这项威胁，0 表示玩家已经避开。
static func elite_force(s:Dictionary)->int:
	return Trial.elite_force(s)

# 对照只移除当前招式的条件加伤，队形、易伤、虚弱和难度仍按同一顺序计算。
static func attack(s: Dictionary,answered:bool=false) -> int:
	if Life.down(s):return 0
	if s.enemy==Seal.ID:return Seal.per_hit(s)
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
	# Missed counters on the lightest patrols cost more after the first
	# two berths. A successful interrupt still cancels every hit.
	if s.get("hazards",false):
		match s.enemy:
			1,19:
				if s.plan[3]=="dive":raw+=3
			18:
				if s.plan[3]=="steal" and s.energy>0:raw+=3
			28:
				if s.plan[3]=="cinder" and Orders.prior(s)!=2:raw+=3
			29:
				if s.plan[3]=="flame":raw+=2
			11,12:
				if s.plan[3] in ["bell","wind"]:raw+=3
	var total=maxi(0,amount(s,raw,s.plan[1])+offset)
	if not answered:total=Orders.tweak(s,total)
	if total>0:total+=pursuit(s)
	total=Formation.main_attack(s,total,s.plan[3])
	if total>0 and not answered:total+=maxi(0,elite_force(s))
	if total>0 and Trial.exposure(s)>0:
		total+=floori(Trial.charge(s)/float(maxi(1,s.plan[1])))
	total=Master.attack(s,total)
	return ceili(total*1.25) if s.get("fragile",0)>0 else total

static func move_name(tag:String,enemy:int=-1)->String:
	if enemy==9:
		if tag=="claw":return NAMES.sword
		if tag=="smash":return "重斩"
	return NAMES.get(tag,Orders.NAMES.get(tag,"攻击"))

static func describe(plan:Array,dmg:int,enemy:int=-1) -> String:
	if dmg==0:
		return "蓄势" if plan[0]==0 else "已打断"
	var label=move_name(plan[3],enemy)
	return label+" "+str(dmg)+("×"+str(plan[1]) if plan[1]>1 else "")

static func shifting(s:Dictionary)->bool:
	return Life.down(s)

static func upcoming(s:Dictionary)->Array:
	var shifts=shifting(s)
	return sequence(s,s.phase+int(shifts),1 if shifts else s.pturn+1)

static func forecast(s: Dictionary) -> String:
	if Formation.squad(s) and s.foe_hp==0:return "搭档继续行动"
	if s.outcome!="":return "本场已结束"
	if s.enemy==Seal.ID:return Seal.forecast(s)
	# 轮末反击、墨伤仍可能换幕，报出下招条件，不推算下一手造成的伤害。
	var shifts=shifting(s)
	var phase=2 if shifts else s.phase
	var step=1 if shifts else s.pturn+1
	var a=sequence(s,phase,step)
	if a[3]=="bell" and Formation.broken(s,1):return "钟槌已毁"
	var label=move_name(a[3],s.enemy)
	if shifts:label="换幕后 · "+label
	elif s.base_enemy>=11 and phase==1:label="若未换幕 · "+label
	var note=""
	if s.base_enemy==15:
		var held=0 if shifts or s.plan[3] in ["swallow","eclipse","lullaby"] else s.stars
		var stars=Master.stars(s,_new_stars(s,phase,step,held))
		# Carried stamps are visible. The next hand's colors are not.
		if s.has("opening_stars") and s.enemy==109:
			note="发牌前%d星，留%s牌放2星"%[stars,SUITS[2 if phase==1 else (s.turn+2)%3]]
		else:
			if s.has("opening_stars") and s.enemy==15 and not Formation.broken(s,1) and s.stamps.size()==2 and s.stamps[0]!=s.stamps[1]:
				stars=maxi(0,stars-2)
			note="现在收手预计%d星"%stars
	elif a[3]=="dial" and Trial.current(s):
		note="出%d张"%([3,2,4][(step-1)%3] if phase==2 else (2 if step%2 else 3))
	elif a[3]=="mask":
		if not Formation.broken(s,1) or not Formation.broken(s,2):
			note="面具"+SUITS[(s.turn+2)%3]
			if phase==2 and not Formation.broken(s,2):note+="、"+SUITS[(s.turn+1)%3]
	else:
		note=Orders.next_condition(s,a[3],phase,step)
	note=Pace.forecast(s,phase,step,a,note)
	return label+(" · "+note if not note.is_empty() else "")+("*" if Orders.is_warning(a) else "")

# 与结算同源。顺序固定为代价、应对和进度，护盾只能挡伤害的地方不写成免招。
static func tactic(s:Dictionary)->Dictionary:
	var rule=Orders.assessment(s)
	if rule.is_empty():return {}
	var count=maxi(1,s.plan[1])
	var charge=maxi(0,elite_force(s)) if s.enemy in range(30,48) else rule.extra
	var result=""
	if rule.interrupt:
		result="已打断整招" if rule.met else "满足条件可打断整招"
	elif rule.met:
		result="已免去加伤，仍会攻击"
	else:
		result=("每段已加%d伤" if count>1 else "已加%d伤")%charge
	if rule.tail!="" and not rule.met:result+="，"+rule.tail
	var note=Orders.reply_progress(s)
	return {"met":rule.met,"interrupt":rule.interrupt,"effect":result+"。","rule":rule.rule,
		"tail":rule.tail,"extra":charge,"reduced":0 if rule.interrupt or rule.met else attack(s,true),
		"progress":note,"text":result+"\n"+rule.rule+("（"+note+"）" if note!="" else "")}

static func hint(s: Dictionary, book,reply_override=null,late_override=null) -> String:
	if s.enemy==Seal.ID:return Seal.hint(s)
	var reply=tactic(s) if reply_override==null else reply_override
	var text=Pace.hint(s,_counter(s,book)) if reply.is_empty() else reply.text
	var force=elite_force(s) if reply.is_empty() else -1
	if force>0:
		text+=("每段" if s.plan[1]>1 else "")+"已加%d伤。"%force
	elif force==0:text+="已免额外6伤。"
	if Trial.current(s) and s.base_enemy>=11:
		if s.enemy==110:
			text+="至少出%d张，不连出同色牌，合印或以%s牌收尾。"%[s.phase,SUITS[Orders.thread(s)]]
		elif s.base_enemy==16 and not Formation.broken(s,2):
			if s.phase==2:text+="本轮已出%d种花色。"%s.seen.size() if s.seen.size()>=2 else "本轮至少打出2种花色，还差%d种。"%(2-s.seen.size())
			elif s.enemy==111:text+="至少出一张。"
		if Trial.exposure(s)>0 and s.base_enemy!=15 and s.plan[3] not in ["mask","bell","wind","shear","sunwing","hymn","hush"]:
			var per_hit=floori(Trial.charge(s)/float(maxi(1,s.plan[1])))
			text+=("每段" if s.plan[1]>1 else "")+"已加%d伤。"%per_hit
	return text+(late_rule(s) if late_override==null else late_override)

# 牌面上拆招前后的数值均从同一结算函数读取。只改条件本身，不替玩家打牌。
static func card_rule(s:Dictionary)->Dictionary:
	if not Trial.current(s) or s.enemy==Seal.ID or s.foe_hp<=0 or Life.down(s):return {}
	var tag=s.plan[3]
	var other=s.duplicate()
	match tag:
		"mask":
			other.need=s.order.size()
			return {"reduced":attack(other),"aligned":s.need>=s.order.size(),"red":not Formation.broken(s,1),"blue":not Formation.broken(s,2)}
		"dial":
			other.played=s.ticks
			return {"reduced":attack(other),"safe":Formation.clock_met(s),"hand":Formation.broken(s,2),
				"pendulum":Formation.broken(s,1),"owed":Pace.owed(s)}
		"guard":
			if s.enemy not in [0,10]:return {}
			other.foe_block=0
			return {"reduced":attack(other),"intact":s.foe_block>0,"metered":s.get("patrol",false)}
		"buff":
			return {"gain":Orders.can_buff(s),"later":s.get("patrol",false),"master":s.difficulty==5}
		"dragon":
			return {"sheltered":Formation.broken(s,2),"free":Formation.broken(s,1) and not s.get("grace",false),
				"penalty":Trial.charge(s)}
		"ember","blizzard":
			return {"suit":SUITS[Orders.ban(s) if tag=="ember" else Orders.thread(s)],"base":s.phase,"met":Trial.exposure(s)==0}
		"twins","stitch","sand","trial":
			# 只满足这一招的条件，不追加牌击、追击或任何人物收益。
			match tag:
				"twins":
					other.played=maxi(s.played,s.phase+1)
					other.last=0 if s.turn%2==1 else 1
					other.played_colors=[0,other.last]
				"stitch":
					other.need=1
					other.seen=[Orders.thread(s)]
				"sand":other.paid_sum=s.ticks
				"trial":
					other.played=maxi(1,s.played)
					other.energy=s.ticks
			return {"energy":s.paid_sum,"suit":SUITS[Orders.thread(s)],"reduced":attack(other)}
		"steal":
			other.energy=0
			return {"reduced":attack(other)}
	return {}

static func late_rule(s:Dictionary)->String:
	if s.enemy==Seal.ID:return ""
	var text=""
	var rate=pursuit_rate(s)
	if rate>0 and s.played>=SAFE_PLAYS-1 and s.foe_hp>0:
		text+="\n第%d张起，每张使敌人最多加%d攻，上限%d。用完邮戳可免。"%[SAFE_PLAYS+1,rate,MAX_EXCESS*rate]
	return text+Master.hint(s)

# 星海每颗星的加攻都已计入当轮意图。只有星骨鲸可破胃骨。
static func _star_counter(s:Dictionary)->String:
	var release="每集齐3枚邮戳，移除1颗星。"
	if s.has("opening_stars"):
		match s.enemy:
			15:release="星核已破，每集齐3枚邮戳，移除1颗星。" if Formation.broken(s,1) else "回合结束时留2枚异色邮戳，移除2颗星。"
			108:release="至少出2张牌，合计花2、4、6…点能量，移除2颗星。已花%d点。"%s.paid_sum
			109:release="回合结束时手中至少留1张%s牌，移除2颗星。"%SUITS[Orders.beacon(s)]
	elif s.enemy==108:release="每花2点能量，移除1颗星。已花%d点。"%s.paid_sum
	elif s.enemy==109:release="每出1张%s牌，移除1颗星。"%SUITS[Orders.beacon(s)]
	var text="目前剩%d颗星。"%s.stars+release
	var song=s.plan[3]=="star"
	if Formation.broken(s,2):
		return text+("胃骨已破，鲸歌每次少造成3点伤害，星不再增加伤害。" if song else "每颗星增加2点伤害。清空所有星可打断吞星。")
	var per_star=floori(float(STAR_FORCE+Trial.STAR_CHARGE)/s.plan[1]) if song else 5+Trial.STAR_CHARGE
	text+="每颗星让%s伤害增加%d点。"%["每次" if s.plan[1]>1 else "",per_star]
	if not song:text+="清空所有星可打断"+NAMES.get(s.plan[3],Orders.NAMES.get(s.plan[3],""))+"。"
	return text

static func _counter(s: Dictionary, book) -> String:
	var custom=Master.signature(s)
	if not custom.is_empty():return custom
	if s.enemy==9 and s.plan[3]=="smash":
		if s.suits[1]>0:return "已打出潮牌，重斩伤害降低。"
		var after=s.duplicate()
		after.suits=s.suits.duplicate()
		after.suits[1]=1
		return "打出1张潮牌，重斩伤害降至%d点。"%attack(after)
	if s.base_enemy==15 and Trial.current(s):return _star_counter(s)
	if s.plan[3]=="star" and _song(s,1,s.plan[1])>0:
		var method="集齐三戳放出1星。"
		if s.enemy==108:method="每满2费放出1星，已出%d费。"%s.paid_sum
		if s.enemy==109:method="每张%s牌放出1星。"%SUITS[Orders.beacon(s)]
		return "胃中%d星，每星每段+%d攻。"%[s.stars,_song(s,1,s.plan[1])]+method
	var targeted=Orders.counter_text(s)
	if targeted!="":return targeted
	if s.base_enemy<11:
		if s.get("tactics",false):
			match s.plan[3]:
				"parry":return "本轮每次用牌击中它，你受2点反伤。护盾可挡。"
				"venom":return "若这招使你失血，再受到3点毒伤。"
				"drain":return "若这招使你失血，下轮少1点能量。"
				"bind":return "若这招使你失血，下轮少抽2张。"
				"wipe":return "清空剩余邮戳。集满3枚触发的效果会保留。"
				"buff":return "行动后，敌人获得1点力量。" if Orders.can_buff(s) else "敌人这轮无法获得力量。"
			return "护盾可抵挡伤害。" if s.plan[0]>0 else "本轮不攻击。"
		if s.enemy>=17:
			var label=Orders.NAMES.get(upcoming(s)[3],"")
			return "下轮出「"+label+"」。"+book.enemy(s.enemy).trait if label!="" else book.enemy(s.enemy).trait
		match s.plan[3]:
			"bind": return "封线若使你失血，下轮少抽2张。"
			"drain": return "麻痹若使你失血，下轮少1能。"
			"parry": return "出牌攻击时，每段反弹2伤。"
			"venom": return "毒牙若使你失血，追加3点毒伤，护盾可挡。"
			"wipe": return "抹印会清空残戳，集齐三戳可避开。"
		return book.enemy(s.enemy).trait
	match s.base_enemy:
		11:
			if Formation.broken(s,1) and s.plan[3]=="bell":return "钟槌已毁，钟鸣无法发动。"
			if s.plan[3]=="bell":
				return "钟甲已破，钟鸣已打断。" if s.foe_block<=0 else "击破剩余%d点钟甲可打断钟鸣。"%s.foe_block
			return "护盾可抵挡伤害。"
		12:
			if s.plan[3]=="wind":
				var goal=Formation.wind_goal(s)
				return "花色已齐，俯冲已打断。" if s.seen.size()>=goal else "本轮打出%d种花色可打断俯冲，已有%d种。"%[goal,s.seen.size()]
			return "护盾可抵挡伤害。"
		13:
			if s.need>=s.order.size():
				return "面具已对齐，操丝不加攻，下轮不少能。"
			var required = []
			for i in range(s.need,s.order.size()):
				required.append(SUITS[s.order[i]])
			if Formation.broken(s,1) and Formation.broken(s,2):return "两副面具已破。按%s出牌仍可完成断线委托。"%("、".join(required))
			if Formation.broken(s,1):return "操丝不再加攻。依次打出%s，否则下轮少1能。"%("、".join(required))
			if Formation.broken(s,2):return "下轮不少能。依次打出%s可免敌人加攻。"%("、".join(required))
			return "依次打出%s牌，降低伤害，避免下轮少1点能量。"%"、".join(required)
		14:
			if Formation.broken(s,2) or Formation.broken(s,1):
				var range_tip="%d至%d张"%[s.ticks-1,s.ticks+1] if Formation.broken(s,2) else "%d张"%s.ticks
				return "出%s减10攻，%s。已出%d张。"%[range_tip,"多出不加攻" if Formation.broken(s,1) else "每超一张加5攻",s.played]
			return "恰好出%d张减10攻，每超一张加5攻。已出%d张。"%[s.ticks,s.played]
		15:
			return "胃中%d星，每次集戳放出1星。%s"%[s.stars,("吞星时每星加2攻。" if Formation.broken(s,2) else "吞星时每星加5攻。")+("清空可打断。" if s.plan[3]=="swallow" else "")]
		16:
			var price=3 if Formation.broken(s,2) else (5 if s.phase==1 else 7)
			var free="首张已免，" if s.get("grace",false) else "首张免，"
			return "逆鳞为%s，%s每次加%d攻。已触%d次。"%[SUITS[forbidden(s)],free if Formation.broken(s,1) else "",price,s.scales]
	return ""
