extends SceneTree
## Five-card fixtures isolate real print conditions and trigger order.
## These deliberately small hands never enter the voyage balance panel.
const Voyage=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/fight.gd")
const Observed=preload("res://tests/measured_fight.gd")
const Pilot=preload("res://tests/voyage_pilot.gd")
var base
var watched
var checks=0
var errors=0

func check(ok:bool,message:String):
	checks+=1
	if ok:return
	errors+=1
	printerr("FAIL ",message)

func pair(hero:int,deck:Array,life:int=-1):
	var v=Voyage.new()
	v.start(hero,1,7113)
	var d=v.save_data()
	d.deck=deck
	d.map_id=0
	if life>0:d.hp=life
	base=Fight.new()
	watched=Observed.new()
	for f in [base,watched]:f.start(d,0,false,571)
	check(base.save_data()==watched.save_data(),"observer changed opening")

func submit(id:String=""):
	var w=watched.view()
	var i=w.hand.find(id)
	if not id.is_empty() and i<0:
		check(false,"missing "+id)
		return
	var original=watched.report().duplicate(true)
	watched.view()
	if i>=0:watched.preview(i)
	check(original==watched.report(),"hover counted as action")
	watched.begin_action(w,"end" if id.is_empty() else "card",id)
	for f in [base,watched]:
		var accepted=f.end_turn() if id.is_empty() else f.play(i)
		check(accepted,"illegal fixture command "+id)
	watched.finish_action()
	check(base.save_data()==watched.save_data(),"observer changed state after "+id)
	check(base.view()==watched.view(),"observer changed visible state")

func validate_counts():
	var report=watched.report()
	var t=report.totals
	check(t.get("draw_requested",0)==t.get("drawn",0)+t.get("draw_full",0)+t.get("draw_short",0)+t.get("draw_ended",0),"unexplained draw difference")
	check(t.get("left_held",0)==t.get("left_fired",0)+t.get("left_skipped",0),"unexplained held effect")
	check(t.get("net_returning",0)==t.get("returned",0)+t.get("return_to_deck",0)+report.unclaimed.returning,"missing return")
	check(t.get("rings",0)==t.get("automatic_rings",0)+t.get("direct_rings",0),"ring category")
	check(t.get("cards_played",0)==watched.view().plays,"counted a second play")

func price_of(p,id:String)->Dictionary:
	var w=watched.view()
	p._inspect(w)
	p.order.read(p,w,watched.ability_info() if w.hero==3 else {})
	return p.order.evaluate(w,p.book.card(id))

func visible_choices():
	# Public costs matter before the card's own stamp is applied. Spending
	# the existing second stamp cannot also give the current three-suit cut.
	var p=Pilot.new(0,"024","plan")
	pair(0,["0_00","0_01","0_34","0_02","0_03"],3)
	var x=price_of(p,"0_34")
	check(not x.tears_stamp and x.bonus<0,"bridge offered a lethal cost for free")
	submit("0_00")
	submit("0_01")
	x=price_of(p,"0_34")
	check(x.tears_stamp and x.bonus>0,"bridge missed two visible stamps")
	submit("0_34")
	var w=watched.view()
	check(w.hp==3 and w.stamps==[0,2] and w.cut==0 and w.combo_count==0,"bridge bought two benefits with one stamp")
	validate_counts()
	p=Pilot.new(0,"024","plan")
	pair(0,["0_00","0_01","0_02","0_46","0_48"])
	x=price_of(p,"0_46")
	check(x.attack==8 and x.wing==0,"uncage counted its own final blade")
	submit("0_48")
	x=price_of(p,"0_46")
	check(x.attack==15 and x.wing==2 and x.guard==watched.view().block+2,"uncage missed the earlier chase")
	submit("0_46")
	check(watched.view().block==x.guard,"uncage did not pay out in the printed order")
	validate_counts()
	p=Pilot.new(1,"024","plan")
	pair(1,["1_00","1_01","1_33","1_45","1_48"])
	x=price_of(p,"1_45")
	check(x.hits==1 and x.cargo==0,"empty hold supplied extra hits")
	submit("1_33")
	x=price_of(p,"1_45")
	check(x.hits==3 and x.cargo==2,"loaded hold ignored on the trident")
	submit("1_45")
	check(watched.view().cargo==2 and watched.totals.get("paid_tines",0)==1,"trident spent the wrong cargo")
	validate_counts()
	p=Pilot.new(2,"024","plan")
	pair(2,["2_00","2_01","2_02","2_33","2_51"])
	x=price_of(p,"2_33")
	check(x.energy==4 and x.hand==4,"empty dream received both choices")
	submit("2_33")
	check(watched.view().energy==4 and price_of(p,"2_51").stock>=6,"empty urn promised a heal")
	validate_counts()
	p=Pilot.new(3,"024","plan")
	pair(3,["3_00","3_01","3_34","3_40+","3_45"])
	x=price_of(p,"3_34")
	check(x.attack==9 and x.guard==0,"silver defended before the first bell")
	submit("3_40+")
	x=price_of(p,"3_34")
	check(x.attack==0 and x.guard==9,"silver ignored the bell in the public log")
	check(watched.totals.get("direct_rings",0)==1,"improved bell doubled the energy")
	submit("3_34")
	check(watched.view().block==9 and price_of(p,"3_45").energy==watched.view().energy,"next paid card did not use the visible refund")
	validate_counts()

func links_in_hand():
	var p=Pilot.new(0,"024","plan")
	var cards=["0_00","0_01","0_02","0_12","0_44"]
	pair(0,cards)
	submit("0_00")
	var w=watched.view()
	var x=price_of(p,"0_44")
	check(w.recent_blade=="0_00" and x.energy==w.energy+1 and x.hand==w.hand.size(),"borrow missed a visible blade")
	submit("0_44")
	check(watched.totals.get("blade_returned",0)==1 and "0_00" in watched.view().hand,"borrow lost the paid copy")
	validate_counts()
	pair(0,cards)
	submit("0_12")
	w=watched.view()
	check(w.recent_blade.is_empty() and price_of(p,"0_44").energy==w.energy,"reserved blade counted twice")
	submit("0_44")
	check(watched.totals.get("blade_fallback",0)==1 and watched.view().returning==["0_12"],"borrow consumed a reservation")
	validate_counts()
	p=Pilot.new(1,"024","plan")
	pair(1,["1_00","1_01","1_45","1_46","1_21"])
	w=watched.view()
	var first=mini(w.hand.find("1_45"),w.hand.find("1_46"))
	x=price_of(p,"1_21")
	check(x.removed==first and x.cargo==4 and x.hand==3,"stow judged the wrong hand")
	submit("1_21")
	check(watched.view().returning==[w.hand[first]] and watched.totals.get("stowed",0)==1,"stow skipped the leftmost tie")
	submit()
	check(watched.view().hand[0]==w.hand[first] and watched.totals.get("returned",0)==1,"stowed copy did not come back first")
	validate_counts()
	p=Pilot.new(2,"024","plan")
	cards=["2_00","2_01","2_02","2_48","2_55"]
	pair(2,cards)
	x=price_of(p,"2_48")
	submit("2_48")
	check(x.stock==4 and watched.totals.get("ink_applied",0)==1,"ripen without a dream should supply ink")
	validate_counts()
	pair(2,cards)
	submit("2_55")
	x=price_of(p,"2_48")
	submit("2_48")
	check(x.dream==watched.view().dream and watched.totals.get("dream_grew",0)==1,"ripen ignored the current dream")
	validate_counts()
	p=Pilot.new(3,"024","plan")
	pair(3,["3_59","3_03","3_03","3_03","3_00","3_00"])
	x=price_of(p,"3_59")
	check(x.reveals and x.face==2 and watched.view().known_top.is_empty(),"swap used a hidden incoming card")
	submit("3_59")
	check(watched.view().known_top=="3_03" and watched.totals.get("top_swapped",0)==1,"swap did not reveal the outgoing card")
	validate_counts()

func shield_strikes():
	# Isolate shield conversions with no relics or postmarks. A repeat
	# belongs to one attack. A later card starts from the shield left over.
	for key in ["1_49","1_49+"]:
		for guard in [0,20,47]:
			for repeat in [0,1]:
				var v=Voyage.new()
				v.start(1,1,111)
				var d=v.save_data()
				d.map_id=4
				d.chapter=3
				d.deck=[key,"1_03","1_01","1_01","1_00"]
				var f=Fight.new()
				f.start(d,15,false,571)
				f.s.block=guard
				f.s.repeat=repeat
				f.s.hold=1
				var total=guard+(16 if key.ends_with("+") else 14)
				var before=f.s.foe_hp
				var hand=f.view()
				var pilot=Pilot.new(1,"","plan")
				pilot._inspect(hand)
				pilot.order.read(pilot,hand,{})
				var estimate=pilot.order.evaluate(hand,f.book.card(key))
				check(estimate.guard==mini(40,total) and estimate.attack==total,"shield estimate "+key)
				check(f.play(f.s.hand.find(key)),"shield strike "+key)
				check(before-f.s.foe_hp==total*(repeat+1),"repeat lost full shield strike")
				check(f.s.block==mini(total,40) and f.s.hold==(2 if key.ends_with("+") else 1),"guard carried above cap or hold lost")
				f.s.plan=[0,0,0,"buff"]
				check(f.end_turn() and f.s.block==mini(total,40),"hold restored spent guard")
				before=f.s.foe_hp+f.s.foe_block
				f._effect("bash",1,0)
				check(before-f.s.foe_hp-f.s.foe_block==floori(mini(total,40)*.5) and f.s.block==mini(total,40),"next ram reused the original guard")
				f._effect("ram",1,0)
				check(f.s.block==0,"all-in ram retained guard")

func marked_prints():
	# Controlled five-card and ten-card packs. The two engines receive
	# the same real order. Neither fixture contributes to voyage totals.
	var v=Voyage.new()
	v.start(0,1,1237)
	v.d.map_id=1
	v.d.floor=4
	v.d.deck=["0_12","0_12","0_12","0_12","0_12","0_12","0_12","0_12","0_13","0_13"]
	base=Fight.new()
	watched=Observed.new()
	for f in [base,watched]:f.start(v.d,19,false,117)
	submit("0_12")
	submit()
	var next=watched.turns.back()
	check(next.get("wet",false) and next.open_hand==7 and watched.view().hand[0]=="0_12","damp letter displaced a return")
	check(next.due.extra==1 and next.get("extra_drawn",0)==1,"damp letter erased extra draw credit")
	check(watched.totals.get("returned",0)==1 and watched.totals.get("wet_slots",0)==1,"damp letter credited as a normal card")
	validate_counts()
	v.d.map_id=5
	v.d.chapter=3
	v.d.deck=["0_20","0_20+","0_20+","0_20+","0_20+"]
	base=Fight.new()
	watched=Observed.new()
	for f in [base,watched]:f.start(v.d,29,false,117)
	submit()
	check(watched.s.get("singed",[])==["0_20+"],"burned another copy")
	check(watched.cards["0_20+"].get("left_fired",0)==3 and watched.cards["0_20"].get("left_fired",0)==1,"burned copy claimed a different print")
	check(watched.totals.get("left_skipped",0)==1,"burn did not suppress the marked print")
	validate_counts()

func _init():
	marked_prints()
	shield_strikes()
	links_in_hand()
	visible_choices()
	# A paid delivery neither plays a card nor forms a set. Its letter
	# cannot trigger a held print when the hand is later discarded.
	var sender=Pilot.new(0,"024","plan")
	pair(0,["0_00","0_01","0_02","0_20","0_00"])
	var before=watched.view()
	check(not Pilot.valid_key(before,"") and not Pilot.valid_key(before,"ab") and not Pilot.valid_key(before,"J"),"invalid replay command accepted")
	var slot=before.hand.find("0_20")
	var key=Pilot.HAND[slot].to_upper()
	watched.begin_action(before,"mail","0_20")
	check(sender.apply(watched,before,key) and base.mail(slot),"uppercase did not send")
	watched.finish_action()
	var after=watched.view()
	check(after.sent=="0_20" and not after.can_mail and after.energy==before.energy-1,"delivery cost or limit")
	check(after.stamps==before.stamps and after.plays==0 and after.block==before.block+3,"delivery played a card")
	check(base.save_data()==watched.save_data() and watched.totals.get("mailed",0)==1,"delivery not attributed")
	submit()
	check(watched.totals.get("left_held",0)==0 and watched.view().energy==3,"mailed card still granted a held effect")
	validate_counts()
	pair(0,["0_00","0_01","0_02","0_00","0_01"])
	for id in ["0_00","0_01","0_02"]:submit(id)
	check(watched.view().cut==0 and watched.view().postmark==[3,1] and watched.view().stamps.is_empty(),"mixed set should be ready without protection")
	check(watched.totals.get("mixed_sets",0)==1 and watched.totals.get("mailed",0)==0,"mixed set counted as delivery")
	validate_counts()
	var ids=["0_12","0_13","0_16","0_20","0_00"]
	pair(0,ids)
	var w=watched.view()
	for style in ["plan","tempo","basic"]:
		var pilot=Pilot.new(0,"024",style)
		pilot._inspect(w)
		pilot.order.read(pilot,w,{})
		var price=pilot.order.evaluate(w,pilot.book.card("0_20"))
		check((price.kept>0)==(style!="tempo"),"held print counted at the wrong time")
	submit("0_12")
	check(watched.view().returning==["0_12"] and "0_12" not in watched.view().hand,"instant return")
	submit()
	w=watched.view()
	var second=watched.turns[1]
	check(w.hand[0]=="0_12" and w.hand.size()==5 and w.returning.is_empty(),"a return spent a normal draw or made a copy")
	check(w.energy==4 and w.block==6,"held energy or shield missing")
	check(second.due.extra==1 and second.extra_drawn==0,"short draw counted as received")
	check(watched.totals.get("returned",0)==1 and watched.totals.get("left_fired",0)==3,"held/returned totals")
	validate_counts()
	pair(0,ids)
	submit("0_20")
	submit()
	check(watched.view().energy==3 and watched.totals.get("left_played",0)==1,"played the held effect")
	validate_counts()
	pair(0,ids,1)
	submit()
	check(watched.view().outcome=="lose" and watched.totals.get("left_skipped",0)==3,"dead courier collected next turn")
	validate_counts()
	var flutes=[]
	for i in 17:flutes.append("0_20+")
	pair(0,flutes)
	for i in 3:submit("0_20+")
	check(watched.view().hand.size()==10 and watched.totals.get("draw_full",0)>0,"hand cap had no cost")
	validate_counts()
	pair(3,["3_03","3_00","3_00","3_02","3_01"])
	submit("3_03")
	check(watched.view().future==0 and watched.conditions.get("betok",{}).get("passed",0)==0,"claw rewarded without a bet")
	validate_counts()
	pair(3,["3_00","3_00","3_00","3_00","3_06"])
	for i in 4:submit("3_00")
	check(watched.totals.get("automatic_rings",0)==1 and watched.totals.get("direct_rings",0)==0,"four free cards must produce a passive ring")
	validate_counts()
	print("Reading hands ",checks," checks / ",errors," errors")
	quit(int(errors>0))
