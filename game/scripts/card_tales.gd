extends RefCounted
## Animated woodcut leaves. All motion takes place in a local 400 × 220
## aperture. The canvas owns the hand rotation; this layer never resets it.
const WARM=Color("ffcf59")
const PAPER=Color("fff8e0")
const FIRE=Color("ff5525")
const WATER=Color("64f3f9")
const INDIGO=Color("12223d")
const LAVENDER=Color("d9afff")
const RUST=Color("b73c24")
const PRINT=preload("res://scripts/tale_prints.gd")
var _uv=PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)])
var _plates=PRINT.new()
var _light:GradientTexture2D
var _p
var _rect:Rect2
var _unit:Vector2
var _px:float
var _time:float
var _small:bool

func paint(p,r:Rect2,hero:int,index:int,now:float,partial:bool=false)->void:
	if r.size.x<32 or r.size.y<20:return
	_p=p
	_rect=r
	_unit=r.size/Vector2(400,220)
	_px=minf(_unit.x,_unit.y)
	_time=now
	_small=partial or r.size.x<170.0
	match hero*100+index:
		49:_homecoming()
		50:_daybreak()
		51:_echo()
		61:_folds()
		63:_last_stroke()
		149:_breaker()
		150:_spine()
		151:_wick()
		161:_roll_call()
		163:_steam()
		249:_dreams()
		250:_fracture()
		251:_lotus()
		261:_tides()
		263:_lamps()
		349:_carp()
		350:_lives()
		351:_reply()
		361:_pisces()
		363:_leap()
	_p=null

func _loop(seconds:float,phase:float=0)->float:
	return fposmod(_time/seconds+phase,1.0)

func _ease(t:float)->float:
	return smoothstep(0,1,t)

func _pulse(t:float)->float:
	return sin(clampf(t,0,1)*PI)

func _in(v:Vector2)->Vector2:
	return _rect.position+v*_unit

func _safe(v:Vector2,extra:float=1.5)->Vector2:
	return _in(Vector2(clampf(v.x,extra,400-extra),clampf(v.y,extra,220-extra)))

func _beam(a:Vector2,b:Vector2,c:Color,wide:float=2.5,alpha:float=1):
	if alpha<.025:return
	_p.line(_safe(a),_safe(b),Color(c,alpha),maxf(.66,wide*_px))

func _disk(q:Vector2,r:float,c:Color,alpha:float=1):
	var bound=minf(minf(q.x,q.y),minf(400-q.x,220-q.y))-.7
	var rad=minf(r,bound)
	if rad>.1 and alpha>.02:_p.dot(_in(q),rad*_px,Color(c,alpha))

func _spark(q:Vector2,r:float,c:Color,k:float=1):
	if r<1 or k<.02:return
	var w=r*.18
	_beam(q-Vector2(0,r),q+Vector2(0,r),c,w,k)
	_beam(q-Vector2(r*.72,0),q+Vector2(r*.72,0),c,w,k)
	_disk(q,r*.29,PAPER,k)

func _glow(q:Vector2,r:float,c:Color,k:float=.45):
	if r<=0 or k<.02:return
	if _light==null:
		var gradient=Gradient.new()
		gradient.offsets=PackedFloat32Array([0,.22,.58,1])
		gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.61),Color(1,1,1,.13),Color(1,1,1,0)])
		_light=GradientTexture2D.new()
		_light.gradient=gradient
		_light.height=96
		_light.width=96
		_light.fill=GradientTexture2D.FILL_RADIAL
		_light.fill_from=Vector2(.5,.5)
		_light.fill_to=Vector2(.5,0)
	var target=Rect2(_in(q-Vector2.ONE*r),Vector2.ONE*2*r*_unit)
	var crop=target.intersection(_rect)
	if crop.has_area():
		var source=Rect2((crop.position-target.position)/target.size*96,crop.size/target.size*96)
		_p.draw_texture_rect_region(_light,crop,source,Color(c,k))

func _figure(id:String,at:Vector2,w:float,h:float,angle:float=0,k:float=1,flip:bool=false):
	if k<.035 or w<1 or h<1:return
	var tex=_plates.get_print(id)
	if tex==null:return
	var x=Vector2.from_angle(angle)*w*.5
	var y=Vector2.from_angle(angle+PI*.5)*h*.5
	var free=x.abs()+y.abs()+Vector2.ONE
	var center=at.clamp(free,Vector2(400,220)-free)
	if flip:x=-x
	var q=PackedVector2Array([_in(center-x-y),_in(center+x-y),_in(center+x+y),_in(center-x+y)])
	_p.draw_polygon(q,PackedColorArray([Color(1,1,1,clampf(k,0,1))]),_uv,tex)

func _arc(center:Vector2,rx:float,ry:float,start:float,end:float,c:Color,k:float,width:float=2.2):
	if k<.025 or rx<1 or ry<.6:return
	var pts=PackedVector2Array()
	for i in 17:
		var a=lerpf(start,end,i/16.0)
		pts.append(_safe(center+Vector2(cos(a)*rx,sin(a)*ry)))
	_p.draw_polyline(pts,Color(c,k),maxf(.67,width*_px),true)

func _leaf(root:Vector2,tip:Vector2,width:float,ink:Color,k:float,lit:Color=PAPER):
	if k<.025 or width<.43 or root.distance_squared_to(tip)<2.0:return
	var n=(tip-root).normalized().orthogonal()*width
	var a=root.lerp(tip,.32)+n*.84
	var b=root.lerp(tip,.62)+n
	var c=root.lerp(tip,.57)-n*.84
	var d=root.lerp(tip,.23)-n*.53
	var p=PackedVector2Array([_in(root),_in(a),_in(b),_in(tip),_in(c),_in(d)])
	_p.poly(p,Color(ink,k))
	_p.draw_polyline(PackedVector2Array([p[0],p[1],p[2],p[3]]),Color(lit,k),maxf(.81,2.4*_px),true)

func _ripple(q:Vector2,u:float,size:float,c:Color):
	_arc(q,9+u*size,3+u*size*.16,.07,PI*1.86,c,_pulse(u)*.84)
	if not _small:_arc(q,6+u*size*.58,2+u*size*.09,.6,PI+.31,PAPER,_pulse(u)*.80,1.8)

func _wave(y:float,phase:float,h:float,c:Color,k:float):
	var lower=PackedVector2Array()
	var edge=PackedVector2Array()
	for n in 31:
		var a=phase+n*.574
		var q=Vector2(n*400.0/30.0,y+(sin(a)+.31*sin(2*a+.25))*h)
		edge.append(_safe(q))
	lower.append_array(edge)
	lower.append(_safe(Vector2(400,220)))
	lower.append(_safe(Vector2(0,220)))
	_p.poly(lower,Color(c,k*.50))
	_p.draw_polyline(edge,Color(c.lerp(PAPER,.49),k),maxf(1.0,2.7*_px),true)

func _wisp(q:Vector2,t:float,r:float,c:Color):
	var flame=[]
	for pair in [[-1,.6],[1,.4]]:
		var side=pair[0]
		var edge=PackedVector2Array()
		for i in 7:
			var u=i/6.0
			var x=sin(t*1.72+u*6.7)*u*.28+side*pow(_pulse(u),.7)*(.47-.29*u)
			edge.append(_safe(q+Vector2(x,-u)*r))
		flame.append(edge)
	var body=PackedVector2Array()
	body.append_array(flame[0])
	for i in range(5,0,-1):body.append(flame[1][i])
	_p.poly(body,Color(c,.89))
	_p.draw_polyline(flame[1],Color(PAPER,.82),maxf(.8,_px*2.2),true)
	_glow(q-Vector2(0,.36*r),r*.44,WARM,.88)
	_disk(q-Vector2(0,.32*r),r*.13,PAPER,.94)

# 阿翎  ·  Returning fire, a blade through sunlight, a fluttering feather,
# a folded star chart and the final red brushstroke at the Dragon Gate.
func _homecoming():
	var t=_time*2.9
	for side in [-1,1]:
		var hearth=Vector2(200+150*side,202)
		_glow(hearth,77,FIRE,.51+.14*sin(t+side))
		for i in (2 if _small else 4):
			var at=hearth+Vector2(side*(23-16*i),-4+3*(i%2))
			var h=18+5*i+8*sin(t*1.4+i*3.4+side)
			var tip=at+Vector2(-side*h*.84,-h)
			_leaf(at,tip,4.9+2.1*sin(t+i),FIRE,.72,WARM)
			var f=_loop(1.86,i*.29)
			_disk(tip+Vector2(5*side,-40*f),2.1,WARM,_pulse(f))
		var u=_loop(4.27,side*.18)
		var q=Vector2(200+side*(164-124*u),142-65*_pulse(u)+26*u)
		_glow(q,32,WARM,_pulse(u)*.46)
		_figure("quill",q,23,38,-.54-side*.77+u*2.1,_pulse(u)*.78,side<0)
	var nest=Vector2(225,166)
	_glow(nest,63,WARM,.28+.11*sin(t))
	_spark(nest,8+4*cos(t),PAPER,.85)

func _daybreak():
	# Sky opens from the tip of the sword. Split light runs through the
	# upright cleft instead of laying a second blade across the illustration.
	var u=_loop(3.6)
	var root=Vector2(221,85)
	var sky=Vector2(217,5)
	var tip=root.lerp(sky,_ease(u*1.96))
	var k=_pulse(u)
	var pulse=_pulse(u*1.76)
	_glow(tip,73,WARM,.83*k)
	_beam(root,tip,WARM,16,.30*k)
	_beam(root,tip,PAPER,5.5,.81*k)
	_spark(tip,26*pulse,PAPER)
	for side in [-1,1]:
		var n=root+Vector2(side*13,-19)
		var shoulder=tip+Vector2(side*34,11)
		var edge=tip+Vector2(side*83,27)
		_beam(n,shoulder,WARM,2.7,pulse*.73)
		_beam(shoulder,edge,PAPER,2,pulse*.66)
		for i in (3 if _small else 6):
			var f=_loop(1.91,.189*i+.11*side)
			var q=Vector2(219+side*f*(30+i*16),43+f*(43+i*13))
			_beam(q,q+Vector2(side*5,8),WARM,2.7,_pulse(f)*.81)
	_glow(root,45,FIRE,.28+.17*sin(_time*3.6))

func _echo():
	# The gold blossom worn behind her ear catches a voice on the wind.
	var ear=Vector2(181,147)
	for i in 3:
		var f=_loop(2.42,.33*i)
		_arc(ear,17+92*f,16+86*f,4.99,6.69,WARM,_pulse(f)*.66,3.2-1.2*f)
	for i in (3 if _small else 5):
		var f=_loop(4.36+i*.12,i*.207)
		var point=ear+Vector2(f*166,-63*f+32*sin(f*TAU+i*.73))
		var axis=Vector2.from_angle(_time*2.1+i*3.24)
		_leaf(point,point+axis*(13+3*(i%2)),4.8,WARM,_pulse(f)*.85)
	_glow(ear,42,WARM,.55+.16*sin(_time*1.94))
	_spark(ear,7+5*cos(_time*2.4),PAPER)
	var u=_loop(4.4)
	var feather=Vector2(269+22*sin(TAU*u*1.6),51+114*u)
	_figure("quill",feather,37,49,.43*sin(TAU*u)+.48,_pulse(u)*.78)

func _folds():
	var stars=[Vector2(50,156),Vector2(108,126),Vector2(172,145),Vector2(215,125),Vector2(273,131),Vector2(326,70)]
	var u=_loop(4.8)
	var step=clampf(u*6,0,5)
	for i in stars.size():
		var q=stars[i]+Vector2(0,sin(_time*1.4+i)*3)
		var flash=maxf(.0,1.0-absf(step-i))
		_glow(q,13+flash*18,WARM,.55)
		_spark(q,4+flash*10,PAPER)
		if i<5:
			_beam(q,stars[i+1],WARM,1.7,.41)
			_beam(q,q.lerp(stars[i+1],clampf(step-i,0,1)),PAPER,2.3,minf(.78,(1-u)*6))
	var f=mini(4,floori(step))
	var path=stars[f].lerp(stars[f+1],step-f)
	_figure("swallow",path-Vector2(0,14),47,25+8*cos(_time*8),-.31+.44*sin(_time*3.4),_pulse(u)*.93)

func _last_stroke():
	var u=_loop(4.13)
	var rest=clampf((1-u)*4,0,1)
	var a=Vector2(331,65)
	var b=Vector2(244,202)
	var c=Vector2(38,198)
	var d=Vector2(100,94)
	var tip=a
	for i in 32:
		var v=(i+1)/32.0
		if v>_ease(u*1.36):break
		var q=a.bezier_interpolate(b,c,d,v)
		var width=2.7+_pulse(v)*7
		_beam(tip,q,FIRE,width*1.68,rest*.37)
		_beam(tip,q,WARM,width*.68,rest*.79)
		if i%4!=2:_beam(tip,q,PAPER,1.7,rest*.91)
		tip=q
	var h=Vector2(13,-20).rotated(.35*sin(_time*3.0))
	_glow(tip,36,WARM,rest*.69)
	_figure("brush",tip+h,34,56,.53+.3*sin(_time*3),_pulse(u)*.76)
	for i in 4:
		var f=_loop(1.11,i*.25)
		var q=tip+Vector2(21+f*34,12-i*7-29*f)
		_spark(q,9*_pulse(f),WARM,rest*.82)
func _breaker():
	_wave(194,_time*2.29,10.4,WATER,.52)
	for side in [-1,1]:
		var x=200+side*122
		for j in (4 if _small else 8):
			var u=_loop(1.74+j*.038,j*.137+.5*side)
			var q=Vector2(x+side*48*u,196-_pulse(u)*(31+j*8))
			var k=_pulse(u)
			_disk(q,4.9*k,WATER,k*.79)
			_disk(q,2.9*k,PAPER,k)
		var u=_loop(2.12,side*.25)
		var curl=Vector2(x+26*side,194-21*_pulse(u))
		var a=-2.3 if side<0 else -1.4
		_arc(curl,49,39,a,a+1.32,WATER,_pulse(u)*.72,5.5)
		_arc(curl,43,34,a+.29,a+1.81,PAPER,_pulse(u)*.86,2.7)
	_wave(205,_time*3.76,5.6,PAPER,.90)

func _spine():
	for i in (3 if _small else 5):
		var u=_loop(5.44,i*.20)
		var x=43+314*u
		var k=_pulse(u)
		var h=23+53*k
		var tip=Vector2(x,196-.47*h)
		_figure("fin",tip,57,h,.16*cos(PI*u),k)
		_ripple(Vector2(x,188),_loop(1.36,i*.18),34,WATER)
		if not _small:
			var v=_loop(1.9,i*.2)
			_arc(Vector2(x+10,172-v*114),6,6,0,TAU,WATER,_pulse(v)*.90,2.7)
	_wave(199,_time*2.5,5.4,INDIGO,.96)
	_wave(196,-_time*1.4,3.2,WATER,.72)

func _wick():
	var t=_time*1.28
	var beacon=Vector2(291,75)
	# The lighthouse throws its own beam over the rain and the reef.
	var far=Vector2(12,140+44*sin(t))
	var glow=19+8*cos(t)
	for i in 3:
		var d=glow*(1.0+i*.64)
		var cone=PackedVector2Array([_in(beacon-Vector2(0,5)),_safe(far-Vector2(0,d)),_safe(far+Vector2(0,d)),_in(beacon+Vector2(0,5))])
		_p.poly(cone,Color(WARM,.126-i*.019))
	var pulse=.65+.25*cos(t*2.91)
	_glow(beacon,74,WARM,pulse)
	_spark(beacon,16+7*cos(t*1.96),PAPER)
	for j in (5 if _small else 11):
		var u=_loop(.98+.033*j,.341*j)
		var x=49+(j*117)%330
		var pos=Vector2(x-32*u,34+152*u)
		_beam(pos,pos-Vector2(7,-10),WATER,1.6,_pulse(u)*.64)
	_wave(204,_time*2.6,6.68,WATER,.43)

func _roll_call():
	var wave=_loop(5.95)*18
	for j in 18:
		var a=PI*1.012+1.48*j/17
		var k=pow(clampf(1.0-fposmod(wave-j,18)/5.6,0,1),1.1)
		var pivot=Vector2(319,204)
		var axis=Vector2.from_angle(a)
		var q=pivot+axis*166
		var tone=WARM if j%3 else WATER
		_beam(q-axis*5,q+axis*6,tone,1.9,.56)
		_disk(q,2.3+k*3,tone,.61+k*.36)
		if k>.1:
			_glow(q,28,tone,k*.72)
			_spark(q,12*k,PAPER)
	var swing=.32*sin(_time*3.77)
	var hang=Vector2(69,43)
	var at=hang+Vector2(0,107).rotated(swing)
	_beam(hang,at,WARM,3.2,.77)
	_figure("brass",at,47,47,swing,.90)
	_arc(at,37,32,.05,1.20,WARM,absf(sin(_time*3.77)),2.4)

func _steam():
	var sun=Vector2(101,77+9*sin(_time*.97))
	_glow(sun,97,WARM,.47+.21*sin(_time*1.4))
	var mast=Vector2(205,69)
	for i in 7:
		var f=_loop(2.18,.1428*i)
		var pos=mast-Vector2(156*f,14+38*f+5*sin(_time*2.6+i))
		_disk(pos,5+16*f,INDIGO,_pulse(f)*.45)
		_disk(pos-Vector2(0,4),4+13*f,PAPER,_pulse(f)*.26)
	for side in [-1,1]:
		for i in (4 if _small else 8):
			var u=_loop(1.23+i*.06,i*.14+.17*side)
			var pos=Vector2(204+side*(38+109*u),191-_pulse(u)*(16+5.1*i))
			_beam(pos,pos-Vector2(6*side,6),WATER,2.7,_pulse(u)*.9)
			_disk(pos,3.6,PAPER,_pulse(u))
	_wave(201,_time*2.48,7.5,WATER,.73)
func _dreams():
	for i in (2 if _small else 3):
		var u=_loop(5.1+i*.6,i*.37+.118)
		var k=minf(1,_pulse(u)*3)
		var x=[63,328,101][i]+sin(_time*1.67+i)*13
		var q=Vector2(x,172-134*u)
		var breath=sin(_time*3.22+i)
		var scale=[.78,.69,.56][i]
		var width=(55+9*breath)*scale
		_glow(q,51*scale,LAVENDER,k*.83)
		for j in 3:
			var tip=q+Vector2((j-1)*width*.214,5)
			for n in 6:
				var point=q+Vector2((j-1)*width*.209+sin(n*1.3+_time*2.8+i)*6,10+n*7.3*scale)
				_beam(tip,point,WATER if j%2 else PAPER,2.6,k*(.95-.1*n))
				tip=point
		_figure("jelly",q,width,(50-4.6*breath)*scale,cos(_time*1.45+i)*.21,k)

func _fracture():
	var u=_loop(3.62)
	var k=_ease(u*4)*_ease(3.91*(1.0-u))
	var center=Vector2(201+sin(_time*.9)*9,120)
	_glow(center,69,LAVENDER,.46*_pulse(u))
	for n in (5 if _small else 8):
		var a=n*.785+(.31 if n%2 else .03)
		var dir=Vector2.from_angle(a)
		var axis=dir.orthogonal()
		var start=center+dir*(16+24*k)
		var joint=center+dir*(41+17*k)+axis*11
		var tip=center+Vector2(dir.x*159,dir.y*86)
		var branch=joint.lerp(tip,.53)+axis*(22 if n%2 else -21)
		_beam(start,joint,PAPER,2.4,k*.73)
		_beam(joint,tip,WATER,2.1,k*.69)
		_beam(joint,branch,LAVENDER,2.0,k*.72)
		var at=joint.lerp(tip,_pulse(u))
		var facet=PackedVector2Array([_safe(at+dir*13),_safe(at-dir*9),_safe(at+axis*11)])
		_p.poly(facet,Color(LAVENDER,k*.69))
		_spark(at,9*k,PAPER,k)

func _lotus():
	var base=Vector2(249,133)
	var f=.5+.5*sin(_time*1.03)
	_glow(base,66,WARM,.30+.35*f)
	for i in [2,-2,0,1,-1]:
		var angle=-PI*.5+i*(.39+.17*f)
		var tip=base+Vector2.from_angle(angle)*(75-7*abs(i))
		_leaf(base,tip,12,PAPER,.29+.15*f)
		_spark(tip,8*f,LAVENDER,.88)
	for i in (3 if _small else 6):
		var u=_loop(4.31+i*.094,i*.167)
		var pt=Vector2(59+53*i+23*sin(u*TAU),177-119*u)
		_leaf(pt,pt+Vector2(7,12).rotated(u*6.0),6,LAVENDER,_pulse(u))
	_ripple(Vector2(246,178),_loop(2.43),76,LAVENDER)

func _tides():
	var rise=sin(_time*1.7)
	var moon=Vector2(347,143)
	_glow(moon,62,WATER,.49+.21*rise)
	_arc(moon,29,29,3.45,5.61,PAPER,.53+.23*rise,3.4)
	for i in 3:
		var phase=_time*(1.44+.44*i)+i*.53
		_wave(177+12*i-6*rise,phase,8.1+1.3*rise,[LAVENDER,WATER,PAPER][i],.54)
		var f=_loop(2.53,i*.34)
		_ripple(moon+Vector2(-12*i,38),f,44,WATER)
	for j in (3 if _small else 7):
		var u=_loop(2.18,j*.134)
		var q=Vector2(128+j*21+6*sin(_time*2+j),185-94*u)
		_arc(q,4+u*4,4+u*4,0,TAU,PAPER,_pulse(u)*.88,1.93)
		_disk(q-Vector2(2,3),2,WATER,_pulse(u))

func _lamps():
	for i in (5 if _small else 8):
		var u=_loop(4.3+i*.28,.13*i+.19)
		var scale=.46+(i%4)*.17
		var k=clampf(_pulse(u)*2.7,0,1)
		var x=113+i*33+sin(_time*1.21+i)*10
		var pos=Vector2(x,193-157*u)
		_glow(pos,59*scale,WARM,.58*k)
		_figure("lantern",pos,29*scale,44*scale,.14*sin(_time*1.3+i*3.9),k*.84)
		var a=Vector2(x,190)
		_beam(a,a+Vector2(-8*scale,15),WARM,2.2,k*.61)
		if i%3==1:_ripple(a,_loop(2.22,i*.153),27,LAVENDER)

# 橘九  ·  Three kinds of fish, nine little souls and the pawprint mail.
func _carp():
	for i in (3 if _small else 4):
		var f=_loop(3.65+i*.17,i*.25)
		var u=_pulse(f)
		var k=minf(1.0,2.7*u)
		var q=Vector2(44+301*f,179-(75+16*i)*u)
		if i%2==1:q.x=400-q.x
		var angle=-cos(f*PI)*(.7+i*.04)
		if i%2==1:angle=-angle
		var w=53-6*i
		_figure("koi",q,w,w*(.81+.09*sin(_time*8.3)),angle,k,i%2==1)
		_disk(q+Vector2((26 if i%2 else -26),7),3,WARM,k*.8)
		_ripple(Vector2(78+84*i,185),_loop(1.86,i*.21),46,WARM)

func _lives():
	var t=_time*1.39
	for j in 9:
		var a=TAU*j/9.0+t*.54
		var q=Vector2(200+146*cos(a),113+77*sin(a))
		var size=13+6*sin(a)
		_glow(q,29,FIRE,.73)
		_wisp(q+Vector2(0,size*.45),t+j,size*1.5,WARM)
	var pos=Vector2(303+7*cos(t),158+8*sin(t*2.1))
	_glow(pos,62,WARM,.51+.17*cos(t*2))
	_figure("neko",pos,52,49,.2*sin(t*2.7))
	_spark(pos-Vector2(27,13),7+5*cos(t*3.2),PAPER)

func _reply():
	var u=_loop(4.38)
	var k=minf(1.0,4.0*_pulse(u))
	var f=clampf(u*1.15,0,1)
	var pos=Vector2(47+288*f,173-81*f+sin(_time*4.1)*8)
	for i in 7:
		var q=Vector2(47+41*i,174-12*i+10*(1 if i%2 else -1))
		var strength=_ease((u-i*.119)*14)*k
		_figure("paw",q,23,21,1.07 if i%2 else .69,strength)
	_figure("post",pos,68,50,-.33+.15*cos(_time*4),k)
	for side in [-1,1]:
		var wing=pos+Vector2(side*23,-8)
		var tip=wing+Vector2(side*18,-24+11*sin(_time*9))
		_leaf(wing,tip,6,PAPER,k,WARM)

func _pisces():
	var fish=[Vector2(-1,-.44),Vector2(-.6,0),Vector2(-.14,-.41),Vector2(.4,-.46),Vector2(1,0),Vector2(.28,.38),Vector2(-.16,.32),Vector2(-.6,0),Vector2(-1,.43),Vector2(-1,-.44)]
	var pos=Vector2(187+96*sin(_time*.89),124+24*cos(_time*1.41))
	var prior=Vector2.ZERO
	for i in fish.size():
		var q=pos+fish[i]*82
		q.y+=sin(_time*3.19+i*.73)*9
		var k=.56+.34*sin(_time*2.37+i*1.51)
		if i>0:_beam(prior,q,WARM,2.31,.94)
		_glow(q,20,WARM,k*.81)
		_spark(q,5.6+6.9*k,PAPER,.96)
		prior=q
	_disk(pos+Vector2(35,0),5,PAPER)
	for j in 3:
		var u=_loop(1.9,j*.3)
		var q=pos+Vector2(89+14*u,-4-51*u)
		_arc(q,4+3*u,4+3*u,0,TAU,WARM,_pulse(u),2.31)

func _leap():
	var u=_loop(5.38)
	var k=minf(1.0,3.44*_pulse(u))
	var shift=_ease((u-.19)/.47)
	var q=Vector2(54+287*u,167-72*_pulse(u)+12*cos(_time*3.4))
	var path=PackedVector2Array()
	for i in 16:
		var d=i/15.0
		var point=q+Vector2(-139*shift*d,31*sin(d*9.6+_time*4)*d+21*d*shift)
		path.append(point)
	for i in range(15,0,-1):
		var r=14-i*.61
		var fade=shift*k
		_beam(path[i],path[i-1],RUST,r*2.01,fade)
		_disk(path[i],r,WARM,fade)
		_disk(path[i]-Vector2(0,r*.42),r*.44,PAPER,fade)
	_figure("koi",q,63,51,-.49,(1-shift)*k)
	_figure("dragon",q,65,63,-.17+.15*sin(_time*3.42),shift*k)
	_glow(q+Vector2(22,3),40,WARM,shift*k*.68)
	_spark(q+Vector2(32,0),12*shift,WARM,k)
