extends RefCounted
## 画面只读这一手的回执。三枚戳先绕行，再压成角色印，余势落向受击者或受益的手牌。
const LAND=preload("res://scripts/score.gd").IMPRINT
const COLORS=[Color("ff6946"),Color("4ce7df"),Color("c19bff")]
const LIGHT=[Color("ff9251"),Color("5ef0eb"),Color("d6a6ff"),Color("ffc553")]
const GOLD=Color("ffe7a2")
const WHITE=Color("fffce4")
const INK=Color("210f27")

static func _u(k:float,a:float,b:float)->float:
	return clampf((k-a)/(b-a),0.,1.)

static func _star(p,at:Vector2,r:float,col:Color):
	if r<.6:return
	var a=Vector2(r,0.)
	var b=Vector2(0.,r*1.47)
	var c=(a+b)*.17
	var d=(a-b)*.17
	p.draw_colored_polygon(PackedVector2Array([at-a,at-c,at-b,at+d,at+a,at+c,at+b,at-d]),col)

static func _paint(p,id:int,at:Vector2,diam:float,opacity:float):
	if diam<1. or opacity<=.002:return
	var extent=Vector2.ONE*diam
	p.picture(Rect2(at-extent*.5,extent),"confluence",id,4,2,true,1.,Color(Color.WHITE,opacity))

# 沿同一条曲线画宽窄两层飞白，避免逐帧生成贴图。
static func _silk(p,a:Vector2,b:Vector2,c:Vector2,d:Vector2,head:float,tail:float,width:float,color:Color,opacity:float)->Vector2:
	var points=PackedVector2Array()
	var edge=PackedVector2Array()
	var tint=PackedColorArray()
	var lo=clampf(tail,0.,1.)
	var hi=clampf(head,lo,1.)
	var end=a.bezier_interpolate(b,c,d,hi)
	if opacity<.003 or hi-lo<.002:return end
	for j in 17:
		var along=float(j)/16.
		var w=lerpf(lo,hi,along)
		var pos=a.bezier_interpolate(b,c,d,w)
		points.append(pos)
		edge.append(pos+a.bezier_derivative(b,c,d,w).normalized().orthogonal()*width*.72*sin(PI*along))
		tint.append(Color(color,opacity*along*.55))
	p.draw_polyline_colors(points,tint,width,true)
	p.draw_polyline_colors(edge,tint,2.,true)
	for j in 17:tint[j]=Color(WHITE,opacity*float(j)/18.)
	p.draw_polyline_colors(points,tint,maxf(width*.19,1.),true)
	return end

static func _scatter(p,at:Vector2,u:float,h:int,power:float):
	if u<=0. or u>=1.:return
	var fade=1.-u*u
	var hue=LIGHT[h]
	for j in 24:
		var ray=Vector2.from_angle(j*2.39996+float(h))
		var burst=power*(68.+float(j*59%101))*(1.-pow(1.-u,3.))
		var pos=at+ray*burst*Vector2(1.22,.86)
		if h==1:pos.y+=90.*u*u-47.*u
		elif h==2:pos.y-=60.*u
		var col=Color(WHITE if j%3==0 else (GOLD if j%3==1 else hue),fade)
		if j%4==0:_star(p,pos,fade*(5+j%6),col)
		else:
			var tip=ray*(4.+float(j%4)*4.)*fade
			var side=ray.orthogonal()*2.1*fade
			p.draw_colored_polygon(PackedVector2Array([pos+tip,pos+side,pos-tip*1.45,pos-side]),col)

static func _wheel(p,at:Vector2,k:float,h:int):
	var reveal=smoothstep(.07,.31,k)
	var fade=1.-smoothstep(.44,.8,k)
	var power=reveal*fade
	if power<.005:return
	var rad=56.+reveal*62.-smoothstep(.255,.34,k)*40.+smoothstep(.34,.66,k)*66.
	var spin=1.55*(1.-pow(1.-minf(k/.75,1.),3.))
	var hue=LIGHT[h]
	p.dot(at,rad*.95,Color(INK,.27*power))
	for n in 3:
		var angle=spin+TAU*n/3.
		var r=rad*(1.+.025*sin(6.*k+n))
		p.draw_arc(at,r,angle,angle+1.86,30,Color(COLORS[n],.28*power),7.,true)
		p.draw_arc(at,r,angle,angle+1.86,30,Color(GOLD,.93*power),1.7,true)
		p.draw_arc(at,r+7.,angle+.2,angle+1.53,24,Color(hue,.77*power),1.35,true)
		_star(p,at+Vector2.from_angle(angle+1.97)*r,8.5*power,Color(WHITE,power))
	for j in 36:
		var dir=Vector2.from_angle(TAU*j/36.-spin)
		var r=rad*.92
		p.line(at+dir*(r-3.-5.*float(j%3==0)),at+dir*r,Color(GOLD,.78*power),1.7)
	_paint(p,h,at,rad*1.98,power)
	_scatter(p,at,_u(k,.31,.74),h,.98)
	var flash=1.-_u(absf(k-.32),.0,.108)
	if flash>.01:
		p.dot(at,44.*flash,Color(WHITE,.55*flash))
		_star(p,at,64.*flash,Color(WHITE,flash))

static func _gather(p,e:Dictionary,k:float,center:Vector2,y:float):
	var colors=e.seal_cue.get("colors",[])
	if colors.size()!=3 or k>.35:return
	for j in 3:
		var u=_u(k,.012*j,.305+.013*j)
		var ori=Vector2(102.+42.*j,y+22.)
		if j==2 and e.from.x>0. and e.from.y>0.:ori=e.from
		var dir=Vector2.from_angle(-PI*.5+TAU*j/3.)
		var arc=center+dir*261.
		var elbow=ori+Vector2(46.,-268.+j*64.) if j!=2 else ori+Vector2(95.,-200.)
		var w=smoothstep(0.,1.,u)
		var end=_silk(p,ori,elbow,arc,center,w,w-.48,14.,COLORS[colors[j]],1.-smoothstep(.88,1.,u))
		var size=(16.+15.*sin(PI*u))*(1.-smoothstep(.82,1.,u))
		if size>2.:
			p.dot(end,size*1.28,Color(COLORS[colors[j]],.4))
			p.cards.stamp(p,end,size,int(colors[j]))

static func _release(p,cue:Dictionary,k:float,at:Vector2,aim:Vector2):
	var h=int(cue.hero)
	var age=_u(k,.316,LAND)
	var fade=1.-smoothstep(LAND,.88,k)
	if age<=0. or fade<.001:return
	var span=aim-at
	var b=at+span*.31+Vector2(0,[85.,-71.,-176.,-235.][h])
	var c=at+span*.72+Vector2(0,[115.,71.,-65.,-135.][h])
	var path_t=age*age*(2.-age)
	var line=_silk(p,at,b,c,aim,path_t,path_t-.77+_u(k,LAND,.82)*.77,19.,LIGHT[h],fade)
	var burst=_u(k,LAND,.93)
	var growth=1.-pow(1.-burst,3.)
	var size=(96.+age*82.+growth*62.)*smoothstep(.0,.45,age)
	match h:
		0:
			_paint(p,4,line+Vector2(0.,-48.*growth),size*1.26,fade)
			if burst>0.:
				var r=Vector2(148,-86)*growth
				_silk(p,aim-r,aim-Vector2(34,-48),aim+Vector2(57,14),aim+r,1.,0.,15.,GOLD,fade)
		1:
			for j in 3:
				var lead=clampf(path_t-.16*j,0.,1.)
				var pos=at.bezier_interpolate(b,c,aim,lead)
				_paint(p,5,pos+Vector2(-j*29.,j*24.-growth*24.),size*(1.27-.24*j),fade*(1.-.27*j))
		2:
			for j in 4:
				var angle=k*9.+float(j)*TAU/4.
				var radius=(.5+.5*age)*(60.+growth*85.)
				_paint(p,6,line+Vector2.from_angle(angle)*radius*Vector2(1.,.7),size*(.19+.045*j),fade*.84)
			_paint(p,6,line,size*.75,fade)
		3:
			_paint(p,7,line+Vector2(0.,-34.*growth),size*.94,fade)
			for j in 6:
				var v=clampf(path_t-.05-.084*j,0.,1.)
				var pos=at.bezier_interpolate(b,c,aim,v)
				var flick=Vector2.from_angle(8.*k+j*1.25)*32.
				_star(p,pos+flick,(7.+j%3)*age,Color(GOLD,fade))
	if burst>0.:
		var rad=18.+growth*80.
		p.draw_arc(aim,rad,0.,TAU,52,Color(LIGHT[h],fade*.59),6.*fade,true)
		p.draw_arc(aim,rad+4.,0.,TAU,52,Color(WHITE,fade*.92),1.7,true)
		_scatter(p,aim,burst,h,.89 if h<2 else .69)
		_star(p,aim,42.*(1.-growth),Color(WHITE,fade))

static func paint(p,e:Dictionary,k:float,body:Vector2,foe:Vector2,y:float,origins:Dictionary):
	if k<0. or k>.96:return
	var cue=e.seal_cue
	var h=int(cue.hero)
	if not cue.has("origin"):
		cue.origin=Vector2(clampf(body.x+195.,450.,605.),clampf(body.y-28.,298.,y-156.))
		cue.end=foe
		if h>=2 and int(cue.get("slot",-1))>=0:
			cue.end=Vector2(origins.get(cue.slot,Vector2(823.,y))).clamp(Vector2(278,0),Vector2(1322.,y+46.))
		elif cue.get("target",-1)<0:cue.end=body
	var at=cue.origin
	_wheel(p,at,k,h)
	_gather(p,e,k,at,y)
	_release(p,cue,k,at,cue.end)
	var alpha=smoothstep(.26,.41,k)*(1.-smoothstep(.67,.94,k))
	if alpha>.01:
		var pos=at+Vector2(0,131.-14.*smoothstep(.25,.69,k))
		var line=Rect2(pos-Vector2(105,33),Vector2(210,66))
		for i in 5:
			var width=102.-i*6.
			p.line(pos-Vector2(width,14.-6.*i),pos+Vector2(width,4.*i-12.),Color(INK,.43*alpha),25.)
		p.brush(line,cue.name,53,Color(WHITE,alpha))
		for signum in [-1.,1.]:_star(p,pos+Vector2(93.*signum,0.),5.,Color(LIGHT[h],alpha))
