extends RefCounted
## Three kinds of breath share the same release and contact, but not the
## direction of the brush, edge breaks, undertone or trailing material.
## Every curve is built on the current jaw-to-contact chord in field units.
const TIDE=0
const ICE=1
const EMBER=2
const PAINT=[
	[Color("133e4c"),Color("1a777d"),Color("52cebe"),Color("efffdc"),Color("ffcd70")],
	[Color("1e355d"),Color("3f73a7"),Color("8fdafb"),Color("f9ffff"),Color("ccdfff")],
	[Color("581c25"),Color("bc3222"),Color("fa792d"),Color("fff2a3"),Color("ffd264")]
]
const Ink=preload("res://scripts/breath_ink.gd")
const STEPS=36
static var _indices=PackedInt32Array()
static var _uv=PackedVector2Array()
static var _empty_bones=PackedInt32Array()
static var _empty_weights=PackedFloat32Array()

static func style(e:Dictionary)->int:
	if e.enemy==110 or e.pattern=="blizzard":return ICE
	if e.enemy==111 or e.pattern=="ember":return EMBER
	return TIDE

static func tint(e:Dictionary)->Color:
	var index=style(e)
	return PAINT[index][2].lerp(PAINT[index][4],.32 if index==TIDE and e.unleashed else .09)

static func _normal(axis:Vector2)->Vector2:
	return Vector2(-axis.y,axis.x)

static func _height(x:float,index:int,push:float)->float:
	# The two end conditions are independent of camera orientation, hit
	# reaction and distance. A guarded blow never travels past the shield.
	if x<=0. or x>=1.:return 0.
	var arch=4.*x*(1.-x)
	match index:
		ICE:return arch*(.41-.14*sin(7.6*x+push*1.3))
		EMBER:return arch*(-.80+.53*sin(10.*x-push*2.)+.19*sin(21.*x-push*5.))
		_:return arch*(-.28+.90*sin(8.2*x-push*1.8))

static func _center(start:Vector2,span:Vector2,across:Vector2,r:float,x:float,index:int,drive:float,wide:bool)->Vector2:
	if x<=0.:return start
	if x>=1.:return start+span
	var at=start+span*x
	var lift=r*_height(x,index,drive)
	if index==TIDE and wide and absf(across.y)>.6:
		# On a wide deck the scale and pearl plates are centred on y=300
		# and y=438. Let the wave run between them without moving its ends.
		# Hold close to the jaw until clear of the floating pearl. Use the
		# stamp positions instead of flight percentage: a shield shortens it.
		var lane=smoothstep(0.,.17,x)*(1.-smoothstep(.69,1.,x))
		lane*=smoothstep(566.,727.,at.x)*(1.-smoothstep(921.,1060.,at.x))
		lift+=lane*((369.-at.y)/across.y-lift*.89)
	return at+across*lift

# A monotone set of cross sections forms a single continuous ribbon. The
# first and last vertex appear once each so no cap can turn into a disc.
static func _band(p,spine:PackedVector2Array,widths:PackedFloat32Array,normal:Vector2,
	extent:float,bias:float,back:Color,front:Color,alpha:float):
	if alpha<.012:return
	var last=spine.size()-1
	var pts=PackedVector2Array()
	var colors=PackedColorArray()
	pts.resize(last*2)
	colors.resize(last*2)
	pts[0]=spine[0]
	pts[last]=spine[last]
	colors[0]=Color(back,alpha*.54)
	colors[last]=Color(front,alpha)
	var hi=normal*(extent+bias)
	var lo=normal*(bias-extent)
	for i in range(1,last):
		var j=2*last-i
		var frac=float(i)/last
		pts[i]=spine[i]+hi*widths[i]
		pts[j]=spine[i]+lo*widths[i]
		colors[i]=Color(back.lerp(front,.38+.62*frac),alpha)
		colors[j]=Color(back.lerp(front,frac*.76),alpha*.88)
	p.draw_polygon(pts,colors)

# A narrow curved lick or a falling shard of spray. Direction is measured
# in the actor's own chord frame, not a screen-space up/down offset.
static func _flick(p,root:Vector2,axis:Vector2,reach:float,flank:float,curl:float,r:float,
	start:Color,edge:Color,alpha:float):
	if reach<3. or alpha<.02:return
	var across=_normal(axis)
	var points=PackedVector2Array()
	var widths=PackedFloat32Array()
	for i in 10:
		var f=float(i)/9.
		var bend=flank*(f*f*(3.-2.*f))+curl*sin(f*TAU)*f
		points.append(root+axis*(reach*f)+across*bend)
		widths.append(r*(1.-f)*sin(PI*f))
	_band(p,points,widths,across,1.,0.,start,edge,alpha)


static func charge(brush,p,e:Dictionary,origin:Vector2,elapsed:float,release:float,scale:float):
	if not p._motion or elapsed<=0. or elapsed>=release+.091:return
	var index=style(e)
	Ink.texture(index)
	var paint=PAINT[index]
	var f=clampf(elapsed/release,0.,1.)
	var power=smoothstep(.0,.6,f)*(1.-smoothstep(release,release+.091,elapsed))
	var ink=paint[4] if index==TIDE and e.unleashed else paint[2]
	brush._light(p,origin,(22.+23.*f)*scale,ink,power*.67)
	brush._light(p,origin,(9.+11.*f)*scale,paint[3],power*.68)
	# The painted teeth and eye must still be visible during the inhalation.
	for j in 3:
		var axis=Vector2.from_angle(-.57+.52*j+.092*sin(f*4.2+j))
		var reach=(37.+7.*j)*(1.-.65*f)*scale
		var root=origin-axis*reach
		_flick(p,root,axis,reach,0.,(11.-j*7.)*scale,3.1*scale,ink,paint[3],power*.81)

static func _prepare():
	if not _uv.is_empty():return
	for i in STEPS+1:
		var f=float(i)/STEPS
		_uv.append(Vector2(f,0.))
		_uv.append(Vector2(f,1.))
		if i==STEPS:continue
		var k=i*2
		_indices.append_array(PackedInt32Array([k,k+1,k+2,k+1,k+3,k+2]))

# The two ends of every section share the same projection on the flight
# axis. Endpoints remain on the jaw and the resolved target even when the
# distance changes with recoil. This also prevents folds on close blocks.
static func sections(start:Vector2,end:Vector2,index:int,u:float,phase_two:bool,wide:bool)->PackedVector2Array:
	var vertices=PackedVector2Array()
	var span=end-start
	var distance=span.length()
	if distance<8. or u<=0. or u>=1.46:return vertices
	var head=minf(u,1.)
	var tail=smoothstep(.69,1.51,u)
	var length=(head-tail)*distance
	if length<5.:return vertices
	var across=_normal(span/distance)
	var r=clampf(distance*.043,11.5,24.)*(1.1 if phase_two else 1.)
	var launch=.51+.49*smoothstep(.0,.32,head)
	var height=minf(r*2.57*launch,length*.26)*(1.-.55*smoothstep(1.,1.46,u))
	vertices.resize((STEPS+1)*2)
	for i in STEPS+1:
		var progress=float(i)/STEPS
		var place=lerpf(tail,head,progress)
		var center=_center(start,span,across,r,place,index,u,wide)
		if i==STEPS and head>=1.:center=end
		var pressure=.83+.21*progress+.06*sin(13.8*progress-7.*u)
		if index==TIDE and wide:
			var clear=smoothstep(674.,755.,center.x)*(1.-smoothstep(900.,981.,center.x))
			pressure*=lerpf(.78,.62,clear)
		var offset=across*height*pressure
		vertices[2*i]=center+offset
		vertices[2*i+1]=center-offset
	return vertices

static func cast(brush,p,e:Dictionary,start:Vector2,end:Vector2,u:float):
	if not p._motion or u<=0. or u>=1.46:return
	var alpha=smoothstep(.00,.12,u)*(1.-smoothstep(1.,1.46,u))
	if alpha<.02:return
	var index=style(e)
	var points=sections(start,end,index,u,e.unleashed,not p.portrait)
	if points.is_empty():return
	_prepare()
	var tex=Ink.texture(index)
	if tex==null:return
	var paint=PAINT[index]
	var span=end-start
	var axis=span.normalized()
	var across=_normal(axis)
	var r=points[STEPS].distance_to(points[STEPS+1])*.215
	var place=points[STEPS].lerp(points[STEPS+1],.5)
	var tip=points[-1].lerp(points[-2],.5)
	brush._light(p,place,r*2.87,paint[2],.33*alpha)
	brush._light(p,tip,r*1.84,paint[3],.42*alpha)
	var color=Color(1.,1.,1.,alpha)
	if e.unleashed:
		match index:
			TIDE:color=Color(1.25,1.04,.91,alpha)
			ICE:color=Color(.96,1.02,1.13,alpha)
			EMBER:color=Color(1.13,1.05,.89,alpha)
	RenderingServer.canvas_item_add_triangle_array(p.get_canvas_item(),_indices,points,
		PackedColorArray([color]),_uv,_empty_bones,_empty_weights,tex.get_rid())
	# Spray breaks away from the larger hand-painted folds. Its velocity is
	# different from the wave itself. Never put a glowing dot on every sample.
	for j in 7:
		var f=fposmod(j*.381966+u*.44,1.)
		var i=clampi(roundi(STEPS*(.13+.64*f)),1,STEPS-1)*2
		var pos=points[i].lerp(points[i+1],.5)
		var side=1. if j%2 else -1.
		var spark=pos+across*(r*(1.92+.74*sin(j*8.41+u*7.))*side)
		var ray=axis.rotated(.23*side+sin(j*.912)*.18)
		var reach=r*(.28+fposmod(j*.634,.94))
		var life=alpha*sin(f*PI)
		if index==ICE:
			var across_ice=_normal(ray)*r*.12
			var back=spark-ray*reach
			var peak=spark.lerp(back,.74)
			p.draw_polygon(PackedVector2Array([back,peak+across_ice,spark,peak-across_ice]),PackedColorArray([
				Color(paint[0],life),Color(paint[2],life),Color(paint[3],life),Color(paint[1],life)]))
			p.line(back,spark,Color(paint[3],life),.87)
		else:
			_flick(p,spark-ray*reach,ray,reach,r*.27*side,.0,r*.14,paint[2],paint[4],life)

static func strike(brush,p,e:Dictionary,from:Vector2,at:Vector2,progress:float):
	if not p._motion or progress<0. or progress>=.83:return
	var index=style(e)
	var paint=PAINT[index]
	var axis=(at-from).normalized()
	var size=1.07 if e.unleashed else .90
	var u=progress/.83
	var life=1.-u
	var push=1.-life*life*life
	brush._light(p,at,96.*size,paint[2],.61*life*life)
	brush._light(p,at,43.*size,paint[3],.98*life*life)
	# Spray continues in the direction of the incoming stroke. Leave the
	# damage value legible and keep the jaw and the recipient's eye clear.
	for i in 9:
		var ray=axis.rotated(-2.18+i*.543+.20*sin(i*1.57))
		var grain=fposmod(i*.618,1.)
		var reach=(54.+66.*grain)*push
		var tip=at+ray*(7.+reach)*size+Vector2(0.,u*u*76.)
		var len=size*life*(15.+29.*grain)
		if index==ICE:
			var normal=_normal(ray)*(4.+6.*grain)*life
			var tail=tip-ray*len
			var ridge=tip.lerp(tail,.64)
			p.draw_polygon(PackedVector2Array([tail,ridge+normal,tip,ridge-normal]),PackedColorArray([
				Color(paint[1],life),Color(paint[2],life),Color(paint[3],life),Color(paint[0],life)]))
			p.line(tail,tip,Color(paint[3],life),1.4)
		else:
			var s=-1. if i%2 else 1.
			var width=(5.+8.*grain)*life
			_flick(p,tip-ray*len,ray,len,width*s,4.*life*s,width,paint[1],paint[2],life)
			_flick(p,tip-ray*len*.91,ray,len*.91,width*s,3.*life*s,width*.42,paint[4],paint[3],life)
