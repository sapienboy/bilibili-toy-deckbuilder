extends RefCounted
## Complete replacement rows by permanent collection index. The common
## printer supplies identity, rarity, art and both editions of each card.
const ROWS={
	0:{
		0:"燕尾斩 1 刃 a=6:8 sky.feather=1",
		1:"朱印封缄 1 潮 b=5:7 edge.fuel=1 fin.slow=2",
		2:"追星剑 1 星 a=4:6 draw=1 alt=1",
		3:"穿云破 2 刃 hit=6:8 plume_guard=5",
		5:"双城急件 1 星 fuel=2:3 edge.draw=1 sea.fresh=2",
		6:"飞檐走壁 0 潮 b=4:6 edge.fuel=1 no_feather.feather=1",
		7:"截矢 1 潮 b=6:9 att.feather=2 idle.slow=4",
		8:"灼羽 1 刃 a=6:9 fuel=1 plume_gap=1",
		9:"烫金手套 1 潮 b=4:7 silk=2 full_edge.hold=1",
		10:"错刃 1 刃 hit=4:5 crack.feather=2 edge.quill=1",
		11:"焚信 0 星 pay=2:1 fuel=2 no_feather.feather=1",
		12:"环锋 1 刃 a=5:7 red=2:3 returnhand=1",
		13:"花下雀 1 星 b=5:8 edge.draw=2 left.fresh=1",
		14:"熔锋 2 刃 pierce=16:21 foil.open=1 fin.quill=1",
		15:"交剪 1 刃 a=6:9 sea.a=5 sky.b=5",
		16:"残阳 1 潮 b=7:10 low.fuel=2 left.slow=6",
		17:"悬锋 1 星 wait=9:12 fuel=1 plume_draw=1",
		18:"逆风寻路 0 星 tiny.b=4 draw=1:2 ex",
		19:"流焰 1 刃 a=6:8 winged.fresh=1 flock=2:3",
		20:"一声笛 1 星 draw=2:3 left.future=1",
		22:"赤羽飞书 0 刃 a=3:5 draw=1 follow.fresh=1 ex",
		23:"骤雨 1 刃 stance.temp=2 multi=2:3 follow.fresh=1",
		24:"梅落一式 2 刃 a=8:12 full_edge.future=1 spend=6:8",
		26:"缠缨 1 潮 b=7:10 weak=1:2 fin.hold=1",
		27:"出征鼓 1 星 first.feather=1 speed=3:5 bird=1 ex",
		28:"归巢双燕 1 刃 hit=4:6 fletch=1 returnhand=1",
		29:"火烧云 2 刃 a=13:18 open=2 no_feather.feather=2",
		30:"落红盾 1 潮 b=5:8 sword=3:4 follow.hold=1",
		31:"星火驿道 1 星 first.slow=4 case=5:7 ex",
		34:"断桥诀 0 星 bridge_toll=3 e=1:2 ex",
		46:"破笼 1 刃 uncage=2 a=8:12",
		48:"木棉不落 2 潮 b=13:18 flash=1 winged.hold=1",
		49:"凤还巢 2 星 flash=2:3 plume_heal=6 ex",
		55:"倒飞鱼 2 刃 hit=6:8 in_form.returnhand=1 no_form.flock=3:4",
	},
	3:{
		0:"鱼骨镖 0 刃 a=2:4 sea.coinbag=1",
		1:"笠下藏身 1 潮 b=5:7 late.fuel=1 betfail.slow=4",
		2:"铃儿响 1 星 a=2:4 draw=1 sea.coinbag=1",
		3:"猫爪剪影 2 刃 a=6:8 run=2:3 betok.bank_chip=1",
		4:"掷钱 0 刃 read_coin=5:8 coinbag=1",
		8:"飞猫扑食 1 刃 a=6:9 first.a=5 shown.draw=1",
		10:"万能匙 0 星 shown.fresh=1 future=1:2 fare ex",
		11:"福袋 1 潮 bag=2:3 pocket=1 left.fresh=1",
		12:"藏金盒 1 星 b=3:6 fuel=1 bank_chip=1",
		13:"满盘掷 1 刃 read_coin=7:10 coinbag=2 ante=2",
		14:"鱼争 1 刃 hit=3:5 chain=2 cash.a=6 returnhand=1",
		15:"愿者上钩 1 星 fare draw=2:3 late.fuel=2",
		17:"听骰 0 潮 b=4:6 show_top hedge=1 ex",
		18:"酥鱼 1 潮 b=6:9 plan freeplay.draw=1",
		19:"金尾扫 0 刃 a=2:4 swipe=2 cash.coinbag=2",
		20:"铜钱见底 1 刃 a=7:10 dry.fresh=2 betfail.coinbag=3",
		22:"滚线球 0 刃 a=3:5 shown.coinbag=1 late.draw=1 ex",
		23:"软肉垫 1 潮 b=5:8 worth=2 cash.slow=8",
		27:"打盹 1 潮 b=6:9 roll=2 left.slow=8",
		28:"八角镖 1 刃 a=5:8 full=2:3 returnhand=1",
		30:"偷酒 0 刃 pay=2 a=9:13 betfail.e=1 left.wait=4",
		31:"拨风铃 1 潮 b=6:9 bell=1 cash.coinbag=2 ex",
		33:"九影 1 刃 multi=3:4 free=3 streak.fresh=1",
		34:"零碎银两 1 星 loose_silver=9:12 swing=1 coinbag=3 ex",
		35:"猫步地图 1 星 bigrack.b=6 draw=3:4 fare",
		36:"银哨急召 1 星 den=5:7 hedge=1 cash.fresh=2 ex",
		38:"铜锅挡 1 潮 b=6:9 free=4 cover_chip=6",
		40:"金铃颤 0 星 shown.draw=1:2 bell=1 ex",
		41:"摇钱树 1 星 freeplay.coinbag=2 zero=4:6 ex",
		42:"蒙面行窃 1 刃 a=7:11 run=4 cash.fuel=2",
		43:"踏云靴 0 潮 b=5:7 shown.fresh=1 roll=1 ex",
		44:"百猫夜行 2 刃 spare_chips.temp=1 rain=3:4 run=3",
		45:"倒转钟楼 1 潮 b=9:12 clock_turn=2 ex",
		46:"碧眼 1 星 open=2:3 shown.draw=2 show_top",
		53:"灯市收摊 1 刃 a=7:9 worth=2 cash.ante=3",
		54:"云间跳板 0 星 fare fuel=1 coinbag=0:1 ex",
	}
}

const CONDITIONS={
	"no_feather":"无羽","full_edge":"有3锋",
	"in_form":"本牌用剑式","no_form":"未用剑式",
	"spare_chips":"至少2筹","cash":"本轮已收摊","streak":"连中未断","shown":"牌顶已亮"
}
const EFFECTS={
	"plume_guard":"花2羽得#盾","plume_gap":"花1羽让敌人露出#轮破绽",
	"plume_draw":"花1羽下轮多抽#张","plume_heal":"花1羽回复#点生命",
	"bank_chip":"花1筹，下轮多#点能量","cover_chip":"花1筹，下轮获得#点护盾",
	"show_top":"亮出牌顶","read_coin":"掷钱，造成#点伤害或获得#点护盾",
	"bridge_toll":"有2枚邮戳就移除末戳，否则失去#点生命",
	"uncage":"本轮已追斩则得#羽并追斩1次，否则敌人虚弱1轮",
	"loose_silver":"本轮已响铃则获得#点护盾，否则造成#点伤害",
	"clock_turn":"牌顶已亮则沉底并回1能量，否则下轮多#能量"
}
const TERMS={
	"亮出牌顶":"看看抽牌堆最上面那张，不抽走。空堆不翻。",
	"牌顶已亮":"刚才置顶或翻亮的牌还在抽牌堆顶。抽走后就不算了。",
	"掷钱":"牌顶已亮时，零费打伤害，付费得盾，不抽走。没亮时各占一半。",
	"末戳":"最后盖上的那枚邮戳。撕掉这一枚，前一枚仍留着。",
	"沉底":"把亮出的牌放到抽牌堆最下面。下一张不翻开。"
}

static func when(s:Dictionary,test:String)->bool:
	match test:
		"no_feather":return s.feather==0
		"full_edge":return s.resource==3
		"in_form":return s.stance>=0
		"no_form":return s.stance<0
		"spare_chips":return s.chips>=2
		"cash":return s.hero==3 and s.art_used and s.wager<0
		"streak":return s.luck>0
		"shown":return s.known_top!="" and not s.draw.is_empty() and s.draw.back()==s.known_top
	return false

static func apply(f,code:String,n:int,_suit:int)->bool:
	var s=f.s
	match code:
		"bridge_toll":
			if s.stamps.size()==2:s.stamps.pop_back()
			else:f._injury(n,true)
		"uncage":
			# Test before the blade stamp can supply the fourth edge.
			if s.flashes>0:
				s.feather=mini(6,s.feather+n)
				f._flash()
			else:s.weak+=1
		"loose_silver":
			if s.chimes>0:f._shield(n)
			else:f._strike(n)
		"clock_turn":
			if when(s,"shown"):
				s.draw.push_front(s.draw.pop_back())
				s.known_top=""
				s.energy+=1
			else:s.future+=n
		"plume_guard","plume_gap","plume_draw","plume_heal":
			var fee=2 if code=="plume_guard" else 1
			if s.feather<fee:return true
			s.feather-=fee
			match code:
				"plume_guard":f._shield(n)
				"plume_gap":s.open+=n
				"plume_draw":s.extra+=n
				"plume_heal":f._heal(n)
		"bank_chip","cover_chip":
			if s.chips<1:return true
			s.chips-=1
			if code=="bank_chip":s.future+=n
			else:s.slow+=n
		"show_top":
			s.known_top=s.draw.back() if not s.draw.is_empty() else ""
		"read_coin":
			var attack=f.book.card(s.known_top).cost==0 if when(s,"shown") else f._rand(2)==0
			if attack:f._strike(n)
			else:f._shield(n)
		_:return false
	return true
