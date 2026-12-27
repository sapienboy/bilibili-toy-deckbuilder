extends RefCounted
## Each contact owns one trajectory. A nearby body carries its own weapon;
## a distant body lets go of the gust, shard or rolling wave it sent.
const IVORY=Color("fff4cc")
const BRASS=Color("eca453")
const GILT=Color("ffcc74")
const CLAY=Color("9c4428")
const BLOOD=Color("d4382b")
const ASH=Color("392a39")
const SLATE=Color("22415b")
const TEAL=Color("55cfc4")
const ICE=Color("c9ffff")
const JADE=Color("75c964")
const LILAC=Color("b887e8")
const TONES={
	"pincer":BRASS,"bronze":GILT,"bite":JADE,"claw":BLOOD,"blade":BRASS,
	"plume":IVORY,"beak":GILT,"point":ICE,"reef":TEAL,"rim":TEAL,
	"gear":BRASS,"current":TEAL,"silk":BLOOD
}

static func gesture(a:Dictionary)->String:
	if a.enemy==11 and a.contact_kind=="pincer" and (int(a.get("part_mask",0))&2):return "bronze"
	if a.contact_kind in TONES:return a.contact_kind
	return "blade" if a.style=="blade" else ""

static func _d(i:int,seed:int=0)->float:
	return fposmod(sin(float(i*197+seed*7)*31.46)*2017.66,1.)

static func _shine(w,points:PackedVector2Array,r:float,ink:Color,light:Color,k:float,z:float=0.):
	w.strip(points,r*2.8,Color(light,.26*k),6.,z)
	w.strip(points,r*1.24,Color(ink,k),3.,z)
	w.strip(points,r,Color(light,k*.88),0.,z)
	w.strip(points,r*.23,Color(IVORY,k),5.,z)

static func _flight(a,q:float,lift:float)->Vector2:
	var p=a.tip.lerp(a.target,q)
	p.y=clampf(p.y+lift*sin(q*PI),181.,510.)
	return p if q>0. and q<1. else (a.tip if q==0. else a.target)

static func _close(a,q:float)->Vector2:
	# Limit the arc while approaching: the animal, not an infinitely long
	# claw, crosses the deck. Pull the cut away with the recoil.
	if a.impact>=0.:return a.target
	var short=a.tip.move_toward(a.target,24.+118.*q)
	return short.lerp(a.target,smoothstep(.79,1.,q))

static func _pincer(w,a,axis:Vector2,n:Vector2,q:float,k:float):
	var heavy=a.enemy in [11,100,101]
	var end=_flight(a,q,-73.) if heavy else _close(a,q)
	var reach=156. if heavy else 104.
	var start=end.move_toward(a.tip,reach)
	var open=1.-smoothstep(.46,1.,q)
	var spread=(11.+34.*open)*(1.55 if heavy else .85)
	var hot=Color("ff8870") if a.enemy in [31,101] else GILT
	if heavy:
		# A keeper cannot leave its plinth. The claw scoops a pair of
		# breaking crests off the water, curling together at the contact.
		for side in [-1.,1.]:
			var spray=PackedVector2Array()
			for j in 21:
				var u=j/20.
				var t=lerpf(maxf(0.,q-.345),q,u)
				var swell=sin(u*PI)*sin(t*PI)
				spray.append(_flight(a,t,-73.)+n*side*(41.+11.*sin(16.*t))*swell)
			w.strip(spray,38.,Color(TEAL,k*.86),11.,side*.09,a.age*1.8,.08,1.)
			w.strip(spray,3.7,Color(ICE,k*.76),0.,side*.09,a.age)
		w.glow(a.tip,Vector2(62,49),hot,k*(1.-q))
	for sign_y in [-1.,1.]:
		var stem=start+n*sign_y*5.
		var elbow=stem.lerp(end,.60)+n*sign_y*(spread*1.65)
		var tip=end+n*sign_y*(open*spread*.71)
		var ridge=w._curve(stem,elbow,tip,15)
		_shine(w,ridge,10.8 if heavy else 6.7,CLAY,hot,k,sign_y*.05)
		for j in 3:
			var edge=ridge[7+j*2]
			var tooth=-n*sign_y*(6.+j*1.8)+axis*3.
			w.fleck(edge+tooth*.56,tooth,2.7,Color(hot,k*.9),2.)
	# Sea spray follows the gap that closes between the teeth.
	for j in (10 if heavy else 5):
		var r=_d(j,a.hit)
		var d=n*(r-.5)*spread*1.96-axis*(17.+r*57.)
		w.fleck(end+d,axis*6.,3.,Color(ICE,.72*k),4.,.03,r)
	w.glow(end,Vector2(38,27),hot,k*.68)

static func _bronze(w,a,axis:Vector2,q:float,k:float):
	# The intact mallet takes over. If both fittings are gone, the pulse
	# starts on the shell instead. Neither pulse redraws a broken pincer.
	var both=(int(a.part_mask)&1)!=0
	var end=_flight(a,q,-28.)
	for j in (2 if both else 3):
		var t=q*(1.-j*.29)
		var size=(14.+79.*sin(.61*PI*t))*(.66 if both else 1.)
		var center=_flight(a,t,-28.)-axis*size*.42
		var r=Vector2(size*.42,size)
		var fade=k*(1.-j*.25)
		var ring=w._ellipse(center,r,axis.angle(),-2.63,4.71,25)
		_shine(w,ring,6.8 if j==0 else 3.6,CLAY,GILT if j==0 else BRASS,fade,.04)
		w.strip(w._ellipse(center,r*1.15,axis.angle(),-.92,2.71,17),1.9,Color(ICE,fade*.87),5.,.02)
		w.glow(center,r*1.8,GILT,fade*.27,axis.angle())
		var shore=Vector2(center.x,505.)
		var foam=w._ellipse(shore,Vector2(size*.92,10.),0.,-2.8,4.82,20)
		w.strip(foam,2.8,Color(GILT,fade*.82),0.,.04,t)
		w.glow(shore,Vector2(size*1.72,26.),BRASS,fade*.44)
	w.glow(a.tip,Vector2(83,57),BRASS,.88*k*(1.-q))
	for i in 12:
		var dir=axis.rotated((_d(i,4)-.5)*2.7)
		var pt=end-dir*(_d(i,13)*89.+18.)
		w.fleck(pt,dir*(_d(i)*6.+3.),2.1,Color(BRASS,.86*k),2.,.04)

static func _fold(w,a,axis:Vector2,n:Vector2,q:float,k:float,beak:bool):
	var iron=a.enemy==32
	var side=-1. if a.hit%2==0 else 1.
	var bend=side*(29. if beak else (68. if a.enemy in [12,102,103] else 41.))
	var end=_close(a,q) if beak and a.melee else _flight(a,q,bend)
	var extent=81. if a.enemy in [1,19] else 104.
	var back=end.move_toward(a.tip,extent)
	var paths=1 if beak else (3 if iron else 2)
	for j in paths:
		var tip=end-axis*float(j)*14.
		var tail=back+n*side*j*16.
		var shift=n*side*(26.+11.*j)*(1.-.7*int(beak))
		var path=w._curve(tail,tail.lerp(tip,.63)+shift,tip,14)
		var core=ICE if iron else IVORY
		w.strip(path,11.5 if iron else 8.,Color(SLATE if iron else CLAY,k*.85),3.,.03)
		w.strip(path,7.5 if iron else 5.8,Color(core,k),5.,.03)
		# Light catches the fold only along one side of the paper.
		_shine(w,w._curve(tail,tail.lerp(tip,.48)+shift*.57,tip,12),2.,SLATE,TEAL if iron else BRASS,k)
	if beak:return
	# A brief wash along the wing and broken strands of air remain behind
	# the moving edge. Do not draw a miniature feather flying across the HUD.
	var wake=PackedVector2Array()
	for j in 18:
		var t=lerpf(maxf(0.,q-.21),q,j/17.)
		wake.append(_flight(a,t,bend)+n*side*sin(17.*t)*9.*sin(j*PI/17.))
	w.strip(wake,15.,Color(ICE if iron else IVORY,k*.63),0.,.07,a.age)
	w.glow(a.tip,Vector2(49,29),ICE if iron else IVORY,k*.64*(1.-q))
	for j in 13:
		var t=q-.04-_d(j,12)*.34
		if t<=0.:continue
		var pos=_flight(a,t,bend)+n*(_d(j)-.5)*58.
		var edge=axis.rotated(sin(j+a.age*23.)*.8)
		w.fleck(pos,edge*(4.+_d(j,1)*11.),1.1+_d(j,4)*2.,Color(ICE if iron or j%3 else BLOOD,k*.84),2.,.06)

static func _slash(w,a,axis:Vector2,n:Vector2,q:float,k:float,kind:String):
	var fang=kind=="bite"
	var jab=kind=="point" or kind=="beak"
	var end=_close(a,q) if a.melee else _flight(a,q,-36.)
	var stem=end.move_toward(a.tip,137. if jab else 97.)
	var count=2 if fang else (3 if kind=="claw" else 1)
	var hot=JADE if fang else (ICE if jab or a.enemy==46 else GILT)
	for j in count:
		var offset=n*(j-float(count-1)*.5)
		var width=(1.-q)*18.+9.
		var path:PackedVector2Array
		if jab or fang:
			var near=end+offset*width
			path=w._curve(stem+offset*(width*1.42),near-axis*23.+offset*17.,near,12)
		else:
			var side=-1. if a.form==1 else 1.
			var front=end+offset*15.
			var swing=n*(49. if kind=="claw" else 68.)*side
			path=w._curve(stem-swing*.72,front+axis*32.,front+swing*(.77+q*.24),18)
		_shine(w,path,4.9 if count>1 else 8.6,SLATE if jab or fang else CLAY,hot,k,.04)
	if fang:
		for j in 6:
			var drop=Vector2(-_d(j)*29.,_d(j,1)*52.+42.*q)
			w.fleck(end+drop,Vector2(2,4),3.,Color(JADE,k),4.)

static func _rim(w,a,axis:Vector2,q:float,k:float):
	var end=_close(a,q) if a.melee else _flight(a,q,-42.)
	var radius=25.+28.*q
	var plate=w._ellipse(end-axis*radius*.51,Vector2(radius*.51,radius),axis.angle(),-1.48,2.96,18)
	_shine(w,plate,8.,SLATE,TEAL.lerp(ICE,q*.72),k,.035)

static func _reef(w,a,q:float,k:float):
	# The blade hauls up a knuckle of wet reef. The lead slab rolls over
	# the crest, then the lighter pieces and spindrift fall after it.
	var head=_flight(a,q,-91.)
	var wake=PackedVector2Array()
	for i in 22:
		var t=lerpf(maxf(0.,q-.33),q,i/21.)
		wake.append(_flight(a,t,-91.)+Vector2(0,12.*sin(21.*t)*sin(i*PI/21.)))
	w.strip(wake,58.,Color(TEAL,k*.88),11.,.07,a.age*1.6,.18)
	var growth=smoothstep(.0,.2,q)
	for j in 5:
		var t=maxf(0.,q-[.0,.081,.15,.21,.245][j])
		var at=_flight(a,t,-91.)+Vector2(0,[0.,-30.,24.,-8.,35.][j])*growth
		var d=Vector2.LEFT.rotated(.41-.97*t+.42*sin(j*15.+t*6.))
		var n=d.orthogonal()
		var size=[26.,18.,13.,8.,5.][j]*growth
		if size<1.:continue
		var mid=at-d*size
		var mass=PackedVector2Array([at,mid+n*size*.32,mid-d*size*.79,mid-d*size*1.48])
		w.strip(mass,size,Color(SLATE,k),3.,.03,t,.39)
		var vein=PackedVector2Array([at,mid-n*size*.57,mid-n*size*.64-d*size*.76])
		_shine(w,vein,2.6,SLATE,BRASS,k,.02)
		w.fleck(mid-n*size*.06,d*size*.88,size*.48,Color("57948e",k*.78),4.,.04,j)
	for j in 20:
		var t=q-_d(j,7)*.34
		if t<0.:continue
		var drop=_flight(a,t,-91.)+Vector2(0,(_d(j)-.48)*104.*growth)
		w.fleck(drop,Vector2(-5.,(t-.46)*12.),2.+_d(j)*2.,Color(ICE,k*.92),4.,.06,j)
	w.glow(head,Vector2(82,61),TEAL,.52*k)

static func _wheel(w,a,axis:Vector2,q:float,k:float):
	var r=31. if a.enemy in [10,22] else 43.
	var pt=_flight(a,q,-49.)-axis*r
	var angle=a.age*17.
	var face=Vector2(r*.79,r)
	for i in 3:
		var edge=w._ellipse(pt,face,angle*.14,angle+TAU*i/3.,1.36+i*.18,12)
		_shine(w,edge,5.,SLATE,GILT,k,.024)
		for j in [3,9]:
			var tooth=(edge[j]-pt).normalized().rotated(.68)*9.
			w.fleck(edge[j]+tooth*.58,tooth,4.,Color(IVORY,k),2.)
	for i in 14:
		var t=q-_d(i,6)*.27
		if t<0.:continue
		var trail=_flight(a,t,-49.)+Vector2(r,r*(1.+_d(i)*.55))
		w.fleck(trail,axis.rotated(-_d(i,1)*.55)*(3.+11.*_d(i,2)),1.85,Color(BRASS,k),2.)
	w.glow(pt,Vector2(59,54),BRASS,k*.78)

static func _thread(w,a,n:Vector2,q:float,k:float):
	var mirror=a.enemy in [13,104]
	var strands=1 if a.part_mask else (3 if mirror else 2)
	for j in strands:
		var line=PackedVector2Array()
		for i in 30:
			var t=i/29.
			var twitch=sin(t*12.+a.age*22.+j*2.86)
			var point=a.tip.lerp(a.target,q*t)
			point+=n*(twitch*49.+j*6.)*(1.-q*.88)*sin(t*PI)
			line.append(point)
		var color=ICE if mirror and j%2 else BLOOD
		w.strip(line,9.,Color(color,k*.44),6.,.04)
		w.strip(line,4.9,Color(ASH,k),3.,.04,a.age)
		w.strip(line,3.3,Color(color,k),5.,.04)
		w.strip(line,.97,Color(GILT,k*.76),5.,.04)
		for i in 3:
			var bead=line[6+i*10]
			w.fleck(bead,Vector2(3.5,0),4.,Color(GILT,k),4.)

static func _discharge(w,a,n:Vector2,q:float,k:float):
	var front=a.tip.lerp(a.target,q)
	var tail=front.move_toward(a.tip,211.)
	var sign_y=1. if a.hit==0 else -1.
	var tone=TEAL if a.pattern=="drain" else LILAC
	var seed=floori(a.age*27.)
	for band in 2:
		var bolts=PackedVector2Array()
		for j in 16:
			var t=j/15.
			var pt=tail.lerp(front,t)+n*sin(t*PI)*(sin(12.*t+a.age*38.)*22.+(_d(j,seed+band)-.5)*32.)*sign_y
			bolts.append(pt)
			if j in [5,9]:
				var bend=sign_y*(1. if j==5 else -1.)
				var branch=PackedVector2Array([pt,pt+Vector2(13,16*bend),pt+Vector2(8,27*bend),pt+Vector2(32,43*bend)])
				w.strip(branch,2.,Color(ICE,k*.86),5.)
		_shine(w,bolts,4.4 if band==0 else 2.3,SLATE,tone,k*(1.-band*.39),.035)
		sign_y*=-1.
	w.glow(front,Vector2(75,53),tone,k*.78)
	w.glow(a.tip,Vector2(72,89),tone,(1.-q)*k*.9)

static func paint(w,a:Dictionary,kind:String):
	var quick=a.enemy in range(11) or a.enemy in range(17,30)
	var q=pow(clampf((a.u-.135)/.865,0.,1.),1.38 if a.melee else 1.06)
	var k=smoothstep(.06,.23,a.u)*(1.-smoothstep(.0,.085 if quick else .15,a.impact))
	var axis=a.tip.direction_to(a.target)
	var n=axis.orthogonal()
	if k>.012:
		match kind:
			"pincer":_pincer(w,a,axis,n,q,k)
			"bronze":_bronze(w,a,axis,q,k)
			"plume","beak":_fold(w,a,axis,n,q,k,kind=="beak")
			"blade","claw","bite","point":_slash(w,a,axis,n,q,k,kind)
			"rim":_rim(w,a,axis,q,k)
			"reef":_reef(w,a,q,k)
			"gear":_wheel(w,a,axis,q,k)
			"silk":_thread(w,a,n,q,k)
			"current":_discharge(w,a,n,q,k)
	if a.impact>=0.:
		var strike=a.duplicate()
		strike.style="pulse"
		strike.weight*=.69 if quick else .9
		w._contact(strike,TEAL if a.guarded else TONES[kind])
