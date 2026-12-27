extends "res://tests/card_read_review.gd"
## Uses the imported sheet, real paper renderer and keyboard selection.
## The four columns are the four possible rewards, never a player's deck.
const Story=preload("res://scripts/thread_cards.gd")

class Imprints extends PrintCheck:
	var costs=[]
	var suits=[]
	func _cost(p,center:Vector2,radius:float,cost:int,hero:int)->void:
		costs.append([hero,cost])
		super._cost(p,center,radius,cost,hero)
	func stamp(p,center:Vector2,r:float,suit:int)->void:
		suits.append(suit)
		super.stamp(p,center,r,suit)

class Proof extends ChangedFaces:
	func _draw():
		begin_canvas()
		texts.clear()
		sources.clear()
		cards.costs.clear()
		cards.suits.clear()
		for col in ids.size():
			for row in 2:
				var face=Rect2(55+400*col,22+435*row,290,408)
				cards.paint(self,ids[col]+("+" if row else ""),face)
	func picture(r:Rect2,key:String,index:int=0,cols:int=1,rows:int=1,fit=false,pad:float=0,tint:Color=Color.WHITE,anchor:Vector2=Vector2(.5,.5)):
		if key=="threads":sources.append([index,cols,rows])
		super.picture(r,key,index,cols,rows,fit,pad,tint,anchor)

func typography():
	var probe=ChangedFaces.new()
	probe.probe=true
	vp.add_child(probe)
	probe.size=vp.size
	probe.set_typeface(p.print_type)
	await frame()
	var models=probe.cards.templates
	probe.queue_free()
	await process_frame
	if not check_models(models):return
	var notes=p.cards.terms
	var minimum=100
	var measured=0
	for h in 4:
		for col in 4:
			for suffix in ["","+"]:
				var id=p.book.thread_card(h,col)+suffix
				var card=p.book.card(id)
				var terms=notes.words(card)
				for c in card.name+card.text:
					if c.unicode_at(0)>127 and not p.font.has_char(c.unicode_at(0)):p.missing[c]=1
				for x in [229.,707.,1185.]:
					var face=Rect2(x,587,186,249)
					var box=notes._popup_rect(p,terms,face,true)
					check(box.position.y>=156. and box.end.y<=548. and not face.intersects(box),"hand notes "+id)
				for paper in PAPERS:
					var model=models[[paper,card.text.length()<12]]
					var field=model[0]
					field.size.x=maxf(4.,floorf(field.size.x*.5+.001)*2)
					var copy=p.cards._fit_copy(p,card.text,field,model[1])
					var size=copy[1]
					minimum=mini(minimum,size)
					check(size>=(14 if paper==PAPERS[0] else 13) and "".join(copy[0])==card.text,"type size or omitted words "+id)
					var offset=0
					for line in copy[0]:
						offset+=line.length()
						check(p._width(line,size)<=field.size.x+.01,"line exceeds paper "+id+" "+line)
						for span in notes.scan(card.text):
							check(offset<=span[0] or offset>=span[1],"split term "+id+" "+span[2])
						if offset<card.text.length() and line[-1].is_valid_int():
							check(card.text[offset] not in "0123456789烬棘戳段封伤盾层次轮张点倍筹铃墨锋羽星梦舱能血力颗攻","split unit "+id)
					measured+=1
	check(measured==32*PAPERS.size(),"layout count")
	print("Thread layouts ",measured," minimum ",minimum," printed ",p.print_type)

func check_models(models:Dictionary)->bool:
	var ok=models.size()==2*PAPERS.size()
	check(ok,"missing paper fields")
	return ok

func atlas_proofs():
	var sheet=Proof.new()
	sheet.cards=Imprints.new()
	vp.add_child(sheet)
	sheet.size=vp.size
	sheet.set_typeface(p.print_type)
	var seen=[]
	for hero in 4:
		sheet.ids=[]
		for col in 4:sheet.ids.append(p.book.thread_card(hero,col))
		sheet.queue_redraw()
		await frame("sheets_"+str(hero))
		check(sheet.sources.size()==8,"missing card window")
		check(sheet.cards.costs.size()==8 and sheet.cards.suits.size()==8,"missing cost or seal")
		for j in mini(sheet.cards.costs.size(),sheet.cards.suits.size()):
			var col=floori(j/2.)
			var expected=[2,1,0,0 if hero==0 else 1]
			check(sheet.cards.costs[j]==[hero,0 if hero==3 and col==3 else 1],"wrong fee "+str([hero,j]))
			check(sheet.cards.suits[j]==expected[col],"wrong colour "+str([hero,j]))
		for j in sheet.sources.size():
			check(sheet.sources[j]==[hero*4+floori(j/2.),4,4],"wrong source cell "+str(sheet.sources[j]))
		var img=vp.get_texture().get_image()
		for col in 4:
			var pos_a=Vector2i((Vector2(135+400*col,66)*sheet.zoom).round())
			var pos_b=pos_a+Vector2i(0,roundi(435*sheet.zoom))
			var crop=Vector2i(140,86)
			var first=img.get_region(Rect2i(pos_a,crop)).get_data()
			check(same_crop(first,img.get_region(Rect2i(pos_b,crop)).get_data()),"upgrade changed art "+sheet.ids[col])
			check(hash(first) not in seen,"duplicate illustration "+sheet.ids[col])
			seen.append(hash(first))
	check(sheet.cards.bodies>=32 and sheet.cards.spills==0 and sheet.clipped.is_empty(),"print mismatch")
	sheet.queue_free()
	await process_frame

func selected():
	for h in 4:
		await setup(h,11)
		p._motion=false
		p.board.skip_intro(p.t)
		var seat=[0,9,4,9][h]
		var id=p.book.thread_card(h,h)+("+" if h%2 else "")
		p.fight.s.hand[seat]=id
		p.fight._previews.clear()
		await frame()
		key(KEY_0 if seat==9 else KEY_1+seat)
		await frame("held_"+id)
		var terms=p.cards.terms
		check(p.selected==seat and p.fight.s.hand.size()==10,"ten cards "+id)
		check(terms.last_terms==terms.words(p.book.card(id)),"notes "+id)
		check(not terms.last_box.intersects(p.board.lift_rect),"obscured hand "+id)
		_headings(terms)
		key(KEY_ESCAPE)
		await frame()

func _cases():
	for printed in [false,true]:
		prefix="1440" if printed else "1080"
		vp.size=Vector2i(2560,1440) if printed else Vector2i(1920,1080)
		p.size=vp.size
		p.set_typeface(printed)
		await process_frame
		await typography()
		if "--type-only" in OS.get_cmdline_user_args():continue
		if not ResourceLoader.exists("res://assets/art/"+Story.SHEET+".webp"):
			check(false,"missing imported story art")
			return
		await atlas_proofs()
		await selected()
