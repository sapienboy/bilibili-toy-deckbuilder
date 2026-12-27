extends "res://tests/interaction_review.gd"
## Desktop controls, 1080p and 1440p. The hand and supporting draws are
## arranged to include identical cards. Enemy orders, turns, postmark sets,
## costs, mail and removal go through the normal fight and viewport input.
const Board=preload("res://scripts/battle_view.gd")
const Marks=preload("res://scripts/encounter_marks.gd")
const FAN=["0_01","0_03","0_03","0_02","0_46","0_01","0_02","0_00","0_00","0_01"]
const SIZES=[Vector2i(1920,1080),Vector2i(2560,1440)]

class MarkProbe extends "res://scripts/hazard_view.gd":
	var hide=false
	var window=Rect2()
	var plane=Transform2D.IDENTITY
	func mark(canvas,area:Rect2,locked:bool,burning:int,motion:Dictionary={}):
		window=area
		plane=canvas.ink_plane
		if not hide:super.mark(canvas,area,locked,burning,motion)

func inspect_edges(label:String):
	# Same camera, paper, instant and type, with just the local mark hidden.
	var ink=p.cards.hazards
	var point=pos("hand",1)
	var before=p.fight.save_data()
	move(point)
	await frame("",.32)
	button(point,true)
	move(point+Vector2(0,-129)*p.zoom)
	move(Vector2(823,433)*p.zoom+p.offset)
	await frame(label+"_drag",.12)
	check(p.lifting and p.scrub_index==1,"wrong raised card")
	move(point)
	button(point,false)
	move(Vector2(1,1))
	await frame(label+"_returned",.32)
	check(not p.lifting and before==p.fight.save_data(),"cancel changed a marked hand")
	p._motion=false
	await frame()
	move(point)
	await frame(label+"_quiet",.35)
	var image=vp.get_texture().get_image()
	var safe=ink.window.grow(1.1)
	var region=Rect2i((ink.plane*ink.window).grow(47))
	var inverse=ink.plane.affine_inverse()
	ink.hide=true
	await frame("",0.)
	var baseline=vp.get_texture().get_image()
	var count=0
	var escaped=0
	for y in range(region.position.y,region.end.y):
		for x in range(region.position.x,region.end.x):
			var diff=baseline.get_pixel(x,y)-image.get_pixel(x,y)
			if maxf(absf(diff.r),maxf(absf(diff.g),absf(diff.b)))<.05:continue
			count+=1
			if not safe.has_point(inverse*Vector2(x+.5,y+.5)):escaped+=1
	check(count>500 and escaped==0,"mark outside illustration "+str([count,escaped]))
	ink.hide=false
	p._motion=true
	move(Vector2(1,1))
	await frame()

func deal(enemy:int,animate:bool=true):
	await setup(0,3)
	var d=p.v.d
	d.floor=3
	d.chapter=3 if enemy==28 else 1
	d.map_id=5 if enemy==28 else 0
	d.page={"kind":"battle","battle_seed":1719,"enemy":enemy,"elite":false}
	p.fight.start(d,enemy,false,1719)
	p.board=Board.new()
	var s=p.fight.s
	s.hand=FAN.duplicate()
	s.draw=FAN.duplicate()
	s.draw.reverse()
	s.erase("kindled")
	Marks.marked(s,p.book)
	p.fight._previews.clear()
	p._motion=false
	move(Vector2(3,2))
	await frame()
	p._motion=animate
	await frame()
	spot="enemy "+str(enemy)
	check(s.get("hazards",false),"fixture missing active orders")

func action(i:int):
	click("hand",i)
	await frame("",.24)
	if not check_slot(i):return
	click("play")
	move(Vector2(2,3))
	await frame("",.01)

func check_slot(i:int)->bool:
	check(p.selected==i,"wrong physical card "+str(i))
	return p.selected==i

func warning(kind:String)->bool:
	var hazard=p.fight.view().get("threat",{})
	return hazard.get("kind","")==kind and hazard.get("pending",false)

func ready(kind:String)->bool:
	for j in 3:
		if warning(kind):break
		click("end")
		await frame("",.02)
		await frame("",1.3)
	check(warning(kind),"no "+kind+" warning")
	if not warning(kind):return false
	var s=p.fight.s
	s.draw=FAN.duplicate()+["0_02","0_01","0_00"]
	s.draw.reverse()
	s.extra=5
	p.fight._previews.clear()
	click("end")
	await frame("",.013)
	return true

func still(index:int,title:String):
	move(pos("hand",index))
	await frame("latch_note" if title=="上锁" else "",.26)
	check(p.board.lift_index==index and title in p.cards.terms.last_terms,"missing hover "+title)
	var box=p.cards.terms.last_box
	check(not box.intersects(p.board.lift_rect) and Rect2(0,0,p.w,p.h).encloses(box),"notes cover paper")
	var before=p.fight.save_data()
	key(KEY_1+index)
	await frame("",.3)
	key(KEY_1+index)
	await frame("",.26)
	check(before==p.fight.save_data() and p.modal=="","blocked key spent a card")
	var at=pos("hand",index)
	button(at,true,true)
	await frame("wet_reader" if title=="湿信" else "",.39)
	check(p._reading_card and title in p.cards.terms.last_terms,"missing touch note "+title)
	button(at,false,true)
	await frame("",.23)
	check(not p._reading_card and before==p.fight.save_data(),"long press consumed a card")
	button(at,true,true)
	move(at+Vector2(0,-121)*p.zoom,true)
	var final=Vector2(810,420)*p.zoom+p.offset
	move(final,true)
	await frame("",.24)
	button(final,false,true)
	await frame("",.31)
	check(before==p.fight.save_data() and p.pointer_id==-2,"blocked drag spent a card")
	check(not p.fight.can_mail(index) and not p.fight.can_use(index),"marked sheet usable")
	move(Vector2(1,1))
	p.selected=-1
	await frame()

func restored():
	var snap=p.fight.save_data()
	var second=p.make_fight()
	check(second.load_data(snap),"save rejected marked hand")
	if second.s.is_empty():return
	p.fight=second
	p.board=Board.new()
	await frame("",.04)
	check(p.fight.save_data()==snap,"restore changed the hand")
	var motion=p.board.sheets
	check(motion.clasp.is_empty() and motion._out.is_empty() and motion._starts.is_empty(),"restored marks replayed")
	await frame()

func locked():
	await deal(3)
	if not await ready("lock"):return
	var motion=p.board.sheets
	check(motion.clasp.get("slot",-1)==1 and not motion.clasp.get("opening",true),"did not fasten on leftmost costly card")
	await frame("latch",maxf(.02,p.board.turn_ready-p.t+.013))
	await frame("locked",.43)
	check(p.fight.s.hand==FAN and p.fight.s.get("sealed",-1)==1,"locked duplicate changed seats")
	await inspect_edges("lock")
	await restored()
	await still(1,"上锁")
	await action(0)
	await frame()
	check(p.fight.s.get("sealed",-1)==0 and p.fight.can_use(1),"lock followed a name instead of its slot")
	await action(p.fight.s.hand.find("0_00"))
	await frame()
	await action(p.fight.s.hand.find("0_02"))
	motion=p.board.sheets
	check(motion.clasp.get("opening",false) and motion.clasp.get("slot",-1)==0 and not p.fight.s.has("sealed"),"missing release")
	await frame("open",.171)
	await frame("",.44)
	check(motion.clasp.is_empty(),"release persisted")

func wet():
	await deal(0)
	if not await ready("clog"):return
	await frame("",.94)
	var s=p.fight.s
	check(s.hand.size()==10 and s.hand[0]=="wet" and s.hand.count("wet")==1,"wet letter failed to replace one draw")
	await restored()
	await still(0,"湿信")
	move(pos("hand",0))
	await frame("wet",.36)
	for id in ["0_01","0_00"]:
		await action(p.fight.s.hand.find(id))
		await frame()
	var cards=p.fight.s.hand.size()
	var stock=p.fight.s.draw.size()
	await action(p.fight.s.hand.find("0_02"))
	# Two leave (the printed star and wet paper), two enter (draw and wash).
	check("wet" not in p.fight.s.hand and p.fight.s.hand.size()==cards and p.fight.s.draw.size()==stock-2,"lost the extra draw")
	var m=p.board.sheets
	check(m._out.any(func(a):return a.kind=="wash") and m._starts.values().any(func(a):return a.deal),"missing wash or replacement")
	await frame("wash",.117)
	await frame("refill",.104)
	await frame()
	check(m._out.is_empty() and m._starts.is_empty(),"wash did not settle")

func fire():
	await deal(28)
	if not warning("burn"):
		check(false,"no fire warning")
		return
	check(p.cards.hazards.fire_state(p.fight,1)==2 and p.cards.hazards.fire_state(p.fight,2)==0,"burn attached to both copies")
	await frame("ten",.31)
	await inspect_edges("flame")
	move(pos("hand",1))
	await frame("fire",.42)
	check("着火" in p.cards.terms.last_terms and "寄出" in p.cards.terms.TERMS["着火"],"missing return-fire tip")
	click("end")
	await frame("",.035)
	var m=p.board.sheets
	check(p.fight.s.last_attack.get("burned",-1)==1 and m._out.filter(func(a):return a.kind=="burn").size()==1,"one lost letter expected")
	await frame("ash",.237)
	await frame("",.86)
	await restored()
	await deal(28)
	await action(3)
	await frame()
	check(not warning("burn") and p.cards.hazards.fire_state(p.fight,1)==1,"doused letter must remain mailable")
	move(pos("hand",1))
	await frame("coal",.4)
	check("余火" in p.cards.terms.last_terms,"wrong note after disarm")
	var hp=p.fight.s.foe_hp
	click("hand",1)
	await frame("",.32)
	click("mail")
	await frame("",.35)
	click("confirm_mail")
	await frame("",.025)
	check(p.fight.s.sent=="0_03" and hp-p.fight.s.foe_hp==Marks.SINGE and p.board._events.back().get("return_fire",false),"return-fire mail")
	await frame("return",.354)
	await frame("strike",.131)
	await frame()
	await deal(28,false)
	click("end")
	await frame("quiet",.07)
	check(p.fight.s.last_attack.has("burned") and p.board.sheets._out.is_empty() and p.board._events.is_empty(),"low motion replayed fire")
	await deal(28)
	await action(1)
	await frame()
	check(not p.fight.s.has("kindled") and p.fight.s.hand.count("0_03")==1 and p.fight.s.spent.has("0_03"),"playing the marked copy should not mark its twin")

func sort_marked(hero:int,locked_card:bool):
	# Isolate the source of a move when the most expensive paper is
	# untouchable. The two equally priced eligible copies must keep order.
	await setup(hero,3)
	var s=p.fight.s
	var spell="1_21" if hero==1 else "3_59"
	var very_high="1_49" if hero==1 else "3_49"
	var eligible="1_18" if hero==1 else "3_03"
	s.hand=[spell,very_high if locked_card else "wet",eligible,eligible]
	s.hazards=true
	if locked_card:s.sealed=1
	p.fight._previews.clear()
	p._motion=false
	await frame()
	p._motion=true
	await frame()
	var origin=p.board.sheets._centres[2]
	await action(0)
	var kind="stow" if hero==1 else "top"
	var found=p.board.sheets._out.filter(func(a):return a.kind==kind)
	check(found.size()==1 and found[0].id==eligible and found[0].start.distance_to(origin)<.05,"wrong source during "+kind)
	check(s.hand[0]==(very_high if locked_card else "wet") and s.hand[1]==eligible,"marked card moved during "+kind)
	if locked_card:check(s.get("sealed",-1)==0,"lost lock while moving another card")
	await frame()

func _cases():
	p.cards.hazards=MarkProbe.new()
	for extent in SIZES:
		prefix=str(extent.y)
		vp.size=extent
		p.size=vp.size
		await process_frame
		await locked()
		await wet()
		await fire()
		for hero in [1,3]:
			await sort_marked(hero,true)
			await sort_marked(hero,false)
