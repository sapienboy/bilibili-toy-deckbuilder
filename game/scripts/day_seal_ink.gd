extends RefCounted
## Three strikes in the same transparent 3D pass as the other weapons.
## Only the release socket and the resolved contact own the stroke. Nothing
## consults the new turn's phase or advances with wall time.
const RED=Color("dc3520")
const LAKE=Color("691c22")
const BRASS=Color("f69b39")
const GOLD=Color("ffda76")
const HOT=Color("fff7d4")
const INK=Color("11192e")
const WET=Color("224d61")
const GLASS=Color("68f7ea")
const ICE=Color("d2fffb")

static func _seed(i:int,n:int=0)->float:
	return fposmod(sin(i*63.829+n*42.136)*4612.6,1.)

# Rise quickly to the striking edge, then lose mass as the ink dries.
static func _cut(w,path:PackedVector2Array,r:float,body:Color,edge:Color,k:float,z:float,age:float):
	if k<.012 or path.size()<2:return
	w.strip(path,r*1.75,Color(edge,.24*k),6.,z)
	w.strip(path,r,Color(body,.95*k),3.,z,age*3.,.07,.35)
	w.strip(path,maxf(.95,r*.26),Color(edge,.97*k),0.,z,age*4.,.13,.29)

static func heel(tip:Vector2)->Vector2:
	return Vector2(tip.x-24.,521.)

# The floor follows the same leading edge as the splash, including hit two.
static func front(a)->Vector2:
	match int(a.phase):
		1:return _runout(a.tip,a.target,pow(a.u,1.14))
		2:return _swipe(a,pow(a.u,1.34))
		_:return _cry_path(a,pow(a.u,1.12))

static func glaze(a)->Color:
	if a.guarded and a.impact>=0.:return GLASS
	return [RED,WET,BRASS][clampi(int(a.phase),1,3)-1]

static func _runout(origin:Vector2,target:Vector2,t:float)->Vector2:
	# Press straight down beside the stone seal, then kick up toward the
	# actual guard or heart. Both endpoints stay exact, even on a parry.
	var base=heel(origin)
	if t<=.18:return origin.lerp(base,pow(t/.18,1.75))
	var u=(t-.18)/.82
	return Vector2(lerpf(base.x,target.x,u),base.y-10.*sin(PI*u)+(target.y-base.y)*pow(u,4.))

static func _press(w,a):
	var q=pow(a.u,1.14)
	var k=smoothstep(.0,.12,a.u)*(1.-smoothstep(.0,.145,a.impact))
	# The stationary print is sampled in the lacquer shader. Only the kick,
	# rolling ink and spray advance over the actors.
	var strike=k*(1.-smoothstep(.2,.45,q))
	w.glow(a.tip,Vector2(92,47),BRASS,strike)
	if strike>.01:
		var end=_runout(a.tip,a.target,minf(q,.18))
		var path=w._curve(a.tip,a.tip.lerp(end,.46)+Vector2(-18,4),end)
		w.strip(path,34.,Color(BRASS,strike),12.,.06,a.age)
		_cut(w,path,11.,RED,HOT,strike,.06,a.age)
		w.glow(end,Vector2(92,45),GOLD,strike)
	var trail=maxf(.18,q-.46+maxf(0.,a.impact)*4.65)
	var head=_runout(a.tip,a.target,q)
	if k>.01 and trail<q:
		for j in [0,-1,1]:
			var path=PackedVector2Array()
			for i in 23:
				var u=i/22.
				var t=lerpf(trail,q,u)
				var lift=sin(u*PI)*(6.+4.*sin(t*PI*8.+float(j)*.72)+8.*u)
				path.append(_runout(a.tip,a.target,t)+Vector2(0,j*lift-3.*sin(27.*t)*sin(PI*u)))
			if j==0:
				w.strip(path,38.,Color(LAKE,.77*k),3.,.089,a.age*1.7,.25,.86)
				w.strip(path,36.,Color(RED,k),12.,.09,a.age*1.6,.17,.92)
				_cut(w,path,7.9,RED,GOLD,k,.09,a.age)
			else:
				w.strip(path,16.6,Color(LAKE,k*.78),12.,.064*j,a.age*1.6+float(j)*.3,.064,.91)
		w.glow(head,Vector2(95,64),BRASS,k*.75)
		w.glow(head,Vector2(38,28),HOT,k*.78)
	# The wake lingers where each plank was touched, instead of moving
	# rigidly with the front. A few heavier grains roll down into the seam.
	for j in 7:
		var t=.205+.098*j+_seed(j,41)*.03
		var age=(a.u-pow(t,1./1.14))*.26+maxf(0.,a.impact)
		if age<=0. or age>.166:continue
		var strength=smoothstep(0.,.023,age)*(1.-smoothstep(.04,.166,age))
		var origin=_runout(a.tip,a.target,t)
		var rise=age*(337.+_seed(j,6)*380.-1760.*age)
		var tip=origin+Vector2((51.+_seed(j,25)*190.)*age,-rise)
		var curve=w._curve(origin,origin+Vector2(-23.,-.48*rise),tip,12)
		w.strip(curve,12.+_seed(j)*8.,Color(RED,strength*.78),9.,.05,a.age*.79+j*.14,.07,-.6)
		w.glow(origin,Vector2(69.,23.),RED,strength*.58)
	for i in 34:
		var t=.21+_seed(i,13)*.68
		var dt=(q-t)*.26+maxf(0.,a.impact)
		if dt<=0. or dt>.24:continue
		var life=1.-dt/.24
		var v=Vector2(-50.-_seed(i)*204.,-123.-_seed(i,2)*436.)
		var mid=_runout(a.tip,a.target,t)+dt*v+Vector2(0,920.*dt*dt)
		w.fleck(mid,v.normalized()*(3.+12.*life),1.3+2.6*life,Color(RED if i%3 else GOLD,life),2.,.14)

static func _swipe(a,t:float,spread:float=0.)->Vector2:
	var warp=sin(PI*t)
	var sweep=-1. if a.hit==0 else 1.
	var height=69.+20.*sin(t*PI*2.1)
	return a.tip.lerp(a.target,t)+Vector2(0.,warp*(height*sweep+spread))

static func _rub(w,a):
	# The first stroke bends up, the return hooks under it. A dry prong
	# splits off the wet belly of the stroke and falls away as drops.
	var q=pow(a.u,1.34)
	var after=maxf(0.,a.impact)
	var start=maxf(0.,q-.54+after*4.8)
	var k=smoothstep(.0,.18,a.u)*(1.-smoothstep(.0,.17,after))
	var dir=-1. if a.hit==0 else 1.
	if start<q and k>.01:
		for j in [0,1,2,3,4]:
			var path=PackedVector2Array()
			for i in 27:
				var t=lerpf(start,q,i/26.)
				var offset=[0.,-22.,12.,32.,-41.][j]+sin(17.*t+j*1.71)*6.+cos(29.*t+j)*4.
				path.append(_swipe(a,t,offset*dir))
			var z=.085*dir
			if j==0:
				w.strip(path,59.,Color(WET,.38*k),6.,z)
				w.strip(path,56.,Color(INK,k),15.,z,a.age*1.5,.18,.49)
				w.strip(path,22.,Color(WET,k*.82),15.,z+.012,a.age*2.6,.11,.6)
			else:
				var r=[0.,14.,10.,6.8,3.8][j]
				w.strip(path,r,Color(INK,k),15.,z,a.age*4.+j,.06,.93)
				if j==1:w.strip(path,1.37,Color(ICE,k*.81),0.,z,a.age*10.)
		var head=_swipe(a,q)
		w.glow(head,Vector2(57,37),GLASS,k*.55)
		var nib=Vector2(19.,dir*11.*cos(q*TAU))
		w.fleck(head,nib,10.5,Color(INK,k),4.,0.,a.age)
		w.fleck(head-nib*.32-Vector2(0,4),nib*.38,1.72,Color(ICE,k*.84),4.)
		for j in 7:
			var dye=Vector2(8.+_seed(j,5)*34.,dir*(_seed(j,7)-.5)*33.)
			var mid=head+dye*.83
			w.fleck(mid,dye*.65,1.3+_seed(j,6)*5.,Color(INK,k),4.,0.,a.age+j)
	for i in 31:
		var t=.05+_seed(i,8)*.9
		var age=(q-t)*.26+after
		if age<=0. or age>.26:continue
		var life=1.-age/.26
		var velocity=Vector2(-83.-121.*_seed(i,16),dir*(_seed(i,4)-.43)*448.)
		var mid=_swipe(a,t,dir*(_seed(i,2)-.6)*66.)+velocity*age+Vector2(0,age*age*755.)
		if mid.y>548. or mid.y<164.:continue
		var v=(velocity+Vector2(0,1510.*age)).normalized()
		var size=(3.5+_seed(i,22)*7.4)*life
		w.fleck(mid,v*size*1.67,size*.82,Color(INK,life),4.,.045,i)
		w.fleck(mid-v*size*.41,v*size*.52,size*.21,Color(GLASS,life),4.,.045)

static func _cry_path(a,t:float)->Vector2:
	return a.tip.lerp(a.target,t)+Vector2(0.,sin(PI*t)*(27.+8.*a.hit))

static func _roar(w,a):
	# A pulse per audible impact. Perspective turns the fronts away from
	# the mouth and toward the guard; no second pulse on a one-hit attack.
	var q=pow(a.u,1.12)
	var k=smoothstep(.015,.2,a.u)*(1.-smoothstep(.0,.125,a.impact))
	if k<.01:return
	var axis=a.tip.direction_to(a.target)
	var n=axis.orthogonal()
	var edge=GOLD if a.hit%2==0 else BRASS
	var at=_cry_path(a,q)
	var span=15.+84.*smoothstep(.0,.79,q)
	w.glow(a.tip,Vector2(62,36),GOLD,k*.89*(1.-q),axis.angle())
	w.glow(at,Vector2(span*1.4,span*1.8),BRASS,.37*k,axis.angle())
	w.glow(Vector2(at.x,526),Vector2(span*1.76,32.),BRASS,.32*k)
	# A compression wave travels through the floating gold dust. Let the
	# crest catch the sunlight in sections; the broken wake loses its shape.
	var start=maxf(0.,q-.39)
	var cone=PackedVector2Array()
	for j in 24:
		var t=lerpf(start,q,j/23.)
		cone.append(_cry_path(a,t))
	w.stream(cone,span*1.24,Color(BRASS,k),14.,a.age+float(a.hit)*.31,.56,.05)
	# A narrow edge binds the foaming wave. The centre is the first
	# point to hit the shield, its ends thinning behind it.
	var lip=PackedVector2Array()
	for i in 34:
		var y=(i/33.-.5)*1.91
		var rise=.047+.56*y*y+.026*sin(y*10.+q*3.)+.019*sin(y*15.+q*4.)
		lip.append(at+n*(span*y)-axis*rise*span)
	w.strip(lip,span*.098,Color(LAKE,.87*k),3.,.070,a.age*.67,.034)
	w.strip(lip,span*.047,Color(GOLD,k),0.,.077,a.age*.86,.078)
	w.strip(lip,span*.018,Color(HOT,k),5.,.084,a.age,.15)
	for j in 4:
		var arc=PackedVector2Array()
		var sign_y=-1. if j%2==0 else 1.
		var peak=.21+.24*float(j/2)+.12*sin(float(j)+q*3.)
		for i in 15:
			var y=sign_y*(peak+(i/14.-.5)*(.54-.051*j))
			var distance=span*(.062+.526*y*y+.015*sin(14.*y+q*4.)+.178*float(j/2))
			arc.append(at+n*span*y-axis*distance)
		var light=k*(.81-.11*j)*(.65+.21*sin(3.*q+j))
		w.strip(arc,span*.092,Color(LAKE,light*.83),3.,.058,a.age+float(j)*.33,.02)
		w.strip(arc,span*.038,Color(HOT,light),0.,.062,a.age+float(j)*.33,.029)
	for i in 33:
		var t=_seed(i,19)
		var lift=(_seed(i,2)-.5)*2.
		var center=at-axis*(span*(t*1.77+.15))+n*(lift*span*(1.-t*.57))
		if center.y<155.:continue
		var trail=axis*(3.+_seed(i,5)*14.)
		w.fleck(center,trail,1.1+_seed(i,6)*2.2,Color(edge,k*(1.-t*.67)),2.,.08)
		if i%3==0:
			var wake=w._curve(center+trail,center-trail+n*(lift*span*.19),center-trail*3.+n*(lift*span*.22),8)
			w.strip(wake,3.+span*.044,Color(GOLD,.76*k*(1.-t)),9.,.04,a.age+t,.07)

static func _contact(w,a):
	var age=a.impact
	if age<0. or age>.38:return
	var us=clampf(age/.38,0.,1.)
	var k=1.-us
	var pulse=1.-smoothstep(.02,.16,age)
	var at=a.target
	var axis=a.tip.direction_to(at)
	var n=axis.orthogonal()
	var hot=ICE if a.guarded else HOT
	var glow=GLASS if a.guarded else [RED,WET,BRASS][a.phase-1]
	w.glow(at,Vector2(119,85),glow,pulse*.78)
	w.glow(at,Vector2(57,47),hot,pulse)
	if a.guarded or a.broken:
		var rim=PackedVector2Array()
		for i in 22:
			var t=i/21.*2.-1.
			rim.append(at+n*t*(66.+39.*us)+axis*(32.*t*t-7.*us))
		_cut(w,rim,6.3,GLASS,ICE,k*k,.08,age)
	for i in 17:
		var lift=(_seed(i)-.54)*2.
		var speed=65.+_seed(i,4)*246.
		var v=(n*lift*1.42+axis*(-.42 if a.guarded else .71)).normalized()
		var fall=Vector2(0,481.*age*age)
		var pos=at+v*speed*(age*1.9-age*age*2.)+fall
		if pos.y>547. or pos.y<174.:continue
		var tint=glow if i%3 else hot
		if a.broken and i%3==1:tint=ICE
		w.fleck(pos,v*(2.+k*k*10.),.6+k*2.4,Color(tint,k),4. if i%4==2 else 2.,.12)

static func paint(w,a:Dictionary):
	match int(a.phase):
		1:_press(w,a)
		2:_rub(w,a)
		3:_roar(w,a)
	_contact(w,a)
