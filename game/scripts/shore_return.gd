extends RefCounted
## A found letter belongs to the courier. Branches that were never visited
## cannot consume its next page. Only a decision made on shore advances it.
const Threads=preload("res://scripts/shore_threads.gd")
const Mist=preload("res://scripts/mist_chart.gd")
const Legacy=preload("res://scripts/shore_events.gd")
const FIRST=60
const LAST=72
const GIFT=186
const THREADS=4
const ITEMS=[
	["枣木线拐","每轮前3张牌首尾同色、中间异色时，抽1张牌并获得5点截击。","小燕子飞不动了，别急着收线。你往后退一步，它就又起来了。"],
	["锔碗铜钉","本战首次失血的回合结束后，下轮多抽1张牌，并获得等同该轮失血量的护盾，最多18点。","匠人拿指腹摸了摸豁口。“吃饭挨着嘴的地方，得磨平喽。”"],
	["红穗锣槌","本轮出牌前已用战技，首张牌为刃则对目标造成9点穿盾伤害，否则得5点护盾并抽1张牌。","打第一槌的时候，师父把扇子收了。第二槌响，台下两排扇子齐刷刷地收了。"],
	["青竹种筒","敌人行动后，若恰好剩1枚邮戳，下轮多1点能量。","筒底有几颗籽，一倒就响。老汉说，路上听着，可别全吃了。"]
]

static func is_page(id)->bool:
	return id is int and id>=FIRST and id<LAST

static func is_gift(id)->bool:
	return id is int and id>=GIFT and id<GIFT+THREADS

static func start_id(seed_value:int)->int:
	var i=Mist.roll(seed_value,1,THREADS+1,197)
	return 16 if i==THREADS else FIRST+i*3

static func opening(id:int)->bool:
	return id==16 or (is_page(id) and (id-FIRST)%3==0)

static func next(d:Dictionary)->int:
	if d.chapter not in [2,3]:return -1
	if d.light:
		var return_id=15+d.chapter
		return return_id if return_id not in d.seen_events else -1
	if not d.has("errand"):return -1
	var record=d.errand
	var n=record.picks.size()
	if n>=3 or n>=d.chapter:return -1
	var id=record.start+n
	return id if id not in d.seen_events else -1

static func arrive(d:Dictionary,assigned:int)->int:
	var owed=next(d)
	# Only the unopened first-chapter errand already on this chart is
	# eligible. An older, half-played chart keeps its original story.
	if d.chapter==1 and not d.seen_events.any(opening):
		for row in d.rows:
			for node in row:
				if node.kind=="event" and opening(node.get("event",-1)):
					owed=node.event
					break
			if owed>=0:break
	if owed<0 or assigned==owed:return assigned
	# Exchange actual destinations. This also removes the old copy on an
	# earlier fork, so taking a shortcut later cannot earn a second reward.
	var chosen=d.rows[d.floor][d.path.back()]
	for row in d.rows:
		for node in row:
			if node.get("event",-1)!=owed or is_same(node,chosen):continue
			node.event=assigned
			var desc=node.desc
			node.desc=chosen.desc
			chosen.desc=desc
	chosen.event=owed
	return owed

static func choices(d:Dictionary)->Array:
	return d.get("errand",{}).get("picks",[])

static func entry(d:Dictionary,id:int)->Array:
	return Threads.entry(id,choices(d)) if is_page(id) else Legacy.ENTRIES[id]

static func take(d:Dictionary,id:int,index:int)->String:
	if not d.has("errand"):d.errand={"start":id,"picks":[]}
	var words=Threads.echo(id,d.errand.picks,index)
	d.errand.picks.append(index)
	return words

static func valid(d:Dictionary,book)->bool:
	var record=d.get("errand",{})
	if not record is Dictionary:return false
	var prize=-1
	var card=""
	if d.has("errand"):
		var first=record.get("start")
		var picks=record.get("picks")
		if not is_page(first) or not opening(first) or d.light:return false
		if not picks is Array or picks.is_empty() or picks.size()>mini(d.chapter,3):return false
		if first!=start_id(d.seed_value):return false
		for j in picks.size():
			if first+j not in d.seen_events or not picks[j] is int or picks[j] not in range(3):return false
		if picks.size()==3:
			var story=(first-FIRST)/3
			if picks.back()==1:prize=GIFT+story
			elif picks.back()==0:card=book.thread_card(d.hero,story)
	for key in d.relics:
		if is_gift(key) and key!=prize:return false
	if prize>=0 and d.relics.count(prize)!=1:return false
	var copies=0
	for key in d.deck:
		if not book.is_thread_card(key):continue
		if key.trim_suffix("+")!=card:return false
		copies+=1
	if copies>1:return false
	if d.seen.any(book.is_thread_card):return false
	if book.is_thread_card(d.mail_id) and d.mail_id.trim_suffix("+")!=card:return false
	return true

static func valid_page(d:Dictionary,id:int)->bool:
	if not is_page(id):return id in range(FIRST)
	var record=d.get("errand",{})
	if record.is_empty():return d.chapter==1 and id==start_id(d.seed_value)
	return id==record.start+record.picks.size() and record.picks.size()<mini(3,d.chapter)

static func _whole(value)->bool:
	return value is int or (value is float and is_finite(value) and floor(value)==value)

static func raw_shape(data:Dictionary)->bool:
	# JSON numbers are floats. Reject a partial stamp before integer conversion.
	if not data.get("relics") is Array or not data.relics.all(_whole):return false
	if data.has("errand"):
		var record=data.errand
		if not record is Dictionary or not _whole(record.get("start")) or not record.get("picks") is Array:return false
		if not record.picks.all(_whole):return false
	if not data.get("seen_events") is Array or not data.seen_events.all(_whole):return false
	for page in [data.get("page"),data.previous.get("page") if data.get("previous") is Dictionary else null]:
		if not page is Dictionary:continue
		if page.has("event_id") and not _whole(page.event_id):return false
		if not page.get("options") is Array:continue
		for opt in page.options:
			if not opt is Dictionary or not _whole(opt.get("arg")):return false
			if opt.has("event") and not _whole(opt.event):return false
			if opt.has("relic") and not _whole(opt.relic):return false
	if data.get("rows") is Array:
		for row in data.rows:
			if not row is Array:return false
			for node in row:
				if not node is Dictionary or (node.has("event") and not _whole(node.event)):return false
	return true

static func seen(d:Dictionary)->bool:
	var visited=[]
	for id in d.seen_events:
		if not id is int or id not in range(LAST) or id in visited:return false
		visited.append(id)
		if is_page(id):
			var root=start_id(d.seed_value)
			if root==16 or id<root or id>root+2 or (id-root)>=d.chapter:return false
			if id!=root and (id-1 not in visited or choices(d).size()<id-root):return false
		if id==17 and (not d.light or d.chapter<2):return false
		if id==18 and (not d.light or d.chapter<3):return false
	if d.light and 16 not in visited:return false
	if 16 in visited and visited.any(is_page):return false
	if d.get("fish_name",-1)>=0 and 17 not in visited:return false
	if d.get("fish_carried",-1)>=0 and 18 not in visited:return false
	return true

static func unique_route(d:Dictionary)->bool:
	var promised=false
	for i in d.rows.size():
		for j in d.rows[i].size():
			var id=d.rows[i][j].get("event",-1)
			if not is_page(id) and id not in [16,17,18]:continue
			if promised:return false
			promised=true
			var stopped=i<d.path.size() and d.path[i]==j
			if (id in d.seen_events)!=stopped:return false
	return true

static func scheduled(d:Dictionary,id:int)->bool:
	if id==16:return d.chapter==1
	if id==17 or id==18:return d.light and d.chapter==id-15
	if not is_page(id):return id in range(FIRST)
	var root=start_id(d.seed_value)
	var delta=id-root
	if root==16 or delta not in range(3):return false
	if delta==0:return d.chapter==1
	return d.has("errand") and d.chapter>delta and d.errand.picks.size()>=delta

static func landed(d:Dictionary,id:int)->bool:
	if id not in d.seen_events or d.path.size()!=d.floor+1 or d.floor>=d.rows.size():return false
	var here=d.rows[d.floor][d.path.back()]
	var actual=here.get("event",-1)
	if here.kind!="event" or actual<0 or here.has("dock"):return false
	if id==actual:return true
	# One late arrival can carry two letters. The second follows immediately.
	return d.chapter==3 and is_page(id) and (id-FIRST)%3==2 and actual==id-1 and choices(d).size()==2 and actual in d.seen_events

static func event_page(d:Dictionary,page:Dictionary)->bool:
	var id=page.event_id
	if not valid_page(d,id) or not landed(d,id):return false
	if page.options.size()!=4:return false
	var lines=entry(d,id)[2]
	for j in 4:
		var opt=page.options[j]
		if not opt is Dictionary:return false
		if opt.has("price") or opt.has("card") or opt.has("relic"):return false
		if j==3:
			if opt.get("action")!="voy_leave" or opt.get("arg")!=-1 or opt.get("foot")!=true or opt.get("enabled")!=true:return false
			continue
		if opt.get("action")!="voy_event" or opt.get("arg")!=j or opt.get("foot",false):return false
		var kind=lines[j][1]
		var fee=lines[j][3]
		var can_pay=d.gold>=fee and d.hp>-fee
		if kind=="erase":can_pay=can_pay and d.deck.size()>6
		if kind=="upgrade":can_pay=can_pay and d.deck.any(func(card):return not card.ends_with("+"))
		if kind=="heal" and not is_page(id):can_pay=can_pay and d.hp<d.max_hp
		if opt.get("enabled")!=can_pay:return false
	return true
