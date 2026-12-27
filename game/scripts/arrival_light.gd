extends RefCounted
## One transient, non-damaging layer in the stage camera. Timings, feet, the
## lantern and the last 140 ms of the tool path all come from the posing rig.
## No independent tweens. Clearing an arrival removes its entire wake.
const RED=Color("f34e28")
const GOLD=Color("ffb53e")
const WHITE=Color("fff5d6")
const COPPER=Color("ce7438")
const MARINE=Color("42c8bd")
const LILAC=Color("d3a0ff")
const INK=Color("4b2263")
const PAPER=Color("f1d397")
const GLASS=Color("8cfff0")
const COAL=Color("53211d")
const TONES=[RED,GOLD,LILAC,GOLD]

static func envelope(t:float)->float:
	return smoothstep(.015,.21,t)*(1.-smoothstep(.72,.985,t))

static func paint(d,start:Dictionary):
	if start.is_empty():return
	var h=start.hero
	var k=envelope(h.t)
	if k>.003:
		var path=_visible_path(h)
		var length=0.
		for i in range(1,path.size()):length+=path[i].distance_to(path[i-1])
		var speed=smoothstep(2.,70.,length)
		match int(h.hero):
			0:_sabre(d,h,path,speed,k)
			1:_beacon(d,h,path,speed,k)
			2:_dream(d,h,path,speed,k)
			3:_brush(d,h,path,speed,k)
	for contact in h.landings:
		var age=float(contact.age)
		var pressure=clampf(contact.power,.38,1.4)
		var tone=[PAPER,MARINE,LILAC,GOLD][h.hero]
		_splash(d,contact.at,age,pressure,tone,1.-smoothstep(.91,1.,h.t),-1.)
		if h.hero==3:_paw(d,contact.at,age,1.-smoothstep(.86,1.,h.t))
	for pose in start.foes:
		_foe(d,pose)

static func _visible_path(h:Dictionary)->PackedVector2Array:
	var path=PackedVector2Array(h.path)
	# Trim history, never the visible end. Otherwise the curve can cross the
	# eyes for one frame when the whole actor retreats through a prior mark.
	for j in range(path.size()-1,0,-1):
		var point=Geometry2D.get_closest_point_to_segment(h.face,path[j-1],path[j])
		if point.distance_squared_to(h.face)<pow(h.face_radius+4.,2):return path.slice(j)
	return path

static func _edge(d,h:Dictionary,path:PackedVector2Array,k:float):
	var off=h.grips.size()-path.size()
	for j in path.size():
		var t=j/float(path.size()-1)
		var root=h.grips[off+j]
		var p=path[j]
		var from=p.lerp(root,.64)
		if Geometry2D.get_closest_point_to_segment(h.face,from,p).distance_to(h.face)<h.face_radius+4.:from=p.lerp(root,.08)
		var at=d._points.size()
		d._pair(d.vertex(from),d.vertex(p),t,Color(RED,k),Vector2(13.,h.age))
		if j>0:d._connect(at-2)

static func _sabre(d,h:Dictionary,path:PackedVector2Array,speed:float,k:float):
	var forward=(h.tip-h.grip).normalized()
	var angle=forward.angle()
	var strength=k*(.42+.58*speed)
	# The bright line stops at the measured tip. The cut follows the swept
	# edge, never a travelling streak pointing at an opponent.
	var narrow=h.form==3
	if speed>.012:
		_edge(d,h,path,strength)
		d._hot(path,(3.3 if narrow else 6.)*speed,RED,strength*.86,.032,h.age*3.)
		var inside=PackedVector2Array()
		for n in path.size():
			var t=float(n)/maxi(1,path.size()-1)
			inside.append(path[n].lerp(h.grips[h.grips.size()-path.size()+n],.28*(1.-t*t)))
		d.strip(inside,3.4,Color(GOLD,strength*.83),0.,-.045,h.age,.03)
		_chips(d,path,7,RED,strength,h.age,Vector2(-42.,-35.),.83)
	var blade=d._curve(h.grip.lerp(h.tip,.22),h.grip.lerp(h.tip,.60),h.tip,8)
	d.strip(blade,3.5,Color(GOLD,strength*.79),0.,0.,h.t)
	d.strip(blade,1.18,Color(WHITE,strength),5.,0.,h.t,.19)
	d._gleam(h.tip,angle-.18,12.+22.*speed,WHITE,strength)
	# The displaced air just above the deck is visible on a low dash.
	if h.form in [0,3] and h.t<.69:
		var p=Vector2(h.body.x,minf(h.front.y,h.back.y))
		var wake=d._curve(p+Vector2(-186,-19),p+Vector2(-111,10),p+Vector2(-35,-8))
		d.strip(wake,4.,Color(PAPER,speed*k*.46),0.,-.055,h.age)

static func _beacon(d,h:Dictionary,path:PackedVector2Array,speed:float,k:float):
	var p=h.lamp
	d.glow(p,Vector2(85.,97.),COPPER,k*.18)
	d.glow(p,Vector2(40.,53.),GOLD,k*.25)
	d.glow(p,Vector2(6.,8.),WHITE,k*.25)
	d.glow(Vector2(p.x,h.ground),Vector2(106.,17.),GOLD,.30*k)
	if speed>.01:
		d.strip(path,9.,Color(COPPER,k*speed*.59),0.,.074,h.t,.20)
		d.strip(path,3.,Color(WHITE,k*speed*.82),0.,.04,h.t,.07)
		_chips(d,path,11,GOLD,k,h.age,Vector2(-12.,-110.),.68)
	for i in 10:
		var age=fposmod(h.t*1.34+float(i)*.618,1.)
		var q=p+Vector2(-7.-14.*speed*age+sin(float(i)*2.4+age*5.)*13.,-13.-71.*age)
		var weight=k*sin(PI*age)
		d.fleck(q,Vector2(1.,-3.-d._roll(i)*2.),1.3,Color(GOLD,weight),2.)
	if h.form in [1,2]:
		var ring=d._ellipse(h.grip,Vector2(68.,76.),.11,3.3+h.t*1.8,1.9)
		d.strip(ring,2.,Color(GLASS,.63*k),0.,.053,h.t)

static func _dream(d,h:Dictionary,path:PackedVector2Array,speed:float,k:float):
	# Fronds hang from the jellyfish rather than from a free-floating focus.
	var p=h.tip
	d.glow(p,Vector2(64.,71.),LILAC,.46*k)
	d.glow(p,Vector2(41.,29.),GLASS,.62*k)
	if speed>.02:
		d._hot(path,10.*speed,LILAC,.76*speed*k,.08,h.t,INK)
	for i in 4:
		var ink=GLASS if i%2 else LILAC
		var u=h.t*4.4+i*1.94+h.form*.7
		var thread=PackedVector2Array()
		for j in 17:
			var a=j/16.
			var x=sin(u-a*6.)*(3.+a*12.)-(23.+speed*36.)*a*a
			var y=a*(67.+10.*i)+13.*a*cos(u*.5-a*4.)
			var point=p+Vector2(x+i*4.-7.,y+7.)
			if point.distance_to(h.face)<h.face_radius+1.:break
			thread.append(point)
		if thread.size()<2:continue
		d.strip(thread,3.1,Color(INK,k*.46),3.,.066,u)
		d.strip(thread,1.68,Color(ink,k*.92),0.,.066,u)
		d.glow(thread[-1],Vector2(6.,9.),ink,k*.83)
	var pool=Vector2(h.body.x,h.ground)
	for j in 2:
		var size=Vector2(94.,15.)*(.6+.32*h.t+.28*j)
		var begin=3.8*h.t+j*PI
		d.strip(d._ellipse(pool,size,.01,begin,3.9),2.75,Color(GLASS,k*.82),0.,.045,h.t)
	d.glow(pool,Vector2(144.,22.),LILAC,k*.39)
	for i in 15:
		var t=fposmod(h.t*1.12+.319*i,1.)
		var q=pool+Vector2(cos(i*5.+t*1.6)*(85.+d._roll(i)*34.),-t*116.)
		d.fleck(q,Vector2(1.,-2.4),1.69,Color(GLASS,k*sin(PI*t)),4.,.04,h.t)

static func _brush(d,h:Dictionary,path:PackedVector2Array,speed:float,k:float):
	if speed>.012:
		# Dark lacquer builds up on the outer curl. Fine gold follows the nib.
		var width=(12. if h.form not in [2,3] else 16.)*speed
		d.strip(path,width,Color(COAL,.83*k),3.,.066,h.t,.14,.90)
		d.strip(path,width*.63,Color(GOLD,.95*k),0.,.064,h.t,.03,.92)
		d.strip(path,1.75,Color(WHITE,.88*k),5.,.064,h.t)
		_chips(d,path,11,GOLD,speed*k,h.age,Vector2(-16.,-21.),1.1)
	d._gleam(h.tip,-.18,9.+speed*14.,GOLD,k)
	var floor_pos=Vector2(h.body.x,h.ground)
	if h.form==1:
		for i in 2:
			var mark=floor_pos+Vector2(-36.+44.*i,0.)
			d.strip(d._curve(mark+Vector2(-119,-1),mark+Vector2(-29,6),mark),3.,Color(GOLD,k*speed*.54),3.,.0,h.t)

static func _paw(d,point:Vector2,age:float,k:float):
	var alpha=k*smoothstep(.0,.018,age)*(1.-smoothstep(.074,.198,age))
	d.fleck(point,Vector2(7.,-1.),3.45,Color(GOLD,alpha),4.)
	for i in 3:
		d.fleck(point+Vector2(9.-2.*absf(i-1.),(i-1.)*4.),Vector2(2.6,0.),1.48,Color(WHITE,alpha),4.)

static func _chips(d,path:PackedVector2Array,n:int,color:Color,k:float,time:float,drift:Vector2,size:float):
	if path.size()<2:return
	for i in n:
		var t=fposmod(time*2.2+float(i)*.619,1.)
		var sample=int(floor((1.-t)*(path.size()-1)))
		var velocity=drift+Vector2(d._roll(2*i)-.5,d._roll(2*i+1)-.5)*96.
		var q=path[sample]+velocity*t*.41+Vector2.DOWN*t*t*9.
		var bright=k*sin(t*PI)
		d.fleck(q,velocity.normalized()*(2.+d._roll(i,3)*4.)*size,1.72*size,Color(color,bright),2.,.067,time)

static func _splash(d,p:Vector2,age:float,power:float,tone:Color,k:float,side:float):
	if age<0. or age>=.20:return
	var t=age/.20
	var a=k*(1.-smoothstep(.08,1.,t))
	var scale=clampf(power,.35,1.75)
	d.glow(p,Vector2(76.,13.)*scale,tone,.53*a)
	var r=Vector2(25.+62.*sqrt(t),6.+7.*sqrt(t))*scale
	for i in 2:
		var arc=d._ellipse(p,r,.01,.26+i*PI,2.36,13)
		d.strip(arc,2.79*scale,Color(tone,a*.81),0.,.013,t)
	for i in 12:
		var life=.11+d._roll(i)*.084
		var u=age/life
		if u>1.:continue
		var speed=side*(1. if i%4 else -.51)*(28.+78.*d._roll(i,4))
		var peak=4.+d._roll(i,8)*24.
		var q=p+scale*Vector2(speed*u,-4.*u*(1.-u)*peak)
		var along=Vector2(speed,4.*(2.*u-1.)*peak).normalized()
		d.fleck(q,along*scale*(2.+3.*(1.-u)),scale*1.6,Color(tone,a*(1.-u*.32)),2.,.02)

static func _foe(d,f:Dictionary):
	var t=float(f.t)
	var k=envelope(t)
	var tone=MARINE if f.family in ["float","keeper"] else (GOLD if f.family in ["gears","elite"] else PAPER)
	if not f.flying:
		var power={"keeper":1.59,"elite":1.23,"gears":.91}.get(f.family,.7)
		_splash(d,f.foot,f.age,power,tone,1.-smoothstep(.90,1.,t),1.)
	if k<.012:return
	if f.flying:
		for j in 3:
			var a=fposmod(.2*j+t,1.)
			var r=Vector2(50.+a*30.,7.+9.*a)
			var curl=d._ellipse(f.foot,r,-.04,a*PI*1.1+j*1.23,2.7,16)
			d.strip(curl,1.+2.*a,Color(tone,k*.71*sin(PI*a)),0.,.037,t)
	if f.family in ["wing","float","gears"]:
		for i in 9:
			var q=fposmod(.388*i+t*1.44,1.)
			var at=f.body+Vector2(49.+q*99.,(d._roll(i)-.5)*75.-sin(q*4.+float(i))*16.)
			d.fleck(at,Vector2(4.+4.*d._roll(i,2),sin(q*7.)*3.),1.8,Color(tone,k*sin(PI*q)*.81),2.,.051)
	elif f.family=="keeper" or f.family=="elite":
		d.glow(f.fire,Vector2(58.,24.),tone,.41*k)
		d._gleam(f.fire,.05,18.,tone,k*.70)
