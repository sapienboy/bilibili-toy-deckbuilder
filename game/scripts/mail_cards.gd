extends RefCounted
const Tune=preload("res://scripts/tuning.gd")
## One handwritten row per collectible card. Effects run left to right.
## A:B changes a value. 0:B adds a clause. >> replaces the printed sequence
## on upgrade (for example when an old condition is no longer necessary).
const Deck=preload("res://scripts/deck_prints.gd")
const Couriers=preload("res://scripts/courier_prints.gd")
const Links=preload("res://scripts/card_links.gd")
const Harbour=preload("res://scripts/harbour_prints.gd")
const Weave = preload("res://scripts/weave.gd")
const Powers = preload("res://scripts/powers.gd")
const PowerSet = preload("res://scripts/power_set.gd")
const Threads = preload("res://scripts/thread_cards.gd")
const Rhythm=preload("res://scripts/courier_rhythm.gd")
const SUITS = ["刃","潮","星"]
const RESOURCE = ["锋","棘","墨","铃"]
const INTRO = {
	"first":"若是本轮首张牌", "edge":"若上张是刃牌", "sea":"若上张是潮牌", "sky":"若上张是星牌",
	"fin":"打出后集齐三戳", "low":"生命不超过一半", "kill":"目标生命不超过一半",
	"late":"本轮已出至少2张牌时", "hurt":"上轮失血", "att":"主敌将攻击时",
	"idle":"主敌不攻击时", "crack":"敌方有破绽时", "foil":"目标有护盾时",
	"rich":"至少有2@时", "heavy":"至少5@", "bare":"自己没有护盾时", "safe":"自己有护盾时",
	"left":"留到轮末", "cross":"本轮已合印时", "dry":"能量为零", "tiny":"剩余手牌不超过2张时"
}
const EFFECTS = {
	"a":"造成#点伤害", "b":"获得#点护盾", "hit":"攻击2次，每次#点伤害",
	"multi":"攻击3次，每次#点伤害", "rain":"攻击5次，每次#点伤害",
	"pierce":"造成#点穿盾伤害", "draw":"抽#张牌", "open":"使敌方获得#轮破绽", "weak":"使敌方虚弱#轮",
	"e":"恢复#点能量", "future":"下轮多#点能量", "fresh":"下轮多抽#张牌",
	"temp":"本轮获得#点力量", "pow":"本战增加#点力", "steal":"本战敌人攻击降低#点",
	"heal":"恢复#点生命", "pay":"失去#点生命", "ex":"本战移除",
	"fuel":"获得#@", "hold":"剩余护盾保留#轮", "slow":"下轮获得#点护盾", "wait":"下轮造成#点穿盾伤害",
	"combo":"下次连招多造成#点伤害", "next":"下次牌击的首段多#点伤害",
	"stamp":"再盖#枚同色戳", "repeat":"下次牌击多打#次",
	"red":"每有1锋，追加#点伤害", "silk":"每点锋获得#点护盾", "spend":"耗尽锋，每点追加#点伤害",
	"sword":"本轮每打过1张刃牌，追加#点伤害", "speed":"本战每次追斩多造成#点伤害",
	"case":"本战每次追斩多得#点护盾", "flash":"追斩#次", "inkling":"本战每次追斩抽#张牌",
	"bash":"每2点护盾追加1点伤害", "slam":"按自身护盾值造成伤害，最多留40盾", "ram":"耗尽护盾，每点造成#点伤害",
	"thorn":"每1棘造成#点伤害", "shell":"每有1棘，获得#点护盾",
	"plate":"本战每出1张潮牌，获得#点护盾", "rust":"本战每轮开始获得#棘", "dock":"本战每段受击后获得#点护盾",
	"stay":"接下来#轮，棘不减少", "rage":"耗尽棘，每点追加#点伤害",
	"blot":"另造成墨值一半的伤害", "flare":"造成墨值#倍的伤害", "dream":"每有2墨，再获得1点护盾",
	"lit":"消耗一半墨，向上取整。每点追加#点伤害", "burn":"耗尽墨，每点追加#点伤害",
	"dye":"使墨翻倍，最多增加#墨", "frost":"接下来#轮，墨不减少",
	"mist":"本战每轮开始获得#墨", "drip":"本战每出1张刃牌，获得#墨",
	"run":"本轮每打过1张牌，追加#点伤害", "tail":"本轮已出牌每张获得#点护盾",
	"coin":"随机造成#点伤害或获得#点护盾", "twocoin":"掷两次，每次随机造成#点伤害或获得#点护盾",
	"free":"本轮每打过1张零费牌，追加#点伤害",
	"full":"每剩1张手牌，追加#点伤害", "bag":"每剩1张手牌，获得#点护盾",
	"chime":"本战每次响铃造成#点伤害", "den":"本战每次响铃获得#点护盾",
	"bell":"立即响铃#次", "zero":"本战每出1张零费牌，造成#点伤害", "swipe":"每有1铃，追加#点伤害",
	"swing":"下张付费牌打出后恢复#点能量", "returnhand":"下轮收回本牌"
}

static func build(current:bool=true) -> Dictionary:
	var collection = {}
	var effects=EFFECTS.duplicate()
	effects.merge(Weave.RULES)
	effects.merge(Rhythm.EFFECTS)
	effects.merge(Links.EFFECTS)
	var conditions=INTRO.duplicate()
	conditions.merge(Weave.CONDITIONS)
	conditions.merge(Rhythm.CONDITIONS)
	conditions.merge({"used":"本轮已合印时","early":"若是本轮前2张牌之一","other":"若与上张不同色"})
	for writer in [Couriers,Harbour]:
		effects.merge(writer.EFFECTS)
		conditions.merge(writer.CONDITIONS)
	for h in 4:
		var rows = (SETS[h].strip_edges()+"\n"+SECRETS[h].strip_edges()).split("\n", false)
		assert(rows.size() == 64, "角色%d牌数不符"%h)
		if current:
			var fresh=Deck.ROWS[h].strip_edges().split("\n",false)
			assert(fresh.size()==64+Threads.COUNT)
			for print_row in Threads.ROWS[h]:rows.append(print_row)
		var revisions=Deck.ROWS[h].strip_edges().split("\n",false) if current else rows
		for position in rows.size():
			# Slots 64–71 still belong exclusively to PowerSet.
			var i=position if position<64 else Threads.START+position-64
			var line = str(revisions[position]).strip_edges()
			var row = line.get_slice(" >> ",0).split(" ", false)
			assert(row[0]==rows[position].get_slice(" ",0),"重写后卡名与原画索引不符 %d_%02d"%[h,i])
			var rank = int(i>=4)+int(i>=24)+int(i>=40)+int(i>=49)
			if i>=Threads.START:rank=3
			elif i>=52:rank=[2,3,2,3,2,3,2,3,3,4,3,4][i-52]
			for plus in [false, true]:
				var suffix = "+" if plus else ""
				var id = "%d_%02d" % [h,i]+suffix
				var fx = []
				var desc = PackedStringArray()
				var tags=PackedStringArray()
				var print_ops=row.slice(3)
				if plus and " >> " in line:print_ops=line.get_slice(" >> ",1).split(" ",false)
				for op in print_ops:
					var pair = op.split(".")
					var condition = pair[0] if pair.size()==2 else ""
					var effect = pair[-1].split("=")
					var code = effect[0]
					var amount = _value(effect[1], plus) if effect.size()==2 else 1
					if amount==0 and effect.size()==2 and effect[1].begins_with("0:"):continue
					assert(effects.has(code) and (condition=="" or conditions.has(condition)), "未知效果"+op+" · "+id)
					var prefix = conditions[condition]+"，" if condition else ""
					if condition=="first" and code=="wake":prefix="先手且"
					if condition=="reprise":
						var ink=row[2]
						prefix="连出%s、非%s、%s时，"%[ink,ink,ink]
					if condition=="left":
						assert(code in ["future","fresh","slow","wait"])
						prefix="留到轮末，"
					if code=="returnhand":assert(amount==1 and condition!="left" and not print_ops.has("ex"))
					if Tune.enabled:
						amount=Tune.effect(id,tags.size(),code,amount,(prefix+effects[code]).replace("@",RESOURCE[h]))
					var effect_words=effects[code]
					# An extra strike and an increase to the first strike are different effects.
					if condition!="" and code=="a" and ("a" in tags or "hit" in tags):effect_words="再造成#点伤害"
					elif condition!="" and code=="b" and "b" in tags:effect_words="再获得#点护盾"
					if code in ["hit","multi"] and "a" in tags:effect_words="再"+effect_words
					var text=prefix+effect_words.replace("#",str(amount))
					if code in ["echo_left","echo_right"] and amount==1:text=text.trim_suffix("1次")
					tags.append(code)
					desc.append(text.replace("@", RESOURCE[h]))
					if code=="twocoin":
						fx.append(["coin",amount,condition])
						fx.append(["coin",amount,condition])
					else:fx.append([code, amount, condition])
				var grants=Powers.continuous(fx)
				if not grants.is_empty():
					assert(fx.any(func(op):return op[0]=="ex"),"能力牌不能重复洗回")
					if desc.has(EFFECTS.ex):
						tags.remove_at(desc.find(EFFECTS.ex))
						desc.remove_at(desc.find(EFFECTS.ex))
				collection[id] = {"id":id, "name":row[0]+suffix, "hero":h, "rank":rank,
					"kind":"card" if grants.is_empty() else "power","grants":grants,"passive":Powers.text(grants),
					"cost":Tune.cost(id,_value(row[1],plus)), "suit":SUITS.find(row[2]),
					"tags":tags,"clauses":desc,"text":_face_text(id,fx,desc,current), "art":i, "fx":fx}
	PowerSet.append_to(collection,effects if current else {},RESOURCE)
	return collection

static func _face_text(_id:String,fx:Array,desc:PackedStringArray,current:bool)->String:
	# Print guaranteed guard first. The resolution order and the workshop's
	# indexed fields stay intact, including the first-guard stamp.
	if current and desc.size()==2 and fx[0][0] in ["pump","dream"] and fx[1][0]=="b":
		return desc[1]+"。"+desc[0]+"。"
	return "。".join(desc)+"。"

static func _value(value: String, plus: bool) -> int:
	var values = value.split(":")
	return int(values[-1] if plus else values[0])

## Two dispatches per sea. They only enter later voyages of the courier who earned them.
const SECRETS = [
"""
暮钟余振 1 潮 b=6:9 att.feather=1 follow.flash=1
失巢 1 刃 a=7:10 winged.open=2 quill=1
云梯一跃 0 星 alt=2 stance.draw=1:2 ex
倒飞鱼 2 刃 hit=6:8 flock=3:4
后台藏刃 1 潮 b=7:10 sea.fuel=2 stance.feather=1
散场雨 1 星 alt=1 wing=2:3 stamp=1
迟一瞬 0 星 future=1 winged.draw=1:2 ex
昨日急递 1 刃 a=7:9 follow.repeat=1 ex
鲸跃 2 刃 pierce=12:16 winged.flash=1 alt=1
星图折痕 1 星 feather=4:6 speed=2 inkling=1 ex
霞光返刃 1 潮 b=9:13 cross.flash=1
龙门绝笔 3 刃 hit=10:13 flock=4:5 flash=1
""",
"""
沉锚试深 1 星 ballast=4:6 slow=5
钟腹回响 2 刃 bash a=10:14 heavyhold.hold=1
借风抬船 0 潮 store=5:7 draw=1 ex
甲板竞价 1 潮 b=8:12 double=1 anchored.hold=1
绣甲 1 潮 b=6:9 fuel=1 spiked.ballast=4
借身上场 1 刃 thorn=2:3 anchored.slam
缆轮 1 星 draw=2:3 store=6
沉铁摆锤 2 刃 a=9:13 raft=3 double=1
鲸肋支架 2 星 ballast=9:12 rust=1 ex
十八次点名 1 星 stay=3:5 return=4 dock=1 ex
龙牙铳 2 刃 hit=6:8 surge=4:5
破晓铁舟 3 潮 b=14:18 shell=2 slam
""",
"""
水井回音 1 星 fuel=2:4 fire=2 wash=1
螺中梦语 1 潮 b=6:8 asleep.lucid=2 pause=1
穿风针 0 刃 a=2:5 spentash.fuel=3 ex
云市蜃影 2 星 bud=9:12 mirror=2
替身梦 1 潮 b=7:10 mature.wash=5
血色戏单 1 刃 a=5:8 lit=2 feed=3
凝时瓶 1 星 pause=2 bud=5:8
逆时之露 1 潮 b=7:9 wake=2 frost=1
星坠海床 2 刃 mirror=4:5 burn=1
梦海潮汐 2 星 fog=2 mist=2:3 fire=4 ex
寒鳞剥落 1 刃 pierce=7:10 soot=1
万灯入梦 2 星 bud=10:14 feed=6 mirror=3
""",
"""
檐下响铃 0 潮 b=4:6 betok.deal=1 ex
灯市收摊 1 刃 a=7:9 worth=2 ante=2
云间跳板 0 星 fare fuel=1:2 ex
空手捞月 1 星 tiny.draw=3:4 bell=1 ex
猫脸谱 1 潮 b=6:9 raise=2 betfail.draw=1
鱼戏灯 1 刃 a=4:7 chain=3 bellrang.stake=1
慢半拍 0 星 coinbag=1:2 plan ex
偷走一刻 1 潮 b=7:11 roll=1 hedge=1
猫眼星图 1 星 pocket=1 draw=1:2 fare
小鱼星座 2 刃 multi=4:6 full=3 stake=1
逆鳞鱼汤 1 潮 b=6:8 free=3 betok.draw=2
金鳞化龙 2 刃 hit=6:9 chain=4 ante=4
"""
]

const SETS = [
"""
燕尾斩 1 刃 a=7:10
朱印封缄 1 潮 b=7:10 fuel=1
追星剑 1 星 a=5:8 draw=1 alt=1
穿云破 2 刃 hit=8:11 winged.wing=1
迎风出剑 1 刃 a=7:10 first.a=5 stance.feather=2
双城急件 1 星 fuel=2:3 draw=1 alt=1
飞檐走壁 0 潮 b=4:6 edge.fuel=1 alt=1
截矢 1 潮 b=6:9 att.feather=2
灼羽 1 刃 a=6:9 fuel=1 winged.open=1
烫金手套 1 潮 b=4:7 silk=2 wing=1
错刃 1 刃 hit=4:5 crack.feather=2
焚信 0 星 pay=2 fuel=2:3 feather=1
环锋 1 刃 a=5:7 red=2:3 quill=1
花下雀 1 星 b=5:8 edge.draw=2 alt=1
熔锋 2 刃 pierce=16:21 foil.open=1 quill=1
交剪 1 刃 a=6:9 sea.a=5 alt=2
残阳 1 潮 b=7:10 low.fuel=2 winged.draw=1
悬锋 1 星 wait=9:12 fuel=1 feather=2
逆风寻路 0 星 draw=1:2 tiny.b=4 ex
流焰 1 刃 a=6:8 flock=2:3
一声笛 1 星 draw=2:3 future=1
纸鸢翼 1 潮 b=5:8 sky.feather=2 wing=1
赤羽飞书 0 刃 a=3:5 draw=1 follow.feather=2 ex
骤雨 1 刃 stance.temp=2 multi=2:3
梅落一式 2 刃 a=8:12 spend=6:8 winged.draw=1
猎隼 1 星 fuel=2 next=4:6 dives=2
缠缨 1 潮 b=7:10 weak=1:2 quill=1
出征鼓 1 星 speed=3:5 bird=1 ex
归巢双燕 1 刃 hit=4:6 edge.fuel=1 fletch=1
火烧云 2 刃 a=13:18 open=2 stance.feather=2
落红盾 1 潮 b=5:8 sword=3:4 follow.wing=1
星火驿道 1 星 case=5:7 ex
碎印 1 刃 a=6:9 open=1
回风轮 1 潮 b=7:9 stamp=1 alt=2
断桥诀 0 星 pay=3 e=1:2 ex
满月斩 2 刃 a=15:19 fin.a=8 crack.stitch=1
烛尖舞 1 星 inkling=1:2 feather=2 ex
牵红线 1 潮 b=6:9 hurt.flash=1 fletch=1
逐日贯虹 2 刃 pierce=14:19 red=3:4
折金扇 1 星 next=8:12 draw=1 stitch=1
陨星急雨 2 刃 crack.temp=1 rain=4:5
七剑叠影 1 刃 a=5:8 sword=6:8 alt=1
燎天羽 1 星 temp=3:5 fuel=3 ex
分海 2 刃 hit=9:12 frag=1
借一刻 0 星 e=1 draw=2:3 ex
红衣掠影 1 潮 b=10:14 fuel=3 alt=2
破笼 1 刃 flash=1 a=6:10 follow.feather=2
太阳雨 1 星 stamp=2 fuel=2:3 ex
木棉不落 2 潮 b=13:18 flash=1 wing=2
凤还巢 2 星 flash=2:3 heal=6 ex
断天光 3 刃 a=18:23 spend=11:14 flock=4:5
那声阿翎 1 星 speed=5:8 case=5:8 fuel=4 ex
""",
"""
破浪锚 1 刃 a=7:10 fuel=1
稳舵 1 潮 b=7:10 spiked.ballast=2
值夜 1 星 b=5:7 draw=1 ballast=2
撞角 1 刃 a=5:8 bash heavyhold.fuel=2
盾面突击 1 刃 a=6:8 safe.a=5 store=3
深潜盔 1 潮 b=7:10 idle.future=1 idle.ballast=4
藤壶拳 1 刃 a=5:7 thorn=1:2 boiler=1
船舷垒 2 潮 b=12:16 hold=1
缚链 1 星 a=4:7 weak=1 ballast=3
破空叉 2 刃 pierce=13:18 heavyhold.open=2
入水 0 潮 b=3:5 fuel=1 emptyhold.ballast=2
水手结 1 星 b=4:6 fuel=2 double=1
引航浮标 1 星 draw=1:2 slow=6
抛锚 1 刃 a=7:10 att.b=4 store=4
蛟鳞甲 1 潮 b=4:6 shell=1 pump=5
溅火 0 刃 a=3:5 safe.fuel=1 anchored.ballast=2
舷炮 2 刃 a=10:13 open=1 raft=2
格箭 1 潮 b=6:9 att.fuel=1 anchored.draw=1
铁球 2 刃 a=12:16 surge=3:4
急流 1 潮 b=5:7 sea.draw=1:2 ballast=2
修船锤 1 潮 b=7:10 slow=3 pump=6
白鸥号 0 星 draw=1 fresh=1:2 ex
满帆 1 星 fuel=3:4 e=1 boiler=2 ex
守灯台 1 潮 b=4:7 att.b=6 idle.store=7
穿甲矛 1 刃 pierce=8:11 foil.a=6 double=1
海上堡垒 2 潮 b=13:18 stay=2 store=4
深潜钟 1 星 b=5:7 hold=2 ballast=5
黑潮炮 2 刃 a=11:15 slam
齐桨 1 刃 hit=4:6 safe.b=3 anchored.fuel=2
珊瑚墙 1 潮 b=6:9 fuel=3 boiler=2
鱼骨锯 1 刃 a=3:5 thorn=2:3 drain=1
鲸油灯 1 星 rust=1:2 bilge=2 ex
断龙骨 2 刃 ram=2:3
避风港 1 潮 b=9:12 idle.draw=2 ballast=3
雾港烟斗 0 星 heal=4:6 fuel=2 ex
铰颚鲨 2 刃 multi=5:7 rich.open=1
黄铜镜 1 潮 double=1 fuel=2:4 shell=2
冰川 2 潮 b=14:19 weak=2 anchored.hold=1
撕咬群 1 刃 a=4:6 rage=4:5
风暴旗 1 星 plate=3:5 ballast=6 ex
海皇宫 2 星 b=11:16 hold=3 fuel=3 store=6
蒸汽重炮 2 刃 hit=6:8 launch=1:2
断崖 1 潮 b=10:14 hold=1 pump=8
海眼 1 潮 b=6:9 stay=3 fuel=3
归航残舰 1 星 dock=2:3 return=3 ex
鲸骨三叉 2 刃 multi=5:7 thorn=2
深渊巨口 2 刃 a=10:14 rage=5:7
负岛龟 2 潮 b=11:15 shell=3 boiler=2
敬无名者 1 星 fuel=5:7 heal=5 ex
铁壁骑鲸 3 刃 b=14:20 slam
巨兽脊 2 潮 b=17:23 rust=3 ballast=6 ex
长夜不熄 1 星 hold=8:12 plate=3:5 ex
""",
"""
刺墨 1 刃 a=6:9 fuel=2 asleep.fire=1
月纱 1 潮 b=6:9 fuel=1 lucid=1
点梦 1 星 a=4:6 draw=1 wash=2
焚梦 2 刃 a=9:12 lit=2:3
绀潮问卜 1 星 draw=2:3 fuel=1
毒针 0 刃 a=2:4 fuel=1
封存一梦 1 星 fuel=3:5 bud=4
夜游灵 1 潮 b=5:8 rich.draw=1 asleep.pause=1
醉莲 1 刃 a=7:10 heavy.weak=1 fire=2
幽鳞 1 刃 hit=3:4 fuel=2 asleep.mirror=1
噩梦挥手 1 星 fuel=2:4 weak=1 spentash.frost=1
浮灯伞 1 潮 b=5:7 dream lucid=1
鬼火引 1 刃 a=6:9 blot fire=2
偷面 1 星 open=2:3 draw=1 feed=2
毒菇 1 星 fuel=2:4 future=1 fire=3 ex
泪滴 0 潮 b=3:5 heavy.b=3 mature.draw=1
雾涡 2 潮 b=12:16 fuel=3 feed=3
纠藻 1 刃 a=4:7 weak=1 fuel=1
返照螺 1 潮 b=5:8 sky.fuel=3 wash=2
月影 1 星 fuel=3:5 frost=1 pause=1
药盏 1 星 pay=2 e=1 draw=1:2 cinder=1
照心镜 1 潮 b=7:10 heavy.fuel=2 feed=3
听月 0 星 draw=1:2 fuel=2 ex
贝壳眠 2 潮 b=11:15 slow=6 bud=5
星河落墨 2 刃 a=9:12 fuel=6:8
夜蝶 1 潮 b=8:11 weak=1 thaw=1
梦门 1 星 mist=2:3 fog=1 ex
弥海 1 星 fuel=3:5 dye=3 wake=2
凝华 1 潮 b=7:10 frost=2 mature.fire=3
幽蓝狐 1 刃 a=6:9 heavy.a=7 soot=1
泼墨 1 星 fuel=5:7 wash=5 ex
相思伞 1 潮 b=7:10 dream lucid=2
噬心焰 1 刃 a=3:6 flare=1 cinder=1
测天盘 1 星 draw=2:3 heavy.e=1 pause=1 ex
棘花 1 刃 a=5:7 fuel=4
浮鲸 2 刃 a=12:16 burn=2:3 feed=5
双生蕊 1 星 dye=7:10
不系舟 1 潮 b=8:12 fuel=2 frost=1 pause=1
梦树根 1 星 drip=2:3 ex
萤葬 1 刃 multi=3:4 blot asleep.cinder=2
握星 1 星 fuel=6:8 stamp=1
溯流 2 潮 b=13:17 fuel=4 heal=4 wash=4 ex
枯骨笛 2 星 fuel=7:10 weak=2 bud=8
啖月 1 刃 lit=4:5 draw=1 feed=2
命悬一线 0 刃 burn=2:3 soot=1 ex
长眠冰莲 2 潮 b=14:19 frost=4 pause=2
镜海 2 星 dye=13:18 frost=2
彼岸舟 2 刃 a=10:15 mirror=3 wake=3
青蛇泪 1 刃 fuel=5:7 blot
万魂同梦 1 星 mist=4:6 frost=3 ex
鲸梦崩裂 3 刃 wake=3 fuel=5:8 burn=4:5
白莲生 2 潮 b=20:26 heal=10 fuel=6 ex
""",
"""
鱼骨镖 0 刃 a=4:6
笠下藏身 1 潮 b=5:8 late.fuel=1 betok.coinbag=1
铃儿响 1 星 a=3:6 draw=1 coinbag=1
猫爪剪影 2 刃 a=8:11 run=2:3 raise=1
掷钱 0 刃 coin=5:8 coinbag=1
顺爪牵星 0 星 draw=1:2 plan ex
小鱼干 1 星 fuel=2:3 draw=1 fare
偷铃 1 潮 b=6:9 fuel=2 betfail.coinbag=3 ex
飞猫扑食 1 刃 a=6:9 first.a=5 betok.draw=1
泼金挥毫 1 刃 a=5:7 free=5 coinbag=1
万能匙 0 星 future=1:2 fare ex
福袋 1 潮 bag=2:3 pocket=1
藏金盒 1 星 b=3:6 draw=1 fuel=1 betok.deal=1
满盘掷 1 刃 coin=7:10 coinbag=2 ante=2
鱼争 1 刃 hit=3:5 late.a=5 chain=2
愿者上钩 1 星 draw=2:3 late.fuel=2 fare
开运猫 1 星 b=5:8 bell=1 coinbag=2 ex
听骰 0 潮 b=4:6 hedge=1 ex
酥鱼 1 潮 b=6:9 draw=1 plan
金尾扫 0 刃 a=2:4 swipe=2 betok.coinbag=1
铜钱见底 1 刃 a=7:10 dry.draw=2 betfail.coinbag=3
鱼汤面 1 星 b=6:8 tiny.draw=2 deal=1
滚线球 0 刃 a=3:5 late.draw=1 coinbag=1 ex
软肉垫 1 潮 b=5:8 tail=2 worth=2
雀脱笼 1 星 swing=1 draw=2:3 plan ex
盘底朝天 0 星 tiny.e=1 draw=1:2 ex
招财鱼 1 星 bell=1:2 stake=1 ex
打盹 1 潮 b=6:9 slow=6 roll=2
八角镖 1 刃 a=5:8 full=2:3 pocket=1
鱼骨坠 1 星 chime=5:8 credit=1 ex
偷酒 0 刃 pay=2 a=9:13 betfail.e=1
拨风铃 1 潮 b=6:9 bell=1 coinbag=1 ex
蝶影 0 潮 b=4:7 sea.draw=1 plan ex
九影 1 刃 multi=3:4 free=3 chain=2
零碎银两 1 星 coin=9:12 swing=1 coinbag=3 ex
猫步地图 1 星 draw=3:4 late.b=6 fare
银哨急召 1 星 den=5:7 hedge=1 ex
圆月跃 1 刃 a=6:8 late.hit=4:5 betok.stake=1
铜锅挡 1 潮 b=6:9 free=4 raise=1
钓宝 2 星 draw=3:4 fuel=4:5 pocket=1
金铃颤 0 星 bell=1 draw=1:2 ex
摇钱树 1 星 zero=4:6 ex
蒙面行窃 1 刃 a=7:11 run=4 betok.coinbag=3
踏云靴 0 潮 b=5:7 swing=1 roll=1 ex
百猫夜行 2 刃 rain=3:4 run=3
倒转钟楼 1 潮 b=9:12 future=2 plan ex
碧眼 1 星 open=2:3 draw=2 fare
双月 1 刃 hit=5:7 swipe=4 chain=3
烟火戏 1 星 twocoin=10:14 fuel=2 stake=1 ex
鲤落满城 2 刃 a=10:14 full=4:5 ante=3
九命神君 1 星 den=4 bell=2:3 ex
爪印回信 1 潮 b=9:13 heal=7 tail=3 raise=1 ex
"""
]
