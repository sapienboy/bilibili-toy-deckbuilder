extends RefCounted
## One physical object, one crop. The inventory, route, shop and battle rack
## all sample the same plate. The last three cells are an umbrella, a clockwork
## bird and the case itself. They do not introduce additional gameplay ids.
const CASE=-1
const Gifts=preload("res://scripts/keeper_gifts.gd")
const Ports=preload("res://scripts/foundation.gd").KEEPER_ORDER
const EXTRA={9:6,12:7,CASE:8}
const BOOKS=["keepsake0","keepsake1","keepsake2","keepsake3"]
const ROWS={"charms":[0,321,629,950,1254],"objects":[0,309,620,920,1278],
	"gifts0":[0,252,500,750,1024],"gifts1":[0,254,499,742,1024],
	"gifts2":[0,255,504,757,1024],"gifts3":[0,253,506,765,1024],
	"gifts4":[0,251,509,766,1024],"gifts5":[0,251,499,736,1024],
	"gifts6":[0,255,505,772,1024],"gifts7":[0,256,506,764,1024],
	"gifts8":[0,249,500,747,1024],
	"keepsake0":[0,311,619,921,1254],"keepsake1":[0,309,618,934,1254],
	"keepsake2":[0,305,620,918,1254],"keepsake3":[0,399,791,1254]}
# Percentage of one square that fits the round clasp. Long pieces need
# the most clearance. The archive, rack and open-case crop stay full-sized.
const CLEARANCE=[
	82,100,93,86,88,88,90,85,77,97,83,90,
	87,87,100,99,99,94,100,100,100,97,100,100,
	88,96,87,100,84,91,86,100,100,80,100,85,
	85,100,95,88,100,84,81,77,84,83,100,100,
	78,81,85,95,86,89,91,93,95,100,92,92,
	98,100,89,95,100,100,100,79,88,90,89,100,
	86,100,93,98,84,88,82,93,100,82,89,89,
	79,94,100,100,83,95,84,100,100,92,90,96,
	90,87,100,96,93,82,100,96,92,95,100,98,
]
const PLATE_EDGE=Color("955b32")
const IVORY=Color("f8d79c")
const BRASS=Color("cd9553")
const PROFILE=[Vector2(.12,0),Vector2(.88,0),Vector2(1,.12),Vector2(1,.88),
	Vector2(.88,1),Vector2(.12,1),Vector2(0,.88),Vector2(0,.12)]
var _atlas={}
var _rings={}

static func source(id:int)->Array:
	if id in range(186,190):return ["waymarks",id-186+8,4]
	if Gifts.valid(id):
		var tile=id-Gifts.BASE
		return ["gifts%d"%floori(tile/12.),tile%12,3]
	if id in EXTRA:return ["keepsake3",EXTRA[id],3]
	if id<16:return ["charms",id,4]
	if id<24:return ["objects",id-16,4]
	var page=floori((id-24)/16.)
	return [BOOKS[page],(id-24)%16,3 if page==3 else 4]

static func crop(sheet:String,tile:int,columns:int)->Rect2:
	var row=floori(tile/float(columns))
	var rows=3 if sheet=="waymarks" else (4 if sheet.begins_with("gifts") else columns)
	var top=float(row)/rows
	var bottom=float(row+1)/rows
	if sheet in ROWS:
		var bounds=ROWS[sheet]
		top=float(bounds[row])/bounds.back()
		bottom=float(bounds[row+1])/bounds.back()
	var left=float(tile%columns)/columns
	var area=Rect2(left,top,1./columns,bottom-top)
	return area.grow(-.002)

func afterword(p,r:Rect2,boss:int)->bool:
	var i=Ports.find(boss)
	if i<0 or not r.has_area():return false
	var page="lastport%d"%floori(i/3.)
	var tex=p._tex(page)
	if tex==null:return false
	var size=tex.get_size()
	var cell=Vector2(size.x/3.,size.y)
	var src=Rect2(Vector2(cell.x*(i%3),0.),cell).grow(-3.)
	var fit=minf(src.size.x/r.size.x,src.size.y/r.size.y)
	src=Rect2(src.get_center()-r.size*fit*.5,r.size*fit)
	p.draw_texture_rect_region(tex,r,src)
	return true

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
	var held=Gifts.valid(id)
	var field=_corners(rect.grow(-stroke*(1.68 if held else 1.)))
	if held:p.poly(_corners(rect.grow(-stroke*.58)),Color("137564"))
	p.draw_polygon(field,PackedColorArray([Color.WHITE]),_corners(plate[1]),plate[0])
	var rim=_corners(rect.grow(-stroke*.42))
	for i in [7,0,1,4]:
		p.line(rim[i],rim[(i+1)%8],IVORY if i in [7,0] else BRASS,stroke*.86)
	if held:
		var mark=Vector2(rect.get_center().x,rect.end.y-1.8*stroke)
		p.diamond(mark,stroke*3.2,Color("1f372c"))
		p.diamond(mark,stroke*2.24,Color("fad17e"))
		p.diamond(mark,stroke*1.37,Color("5cf2be"))
	if side>68:
		for i in [0,2,4,6]:p.dot(rim[i],stroke*.82,IVORY)
	return true

func round_plate(p,c:Vector2,radius:float,id:int)->bool:
	var plate=_plate(p,id)
	if plate.is_empty() or plate[0]==null:return false
	var inset=CLEARANCE[id-Gifts.BASE]*.01 if Gifts.valid(id) else (.86 if id in range(186,190) else 1.)
	if inset<1.:p.dot(c,radius,Color("02091b"))
	if not _rings.has(id):
		var area=plate[1]
		var circle=PackedVector2Array()
		var uv=PackedVector2Array()
		for i in 72:
			var direction=Vector2.from_angle(i*TAU/72)
			var edge=direction*minf(1.,inset/maxf(absf(direction.x),absf(direction.y)))
			circle.append(edge)
			uv.append(area.get_center()+edge*area.size*(.5/inset))
		_rings[id]=[circle,uv]
	var points=Transform2D(0,Vector2.ONE*radius,0,c)*_rings[id][0]
	p.draw_polygon(points,PackedColorArray([Color.WHITE]),_rings[id][1],plate[0])
	return true
