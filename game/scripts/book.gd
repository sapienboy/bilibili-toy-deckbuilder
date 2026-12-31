extends RefCounted
const Tune=preload("res://scripts/tuning.gd")
## Single source of truth for static gameplay data. Treat returned entries as read-only.
const CardSet = preload("res://scripts/mail_cards.gd")
const ThreadCards = preload("res://scripts/thread_cards.gd")
const Menagerie = preload("res://scripts/menagerie.gd")
const Orders = preload("res://scripts/enemy_orders.gd")
const Foundation=preload("res://scripts/foundation.gd")
const HAND_LIMIT=Foundation.HAND_LIMIT
const HEROES = [
	["阿翎", "追风信使", "每打出一张刃牌获得1锋。每满4锋自动追斩，造成7点伤害并获得2点护盾。", "阿翎御风，一炷香能跑八百里。唯独路过一间塌了的灶房，她总要下来走几步，怕听漏了娘喊她。", 68],
	["钟伯", "沉舟船长", "每轮首次获得护盾时增加2棘。每次受击反弹等同棘值的伤害。轮末棘减半。", "钟伯的舵上刻着十七个名字。起锚前他挨个儿点名，雾里挨个儿答“到”。点到第十八个，他收了声。", 74],
	["砚璃", "守潮巫女", "每轮首张星牌增加2墨。敌人行动前，对当前目标造成等同墨值的穿盾伤害。轮末减少2墨。", "砚璃张开水母伞，一城孩子就能睡个好觉。她自己也有只收梦的小瓶。从七岁那天起，瓶里空空。", 64],
	["橘九", "铃尾邮差", "每轮开始看牌顶。打出零费牌获得1铃。每满4铃自动响铃，恢复1点能量并抽1张牌。每轮最多自动响铃2次。", "橘九给育婴堂送信，只收鱼干。一天，最末那扇窗里探出个脑袋。“我也想收封信。”打那起，猫学会了写字。", 57]
]
const ARTS = [
	["燕返","立即追斩。下一张牌和第二枚戳同色，再追斩一次。"],
	["回澜炮","最多将4舱转成护盾，再按当前护盾值开炮，最多12伤。"],
	["拓梦","立刻抄一次最左的留手效果。没有留手牌就按墨量打穿盾伤害，最多6伤。"],
	["顺爪","抽1张，本轮免费。抽到原本就零费的牌，额外得2筹。"]
]
const TALENTS = [
	[
		[["回燕","燕返时，获得1锋。"],["留白","燕返时，获得3点护盾。"]],
		[["烈羽","每次纯色集戳，追斩1次。"],["虹桥","每轮首次三色合印，抽2张牌。"]]
	],[
		[["先遣艇","每场战斗开始时，装入6舱。"],["沉铁棘","回澜炮后，获得2棘。"]],
		[["双膛炮","回澜炮后，收回消耗舱数的一半，向下取整。"],["救生艇","回澜炮每消耗1舱，额外获得1点护盾。"]]
	],[
		[["眠潮","拓梦后，获得3点护盾。"],["夜长","回合开始时若没有墨，获得1墨。"]],
		[["余梦","拓梦后，获得1墨。"],["无尽夜","轮末有墨时，额外造成3点穿盾伤害。"]]
	],[
		[["轻爪","顺爪抽到原本零费的牌，再抽1张牌。"],["小本生意","每场战斗开始时，获得2铃。"]],
		[["九命账房","顺爪抽到付费牌，下轮多抽1张牌。"],["连庄","顺爪抽到原本零费的牌，响铃1次。"]]
	]
]
const RELICS = [
	["逆风羽", "每战首轮多1点能量。"],
	["海墨瓶", "每轮打出首张星牌时，多抽1张牌。"],
	["朱砂印", "每轮先出潮牌或星牌，首张刃牌追加3点伤害。"],
	["双照镜", "每战首次集齐含同色戳的一组时，下张牌的邮戳效果翻倍。"],
	["不沉舵", "每轮结束时，最多保留6点护盾到下轮。"],
	["返潮螺", "每场战斗获胜后，回复4点生命。"],
	["玉背龟", "每战首轮获得10点护盾。"],
	["瓶中帆", "每次将弃牌洗回牌堆时，获得3点护盾。"],
	["熄灯盏", "失血后若仍存活且生命不超过一半，回复8点生命。每战一次。"],
	["水母伞", "每轮打出首张潮牌时，额外获得3点护盾。"],
	["替身面", "每战首次受到致命伤时，保留1点生命并获得15点护盾。"],
	["月白珠", "每战首次触发三色集戳时，回复4点生命。"],
	["报时鸟", "每战第3、6、9轮等，每隔3轮多1点能量。"],
	["银鱼骨", "每轮打出首张零费牌时，对当前目标追加4点伤害。"],
	["招财爪", "每场战斗获胜后，多得5枚邮贝。"],
	["无字笺", "每轮多抽1张牌。手牌上限仍为10张。"],
	["锈红鱼钩", "开战时使敌人陷入破绽1轮。期间牌击伤害提高一半。"],
	["旧航旗", "每轮第一次牌击多造成3点伤害。"],
	["星屑沙漏", "每轮首次集齐三枚邮戳时，抽1张牌。"],
	["折纸灯船", "每战首次打出费用至少为2的牌时，返还1点能量。"],
	["笼中萤", "每轮打出第4张牌时，对当前目标造成7点伤害。"],
	["黄铜哨", "首轮获得3点护盾。无伤接下敌人攻击后，下轮再得3点护盾。"],
	["海底针", "每轮开始时，若当前目标有护盾，对它造成4点穿盾伤害。"],
	["远洋邮袋", "结束回合时若有剩余能量，下轮多1点能量。"]
]
const ENEMIES = [
	["信箱蟹", "它把信箱当盾使。赶在盾撞前破盾，免去额外伤害。"],
	["纸鹤", "趁它收翼磨羽时打出星牌，阻止加攻。"],
	["螺甲武士", "斩击轮以刃格剑。打出刃牌可抵消2点额外攻击。"],
	["灯水母", "麻痹光伤到生命，下轮少1能量。"],
	["机械剑鱼", "它蓄势时，单张至少2费的牌可卸去磨刃。"],
	["提线人", "蓄势时击破它的盾可阻止加攻。封线伤到生命，下轮少抽牌。"],
	["星鳐", "抹印时带走没集齐的邮戳。"],
	["海蛇", "毒牙伤到生命时会追加3点毒伤。"],
	["狐面剑客", "刀阵架起时，每段牌击都会招来反击。"],
	["海盗猴", "三连斩后使出重斩。重斩这轮打出潮牌，可以减轻伤害。"],
	["齿轮虫", "盾撞时击破轮甲，阻止敌人持续加攻。"],
	["铜钟蟹神", "重锤敲响前击碎钟甲，阻止巨浪。"],
	["金翼鸟王", "用不同邮戳斩断风翼，打落俯冲中的鸟王。"],
	["戏偶女王", "跟随面具指定的邮戳扯断傀儡线。"],
	["钟表巨人", "在指定张数停手，迟一步就会使摆锤过载。"],
	["星骨鲸", "留两枚异色戳，或先打破星核。"],
	["天海龙", "避开被封印的花色，否则会唤醒逆鳞。"]
]
static var _catalog:Dictionary={}
var _cards:Dictionary
# Keep passive triggers, help and the actual impacts on a single scale.
var values={"flash":7,"guard":2,"ink":2,"guess":5,
	"flag":3,"hook":1,"needle":4,"umbrella":3,"seal":3,"sail":3,"shell":10,"tripod":5}

func _init():
	if Tune.enabled:
		for key in ["flash","guard"]:values[key]=Tune.courier(0,key,values[key])
		values.ink=Tune.courier(2,"ink",values.ink)
		values.guess=Tune.courier(3,"guess",values.guess)
		var linked={"seal":2,"shell":6,"sail":7,"umbrella":9,"hook":16,"flag":17,"needle":22,"tripod":35}
		for key in linked:values[key]=Tune.relic(linked[key],values[key])
	if _catalog.is_empty():_catalog=CardSet.build()
	_cards=_catalog

func hero(i: int) -> Dictionary:
	var h = HEROES[i]
	return Tune.hero(i,{"name":h[0], "title":h[1], "passive":h[2], "lore":h[3], "hp":h[4]})

func art(hero_index:int) -> Dictionary:
	var entry=ARTS[hero_index]
	var words=entry[1]
	if Tune.enabled:
		match hero_index:
			0:words+=" 第二剑的基础伤害为%d。"%Tune.courier(0,"sword",7)
			1:words=words.replace("12伤","%d伤"%Tune.courier(1,"cannon",12))
			2:words=words.replace("6伤","%d伤"%Tune.courier(2,"splash",6))
			3:words=words.replace("2筹","%d筹"%Tune.courier(3,"flip",2))
	return {"name":entry[0], "text":words}

func talent(hero_index:int, tier:int, index:int) -> Dictionary:
	if hero_index not in range(4) or tier not in [1,2] or index not in [0,1]:
		return {"name":"","text":""}
	var entry=TALENTS[hero_index][tier-1][index]
	var words=entry[1]
	return {"name":entry[0], "text":words}

func relic(i: int) -> Dictionary:
	if i>=24:
		return preload("res://scripts/reliquary.gd").item(i)
	var r = RELICS[i]
	return preload("res://scripts/relic_qualities.gd").entry(i,r)

func enemy(i: int) -> Dictionary:
	var e = ENEMIES[i] if i in range(17) else Menagerie.entry(i)
	var tips=Orders.details(i) if is_boss(i) else ["","",e[1]]
	if i in range(11):tips[0]=["信箱盾撞","纸翼蓄势","甲锋","麻痹","磨刃","提线","抹印","毒牙","反击","重斩","轮甲"][i]
	if i in range(17,48):tips[0]=Orders.NAMES[Orders.PATROLS[i-17][1][0][3]]
	return {"name":e[0],"trait":e[1],"skill":tips[0],"phase2":tips[1],"counter":tips[2]}

func is_boss(id:int) -> bool:
	return Menagerie.boss(id)

func chapter_boss(id:int) -> int:
	return Menagerie.base(id) if Menagerie.boss(id) else -1

func enemy_ids() -> Array:
	return range(48)+range(100,112)

func boss_pool(map_id:int) -> Array:
	return Menagerie.guardians(map_id)

func foe_pool(map_id:int) -> Array:
	return Menagerie.patrols(map_id)

func elite_pool(map_id:int) -> Array:
	return Menagerie.elites(map_id)

func appearance(id:int) -> int:
	return Menagerie.base(id)

func ids(i: int) -> Array:
	var out = []
	for n in Foundation.BASE_SET:
		out.append("%d_%02d" % [i,n])
	return out

func collection_ids(hero_index:int) -> Array:
	var out=ids(hero_index)
	for i in range(Foundation.BASE_SET,Foundation.COLLECTION_SIZE):out.append("%d_%02d"%[hero_index,i])
	return out

func reward_ids(hero_index:int,unlocks:Dictionary={}) -> Array:
	var out=ids(hero_index)
	for zone in unlocks.get("seas",[]):
		if int(zone) in range(Foundation.FIRST_CLEAR_PAIRS):
			for i in 2:
				var id="%d_%02d"%[hero_index,Foundation.BASE_SET+2*int(zone)+i]
				if not out.has(id):out.append(id)
	for i in range(Foundation.BONUS_END,Foundation.COLLECTION_SIZE):out.append("%d_%02d"%[hero_index,i])
	return out

func starter(i: int) -> Array:
	var out = []
	var list = [
		[0,0,0,1,1,1,2,2,3,3], # 阿翎，攻防之间收剑折返
		[0,0,1,1,1,2,2,3,3,3], # 钟伯，护盾既能撞击也能压舱
		[0,0,0,1,1,2,2,2,3,3], # 砚璃，刺墨与点梦各有三张可留
		[0,0,1,1,1,2,2,2,3,3], # 橘九，藏牌、叫价，等合印掀开
	][i]
	for n in list:
		out.append("%d_%02d" % [i,n])
	return out

# Wet letters occupy a hand position only. They never enter the catalogue.
const SOAKED={"id":"wet","name":"湿信","kind":"status","text":"不能打出。三色集戳洗去，补抽1张。轮末散去。","suit":-1,"cost":99,"rank":0,"hero":-1,"art":-1,"grants":[],"fx":[],"passive":""}
func card(id: String) -> Dictionary:
	if id=="wet":return SOAKED
	return _cards[id]

func thread_card(hero:int,thread:int)->String:
	return ThreadCards.key(hero,thread)

func is_thread_card(id:Variant)->bool:
	return ThreadCards.valid(id)

func is_card(id: Variant, hero_index: int) -> bool:
	return id is String and _cards.has(id) and _cards[id].hero==hero_index
