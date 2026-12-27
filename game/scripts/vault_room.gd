extends RefCounted
## 押日兽把太阳和最后一卷收据一同压在了水下。墨、印和裂隙随出招换幕。
const Stream=preload("res://scripts/letter_stream.gdshader")
var slips:MultiMeshInstance3D
var paper:ShaderMaterial
var where=0
var when=-6.0
var eclipse=0.
var release=0.
var _from=Vector2.ZERO
const Dye=preload("res://scripts/day_seal_ink.gd")
var _press_time=-4.
var _root=Vector2.INF
var _foot=Vector2.INF

func setup(vp:SubViewport):
	slips=MultiMeshInstance3D.new()
	slips.name="未取的收据"
	var stack=MultiMesh.new()
	stack.transform_format=MultiMesh.TRANSFORM_3D
	stack.use_custom_data=true
	var leaf=QuadMesh.new()
	leaf.size=Vector2.ONE
	stack.mesh=leaf
	stack.instance_count=78
	for i in stack.instance_count:
		stack.set_instance_transform(i,Transform3D.IDENTITY)
		stack.set_instance_custom_data(i,Color(i/78.,fposmod(i*.618,1.),fposmod(i*.297,1.),fposmod(i*.711,1.)))
	slips.multimesh=stack
	slips.custom_aabb=AABB(Vector3(-8,-4,-4),Vector3(16,8,8))
	slips.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slips.position=Vector3(.051,1.661,-5.186)
	paper=ShaderMaterial.new()
	paper.shader=Stream
	slips.material_override=paper
	slips.visible=false
	vp.add_child(slips)

func show_room(on:bool):
	slips.visible=on
	where=0
	_press_time=-4.

# Project through the same camera as the actors. Once the claw touches
# the lacquer the pigment belongs to the table, even if the paw lifts.
func _floor_point(stage,at:Vector2)->Vector2:
	var pixel=(at+Vector2(stage._wing,0.))/stage._view_size*Vector2(stage.vp.size)
	var ray=stage.cam.project_ray_normal(pixel)
	var eye=stage.cam.project_ray_origin(pixel)
	var point=eye-ray*(eye.y/minf(ray.y,-.001))
	return Vector2(point.x,point.z)

func impression(stage,tracks:Array):
	var claw=Vector4.ZERO
	var letter=Vector4.ZERO
	var echo=0.
	for a in tracks:
		if a.enemy_side and a.enemy==112 and a.pattern=="sign" and a.weight>0. and not a.interrupted:
			echo=maxf(echo,smoothstep(.04,.47,a.u)*(1.-smoothstep(.67,1.38,a.u+maxf(0.,a.impact)*3.4)))
		if a.enemy!=112 or not a.enemy_side or a.pattern!="impress" or a.weight<=0. or a.interrupted:continue
		var stamp=stage.clock-a.age
		if not is_equal_approx(stamp,_press_time):
			_press_time=stamp
			_root=Vector2.INF
			_foot=Vector2.INF
		var elapsed=a.age-(a.age-a.impact)*pow(.18,1./1.14)
		if elapsed>=0. and elapsed<.39:
			if _root==Vector2.INF:_root=_floor_point(stage,Dye.heel(a.tip))
			claw=Vector4(_root.x,_root.y,elapsed,.89)
		if a.impact>=0. and a.impact<.42:
			if _foot==Vector2.INF:_foot=_floor_point(stage,Vector2(a.target.x,516.))
			letter=Vector4(_foot.x,_foot.y,a.impact,-.71 if a.guarded else .88)
		break
	stage.wall.set_shader_parameter("howl",echo)
	stage.deck.set_shader_parameter("howl",echo)
	stage.deck.set_shader_parameter("seal_claw",claw)
	stage.deck.set_shader_parameter("seal_reply",letter)

func light(stage,act:int,t:float,motion:bool):
	if where!=act:
		_from=Vector2(eclipse,release)
		# Presentation covers the viewport for part of the transition. Allow
		# the wash to spread under the curtain instead of catching up later.
		when=minf(t,stage._last_clock) if where>0 else t-3.
		where=act
	var f=smoothstep(.0,.64,t-when) if motion else 1.
	var shades=_from.lerp(Vector2(float(act==2),float(act==3)),f)
	eclipse=shades.x
	release=shades.y
	for target in [stage.wall,stage.deck,paper]:
		target.set_shader_parameter("eclipse",eclipse)
		target.set_shader_parameter("release",release)
		target.set_shader_parameter("clock",t)
	stage.wall.set_shader_parameter("press",stage.impact_point.z)
	paper.set_shader_parameter("press",stage.impact_point.z)
