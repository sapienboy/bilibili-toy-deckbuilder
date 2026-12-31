extends RefCounted
## Deterministic rigid-joint motion in the field's virtual units. All anchors use
## the illustrator's 300-square proof, irrespective of the source atlas size.
## No image transforms are applied other than placement, rotation and a single
## uniform fit. Physics, audio and targeting do not read or mutate this state.
const Score=preload("res://scripts/score.gd")
const Stroke=preload("res://scripts/stroke_form.gd")
const Targeting=preload("res://scripts/targeting.gd")
const Plates=preload("res://scripts/boss_plates.gd")
const BREATH=[2.29,1.57,1.92,2.64]
const WAIST=[Vector2(154,149),Vector2(157,162),Vector2(175,151),Vector2(158,173)]
const HAND=[Vector2(199,135),Vector2(223,146),Vector2(234,67),Vector2(218,139)]
const TIP=[Vector2(294,87),Vector2(251,143),Vector2(235,26),Vector2(292,110)]
const HEART=[Vector2(162,103),Vector2(157,106),Vector2(180,100),Vector2(156,135)]
const BOOT=[Vector2(222,280),Vector2(222,274),Vector2(239,273),Vector2(216,273)]
const HIND=[Vector2(38,284),Vector2(49,284),Vector2(141,282),Vector2(75,276)]
const LAUNCH=[Vector2(76,-5),Vector2(21,0),Vector2(23,-16),Vector2(49,-18)]
const LOAD=.34
const FLIGHT=.152

enum Shape {CRAB, WING, LANTERN, FISH, DANCER, RAY, SERPENT, SWORD, SPEAR, COG, FOX, GIANT}
# Body family, point of attack, center of mass, cadence and horizontal hinge.
# Coordinates are taken on the cutout as it is rendered, not on a sprite sheet.
const ROSTER={
	0:[Shape.CRAB,58,222,124,154,2.6,149],
	1:[Shape.WING,13,135,132,170,3.2,138],
	2:[Shape.CRAB,29,214,150,153,1.9,126],
	3:[Shape.LANTERN,134,113,140,99,1.7,144],
	4:[Shape.FISH,9,197,153,151,2.5,139],
	5:[Shape.DANCER,36,118,142,113,1.5,180],
	6:[Shape.RAY,52,154,112,151,2.3,137],
	7:[Shape.SERPENT,49,118,142,143,1.8,137],
	8:[Shape.SWORD,14,261,124,122,1.7,92],
	9:[Shape.SPEAR,15,129,167,155,3.3,164],
	10:[Shape.COG,48,185,144,142,5.1,148],
	11:[Shape.CRAB,47,244,124,168,1.58,181],
	12:[Shape.WING,82,128,129,158,2.31,120],
	13:[Shape.DANCER,30,112,138,144,1.34,156],
	14:[Shape.GIANT,37,190,146,141,1.18,165],
	15:[Shape.RAY,52,166,143,142,1.25,148],
	16:[Shape.SERPENT,56,115,135,131,1.68,169],
	17:[Shape.CRAB,30,254,144,164,2.17,149],
	18:[Shape.SPEAR,42,121,125,148,3.05,136],
	19:[Shape.WING,13,159,125,148,3.84,131],
	20:[Shape.DANCER,19,199,134,140,1.79,151],
	21:[Shape.FISH,15,145,139,148,2.68,145],
	22:[Shape.COG,25,155,161,173,3.72,156],
	23:[Shape.SPEAR,46,34,144,161,1.98,151],
	24:[Shape.LANTERN,56,175,139,99,1.36,145],
	25:[Shape.RAY,43,147,133,133,2.67,133],
	26:[Shape.FISH,17,187,148,152,2.34,157],
	27:[Shape.SERPENT,43,140,125,159,2.09,138],
	28:[Shape.FOX,30,196,135,175,3.67,128],
	29:[Shape.LANTERN,42,110,160,96,1.93,146],
	30:[Shape.SPEAR,51,60,156,154,1.83,142],
	31:[Shape.CRAB,51,194,135,144,2.17,143],
	32:[Shape.WING,16,132,149,126,2.63,148],
	33:[Shape.SPEAR,19,201,143,146,2.72,116],
	34:[Shape.FISH,12,212,152,133,2.15,145],
	35:[Shape.WING,23,97,148,147,1.85,142],
	36:[Shape.DANCER,23,103,119,140,2.06,131],
	37:[Shape.LANTERN,140,128,142,133,1.66,146],
	38:[Shape.SWORD,22,87,148,134,2.36,148],
	39:[Shape.COG,43,167,157,150,3.42,165],
	40:[Shape.FISH,17,119,144,134,1.78,137],
	41:[Shape.CRAB,34,216,153,156,1.41,165],
	42:[Shape.RAY,99,137,134,144,1.28,149],
	43:[Shape.LANTERN,77,77,129,94,1.89,151],
	44:[Shape.FISH,25,116,135,142,2.32,144],
	45:[Shape.SERPENT,56,137,128,163,1.66,157],
	46:[Shape.SWORD,115,173,124,114,1.96,95],
	47:[Shape.LANTERN,104,131,140,128,1.54,136],
	100:[Shape.CRAB,55,218,136,145,1.72,180],
	101:[Shape.CRAB,59,238,138,137,1.29,171],
	102:[Shape.WING,100,131,124,149,2.13,138],
	103:[Shape.WING,98,136,127,149,2.45,138],
	104:[Shape.DANCER,44,118,137,144,1.56,150],
	105:[Shape.DANCER,47,127,138,143,1.45,150],
	106:[Shape.GIANT,33,189,143,144,1.26,142],
	107:[Shape.GIANT,33,193,149,152,1.34,146],
	108:[Shape.RAY,52,169,145,141,1.07,148],
	109:[Shape.RAY,49,167,146,149,1.47,150],
	110:[Shape.SERPENT,53,108,139,143,1.87,157],
	111:[Shape.SERPENT,55,124,134,140,2.07,162],
	112:[Shape.GIANT,50,194,145,139,1.67,168]
}
const OLD_HIGH={
	11:[Vector2(56,236),Vector2(150,162),Vector2(150,99)],
	12:[Vector2(55,124),Vector2(141,151),Vector2(184,105)],
	13:[Vector2(57,208),Vector2(139,141),Vector2(242,209)],
	14:[Vector2(32,246),Vector2(149,159),Vector2(252,216)],
	15:[Vector2(84,170),Vector2(168,168),Vector2(120,162)],
	16:[Vector2(60,137),Vector2(136,122),Vector2(96,192)]
}
static func _reveals()->Dictionary:
	var poses=OLD_HIGH.duplicate()
	for id in poses:
		var model=Plates.marks(id,2)
		if not model.is_empty():poses[id]=model.slice(0,3)
	return poses

static var HIGH=_reveals()
const SECOND_TIP={
	0:Vector2(104,217),2:Vector2(93,233),5:Vector2(150,137),10:Vector2(252,192),
	11:Vector2(175,91),12:Vector2(133,148),13:Vector2(236,196),14:Vector2(153,71),
	15:Vector2(141,131),16:Vector2(114,150),17:Vector2(129,253),23:Vector2(157,206),
	30:Vector2(120,232),31:Vector2(206,188),34:Vector2(82,230),36:Vector2(210,156),
	38:Vector2(164,214),39:Vector2(126,219),41:Vector2(96,233),44:Vector2(38,157),
	100:Vector2(144,96),101:Vector2(78,82),102:Vector2(111,172),103:Vector2(199,201),
	104:Vector2(229,203),105:Vector2(241,175),106:Vector2(150,82),107:Vector2(159,95),
	108:Vector2(140,137),109:Vector2(150,141),110:Vector2(119,151),111:Vector2(118,156)
}
const FLY=[Shape.LANTERN,Shape.RAY,Shape.FISH,Shape.DANCER]
# Vertical motion, lateral motion, resting angle, strike angle, displacement.
const TRAITS=[
	Vector4(.35,.7,.011,.062), Vector4(8.0,3.4,.034,.104),
	Vector4(7.5,5.0,.025,.063), Vector4(5.2,5.0,.039,.091),
	Vector4(4.6,3.1,.022,.074), Vector4(6.6,4.1,.037,.086),
	Vector4(4.1,4.2,.022,.081), Vector4(.6,1.0,.018,.081),
	Vector4(.4,.86,.015,.066), Vector4(4.7,1.8,.023,.080),
	Vector4(.95,1.6,.022,.087), Vector4(.3,.65,.008,.042)
]
const THRUST=[25.,43.,12.,51.,13.,31.,31.,39.,24.,28.,44.,18.]

static func free_flight(foe:int)->bool:
	if foe==106 and Plates.available(foe):return true
	if foe in [5,22,32,35,45]:return false
	if foe in [1,10,12,16,19,27,39] or foe in range(102,106) or foe>=108:return true
	return ROSTER.get(foe,ROSTER[0])[0] in FLY

static func mark(r:Rect2,v:Vector2)->Vector2:
	return r.position+v*r.size/300.

static func around(origin:Vector2,angle:float,offset:Vector2=Vector2.ZERO)->Transform2D:
	return Transform2D(angle,origin+offset-origin.rotated(angle))

static func _ramp(value:float)->float:
	var u=clampf(value,0,1)
	return u*u*(3.-2.*u)

static func _arc(t:float,start:float,peak:float,stop:float)->float:
	if t<=start or t>=stop:return 0.
	if t<=peak:return _ramp((t-start)/(peak-start))
	return 1.-_ramp((t-peak)/(stop-peak))

# x loads, y drives, z settles past the resting point, w recoils on contact.
static func _effort(t:float,hit:float,weight:float=1.)->Vector4:
	if t<=0 or t>hit+.43:return Vector4.ZERO
	return Vector4(
		_arc(t,0.,hit*LOAD,hit*.75),
		_arc(t,hit*.29,hit*.96,hit+.087+.096*weight),
		_arc(t,hit+.057,hit+.14+.055*weight,hit+.24+.103*weight),0)

static func _hit(t:float,beat:float)->float:
	return _arc(t,beat-.004,beat+.041,beat+.172)

static func stopped(e:Dictionary,index:int)->bool:
	if e.loss==0:return true
	if index==0 and e.get("pierced",0)>0:return false
	return e.guard+e.get("pierced",0)>=(index+1)*e.power

static func cracked(e:Dictionary,index:int)->bool:
	if index==0 and e.get("pierced",0)>0:return false
	var armor=maxi(0,e.guard+e.get("pierced",0)-index*e.power)
	return e.loss>0 and armor>maxi(0,e.get("cut",0)-index*e.power) and armor<e.power

static func first_wound(e:Dictionary)->float:
	if e.loss<=0 or e.power<=0 or e.hits<=0 or e.get("pierced",0)>0:return Score.FOE_HIT
	var strike=mini(e.hits-1,floori(float(e.guard)/e.power))
	return Score.FOE_HIT+strike*Score.FOLLOW+(.036 if cracked(e,strike) else 0.)

static func _receive(e:Dictionary,t:float)->float:
	var k=0.
	for n in e.hits:
		var blocked=stopped(e,n)
		var at=Score.FOE_HIT+n*Score.FOLLOW+(.036 if cracked(e,n) else 0.)
		k=maxf(k,_hit(t,at)*(.46 if blocked else 1.))
	return k

static func courier_beat(e:Dictionary,t:float)->Vector4:
	if t<0 or t>1.:return Vector4.ZERO
	if e.action=="end":
		var hurt=0.
		if e.get("voices",[]).is_empty():hurt=_receive(e,t)
		else:
			for voice in e.voices:hurt=maxf(hurt,_receive(voice,t+e.time-voice.time))
		var brace=_arc(t,.03,.176,.38) if e.guard>0 else 0.
		return Vector4(brace*.26,_arc(t,.34,.49,.685)*.59 if e.reply>0 else 0.,0.,hurt)
	var result=_effort(t,e.hit_time,[.54,1.25,.94,.72][int(e.hero)])
	# The courier plants a foot before the leading shoulder, hand and
	# blade complete the stroke. Short thrusts settle faster than cuts.
	if e.attack:
		var beat=e.hit_time
		match int(e.get("form",0)):
			1:
				result.x=1.04*_arc(t,0.,beat*.33,beat*.64)
				result.y=1.12*_arc(t,beat*.31,beat*.88,beat+.16)
				result.z=_arc(t,beat+.036,beat+.161,beat+.36)
			2:
				result.x=1.14*_arc(t,0.,beat*.36,beat*.67)
				result.y=1.20*_arc(t,beat*.41,beat*.81,beat+.14)
				result.z=_arc(t,beat+.025,beat+.138,beat+.316)
		if e.hero==1:
			result.x*=1.12
			result.y=1.16*_arc(t,beat*.32,beat*.98,beat+.225)
			result.z=_arc(t,beat+.061,beat+.209,beat+.407)
		if e.strikes>1:
			for i in range(1,e.strikes):
				var release=beat+i*Score.FOLLOW
				result.y+=.20*_arc(t,release-.03,release,release+.057)
	elif e.get("watch",false) and not e.attack:
		var lift=_arc(t,0.,e.hit_time*.62,e.hit_time+.207)
		result=Vector4(.79*lift,.13*lift,.62*_arc(t,.17,.29,.49),0.)
	elif not e.attack:result*=.57 if e.art else .34
	if e.has("posture"):
		var beat=e.hit_time
		var load=beat*e.load_time
		var power=e.pressure
		var preparing=e.posture in ["step","parry"] or not e.attack
		var pull=_arc(t,0.,load,load+beat*.41)
		var push=_arc(t,.84*load,beat*.89,beat+.11+power*.09)
		var settle=_arc(t,beat+.052,beat+.163,beat+.30+power*.08)
		result=Vector4(pull*power,push*power,settle*.76,0.)
		if preparing:
			result.x*=.68
			result.y*=.39 if e.posture!="step" else .59
		if e.strikes>1 and e.attack:
			for i in range(1,e.strikes):
				var at=beat+i*Score.FOLLOW
				result.y+=.47*_arc(t,at-.042,at-.008,at+.051)
			result.z*=smoothstep(beat+(e.strikes-2)*Score.FOLLOW,beat+(e.strikes-1)*Score.FOLLOW,t)
	if e.art:
		var branch=e.get("branch",-1)
		var hold=_arc(t,0.,e.hit_time*.89,e.hit_time+.24)
		if e.hero==0:
			# Three preparations: lift the tip, draw the point back or
			# trace a rising star. None of them makes contact on its own.
			if branch==0:result.x+=hold*.53
			elif branch==1:result=Vector4(.26*hold,.10*hold,.91*hold,0.)
			elif branch==2:result=Vector4(.76*hold,result.y*.38,result.z,0.)
		elif e.hero==1 and branch==0:result.x+=.56*hold
		elif e.hero==2 and branch==2:result.z+=.72*hold
		elif e.hero==3 and branch!=2:result.x+=.47*hold
	if e.hp<0:result.w=_hit(t,e.hit_time+.046)
	return result

static func visitor_beat(e:Dictionary,t:float)->Vector4:
	if t<0 or t>1.:return Vector4.ZERO
	var s=Vector4.ZERO
	if e.action=="end":
		if not e.ink_kill:
			if e.interrupted:s.x=.71*_arc(t,.012,.13,.42)
			elif e.hits>0:
				s=_effort(t,Score.FOE_HIT,1.1)
				var launch=Score.FOE_HIT-FLIGHT
				match e.get("pattern",""):
					"claw","fang","venom","jaw":
						s.x=1.12*_arc(t,0.,launch*.72,launch*1.54)
						s.y=1.14*_arc(t,launch*.67,launch+.06,Score.FOE_HIT+.115)
					"guard","smash","hollow","reef":
						s.x*=1.22
						s.y=1.28*_arc(t,launch*.91,Score.FOE_HIT,Score.FOE_HIT+.21)
					"flap","steel","spark","arrow":
						s=_effort(t,launch+.041,.61)
				for i in range(1,e.hits):
					var beat=launch+i*Score.FOLLOW
					s.y+=.16*_arc(t,beat-.035,beat+.012,beat+.052)
			else:s=_effort(t,Score.FOE_HIT,.83)*.47
		if e.has("partner_impact"):s.w=_hit(t,e.partner_impact)
		if e.reply>0:s.w=maxf(s.w,_hit(t,e.get("counter_time",Score.REFLECT)))
		if e.ink>0:s.w=maxf(s.w,_hit(t,.07))
		if e.get("deferred_target",-1)>=0:s.w=maxf(s.w,_hit(t,e.deferred_at))
	elif e.attack:
		for n in e.strikes:
			s.w=maxf(s.w,_hit(t,e.foe_time+n*Score.FOLLOW)*(1. if n==0 else .71))
	return s

static func beats(events:Array,time:float,player:bool)->Vector4:
	var result=Vector4.ZERO
	for i in range(events.size()-1,maxi(-1,events.size()-4),-1):
		var e=events[i]
		var age=time-float(e.time)
		if age<0 or age>1.:continue
		var value=courier_beat(e,age) if player else visitor_beat(e,age)
		# When tapping rapidly the previous weapon must be able to complete
		# its arc. Cross-fade its momentum over the next wind-up.
		var weight=1.
		if i<events.size()-1:
			weight=1.-_ramp((time-float(events[i+1].time))/.152)
			result.w=maxf(result.w,value.w)
		result.x=maxf(result.x,value.x*weight)
		result.y=maxf(result.y,value.y*weight)
		result.z=maxf(result.z,value.z*weight)
		result.w=maxf(result.w,value.w)
	return result

static func player_travel(h:int,f:Vector4,tall:bool)->Vector2:
	var scale=.62 if tall else 1.
	var surge=LAUNCH[h]
	var x=surge.x*(f.y-.27*f.x-.146*f.z)-[16.,6.,11.,18.][h]*f.w
	var y=surge.y*f.y-[3.,.6,4.,5.][h]*f.w
	# A landing follows an upward stroke. Never drive boots through the deck.
	return Vector2(x*scale,minf(0.,y))

static func enemy_travel(id:int,f:Vector4,tall:bool)->Vector2:
	var profile=ROSTER.get(id,ROSTER[0])
	var kind=profile[0]
	var air=free_flight(id)
	var recoil=20.*f.w if air else 12.*f.w
	var x=(recoil+THRUST[kind]*(.27*f.x-f.y+.11*f.z))*(.61 if tall else 1.)
	var y=(-10.*f.x+6.*f.y-3.*f.z-7.*f.w) if air else -3.*f.w
	if id==28:y-=18.*f.y
	return Vector2(x,y)

static func current_form(events:Array,time:float)->int:
	for i in range(events.size()-1,-1,-1):
		if time>=events[i].time:return events[i].get("form",0)
	return 0

# Radians at the wrist and horizontal step in local units. A guarded
# counter can follow a backstep without turning the guard into an attack.
static func accent(events:Array,time:float)->Vector2:
	var offset=Vector2.ZERO
	for i in range(events.size()-1,maxi(-1,events.size()-4),-1):
		var e=events[i]
		if not e.has("posture"):continue
		var age=time-e.time
		if age<=0. or age>.87:continue
		var beat=e.hit_time
		var held=_arc(age,0.,beat*.84,beat+.31)
		var roll=0.
		var step=0.
		match e.posture:
			"step":
				step=-96.*held*e.pressure
				roll=-.24*held
			"parry":
				step=-31.*held
				roll=[-.69,-.44,.31][e.form]*held
			"lift":
				if not e.attack:roll=-.44*held
			"thrust":
				step=12.*held
		if e.attack and e.form!=2:
			for hit in range(1,e.strikes):
				var next=beat+hit*Score.FOLLOW
				var sign_y=-1. if e.form==0 else 1.
				var sweep=(.68 if hit%2 else -.41) if e.strikes>3 else (1. if hit%2 else -.31)
				roll+=sign_y*sweep*_arc(age,next-.066,next,next+.087)
		var blend=1. if i==events.size()-1 else 1.-_ramp((time-events[i+1].time)/.152)
		offset+=Vector2(roll,step)*blend
	return offset

static func hero(r:Rect2,h:int,time:float,motion:bool,beat:Vector4,tall:bool,form:int=0,accent_motion:Vector2=Vector2.ZERO)->Dictionary:
	var z=r.size.x/300.
	var f=beat if motion else Vector4.ZERO
	var breath=time*BREATH[h]+.89*h
	var air=(sin(breath)+.18*sin(2.*breath-.4)) if motion else 0.
	var coast=sin(breath-.72) if motion else 0.
	var lean=f.y-.59*f.x-.22*f.z
	var drift=player_travel(h,f,tall)
	if motion and h==0:drift.x+=accent_motion.y*(.62 if tall else 1.)
	if h==2:drift+=Vector2(2.1*coast,-4.5*air-3.1)*z if motion else Vector2.ZERO
	r.position+=drift
	var root_angle=[.006,.003,.010,.008][h]*coast+[.084,.038,.042,.064][h]*lean-[.026,.014,.029,.037][h]*f.w
	var hinge=BOOT[h] if root_angle>=0. else HIND[h]
	var lower=around(mark(r,hinge),root_angle)
	var chest_angle=air*[.017,.015,.008,.022][h]+lean*[.031,.019,.026,.023][h]-f.w*.014
	if h==2:chest_angle=0.
	var lift=(-air*[1.8,2.25,0.,2.15][h]+.59*f.x-1.25*f.y)*z
	var upper=lower*around(mark(r,WAIST[h]),chest_angle,Vector2(0,lift))
	if h==2:upper=lower
	var flex=coast*[.032,.0,.046,.048][h]
	match h:
		0:
			# The blade rests at -27 degrees. A thrust levels it with the
			# forearm, while rising and falling cuts start on opposite sides.
			flex+=[-.53,.83,.09][form]*f.x+[.74,-.59,.31][form]*f.y+[-.24,.22,-.13][form]*f.z
			if motion:flex=clampf(flex+accent_motion.x,-.74,1.03)
		2:flex+=[-.14,.19,-.07][form]*f.x+[.23,-.21,.33][form]*f.y-.08*f.z
		3:flex+=[-.47,.36,-.23][form]*f.x+[.48,-.43,.16][form]*f.y-.15*f.z
	var bob=Vector2.ZERO
	if h==2:bob=Vector2(2.*coast,-2.3-2.8*air-6.2*f.x+2.*f.y)*z if motion else Vector2.ZERO
	var hand=mark(r,HAND[h])
	var tool=upper*around(hand,flex,bob)
	var lantern=upper
	if motion and h==1:
		# A brass lamp pendulum hangs from the rear carabiner, not the deck.
		var lag=sin(breath-.43)
		lantern=upper*around(mark(r,Vector2(54,146)),.072*lag-.12*f.x+.21*f.y-.103*f.z-.11*f.w)
	var tip=tool*mark(r,TIP[h])
	var grip=upper*hand
	var knee=lower*around(mark(r,Vector2(201,226)),-.20*f.x-.095*f.y+.038*f.z)
	var center=upper*mark(r,HEART[h])
	var result={"box":r,"knee":knee,"root":lower,"upper":upper,"tool":tool,"grip":grip,"tip":tip,"heart":center,"lantern":lantern,
		"guard":center+Vector2([111,127,98,105][h],17)*z,"air":air,"beat":f,"scale":z,
		"body":upper*mark(r,Vector2(156,147)),"airborne":h==2 or drift.y< -2.}
	if h==1:
		result.hook=upper*mark(r,Vector2(54,146))
		result.lamp=lantern*mark(r,Vector2(42,177))
	return result

static func foe(r:Rect2,id:int,phase:int,time:float,motion:bool,beat:Vector4,tall:bool,compact:bool=false)->Dictionary:
	var f=beat if motion else Vector4.ZERO
	var profile=ROSTER.get(id,ROSTER[0])
	var kind=profile[0]
	var profile_motion=TRAITS[kind]
	var flying=free_flight(id)
	var z=r.size.x/300.
	var wave=time*profile[5]*(1.092 if phase>1 else 1.)+fmod(id*2.417,TAU)
	var air=sin(wave)+.14*sin(wave*2.+1.) if motion else 0.
	var tide=sin(wave*.87+.68) if motion else 0.
	var position=enemy_travel(id,f,tall)
	if compact:position*=.63 if tall else .85
	if flying:
		position+=Vector2(profile_motion.y*tide,-profile_motion.x*air)*minf(1.12,z+.32)
	else:position.x+=profile_motion.y*tide
	var angle=(profile_motion.z if flying else minf(profile_motion.z,.012))*tide
	angle+=profile_motion.w*(f.x*.77-f.y+.22*f.z+.84*f.w)
	var boot=150. if flying else (Targeting.SCALE[id][1]*300. if id<Targeting.SCALE.size() else 281.)
	var model=Plates.marks(id,phase)
	if not model.is_empty():
		if id==100:boot=282.
		elif id==101:boot=287.
		elif id==107:boot=278.
		elif id==112:boot=293.
		elif id==11:
			# The broken bell sits slightly higher on the second shell.
			boot=279. if phase>1 else 286.
			position.y+=(288.-boot)*z
	# Keep the pivot on the source baseline while carrying a weapon forward.
	if not flying:position.y-=absf(sin(angle))*r.size.y*.23
	r.position+=position
	var root=around(mark(r,Vector2(profile[6],boot)),angle)
	var launch=Vector2(profile[1],profile[2])
	var chest=Vector2(profile[3],profile[4])
	var other=SECOND_TIP.get(id,launch)
	if not model.is_empty():
		launch=model[0]
		chest=model[1]
		other=model[2]
	elif phase>1 and id in HIGH:
		launch=HIGH[id][0]
		chest=HIGH[id][1]
		other=HIGH[id][2]
	var emit=root*mark(r,launch)
	var impact=root*mark(r,chest)
	return {"id":id,"box":r,"root":root,"fire":emit,"alt":root*mark(r,other),"body":impact,"local":launch,
		"family":kind,"phase":phase,"air":air,"beat":f,"wave":wave if motion else .39,"flying":flying,"scale":z}

static func secondary_socket(kind:String,index:int,id:int=-1)->bool:
	# The second socket on a keeper crab is its bell, not a second claw.
	if kind=="slash" and id in [11,100,101]:return false
	return index%2==1 or (index==0 and kind in ["bell","dial","swallow","wind"])

# Move the whole painted cutout, its hinge and sockets together. Its gauge,
# selection region and original formation lane remain in their home slots.
static func advance(frame:Dictionary,player:Dictionary,events:Array,time:float,id:int):
	if events.is_empty() or id in range(11,17) or id>=100:return
	for i in range(events.size()-1,-1,-1):
		var e=events[i]
		if e.action!="end" or e.enemy!=id or e.hits==0 or e.interrupted or e.ink_kill:continue
		if not Stroke.closes(id,e.kind,e.pattern):continue
		var age=time-e.time
		var contact=Score.FOE_HIT
		var last=contact+(e.hits-1)*Score.FOLLOW
		if age<0. or age>=last+.31:continue
		var approach=smoothstep(.046,contact-.012,age)
		var retreat=smoothstep(last+.038,last+.31,age)
		var reach=approach-retreat
		var stop=player.guard if stopped(e,0) else player.heart
		# Reserve the courier's full reach. A second attacker enters on
		# a different vertical line, without moving either nameplate.
		var distance=maxf(player.tip.x,player.heart.x+player.box.size.x*.40)
		var goal=Vector2(maxf(stop.x+51.,distance+21.),stop.y+38.)
		if e.formation:goal+=Vector2(23.,[-21.,34.,-43.][e.target_idx])
		# A claw may alternate, a beak dives and a boot never goes
		# below the dock. Keep a constant arc on the way back.
		var socket_at=frame.fire
		if e.hits>1 and id in [0,17,31]:
			var cross=smoothstep(contact+.007,contact+Score.FOLLOW-.004,age)
			socket_at=socket_at.lerp(frame.alt,cross)
		if not frame.flying:goal.y=minf(goal.y,socket_at.y)
		var jump=20. if id in [2,4,8,10,21,23,30,38,46] else 42.
		var leap=-jump*(sin(PI*approach)+.61*sin(PI*retreat))
		var delta=(goal-socket_at)*reach+Vector2(18.*_arc(age,0.,.059,.123),leap)
		frame.box.position+=delta
		frame.root=Transform2D(0.,delta)*frame.root*Transform2D(0.,-delta)
		for pin in ["body","fire","alt"]:frame[pin]+=delta
		frame.melee=true
		frame.reach=reach
		return

static func socket(rig:Dictionary,kind:String,index:int)->Vector2:
	return rig.alt if secondary_socket(kind,index,rig.get("id",-1)) else rig.fire
