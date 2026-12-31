extends RefCounted
## 每行依次为牌名、费用、花色、原版与升级版。ex 只表示本战移除。
## 槽位 0–63 是常规与首胜牌，64–71 由 power_set 定义，末四张为奇遇牌。
const ROWS=[
# 阿翎
"""
燕尾斩 1 刃 a=5 reprise.feather=2 >> pierce=7 reprise.feather=2
朱印封缄 1 潮 b=5 recall=1 >> b=6 reel=1
追星剑 1:0 星 a=4 returned.e=1 >> pierce=4 returned.fuel=1
穿云破 2 刃 hit=5 fletch=1 >> hit=6 glide=1
迎风出剑 1 刃 a=8 first.a=5 >> a=9 early.a=6
双城急件 1 星 fuel=2 returned.e=1 >> fuel=2 edge.e=1
飞檐走壁 0 潮 b=3 reprise.reel=1 >> b=3 reel=1
截矢 1 潮 b=7 under_fire.feather=2 >> b=8 att.feather=2
灼羽 1 刃 a=6 fletch=1 >> pierce=8 fletch=1
烫金手套 1:0 潮 b=4 wing=2 >> b=6 wing=2
错刃 1 刃 hit=4 crack.feather=2 >> hit=5 feather=2
焚信 0 星 pay=2 feather=2 ex >> feather=2 fresh=1 ex
环锋 1 刃 a=7 reprise.hit=3 >> hit=4 reprise.draw=2
花下雀 1 星 blade_draw=1 winged.b=7 >> blade_draw=2 feathered.b=8
熔锋 2 刃 pierce=15 foil.open=1 >> pierce=18 open=1
交剪 1 刃 hit=4 reprise.open=2 >> hit=5 other.open=2
残阳 1 潮 wing=2 returned.slow=7 >> wing=3 other.slow=7
悬锋 1 星 wait=9 returned.future=1 >> wait=11 other.future=1
逆风寻路 0 星 tiny.blade_draw=1 feather=1 ex >> blade_draw=1 feather=2 ex
流焰 1 刃 a=6 flock=3 >> pierce=8 flock=3
一声笛 1:0 星 draw=2 left.future=1 >> draw=2 left.future=1
纸鸢翼 1 潮 alt=2 b=6 >> feather=2 b=7
赤羽飞书 0 刃 a=3 reprise.e=1 ex >> a=5 other.e=1 ex
骤雨 1 刃 edge.temp=2 multi=2 >> blade_chain.temp=2 multi=3
梅落一式 2 刃 a=10 spend=6 >> pierce=13 spend=7
猎隼 1:0 星 next=5 first.feather=2 >> next=6 early.feather=2
缠缨 1 潮 b=7 quill=2 >> b=8 feathered.open=2
出征鼓 1 星 speed=3 ex >> speed=4 feather=2 ex
归巢双燕 1 刃 hit=4 reprise.returnhand=1 >> hit=5 other.returnhand=1
火烧云 2 刃 open=1 a=10 >> open=2 pierce=11
落红盾 1 潮 b=6 follow.hold=1 >> b=9 other.hold=1
星火驿道 1 星 case=5 ex >> case=6 slow=4 ex
碎印 1 刃 a=6 open=1 >> open=1 a=7
回风轮 1:0 潮 b=7 reprise.stamp=1 >> b=8 other.stamp=1
断桥诀 0 星 draw=1 stitch=1 ex >> draw=1 stitch=1
满月斩 2 刃 a=14 returned.flash=1 >> a=18 other.flash=1
烛尖舞 1 星 inkling=1 ex >> inkling=1 feather=3 ex
牵红线 1 潮 b=7 fletch=1 >> b=8 feathered.flash=1
逐日贯虹 2:1 刃 pierce=14 red=3 >> pierce=10 red=3
折金扇 1:0 星 draw=1 dives=3 >> draw=2 dives=3
陨星急雨 2 刃 crack.temp=2 rain=4 >> temp=2 rain=4
七剑叠影 1 刃 a=6 sword=4 >> hit=4 sword=4
燎天羽 1:0 星 winged.temp=2 feather=3 ex >> feathered.temp=3 feather=3 ex
分海 2 刃 hit=9 crack.flash=1 >> hit=10 returned.flash=2
借一刻 0 星 borrow=1 ex >> borrow=2 left.fresh=1 ex
红衣掠影 1 潮 b=8 returned.fuel=2 >> b=10 other.fuel=2
破笼 1 刃 a=8 stitch=1 >> pierce=10 stitch=1
太阳雨 1:0 星 stamp=1 reprise.fresh=2 ex >> stamp=1 other.fresh=2 ex
木棉不落 2:1 潮 b=14 flash=1 >> b=14 flash=1
凤还巢 2 星 flash=1 winged.repeat=1 ex >> flash=2 repeat=1 ex
断天光 3 刃 a=17 spend=9 >> pierce=19 spend=10
那声阿翎 1:0 星 speed=3 case=3 ex >> speed=4 case=4 ex
暮钟余振 1 潮 b=7 follow.blade_draw=2 >> b=9 blade_draw=2
失巢 1 刃 a=8 winged.open=2 >> hit=4 winged.open=3
云梯一跃 0 星 alt=2 used.draw=1 ex >> other.feather=2 draw=1 ex
倒飞鱼 2 刃 hit=7 used.returnhand=1 >> hit=8 returnhand=1
后台藏刃 1 潮 b=8 reprise.next=7 >> b=9 other.next=7
散场雨 1 星 alt=2 wing=3 >> feather=3 wing=3
迟一瞬 0 星 future=1 winged.draw=1 ex >> future=1 draw=1 ex
昨日急递 1 刃 a=7 reprise.repeat=1 ex >> a=9 other.repeat=1 ex
鲸跃 2:1 刃 pierce=13 fletch=2 >> pierce=13 fletch=2
星图折痕 1:0 星 bird=1 left.fresh=2 ex >> bird=2 left.fresh=2 ex
霞光返刃 1 潮 b=10 cross.flash=1 >> b=12 late.flash=1
龙门绝笔 3 刃 hit=12 flock=5 >> multi=10 flock=6
燕尾牵丝 1 星 draw=1 reprise.returnhand=1 >> blade_draw=1 other.returnhand=1
并碗听风 1 潮 b=8 used.fresh=2 >> b=9 fresh=2
抢头锣 1 刃 a=7 first.open=2 >> pierce=9 early.open=2
留根一剑 1 刃 a=8 no_feather.returnhand=1 >> a=10 returnhand=1
""",
# 钟伯
"""
破浪锚 1 刃 a=5 emptyhold.ballast=2 >> a=6 ballast=2
稳舵 1:0 潮 b=6 bank=4 >> b=4 bank=4
值夜 1 星 unload=3 draw=1 >> haul=1 unload=3
撞角 1 刃 a=5 batter=2 >> pierce=6 batter=2
盾面突击 1 刃 a=7 full_guard.hit=3 >> hit=4 safe.a=4
深潜盔 1 潮 b=5 idle.ballast=4 >> b=6 ballast=3
藤壶拳 1 刃 thorn=2 ballast=2 >> briar=2 ballast=3
船舷垒 2:1 潮 b=12 hold=1 >> b=10 hold=1
缚链 1 星 a=6 under_fire.weak=2 >> a=7 att.weak=2
破空叉 2 刃 pierce=12 skewer=2 >> breach=7 skewer=2
入水 0 潮 store=3 fuel=1 >> bank=3 fuel=1
水手结 1 星 b=5 at_anchor.draw=2 >> b=6 draw=2
引航浮标 1 星 draw=2 loaded.fuel=2 >> draw=2 safe.fuel=2
抛锚 1 刃 ballast=2 under_fire.fuel=3 >> ballast=3 att.fuel=2
蛟鳞甲 1 潮 b=4 shell=2 >> fuel=2 shell=2
溅火 0 刃 a=3 full_guard.ballast=3 >> a=4 unbroken.ballast=3
舷炮 2 刃 a=14 anchored.open=2 >> hit=8 open=2
格箭 1 潮 b=6 under_fire.fuel=3 >> b=9 att.fuel=2
铁球 2 刃 a=11 surge=4 >> pierce=13 surge=5
急流 1 潮 b=5 full_guard.e=1 >> b=7 unbroken.e=1
修船锤 1 潮 pump=8 b=7 >> b=8 refit=8
白鸥号 0 星 stow=2 ex >> stow=3 left.slow=4 ex
满帆 1:0 星 fuel=3 left.future=1 ex >> fuel=3 left.future=1 ex
守灯台 1 潮 b=6 under_fire.hold=1 >> b=7 att.hold=1
穿甲矛 1 刃 peel=5 a=6 >> peel=7 pierce=8
海上堡垒 2:1 潮 b=14 stay=2 >> b=13 stay=2
深潜钟 1 星 unload=4 full_guard.future=1 >> unload=4 unbroken.future=1
黑潮炮 2 刃 a=11 slam=1 >> pierce=14 slam=1
齐桨 1 刃 hit=4 at_anchor.draw=1 >> hit=5 sea.draw=1
珊瑚墙 1:0 潮 b=6 boiler=2 >> b=6 boiler=2
鱼骨锯 1 刃 thorn=3 spiked.returnhand=1 >> thorn=4 returnhand=1
鲸油灯 1 星 rust=1 ex >> rust=1 bilge=2 ex
断龙骨 2 刃 ram=2 >> b=5 ram=2
避风港 1 潮 emptyhold.fresh=2 b=6 >> b=8 shallow.fresh=2
雾港烟斗 0 星 heal=3 unbroken.hold=1 ex >> heal=4 hold=1 ex
铰颚鲨 2 刃 multi=4 unbroken.open=2 >> multi=5 open=2
黄铜镜 1:0 潮 peel=6 fuel=2 >> peel=8 fuel=2
冰川 2:1 潮 b=15 weak=2 >> b=12 weak=2
撕咬群 1 刃 a=6 rage=3 >> pierce=8 rage=3
风暴旗 1 星 plate=3 ex >> plate=4 ballast=5 ex
海皇宫 2:1 星 b=12 loaded.hold=2 >> b=10 loaded.hold=2
蒸汽重炮 2 刃 hit=7 launch=1 >> multi=6 launch=1
断崖 1 潮 b=8 idle.hold=2 >> b=10 unbroken.hold=2
海眼 1:0 潮 b=7 under_fire.stay=2 >> b=9 att.stay=2
归航残舰 1 星 dock=1 ex >> dock=1 return=2 ex
鲸骨三叉 2 刃 multi=4 anchored.slow=9 >> multi=5 slow=9
深渊巨口 2 刃 a=12 rage=5 >> pierce=15 rage=5
负岛龟 2:1 潮 b=11 under_fire.shell=3 >> b=12 att.shell=3
敬无名者 1:0 星 heal=7 left.fresh=2 ex >> heal=8 left.fresh=2 ex
铁壁骑鲸 3:2 刃 b=15 slam=1 >> b=15 slam=1
巨兽脊 2:1 潮 b=14 rust=2 ex >> b=17 rust=2 ex
长夜不熄 1:0 星 plate=2 dock=1 ex >> plate=2 dock=1 ex
沉锚试深 1:0 星 ballast=5 left.slow=10 >> ballast=5 left.slow=10
钟腹回响 2 刃 a=9 bash=1 >> pierce=11 skewer=3
借风抬船 0 潮 store=5 draw=1 ex >> safe.ballast=5 draw=1 ex
甲板竞价 1 潮 store=6 draw=2 >> bank=6 draw=2
绣甲 1 潮 b=6 spiked.ballast=4 >> b=8 boiler=4
借身上场 1 刃 thorn=2 anchored.slam=1 >> thorn=3 slam=1
缆轮 1 星 draw=2 at_anchor.next=7 >> draw=2 loaded.next=9
沉铁摆锤 2 刃 a=10 raft=4 >> hit=6 raft=5
鲸肋支架 2:1 星 ballast=10 bilge=2 ex >> ballast=9 bilge=2 ex
十八次点名 1:0 星 return=4 dock=1 ex >> return=5 dock=2 ex
龙牙铳 2 刃 hit=7 surge=5 >> multi=6 surge=5
破晓铁舟 3:2 潮 b=18 heavyhold.future=2 >> b=20 loaded.future=2
桅边纸燕 1 星 draw=1 before_art.ballast=5 >> draw=2 ballast=5
舱里添饭 1 潮 b=7 emptyhold.slow=7 >> b=9 bank=8
定船锣 1 刃 a=8 first.ballast=4 >> a=10 early.ballast=4
浮畦再青 1:0 潮 b=6 left.future=1 >> b=7 left.future=1
""",
# 砚璃
"""
刺墨 1 刃 a=6 left.wait=3 >> pierce=7 left.wait=4
月纱 1 潮 b=4 pages=1 >> b=5 read_pages=1
点梦 1:0 星 echo_left=1 left.slow=4 >> echo_left=1 left.slow=4
焚梦 2 刃 a=10 lit=2 >> pierce=11 lit=3
绀潮问卜 1:0 星 draw=2 left.wait=6 >> draw=2 left.wait=7
毒针 0 刃 pierce=3 edge.fuel=1 >> pierce=4 blade_chain.fuel=1
封存一梦 1:0 星 fuel=2 left.future=1 >> fuel=3 left.future=1
夜游灵 1 潮 b=6 reading.draw=1 >> b=7 page_draw=1
醉莲 1 刃 page_ink=1 left.wait=6 >> page_ink=2 left.slow=7
幽鳞 1 刃 pierce=6 foil.page_draw=1 >> pierce=7 page_draw=1
噩梦挥手 1 星 a=6 on_credit.weak=2 >> a=8 weak=2
浮灯伞 1:0 潮 dream=1 b=5 >> dream=1 b=6
鬼火引 1 刃 a=6 used.draw=2 >> pierce=7 reading.draw=2
偷面 1 星 peel=5 fresh=1 >> peel=7 draw=1
毒菇 1 星 fuel=4 left.wait=8 ex >> fuel=5 wait=8 ex
泪滴 0 潮 b=4 left.slow=4 >> b=5 left.future=1
雾涡 2 潮 b=12 two_pages.hold=2 >> b=14 reading.hold=2
纠藻 1 刃 weak=1 left.wait=5 >> weak=1 wait=7
返照螺 1:0 潮 b=7 left.fresh=1 >> b=6 left.fresh=1
月影 1 星 fuel=2 on_credit.draw=2 >> page_ink=1 draw=2
药盏 1 星 heal=4 rich.fuel=2 ex >> heal=6 fuel=2 ex
照心镜 1:0 潮 peel=5 pages=2 >> peel=6 pages=2
听月 0 星 draw=1 left.fresh=1 ex >> draw=1 left.fresh=1
贝壳眠 2:1 潮 b=14 frost=2 >> b=12 frost=2
星河落墨 2:1 刃 hit=6 page_ink=1 >> hit=5 page_ink=1
夜蝶 1 潮 b=7 two_pages.future=1 >> b=8 reading.future=1
梦门 1 星 draw=2 on_credit.e=1 >> page_draw=2 on_credit.e=1
弥海 1 星 mist=1 ex >> mist=1 fresh=2 ex
凝华 1:0 潮 rich.b=7 frost=2 >> rich.b=7 frost=2
幽蓝狐 1 刃 pierce=7 left.wait=6 >> hit=4 left.wait=8
泼墨 1 星 dye=4 left.slow=7 >> dye=5 slow=7
相思伞 1 潮 b=7 on_credit.slow=7 >> b=8 reading.slow=8
噬心焰 1 刃 a=6 lit=3 >> pierce=7 lit=3
测天盘 1 星 page_ink=1 page_draw=2 >> page_draw=2 page_ink=1
棘花 1 刃 hit=4 crack.fuel=3 >> hit=5 fuel=3
浮鲸 2:1 刃 pierce=12 on_credit.repeat=1 >> pierce=15 on_credit.repeat=1
双生蕊 1:0 星 fuel=2 echo_left=1 >> fuel=2 echo_left=1
不系舟 1 潮 b=8 reading.returnhand=1 >> b=9 returnhand=1
梦树根 1 星 drip=1 ex >> drip=1 draw=2 ex
萤葬 1 刃 pierce=8 used.fuel=3 >> pierce=9 page_ink=2
握星 1:0 星 draw=2 left.future=1 ex >> draw=3 left.future=1 ex
溯流 2 潮 b=13 on_credit.e=1 >> b=15 e=1
枯骨笛 2:1 星 fuel=4 left.wait=8 >> fuel=5 left.wait=10
啖月 1 刃 pierce=7 rich.heal=4 ex >> pierce=10 heal=5 ex
命悬一线 0 刃 pay=2 pierce=9 ex >> pierce=11 left.slow=8 ex
长眠冰莲 2:1 潮 b=12 left.fresh=2 >> b=12 page_draw=2
镜海 2:1 星 peel=10 echo_left=1 >> peel=12 echo_left=1
彼岸舟 2 刃 a=12 burn=3 >> pierce=14 burn=3
青蛇泪 1 刃 pierce=8 foil.fuel=3 >> pierce=10 fuel=3
万魂同梦 1 星 mist=1 left.slow=9 ex >> mist=1 slow=9 ex
鲸梦崩裂 3:2 刃 pierce=17 burn=4 >> pierce=20 burn=4
白莲生 2 潮 b=14 on_credit.heal=6 ex >> b=16 heal=7 ex
水井回音 1 星 page_draw=1 on_credit.returnhand=1 >> page_draw=1 reading.returnhand=1
螺中梦语 1:0 潮 b=7 echo_right=1 >> b=7 echo_right=1
穿风针 0 刃 pierce=4 foil.fresh=2 ex >> pierce=5 foil.fresh=2
云市蜃影 2 星 fresh=2 left.future=1 >> echo_right=2 left.future=1
替身梦 1 潮 pages=3 left.slow=8 >> pages=4 left.future=1
血色戏单 1 刃 pay=2 pierce=13 >> pierce=14 left.future=1
凝时瓶 1:0 星 frost=2 page_draw=1 >> frost=2 page_draw=1
逆时之露 1 潮 b=6 left.future=1 >> b=7 two_pages.e=1
星坠海床 2 刃 multi=5 reading.fuel=4 >> multi=6 fuel=4
梦海潮汐 2:1 星 mist=1 drip=1 ex >> mist=2 drip=1 ex
寒鳞剥落 1 刃 pierce=8 foil.open=2 >> pierce=10 open=2
万灯入梦 2:1 星 fuel=6 echo_left=2 ex >> fuel=7 echo_left=2 ex
墨燕衔笺 1 星 draw=2 reading.fuel=3 >> draw=2 fuel=3
缺月成双 1 潮 echo_right=1 left.slow=7 >> echo_right=1 left.fresh=2
锣惊旧梦 1 刃 a=8 first.fuel=4 >> pierce=9 first.fuel=4
梦里新芽 1:0 潮 b=6 left.wait=9 >> b=6 left.wait=9
""",
# 橘九
"""
鱼骨镖 0 刃 a=2 sink >> pierce=3 sink
笠下藏身 1:0 潮 b=6 stash >> b=5 stash
铃儿响 1 星 a=4 price=1 >> hit=3 price=1
猫爪剪影 2 刃 a=8 ante=3 >> hit=5 ante=3
掷钱 0 刃 a=2 market_hit=2 >> pierce=3 market_hit=2
顺爪牵星 0 星 plan=1 b=3 ex >> plan=1 fuel=1 ex
小鱼干 1 星 fuel=1 on_tail.cheap_draw=2 >> fuel=2 cheap_draw=2
偷铃 1:0 潮 b=7 first.fuel=2 ex >> b=7 early.fuel=2 ex
飞猫扑食 1 刃 a=7 on_tail.a=5 >> a=8 late.a=6
泼金挥毫 1 刃 a=6 free=3 >> hit=4 free=3
万能匙 0 星 future=1 top_free.fresh=1 ex >> future=1 shown.fresh=1 ex
福袋 1:0 潮 bag=2 left.fresh=1 >> bag=2 left.fresh=1
藏金盒 1 星 b=6 price=2 >> b=7 top_paid.coinbag=4
满盘掷 1 刃 a=6 market_hit=4 >> hit=4 market_hit=4
鱼争 1 刃 hit=4 on_tail.returnhand=1 >> hit=5 late.returnhand=1
愿者上钩 1:0 星 fare=1 coinbag=1 >> fare=1 coinbag=1
开运猫 1:0 星 fuel=2 top_free.bell=1 ex >> fuel=2 shown.bell=1 ex
听骰 0 潮 b=4 show_top=1 ex >> b=5 sink
酥鱼 1:0 潮 b=5 market_guard=3 >> b=4 market_guard=3
金尾扫 0 刃 a=2 swipe=2 >> pierce=3 swipe=2
铜钱见底 1 刃 a=8 vacant.fresh=2 >> a=9 tiny.fresh=2
鱼汤面 1 星 change=4 vacant.draw=3 >> change=5 tiny.draw=3
滚线球 0 刃 a=3 vacant.draw=1 ex >> a=4 tiny.draw=1 ex
软肉垫 1 潮 b=5 on_tail.b=6 >> b=6 freeplay.b=6
雀脱笼 1:0 星 swing=1 roll=1 ex >> swing=1 roll=2 ex
盘底朝天 0 星 vacant.e=1 draw=1 ex >> tiny.e=1 draw=1 ex
招财鱼 1:0 星 coinbag=1 stake=1 ex >> coinbag=1 stake=1 ex
打盹 1:0 潮 b=7 no_show.fresh=2 >> b=7 no_show.fresh=2
八角镖 1 刃 a=6 full=2 >> pierce=8 full=2
鱼骨坠 1 星 chime=3 ex >> chime=4 fresh=1 ex
偷酒 0 刃 pay=2 a=10 ex >> pierce=11 ex
拨风铃 1:0 潮 b=6 on_tail.bell=1 ex >> b=7 freeplay.bell=1 ex
蝶影 0 潮 b=4 top_free.draw=1 ex >> b=5 top_free.draw=1
九影 1 刃 hit=4 held_free=5 >> multi=4 held_free=5
零碎银两 1:0 星 swing=1 top_paid.coinbag=2 ex >> swing=1 shown.coinbag=3 ex
猫步地图 1 星 bigrack.b=6 cheap_draw=2 >> cheap_draw=2 bigrack.b=7
银哨急召 1 星 den=4 ex >> den=5 fresh=1 ex
圆月跃 1 刃 a=7 late.hit=4 >> a=8 following.hit=4
铜锅挡 1:0 潮 b=6 change=3 >> b=6 change=3
钓宝 2:1 星 vacant.fuel=2 draw=3 >> tiny.fuel=2 draw=3
金铃颤 0 星 bell=1 top_free.draw=1 ex >> bell=1 shown.draw=1 ex
摇钱树 1 星 zero=3 ex >> zero=3 fresh=2 ex
蒙面行窃 1 刃 a=8 run=3 >> pierce=9 run=3
踏云靴 0 潮 b=5 top_paid.fresh=1 ex >> b=6 shown.fresh=1 ex
百猫夜行 2 刃 on_tail.temp=2 rain=3 >> freeplay.temp=2 rain=4
倒转钟楼 1:0 潮 b=12 left.future=1 ex >> b=12 left.future=1 ex
碧眼 1 星 open=2 top_free.cheap_draw=2 >> open=2 shown.cheap_draw=2
双月 1 刃 hit=4 swipe=3 >> multi=4 swipe=3
烟火戏 1 星 hit=6 top_paid.fuel=2 ex >> hit=7 fuel=2 ex
鲤落满城 2 刃 a=10 full=3 >> pierce=12 full=4
九命神君 1:0 星 den=4 on_tail.bell=1 ex >> den=4 freeplay.bell=1 ex
爪印回信 1:0 潮 b=10 vacant.heal=7 ex >> b=11 tiny.heal=7 ex
檐下响铃 0 潮 b=4 used.deal=2 ex >> b=6 deal=2 ex
灯市收摊 1 刃 a=9 ante=4 >> pierce=10 ante=4
云间跳板 0 星 fare=1 fuel=1 ex >> fare=1 draw=1 ex
空手捞月 1 星 vacant.draw=3 stake=1 ex >> tiny.draw=3 stake=1 ex
猫脸谱 1:0 潮 b=5 raise=2 >> b=5 raise=2
鱼戏灯 1 刃 a=7 on_tail.stake=1 >> a=8 freeplay.stake=1
慢半拍 0 星 coinbag=1 sink ex >> price=2 sink ex
偷走一刻 1:0 潮 b=8 swap=1 >> b=8 swap=1
猫眼星图 1:0 星 pocket=1 show_top=1 >> pocket=1 draw=2
小鱼星座 2:1 刃 multi=4 market_hit=4 >> multi=5 market_hit=4
逆鳞鱼汤 1 潮 b=7 on_tail.fuel=2 >> b=8 freeplay.fuel=2
金鳞化龙 2 刃 hit=8 ante=4 >> multi=6 ante=5
燕子换信 1:0 星 draw=1 show_top=1 >> draw=1 show_top=1
碰碗分筹 1 潮 b=6 used.coinbag=3 >> b=7 market_guard=3
头锣尾铃 1 刃 a=7 first.fuel=2 >> pierce=9 fuel=2
割头茬 0 潮 b=3 left.fresh=1 >> b=5 left.future=1
"""
]
