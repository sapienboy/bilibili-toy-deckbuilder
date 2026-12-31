extends RefCounted
const Tune=preload("res://scripts/tuning.gd")
const BASE=78
const LIMIT=186
const KEEPERS=[11,12,13,14,15,16,100,101,102,103,104,105,106,107,108,109,110,111]
const GRADE=5
## 名称、说明、物件来历、触发时机、作用、数值。每件只改一条规则。
const ITEMS={
	78:["蟹钳扳手", "出牌后若护盾比出牌前多，造成{0}点伤害。每轮限一次。", "两只钳口一高一低，正合渡船上那颗歪螺帽。", "first_guard", "damage", 4],
	79:["钟腹铆钉", "开战后，剩余护盾保留{0}轮。", "修钟人叫徒弟敲三下。听到第四声，螃蟹在里面敲回来。", "start", "retain", 1],
	80:["砸冰锤", "每轮首次破盾时，使敌方获得{0}轮破绽。", "锤柄上的红绳，原是冬天缝在孩子两只棉手套之间的那一根。", "break", "open", 1],
	81:["破浪铜锣", "每轮第3张牌是刃牌时，下次牌击首段多{0}点伤害。", "过河的牛怕水。老船工在锣背抹了点盐，它就跟着走了。", "third_blade", "next", 6],
	84:["金翼梳", "每轮首次潮牌接刃牌，恢复{0}点能量。", "梳掉一地金粉。笼底的小雀跺了两脚，留下一串足印。", "tide_blade", "energy", 1],
	85:["燕尾风筝", "起手多抽{0}张牌。", "放到最高处时，线头传来两下轻扯。岸对面也有人放。", "start", "draw", 2],
	86:["封蜡羽管", "每轮打出首张星牌后，下次牌击首段多{0}点伤害。", "拆开的信口有两个小窝。送信的鸟爱叼着管子打盹。", "first_star", "next", 5],
	87:["天青缎带", "每轮打出首张零费牌时，获得{0}点护盾。", "裁缝把它裁成两截。一截扎头发，一截标出回港的风向。", "first_light", "guard", 4],
	90:["提线木架", "每轮打出首张能力牌后，下轮多获得{0}点能量。", "四根线各绕一指。小指得空，正好勾住台沿的茶杯。", "power", "future", 1],
	91:["彩面团扇", "每轮首次连出两张异色牌时，追加{0}点伤害。", "扇面一朵牡丹，花开得正好。背面记着一斤葱、半斤面。", "alternate", "damage", 4],
	92:["胭脂匣", "开战时，从抽牌堆额外抽至多{0}张能力牌。", "跑龙套的小姑娘第一次登台，鼻头也抹了一团红。", "start", "fetch_power", 1],
	93:["掌中戏偶", "每战首次合印后，下次牌击多打{0}段。", "木偶两脚都穿左鞋，扮醉汉一演一个准。", "opening_art", "repeat", 1],
	96:["黄铜发条", "偶数轮开始时，额外获得{0}点能量。", "上得太紧，钟匠留在桌上的粥还没凉，晌午已经敲过了。", "even", "energy", 1],
	97:["短摆锤", "每轮打出第3张牌时，获得{0}点护盾。", "老学徒拿它量船舱，来回晃两下，正是从床铺到灶台。", "third", "guard", 5],
	98:["双针表盘", "每轮前两张牌都是付费牌时，恢复{0}点能量。", "长针管开船，短针管开饭。两针重合，船家就把饭带上。", "pair_paid", "energy", 1],
	99:["报更木鱼", "奇数轮开始时，多抽{0}张牌。", "守夜人用木槌敲更。巷口卖馄饨的照着声儿下锅。", "odd", "draw", 1],
	102:["鲸须篦", "每轮首次打空手牌时，抽{0}张牌。", "梳齿里卡着三颗盐花，碰一碰，细得像雪。", "empty", "draw", 2],
	103:["牙雕小舟", "开战时，获得{0}点护盾。", "小舟下水，载着两只小蟹兜了半天。上岸时多了三只。", "start", "guard", 12],
	104:["星砂漏斗", "每轮首次集戳时，追加{0}点伤害。", "船尾破了个洞，撒下的细砂一路亮到家门口。", "combo", "damage", 4],
	105:["磷火渔灯", "每战首次失血后，下轮多获得{0}点能量。", "提灯的渔娘用蓝火点了半天，船上谁也没抽成烟。", "first_hurt", "future", 1],
	108:["龙须结", "每轮首次打出至少2费的牌后，恢复{0}点能量。", "双股须子越湿越紧，拆船那天只好把两块舷板一起卖。", "heavy", "energy", 1],
	109:["青瓷雨盏", "每轮首次集戳时，获得{0}点护盾。", "老茶客专挑漏雨的桌坐。盏里添了三回水，茶还没淡。", "combo", "guard", 5],
	110:["云纹鳞甲", "偶数轮开始时，获得{0}点护盾。", "甲片里衬着一层旧褥面，贴着脖颈的地方绣了朵云。", "even", "guard", 6],
	111:["分水叉", "开战时，本战获得{0}点力量。", "双刃戟头被打成了鱼叉，叉背还刻着水师的番号。", "start", "strength", 1],
	114:["饕纹鼎", "每轮打出首张付费牌后，下次牌击首段多{0}点伤害。", "三只鼎足一只短，灶房师傅拿铜板垫了十来年。", "first_paid", "next", 5],
	115:["金舌", "每战首次集戳时，恢复{0}点能量。", "饕钟的舌头掉进鱼摊。讨价还价的人一早上没停过。", "opening_combo", "energy", 1],
	116:["倒扣酒盅", "轮末保留至多{0}点剩余能量到下轮。", "船主把酒盅倒扣在桌上。再翻过来，底下藏着一对小虾。", "end_spare", "bank", 1],
	117:["铸钟模", "每战首轮多获得{0}点能量。", "钟模裂了道缝，补缝的铁水凝成了一条长尾鱼。", "start", "energy", 1],
	120:["海螺面罩", "每轮打出首张潮牌后，抽{0}张牌。", "小夜叉捂住面罩，打了个喷嚏。隔岸的船以为要开航了。", "first_tide", "draw", 1],
	121:["珊瑚戟", "无伤接下本轮攻击后，反击并造成{0}点穿盾伤害。", "班头让新兵把戟竖直，珊瑚枝上歇着一窝小鱼。", "clean", "pierce", 6],
	122:["石敢当", "轮末最多保留{0}点护盾到下轮。", "立碑那天浪急。泥瓦匠坐在碑边吃完一碗面，脚背还是干的。", "end_shield", "keep", 6],
	123:["缄口锁", "每轮首次合印后，获得{0}点护盾。", "娘把家书锁了三重，钥匙就夹在信封里。", "art", "guard", 5],
	126:["日轮冠", "首轮每段牌击多造成{0}点伤害。", "王冠太宽，幼鸟得把脑袋歪向一边，才看得见脚下的路。", "opening", "power", 3],
	127:["流苏箭", "每轮打出首张刃牌时，追加{0}点穿盾伤害。", "流苏一直拖到箭尾，练箭的小徒弟很远就能找回它。", "first_blade", "pierce", 4],
	128:["巡天望筒", "开战时，从抽牌堆额外抽至多{0}张至少2费的牌。", "望筒对准云隙，能瞧见山头上晾着的十几床花被。", "start", "fetch_heavy", 1],
	129:["日晷", "第2轮开始时，额外获得{0}点能量。", "日影爬到那条刻痕，菜市里最便宜的鱼就卖光了。", "second", "energy", 2],
	132:["双环绞剪", "每轮首次连出两张同色牌时，追加{0}点伤害。", "剪子有两个指环。姐姐管开，妹妹管合，合剪了一床窗花。", "same", "damage", 5],
	133:["竹骨纸鸢", "每轮打出首张零费牌后，抽{0}张牌。", "竹骨扎得极轻，孩子一松手，它把地上一片落叶也带走了。", "first_light", "draw", 1],
	134:["彩绸卷", "每轮首次合印后，下轮多获得{0}点能量。", "一卷绸子分三次染，展开时，河上铺了一道晚霞。", "three_colors", "future", 1],
	135:["裁衣粉饼", "轮末每剩1点能量，下轮获得{0}点护盾。", "袖口蹭了一道白印，缝衣的婆婆拿它量出小孙子又长了半寸。", "end_spare", "convert", 4],
	138:["并蒂面", "每轮前两张牌同色时，下次牌击首段多{0}点伤害。", "小面具背后有一大一小两排牙印。姐姐说妹妹从小就爱抢戏。", "same_pair", "next", 6],
	139:["鸳鸯碟", "每轮首次连出两张同色牌时，获得{0}点护盾。", "大碟盛饺子，小碟装醋。蘸得只剩最后一滴醋，两只鸳鸯隔着它对望。", "same", "guard", 5],
	140:["合欢镜", "偶数轮首次合印后，恢复{0}点能量。", "两面镜子合起来，夹着一根比头发还细的红线。", "even_art", "energy", 1],
	141:["泥娃娃", "前两轮各多抽{0}张牌。", "泥娃娃捧着一朵莲花。花心里藏了半枚瓜子，是小妹分给她的。", "early", "draw", 1],
	144:["顶针", "每轮首次打出多段攻击牌时，本轮获得{0}点力量。", "顶针在手指上空转半圈，绣娘笑说又该给自己添顿夜宵了。", "hit_many", "power", 1],
	145:["月白绣绷", "每轮打出首张能力牌后，抽{0}张牌。", "圆绷挨着窗棂挂了一夜，晨起多了一圈银边。", "power", "draw", 2],
	146:["缠花梭", "每轮打出首张零费牌后，下次牌击首段多{0}点伤害。", "绣梭打花结有一手。打鱼人拿它补网，补出几朵水仙。", "first_light", "next", 6],
	147:["荷包", "每战首次失血的轮末，恢复{0}点生命。", "小荷包里叠了一张退回的邮单。边角有一枚铜钱压过的圆印。", "first_hurt", "heal", 5],
	150:["量米斗", "每轮多抽{0}张牌。", "米斗口沿多钉了半圈木片。遇到抱孩子的，掌柜总把米盛到那儿。", "begin", "draw", 1],
	151:["漏壶", "轮末若只打出两张牌且能量为零，下轮多获得{0}点能量。", "水珠一颗一颗落下。舀到第七勺，院里的鸡就该起了。", "two_empty", "future", 1],
	152:["砂砾秤", "每轮首次打出至少2费的牌后，获得{0}点护盾。", "秤盘薄得透光。小徒弟打个喷嚏，三天的工夫便少了半钱。", "heavy", "guard", 5],
	153:["琥珀沙漏", "从第3轮起，每3轮多获得{0}点能量。", "一粒砂裹住了只小蚊子。壶里的黄昏轮到它便慢了。", "third_round", "energy", 1],
	156:["朱砂砚", "每轮打出首张星牌后，抽{0}张牌。", "先生批到最后一卷，才看见砚台里一只小蟹也红了爪。", "first_star", "draw", 1],
	157:["回文印", "每轮首次连出两张同色牌时，下轮多抽{0}张牌。", "印泥盖得深了，纸背也读得出那句一路平安。", "first_double", "draw_next", 1],
	158:["判签筒", "每战首次出牌使敌人失血时，使敌方获得{0}轮破绽。", "一筒签上都写着明日再来。跑堂的只得给客人支起铺板。", "opening_hit", "open", 2],
	159:["案头木槌", "每轮打出第3张牌时，追加{0}点穿盾伤害。", "木槌一响，屋檐上排着打盹的鸽子全飞了。", "third", "pierce", 5],
	162:["断桅", "每战首次失血的轮末，本战获得{0}点力量。", "折断的桅杆削成了两支桨。一个船上的人各划一边。", "first_hurt", "strength", 2],
	163:["缆桩", "每轮打出首张潮牌时，获得{0}点护盾。", "栈桥翻修了三次，靠岸的人还爱把绳子往这个旧桩上绕。", "first_tide", "guard", 4],
	164:["沉日船锚", "轮末造成等同剩余护盾的伤害，最多{0}点。", "起锚时带上一扇旧窗。窗台上还长着一盆葱。", "end_shield", "ram", 6],
	165:["焦木船舵", "每轮首次破盾时，恢复{0}点能量。", "舵上有块焦黑的掌印。夜里摸准它，船头就能转回航道。", "break", "energy", 1],
	168:["浮梦枕", "轮末每留1张手牌（湿信除外），下轮获得{0}点护盾。", "睡醒后，枕头漂在房梁上。昨夜的梦又下雨了。", "end_hand", "rest", 1],
	169:["引路星盘", "轮末至少留2张牌（湿信除外），下轮多抽{0}张牌。", "星盘转了一夜，天亮时，铜针指着摇篮里的孩子。", "end_hand", "study", 1],
	170:["睡莲灯", "每轮首次合印后，抽{0}张牌。", "花瓣一碰就合拢。守灯人掰开一条缝，好让蛾子飞出去。", "art", "draw", 1],
	171:["摇篮", "奇数轮开始时，本轮获得{0}点力量。", "娘出海那年把摇篮吊上船梁。浪小了，爹还得伸手推两下。", "odd", "power", 1],
	174:["霜羽披风", "第2轮开始时，使敌方虚弱{0}轮。", "缝最后一排霜羽时，师傅往衣领里塞了块烘热的石头。", "second", "weak", 1],
	175:["冰钩", "每轮打出首张刃牌后，抽{0}张牌。", "冰面下钩出一串钥匙。钥匙的主人还在对岸凿冰。", "first_blade", "draw", 1],
	176:["雪铃项圈", "每轮首次刃牌接潮牌，恢复{0}点能量。", "领队的雪犬不肯出门，直到听见自己的小铃铛被系回去。", "blade_tide", "energy", 1],
	177:["冻云靴", "轮末若能量为零，下轮获得{0}点护盾。", "两只靴底都结了冰。送信人坐在坡顶，哧溜一下到了山脚。", "end_empty", "guard_next", 5],
	180:["烛泪台", "每轮首次打出本战移除的牌时，恢复{0}点能量。", "红蜡滴了一宿，凝成一条小路。小满拿指头走了一趟，正好到家。", "first_remove", "energy", 1],
	181:["焰纹宝扇", "每轮首次打出至少2费的牌后，追加{0}点穿盾伤害。", "扇子正面绣火，背面写着烤鱼要翻几次身。", "heavy", "pierce", 4],
	182:["灯芯剪", "每轮首次打出本战移除的牌时，抽{0}张牌。", "灯匠剪了一整条街的灯芯，回家才想起门前那盏。", "first_remove", "draw", 1],
	183:["赤铜香炉", "第3轮开始时，本战获得{0}点力量。", "青烟在炉盖上打了个卷。学徒踮起脚，给炉肚上的鹤添了朵云。", "round_three", "strength", 2],
}
# 原来的图集、存档仍按 6 格寻址。第 5、6 格停用，旧档读入时换为同一位的第 1、2 件。
const COUNT=4
const STRIDE=6

static func reserved(id)->bool:
	return id is int and id>=BASE and id<LIMIT

static func valid(id)->bool:
	return reserved(id) and (id-BASE)%STRIDE<COUNT

static func restore_id(id):
	if reserved(id) and not valid(id):return id-COUNT
	return id

static func pool(boss:int)->Array:
	var i=KEEPERS.find(boss)
	if i<0:return []
	var first=BASE+i*STRIDE
	return range(first,first+COUNT)

static func owner(id:int)->int:
	return KEEPERS[floori(float(id-BASE)/STRIDE)] if valid(id) else -1

static func rank(id:int)->int:
	return GRADE if valid(id) else 0

static func item(id:int)->Dictionary:
	if not valid(id):return {}
	var row=ITEMS[id]
	return {"name":row[0],"text":row[1].format([row[5]]),"lore":row[2]}

static func _claim(s:Dictionary,id:int,once:bool=false)->bool:
	var bag=s.extra_once if once else s.extra_turn
	if id in bag:return false
	bag.append(id)
	return true

static func _apply(f,id:int):
	var s=f.s
	if s.outcome!="":return
	var row=ITEMS[id]
	var n=Tune.relic(id,row[5])
	match row[4]:
		"draw":f._draw(n)
		"draw_next":s.extra+=n
		"energy":s.energy+=n
		"guard":f._shield(n)
		"damage":f._damage(n)
		"pierce":f._damage(n,true)
		"next":s.next+=n
		"repeat":s.repeat+=n
		"retain":s.hold=maxi(n,s.hold)
		"strength":s.pow+=n
		"power":s.temp+=n
		"weak":s.weak+=n
		"open":s.open+=n
		"heal":f._heal(n)
		"future":s.future+=n
		"guard_next":s.slow+=n
		"keep":
			# 剩盾保留通过轮末护盾衰减统一结算，不重复发盾。
			s.keep_limit=n
		"ram":f._damage(mini(s.block,n))
		"bank":s.future+=mini(s.energy,n)
		"convert":s.slow+=s.energy*n
		"rest":s.slow+=n*(s.hand.size()-s.hand.count("wet"))
		"study":
			if s.hand.size()-s.hand.count("wet")>=2:s.extra+=n
		"fetch_power","fetch_heavy":
			for i in range(s.draw.size()-1,-1,-1):
				if n<=0 or s.hand.size()>=f.book.HAND_LIMIT:break
				var card=f.book.card(s.draw[i])
				if (card.kind=="power" if row[4]=="fetch_power" else card.cost>=2):
					if i==s.draw.size()-1:s.known_top=""
					s.hand.append(s.draw.pop_at(i))
					n-=1

static func begin(f):
	var turn=f.s.turn
	for id in f.s.relics:
		if not valid(id):continue
		match ITEMS[id][3]:
			"start","opening":
				if turn==1:_apply(f,id)
			"early":
				if turn<=2:_apply(f,id)
			"begin":_apply(f,id)
			"odd":
				if turn%2==1:_apply(f,id)
			"even":
				if turn%2==0:_apply(f,id)
			"second":
				if turn==2:_apply(f,id)
			"round_three":
				if turn==3:_apply(f,id)
			"third_round":
				if turn%3==0:_apply(f,id)

static func broken_guard(f):
	for id in f.s.relics:
		if valid(id) and ITEMS[id][3]=="break" and _claim(f.s,id):_apply(f,id)

static func played(f,card:Dictionary,color:int,prior:Dictionary):
	var s=f.s
	for id in s.relics:
		if not valid(id):continue
		var when=ITEMS[id][3]
		var ready=false
		match when:
			"first_blade":ready=color==0
			"first_tide":ready=color==1
			"first_star":ready=color==2
			"first_guard":ready=s.block>prior.shield
			"first_hit":ready=f.Formation.health_total(s)<prior.health
			"first_light":ready=card.cost==0
			"first_paid":ready=card.cost>0
			"pair_paid":ready=s.played==2 and s.free==0
			"same_pair":ready=s.played==2 and prior.last==color
			"tide_blade":ready=prior.last==1 and color==0
			"blade_tide":ready=prior.last==0 and color==1
			"opening_hit":ready=f.Formation.health_total(s)<prior.health
			"third_blade":ready=s.played==3 and color==0
			"first_double","same":ready=prior.last==color
			"first_mix","alternate":ready=prior.last>=0 and prior.last!=color
			"first_remove":ready=card.fx.any(func(op):return op[0]=="ex")
			"power":ready=card.kind=="power"
			"heavy":ready=card.cost>=2
			"second_card":ready=s.played==2
			"third":ready=s.played==3
			"hit_many":ready=prior.get("multi",false)
			"empty":ready=s.hand.is_empty()
		if not ready:continue
		if _claim(s,id,when=="opening_hit"):_apply(f,id)

static func combo(f,major:int):
	for id in f.s.relics:
		if not valid(id):continue
		var when=ITEMS[id][3]
		if when in ["combo","opening_combo"] or (when=="three_colors" and major<0):
			if _claim(f.s,id,when=="opening_combo"):_apply(f,id)

static func ability(f):
	var s=f.s
	for id in s.relics:
		if not valid(id):continue
		var when=ITEMS[id][3]
		if when in ["art","opening_art"] or (when=="even_art" and s.turn%2==0):
			if _claim(s,id,when=="opening_art"):_apply(f,id)

static func after_attack(f):
	var s=f.s
	s.erase("keep_limit")
	for id in s.relics:
		if not valid(id):continue
		match ITEMS[id][3]:
			"clean":
				if s.clean:_apply(f,id)
			"hurt":
				if s.taken>0:_apply(f,id)
			"first_hurt":
				if s.taken>0 and _claim(s,id,true):_apply(f,id)
			"two_empty":
				if s.energy==0 and s.played==2:_apply(f,id)
			"end_empty":
				if s.energy==0:_apply(f,id)
			"end_spare":
				if s.energy>0:_apply(f,id)
			"end_hand":_apply(f,id)
			"end_shield":
				if s.block>0:_apply(f,id)
