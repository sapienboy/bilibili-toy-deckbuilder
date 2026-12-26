extends RefCounted
## One physical object, one crop. The inventory, route, shop and battle rack
## all sample the same plate. The last three cells are an umbrella, a clockwork
## bird and the case itself. They do not introduce additional gameplay ids.
const CASE=-1
const EXTRA={9:6,12:7,CASE:8}
const BOOKS=["keepsake0","keepsake1","keepsake2","keepsake3"]
const ROWS={"charms":[0,321,629,950,1254],"objects":[0,309,620,920,1278],
	"keepsake0":[0,311,619,921,1254],"keepsake1":[0,309,618,934,1254],
	"keepsake2":[0,305,620,918,1254],"keepsake3":[0,399,791,1254]}
const PLATE_EDGE=Color("955b32")
const IVORY=Color("f8d79c")
const BRASS=Color("cd9553")
const PROFILE=[Vector2(.12,0),Vector2(.88,0),Vector2(1,.12),Vector2(1,.88),
	Vector2(.88,1),Vector2(.12,1),Vector2(0,.88),Vector2(0,.12)]
var _atlas={}
var _rings={}

static func source(id:int)->Array:
	if id in EXTRA:return ["keepsake3",EXTRA[id],3]
	if id<16:return ["charms",id,4]
	if id<24:return ["objects",id-16,4]
	var page=floori((id-24)/16.)
	return [BOOKS[page],(id-24)%16,3 if page==3 else 4]

static func crop(sheet:String,tile:int,columns:int)->Rect2:
	var row=floori(tile/float(columns))
	var top=float(row)/columns
	var bottom=float(row+1)/columns
	if sheet in ROWS:
		var bounds=ROWS[sheet]
		top=float(bounds[row])/bounds.back()
		bottom=float(bounds[row+1])/bounds.back()
	var left=float(tile%columns)/columns
	var area=Rect2(left,top,1./columns,bottom-top)
	return area.grow(-.002)

func _plate(p,id:int)->Array:
	if not _atlas.has(id):
		var page=source(id)
		_atlas[id]=[page[0],crop(page[0],page[1],page[2])]
	var item=_atlas[id]
	return [p._tex(item[0]),item[1]]

func _corners(box:Rect2)->PackedVector2Array:
	var points=PackedVector2Array()
	for v in PROFILE:points.append(box.position+v*box.size)
	return points

func square(p,r:Rect2,id:int)->bool:
	var plate=_plate(p,id)
	if plate.is_empty() or plate[0]==null:return false
	var side=minf(r.size.x,r.size.y)
	var rect=Rect2(r.get_center()-Vector2.ONE*side*.5,Vector2.ONE*side)
	var stroke=clampf(side*.024,.95,2.25)
	p.poly(_corners(rect),PLATE_EDGE)
	var field=_corners(rect.grow(-stroke))
	p.draw_polygon(field,PackedColorArray([Color.WHITE]),_corners(plate[1]),plate[0])
	var rim=_corners(rect.grow(-stroke*.42))
	for i in [7,0,1,4]:
		p.line(rim[i],rim[(i+1)%8],IVORY if i in [7,0] else BRASS,stroke*.86)
	if side>68:
		for i in [0,2,4,6]:p.dot(rim[i],stroke*.82,IVORY)
	return true

func round_plate(p,c:Vector2,radius:float,id:int)->bool:
	var plate=_plate(p,id)
	if plate.is_empty() or plate[0]==null:return false
	if not _rings.has(id):
		var area=plate[1]
		var circle=PackedVector2Array()
		var uv=PackedVector2Array()
		for i in 72:
			var direction=Vector2.from_angle(i*TAU/72)
			circle.append(direction)
			uv.append(area.get_center()+direction*area.size*.5)
		_rings[id]=[circle,uv]
	var points=Transform2D(0,Vector2.ONE*radius,0,c)*_rings[id][0]
	p.draw_polygon(points,PackedColorArray([Color.WHITE]),_rings[id][1],plate[0])
	return true
