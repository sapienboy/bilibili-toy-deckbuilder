extends RefCounted
## 分管结算。存档、伤害收据与部位生命按整场计，出手、吸血与血条只认当前这一管。
## 下限以内的生命尚未上场，必须等下一轮 Foes.begin 才能动它。
const Seal=preload("res://scripts/day_seal.gd")
const Menagerie=preload("res://scripts/menagerie.gd")

static func count(s:Dictionary)->int:
	if s.enemy==Seal.ID:return Seal.BREAKS.size()+1
	return 2 if Menagerie.boss(s.enemy) else 1

static func reserve(s:Dictionary,phase:int=-1)->int:
	if not Menagerie.boss(s.enemy):return 0
	if phase<0:phase=s.phase
	if phase==0:return s.foe_max
	if s.enemy==Seal.ID:
		return floori(s.foe_max*Seal.BREAKS[phase-1]/100.) if phase<=Seal.BREAKS.size() else 0
	return floori(s.foe_max*.5) if phase==1 else 0

# 无需在存档里再写一个可能和实际生命冲突的开关。
static func down(s:Dictionary)->bool:
	return Menagerie.boss(s.enemy) and s.foe_hp>0 and s.foe_hp<=reserve(s)

static func ceiling_hp(s:Dictionary)->int:
	return reserve(s,s.phase-1) if Menagerie.boss(s.enemy) else s.foe_max

static func current(s:Dictionary)->int:
	return maxi(0,s.foe_hp-reserve(s))

static func readout(s:Dictionary)->Dictionary:
	var edge=reserve(s)
	return {"health":maxi(0,s.foe_hp-edge),"cap":ceiling_hp(s)-edge,"reserve":edge,
		"phase":s.phase,"count":count(s),"down":down(s)}

static func enter(s:Dictionary):
	if not down(s):return
	# 较早的存档可能已经把第二管打掉了一截。换幕时从独立的满管起步。
	s.foe_hp=reserve(s)
	s.phase+=1
	s.pturn=1
	s.stars=0
