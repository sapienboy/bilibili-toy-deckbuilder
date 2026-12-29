extends RefCounted
## Threats belong to a living enemy. The marks never change the voyage deck,
## collection, permanent unlocks, or the energy and postmark rules.
const Orders=preload("res://scripts/hazard_orders.gd")
const Wet="wet"
const TEXT={
	"open":"下轮易伤，受到的攻击伤害提高25%。",
	"weak":"下轮虚弱，牌击伤害降低25%。",
	"lock":"下轮锁住费用最高的手牌，同费取最左边。集齐3枚邮戳解锁。",
	"clog":"下轮少抽1张，改拿1张湿信。集齐三色可洗去并补抽。",
	"burn":"回合结束时烧毁着火的手牌，本战不能再用。"
}

static func can_touch(s:Dictionary,i:int)->bool:
	return i>=0 and i<s.hand.size() and s.hand[i]!=Wet and s.get("sealed",-1)!=i

static func reason(s:Dictionary,i:int)->String:
	if i<0 or i>=s.hand.size():return ""
	if s.hand[i]==Wet:return "湿信不能打出。集齐三色可洗去，补抽1张。"
	if s.get("sealed",-1)==i:return "这张牌已锁，不能打出。集齐一组邮戳即可解锁。"
	return ""

# Keep the exact physical copy marked across a play, a move to the top,
# a skill and a discard. A second copy with the same id must never inherit it.
static func take(s:Dictionary,index:int)->String:
	for key in ["kindled","sealed"]:
		var slot=s.get(key,-1)
		if slot==index:s.erase(key)
		elif slot>index:s[key]=slot-1
	if s.has("gratis"):
		var remaining=[]
		for slot in s.gratis:
			if slot!=index:remaining.append(slot-int(slot>index))
		if remaining.is_empty():s.erase("gratis")
		else:s.gratis=remaining
	return s.hand.pop_at(index)

static func _available(s:Dictionary)->int:
	return s.draw.size()+s.discard.size()+s.spent.size()+s.hand.size()-s.hand.count(Wet)

static func _costliest(s:Dictionary,book,skip:int=-1)->int:
	var slot=-1
	for i in s.hand.size():
		if i==skip or not can_touch(s,i):continue
		if slot<0 or book.card(s.hand[i]).cost>book.card(s.hand[slot]).cost:slot=i
	return slot

static func marked(s:Dictionary,book):
	if not s.get("hazards",false) or s.outcome!="":return
	var last=applied(s)
	if (last=="lock" or s.last_attack.get("silk",false)) and s.hand.size()>1:
		var item=_costliest(s,book)
		if item>=0:s.sealed=item
	var at=Orders.forecast(s,book)
	if at.get("kind","")=="burn" and _available(s)>1:
		var slot=_costliest(s,book)
		if slot>=0:s.kindled=slot

static func applied(s:Dictionary)->String:
	var mark=s.last_attack.get("hazard",{})
	return str(mark.kind) if mark.get("landed",false) else ""

static func contact(s:Dictionary,forecast:Dictionary,wounded:bool)->Dictionary:
	if forecast.is_empty():return {}
	var landed=s.foe_hp>0 and s.outcome=="" and not forecast.met and (not forecast.wound or wounded)
	if forecast.kind=="burn":landed=landed and s.has("kindled") and _available(s)>1
	return {"label":forecast.label,"kind":forecast.kind,"landed":landed}

static func current(s:Dictionary,book,projected:Dictionary)->Dictionary:
	if not s.get("hazards",false):return {}
	var order=Orders.forecast(s,book)
	if order.is_empty():return {}
	order.pending=projected.get("landed",false)
	order.effect=TEXT[order.kind]
	if order.kind=="burn":
		if not s.has("kindled"):order.met=true
	order.answered=order.met or (not order.pending and not projected.get("ended",false))
	return order

static func pass_hand(s:Dictionary):
	if not s.get("hazards",false):return
	var effect=applied(s)
	if effect=="burn" and s.has("kindled"):
		var i=int(s.kindled)
		s.last_attack.burned=i
		if not s.has("singed"):s.singed=[]
		s.singed.append(take(s,i))
	s.hand.erase(Wet)
	s.erase("kindled")
	s.erase("fragile")
	s.erase("weakened")
	if effect=="open":s.fragile=1
	elif effect=="weak":s.weakened=1

# The damp letter displaces a normal draw. Reserved cards keep their seats.
# If there is only one real draw left it cannot be taken away.
static func draw_quota(s:Dictionary,count:int)->int:
	if not s.get("hazards",false) or applied(s)!="clog" or count<2 or s.hand.size()>=9:return count
	if s.draw.size()+s.discard.size()<2:return count
	s.hand.append(Wet)
	return count-1

static func set_complete(f,mixed:bool):
	var s=f.s
	s.erase("sealed")
	if mixed and Wet in s.hand:
		take(s,s.hand.find(Wet))
		f._draw(1)

static func valid(d:Dictionary,book)->bool:
	var active=d.get("hazards",false)
	if not active is bool:return false
	if active and (d.get("rules")!=7 or d.get("old_course",false) or d.enemy==112):return false
	for tag in ["kindled","sealed","singed","fragile","weakened"]:
		if d.has(tag) and not active:return false
	if not d.get("singed",[]) is Array:return false
	if d.get("singed",[]).size()>d.turn:return false
	for id in d.get("singed",[]):
		if not book.is_card(id,d.hero):return false
	if not d.last_attack is Dictionary:return false
	var mark=d.last_attack.get("hazard",{})
	if not mark is Dictionary or (not active and not mark.is_empty()):return false
	var source=Orders.ROSTER.get(d.enemy,["","",""])
	if not mark.is_empty():
		if not mark.get("kind") is String or mark.kind!=source[1] or mark.get("label") not in [Orders.KEYWORDS.get(source[1],""),source[2]]:return false
		if not mark.get("landed") is bool or not mark.get("label") is String or not mark.get("kind") in TEXT:return false
	if not mark.is_empty():mark.label=Orders.KEYWORDS[mark.kind]
	if not d.get("singed",[]).is_empty() and source[1]!="burn":return false
	if d.last_attack.has("burned"):
		var slot=d.last_attack.burned
		if not slot is int or slot not in range(10) or d.get("singed",[]).is_empty() or applied(d)!="burn":return false
	for key in ["sealed","kindled"]:
		if not d.has(key):continue
		var i=d[key]
		if not i is int or i<0 or i>=d.hand.size() or d.hand[i]==Wet:return false
	var silk=d.last_attack.get("silk",false)==true
	if d.has("sealed") and not silk and source[1]!="lock":return false
	if d.has("kindled") and source[1]!="burn":return false
	for key in ["fragile","weakened"]:
		if d.has(key) and (not d[key] is int or d[key]!=1 or source[1]!=("weak" if key=="weakened" else "open")):return false
	if Wet in d.hand and (not active or source[1]!="clog" or d.hand.count(Wet)>1):return false
	if d.outcome=="":
		var last=applied(d)
		if d.has("sealed") and ((last!="lock" and not silk) or d.combos!=0):return false
		if Wet in d.hand and last!="clog":return false
		if d.has("fragile")!=(last=="open") or d.has("weakened")!=(last=="weak"):return false
	return true
