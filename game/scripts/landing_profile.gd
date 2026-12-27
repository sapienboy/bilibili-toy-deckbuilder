extends RefCounted
## The visible plane and the foot solver sample one surface in metres.
## The centre of the stone bridge is high. The pier, stage, clock and
## whale-bone paving have shallower camber, with room for the side railings.
const CROWN=[.167,.054,.032,.082,.088,.148,.014]
const RADIUS=[5.36,4.8,4.7,4.9,4.57,5.16,3.74]
var source:PlaneMesh
var current:Mesh
var radius=5.
var height=.1
var zone=-1
var boss=false

func altitude(x:float,z:float)->float:
	var u=clampf(1.-x*x/(radius*radius),0.,1.)
	var across=u*u
	var shoulder=1.-smoothstep(1.61,2.56,absf(z))
	return height*across*shoulder

func update(map_id:int,guardian:bool)->Mesh:
	if current!=null and map_id==zone and boss==guardian:return current
	zone=map_id
	boss=guardian
	height=CROWN[zone]*(.82 if boss else 1.)
	radius=RADIUS[zone]
	if source==null:
		source=PlaneMesh.new()
		source.size=Vector2(23.,5.12)
		source.subdivide_depth=23
		source.subdivide_width=155
	var arrays=source.surface_get_arrays(0)
	var v=arrays[Mesh.ARRAY_VERTEX]
	var normals=arrays[Mesh.ARRAY_NORMAL]
	var tangents=arrays[Mesh.ARRAY_TANGENT]
	for i in v.size():
		var pt=v[i]
		var dx=(altitude(pt.x+.02,pt.z)-altitude(pt.x-.02,pt.z))/.04
		var dz=(altitude(pt.x,pt.z+.02)-altitude(pt.x,pt.z-.02))/.04
		normals[i]=Vector3(-dx,1.,-dz).normalized()
		var axis=Vector3(1.,dx,0.).normalized()
		tangents[4*i]=axis.x
		tangents[4*i+1]=axis.y
		tangents[4*i+2]=axis.z
		pt.y=altitude(pt.x,pt.z)
		v[i]=pt
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TANGENT]=tangents
	current=ArrayMesh.new()
	current.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return current

# Convert a seat on the neutral flat template into a point in the world.
# A lateral camera move now affects the boots, their shadows and the harbour
# at their own respective distances, without moving the hand or the HUD.
func anchor(stage,x:float,y:float)->Vector3:
	var pixel=Vector2(x+stage._wing,y)*Vector2(stage.vp.size)/stage._view_size
	var ray=stage.cam.project_ray_normal(pixel)
	var world=stage._camera_origin-ray*(stage._camera_origin.y/minf(-.001,ray.y))
	world.y=altitude(world.x,world.z)
	return world

func offset(stage,x:float,y:float)->Vector2:
	if zone<0 or stage.vp==null or not stage.running:return Vector2.ZERO
	var point=anchor(stage,x,y)
	var uv=stage.cam.unproject_position(point)*stage._view_size/Vector2(stage.vp.size)
	return uv-Vector2(stage._wing+x,y)
