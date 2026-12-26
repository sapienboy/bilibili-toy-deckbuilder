extends "res://tests/intercept_review.gd"
## Replay actual hands with viewport input. The desk and save isolation come
## from interaction_review.gd. Neither the hand nor its resources are edited.

# Capture what was typeset, not what the seat calculation said would fit.
# Equal card IDs may occur several times, so identify the physical seat too.
class Trace extends "res://scripts/cards_view.gd":
	var draws=[]
	var stamps=[]
	var badges=[]
	var hud=[]
	var anchor=Vector2.INF
	func _cost(p,center:Vector2,radius:float,cost:int,hero:int)->void:
		badges.append(["cost",Rect2(center-anchor-Vector2.ONE*radius,Vector2.ONE*2*radius),cost])
		super._cost(p,center,radius,cost,hero)
	func stamp(p,center:Vector2,r:float,suit:int)->void:
		var box=Rect2(center-Vector2.ONE*r,Vector2.ONE*2*r)
		if anchor.is_finite():badges.append(["suit",Rect2(box.position-anchor,box.size),suit])
		else:stamps.append(box)
		super.stamp(p,center,r,suit)
	func paint(p,id:String,r:Rect2,selected:bool=false,dimmed:bool=false,hovered:bool=false)->void:
		var begin=p.texts.size()
		if draws.is_empty():hud=p.texts.duplicate()
		anchor=r.position
		badges=[]
		super.paint(p,id,r,selected,dimmed,hovered)
		anchor=Vector2.INF
		var index=-1
		if p.lifting and selected:index=p.scrub_index
		else:
			for i in p.board._origins:
				if p.board._origins[i].distance_squared_to(r.get_center())<.001:index=i
		var ink=badges.duplicate()
		var words=[]
		for j in range(begin,p.texts.size()):
			var field=p.texts[j]
			words.append(field[0])
			ink.append([field[0],Rect2(field[1].position-r.position,field[1].size),field[2]])
		draws.append({"id":id,"index":index,"face":r,"ink":ink,"words":words,"order":draws.size()})

var originals={}
var visible={}
var seats=[]
var saved={}
var report={}
var title=""

func _expect(ok:bool,reason:String):
	if not ok:report[reason]=report.get(reason,0)+1
	check(ok,reason)

func _same_ink(a:Array,b:Array)->bool:
	if a.size()!=b.size():return false
	for j in a.size():
		if a[j][0]!=b[j][0] or a[j][2]!=b[j][2]:return false
		var r:Rect2=a[j][1]
		var other:Rect2=b[j][1]
		if r.position.distance_to(other.position)>.01 or r.size.distance_to(other.size)>.01:return false
	return true

func _inspect(label:String="",delta:float=.37):
	p.cards.draws.clear()
	p.cards.stamps.clear()
	await frame(title+"_"+label if label else "",delta)
	visible.clear()
	var hand=p.fight.view().hand
	_expect(p.cards.draws.size()==hand.size(),"one face per card")
	for page in p.cards.draws:
		var i=page.index
		_expect(i>=0 and i<hand.size() and not visible.has(i),"a card lost its seat")
		if i<0 or i>=hand.size():continue
		visible[i]=page
		_expect(hand[i]==page.id,"wrong physical card")
		_expect(Rect2(0,0,p.w,p.h).encloses(page.face),"offscreen card")
		if not originals.has(i):
			originals[i]=page
			var card=p.book.card(page.id)
			_expect(page.face.size==p.board.hand_size(p),"nonstandard paper size")
			_expect(page.ink.size()==page.words.size()+2,"missing corner seals")
			for field in page.ink:
				_expect(Rect2(Vector2.ZERO,page.face.size).grow(.5).encloses(field[1]),"print beyond the paper")
			_expect(page.words.has(card.name) and card.text.replace("\n","") in "".join(page.words),"missing title or effect")
			_expect(page.words.has(str(card.cost)) and page.words.has(p.SUITS[card.suit]),"missing cost or suit")
			var kind="回函" if preload("res://scripts/reply.gd").marked(card) else ("能力" if card.kind=="power" else "行动")
			_expect(page.words.has(kind),"missing use")
			_expect(not page.words.any(func(x):return x in p.RANKS),"rarity text on face")
		else:
			_expect(page.face.size==originals[i].face.size,"card resized")
			_expect(_same_ink(page.ink,originals[i].ink),"lettering or badges reflowed")
	for i in seats.size():
		_expect(pos("hand",i)==seats[i],"seat moved")

func _front(i:int):
	if not visible.has(i):
		_expect(false,"missing front card")
		return
	var page=visible[i]
	var face:Rect2=page.face
	var rise=originals[i].face.position.y-face.position.y
	_expect(rise>=face.size.y*.1,"insufficient lift")
	_expect(p.board.lift_index==i and p.board.lift_rect.is_equal_approx(face),"wrong lift target")
	for j in range(page.order+1,p.cards.draws.size()):
		_expect(not face.intersects(p.cards.draws[j].face),"another card covered the front")
	# Ignore the metal bevels. Check the actual controls and resource labels.
	var inside=face.grow(-3)
	for h in p.hits:
		if h[1]!="hand":_expect(not inside.intersects(h[0]),"lift covered "+h[1])
	for stamp in p.cards.stamps:
		_expect(not inside.intersects(stamp),"lift covered postmark")
	for word in p.cards.hud:
		_expect(not inside.intersects(word[1]),"lift covered HUD text "+word[0])

func _row_width()->int:
	for i in range(1,seats.size()):
		if not is_equal_approx(seats[0].y,seats[i].y):return i
	return seats.size()

func _glide():
	# Traverse each row in reverse at roughly 40 Hz. Cross every seam while
	# the neighbouring cards are still moving, without dwelling on the seats.
	var per=_row_width()
	for first in range(0,seats.size(),per):
		var last=mini(first+per,seats.size())-1
		move(seats[last])
		await _inspect("",.025)
		for i in range(last,first,-1):
			for k in 3:
				move(seats[i].lerp(seats[i-1],(k+1)/3.))
				await _inspect("",.025)
			_expect(p.board.lift_index==i-1,"hover stuck on a neighbour")
	move(Vector2(1,1))
	await _inspect()
	_expect(p.board.lift_index<0 and p.board.lift_rect==Rect2(),"hover remained after leaving the hand")

func _mouse():
	var count=seats.size()
	var detailed=1
	var middle=floori(count*.5)
	for i in count:
		move(seats[i])
		await _inspect("",.035)
		var label="left" if i==0 else ("right" if i==count-1 else "")
		if i==floori(count*.5):label="middle"
		await _inspect(label)
		_front(i)
		if not visible.has(i) or i not in [0,detailed,middle,count-1]:continue
		var raised:Rect2=visible[i].face
		var top=Vector2(raised.get_center().x,raised.position.y+8)*p.zoom+p.offset
		for step in 8:
			move(seats[i].lerp(top,(step+1)/8.))
			await _inspect("",.038)
			_front(i)
		await _inspect("top" if i==detailed else "")
		_front(i)
		if visible.has(i):_expect(raised.position.distance_to(visible[i].face.position)<.5,"hover collapsed at upper edge")
		var path=[top-Vector2(raised.size.x*.32*p.zoom,0),top+Vector2(raised.size.x*.32*p.zoom,0)]
		for badge in originals[i].ink.slice(0,2):
			path.append((raised.position+badge[1].get_center())*p.zoom+p.offset)
		path.append(top)
		for corner in path:
			move(corner)
			await _inspect("",.05)
			var hit=p.at(corner)
			_expect(hit and hit[1]=="hand" and hit[2]==i,"lifted edge not clickable "+str([i,(corner-p.offset)/p.zoom]))
			_front(i)
		if i==detailed:
			button(top,true)
			_expect(p.scrub_index==i,"upper edge press hit another target")
			# A little lateral movement on the top edge must not play a card.
			var release=top+Vector2(12,0)*p.zoom
			move(release)
			button(release,false)
			await _inspect("clicked")
			_expect(p.selected==i,"expanded card not clickable")
			move(Vector2(1,1))
			if p.selected>=0:key(KEY_ESCAPE)
			await _inspect()
	_expect(p.fight.save_data()==saved,"mouse inspection spent a card")

func _touch():
	var per=_row_width()
	for first in range(0,seats.size(),per):
		var end=mini(first+per,seats.size())
		click("hand",first,true)
		await _inspect("tap" if first==0 else "")
		_front(first)
		_expect(p.selected==first,"touch ignored")
		button(seats[first],true,true)
		for j in range(first,end):
			move(seats[j],true)
			await _inspect("",.07)
			_expect(not p.lifting and p.scrub_index==j,"scrub switched row or lifted")
			_expect(not p._reading_card,"slow swipe opened the magnifier")
		button(seats[end-1],false,true)
		await _inspect("swipe" if end==seats.size() else "")
		_front(end-1)
		_expect(p.selected==end-1 and p.fight.save_data()==saved,"swipe committed a card")
		key(KEY_ESCAPE)
		await _inspect()

func _hold_to_read():
	click("hand",0,true)
	await _inspect("",.1)
	var prior=p.selected
	_expect(prior==0,"missing selection before hold")
	button(seats[9],true,true)
	await _inspect("read_short",.31)
	_expect(not p._reading_card and p.scrub_index==9,"short hold opened the magnifier")
	p.cards.draws.clear()
	await frame(title+"_magnified",.06)
	_expect(p._reading_card and not p.lifting and p.scrub_index==9,"stationary hold did not enlarge card ten")
	_expect(p.cards.draws.size()==seats.size()+1,"hold must show a single additional face")
	if p.cards.draws.size()==seats.size()+1:
		var lens=p.cards.draws.back()
		var original=originals[9]
		_expect(lens.id==original.id and lens.face==Rect2(Vector2.ZERO,original.face.size),"magnifier changed the paper")
		_expect(_same_ink(lens.ink,original.ink),"magnifier reflowed the print or seals")
	for j in seats.size():_expect(pos("hand",j)==seats[j],"magnifier displaced a swipe lane")
	button(seats[9],false,true)
	await _inspect("read_close",.1)
	_expect(not p._reading_card and p.pointer_id==-2 and p.selected==prior,"read release lost the prior selection")
	_expect(p.fight.save_data()==saved,"reading spent a card")
	key(KEY_ESCAPE)
	await _inspect()

func _hold_to_play():
	await load_scene("G3.7",4)
	p.board.skip_intro(p.t)
	await frame()
	var start=pos("hand",0)
	var field=Vector2(473,605)*p.zoom+p.offset
	var expected=Bookmark.Fight.new()
	_expect(expected.load_data(saved.duplicate(true)) and expected.play(0),"hold play reference")
	for cancel in [true,false]:
		button(start,true,true)
		await frame("",.4)
		_expect(p._reading_card and p.scrub_index==0,"left edge hold did not open")
		move(field,true)
		await frame("",.1)
		_expect(p.lifting and p.scrub_index==0 and p._inside_field(p.finger_pos),"hold blocked a drag")
		if cancel:move(start,true)
		button(start if cancel else field,false,true)
		await frame()
		_expect(not p._reading_card and p.pointer_id==-2 and not p.lifting,"release kept a magnified card")
		if cancel:_expect(p.selected==-1 and p.fight.save_data()==saved,"hold and return spent a card")
		else:_expect(p.fight.save_data()==expected.save_data(),"hold and drag played the wrong card")

func _keys():
	move(seats.back())
	await _inspect()
	key(KEY_1)
	await _inspect("one")
	_front(0)
	_expect(p.selected==0,"stationary mouse stole keyboard focus")
	key(KEY_0)
	await _inspect("zero" if seats.size()==10 else "")
	var want=9 if seats.size()==10 else 0
	_expect(p.selected==want,"0 picked an invalid slot")
	_front(want)
	key(KEY_ESCAPE)
	await _inspect()
	_expect(p.board.lift_index<0,"Escape must dismiss a card under a parked pointer")
	move(Vector2(1,1))
	await _inspect()
	_expect(p.selected==-1 and p.fight.save_data()==saved,"keyboard changed battle")

func _cancel(touch:bool):
	var start=seats.back()
	var end=Vector2(469,596)*p.zoom+p.offset
	var before=p.selected
	button(start,true,touch)
	move(end,touch)
	await _inspect("drag" if touch else "",.13)
	_expect(p.lifting and p.scrub_index==seats.size()-1,"drag lost original seat")
	move(start,touch)
	await _inspect("",.12)
	button(start,false,touch)
	await _inspect("returned" if touch else "")
	_expect(p.pointer_id==-2 and not p.lifting and p.scrub_index<0 and p.selected==before,"cancel retained a pointer or changed selection")
	_expect(p.fight.save_data()==saved,"cancel spent a card")

func _ticket():
	# This turn has three enemies and an incoming delivery.
	move(Vector2(1,1))
	await load_scene("G1.7",7)
	title="ticket"
	saved=p.fight.save_data().duplicate(true)
	originals.clear()
	seats.clear()
	await _inspect()
	for i in p.fight.view().hand.size():seats.append(pos("hand",i))
	check(pos("intercept").x>0 and not seats.is_empty(),"delivery fixture unavailable")
	move(seats[0])
	await _inspect("left")
	_front(0)
	click("intercept",-1,touch_input())
	await frame("ticket_open")
	_expect(p.intercepts.armed and pos("hand").x<0 and p.board.lift_index==-1,"hand remained above delivery")
	key(KEY_ESCAPE)
	await _inspect()
	_expect(not p.intercepts.active() and p.fight.save_data()==saved,"opening delivery spent a card")
	print(prefix," ",spot," errors by type ",report)
	report.clear()

func _drop_over_header():
	var clasp=pos("owned")
	var touch=touch_input()
	button(seats[0],true,touch)
	move(clasp,touch)
	await _inspect("",.1)
	_expect(p.lifting and not p._inside_field(p.finger_pos),"header was a play destination")
	button(clasp,false,touch)
	await _inspect()
	_expect(p.modal=="" and p.fight.save_data()==saved,"drop opened the relics or played a card")

func _touch_seal():
	# On a full row the raised corner can extend past the next seat.
	# A second tap on the raised stamp must play the card actually shown.
	click("hand",0,true)
	await _inspect("seal")
	_front(0)
	var page=visible[0]
	var point=(page.face.position+page.ink[1][1].get_center())*p.zoom+p.offset
	var expected=Bookmark.Fight.new()
	check(expected.load_data(saved.duplicate(true)) and expected.play(0),"same-save play reference")
	button(point,true,true)
	button(point,false,true)
	_expect(p.fight.save_data()==expected.save_data(),"tap on the seal played the wrong card")

func _hand(tag:String,actions:int,n:int):
	move(Vector2(1,1))
	await load_scene(tag,actions)
	p.board.skip_intro(p.t)
	title=str(n)
	saved=p.fight.save_data().duplicate(true)
	originals.clear()
	seats.clear()
	check(p.fight.view().hand.size()==n,"wrong route hand")
	await _inspect("rest")
	for i in n:seats.append(pos("hand",i))
	await _glide()
	await _mouse()
	await _touch()
	await _keys()
	for touch in [false,true]:await _cancel(touch)
	await _drop_over_header()
	p._motion=false
	move(seats[1])
	await _inspect("quiet",.03)
	_front(1)
	_expect(p.fight.save_data()==saved,"inspection changed the bookmark")
	if n==10:
		if touch_input():await _hold_to_read()
		await _touch_seal()
		if touch_input():await _hold_to_play()
	print(prefix," ",spot," errors by type ",report)
	report.clear()

func _cases():
	p.cards=Trace.new()
	for device in SCREENS:
		await display_case(device)
		await _hand("G3.7",4,10)
		await _hand("K3.8",0,5)
		if touch_input():await _hand("K3.8",3,3)
		await _ticket()
