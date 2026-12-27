extends RefCounted
## 一层布景，夹在画幅和角色之间。按透视放在不同距离，真实的船、钟摆和栏杆可以遮住它。
## 只在换景时布置实例，运动使用舞台时钟，暂停或关闭动效时可以原样留住这一帧。
const COUNTS=[7,4,8,8,11,6]
var layer:MultiMeshInstance3D
var paint:ShaderMaterial
var place=-1
var room=false

func setup(vp:SubViewport):
	var pieces=MultiMesh.new()
	pieces.transform_format=MultiMesh.TRANSFORM_3D
	pieces.use_custom_data=true
	var sheet=QuadMesh.new()
	sheet.subdivide_width=11
	sheet.subdivide_depth=3
	pieces.mesh=sheet
	pieces.instance_count=COUNTS.max()
	for i in pieces.instance_count:
		pieces.set_instance_transform(i,Transform3D.IDENTITY)
		# Lane, starting phase, turning rate, and dye never depend on a game seed.
		pieces.set_instance_custom_data(i,Color(float(i)/10., fposmod(.11+i*.618,1.),
			fposmod(.73+i*.373,1.),fposmod(.17+i*.571,1.)))
	paint=ShaderMaterial.new()
	paint.shader=preload("res://scripts/sea_breeze.gdshader")
	layer=MultiMeshInstance3D.new()
	layer.name="海上风物"
	layer.multimesh=pieces
	layer.custom_aabb=AABB(Vector3(-20,-7,-26),Vector3(40,14,20))
	layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layer.material_override=paint
	layer.visible=false
	vp.add_child(layer)

func _anchor(cam:Camera3D,rect:Rect2,point:Vector3)->Vector3:
	var local=cam.transform.affine_inverse()*point
	var image=Vector2(local.x,-local.y)/(-local.z*2.*tan(deg_to_rad(cam.fov*.5)))
	return Vector3(.5+image.x*rect.size.y/rect.size.x,.5+image.y,-local.z)

func set_view(cam:Camera3D,rect:Rect2,sea:int,boss:bool,harbour):
	place=sea if sea in range(6) else -1
	layer.visible=place>=0
	if not layer.visible:return
	room=boss
	layer.transform=cam.transform
	layer.multimesh.visible_instance_count=COUNTS[sea]
	# One logical pixel at unit distance. Do not stretch the routes across
	# ultrawide side gutters or lock them to the moving camera.
	paint.set_shader_parameter("pixel",2.*tan(deg_to_rad(cam.fov*.5))/rect.size.y)
	paint.set_shader_parameter("table",rect.size)
	paint.set_shader_parameter("sea",sea)
	paint.set_shader_parameter("hall",boss)
	if sea==3:
		# Where the two exposed gears mesh. The second draft follows the
		# pendulum bob, measured in its rest position below the suspension.
		paint.set_shader_parameter("branch",_anchor(cam,rect,harbour.bank.transform*Vector3(-.37,.51,.15)))
		paint.set_shader_parameter("bob",_anchor(cam,rect,harbour.bow-Vector3.UP*3.426))
	elif sea==5:
		paint.set_shader_parameter("branch",_anchor(cam,rect,harbour.bank.transform*Vector3(-.47,1.903,-.35)))

func update(clock:float,lit:Dictionary):
	paint.set_shader_parameter("clock",clock)
	paint.set_shader_parameter("rim",lit.rim)
