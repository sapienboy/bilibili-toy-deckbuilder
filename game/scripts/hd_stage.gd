extends RefCounted
## A finite, perspective-lit landing separates the cutout cast from the painted
## horizon. The camera, wet deck, side lamps and airborne particles have
## different depths. The interface never passes through a spatial shader.
const Stage=preload("res://scripts/sanctum.gd")
const ZONES=[
	["544735","d6a66a","ffb073","613525","ffcb73",.49,.5,.61],
	["67442f","f1be69","9be2f6","6f392b","ffe89b",.51,.4,.21],
	["442634","c78868","ae86e3","5b2134","ff7a65",.50,.45,.43],
	["434451","dcc08a","5fd4cf","544126","fac069",.61,.46,.48],
	["21354e","88d2e7","51bdf8","282d54","93eee1",.55,.44,.68],
	["373643","f2b661","e2a080","553636","ffd377",.43,.53,.60]
]
var vp:SubViewport
var cam:Camera3D
var sky:MeshInstance3D
var floor_mesh:MeshInstance3D
var sun:DirectionalLight3D
var lantern_root:Node3D
var lanterns=[]
var highlights=[]
var deck:ShaderMaterial
var wall:ShaderMaterial
var fx:GradientTexture2D
var current=""
var lit={}
var clock=0.0
var last_action=0
var flash_at=-30.0
var phase=1
var running=false
var static_shot=false
var _view_size=Vector2(1,1)
var _camera_origin=Vector3.ZERO
var _lamp_pivot=0.0
var _boss=false
var _ready_frame=0
var _lit_once=false

func setup(p):
	if DisplayServer.get_name()=="headless":return
	vp=SubViewport.new()
	vp.name="Diorama"
	vp.size=Vector2i(992,370)
	vp.own_world_3d=true
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	vp.render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
	vp.gui_disable_input=true
	vp.msaa_3d=Viewport.MSAA_DISABLED
	p.add_child(vp)
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(0,0,0,0)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d6d2ef")
	env.ambient_light_energy=.81
	var world=WorldEnvironment.new()
	world.environment=env
	vp.add_child(world)
	cam=Camera3D.new()
	cam.keep_aspect=Camera3D.KEEP_HEIGHT
	cam.near=.1
	cam.far=56
	vp.add_child(cam)
	cam.current=true
	sky=MeshInstance3D.new()
	sky.name="Ink wash"
	sky.mesh=QuadMesh.new()
	wall=ShaderMaterial.new()
	wall.shader=preload("res://scripts/horizon.gdshader")
	sky.material_override=wall
	sky.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vp.add_child(sky)
	floor_mesh=MeshInstance3D.new()
	floor_mesh.name="Wet landing"
	var planks=PlaneMesh.new()
	planks.size=Vector2(23.,5.12)
	planks.subdivide_depth=6
	planks.subdivide_width=16
	floor_mesh.mesh=planks
	deck=ShaderMaterial.new()
	deck.shader=preload("res://scripts/landing.gdshader")
	floor_mesh.material_override=deck
	vp.add_child(floor_mesh)
	sun=DirectionalLight3D.new()
	sun.name="Mist and sun"
	sun.rotation_degrees=Vector3(-33,166,0)
	sun.light_energy=1.03
	sun.light_specular=.40
	vp.add_child(sun)
	lantern_root=Node3D.new()
	vp.add_child(lantern_root)
	for side in [-1,1]:
		_post(side)
	fx=_glow()
	# The sharp foreground lamps are backed by soft, low-contrast bokeh.
	for i in 16:
		highlights.append(Vector4(fposmod(.07+.618*i,1.),fposmod(.15+.483*i,1.),2.1+fposmod(.01+i*.79,1.)*4.6,.21+(i%8)*.1))

func _glow()->GradientTexture2D:
	var ramp=Gradient.new()
	ramp.colors=PackedColorArray([Color.WHITE,Color(1.,1.,1.,.52),Color(1.,1.,1.,.12),Color(1.,1.,1.,0.)])
	ramp.offsets=PackedFloat32Array([0.,.17,.60,1.])
	var tex=GradientTexture2D.new()
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(.5,0)
	tex.width=128
	tex.height=128
	tex.gradient=ramp
	return tex

func _material(html:String,metal:float=0.,glow:float=0.):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(html)
	m.metallic=metal
	m.roughness=.51
	if glow>0:
		m.emission_enabled=true
		m.emission=Color(html)
		m.emission_energy_multiplier=glow
	return m

func _solid(parent:Node3D,pos:Vector3,mesh:Mesh,mat:Material):
	var instance=MeshInstance3D.new()
	instance.position=pos
	instance.mesh=mesh
	instance.material_override=mat
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance

func _column(where:Node3D,y:float,rb:float,rt:float,h:float,mat:Material,n=8):
	var tube=CylinderMesh.new()
	tube.radial_segments=n
	tube.rings=1
	tube.bottom_radius=rb
	tube.top_radius=rt
	tube.height=h
	return _solid(where,Vector3(0,y,0),tube,mat)

func _post(side:int):
	# Gilded rings, a tapered post, curved paper shade, ribs, cap and finial.
	var post=Node3D.new()
	lantern_root.add_child(post)
	var bronze=_material("a3683d",.52)
	var dark=_material("33252b",.17)
	var brass=_material("edab60",.51)
	var shade=_material("ffb858",0.,.63)
	_column(post,.49,.107,.068,.99,dark)
	for row in [[.072,.15,.134,.145],[.260,.109,.109,.038],[.75,.101,.096,.046],[.926,.136,.121,.062]]:
		_column(post,row[0],row[1],row[2],row[3],bronze)
	_column(post,.973,.19,.146,.045,brass)
	var head=Node3D.new()
	post.add_child(head)
	head.position.y=.99
	_column(head,.056,.115,.158,.11,shade)
	_column(head,.182,.158,.147,.156,shade)
	_column(head,.297,.147,.108,.081,shade)
	for i in 8:
		var a=i*PI/4
		var bar=_column(head,.168,.009,.009,.32,bronze,5)
		bar.position+=Vector3(sin(a)*.143,0,cos(a)*.143)
	for h in [.015,.325]:_column(head,h,.162,.162,.025,bronze)
	_column(head,.366,.26,.173,.06,dark)
	_column(head,.429,.168,.046,.092,bronze)
	_column(head,.494,.035,.011,.096,brass)
	var lamp=OmniLight3D.new()
	lamp.omni_range=2.86
	lamp.omni_attenuation=1.8
	lamp.light_specular=.38
	lamp.position=Vector3(-.32*side,.99,.20)
	post.add_child(lamp)
	lanterns.append([side,post,head,lamp,shade])

func stop():
	if not vp or not running:return
	running=false
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	current=""
	_lit_once=false

func _normal_color(region:int,time:float)->Dictionary:
	var a=ZONES[region]
	return {"ambient":Color(a[2]),"rim":Color(a[1]),"glow":Color(a[4]),"power":.9+.064*sin(time*1.1),
		"source":Vector2(a[5],a[6])}

func _prepare(p,r:Rect2,s,map_id:int,boss:bool):
	var a=ZONES[map_id]
	_boss=boss
	var tall=p.portrait
	var level=1.0 if OS.has_feature("web") else 1.15
	var ratio=clampf(p.zoom*level,.68,1.0)
	var dims=Vector2i(roundi(r.size.x*ratio),roundi(r.size.y*ratio))
	vp.size=dims
	_view_size=r.size
	cam.fov=37 if tall else 25.5
	var tilt=.16 if tall else .13
	var f=tan(deg_to_rad(cam.fov*.5))
	var contact=(673. if tall else 554.)/r.size.y
	var rise=9.*tan(tilt+atan((contact-.5)*2.*f))
	_camera_origin=Vector3(0,rise,9.)
	cam.position=_camera_origin
	cam.rotation=Vector3(-tilt,0.,0.)
	var aspect=r.size.x/r.size.y
	var half=27.*f
	sky.mesh.size=Vector2(2.09*half*aspect,2.09*half)
	sky.transform=cam.transform.translated_local(Vector3(0,0,-27.))
	sky.visible=not boss
	var art=p._tex(("boss" if boss else "sea")+str(map_id))
	if art==null:
		art=p._tex("sea0")
	if art==null:
		art=p._tex("cover")
	var im=art.get_size()
	var scale=r.size/maxf(r.size.x/im.x,r.size.y/im.y)/im
	var start=(Vector2.ONE-scale)*.5
	if tall:start.x=clampf(a[5]-scale.x*.5,0.,1.-scale.x)
	var uv=Vector4(start.x,start.y,scale.x,scale.y)
	for mat in [deck,wall]:
		mat.set_shader_parameter("mural",art)
		mat.set_shader_parameter("crop",uv)
	wall.set_shader_parameter("focus",.83 if not tall else .68)
	wall.set_shader_parameter("sea",float(map_id))
	wall.set_shader_parameter("sun_position",Vector2(a[5],a[6]))
	wall.set_shader_parameter("scattered",Color(a[4]))
	deck.set_shader_parameter("wood",Color(a[0]).lerp(Color("27213b"),.23 if boss else .05))
	deck.set_shader_parameter("brass",Color(a[1]))
	deck.set_shader_parameter("grain_key",float(map_id)*13.)
	deck.set_shader_parameter("is_stone",1. if map_id in [0,4,5] or boss else .0)
	deck.set_shader_parameter("wetness",float(a[7]))
	# An off-center light grazes the broad boards from camera right.
	sun.rotation_degrees=Vector3(-34,158 if map_id%2 else -161,0)
	var width=f*aspect*(10.45*cos(tilt)+rise*sin(tilt))
	_lamp_pivot=width*(.908 if not tall else .92)
	for parts in lanterns:
		var stand=parts[1]
		stand.position=Vector3(parts[0]*_lamp_pivot,0.,-1.45)
		stand.scale=Vector3.ONE*(.83 if tall else 1.)*(.87 if boss else 1.)
		parts[4].albedo_color=lit.glow
		parts[4].emission=lit.glow
		parts[3].light_color=lit.glow
		deck.set_shader_parameter("light_color",lit.rim)
	last_action=s.get("plays",0)
	phase=s.phase
	flash_at=-50.
	static_shot=false
	_ready_frame=Engine.get_frames_drawn()

func paint(p,r:Rect2,s:Dictionary,map_id:int):
	if map_id not in range(6):return
	var boss=p.book.is_boss(s.enemy)
	if vp==null:
		if not boss:p.scene_art(r,map_id)
		return
	clock=p.t if p._motion else 0.
	lit=Stage.lights(s,clock,p._motion) if boss else _normal_color(map_id,clock)
	var key="%s:%s:%s:%s:%d"%[str(map_id),str(s.enemy),str(r.size),str(roundi(p.zoom*100)),int(p._motion)]
	if key!=current:
		current=key
		_prepare(p,r,s,map_id,boss)
		running=true
	var actions=s.get("plays",0)
	if actions!=last_action or s.phase!=phase:
		last_action=actions
		phase=s.phase
		flash_at=clock
		static_shot=false
	var elapsed=maxf(0.,clock-flash_at)
	var press=exp(-elapsed*6.) if p._motion else 0.
	if p._motion or not static_shot:
		var drift=sin(clock*.43)*.046 if p._motion else 0.
		cam.position=_camera_origin+Vector3(drift,cos(clock*.87)*.008 if p._motion else 0.,press*.041)
		sun.light_color=lit.rim.lerp(Color.WHITE,.64)
		sun.light_energy=.84*lit.power+.11+press*.54
		deck.set_shader_parameter("gleam",lit.source.x)
		deck.set_shader_parameter("clock",clock)
		deck.set_shader_parameter("light_color",lit.rim)
		deck.set_shader_parameter("power",lit.power+press*.87)
		wall.set_shader_parameter("flicker",sin(clock*.7))
		for set_ in lanterns:
			var d=clock*2.2+set_[0]
			var pulse=.93+.052*sin(d*1.4)+.11*sin(d*.58)
			set_[3].light_energy=(1.88+.95*press)*pulse
			set_[4].emission_energy_multiplier=.62*pulse
			set_[2].rotation.y=sin(d*.24)*.18
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS if p._motion else SubViewport.UPDATE_ONCE
		static_shot=not p._motion
	# The viewport materializes at the end of a frame. A painted first frame
	# also covers resize / format changes and avoids a flash of the prior sea.
	if Engine.get_frames_drawn()<=_ready_frame or not _lit_once:
		if not boss:p.scene_art(r,map_id)
		_lit_once=true
	else:
		p.draw_texture_rect(vp.get_texture(),r,false)

func halo(p,at:Vector2,span:Vector2,ink:Color,opacity:float):
	p.draw_texture_rect(fx,Rect2(at-span*.5,span),false,Color(ink,opacity))

func foreground(p,r:Rect2,s:Dictionary,map_id:int):
	if vp==null or lit.is_empty():return
	for parts in lanterns:
		var tip=cam.unproject_position(parts[1].position+Vector3.UP*parts[1].scale.y*1.18)*_view_size/Vector2(vp.size)
		var d=parts[0]
		var glow=lit.glow.lerp(Color("fff4b2"),.17)
		halo(p,tip,Vector2(151,140),glow,.25)
		halo(p,tip,Vector2(52,67),Color("fffbdc"),.36)
		halo(p,tip,Vector2(146,7),glow,.24+.05*sin(clock+d))
	# Rake of warm light and a few defocused nearby motes. Never stamp over
	# the interface or use a screen-wide blur pass on the fighters.
	for j in highlights.size():
		var v=highlights[j]
		var u=fposmod(v.x+.022*sin(clock*.4+v.y*44.),1.)
		var mot=fposmod(v.y-clock*(.012+v.w*.027),1.)
		var xy=r.position+Vector2(u,.19+.77*mot)*r.size
		var alpha=.13+.12*cos(v.y*25.+clock*.93)
		var near=v.w>.74
		var color=lit.rim if j%3 else lit.glow
		if near:
			halo(p,xy,Vector2.ONE*v.z*5,color,alpha)
		else:
			p.dot(xy,v.z*.43,Color(color,alpha*2.6))
		if map_id==4 and not near:p.draw_arc(xy,v.z*1.12,.27,4.7,10,Color("d3fafe",alpha*1.3),1,true)
	if p._motion and map_id in [0,1] and not _boss:
		var k=fposmod(clock*.036+.2,1.)
		var at=Vector2(lerpf(-64.,p.w+98.,k),r.size.y*(.56-.31*k)+sin(9.*k)*9.)
		p.panels._bird(p,at,.49,-.15)
		p.panels._bird(p,at-Vector2(40,-16),.34,-.35)
	if p._motion and map_id==2 and not _boss:
		for i in 8:
			var xi=fposmod(i*.37+clock*.022+.044*sin(i*8.+clock*1.1),1.)
			var yi=fposmod(i*.317+clock*.068,1.)
			var leaf=r.position+r.size*Vector2(xi,yi)
			var a=Vector2.from_angle(yi*16+i)*5.
			p.poly([leaf-a,leaf+a.orthogonal()*.58,leaf+a*1.8,leaf-a.orthogonal()*.41],Color("f58e84ab"))
