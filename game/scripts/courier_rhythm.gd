extends RefCounted
## 只读取手牌、已出的牌与明牌信息。卡牌、合印、额外条件高亮共用这些判定。
const Formation=preload("res://scripts/formation.gd")
const Marks=preload("res://scripts/encounter_marks.gd")
const SUITS=["刃","潮","星"]
const CONDITIONS={
	"reprise":"折返",
	"under_fire":"主敌将连击时",
	"unbroken":"上轮未失血",
	"reading":"手中另有留手牌",
	"on_credit":"已有下轮收益",
	"top_free":"亮出的牌是零费牌",
	"top_paid":"亮出的牌是付费牌",
	"on_tail":"紧接零费牌",
	"vacant":"剩余手牌至多1张"
}
const EFFECTS={
	"peel":"将目标至多#点护盾转给自己",
	"echo_left":"立即结算最左的留手效果#次"
}

# 仅在手中查找仍能正常留到轮末的牌。被锁住或即将烧毁的牌不算。
static func margin(f)->Dictionary:
	var s=f.s
	for slot in s.hand.size():
		if not Marks.can_touch(s,slot) or slot==s.get("kindled",-1):continue
		var card=f.book.card(s.hand[slot])
		for fx in card.fx:
			if fx[2]=="left":
				var value=fx[1]
				var line={"slow":"得%d盾","wait":"穿盾%d伤","future":"回%d能","fresh":"抽%d张"}
				return {"index":slot,"name":card.name,"code":fx[0],"amount":value,"text":line[fx[0]]%value}
	return {}

static func read_now(f,times:int=1):
	copy_note(f,margin(f),times)

static func copy_note(f,note:Dictionary,times:int):
	if note.is_empty():return
	# 固定这一次抄下的字。翻到的新牌不参加这次结算。
	for i in times:
		if f.s.outcome!="":return
		match note.code:
			"slow":f._shield(note.amount)
			"wait":f._damage(note.amount,true)
			"future":f.s.energy+=note.amount
			"fresh":f._draw(note.amount)

static func visible(f)->Dictionary:
	var s=f.s
	if s.known_top=="" or s.draw.is_empty() or s.draw.back()!=s.known_top:return {}
	return f.book.card(s.known_top)

# note_card 已经把本张的实际花色写入，上一张费用在本张结算后才替换。
static func matches(f,key:String)->bool:
	var s=f.s
	match key:
		"reprise":
			var line=s.played_colors
			return line.size()>=3 and line[-1]==line[-3] and line[-1]!=line[-2]
		"under_fire":return s.plan[1]>=2 and f.Foes.attack(s)>0
		"unbroken":return s.turn>1 and not s.hurt
		"reading":return not margin(f).is_empty()
		"on_credit":return s.future+s.extra+s.delay+s.slow+s.returning.size()>0
		"top_free","top_paid":
			var card=visible(f)
			return not card.is_empty() and (card.cost==0)==(key=="top_free")
		"on_tail":return s.played>0 and s.get("last_free",false)
		"vacant":return s.hand.size()<=1
	return false

static func apply(f,code:String,n:int)->bool:
	var s=f.s
	match code:
		"peel":
			var amt=mini(n,Formation.armor(s,s.target))
			if amt<=0:return true
			if s.target==0:
				s.foe_block-=amt
				s.ward=maxi(0,s.ward-amt)
			else:s.sides[s.target-1].block-=amt
			f._print_shield(amt)
			if Formation.armor(s,s.target)==0:f.Rel.broken_guard(f)
		"echo_left":read_now(f,n)
		_:return false
	return true
