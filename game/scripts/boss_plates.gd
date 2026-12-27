extends RefCounted
## The cut-in, field and archive share one pose. The first five seas use
## 2x2 atlases. The last sea has four independent, unwarped illustrations.
## Texture lifetime belongs to canvas._tex, never to the pose.
const SEAL=112
const IMPRESSIONS=["dayseal","dayseal2","dayseal3"]
# Sockets are the paw on the paper, the ink-stained claw and the mouth.
const SEAL_MARKS=[
	[Vector2(50,194),Vector2(145,139),Vector2(140,208),Vector2(66,127)],
	[Vector2(40,124),Vector2(151,121),Vector2(40,124),Vector2(93,51)],
	[Vector2(35,35),Vector2(105,121),Vector2(35,35),Vector2(65,21)]
]
const ORIGINAL=11
const VARIANT=100
const CLOCK=14
const DRAGON_KEYS=["drake16","drake110","drake111","drake16b"]
const DragonParts=preload("res://scripts/dragon_parts.gd")
const Wear=preload("res://scripts/keeper_damage.gd")
const DRAGON_MARKS={
	"drake16":[Vector2(47,85),Vector2(175,128),Vector2(53,122),Vector2(58,67),Vector2(167,80),Vector2(49,135)],
	"drake16b":[Vector2(44,80),Vector2(170,126),Vector2(53,119),Vector2(53,60),Vector2(180,78),Vector2(48,130)],
	"drake110":[Vector2(39,103),Vector2(132,103),Vector2(122,129),Vector2(41,89)],
	"drake111":[Vector2(46,82),Vector2(148,135),Vector2(111,207),Vector2(55,63)],
}

# The leaders attach to the bronze fittings so that they leave the paint
# around the eyes clear. Selection covers the entire carved face instead.
const MASK_BOUNDS={
	1:[Rect2(39,146,75,80),Rect2(134,148,83,81)],
	2:[Rect2(1,150,76,85),Rect2(132,148,85,84)]
}
static var _ready_sheets={}
static var _warned={}

# Outer margins in a 600-unit proof. Some weapons and feathers cross the
# nominal seam. Neither the source art nor the sampled texels are warped.
const FRAMES={
	0:[Rect2(0,0,293,300),Rect2(293,0,307,300),Rect2(0,300,291,300),Rect2(290,300,310,300)],
	1:[Rect2(0,0,299,292),Rect2(299,0,301,293),Rect2(0,295,303,305),Rect2(292,293,308,307)],
	2:[Rect2(0,0,300,291),Rect2(300,0,300,290),Rect2(0,293,300,307),Rect2(283,290,317,310)],
	3:[Rect2(0,0,300,272),Rect2(309,0,285,286),Rect2(0,275,300,305),Rect2(261,228,339,340)],
	4:[Rect2(0,0,296,300),Rect2(297,0,303,300),Rect2(0,300,298,300),Rect2(299,300,301,300)],
}

# On a 300-unit proof: launch, torso, secondary launch, eye, then the
# two mechanisms in Formation order. 2000+id is the original's reveal.
const MARKS={
	11:[Vector2(139,252),Vector2(148,144),Vector2(90,233),Vector2(101,143),Vector2(110,225),Vector2(176,245)],
	100:[Vector2(27,204),Vector2(161,149),Vector2(54,180),Vector2(126,156)],
	101:[Vector2(91,172),Vector2(150,100),Vector2(116,193),Vector2(104,75)],
	2011:[Vector2(73,236),Vector2(162,158),Vector2(18,172),Vector2(105,122),Vector2(20,170),Vector2(147,227)],
	12:[Vector2(20,160),Vector2(114,182),Vector2(164,124),Vector2(35,156),Vector2(188,102),Vector2(49,123)],
	102:[Vector2(10,162),Vector2(83,178),Vector2(145,130),Vector2(29,150)],
	103:[Vector2(16,166),Vector2(68,174),Vector2(136,141),Vector2(29,160)],
	2012:[Vector2(39,146),Vector2(124,164),Vector2(173,97),Vector2(58,139),Vector2(202,84),Vector2(63,124)],
	13:[Vector2(60,201),Vector2(123,110),Vector2(186,200),Vector2(105,71),Vector2(82,161),Vector2(195,216)],
	104:[Vector2(49,161),Vector2(143,117),Vector2(169,163),Vector2(59,141)],
	105:[Vector2(22,122),Vector2(136,91),Vector2(148,114),Vector2(80,76)],
	2013:[Vector2(22,201),Vector2(104,107),Vector2(179,200),Vector2(77,64),Vector2(46,161),Vector2(193,213)],
	106:[Vector2(42,91),Vector2(124,199),Vector2(150,120),Vector2(68,69)],
	107:[Vector2(67,105),Vector2(128,146),Vector2(32,154),Vector2(113,59)],
	2014:[Vector2(39,234),Vector2(151,154),Vector2(187,110),Vector2(126,129),Vector2(39,234),Vector2(192,71)],
	15:[Vector2(27,165),Vector2(133,139),Vector2(44,164),Vector2(100,139),Vector2(44,164),Vector2(142,182)],
	108:[Vector2(19,144),Vector2(152,142),Vector2(124,187),Vector2(79,138)],
	109:[Vector2(16,111),Vector2(129,160),Vector2(64,100),Vector2(76,125)],
	2015:[Vector2(54,122),Vector2(182,125),Vector2(147,145),Vector2(91,92),Vector2(147,145),Vector2(99,156)],
}

static func marks(id:int,phase:int)->Array:
	if not available(id,phase):return []
	if id==SEAL:return SEAL_MARKS[clampi(phase,1,3)-1]
	if single(id,phase):return DRAGON_MARKS.get(key(id,phase),[])
	return MARKS.get(2000+id if phase>1 and id<VARIANT else id,[])

static func mechanisms(id:int,phase:int)->Array:
	var guides=marks(id,phase)
	if guides.size()<6:return []
	return [guides[4]/300.,guides[5]/300.]

static func pearl_offset(t:float,motion:bool)->Vector2:
	return DragonParts.pearl_offset(t,motion)

static func sea(id:int)->int:
	if id==SEAL:return 6
	if id>=ORIGINAL and id<ORIGINAL+6:return id-ORIGINAL
	if id>=VARIANT and id<VARIANT+12:return floori((id-VARIANT)*.5)
	return -1

static func slot(id:int,phase:int=1)->int:
	if id==SEAL:return 0
	if sea(id)<0:return -1
	if id>=VARIANT:return 1+(id-VARIANT)%2
	if phase>1:return 3
	# The copper clock is the original illustration on rivals, top right.
	return -1 if id==CLOCK else 0

static func _exists(name:String)->bool:
	if not _ready_sheets.has(name):
		_ready_sheets[name]=ResourceLoader.exists("res://assets/art/"+name+".webp")
	return _ready_sheets[name]

static func key(id:int,phase:int=1)->String:
	if id==SEAL:return IMPRESSIONS[clampi(phase,1,3)-1]
	var region=sea(id)
	var index=slot(id,phase)
	if index<0:return ""
	if region==5:return DRAGON_KEYS[index]
	return "head%d"%region

static func single(id:int,phase:int=1)->bool:
	return sea(id)==5 and _exists(DRAGON_KEYS[slot(id,phase)])

static func available(id:int,phase:int=1)->bool:
	var name=key(id,phase)
	return name!="" and _exists(name)

static func square(r:Rect2)->Rect2:
	var dim=Vector2.ONE*minf(r.size.x,r.size.y)
	return Rect2(r.get_center()-dim*.5,dim)

# The painter may tint and rim-light the body. The original CanvasItem
# supplies the current rigid transform, and shades the loose pieces once.
static func dragon(p,painter,r:Rect2,id:int,phase:int,s:Dictionary,pulse:float)->bool:
	if not single(id,phase):return false
	var guide=marks(id,phase)
	if id==16:DragonParts.under(p,square(r),phase,guide,s,pulse)
	if not paint(painter,r,id,phase):return false
	if painter.has_method("finish_ink"):painter.finish_ink()
	if id==16:DragonParts.over(p,square(r),phase,guide,s)
	return true

static func damaged(p,painter,r:Rect2,id:int,phase:int,s:Dictionary)->bool:
	var bits=Wear.mask(s)
	if not bits:return false
	if id==CLOCK and phase<=1:
		# Preserve the original brass automaton, including its hand-traced
		# silhouette in the rivals sheet. Its first form has no head3 slot.
		var rivals=painter._tex("rivals")
		if not rivals:return false
		var classic=p.FIGURES[12]
		var bounds=Rect2(Vector2(classic[0],classic[1]),Vector2.ZERO)
		var points=PackedVector2Array()
		for j in range(0,classic.size(),2):
			var vertex=Vector2(classic[j],classic[j+1])
			bounds=bounds.expand(vertex)
			points.append(vertex)
		var scale=maxf(bounds.size.x,bounds.size.y)/300.
		var corner=bounds.get_center()-Vector2.ONE*150.*scale
		var normalize=Transform2D(0.,Vector2.ONE/scale,0.,-corner/scale)
		var texcoords=Transform2D(0.,Vector2.ONE*scale/rivals.get_size(),0.,corner/rivals.get_size())
		return Wear.paint(p,painter,square(r),id,phase,bits,rivals,normalize*points,texcoords)
	if not available(id,phase):return false
	var tex=painter._tex(key(id,phase))
	if not tex:return false
	var region=sea(id)
	var index=slot(id,phase)
	var page=FRAMES[region][index]
	var span=maxf(page.size.x,page.size.y)
	var path=CONTOURS.get(region,{}).get(index,[page.position,
		Vector2(page.end.x,page.position.y),page.end,Vector2(page.position.x,page.end.y)])
	var hull=PackedVector2Array()
	for pt in path:hull.append(Vector2(150,150)+(pt-page.get_center())*(300./span))
	var uv=Transform2D(0.,Vector2.ONE*(span/180000.),0.,(page.get_center()-Vector2.ONE*span*.5)/600.)
	return Wear.paint(p,painter,square(r),id,phase,bits,tex,hull,uv)

static func crop(size:Vector2,index:int,region:int=-1)->Rect2:
	if region in [5,6]:return Rect2(Vector2.ZERO,size)
	if region in FRAMES:
		var area=FRAMES[region][index]
		return Rect2(area.position*size/600.,area.size*size/600.)
	var cell=size*.5
	return Rect2(Vector2(index%2,floori(index*.5))*cell,cell).grow(-1.)

# The pinions interlock across the middle seam. In the theatre the bronze
# red mask and its tassel reach under the neighbouring lunar wing.
const CONTOURS={
	1:{
		2:[Vector2(0,295),Vector2(303,295),Vector2(303,335),Vector2(292,346),Vector2(292,600),Vector2(0,600)],
		3:[Vector2(305,293),Vector2(600,293),Vector2(600,600),Vector2(292,600),Vector2(292,345),Vector2(305,332)]},
	2:{
		2:[Vector2(0,293),Vector2(300,293),Vector2(300,350),Vector2(280,370),Vector2(280,600),Vector2(0,600)],
		3:[Vector2(303,290),Vector2(600,290),Vector2(600,600),Vector2(283,600),Vector2(283,370),Vector2(303,350)]},
	3:{
		1:[Vector2(309,0),Vector2(594,0),Vector2(594,263),Vector2(477,263),Vector2(472,285),Vector2(309,285)],
		2:[Vector2(0,275),Vector2(300,275),Vector2(300,406),Vector2(272,443),Vector2(263,473),Vector2(258,502),Vector2(258,580),Vector2(0,580)],
		3:[Vector2(302,289),Vector2(473,289),Vector2(478,264),Vector2(600,264),Vector2(600,568),Vector2(261,568),Vector2(261,489),Vector2(279,446),Vector2(293,417),Vector2(302,404)]}
}

static func _contour(p,box:Rect2,tex:Texture2D,region:int,index:int,tint:Color):
	var raw=FRAMES[region][index]
	var path=CONTOURS[region][index]
	var points=PackedVector2Array()
	var uv=PackedVector2Array()
	for v in path:
		points.append(box.position+(v-raw.position)*box.size/raw.size)
		uv.append(v/600.)
	p.draw_polygon(points,PackedColorArray([tint]),uv,tex)

static func paint(p,r:Rect2,id:int,phase:int=1,tint:Color=Color.WHITE)->bool:
	var index=slot(id,phase)
	if index<0 or not p.has_method("_tex") or not p.has_method("draw_texture_rect_region"):return false
	if not r.has_area():return false
	var name=key(id,phase)
	var tex=p._tex(name) if available(id,phase) else null
	if tex==null:
		if not _warned.has(name):
			_warned[name]=true
			push_warning("Missing keeper drawing %s.webp. Using the original drawing."%name)
		return false
	var independent=single(id,phase)
	if independent:r=square(r)
	var source=crop(tex.get_size(),index,sea(id))
	if id==SEAL and phase>1:tint*=Color("ecf5ff") if phase==2 else Color("fff3ed")
	var span=source.size*minf(r.size.x/source.size.x,r.size.y/source.size.y)
	var box=Rect2(r.get_center()-span*.5,span)
	if sea(id) in CONTOURS and index in CONTOURS[sea(id)] and p.has_method("draw_polygon"):
		_contour(p,box,tex,sea(id),index,tint)
	else:p.draw_texture_rect_region(tex,box,source,tint)
	return true
