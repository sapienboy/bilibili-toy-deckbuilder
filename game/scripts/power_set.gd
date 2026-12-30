extends RefCounted
const Tune=preload("res://scripts/tuning.gd")
## Encounter-only powers. Each rule has one numeric parameter so the face,
## upgrade, stacked icon and actual effect use the same total.
const RANKS=[1,1,1,2,2,2,3,3]
const OFFSET=64
# Name, energy, suit, effect, base, upgrade. IDs are stable save data.
const CARDS=[
	[
		["燕衔针",1,2,"swallow_pin",1,2],
		["拂衣诀",0,1,"brush_cloak",4,6],
		["过江帖",1,0,"river_post",5,7],
		["磨剑石",1,0,"whetstone",4,6],
		["双生翎",1,2,"twin_plumes",6,9],
		["掌中风",1,1,"palm_wind",2,3],
		["白虹贯日",1,2,"sun_halo",1,2],
		["归雁阵",1,0,"geese",1,2]
	],[
		["压浪符",1,1,"wave_seal",2,3],
		["倒钩藤",1,0,"hook_vine",1,2],
		["铜鳞衣",0,2,"bronze_coat",6,9],
		["归帆索",1,2,"mooring",3,5],
		["龙骨钉",1,0,"keel_spike",5,8],
		["抱礁印",1,1,"reef_seal",6,9],
		["灯船引",1,1,"lightship",6,9],
		["北溟垒",1,0,"north_wall",2,4]
	],[
		["漏月砚",1,1,"moon_ink",1,2],
		["绛雪香",0,0,"red_incense",2,4],
		["眠珠",1,1,"sleep_pearl",3,5],
		["萤灯渡",1,0,"firefly",4,6],
		["纸人听雨",1,2,"paper_doll",1,2],
		["冰壶心",1,2,"ice_heart",4,6],
		["蝶返魂",0,2,"butterfly",1,2],
		["一枕星河",1,0,"star_pillow",4,6]
	],[
		["猫眼秤",1,1,"cat_scale",1,2],
		["金线团",1,0,"gold_thread",4,6],
		["小夜市",1,1,"night_market",4,6],
		["鱼签筒",1,0,"fish_sticks",4,6],
		["赊月钱",0,2,"moon_debt",2,3],
		["鼠来宝",1,1,"mouse_gift",6,9],
		["摆渡钱",0,2,"ferry_coin",1,2],
		["千斤坠",1,2,"plummet",1,2]
	]
]
const TERMS={
	"swallow_pin":"每轮首次连出两张不同色的牌时，获得%d羽",
	"brush_cloak":"每轮首次消耗羽，获得%d点护盾",
	"river_post":"每轮首次在潮牌后出刃牌，造成%d点穿盾伤害",
	"whetstone":"每轮首次追斩后，下次牌击多造成%d点伤害",
	"twin_plumes":"每轮首次燕返时，获得%d点护盾",
	"palm_wind":"每轮开始，每点锋获得%d点护盾",
	"sun_halo":"每轮首次三色集戳时，获得%d锋",
	"geese":"每轮首次纯色集戳，下轮多抽%d张",
	"wave_seal":"每轮打出首张潮牌时，装入%d舱",
	"hook_vine":"每轮首次消耗舱时，获得%d棘",
	"bronze_coat":"每轮首次消耗棘时，获得%d点护盾",
	"mooring":"敌人行动后，每点剩盾装1舱，至多%d舱",
	"keel_spike":"每轮首次回澜炮后，下次牌击多%d点伤害",
	"reef_seal":"挡住敌方本轮全部攻击后，造成%d点穿盾伤害",
	"lightship":"不足6舱时集戳，获%d盾，每轮限1次",
	"north_wall":"轮末至少有8舱时，额外保留%d棘",
	"moon_ink":"每轮打出首张潮牌时，获得%d墨",
	"red_incense":"每轮首次消耗墨时，获得%d点护盾",
	"sleep_pearl":"每轮开始时有墨，获得%d点护盾",
	"firefly":"每轮首次消耗墨时，追加%d点穿盾伤害",
	"paper_doll":"每轮首次拓梦后，抽%d张牌",
	"ice_heart":"每轮首次拓梦后，下轮获得%d点护盾",
	"butterfly":"每轮打出首张刃牌时，获得%d墨",
	"star_pillow":"每轮首次三色集戳时，获得%d墨",
	"cat_scale":"每轮出过零费牌后，首张付费牌给%d筹",
	"gold_thread":"每轮首次消耗筹，下次牌击多造成%d点伤害",
	"night_market":"每轮开始时有至少3筹，获得%d点护盾",
	"fish_sticks":"每轮首次用顺爪抽到零费牌时，下次牌击多%d点伤害",
	"moon_debt":"每轮首次用顺爪抽到付费牌时，获得%d筹",
	"mouse_gift":"响铃后手牌不超过3张时，下轮获得%d点护盾。每轮限1次",
	"ferry_coin":"每轮首次顺爪后，下轮多抽%d张牌",
	"plummet":"每轮首次纯色集戳时，每张手牌造成%d点穿盾伤害"
}

# 打出能力时只做一次的动作不写入常驻图标，也不随同名叠放重复。
const OPENING=[
	[["feather",1],["slow",4],["next",3],["fuel",1],["draw",1],["feather",2],["fresh",1],["stamp",1]],
	[["b",4],["ballast",3],["fuel",1],["slow",5],["ballast",4],["b",6],["hold",1],["fuel",2]],
	[["fuel",1],["fuel",2],["b",4],["next",3],["fresh",1],["fuel",3],["draw",1],["frost",1]],
	[["show_top",1],["coinbag",2],["coinbag",2],["plan",1],["b",4],["draw",1],["fare",1],["fresh",2]]]

# The one-off upgrade may arrange something for a later turn.
static func _on_play(code:String,template:String)->String:
	match code:
		"slow":return "打出时，给下轮存#点护盾"
		"fresh":return "打出时，使下轮多抽#张牌"
		"next":return "打出时，使下次牌击多#点伤害"
		"frost":return "打出时，使墨在#轮内不减少"
		"hold":return "打出时，使剩余护盾保留#轮"
	return "打出时"+template

static func append_to(collection:Dictionary,effects:Dictionary={},resources:Array=[]):
	for h in CARDS.size():
		for i in CARDS[h].size():
			var row=CARDS[h][i]
			var code=row[3]
			for plus in [false,true]:
				var n=row[4+int(plus)]
				var suffix="+" if plus else ""
				var id="%d_%02d"%[h,OFFSET+i]+suffix
				n=Tune.effect(id,0,code,n,TERMS[code].replace("%d","#"))
				var passive=TERMS[code]%n+"。"
				var clauses=PackedStringArray([passive.trim_suffix("。")])
				var ops=[[code,n,""]]
				if plus and not effects.is_empty():
					var bonus=OPENING[h][i].duplicate()
					var line=_on_play(bonus[0],effects[bonus[0]]).replace("@",resources[h])
					bonus[1]=Tune.effect(id,1,bonus[0],bonus[1],line)
					ops.append([bonus[0],bonus[1],""])
					clauses.append(line.replace("#",str(bonus[1])))
				ops.append(["ex",1,""])
				assert(not collection.has(id),"能力牌编号重复 "+id)
				collection[id]={"id":id,"name":row[0]+suffix,"hero":h,"rank":RANKS[i],
					"kind":"power","cost":Tune.cost(id,row[1]),"suit":row[2],"art":OFFSET+i,
					"text":"。".join(clauses)+"。","clauses":clauses,"tags":PackedStringArray([code,ops[1][0]] if clauses.size()>1 else [code]),"passive":passive,"grants":{code:n},"fx":ops}

static func setup(s:Dictionary):
	s.merge({"boons":{},"boon_marks":[]},false)

# Only the exhausted pile can prove ownership. Reject a copied
# or inflated total. Old saves predate all of these powers.
static func restore(s:Dictionary,slots:Array)->bool:
	setup(s)
	if not (s.boons is Dictionary and s.boon_marks is Array):return false
	var expected={}
	for item in slots:
		for code in item.values:
			if TERMS.has(code):expected[code]=item.values[code]
	if s.boons!=expected:return false
	var seen={}
	for code in s.boon_marks:
		if not (code is String) or not expected.has(code) or seen.has(code):return false
		seen[code]=true
	return true

static func install(s:Dictionary,code:String,n:int):
	s.boons[code]=s.boons.get(code,0)+n

# A second copy strengthens future activations, never refreshes a spent one.
static func _once(s:Dictionary,code:String)->int:
	if s.outcome!="" or not s.boons.has(code) or code in s.boon_marks:return 0
	s.boon_marks.append(code)
	return s.boons[code]

static func begin(f):
	var s=f.s
	s.boon_marks.clear()
	if s.boons.is_empty() or s.outcome!="":return
	match s.hero:
		0:
			if s.resource>0:f._shield(s.resource*_once(s,"palm_wind"))
		2:
			if s.resource>0:f._shield(_once(s,"sleep_pearl"))
		3:
			if s.chips>=3:f._shield(_once(s,"night_market"))

static func after_text(f,card:Dictionary,color:int):
	var s=f.s
	if s.boons.is_empty() or s.outcome!="":return
	match s.hero:
		0:
			if s.last>=0 and color!=s.last:
				s.feather=mini(6,s.feather+_once(s,"swallow_pin"))
			if s.stance>=0:
				f._shield(_once(s,"twin_plumes"))
			if s.last==1 and color==0:
				f._damage(_once(s,"river_post"),true)
		1:
			if color==1 and s.suits[1]==0:
				s.cargo=mini(24,s.cargo+_once(s,"wave_seal"))
		2:
			if color==1 and s.suits[1]==0:f._gain(_once(s,"moon_ink"))
			if color==0 and s.suits[0]==0:f._gain(_once(s,"butterfly"))
		3:
			if card.cost>0 and s.free>0:s.chips=mini(8,s.chips+_once(s,"cat_scale"))

# Take snapshots around individual operations. For example, a card may spend
# feathers and then earn some back. Net change over a whole play is ambiguous.
static func stock(s:Dictionary)->int:
	match s.hero:
		0:return s.feather
		1:return s.cargo
		2:return s.ash
		_:return s.chips

static func spent(f,prior:int,resource_before:int=-1):
	var s=f.s
	if s.boons.is_empty() or s.outcome!="":return
	match s.hero:
		0:
			if s.feather<prior:f._shield(_once(s,"brush_cloak"))
		1:
			if s.resource<resource_before:f._shield(_once(s,"bronze_coat"))
			if s.cargo<prior:f._gain(_once(s,"hook_vine"))
		2:
			if s.resource<resource_before:
				f._shield(_once(s,"red_incense"))
				f._damage(_once(s,"firefly"),true)
		3:
			if s.chips<prior:s.next+=_once(s,"gold_thread")

static func dream_burst(f):
	f._gain(_once(f.s,"butterfly"))

static func follow(s:Dictionary):
	s.next+=_once(s,"whetstone")

static func chime(s:Dictionary):
	if s.hand.size()<=3:s.slow+=_once(s,"mouse_gift")

static func combo(f,pure:bool,three_colors:bool):
	var s=f.s
	if s.boons.is_empty() or s.outcome!="":return
	match s.hero:
		0:
			if three_colors:f._gain(_once(s,"sun_halo"))
			if pure:s.extra+=_once(s,"geese")
		1:
			if s.cargo<6:f._shield(_once(s,"lightship"))
		2:
			if three_colors:f._gain(_once(s,"star_pillow"))
		3:
			if pure:f._damage(s.hand.size()*_once(s,"plummet"),true)

static func art(f,turned:int,caught:bool=true):
	var s=f.s
	if s.boons.is_empty() or s.outcome!="":return
	match s.hero:
		0:f._shield(_once(s,"twin_plumes"))
		1:
			# Only the cargo actually converted by this cannon counts as spent.
			if turned>0:f._gain(_once(s,"hook_vine"))
			s.next+=_once(s,"keel_spike")
		2:
			# Copying a margin or reading the ink level never consumes ink.
			# The spending powers fire exclusively in spent().
			f._draw(_once(s,"paper_doll"))
			s.slow+=_once(s,"ice_heart")
		3:
			s.extra+=_once(s,"ferry_coin")
			if not caught:return
			if s.win_bet:s.next+=_once(s,"fish_sticks")
			else:s.chips=mini(8,s.chips+_once(s,"moon_debt"))

static func after_attack(f):
	var s=f.s
	if s.hero!=1 or s.boons.is_empty() or s.outcome!="":return
	if s.block>0:s.cargo=mini(24,s.cargo+mini(s.block,_once(s,"mooring")))
	if s.clean:f._damage(_once(s,"reef_seal"),true)

static func faded_thorns(s:Dictionary)->int:
	var kept=_once(s,"north_wall") if s.cargo>=8 else 0
	return mini(s.resource,floori(s.resource*0.5)+kept)
