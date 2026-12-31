extends "res://scripts/duel_plane.gd"
## The source of every stroke is measured on the animated cast, and its end
## comes from the resolved combat target, including a keeper's moving parts.
## There is no per-frame RNG or particle time outside the battle clock.
const FIRE=Color("ff6232")
const HONEY=Color("ffbd48")
const CREAM=Color("fff1ba")
const WHITE=Color("ffffeb")
const DEEP=Color("54142a")
const FOAM=Color("bcfff6")
const JADE=Color("31dfde")
const BLUE=Color("10577e")
const VIOLET=Color("b089ff")
const PLUM=Color("461963")
const CHARCOAL=Color("132339")
const BASE=[FIRE,JADE,VIOLET,HONEY]
const ATTACK=["blade","wave","brush","ink","wind","pulse","counter","dot","breath"]

const Pair=preload("res://scripts/pair_light.gd")
const Entry=preload("res://scripts/arrival_light.gd")
const Visitor=preload("res://scripts/visitor_light.gd")
const Hazard=preload("res://scripts/hazard_motion.gd")
const Courier=preload("res://scripts/courier_light.gd")

func paint(p,camera:Camera3D,area:Rect2,tracks:Array,opening:Dictionary={}):
	if screen==null or (tracks.is_empty() and opening.is_empty()) or not p._motion or p._help_layer:
		clear()
		return
	begin(camera,area)
	Entry.paint(self,opening)
	for a in tracks:
		if a.age<0. or a.impact>.46:continue
		if a.get("interrupted",false) or a.weight<=0.:
			if a.has("hazard"):Hazard.paint(self,a)
			continue
		var start=_points.size()
		var tone=_tint(a)
		var gesture=Visitor.gesture(a) if a.enemy_side and a.enemy!=112 and a.style in ATTACK else ""
		# On a pure wind-up the threads themselves are the cast. There
		# is no second hit or unrelated spiral at the puppeteer's chest.
		var cast=a.has("hazard") and a.style=="charge"
		if cast:Hazard.paint(self,a)
		elif a.enemy_side and a.enemy==112 and a.style in ATTACK:
			preload("res://scripts/day_seal_ink.gd").paint(self,a)
		elif a.style in ["crossfire","backstitch"]:Pair.paint(self,a)
		elif not gesture.is_empty():Visitor.paint(self,a,gesture)
		elif a.style in ATTACK:
			if a.impact<.21:
				match a.style:
					"blade":_sword(a,tone)
					"wave","wind":_surf(a,tone)
					"brush","ink":_arabesque(a,tone)
					"pulse","counter":_resonate(a,tone)
					"breath":_exhale(a,tone)
			if a.impact>=0.:_contact(a,tone)
		else:_kindle(a,tone)
		if _points.size()>start:hits.append(a)
		if a.has("hazard") and not cast:Hazard.paint(self,a)
	end(p,area)

func _tint(a:Dictionary)->Color:
	if a.style=="ward" or a.guarded:return JADE
	if a.style=="heal":return Color("85ffc7")
	if a.style=="dot":return VIOLET
	if a.style=="counter":return HONEY
	if not a.enemy_side:return BASE[a.hero]
	if a.style=="ink":return Color("c978ff")
	if a.style=="wave":return Color("38dbf6")
	if a.style=="wind":return Color("bddaff")
	if a.pattern in ["frost","snow","drain"]:return Color("6ffaff")
	if a.pattern=="spark":return Color("95dcff")
	if a.style=="pulse":return Color("ffae49")
	return FIRE

func _roll(i:int,seed_value:int=0)->float:
	return fposmod(sin(float(i+seed_value*17)*127.1+17.03)*43137.813,1.)

func _curve(a:Vector2,b:Vector2,c:Vector2,n:int=18)->PackedVector2Array:
	var points=PackedVector2Array()
	for j in n+1:
		var u=float(j)/n
		points.append(a.lerp(b,u).lerp(b.lerp(c,u),u))
	return points

func _ellipse(at:Vector2,r:Vector2,rot:float,start:float,span:float,n:int=23)->PackedVector2Array:
	var points=PackedVector2Array()
	for j in n+1:
		var t=start+span*j/n
		points.append(at+(Vector2.from_angle(t)*r).rotated(rot))
	return points

func _live(a:Dictionary,duration:float=.164)->float:
	return smoothstep(.055,.42,a.u)*(1.-smoothstep(.0,duration,a.impact))

func _reach(a:Dictionary)->float:
	return pow(clampf((a.u-.235)/.765,0.,1.),1.32)

func _hot(path:PackedVector2Array,w:float,tone:Color,alpha:float,depth:float,phase:float=0.,shade:Color=DEEP):
	if alpha<.012:return
	strip(path,w*2.75,Color(tone,alpha*.28),6.,depth)
	strip(path,w*1.08,Color(shade,alpha*.68),3.,depth,phase,.018,.54)
	strip(path,w,Color(tone,alpha),0.,depth,phase,.019,.54)
	strip(path,maxf(.9,w*.245),Color(CREAM,alpha*.94),5.,depth,phase,.045,.54)

func _gleam(at:Vector2,angle:float,size:float,tone:Color,power:float):
	if power<.014:return
	glow(at,Vector2(size*1.55,size*.84),tone,.59*power,angle)
	glow(at,Vector2(size*.87,size*.39),CREAM,.56*power,angle)
	for j in 2:
		var axis=Vector2.from_angle(angle+j*PI*.5)
		var r=size*(.36 if j else .9)
		fleck(at,axis*r,2.25,Color(WHITE,power),1.)
		fleck(at,axis*r*.68,1.1,Color(WHITE,power),1.)

func _wrist(a:Dictionary,tone:Color,alpha:float):
	var trail=a.points
	if not a.enemy_side:Courier.Flow.departure(self,a,tone)
	if not a.enemy_side and a.hero==0:
		for j in range(trail.size()-1,-1,-1):
			if trail[j].x<a.grip.x+14.:
				trail=trail.slice(j+1)
				break
	if trail.size()>2 and trail[0].distance_to(a.tip)>7.:
		strip(trail,13.*a.weight,Color(tone,alpha*.46),6.,0.,a.age*2.)
		if a.enemy_side or a.hero!=0:strip(trail,2.5*a.weight,Color(CREAM,alpha*.52),5.,0.,0.,.14,.95)
	var pressure=smoothstep(.0,.30,a.u)*(1.-smoothstep(-.043,.077,a.impact))
	_glint(a.grip,a.tip,tone,pressure)

func _glint(grip:Vector2,tip:Vector2,tone:Color,strength:float):
	if strength<.012:return
	var axis=tip-grip
	if axis.length_squared()<25:return
	var edge=grip.lerp(tip,.59)
	glow(edge,Vector2(axis.length()*.86,17.),tone,.52*strength,axis.angle())
	_gleam(tip,axis.angle(),32.,tone,.74*strength)

func _sword(a:Dictionary,tone:Color):
	var alpha=_live(a)
	if alpha<.008:return
	var travel={} if a.enemy_side else Courier.Flow.stroke(self,a)
	var reach=_reach(a) if a.enemy_side else travel.open
	var tip:Vector2=a.tip if a.enemy_side else travel.tip
	var target:Vector2=a.target
	var axis=tip.direction_to(target) if a.enemy_side else travel.axis
	var n=Vector2(-axis.y,axis.x)
	var size=a.weight*(1.15 if a.critical else 1.)
	if not a.enemy_side:size*=lerpf(.44,1.,reach)*(1. if a.hit==0 else .79)
	var t=a.age*12.
	var extension=clampf(a.impact/.15,0.,1.)
	_wrist(a,tone,alpha)
	if reach<.01:return
	if not a.enemy_side and Courier.sword(self,a,axis,n,reach,alpha,travel):return
	var sign_y=-1. if a.form==1 else 1.
	var center=tip.lerp(target,reach) if a.enemy_side else travel.end
	# Thrust is the extension of the edge, never a missile. All the
	# filaments start on steel and reunite at the point of contact.
	if a.form==2 and not a.enemy_side:
		center+=axis*extension*85.
		var tail=tip
		var cut=_curve(tail,(tail+center)*.5-n*12.*size,center)
		_hot(cut,12.*size,tone,alpha,.06,t)
		for side in [-1.,1.]:
			var edge=_curve(center,center.lerp(tail,.38)+n*size*5.*side,tail+n*size*24.*side,12)
			strip(edge,4.*size,Color(HONEY,alpha*.71),0.,.08*side,t,.01)
			strip(edge,1.29,Color(CREAM,alpha*.81),5.,.08*side,t)
		_gleam(center,axis.angle(),53.*size,HONEY,alpha)
		if a.impact>=-.036:
			var pierce=1.-smoothstep(.005,.15,a.impact)
			glow(center,Vector2(182,8)*size,WHITE,.90*pierce,axis.angle())
	else:
		# A turning wrist drives an oblique open crescent. The displaced
		# ridgeline sweeps towards the camera while both tips trail behind.
		var spread=(46.+103.*reach)*size
		var dir=n*sign_y
		var skew=axis*(.51*spread)
		var base=center-axis*(reach*94.-extension*17.)
		var arc_start=base-dir*spread-skew
		var arc_end=base+dir*spread*.76+skew*.73
		var bend=center+axis*(93.*reach+extension*12.)
		var arc=_curve(arc_start,bend,arc_end,30)
		if a.enemy_side:
			for j in [-1,1]:
				var delta=axis*j*22.
				_hot(_curve(arc_start+delta,bend+delta,arc_end+delta),5.*size,tone,.76*alpha,.35,t)
		else:
			var silk=_curve(tip,(tip+center)*.5-dir*spread*.68,center+axis*5.*reach)
			stream(silk,42.*size,Color(FIRE,.53*alpha),12.,a.age,.04,.15)
			strip(silk,10.*size,Color(DEEP,.39*alpha),3.,.38,t)
			strip(silk,9.*size,Color(FIRE,.88*alpha),0.,.38,t)
			strip(silk,2.*size,Color(CREAM,.72*alpha),5.,.38,t)
		_hot(arc,18.*size,tone,alpha,.63,t)
		for j in 3:
			var offset=axis*(16.+11.*j)*reach
			strip(_curve(arc_start-dir*14.*j,bend-offset*2.,arc_end+dir*8.*j),1.85*size,Color(CREAM,(.92-.17*j)*alpha),5.,.67,t)
		_gleam(arc[15],axis.angle()+sign_y*.65,50.*size,HONEY,alpha*.76)
	for i in 13:
		var u=_roll(i,3)
		var r=sin((u+.03)*PI)
		var pos=tip.lerp(center,u)+n*((_roll(i,5)-.5)*r*84.-8.)
		fleck(pos,axis*(4.+_roll(i)*11.),1.05+.65*_roll(i),Color(HONEY,alpha*.87),2.,(_roll(i,12)-.5)*.55)

func _contact(a:Dictionary,tone:Color):
	var at:Vector2=a.target
	var dt=a.impact
	var power=a.weight*(1.18 if a.critical else 1.)*(.8 if a.hit>0 else 1.)
	var axis=a.tip.direction_to(at)
	if axis.length_squared()<.01:axis=Vector2.RIGHT
	var n=Vector2(-axis.y,axis.x)
	var pulse=1.-smoothstep(.014,.161,dt)
	var s=power*(.67 if a.guarded or a.style=="dot" else 1.)
	var damage=FOAM if a.guarded else CREAM
	# The entire flash is local. Guard holds, armour cracks and a clean
	# contact each leave different debris, with drag and gravity after impact.
	if pulse>0.:
		glow(at,Vector2(160,117)*s,tone,.84*pulse)
		glow(at,Vector2(77,59)*s,damage,.9*pulse)
		_gleam(at,axis.angle()-.65,112*s,tone,pulse)
		var slice=n.rotated(.62 if a.form!=1 else -.72)*78.*s
		if not a.guarded and a.style in ["blade","wind","counter"]:
			var line=_curve(at-slice,at+axis*14.,at+slice)
			strip(line,14*s,Color(tone,pulse),0.,.035,dt*7.)
			strip(line,4*s,Color(WHITE,pulse),5.,.035)
	if dt<.249:
		var progress=dt/.249
		var radius=24.+(1.-pow(1.-progress,3.))*89.*s
		var halo=_ellipse(at,Vector2(radius*.58,radius),axis.angle()-.21,.18,PI*1.53)
		strip(halo,4.2,Color(damage,(1.-progress)*.87),5.,.21)
	var count=31 if a.broken or a.critical else (13 if a.hit>0 else 21)
	for i in count:
		var seed_id=i+7*a.index+13*a.hit
		var u=_roll(seed_id,1)
		var v=_roll(seed_id,2)
		var time=dt/(.179+.278*v)
		if time>=1.:continue
		var velocity=axis.rotated((u-.5)*TAU)*(.4+.64*v)
		var drag=(1.-pow(1.-time,2.))*(.48+v*.77)
		var travel=velocity*drag*s*162.+Vector2(0,79.*dt*dt*4.)
		var center=at+travel
		var c=tone.lerp(damage,.27+.73*_roll(seed_id,3))
		var life=1.-time
		var vector=velocity*(2.+14.*life)*s
		if a.style=="breath" and not a.guarded:
			center.y-=126.*time*time
			fleck(center,vector.rotated(time*.8),life*4.2,Color(c,life),4.,.42*v,u)
		elif a.style=="wave" and not a.guarded:
			fleck(center,vector*.64,life*3.5+1.,Color(FOAM,life),4.,.49*v,u)
		elif a.broken and i%3==0:
			fleck(center,vector.rotated(time*4.),4.7*life+1.,Color(FOAM,life),4.,.5*v,u)
		elif a.style in ["ink","dot","brush"] and i%3!=0:
			fleck(center,vector,life*6.,Color(PLUM if a.style!="brush" else DEEP,life),4.,.36*v,u)
		else:fleck(center,vector,life*2.65+.3,Color(c,life),2.,.45*v)
		if i%5==0 and life>.42:glow(center,Vector2(14.,14.),c,life*.61)
	if not a.enemy_side:Courier.release(self,a,axis)

# The quartermaster leans his weight into the rim. A wave should curl and
# turn back on itself. The crest, soft body and flecks have different depths.
func _surf(a:Dictionary,tone:Color):
	var alpha=_live(a,.203)
	if alpha<.01:return
	var travel={} if a.enemy_side else Courier.Flow.stroke(self,a)
	var reach=_reach(a) if a.enemy_side else travel.open
	var axis=a.tip.direction_to(a.target) if a.enemy_side else travel.axis
	var tail_at=a.tip if a.enemy_side else travel.tip
	var normal=Vector2(axis.y,-axis.x)*signf(axis.x)
	var side=1. if axis.x>=0. else -1.
	var age=a.age
	var strength=a.weight
	if not a.enemy_side:strength*=lerpf(.31,1.,reach)*(1. if a.hit==0 else .7)
	var wind=a.style=="wind"
	var foam=FOAM if not wind else WHITE
	var shade=BLUE if not wind else Color("625291")
	var end=a.tip.lerp(a.target,reach)+axis*maxf(0.,a.impact)*345. if a.enemy_side else travel.end
	var lip=normal*(43.+70.*reach)*strength
	var phase=age*7.
	_wrist(a,tone,alpha)
	if reach<.018:return
	if wind:
		for j in 3:
			var start=a.tip+normal*(j-1)*9.
			var last=end-axis*34.*absf(j-1)+normal*(j-1)*44.*reach
			var bend=start.lerp(last,.66)+normal*(j-1)*98.
			var tail=_curve(start,bend,last)
			strip(tail,12.*strength,Color(shade,alpha*.6),3.,.17,phase)
			strip(tail,11.*strength,Color(tone,alpha*.72),0.,.17,phase)
			strip(tail,1.95*strength,Color(WHITE,alpha),5.,.17,phase)
		return
	var current=PackedVector2Array()
	var dip=22. if a.form==2 else (78. if a.form==1 else 46.)
	for k in 29:
		var u=k/28.
		var scale=sin(u*PI)
		var bend=(sin(u*8.-phase)*11.-dip)*scale*reach
		current.append(tail_at.lerp(end,u)+normal*bend)
	glow(current[15],Vector2(147.,56.),tone,alpha*.33,axis.angle())
	stream(current,(101. if a.form==2 else 129.)*strength,Color(tone,alpha),11.,age,.072,.28)
	for j in 4:
		var brush=PackedVector2Array()
		var sign_j=1. if j%2 else -1.
		for k in current.size():
			var u=k/28.
			var foam_line=normal*sign_j*sqrt(u)*(10.+j*8.+11.*sin(5.2*u+phase+j*.69))
			brush.append(current[k]+foam_line)
		strip(brush,(6. if j==0 else 2.)*strength,Color(foam,.68*alpha),0.,.32*sign_j,phase,.014,.73)
	if a.form==2 and not a.enemy_side:
		var ring=_ellipse(end-axis*31.,Vector2(26.,61.)*strength,axis.angle(),phase,4.61)
		strip(ring,6.*strength,Color(HONEY,.73*alpha),0.,.13,phase)
	# A rolling edge that recedes into the background, then breaks in spray.
	var crest=PackedVector2Array()
	for k in 30:
		var u=k/29.
		var r=strength*(1.-u*.8)*(.42+.58*reach)
		var theta=lerpf(-1.12,4.24,u)+age*2.6
		crest.append(end-axis*49.+axis*cos(theta)*116.*r+lip*sin(theta)*r)
	var thickness=18.*strength
	stream(crest,thickness*2.62,Color(FOAM,.88*alpha),11.,age+.53,.5,.43)
	strip(crest,thickness*.29,Color(foam,alpha),0.,.45,phase,.04,-.8)
	for i in 37:
		var u=_roll(i,4)
		var splash=_roll(i,9)
		var pt=crest[clampi(int(u*27.),0,28)]-axis*splash*47.+normal*(26.+splash*53.)*u
		var v=Vector2(-side*(1.+u*4.),(-4.+8.*splash)*2.)+normal*sin(67.*u+phase)*5.
		fleck(pt,v,1.4+splash*2.,Color(foam,alpha*.84),4.,u*.38,u*7.)
	glow(end,Vector2(80,104),tone,.48*alpha)
	if not a.enemy_side:Courier.wake(self,a,current,axis,reach,alpha,travel)

# The brush deposits pigment. The lantern instead leaves translucent
# looping tendrils, joined at the light under the performer's palm.
func _arabesque(a:Dictionary,tone:Color):
	var alpha=_live(a,.205)
	if alpha<.01:return
	var travel={} if a.enemy_side else Courier.Flow.stroke(self,a)
	var reach=_reach(a) if a.enemy_side else travel.open
	var tail_at=a.tip if a.enemy_side else travel.tip
	var ink=a.style=="ink"
	var axis=a.tip.direction_to(a.target) if a.enemy_side else travel.axis
	var normal=Vector2(-axis.y,axis.x)
	var lift=1. if a.form==1 else -1.
	var end=a.tip.lerp(a.target,reach) if a.enemy_side else travel.end
	var flow=a.age*6.
	var size=a.weight
	var phase=a.age*6.5
	var open=1. if a.enemy_side else lerpf(.10,1.,smoothstep(.03,.49,travel.travel)*(1.-smoothstep(.016,.175,a.impact)))
	if not a.enemy_side:
		size*=open*(1. if a.hit==0 else .73)
		lift*=1. if a.hit%2==0 else -.75
		phase+=a.hit*.74
	_wrist(a,tone,alpha)
	if ink:
		glow(a.tip,Vector2(75.,97.),FOAM,alpha*.58*(1. if a.enemy_side else 1.-smoothstep(.4,.98,a.u)))
		glow(end,Vector2(127.,99.),tone,alpha*.62)
		var pool=_curve(tail_at,tail_at.lerp(end,.52)+normal*(lift*76.*reach),end)
		stream(pool,115.*size,Color(PLUM,alpha),10.,a.age*1.17,.18,.19)
		for j in (4 if a.enemy_side else 3):
			var path=PackedVector2Array()
			var angle=j*TAU/5.+flow
			for i in 29:
				var t=i/28.
				var envelope=sin(t*PI)*open*(1. if a.enemy_side else .62)
				var bob=sin(angle+t*(4.6 if a.form==1 else 7.8))
				var twist=cos(angle+t*PI)*37.
				var pos=tail_at.lerp(end,t)+normal*envelope*(bob*25.+twist*.73+lift*28.+sin(angle*2.68+t*17.)*6.)
				path.append(pos)
			var color=FOAM if j in [0,3] else tone
			var depth=sin(angle)*.42
			strip(path,12.*size,Color(PLUM,.47*alpha),3.,depth,phase,.04,.83)
			strip(path,7.3*size,Color(tone,.65*alpha),0.,depth,phase,.012,.82)
			strip(path,1.45*size,Color(color,.87*alpha),5.,depth,phase)
			var bead=path[int(fposmod(.18*j+flow*.63,1.)*28.)]
			glow(bead,Vector2(18.,18.),color,.87*alpha)
			fleck(bead,Vector2(4,3),3.4,Color(WHITE,.88*alpha),4.)
		if not a.enemy_side:Courier.tide(self,a,pool,axis,reach,alpha,travel)
		return
	if reach<.012:return
	var brush=PackedVector2Array()
	var trace=PackedVector2Array()
	var edge=PackedVector2Array()
	var curl=PI*(1.28 if a.form==1 else (2.26 if a.enemy_side else 1.51))
	for i in 32:
		var u=i/31.
		var bend=sin(u*curl+.14)*lift*(53. if a.enemy_side else 32.)*reach
		var thick=sin(u*PI)
		var hand=tail_at.lerp(end,u)+normal*(bend*thick)
		var point=hand+axis*(sin(u*TAU)*(26. if a.enemy_side else 8.))*reach
		brush.append(point)
		trace.append(point+normal*(-17.+sin(i*.9)*2.)*thick*open)
		edge.append(point+normal*(12.+cos(i*1.7)*3.)*thick*open)
	stream(brush,68.*size,Color(HONEY,.89*alpha),12.,a.age,.11,.28)
	strip(brush,14.*size,Color(HONEY,.70*alpha),0.,.41,phase,.07,-.9)
	strip(trace,3.8,Color(CREAM,alpha),0.,.41,phase)
	strip(edge,2.,Color(HONEY,alpha),5.,.41,phase)
	for j in 16:
		var t=fposmod(_roll(j,1)+flow*.11,1.)
		var pt=brush[int(t*30.)]+normal*(_roll(j,4)-.5)*94.*sin(t*PI)
		fleck(pt,axis*(4.+10.*t),1.+t*4.,Color(HONEY if j%3==1 else DEEP,alpha),4.,.41*sin(t*PI),j)
	# Flecks of bell metal, drawn in arcs just after the brush changes direction.
	for j in (2 if a.enemy_side else 0):
		var r=27.+j*11.+reach*14.
		var bell=_ellipse(end,Vector2(r*.76,r),axis.angle(),flow+j,4.82)
		strip(bell,3.,Color(HONEY,alpha*.8),5.,-.26)
	if not a.enemy_side:Courier.brush(self,a,brush,axis,reach,alpha,travel)

func _resonate(a:Dictionary,tone:Color):
	var alpha=_live(a,.2)
	if alpha<.01:return
	var axis=a.tip.direction_to(a.target)
	var normal=Vector2(-axis.y,axis.x)
	var lightning=a.pattern in ["spark","drain","static","storm"]
	if lightning:
		for j in 2:
			var thread=PackedVector2Array([a.tip])
			var seed_r=int(a.age*27.)+j
			for i in range(1,20):
				var t=i*.05
				var offset=(_roll(i,seed_r)-.5)*74.*sin(PI*t)
				thread.append(a.tip.lerp(a.target,t)+normal*offset)
			thread.append(a.target)
			strip(thread,12.,Color(BLUE,alpha*.78),6.,.11)
			strip(thread,5.,Color(tone,alpha),0.,.11)
			strip(thread,1.8,Color(WHITE,alpha),5.,.11)
		return
	for j in 3:
		var u=clampf(a.u*1.38-.184*j+maxf(a.impact,0.)*4.,0.,1.23)
		var pt=a.tip.lerp(a.target,u)
		var r=(34.+67.*u)*a.weight
		var echo=_ellipse(pt,Vector2(.32*r,r),axis.angle(),-1.42+u*2.,TAU)
		var fade=alpha*(1.-smoothstep(1.,1.23,u))
		_hot(echo,8.,tone,fade,.23,a.age*12.)
		glow(pt,Vector2(r*.76,r*1.61),tone,.51*fade,axis.angle())

# The throat and head turn during a breath. The sweep leaves samples of that
# older pose in the plume, but the neck of the jet stays attached to the jaw.
func _exhale(a:Dictionary,tone:Color):
	var alpha=_live(a,.205)
	if alpha<.01:return
	var cold=a.enemy in [110] or a.pattern in ["snow","frost","ice"]
	var gold=a.enemy==111 or a.pattern in ["lamp","cinder"]
	var ink=Color("138ed7") if cold else (Color("f8891b") if gold else Color("e94012"))
	var core=FOAM if cold else Color("ffdf70")
	var edge=Color("acfffb") if cold else Color("ffbc33")
	var axis=a.tip.direction_to(a.target)
	var normal=Vector2(-axis.y,axis.x)
	var span=(a.target-a.tip).length()
	var reach=clampf((a.u-.18)*1.26,0.,1.)
	var time=a.age*22.
	var power=a.weight*(1.23 if a.unleashed else 1.)
	var width=(112. if a.enemy in [16,110,111] else 69.)*power
	if cold:width*=.77
	if a.impact>0.:width*=1.+a.impact*1.82
	glow(a.tip,Vector2(98.,68.)*power,core,alpha*.72,axis.angle())
	if reach<.01:return
	var stream_type=8. if cold else (9. if gold else 7.)
	var plume=PackedVector2Array()
	for k in 27:
		var t=reach*float(k)/26.
		var origin=a.points[maxi(0,a.points.size()-1-roundi(5.*t))]
		var mouth=a.tip.lerp(origin,.30*t)
		var pos=mouth.lerp(a.target,t)
		pos+=normal*(10.*sin(t*8.-time*.72)*sin(t*PI))
		pos.y-=sin(t*PI)*(.035*span)
		plume.append(pos)
	# Three scales of light: the distant halo in mist, the body of the
	# jet, and hot knots that travel faster than the smoke around them.
	for j in range(2,27,4):
		var u=j/26.
		glow(plume[j],Vector2(142.,width*(.55+u*.81)),ink,.35*alpha,axis.angle())
	stream(plume,width,Color(ink,.99*alpha),stream_type,a.age,.108,.24)
	stream(plume,width*.57,Color(core,.72*alpha),stream_type,a.age*1.4+.43,.092,-.18)
	for i in 63:
		var w=_roll(i,7)
		var t=reach*fposmod(_roll(i,3)+a.age*2.46,1.)
		var offset=normal*(_roll(i,2)-.5)*width*1.48*sqrt(t)
		var point=a.tip.lerp(a.target,t)+offset
		point.y-=sin(t*PI)*(.051*span)+t*t*32.
		var depth=(_roll(i,17)-.5)*.68*t
		var size=.81+3.12*w
		if cold:
			fleck(point,axis*(11.+23.*w),size*.65,Color(core,.83*alpha),2.,depth)
		else:
			fleck(point,axis*size*1.63,size*1.23,Color(core if i%3 else ink,.86*alpha),2.,depth,i)
		if gold and i%3==0:glow(point,Vector2(29.,21.),edge,.74*alpha)

func _kindle(a:Dictionary,tone:Color):
	var alpha=_live(a,.38)
	if alpha<.01:return
	var hue=BASE[a.hero] if not a.enemy_side else tone
	var target=a.target
	var t=a.u+maxf(0.,a.impact)*2.
	var power=a.weight
	var amount=smoothstep(.08,.93,t)
	var phase=a.age*8.
	if a.style=="ward":
		# A shell, open at the rear, with edges on separate planes. The
		# brass ribs grow from the guard, never across the courier's eyes.
		var side=-1. if a.enemy_side else 1.
		var at=target+Vector2(side*17.,0.)
		for i in 3:
			var r=power*Vector2(32.+12.*i,68.+19.*i)*(.44+.56*amount)
			var half=1.32*amount
			var stroke=_ellipse(at,r,0.,(-half if side>0 else PI-half),2.*half)
			strip(stroke,15.,Color(BLUE,.7*alpha),3.,i*.085,phase)
			strip(stroke,12.,Color(tone,.72*alpha),0.,i*.085,phase)
			strip(stroke,2.25,Color(FOAM,alpha),5.,i*.085)
		glow(at,Vector2(65.,172.),FOAM,.46*alpha)
		for j in 12:
			var u=j/11.
			var ray=(u-.5)*2.29*amount
			var pt=at+Vector2(side*cos(ray)*60.,sin(ray)*86.)*power
			fleck(pt,Vector2(-side*sin(ray),cos(ray))*5.,2.,Color(hue,.97*alpha),2.)
	elif a.style=="heal":
		for j in 19:
			var u=fposmod(.618*j+t*.53,1.)
			var at=target+Vector2((_roll(j,3)-.5)*145.+12.*sin(u*7.),100.-u*208.)
			glow(at,Vector2(18.,35.),tone,alpha*.76*sin(PI*u))
			fleck(at,Vector2(1.,-7.),2.+_roll(j),Color(FOAM,alpha*sin(PI*u)),2.)
		glow(target,Vector2(121.,156.),tone,.47*alpha)
	else:
		for j in 3:
			var r=(62.-42.*amount+17.*j)*power
			var spiral=_ellipse(target,Vector2(r,r*.68),.3*j,phase+TAU*j/3.,3.28)
			strip(spiral,6.,Color(tone,.73*alpha),0.,.036*j,phase)
			strip(spiral,1.7,Color(CREAM,.97*alpha),5.,.036*j)
		_gleam(target,phase*.186,67.,tone,.87*alpha)
	if not a.enemy_side:Courier.charm(self,a,alpha)
