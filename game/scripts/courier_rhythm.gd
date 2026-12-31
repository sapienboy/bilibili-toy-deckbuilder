extends RefCounted
## 只读取手牌、已出的牌与明牌信息。卡牌、合印、额外条件高亮共用这些判定。
const Formation=preload("res://scripts/formation.gd")
const Marks=preload("res://scripts/encounter_marks.gd")
const Links=preload("res://scripts/card_links.gd")
const Weave=preload("res://scripts/weave.gd")
const SUITS=["刃","潮","星"]
const CONDITIONS={
	"feathered":"有羽时",
	"blade_chain":"本轮出过刃牌时",
	"shallow":"不足4舱时",
	"following":"本轮已出过牌时",
	"returned":"本轮已收回刃牌时",
	"at_anchor":"本轮已压舱时",
	"full_guard":"上轮挡住全部攻击时",
	"two_pages":"剩余留手牌至少2张时",
	"no_show":"没有明牌时",

	"reprise":"折返",
	"under_fire":"主敌将连击时",
	"unbroken":"上轮未失血时",
	"reading":"还有留手牌时",
	"on_credit":"已有下轮效果时",
	"top_free":"明牌是零费牌时",
	"top_paid":"明牌是付费牌时",
	"on_tail":"上张是零费牌时",
	"vacant":"剩余手牌不超过1张时"
}
const EFFECTS={
	"glide":Weave.RULES.fletch+"。本轮已收回刃牌则不花羽",
	"breach":"穿盾攻击2次，每次#点伤害",
	"refit":Weave.RULES.pump+"。不足4舱时，装入2舱",
	"recall":"上张是刃牌时，将它收回手中",
	"reel":"收回本轮最近打出的刃牌",
	"blade_draw":"从抽牌堆抽#张刃牌",
	"bank":"压舱，轮末将至多#点剩盾转为舱",
	"haul":"抽1张牌。至少有2舱时，再抽#张牌",
	"unload":"消耗至多2舱，每舱获得#点护盾",
	"batter":"消耗至多3点护盾，每点追加#点伤害",
	"skewer":"每2舱追加#点伤害",
	"briar":"每点棘造成#点穿盾伤害",
	"pages":"每剩1张留手牌，获得#点护盾",
	"read_pages":"手中和本轮已打出的留手牌，每张获得#点护盾",
	"page_ink":"每剩1张留手牌，获得#墨",
	"page_draw":"从抽牌堆抽#张留手牌",
	"echo_right":"立即照抄最右的留手效果#次",
	"stash":"将最贵的手牌置顶",
	"sink":"有明牌时，先将它沉底。亮出牌顶",
	"price":"明牌每有1费，获得#筹",
	"market_guard":"明牌每有1费，获得#点护盾",
	"market_hit":"明牌每有1费，追加#点伤害",
	"change":"消耗至多2筹，每筹获得#点护盾",
	"cheap_draw":"从抽牌堆抽#张零费牌",
	"held_free":"每剩1张零费牌，追加#点伤害",

	"peel":"将目标至多#点护盾转给自己",
	"echo_left":"立即照抄最左的留手效果#次"
}

# 仅在手中查找仍能正常留到轮末的牌。被锁住或即将烧毁的牌不算。
static func margin(f,right:bool=false,skip:int=-1)->Dictionary:
	var s=f.s
	for i in s.hand.size():
		var slot=s.hand.size()-1-i if right else i
		if slot==skip or not Marks.can_touch(s,slot) or slot==s.get("kindled",-1):continue
		var card=f.book.card(s.hand[slot])
		for fx in card.fx:
			if fx[2]=="left":
				var value=fx[1]
				var line={"slow":"得%d盾","wait":"穿盾%d伤","future":"回%d能","fresh":"抽%d张"}
				return {"index":slot,"name":card.name,"code":fx[0],"amount":value,"text":line[fx[0]]%value}
	return {}

# 预览使用打出前的手牌下标。取走当前牌后再找同名牌会标错副本。
static func subject(f,index:int,card:Dictionary,seal:bool)->Dictionary:
	var s=f.s
	if s.hero==2:
		var left="echo_left" in card.tags or seal
		var right="echo_right" in card.tags
		if left or right:
			var marks={}
			if left:
				var page=margin(f,false,index)
				if page:marks[page.index]="照抄" if "echo_left" in card.tags else "拓梦"
			if right:
				var page=margin(f,true,index)
				if page:marks[page.index]="照抄"
			return marks
	if s.hero==3 and ("stash" in card.tags or "roll" in card.tags or "swap" in card.tags and not s.draw.is_empty()):
		var slot=Links.heaviest(f.book,s.hand,index,s.get("sealed",-1),s.get("gratis",[]))
		if slot>=0:return {slot:"置顶"}
	return {}

static func has_margin(card:Dictionary)->bool:
	return card.fx.any(func(fx):return fx[2]=="left")

static func leaves(f)->int:
	var n=0
	for i in f.s.hand.size():
		if i==f.s.get("kindled",-1) or not Marks.can_touch(f.s,i):continue
		if has_margin(f.book.card(f.s.hand[i])):n+=1
	return n

# 按手里的这份牌算费，顺爪临时降到零费也算。湿信和锁牌不能出手。
static func free_in_hand(f)->int:
	var total=0
	for i in f.s.hand.size():
		if Marks.can_touch(f.s,i) and f.hand_card(i).cost==0:total+=1
	return total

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
static func top_matches(face:Dictionary,key:String)->bool:
	if key=="no_show":return face.is_empty()
	if key=="shown":return not face.is_empty()
	return not face.is_empty() and (face.cost==0)==(key=="top_free")

static func matches(f,key:String)->bool:
	var s=f.s
	match key:
		"feathered":return s.feather>0
		"blade_chain":return s.suits[0]>0
		"shallow":return s.cargo<4
		"following":return s.played>0
		"returned":return s.get("returned_blade",false)
		"at_anchor":return s.get("bank",0)>0
		"full_guard":return s.turn>1 and s.clean
		"two_pages":return leaves(f)>=2
		"reprise":
			var line=s.played_colors
			return line.size()>=3 and line[-1]==line[-3] and line[-1]!=line[-2]
		"under_fire":return s.plan[1]>=2 and f.Foes.attack(s)>0
		"unbroken":return s.turn>1 and not s.hurt
		"reading":return not margin(f).is_empty()
		"on_credit":return s.future+s.extra+s.delay+s.slow+s.returning.size()>0
		"top_free","top_paid","shown","no_show":return top_matches(visible(f),key)
		"on_tail":return s.played>0 and s.get("last_free",false)
		"vacant":return s.hand.size()<=1
	return false

# 只取已打出、仍在桌上的那一份。预留到下轮的同名牌、能力和已移除牌不能拿。
static func sword(s:Dictionary,book,immediate:bool=false)->int:
	if s.hero!=0:return -1
	if immediate:return s.spent.size()-1 if Links.last_blade(s)!="" else -1
	for i in range(s.spent.size()-1,-1,-1):
		var id=s.spent[i]
		if book.card(id).suit==0 and s.spent.count(id)>s.returning.count(id):return i
	return -1

# 上张牌要在当前牌进入本轮出牌堆之前认定。收回不送能量、邮戳，也不触发出牌效果。
static func return_blade(f,idx:int):
	var s=f.s
	if idx<0 or idx>=s.spent.size() or s.hand.size()>=f.book.HAND_LIMIT:return
	s.hand.append(s.spent.pop_at(idx))
	s.returned_blade=true

# 这些牌只找仍在抽牌堆中的特定牌。不洗牌，也不透露被找到的牌名。
static func draw_matching(f,kind:String,n:int):
	var s=f.s
	for i in range(s.draw.size()-1,-1,-1):
		if n<=0 or s.hand.size()>=f.book.HAND_LIMIT:return
		var card=f.book.card(s.draw[i])
		var matches_card=card.suit==0 if kind=="blade_draw" else (card.cost==0 if kind=="cheap_draw" else has_margin(card))
		if not matches_card:continue
		if i==s.draw.size()-1:s.known_top=""
		s.hand.append(s.draw.pop_at(i))
		n-=1

static func settle_cargo(s:Dictionary):
	var cap=int(s.get("bank",0))
	if cap<1:return
	s.erase("bank")
	var moved=mini(cap,mini(24-s.cargo,s.block))
	s.cargo+=moved
	s.block-=moved
	if moved>0:s.log+=" · 剩盾装%d舱"%moved

# 只说明这一刻能确认的对象和代价，沉底后翻出的牌只能等实打时看。
# 点梦与合印分两次按当时的生命结算。即便是同一页，第二次也可能已经锁血。
static func copy_hint(f,page:Dictionary,n:int)->String:
	if page.code=="fresh":
		var count=mini(page.amount*n,mini(f.book.HAND_LIMIT-f.s.hand.size(),f.s.draw.size()+f.s.discard.size()))
		if count<1:return "手牌已满" if f.s.hand.size()>=f.book.HAND_LIMIT else "无牌可抽"
		return "抽%d张牌"%count
	if page.code=="wait":
		if f.Life.down(f.s):return "锁血，本次无伤害"
		if f.s.target==0 and f.Life.reserve(f.s)>0:
			return "穿盾%d伤"%mini(page.amount*n,f.Life.current(f.s))
	return page.text+("×%d"%n if n>1 else "")

static func note(f,code:String,n:int,prior:Dictionary)->String:
	var s=f.s
	match code:
		"recall","reel":
			if prior.sword_slot>=0:return "收回「%s」"%f.book.card(s.spent[prior.sword_slot]).name
			return "本轮没有可收回的刃牌"
		"bank":return "敌人行动后，剩盾最多转%d舱"%mini(24-s.cargo,n+s.get("bank",0))
		"haul":
			var possible=mini(f.book.HAND_LIMIT-s.hand.size(),s.draw.size()+s.discard.size())
			prior["haul"]=mini(1+(n if s.cargo>=2 else 0),possible)
		"unload":
			var unloading="卸%d舱"%mini(2,s.cargo) if s.cargo>0 else "空舱"
			if prior.has("haul"):
				return unloading+(" · 抽%d张"%prior.haul if prior.haul>0 else " · 无牌可抽")
			return unloading
		"batter":return "消耗%d点护盾"%mini(3,s.block) if s.block>0 else ""
		"echo_left","echo_right":
			var page=margin(f,code=="echo_right")
			if page.is_empty():return "没有能照抄的留手牌"
			return "抄「%s」 · %s"%[page.name,copy_hint(f,page,n)]
		"pages","page_ink":return "另有%d张留手牌"%leaves(f)
		"read_pages":return "手中%d张 · 本轮已打出%d张留手牌"%[leaves(f),s.get("read_pages",0)]
		"stash":
			var slot=Links.heaviest(f.book,s.hand,-1,s.get("sealed",-1),s.get("gratis",[]))
			if slot>=0:
				var name=f.book.card(s.hand[slot]).name
				if slot in s.get("gratis",[]):return "「%s」置顶，将失去免费"%name
				return "「%s」置顶"%name
		"sink":
			if s.draw.is_empty():return "抽牌堆已空"
			if visible(f).is_empty():return "亮出牌顶"
			if s.draw.size()>1:return "「%s」沉底"%visible(f).name
			return "只剩一张，牌顶不变"
		"price","market_guard","market_hit":
			var card=visible(f)
			if card.is_empty():return "没有明牌"
			if code=="price":return "「%s」得%d筹"%[card.name,mini(8-s.chips,n*card.cost)]
			return "「%s」%d费"%[card.name,card.cost]
		"change":return "花%d筹"%mini(s.chips,2)
		"held_free":return "手中还有%d张零费牌"%free_in_hand(f)
	return ""

static func apply(f,code:String,n:int)->bool:
	var s=f.s
	match code:
		"glide":
			var returned=s.get("returned_blade",false)
			if returned or s.feather>0:
				if not returned:s.feather-=1
				for i in n:f._flash()
		"breach":f._strike(n,2,true)
		"refit":
			if s.cargo>=4:
				s.cargo-=4
				f._print_shield(n)
			else:
				s.cargo+=2
		"blade_draw","page_draw","cheap_draw":draw_matching(f,code,n)
		"held_free":f._strike(free_in_hand(f)*n)
		"bank":s.bank=mini(24,s.get("bank",0)+n)
		"haul":f._draw(1+(n if s.cargo>=2 else 0))
		"unload":
			var cargo=mini(2,s.cargo)
			s.cargo-=cargo
			f._print_shield(n*cargo)
		"batter":
			var lost=mini(3,s.block)
			s.block-=lost
			f._strike(n*lost)
		"skewer":f._strike(n*floori(s.cargo*.5))
		"briar":f._strike(n*s.resource,1,true)
		"pages":f._print_shield(n*leaves(f))
		"read_pages":f._print_shield(n*(leaves(f)+s.get("read_pages",0)))
		"page_ink":f._gain(n*leaves(f))
		"echo_right":copy_note(f,margin(f,true),n)
		"stash":
			var slot=Links.heaviest(f.book,s.hand,-1,s.get("sealed",-1),s.get("gratis",[]))
			if slot>=0:
				s.draw.append(f._take(slot))
				s.known_top=s.draw.back()
		"sink":
			if not visible(f).is_empty() and s.draw.size()>1:
				s.draw.push_front(s.draw.pop_back())
				s.known_top=""
			if not f._probe and not s.draw.is_empty():s.known_top=s.draw.back()
		"price","market_guard","market_hit":
			var total=visible(f).get("cost",0)*n
			if code=="price":s.chips=mini(8,s.chips+total)
			elif code=="market_guard":f._print_shield(total)
			else:f._strike(total)
		"change":
			var paid=mini(s.chips,2)
			s.chips-=paid
			f._print_shield(n*paid)
		"peel":
			var amt=mini(n,Formation.armor(s,s.target))
			if amt<=0 or f.Life.down(s):return true
			if s.target==0:
				s.foe_block-=amt
				s.ward=maxi(0,s.ward-amt)
			else:s.sides[s.target-1].block-=amt
			f._print_shield(amt)
			if Formation.armor(s,s.target)==0:f.Rel.broken_guard(f)
		"echo_left":read_now(f,n)
		_:return false
	return true
