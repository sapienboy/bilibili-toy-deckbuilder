extends RefCounted
## All the articulated paintings share one transparent render target. Separate
## lanes allow a flying actor to pass behind the front line without baking
## anyone's labels, eye glints or foot shadows into the relief.
const RELIEF=preload("res://scripts/painted_relief.gdshader")
var vp:SubViewport
var cam:Camera3D
var mesh=ArrayMesh.new()
var figures:MeshInstance3D
var _materials=[]
var _packets=[]
var _triangles={}
var _layout=[]
var _i=-1
var _current={}
var _scale=1.
var _key=""
var _lights={}
var _rect=Rect2()
var _flame=Vector3.ZERO
var _color=Color.WHITE
var _posts=[]
var _material_index=0
var _window=Vector2.ZERO
var _follow=0.
var _ready=false
var submitted=0
var polygons=0

func setup(p):
	vp=SubViewport.new()
	vp.name="PaintedCast"
	vp.own_world_3d=true
	vp.gui_disable_input=true
	vp.size=Vector2i(4,4)
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	vp.render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
	p.add_child(vp)
	cam=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect=Camera3D.KEEP_HEIGHT
	cam.position=Vector3(0,0,8)
	cam.near=.1
	cam.far=16.
	vp.add_child(cam)
	cam.current=true
	figures=MeshInstance3D.new()
	figures.name="Jointed paintings"
	figures.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	figures.mesh=mesh
	vp.add_child(figures)

func stop():
	if vp!=null:vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	_ready=false
	_current={}
	_packets.clear()

func configure(p,hd,rect:Rect2,boss:bool,count:int):
	if vp==null:return
	_scale=clampf(p.zoom,.7,1.14 if OS.has_feature("web") else 1.6)
	var sizes=[Vector2(491,496)]
	if count>1 and not boss:
		for k in count:sizes.append(Vector2(409,496))
	else:sizes.append(Vector2(643,628) if boss else Vector2(507,496))
	var next=str(sizes)+str(roundi(_scale*100.))
	if _key!=next:
		_key=next
		_window=Vector2.ZERO
		_layout.clear()
		for size in sizes:
			var dim=(size*_scale).ceil()
			_layout.append(Rect2(_window.x,0.,dim.x,dim.y))
			_window.x+=dim.x
			_window.y=maxf(_window.y,dim.y)
		vp.size=Vector2i(_window)
		cam.size=_window.y
	_rect=rect
	_lights=hd.lit
	_posts=[]
	for lamp in hd.lanterns:
		_posts.append([hd.cam.unproject_position(lamp.tip)*hd._view_size/Vector2(hd.vp.size)-Vector2(hd._wing,0.),lamp.lamp.light_color])
	_flame=hd.impact_point
	_color=hd.impact_tint
	_follow=hd._follow
	_i=-1
	polygons=0
	submitted=0
	_packets.clear()
	_current={}
	_material_index=0
	_ready=not _lights.is_empty()

func start(r:Rect2,left:bool,hit:float,cast:float,selection:float)->bool:
	if not _ready or _i+1>=_layout.size():return false
	_i+=1
	var cell=_layout[_i]
	var center=(r.get_center()*_scale).round()/_scale
	_current={"bounds":r,"cell":cell,"offset":center-cell.size*.5/_scale,"left":left,
		"hit":hit,"cast":cast,"selection":selection,"count":0}
	return true

func _material(body:Dictionary,tex:Texture2D)->ShaderMaterial:
	if _materials.size()<=_material_index:
		var slot=ShaderMaterial.new()
		slot.shader=RELIEF
		slot.render_priority=mini(110,_material_index)
		_materials.append(slot)
	var material=_materials[_material_index]
	_material_index+=1
	var center=body.bounds.get_center()
	var side=0 if center.x<_rect.size.x*.5 else 1
	var lamp=_posts[side]
	var light=_lights.source*_rect.size
	var dir=(light-center)/_rect.size.y
	var az=clampf(dir.x,-1.15,1.15)
	var direction=Vector3(az*1.2+_follow,-.57+dir.y*.49,.30)
	var local=(lamp[0]-center)/_rect.size.y
	var height=clampf(body.bounds.size.y,80.,540.)
	var weight=clampf(_lights.power*.82,.66,1.07)
	var level=Vector2(_flame.x*_rect.size.x,center.y-27.)
	var pulse=Vector3((level.x-body.bounds.position.x)/height,.39,_flame.z)
	if body.cast>pulse.z:pulse=Vector3(.93 if body.left else .14,.51,body.cast*.54)
	material.set_shader_parameter("plate",tex)
	material.set_shader_parameter("rim_rgb",_lights.rim)
	material.set_shader_parameter("fill_rgb",_lights.ambient)
	material.set_shader_parameter("lamp_rgb",lamp[1])
	material.set_shader_parameter("light_rgb",_color)
	material.set_shader_parameter("sun_ray",direction)
	material.set_shader_parameter("lamp_ray",Vector3(local.x,local.y,.39))
	material.set_shader_parameter("strike",pulse)
	material.set_shader_parameter("pivot",Vector2(.51,.49))
	material.set_shader_parameter("stock_step",Vector2(2.9,2.9)/tex.get_size())
	material.set_shader_parameter("power",weight)
	material.set_shader_parameter("flash",body.hit)
	material.set_shader_parameter("foil",body.selection)
	return material

func append(points:PackedVector2Array,uv:PackedVector2Array,tones:PackedColorArray,tex:Texture2D,joint:Transform2D,triangles:PackedInt32Array=PackedInt32Array())->bool:
	if _current.is_empty() or points.size()<3 or uv.size()!=points.size() or not tex:return false
	var key=hash(uv)
	if triangles.is_empty() and not _triangles.has(key):
		var indices=Geometry2D.triangulate_polygon(points)
		if indices.size()<3:return false
		if _triangles.size()>288:_triangles.clear()
		_triangles[key]=indices
	var bounds=_current.bounds
	var cell=_current.cell
	var move=(cell.position-_current.offset*_scale)-_window*.5
	var vertices=PackedVector3Array()
	var shape=PackedVector2Array()
	var colors=PackedColorArray()
	var rotation=clampf(.5+joint.get_rotation()/TAU,0.,1.)
	var index=_current.count
	var depth=index*.007
	for i in points.size():
		var pt=joint*points[i]
		var uv_local=(pt-bounds.position)/bounds.size
		var at=pt*_scale+move
		var z=depth+.016*(1.-Vector2(.5,.5).distance_to(uv_local))
		vertices.append(Vector3(at.x,-at.y,z))
		shape.append(uv_local)
		var tone=tones[i] if i<tones.size() else tones[0]
		colors.append(Color(tone,rotation))
	var pack=[]
	pack.resize(Mesh.ARRAY_MAX)
	pack[Mesh.ARRAY_VERTEX]=vertices
	pack[Mesh.ARRAY_TEX_UV]=uv
	pack[Mesh.ARRAY_TEX_UV2]=shape
	pack[Mesh.ARRAY_COLOR]=colors
	pack[Mesh.ARRAY_INDEX]=_triangles[key] if triangles.is_empty() else triangles
	_packets.append([pack,_material(_current,tex)])
	_current.count+=1
	polygons+=1
	return true

func flush(p,opacity:float=1.)->bool:
	if _current.is_empty() or not _current.count:return false
	var cell=_current.cell
	var dest=Rect2(_current.offset,cell.size/_scale)
	p.draw_set_transform(p.offset,0.,Vector2.ONE*p.zoom)
	p.draw_texture_rect_region(vp.get_texture(),dest,cell,Color(Color.WHITE,opacity),false,true)
	_current={}
	submitted+=1
	return true

func resolve():
	if not _ready:return
	_ready=false
	mesh.clear_surfaces()
	for idx in _packets.size():
		var packet=_packets[idx]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,packet[0])
		mesh.surface_set_material(idx,packet[1])
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
