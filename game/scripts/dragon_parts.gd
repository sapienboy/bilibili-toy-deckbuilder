extends RefCounted
## Aiming and paint share the 300-unit coordinates used by the pose rig.
## Paint the nacre behind the foreclaw. The original talon silhouette
## occludes the sphere, including in the second act and the archive.
static func radius(phase:int)->float:
	return 15. if phase>1 else 14.

static func pearl_offset(t:float,motion:bool)->Vector2:
	return Vector2(.28*sin(t*1.53),.40*sin(t*1.97+.17)) if motion else Vector2.ZERO

static func _grain(at:Vector2)->float:
	return fposmod(sin(at.dot(Vector2(44.131,71.517)))*47218.7,1.)-.5

static func _nacre(d:Vector2,second:bool,grain:float)->Color:
	var r=d.length()
	if r>=1.:return Color.TRANSPARENT
	var z=sqrt(maxf(0.,1.-r*r))
	var n=Vector3(d.x,d.y,z)
	var hot=Color("ffed9b") if second else Color("ffb572")
	var dark=Color("783512") if second else Color("471926")
	var tint=Color("dc8027") if second else Color("a83123")
	var ink=dark.lerp(tint,.53+.40*z)
	# A band of sunset on the upper shell, a caustic under the waterline,
	# and a colder reflection of the dragon's scales around the right lip.
	var half=Vector2(d.x-.13,d.y+.12)
	var swirl=sin(16.*half.y+6.*half.x+5.*sin(3.8*half.x+2.9*z)+grain*.47)
	var fold=smoothstep(.66,1.,swirl)
	ink=ink.lerp(hot,clampf((.25+.41*d.y+.22*z)+.26*fold,.03,.88))
	ink=ink.lerp(Color("301e27"),.53*smoothstep(.0,.69,d.x-d.y*.7)*z)
	ink=ink.lerp(Color("72b6a8"),smoothstep(.69,.997,r)*maxf(.0,d.x)*.80)
	var rim=smoothstep(.76,.90,r)*(1.-smoothstep(.92,1.,r))
	ink=ink.lerp(hot,rim*clampf(.46+.68*d.y-.48*d.x,.0,.83))
	var light=pow(maxf(0.,n.dot(Vector3(-.48,-.58,.66).normalized())),24.)
	ink=ink.lerp(Color("fff1c6"),light*(.76+.19*fold))
	var crescent=absf(half.length()-.66)
	ink=ink.lerp(Color("fff4c5"),(1.-smoothstep(.009,.077,crescent))*smoothstep(.06,.52,d.y)*.75)
	ink=ink.lerp(dark,smoothstep(.95,1.,r)*.73)
	ink=ink.lightened(grain*.11)
	ink.a=1.-smoothstep(.978,1.,r)
	return ink

static func _scute(d:Vector2,second:bool,grain:float)->Color:
	# One lifted scale with an irregular root. Its tip points towards the
	# chin, across the flow of the other throat plates. Keep the grain and
	# original illuminated belly visible through the root.
	var q=d.rotated(-.67 if second else -.74)
	var x=q.x
	var y=q.y-.10*sin(x*4.)+.027*grain
	var arch=.69*sqrt(maxf(0.,1.-pow(absf(x/.84),1.4)))*(.97+.37*x)
	if arch<=0.:return Color.TRANSPARENT
	var border=arch-absf(y)
	if border<-.14:return Color.TRANSPARENT
	var fade=1.-smoothstep(.30,.84,x)
	if border<0.:
		return Color("652415")*Color(1,1,1,.60*fade*smoothstep(-.14,.0,border))
	var base=Color("9f3928") if second else Color("83281d")
	var tone=base.lerp(Color("dd782d") if second else Color("cb5827"),clampf(.58-y*.54,.0,1.))
	var vein=pow(maxf(.0,cos(28.*(y-.28*x*x)+grain*.82)),7.)
	tone=tone.lerp(Color("efaf5e"),.24*vein+.24*smoothstep(-.03,.35,x))
	tone=tone.lerp(Color("ffdf90"),.87*(1.-smoothstep(.015,.10,border))*(.72-.32*y))
	tone=tone.lerp(Color("ffcb80"),.46*(1.-smoothstep(.006,.038,absf(y-.07-.13*x))))
	tone=tone.lightened(grain*.17)
	tone.a=fade*.88
	return tone

static func _pigment(p,pearl:bool,phase:int)->Texture2D:
	var key=("@tide_pearl_" if pearl else "@tide_scale_")+str(phase)
	if not p.textures.has(key):
		var n=108
		var sheet=Image.create(n,n,false,Image.FORMAT_RGBA8)
		for row in n:
			for col in n:
				var xy=Vector2(col+.5,row+.5)
				var d=2.*xy/n-Vector2.ONE
				var grain=_grain(xy)
				var c=_nacre(d,phase>1,grain) if pearl else _scute(d,phase>1,grain)
				sheet.set_pixel(col,row,c)
		sheet.fix_alpha_edges()
		sheet.generate_mipmaps()
		p.textures[key]=ImageTexture.create_from_image(sheet)
	return p.textures[key]

static func under(p,r:Rect2,phase:int,marks:Array,s:Dictionary,pulse:float):
	var life=s.get("targets",[])
	if life.size()>=3 and not life[2].get("alive",false):return
	var t=float(p.t) if p._motion else 0.
	var unit=r.size.x/300.
	var center=r.position+(marks[5]+pearl_offset(t,p._motion))*unit
	var rad=radius(phase)*unit
	var key="@dragon_sheen"
	if not p.textures.has(key):
		var tex=GradientTexture2D.new()
		var falloff=Gradient.new()
		falloff.offsets=PackedFloat32Array([.0,.42,.63,1.])
		falloff.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.60),Color(1,1,1,.22),Color.TRANSPARENT])
		tex.gradient=falloff
		tex.fill=GradientTexture2D.FILL_RADIAL
		tex.fill_from=Vector2(.5,.5)
		tex.fill_to=Vector2(1.,.5)
		tex.width=96
		tex.height=96
		p.textures[key]=tex
	var glow=rad*(2.35+.075*sin(t*2.4))
	var tint=Color("ffd276") if phase>1 else Color("ff8d50")
	p.draw_texture_rect(p.textures[key],Rect2(center-Vector2.ONE*glow,Vector2.ONE*glow*2.),false,Color(tint,.40+.12*pulse))
	p.draw_texture_rect(_pigment(p,true,phase),Rect2(center-Vector2.ONE*rad,Vector2.ONE*rad*2.),false)

static func over(p,r:Rect2,phase:int,marks:Array,s:Dictionary):
	var life=s.get("targets",[])
	if life.size()>=3 and not life[1].get("alive",false):return
	var unit=r.size.x/300.
	var at=r.position+marks[4]*unit
	var span=Vector2.ONE*(10.8 if phase==1 else 11.6)*unit
	p.draw_texture_rect(_pigment(p,false,phase),Rect2(at-span,span*2.),false)
