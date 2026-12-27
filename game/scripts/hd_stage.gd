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
	["373643","f2b661","e2a080","553636","ffd377",.43,.53,.60],
	["193039","e1a44b","60c7ce","492222","ffb448",.50,.403,.80]
]
var profile=preload("res://scripts/landing_profile.gd").new()
var actors=preload("res://scripts/painted_cast.gd").new()
var ware=preload("res://scripts/stage_ware.gd").new()
var vault=preload("res://scripts/vault_room.gd").new()
var harbour=preload("res://scripts/harbour_props.gd").new()
var breeze=preload("res://scripts/sea_breeze.gd").new()
var duel=preload("res://scripts/weapon_light.gd").new()
var vp:SubViewport
var cam:Camera3D
var sky:MeshInstance3D
var floor_mesh:MeshInstance3D
var sun:DirectionalLight3D
var quay:MeshInstance3D
var finish:ShaderMaterial
var fittings=preload("res://scripts/quayside.gd").new()
var lanterns=[]
var highlights=[]
var deck:ShaderMaterial
var wall:ShaderMaterial
var lens:ColorRect
var fx:GradientTexture2D
var current=""
var lit={}
var clock=0.0
var last_action=0
var phase=1
var running=false
var static_shot=false
var _view_size=Vector2(1,1)
var _wing=0.
var _follow=0.
var _last_clock=0.
const Foundation=preload("res://scripts/foundation.gd")
var _camera_origin=Vector3.ZERO
var _lamp_pivot=0.0
var _boss=false
const RIPPLE=[Vector2(.72,.89),Vector2(.0,.0),Vector2(.69,.88),Vector2(.0,.0),Vector2(.739,.865),Vector2(.702,.87)]
const SHIMMER=[Vector2(.0,.0),Vector2(.0,.0),Vector2(.78,.884),Vector2(.0,.0),Vector2(.735,.846),Vector2(.80,.91)]
var _ready_frame=0
var _lit_once=false
var composited=false
var impact_point=Vector3(.5,.7,0.)
var impact_tint=Color.WHITE
var _strike_slot=-1
const SHADE=["172442","262037","21162f","101b33","081d36","2b1b32","081c28"]
const PLANK=["393443","633321","51202a","24353b","16364b","643e32","3d1317"]
const SILL=[.890,.853,.894,.830,.883,.882]
const BOSS_SILL=[.884,.865,.89,.885,.856,.912]
const SOURCE=[Vector2(.452,.407),Vector2(.51,.385),Vector2(.505,.292),Vector2(.508,.65),Vector2(.535,.22),Vector2(.50,.688)]
const BOSS_SOURCE=[Vector2(.622,.038),Vector2(.523,.325),Vector2(.538,.13),Vector2(.538,.46),Vector2(.514,.51),Vector2(.50,.126)]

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
	# No shared CanvasItem material. Only objects below this viewport are
	# visible in the optical pass. Cards and keepsakes use their stock art.
	lens=ColorRect.new()
	lens.name="MiniatureLens"
	lens.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lens.material=ShaderMaterial.new()
	lens.material.shader=preload("res://scripts/stage_lens.gdshader")
	vp.add_child(lens)
	lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	floor_mesh.mesh=profile.update(0,false)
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
	quay=MeshInstance3D.new()
	quay.name="Quayside"
	finish=ShaderMaterial.new()
	finish.shader=preload("res://scripts/quayside.gdshader")
	quay.material_override=finish
	quay.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vp.add_child(quay)
	for side in [-1,1]:
		_post(side)
	fx=_glow()
	actors.setup(p)
	duel.setup(p)
	harbour.setup(vp)
	breeze.setup(vp)
	vault.setup(vp)
	ware.setup(vp)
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

func _post(side:int):
	var lamp=OmniLight3D.new()
	lamp.omni_range=3.05
	lamp.omni_attenuation=1.65
	lamp.light_specular=.34
	vp.add_child(lamp)
	lanterns.append({"side":side,"lamp":lamp,"tip":Vector3.ZERO})

func stop():
	duel.clear()
	actors.stop()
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
	_wing=Foundation.gutter(p)
	var dims=Vector2i(roundi((r.size.x+2.*_wing)*ratio),roundi(r.size.y*ratio))
	vp.size=dims
	_view_size=r.size+Vector2(2.*_wing,0.)
	duel.size_for(p,_view_size)
	cam.fov=37 if tall else 25.5
	var tilt=.16 if tall else .13
	var f=tan(deg_to_rad(cam.fov*.5))
	var contact=(673. if tall else 554.)/r.size.y
	var rise=9.*tan(tilt+atan((contact-.5)*2.*f))
	_camera_origin=Vector3(0,rise,9.)
	cam.position=_camera_origin
	cam.rotation=Vector3(-tilt,0.,0.)
	var aspect=_view_size.x/r.size.y
	var half=27.*f
	# The horizon meets the *back* of a finite platform. Position the painted
	# sill here instead of hiding the bottom of the harbour or the theatre.
	sky.mesh.size=Vector2(2.032*half*aspect,2.032*half)
	sky.transform=cam.transform.translated_local(Vector3(0,0,-27.))
	sky.visible=true
	var office=map_id==6
	var wall_shader=preload("res://scripts/sun_vault.gdshader") if office else preload("res://scripts/horizon.gdshader")
	var floor_shader=preload("res://scripts/vault_counter.gdshader") if office else preload("res://scripts/landing.gdshader")
	if wall.shader!=wall_shader:wall.shader=wall_shader
	if deck.shader!=floor_shader:deck.shader=floor_shader
	vault.show_room(office)
	for fitting in [quay,harbour.bank,harbour.water]:fitting.visible=not office
	if office:
		harbour.lamp.visible=false
		harbour.moored.visible=false
		harbour.built_for=[]
	var art=p._tex("sundepth" if office else ("boss" if boss else "sea")+str(map_id))
	if art==null:
		push_error("Missing painted sea "+str(map_id))
		sky.visible=false
		return
	var sill=.832 if office else (BOSS_SILL if boss else SILL)[map_id]
	var origin=Vector2(.5,.403) if office else (BOSS_SOURCE if boss else SOURCE)[map_id]
	var back=.5+(rise*cos(tilt)-11.56*sin(tilt))/(2.*f*(11.56*cos(tilt)+rise*sin(tilt)))
	var depth=minf(1.205,sill/(back+.012))
	var scale=Vector2(minf(1.,aspect*depth/2.7),depth)
	var start=Vector2(clampf(origin.x-scale.x*.5,0.,1.-scale.x),maxf(0.,sill-depth*(back+.012)))
	if office:
		# Keep the suspended seal circular, including on 16:10 and ultrawide screens.
		scale=Vector2(aspect/2.715,1.)
		start=Vector2((1.-scale.x)*.5,sill-back-.012)
	var uv=Vector4(start.x,start.y,scale.x,scale.y)
	for mat in [deck,wall]:
		mat.set_shader_parameter("mural",art)
		mat.set_shader_parameter("crop",uv)
		mat.set_shader_parameter("sea",float(map_id))
	wall.set_shader_parameter("focus",.60 if office or p.get("pocket")==true else 1.34)
	wall.set_shader_parameter("sun_position",origin)
	if not office:wall.set_shader_parameter("water",(SHIMMER if boss else RIPPLE)[map_id])
	wall.set_shader_parameter("scattered",Color(a[4]) if not boss else lit.glow)
	wall.set_shader_parameter("cool",Color(SHADE[map_id]))
	floor_mesh.mesh=profile.update(map_id,boss)
	deck.set_shader_parameter("night",Color(SHADE[map_id]))
	deck.set_shader_parameter("shelf",sill)
	deck.set_shader_parameter("wood",Color(PLANK[map_id]).lerp(Color("20172f"),.16 if boss else .02))
	deck.set_shader_parameter("brass",Color(a[1]))
	deck.set_shader_parameter("grain_key",float(map_id)*13.)
	deck.set_shader_parameter("is_stone",1. if map_id in [0,3,4,5] else .0)
	deck.set_shader_parameter("wetness",float(a[7]))
	# An off-center light grazes the broad boards from camera right.
	sun.rotation_degrees=Vector3(-34,158 if map_id%2 else -161,0)
	var width=f*aspect*(10.45*cos(tilt)+rise*sin(tilt))
	deck.set_shader_parameter("reach",width)
	_lamp_pivot=width*(.908 if not tall else .92)
	var prop_scale=(.79 if tall else 1.)*(.91 if boss else 1.)
	deck.set_shader_parameter("footings",Vector3(_lamp_pivot,prop_scale,0. if map_id==2 else 1.))
	if not office:
		quay.mesh=fittings.build(map_id,_lamp_pivot,prop_scale,tall)
		harbour.prepare(map_id,boss,_lamp_pivot,prop_scale,tall)
	breeze.set_view(cam,r,map_id,boss,harbour)
	_follow=0.
	_last_clock=clock
	quay.scale=Vector3.ONE*prop_scale
	ware.dress(map_id,_lamp_pivot,prop_scale)
	for parts in lanterns:
		parts.tip=ware.marks[0 if parts.side<0 else 1]
		parts.lamp.visible=not office or parts.side<0
		parts.lamp.position=parts.tip+Vector3(-.18*parts.side,-.16,.26)
		parts.lamp.light_color=Color("ffbf66") if office else Color(fittings.BULBS[map_id]).lerp(lit.glow,.22)
	deck.set_shader_parameter("light_color",lit.rim)
	last_action=s.get("plays",0)
	phase=s.phase
	static_shot=false
	_ready_frame=Engine.get_frames_drawn()

func impact(p,r:Rect2,events:Array,hero:Rect2,foe:Rect2,slots:Array):
	# Drive the bounce off the floor on the same frame as the blade,
	# counter, spell or staggered squad hit. No kick when just selecting a card.
	impact_point=Vector3(.5,.7,0.)
	_strike_slot=-1
	if not p._motion:return
	for i in range(events.size()-1,maxi(-1,events.size()-4),-1):
		var e=events[i]
		var clock_now=p.t-e.time
		if clock_now>1.35 or clock_now<0:continue
		var where=hero.get_center().x
		if (e.shield>0 or e.hp>0) and e.action!="end":
			_pulse(r,clock_now-e.hit_time,where,Color("82eade"),.55)
		if e.action=="end":
			var rig=preload("res://scripts/combat_pose.gd")
			for voice in e.voices if not e.voices.is_empty() else [e]:
				if voice.hits>0:
					var when=voice.time-e.time+rig.first_wound(voice)
					for strike in voice.hits:
						if voice.loss==0 or rig.stopped(voice,strike):
							var hit=voice.time-e.time+rig.Score.FOE_HIT+strike*rig.Score.FOLLOW
							_pulse(r,clock_now-hit,where,Color("82eade"),.68)
					if voice.loss>0 and e.received.is_empty():_pulse(r,clock_now-when,where,Color("ff8140"),.86)
		for strike in e.get("received",[]):
			_pulse(r,clock_now-strike.at,where,Color("ff8140"),.86)
		if e.changes.is_empty() and ((e.attack and e.action!="end") or e.reply>0 or e.ink>0):
			_pulse(r,clock_now-e.foe_time,foe.get_center().x,Color("ffd697") if e.reply else Color(p.ACCENTS[e.hero]),.80,0)
		for part in e.get("changes",[]):
			if part.hp>=0 and part.shield>=0:continue
			if e.action=="end" and part.hp>=0:
				var deflected=e.voices.any(func(order):return order.target_idx==part.i and order.get("reply",0)>0)
				if not deflected:continue
			var x=foe.get_center().x
			for slot in slots:
				if slot.i==part.i:
					x=slot.aim.x if slot.has("aim") else slot.rect.get_center().x
					break
			_pulse(r,clock_now-part.beat,x,[Color("ff8c4b"),Color("52eff4"),Color("d690ff"),Color("ffc352")][e.hero],1. if e.art else .74,part.i)
		if e.phase:_pulse(r,clock_now-e.hit_time,foe.get_center().x,Color("fff2b9"),1.24,0)

func _pulse(r:Rect2,dt:float,x:float,c:Color,weight:float,slot:int=-1):
	if dt<0. or dt>.52:return
	var flash=weight*exp(-dt*8.8)
	if flash<=impact_point.z:return
	impact_point=Vector3(clampf(x/r.size.x,.07,.93),.81 if r.size.y>700. else .91,flash)
	impact_tint=c
	_strike_slot=slot

# The pulse sets the camera's kick. Its deck coordinate can only be resolved
# after that camera has projected the feet and all independent target lanes.
func anchor_strike(r:Rect2,hero_x:float,slots:Array):
	if not composited or impact_point.z<=0.:return
	var x=hero_x
	if _strike_slot>=0:
		if _strike_slot>=slots.size():return
		var seat=slots[_strike_slot]
		x=seat.aim.x if seat.role=="part" else seat.rect.get_center().x
	impact_point.x=clampf(x/r.size.x,.07,.93)
	var strike=impact_point
	strike.x=(strike.x*r.size.x+_wing)/_view_size.x
	deck.set_shader_parameter("strike",strike)

func paint(p,r:Rect2,s:Dictionary,map_id:int):
	composited=false
	if map_id not in range(7) or (map_id==6)!=(s.enemy==112):return
	var boss=p.book.is_boss(s.enemy)
	if vp==null:
		if not boss:p.scene_art(r.grow_individual(_wing,0,_wing,0),map_id)
		return
	clock=p.t if p._motion else 0.
	lit=Stage.lights(s,clock,p._motion) if boss else _normal_color(map_id,clock)
	var key="%s:%s:%s:%s:%d"%[str(map_id),str(s.enemy),str(r.size),str(roundi(p.zoom*100))+"-"+str(roundi(Foundation.gutter(p))),int(p._motion)]
	if key!=current:
		current=key
		_prepare(p,r,s,map_id,boss)
		running=true
	var actions=s.get("plays",0)
	if actions!=last_action or s.phase!=phase:
		last_action=actions
		phase=s.phase
		static_shot=false
	var press=impact_point.z if p._motion else 0.
	var animate=p._motion and not p._help_layer
	if animate or not static_shot:
		var cursor=0.
		if p._motion and p.get("_touch_mode")!=true and r.has_point(p.mouse):
			cursor=clampf(p.mouse.x/r.size.x-.5,-.5,.5)*.184
		_follow=lerpf(_follow,cursor,1.-exp(-3.7*clampf(clock-_last_clock,0.,.12)))
		ware.breathe(clock,lit,p._motion,press)
		if map_id==6:vault.light(self,int(s.phase),clock,p._motion)
		else:
			harbour.update(clock,lit,_follow)
			breeze.update(clock,lit)
		_last_clock=clock
		var drift=sin(clock*.32)*.060+_follow*.70 if p._motion else 0.
		cam.position=_camera_origin+Vector3(drift,cos(clock*.87)*.008 if p._motion else 0.,press*.041)
		sun.light_color=lit.rim.lerp(Color.WHITE,.64)
		sun.light_energy=.84*lit.power+.11+press*.54
		deck.set_shader_parameter("gleam",lit.source.x)
		deck.set_shader_parameter("clock",clock)
		deck.set_shader_parameter("light_color",lit.rim)
		deck.set_shader_parameter("power",lit.power+press*.87)
		var mark=impact_point
		mark.x=(mark.x*r.size.x+_wing)/_view_size.x
		deck.set_shader_parameter("strike",mark)
		deck.set_shader_parameter("action_tint",impact_tint)
		wall.set_shader_parameter("clock",clock)
		wall.set_shader_parameter("exposure",lit.power)
		wall.set_shader_parameter("fury",1. if boss and s.phase>1 else 0.)
		wall.set_shader_parameter("flicker",sin(clock*.7))
		finish.set_shader_parameter("tint",lit.rim)
		finish.set_shader_parameter("pulse",.96+.075*cos(clock*3.5)+press*.30)
		for post in lanterns:
			var d=clock*2.2+post.side
			var pulse=.93+.052*sin(d*1.4)+.11*sin(d*.58)
			post.lamp.light_energy=(2.31+.95*press)*pulse
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS if animate else SubViewport.UPDATE_ONCE
		static_shot=not animate
	# The viewport materializes at the end of a frame. A painted first frame
	# also covers resize / format changes and avoids a flash of the prior sea.
	if Engine.get_frames_drawn()<=_ready_frame or not _lit_once:
		if not boss:p.scene_art(r.grow_individual(_wing,0,_wing,0),map_id)
		_lit_once=true
	else:
		var expanded=r.grow_individual(_wing,0,_wing,0)
		p.draw_texture_rect(vp.get_texture(),expanded,false)
		composited=sky.visible

func halo(p,at:Vector2,span:Vector2,ink:Color,opacity:float):
	p.draw_texture_rect(fx,Rect2(at-span*.5,span),false,Color(ink,opacity))

# Wet stone picks up the same moving energy as the near pass. Use the
# strongest in-flight attack only. A tooltip or a shield preview casts none.
func light_path(lines:Array,opening:Dictionary={}):
	if ware.kit==6:vault.impression(self,lines)
	var light=Vector3.ZERO
	if not opening.is_empty():
		var h=opening.hero
		var target=h.get("lamp",h.tip)
		var power=duel.Entry.envelope(h.t)*(.32 if h.hero==1 else .21)
		light=Vector3((target.x+_wing)/_view_size.x,.865,power)
		deck.set_shader_parameter("sweep_color",duel.Entry.TONES[h.hero])
	for a in lines:
		if not a.style in duel.ATTACK or a.weight<=0. or a.u<.15:continue
		var level=duel._live(a,.162)*a.weight
		if level<=light.z:continue
		var at=a.tip.lerp(a.target,duel._reach(a))
		if a.enemy==112 and a.enemy_side:
			at=vault.Dye.front(a)
		var base=.59 if a.style=="breath" else .38
		light=Vector3((at.x+_wing)/_view_size.x,.88,level)
		deck.set_shader_parameter("sweep_color",vault.Dye.glaze(a) if a.enemy==112 and a.enemy_side else duel._tint(a))
		light.z*=base
	deck.set_shader_parameter("sweep",light)

func foreground(p,r:Rect2,s:Dictionary,map_id:int):
	if vp==null or lit.is_empty() or not composited:return
	for parts in lanterns:
		if not parts.lamp.visible:continue
		var tip=cam.unproject_position(parts.tip)*_view_size/Vector2(vp.size)-Vector2(_wing,0.)
		var d=parts.side
		var glow=parts.lamp.light_color
		halo(p,tip,Vector2(202,179),glow,.355)
		halo(p,tip,Vector2(79,76),glow,.455)
		halo(p,tip,Vector2(119,8),glow,.20+.05*sin(clock+d))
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
