extends RefCounted
## The pearl and the inverted scale are real encounter components. The field,
## full-page image and score room use the same coordinates and lighting.
static func pearl_offset(t:float,motion:bool)->Vector2:
	return Vector2(5.*sin(t*1.53),7.*sin(t*1.97+.17)) if motion else Vector2.ZERO

static func paint(p,r:Rect2,id:int,phase:int,marks:Array,s:Dictionary,pulse:float=0.):
	if id!=16 or marks.size()<6 or not r.has_area():return
	var life=s.get("targets",[])
	var whole=life.size()<3
	var t=float(p.t) if p._motion else 0.
	var unit=minf(r.size.x,r.size.y)/300.
	var pivot=r.get_center()-Vector2.ONE*unit*150.
	if whole or life[1].get("alive",false):_scale(p,pivot+marks[4]*unit,unit,t,pulse)
	if whole or life[2].get("alive",false):
		var center=pivot+(marks[5]+pearl_offset(t,p._motion))*unit
		_pearl(p,center,unit,phase>1,t,pulse)

static func _scale(p,point:Vector2,unit:float,t:float,pulse:float):
	# One overlapping fan of carmine plates, set against the grain of the
	# normal belly scutes. The pointed ends turn back towards the jaw.
	var fan=PackedVector2Array()
	for j in 19:
		var a=PI*j/18.
		fan.append(Vector2(-9.*cos(a),-5.-6.*sin(a)))
	fan.append_array(PackedVector2Array([Vector2(7.,1.),Vector2(4.,7.),Vector2(-1.,12.),Vector2(-5.,7.),Vector2(-8.,1.)]))
	for j in 3:
		var shift=[Vector2(1.,5.),Vector2(-1.,2.),Vector2(-3.,-2.)][j]
		var matrix=Transform2D(2.50+.03*j,Vector2.ONE*unit*(1.-.12*j),0.,point+shift*unit)
		var shadow=matrix
		shadow.origin+=Vector2(.7,1.3)*unit
		p.poly(shadow*fan,Color("54251fd9"))
		p.poly(matrix*fan,Color("efbf63"))
		var inner=matrix.scaled_local(Vector2(.874,.895))
		p.poly(inner*fan,Color("991f1b") if j<2 else Color("d13e20"))
		p.poly(inner*PackedVector2Array([Vector2(0.,-10.),Vector2(7.5,-7.),Vector2(6.,2.),Vector2(-1.,11.),Vector2(2.,0.)]),Color("ef77357e"))
		for k in 3:
			p.line(inner*Vector2(k*4.-4.,-8.),inner*Vector2(k*2.-3.,6.),Color("ffce6b73"),maxf(.7,unit*.42))
		p.line(matrix*Vector2(1.,-10.),matrix*Vector2(7.,-6.),Color("ffe4a4"),maxf(.7,unit*.83))
		if j==2:p.dot(matrix*Vector2(6.,-6.),unit*(1.12+.16*sin(2.*t)+pulse),Color("fff1bd"))

# Shade a small sphere in linear 3D coordinates. Longitude follows the
# lacquer grain and the thin marbling lives inside the translucent surface.
static func _agate(p,gold:bool):
	var key="@dragon_orb"+str(int(gold))
	if p.textures.has(key):return p.textures[key]
	var size=128
	var picture=Image.create(size,size,false,Image.FORMAT_RGBA8)
	var back=Color("803107") if gold else Color("620e18")
	var side=Color("e48512") if gold else Color("bf2416")
	var core=Color("ffef77") if gold else Color("ff8546")
	var sunlight=Vector3(-.57,-.68,.46).normalized()
	var glint=Vector3(-.43,-.52,.74).normalized()
	for row in size:
		for col in size:
			var d=Vector2(col+.5,row+.5)/float(size)*2.-Vector2.ONE
			var r=d.length()
			if r>=1.:continue
			var n=Vector3(d.x,d.y,sqrt(1.-r*r))
			var lambert=clampf(n.dot(sunlight)*.78+.32,.0,1.)
			var tone=back.lerp(side,.12+.87*lambert)
			var refraction=maxf(0.,n.dot(Vector3(.38,.59,.70)))
			tone=tone.lerp(core,pow(refraction,3.)*.91)
			var angle=atan2(n.y+.2,n.x-.03)
			var marble=sin(14.*n.y+5.*sin(4.*n.x+angle)+4.*n.z)
			var thin=pow(absf(marble),21.)*.26
			tone=tone.lerp(Color("ffca6c"),thin)
			tone=tone.lerp(Color("ffe29d"),smoothstep(.83,.995,r)*.77)
			tone=tone.lerp(Color("fff7dc"),pow(maxf(0.,n.dot(glint)),42.)*.94)
			tone=tone.lightened(.046*sin(dot_hash(col,row)))
			tone.a=1.-smoothstep(.977,1.,r)
			picture.set_pixel(col,row,tone)
	picture.generate_mipmaps()
	var texture=ImageTexture.create_from_image(picture)
	p.textures[key]=texture
	return texture

static func dot_hash(x:int,y:int)->float:
	return sin(x*54.719+y*91.327)*29313.153

static func _pearl(p,center:Vector2,unit:float,gold:bool,t:float,pulse:float):
	var r=unit*(20.5 if gold else 18.3)
	var key="@dragon_sheen"
	if not p.textures.has(key):
		var tex=GradientTexture2D.new()
		var falloff=Gradient.new()
		falloff.offsets=PackedFloat32Array([.0,.29,.58,1.])
		falloff.colors=PackedColorArray([Color.WHITE,Color(1.,1.,1.,.54),Color(1.,1.,1.,.14),Color.TRANSPARENT])
		tex.gradient=falloff
		tex.fill=GradientTexture2D.FILL_RADIAL
		tex.fill_from=Vector2(.5,.5)
		tex.fill_to=Vector2(1.,.5)
		tex.width=96
		tex.height=96
		p.textures[key]=tex
	var warm=Color("ffd46a") if gold else Color("fe7537")
	var glow=r*(2.6+.1*sin(t*2.3)+pulse*.5)
	p.draw_texture_rect(p.textures[key],Rect2(center-Vector2.ONE*glow,Vector2.ONE*glow*2.),false,Color(warm,.53+pulse*.3))
	for i in 2:
		var start_angle=(t*.94+i*PI)
		var span=r*(1.2+i*.08)
		p.draw_arc(center,span,start_angle,start_angle+2.,30,Color("ffd58bce"),maxf(.7,unit*.87),true)
		p.diamond(center+Vector2.from_angle(start_angle)*span,unit*2.1,Color("fff2c9"))
	p.dot(center,r+unit*1.2,Color("4c210c"))
	p.draw_texture_rect(_agate(p,gold),Rect2(center-Vector2.ONE*r,Vector2.ONE*r*2.),false)
	p.draw_arc(center,r*.967,.10,4.7,50,Color("ffc869"),maxf(.8,unit*.73),true)
	p.dot(center+Vector2(-.44,-.52)*r,r*(.094+.012*sin(t*2.2)),Color("fff6e3"))
	p.dot(center+Vector2(-.28,-.66)*r,r*.045,Color("ffedb1"))
