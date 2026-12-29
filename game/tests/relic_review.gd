extends "res://tests/interaction_review.gd"
## 以现行航程、固定展柜和开场牌面复核信物的读写边界。展柜和转阶段样例不计入难度测试。
## The input helpers and save isolation come from interaction_review.gd.
const Plates=preload("res://scripts/relic_portraits.gd")
const Gifts=preload("res://scripts/keeper_gifts.gd")
const Coast=preload("res://scripts/shore_return.gd")
const SEALED="打赢相应的守门人，才可查阅。"

var min_effect=999
var min_caption=999

func _sources():
	var slots=[]
	check(p.Foundation.RELICS==190 and Coast.GIFT==186 and Gifts.LIMIT==Coast.GIFT and Gifts.BASE==78,"186 bound entries and four earned on shore")
	check(p.Reliquary.KEEPERS==Gifts.KEEPERS and Gifts.KEEPERS.size()==18,"eighteen public keepers")
	var items=p.Reliquary.catalogue()
	check(items.size()==154 and items.size()==Gifts.BASE+18*Gifts.COUNT+4,"available folio and gifts")
	for id in [-1]+items:
		var page=Plates.source(id)
		var area=Plates.crop(page[0],page[1],page[2])
		if Coast.is_gift(id):
			var index=id-Coast.GIFT
			var item=p.book.relic(id)
			check(page==["waymarks",8+index,4] and area.has_point(Vector2((index+.5)/4.,2.5/3.)),"shore object crop "+str(id))
			check(item.name==Coast.ITEMS[index][0] and item.text==Coast.ITEMS[index][1] and item.rarity!="镇海","shore item "+str(id))
			check(p.Reliquary.keeper(id)==-1 and p.Reliquary.fragment(id)==Coast.ITEMS[index][2],"non-keeper story "+str(id))
		elif id>=Gifts.BASE:
			var slot=id-78
			check(page==["gifts%d"%floori(slot/12.),slot%12,3],"wrong gift source "+str(id))
			check(area.has_point(Vector2(((slot%3)+.5)/3.,(floori((slot%12)/3.)+.5)/4.)),"wrong 3 by 4 cell "+str(id))
			var keeper=p.Reliquary.KEEPERS[floori(slot/6.)]
			var item=p.book.relic(id)
			check(p.Reliquary.keeper(id)==keeper and keeper!=112,"wrong keeper "+str(id))
			check(item.name==Gifts.item(id).name and item.text==Gifts.item(id).text and item.rank==Gifts.rank(id) and item.rarity=="镇海","catalogue and rules disagree "+str(id))
			check(p.Reliquary.fragment(id)==Gifts.item(id).lore,"wrong caption "+str(id))
		check(ResourceLoader.exists("res://assets/art/"+page[0]+".webp"),"missing sheet "+page[0])
		check(area.has_area() and Rect2(0,0,1,1).encloses(area),"invalid crop "+str(id))
		check(not slots.has(page),"duplicate object "+str(id))
		slots.append(page)

func _list_ids()->Array:
	var result=[]
	for hit in p.hits:
		if hit[1]=="relic_detail":result.append(hit[2])
	return result

func _folio_line(hit):
	var id=int(hit[2])
	var item=p.book.relic(id)
	var field:Rect2=hit[0]
	var copy=""
	var rows=[]
	for line in p.texts:
		var r:Rect2=line[1]
		if not field.has_point(r.get_center()):continue
		copy+=line[0]
		if r.get_center().y>field.position.y+field.size.y*.46 and r.size.x>field.size.x*.5:
			var occupied=Rect2(r.position.x,r.get_center().y-line[2]*.5,p._width(line[0],line[2]),line[2])
			check(field.grow(1).encloses(occupied),"effect over edge "+str(id))
			for other in rows:check(not occupied.intersects(other),"effect lines overlap "+str(id))
			rows.append(occupied)
			min_effect=mini(min_effect,line[2])
			check(line[2]>=16,"effect too small "+str(id))
	check(not rows.is_empty() and item.text in copy and item.rarity in copy,"effect or rank missing "+str([id,copy]))
	for ch in item.name:check(p.brush_font.has_char(ch.unicode_at(0)),"name glyph "+ch+" in "+str(id))
	if Coast.is_gift(id):
		check("奇遇" in copy and "守门人" not in copy,"shore attribution "+str(id))
	elif id>=60:
		var owner=p.book.enemy(p.Reliquary.keeper(id)).name
		check(owner+(" · 专属" if id>=78 else " · 首胜") in copy,"origin missing "+str(id))

func _check_detail(id:int):
	var page=p.library.folio_bounds(p).grow_individual(-45,-118,-45,-61)
	var text=""
	for line in p.texts:
		if line[1].position.x in [page.get_center().x+56,page.position.x+152,page.position.x+130,page.position.x+57]:
			text+=line[0]
	var item=p.book.relic(id)
	check(p.modal=="relic_detail" and p._relic_id==id,"wrong detail "+str(id))
	var terms=p.relic_terms
	check(not terms.scan(item.text).is_empty(),"no highlighted terms "+str(id))
	for span in terms.scan(item.text):
		check(terms._rows.any(func(r):return r[3]==span[2]) and terms.TERMS.has(span[2]),"missing term "+span[2])
	if terms.last_terms:
		check(page.grow(-9).encloses(terms.last_box) and not terms._rows.any(func(row):return row[1].intersects(terms.last_box)),"term sheet overflow "+str([id,terms.last_box]))
	check(not p.ink_run.is_valid(),"relic highlight leaked")
	check(item.text in text and item.rarity in text,"detail effect and rank "+str(id))
	var lore=p.Reliquary.fragment(id) if id>=24 else p.v.fragment(id)
	check("「"+lore+"」" in text,"missing story "+str(id))
	if Coast.is_gift(id):
		check("奇遇" in text and "朋友" in text and "守门人" not in text,"shore detail origin "+str(id))
	elif id>=60:
		var owner=p.book.enemy(p.Reliquary.keeper(id)).name
		check(owner+("专属" if id>=78 else "首胜") in text,"detail origin "+str(id))
		check(("只有打赢这位守门人，才有机会领到。" if id>=78 else "下趟起，四人都有机会领到。") in text,"source rule "+str(id))
	for line in p.texts:
		# The sheet below the modal is still drawn. Only inspect this detail.
		if line[1].position.x!=page.get_center().x+56:continue
		var r:Rect2=line[1]
		var occupied=Rect2(r.position.x,r.get_center().y-line[2]*.5,p._width(line[0],line[2]),line[2])
		check(page.grow(1).encloses(occupied) and line[2]>=19,"detail text size or bounds "+str(id))
		min_caption=mini(min_caption,line[2])

func _order(expected:int):
	var ids=[]
	for hit in p.hits:
		if hit[1]=="relic_detail" and hit[0].position.y<92:ids.append(hit[2])
		if hit[1]=="owned" and p.v.d.relics:
			check(p.texts.any(func(t):return t[0]==str(p.v.d.relics.size()) and hit[0].encloses(t[1])),"clasp count")
	check(ids==p.v.d.relics.slice(0,expected),"acquisition order "+str(ids))
	check(pos("owned").x>=0,"missing clasp")

func _exercise_battle(touch:bool):
	await setup(0,16)
	p.v.d.map_id=5
	p.v.d.relics=[2,5,6,8,9,11,13,15,17,18,22,29]
	p.fight.start(p.v.d,16,false,9103)
	p.board=preload("res://scripts/battle_view.gd").new()
	p.board.arm_arrival()
	await frame("",.01)
	check(p.board._curtain.active(p.t),"fresh boss must own the screen")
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
	check(p.words.has(item.name) and item.text in "".join(p.words) and item.rarity in "".join(p.words),"hover reveals strength and effect")
	check(not p.words.has(p.fight.view().intent) and not p.words.has(p.intel.strike_label(p.fight.view())),"no unsolicited intent")
	if not p.portrait:
		var tip=p.intel._area(p,p.fight.view(),[],0,false,true)
		check(tip==p.relics._tip and tip.end.x<675. and tip.end.y<=315.,"clasp tooltip obscures courier "+str(tip))
		check(tip.position.x<60. or p.hits.any(func(h):return h[1]=="condition" and h[0].end.x+10.==tip.position.x),"tip drifted away from the clasp")
		check(p.texts.any(func(t):return t[0]==item.name and tip.encloses(t[1])),"label left its panel")
		for hit in p.hits:
			if hit[1] in ["buffs","power","aim","intent"]:check(not tip.intersects(hit[0]),"tooltip covers "+str(hit[1]))
	if not touch:await _hover_term(item.text,"battle_tip")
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
	var order=p.intel.strike_label(p.fight.view())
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
	if not touch:await _hover_term(item.text,"battle_detail")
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
	# 把本管打空，再经真实的结束回合输入，验证换幕后信物匣重新可用。
	p.fight._damage(999,true,0)
	p.fight._previews.clear()
	await frame()
	key(KEY_E)
	await frame("",.66)
	check(p.board._curtain.active(p.t) and pos("owned").x<0,"do not cover the second phase")
	await frame("phase_two",2.4)
	_order(5)
	click("owned",-1,touch)
	await frame()
	check(p.modal=="owned","clasp returns after phase change")
	key(KEY_ESCAPE)
	await frame()
	await setup(3,0)
	p.v.d.relics=[2,8,9,11,13,15]
	await frame()
	check(p.fight.view().hand.size()==10,"ten cards fixture")
	_order(5)
	click("hand",9,touch)
	await frame("ten")
	check(p.selected==9,"tenth card after inspection")
	await setup(0,0)
	p.v.d.relics=[2,8,9,11,13,15]
	await frame()
	key(KEY_F)
	await frame()
	check(pos("intercept").x<0 and pos("owned").x>=0,"keepsake no longer blocked by F")
	key(KEY_L)
	await frame()
	check(p.modal=="owned","keepsakes available on every turn")
	key(KEY_ESCAPE)
	await frame()
	_order(5)
	click("help",-1,touch)
	await frame()
	var controls_page=p.library.MANUAL.find_custom(func(entry):return "按 L 查看" in entry[1])
	check(controls_page>=0,"no keepsake manual")
	p.act("overlay_page",controls_page)
	await frame("manual")
	check("按 L 查看随身信物，左右键翻页" in "".join(p.words),"discoverable keyboard controls")
	key(KEY_ESCAPE)
	await frame()

func _hover_term(copy:String,label:String):
	var notes=p.relic_terms
	var words=notes.scan(copy)
	if not words:return
	var key=words[0][2]
	var rows=notes._rows.filter(func(row):return row[3]==key)
	check(not rows.is_empty(),"missing word "+key)
	if rows.is_empty():return
	var mark=rows[0]
	move((mark[1].position+mark[2].get_center())*p.zoom+p.offset)
	await frame("term_"+label)
	check(notes.last_terms==[key] and notes.TERMS[key] in "".join(p.words),"wrong word "+key)
	check(Rect2(0,0,p.w,p.h).encloses(notes.last_box) and not notes.last_box.intersects(mark[1]),"word note bounds "+key)

func _page(label:String,touch:bool):
	spot=label
	await frame(label)
	_order(mini(5,p.v.d.relics.size()))
	var data=p.v.save_data().duplicate(true)
	if label in ["reward","shop","first_reward"]:
		for opt in p.v.info().options:
			if not opt.has("relic"):continue
			var slot=p.hits.filter(func(h):return h[1]=="relic_detail" and h[2]==opt.relic and h[0].position.y>100)
			check(slot.size()==1,"missing independent offer "+str(opt.relic))
			if not slot:continue
			if not touch:await _hover_term(opt.desc,label)
			var pt=slot[0][0].get_center()*p.zoom+p.offset
			button(pt,true,touch)
			button(pt,false,touch)
			await frame()
			check(p.modal=="relic_detail" and p._relic_id==opt.relic,"offer icon opens detail")
			if not touch:await _hover_term(opt.desc,label+"_detail")
			key(KEY_ESCAPE)
			move(Vector2(1,1),touch)
			await frame()
			check(p.v.save_data()==data and p.modal=="","reading acquired a relic")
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
	p.v.start(3,1,157)
	p.crew=3
	p.selected=-1
	await _page("region",touch)
	var dec=p.v.info().options[0]
	check(p.v.act(dec.action,dec.arg),"assigned sea")
	await _page("first_reward",touch)
	dec=p.v.info().options[0]
	check(p.v.act(dec.action,dec.arg),"accept first relic")
	await _page("map",touch)
	p.v._event_page(2)
	await _page("event",touch)
	p.v._card_page(1)
	await _page("cards",touch)
	p.v._relic_page("chest")
	await _page("reward",touch)
	p.v.d.relics=range(8)
	p.v.d.gold=240
	p.v._make_shop()
	p.v.d.stock[2].kind="upgrade"
	p.v._shop_page()
	await _page("shop",touch)
	check(p.v.act("voy_buy",1),"buy a ninth item")
	await _page("bought",touch)
	check(p.v.act("voy_buy",2),"pick upgrade")
	await _page("upgrade",touch)

func _sealed(touch:bool):
	spot="sealed"
	p._record={}
	p.act("archive")
	await frame()
	click("tab",2,touch)
	await frame()
	var known=[]
	for row in p.library._bestiary:
		if row.role==0:known.append(row.id)
	known.sort()
	check(known==p.Reliquary.KEEPERS and p.library._bestiary.size()==60,"only the eighteen public keepers "+str([known,p.library._bestiary.size()]))
	click("tab",1,touch)
	await frame()
	p.act("catalog_page",7)
	await frame()
	check(_list_ids()==[56,57,58,59],"first-win objects are sealed")
	p.act("catalog_page",10)
	await frame("sealed")
	check(_list_ids().is_empty() and SEALED in "".join(p.words),"unseen gifts remain sealed")
	for owner in p.Reliquary.KEEPERS+[112]:
		check(not p.book.enemy(owner).name in "".join(p.words),"unseen keeper named on a sealed page "+str(owner))
	p.act("relic_detail",80)
	await frame()
	check(not p.book.relic(80).text in "".join(p.words) and SEALED in "".join(p.words),"stale detail exposed a gift")
	key(KEY_ESCAPE)
	await frame()
	p._record={"bosses":[11]}
	await frame("partial")
	check(_list_ids()==[80,81],"a first victory cannot open the neighbouring group")
	click("catalog_page",9,touch)
	await frame()
	check(_list_ids()==[78,79],"gift group spans two catalogue pages")
	p.act("catalog_page",7)
	await frame()
	check(_list_ids()==[56,57,58,59,60],"only the corresponding first-win relic opens")
	p.act("catalog_page",18)
	await frame()
	check(_list_ids().is_empty() and pos("catalog_page",19).x<0,"sealed last page")
	check("信物 145 至 150  /  共 150 件" in p.words,"unseen shore objects left blank slots")
	p._record.shore_gifts=[189]
	await frame()
	check(_list_ids()==[189] and "信物 145 至 151  /  共 151 件" in p.words,"only the one received gift enters the book")
	click("relic_detail",189,touch)
	await frame()
	_check_detail(189)
	key(KEY_ESCAPE)
	await frame()
	p.act("catalog_page",0)
	await frame()

func _rack_sheet():
	# Every cell is a native HUD crop, including the rank notches. Reading
	# across one row gives the twelve objects from a single 3 × 4 sheet.
	var proof:Image
	var side=roundi(52*p.zoom)
	var seen=[]
	move(Vector2(1,1))
	var ids=p.Reliquary.catalogue().slice(Gifts.BASE)
	for first in range(0,ids.size(),5):
		p.v.d.relics=ids.slice(first,first+5)
		await frame()
		_order(p.v.d.relics.size())
		var source=vp.get_texture().get_image() if out!="" else null
		for h in p.hits:
			if h[1]!="relic_detail":continue
			var id=int(h[2])
			seen.append(id)
			if source==null:continue
			if proof==null:proof=Image.create(side*12,side*10,false,source.get_format())
			var slot=id-Gifts.BASE
			var start=Vector2i((h[0].position*p.zoom+p.offset).round())
			proof.blit_rect(source,Rect2i(start,Vector2i.ONE*side),Vector2i(slot%12,floori(slot/12.))*side)
	check(seen==ids,"every gift reachable from the battle rack")
	if proof!=null:check(proof.save_png(out.path_join(prefix+"_rack.png"))==OK,"save HUD crops")

func _held(touch:bool,proof:bool):
	# Synthetic inventory only. The empty local profile cannot unlock gifts.
	# The tooltip, input, overlaid book, and battle itself use the real HUD.
	await setup(0,0)
	spot="carried"
	p._record={}
	if proof:await _rack_sheet()
	p.v.d.relics=[80,60,98,102,183,41,37,25,87]
	await frame()
	_order(5)
	var saved=p.v.d.duplicate(true)
	move(pos("relic_detail",80))
	await frame("",.02)
	await frame("gift_hover",.2)
	var item=p.book.relic(80)
	check(p.words.has(item.name) and item.text in "".join(p.words) and item.rarity in "".join(p.words),"new gift tooltip")
	click("relic_detail",80,touch)
	await frame("gift_held")
	_check_detail(80)
	key(KEY_ESCAPE)
	await frame()
	key(KEY_L)
	await frame("gift_case")
	check(_list_ids()==saved.relics.slice(0,8),"carried first page")
	for hit in p.hits:
		if hit[1]=="relic_detail":_folio_line(hit)
	key(KEY_RIGHT)
	await frame()
	check(_list_ids()==[87],"carried ninth object")
	click("relic_detail",87,touch)
	await frame()
	_check_detail(87)
	key(KEY_ESCAPE)
	await frame()
	check(p.modal=="owned" and p.overlay_page==1,"return to carried second page")
	key(KEY_L)
	await frame()
	check(p.v.d==saved and p._record.is_empty() and p.modal=="","inspection changed the voyage or catalogue")

func _archive(touch:bool,compact:bool=false):
	# Display-only fixtures. Never add test objects to a persistent profile.
	var record=p._record
	await _held(touch,compact)
	await _sealed(touch)
	spot="archive"
	p._record={"bosses":p.Reliquary.KEEPERS.duplicate(),"shore_gifts":range(Coast.GIFT,p.Foundation.RELICS)}
	var seen=[]
	var per=p.library.relic_page_size(p)
	check(per==8,"landscape catalogue page size")
	var catalogue=p.Reliquary.catalogue()
	var pages=ceili(catalogue.size()/float(per))
	check(pages==20,"154 entries must occupy 20 pages")
	for page in pages:
		if page>0:click("catalog_page",page,touch)
		await frame("catalog_%02d"%page if page in [0,7,9,10,12,15,19] or not compact else "")
		check(pos("owned").x<0,"no run actions in catalogue")
		check(p.cat_page==page and p.words.has("%02d   /   %02d"%[page+1,pages]),"wrong page counter")
		check(p.words.has("信物 %d 至 %d  /  共 154 件"%[page*per+1,mini((page+1)*per,154)]),"missing item range")
		check((pos("catalog_page",page+1).x>=0)==(page+1<pages),"next beyond final page")
		check(p.hits.any(func(h):return h[1]=="catalog_page" and h[2]==page-1)==(page>0),"previous page boundary")
		var ids=_list_ids()
		if page==0 and not touch:
			await _hover_term(p.book.relic(ids[0]).text,"archive")
			move(Vector2(1,1))
			await frame()
		for h in p.hits:
			if h[1]!="relic_detail":continue
			_folio_line(h)
			seen.append(int(h[2]))
		for id in ids:
			if touch and id not in [60,78,183] and not Coast.is_gift(id):continue
			click("relic_detail",id,touch)
			await frame("entry_%d"%id if id in [60,78,183] or Coast.is_gift(id) else "")
			_check_detail(id)
			key(KEY_ESCAPE)
			await frame()
			check(p.modal=="" and p.cat_page==page and _list_ids()==ids,"back lost catalogue position "+str(id))
	check(seen==catalogue,"catalogue coverage")
	click("catalog_page",pages-2,touch)
	await frame()
	check(p.cat_page==pages-2,"last page cannot turn back")
	p._record=record

func _resize_folio():
	# 临时展柜，调整尺寸和物件数量后应仍能回到有效页。
	await setup(1,0)
	p.v.d.relics=range(13)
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
	var args=OS.get_cmdline_user_args()
	_sources()
	if "--catalog" in args:
		for size in [Vector2i(1920,1080),Vector2i(2560,1440)]:
			prefix=str(size.y)
			vp.size=size
			p.size=size
			await process_frame
			await process_frame
			await _archive(size.y==1440,true)
		print("Catalogue minimum effect ",min_effect,", detail ",min_caption)
		return
	for device in SCREENS:
		await display_case(device)
		move(Vector2(1,1))
		await _exercise_battle(touch_input())
		await _exercise_route(touch_input())
		await _archive(touch_input())
		print(prefix," relics complete, errors ",errors.size())
	await _resize_folio()
