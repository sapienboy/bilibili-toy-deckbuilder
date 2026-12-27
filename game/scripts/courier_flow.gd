extends RefCounted
## Resolve a travelling brush mark at any instant. The nine posed samples
## are 12 ms apart, so no state has to survive a pause or a skipped frame.
const SPACING=.012

static func _lag(points:PackedVector2Array,seconds:float,tip:Vector2)->Vector2:
	if points.size()<2:return tip
	var pos=clampf(points.size()-1-seconds/SPACING,0.,points.size()-1.)
	var i=floori(pos)
	return points[i].lerp(points[mini(i+1,points.size()-1)],pos-i)

static func stroke(f,a:Dictionary)->Dictionary:
	var travel=f._reach(a)
	var lag=maxf(0.,a.age-(a.age-a.impact)*.38)
	var grip=_lag(a.points,lag,a.tip)
	var axis=grip.direction_to(a.target)
	if axis.length_squared()<.01:axis=Vector2.RIGHT
	var up=axis.orthogonal()
	var side=(-1. if a.form==1 else 1.)*(-1. if a.hit%2 else 1.)
	var scale=clampf(grip.distance_to(a.target)/612.,.38,1.)
	var apex=[24.*side if a.form!=2 else 8.,-36.,22.,48.*side][a.hero]*scale
	var at=grip.lerp(a.target,travel)+up*apex*sin(PI*travel)
	var post=maxf(0.,a.impact)
	# At contact the crest stops. The trailing ink overtakes its lowest
	# point; there is no taut connector to the actor as the wrist returns.
	var coast=1.-exp(-18.*post)
	at+=axis*(28.*coast*scale)-up*(coast*coast*16.)
	var width=[.36,.46,.42,.39][a.hero] if a.hit==0 else .246
	var from=clampf(travel-width*(1.-.83*smoothstep(.0,.121,post)),0.,1.)
	var drag=smoothstep(.09,.78,a.u)
	var tail=a.tip.lerp(grip,drag).lerp(a.target,from)
	tail+=up*apex*sin(PI*from)
	var rise=smoothstep(.0,.38,travel)
	var open=rise*(1.-smoothstep(.043,.191,post))
	var direction=tail.direction_to(at)
	if direction.length_squared()<.01:direction=axis
	direction=axis.lerp(direction,.7*(1.-ease(coast,.6))).normalized()
	return {"tip":tail,"end":at,"axis":direction,"open":open,
		"travel":travel,"rise":rise,"side":side,"post":post,"scale":scale}

static func departure(f,a:Dictionary,tone:Color):
	if a.hit>0 or a.points.size()<3 or a.impact>.052:return
	var power=f._live(a,.052)
	if a.hero==0 and a.form!=2:
		var last=a.points.size()-1
		var start=maxi(last-5,0)
		var root=a.grip
		var key=Vector2(13.,a.age*8.)
		for i in range(start,last+1):
			var t=float(i-start)/(last-start)
			var tip=a.points[i]
			var edge=root.lerp(tip,.37+.25*(1.-t))
			var index=f._points.size()
			f._pair(f.vertex(edge),f.vertex(tip),t,Color(tone,power*.89),key)
			if i>start:f._connect(index-2)
	elif a.hero!=0:
		var dir=a.tip.direction_to(a.target)
		var len=clampf(a.age/.18,0.,1.)
		var last=a.tip+dir*86.*len
		var wake=f._curve(a.points[-3],last+dir*17.-dir.orthogonal()*41.,last,11)
		f.stream(wake,(29.+28.*len),Color(tone,.67*power),[0.,11.,10.,12.][a.hero],a.age,.06,.08)

# Make a ruled surface swept along a moving backbone. The inside of the
# bend rolls towards the camera; the opposite lip is washed in turbulence.
static func _wash(f,line:PackedVector2Array,width:PackedFloat32Array,depth:PackedFloat32Array,
		tint:Color,kind:float,phase:float,power:float,bank:float,offset:float=.0):
	if power<.018:return
	var last=line.size()-1
	var channel=Vector2(kind,phase)
	for j in line.size():
		var t=float(j)/last
		var d=(line[mini(j+1,last)]-line[maxi(0,j-1)]).normalized()
		var normal=d.orthogonal()
		var at=line[j]+normal*offset*width[j]
		var radius=width[j]*bank
		var roll=radius*.0015*cos(phase*6.+t*3.)
		var id=f._points.size()
		var alpha=power*smoothstep(.0,.09,t)*(1.-smoothstep(.76,.994,t))
		f._pair(f.vertex(at-normal*radius,depth[j]-roll),f.vertex(at+normal*radius,depth[j]+roll),t,Color(tint,alpha),channel)
		if j:f._connect(id-2)

static func shoal(f,a:Dictionary,travel:Dictionary,alpha:float):
	var hero=a.hero
	var phase=a.age
	var u=travel.travel
	var post=travel.post
	var rise=smoothstep(.07,.59,u)
	var collapse=smoothstep(.0,.145,post)
	var opacity=rise*alpha*(1.-collapse)
	if opacity<.018:return
	var size=(.35+.65*rise)*(1.-collapse*.49)*travel.scale
	var carp=hero==3
	var dream=hero==2
	var span=(214. if carp else (328. if dream else 285.))*size
	var forward=travel.axis
	var up=forward.orthogonal()
	# The snout clears the spray first, the body arches and dives before
	# the trailing flukes turn. A smaller fish changes direction earlier.
	var beat=(phase*(36. if carp else 23.)-.78)
	var plunge=smoothstep(.71,1.08,u+post*5.)
	var head=travel.end+up*(61.-58.*plunge)*size-forward*(27.-13.*plunge)
	var body=PackedVector2Array()
	var radii=PackedFloat32Array()
	var z=PackedFloat32Array()
	var under=PackedVector2Array()
	var back=PackedVector2Array()
	var count=23
	var hue=[Color.WHITE,Color("6ce3dd"),Color("af86ed"),Color("ff872f")][hero]
	var channel=[0.,11.,10.,12.][hero]
	for j in count+1:
		var t=float(j)/count
		var wave=beat-4.73*t
		var arch=sin(PI*t)*(.31+.68*plunge)
		var stroke=sin(wave)*(.022+.125*t*t)
		var center=head-forward*t*span+up*span*(.187*arch+stroke)
		var half=span*(.211 if carp else .184)*pow(sin(t*PI)*.9999+.0001,.44)*pow(1.-t*.91,1.08)
		var roll=cos(wave)*t*.22*size
		body.append(center)
		z.append(roll)
		radii.append(half)
		under.append(center-up*half*.78)
		back.append(center+up*half*.84)
	var root=body[-6]
	var trail=body[-6].direction_to(body[-2])
	var flank=trail.orthogonal()
	# The tail swings after the belly. Its tips dissolve, leaving only
	# broken pigment at the change of direction.
	for side in [-1.,1.]:
		var hinge=sin(beat-5.08)*.4
		var arm=trail.rotated(hinge+side*(.55+.10*cos(beat)))
		var bend=root+trail*.184*span+flank*side*.058*span
		var fin=f._curve(root,bend,root+arm*(.34 if carp else .31)*span,13)
		f.stream(fin,span*.118,Color(hue,opacity*.82),channel,phase+side*.26,.07,.05)
		f.strip(fin,span*.048,Color(hue,opacity*.89),0.,.03,phase,.013,-.25)
		f.strip(fin.slice(3,12),1.7,Color(f.CREAM,opacity*.71),5.,.06,phase)
	_wash(f,body,radii,z,hue,channel,phase,opacity*.42,1.72)
	var core=f.DEEP if carp else (f.PLUM if dream else f.BLUE)
	_wash(f,body,radii,z,core,3.,phase,opacity*.94,1.12,-.22)
	_wash(f,body,radii,z,hue,0.,phase,opacity*.96,.77,-.31)
	_wash(f,body,radii,z,hue,13.,phase,opacity*.84,.56,-.58)
	f.strip(back.slice(0,15),2.,Color(f.CREAM,opacity*.82),5.,.04,phase)
	var neck=f._curve(body[1],back[2]+up*span*.024,back[9],12)
	f.strip(neck,span*.033,Color(hue,opacity*.79),0.,.02,phase)
	f.strip(neck,1.91,Color(f.CREAM,opacity*.97),5.)
	var fin_at=body[8]
	var paddle=f._curve(fin_at,under[11]-up*span*.112,under[15]-up*(.12+.07*sin(beat))*span,13)
	f.strip(paddle,span*.04,Color(hue,opacity*.84),0.,.024,phase,.011,-.38)
	f.strip(paddle.slice(5,12),1.52,Color(f.CREAM,opacity*.77),5.,.024)
	var eye=body[4]
	f.glow(eye,Vector2(19.,14.)*size,f.CREAM,opacity*.94)
	f.fleck(eye,forward*3.5*size,2.74*size,Color(f.CREAM,.94*opacity),4.)
	if carp:
		for j in range(6,16,2):
			var scales=f._curve(back[j],body[j+3],under[j],6)
			f.strip(scales,1.45,Color(f.CREAM,.61*opacity),5.,.05)
		var top=f._curve(back[7],back[11]+up*span*.198,back[16],14)
		f.stream(top,span*.078,Color(hue,.8*opacity),channel,phase,.27)
	elif dream:
		for j in range(3,20,2):
			var point=body[j]+up*radii[j]*sin(j*3.6)
			f.glow(point,Vector2.ONE*(7.+6.*sin(j)),f.FOAM,opacity*.71)
			f.fleck(point,forward*1.7,1.2,Color(f.WHITE,.82*opacity),4.)
	else:
		for j in 3:
			var jaw=f._curve(body[2],under[6]-up*(5.+j*7.)*size,under[13+j],12)
			f.strip(jaw,1.53,Color(f.FOAM,.69*opacity),5.,.027)
	# The crest is painted last, part way up the body. No complete contour
	# ever sits above the sea as a separate sprite.
	_wash(f,under,radii,z,hue,channel,phase+.41,opacity*.84,1.14,.24)
