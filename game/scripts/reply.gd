extends RefCounted
## A reply replaces the printed effect only. Cost, suit, stamp, hand movement,
## once-a-turn powers and all responses to playing that suit resolve as usual.
const PRICE=preload("res://scripts/foundation.gd").REPLY_COST

static func marked(card:Dictionary)->bool:
	return card.get("art",-1)==2 and card.get("rank",-1)==0

static func label(card:Dictionary)->String:
	var plus=int(str(card.id).ends_with("+"))
	match card.hero:
		0:return "得2锋、%d羽"%(1+plus)
		1:return "装%d舱、得1棘"%(4+plus)
		2:return "施3墨、得%d烬"%(2+plus)
		3:return "得1铃、%d筹"%(2+plus)
	return ""

static func info(f,index:int)->Dictionary:
	var s=f.s
	if index<0 or index>=s.hand.size() or s.outcome!="":return {}
	var card=f.book.card(s.hand[index])
	if not marked(card):return {}
	var why=""
	if s.reply_used:why="本轮已回函"
	elif s.hp<=PRICE:why="回函须留1点生命"
	elif s.energy<card.cost:why="能量不足"
	return {"price":PRICE,"enabled":why.is_empty(),"reason":why,"effect":label(card),
		"line":"付%d血，%s"%[PRICE,label(card)]}

static func send(f,card:Dictionary):
	var s=f.s
	s.reply_used=true
	f._injury(PRICE,true)
	var plus=int(str(card.id).ends_with("+"))
	match s.hero:
		0:
			s.feather=mini(6,s.feather+1+plus)
			f._gain(2)
		1:
			s.cargo=mini(24,s.cargo+4+plus)
			f._gain(1)
		2:
			s.ash=mini(12,s.ash+2+plus)
			f._gain(3)
		3:
			s.chips=mini(8,s.chips+2+plus)
			f._gain(1)
