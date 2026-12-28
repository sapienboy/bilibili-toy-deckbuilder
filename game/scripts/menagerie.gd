extends RefCounted
const Seal=preload("res://scripts/day_seal.gd")
## Stable save IDs. Every region gets disjoint pools: four patrols, three
## specialists and three alternative guardians of the same commission.
const PATROLS=[
	[0,1,2,17],[9,4,18,19],[5,3,8,20],[10,21,22,23],[6,24,25,26],[7,27,28,29]
]
# 各海域前两场单独出没的对手。余下两种组成深水巡逻队，担任后段领队。
const INSHORE=[[0,1],[4,18],[5,3],[10,21],[6,25],[7,28]]
const OFFSHORE=[[2,17],[9,19],[8,20],[22,23],[24,26],[27,29]]
static func deeper(enemy:int)->bool:
	for coast in OFFSHORE:
		if enemy in coast:return true
	return false

const PICTURES=[
	2,9,1,5,4,10,2,3,6,4,7,8,3,
	2,0,1,9,4,1,5,3,8,10,4,2,6,3,4,7,8,3
]
const TRAVELERS=[
	["沥盐寄居蟹","结盐时，击破护盾并命中至少2次，才能洗掉盐晶。"],
	["油布小盗","留有能量会被偷走，下轮少1能。"],
	["逐风纸燕","先出星牌，再出刃牌，能打断这次扑击。两张之间可以出别的牌。"],
	["碎镜伶人","碎镜时至少出2张牌，相邻两张都要异色。"],
	["鸣簧针鱼","用尽能量时，最后一根弦会刺得更深。"],
	["上弦虾","机括只在恰好出2张或4张牌时停转。"],
	["旧甲钟卒","击破钟甲，且本轮共花至少2点能量，能打断冲锋。"],
	["冷灯浮母","至少出2张牌，首尾异色，可免去寒光的额外伤害和扣能。"],
	["食星幼鳐","吞噬未集齐的邮戳，以残戳增强攻击。"],
	["黑曜箭鱼","至少出2张牌，手里最多留2张，能避开追射。"],
	["雪鬃螭","刃牌后紧接一张潮牌，能化解寒霜。"],
	["逐火狐","引火时先打星牌，否则每段牌击遭反弹。"],
	["吹焰灯母","至少出2张牌，其中有一张花费2能或更多，可压下灯焰。最高海况下改为集戳。"],
	["伏礁刀卫","护盾至少5点，且不低于敌方护盾，才能扛住礁落。"],
	["胭脂劫信蟹","本轮集过戳，收手时一枚余戳也不留，才能通过查验。"],
	["铁翎鹤","命中至少2次，再留1点能量，铁羽的伤害才会降低。"],
	["金帆掠手","恰好出2张牌，合计花费至少2能，能挡住掠手的追击。"],
	["锯浪旗鲨","至少命中3次，才能卡住锯齿。"],
	["飞羽祭司","本轮出过两种花色，再用指定花色收尾。"],
	["红绳伶师","最后两张牌同色，才能扯断缚手红绳。"],
	["走马灯使","本轮打齐三色，能打断灯阵。"],
	["白面武生","打出潮牌后紧接另一种花色，能解除招架。"],
	["缺齿巨虫","奇数轮出奇数张，偶数轮出偶数张。每轮至少出2张。"],
	["报丧剑鱼","合印能卸力。也可以本轮花满3能并命中至少2次。"],
	["浮铜督邮","至少出2张，手里恰好留2张。湿信不算。"],
	["暗潮蚀鳐","本轮至少出2张，且没有余戳，才能避开吞噬。"],
	["窥梦水母","先星后潮能驱散寒光。两张之间可以出别的牌。"],
	["钓月白鲛","集齐邮戳后再打出伤害，可切断钓线。"],
	["赤角蛟","出过两种花色，末张避开逆鳞。触鳞另受4点毒伤，护盾可挡。"],
	["袭霜剑客","至少出3张牌。隔一张不能再用相同花色。"],
	["宫灯使","以星牌收尾，倒数第二张不能是星牌，能打断灯阵。"]
]
const GUARDIANS=[
	["沉金饕钟","三叠钟须恰好命中两次。第二幕恰好三次，多敲也会响。"],
	["缄海夜叉","用护盾和截击压住钟声。第三张起，每出一张多需4点。"],
	["曜羽风君","出两张以上，末张用这轮没出过的花色。第二幕至少三张。"],
	["剪云鸢后","连出同色牌剪断风翼，第二阶段只能在收尾时剪。"],
	["双生傩母","奇数轮要首尾同色，偶数轮要首尾异色。"],
	["哭月绣娘","用指定花色引线。换相后还得在本轮集戳。"],
	["漏尽斗枢","按牌面费用凑准沙漏刻度，回能不抵扣。"],
	["逆时判官","按本轮剩余能量结案，留对能量可减弱判决。"],
	["蚀日舟冢","本轮至少打两张，牌费合计为2、4、6等正偶数，收手放2星。"],
	["引梦沉星","收手留一张引路色牌，放2星。首幕留星牌，第二幕每轮换色。"],
	["缚雪应龙","相邻同色触发逆鳞，第二阶段至少打两张。"],
	["烛海龙皇","每张牌都会切换禁色。换色出牌避开鳞火。"]
]

static func boss(id:int)->bool:
	return (id>=11 and id<=16) or (id>=100 and id<=Seal.ID)

static func legal(id:int)->bool:
	return (id>=0 and id<=47) or (id>=100 and id<=Seal.ID)

static func base(id:int)->int:
	if id==Seal.ID:return 14 # ground footprint of the seated bronze figures
	if id>=100 and id<=111:return 11+floori((id-100)/2.0)
	if id>=17 and id<=47:return PICTURES[id-17]
	return id

static func guardians(region:int)->Array:
	return [11+region,100+2*region,101+2*region] if region in range(6) else []

static func elites(region:int)->Array:
	return [30+3*region,31+3*region,32+3*region] if region in range(6) else []

static func patrols(region:int)->Array:
	return PATROLS[region].duplicate() if region in range(6) else []

static func entry(id:int)->Array:
	if id==Seal.ID:return [Seal.NAME,Seal.TRAIT]
	if id>=100 and id<=111:return GUARDIANS[id-100]
	if id>=17 and id<=47:return TRAVELERS[id-17]
	return ["未知来客",""]
