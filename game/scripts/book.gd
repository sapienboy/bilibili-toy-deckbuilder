extends RefCounted
## Single source of truth for static gameplay data. Treat returned entries as read-only.
const CardSet = preload("res://scripts/mail_cards.gd")
const Menagerie = preload("res://scripts/menagerie.gd")
const Orders = preload("res://scripts/enemy_orders.gd")
const Foundation=preload("res://scripts/foundation.gd")
const HAND_LIMIT=Foundation.HAND_LIMIT
const HEROES = [
	["阿翎", "追风信使", "每打出一张刃牌蓄1锋。每满4锋，追斩10伤并得3盾。", "阿翎御风，一炷香能跑八百里。唯独路过一间塌了的灶房，她总要下来走几步，怕听漏了娘喊她。", 68],
	["钟伯", "沉舟船长", "每轮首次得盾加2棘。每段受击按棘值反伤，轮末棘减半。", "钟伯的舵上刻着十七个名字。起锚前他挨个儿点名，雾里挨个儿答“到”。点到第十八个，他收了声。", 74],
	["砚璃", "守潮巫女", "每轮首张星牌施3墨。敌人行动前，目标按墨值受穿盾伤。轮末墨减2。", "砚璃张开水母伞，一城孩子就能睡个好觉。她自己也有只收梦的小瓶。从七岁那天起，瓶里空空。", 64],
	["橘九", "铃尾邮差", "打出零费牌得1铃。每4铃自动响铃，回1能抽1张。每轮至多自动响两次。", "橘九给育婴堂送信，只收鱼干。一天，最末那扇窗里探出个脑袋。“我也想收封信。”打那起，猫学会了写字。", 57]
]
const ARTS = [
	["换锋剑式","花锋换下一张牌的花色。拔刀添伤，回鞘得盾，引星抽牌。"],
	["压舱起锚","把盾压进船舱。有了舱量就能开炮，也可攒着急救。"],
	["封梦惊醒","藏墨入梦，每轮滋长。赶在破裂前引爆，或将梦送回墨海。"],
	["押铃猜费","拿铃猜下一张是零费还是付费。猜中后，下轮能续押，也能收摊。"]
]
# Each tier presents two mutually exclusive paths for the rest of this voyage.
const TALENTS = [
	[
		[["回燕","拔刀式生效后返还1锋，能更快接上追斩。"],
		["留白","回鞘式触发后保留本轮剩余护盾。"]],
		[["烈羽","集齐三枚相同邮戳，额外追斩一次。"],
		["虹桥","每轮首次三色截击时回1能，再抽1张。"]]
	],
	[
		[["先遣艇","每场开战带6点舱量，可直接起锚。"],
		["沉铁棘","每次压舱附赠2棘，且本轮末棘不减半。"]],
		[["双膛炮","起锚炮击后保留一半舱量，至多8点。"],
		["救生艇","急救只用6点舱量。急救后保留剩盾1轮。"]]
	],
	[
		[["眠潮","封梦或续梦时，封入多少墨就得多少盾。"],
		["夜长","梦种每轮滋长7点，仍最多36点。"]],
		[["余梦","主动惊醒后，梦值的三分之一转回墨。"],
		["无尽夜","梦种到期自动造成全额穿盾伤害，再抽1张。"]]
	],
	[
		[["轻爪","猜中零费后返还1铃并额外抽1张。"],
		["小本生意","每战第一次押注免铃。猜错仍得3盾。"]],
		[["九命账房","猜错时也收下翻出的牌，仍会断连。"],
		["连庄","每连中两次立刻响铃，回1能并抽1张。"]]
	]
]
const RELICS = [
	["逆风羽", "每场战斗的第一回合多1点能量。"],
	["海墨瓶", "每回合第一次使用星牌时多抽1张。"],
	["朱砂印", "每回合第一张刃牌额外造成4伤害。"],
	["双照镜", "每战首次集戳，连招的基础效果翻倍。"],
	["不沉舵", "每回合保留至多6点剩余护盾。"],
	["返潮螺", "每场胜利时回复4点生命。"],
	["玉背龟", "第一回合获得12护盾。"],
	["瓶中帆", "每次洗回弃牌堆时获得5护盾。"],
	["熄灯盏", "失血后若存活且生命不超一半，回8血。每战限一次。"],
	["水母伞", "每回合第一张潮牌额外获得4护盾。"],
	["替身面", "每场能抵消一次致命伤，保留1生命并获得15护盾。"],
	["月白珠", "每场首次触发三色截击时回复4生命。"],
	["报时鸟", "每逢第3、6、9等回合多1能量。"],
	["银鱼骨", "每回合第一张零费牌额外造成4伤害。"],
	["招财爪", "每次胜利多得5邮贝。"],
	["无字笺", "每回合额外抽1张牌，手牌上限仍为10。"],
	["锈红鱼钩", "开战时使敌人破绽2回合，牌击伤害提高一半。"],
	["旧航旗", "每轮首次牌击额外造成5伤害。"],
	["星屑沙漏", "每回合首次集齐三枚邮戳后抽1张牌。"],
	["折纸灯船", "每场战斗第一张费用至少2的牌返还1能量。"],
	["笼中萤", "每回合打出第4张牌时造成7伤害。"],
	["黄铜哨", "首轮和无伤接招后的下一轮获得3护盾。"],
	["海底针", "轮初若当前目标有盾，对它造成6点穿盾伤害。"],
	["远洋邮袋", "每回合结束若有剩余能量，下回合多1能量。"]
]
const ENEMIES = [
	["信箱蟹", "盾撞时先击碎信箱，敌攻降低4点。"],
	["纸鹤", "连击后收翼蓄势，趁它折翼打出星牌，阻止磨羽加攻。"],
	["螺甲武士", "斩击轮以刃格剑。打出刃牌可抵消2点额外攻击。"],
	["灯水母", "麻痹光伤到生命，下轮少1能量。"],
	["机械剑鱼", "它蓄势时，打出费用不低于2的牌可阻止磨刃。"],
	["提线人", "蓄势时击破它的盾可阻止加攻。封线伤到生命，下轮少抽牌。"],
	["星鳐", "抹印时带走没集齐的邮戳。"],
	["海蛇", "毒牙伤到生命时会追加穿盾毒伤。"],
	["狐面剑客", "刀阵架起时，每段牌击都会招来反击。"],
	["海盗猴", "三连击后重捶，打出潮牌可以减5攻。"],
	["齿轮虫", "盾撞时击破轮甲，阻止敌人持续加攻。"],
	["铜钟蟹神", "重锤敲响前击碎钟甲，阻止巨浪。"],
	["金翼鸟王", "用不同邮戳斩断风翼，打落俯冲中的鸟王。"],
	["戏偶女王", "跟随面具指定的邮戳扯断傀儡线。"],
	["钟表巨人", "在指定张数停手，迟一步就会使摆锤过载。"],
	["星骨鲸", "吞下星光时，借邮戳连招将它救回。"],
	["天海龙", "避开被封印的花色，否则会唤醒逆鳞。"]
]
static var _cards: Dictionary = {}

func _init():
	if _cards.is_empty():
		_cards = CardSet.build()

func hero(i: int) -> Dictionary:
	var h = HEROES[i]
	return {"name":h[0], "title":h[1], "passive":h[2], "lore":h[3], "hp":h[4]}

func art(hero_index:int) -> Dictionary:
	var entry=ARTS[hero_index]
	return {"name":entry[0], "text":entry[1]}

func talent(hero_index:int, tier:int, index:int) -> Dictionary:
	if hero_index not in range(4) or tier not in [1,2] or index not in [0,1]:
		return {"name":"","text":""}
	var entry=TALENTS[hero_index][tier-1][index]
	return {"name":entry[0], "text":entry[1]}

func relic(i: int) -> Dictionary:
	if i>=24:
		return preload("res://scripts/reliquary.gd").item(i)
	var r = RELICS[i]
	return {"name":r[0], "text":r[1]}

func enemy(i: int) -> Dictionary:
	var e = ENEMIES[i] if i in range(17) else Menagerie.entry(i)
	var tips=Orders.details(i) if is_boss(i) else ["","",e[1]]
	if i in range(11):tips[0]=["信箱盾撞","纸翼蓄势","甲锋","麻痹","磨刃","提线","抹印","毒牙","反击","捶打","轮甲"][i]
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
	var list = [0,0,1,1,1,2,2,2,3,3] if i==3 else [0,0,0,1,1,1,2,2,3,3]
	for n in list:
		out.append("%d_%02d" % [i,n])
	return out

func card(id: String) -> Dictionary:
	return _cards[id]

func is_card(id: Variant, hero_index: int) -> bool:
	return id is String and _cards.has(id) and _cards[id].hero==hero_index
