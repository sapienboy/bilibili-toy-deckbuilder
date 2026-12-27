extends RefCounted
## Measured brush poses. Forms are forward stroke / return cut / thrust.
## The same three accents are interpreted by each courier's own tool.
const HERO=["blade","wave","ink","brush"]
# The third sheet. Motion, leading stroke, wind-up as a fraction of the
# contact time, weight. A posture does not imply damage: only the report
# may call for an additional slash (for instance from a full quill).
const PAGE={
	"0_32":["cut",0,.29,1.04],    # 碎印，短促斜劈
	"0_33":["parry",1,.43,.88],  # 回风轮，收剑成环
	"0_34":["step",0,.24,.87],   # 断桥诀，蹬地脱身
	"0_35":["cut",0,.46,1.21],    # 满月斩，负重长弧
	"0_36":["lift",1,.38,.61],   # 烛尖舞，轻挑收势
	"0_37":["parry",1,.29,.74],  # 牵红线，转腕护身
	"0_38":["thrust",2,.44,1.14],# 逐日贯虹，压肩直刺
	"0_39":["parry",0,.46,.63],  # 折金扇，合势藏锋
	"0_40":["cut",0,.23,.78],    # 陨星急雨，五道短弧交错
	"0_41":["lift",1,.32,1.03],  # 七剑叠影，一剑取势
	"0_42":["lift",1,.47,.90],   # 燎天羽，提锋蓄势
	"0_43":["cut",0,.37,1.17],   # 分海，劈下再挑
	"0_44":["step",1,.32,.65],   # 借一刻，收肩换步
	"0_45":["step",1,.42,1.07],  # 红衣掠影，退步回护
	"0_46":["lift",1,.27,.98],   # 破笼，挑断门闩
	"0_47":["parry",2,.41,.84]   # 太阳雨，横剑收光
}

static func limit(id:String)->int:
	# Five native contacts, plus the optional repeat from 昨日急递.
	return 6 if id.trim_suffix("+")=="0_40" else 4

static func lantern(id:String)->bool:
	return id.trim_suffix("+") in ["1_02","1_23","1_31","1_51"]

static func form(id:String)->int:
	var base=id.trim_suffix("+")
	if base in PAGE:return PAGE[base][1]
	match base:
		"0_02","0_14","0_50","1_03","1_04","1_09","1_16","1_24","1_27","1_41","1_45",\
		"2_00","2_05","2_24","2_30","3_00","3_14","3_29":return 2
		"0_01","0_03","0_10","0_15","0_28","1_02","1_23","1_31","1_51",\
		"2_01","2_03","2_12","2_19","2_22","2_32","3_01","3_02","3_31","3_40":return 1
	return 0

static func visitor(kind:String,pattern:String)->String:
	if pattern in ["spark","drain"]:return "pulse"
	if pattern in ["frost","snow","flame","cinder","lamp"]:return "breath"
	match kind:
		"dragon":return "breath"
		"smash","dial":return "wave"
		"volley","wind":return "wind"
		"bind","mask","swallow":return "ink"
		"bell","pulse","charge":return "pulse"
	return "blade"

static func contact(enemy:int,kind:String,pattern:String)->String:
	# A partner's order can have an empty pattern. Its body still tells us
	# whether the strike came from a wing, a jaw or a claw.
	if pattern=="cinder":return "breath"
	if pattern in ["ratchet","saw","parity"]:return "gear"
	if pattern in ["bind","string","redthread","mask","twins","stitch"]:return "silk"
	if pattern in ["drain","spark"]:return "current"
	if pattern in ["spring","arrow","horn","lure"]:return "point"
	if enemy in [0,11,17,31,100,101] and (pattern=="claw" or kind in ["slash","pierce"]):return "pincer"
	if enemy in [7,27,34,45] and kind in ["pierce","slash"]:return "bite"
	if enemy in [1,12,19,32,35,102,103]:
		if pattern=="dive":return "beak"
		if pattern in ["flap","steel","gust"] or (pattern=="" and kind in ["slash","pierce","volley"]):return "plume"
	if enemy in [9,28] and kind in ["slash","smash","parry"]:return "claw"
	if pattern=="reef":return "reef"
	if pattern in ["guard","salt","hollow","smash"] or (kind=="smash" and pattern==""):return "rim"
	if kind in ["smash","dial"]:return "bash"
	return visitor(kind,pattern)

# A home slot is also the hit box. Only short-range enemies step outside
# their lane; the bird's rain of feathers and a dragon stay in place.
static func closes(enemy:int,kind:String,pattern:String)->bool:
	if enemy in range(11,17) or enemy>=100:return false
	if pattern.is_empty():return enemy in [0,2,7,9,17,27] and kind in ["slash","smash","pierce"]
	match pattern:
		"claw","fang","venom","jaw","dive","smash","spring","horn":return true
		"guard":return enemy in [0,2,10,23]
		"sword":return enemy in [2,4,8,21,26,28,30,38,46]
		"buff":return enemy==4
	return false
