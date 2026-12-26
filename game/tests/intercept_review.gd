extends "res://tests/interaction_review.gd"
## Real battle bookmarks plus viewport input. Pass the same arguments as the
## hand/power HUD review. No energy, HP, stamps or RNG overrides.
const Bookmark=preload("res://tests/route_bookmark.gd")

func load_scene(tag:String,action_count:int):
	spot=tag+" #"+str(action_count)
	var state=Bookmark.open(tag)
	check(not state.is_empty(),"missing bookmark")
	p._motion=true
	p.release_pointer()
	p._modal_stack.clear()
	p.intercepts.reset()
	p._battle_result={}
	p._transition=-1
	p._flash_until=-1
	p._until=0
	p.selected=-1
	p.modal=""
	p.screen="run"
	p.v=state.voyage
	p.fight=state.fight
	p.crew=p.v.d.hero
	for i in action_count:
		check(Bookmark.move(p.fight,state.keys[i]),"route diverged")
	p.board=preload("res://scripts/battle_view.gd").new()
	p.intel.clear()
	await frame()
	await frame()

func drag_ticket(drop:Vector2,touch:bool,where:String):
	var first=pos("intercept")
	check(first.x>0 and drop.x>0,"missing source or destination")
	if not touch:move(first)
	button(first,true,touch)
	move(first.lerp(drop,.60),touch)
	await frame()
	move(drop,touch)
	await frame(where)
	button(drop,false,touch)
	await frame(where+"_strike",.25)
	await frame()

func exercise(touch:bool):
	# A letter is eligible for armor before a blow. Breaking it uncovers
	# the single-attack red seal, and the second blade can then be spent.
	await load_scene("A2.8",7)
	var before=p.fight.view()
	check(before.intercept.kind=="armor" and not before.intercept.can_send,"armor lock")
	click("intercept",-1,touch)
	await frame("closed")
	check(p.intercepts.armed and pos("intercept_to").x<0,"mismatched postmark")
	key(KEY_ESCAPE)
	await frame()
	check(not p.intercepts.active() and p.fight.view()==before,"cancel without state change")
	click("hand",1,touch)
	await frame()
	click("play",-1,touch)
	await frame("red")
	var after=p.fight.view()
	check(after.intercept.kind=="strike" and after.intercept.can_send,"now blade eligible")
	key(KEY_F)
	await frame("red_modes")
	key(KEY_ENTER)
	await frame()
	check(p.fight.view().intercept.used and p.fight.s.stamps==[0],"redirect via keyboard")
	check(pos("intercept").x<0,"receipt cannot be repeated")
	# A two-star last stand with zero energy. Test both viable endings.
	await load_scene("C2.8",22)
	before=p.fight.view()
	check(before.intercept.kind=="flurry" and before.intercept.can_send and before.energy==0,"opera hand")
	check(before.energy_capacity==2,"the restricted turn has exactly two empty energy slots")
	click("intercept",-1,touch)
	await frame("stars")
	click("intercept_keep",-1,touch)
	await frame("gift",.245)
	await frame()
	after=p.fight.view()
	check(after.intercept.kept and after.hp==before.hp-7 and after.energy==2 and after.combo=="纯星邮","self reception and pure stars")
	check(after.energy_capacity==2,"the same two slots refill on the star refund")
	var finish=-1
	for i in after.hand.size():
		if p.book.card(after.hand[i]).name=="断龙骨+":finish=i
	check(finish>=0,"known finisher was drawn")
	if finish>=0:
		click("hand",finish,touch)
		await frame("axe")
		click("play",-1,touch)
		await frame("win",.33)
		check(p.fight.s.outcome=="win","37 damage finish")
	await load_scene("C2.8",22)
	await drag_ticket(pos("aim",0),touch,"send")
	check(p.fight.view().intercept.used and not p.fight.view().intercept.kept,"drag to enemy")
	check(p.fight.view().targets[0].hits==1 and p.fight.view().stamps==[2],"one fewer hit and one fewer stamp")
	# Sending to a different member without changing the locked target.
	await load_scene("G1.7",7)
	before=p.fight.view()
	key(KEY_F)
	await frame()
	key(KEY_TAB)
	await frame()
	check(p.intercepts.recipient(before)!=before.target,"tab previews a different recipient")
	key(KEY_ESCAPE)
	await frame()
	check(p.fight.view()==before and not p.intercepts.active(),"cancelling does not retarget or log")
	var member=1 if before.target!=1 else 0
	check(before.targets.size()==3 and before.intercept.can_send and before.targets[member].alive,"squad")
	await drag_ticket(pos("aim",member),touch,"squad")
	after=p.fight.view()
	check(after.intercept.used and after.targets[member].hp<before.targets[member].hp,"cross delivery")
	await load_scene("D1.4",8)
	before=p.fight.view()
	var own=p.intercepts.home(p,before).get_center()*p.zoom+p.offset
	await drag_ticket(own,touch,"home")
	check(p.fight.s.tide_bursts==before.tide_bursts+1,"full tide from a new suit")
	await load_scene("E1.3",7)
	before=p.fight.view()
	p._motion=false
	key(KEY_F)
	await frame()
	key(KEY_R)
	await frame("quiet",.6)
	check(p.fight.view().intercept.kept and p.fight.s.hero==2,"low motion immersive choice")
	await load_scene("C2.8",22)
	before=p.fight.view()
	await drag_ticket(pos("aim",1),touch,"core")
	check(p.fight.view().intercept.used and p.fight.view().targets[1].hp<before.targets[1].hp,"redirect to breakable part")
	await load_scene("C2.8",22)
	before=p.fight.view()
	key(KEY_F)
	await frame()
	if touch:key(KEY_TAB)
	else:move(pos("aim",1))
	await frame("arm_part")
	var focus=p.intercepts.recipient(before)
	check(focus>0 and focus==p.board._aim.focus and pos("intercept_to",focus).x>=0,"label, button and arrow agree")
	if not touch:
		key(KEY_TAB)
		await frame()
		check(p.intercepts.recipient(before)==2 and p.board._aim.focus==2,"stationary mouse cannot overwrite Tab target")
		move(pos("intercept_to",2))
		await frame()
		check(p.board._aim.focus==2 and pos("intercept_to",2).x>=0,"button keeps the proposed recipient")
		focus=2
	key(KEY_ENTER)
	await frame("hit_focus",.25)
	after=p.fight.view()
	check(after.targets[focus].hp<before.targets[focus].hp and after.foe_hp==before.foe_hp,"keyboard sends to shown part")
	check(p.board._aim.focus==focus,"impact marker stays on the recipient during the hit")

func _cases():
	for dim in [Vector2i(1600,900),Vector2i(900,1600),Vector2i(390,844)]:
		prefix="wide" if dim.x==1600 else ("tall" if dim.x==900 else "phone")
		vp.size=dim
		p.size=dim
		await process_frame
		await process_frame
		await exercise(dim.y>dim.x)
