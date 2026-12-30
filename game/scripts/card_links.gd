extends RefCounted
## Four choices made with the cards already in sight. No extra button or meter.
const ROWS={
	0:{44:"借一刻 0 星 borrow=1:2 ex sea.feather=0:2"},
	1:{21:"白鸥号 0 星 stow=2:3 ex left.slow=0:4"},
	2:{48:"青蛇泪 1 刃 a=5:8 ripen=4 woke.frost=0:1"},
	3:{59:"偷走一刻 1 潮 b=7:11 swap=1 shown.fresh=0:1"}
}

const EFFECTS={
	"borrow":"收回上张刃牌并回1能，否则抽#张牌",
	"stow":"暂存最贵的牌，每费装#舱。无付费牌装1舱",
	"ripen":"有梦则催长1轮，无梦则施加#墨",
	"swap":"将最贵的手牌与牌顶互换"
}
const TERMS={
	"收回刚出的刃牌":"仅限本轮上张，改色也算。已移除或下轮收回的不能拿。",
	"暂存":"手牌移到一旁，下轮抽牌前拿回。不算打出，也不触发留到轮末。",
	"最贵":"看手里当前能移动的牌，取费用最高的一张。同费取最左边。本轮免费的算零费。",
	"催长":"梦种照常长一次。满三轮当即破裂，其余轮初效果不动。",
	"牌顶互换":"手里这张放上牌顶，原来的牌顶拿到手里。任一边没牌就不换。"
}

# The previous sheet may have left as a different suit. Keep only its public
# identity for this turn. A reserved copy can never be reclaimed twice.
static func last_blade(s:Dictionary)->String:
	var id=s.get("recent_blade","")
	if not id is String or id=="" or s.hero!=0 or s.last!=0:return ""
	if s.spent.is_empty() or s.spent.back()!=id or s.spent.count(id)<=s.returning.count(id):return ""
	return id

static func heaviest(book,hand:Array,omit_index:int=-1,sealed:int=-1,gratis:Array=[])->int:
	var best=-1
	var value=-1
	for i in hand.size():
		if i==omit_index or i==sealed or hand[i]=="wet":continue
		var cost=0 if i in gratis else int(book.card(hand[i]).cost)
		if cost>value:
			value=cost
			best=i
	return best

static func apply(f,code:String,n:int,_suit:int)->bool:
	var s=f.s
	match code:
		"borrow":
			if last_blade(s)!="":
				s.hand.append(s.spent.pop_back())
				s.returned_blade=true
				s.energy+=1
			else:f._draw(n)
		"stow":
			var slot=heaviest(f.book,s.hand,-1,s.get("sealed",-1),s.get("gratis",[]))
			var cost=f.book.card(s.hand[slot]).cost if slot>=0 else 0
			if cost>0:
				var id=f._take(slot)
				s.spent.append(id)
				s.returning.append(id)
			s.cargo=mini(24,s.cargo+(cost*n if cost>0 else 1))
		"ripen":
			if s.dream<=0:f._gain(n)
			else:
				f.Arts.begin(f)
				if s.dream==0:f.PowerSet.dream_burst(f)
		"swap":
			var slot=heaviest(f.book,s.hand,-1,s.get("sealed",-1),s.get("gratis",[]))
			if slot>=0 and not s.draw.is_empty():
				var incoming=s.draw.pop_back()
				s.draw.append(f._take(slot))
				s.hand.append(incoming)
				s.known_top=s.draw.back()
		_:return false
	return true

# Read only what the courier could see before playing. In particular, the
# incoming card of a swap stays face-down until the swap actually happens.
static func note(book,before:Dictionary,after:Dictionary,index:int)->String:
	for fx in book.card(before.hand[index]).fx:
		match fx[0]:
			"borrow":
				var id=last_blade(before)
				if id!="":return "收回「%s」 · 回1能"%book.card(id).name
				var available=before.draw.size()+before.discard.size()
				return "抽%d张"%mini(fx[1],mini(available,book.HAND_LIMIT-before.hand.size()+1)) if available else "无牌可抽"
			"stow":
				var slot=heaviest(book,before.hand,index,before.get("sealed",-1),before.get("gratis",[]))
				var gain=after.cargo-before.cargo
				var load_text="舱+%d"%gain if gain>0 else "满舱"
				if slot<0 or book.card(before.hand[slot]).cost==0:return load_text
				return "下轮取「%s」 · %s"%[book.card(before.hand[slot]).name,load_text]
			"ripen":
				if before.dream<=0:return "施%d墨"%fx[1]
				if after.dream==0:return "梦种破裂"
				return "梦%d → %d"%[before.dream,after.dream]
			"swap":
				var slot=heaviest(book,before.hand,index,before.get("sealed",-1),before.get("gratis",[]))
				if slot<0 or before.draw.is_empty():return "无牌可换"
				return "「%s」置顶"%book.card(before.hand[slot]).name
	return ""
