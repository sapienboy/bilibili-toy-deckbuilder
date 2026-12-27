extends RefCounted
## A second transparent pass in the harbour's camera. The painted figures
## remain between the real wood and the near edges of the strokes. One mesh
## per active frame, independent of the number of sparks or separate hits.
const KERNEL=preload("res://scripts/duel.gdshader")
var screen:SubViewport
var lens:Camera3D
var shape:MeshInstance3D
var mesh=ArrayMesh.new()
var _shade=ShaderMaterial.new()
var _points=PackedVector3Array()
var _colors=PackedColorArray()
var _coords=PackedVector2Array()
var _channels=PackedVector2Array()
var _tris=PackedInt32Array()
var _cx=0.
var _cy=0.
var _tan=0.
var _fill=0.
var _camera_x=Vector3.RIGHT
var _camera_y=Vector3.UP
var _camera_z=Vector3.BACK
var _origin:Vector3
var active=false
var vertices=0
var frames=0
var hits=[]

func setup(p):
	screen=SubViewport.new()
	screen.name="EdgeLight"
	screen.own_world_3d=true
	screen.disable_3d=false
	screen.transparent_bg=true
	screen.gui_disable_input=true
	screen.render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
	screen.render_target_update_mode=SubViewport.UPDATE_DISABLED
	screen.size=Vector2i(4,4)
	p.add_child(screen)
	lens=Camera3D.new()
	lens.keep_aspect=Camera3D.KEEP_HEIGHT
	lens.near=.1
	lens.far=40.
	screen.add_child(lens)
	lens.current=true
	shape=MeshInstance3D.new()
	shape.name="Sword and spray"
	shape.mesh=mesh
	shape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shade.shader=KERNEL
	# One seamless octave field, generated once. Disturbing its coordinates in
	# the shader is cheaper than uploading a new flame or wave each frame.
	var water=FastNoiseLite.new()
	water.seed=8523
	water.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	water.fractal_type=FastNoiseLite.FRACTAL_FBM
	water.fractal_octaves=4
	water.fractal_gain=.51
	water.frequency=.055
	var sheet=water.get_seamless_image(256,256)
	sheet.generate_mipmaps()
	_shade.set_shader_parameter("turbulence",ImageTexture.create_from_image(sheet))
	shape.material_override=_shade
	screen.add_child(shape)

func size_for(p,area:Vector2):
	# The near edge stays at output resolution up to QHD. A WebGL frame
	# must still leave time for the painted sea, type and ten full cards.
	if screen==null:return
	var density=clampf(p.zoom,.71,1.10 if OS.has_feature("web") else 1.60)
	var next=Vector2i(roundi(area.x*density),roundi(area.y*density))
	if next!=screen.size:screen.size=next

func begin(camera:Camera3D,area:Rect2):
	_points.clear()
	_colors.clear()
	_coords.clear()
	_channels.clear()
	_tris.clear()
	lens.fov=camera.fov
	lens.transform=camera.transform
	_cx=area.get_center().x
	_cy=area.get_center().y
	_tan=2.*tan(deg_to_rad(camera.fov*.5))/area.size.y
	_origin=camera.global_position
	_camera_x=camera.global_basis.x
	_camera_y=camera.global_basis.y
	_camera_z=camera.global_basis.z
	_fill=0.
	hits.clear()

func clear():
	if not active:return
	active=false
	vertices=0
	hits.clear()
	if screen!=null:screen.render_target_update_mode=SubViewport.UPDATE_DISABLED

# The feet stand approximately nine units from the lens. z is actual forward
# displacement from that plane, so the near edge sweeps wider in projection.
func vertex(pos:Vector2,z:float=0.)->Vector3:
	return _origin+(_camera_x*(pos.x-_cx)+_camera_y*(_cy-pos.y))*(_tan*9.)-_camera_z*(9.-z)

func _pair(a:Vector3,b:Vector3,t:float,ink:Color,key:Vector2):
	_points.append(a)
	_points.append(b)
	_colors.append(ink)
	_colors.append(ink)
	_coords.append(Vector2(t,0.))
	_coords.append(Vector2(t,1.))
	_channels.append(key)
	_channels.append(key)

func _connect(base:int):
	_tris.append(base)
	_tris.append(base+1)
	_tris.append(base+2)
	_tris.append(base+1)
	_tris.append(base+3)
	_tris.append(base+2)

# A world-space brushstroke. Radius is in pixels at the actor plane. The
# asymmetric thickness and varying depth keep the cut from looking stamped.
func strip(line:PackedVector2Array,radius:float,ink:Color,kind:float=0.,depth:float=0.,phase:float=0.,end:float=.08,asymmetry:float=0.):
	if radius<.09 or ink.a<.009 or line.size()<2:return
	var last=line.size()-1
	var key=Vector2(kind,phase)
	for j in line.size():
		var u=float(j)/last
		var tangent=line[mini(j+1,last)]-line[maxi(0,j-1)]
		var normal=Vector2(-tangent.y,tangent.x).normalized()
		var wave=sin(u*PI)
		var size=radius*(end+(1.-end)*wave)*clampf(1.+asymmetry*(u-.5),.03,2.)
		var z=depth*wave
		var center=vertex(line[j],z)
		var across=(_camera_x*normal.x-_camera_y*normal.y)*(size*_tan*9.)
		across+=_camera_z*depth*.21*wave
		var base=_points.size()
		_pair(center-across,center+across,u,ink,key)
		if j>0:_connect(base-2)

# A continuous sheet with a narrow source and an expanding envelope. Width
# and depth are independent of the animation step, even on an interrupted hit.
func stream(path:PackedVector2Array,span:float,base:Color,kind:float,time:float,mouth:float=.09,depth:float=.2):
	var last=path.size()-1
	var channel=Vector2(kind,time)
	for j in last+1:
		var t=float(j)/last
		var tangent=path[mini(j+1,last)]-path[maxi(0,j-1)]
		var normal=Vector2(-tangent.y,tangent.x).normalized()
		var swell=pow(t,.82)
		var width=span*lerpf(mouth,1.,swell)
		var mid=vertex(path[j],depth*sin(t*PI))
		var wing=(_camera_x*normal.x-_camera_y*normal.y)*width*(_tan*9.)
		wing+=_camera_z*(depth*.29*sin(t*PI))
		var begin_at=_points.size()
		_pair(mid-wing,mid+wing,t,base,channel)
		if j>0:_connect(begin_at-2)

func fleck(mid:Vector2,axis:Vector2,width:float,ink:Color,kind:float=2.,depth:float=0.,phase:float=0.):
	if ink.a<.006 or width<.09 or axis.length_squared()<.025:return
	var across=axis.orthogonal().normalized()*width
	var first=_points.size()
	var key=Vector2(kind,phase)
	_pair(vertex(mid-axis-across,depth),vertex(mid-axis+across,depth),0.,ink,key)
	_pair(vertex(mid+axis-across,depth),vertex(mid+axis+across,depth),1.,ink,key)
	_connect(first)

func glow(at:Vector2,span:Vector2,color:Color,opacity:float,angle:float=0.):
	fleck(at,Vector2.from_angle(angle)*span.x,span.y,Color(color,opacity),1.)

func end(p,area:Rect2):
	vertices=_points.size()
	if vertices<3:
		clear()
		return
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=_points
	arrays[Mesh.ARRAY_TEX_UV]=_coords
	arrays[Mesh.ARRAY_TEX_UV2]=_channels
	arrays[Mesh.ARRAY_COLOR]=_colors
	arrays[Mesh.ARRAY_INDEX]=_tris
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	screen.render_target_update_mode=SubViewport.UPDATE_ONCE
	active=true
	frames+=1
	p.draw_texture_rect(screen.get_texture(),area,false)
