extends RefCounted
## A small CanvasItem-compatible brush for the cutout cast. All passes reuse
## the owner's textures and the illustrator's UVs. Spatial light varies per
## vertex, never by stretching, displacing or deforming individual pixels.
const SUN=Color("#ffdf95")
const WHITE=Color("#fff4cf")
const AQUA=Color("#88f5df")
const VIOLET=Color("#d68aff")
const INDIGO=Color("#150f23")
const FLARE=Color("#f85b36")
const Sanctum=preload("res://scripts/sanctum.gd")
const LANTERNS=[Color("#ffab5a"),Color("#ffc87d"),Color("#df95ff"),Color("#e9b876"),Color("#83dcff"),Color("#ff8957")]
# Local landmarks in a 300 square, including the atlas' transparent margins.
const EYES=[
	Vector2(108,169),Vector2(148,196),Vector2(77,191),Vector2(134,115),
	Vector2(95,158),Vector2(104,70),Vector2(70,138),Vector2(70,85),
	Vector2(85,43),Vector2(103,128),Vector2(91,137),
	Vector2(69,165),Vector2(93,124),Vector2(119,77),Vector2(102,100),Vector2(60,131),Vector2(82,79),
	Vector2(111,203),Vector2(80,66),Vector2(31,155),Vector2(58,114),Vector2(73,146),
	Vector2(63,146),Vector2(128,211),Vector2(60,181),Vector2(107,99),Vector2(84,171),
	Vector2(69,144),Vector2(41,190),Vector2(164,91),Vector2(141,137),Vector2(137,135),
	Vector2(64,97),Vector2(102,126),Vector2(65,88),Vector2(70,78),Vector2(66,93),
	Vector2(134,147),Vector2(95,93),
	Vector2(58,147),Vector2(87,118),Vector2(87,148),Vector2(72,161),
	Vector2(76,74),Vector2(65,153),Vector2(69,113),Vector2(43,56),Vector2(103,120)
]
const Rig=preload("res://scripts/combat_pose.gd")
const Props=preload("res://scripts/living_props.gd")
const BREATH=Rig.BREATH
# Each plate is an unmodified piece of the same illustration. The waist
# overlap is hidden beneath a sash, the hand seam beneath the grip. The
# floating lantern is a separate transparent island above the open palm.
const CUTS=[
	[
		[0,148, 300,148, 300,231, 202,231, 184,238, 184,300, 0,300],
		[0,0, 300,0, 300,76, 220,76, 200,116, 200,147, 300,147, 300,154, 0,154],
		[199,116, 219,76, 300,76, 300,148, 199,148],
		[183,232, 201,225, 300,225, 300,300, 183,300]
	],[
		[0,197, 53,197, 58,179, 59,157, 171,157, 189,186, 202,202, 233,221, 245,245, 300,245, 300,300, 0,300],
		[0,0, 300,0, 300,250, 239,250, 224,225, 198,206, 183,190, 162,164, 56,164, 55,149, 43,155, 0,160],
		[17,158, 43,154, 54,146, 56,148, 56,159, 59,175, 53,193, 51,197, 17,197]
	],[
		[0,0, 198,0, 198,60, 222,61, 251,61, 252,89, 300,89, 300,300, 0,300],
		[198,0, 300,0, 300,89, 252,89, 251,61, 222,61, 198,60]
	],[
		[0,170, 300,170, 300,300, 0,300],
		[0,0, 300,0, 300,99, 218,99, 218,152, 300,152, 300,177, 0,177],
		[217,99, 300,99, 300,150, 217,150]
	]
]
# Only for the opening stride. The hem sits over each ankle where the
# illustrator already drew the edge of the robe. Animating the boots behind
# this seam keeps the original weapon plates and all combat poses untouched.
const STEP_CUTS={
	0:[
		[0,148, 300,148, 300,231, 202,231, 184,238, 184,300, 60,300, 60,255, 40,244, 26,244, 26,300, 0,300],
		[], # The forward knee already has its own plate.
		[20,237, 38,237, 57,247, 59,253, 59,300, 20,300]
	],
	1:[
		[0,197, 53,197, 58,179, 59,157, 171,157, 189,186, 202,202, 233,221, 245,245, 233,245, 230,239, 191,247, 187,257, 187,300, 80,300, 80,255, 74,246, 38,238, 21,238, 21,300, 0,300],
		[186,246, 229,234, 235,240, 244,243, 264,246, 264,300, 186,300],
		[21,234, 42,232, 76,239, 80,248, 78,255, 78,300, 21,300]
	],
	3:[
		[0,170, 300,170, 300,244, 211,244, 190,249, 189,300, 110,300, 105,249, 84,238, 41,239, 41,300, 0,300],
		[188,243, 223,234, 256,234, 256,300, 188,300],
		[52,233, 84,232, 106,243, 105,248, 105,300, 52,300]
	]
}
var _plates={}
var _canvas
var _body_pass
var _joint=Transform2D.IDENTITY
var _bounds=Rect2()
var _hero_side=true
var _upper=Color.WHITE
var _outer=Color.WHITE
var _lower=Color.WHITE
var _tint=Color.WHITE
var _pulse=0.0
var _selection=0.0
var _lighting={}
var _fade=1.
var _turn=Transform2D.IDENTITY
var _landing=preload("res://scripts/cast_ground.gd").new()
var arrivals=preload("res://scripts/arrivals.gd").new()
var _visitor={}
var _halo:GradientTexture2D
var _floor:GradientTexture2D

func _soft_disk(shadow:bool)->GradientTexture2D:
	var ramp=Gradient.new()
	ramp.offsets=PackedFloat32Array([0,.21,.55,.78,1])
	ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.92),Color(1,1,1,.50),Color(1,1,1,.18),Color(1,1,1,0)])
	if shadow:ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.99),Color(1,1,1,.83),Color(1,1,1,.43),Color(1,1,1,0)])
	var texture=GradientTexture2D.new()
	texture.width=128
	texture.height=64 if shadow else 128
	texture.fill=GradientTexture2D.FILL_RADIAL
	texture.fill_from=Vector2(.5,.5)
	texture.fill_to=Vector2(.5,0)
	texture.gradient=ramp
	return texture

func _glow(p,at:Vector2,r:float,col:Color,k:float):
	if k<.015 or r<.8:return
	if _halo==null:_halo=_soft_disk(false)
	p.draw_texture_rect(_halo,Rect2(at-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(col,minf(1,k)))

func _shadow(p,at:Vector2,r:Vector2,col:Color,k:float):
	if _floor==null:_floor=_soft_disk(true)
	p.draw_texture_rect(_floor,Rect2(at-r,r*2),false,Color(col,k))

func _twinkle(p,at:Vector2,r:float,col:Color,k:float,angle:float=.19):
	if k<.002:return
	var d=Vector2.from_angle(angle)*r
	var n=d.orthogonal()
	_glow(p,at,r*2.67,col,k*.72)
	p.line(at-d,at+d,Color(col,k),1.8)
	p.line(at-n*.68,at+n*.68,Color(WHITE,k),1.4)
	p.dot(at,r*.14,Color(Color.WHITE,k))

func _mark(r:Rect2,x:float,y:float)->Vector2:
	return r.position+r.size*Vector2(x,y)/300.0

func _tex(key:String):
	return _canvas._tex(key)

func base_enemy_art(r:Rect2,id:int,tint:Color=Color.WHITE):
	_canvas.base_enemy_art(r,id,tint,self)

func draw_texture_rect(tex:Texture2D,r:Rect2,tile:bool,tint:Color=Color.WHITE,transpose:bool=false):
	if tile or transpose:
		_canvas.draw_texture_rect(tex,r,tile,tint,transpose)
		return
	draw_texture_rect_region(tex,r,Rect2(Vector2.ZERO,tex.get_size()),tint)

func draw_texture_rect_region(tex:Texture2D,r:Rect2,area:Rect2,tint:Color=Color.WHITE,transpose:bool=false,clip:bool=true):
	if transpose or r.size.x<0 or r.size.y<0:
		_canvas.draw_texture_rect_region(tex,r,area,tint,transpose,clip)
		return
	var a=r.position
	var b=r.end
	var u=area.position/tex.get_size()
	var v=area.end/tex.get_size()
	var points=PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)])
	var uv=PackedVector2Array([u,Vector2(v.x,u.y),v,Vector2(u.x,v.y)])
	draw_polygon(points,PackedColorArray([tint]),uv,tex)

func draw_polygon(points:PackedVector2Array,colours:PackedColorArray,uv:PackedVector2Array,tex:Texture2D):
	var values=PackedColorArray()
	var rim=PackedColorArray()
	for j in points.size():
		var f=(points[j]-_bounds.position)/_bounds.size
		var inward=clampf(f.x if _hero_side else 1.0-f.x,0,1)
		var light=_outer.lerp(_upper,inward).lerp(_lower,clampf(f.y,0,1)*.79)
		var tone=colours[0] if colours.size()==1 else colours[j]
		tone.a*=_fade
		values.append(tone*light)
		rim.append(tone*Color(_tint,(.16+.26*inward+.22*_pulse)*(1-f.y*.43)))
	var width=clampf(_bounds.size.x*.008,1.1,3.1)
	if _selection>0 and not _hero_side:
		# A second, hot impression of the same alpha mask, offset outwards
		# like the gold leaf on a woodblock print. No duplicated textures.
		var foil=PackedColorArray([preload("res://scripts/foundation.gd").selection_color(_selection)])
		var radius=preload("res://scripts/foundation.gd").selection_radius(_bounds.size.x,_selection)
		for j in 6:
			var edge=Transform2D(0,Vector2.from_angle(TAU*j/6.0)*radius)
			_canvas.draw_polygon(edge*points,foil,uv,tex)
	var offset=Vector2(width if _hero_side else -width,-width*.77)
	var side=Transform2D(0,offset)
	_canvas.draw_polygon(side*points,rim,uv,tex)
	if _body_pass==null or not _body_pass.append(points,uv,values,tex,_joint):
		_canvas.draw_polygon(points,values,uv,tex)

func posed_mesh(points:PackedVector2Array,indices:PackedInt32Array,uv:PackedVector2Array,tex:Texture2D,tone:Color):
	var colors=PackedColorArray()
	for vertex in points:
		var local=(vertex-_bounds.position)/_bounds.size
		var shade=_outer.lerp(_upper,clampf(1.-local.x,0.,1.)).lerp(_lower,clampf(local.y*.8,0.,1.))
		colors.append(tone*shade)
	if _body_pass!=null and _body_pass.append(points,uv,colors,tex,_joint,indices):return
	RenderingServer.canvas_item_add_triangle_array(_canvas.get_canvas_item(),indices,points,colors,uv,PackedInt32Array(),PackedFloat32Array(),tex.get_rid())

func _open(p,r:Rect2,left:bool,map_id:int,around_art:Transform2D,hit:float,cast:float):
	_canvas=p
	_bounds=r
	_hero_side=left
	_pulse=cast
	_tint=LANTERNS[clampi(map_id,0,5)].lerp(SUN,.50)
	# A low, indigo-brown fill against the warm key from the centre of the stage.
	var flicker=.045*sin(3.3*p.t+map_id)+.013*sin(p.t*7.1) if p._motion else 0.0
	if not _lighting.is_empty():
		var reach=1.0-absf(r.get_center().x/p.w-_lighting.source.x)
		_tint=_tint.lerp(_lighting.rim,.62)
		flicker+=.17*reach*(_lighting.power-.72)
	var key=1.0+flicker+hit*.41+cast*.125
	_upper=Color(1.21,1.11,.96)*Color(key,key,key,1)
	_outer=Color(.89,.85,.91).lerp(Color(1.10,.95,.92),cast*.65)
	_lower=Color(.83,.77,.82).lerp(Color(1.0,.89,.84),cast*.70)
	if not _lighting.is_empty():
		_lower=_lower.lerp(_lighting.ambient.lerp(WHITE,.72),.39)
		_outer=_outer.lerp(_lighting.glow.lerp(WHITE,.73),.22)
	if hit>0:
		_outer=_outer.lerp(Color(1.54,1.06,.94),hit)
		_lower=_lower.lerp(Color(1.28,.99,.91),hit)
	if _selection>0 and not left:
		_upper=_upper.lerp(Color(1.32,1.22,1.09),_selection*.36)
		_outer=_outer.lerp(Color(1.14,1.11,1.00),_selection*.43)
		_lower=_lower.lerp(Color(1.16,1.09,1.02),_selection*.37)
	_body_pass=null
	var stage=p.get("hd")
	if stage!=null and stage.actors.start(r,left,hit,cast,_selection):_body_pass=stage.actors
	_camera(p,_turn*around_art)

func finish_ink():
	if _body_pass!=null and _body_pass.flush(_canvas,_fade):
		_body_pass=null
		_camera(_canvas,_joint)

func _camera(p,joint:Transform2D):
	_joint=joint
	p.draw_set_transform(p.offset+joint.origin*p.zoom,joint.get_rotation(),Vector2.ONE*p.zoom)

func _close(p):
	finish_ink()
	_body_pass=null
	p.draw_set_transform(p.offset,0,Vector2.ONE*p.zoom)
	_canvas=null
	_fade=1.
	_turn=Transform2D.IDENTITY

# Sample both sides at fixed instants on the same rigid rigs that are
# about to be painted. No frame buffers and no mutable trail history.
func _trace(p,s:Dictionary,a:Rect2,b:Rect2,events:Array,player:Dictionary,target:Dictionary,compact:bool):
	if events.is_empty() or p.t-events.back().time>1.08:return
	var who=int(s.hero)
	var id=int(s.enemy)
	var tips=PackedVector2Array()
	var lamps=PackedVector2Array()
	var primary=PackedVector2Array()
	var secondary=PackedVector2Array()
	var foe_moving=events.any(func(event):return event.action=="end" and p.t-event.time<=1.08)
	for i in range(8,0,-1):
		var time=p.t-i*.012
		var hand=player
		if not compact:
			hand=Rig.hero(a,who,time,true,Rig.beats(events,time,true),p.portrait,Rig.current_form(events,time),Rig.accent(events,time))
			tips.append(hand.tip)
			if who==1:lamps.append(hand.lamp)
		if foe_moving:
			var actor=Rig.foe(b,id,target.phase,time,true,Rig.beats(events,time,false),p.portrait,compact)
			preload("res://scripts/keeper_damage.gd").pose(actor,s)
			Rig.advance(actor,hand,events,time,id)
			primary.append(actor.fire)
			secondary.append(actor.alt)
	if not compact:
		tips.append(player.tip)
		player.points=tips
		if who==1:
			lamps.append(player.lamp)
			player.lamp_points=lamps
	if foe_moving:
		primary.append(target.fire)
		secondary.append(target.alt)
		target.points=primary
		target.alt_points=secondary

func placement(p,s:Dictionary,a:Rect2,b:Rect2,events:Array,compact:bool=false)->Dictionary:
	var foe=int(s.enemy)
	var t=float(p.t)
	_lighting=Sanctum.lights(s,t,p._motion) if foe==112 or Sanctum.INKS.has(foe) else {}
	var active=Rig.beats(events,t,true) if p._motion else Vector4.ZERO
	var reaction=Rig.beats(events,t,false) if p._motion else Vector4.ZERO
	var player=Rig.hero(a,int(s.hero),t,p._motion,active,p.portrait,Rig.current_form(events,t),Rig.accent(events,t))
	var target=Rig.foe(b,foe,int(s.get("phase",1)),t,p._motion,reaction,p.portrait,compact)
	preload("res://scripts/keeper_damage.gd").pose(target,s)
	if p._motion:
		if compact and p.get("board")!=null:player=p.board._actor_pose.get("player",player)
		if events.is_empty():arrivals.pose(t,s,player,target,compact,a,b)
		Rig.advance(target,player,events,t,foe)
		_trace(p,s,a,b,events,player,target,compact)
	# Each squad lane places its own actor immediately before casting.
	_visitor=target
	var drive=Vector4(active.w,reaction.w,maxf(active.y,active.x*.7),maxf(reaction.y,reaction.x*.75))
	return {"a":player.box,"b":target.box,"drive":drive,"player":player,"target":target}

func _section(p,tex:Texture2D,box:Rect2,who:int,index:int,joint:Transform2D):
	var key=who*8+index
	if not _plates.has(key):
		var points=PackedVector2Array()
		var uv=PackedVector2Array()
		var row=CUTS[who][index] if index<4 else STEP_CUTS[who][index-4]
		var cell=tex.get_size()*.5
		var frame=Rect2(Vector2(who%2,floori(who*.5))*cell,cell).grow(-1.)
		for i in range(0,row.size(),2):
			var q=Vector2(row[i],row[i+1])/300.
			points.append(q)
			uv.append((frame.position+q*frame.size)/tex.get_size())
		_plates[key]=[points,uv]
	var plane=_plates[key]
	_camera(p,_turn*joint)
	var fit=Transform2D(0.,box.size,0.,box.position)
	draw_polygon(fit*plane[0],PackedColorArray([Color.WHITE]),plane[1],tex)

func enemy_shadow(p,s:Dictionary,r:Rect2,ground:float,map_id:int):
	if _visitor.has("entry_home"):_visitor.ground=ground
	_landing.paint(p,self,r,ground,_visitor,int(s.enemy),clampi(map_id,0,5),false,_lighting)

func hero_floor(tall:bool)->float:
	return 673. if tall else 516.

func boot_ratio(hero:int)->float:
	return maxf(Rig.BOOT[hero].y,Rig.HIND[hero].y)/300.

func shadows(p,s:Dictionary,poses:Dictionary,map_id:int,hero_only:bool=false):
	_landing.paint(p,self,poses.a,poses.player.get("ground",hero_floor(p.portrait)),poses.player,int(s.hero),clampi(map_id,0,5),true,_lighting)
	if not hero_only:enemy_shadow(p,s,poses.b,poses.target.get("ground",673. if p.portrait else 554.),map_id)

func _ribbon(p,from:Vector2,to:Vector2,axis:Vector2,wind:float,bend:float,width:float,ink:Color,trim:Color):
	var prior=from
	var edge=from
	for i in range(1,18):
		var q=i/17.0
		var amp=(.25+q*.83)*sin(q*6.15+wind)
		# The knot never drifts. Wind reaches the free end after the root.
		var center=from.lerp(to,q)+axis*amp*bend*q
		var w=width*(.31+.69*sin(q*PI))*(1-.45*q)
		var lip=center+axis*w*.42
		if i==17:lip+=axis*w*.83
		# Wide cloth, a darker hem, and a fine metallic thread.
		p.line(prior,center,ink,w)
		if width>5:p.line(edge,lip,Color(INDIGO,.64),maxf(w*.22,1.4))
		p.line(edge,lip,trim,maxf(1.05,w*.10))
		prior=center
		edge=lip

func _hero_back(p,r:Rect2,hero:int,t:float):
	var z=r.size.x/300.0
	match hero:
		0:
			_ribbon(p,_mark(r,169,77),_mark(r,-23,97),Vector2.DOWN,t*3.7,26*z,25*z,Color("#b72027f5"),Color("#fea14ba5"))
			_ribbon(p,_mark(r,144,71),_mark(r,3,149),Vector2.DOWN,t*3.5+1,19*z,14*z,Color("#7e1d2df5"),Color("#ffcb86b3"))
		1:
			for j in 8:
				var f=fposmod(.27*j+.45*t,1)
				var at=_mark(r,89-f*66+13*sin(f*7+t),52-f*65)
				var radius=(14+20*f)*z
				_glow(p,at,radius,Color("#c6f7e8"),sin(f*PI)*.28)
				p.dot(at,radius*.42,Color(WHITE,sin(f*PI)*.095))
		2:
			for j in 3:
				_ribbon(p,_mark(r,117,88+8*j),_mark(r,-15+j*15,123+j*22),Vector2.DOWN,t*2.4+j*.71,23*z,19*z,Color("#6856a6bc") if j!=1 else Color("#76cac8af"),Color("#ffcef6ba"))
		3:
			_ribbon(p,_mark(r,152,117),_mark(r,1,97),Vector2.DOWN,t*4.23,21*z,18*z,Color("#b32e1fdf"),Color("#ffdf8acd"))
			_ribbon(p,_mark(r,152,117),_mark(r,26,151),Vector2.DOWN,t*3.47+.31,16*z,9*z,Color("#8c1d18e6"),Color("#f8b956ac"))

func _hero_front(p,r:Rect2,hero:int,t:float,joints:Dictionary):
	var z=r.size.x/300.0
	var pulse=.49+.26*cos(BREATH[hero]*t)
	var cast=_pulse
	var swing=joints.beat.x*.22-joints.beat.y*.45+joints.beat.z*.19+joints.beat.w*.31
	_camera(p,_turn*joints.tool)
	match hero:
		0:
			var guard=_mark(r,206,133)
			var edge=Rig.mark(r,Rig.TIP[0])
			var pos=fposmod(t*.46,.999)
			var at=guard.lerp(edge,pos)
			var blaze=.43+.45*cast
			p.line(guard,edge,Color(WHITE,.14+.42*cast),2.3*z)
			_glow(p,edge,19*z,SUN,.24+cast*.58)
			_twinkle(p,at,14*z,SUN,sin(pos*PI)*blaze,-.47)
			_camera(p,_turn*joints.root)
			_glow(p,_mark(r,126,171),7*z,FLARE,.48*pulse)
			var ring=_mark(r,127,177)
			Props.bob(p,ring,17*z,-.42+.24*sin(t*4.3)+swing,z,Props.RUST)
		1:
			var hub=Rig.mark(r,Rig.TIP[1])
			var r0=r.size.x*.105
			_glow(p,hub,38*z,SUN,.12+.20*pulse+cast*.22)
			for j in 6:
				var angle=TAU*j/6.0+t*.73
				var pos=hub+Vector2.from_angle(angle)*Vector2(.70,1.31)*r0
				p.dot(pos,2.1*z,Color(SUN,.79))
				p.line(pos,pos+Vector2.from_angle(angle)*z*3.1,Color(WHITE,.76),1.1)
			_twinkle(p,hub-Vector2(3,4)*z,10*z,SUN,.39+pulse*.32)
			_glow(p,_mark(r,90,58),19*z,AQUA,.26+pulse*.23)
			_camera(p,_turn*joints.lantern)
			var eye=_mark(r,42,177)
			_glow(p,eye,27*z,SUN,.15+pulse*.36)
			_twinkle(p,eye,7*z,WHITE,.15+pulse*.59,-.31)
		2:
			var lamp=Rig.mark(r,Rig.TIP[2])
			_glow(p,lamp,53*z,AQUA,.29+.28*pulse+cast*.35)
			for j in 4:
				var y=45+j*3
				var root=_mark(r,244+5*j,y-9)
				_ribbon(p,root,root+Vector2(9+j*3,40+j*4)*z,Vector2.RIGHT,t*3.1+j,7*z,2.1,Color("#a5efeba4"),Color("#ffe2f6c0"))
			for j in 6:
				var u=fposmod(.38*t+.281*j,1)
				var pos=lamp+Vector2(43*sin(j*11.23+u*2),44-76*u)*z
				_twinkle(p,pos,(3+2*j%4)*z,AQUA,sin(u*PI)*.73)
		3:
			var tip=Rig.mark(r,Rig.TIP[3])
			_glow(p,tip,21*z,WHITE,.19+pulse*.38)
			for j in 3:
				var life=fposmod(.56*t+.333*j,1)
				var pos=tip+Vector2(12+18*life,51*life*life)*z
				p.dot(pos,3.6*z*(1.0-life),Color("#ffb52cd8"))
			_camera(p,_turn*joints.root)
			var at=_mark(r,155,194)
			_twinkle(p,at,13*z,SUN,pulse)
			for j in [-1,1]:
				p.draw_arc(at,(11+4*pulse)*z,(-.81 if j==1 else 2.33),(.81 if j==1 else 3.95),9,Color(SUN,.15+.43*pulse),1.65,true)
			_camera(p,_turn*joints.upper)
			var cord=_mark(r,118,95)
			Props.bob(p,cord,20*z,-.18+.31*sin(t*3.3)+swing,z*.93,Color("#c66b27"))

func hero(p,s:Dictionary,poses:Dictionary,map_id:int):
	var r=poses.a
	var i=int(s.hero)
	var time=float(p.t) if p._motion else .78
	var joints=poses.player
	_fade=joints.get("exit_alpha",1.)
	_turn=joints.get("exit_turn",Transform2D.IDENTITY)
	_open(p,r,true,map_id,joints.upper,poses.drive.x,poses.drive.z)
	if _fade>.72:_hero_back(p,r,i,time-.124*joints.beat.x+.19*joints.beat.y)
	var tex=_tex("heroes")
	if tex!=null:
		var size=tex.get_size()*.5
		var cut=Rect2(Vector2(i%2,floori(i*.5))*size,size).grow(-1)
		var ratio=r.size/cut.size
		var art=cut.size*minf(ratio.x,ratio.y)
		var box=Rect2(r.get_center()-art*.5,art)
		if not p._motion:draw_texture_rect_region(tex,box,cut)
		else:
			if joints.has("heel"):
				_section(p,tex,box,i,6,joints.heel)
				_section(p,tex,box,i,3 if i==0 else 5,joints.knee)
				_section(p,tex,box,i,4,joints.root)
			else:
				if i==0:_section(p,tex,box,i,3,joints.knee)
				_section(p,tex,box,i,0,joints.root)
			_section(p,tex,box,i,1,joints.tool if i==2 else joints.upper)
			if i in [0,3]:_section(p,tex,box,i,2,joints.tool)
			elif i==1:_section(p,tex,box,i,2,joints.lantern)
	else:p.hero_art(r,i)
	finish_ink()
	if _fade>.72:_hero_front(p,r,i,time,joints)
	_close(p)

func _flurry(p,r:Rect2,id:int,t:float,elite:bool):
	var flame=id in [28,29]
	var frost=id in [24,27]
	var ink=FLARE if flame else (AQUA if frost else SUN)
	var scale=r.size.x/300.0
	if id<EYES.size():
		var at=_mark(r,EYES[id].x,EYES[id].y)
		var flash=.18+.70*pow(clampf(cos(t*2.4+id*.33),0,1),4)
		if not p._motion:flash=.31
		_twinkle(p,at,scale*(17 if elite else 11),ink,flash,-.13)
		if id==17:_twinkle(p,_mark(r,68,203),11*scale,ink,flash)
		if id==23:_twinkle(p,_mark(r,156,210),10*scale,ink,flash)
	if id in [0,3,22,23,24,25,28,29,37]:
		var points={0:Vector2(146,62),3:Vector2(134,115),22:Vector2(70,145),23:Vector2(141,215),24:Vector2(58,175),25:Vector2(44,147),28:Vector2(208,103),29:Vector2(97,108),37:Vector2(145,150)}
		var glow=points[id]
		_glow(p,_mark(r,glow.x,glow.y),56*scale,ink,.35+.24*sin(3.88*t))
	if id in [2,4,8,9,10,21,26,30,32,34,35,38]:
		var tips={2:Vector2(264,230),4:Vector2(24,193),8:Vector2(15,252),9:Vector2(21,137),10:Vector2(270,204),21:Vector2(27,148),26:Vector2(31,183),30:Vector2(52,61),32:Vector2(18,134),34:Vector2(56,221),35:Vector2(49,84),38:Vector2(44,78)}
		var point=tips[id]
		var gleam=pow(clampf(cos(t*2.45+id),0,1),4)
		_twinkle(p,_mark(r,point.x,point.y),22*scale,WHITE,gleam*.92)
	if id in [3,5,8,18,20,23,24,25,28,29,33,35,36,37]:
		for j in 3:
			var u=fposmod(t*.41+j*.39,1)
			var at=_mark(r,226+34*sin(u*3.1+j),192-147*u)
			p.dot(at,2.1*scale,Color(ink,.72*sin(u*PI)))

func enemy(p,s:Dictionary,poses:Dictionary,map_id:int,director,boss:bool,elite:bool,strength:float=0.0):
	var r=poses.b
	var time=float(p.t) if p._motion else .4
	_fade=poses.target.get("exit_alpha",1.)
	_turn=poses.target.get("exit_turn",Transform2D.IDENTITY)
	_selection=strength if _fade==1. else 0.
	_open(p,r,false,map_id,poses.target.root,poses.drive.y,poses.drive.w)
	if poses.target.has("resting"):
		var shade=Color.WHITE.lerp(Color("86809b"),poses.target.resting*.76)
		_upper*=shade
		_lower*=shade
		_outer*=shade
	if p._motion and _fade>.72 and not poses.target.has("resting"):Props.behind(p,poses.target,int(s.enemy))
	if poses.target.has("articulated"):
		poses.target.articulated.paint(self,poses.target)
		finish_ink()
	elif boss:director.actor(p,r,s,poses.drive.w*.73,self)
	else:
		p.enemy_art(r,int(s.enemy),self)
		finish_ink()
		if _fade>.72:_flurry(p,r,int(s.enemy),time,elite)
	if p._motion and _fade>.72 and not poses.target.has("resting"):
		var phase=1 if boss and director.prior_form(p.t) else int(s.phase)
		Props.front(self,p,poses.target,int(s.enemy),phase)
	_close(p)
	_selection=0.0
