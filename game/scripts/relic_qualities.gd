extends RefCounted
## 按信物的永久编号逐件评定。看一场里能兑现几次、要放弃什么、
## 能否把起手的优势滚到下一轮。守门人当场交付的镇海信物另列一品。
const Words=preload("res://scripts/foundation.gd")
# 与卡框同色。深色字用于浅色纸面，亮色用于深色底与嵌边。
const COLOR=[Color.TRANSPARENT,Color("d4e5dd"),Color("78c5ff"),Color("d8a6ff"),Color("ffcd6a"),Color("75f5d8")]
const INK=[Color.TRANSPARENT,Color("38524c"),Color("1f5480"),Color("673e82"),Color("8c480e"),Color("075745")]
const RANK=[
	# 0–11
	3, # 逆风羽，开场无条件多一能
	3, # 海墨瓶，星牌可反复过牌
	1, # 朱砂印，稳定小额补伤
	3, # 双照镜，可以安排首组戳翻倍
	1, # 不沉舵，须先留盾
	3, # 返潮螺，胜后回血能串起多站
	2, # 玉背龟，首轮可以腾手出进攻牌
	1, # 瓶中帆，短战往往来不及洗牌
	3, # 熄灯盏，每场能多撑一次失血
	2, # 水母伞，常用潮牌附带小盾
	4, # 替身面，每战保命兼厚盾
	2, # 月白珠，须把第一组三色凑出来
	# 12–23
	2, # 报时鸟，长战靠它多走一步
	1, # 银鱼骨，零费牌组可频繁触发
	1, # 招财爪，积几站才能添一笔买卖
	4, # 无字笺，每轮多一次选牌机会
	4, # 锈红鱼钩，首轮破绽覆盖高爆发期
	2, # 旧航旗，几乎每轮都能兑现
	3, # 星屑沙漏，不限集戳花色的续手
	1, # 折纸灯船，高费牌只退一次
	3, # 笼中萤，连打四张可反复补伤
	1, # 黄铜哨，一旦失血就断续
	1, # 海底针，擅长对付频繁起盾的敌人
	1, # 远洋邮袋，先剩能才能挪去下一轮
	# 24–35
	2, # 余烬火柴，常规付费收尾即可得盾
	1, # 空潮瓶，要求首张零费
	1, # 系帆结，开场一次小额穿盾
	2, # 南风哨，首组戳时须把手牌打薄
	1, # 三棱镜，须三色且随后还有牌击
	1, # 倒刺钩，厚盾能持续反伤
	1, # 朱批，开战技时机受限
	1, # 第二枚邮票，一战一寄
	3, # 定风针，两轮虚弱能压住大招
	1, # 黄昏铃，危急时才补血
	1, # 拾荒筐，靠移出赚小钱
	2, # 三脚灯架，长战集足三组才起效
	# 36–41 阿翎
	3, # 燕归巢，开局能早用剑式
	1, # 剑绦，剑式后须再出伤害牌
	3, # 风折尺，追斩返羽接下一式
	2, # 三羽簪，追斩要付出剑式用羽
	2, # 薄冰鞘，两式可用，追斩式无加成
	2, # 赤缎刀谱，多段刃牌可以连轮开破绽
	# 42–47 钟伯
	1, # 铅浮标，空舱才补
	2, # 海盐钉，高舱压舱添棘
	2, # 打捞爪，起锚与急救都能接下一招
	3, # 潮线尺，满舱时每轮都受益
	1, # 锈羽扣，寄信留棘仅一轮
	3, # 回响甲，无伤再补盾和舱
	# 48–53 砚璃
	2, # 梦网，免去开局铺梦
	2, # 入梦香，两种战技能续墨
	4, # 梦游灯，惊醒能回能并叠烬
	3, # 焚香炉，积烬后每轮存盾
	1, # 影印纸，先有梦才可用星牌添墨
	2, # 守夜盏，三色触发一次
	# 54–59 橘九
	3, # 响鱼骨，开局立刻能押
	3, # 铜孔钱，押中能接着押
	2, # 护身猫眼，猜错才有补偿
	1, # 小算盘，手中零费牌会卡触发
	2, # 偷闲枕，响铃额外得盾
	4, # 金线鱼竿，收摊再添筹和手牌
	# 60–77 守门人
	1, # 钟芯，首次破盾回盾
	4, # 换向翼，打齐三色每轮都能返能
	3, # 回声线偶，首张星牌可压两轮攻击
	2, # 第五刻，后劲足，启动迟
	2, # 鲸眠石，三色时加截击
	2, # 龙门夜珠，需首轮无伤
	1, # 失声铜片，首轮出刃后还须再出牌击
	1, # 封潮符，战技可择时取盾
	3, # 破云金翎，规划二轮起手能多打两费
	1, # 裁风剪，偏向单色集戳
	1, # 半面傩，须先有破绽
	1, # 月绣针，打空手牌才抽
	1, # 止漏砂，须打出三费牌
	2, # 判官笔，第三张后蓄力
	2, # 沉日罗盘，寄信一次穿盾
	2, # 流光星螺，第三轮补牌添盾
	2, # 霜角，先受伤再等一轮
	4, # 烛龙印，首组戳同时回能蓄力
]

static func entry(id:int,data:Array,special_rank:int=0)->Dictionary:
	var rank=special_rank if special_rank>0 else RANK[id]
	return {"name":data[0],"text":data[1],"rank":rank,"rarity":"镇海" if rank==5 else Words.RARITIES[rank],
		"color":COLOR[rank],"ink":INK[rank]}

# 已剔除持有物、未解锁物与他人的专属。只在本次洗好的池内调位，
# 不重抽、不预支下一站的随机数。池不足时保留剩下的真实选择。
static func arrange(pool:Array,source:String,chapter:int)->Array:
	if source=="shop":
		if not pool.is_empty() and (RANK[pool[0]]==1 or RANK[pool[0]]>chapter+1):
			_swap(pool,0,1,2,chapter+1)
		return pool
	if pool.size()<3:return pool
	if source in ["starter","chest","event","star"]:
		# 星海赠礼在普通战后也白送，不覆盖刚取得的战利品。
		var limit=2 if source in ["starter","star"] or chapter==1 else 3
		for i in 3:
			if RANK[pool[i]]>limit:_swap(pool,i,3,1,limit)
			if RANK[pool[i]]>=limit:limit=1 if source=="starter" else 2
	elif source in ["elite","boss"]:
		# 前三件已有史诗以上就留在原位。同品级优先留下专属。
		var best=0
		var lowest=0
		for i in 3:
			if RANK[pool[i]]>RANK[pool[best]]:best=i
			if RANK[pool[i]]<RANK[pool[lowest]] or (RANK[pool[i]]==RANK[pool[lowest]] and pool[lowest] in range(36,60)):lowest=i
		if RANK[pool[best]]<3:_swap(pool,lowest,3,3,4)
	return pool

static func _swap(pool:Array,index:int,start:int,low:int,high:int):
	for i in range(start,pool.size()):
		if RANK[pool[i]]>=low and RANK[pool[i]]<=high:
			var offered=pool[i]
			pool[i]=pool[index]
			pool[index]=offered
			return
