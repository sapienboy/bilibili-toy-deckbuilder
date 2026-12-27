extends RefCounted
## Presentation only. The opening deal and the saved battle never seed this
## generator and no visual choice advances the voyage or combat generators.
const DURATION=.78
const Rig=preload("res://scripts/combat_pose.gd")
const Feet=preload("res://scripts/cast_ground.gd")
const STAGGER=.082
const STYLES=[
	["run","leap","parry","thrust"],["march","drop","brace","lantern"],
	["glide","drift","spiral","ebb"],["bounce","slide","spring","hook"]]
# Air intervals in fractions of the hero's entrance. Impacts below use a
# clock in seconds, independently of how many frames the renderer produced.
const STEPS=[
	[[Vector2(.08,.35),Vector2(.35,.59)],[Vector2(.01,.62),Vector2(.65,.80)],[Vector2(.04,.43)],[Vector2(.27,.51)]],
	[[Vector2(0.,.30),Vector2(.31,.66)],[Vector2(0.,.52)],[Vector2(.21,.39),Vector2(.48,.67)],[Vector2(0.,.31),Vector2(.55,.86)]],
	[[],[],[],[]],
	[[Vector2(0.,.35),Vector2(.35,.69)],[Vector2(0.,.29)],[Vector2(.04,.53)],[Vector2(.39,.70)]]]
const WEIGHT=[[[.59,.88],[1.,.33],[.75],[.96]],[[.76,1.],[1.],[.69,1.],[.52,.76]],[[],[],[],[]],[[.58,.69],[.45],[.63],[.5]]]
const IMPACT={"rush":.65,"float":.82,"gears":.86,"keeper":.61,"elite":.59,"wing":.58}
const KNEE=[Vector2(201,226),Vector2(208,241),Vector2.ZERO,Vector2(199,241)]
const CALF=[Vector2(47,247),Vector2(57,242),Vector2.ZERO,Vector2(92,242)]
const FACE=[Vector2(187,54),Vector2(174,54),Vector2(174,41),Vector2(181,98)]
const FACE_RADIUS=[29.,32.,26.,37.]
var _rng=RandomNumberGenerator.new()
var _starts=-1.
var _order={}
var variation=-1

func _init():
	_rng.randomize()

func enter(s:Dictionary,now:float,motion:bool):
	clear()
	if not motion or not str(s.get("outcome","")).is_empty():return
	_starts=now
	variation=_rng.randi_range(0,3)
	if s.get("has_squad",false):
		for i in s.targets.size():_order[int(s.targets[i].id)]=i

func active(now:float)->bool:
	# A frame clock accumulated in steps can land a few ulps short of .78.
	return _starts>=0. and now>=_starts and now<_starts+DURATION-.000001

func skip(now:float)->bool:
	if not active(now):return false
	clear()
	return true

func clear():
	_starts=-1.
	_order.clear()
	variation=-1

static func _lift(t:float,start:float,land:float)->float:
	# Free flight under constant acceleration between the two contacts.
	var u=clampf((t-start)/(land-start),0.,1.)
	return 4.*u*(1.-u)

static func _swing(t:float,start:float,peak:float,end:float)->float:
	return smoothstep(start,peak,t)*(1.-smoothstep(peak,end,t))

static func _left(t:float,start:float,end:float)->float:
	return 1.-smoothstep(start,end,t)

static func _courier(hero:int,form:int,t:float)->Dictionary:
	var pos=Vector2.ZERO
	var lean=0.
	var wrist=0.
	var knee=0.
	var heel=0.
	var lamp=0.
	var shoulder=0.
	var float_lamp=0.
	var drift=0.
	match hero:
		0:
			match form:
				0: # Low run. The leading leg brakes, the edge catches up.
					pos.x=-241.*_left(t,0.,.38)-174.*_left(t,.29,.60)+28.*_swing(t,.41,.61,.90)
					pos.y=-25.*_lift(t,.08,.35)-19.*_lift(t,.35,.59)
					lean=.16*_left(t,.46,.70)-.054*_swing(t,.54,.73,.95)
					knee=.35*_swing(t,.02,.18,.34)-.47*_swing(t,.28,.46,.65)
					heel=.61*_swing(t,.14,.32,.48)-.22*_swing(t,.43,.62,.77)
					shoulder=.033*_swing(t,.20,.35,.52)-.036*_swing(t,.47,.62,.88)
					wrist=.57*_left(t,.38,.58)-.62*_swing(t,.43,.63,.91)
				1: # High leap into a diagonal cut, then a short recovery.
					pos.x=-293.*_left(t,0.,.66)
					pos.y=-88.*_lift(t,.01,.62)-6.*_lift(t,.65,.80)
					lean=-.12*_swing(t,0.,.25,.50)+.12*_swing(t,.38,.63,.90)
					wrist=-.59*_left(t,.31,.52)+.83*_swing(t,.38,.59,.92)
					knee=-.55*_swing(t,.02,.29,.60)
					heel=.72*_swing(t,.08,.41,.69)
					shoulder=.042*_swing(t,.38,.59,.82)
				2: # Give ground while bringing a low point up to parry.
					pos.x=109.*_left(t,0.,.41)-58.*_swing(t,.21,.53,.92)
					pos.y=-27.*_lift(t,.04,.43)
					lean=-.10*_swing(t,.08,.39,.76)
					wrist=.73*_left(t,.14,.43)-.56*_swing(t,.19,.46,.95)
					knee=-.45*_swing(t,.12,.43,.69)
					heel=-.27*_swing(t,.03,.22,.43)
					shoulder=-.039*_swing(t,.15,.40,.63)
				3: # Heel planted, draw the arm back, then level the point.
					pos.x=-133.*_left(t,.12,.52)+81.*_swing(t,.32,.56,.94)
					pos.y=-7.*_lift(t,.27,.51)
					lean=-.10*_left(t,.23,.43)+.12*_swing(t,.29,.54,.79)
					wrist=-.35*_left(t,.24,.47)+.39*_swing(t,.33,.55,.89)
					knee=.36*_swing(t,.12,.30,.43)-.33*_swing(t,.29,.43,.62)
					heel=.5*_swing(t,.26,.51,.75)
					shoulder=.037*_swing(t,.25,.55,.75)
		1:
			match form:
				0: # Two separate loads on the deck, lamp trailing each one.
					pos.x=-162.*_left(t,0.,.30)-125.*_left(t,.29,.68)
					pos.y=-17.*_lift(t,0.,.30)-14.*_lift(t,.31,.66)
					lean=-.079*_swing(t,.03,.27,.43)+.105*_swing(t,.33,.62,.94)
					knee=-.42*_swing(t,.04,.25,.42)+.24*_swing(t,.33,.45,.64)
					heel=.39*_swing(t,.31,.57,.74)
					lamp=.46*sin(t*PI*5.)*_left(t,.52,.97)
				1: # Step down a ledge with a late impact and a heavy settle.
					pos.x=-157.*_left(t,.04,.64)+21.*_swing(t,.4,.65,.94)
					pos.y=-85.*(1.-pow(minf(t/.52,1.),2))
					lean=-.063*_left(t,.32,.57)+.094*_swing(t,.47,.62,.93)
					shoulder=.038*_swing(t,.46,.59,.82)
					knee=-.35*_left(t,.28,.52)
					heel=.25*_left(t,.32,.61)
					lamp=-.24*_left(t,.42,.61)+.40*_swing(t,.50,.70,.98)
				2: # Brace behind the helm, recoil, then push into the lane.
					pos.x=82.*_left(t,.06,.42)-87.*_swing(t,.21,.44,.67)+38.*_swing(t,.48,.68,.98)
					pos.y=-10.*_lift(t,.21,.39)-6.*_lift(t,.48,.67)
					lean=-.11*_swing(t,.03,.39,.64)+.13*_swing(t,.45,.66,.98)
					shoulder=.034*_swing(t,.32,.57,.88)
					knee=-.36*_swing(t,.11,.38,.56)
					heel=.36*_swing(t,.47,.64,.78)
					lamp=-.37*_swing(t,.22,.54,.89)
				3: # Lead with the swinging night lantern, pause, set the helm.
					pos.x=-76.*_left(t,0.,.32)-116.*_left(t,.52,.87)
					pos.y=-10.*_lift(t,0.,.31)-4.*_lift(t,.55,.86)
					lean=.074*_swing(t,.01,.31,.55)-.071*_swing(t,.41,.61,.88)
					shoulder=-.030*_swing(t,.18,.46,.77)
					knee=-.22*_swing(t,.48,.65,.87)
					heel=.34*_swing(t,.0,.23,.40)
					lamp=.85*_swing(t,.04,.35,.66)-.35*_swing(t,.49,.74,.99)
		2:
			match form:
				0: # A low gliding rise, the jellyfish following the palm.
					pos.x=-358.*_left(t,0.,.75)
					pos.y=-51.*_swing(t,.09,.59,.96)
					lean=.11*_left(t,.27,.81)
					wrist=.51*_swing(t,.12,.51,.88)
					float_lamp=-17.*_swing(t,.42,.72,.94)
					drift=-21.*_swing(t,.08,.31,.59)
				1: # Sink vertically with the bell floating above the hand.
					pos.x=-41.*_left(t,0.,.77)
					pos.y=-88.*_left(t,.02,.64)-11.*_swing(t,.61,.79,.99)
					lean=-.083*_left(t,.28,.79)
					wrist=-.47*_swing(t,.08,.40,.85)
					float_lamp=-28.*_swing(t,.19,.58,.93)
					drift=24.*_swing(t,.06,.36,.77)
				2: # Two lateral turns carry a suspended light in a loop.
					pos.x=-176.*_left(t,0.,.49)+59.*_swing(t,.20,.51,.90)
					pos.y=-61.*_swing(t,.32,.70,.98)
					lean=.14*sin(TAU*t)*_left(t,.68,.98)
					wrist=.57*sin(TAU*t)*_left(t,.69,.96)
					float_lamp=-25.*_swing(t,.05,.39,.70)
					drift=23.*sin(TAU*t)*_left(t,.56,.94)
				3: # Retreat on a swell and release the little light first.
					pos.x=101.*_left(t,0.,.46)-78.*_swing(t,.21,.52,.88)
					pos.y=-68.*_swing(t,0.,.24,.67)
					lean=-.094*_swing(t,.04,.27,.73)
					wrist=.49*_left(t,.30,.66)-.35*_swing(t,.51,.71,.93)
					float_lamp=-21.*_swing(t,.42,.69,.95)
					drift=33.*_swing(t,.04,.42,.71)
			# Even as the wrist rolls inward, let the bell drift out over
			# the fingers instead of covering the courier's eyes.
			drift=maxf(drift,-3.-41.*sin(wrist))
		3:
			match form:
				0: # The two landings of a running cat.
					pos.x=-247.*_left(t,0.,.36)-126.*_left(t,.35,.70)
					pos.y=-72.*_lift(t,0.,.35)-46.*_lift(t,.35,.69)
					lean=.19*sin(4.*PI*t)*_left(t,.48,.81)
					knee=-.57*_swing(t,.03,.20,.37)+.52*_swing(t,.35,.51,.69)
					heel=-.31*_swing(t,.01,.19,.35)+.70*_swing(t,.35,.55,.77)
					shoulder=.041*_swing(t,.50,.69,.82)
					wrist=-.43*_swing(t,.04,.20,.37)+.66*_swing(t,.29,.59,.90)
				1: # Slide to a stop, then flick the brush uphill.
					pos.x=-405.*_left(t,0.,.54)+63.*_swing(t,.27,.57,.94)
					pos.y=-13.*_lift(t,0.,.29)
					lean=.16*_left(t,.30,.55)-.11*_swing(t,.39,.60,.87)
					knee=-.45*_swing(t,.12,.31,.58)
					heel=.60*_left(t,.30,.56)
					shoulder=-.043*_swing(t,.33,.61,.83)
					wrist=.69*_left(t,.44,.67)-.53*_swing(t,.46,.68,.96)
				2: # Backward hop, the brush stays pointed at the other side.
					pos.x=119.*_left(t,0.,.44)-73.*_swing(t,.11,.43,.87)
					pos.y=-85.*_lift(t,.04,.53)
					lean=-.23*_swing(t,.01,.29,.54)+.15*_swing(t,.4,.62,.89)
					knee=.64*_swing(t,.04,.24,.50)
					heel=-.62*_swing(t,.07,.31,.52)
					wrist=.43*_left(t,.45,.81)
				3: # Write a hook with the tip, pause, then dart forward.
					pos.x=-130.*_left(t,.35,.66)+25.*_swing(t,.53,.70,.98)
					pos.y=-16.*_lift(t,.39,.70)
					lean=-.09*_swing(t,.02,.31,.49)+.085*_swing(t,.41,.68,.93)
					knee=.32*_swing(t,.11,.33,.56)-.39*_swing(t,.38,.54,.72)
					heel=.53*_swing(t,.43,.66,.85)
					shoulder=-.041*_swing(t,.04,.31,.50)
					wrist=.74*_swing(t,0.,.22,.48)-.53*_swing(t,.22,.44,.83)
	return {"move":pos,"lean":lean,"wrist":wrist,"leg":knee,"heel":heel,"lamp":lamp,"bell":Vector2(drift,float_lamp),"chest":shoulder}

static func _place_hero(body:Dictionary,h:int,style:int,t:float):
	var move=_courier(h,style,t)
	var home=body.box
	var shift=move.move
	var wrist=Rig.mark(home,Rig.HAND[h])
	var ankle=Rig.mark(home,Rig.BOOT[h])
	var heel=Rig.mark(home,Rig.HIND[h])
	var front=body.root*ankle
	var back=body.root*heel
	var knee=body.knee
	var calf=body.root
	var pivot=body.body if h==2 else (front if move.lean>0. else back)
	var rock=Rig.around(pivot,move.lean)
	if h!=2:
		var lowest=maxf(front.y,back.y)
		knee=knee*Rig.around(Rig.mark(home,KNEE[h]),move.leg)
		calf=calf*Rig.around(Rig.mark(home,CALF[h]),move.heel)
		front=knee*ankle
		back=calf*heel
		shift.y+=lowest-maxf((rock*front).y,(rock*back).y)
	var world=Transform2D(0.,shift)*rock
	var trunk=world
	if h!=2:trunk*=Rig.around(body.upper*Rig.mark(home,Rig.WAIST[h]),move.chest)
	var local=Transform2D(0.,-shift)
	body.box.position+=shift
	body.root=world*body.root*local
	body.knee=world*knee*local
	if h!=2 and (absf(move.leg)>.001 or absf(move.heel)>.001):
		body.heel=world*calf*local
	body.upper=trunk*body.upper*local
	body.tool=trunk*body.tool*Rig.around(wrist,move.wrist,move.bell*body.scale)*local
	body.lantern=trunk*body.lantern*Rig.around(Rig.mark(home,Vector2(54,146)),move.lamp)*local
	body.grip=trunk*body.grip
	body.tip=body.tool*Rig.mark(body.box,Rig.TIP[h])
	body.heart=trunk*body.heart
	body.body=trunk*body.body
	body.guard=trunk*body.guard
	body.airborne=h==2 or shift.y< -2.
	if h==1:
		body.hook=trunk*body.hook
		body.lamp=body.lantern*Rig.mark(body.box,Vector2(42,177))

static func family(id:int)->String:
	if id in range(11,17) or id>=100:return "keeper"
	if id in [10,21,22,23,39,40]:return "gears"
	var shape=Rig.ROSTER.get(id,Rig.ROSTER[0])[0]
	if shape in [Rig.Shape.LANTERN,Rig.Shape.DANCER,Rig.Shape.RAY]:return "float"
	if Rig.free_flight(id):return "wing"
	if id in range(30,48):return "elite"
	return "rush"

static func _place_enemy(actor:Dictionary,id:int,t:float,compact:bool):
	var branch=family(id)
	var shift=Vector2.ZERO
	var angle=0.
	match branch:
		"keeper":
			# The keeper has already had a full-screen entrance. Set the
			# weight down without running the reveal or its sound a second time.
			shift.x=54.*_left(t,.14,.71)
			shift.y=-31.*_left(t,.08,.61)
			angle=.034*_left(t,.15,.55)-.022*_swing(t,.33,.58,.9)
		"wing":
			shift.x=292.*_left(t,0.,.67)-44.*_swing(t,.42,.66,.96)
			shift.y=-61.*_left(t,0.,.51)+12.*_swing(t,.27,.58,.84)
			angle=-.21*_left(t,.21,.54)+.15*_swing(t,.31,.61,.91)
		"gears":
			shift.x=145.*_left(t,0.,.31)+90.*_left(t,.36,.60)+36.*_left(t,.62,.86)
			angle=.066*sin(t*PI*6.)*_left(t,.5,.95)
		"elite":
			shift.x=228.*_left(t,0.,.57)-40.*_swing(t,.41,.67,.91)
			shift.y=-57.*_lift(t,.08,.59)
			angle=.095*_left(t,.27,.60)-.066*_swing(t,.39,.61,.91)
		"float":
			shift.x=157.*_left(t,.04,.78)
			shift.y=-48.*_swing(t,.07,.39,.82)
			angle=-.079*sin(t*TAU)*_left(t,.52,.89)
		_:
			shift.x=293.*_left(t,.03,.65)-24.*_swing(t,.51,.66,.92)
			shift.y=-9.*_lift(t,.05,.32)-17.*_lift(t,.33,.65)
			angle=.106*_swing(t,.02,.31,.55)-.078*_swing(t,.39,.66,.90)
	# Leave headroom beneath the three fixed order plates.
	if compact:shift*=Vector2(.58,.42)
	if id in range(30,48):angle-=.032*_swing(t,.56,.71,.90)
	var pivot=actor.body
	var feet=Feet.SECOND.get(id,[]) if actor.phase==2 else []
	if feet.is_empty():feet=Feet.SOLES.get(id,[])
	if not actor.flying and not feet.is_empty():
		var lowest=-INF
		var rotated=-INF
		for pad in feet:
			var foot=actor.root*Rig.mark(actor.box,Vector2(pad[0],pad[1]))
			lowest=maxf(lowest,foot.y)
			rotated=maxf(rotated,(pivot+(foot-pivot).rotated(angle)).y)
		shift.y+=lowest-rotated
	var world=Rig.around(pivot,angle,shift)
	actor.box.position+=shift
	actor.root=world*actor.root*Transform2D(0.,-shift)
	for pin in ["body","fire","alt"]:actor[pin]=world*actor[pin]

# Align each animal's own landing key to its seat. Offsetting only the
# launch would let a later flying foe overtake a weight-bearing neighbour.
func _foe_clock(now:float,id:int)->Vector2:
	var strike=float(IMPACT[family(id)])
	var size=_order.size()
	var span=DURATION-STAGGER*maxi(0,size-1)
	var begin=_starts+STAGGER*int(_order.get(id,0))
	var contact=strike if size<2 else .64
	var t=clampf((now-begin)/span,0.,1.)
	var u=remap(t,0.,contact,0.,strike) if t<contact else remap(t,contact,1.,strike,1.)
	return Vector2(u,now-begin-contact*span)

func pose(now:float,s:Dictionary,hero:Dictionary,foe:Dictionary,compact:bool,a:Rect2=Rect2(),b:Rect2=Rect2()):
	if not active(now):return
	var elapsed=now-_starts
	if not compact:
		hero.entry_hero=int(s.hero)
		hero.entry_home=a if a.has_area() else hero.box
		_place_hero(hero,int(s.hero),variation,elapsed/DURATION)
	if not compact and not _order.is_empty():return
	foe.entry_home=b if b.has_area() else foe.box
	_place_enemy(foe,int(s.enemy),_foe_clock(now,int(s.enemy)).x,compact)

func _sample(seat:Rect2,h:int,age:float)->Dictionary:
	var body=Rig.hero(seat,h,_starts+age,true,Vector4.ZERO,false)
	_place_hero(body,h,variation,age/DURATION)
	return body

static func _sole(frame:Dictionary,h:int,front:bool)->Vector2:
	var joint=frame.knee if front else frame.get("heel",frame.root)
	return joint*Rig.mark(frame.box,Rig.BOOT[h] if front else Rig.HIND[h])

func cues(now:float,poses:Dictionary)->Dictionary:
	if not active(now):return {}
	var body=poses.get("player",{})
	if not body.has("entry_home"):return {}
	var h=int(body.entry_hero)
	var age=now-_starts
	var ground=body.get("ground",516.)
	var tip="lamp" if h==1 else "tip"
	var trail=PackedVector2Array()
	var grips=PackedVector2Array()
	var start=maxf(0.,age-.14)
	for i in 6:
		var sample=_sample(body.entry_home,h,lerpf(start,age,i/6.))
		trail.append(sample[tip])
		grips.append(sample.grip)
	trail.append(body[tip])
	grips.append(body.grip)
	var steps=STEPS[h][variation]
	var contacts=[]
	for i in steps.size():
		var time=steps[i].y*DURATION
		if age<time or age>time+.20:continue
		var beat=_sample(body.entry_home,h,time)
		var front=_sole(beat,h,true)
		var back=_sole(beat,h,false)
		var at=Vector2(front.x if front.y>=back.y else back.x,ground)
		contacts.append({"at":at,"age":age-time,"power":WEIGHT[h][variation][i]})
	var frame={"hero":h,"form":variation,"style":STYLES[h][variation],"t":age/DURATION,"age":age,
		"tip":body.tip,"grip":body.grip,"body":body.body,"front":_sole(body,h,true),"back":_sole(body,h,false),
		"face":body.upper*Rig.mark(body.box,FACE[h]),"face_radius":FACE_RADIUS[h]*body.scale,
		"ground":ground,"path":trail,"grips":grips,"steps":steps,"landings":contacts}
	if h==1:
		frame.lamp=body.lamp
		frame.hook=body.hook
	return frame

func enemy_cues(now:float,actor:Dictionary,poses:Dictionary)->Dictionary:
	if not active(now):return {}
	var current=poses.get("target",{})
	if not current.has("entry_home"):return {}
	var id=int(actor.enemy)
	var kind=family(id)
	var clock=_foe_clock(now,id)
	var drop=IMPACT[kind]
	var when=now-clock.y
	var compact=not _order.is_empty()
	var final=Rig.foe(current.entry_home,id,current.phase,when,true,Vector4.ZERO,false,compact)
	_place_enemy(final,id,drop,compact)
	var foot=Vector2(final.body.x,current.get("ground",554.))
	if not current.flying:
		var lowest=-INF
		for pad in Feet.SOLES.get(id,[]):
			var at=final.root*Rig.mark(final.box,Vector2(pad[0],pad[1]))
			if at.y>lowest:
				foot.x=at.x
				lowest=at.y
	return {"family":kind,"t":clock.x,"body":current.body,"fire":current.fire,
		"foot":foot,"age":clock.y,"flying":current.flying}
