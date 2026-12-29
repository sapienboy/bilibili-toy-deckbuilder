extends RefCounted
## 航海栏、人物小像、护盾和邮戳共用同一组颜料。只在逻辑画布上布局。
const Case=preload("res://scripts/guild_skin.gd")
const BONE=Color("fff0ce")
const GOLD=Color("e8b977")
const UMBER=Color("281520")
const DARK=Color("121220")
const HEADS=[Rect2(243,36,204,204),Rect2(864,22,201,201),Rect2(222,625,190,190),Rect2(810,661,291,291)]

static func icon(p,index:int,r:Rect2,tint:Color=Color.WHITE):
	p.picture(r,"watchmarks",index,4,4,true,1.25,tint)

static func _trace(p,points:PackedVector2Array,ink:Color,width:float):
	var pts=points.duplicate()
	pts.append(pts[0])
	p.draw_polyline(pts,ink,width,true)

static func _path(r:Rect2,cut:float)->PackedVector2Array:
	var a=r.position
	var b=r.end
	return PackedVector2Array([a+Vector2(cut,0),Vector2(b.x-cut,a.y),Vector2(b.x,a.y+cut),b-Vector2(0,cut),b-Vector2(cut,0),Vector2(a.x+cut,b.y),Vector2(a.x,b.y-cut),a+Vector2(0,cut)])

static func _leaf(p,r:Rect2,h:int,pts:PackedVector2Array,alpha:float):
	var points=PackedVector2Array()
	for vertex in pts:points.append((vertex-r.position)/r.size)
	p.poly(pts,Color(Case.PALETTE[h][0]))
	Case._face(p,r,h,points,Color(.92,.88,.88,alpha),Rect2(.24,.14,.49,.72))

static func canopy(p,hero:int,base:Rect2):
	var edge=Color(Case.PALETTE[hero][3])
	var curtain=Rect2(base.position,base.size+Vector2(0,52))
	p.shade(curtain,Color(DARK,.99),Color(DARK,.0))
	p.draw_rect(base,Color(DARK,.8))
	Case.cloth(p,base,hero,Color(.76,.72,.74,.66),Rect2(.188,.075,.618,.84))
	p.shade(base,Color(DARK,.42),Color(DARK,.76))
	var height=base.end.y-5.
	p.line(Vector2(base.position.x,height+2.),Vector2(base.end.x,height+2.),Color(UMBER,.85),3.2)
	for side in [-1.,1.]:
		var anchor=Vector2(p.w*.5+side*127.,height)
		var length=p.w*.5+absf(base.position.x)-127.
		p.line(anchor,anchor+Vector2(length*side,0),Color(edge,.62),1.45)
		for j in 4:
			var pos=anchor+Vector2((13.+j*13.)*side,0.)
			p.diamond(pos,4.-.55*j,Color(edge,1.-j*.18))

static func round_mark(p,hero:int,bar:float,turn:String,boss:bool):
	var r=Rect2(p.w*.5-146.,-4.,292.,bar+11.)
	var pt=r.position
	var center=r.get_center()
	var hue=Color(Case.PALETTE[hero][3])
	var h=r.size.y
	var points=PackedVector2Array([pt,pt+Vector2(292,0),pt+Vector2(275,22),pt+Vector2(269,h-22),pt+Vector2(251,h-12),pt+Vector2(174,h-12),pt+Vector2(146,h),pt+Vector2(118,h-12),pt+Vector2(41,h-12),pt+Vector2(23,h-22),pt+Vector2(17,22)])
	p.poly(Transform2D(0,Vector2(0,4))*points,Color("140d16c7"))
	_leaf(p,r,hero,points,.90)
	_trace(p,points,Color(UMBER,.9),5.)
	_trace(p,points,hue,1.8)
	for signum in [-1.,1.]:
		var tip=Vector2(center.x,bar-2.)
		var side=Vector2(signum,0)
		p.line(tip,tip+side*24.-Vector2(0,8),Color(hue,.83),1.5)
		p.line(tip+side*24.-Vector2(0,8),tip+side*99.-Vector2(0,8),Color(hue,.68),1.4)
		p.diamond(tip+side*103.-Vector2(0,8),3.,hue)
		var pin=Vector2(center.x+signum*106.,bar*.39)
		p.diamond(pin,8.,Color(DARK,.77))
		p.diamond(pin,5.8,hue)
		p.diamond(pin,3.3,Color(Case.PALETTE[hero][1]))
	p.diamond(Vector2(center.x,bar-2.),7.3,hue)
	p.diamond(Vector2(center.x,bar-2.),4.8,Color(Case.PALETTE[hero][1]))
	p.txt(Rect2(center.x-95.,0.,190.,bar-10.),turn,32,GOLD if boss else BONE,1,true)

static func menu(p,r:Rect2,h:int,index:int,label:String,cmd:String):
	var over=p.hover(r)
	var hue=Color(Case.PALETTE[h][3])
	var face=r.grow_individual(-3.,-7.,-3.,-12.)
	var pressed=_path(face,8.)
	p.poly(pressed,Color(Case.PALETTE[h][1],.91) if over else Color(DARK,.51))
	_trace(p,pressed,Color(hue,.85 if over else .32),1.35)
	if over:p.line(Vector2(face.position.x+9.,face.end.y),face.end-Vector2(9.,0.),hue,2.25)
	var i=[0,1,2,4 if p.muted else 3,5][index]
	var side=39. if over else 36.
	var at=Vector2(r.position.x+23.,face.get_center().y)
	icon(p,i,Rect2(at-Vector2.ONE*side*.5,Vector2.ONE*side))
	p.txt(Rect2(r.position.x+42.,face.position.y,r.size.x-48.,face.size.y),label,22 if p.get("pocket")!=true else 24,hue if over else BONE,1,over)
	p.hit(r,cmd)

static func portrait(p,h:int,c:Vector2,half:float):
	var tex=p._tex("heroes")
	var origin=HEADS[h]
	var hue=Color(Case.PALETTE[h][3])
	var pts=PackedVector2Array()
	var uv=PackedVector2Array()
	p.dot(c+Vector2(0.,2.),half+5.,Color(DARK,.85))
	p.dot(c,half+3.,Color(Case.PALETTE[h][1]))
	for i in 40:
		var ray=Vector2.from_angle(TAU*i/40.)
		pts.append(c+half*ray)
		uv.append((origin.get_center()+origin.size*ray*.5)/tex.get_size())
	p.draw_colored_polygon(pts,Color.WHITE,uv,tex)
	p.draw_arc(c,half+.2,0,TAU,58,UMBER,3.6,true)
	p.draw_arc(c,half+1.2,0,TAU,58,hue,1.9,true)
	p.draw_arc(c,half+4.,-2.71,-.47,26,Color(BONE,.91),1.6,true)
	for signum in [-1.,1.]:p.diamond(c+Vector2(signum*(half+2.),0),3.5,hue)

static func shield(p,at:Vector2,d:float,value:int,enemy:bool):
	var ink=Color.WHITE if value else Color(.79,.79,.77,.98)
	icon(p,7 if enemy else 6,Rect2(at-Vector2.ONE*d*.5,Vector2.ONE*d),ink)
	var label=Rect2(at-Vector2(d*.33,d*.32),Vector2(d*.66,d*.55))
	p.txt(label,str(value),d*.436,BONE if value else Color("d4c5ac"),1,true)

static func nameplate(p,r:Rect2,h:int,enemy:bool,hot:bool,small:bool=false):
	var id=0 if enemy else h
	var pts=_path(r,10. if small else 15.)
	var pale=Color("efbd87") if enemy else Color(Case.PALETTE[h][3])
	p.poly(Transform2D(0,Vector2(0,3))*pts,Color("120914a7"))
	_leaf(p,r,id,pts,.52 if not enemy else .41)
	p.poly(pts,Color(DARK,.49 if enemy else .19))
	_trace(p,pts,Color(UMBER,.93),4.)
	_trace(p,pts,Color(pale,1. if hot else .66),1.65)
	var axis=Vector2(1.,0)
	for row in [r.position.y+3.,r.end.y-3.]:
		var first=Vector2(r.position.x+15.,row)
		var last=Vector2(r.end.x-15.,row)
		p.line(first,last,Color(pale,.42),1.)
		p.diamond(first+axis*6.,1.95,pale)
		p.diamond(last-axis*6.,1.95,pale)

# 上层显示本管的实数，下层细漆条保留未上场的血。打空一管后不会把溢出伤害画到下一层。
static func keeper_health(p,r:Rect2,h:int,ratio:float,bar:Dictionary,label:String):
	var span=r.size.y
	r.position.y-=1.
	r.size.y=span*.84
	health(p,r,h,ratio,true,[],label)
	var slots=bar.count-1
	var gap=5.
	var width=(r.size.x-6.-gap*(slots-1))/slots
	for i in slots:
		var rail=Rect2(r.position.x+3.+(width+gap)*i,r.end.y+1.6,width,4.5)
		p.poly(_path(rail,2.),Color("1a111d"))
		if i<bar.count-bar.phase:
			p.poly(_path(rail.grow(-.65),1.5),Color("ca5530"))
			p.line(rail.position+Vector2(3,1.3),Vector2(rail.end.x-3.,rail.position.y+1.3),Color("ffd48f"),1.1)

static func health(p,r:Rect2,h:int,ratio:float,enemy:bool,bounds:Array,label:String):
	var color=Color("ba4336") if enemy else Color("237b70")
	var light=Color("ff8466") if enemy else Color("61ddbf")
	var gold=Color("d79562") if enemy else Color(Case.PALETTE[h][3])
	if not enemy and ratio<=.30:
		color=Color("ab421b")
		light=Color("ffb653")
	var pts=_path(r,minf(6.,r.size.y*.36))
	p.poly(pts,Color("150f1b"))
	_trace(p,pts,Color(gold,.93),1.9)
	var water=r.grow(-2.)
	var extent=water.size.x*ratio
	if extent>1.:
		if enemy:water.position.x+=water.size.x-extent
		water.size.x=extent
		var shape=_path(water,minf(minf(4.2,extent*.34),water.size.y*.28))
		var shades=PackedColorArray()
		for point in shape:shades.append(light.lerp(color.darkened(.34),(point.y-water.position.y)/water.size.y))
		p.draw_polygon(shape,shades)
		# Clear glass over a visible grain. The luminous tip never advances past the settled amount.
		if extent>12.:
			var grain=water.grow_individual(-4.,-1.,-4.,-1.)
			Case.cloth(p,grain,1 if not enemy else 0,Color(.92,.9,.86,.22))
			p.line(Vector2(water.position.x+5.,water.position.y+1.4),Vector2(water.end.x-5.,water.position.y+1.4),Color(BONE,.55),1.14)
			var end=water.position.x+2.2 if enemy else water.end.x-2.2
			p.line(Vector2(end,water.position.y+3.),Vector2(end,water.end.y-3.),Color(BONE,.86),1.9)
	for j in [1,3]:
		var at=Vector2(r.position.x+r.size.x*j*.25,r.position.y+1.)
		p.line(at,at+Vector2(0,4.5),Color(BONE,.58),1.5)
	for threshold in bounds:
		var at=Vector2(r.position.x+r.size.x*(1.-threshold if enemy else threshold),r.position.y+.4)
		p.line(at,at+Vector2(0,r.size.y-1.),Color(UMBER,.87),3.6)
		p.line(at,at+Vector2(0,r.size.y-1.),BONE,1.15)
		p.diamond(at,3.85,GOLD)
	if not label.is_empty():
		var span=minf(r.size.x-20.,20.+label.length()*13.7)
		var label_r=Rect2(r.get_center().x-span*.5,r.position.y-1.,span,r.size.y+2.)
		var wax=_path(label_r,8.)
		p.poly(wax,Color("140f1d43"))
		var shadow=label_r
		shadow.position+=Vector2(.6,1.1)
		p.txt(shadow,label,21,Color("120d19"),1,true)
		p.txt(label_r,label,21,Color("fffae6"),1,true)
