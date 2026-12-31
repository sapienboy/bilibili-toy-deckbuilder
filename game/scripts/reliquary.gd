extends RefCounted
const Tune=preload("res://scripts/tuning.gd")
## These objects add situational conversions without changing draw order at reward time.
const Shore=preload("res://scripts/shore_return.gd")
const Gifts=preload("res://scripts/keeper_gifts.gd")
const ITEMS=[
["余烬火柴","打出付费牌后，若能量为零，获得3点护盾。每轮限一次。","来借火的姑娘浑身滴水。她划着一根，照了照那条鱼，又吹了。“它亮着呢，省一根。”"],
["空潮瓶","每轮首张牌是零费牌时，获得5点护盾。","瓶口朝东，能听见退潮后的沙滩。朝西试试，那个卖蛤蜊的可会讲价了。"],
["系帆结","每战首轮打出第2张牌后，对当前目标造成4点穿盾伤害。","头一个结拴住船，第二个留给落水的人。梁家姑娘把绳尾打满了结，长长拖在水里。"],
["南风哨","每轮首次集戳后，若手牌少于3张，抽2张牌。","衔在嘴里，南风便替你开口。有人试着吹了个不成调的小曲，隔岸接上了后半截。"],
["三棱镜","每次合印后，下次牌击首段多4点伤害。","隔着棱镜，归岸的红、放海的青、守灯的紫各自流开。三色交叠处，浮出一行小字。"],
["倒刺钩","挡下全部攻击且仍有护盾时，对当前目标造成5点穿盾伤害。","钓上过一只攥紧的手。老渔翁吓得丢了竿，那只手倒先松开，把竿子递还给他。"],
["朱批","每轮首次合印时，获得3点护盾，下次牌击首段多3点伤害。","沈局长的朱笔批过一件怪案。灯鱼夜闯城门，免罚。放它进城，跟着走，必有失火。"],
["第二枚邮票","每轮打出第2张牌后，抽1张牌。","“倘收信的人搬走了，劳驾再送一程。”下面粘着钱不够时拿来凑数的一枚乳牙。"],
["定风针","第2轮和第4轮开始时，使敌方虚弱1轮。","把针尖指向大浪，浪头就散成雨。掌灯人教徒弟练这招，先得在雨里站足一个梅季。"],
["黄昏铃","战斗胜利时若生命低于一半，额外恢复6点生命。","粥铺收摊的铃声。小满出门巡夜，一里外听见响，总要回头喊一句，“给我留点锅巴！”"],
["拾荒筐","战斗胜利时，每张本战移除的牌额外获得2枚邮贝，最多10枚。","筐底的碎纸能拼出一张废邮票。上头画着槐花街的早市，桥头站着个提灯的姑娘。"],
["三脚灯架","本战每集戳3次，获得5点护盾，下次牌击首段多5点伤害。","三条腿长短不齐，怎么都摆不平。搁船帮上试试，船往哪边倾，它便自己换一条腿撑着。"],
["燕归巢","开战时，获得2羽。每战首次燕返时，再获得1羽。","燕儿跟着阿翎的红围巾跑了三条街。她站住一瞧，巢里那截红线，分明是自己小时候的发带。"],
["剑绦","每次燕返后，下次牌击首段多5点伤害。","剑穗上打着个歪扭的活结。娘只教过一回，阿翎急着学御剑，点头点得太快。"],
["风折尺","每轮首次追斩后，额外获得2羽。","白天量衣裳，夜里量风。划着阿翎身高的那一格，风每年都比前一年高一指。"],
["三羽簪","集戳时若至少有3羽，消耗3羽，追斩一次。","簪头三只小雀，两只往前飞，一只总回头。阿翎拿钳子掰直了它。次日一早，它又转了过去。"],
["薄冰鞘","每次燕返时，获得5点护盾。","春分过了，鞘里还藏着块薄冰。阿翎舍不得化开来，冰里冻着娘留给她的一颗糖山楂。"],
["赤缎刀谱","每轮首次打出多段攻击的刃牌后，使敌方获得1轮破绽。","末页画着几条小巷。每练完一式换一条路走，都能赶在饭菜凉透前回家。"],
["铅浮标","集戳时若空舱，装入5舱。","有年风大，钟伯在铅皮里塞了个字条。“走丢的朝这儿游。来不及了就揪我胡子。”"],
["海盐钉","回澜炮将舱转成护盾时，获得3棘。","沉船捞上来十七根钉，钟伯用它们给渡口的孩子钉了条长凳。最后一颗总是松。"],
["打捞爪","每次回澜炮后，获得5点护盾。","铁爪打捞了七日，捞上一枚白贝扣。轮机长的衣裳缺的那颗，好像也是这么大。"],
["潮线尺","每轮开始时，每有6舱，获得2点护盾。不消耗舱。","水痕旁深深浅浅全是指印。当时海水没过了舷墙，孩子们还记得排着队，一个挨一个上船。"],
["锈羽扣","打出牌后若至少有4舱，获得3棘。每战限一次。","舱门最后一次打开，挤出来的是只裹着红绸的木箱。箱里十七封平安信，字都洇了。"],
["回响甲","无伤接下敌人攻击后，立即装入3舱，下轮获得2点护盾。","从沉船上拆下的舷板。拿指节敲一下，甲里便有人答一声“到”。钟伯夜里不敢翻身。"],
["梦网","开战时，获得4墨。","砚璃最初拿这网捞噩梦，十网有九网是尿床。她学会了晒被子，后来才学会解咒。"],
["入梦香","每次拓梦后，获得1墨。","守潮巫女入梦前点的香。有人闻见雪松，砚璃闻见外婆刚掀开蒸笼，豆沙从包子缝里冒出来。"],
["梦游灯","每战首次拓梦时，恢复1点能量。","砚璃起身，草席边绕了一圈湿脚印。小小的，脚趾缝里沾着沙，正好能套进她儿时的鞋。"],
["焚香炉","敌人行动后，每有2墨，下轮获得1点护盾。","香灰里有颗小火星，不烧纸，不烫手。往上吹口气，便有个孩子催道，“再许个愿！”"],
["影印纸","每轮打出首张星牌时，额外获得2墨。","把梦压在纸上留个底。砚璃留了七年的底，才发现每张纸的背面都画着同一把钥匙。"],
["守夜盏","每战首次合印时，获得5墨。","每到三更，灯就往床里挪一寸。砚璃没法子，只得让出半个枕头。怪了，灯也会打鼾。"],
["响鱼骨","开战时，获得1铃和2筹。","摇一摇，像油锅里炸小鱼。橘九满城找，卖鱼的指着它脖子笑了半天。"],
["铜孔钱","顺爪抽到原本的零费牌时，额外获得2筹。","从钱眼里看出去，满街人都长了猫耳朵。难怪隔三堵墙说的闲话，第四堵墙都知道。"],
["护身猫眼","顺爪抽到付费牌时，下轮获得6点护盾。","育婴堂门口捡的。从细缝往里瞧，能瞧见那年门里有十二个孩子，正合力去抬那根门闩。"],
["小算盘","每轮打出首张付费牌后，若手中没有零费牌，获得1筹和3点护盾。","鱼干进十二，出十二，结余一尾。橘九算了四遍，坚定不移地把那尾鱼装进自己口袋。"],
["偷闲枕","每轮首次响铃后，获得5点护盾。","看门大爷给的枕头，正面绣“当值”，翻过来绣“勿扰”。人家也是当过差的。"],
["金线鱼竿","每次顺爪后，下轮多抽1张牌。","金线另一头系着窗铃。孩子们一钓一个准。橘九发誓下回再不咬钩，除非换条更大的鱼。"],
["钟芯","每战首次破盾时，获得6点护盾。","蟹神刚学敲钟那会儿，爬到顶上得费半日工夫。钟芯上那排梯子，是梁家姑娘替它搭的。"],
["换向翼","每轮首次打齐三种花色时，恢复1点能量。","金翼鸟王换下的第一对翅膀。风向变了，鸟儿不必掉头，只消把心里想去的地方换一换。"],
["回声线偶","每战打出首张星牌时，使敌方虚弱2轮。","女王指上最后一根线牵着戏台下的摇篮。散了场，她得哄一个比自己大两百岁的孩子入睡。"],
["第五刻","第5轮开始时，获得2点能量并抽1张牌。","守钟人私藏的一刻光阴。拆封一看，他用来在溪边洗脚，看一条鱼啄自己的脚趾头。"],
["鲸眠石","每次合印时，获得5点护盾。","白骨小鲸夜里枕过的石头。闻闻石上那圈浅绿，月下草甸，正是这个味道。"],
["龙门夜珠","首轮若未失血，第2轮开始时获得12点护盾。","天海龙把夜珠滚在门槛上，给门后那位解闷。好些年，珠子只往一个方向滚。"],
["失声铜片","首轮每打出一张刃牌，下次牌击首段多2点伤害。","饕钟吞下整条槐花街的门牌，偏在粥铺这块上崩了颗牙。门牌背后还有个小字，赊。"],
["封潮符","每战首次合印时，获得8点护盾。","缄海夜叉欠梁小满一声谢。那时姑娘见它说不出话，以为它害了风寒，端来一大碗姜汤。"],
["破云金翎","第2轮打出首张牌后，返还该牌的费用，最多2点能量。","风君每天拔一根，替船上的小徒弟裁纸笔。孩子们把一轮红日画成了蛋黄。"],
["裁风剪","每轮首次集出刃邮、潮邮或星邮时，对当前目标造成5点穿盾伤害。","鸢后的大剪刀只剪得断风。每年寒衣节，她照着旧袄的样子，给远行的人剪件暖和的。"],
["半面傩","打出牌后若敌方有破绽，抽2张牌。每战限一次。","双生傩母合用一张脸，谁先醒谁戴。难怪戏场里头，半夜三更就有人吊嗓子。"],
["月绣针","打出牌后若手牌已空，抽1张牌。每轮限一次。","绣娘管这针叫鹊桥。月落时走针，夫妻隔了生死，也能在针眼里望上一眼。"],
["止漏砂","每战首次打出3费牌时，获得12点护盾。","斗枢沙漏里混着一粒米。十三年前那一分钟，老梁举着粥勺没舍得搁下。"],
["判官笔","每轮打出第3张牌后，下次牌击首段多4点伤害。","判官审过一个擅改契约的老头。翻案卷，供词只剩“明早”二字，日子一天一天往后改。"],
["沉日罗盘","每战首次合印时，造成10点穿盾伤害。","舟冢最老的船供着一只罗盘。针尖死死指着灶间。厨子把锅一背，罗盘跟着他走。"],
["流光星螺","第3轮开始时，多抽2张牌并获得5点护盾。","把螺按在枕边，能听见沉星哄鲸睡觉。唱完一遍它先睡着了，倒累鲸去捞它。"],
["霜角","每战首次失血后，下轮获得12点护盾。","应龙幼时脱下的角，凿冰透气最管用。冰窟窿周围，至今有鱼排着队往外瞧。"],
["烛龙印","每战首次集戳时，恢复1点能量，下次牌击首段多6点伤害。","烛龙合眼前在门楣上一按，给过夜的人留半截烛火。那火不烧油，烧的是将明未明的天光。"]
]
const KEEPERS=[11,12,13,14,15,16,100,101,102,103,104,105,106,107,108,109,110,111]
static func catalogue()->Array:
	var ids=range(Gifts.BASE)
	for enemy in Gifts.KEEPERS:ids.append_array(Gifts.pool(enemy))
	ids.append_array(range(Gifts.LIMIT,190))
	return ids

static func pool(hero:int,unlocks:Dictionary={}) -> Array:
	var ids=range(36)+range(36+6*hero,42+6*hero)
	for i in KEEPERS.size():
		if KEEPERS[i] in unlocks.get("bosses",[]):ids.append(60+i)
	return ids
static func keeper(i:int)->int:
	if Gifts.reserved(i):return Gifts.owner(Gifts.restore_id(i))
	return KEEPERS[i-60] if i>=60 and i<78 else -1

static func item(i:int) -> Dictionary:
	i=Gifts.restore_id(i)
	if Shore.is_gift(i):
		return preload("res://scripts/relic_qualities.gd").entry(i,Shore.ITEMS[i-Shore.GIFT],3)
	if Gifts.valid(i):
		var info=Gifts.item(i)
		var quality=preload("res://scripts/relic_qualities.gd")
		var rank=Gifts.rank(i)
		return quality.entry(i,[info.name,info.text],rank)
	var a=ITEMS[i-24]
	return preload("res://scripts/relic_qualities.gd").entry(i,a)
static func fragment(i:int) -> String:
	i=Gifts.restore_id(i)
	if Shore.is_gift(i):return Shore.ITEMS[i-Shore.GIFT][2]
	if Gifts.valid(i):return Gifts.item(i).lore
	return ITEMS[i-24][2]
static func setup(s:Dictionary):
	s.merge({"extra_once":[],"extra_turn":[]},false)
static func _first(s,id:int,per_turn=true):
	var marks=s.extra_turn if per_turn else s.extra_once
	if not id in s.relics or id in marks: return false
	marks.append(id)
	return true
static func begin(f):
	var s=f.s
	s.extra_turn.clear()
	if s.outcome!="":return
	if s.turn==1:
		if 36 in s.relics:s.feather=mini(6,s.feather+Tune.relic(36,2))
		if 48 in s.relics:f._gain(Tune.relic(48,4))
		if 54 in s.relics:
			f._gain(Tune.relic(54,1))
			s.chips=mini(8,s.chips+Tune.relic(54,2,1))
	if 32 in s.relics and s.turn in [2,4]:s.weak+=Tune.relic(32,1)
	if 45 in s.relics:f._shield(floori(s.cargo/6.0)*Tune.relic(45,2))
	if 63 in s.relics and s.turn==5:
		s.energy+=Tune.relic(63,2)
		f._draw(Tune.relic(63,1,1))
	if 65 in s.relics and s.turn==2 and not s.hurt:f._shield(Tune.relic(65,12))
	if 75 in s.relics and s.turn==3:
		f._draw(Tune.relic(75,2))
		f._shield(Tune.relic(75,5,1))
	Gifts.begin(f)
static func broken_guard(f):
	if _first(f.s,60,false):f._shield(Tune.relic(60,6))
	Gifts.broken_guard(f)
static func played(f,card:Dictionary,color:int,prior:Dictionary):
	var s=f.s
	if s.outcome!="":return
	if s.energy==0 and card.cost>0 and _first(s,24):f._shield(Tune.relic(24,3))
	if s.played==1 and card.cost==0 and 25 in s.relics:f._shield(Tune.relic(25,5))
	if s.turn==1 and s.played==2 and 26 in s.relics:f._damage(Tune.relic(26,4),true)
	if s.played==2 and 31 in s.relics:f._draw(Tune.relic(31,1))
	if s.cargo>=4 and _first(s,46,false):f._gain(Tune.relic(46,3))
	if s.flashes>0 and _first(s,38):s.feather=mini(6,s.feather+Tune.relic(38,2))
	if color==0 and prior.get("multi",false) and _first(s,41):s.open+=Tune.relic(41,1)
	if s.suits[2]==1 and color==2 and 52 in s.relics:f._gain(Tune.relic(52,2))
	if card.cost>0 and _first(s,57):
		if not s.hand.any(func(id):return f.book.card(id).cost==0):
			s.chips=mini(8,s.chips+Tune.relic(57,1))
			f._shield(Tune.relic(57,3,1))
	if s.chimes>0 and _first(s,58):f._shield(Tune.relic(58,5))
	if s.seen.size()==3 and _first(s,61):s.energy+=Tune.relic(61,1)
	if color==2 and _first(s,62,false):s.weak+=Tune.relic(62,2)
	if s.turn==1 and color==0 and 66 in s.relics:s.next+=Tune.relic(66,2)
	if s.turn==2 and s.played==1 and 68 in s.relics:s.energy+=mini(Tune.relic(68,2),card.cost)
	if s.open>0 and _first(s,70,false):f._draw(Tune.relic(70,2))
	if s.hand.is_empty() and _first(s,71):f._draw(Tune.relic(71,1))
	if card.cost==3 and _first(s,72,false):f._shield(Tune.relic(72,12))
	if s.played==3 and 73 in s.relics:s.next+=Tune.relic(73,4)
	if 186 in s.relics and s.played==3 and s.played_colors.size()==3 and s.played_colors[0]==color and s.played_colors[1]!=color:
		f._draw(Tune.relic(186,1))
		s.cut+=Tune.relic(186,5,1)
	if prior.get("sealed_before",false) and _first(s,188):
		if color==0:f._damage(Tune.relic(188,9),true)
		else:
			f._shield(Tune.relic(188,5,1))
			f._draw(Tune.relic(188,1,2))
	Gifts.played(f,card,color,prior)
static func combo(f,major:int):
	var s=f.s
	if s.outcome!="":return
	if s.combos==1 and s.hand.size()<3 and 27 in s.relics:f._draw(Tune.relic(27,2))
	if major<0:
		if 28 in s.relics:s.next+=Tune.relic(28,4)
		if _first(s,53,false):f._gain(Tune.relic(53,5))
	if 35 in s.relics and s.triggers%3==0:
		f._shield(f.book.values.tripod)
		s.next+=f.book.values.tripod
	if 39 in s.relics and s.feather>=Tune.relic(39,3):
		s.feather-=Tune.relic(39,3)
		f._flash()
	if 42 in s.relics and s.cargo==0:s.cargo=Tune.relic(42,5)
	if major<0 and 64 in s.relics:f._shield(Tune.relic(64,5))
	if major>=0 and _first(s,69):f._damage(Tune.relic(69,5),true)
	if _first(s,77,false):
		s.energy+=Tune.relic(77,1)
		s.next+=Tune.relic(77,6,1)
	Gifts.combo(f,major)
static func ability(f,_i:int,_energy_before:int,caught:bool=true,turned:int=0):
	var s=f.s
	if s.outcome!="":return
	if 30 in s.relics and _first(s,30):
		f._shield(Tune.relic(30,3))
		s.next+=Tune.relic(30,3,1)
	if _first(s,67,false):f._shield(Tune.relic(67,8))
	match s.hero:
		0:
			if _first(s,36,false):s.feather=mini(6,s.feather+Tune.relic(36,1,1))
			if 37 in s.relics:s.next+=Tune.relic(37,5)
			if 40 in s.relics:f._shield(Tune.relic(40,5))
		1:
			if 43 in s.relics and turned>0:f._gain(Tune.relic(43,3))
			if 44 in s.relics:f._shield(Tune.relic(44,5))
		2:
			if 49 in s.relics:f._gain(Tune.relic(49,1))
			if _first(s,50,false):s.energy+=Tune.relic(50,1)
		3:
			if 59 in s.relics:s.extra+=Tune.relic(59,1)
			if caught and s.win_bet and 55 in s.relics:s.chips=mini(8,s.chips+Tune.relic(55,2))
			if caught and not s.win_bet and 56 in s.relics:s.slow+=Tune.relic(56,6)
			if s.chimes>0 and _first(s,58):f._shield(Tune.relic(58,5))
	if _first(s,74,false):f._damage(Tune.relic(74,10),true)
	Gifts.ability(f)

static func after_attack(f):
	var s=f.s
	if s.outcome!="":return
	if s.clean and 47 in s.relics:
		s.cargo=mini(24,s.cargo+Tune.relic(47,3))
		s.slow+=Tune.relic(47,2,1)
	if 51 in s.relics:s.slow+=floori(s.resource/2.0)*Tune.relic(51,1)
	if s.taken>0 and _first(s,76,false):s.slow+=Tune.relic(76,12)
	if s.clean and s.block>0 and 29 in s.relics:f._damage(Tune.relic(29,5),true)
	if s.taken>0 and _first(s,187,false):
		s.slow+=mini(Tune.relic(187,18,1),s.taken)
		s.extra+=Tune.relic(187,1)
	if 189 in s.relics and s.stamps.size()==1:s.future+=Tune.relic(189,1)
	Gifts.after_attack(f)
static func win(f):
	var s=f.s
	if 33 in s.relics and s.hp*2<s.max_hp:f._heal(Tune.relic(33,6))
	if 34 in s.relics:s.bonus_gold+=mini(Tune.relic(34,10,1),s.gone.size()*Tune.relic(34,2))
