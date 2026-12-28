extends RefCounted
## Side-story cards use permanent IDs outside the ordinary catalogue and its reward pools.
const START=72
const COUNT=4
const SHEET="threads"
# The four columns follow the stories in shore_threads.gd. No card on this
# sheet is a first-clear unlock, a shop item or a random battle reward.
const ROWS=[
	[
		"燕尾牵丝 1 星 draw=1 alt=1 fin.returnhand=1 >> draw=2 alt=1 returnhand=1",
		"并碗听风 1 潮 b=6 in_form.fresh=2 no_form.silk=2 >> b=7 in_form.fresh=2 silk=2",
		"抢头锣 1 刃 a=6 first.open=1 follow.fletch=1 >> a=8 open=1 follow.fletch=1",
		"留根一剑 1 刃 a=7 no_feather.returnhand=1 feather=1 >> a=8 returnhand=1 feather=1"
	],
	[
		"桅边纸燕 1 星 draw=1 before_art.store=5 anchored.fresh=1 >> draw=2 before_art.store=5 fresh=1",
		"舱里添饭 1 潮 b=6 emptyhold.slow=6 heavyhold.stay=1 >> b=8 slow=6 heavyhold.stay=1",
		"定船锣 1 刃 a=7 first.ballast=4 late.raft=2 >> a=8 ballast=4 late.raft=2",
		"浮畦再青 1 潮 b=5 boiler=1 left.future=1 >> b=7 fuel=1 boiler=1 left.future=1"
	],
	[
		"墨燕衔笺 1 星 draw=1 asleep.pause=1 no_dream.bud=5 >> draw=2 asleep.pause=1 bud=5",
		"缺月成双 1 潮 b=6 no_dream.wash=3 asleep.feed=3 >> b=7 no_dream.wash=3 asleep.feed=3 woke.fresh=1",
		"锣惊旧梦 1 刃 a=7 first.wake=2 late.bud=6 >> a=8 first.wake=2 bud=6",
		"梦里新芽 1 潮 b=5 woke.bud=5 left.wait=7 >> b=7 bud=5 left.wait=7"
	],
	[
		"燕子换信 1 星 shown.fresh=1 draw=1 show_top >> fresh=1 draw=1 show_top=1",
		"碰碗分筹 1 潮 b=5 betok.cover_chip=7 betfail.coinbag=2 >> b=7 betok.cover_chip=7 betfail.coinbag=2 show_top=1",
		"头锣尾铃 1 刃 a=7 first.fuel=2 late.deal=2 >> a=8 fuel=2 late.deal=2",
		"割头茬 0 潮 b=3 cash.returnhand=1 left.fresh=1 >> b=4 returnhand=1 left.fresh=1"
	]
]

static func key(hero:int,thread:int)->String:
	return "%d_%02d"%[hero,START+thread] if hero in range(4) and thread in range(COUNT) else ""

static func valid(id:Variant)->bool:
	if not id is String:return false
	var raw:String=id.trim_suffix("+")
	if raw.length()!=4 or not raw[0].is_valid_int() or not raw.substr(2).is_valid_int():return false
	return raw==key(int(raw[0]),int(raw.substr(2))-START)
