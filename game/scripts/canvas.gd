extends Control

# One virtual canvas shared by the layout, hit tests and visual effects.
const IVORY = Color("fff1ce")
const GOLD = Color("f6c574")
const MUTED = Color("b4c9d6")
const INK = Color("08162b")
const PANEL = Color("0d2239ed")
const EDGE = Color("547080a6")
const JADE = Color("83e0c4")
const RED = Color("ff9676")
const Foundation=preload("res://scripts/foundation.gd")
const ThreadCards=preload("res://scripts/thread_cards.gd")
const ACCENTS=Foundation.ACCENTS
const SUITS=Foundation.SUITS
const RANKS=Foundation.RARITIES
const RANK_COLOR = [Color("d6d2bc"),Color("d4e5dd"),Color("78c5ff"),Color("d8a6ff"),Color("ffcd6a")]
const FONT_PATH="res://assets/fonts/TideKai.ttf"
const PRINT_PATH="res://assets/fonts/TideSerif.ttf"
const BRUSH_PATH="res://assets/fonts/TideBrush.ttf"
const TITLE_PATH="res://assets/fonts/TideTitle.ttf"
var font: Font
var brush_font:Font
var title_font:Font
var strong_font:Font
var print_type=false
var paper_noise
var w: float = 1600.0
var h: float = 900.0
# Historical drawing branches are unreachable in the shipping layout.
const portrait=false
var t: float = 0
var zoom: float = 1
var pocket=false
var ink_run=Callable()
var ink_plane=Transform2D.IDENTITY
var _small_metrics={}
var offset = Vector2.ZERO
var mouse = Vector2(-999,-999)
var hits = []
var textures = {}
var _atlases=[]
var _pinned=[]
var _gradients = {}
var _measure = {}
var _boxes = {}
var _wraps = {}
var _stars = []
var _help_layer = false
var _motion = true
var guardians=preload("res://scripts/guardians.gd").new()
var seascapes=preload("res://scripts/seascapes.gd").new()
var engravings=preload("res://scripts/engravings.gd").new()

func init_canvas():
	set_typeface(print_type)
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var rng = RandomNumberGenerator.new()
	rng.seed = 1407
	for i in 64:
		_stars.append(Vector4(rng.randf(),rng.randf(),rng.randf_range(0.8,3.1),rng.randf_range(0.7,2.6)))

func set_typeface(printed:bool):
	print_type=printed
	font=load(PRINT_PATH if printed else FONT_PATH)
	var dark=FontVariation.new()
	dark.base_font=font
	dark.variation_embolden=.28 if not printed else .16
	strong_font=dark
	var headings=FontVariation.new()
	headings.base_font=load(BRUSH_PATH)
	headings.fallbacks=[font]
	brush_font=strong_font if printed else headings
	title_font=load(TITLE_PATH)
	_measure.clear()
	_wraps.clear()
	queue_redraw()

func _touch_host()->bool:
	return OS.has_feature("mobile") or (OS.has_feature("web") and (OS.has_feature("web_android") or OS.has_feature("web_ios") or DisplayServer.is_touchscreen_available()))

func begin_canvas():
	hits.clear()
	# Only release plates that were not visible together in a single frame.
	# The folio and QA sheets can span several illustration books.
	while _atlases.size()>maxi(Foundation.ATLAS_CAP,_pinned.size()):
		textures.erase(_atlases.pop_front())
	_pinned.clear()
	_help_layer = false
	if size.x < 1 or size.y < 1: return
	w=Foundation.TABLE.x
	h=Foundation.TABLE.y
	zoom = minf(size.x/w, size.y/h)
	offset = (size - Vector2(w,h) * zoom) / 2
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO,size),Color("061122"))
	pocket=zoom<.68 or (_touch_host() and size.x>1.78*size.y)
	set_print_transform(offset,0,Vector2.ONE*zoom)
	mouse = (get_local_mouse_position()-offset)/zoom

func hit(r:Rect2, action:String, arg:int=-1, enabled:bool=true):
	if enabled: hits.append([r,action,arg])
func hover(r:Rect2) -> bool:
	return r.has_point(mouse) and not _help_layer
func at(point:Vector2):
	var pos = (point-offset)/maxf(0.001,zoom)
	for i in range(hits.size()-1,-1,-1):
		if hits[i][0].has_point(pos): return hits[i]
	return []

func dot(at_point:Vector2,radius:float,col:Color):
	if radius>0: draw_circle(at_point,radius,col,true,-1,true)

func brush(r:Rect2,text:String,fs:float,color:Color,align:int=1):
	if text=="" or r.size.x<1:return
	# Use running script only on the four title characters and the large
	# courier signatures. The narrow cursive numbers never carry game data.
	var face=brush_font
	if fs>=135 and text in ["鲸","落","邮","局","鲸落邮局"]:face=title_font
	elif fs>=60 and not print_type and text in Foundation.HEROES:face=title_font
	_typeset(face,r,text,fs,color,align)

func set_print_transform(at_point:Vector2,angle:float,factor:Vector2):
	ink_plane=Transform2D(angle,factor,0.,at_point)
	draw_set_transform_matrix(ink_plane)

# A small display needs native glyphs. Drawing the desktop type at less
# than half its intended size drops entire strokes from complex characters.
func _device_line(face:Font,r:Rect2,text:String,px:int,color:Color,align:int):
	var extent=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var origin=r.position.x+(r.size.x-extent)*align*.5
	var baseline=r.get_center().y+(face.get_ascent(px)-face.get_descent(px))*.5
	draw_set_transform(Vector2.ZERO)
	var pt=Vector2(roundf(origin),roundf(baseline))
	if ink_run.is_valid():ink_run.call(self,face,pt,text,px,color)
	else:draw_string(face,pt,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)
	draw_set_transform_matrix(ink_plane)

func _physical_line(face:Font,r:Rect2,text:String,fs:float,color:Color,align:int)->bool:
	if not pocket or absf(ink_plane.x.y)>.0001 or r.size.y<=0:return false
	var actual=ink_plane*r
	var scale=ink_plane.x.x
	var nominal=fs*scale
	var px=maxi(1,roundi(minf(actual.size.y,maxf(nominal,minf(27.*scale,13.))))) if nominal<18. else roundi(nominal)
	if face==brush_font and px<18:face=font
	if face==strong_font and px<=12:face=font
	var key=[face.get_instance_id(),text,px,roundi(actual.size.x*10.)]
	if _small_metrics.has(key):px=_small_metrics[key]
	else:
		var measured=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		if measured>actual.size.x+.3:
			px=maxi(1,ceili(px*actual.size.x/measured))
			while px>1 and face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>actual.size.x+.35:px-=1
		if _small_metrics.size()>2800:_small_metrics.clear()
		_small_metrics[key]=px
	_device_line(face,actual,text,px,color,align)
	return true

func _typeset(face:Font,r:Rect2,text:String,fs:float,color:Color,align:int):
	if _physical_line(face,r,text,fs,color,align):return
	var f=maxi(1,roundi(fs))
	var extent=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,f).x
	if extent>r.size.x:
		f=maxi(1,floori(f*r.size.x/extent))
		extent=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,f).x
	var start=Vector2(r.position.x+(r.size.x-extent)*align*.5,r.get_center().y+(face.get_ascent(f)-face.get_descent(f))*.5)
	draw_string(face,start,text,HORIZONTAL_ALIGNMENT_LEFT,-1,f,color)

func paper(r:Rect2,variant:int=0):
	if paper_noise==null:
		var n=FastNoiseLite.new()
		n.seed=729
		n.frequency=.074
		n.fractal_octaves=4
		var im=n.get_image(384,384,true)
		paper_noise=ImageTexture.create_from_image(im)
	draw_rect(r,Color("f7e4b9"))
	draw_texture_rect(paper_noise,r,false,Color("e4ac6b25"))
	shade(r,Color("d4a35c1a"),Color("7b46131c"),true)
	var rgen=RandomNumberGenerator.new()
	rgen.seed=633+variant*181
	for i in 67:
		var pos=r.position+Vector2(rgen.randf_range(.06,.90),rgen.randf_range(.04,.96))*r.size
		var c=Color("914f191d") if i%2 else Color("fffcdd50")
		line(pos,pos+Vector2(rgen.randf_range(1,11),rgen.randf_range(-1.8,1.8)),c,1)
func line(a:Vector2,b:Vector2,col:Color,width:float=2.0):
	draw_line(a,b,col,width,true)
func poly(points:PackedVector2Array,col:Color):
	draw_colored_polygon(points,col)
func diamond(pt:Vector2,d:float,col:Color):
	poly(PackedVector2Array([pt+Vector2(0,-d),pt+Vector2(d,0),pt+Vector2(0,d),pt-Vector2(d,0)]),col)
func box(r:Rect2,fill:Color,stroke:Color=Color.TRANSPARENT,radius:float=12,border:float=2):
	if r.size.x <= 0 or r.size.y <= 0: return
	if stroke.a<=0 and radius<=0:
		draw_rect(r,fill)
		return
	var key = str(fill.to_rgba32())+"-"+str(stroke.to_rgba32())+"-"+str(int(radius))+"-"+str(int(border))
	if not _boxes.has(key):
		var b=StyleBoxFlat.new()
		b.bg_color=fill
		b.set_corner_radius_all(int(radius))
		b.set_border_width_all(int(border) if stroke.a>0 else 0)
		b.border_color=stroke
		b.anti_aliasing=true
		b.corner_detail=7
		if _boxes.size()>720: _boxes.clear()
		_boxes[key]=b
	draw_style_box(_boxes[key],r)
func shade(r:Rect2,from:Color,to:Color,horizontal=false):
	var key = str(from.to_rgba32())+":"+str(to.to_rgba32())+str(horizontal)
	if not _gradients.has(key):
		var g=GradientTexture2D.new()
		g.width=256 if horizontal else 4
		g.height=4 if horizontal else 256
		g.fill_from=Vector2.ZERO
		g.fill_to=Vector2.RIGHT if horizontal else Vector2.DOWN
		g.gradient=Gradient.new()
		g.gradient.colors=PackedColorArray([from,to])
		_gradients[key]=g
	draw_texture_rect(_gradients[key],r,false)

func _width(s:String,fs:int) -> float:
	var key=str(fs)+":"+s
	if not _measure.has(key):
		if _measure.size()>8000: _measure.clear()
		_measure[key]=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	return _measure[key]

func txt(r:Rect2,text:String,fs:float,color:Color,align:int=1,bold:bool=false):
	if text.is_empty() or r.size.x<=0 or r.size.y<=0: return
	if bold:
		# Single-line nameplates get a proper brush stroke. Ticket numbers,
		# narrow badges and running text keep an open, measured counter.
		var plate=not print_type and fs>=22. and text.length()<=8
		if plate:
			for mark in text:
				if mark.unicode_at(0)<128 and mark not in " +":
					plate=false
					break
		_typeset(brush_font if plate else strong_font,r,text,fs,color,align)
		return
	var f=maxi(1,roundi(fs))
	if _physical_line(font,r,text,fs,color,align):return
	var width = _width(text,f)
	if width>r.size.x:
		f=maxi(1,floori(f*r.size.x/width))
		width=_width(text,f)
	var x=r.position.x+(r.size.x-width)*align*.5
	var pt=Vector2(x,r.get_center().y+(font.get_ascent(f)-font.get_descent(f))*.5)
	if ink_run.is_valid():ink_run.call(self,font,pt,text,f,color)
	else:draw_string(font,pt,text,HORIZONTAL_ALIGNMENT_LEFT,-1,f,color)

const NO_LEAD="，。、？！…：；」』》）］】”’％%×"
const NO_TAIL="「『《（［【“‘×"

func _paragraph(raw:String,limit:float,fs:int)->Array:
	if raw.is_empty() or _width(raw,fs)<=limit:return [raw]
	# Chinese and numbers share a baseline, but they cannot break in the
	# same places. Prefer clauses and balance the final pair of lines.
	var n=raw.length()
	var cost=PackedFloat64Array()
	var next=PackedInt32Array()
	var advance=PackedFloat32Array()
	cost.resize(n+1)
	next.resize(n+1)
	for c in raw:advance.append(_width(c,fs))
	for start in range(n-1,-1,-1):
		var span=0.
		cost[start]=INF
		next[start]=start+1
		for j in range(start,n):
			span+=advance[j]
			if span>limit+.01 and j>start:break
			var left=raw[j]
			var right=raw[j+1] if j+1<n else ""
			var loss=100.+cost[j+1]
			if not right.is_empty():
				if left in NO_TAIL or right in NO_LEAD:loss+=300.
				if left in "0123456789" and right in "0123456789点费张轮格次伤盾攻血能墨锋铃羽筹舱枚折层烬棘戳段封/":loss+=260.
				if left in "+-/" and right in "0123456789":loss+=250.
				if left in "。？！；”」":loss-=6.
				elif left in "，、： ":loss-=3.6
			elif span<minf(limit*.33,fs*4.):loss+=24.
			var leftover=1.-span/maxf(limit,1.)
			loss+=leftover*leftover*(16. if j+1<n else 12.)
			if loss<cost[start]:
				cost[start]=loss
				next[start]=j+1
	var result=[]
	var at_char=0
	while at_char<n:
		result.append(raw.substr(at_char,next[at_char]-at_char).strip_edges())
		at_char=next[at_char]
	return result

func lines_for(text:String,limit:float,fs:int) -> Array:
	var key=str(fs)+"/"+str(roundi(limit))+"/"+text
	if _wraps.has(key): return _wraps[key]
	var rows=[]
	for para in text.split("\n"):
		rows.append_array(_paragraph(para,limit,fs))
	if _wraps.size()>900: _wraps.clear()
	_wraps[key]=rows
	return rows

func wrap(r:Rect2,text:String,fs:float,color:Color,align:int=0,bold:bool=false):
	if r.size.x<=0 or r.size.y<=0 or text.is_empty(): return
	var f=maxi(8,roundi(fs))
	var rows=lines_for(text,r.size.x,f)
	while f>10 and (rows.size()-1)*f*1.33+f>r.size.y+0.5:
		f-=1
		rows=lines_for(text,r.size.x,f)
	var lh=f*1.33
	var y=r.get_center().y-lh*rows.size()/2
	for row in rows:
		txt(Rect2(r.position.x,y,r.size.x,lh),row,f,color,align,bold)
		y+=lh

func btn(r:Rect2,label:String,action:String,arg:int=-1,primary:bool=false,enabled:bool=true):
	var focused=hover(r) and enabled
	var fill=(Color("ffe3a2") if focused else GOLD) if primary else (Color("1f4159") if focused else Color("0e253ce8"))
	var fg=INK if primary else (GOLD if focused else IVORY)
	if not enabled:
		fill=Color("152a3b")
		fg=Color("8799a4")
	box(r,fill,Color("ffe3ac") if primary and enabled or focused else EDGE,9,2)
	if primary and enabled and r.size.x>160:
		box(r.grow(-5),Color.TRANSPARENT,Color("593a235a"),6,1)
	txt(r.grow(-7),label,minf(30,r.size.y*.44),fg,1,primary and enabled)
	hit(r,action,arg,enabled)

func _tex(key:String):
	if key.ends_with("_story") or key in ["cinema","huaihua","belowstairs","knock","stillmorning","sundepth",ThreadCards.SHEET] or key.begins_with("dayseal") or key.begins_with("gifts") or key.begins_with("lastport") or key.begins_with("tale") or key.begins_with("boss") or key.begins_with("head") or key.begins_with("drake") or key.begins_with("keepsake"):
		_atlases.erase(key)
		_atlases.append(key)
		if not _pinned.has(key):_pinned.append(key)
	if not textures.has(key):
		var path="res://assets/art/"+key+".webp"
		if ResourceLoader.exists(path):
			var tex=load(path)
			if key not in ["cover","islands"]:
				var img=tex.get_image()
				img.generate_mipmaps()
				tex=ImageTexture.create_from_image(img)
			textures[key]=tex
		else: textures[key]=null
	return textures[key]

func picture(r:Rect2,key:String,index:int=0,cols:int=1,rows:int=1,fit=false,pad:float=0,tint:Color=Color.WHITE,anchor:Vector2=Vector2(0.5,0.5)):
	var tex=_tex(key)
	if tex==null or r.size.x<=0 or r.size.y<=0: return
	var cell=tex.get_size()/Vector2(cols,rows)
	var area=Rect2(Vector2(index%cols,floori(float(index)/cols))*cell,cell)
	if key=="objects":
		var y0=[0,309,620,920,1278]
		var row=int(index/4.0)
		area.position.y=y0[row]
		area.size.y=y0[row+1]-y0[row]
	if key=="charms":
		var y0=[0,321,629,950,1254]
		var row=int(index/4.0)
		area.position.y=y0[row]
		area.size.y=y0[row+1]-y0[row]
	if key=="tale11":
		# The lower pair of rows meet above the regular three-quarter cut.
		var bounds=[0,235,470,692,941]
		var row=floori(index/4.)
		var scale_y=tex.get_height()/941.
		area.position.y=bounds[row]*scale_y
		area.size.y=(bounds[row+1]-bounds[row])*scale_y
	var window=r
	var shadow=-1
	if cols==4 and rows==4 and not fit and (key.begins_with("tale") or key==ThreadCards.SHEET):
		var story=key==ThreadCards.SHEET
		var hero=floori(index/4.) if story else int(key[4])
		var art=hero*100+(ThreadCards.START+index%4 if story else int(key[5])*16+index)
		if SEAL_CLEARANCE.has(art):
			var seal:Vector2=SEAL_CLEARANCE[art]
			anchor=Vector2(.5-.5*signf(seal.x),0.)
			# A square ability icon has no medals. Keep the same focal side,
			# but let the painting fill the entire icon.
			if r.size.x>r.size.y*1.3:
				shadow=hero
				r=r.grow_individual(-maxf(0.,seal.x)*r.size.x,-seal.y*r.size.y,minf(0.,seal.x)*r.size.x,0.)
			elif SQUARE_ANCHORS.has(art):
				anchor.x=SQUARE_ANCHORS[art]
	area=area.grow(-pad)
	var ratio=r.size/area.size
	if fit:
		var extent=area.size*minf(ratio.x,ratio.y)
		r=Rect2(r.position+(r.size-extent)*anchor,extent)
	else:
		var extent=r.size/maxf(ratio.x,ratio.y)
		area=Rect2(area.position+(area.size-extent)*anchor,extent)
	draw_texture_rect_region(tex,r,area,tint,false,true)
	if shadow>=0:
		var border=PRINT_SHADOW[shadow]
		# The two sky colours here differ from the courier's red paper.
		if key==ThreadCards.SHEET and index==0:border=Color("a2452d")
		if key==ThreadCards.SHEET and index==12:border=Color("131d35")
		_print_margin(tex,window,r,area,border)

func hero_art(r:Rect2,id:int):
	picture(r,"heroes",id,2,2,true,1.0)

# Mesh outlines in atlas coordinates keep neighboring cloth, fins and weapons
# out of the rendered sprite without cutting off the tips of the larger ones.
const FIGURES=[
	[0,0,415,0,415,400,0,400],
	[419,0,830,0,830,401,419,401],
	[834,0,1254,0,1254,397,834,397],
	[0,416,403,416,403,825,311,825,280,805,243,805,0,799],
	[407,411,840,411,840,571,822,639,830,774,407,774],
	[849,403,1254,403,1254,817,922,809,841,740,841,585],
	[0,813,275,813,282,840,413,867,413,1254,0,1254],
	[418,782,828,782,828,1047,791,1182,799,1254,418,1254],
	[906,814,1254,823,1254,1254,802,1254,802,1185,846,1066],
	[0,636,653,636,653,951,624,1020,624,1254,0,1254],
	[664,638,1254,642,1254,1254,630,1254,630,1010,662,951],
	[9,0,685,0,685,284,647,414,650,540,591,633,9,633],
	[686,0,1254,0,1254,635,608,635,656,542,650,377,681,266]
]
var meshes={}
var variants
var wildlife
var relic_plates=preload("res://scripts/relic_portraits.gd").new()
func enemy_art(r:Rect2,id:int,brush=null):
	var painter=brush if brush!=null else self
	var plates=preload("res://scripts/boss_plates.gd")
	if plates.dragon(self,painter,r,id,1,{},0.):return
	if plates.paint(painter,r,id):return
	if id>=100 and ResourceLoader.exists("res://scripts/variants.gd"):
		if variants==null:variants=load("res://scripts/variants.gd").new()
		variants.paint(painter,r,id)
		return
	if id in range(17,48) and ResourceLoader.exists("res://scripts/wildlife.gd"):
		if wildlife==null:wildlife=load("res://scripts/wildlife.gd").new()
		wildlife.paint(painter,r,id)
		return
	base_enemy_art(r,preload("res://scripts/menagerie.gd").base(id),Color.WHITE,brush)
func base_enemy_art(r:Rect2,id:int,tint:Color=Color.WHITE,brush=null):
	var painter=brush if brush!=null else self
	if id in [11,13,15,16]:
		guardians.paint(painter,r,id,tint)
		return
	var idx=id if id<11 else (11 if id==12 else 12)
	var tex=_tex("monsters" if idx<9 else "rivals")
	if not meshes.has(idx):
		var points=PackedVector2Array()
		var uv=PackedVector2Array()
		var arr=FIGURES[idx]
		var clip=Rect2(Vector2(arr[0],arr[1]),Vector2.ZERO)
		for i in range(0,arr.size(),2):
			var vtx=Vector2(arr[i],arr[i+1])
			points.append(vtx)
			uv.append(vtx/tex.get_size())
			clip=clip.expand(vtx)
		meshes[idx]=[points,uv,clip]
	var mesh=meshes[idx]
	var factor=minf(r.size.x/mesh[2].size.x,r.size.y/mesh[2].size.y)
	var tr=Transform2D(0,Vector2.ONE*factor,0,r.get_center()-mesh[2].get_center()*factor)
	painter.draw_polygon(tr*mesh[0],PackedColorArray([tint]),mesh[1],tex)
func scene_art(r:Rect2,map_id:int):
	if map_id==6:
		picture(r,"sundepth")
		return
	if map_id<0:
		picture(r,"cover")
		return
	if _tex("sea"+str(map_id))!=null:
		picture(r,"sea"+str(map_id))
		return
	if map_id%2==0: seascapes.paint(self,r,map_id)
	else: picture(r,"islands",int(map_id/2.0),1,3,false,4)
# Signed horizontal and top clearances beneath the cost and suit seals.
# Positive x protects a subject on the left, negative x one on the right.
# Keys are courier * 100 + collection index, shared by both editions.
const SEAL_CLEARANCE={
	2:Vector2(-.145,.10),4:Vector2(-.143,.042),9:Vector2(-.085,.155),
	12:Vector2(-.17,.12),23:Vector2(0.,.15),28:Vector2(0.,.043),
	# Keep the candle's sword hand, the five arcs, the six afterimages
	# and the returning bird's two wings inside the printed window.
	36:Vector2(-.09,.175),38:Vector2(.08,.07),40:Vector2(.175,.166),
	41:Vector2(.117,.159),42:Vector2(-.14,.125),
	46:Vector2(-.20,.19),47:Vector2(.125,.095),
	51:Vector2(.105,.055),
	118:Vector2(.12,.07),121:Vector2(.145,.18),128:Vector2(-.129,.08),
	134:Vector2(.09,.08),
	147:Vector2(-.16,.06),148:Vector2(-.195,.23),149:Vector2(0.,.17),
	151:Vector2(-.102,.07),157:Vector2(-.15,.095),161:Vector2(0.,.19),
	202:Vector2(0.,.18),216:Vector2(-.105,.075),
	237:Vector2(.12,.07),241:Vector2(.095,.08),246:Vector2(0.,.102),
	248:Vector2(-.07,.075),249:Vector2(0.,.117),
	300:Vector2(-.195,.135),306:Vector2(-.10,.085),316:Vector2(-.135,.13),
	324:Vector2(-.16,.14),332:Vector2(-.178,.16),333:Vector2(-.158,.193),
	344:Vector2(-.10,.09),348:Vector2(-.125,.08),
	349:Vector2(-.185,.17),358:Vector2(-.078,.052),363:Vector2(-.11,.165),
	# Paper swallows fly up towards the suit seal. Keep each beak and wing
	# below the crest. Both paws must still touch the rims in the fourth row.
	72:Vector2(-.208,.19),172:Vector2(-.147,.17),272:Vector2(-.150,.174),
	372:Vector2(-.239,.20),373:Vector2(0.,.16)
}
const PRINT_SHADOW=[Color("4d1925"),Color("123335"),Color("221533"),Color("531e13")]
# Preserve the flame and its shadow, gull and sail, both oarlocks,
# and the eye and watch respectively in the square crops.
const SQUARE_ANCHORS={36:.31,121:.43,128:.82,358:.64}

func _print_margin(tex,window:Rect2,inner:Rect2,area:Rect2,ink:Color):
	# Continue the pigment at the trimmed edge into the shadow of the
	# seal, sampling inside this painting rather than the next atlas cell.
	var clear=Color(ink,0.)
	var dusk=Color(ink,.93)
	var veil=Color(ink,.77)
	var w=window.size.x-inner.size.x
	var h=inner.position.y-window.position.y
	if w>.01:
		var left=inner.position.x>window.position.x
		var x=window.position.x if left else inner.end.x
		var sample=area.size.x*.09
		var u=area.position.x if left else area.end.x-sample
		draw_texture_rect_region(tex,Rect2(x,inner.position.y,-w,inner.size.y),Rect2(u,area.position.y,sample,area.size.y))
		var fade=window.size.x*.078
		shade(Rect2(x,inner.position.y,w,inner.size.y),dusk if left else veil,veil if left else dusk,true)
		var band=Rect2(x+w if left else x-fade,inner.position.y,fade,inner.size.y)
		shade(band,veil if left else clear,clear if left else veil,true)
	if h>.01:
		draw_texture_rect_region(tex,Rect2(window.position,Vector2(window.size.x,-h)),Rect2(area.position,Vector2(area.size.x,area.size.y*.085)))
		shade(Rect2(window.position,Vector2(window.size.x,h)),dusk,veil)
		shade(Rect2(window.position+Vector2(0,h),Vector2(window.size.x,window.size.y*.08)),veil,clear)

func card_art(r:Rect2,hero:int,index:int):
	if index>=ThreadCards.START and index<ThreadCards.START+ThreadCards.COUNT:
		var cell=hero*ThreadCards.COUNT+index-ThreadCards.START
		if _tex(ThreadCards.SHEET)==null:
			push_error("缺少支线卡面图集 "+ThreadCards.SHEET)
			return
		picture(r,ThreadCards.SHEET,cell,4,4,false,5.)
		return
	# Each courier has four 16-painting sheets and an 8-print inlay. The print area
	# is identical on the original and upgraded editions. Keep dark gutters
	# out of the gilded window, even when the hand fans out to ten.
	var sheet=Foundation.page(hero,index)
	if index>=Foundation.BONUS_END:
		if _tex(sheet)!=null:
			picture(r,sheet,index-Foundation.BONUS_END,2,4,false,6.)
		else:
			hero_art(r,hero)
		return
	if _tex(sheet)!=null:
		var anchor=Vector2(.50,.5)
		if hero==3 and index in [1,8]:anchor.y=.74
		if hero==0 and index==0:anchor.y=.08
		picture(r,sheet,index%16,4,4,false,5.0,Color.WHITE,anchor)
		return
	if index<Foundation.BASE_SET:
		engravings.paint(self,r,hero,index)
		return
	# Collectible postal diptychs. The outgoing leaf bears the courier's
	# silhouette, its reply the guardian's, on a continuous sea view.
	var sea=Foundation.award_sea(index)
	var reply=index%2==1
	var ink=ACCENTS[hero]
	var sign=1 if reply else -1
	scene_art(r,sea)
	shade(r,Color(INK,.04),Color(INK,.76))
	var size=minf(r.size.y,r.size.x*.80)
	var far=r.get_center()-Vector2(sign*r.size.x*.267,size*.08)
	var close=r.get_center()+Vector2(sign*r.size.x*.128,0)
	dot(far,size*.28,Color(ink,.25))
	draw_arc(far,size*.296,0,TAU,44,Color(GOLD,.72),maxf(.8,size*.014),true)
	var far_box=Rect2(far-Vector2.ONE*size*.29,Vector2.ONE*size*.58)
	var near_box=Rect2(close-Vector2.ONE*size*.5,Vector2.ONE*size)
	near_box=near_box.grow(-size*.04)
	near_box.position.y+=size*.035
	if reply:hero_art(far_box,hero)
	else:base_enemy_art(far_box,11+sea,Color("debda8c4"))
	shade(r,Color(INK,.12),Color(INK,.34))
	for i in 3:
		var a=r.position+Vector2(r.size.x*(.18+i*.06),r.size.y*(.84-i*.08))
		var b=r.position+Vector2(r.size.x*(.91-i*.018),r.size.y*(.10+i*.07))
		if reply:a.y=r.end.y-(a.y-r.position.y);b.y=r.end.y-(b.y-r.position.y)
		line(a,b,Color(ink,.6),size*(.032-i*.009))
	for i in 9:
		var spot=r.position+Vector2(.1+fposmod((hero+1)*.247+i*.171,.80),.10+fposmod(index*.17+i*.212,.78))*r.size
		diamond(spot,size*(.014+.009*(i%2)),GOLD)
	if reply:base_enemy_art(near_box,11+sea)
	else:hero_art(near_box,hero)
	var seal=r.position+Vector2(.10 if reply else .90,.77)*r.size
	dot(seal,size*.122,[Color("a42c26"),Color("155659"),Color("674374"),Color("ac5d15")][hero])
	draw_arc(seal,size*.111,0,TAU,25,GOLD,maxf(.8,size*.012),true)
	brush(Rect2(seal-Vector2.ONE*size*.096,Vector2.ONE*size*.192),["翎","锚","梦","九"][hero],size*.177,IVORY)
func relic_case(r:Rect2):
	if not relic_plates.square(self,r,relic_plates.CASE):push_error("Missing relic case")

func relic_art(r:Rect2,id:int):
	if not relic_plates.square(self,r,id):push_error("Missing relic "+str(id))

func sparks(r:Rect2,strength:float=1):
	if not _motion: return
	for star in _stars:
		var center = r.position + r.size*Vector2(star.x+sin(t*0.28+star.y*25)*.016,fposmod(star.y-t*.014*star.w,1.0))
		var c=Color(GOLD,(.36+.29*cos(t*star.w+star.x*47))*strength)
		dot(center,star.z,c)
		if star.z>2.55:
			line(center-Vector2(6,0),center+Vector2(6,0),c,1)
			line(center-Vector2(0,7),center+Vector2(0,7),c,1)

func divider(r:Rect2,col:Color=Color("d2ac72a0")):
	var pt=r.get_center()
	line(Vector2(r.position.x,pt.y),pt-Vector2(12,0),col,1)
	diamond(pt,5,col)
	line(pt+Vector2(12,0),Vector2(r.end.x,pt.y),col,1)
func icon_mail(pt:Vector2,s:float,col:Color):
	var a=Vector2(s,s*.66)
	var r=Rect2(pt-a*.5,a)
	box(r,Color.TRANSPARENT,col,s*.06,maxf(s*.045,1))
	line(r.position+Vector2(s*.03,s*.03),pt+Vector2(0,s*.07),col,s*.042)
	line(Vector2(r.end.x-s*.03,r.position.y+s*.03),pt+Vector2(0,s*.07),col,s*.042)
	dot(pt+Vector2(0,s*.07),s*.085,col)
