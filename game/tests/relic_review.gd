extends "res://tests/intercept_review.gd"
## Offscreen, in-memory inspection of the same relics in a real itinerary.
## The input helpers and save isolation come from interaction_review.gd.
const Plates=preload("res://scripts/relic_portraits.gd")

func _sources():
	var slots=[]
	for id in range(-1,p.Foundation.RELICS):
		var page=Plates.source(id)
		var area=Plates.crop(page[0],page[1],page[2])
		check(ResourceLoader.exists("res://assets/art/"+page[0]+".webp"),"missing sheet "+page[0])
		check(area.has_area() and Rect2(0,0,1,1).encloses(area),"invalid crop "+str(id))
		check(not slots.has(page),"duplicate object "+str(id))
		slots.append(page)

func _order(expected:int):
	var ids=[]
	for hit in p.hits:
		if hit[1]=="relic_detail" and hit[0].position.y<92:ids.append(hit[2])
		if hit[1]=="owned" and p.v.d.relics:
			check(p.texts.any(func(t):return t[0]==str(p.v.d.relics.size()) and hit[0].encloses(t[1])),"clasp count")
	check(ids==p.v.d.relics.slice(0,expected),"acquisition order "+str(ids))
	check(pos("owned").x>=0,"missing clasp")

func _exercise_battle(touch:bool):
	await load_scene("K3.8",0)
	check(p.v.d.relics.size()==12,"twelve relic bookmark")
	check(pos("owned").x<0,"do not cover the keeper entrance")
	p.board.skip_intro(p.t)
	await frame("dragon")
	_order(5)
	var encounter=p.fight.save_data().duplicate(true)
	var voyage=p.v.save_data().duplicate(true)
	var id=p.v.d.relics[0]
	var item=p.book.relic(id)
	move(pos("relic_detail",id))
	await frame("",.02)
	await frame("hover",.22)
	check(p.words.has(item.name) and item.text in "".join(p.words),"hover reveals the right effect")
	check(not p.words.has(p.fight.view().intent),"no unsolicited intent")
	key(KEY_ESCAPE)
	await frame()
	check(p.modal=="" and not p.words.has(item.name),"Esc dismisses inspection")
	move(Vector2(1,1))
	await frame()
	move(pos("relic_detail",id))
	await frame("",.02)
	await frame("",.22)
	check(p.words.has(item.name),"returning to the same seal after Esc")
	key(KEY_I)
	await frame()
	var order=p.fight.view().intent
	check(p.words.has(order) and not p.words.has(item.name),"keyboard overrides a stationary pointer")
	move(pos("owned"))
	await frame("",.02)
	await frame("",.22)
	check(p.words.has("随身信物") and not p.words.has(order),"one note at a time")
	move(Vector2(1,1))
	await frame()
	check(p.words.has(order),"leaving the clasp restores the pinned order")
	key(KEY_ESCAPE)
	await frame()
	click("hand",0,touch)
	await frame()
	click("relic_detail",id,touch)
	await frame("detail")
	check(p.modal=="relic_detail" and p._relic_id==id,"tap opens relic")
	check(pos("hand").x<0 and pos("end").x<0,"modal captures combat")
	var outside=Vector2(26,25)*p.zoom+p.offset
	button(outside,true,touch)
	button(outside,false,touch)
	await frame()
	check(p.modal=="" and p.selected==0,"outside closes only the page")
	click("owned",-1,touch)
	await frame("owned")
	check(p.modal=="owned" and pos("relic_detail",id).x>0,"clasp opens folio")
	key(KEY_RIGHT)
	await frame("last")
	var last=p.v.d.relics.back()
	check(p.overlay_page==1 and pos("relic_detail",last).x>0,"last relic is reachable")
	click("relic_detail",last,touch)
	await frame()
	check(p.modal=="relic_detail" and p._relic_id==last,"last relic has correct detail")
	key(KEY_ESCAPE)
	await frame()
	check(p.modal=="owned" and p.overlay_page==1,"back restores folio page")
	key(KEY_LEFT)
	await frame()
	check(p.overlay_page==0,"previous page")
	key(KEY_L)
	await frame()
	check(p.modal=="" and p.selected==0,"L returns to selected card")
	key(KEY_L)
	await frame()
	check(p.modal=="owned","open from keyboard")
	key(KEY_ESCAPE)
	await frame()
	check(p.modal=="" and p.selected==0 and p.fight.save_data()==encounter and p.v.save_data()==voyage,"inspection is read-only")
	key(KEY_ESCAPE)
	await frame()
	var hand=pos("hand",0)
	var clasp=pos("owned")
	button(hand,true,touch)
	move(clasp,touch)
	await frame()
	key(KEY_L)
	check(p.lifting and pos("owned").x<0 and p.modal=="","lifting owns the pointer")
	move(hand,touch)
	button(hand,false,touch)
	await frame()
	check(p.fight.save_data()==encounter,"dragging back committed a card")
	# Resolve the true end turns through the game so the phase performance
	# starts at the same instant as on the authored route.
	for code in Bookmark.open("K3.8").keys:
		if code!=".":
			check(Bookmark.move(p.fight,code),"K3.8 round")
			continue
		key(KEY_E)
		await frame("",.63)
		if p.fight.view().phase==2:break
	check(p.board._curtain.active(p.t) and pos("owned").x<0,"do not cover the second phase")
	await frame("phase_two",1.4)
	_order(5)
	click("owned",-1,touch)
	await frame()
	check(p.modal=="owned","clasp returns after phase change")
	key(KEY_ESCAPE)
	await frame()
	await load_scene("G3.7",4)
	check(p.fight.view().hand.size()==10,"ten cards fixture")
	_order(5)
	click("hand",9,touch)
	await frame("ten")
	check(p.selected==9,"tenth card after inspection")
	await load_scene("G1.7",7)
	key(KEY_F)
	await frame()
	check(p.intercepts.armed and pos("owned").x<0,"interception keeps control")
	key(KEY_L)
	await frame()
	check(p.modal=="" and p.intercepts.armed,"L cannot change a delivery")
	key(KEY_ESCAPE)
	await frame()
	_order(5)
	click("help",-1,touch)
	await frame()
	p.act("overlay_page",8)
	await frame("manual")
	check("按 L 查看随身信物，左右键翻页" in "".join(p.words),"discoverable keyboard controls")
	key(KEY_ESCAPE)
	await frame()

func _proceed(token:String):
	var arg=int(token.substr(1)) if token.length()>1 else -1
	check(p.v.act("voy_"+Bookmark.Review.COMMANDS[token[0]],arg),"K route diverged at "+token)

func _page(label:String,touch:bool):
	spot=label
	await frame(label)
	_order(5)
	var data=p.v.save_data().duplicate(true)
	click("owned",-1,touch)
	await frame()
	check(p.modal=="owned" and pos("choose").x<0,"folio captures choices")
	if label=="bought":
		click("overlay_page",1,touch)
		await frame()
		var latest=p.v.d.relics.back()
		click("relic_detail",latest,touch)
		await frame("new_item")
		check(p._relic_id==latest and p.book.relic(latest).text in "".join(p.words),"read new purchase immediately")
		key(KEY_ESCAPE)
		await frame()
	elif label=="region":
		check(p.words.has("沿途取得的信物会收在这里。"),"empty case")
	key(KEY_ESCAPE)
	await frame()
	check(p.modal=="" and p.v.save_data()==data,"opening folio spent an action")

func _exercise_route(touch:bool):
	p.release_pointer()
	p.v.start(3,2,157)
	p.crew=3
	p.selected=-1
	await _page("region",touch)
	_proceed("r1")
	await _page("first_reward",touch)
	_proceed("l0")
	_proceed("n1")
	await _page("event",touch)
	# Finish the sixth station, then collect the reward and shop at K3.7.
	var state=Bookmark.open("K3.6")
	p.v=state.voyage
	p.fight=state.fight
	for code in state.keys:
		check(Bookmark.move(p.fight,code),"K3.6 finish")
	check(p.v.finish_battle(p.fight.view()),"K3.6 report")
	await _page("cards",touch)
	_proceed("c0")
	_proceed("b0")
	await _page("reward",touch)
	_proceed("l7")
	await _page("map",touch)
	_proceed("n0")
	await _page("shop",touch)
	_proceed("$1")
	await _page("bought",touch)
	_proceed("$2")
	await _page("upgrade",touch)

func _archive(touch:bool):
	# Display-only logbook. Never add test objects to the route or profile.
	spot="archive"
	var record=p._record
	p._record={"bosses":p.Reliquary.KEEPERS.duplicate()}
	p.act("archive")
	p.cat_tab=1
	var seen=[]
	var per=p.library.relic_page_size(p)
	check(per==8,"landscape catalogue page size")
	for page in ceili(p.Foundation.RELICS/float(per)):
		if page>0:click("catalog_page",page,touch)
		await frame("catalog_%02d"%page)
		check(pos("owned").x<0,"no run actions in catalogue")
		var copy="".join(p.words)
		for h in p.hits:
			if h[1]!="relic_detail":continue
			var id=int(h[2])
			seen.append(id)
			check(p.book.relic(id).text in copy,"missing effect "+str(id))
	check(seen==range(p.Foundation.RELICS),"catalogue coverage")
	p._record=record

func _resize_folio():
	# The real B3.8 itinerary holds 13 relics. Give the display a temporary
	# third page to exercise the same page clamp after a landscape resize.
	await load_scene("B3.8",0)
	p.board.skip_intro(p.t)
	await frame()
	var saved=p.v.save_data()
	var owned=p.v.d.relics
	check(not p.portrait and owned.size()==13,"thirteen-item bookmark")
	var proof=owned.duplicate()
	var per=p.library.relic_page_size(p)
	for id in p.Foundation.RELICS:
		if proof.size()>2*per:break
		if id not in proof:proof.insert(proof.size()-1,id)
	p.v.d.relics=proof
	key(KEY_L)
	await frame()
	for i in 2:
		key(KEY_RIGHT)
		await frame()
	var last=owned.back()
	check(p.overlay_page==2 and pos("relic_detail",last).x>0,"third page on phone")
	await display_case("wide")
	await frame()
	check(p.overlay_page==2 and pos("relic_detail",last).x>0,"resize changed current page")
	p.v.d.relics=owned
	await frame("resized")
	check(p.v.save_data()==saved,"display fixture changed the voyage")
	check(not p.portrait and pos("relic_detail",last).x>0,"last relic after page count shrank")
	key(KEY_LEFT)
	await frame()
	check(p.overlay_page==0 and pos("relic_detail",p.v.d.relics[0]).x>0,"arrow follows the displayed page")
	key(KEY_ESCAPE)
	await frame()
	_order(5)

func _cases():
	_sources()
	for device in SCREENS:
		await display_case(device)
		move(Vector2(1,1))
		await _exercise_battle(touch_input())
		await _exercise_route(touch_input())
		await _archive(touch_input())
		print(prefix," relics complete, errors ",errors.size())
	await _resize_folio()
