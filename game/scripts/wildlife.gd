extends RefCounted
## Cut the 31 visitors on the drawn gutters, preserving scrolls, tassels,
## fins and whiskers. Coordinates refer to the 1254px production plates.
const MENAGERIE=preload("res://scripts/menagerie.gd")
const CUTS={
	"outskirts":[
		[10,15,399,387],[412,35,811,400],[820,16,1253,401],
		[6,406,394,789],[398,454,835,775],[841,418,1250,783],
		[22,792,410,1225],[418,789,816,1254],[817,796,1252,1220]
	],
	"embers":[
		[4,67,620,525],[636,32,1254,570],[12,627,615,1214],[625,614,1254,1242]
	],
	"wardens":[
		[0,0,423,393],[426,38,836,393],[837,25,1254,396],
		[0,413,422,808],[425,424,833,810],[835,409,1254,812],
		[0,820,423,1254],[430,817,824,1254],[825,821,1254,1254]
	],
	"depths":[
		[4,22,414,410],[414,10,843,410],[842,20,1254,392],
		[0,416,411,783],[412,413,818,818],[819,418,1254,799],
		[0,785,414,1245],[415,825,841,1247],[832,800,1254,1230]
	]
}

# The swordsman's blade sits to the right of the lantern's left streamer.
# Keep the original layout rectangles for all animation pivots and follow
# the channel between the two silhouettes with complementary UV outlines.
const GUTTERS={
	46:[415,825,828,825,828,1129,841,1150,841,1247,415,1247],
	47:[832,800,1088,800,1097,806,1254,806,1254,1230,854,1230,854,1102,832,1062]
}
var _meshes={}

func paint(p,r:Rect2,id:int):
	if r.size.x<1 or r.size.y<1:return
	var plate="outskirts" if id<26 else ("embers" if id<30 else ("wardens" if id<39 else "depths"))
	var start={"outskirts":17,"embers":26,"wardens":30,"depths":39}[plate]
	var img=p._tex(plate)
	if img==null:
		p.base_enemy_art(r,MENAGERIE.base(id))
		return
	var cut=CUTS[plate][id-start]
	var ratio=img.get_size()/1254.0
	var bounds=Rect2(Vector2(cut[0],cut[1])*ratio,Vector2(cut[2]-cut[0],cut[3]-cut[1])*ratio)
	var factor=minf(r.size.x/bounds.size.x,r.size.y/bounds.size.y)
	if GUTTERS.has(id):
		if not _meshes.has(id):
			var points=PackedVector2Array()
			var uv=PackedVector2Array()
			var outline=GUTTERS[id]
			for i in range(0,outline.size(),2):
				var point=Vector2(outline[i],outline[i+1])*ratio
				points.append(point-bounds.get_center())
				uv.append(point/img.get_size())
			_meshes[id]=[points,uv]
		var tr=Transform2D(0,Vector2.ONE*factor,0,r.get_center())
		var mesh=_meshes[id]
		p.draw_polygon(tr*mesh[0],PackedColorArray([Color.WHITE]),mesh[1],img)
		return
	var extent=bounds.size*factor
	p.draw_texture_rect_region(img,Rect2(r.get_center()-extent*.5,extent),bounds,Color.WHITE,false,true)
