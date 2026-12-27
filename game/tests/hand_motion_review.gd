extends "res://tests/interaction_review.gd"
## Kinematic fixtures. The hand and next draws are arranged in memory to
## expose duplicates. Every play, draw, discard and drag goes through the
## real HUD and fight. The clock advances by the indicated frame intervals.
const Board=preload("res://scripts/battle_view.gd")
const POOL=["0_00","0_01","0_02","0_03","0_04","0_05","0_06","0_07","0_08","0_09"]
const SIZES=[Vector2i(1920,1080),Vector2i(2560,1440)]

class Motion extends "res://scripts/hand_motion.gd":
	var leaving=false
	var placed={}
	var printed=[]
	func apply(p,slot:Dictionary,held:bool):
		super.apply(p,slot,held)
		placed[slot.index]=slot.duplicate()
	func outgoing(p,board,s:Dictionary):
		leaving=true
		super.outgoing(p,board,s)
		leaving=false
	func paper(p,center:Vector2,angle:float,factor:float):
		super.paper(p,center,angle,factor)
		printed.append({"center":center,"factor":factor,"out":leaving,"back":false})
	func back(p,r:Rect2,hero:int):
		printed.back().back=true
		super.back(p,r,hero)

class Faces extends "res://scripts/cards_view.gd":
	var faces=[]
	func _print_text(p,raw:String,field:Rect2,fs:float)->void:
		var start=p.texts.size()
		super._print_text(p,raw,field,fs)
		var lines=[]
		for line in p.texts.slice(start):lines.append([line[0],line[2]])
		faces.back().lines=lines
	func paint(p,id:String,r:Rect2,selected:bool=false,dimmed:bool=false,hovered:bool=false)->void:
		var center=(p.ink_plane*r.get_center()-p.offset)/p.zoom
		faces.append({"id":id,"paper":r,"center":center,"scale":p.ink_plane.x.length()/p.zoom,
			"leaving":p.board.sheets.leaving,"held":p.lifting and selected})
		super.paint(p,id,r,selected,dimmed,hovered)

var motion:Motion
var printing={}

func sample(label:String="",seconds:float=.03):
	motion.placed.clear()
	motion.printed.clear()
	p.cards.faces.clear()
	var before=p.fight.save_data()
	await frame(label,seconds)
	check(p.fight.save_data()==before,"a render changed the battle")
	check(not p.ink_run.is_valid(),"a sheet leaked its type")
	for face in p.cards.faces:
		check(face.paper.size==p.board.hand_size(p),"moving card reflowed")
		check(face.paper.get_center().distance_to(face.center)<.1,"paper pivot slipped")
		check(face.scale>0. and face.scale<1.05,"invalid zoom")
		var lines=face.get("lines",[])
		if not printing.has(face.id):printing[face.id]=lines
		check(not lines.is_empty() and lines==printing[face.id],"moving card rewrapped or changed type "+face.id)
	for k in motion.placed:
		var slot=motion.placed[k]
		check(slot.hit.get_center().distance_to((pos("hand",k)-p.offset)/p.zoom)<.1,"animation moved the input lane")

func arrange(hand:Array,animate:bool=true,deck=null,fixture:Dictionary={}):
	p.release_pointer()
	p._motion=animate
	p._touch_mode=false
	p._until=0.
	p._battle_result={}
	p._transition=-1
	p._flash_until=-1
	p._modal_stack.clear()
	p.intel.clear()
	p.selected=-1
	p.modal=""
	p.screen="run"
	p.crew=p.book.card(hand[0]).hero
	p.v.start(p.crew,1,3189)
	p.v.d.map_id=0
	p.v.d.stage="battle"
	p.v.d.page={"battle_seed":731}
	p.fight.start(p.v.d,0,false,731)
	p.fight.s.hand=hand.duplicate()
	p.fight.s.draw=POOL.duplicate() if deck==null else deck.duplicate()
	p.fight.s.merge(fixture,true)
	p.fight._previews.clear()
	p.board=Board.new()
	p.board.arm_arrival()
	motion=Motion.new()
	p.board.sheets=motion
	move(Vector2(4,4))
	await sample()

func centered():
	var n=p.fight.s.hand.size()
	check(motion._out.is_empty() and motion._starts.is_empty(),"the fan did not settle")
	check(motion.placed.size()==n and p.cards.faces.size()==n,"wrong number of settled faces")
	if p.cards.faces.size()!=n:return
	for i in n:
		var face=p.cards.faces[i]
		check(face.id==p.fight.s.hand[i] and absf(face.scale-1.)<.001,"wrong card or scale")
		check(absf(face.center.x+p.cards.faces[n-1-i].center.x-p.w)<=1.1,"off-centre hand of "+str(n))
		check(absf(face.center.x-motion.placed[i].home.get_center().x)<.1,"card left its lane")
		if i>0:check(face.center.x>p.cards.faces[i-1].center.x,"out of order")

func deal():
	spot="opening deal"
	await arrange(POOL)
	var left=Motion.pile(p,true)
	check(left.x<p.w*.5 and motion._starts.size()==10,"no draw pile")
	for i in 10:
		var info=motion._starts.get(i,{})
		check(info.get("deal",false) and info.get("start")==left,"wrong deal origin")
		if i>0 and motion._starts.has(i-1):check(info.get("at",0.)>motion._starts[i-1].at,"unordered deal")
	await sample("left_draw",.075)
	check(not motion.printed.is_empty() and motion.printed.all(func(a):return a.back and not a.out),"deal did not begin face down")
	await sample("turn_over",.089)
	check(not p.cards.faces.is_empty() and motion.printed.any(func(a):return a.back),"deal did not turn over")
	await sample("ten",.32)
	centered()

func close_gap():
	spot="identical neighbours"
	await arrange(["0_01","0_00","0_00","0_00","0_01"])
	await sample("",.45)
	key(KEY_3)
	await sample("center_pick",.31)
	var origin=motion._centres.duplicate()
	key(KEY_ENTER)
	await sample("center_play",.055)
	check(p.fight.s.hand==["0_01","0_00","0_00","0_01"],"wrong duplicate spent")
	check(motion._out.size()==1 and motion._out[0].start==origin[2],"played copy moved from another seat")
	check(absf(motion.placed[0].face.get_center().x+motion.placed[3].face.get_center().x-p.w)<1.1,"gap moved the whole hand off centre")
	for i in 4:
		var old_idx=i if i<2 else i+1
		check(motion._starts.get(i,{}).get("start")==origin[old_idx],"surviving sheet exchanged places")
		var x=motion.placed[i].face.get_center().x
		var end=motion.placed[i].home.get_center().x
		check(origin[old_idx].x<x and x<end if i<2 else origin[old_idx].x>x and x>end,"gap did not close from both sides")
	await sample("center_closed",.37)
	centered()

func draw_same():
	spot="same card drawn"
	await arrange(["0_00","0_02","0_02","0_01","0_00"])
	p.fight.s.draw.append("0_02")
	p.fight._previews.clear()
	await sample("",.46)
	var origin=motion._centres.duplicate()
	key(KEY_2)
	await sample("",.28)
	key(KEY_ENTER)
	await sample("replacement",.106)
	check(p.fight.s.hand==["0_00","0_02","0_01","0_00","0_02"],"draw fixture drifted")
	check(motion._starts.get(1,{}).get("start")==origin[2],"wrong duplicate crossed the table")
	var job=motion._starts.get(4,{})
	check(job.get("deal",false) and job.get("start")==Motion.pile(p,true),"draw did not come from left")
	check(motion.placed[4].reverse and motion.placed[4].zoom<1.,"next copy appeared early")
	await sample("",.40)
	centered()

func flush():
	spot="discard and redraw"
	await arrange(POOL.slice(0,5))
	await sample("",.46)
	var origin=motion._centres.duplicate()
	var right=Motion.pile(p,false)
	key(KEY_E)
	await sample("discard",.139)
	check(p.fight.s.turn==2 and right.x>p.w*.5 and motion._out.size()==5,"turn did not discard five")
	check(motion.placed.is_empty() and pos("hand").x<0,"a new hand covered the windup")
	for i in motion._out.size():
		var page=motion._out[i]
		check(page.kind=="discard" and page.start==origin[i],"incorrect discard start")
	var moving=motion.printed.filter(func(a):return a.out)
	check(moving.size()==5,"discard backs missing")
	for i in moving.size():
		var sheet=moving[i]
		check(sheet.back and sheet.center.x>origin[4-i].x and sheet.center.x<right.x,"discard did not travel right")
	for i in 5:
		check(motion._starts.get(i,{}).get("start")==Motion.pile(p,true),"turn did not deal from left")
	await sample("redeal",.167)
	check(motion._out.is_empty() and not motion._starts.is_empty(),"old hand lingered over next deal")
	await sample("",.33)
	centered()

func fold_back():
	spot="held and returned"
	await arrange(["0_12","0_20","0_01","0_00","0_00"])
	await sample("",.81)
	key(KEY_1)
	await sample("",.19)
	key(KEY_ENTER)
	await sample("",.42)
	move(pos("end"))
	await sample("held_note",.23)
	var hint=preload("res://scripts/next_hand.gd").hint(p.book,p.fight.view())
	check("一声笛" in hint and "环锋" in hint and "加1能" in hint,"next hand not legible "+hint)
	key(KEY_E)
	await sample("",.172)
	check(motion.placed.is_empty() and pos("hand").x<0,"return flew before the strike")
	await sample("returned",motion._starts[0].at-p.t+.032)
	var received=motion._starts.get(0,{})
	check(received.get("return",false) and not motion.placed[0].reverse,"return lost its face")
	check(received.start!=Motion.pile(p,true) and received.at<motion._starts[1].at,"return and draw confused")
	check(p.fight.s.hand.front()=="0_12" and p.fight.s.energy==4,"receipt not delivered")
	await sample("",.43)
	centered()

# The following four hands are arranged, including the dream age and the
# awakening. Selection, play, end of turn, and every animation use Main.
func _play_at(index:int,label:String="",elapsed:float=.11)->Dictionary:
	var card=p.fight.s.hand[index]
	var plays=p.fight.s.total_played
	key(KEY_0 if index==9 else KEY_1+index)
	await sample("",.28)
	check(p.selected==index,"could not select "+card)
	var origin=motion._centres.duplicate()
	key(KEY_ENTER)
	await sample(label,elapsed)
	check(p.fight.s.total_played==plays+1,"card was not played "+card)
	check(motion._out.any(func(a):return a.id==card and a.start==origin[index]),"played a different copy of "+card)
	return origin

func _incoming(index:int,id:String,returned:bool):
	var job=motion._starts.get(index,{})
	check(job.get("deal",false) and job.get("return",false)==returned,"wrong arrival type "+id)
	check((job.get("start")==Motion.pile(p,true))!=returned,"wrong arrival side "+id)
	if not motion.placed.has(index):
		check(false,"missing arriving sheet "+id)
		return
	var seat=motion.placed[index]
	check(seat.reverse!=returned and seat.zoom>0 and seat.zoom<1,"arrival not in flight "+id)
	var center=seat.face.get_center()
	if returned:
		check(p.cards.faces.any(func(a):return not a.leaving and a.id==id and a.center.distance_to(center)<.1),"returned sheet not face up "+id)
	else:
		check(motion.printed.any(func(a):return not a.out and a.back and a.center.distance_to(center)<.1),"deck sheet exposed too early "+id)

func _survivors(origin:Dictionary,old:Array):
	for i in old.size():
		var job=motion._starts.get(i,{})
		check(not job.get("deal",true) and job.get("start")==origin[old[i]],"survivor switched seats "+str([old[i],i]))

func _finish_hand():
	await sample("",.48)
	centered()

func _retake(suffix:String):
	spot="0_44"+suffix+" face-up return"
	var card="0_44"+suffix
	await arrange(["0_00",card,"0_00","0_01","0_02"],true,["0_01","0_00"])
	await _finish_hand()
	await _play_at(0)
	await _finish_hand()
	var origin=await _play_at(0,"borrow" if suffix=="" else "",.065)
	check(p.fight.s.hand==["0_00","0_01","0_02","0_00"] and p.fight.s.draw==["0_01","0_00"],"borrow drew a third copy")
	check(p.fight.s.gone==[card] and p.fight.s.spent.is_empty() and p.fight.s.energy==3,"borrow did not redeem the spent copy")
	_survivors(origin,[1,2,3])
	_incoming(3,"0_00",true)
	await _finish_hand()
	# The same visible card ID from the deck must not use the return path.
	await arrange([card,"0_00","0_01","0_00","0_02"],true,["0_01","0_00"])
	await _finish_hand()
	await _play_at(0)
	_incoming(4,"0_00",false)
	if suffix!="":_incoming(5,"0_01",false)
	check(p.fight.s.hand.size()==(5 if suffix=="" else 6),"borrow fallback draw count")
	await _finish_hand()

func _retake_limits():
	spot="reserved blade and its unplayed twin"
	await arrange(["0_12","0_44","0_00","0_02","0_01"],true,["0_00","0_12"])
	await _finish_hand()
	await _play_at(0)
	await _finish_hand()
	await _play_at(0)
	check(p.fight.s.returning==["0_12"] and p.fight.s.hand.back()=="0_12" and p.fight.s.draw==["0_00"],"reserved blade taken twice")
	_incoming(3,"0_12",false)
	await _finish_hand()
	spot="only one free seat for upgraded fallback"
	var hand=POOL.slice(0,9)+["0_44+"]
	await arrange(hand,true,["0_01","0_00"])
	await _finish_hand()
	var origin=await _play_at(9,"tenth_borrow")
	check(p.fight.s.hand==POOL.slice(0,9)+["0_00"] and p.fight.s.draw==["0_01"],"fallback drew beyond hand capacity")
	check(motion._starts.size()==10 and motion._out.size()==1,"extra sheet outside fan")
	_survivors(origin,range(9))
	_incoming(9,"0_00",false)
	await _finish_hand()

func _stow(suffix:String):
	spot="1_21"+suffix+" stow the leftmost paid tie"
	var card="1_21"+suffix
	var held="1_16"
	await arrange([held,card,"1_25",held,"1_00"],true,["1_04","1_03","1_02","1_01",held])
	await _finish_hand()
	var origin=await _play_at(1,"stow" if suffix=="" else "")
	check(p.fight.s.hand==["1_25",held,"1_00"] and p.fight.s.returning==[held],"wrong stow tie")
	check(p.fight.s.cargo==(4 if suffix=="" else 6),"wrong cargo")
	check(motion._out.size()==2 and motion._out.any(func(a):return a.kind=="stow" and a.id==held and a.start==origin[0]),"right copy put aside")
	check(p.cards.faces.any(func(a):return a.leaving and a.id==held),"stowed card lost its face")
	_survivors(origin,[2,3,4])
	await _finish_hand()
	key(KEY_E)
	await sample("",.175)
	check(motion.placed.is_empty() and pos("hand").x<0,"stowed card covered the windup")
	await sample("stow_return" if suffix=="" else "",motion._starts[0].at-p.t+.032)
	check(p.fight.s.hand==[held,held,"1_01","1_02","1_03","1_04"] and p.fight.s.returning.is_empty(),"stow counted as the first of five draws")
	_incoming(0,held,true)
	_incoming(1,held,false)
	check(motion._starts.get(0,{}).get("at",INF)<motion._starts.get(1,{}).get("at",-INF),"stow return did not precede the deal")
	await _finish_hand()
	await arrange([card,"1_10","1_10"],true,["1_01"])
	await _finish_hand()
	origin=await _play_at(0)
	check(motion._out.size()==1 and p.fight.s.returning.is_empty() and p.fight.s.cargo==1,"free card stowed")
	_survivors(origin,[1,2])
	await _finish_hand()

func _ripen(suffix:String):
	var card="2_48"+suffix
	for data in [[0,0,1],[8,1,1],[12,2,-1],[12,2,0],[12,2,1]]:
		spot=card+" dream "+str(data)
		var state={"dream":data[0],"dream_age":data[1],"awakening":data[2]}
		var hand=["2_00",card,"2_01","2_02","2_00"]
		await arrange(hand,true,["2_00"],state)
		await _finish_hand()
		var burst=data[1]==2
		var draw=burst and data[2]==1
		var origin=await _play_at(1,"dream_draw" if draw and suffix=="" else "")
		_survivors(origin,[0,2,3,4])
		check(p.fight.s.dream_age==((1+data[1])%3 if data[0]>0 else 0),"dream age")
		if data[0]==0:check(p.fight.s.resource==4,"unsealed ink")
		check((p.fight.s.dream==0)==(burst or data[0]==0),"rupture state")
		check(p.fight.s.hand.size()==(5 if draw else 4) and p.fight.s.draw.is_empty()==draw,"only an awakened rupture draws")
		check(motion._out.size()==1 and motion._starts.size()==p.fight.s.hand.size(),"extra outgoing or incoming sheets")
		if draw:_incoming(4,"2_00",false)
		await _finish_hand()

func _exchange(suffix:String):
	var card="3_59"+suffix
	for deck in [["3_04"],["3_03"],[]]:
		spot=card+" swap "+str(deck)
		await arrange([card,"3_03","3_03","3_00","3_01"],true,deck)
		await _finish_hand()
		var origin=await _play_at(0,"swap" if deck==["3_04"] and suffix=="" else "",.13)
		if deck.is_empty():
			check(p.fight.s.hand==["3_03","3_03","3_00","3_01"] and p.fight.s.known_top=="","empty deck swapped")
			check(motion._out.size()==1 and motion._starts.size()==4,"empty deck animated a swap")
			_survivors(origin,[1,2,3,4])
		else:
			check(p.fight.s.hand==["3_03","3_00","3_01",deck.back()] and p.fight.s.draw==["3_03"] and p.fight.s.known_top=="3_03","exchange identity")
			check(motion._out.size()==2 and motion._out.any(func(a):return a.kind=="top" and a.start==origin[1] and a.id=="3_03"),"wrong copy sent to deck")
			check(motion.printed.any(func(a):return a.out and a.back and a.center.x<origin[1].x and a.center.x>Motion.pile(p,true).x),"outgoing did not turn toward draw pile")
			_survivors(origin,[2,3,4])
			_incoming(3,deck.back(),false)
		await _finish_hand()

func drag(touch:bool):
	spot="drag "+str(touch)
	await arrange(POOL.slice(0,5))
	await sample("",.43)
	var start=pos("hand",0)
	# The left shot tests both edge clamps clear of the health and tide controls.
	var target=(Vector2(699,379) if touch else Vector2(62,238))*p.zoom+p.offset
	button(start,true,touch)
	move(target,touch)
	await sample("held_touch" if touch else "held",.09)
	var held=p.cards.faces.filter(func(a):return a.held)
	check(p.lifting and held.size()==1 and p._inside_field(p.finger_pos),"drag fixture did not lift")
	button(target,false,touch)
	await sample("release_touch" if touch else "release",0.)
	var flying=p.cards.faces.filter(func(a):return a.leaving)
	check(flying.size()==1 and p.fight.s.total_played==1,"release not committed")
	if not flying.is_empty() and not held.is_empty():
		check(flying[0].id==held[0].id and flying[0].center.distance_to(held[0].center)<.1,"release jumped")
		check(absf(flying[0].scale-held[0].scale)<.001,"release changed size")
	await sample("",.055)
	p._motion=false
	move(Vector2(4,4))
	await sample("quiet" if touch else "",0.)
	centered()
	check(motion._pending.is_empty() and motion._release.is_empty(),"low motion left queued paper")

func _cases():
	p.cards=Faces.new()
	for extent in SIZES:
		prefix=str(extent.y)
		vp.size=extent
		p.size=vp.size
		await process_frame
		spot="centred fan"
		for n in range(1,11):
			await arrange(POOL.slice(0,n))
			await sample("single" if n==1 else "",.43)
			centered()
		await arrange(POOL,false)
		centered()
		await deal()
		await close_gap()
		await draw_same()
		await flush()
		await fold_back()
		await _retake_limits()
		for suffix in ["","+"]:
			await _retake(suffix)
			await _stow(suffix)
			await _ripen(suffix)
			await _exchange(suffix)
		await drag(false)
		await drag(true)
