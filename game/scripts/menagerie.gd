extends RefCounted
const Seal=preload("res://scripts/day_seal.gd")
## Stable save IDs. Every region gets disjoint pools: four patrols, three
## specialists and three alternative guardians of the same commission.
const PATROLS=[
	[0,1,2,17],[9,4,18,19],[5,3,8,20],[10,21,22,23],[6,24,25,26],[7,27,28,29]
]
const PICTURES=[
	2,9,1,5,4,10,2,3,6,4,7,8,3,
	2,0,1,9,4,1,5,3,8,10,4,2,6,3,4,7,8,3
]
const TRAVELERS=[
	["沥盐寄居蟹","结盐时破盾或命中两次，即可洗掉强化蟹钳的盐晶。"],
	["油布小盗","留有能量会被偷走，下轮少1能。"],
	["逐风纸燕","以星牌开场可让燕群迷航。"],
	["碎镜伶人","碎镜时相邻同色令敌攻提高，交错出牌。"],
	["鸣簧针鱼","用尽能量时，最后一根弦会刺得更深。"],
	["上弦虾","第3张牌为机括上弦，随后再出牌能解除。"],
	["旧甲钟卒","钟甲很厚，击碎后能打断冲锋。"],
	["冷灯浮母","两种颜色可驱散会封锁能量的寒光。"],
	["食星幼鳐","吞噬未集齐的邮戳，以残戳增强攻击。"],
	["黑曜箭鱼","藏牌超过2张时会被飞箭追伤。"],
	["雪鬃螭","刃后接潮能化解寒霜。"],
	["逐火狐","引火时先打星牌，否则每段牌击遭反弹。"],
	["吹焰灯母","花费至少2能的单牌可以压低灯焰。"],
	["伏礁刀卫","以甲压盾。敌甲越高于我方护盾，礁落越重。"],
	["胭脂劫信蟹","追邮要查邮戳。没过关会加攻，还可能锁能。"],
	["铁翎鹤","留1点能量，铁羽每段伤害都会降低。"],
	["金帆掠手","一次行动越长，掠手逐渐抢回先机。"],
	["锯浪旗鲨","靠多段伤害卡住锯齿。"],
	["飞羽祭司","读准每轮风向，用对应花色收尾。"],
	["红绳伶师","同色连打可以扯断缚手红绳。"],
	["走马灯使","三种花色能熄灭走马灯。"],
	["白面武生","摆出刀阵前用潮牌压制，可免去招架。"],
	["缺齿巨虫","出牌数与轮齿奇偶相合，可让巨虫空转。"],
	["报丧剑鱼","每轮连续攻击积蓄力量，使用主动技可卸力。"],
	["浮铜督邮","手里留足两张牌，查验伤害就会降低。"],
	["暗潮蚀鳐","留下残戳便遭吞噬，集齐正好避开。"],
	["窥梦水母","先星后潮能驱散窥梦的寒光。"],
	["钓月白鲛","集齐邮戳后再打出伤害，可切断钓线。"],
	["赤角蛟","收尾花色若触逆鳞，再受4点毒伤，护盾可挡。"],
	["袭霜剑客","隔一张再用相同花色会引来霜斩。第三张避开第一张的颜色。"],
	["宫灯使","把星牌留到本轮最后打，可避开灯阵。"]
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
