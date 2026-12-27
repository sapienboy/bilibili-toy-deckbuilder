extends RefCounted
## Clockwork and ink. Applied left to right by the ordinary card resolver.
## Test the resource before spending it when the amount qualifies a return.
const ROWS={
	1:{
		0:"破浪锚 1 刃 a=5:7 anchored.ballast=2",
		1:"稳舵 1 潮 b=6:8",
		2:"值夜 1 星 b=3:5 draw=1",
		3:"撞角 1 刃 a=5:7 heavyhold.bash",
		4:"盾面突击 1 刃 a=6:8 safe.a=5 before_art.store=4",
		5:"深潜盔 1 潮 b=7:10 idle.ballast=4 left.slow=6",
		6:"藤壶拳 1 刃 a=5:7 thorn=1:2 spiked.fresh=1",
		7:"船舷垒 2 潮 b=12:16 hold=1 dry.returnhand=1",
		8:"缚链 1 星 a=4:7 weak=1 anchored.returnhand=1",
		10:"入水 0 潮 bare.fuel=1 b=3:5 anchored.ballast=2",
		11:"水手结 1 星 b=4:6 double=1 heavyhold.fresh=1",
		12:"引航浮标 1 星 draw=2:3 anchored.ballast=2 left.future=1",
		13:"抛锚 1 刃 a=7:10 att.b=4 before_art.store=4",
		14:"蛟鳞甲 1 潮 b=4:6 shell=1 anchored.pump=6",
		16:"舷炮 2 刃 a=10:13 open=1 steam=1",
		18:"铁球 2 刃 heavyhold.returnhand=1 a=12:16 surge=3:4",
		19:"急流 1 潮 b=5:7 sea.draw=1:2 dry.future=1",
		20:"修船锤 1 潮 b=7:10 pump=6 emptyhold.fresh=1",
		22:"满帆 1 星 fuel=3:4 future=1 anchored.draw=1 ex",
		23:"守灯台 1 潮 b=4:7 att.b=6 left.fresh=2",
		25:"海上堡垒 2 潮 b=13:18 stay=2 before_art.store=4",
		26:"深潜钟 1 星 b=5:7 hold=1 heavyhold.future=1",
		27:"黑潮炮 2 刃 a=11:15 slam dry.store=5",
		28:"齐桨 1 刃 hit=4:6 sea.draw=1 anchored.ballast=3",
		30:"鱼骨锯 1 刃 spiked.returnhand=1 thorn=2:3 drain=1",
		33:"避风港 1 潮 b=8:11 dry.fresh=2 ballast=3",
		38:"撕咬群 1 刃 a=4:6 spiked.future=1 rage=4:5",
		41:"蒸汽重炮 2 刃 hit=6:8 heavyhold.fresh=1 launch=1:2",
		43:"海眼 1 潮 b=6:9 stay=2 fuel=3 steam=1",
		45:"鲸骨三叉 2 刃 a=9:12 emptyhold.slow=9 tines=5:7",
		46:"深渊巨口 2 刃 maw=5:7 a=10:14",
		48:"敬无名者 1 星 heal=7:10 ex left.fresh=2",
		49:"铁壁骑鲸 3 刃 b=14:20 slam steam=1",
		51:"长夜不熄 1 星 vigil=8:12 plate=3:5 ex",
		52:"沉锚试深 1 星 ballast=4:6 slow=5 heavyhold.fresh=1",
		54:"借风抬船 0 潮 store=5 ballast=0:2 draw=1 ex",
		58:"缆轮 1 星 store=6 draw=2:3 heavyhold.next=5",
		63:"破晓铁舟 3 潮 b=14:18 shell=2 slam dry.future=1"
	},
	2:{
		0:"刺墨 1 刃 a=5:7 sky.fuel=1 asleep.fire=2",
		1:"月纱 1 潮 b=5:7 asleep.fuel=1 left.slow=2",
		2:"点梦 1 星 asleep.a=4:6 draw=1 wash=2",
		3:"焚梦 2 刃 a=8:10 lit=2:3 woke.fresh=1",
		4:"绀潮问卜 1 星 draw=2:3 mature.fire=2 left.future=1",
		5:"毒针 0 刃 a=2:4 before_art.fuel=1 woke.fire=1",
		6:"封存一梦 1 星 fuel=3:5 no_dream.bud=4 mature.fresh=1",
		9:"幽鳞 1 刃 hit=3:4 woke.fuel=2 mirror=1",
		10:"噩梦挥手 1 星 fuel=2:4 weak=1 left.wait=6",
		11:"浮灯伞 1 潮 b=5:7 dream mature.returnhand=1",
		13:"偷面 1 星 open=2:3 draw=1 before_art.feed=2",
		16:"雾涡 2 潮 b=12:16 feed=3 mature.future=1",
		17:"纠藻 1 刃 woke.returnhand=1 a=4:7 weak=1",
		18:"返照螺 1 潮 b=5:8 sky.fuel=3 kindle=1",
		19:"月影 1 星 fuel=3:5 frost=1 woke.pause=1",
		21:"照心镜 1 潮 b=7:10 mature.draw=1 no_dream.feed=3",
		22:"听月 0 星 draw=1:2 mature.fire=2 no_dream.fuel=2 ex",
		25:"夜蝶 1 潮 spentash.returnhand=1 b=8:11 cinder=1",
		28:"凝华 1 潮 b=7:10 frost=2 mature.future=1",
		30:"泼墨 1 星 fuel=5:7 wash=3 dry.fresh=1 ex",
		32:"噬心焰 1 刃 a=3:6 flare=1 kindle=1",
		33:"测天盘 1 星 asleep.draw=2:3 no_dream.e=2 ex",
		34:"棘花 1 刃 a=5:7 fuel=2 woke.returnhand=1",
		36:"双生蕊 1 星 dye=7:10 asleep.bud=3 no_dream.fresh=1",
		37:"不系舟 1 潮 b=8:12 frost=1 left.fresh=2",
		42:"枯骨笛 2 星 fuel=6:9 no_dream.weak=2 asleep.feed=6",
		43:"啖月 1 刃 lit=4:5 draw=1 before_art.feed=2",
		45:"长眠冰莲 2 潮 mature.fresh=2 b=14:19 frost=2 pause=2",
		46:"镜海 2 星 dye=13:18 frost=2 kindle=1",
		47:"彼岸舟 2 刃 mature.returnhand=1 a=10:15 mirror=3 wake=3",
		51:"白莲生 2 潮 b=20:26 lotus=10 ex",
		52:"水井回音 1 星 fuel=2:4 fire=2 woke.fresh=1",
		55:"云市蜃影 2 星 mature.e=1 bud=9:12 mirror=2",
		58:"凝时瓶 1 星 mature.fresh=1 pause=2 bud=5:8",
		60:"星坠海床 2 刃 pierce=10:13 mirror=4:5 foil.fire=2",
		62:"寒鳞剥落 1 刃 pierce=7:10 soot=1 kindle=1"
	}
}

const EFFECTS={
	"vigil":"留盾1轮，本轮用过船技则改为#轮",
	"steam":"花4舱恢复#点能量","kindle":"花3烬恢复#点能量",
	"tines":"花1舱再攻击2次，每次#点伤害","maw":"造成等同目标护盾值的伤害。目标无盾则耗尽棘，每点造成#点伤害",
	"lotus":"花3烬回复#点生命，不足则施加6墨"
}
const CONDITIONS={"before_art":"本轮未用战技","no_dream":"无梦种"}
const TERMS={}

static func when(s:Dictionary,test:String)->bool:
	match test:
		"before_art":return not s.art_used
		"no_dream":return s.dream==0
	return false

static func apply(f,code:String,n:int,_suit:int)->bool:
	var s=f.s
	match code:
		"vigil":s.hold+=n if s.art_used else 1
		"steam":
			if s.cargo>=4:
				s.cargo-=4
				s.energy+=n
		"kindle":
			if s.ash>=3:
				s.ash-=3
				s.energy+=n
		"tines":
			if s.cargo>0:
				s.cargo-=1
				f._strike(n,2)
		"maw":
			# Read armour exactly once. Breaking it here must not also
			# consume the courier's thorns on the same bite.
			var teeth=preload("res://scripts/formation.gd").armor(s,s.target)
			if teeth==0:
				teeth=s.resource*n
				s.resource=0
			f._strike(teeth)
		"lotus":
			if s.ash>=3:
				s.ash-=3
				f._heal(n)
			else:f._gain(6)
		_:return false
	return true
