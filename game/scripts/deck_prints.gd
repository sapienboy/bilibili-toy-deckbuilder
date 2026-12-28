extends RefCounted
## 每行依次为牌名、费用、花色、原版与升级版。ex 只表示本战移除。
## 槽位 0–63 是常规与首胜牌，64–71 由 power_set 定义，末四张为奇遇牌。
const ROWS=[
# 阿翎
"""
燕尾斩 1 刃 a=6 sky.feather=1 >> a=8 feather=1
朱印封缄 1 潮 b=5 edge.fuel=1 >> b=7 fuel=1
追星剑 1 星 a=4 draw=1 >> pierce=5 draw=1
穿云破 2 刃 hit=6 winged.b=5 >> hit=7 b=5
迎风出剑 1 刃 a=8 first.a=6 >> a=10 early.a=7
双城急件 1 星 fuel=2 edge.draw=1 >> fuel=2 draw=1
飞檐走壁 0 潮 b=4 edge.fuel=1 >> b=5 fuel=1
截矢 1 潮 b=7 att.feather=2 >> b=9 feather=2
灼羽 1 刃 a=7 fuel=1 >> pierce=8 fuel=1
烫金手套 1:0 潮 b=4 silk=2 >> b=5 silk=3
错刃 1 刃 hit=4 crack.feather=2 >> hit=5 feather=2
焚信 0 星 pay=2 fuel=2 ex >> fuel=2 feather=1 ex
环锋 1 刃 a=6 red=2 >> hit=4 red=2
花下雀 1 星 b=5 edge.draw=2 >> b=7 draw=2
熔锋 2 刃 pierce=16 foil.open=1 >> pierce=19 open=1
交剪 1 刃 a=6 sea.a=6 >> a=8 other.a=7
残阳 1 潮 b=7 left.slow=6 >> b=9 slow=6
悬锋 1:0 星 wait=10 fuel=1 >> wait=11 fuel=1
逆风寻路 0 星 tiny.b=4 draw=1 ex >> b=5 draw=1 ex
流焰 1 刃 a=6 flock=3 >> pierce=8 flock=3
一声笛 1:0 星 draw=2 left.future=1 >> draw=2 left.future=1
纸鸢翼 1 潮 b=6 sky.feather=2 >> b=8 feather=2
赤羽飞书 0 刃 a=3 draw=1 ex >> pierce=5 draw=1 ex
骤雨 1 刃 edge.temp=2 multi=2 >> temp=2 multi=3
梅落一式 2 刃 a=10 spend=6 >> pierce=13 spend=7
猎隼 1:0 星 next=5 feather=2 >> next=5 feather=2
缠缨 1 潮 b=7 att.weak=1 >> b=9 weak=1
出征鼓 1 星 speed=3 ex >> speed=4 feather=2 ex
归巢双燕 1 刃 hit=4 follow.returnhand=1 >> hit=5 returnhand=1
火烧云 2 刃 a=13 open=2 >> pierce=15 open=2
落红盾 1 潮 b=6 follow.hold=1 >> b=9 hold=1
星火驿道 1 星 case=5 ex >> case=6 slow=4 ex
碎印 1 刃 a=6 open=1 >> pierce=8 open=1
回风轮 1:0 潮 b=8 stamp=1 >> b=7 stamp=1
断桥诀 0 星 pay=3 e=1 ex >> b=4 e=1 ex
满月斩 2 刃 a=16 fin.a=10 >> a=18 late.a=12
烛尖舞 1 星 inkling=1 ex >> inkling=1 feather=3 ex
牵红线 1 潮 b=7 hurt.flash=1 >> b=9 flash=1
逐日贯虹 2:1 刃 pierce=14 red=3 >> pierce=10 red=3
折金扇 1:0 星 next=9 draw=1 >> next=8 draw=1
陨星急雨 2 刃 crack.temp=2 rain=4 >> temp=2 rain=4
七剑叠影 1 刃 a=6 sword=5 >> pierce=8 sword=6
燎天羽 1:0 星 temp=3 fuel=3 ex >> temp=3 fuel=3 ex
分海 2 刃 hit=9 crack.flash=1 >> hit=11 flash=1
借一刻 0 星 borrow=1 ex >> borrow=2 left.fresh=1 ex
红衣掠影 1 潮 b=11 fuel=3 >> b=13 flash=1
破笼 1 刃 a=9 winged.e=1 >> pierce=11 winged.e=1
太阳雨 1:0 星 stamp=2 fuel=2 ex >> stamp=2 fuel=2 ex
木棉不落 2:1 潮 b=14 flash=1 >> b=14 flash=1
凤还巢 2 星 flash=2 winged.heal=6 ex >> flash=2 heal=8 ex
断天光 3 刃 a=20 spend=12 >> pierce=24 spend=13
那声阿翎 1:0 星 speed=5 case=5 ex >> speed=6 case=6 ex
暮钟余振 1 潮 b=7 follow.draw=2 >> b=10 draw=2
失巢 1 刃 a=8 winged.open=2 >> pierce=9 open=2
云梯一跃 0 星 alt=2 stance.draw=1 ex >> feather=2 draw=1 ex
倒飞鱼 2 刃 hit=7 stance.returnhand=1 >> hit=8 returnhand=1
后台藏刃 1 潮 b=8 sea.fuel=2 >> b=10 fuel=2
散场雨 1 星 alt=2 wing=3 >> feather=3 wing=3
迟一瞬 0 星 future=1 winged.draw=1 ex >> future=1 draw=1 ex
昨日急递 1 刃 a=7 follow.repeat=1 ex >> a=9 repeat=1 ex
鲸跃 2 刃 pierce=13 winged.flash=1 >> pierce=16 flash=1
星图折痕 1:0 星 bird=2 speed=2 ex >> bird=2 speed=3 ex
霞光返刃 1 潮 b=10 cross.flash=1 >> b=12 late.flash=1
龙门绝笔 3 刃 hit=12 flock=5 >> multi=10 flock=6
燕尾牵丝 1 星 draw=1 fin.returnhand=1 >> draw=2 returnhand=1
并碗听风 1 潮 b=8 stance.fresh=2 >> b=9 fresh=2
抢头锣 1 刃 a=7 first.open=2 >> pierce=9 early.open=2
留根一剑 1 刃 a=8 no_feather.returnhand=1 >> a=10 returnhand=1
""",
# 钟伯
"""
破浪锚 1 刃 a=5 emptyhold.ballast=2 >> a=7 ballast=2
稳舵 1 潮 b=6 edge.ballast=2 >> b=8 ballast=2
值夜 1:0 星 b=4 draw=1 >> b=4 draw=1
撞角 1 刃 a=5 loaded.bash=1 >> a=7 bash=1
盾面突击 1 刃 a=6 safe.a=6 >> a=8 safe.pierce=8
深潜盔 1 潮 b=7 idle.ballast=4 >> b=9 ballast=4
藤壶拳 1 刃 a=6 thorn=1 >> pierce=7 thorn=2
船舷垒 2:1 潮 b=13 hold=1 >> b=12 hold=1
缚链 1 星 a=5 att.weak=1 >> a=7 weak=1
破空叉 2 刃 pierce=15 heavyhold.open=2 >> pierce=18 open=2
入水 0 潮 bare.fuel=2 b=4 >> fuel=2 b=5
水手结 1:0 星 b=6 double=2 >> b=5 double=2
引航浮标 1:0 星 draw=2 left.slow=7 >> draw=2 left.slow=7
抛锚 1 刃 a=8 att.b=5 >> a=10 b=6
蛟鳞甲 1:0 潮 b=4 shell=2 >> b=5 shell=2
溅火 0 刃 a=3 safe.fuel=1 >> a=4 fuel=1
舷炮 2 刃 a=13 open=1 >> hit=8 open=1
格箭 1 潮 b=7 att.fuel=2 >> b=9 fuel=2
铁球 2 刃 a=11 surge=4 >> pierce=13 surge=5
急流 1 潮 b=6 sea.draw=1 >> b=7 draw=1
修船锤 1 潮 b=7 pump=8 >> b=10 loaded.b=9
白鸥号 0 星 stow=2 ex >> stow=3 left.slow=5 ex
满帆 1:0 星 fuel=3 future=1 ex >> fuel=3 future=1 ex
守灯台 1 潮 b=5 att.b=6 >> b=8 left.fresh=2
穿甲矛 1 刃 pierce=9 foil.a=7 >> pierce=11 foil.pierce=8
海上堡垒 2:1 潮 b=14 stay=2 >> b=13 stay=2
深潜钟 1 星 b=6 heavyhold.future=1 >> b=8 loaded.future=1
黑潮炮 2 刃 a=11 slam=1 >> pierce=14 slam=1
齐桨 1 刃 hit=4 sea.draw=1 >> hit=5 draw=1
珊瑚墙 1 潮 b=7 boiler=3 >> b=9 fuel=4
鱼骨锯 1 刃 thorn=3 spiked.returnhand=1 >> thorn=4 returnhand=1
鲸油灯 1 星 rust=1 ex >> rust=1 bilge=2 ex
断龙骨 2 刃 ram=2 >> b=5 ram=2
避风港 1 潮 b=8 dry.fresh=2 >> b=9 fresh=2
雾港烟斗 0 星 heal=4 ex >> heal=5 fuel=2 ex
铰颚鲨 2 刃 multi=5 rich.open=1 >> multi=6 open=1
黄铜镜 1:0 潮 fuel=2 shell=2 >> fuel=2 shell=2
冰川 2:1 潮 b=15 weak=2 >> b=12 weak=2
撕咬群 1 刃 a=5 rage=4 >> pierce=7 rage=5
风暴旗 1 星 plate=3 ex >> plate=4 ballast=5 ex
海皇宫 2:1 星 b=13 hold=3 >> b=12 hold=3
蒸汽重炮 2 刃 hit=7 launch=1 >> multi=6 launch=1
断崖 1 潮 b=11 loaded.hold=1 >> b=13 hold=1
海眼 1:0 潮 b=8 stay=2 >> b=7 stay=2
归航残舰 1 星 dock=2 ex >> dock=3 return=2 ex
鲸骨三叉 2 刃 multi=4 emptyhold.slow=10 >> multi=5 slow=12
深渊巨口 2 刃 a=12 rage=5 >> pierce=15 rage=5
负岛龟 2:1 潮 b=12 shell=3 >> b=11 shell=3
敬无名者 1:0 星 heal=7 left.fresh=2 ex >> heal=8 left.fresh=2 ex
铁壁骑鲸 3:2 刃 b=15 slam=1 >> b=15 slam=1
巨兽脊 2:1 潮 b=18 rust=3 ex >> b=15 rust=3 ex
长夜不熄 1:0 星 plate=4 dock=3 ex >> plate=5 dock=3 ex
沉锚试深 1:0 星 ballast=5 left.slow=10 >> ballast=5 left.slow=10
钟腹回响 2 刃 a=11 bash=1 >> hit=7 bash=1
借风抬船 0 潮 store=5 draw=1 ex >> ballast=5 draw=1 ex
甲板竞价 1 潮 b=9 anchored.hold=1 >> b=11 hold=1
绣甲 1 潮 b=7 spiked.ballast=4 >> b=9 ballast=4
借身上场 1 刃 thorn=2 anchored.slam=1 >> thorn=3 slam=1
缆轮 1 星 draw=2 heavyhold.next=8 >> draw=2 loaded.next=10
沉铁摆锤 2 刃 a=10 raft=4 >> hit=6 raft=5
鲸肋支架 2:1 星 ballast=10 bilge=2 ex >> ballast=9 bilge=2 ex
十八次点名 1:0 星 return=4 dock=1 ex >> return=5 dock=2 ex
龙牙铳 2 刃 hit=7 surge=5 >> multi=6 surge=5
破晓铁舟 3:2 潮 b=20 dry.future=2 >> b=19 future=2
桅边纸燕 1 星 draw=1 before_art.ballast=5 >> draw=2 ballast=5
舱里添饭 1 潮 b=8 emptyhold.slow=7 >> b=9 slow=8
定船锣 1 刃 a=8 first.ballast=4 >> a=10 ballast=4
浮畦再青 1:0 潮 b=6 left.future=1 >> b=7 left.future=1
""",
# 砚璃
"""
刺墨 1 刃 a=5 fuel=1 >> pierce=6 fuel=1
月纱 1 潮 b=6 sky.fuel=1 >> b=8 fuel=1
点梦 1:0 星 fuel=2 draw=1 >> fuel=2 draw=1
焚梦 2 刃 a=12 rich.flare=1 >> pierce=15 flare=1
绀潮问卜 1:0 星 draw=2 left.slow=5 >> draw=2 left.slow=5
毒针 0 刃 pierce=3 edge.fuel=1 >> pierce=4 fuel=1
封存一梦 1:0 星 fuel=3 left.future=1 >> fuel=3 left.future=1
夜游灵 1 潮 b=7 rich.draw=1 >> b=9 draw=1
醉莲 1 刃 a=7 hurt.fuel=3 >> a=9 fuel=3
幽鳞 1 刃 pierce=7 foil.fuel=2 >> pierce=8 fuel=2
噩梦挥手 1 星 a=6 heavy.weak=2 >> a=8 rich.weak=2
浮灯伞 1:0 潮 b=5 dream=1 >> b=5 dream=1
鬼火引 1 刃 a=6 used.draw=2 >> pierce=7 used.draw=2
偷面 1 星 a=6 steal=1 ex >> pierce=8 steal=1 ex
毒菇 1 星 fuel=5 ex >> fuel=6 weak=1 ex
泪滴 0 潮 b=4 left.slow=4 >> b=5 left.future=1
雾涡 2 潮 b=14 heavy.hold=1 >> b=16 hold=1
纠藻 1 刃 a=6 att.weak=1 >> pierce=8 weak=1
返照螺 1 潮 b=7 sea.fresh=2 >> b=9 fresh=2
月影 1 星 fuel=2 fin.future=1 >> fuel=3 future=1
药盏 1 星 heal=4 rich.fuel=2 ex >> heal=6 fuel=2 ex
照心镜 1 潮 b=6 bare.fuel=3 >> b=8 fuel=3
听月 0 星 draw=1 left.fresh=2 ex >> draw=2 future=1 ex
贝壳眠 2:1 潮 b=14 frost=2 >> b=12 frost=2
星河落墨 2 刃 hit=6 fuel=3 >> multi=5 fuel=3
夜蝶 1 潮 b=8 used.future=1 >> b=10 rich.future=1
梦门 1 星 draw=2 heavy.e=1 >> draw=3 rich.e=1
弥海 1 星 mist=2 ex >> mist=2 fuel=4 ex
凝华 1:0 潮 b=7 frost=2 >> b=7 frost=2
幽蓝狐 1 刃 a=7 flare=1 >> pierce=9 flare=1
泼墨 1 星 dye=6 >> dye=7 draw=1
相思伞 1 潮 b=8 heavy.slow=10 >> b=10 slow=10
噬心焰 1 刃 a=6 burn=3 >> pierce=8 burn=4
测天盘 1 星 fuel=2 att.draw=2 >> fuel=3 draw=2
棘花 1 刃 hit=4 crack.fuel=4 >> hit=5 fuel=4
浮鲸 2:1 刃 pierce=13 flare=2 >> pierce=11 flare=2
双生蕊 1:0 星 fuel=3 fresh=2 >> fuel=3 fresh=2
不系舟 1 潮 b=9 dry.returnhand=1 >> b=11 returnhand=1
梦树根 1 星 drip=1 ex >> drip=1 draw=2 ex
萤葬 1 刃 pierce=8 used.fuel=4 >> pierce=11 fuel=4
握星 1:0 星 draw=3 left.future=2 ex >> draw=3 left.future=2 ex
溯流 2 潮 b=15 heavy.e=1 >> b=17 rich.e=1
枯骨笛 2:1 星 fuel=7 weak=2 >> fuel=6 weak=2
啖月 1 刃 pierce=7 rich.heal=4 ex >> pierce=10 heal=5 ex
命悬一线 0 刃 pay=3 pierce=11 ex >> pierce=12 fuel=2 ex
长眠冰莲 2:1 潮 b=16 hold=1 >> b=14 hold=1
镜海 2:1 星 dye=10 frost=2 >> dye=10 frost=2
彼岸舟 2 刃 a=12 burn=4 >> hit=8 burn=4
青蛇泪 1 刃 pierce=8 foil.fuel=3 >> pierce=10 fuel=3
万魂同梦 1 星 mist=3 ex >> mist=3 frost=3 ex
鲸梦崩裂 3:2 刃 pierce=21 burn=5 >> pierce=20 burn=5
白莲生 2 潮 b=17 rich.heal=9 ex >> b=22 heal=10 ex
水井回音 1 星 draw=1 rich.returnhand=1 >> draw=2 returnhand=1
螺中梦语 1 潮 b=7 used.fresh=2 >> b=9 rich.fresh=2
穿风针 0 刃 pierce=5 foil.draw=1 ex >> pierce=6 draw=1 ex
云市蜃影 2 星 fuel=6 heavy.future=2 >> fuel=7 future=2
替身梦 1 潮 b=7 low.hold=1 >> b=10 hold=1
血色戏单 1 刃 pay=2 pierce=16 >> pierce=16 fuel=1
凝时瓶 1:0 星 frost=2 draw=2 >> frost=2 draw=2
逆时之露 1:0 潮 b=6 left.future=2 >> b=7 left.future=2
星坠海床 2 刃 multi=5 heavy.fuel=4 >> multi=6 fuel=4
梦海潮汐 2:1 星 mist=2 drip=1 ex >> mist=2 drip=1 ex
寒鳞剥落 1 刃 pierce=8 foil.open=2 >> pierce=10 open=2
万灯入梦 2:1 星 fuel=10 draw=3 ex >> fuel=10 draw=3 ex
墨燕衔笺 1 星 draw=2 fin.fuel=4 >> draw=2 fuel=4
缺月成双 1 潮 b=7 rich.slow=7 >> b=10 slow=7
锣惊旧梦 1 刃 a=8 first.fuel=4 >> pierce=9 first.fuel=4
梦里新芽 1:0 潮 b=6 left.wait=9 >> b=6 left.wait=9
""",
# 橘九
"""
鱼骨镖 0 刃 a=2 sea.coinbag=1 >> a=4 coinbag=1
笠下藏身 1 潮 b=5 late.fuel=1 >> b=7 fuel=1
铃儿响 1 星 a=3 draw=1 >> pierce=5 draw=1
猫爪剪影 2 刃 a=8 run=3 >> hit=5 run=3
掷钱 0 刃 a=3 shown.coinbag=2 >> pierce=4 coinbag=2
顺爪牵星 0 星 plan=1 b=3 ex >> plan=1 fuel=1 ex
小鱼干 1 星 fuel=2 sea.draw=2 >> fuel=2 draw=2
偷铃 1:0 潮 b=7 fuel=2 ex >> b=7 fuel=2 ex
飞猫扑食 1 刃 a=7 first.a=5 >> a=9 early.a=6
泼金挥毫 1 刃 a=6 free=5 >> pierce=7 free=5
万能匙 0 星 future=1 shown.fresh=1 ex >> future=1 fresh=1 ex
福袋 1:0 潮 bag=2 left.fresh=1 >> bag=2 left.fresh=1
藏金盒 1:0 星 b=6 coinbag=2 >> b=6 coinbag=2
满盘掷 1 刃 a=6 ante=3 >> pierce=8 ante=3
鱼争 1 刃 hit=4 late.returnhand=1 >> hit=5 returnhand=1
愿者上钩 1:0 星 fare=1 draw=2 >> fare=1 draw=2
开运猫 1:0 星 fuel=3 bell=1 ex >> fuel=3 bell=1 ex
听骰 0 潮 b=4 show_top=1 ex >> b=5 plan=1 ex
酥鱼 1 潮 b=7 freeplay.draw=1 >> b=9 draw=1
金尾扫 0 刃 a=2 swipe=2 >> pierce=3 swipe=2
铜钱见底 1 刃 a=8 dry.fresh=2 >> a=10 fresh=2
鱼汤面 1 星 b=7 tiny.draw=2 >> b=8 draw=2
滚线球 0 刃 a=3 late.draw=1 ex >> a=5 draw=1 ex
软肉垫 1 潮 b=7 used.slow=8 >> b=9 slow=8
雀脱笼 1:0 星 swing=1 draw=2 ex >> swing=1 draw=2 ex
盘底朝天 0 星 tiny.e=1 draw=1 ex >> e=1 draw=1 ex
招财鱼 1:0 星 bell=1 stake=1 ex >> bell=1 stake=1 ex
打盹 1 潮 b=7 left.slow=9 >> b=9 left.future=1
八角镖 1 刃 a=6 full=2 >> pierce=8 full=2
鱼骨坠 1 星 chime=5 ex >> chime=6 credit=1 ex
偷酒 0 刃 pay=2 a=10 ex >> pierce=11 ex
拨风铃 1:0 潮 b=7 bell=1 ex >> b=8 bell=1 ex
蝶影 0 潮 b=4 sea.draw=1 ex >> b=6 draw=1 ex
九影 1 刃 hit=4 free=3 >> multi=4 free=3
零碎银两 1:0 星 swing=1 coinbag=3 ex >> swing=1 coinbag=3 ex
猫步地图 1 星 draw=3 bigrack.b=6 >> draw=3 b=8
银哨急召 1 星 den=5 ex >> den=6 coinbag=2 ex
圆月跃 1 刃 a=7 late.hit=4 >> a=8 hit=4
铜锅挡 1:0 潮 b=7 raise=2 >> b=6 raise=2
钓宝 2:1 星 draw=3 fuel=4 >> draw=3 fuel=4
金铃颤 0 星 bell=1 shown.draw=1 ex >> bell=1 draw=2 ex
摇钱树 1 星 zero=4 ex >> zero=4 plan=1 ex
蒙面行窃 1 刃 a=8 run=4 >> pierce=9 run=4
踏云靴 0 潮 b=5 shown.fresh=1 ex >> b=7 fresh=1 ex
百猫夜行 2 刃 freeplay.temp=2 rain=3 >> temp=2 rain=4
倒转钟楼 1:0 潮 b=10 future=1 ex >> b=10 future=1 ex
碧眼 1 星 open=2 shown.draw=2 >> open=2 draw=2
双月 1 刃 hit=5 swipe=4 >> multi=4 swipe=4
烟火戏 1 星 hit=8 fuel=2 ex >> hit=9 bell=1 ex
鲤落满城 2 刃 a=10 full=5 >> hit=7 full=5
九命神君 1:0 星 den=4 bell=2 ex >> den=4 bell=2 ex
爪印回信 1:0 潮 b=10 heal=7 ex >> b=11 heal=7 ex
檐下响铃 0 潮 b=4 used.deal=2 ex >> b=6 deal=2 ex
灯市收摊 1 刃 a=9 ante=4 >> pierce=10 ante=4
云间跳板 0 星 fare=1 fuel=1 ex >> fare=1 draw=1 ex
空手捞月 1 星 tiny.draw=3 bell=1 ex >> draw=3 bell=1 ex
猫脸谱 1:0 潮 b=6 raise=3 >> b=7 raise=3
鱼戏灯 1 刃 a=7 bellrang.stake=1 >> a=10 stake=1
慢半拍 0 星 coinbag=1 shown.plan=1 ex >> coinbag=2 plan=1 ex
偷走一刻 1:0 潮 b=8 swap=1 >> b=8 swap=1
猫眼星图 1:0 星 pocket=1 draw=2 >> pocket=1 draw=2
小鱼星座 2:1 刃 multi=5 full=3 >> multi=4 full=3
逆鳞鱼汤 1 潮 b=8 freeplay.fuel=2 >> b=10 fuel=2
金鳞化龙 2 刃 hit=9 ante=5 >> multi=7 ante=5
燕子换信 1:0 星 draw=1 show_top=1 >> draw=1 show_top=1
碰碗分筹 1 潮 b=7 used.coinbag=3 >> b=8 coinbag=3
头锣尾铃 1 刃 a=7 first.fuel=2 >> pierce=9 fuel=2
割头茬 0 潮 b=3 left.fresh=1 >> b=5 left.future=1
"""
]
