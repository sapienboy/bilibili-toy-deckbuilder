extends RefCounted
## One word per printed numeral, in order. "-" preserves the printed condition,
## "=" reuses the last field. Combat reads the same slots in tuning.gd.
const Tune=preload("res://scripts/tuning.gd")
const SLOTS=[
	"首轮能量", # 0 逆风羽
	"抽牌", # 1 海墨瓶
	"追加伤害", # 2 朱砂印
	"集戳倍率", # 3 双照镜
	"保留护盾上限", # 4 不沉舵
	"胜利回血", # 5 返潮螺
	"开场护盾", # 6 玉背龟
	"洗牌护盾", # 7 瓶中帆
	"回复生命", # 8 熄灯盏
	"护盾", # 9 水母伞
	"- 护盾", # 10 替身面
	"回复生命", # 11 月白珠
	"- - - - 额外能量", # 12 报时鸟
	"追加伤害", # 13 银鱼骨
	"额外邮贝", # 14 招财爪
	"额外抽牌 -", # 15 无字笺
	"破绽回合", # 16 锈红鱼钩
	"首击伤害", # 17 旧航旗
	"抽牌", # 18 星屑沙漏
	"- 返还能量", # 19 折纸灯船
	"- 追加伤害", # 20 笼中萤
	"护盾 =", # 21 黄铜哨
	"穿盾伤害", # 22 海底针
	"下轮能量", # 23 远洋邮袋
	"护盾", # 24 余烬火柴
	"护盾", # 25 空潮瓶
	"- 穿盾伤害", # 26 系帆结
	"- 抽牌", # 27 南风哨
	"下次牌击加伤", # 28 三棱镜
	"穿盾伤害", # 29 倒刺钩
	"护盾 下次牌击加伤", # 30 朱批
	"抽牌 护盾", # 31 第二枚邮票
	"- - 虚弱回合", # 32 定风针
	"胜利回血", # 33 黄昏铃
	"每张邮贝 上限邮贝", # 34 拾荒筐
	"- 护盾和加伤 =", # 35 三脚灯架
	"开场得羽 燕返得羽", # 36 燕归巢
	"下次牌击加伤", # 37 剑绦
	"获得羽", # 38 风折尺
	"消耗羽 =", # 39 三羽簪
	"护盾", # 40 薄冰鞘
	"破绽回合", # 41 赤缎刀谱
	"装舱", # 42 铅浮标
	"获得棘", # 43 海盐钉
	"护盾", # 44 打捞爪
	"- 每档护盾", # 45 潮线尺
	"- 获得棘", # 46 锈羽扣
	"装舱 下轮护盾", # 47 回响甲
	"开场墨量", # 48 梦网
	"回复墨", # 49 入梦香
	"回复能量", # 50 梦游灯
	"- 每档护盾", # 51 焚香炉
	"额外施墨", # 52 影印纸
	"获得墨", # 53 守夜盏
	"获得铃 获得筹", # 54 响鱼骨
	"获得筹", # 55 铜孔钱
	"护盾", # 56 护身猫眼
	"获得筹 护盾", # 57 小算盘
	"护盾", # 58 偷闲枕
	"下轮抽牌", # 59 金线鱼竿
	"护盾", # 60 钟芯
	"回复能量", # 61 换向翼
	"虚弱回合", # 62 回声线偶
	"- 获得能量 抽牌", # 63 第五刻
	"护盾", # 64 鲸眠石
	"- 护盾", # 65 龙门夜珠
	"下次牌击加伤", # 66 失声铜片
	"护盾", # 67 封潮符
	"- 返还能量上限", # 68 破云金翎
	"穿盾伤害", # 69 裁风剪
	"抽牌", # 70 半面傩
	"抽牌", # 71 月绣针
	"- 护盾", # 72 止漏砂
	"- 下次牌击加伤", # 73 判官笔
	"穿盾伤害", # 74 沉日罗盘
	"- 抽牌 护盾", # 75 流光星螺
	"下轮护盾", # 76 霜角
	"回复能量 下次牌击加伤", # 77 烛龙印
	"- 抽牌 截击", # 186 枣木线拐
	"下轮抽牌 护盾上限", # 187 锔碗铜钉
	"穿盾伤害 护盾 抽牌", # 188 红穗锣槌
	"- 下轮能量", # 189 青竹种筒
]

static func bounds(name:String)->Vector2i:
	if name=="保留回合":return Vector2i(1,5)
	if name=="补至手牌":return Vector2i(3,10)
	if name=="消耗羽":return Vector2i(1,6)
	if name=="追加段数":return Vector2i(1,3)
	if "倍率" in name:return Vector2i(1,5)
	if "抽牌" in name:return Vector2i(1,8)
	if "能量" in name:return Vector2i(1,5)
	if "回合" in name or name=="梦龄减少":return Vector2i(1,5)
	if "得羽" in name or name.ends_with("羽"):return Vector2i(1,6)
	if name.ends_with("筹"):return Vector2i(1,8)
	if name.ends_with("烬"):return Vector2i(1,12)
	if name.ends_with("舱"):return Vector2i(1,24)
	if name.ends_with("梦值"):return Vector2i(1,36)
	return Vector2i(1,99)

const Sea=preload("res://scripts/keeper_gifts.gd")
const FIELD={
	"draw":"抽牌","energy":"获得能量","guard":"护盾","damage":"伤害","pierce":"穿盾伤害",
	"next":"下次牌击加伤","repeat":"追加段数","retain":"保留回合","strength":"本战力","power":"本轮力",
	"weak":"虚弱回合","open":"破绽回合","heal":"恢复生命","future":"下轮能量","guard_next":"下轮护盾",
	"keep":"保留护盾上限","ram":"伤害上限","bank":"保留能量","convert":"每点余能换盾","rest":"每张留牌得盾",
	"draw_next":"下轮抽牌","study":"下轮抽牌","fetch_power":"抽牌","fetch_heavy":"抽牌"
}

static func collect(book):
	var regex=RegEx.new()
	regex.compile("[0-9]+")
	for id in preload("res://scripts/reliquary.gd").catalogue():
		var group="relic/%d"%id
		if Sea.valid(id):
			var row=Sea.ITEMS[id]
			var label=FIELD[row[4]]
			var limits=bounds(label)
			Tune.register(group,"0",label,row[5],limits.x,limits.y)
			Tune.relic_lines[id]=row[1]
			continue
		var line=book.relic(id).text
		if id==3:line=line.replace("效果翻倍","效果变为2倍")
		var matches=regex.search_all(line)
		var labels=SLOTS[id if id<Sea.BASE else id-Sea.LIMIT+Sea.BASE].split(" ")
		assert(matches.size()==labels.size(),str(id))
		var current=0
		var index=-1
		var template=""
		for j in matches.size():
			var token=matches[j]
			var key=labels[j]
			if key=="-":continue
			var value=int(token.get_string())
			if key!="=":
				index+=1
				var bounds_for_field=bounds(key)
				Tune.register(group,str(index),key,value,bounds_for_field.x,bounds_for_field.y)
			else:assert(Tune.fields[group+"/"+str(index)].base==value,"paired gift")
			template+=line.substr(current,token.get_start()-current)+"{"+str(index)+"}"
			current=token.get_end()
		Tune.relic_lines[id]=template+line.substr(current)
