extends RefCounted
const Tune=preload("res://scripts/tuning.gd")
## A bronze seal, three impressions. Only use public actions and the hand.
## Different strikes in one flurry do not count as two colours of card.
const ID=112
const HP=480
# Two visible impressions. A finishing blow can still carry through.
const BREAKS=[77,47]
const NAME="押日兽"
const TRAIT="它把收据压在掌下，守着取信的日子。"
const TIPS=["压印","涂日","破盾，或用两种花色各命中一次，叫它抬爪。"]
const STEPS=["压印","涂日","落款"]
const MOVES=[
	[[46,1,42,"impress"],[52,1,30,"impress"]],
	[[28,2,26,"rubout"],[30,2,6,"rubout"]],
	[[22,4,28,"sign"],[24,4,0,"sign"]]
]

static func shifts(s:Dictionary)->bool:
	return s.foe_hp>0 and s.phase<3 and s.foe_hp*100<=BREAKS[s.phase-1]*s.foe_max

static func plan(phase:int,step:int)->Array:
	var index=(step-1)%2
	return Tune.move(ID,phase,index,MOVES[phase-1][index],"招式").duplicate()

static func hits_by_colour(s:Dictionary)->Array:
	var colors=[]
	var marks=s.get("master",{}).get("hit",[])
	for i in mini(marks.size(),s.played_colors.size()):
		var c=s.played_colors[i]
		if marks[i] and c not in colors:colors.append(c)
	return colors

static func remaining(hand:Array,book)->Array:
	var colors=[]
	for id in hand:
		var c=book.card(id).suit
		if c not in colors:colors.append(c)
	return colors

static func changes(s:Dictionary)->int:
	var n=0
	for i in range(s.played_colors.size()-1,0,-1):
		if s.played_colors[i]==s.played_colors[i-1]:break
		n+=1
		if n>=2:break
	return n

static func overwritten(s:Dictionary)->bool:
	return s.phase==3 and s.played_colors.size()>=2 and s.played_colors[-1]==s.played_colors[-2] and s.last in s.kept_suits

static func count(s:Dictionary)->int:
	match s.phase:
		1:return 2 if s.foe_block==0 else mini(hits_by_colour(s).size(),2)
		2:return 2 if s.get("stamp_in_ink",false) else changes(s)
		_:return s.kept_suits.size()-int(overwritten(s))

static func solved(s:Dictionary)->bool:
	return count(s)>=(3 if s.phase==3 else 2)

static func hits(s:Dictionary)->int:
	return 4-count(s) if s.phase==3 else s.plan[1]

static func live_plan(s:Dictionary)->Array:
	var sheet=s.plan.duplicate()
	sheet[1]=hits(s)
	return sheet

static func per_hit(s:Dictionary)->int:
	var strength=s.plan[0]
	if solved(s):strength-=[32,19,0][s.phase-1]
	strength+=maxi(0,s.turn-13)
	if s.weak>0:strength=floori(strength*.75)
	return strength

static func progress(s:Dictionary)->Dictionary:
	return {"label":["用色","换色","留色"][s.phase-1],"value":count(s),"target":3 if s.phase==3 else 2,"met":solved(s)}

static func hint(s:Dictionary)->String:
	match s.phase:
		1:return "铜爪已抬，重击减弱。" if solved(s) else "击破印甲，或用两种花色各命中一次，可减弱重击。"
		2:
			if s.get("stamp_in_ink",false):return "三枚同色戳已洗去旧墨。"
			return "旧墨已褪。同色连打会让它洇回来。" if solved(s) else "末三张连续换色，或集齐三枚同色戳，每段少19伤。"
		_:return "手里每留一种花色少挨一击，至少一击。末两张同色时，该色不算。"

static func forecast(s:Dictionary)->String:
	var next=s.phase+int(shifts(s))
	return ("换幕后 · " if next!=s.phase else "")+STEPS[next-1]+" · "+["破盾或两色命中","末三张换色或纯色集戳","留不同色的手牌"][next-1]
