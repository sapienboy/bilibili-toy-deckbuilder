extends RefCounted
## An optional delivery before the first completed set of each round from
## round two. Read live orders until the decision, then hold one receipt.
const Foes=preload("res://scripts/foes.gd")
const Formation=preload("res://scripts/formation.gd")
const SUITS=preload("res://scripts/foundation.gd").SUITS
const SUIT={"strike":0,"armor":1,"flurry":2}
const BENEFIT=["得1锋、1羽","装3舱，本轮留棘","得4梦、1烬","得1筹，查看牌顶"]
const ARMOR_CAP=6
const STRIKE_CAP=7
const MIN_STRIKE=4
const MIN_COST=2

static func valid(s:Dictionary)->bool:
	# Unused turns, including legacy saves, never need a receipt. Re-check
	# the slot rather than its current HP or intent: it may have died or
	# been interrupted between the delivery and saving the game.
	if not s.has("intercepted"):return true
	var r=s.intercepted
	if s.turn<2 or not (r is Dictionary) or r.size()!=5:return false
	if not (r.get("source") is int and r.get("stamp") is int and r.get("amount") is int):return false
	if not (r.get("kept") is bool and r.get("kind") is String and SUIT.has(r.kind)):return false
	if r.source not in range(s.sides.size()+1) or (r.source>0 and not Formation.squad(s)):return false
	if r.stamp not in [-1,0,1,2] or (not r.kept and r.stamp!=SUIT[r.kind]):return false
	match r.kind:
		"armor":return r.amount>=1 and r.amount<=ARMOR_CAP
		"flurry":return r.amount>0 and (r.source>0 or s.plan[1]>1)
		"strike":return r.amount>=2 and r.amount<=STRIKE_CAP and (r.source>0 or s.plan[1]==1)
	return false

static func _letter(s:Dictionary)->Dictionary:
	# A boss part receives deliveries but cannot take an independent turn.
	for i in (s.sides.size()+1 if Formation.squad(s) else 1):
		if Formation.hp(s,i)<=0:continue
		var armor=Formation.armor(s,i)
		if armor>0:return {"source":i,"kind":"armor","amount":mini(ARMOR_CAP,armor)}
		var dmg=0
		var hits=0
		if i==0:
			dmg=Foes.attack(s)
			hits=s.plan[1]
		else:
			var order=Formation.support(s,i)
			dmg=order.per_hit
			hits=order.hits
		if hits>1 and dmg>0:return {"source":i,"kind":"flurry","amount":dmg}
		if hits==1 and dmg>=MIN_STRIKE:
			return {"source":i,"kind":"strike","amount":mini(STRIKE_CAP,floori(dmg*.5))}
	return {}

static func info(f)->Dictionary:
	var s=f.s
	if s.is_empty() or s.turn<2:return {}
	var used=s.has("intercepted")
	if not used and (s.outcome!="" or s.combos>0):return {}
	var letter=s.intercepted if used else _letter(s)
	if letter.is_empty():return {}
	var stamp=letter.stamp if used else (s.stamps.back() if not s.stamps.is_empty() else -1)
	var suit=SUIT[letter.kind]
	var price=maxi(MIN_COST,ceili(letter.amount*.5))
	var benefit=BENEFIT[s.hero]
	if s.hero==3 and s.draw.is_empty():benefit="得1筹，牌堆已空"
	return {"source":letter.source,"source_name":Formation.title(s,f.book,letter.source),
		"kind":letter.kind,"suit":suit,"amount":letter.amount,"price":price,
		"used":used,"kept":used and letter.kept,"stamp":stamp,"benefit":benefit,
		"can_send":not used and stamp==suit,"can_keep":not used and s.hp>price}

static func apply(f,target:int)->bool:
	var s=f.s
	var offer=info(f)
	if offer.is_empty() or offer.used:return false
	if target==-1:
		if not offer.can_keep:return false
	elif not offer.can_send or target not in range(s.sides.size()+1) or Formation.hp(s,target)<=0:
		return false
	# Neither route plays a card, counts a weapon impact or expends an art.
	# Install before triggering anything, so the same letter is never offered twice.
	s.last_break=""
	s.combo=""
	s.intercepted={"source":offer.source,"kind":offer.kind,"amount":offer.amount,
		"stamp":offer.stamp,"kept":target==-1}
	if target==-1:
		f._injury(offer.price,true)
		_keep(f)
		f._stamp(offer.suit)
		s.log="自拆 · 失血%d，%s"%[offer.price,offer.benefit]
		if s.hero==3 and not s.known_top.is_empty():
			s.log+="「"+f.book.card(s.known_top).name+"」"
		s.log+=" · "+(s.combo if s.combo!="" else "盖"+SUITS[offer.suit]+"戳")
	else:
		var name=Formation.title(s,f.book,target)
		s.stamps.pop_back()
		# Remove real armor through the same path that consumes an escort's
		# ward, breaks a bell guard and triggers a first-break relic.
		if offer.kind=="armor":f._damage(offer.amount,false,offer.source)
		f._damage(offer.amount,true,target)
		s.log="撕去%s戳 · 转投「%s」穿盾%d伤"%[SUITS[offer.suit],name,offer.amount]
	return true

static func _keep(f):
	var s=f.s
	match s.hero:
		0:
			s.feather=mini(6,s.feather+1)
			f._gain(1)
		1:
			s.cargo=mini(24,s.cargo+3)
			s.stay=maxi(s.stay,1)
		2:
			s.dream=mini(36,s.dream+4)
			s.ash=mini(12,s.ash+1)
		3:
			s.chips=mini(8,s.chips+1)
			s.known_top=s.draw.back() if not s.draw.is_empty() else ""

static func _sent(s:Dictionary,index:int,kind:String)->bool:
	if not s.has("intercepted"):return false
	var receipt=s.intercepted
	return not receipt.kept and receipt.source==index and receipt.kind==kind

static func strength(s:Dictionary,index:int,dmg:int)->int:
	if _sent(s,index,"strike"):return maxi(0,dmg-s.intercepted.amount)
	return dmg

static func segments(s:Dictionary,index:int,hits:int)->int:
	# A separate interrupt may remove the bonus strike before the sender acts.
	# Never take away its ordinary opener in place of a cancelled follow-up.
	if hits>1 and _sent(s,index,"flurry"):return hits-1
	return hits

# Adjust the displayed order and actual attack report using the same rules.
# Report counts already omit the redirected hit and any cancelled by death.
static func describe(s:Dictionary,index:int,unit:Dictionary,report:bool=false):
	if unit.per_hit<=0 or not (_sent(s,index,"strike") or _sent(s,index,"flurry")):return
	unit.per_hit=strength(s,index,unit.per_hit)
	if not report:unit.hits=segments(s,index,unit.hits)
	if unit.per_hit==0:unit.hits=0
	unit.hit_values=[]
	for i in unit.hits:unit.hit_values.append(unit.per_hit)
	if unit.hits==0:
		unit.interrupted=true
		unit.intent="已截停"
		return
	var label=unit.intent.left(unit.intent.rfind(" ")+1)
	var pattern=str(unit.per_hit)+("×"+str(unit.hits) if unit.hits>1 else "")
	unit.intent=label+pattern+" · 已截"
