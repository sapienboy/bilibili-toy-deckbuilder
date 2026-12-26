extends RefCounted
## Only finished postmark sets give charge. The meter travels with the courier,
## while an activation belongs to the encounter that consumed it.
const MAXIMUM=preload("res://scripts/foundation.gd").TIDE_LIMIT
const TITLES=["万燕归巢","十八人齐桨","水月重明","满袋金鳞"]
const EFFECTS=[
	"得1羽，立即追斩一次。",
	"装6舱，剩余护盾保留至下轮。",
	"施3墨，梦种增加6点。",
	"得2筹，按手牌数造成穿盾伤害，每张计1点。"
]
static func start(s:Dictionary,run_data:Dictionary):
	s.tide=clampi(int(run_data.get("tide",0)),0,MAXIMUM-1)
	s.tide_bursts=0

static func restore(s:Dictionary)->bool:
	s.merge({"tide":0,"tide_bursts":0},false)
	return s.tide is int and s.tide in range(MAXIMUM) and s.tide_bursts is int and s.tide_bursts>=0

static func marked(f):
	var s=f.s
	s.tide+=1
	if s.tide<MAXIMUM:return
	s.tide=0
	s.tide_bursts+=1
	match s.hero:
		0:
			s.feather=mini(6,s.feather+1)
			f._flash()
		1:
			s.cargo=mini(24,s.cargo+6)
			s.hold=maxi(s.hold,1)
		2:
			f._gain(3)
			s.dream=mini(36,s.dream+6)
		3:
			s.chips=mini(8,s.chips+2)
			f._damage(s.hand.size(),true)
static func description(s:Dictionary)->String:
	return "潮汐 · %s %d/%d。集齐一组涨一格，跨战保留。满格时%s"%[TITLES[s.hero],s.tide,MAXIMUM,EFFECTS[s.hero]]
