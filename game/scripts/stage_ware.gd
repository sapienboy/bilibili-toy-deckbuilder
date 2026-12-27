extends RefCounted
## Physical lamps, suspended joints and counter ware. One Blender model per
## location, batched by motion, no textures or desktop import required at run time.
const PIECES=["locust","topsail","peony","orrery","nautilus","vermillion","wick","inkstone","receipts"]
const ENAMEL=preload("res://scripts/enamel.gdshader")
const LEVEL=[1.20,1.181,1.158,1.188,1.21,1.178,.82,.38,.088]
const WIDTH=[1.02,1.045,1.12,1.034,1.035,1.008,1.26,1.05,1.54]
var support:Node3D
var enamel:ShaderMaterial
var marks=[]
var moving=[]
var kit=-1
var _basis=[]
var _stock={}

func setup(vp:SubViewport):
	support=Node3D.new()
	support.name="两岸与灯下"
	vp.add_child(support)
	enamel=ShaderMaterial.new()
	enamel.shader=ENAMEL

func _unpack(piece:int,spot:Vector3,size:float,twist:float,side:int)->Node3D:
	var key=PIECES[piece]
	if not _stock.has(piece):
		var path="res://assets/ware/%s.glb"%key
		_stock[piece]=load(path)
	var item=_stock[piece].instantiate()
	support.add_child(item)
	item.name=key+("_west" if side<0 else "_east")
	item.position=spot
	item.rotation.y=twist
	item.scale=Vector3.ONE*size
	for part in item.find_children("*","MeshInstance3D",true,false):
		part.material_override=enamel
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part.name.ends_with("_hand"):
			moving.append({"piece":piece,"rig":part,"side":side,"home":part.transform})
	return item

func dress(zone:int,pivot:float,scale:float):
	var signature=[zone,pivot,scale]
	if _basis==signature:return
	_basis=signature
	marks.clear()
	moving.clear()
	for old in support.get_children():
		support.remove_child(old)
		old.queue_free()
	kit=zone
	for side in [-1,1]:
		var piece=zone+(1 if zone==6 and side==1 else 0)
		var size=scale*WIDTH[piece]
		var base=Vector3(side*pivot,0.,-1.45)
		_unpack(piece,base,size,-side*(.24 if zone==6 else .11),side)
		var flame=base+Vector3.UP*(LEVEL[piece]*size)
		marks.append(flame)
	if zone==6:
		# The front rolls act as a shallow foreground frame independently
		# of the stamp's light. Ties emerge below the paper, on the counter.
		for i in 3:
			var side=-1 if i==0 else 1
			var base=Vector3(side*pivot*.833,.037+(.215 if i==2 else 0.),.53-i*.06)
			_unpack(8,base,1.55 if i!=2 else 1.29,-.19+i*.38,side)

func breathe(t:float,lit:Dictionary,motion:bool,pressure:float):
	enamel.set_shader_parameter("clock",t)
	enamel.set_shader_parameter("light",lit.rim)
	enamel.set_shader_parameter("fill",lit.ambient)
	enamel.set_shader_parameter("shine",lit.power)
	enamel.set_shader_parameter("impact",pressure)
	for piece in moving:
		var rig=piece.rig
		rig.transform=piece.home
		if not motion:continue
		var side=float(piece.side)
		match piece.piece:
			2:
				# Silken lantern rotating below its ceiling hook.
				rig.rotate_z(.062*sin(1.53*t+side)+.024*sin(2.8*t+side*.41))
				rig.rotate_y(.089*sin(t*.86))
			3:rig.rotate_y(t*.45*side)
			4:rig.rotate_y(.52*sin(t*.52+side))
			5:rig.rotate_x(.091*sin(t*2.11+side))
			6:
				rig.rotate_z(.093*sin(t*7.1)+.063*sin(t*12.))
				rig.scale.y=1.+.103*sin(t*5.4)+.05*cos(t*19.2)
			7:rig.rotate_x(.037+.038*sin(t*1.9))
