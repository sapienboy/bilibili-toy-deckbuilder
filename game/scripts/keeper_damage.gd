extends RefCounted
## The original drawing is never modified. Remove only the lost pieces from
## its UV hull; intact texels keep their original positions and proportions.
## The exposed lining is behind that hull. The splintered rim lies in front.
const Theatre=preload("res://scripts/broken_masks.gd")
const Clocks=preload("res://scripts/broken_clocks.gd")
const Shell=preload("res://scripts/broken_shell.gd")
const Sails=preload("res://scripts/broken_sails.gd")
const Whale=preload("res://scripts/broken_whale.gd")
const Inset=preload("res://scripts/keeper_insets.gd")
const SUBJECTS=[11,12,13,14,15]
# First launch, second launch. A zero is the permanent beak or mouth.
const SOCKETS={11:[2,1],12:[0,1],13:[1,2],14:[1,2],15:[0,1]}
static var _last_key=-1
# Canvas commands retain texture RIDs, not the ImageTexture objects. During
# a reveal both costumes can be on the same canvas before either is flushed.
static var _prints={}
static var _draw_frame=-1

static func mask(s:Dictionary)->int:
	if int(s.get("enemy",-1)) not in SUBJECTS:return 0
	var parts=s.get("targets",[])
	if parts.size()<3:return 0
	var result=0
	for i in [1,2]:
		if not parts[i].get("alive",true):result|=1<<(i-1)
	return result

static func attached(bits:int,part:int)->bool:
	return part==0 or (bits&(1<<(part-1)))==0

static func pose(frame:Dictionary,s:Dictionary):
	var bits=mask(s)
	frame.broken=bits
	if not bits:return
	# The damage survives a change of costume. Keep the unbroken socket
	# moving with the pose. If both are missing use the centre of the body.
	var sockets=SOCKETS[int(s.enemy)]
	var first=attached(bits,sockets[0])
	var second=attached(bits,sockets[1])
	if not first:frame.fire=frame.alt if second else frame.body
	if not second:frame.alt=frame.fire if first else frame.body

static func _box(x0:float,y0:float,x1:float,y1:float)->PackedVector2Array:
	return PackedVector2Array([Vector2(x0,y0),Vector2(x1,y0),Vector2(x1,y1),Vector2(x0,y1)])

static func _carve(subject:PackedVector2Array,cut:PackedVector2Array)->Array:
	var pieces=Geometry2D.clip_polygons(subject,cut)
	var inner=false
	for piece in pieces:
		if Geometry2D.is_polygon_clockwise(piece):inner=true
	if not inner:return pieces
	# A single Godot polygon cannot contain a hole. Split across the missing
	# piece so both visible halves have only an outer contour.
	var bounds=Rect2(cut[0],Vector2.ZERO)
	for v in cut:bounds=bounds.expand(v)
	var middle=bounds.get_center().y
	var out=[]
	for rect in [_box(-4,-4,304,middle),_box(-4,middle,304,304)]:
		for portion in Geometry2D.intersect_polygons(subject,rect):
			for rest in Geometry2D.clip_polygons(portion,cut):
				if not Geometry2D.is_polygon_clockwise(rest):out.append(rest)
	return out

static func _texture(svg:String,window:Rect2)->Texture2D:
	if svg.is_empty():return null
	var header='<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="%s %s %s %s" stroke-linecap="round" stroke-linejoin="round">'%[
		window.size.x,window.size.y,window.position.x,window.position.y,window.size.x,window.size.y]
	var img=Image.new()
	if img.load_svg_from_string(header+svg+"</svg>",3.)!=OK:return null
	img.fix_alpha_edges()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _make(id:int,phase:int,bits:int,hull:PackedVector2Array,uv:Transform2D)->Dictionary:
	var recipe={}
	match id:
		11:recipe=Shell.compose(phase,bits)
		12:recipe=Sails.compose(phase,bits)
		13:recipe=Theatre.compose(phase,bits)
		14:recipe=Clocks.compose(phase,bits)
		15:recipe=Whale.compose(phase,bits)
	if recipe.is_empty():return {}
	Inset.fit(recipe,id,phase,bits)
	var retained=[hull]
	for cut in recipe.cuts:
		var next=[]
		for poly in retained:next.append_array(_carve(poly,cut))
		retained=next
	var planes=[]
	for poly in retained:
		if poly.size()<3 or Geometry2D.triangulate_polygon(poly).is_empty():continue
		planes.append([poly,uv*poly])
	var window=recipe.window
	var under=[]
	var fit=Transform2D(0.,Vector2.ONE/window.size,0.,-window.position/window.size)
	for cut in recipe.cuts:
		under.append([cut,fit*cut])
	var swatches=recipe.get("swatches",[])
	# A detached object can uncover a hidden layer of skin, cloth or sail.
	# Take a translated patch from this same painting with no new texture.
	for patch in recipe.get("lining",[]):
		var moved=Transform2D(0.,patch[1])
		swatches.append([patch[0],uv*moved*patch[0],patch[2]])
	var glaze=[]
	for patch in recipe.get("glaze",[]):
		var moved=Transform2D(0.,patch[1])
		glaze.append([patch[0],uv*moved*patch[0],patch[2]])
	return {"planes":planes,"under":under,"swatches":swatches,"glaze":glaze,"window":window,"back":_texture(recipe.get("back",""),window),
		"front":_texture(recipe.get("front",""),window)}

static func paint(p,painter,r:Rect2,id:int,phase:int,bits:int,tex:Texture2D,
		hull:PackedVector2Array,uv:Transform2D)->bool:
	var key=id*100+phase*10+bits
	var frame=Engine.get_frames_drawn()
	if _draw_frame!=frame:
		for old in _prints.keys():
			if _prints[old].frame<frame-1:_prints.erase(old)
		_draw_frame=frame
	if not _prints.has(key):_prints[key]={"frame":frame,"plate":_make(id,phase,bits,hull,uv)}
	_prints[key].frame=frame
	_last_key=key
	var _stamp=_prints[key].plate
	if _stamp.is_empty() or _stamp.planes.is_empty():return false
	var at=Transform2D(0.,r.size/300.,0.,r.position)
	var window=Rect2(at*_stamp.window.position,_stamp.window.size*r.size/300.)
	if _stamp.back!=null:
		for under in _stamp.under:
			p.draw_polygon(at*under[0],PackedColorArray([Color.WHITE]),under[1],_stamp.back)
	for panel in _stamp.swatches:
		p.draw_polygon(at*panel[0],PackedColorArray([panel[2]]),panel[1],tex)
	for plane in _stamp.planes:
		painter.draw_polygon(at*plane[0],PackedColorArray([Color.WHITE]),plane[1],tex)
	if painter.has_method("finish_ink"):painter.finish_ink()
	if _stamp.front!=null:p.draw_texture_rect(_stamp.front,window,false)
	for pigment in _stamp.glaze:
		p.draw_polygon(at*pigment[0],PackedColorArray([pigment[2]]),pigment[1],tex)
	return true
