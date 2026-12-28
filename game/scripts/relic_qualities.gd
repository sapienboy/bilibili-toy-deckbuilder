extends RefCounted
const Tune=preload("res://scripts/tuning.gd")
## 按信物的永久编号逐件评定。看一场里能兑现几次、要放弃什么、
## 能否把起手的优势滚到下一轮。守门人当场交付的镇海信物另列一品。
const Words=preload("res://scripts/foundation.gd")
# 与卡框同色。深色字用于浅色纸面，亮色用于深色底与嵌边。
const COLOR=[Color.TRANSPARENT,Color("d4e5dd"),Color("78c5ff"),Color("d8a6ff"),Color("ffcd6a"),Color("75f5d8")]
const INK=[Color.TRANSPARENT,Color("38524c"),Color("1f5480"),Color("673e82"),Color("8c480e"),Color("075745")]
const RANK=[
	# 0–11
	3, # 逆风羽
	3, # 海墨瓶
	1, # 朱砂印
	3, # 双照镜
	1, # 不沉舵
	3, # 返潮螺
	2, # 玉背龟
	1, # 瓶中帆
	3, # 熄灯盏
	2, # 水母伞
	4, # 替身面
	2, # 月白珠
	# 12–23
	2, # 报时鸟
	1, # 银鱼骨
	1, # 招财爪
	4, # 无字笺
	4, # 锈红鱼钩
	2, # 旧航旗
	3, # 星屑沙漏
	1, # 折纸灯船
	3, # 笼中萤
	1, # 黄铜哨
	1, # 海底针
	1, # 远洋邮袋
	# 24–35
	2, # 余烬火柴
	1, # 空潮瓶
	1, # 系帆结
	2, # 南风哨
	1, # 三棱镜
	1, # 倒刺钩
	1, # 朱批
	1, # 第二枚邮票
	3, # 定风针
	1, # 黄昏铃
	1, # 拾荒筐
	2, # 三脚灯架
	# 36–41 阿翎
	3, # 燕归巢
	1, # 剑绦
	3, # 风折尺
	2, # 三羽簪
	2, # 薄冰鞘
	2, # 赤缎刀谱
	# 42–47 钟伯
	1, # 铅浮标
	2, # 海盐钉
	2, # 打捞爪
	3, # 潮线尺
	1, # 锈羽扣
	3, # 回响甲
	# 48–53 砚璃
	2, # 梦网
	2, # 入梦香
	4, # 梦游灯
	3, # 焚香炉
	1, # 影印纸
	2, # 守夜盏
	# 54–59 橘九
	3, # 响鱼骨
	3, # 铜孔钱
	2, # 护身猫眼
	1, # 小算盘
	2, # 偷闲枕
	4, # 金线鱼竿
	# 60–77 守门人
	1, # 钟芯
	4, # 换向翼
	3, # 回声线偶
	2, # 第五刻
	2, # 鲸眠石
	2, # 龙门夜珠
	1, # 失声铜片
	1, # 封潮符
	3, # 破云金翎
	1, # 裁风剪
	1, # 半面傩
	1, # 月绣针
	1, # 止漏砂
	2, # 判官笔
	2, # 沉日罗盘
	2, # 流光星螺
	2, # 霜角
	4, # 烛龙印
]

static func entry(id:int,data:Array,special_rank:int=0)->Dictionary:
	var rank=special_rank if special_rank>0 else RANK[id]
	return {"name":data[0],"text":Tune.explain(id,data[1]),"rank":rank,"rarity":"镇海" if rank==5 else Words.RARITIES[rank],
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
