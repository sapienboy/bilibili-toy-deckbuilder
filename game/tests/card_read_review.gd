extends "res://tests/interaction_review.gd"
## Selection fixtures use a fixed shop, two duplicate copies and enough
## reached card IDs for a second leaf. No profile writes or unlocked flags.
## -- OUT --source-page tale02 reads the source before import. Repeat with
## --imported-page tale02 to exercise Godot's actual imported texture.
const STOCK=["0_00","0_01","0_02","0_03","0_04","0_05","0_09","0_11","0_14","0_27","0_47","0_49","0_00","0_02+"]
# Hand (also magnified), deck, archive, shop, reward, upgrade/remove,
# crew, exchange, receipt and comparison. Capture the real paper fields
# instead of copying the ribbon and footer calculations into the test.
const PAPERS=[Vector2(186,249),Vector2(186,254),Vector2(228,359),Vector2(292,413),
	Vector2(322,455),Vector2(171,240),Vector2(244,342),Vector2(254,359),
	Vector2(196,278),Vector2(201,275),Vector2(305*.685,305),Vector2(365,514)]

class PrintCheck extends "res://scripts/cards_view.gd":
	var spills=0
	var bodies=0
	var templates={}
	func _print_text(p,raw:String,field:Rect2,fs:float)->void:
		templates[[_paper_rect.size,raw.length()<12]]=[field,fs]
		var previous=p.ink_run
		var first=p.texts.size()
		super._print_text(p,raw,field,fs)
		bodies+=1
		var shown=""
		for n in range(first,p.texts.size()):shown+=p.texts[n][0]
		if shown!=raw or previous!=p.ink_run:spills+=1

class ChangedFaces extends "res://scripts/canvas.gd":
	var book=preload("res://scripts/book.gd").new()
	var cards=PrintCheck.new()
	var texts=[]
	var ids=[]
	var swords=false
	var paired=false
	var large=false
	var sources=[]
	var minimum=100
	var clipped=[]
	var probe=false
	func _ready():
		init_canvas()
		_motion=false
	func page_origin(j:int)->Vector2:
		return Vector2(10+(j%4)*395,20+floori(j/4.)*440)
	func txt(r:Rect2,text:String,fs:float,color:Color,align:int=1,bold:bool=false):
		texts.append([text,r])
		if ink_run.is_valid():
			minimum=mini(minimum,roundi(fs))
			if _width(text,roundi(fs))>r.size.x+1.:clipped.append(text)
		super.txt(r,text,fs,color,align,bold)
	func _draw():
		begin_canvas()
		texts.clear()
		sources.clear()
		if probe:
			for sheet in PAPERS:
				# One short and one long real card exercise both body sizes.
				for id in ["1_72+","0_01"]:
					cards.paint(self,id,Rect2(Vector2(16,16),sheet))
			return
		if paired:
			for j in ids.size():
				var code=ids[j]
				var item=book.card(code)
				var c=page_origin(j)
				if large:
					cards.paint(self,code,Rect2(c+Vector2(54,0),Vector2(286,403)))
					continue
				for u in 2:
					var face=Rect2(c+Vector2(195*u,0),Vector2(186,249))
					cards.paint(self,code+("+" if u else ""),face)
				card_art(Rect2(c+Vector2(0,263),Vector2(248,139)),item.hero,item.art)
				card_art(Rect2(c+Vector2(280,272),Vector2(56,56)),item.hero,item.art)
				txt(Rect2(c+Vector2(248,342),Vector2(122,45)),code,23,Color.WHITE)
			return
		if swords:
			# Both action cards use the real square ability-icon crop as a
			# small-print proof. This does not give the player a power.
			for j in 2:
				var index=[2,38][j]
				var y=24+j*444
				for variant in 2:
					var id="0_%02d"%index+("+" if variant else "")
					cards.paint(self,id,Rect2(35+312*variant,y,285,404))
					cards.paint(self,id,Rect2(683+201*variant,y+77,186,249))
				card_art(Rect2(1112,y+19,448,252),0,index)
				card_art(Rect2(1112,y+305,56,56),0,index)
				card_art(Rect2(1222,y+286,104,104),0,index)
			return
		for j in ids.size():
			var paper=Rect2(12+(j%8)*199,26+floori(j/8.)*294,186,249)
			cards.paint(self,ids[j],paper)
			txt(Rect2(paper.position.x,paper.end.y+3,paper.size.x,33),ids[j],20,Color.WHITE)
	func picture(r:Rect2,key:String,index:int=0,cols:int=1,rows:int=1,fit=false,pad:float=0,tint:Color=Color.WHITE,anchor:Vector2=Vector2(.5,.5)):
		if paired and key.begins_with("tale"):sources.append([key,index])
		super.picture(r,key,index,cols,rows,fit,pad,tint,anchor)

func reset_counter():
	p.screen="run"
	p.modal=""
	p._modal_stack.clear()
	p._motion=false
	p._until=0.
	p.overlay_page=0
	p.overlay_index=-1
	p.crew=0
	p.v.start(0,1,7742)
	p.v.d.map_id=p.v.info().options[0].map_id
	p.v.d.deck=STOCK.duplicate()
	move(Vector2(3,3))

func gallery():
	reset_counter()
	p.v._card_page(1)
	await frame("reward")
	var reward=p.v.info()
	var paper=[]
	var actions=[]
	for target in p.hits:
		if target[1]=="card_detail":paper.append(target[0])
		elif target[1]=="choose" and target[2] in range(3):actions.append(target[0])
	check(paper.size()==3 and paper[0].position.y==paper[1].position.y and paper[1].position.y==paper[2].position.y,"unaligned offers")
	check(actions.size()==3,"missing acceptance buttons")
	for i in mini(paper.size(),actions.size()):
		check(paper[i].size==paper[0].size and actions[i].position.y==actions[0].position.y,"unequal columns")
		check(paper[i].get_center().x==actions[i].get_center().x and paper[i].end.y<actions[i].position.y,"offer and button mismatched")
		for zone in [paper[i],actions[i]]:
			var inner=zone.grow(-3.)
			for corner in [inner.position,inner.end,Vector2(inner.position.x,inner.end.y),Vector2(inner.end.x,inner.position.y)]:
				var top=p.at(p.offset+corner*p.zoom)
				check(top and top[2]==i and top[1]==("choose" if zone==actions[i] else "card_detail"),"bad reward hitbox")
	for j in 3:
		var item=reward.options[j]
		if p.cards.terms.scan(item.desc).is_empty():continue
		var mark=p.cards.terms._rows.filter(func(row):return row[0]==item.card)[0]
		move((mark[1].position+mark[2].get_center())*p.zoom+p.offset)
		await frame("reward_hover")
		check(p.cards.terms.last_terms==[mark[3]],"reward word missed")
		for card in paper:check(not card.intersects(p.cards.terms.last_box),"notes covered another offer")
		break
	var offer_snapshot=p.v.save_data()
	for i in 3:
		click("card_detail",i,i==2)
		await frame()
		check(p.modal=="card" and p.cat_item==reward.options[i].card,"wrong reward detail")
		key(KEY_ESCAPE)
		await frame()
		check(p.v.save_data()==offer_snapshot,"opening a reward accepted it")
	reset_counter()
	p.v._relic_page("chest")
	await frame("relic")
	for item in p.v.info().options:
		if item.has("relic"):check(p.words.has(p.book.relic(item.relic).rarity),"missing keepsake rank")
	reset_counter()
	p.v._make_shop()
	await frame("shop")
	for kind in ["upgrade","erase"]:
		reset_counter()
		p.v._camp()
		p.v._deck_page(kind,"camp")
		await frame(kind+"_open")
		click("inspect",7)
		await frame(kind)
		check(p.overlay_index==7,"wrong card selected")
		click("card_detail",7)
		await frame(kind+"_detail")
		key(KEY_ESCAPE)
		await frame()
		check(p.overlay_index==7 and p.modal=="","detail lost selection")
		check(p.v.d.deck==STOCK,"inspection altered a copy")
	reset_counter()
	p.v.d.deck[0]="0_50"
	p.v._camp()
	p.v._deck_page("upgrade","camp")
	await frame()
	click("inspect",0)
	await frame("upgrade_multi")
	check(not p.ink_run.is_valid(),"ink leaked to the shop label")

func archive_cards():
	reset_counter()
	p.v._camp()
	await frame()
	click("deck")
	await frame()
	check(p.modal=="deck" and pos("my_card",2).x>0,"deck not open")
	var terms=p.cards.terms
	var line=terms._rows.filter(func(row):return row[0]=="0_02")[0]
	move((line[1].position+line[2].get_center())*p.zoom+p.offset)
	await frame("deck_hover")
	check(terms.last_terms==[line[3]] and not terms.last_box.intersects(line[1]),"deck masked its own term")
	click("my_card",2,true)
	await frame("deck_detail")
	check(p.modal=="card" and p.cat_item=="0_02" and terms.last_terms.size()>=2,"touch comparison missing notes")
	key(KEY_ESCAPE)
	await frame()
	check(p.modal=="deck","lost deck under detail")
	key(KEY_ESCAPE)
	await frame()
	p.screen="archive"
	p.cat_tab=0
	p.cat_page=8
	p.cat_hero=0
	p.cat_rank=-1
	move(Vector2(2,2))
	await frame("locked")
	for i in [52,53]:
		check(pos("catalog_card",i).x<0,"unopened card clickable")
		var code="0_%02d"%i
		check(not p.words.has(p.book.card(code).name) and not terms._rows.any(func(row):return row[0]==code),"unopened keywords leaked")
	check(pos("catalog_card",50).x>0,"open catalogue card missing")
	click("catalog_card",50)
	await frame("catalog_detail")
	check(p.modal=="card" and p.cat_item=="0_50","catalogue did not open card")
	key(KEY_ESCAPE)
	await frame()
	check(p.cat_page==8 and p.modal=="","catalogue lost its leaf")

func wheel(direction:int):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_WHEEL_DOWN if direction>0 else MOUSE_BUTTON_WHEEL_UP
	e.position=Vector2(305,315)*p.zoom+p.offset
	e.pressed=true
	vp.push_input(e,true)
	e.pressed=false
	vp.push_input(e,true)

func checkout(kind:String):
	spot=kind
	reset_counter()
	var routes=p.v.info().options
	check(routes.size()==1 and routes[0].arg==p.v.d.map_id,"one assigned sea for checkout")
	check(p.v.act(routes[0].action,routes[0].arg),"missing chart for checkout round trip")
	# Keep the same second leaf while filtering an upgraded copy from leaf one.
	p.v.d.deck.insert(0,"0_07+")
	p.v._make_shop()
	p.v.d.stock[2].kind=kind
	p.v._shop_page()
	var before=p.v.save_data()
	var fee=before.stock[2].price
	await frame()
	click("choose",2)
	await frame()
	check(p.v.d.stage=="deckpick" and p.overlay_index<0,"checkout did not open")
	var snapshot=p.v.save_data()
	var restored=p.v.get_script().new()
	var valid=restored.load_data(JSON.parse_string(JSON.stringify(snapshot,"",false,true)))
	check(valid,"deckpick save would not reopen")
	if valid:
		check(p._resume_world({"voyage":restored,"fight":p.fight,"seconds":21.}),"cannot restore deckpick")
		await frame()
		check(p.overlay_index==-1 and p.v.save_data()==snapshot and pos("choose",0).x<0,"reopening confirmed a preview")
	key(KEY_ENTER)
	await frame()
	check(p.v.save_data()==snapshot and pos("choose",0).x<0,"preview accepted without a choice")
	key(KEY_0)
	await frame()
	check(p.overlay_index==9,"zero did not select slot ten")
	wheel(1)
	await frame()
	check(p.overlay_page==1 and p.overlay_index<0 and pos("choose",9).x<0,"page kept stale selection")
	key(KEY_9)
	await frame()
	check(p.overlay_index<0,"number picked beyond last leaf")
	key(KEY_LEFT)
	await frame()
	check(p.overlay_page==0,"left key did not turn the leaf")
	key(KEY_RIGHT)
	await frame()
	var expect=10 if kind=="upgrade" else 11
	click("inspect",expect,true)
	await frame(kind+"_parcel")
	check(p.overlay_index==expect and p.v.save_data()==snapshot,"inspection changed state")
	key(KEY_I)
	await frame()
	check(p.modal=="card" and p.cat_item=="0_47","detail opened another card")
	key(KEY_ESCAPE)
	await frame()
	check(p.overlay_page==1 and p.overlay_index==expect,"detail closed on another leaf")
	key(KEY_ESCAPE)
	await frame()
	check(p.overlay_index<0 and p.v.save_data()==snapshot,"cancel selection charged a fee")
	key(KEY_ESCAPE)
	await frame()
	check(p.v.save_data()==before,"leaving the desk changed the shop")
	click("choose",2)
	await frame()
	click("overlay_page",1,true)
	await frame()
	click("inspect",expect,true)
	await frame()
	click("inspect",expect,true)
	await frame()
	check(p.v.save_data()==snapshot and p.overlay_index<0,"double tap committed a card")
	click("inspect",expect,true)
	await frame()
	if kind=="upgrade":key(KEY_ENTER)
	else:click("choose",expect,true)
	await frame()
	var deck=before.deck.duplicate()
	if kind=="upgrade":deck[11]="0_47+"
	else:deck.remove_at(11)
	check(p.v.d.deck==deck and p.v.d.gold==before.gold-fee,"wrong card or charge")
	check(p.v.d.stage=="choice" and p.v.d.stock[2].sold,"purchase not recorded")

func look_at_hand():
	for h in 4:
		await setup(h,11)
		p._motion=h in [0,2]
		p.board.skip_intro(p.t)
		# 值夜只剩盾与抽牌。仍在最右一张用钟伯的星牌核对术语。
		if h==1:p.fight.s.hand[9]="1_12+"
		var terms=p.cards.terms
		var before=p.fight.save_data().duplicate(true)
		await frame()
		var index=9 if h%2 else 0
		var id=p.fight.s.hand[index]
		var seat=pos("hand",index)
		move(seat)
		await frame()
		var hits=terms._rows.filter(func(row):return row[0]==id and row[1]==p.board.lift_rect)
		check(not hits.is_empty(),"no printed keyword on "+id)
		if not hits.is_empty():
			var word=hits[0]
			var center=(word[1].position+word[2].get_center())*p.zoom+p.offset
			move(center)
			await frame("hover_"+str(h))
			check(terms.last_terms==[word[3]],"mouse missed "+id+" "+str(terms.last_terms))
			button(center,true)
			button(center,false)
			await frame()
			check(p.selected==index,"word click picked a neighbour")
			var under=(center-p.offset)/p.zoom
			var overlaps_next=p.hits.any(func(hot):return hot[1]=="hand" and hot[2]!=index and hot[0].has_point(under))
			if overlaps_next:
				button(center,true)
				button(center,false)
				await frame()
				check(p.selected==index and p.fight.save_data()==before,"reading an overlapping term twice spent a card")
			var adjacent=1 if index==0 else 8
			# The middle of a seat can be under the raised keyword.
			# Move to the next card's exposed picture as a player would.
			var neighbour=pos("hand",adjacent)
			if p.board.lift_rect.has_point((neighbour-p.offset)/p.zoom):
				var edge=p.board.lift_rect.end.x+10 if adjacent>index else p.board.lift_rect.position.x-10
				neighbour.x=p.offset.x+edge*p.zoom
			move(neighbour)
			await frame("",.07)
			check(p.board.lift_index==adjacent,"hover remained on the former word")
			var target=p.at(neighbour)
			check(target and target[1]=="hand" and target[2]==adjacent,"visible neighbour unreachable")
			button(neighbour,true)
			button(neighbour,false)
			await frame()
			check(p.selected==adjacent and p.fight.save_data()==before,"neighbour click spent a card")
			key(KEY_ESCAPE)
			await frame()
		move(Vector2(3,3))
		await frame()
		check(terms.last_terms.is_empty(),"stale hover "+id)
		key(KEY_0 if index==9 else KEY_1)
		await frame("picked_"+str(h))
		check(terms.last_terms==terms.words(p.book.card(id)),"keyboard lost notes "+id)
		check(not p.board.lift_rect.intersects(terms.last_box) and Rect2(0,0,p.w,p.h).encloses(terms.last_box),"notes crossed paper or edge")
		key(KEY_ESCAPE)
		await frame()
		click("hand",index,true)
		await frame()
		check(p.selected==index and terms.last_box.has_area(),"tap did not show notes")
		button(seat,true,true)
		await frame("held_"+str(h),.41)
		check(p._reading_card and terms.last_box.has_area(),"hold did not show notes")
		var headings=p.texts.filter(func(row):return row[0] in terms.last_terms and terms.last_box.encloses(row[1]) and row[2]==24)
		check(headings.size()==terms.last_terms.size(),"duplicate or missing hold popup")
		move(Vector2(670,391)*p.zoom+p.offset,true)
		await frame("",.08)
		check(p.lifting and not terms.last_box.has_area(),"notes followed the dragged card")
		move(seat,true)
		button(seat,false,true)
		await frame()
		check(p.fight.save_data()==before and p.selected==index,"inspection spent a card")
		check(not p.ink_run.is_valid(),"ink leaked past card body")
		if h==0:
			key(KEY_2)
			await frame()
			check(pos("mail").x<0 and pos("confirm_mail").x<0,"retired controls exposed")
			key(KEY_ESCAPE)
			await frame()
			check(p.fight.save_data()==before and not p.fight.s.has("sent"),"review changed combat")
		if h==2:
			key(KEY_2)
			await frame()
			key(KEY_ENTER)
			await frame("power_flight",.07)
			check(not p.board.sheets._out.is_empty() and not terms.last_box.has_area(),"flying power kept a popup")
			await frame()
			check(p.board.sheets._out.is_empty() and p.fight.view().powers.size()==1,"power did not settle")
			move(pos("hand",2))
			await frame()
			check(p.board.lift_index==2,"new hand lost its pointer")

func all_prints():
	var terms=p.cards.terms
	var count=0
	var crowded=""
	var tallest=0.
	var widest=0.
	var most=0
	for h in 4:
		for base in p.book.collection_ids(h)+[p.book.thread_card(h,0),p.book.thread_card(h,1),p.book.thread_card(h,2),p.book.thread_card(h,3)]:
			var keys_both=terms.words(p.book.card(base))
			var upgraded=terms.words(p.book.card(base+"+"))
			for word in upgraded:
				if word not in keys_both:keys_both.append(word)
			var combined=terms._heights(p,keys_both,435.).reduce(func(a,b):return a+b,18.)
			check(combined<=522.,"both editions exceed the comparison column "+base+" "+str([keys_both,combined]))
			for suffix in ["","+"]:
				var card=p.book.card(base+suffix)
				var keys=terms.words(card)
				var height=terms._heights(p,keys,435.).reduce(func(a,b):return a+b,18.)
				check(height<=522.,"too many definitions "+card.name+" "+str(keys))
				if height>tallest:
					tallest=height
					crowded=card.id
				most=maxi(most,keys.size())
				check(not ("下轮" in keys and ("留到轮末" in keys or "下轮收回本牌" in keys)),"redundant timing "+card.id)
				for left in [229.,707.,1185.]:
					var paper=Rect2(left,587,186,249)
					var box=terms._popup_rect(p,keys,paper,true)
					widest=maxf(widest,box.size.x)
					check(box.position.y>=156. and box.end.y<=548. and not box.intersects(paper),"hand popup "+card.id+" "+str(box))
					var hold=Rect2(clampf(paper.get_center().x-136.71,22.,1304.58),223.97,273.42,366.03)
					var note=terms._popup_rect(p,keys,hold,false)
					check(Rect2(16,86,1568,798).encloses(note) and not note.intersects(hold),"hold popup "+card.id)
				check(keys.size()>0 and not keys.has(""),"empty notes "+card.name)
				for c in card.name+card.text:
					if c.unicode_at(0)>127 and not p.font.has_char(c.unicode_at(0)):p.missing[c]=1
				for word in keys:
					check(terms._label_width(p,keys)>p._width(word,24),"compressed label "+word)
					for c in word+terms.TERMS[word]:
						if c.unicode_at(0)>127 and not p.font.has_char(c.unicode_at(0)):p.missing[c]=1
				count+=1
	check(count==608,"incomplete face coverage")
	print(prefix," notes ",count,", printed ",p.print_type,", most ",most,", tallest ",crowded," ",tallest," / 522, hand width ",widest)

func upgrade_notes():
	for pair in [[1,"舱","1_54"],[3,"穿盾","3_00"]]:
		var hero=pair[0]
		var word=pair[1]
		var base=pair[2]
		reset_counter()
		p.crew=hero
		p.v.start(hero,1,3181)
		p.v.d.map_id=0
		p.v.d.deck=[base,base+"+"]+p.book.starter(hero)
		p.v._camp()
		await frame()
		click("deck")
		await frame()
		click("my_card",0,true)
		await frame()
		var terms=p.cards.terms
		var keys=terms.words(p.book.card(base))
		check(word not in keys and word in terms.words(p.book.card(base+"+")),"upgrade-only word "+base)
		check(terms.last_terms==keys+[word],"touch comparison missed or repeated a definition "+base)
		_headings(terms)
		var found=terms._rows.filter(func(mark):return mark[0]==base+"+" and mark[3]==word)
		check(found.size()==1,"missing highlight on the right print "+base)
		if found.size()==1:
			move((found[0][1].position+found[0][2].get_center())*p.zoom+p.offset)
			await frame()
			check(terms.last_terms==[word],"could not isolate upgrade definition "+word)
		key(KEY_ESCAPE)
		key(KEY_ESCAPE)
		await frame()

func check_editions(base:String,templates:Dictionary):
	var a=p.book.card(base).text
	var b=p.book.card(base+"+").text
	for paper in [Vector2(244,342),Vector2(365,514)]:
		var model=templates[[paper,maxi(a.length(),b.length())<12]]
		var field=model[0]
		field.size.x=floorf(field.size.x*.5+.001)*2
		var pair=p.cards._paired_copy(p,a,b,field,model[1])
		check(pair[0][1]==pair[1][1] and pair[0][1]>=13,"upgrade type changed "+base)
		for i in 2:
			var copy=a if i==0 else b
			var px=pair[i][1]
			var rows=pair[i][0]
			check("".join(rows)==copy and rows.size()<=pair[i][2],"incomplete upgrade "+base)
			check(px*(1.+(pair[i][2]-1)*(1.12 if pair[i][2]>=5 else 1.18))<=field.size.y+.01,"comparison too tall "+base)
			var cursor=0
			for row in rows:
				cursor+=row.length()
				check(p._width(row,px)<=field.size.x+.01,"comparison too wide "+base)
				for span in p.cards.terms.scan(copy):
					check(cursor<=span[0] or cursor>=span[1],"split comparison word "+base+" "+span[2])
		if base=="1_20":
			check(pair[0][0].slice(1)==pair[1][0].slice(1,pair[0][0].size()),"matching repair costs moved")

func all_bodies():
	var sample=ChangedFaces.new()
	sample.probe=true
	vp.add_child(sample)
	sample.size=vp.size
	sample.set_typeface(p.print_type)
	sample.queue_redraw()
	await frame()
	var templates=sample.cards.templates
	sample.queue_free()
	await process_frame
	check(templates.size()==2*PAPERS.size(),"incomplete paper capture")
	if templates.size()!=2*PAPERS.size():return
	var measured=0
	var cuts=[]
	var over=[]
	var minimum=100
	var sample_min=100
	var stray=[]
	for h in 4:
		for base in p.book.collection_ids(h)+[p.book.thread_card(h,0),p.book.thread_card(h,1),p.book.thread_card(h,2),p.book.thread_card(h,3)]:
			check_editions(base,templates)
			for suffix in ["","+"]:
				var card=p.book.card(base+suffix)
				var raw=card.text
				var spans=p.cards.terms.scan(raw)
				for paper in PAPERS:
					var model=templates[[paper,raw.length()<12]]
					var field=model[0]
					field.size.x=maxf(4.,floorf(field.size.x*.5+.001)*2)
					var result=p.cards._fit_copy(p,raw,field,model[1])
					var size=result[1]
					var rows=result[0]
					measured+=1
					minimum=mini(minimum,size)
					if size<13 or (paper==PAPERS[0] and size<14):
						print("Small card text ",card.id," ",paper," ",size," ",rows)
					if paper==PAPERS[0]:sample_min=mini(sample_min,size)
					check("".join(rows)==raw and size>=5,"lost print "+card.id+" "+str(paper))
					var offset=0
					for line in rows:
						offset+=line.length()
						if p._width(line,size)>field.size.x+.01:over.append([card.id,line,size,field.size.x])
						if offset<raw.length() and line[-1].is_valid_int() and raw[offset] in "0123456789烬棘戳段封伤盾层次轮张点倍筹铃墨锋羽星梦舱能血力颗攻":
							stray.append([card.id,line,raw[offset]])
						if offset<raw.length() and raw.substr(offset-1,2) in ["伤害","否则","明牌","获得","从抽","每费"]:
							cuts.append([card.id,raw.substr(offset-1,2),rows])
						for span in spans:
							if span[0]<offset and offset<span[1]:cuts.append([card.id,span[2],rows])
		await process_frame
	print("Body layouts ",measured,", min ",minimum,", hand min ",sample_min,", overflow ",over.size()," ",over.slice(0,3),", units ",stray.size()," ",stray.slice(0,4),", split terms ",cuts.size()," ",cuts.slice(0,3))
	check(measured==608*PAPERS.size() and over.is_empty() and stray.is_empty() and cuts.is_empty(),"body audit")
	check(minimum>=13 and sample_min>=14,"paper type size regressed")

func _headings(terms):
	var labels=p.texts.filter(func(row):return row[0] in terms.last_terms and terms.last_box.encloses(row[1]) and row[2]==24)
	check(labels.size()==terms.last_terms.size(),"duplicate, tiny or missing headings "+str(terms.last_terms))
	for line in labels:
		check(line[1].size.x>=p.brush_font.get_string_size(line[0],HORIZONTAL_ALIGNMENT_LEFT,-1,24).x,"compressed label "+line[0])

func crowded_hand():
	# This fixture varies one seat in an existing ten-card test hand.
	# It only inspects paper, never plays a card or modifies a profile.
	for item in [[3,0,"3_36","响铃"],[1,9,"1_30+","下轮收回本牌"],[2,4,"2_06+","留到轮末"]]:
		var seat=item[1]
		var id=item[2]
		var focus=item[3]
		await setup(item[0],11)
		p._motion=false
		p.board.skip_intro(p.t)
		p.fight.s.hand[seat]=id
		p.fight._previews.clear()
		var state=p.fight.save_data()
		var terms=p.cards.terms
		move(Vector2(6,6))
		await frame()
		key(KEY_0 if seat==9 else KEY_1+seat)
		await frame("terms_"+id)
		var face=p.board.lift_rect
		check(p.selected==seat and face.size==PAPERS[0] and p.fight.s.hand.size()==10,"ten cards, selected "+id)
		check(terms.last_terms==terms.words(p.book.card(id)) and focus in terms.last_terms,"missing terms "+id)
		check(terms.last_box.position.y>=156. and terms.last_box.end.y<=548. and not face.intersects(terms.last_box),"notes overlap "+id)
		_headings(terms)
		var row=terms._rows.filter(func(mark):return mark[0]==id and mark[1].is_equal_approx(face) and mark[3]==focus)
		check(row.size()==1,"broken phrase "+focus)
		if row.size()==1:
			move((face.position+row[0][2].get_center())*p.zoom+p.offset)
			await frame()
			check(terms.last_terms==[focus],"cannot focus "+focus)
			_headings(terms)
		key(KEY_ESCAPE)
		move(Vector2(7,7))
		await frame()
		var finger=pos("hand",seat)
		button(finger,true,true)
		await frame("held_return" if id=="1_30+" else "",.42)
		check(p._reading_card and terms.last_terms==terms.words(p.book.card(id)),"long press "+id)
		_headings(terms)
		button(finger,false,true)
		await frame()
		check(state==p.fight.s and not p._reading_card,"inspection changed combat "+id)

func revised_faces():
	var sheet=ChangedFaces.new()
	var revisions=[]
	for h in 4:
		for id in p.book.collection_ids(h):
			var raw=p.book.card(id).text
			if not ["收回刃牌","折返","压舱","卸下","留手","照抄","置顶","响铃","筹"].any(func(key):return key in raw):continue
			revisions.append_array([id,id+"+"])
	check(not revisions.is_empty(),"no changed cards")
	vp.add_child(sheet)
	sheet.size=vp.size
	for i in range(0,revisions.size(),24):
		sheet.ids=revisions.slice(i,i+24)
		sheet.queue_redraw()
		await frame("changes_"+str(i))
	check(sheet.cards.spills==0 and sheet.cards.bodies>=revisions.size(),"missing changed body")
	check(sheet.clipped.is_empty(),"new wording exceeded printed width "+str(sheet.clipped))
	print(prefix," changed faces ",revisions.size()," minimum ",sheet.minimum)
	sheet.queue_free()
	await process_frame

func same_crop(first:PackedByteArray,second:PackedByteArray)->bool:
	if first==second:return true
	if first.size()!=second.size():return false
	# The two regions are exactly 234 screen pixels apart. Fractional UVs
	# can still round a filtered colour up or down by one 8-bit step.
	for i in first.size():
		if absi(first[i]-second[i])>1:return false
	return true

func inspect_page(atlas:String,raw:bool):
	if atlas.length()!=6 or not atlas.begins_with("tale") or atlas[4] not in "0123" or atlas[5] not in "01234":
		check(false,"unknown card sheet "+atlas)
		return
	var hero=int(atlas[4])
	var first=int(atlas[5])*16
	var sample=ChangedFaces.new()
	sample.paired=true
	prefix=("source_" if raw else "imported_")+atlas
	vp.size=Vector2i(1920,1080)
	p.size=vp.size
	vp.add_child(sample)
	sample.size=vp.size
	if raw:
		var image=Image.load_from_file(ProjectSettings.globalize_path("res://assets/art/"+atlas+".webp"))
		if not image or image.is_empty():
			check(false,"unreadable source "+atlas)
			sample.queue_free()
			return
		image.generate_mipmaps()
		sample.textures[atlas]=ImageTexture.create_from_image(image)
	var ids=sample.book.collection_ids(hero)
	var seen=[]
	for start in range(first,mini(first+16,ids.size()),8):
		sample.ids=ids.slice(start,start+8)
		for large in [false,true]:
			sample.large=large
			sample.queue_redraw()
			await frame("%02d"%start+("_large" if large else ""))
			var stride=1 if large else 4
			check(sample.sources.size()==sample.ids.size()*stride and sample.textures.get(atlas)!=null,"missing card art "+atlas)
			for j in sample.sources.size():
				check(sample.sources[j]==[atlas,start-first+floori(float(j)/stride)],"neighbouring card sampled "+str(sample.sources[j]))
			if large:continue
			# Measure the same patch away from the title, stamp and rank trim.
			var img=vp.get_texture().get_image()
			for j in sample.ids.size():
				var a=Vector2i(((sample.page_origin(j)+Vector2(56,29))*sample.zoom).round())
				var b=a+Vector2i(roundi(195*sample.zoom),0)
				var patch=img.get_region(Rect2i(a,Vector2i(88,57))).get_data()
				check(same_crop(patch,img.get_region(Rect2i(b,Vector2i(88,57))).get_data()),"upgrade changed art "+sample.ids[j])
				check(not seen.has(hash(patch)),"duplicate art "+sample.ids[j])
				seen.append(hash(patch))
	check(sample.cards.spills==0,"card words changed")
	sample.queue_free()
	await process_frame

func _cases():
	var args=OS.get_cmdline_user_args()
	for option in ["--source-page","--imported-page"]:
		var i=args.find(option)
		if i<0:continue
		if i+1==args.size():
			check(false,"missing sheet name")
			return
		for atlas in args[i+1].split(","):await inspect_page(atlas,option=="--source-page")
		return
	if "--swords" in OS.get_cmdline_user_args():
		var sample=ChangedFaces.new()
		sample.swords=true
		vp.add_child(sample)
		for extent in [Vector2i(1920,1080),Vector2i(2560,1440)]:
			prefix=str(extent.y)
			vp.size=extent
			p.size=vp.size
			sample.size=vp.size
			sample.queue_redraw()
			await frame("swords")
			check(sample.cards.spills==0 and sample.cards.bodies>=8,"sword print incomplete")
		return
	p.cards=PrintCheck.new()
	var audit="--audit" in args
	var notes="--notes" in args
	var desk_only="--checkout" in args
	for extent in [Vector2i(1920,1080),Vector2i(2560,1440)]:
		prefix=str(extent.y)
		vp.size=extent
		p.size=vp.size
		await process_frame
		if desk_only:
			await gallery()
			for kind in ["upgrade","erase"]:await checkout(kind)
			continue
		for printed in [false,true]:
			p.set_typeface(printed)
			all_prints()
			# A card uses one set of 1600 x 900 source lines at both scales.
			if extent.y==1080:await all_bodies()
		p.set_typeface(extent.y==1440)
		await upgrade_notes()
		if audit:continue
		await crowded_hand()
		p.set_typeface(false)
		if notes:continue
		await revised_faces()
		await gallery()
		await archive_cards()
		for kind in ["upgrade","erase"]:await checkout(kind)
		await look_at_hand()
	if not audit:check(p.cards.bodies>0 and p.cards.spills==0,"ink callback escaped or altered the body lines")
