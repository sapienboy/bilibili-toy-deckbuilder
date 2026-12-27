extends RefCounted
## 一次危招只有一股力。先挂在敌人的活动发力点，再按战报落下或在原地散开。
## 上轮的伤害、后排的攻击、仍留在手上的状态都不另生一条轨迹。
const PIGMENTS={
	"open":[Color("542331"),Color("fa6948"),Color("ffe6aa")],
	"weak":[Color("331d44"),Color("ab78cf"),Color("f3d3ef")],
	"lock":[Color("244750"),Color("edb052"),Color("b2d8cd")],
	"clog":[Color("48585a"),Color("69c5cc"),Color("d5f1e9")],
	"burn":[Color("e13c0d"),Color("ff8b19"),Color("ffed90")]
}

static func _safe(point:Vector2)->Vector2:
	return point.clamp(Vector2(46.,178.),Vector2(1554.,553.))

static func _ridge(w,path:PackedVector2Array,r:float,ink:Array,k:float,z:float=.08):
	w.strip(path,r*1.3,Color(ink[0],k),3.,z)
	w.strip(path,r*.81,Color(ink[1],k),0.,z)
	w.strip(path,r*.24,Color(ink[2],k),5.,z)

static func _at(origin:Vector2,end:Vector2,t:float,bow:float)->Vector2:
	return _safe(origin.lerp(end,t)+Vector2(0.,bow*sin(t*PI)))

static func _load(w,a,origin:Vector2,ink:Array,k:float):
	var shaft=origin.direction_to(a.source)
	if shaft.length_squared()<.01:shaft=Vector2.RIGHT
	var crossbar=shaft.orthogonal()
	var out=1.-smoothstep(.18,.61,a.u)
	for side in [-1.,1.]:
		var base=origin+shaft*(13.+out*36.)+crossbar*side*(6.+out*22.)
		var arc=w._curve(_safe(base),_safe(origin+shaft*18.+crossbar*side*(13.+out*24.)),origin,9)
		w.strip(arc,6.,Color(ink[0],k*.89),3.,side*.05)
		w.strip(arc,2.1,Color(ink[2],k),0.,side*.05)
	w.glow(origin,Vector2(36,30),ink[1],k*.62)

static func _snap(w,a,origin:Vector2,ink:Array,u:float):
	# Collapse back against the weapon. Never hit the courier or the floor
	# with a threat which has already been broken.
	var k=smoothstep(.32,.48,u)*(1.-smoothstep(.62,1.21,u))
	if k<=.0:return
	var pull=origin.direction_to(a.source)
	if pull.length_squared()<.01:pull=Vector2.RIGHT
	for j in 9:
		var n=w._roll(j,a.enemy)
		var v=pull.rotated((n-.5)*4.4)
		var point=_safe(origin+v*(9.+(u-.37)*(31.+n*54.))+Vector2(0.,61.*pow(u-.35,2.)))
		w.fleck(point,v.rotated(-u*2.)*7.,2.6,Color(ink[1+j%2],k*.93),2.,.06)

static func _rend(w,a,origin:Vector2,q:float,hit:float,k:float,ink:Array):
	var chest=_safe(a.home+Vector2(22.,28.))
	var p=_at(origin,chest,q,-39.)
	var dir=origin.direction_to(chest)
	var twist=dir.orthogonal()
	var crack=smoothstep(-.016,.153,hit)
	# Split along a jagged seam. The two lips of the guard peel away
	# in opposite directions, leaving the impact number unobscured.
	for side in [-1.,1.]:
		var point=p+twist*side*(2.+31.*crack)
		var wedge=PackedVector2Array()
		for i in 6:
			wedge.append(_safe(point-dir*(i*14.)+twist*side*(6.*i+8.*(i%2)-3.)))
		_ridge(w,wedge,5.2,ink,k,side*.11)
	if hit<0.:return
	for i in 9:
		var n=w._roll(i,12)
		var off=Vector2((n-.47)*998.,-422.+495.*w._roll(i,41))
		var at=_safe(chest+Vector2(2,15.)+off*hit+Vector2(0,1450.*hit*hit))
		var edge=Vector2.from_angle(n*7.+hit*12.)*(5.+11.*n)
		w.fleck(at,edge,5.6,Color(ink[0],k),3.,.06,n)
		w.fleck(at-Vector2(0,1.),edge,3.6,Color(ink[1+i%2],k),2.,.07,n)

static func _wither(w,a,origin:Vector2,q:float,hit:float,k:float,ink:Array):
	# The breath hangs in the air, then sinks in two uneven eddies.
	var drop=smoothstep(-.015,.228,hit)
	var end=_safe(a.home.lerp(a.sole,.27+.6*drop)+Vector2(24.,-10.))
	for j in 3:
		var path=PackedVector2Array()
		for i in 15:
			var u=i/14.
			var t=lerpf(maxf(0.,q-.31*(1.-drop*.87)),q,u)
			var curl=(u*.92+a.age*1.76)*TAU+2.1*j
			var off=Vector2(cos(curl)*34.,sin(curl)*(13.+34.*drop))
			off+=Vector2((j-1)*82.*drop,17.*(j-1))
			path.append(_safe(_at(origin,end,t,-16.)+off*sin(.7+u*2.4)))
		w.strip(path,25.,Color(ink[0],.58*k),3.,.03*j,a.age*2.+j)
		w.strip(path,10.5,Color(ink[1],.78*k),10.,.03*j,a.age*1.7)
		w.strip(path,1.7,Color(ink[2],.61*k),0.,.04*j)

static func _drench(w,a,origin:Vector2,q:float,hit:float,k:float,ink:Array):
	var point=_safe(a.sole-Vector2(0,23))
	var end=_at(origin,point,q,-45.)
	var sweep=smoothstep(-.025,.164,hit)
	if hit<.069:
		var wake=PackedVector2Array()
		for i in 20:
			var u=i/19.
			var t=lerpf(maxf(0.,q-.32),q,u)
			var at=_at(origin,point,t,-45.)
			at.y+=-12.*sin(u*PI)+5.*sin(17.*u-12.*a.age)
			wake.append(_safe(at))
		var energy=k*(1.-smoothstep(.0,.069,hit))
		w.strip(wake,23.,Color(ink[0],energy),3.,.08,a.age)
		w.strip(wake,20.,Color(ink[1],energy),11.,.065,a.age*1.7)
		w.strip(wake,3.1,Color(ink[2],energy),0.,.05)
	if hit>=0.:
		for side in [-1.,1.]:
			var spray=PackedVector2Array()
			for j in 18:
				var u=j/17.
				var height=sin(u*PI)*(29.+11.*side+9.*cos(12.*u+hit*23.))
				spray.append(_safe(point+Vector2(side*127.*u*sweep,8.-height*sin(PI*hit*3.14))))
			w.strip(spray,15.,Color(ink[1],k),11.,.065,a.age*1.7)
			w.strip(spray,2.,Color(ink[2],k*.91),0.,.05)
	for n in 16:
		var r=w._roll(n,9)
		var rise=sin(PI*clampf(hit*3.8,0.,1.))
		var pos=end+Vector2((r-.5)*(37.+205.*sweep),-rise*(16.+68.*w._roll(n,2)))
		if hit<0.:pos+=Vector2(r*43.,-r*25.)
		w.fleck(_safe(pos),Vector2(3.-7.*r,4.-10.*rise),1.2+1.8*r,Color(ink[1+n%2],k),4.,.075,r)

static func _signal(w,a,ink:Array,fire:bool):
	# A lock or a burning edge belongs to a hand card. There is no path
	# to the courier. A quick glint at the fingers precedes the card reveal.
	if a.age>=.20:return
	var live=a.hazard.get("landed",false)
	var k=smoothstep(.024,.13,a.age)*(1.-smoothstep(.139 if live else .091,.20 if live else .157,a.age))
	if k<.01:return
	var point=_safe(a.tip.lerp(a.grip,.23 if a.style=="charge" else .61))
	var axis=a.grip.direction_to(a.source)
	if axis.length_squared()<.1:axis=Vector2.RIGHT
	var u=clampf(a.age/.2,0.,1.)
	w.glow(point,Vector2(32,24),ink[1],.47*k)
	if fire:
		# Embers lift towards the sleeve. The flame itself is only on paper.
		for i in 10:
			var r=w._roll(i,a.enemy)
			var breeze=Vector2(8.*sin(i+u*4.),-18.-22.*r)
			var spark=_safe(point+breeze*u+axis*(r-.2)*22.)
			w.fleck(spark,breeze.normalized()*(2.+r*5.),1.8,Color(ink[1+i%2],k),2.,.025)
	else:
		# A copper click as the two fingers close. A broken grip recoils.
		var gap=6.+17.*(1.-u if live else u)
		for side in [-1.,1.]:
			var at=point+axis.orthogonal()*side*gap
			var tip=at+axis*(8.+5.*u)
			w.fleck(at,axis*14.,4.3,Color(ink[0],k),3.,.015)
			w.fleck(at,axis*12.,2.1,Color(ink[1],k),5.,.025)
			w.fleck(tip,axis.orthogonal()*4.,2.3,Color(ink[2],k),2.,.04)

static func paint(w,a:Dictionary):
	var receipt=a.hazard
	var kind=receipt.get("kind","")
	if not PIGMENTS.has(kind) or not a.enemy_side or a.index!=0 or a.hit!=0:return
	var ink=PIGMENTS[kind]
	if kind=="lock" or kind=="burn":
		_signal(w,a,ink,kind=="burn")
		return
	var origin=_safe(a.tip)
	var hit=a.age-a.hazard_at
	var u=a.age/maxf(.01,a.hazard_at)
	var landed=receipt.get("landed",false)
	if not landed and a.melee:
		origin=_safe(a.tip.lerp(a.source,.89*smoothstep(.15,.57,u)))
	var load=smoothstep(.018,.18,u)*(1.-smoothstep(.33,.69,u))
	if load>.01:_load(w,a,origin,ink,load)
	if not landed:
		_snap(w,a,origin,ink,u)
		return
	var k=smoothstep(.22,.43,u)*(1.-smoothstep(.119,.312,hit))
	if k<=.01:return
	var flight=pow(clampf((u-.239)/.761,0.,1.),1.18)
	if a.melee:flight*=smoothstep(.43,.94,u)
	match kind:
		"open":_rend(w,a,origin,flight,hit,k,ink)
		"weak":_wither(w,a,origin,flight,hit,k,ink)
		"clog":_drench(w,a,origin,flight,hit,k,ink)
