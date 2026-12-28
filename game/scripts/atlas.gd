extends RefCounted
## 航路、海域与信件共用纸张纤维和铜件。墨迹与地形按海域预印，航迹根据本局选择描绘。
const Fight=preload("res://scripts/fight.gd")
const Shore=preload("res://scripts/shore_return.gd")
const ALONGSHORE=["kite_story","shore_story"]
const INK = Color("302720")
const COAST = Color("2c534f")
const BLUE = Color("183b42")
const CREAM = Color("ffefc7")
const GILT = Color("f5cf80")
const SEPIA = Color("724931")
const SEAL = Color("a73226")
const CLOUD = Color("f7e5bf")
const CHAPTERS = ["第一章","第二章","第三章"]
const NUMBERS = ["壹","贰","叁"]
var _surface = {}
var _tiles = {}
var _charts = {}
var _noise_source

# 私印以同一份线稿在画面边缘、悬饰和纸张上压印。纹样不参与命中判定。
const CABIN=[Color("411920"),Color("082b36"),Color("281c40"),Color("45251e")]
const LACQUER=[Color("8e2922"),Color("144752"),Color("55346c"),Color("8b4319")]
const METAL=[Color("ffc47c"),Color("f4ca82"),Color("efd2fd"),Color("ffdc80")]
const LETTERHEAD=[Color("f6e4bb"),Color("ebe6c9"),Color("f2e4cf"),Color("ffe7af")]
var _signs={}

func _engraving(hero:int):
	if _signs.has(hero):return _signs[hero]
	var parts=PackedStringArray(['<svg xmlns="http://www.w3.org/2000/svg" width="416" height="416" viewBox="-116 -116 232 232"><defs><linearGradient id="gold" x1="0" y1="0" x2=".24" y2="1"><stop stop-color="#fff8c3"/><stop offset=".33" stop-color="#f2bf64"/><stop offset=".57" stop-color="#ffeaad"/><stop offset="1" stop-color="#a55124"/></linearGradient><radialGradient id="ink" cx=".39" cy=".21" r=".87"><stop stop-color="#%s"/><stop offset="1" stop-color="#%s"/></radialGradient></defs><g stroke-linejoin="round" stroke-linecap="round">'%[["df5736","267386","9664b0","ffc65a"][hero],["630e1c","0b2438","321b4e","843018"][hero]]])
	match hero:
		0:
			parts.append("""
			<path d="M-17 24L-39 111L-20 100L-8 114L11 34L11 85L29 77L41 86L25 13Z" fill="url(#ink)" stroke="#e58b42" stroke-width="3"/>
			<path d="M-97 26Q-110 -4 -92 -21Q-100 -52 -63 -67Q-58 -96 -27 -90Q-7 -110 16 -93Q48 -99 61 -73L84 -51Q102 -44 90 -10Q108 16 84 36Q76 65 55 61Q40 93 10 84Q-11 102 -31 81Q-65 83 -71 60Q-96 54 -97 26Z" fill="url(#ink)" stroke="#6a201c" stroke-width="5"/>
			<circle cy="-3" r="76" fill="#85201c" stroke="url(#gold)" stroke-width="4"/><circle cy="-3" r="65" fill="url(#ink)" stroke="#ec8941" stroke-width="2"/>
			<path d="M-93 46L-75 29L-70 43M80 51L75 36L57 48M-65 -28L-43 -44L-59 -43M-55 -14L-37 -30L-38 -22" stroke="#fdac54" stroke-width="3" fill="none"/>
			<path d="M-70 62L34 -11L42 11L19 24L-71 71Z" fill="#4e1a1d" stroke="#ffcb6d" stroke-width="3"/>
			<path d="M-44 32Q-38 6 -8 -23L-7 -9L3 -33Q13 -46 23 -50L20 -31L32 -53Q81 -61 108 -110Q100 -55 80 -31L57 -22L76 -24L59 -2L30 5L46 9Q12 31 -20 27Z" fill="url(#gold)" stroke="#63211a" stroke-width="3.4"/>
			<path d="M-34 36Q36 -12 104 -104Q72 -14 -34 36" fill="#d87133"/><path d="M-38 38Q-12 33 32 0M3 15L-2 -16M26 -5L30 -38M62 -33L72 -56" stroke="#b9572a" stroke-width="2" fill="none"/>
			<path d="M-82 77Q51 -17 103 -103" fill="none" stroke="#ffefbe" stroke-width="4"/><path d="M-66 21L-35 4M-57 6L-29 -10M-50 -5L-28 -22" stroke="#ffdda0" fill="none" stroke-width="3"/>
			""")
		1:
			parts.append('<circle r="81" fill="url(#ink)" stroke="#62321f" stroke-width="7"/>')
			for i in 8:
				parts.append('<g transform="rotate(%s)"><path d="M-5 -49L-7 -79Q-16 -113 0 -113Q16 -113 7 -79L5 -49Z" fill="url(#gold)" stroke="#532718" stroke-width="3"/><path d="M-10 -89H10M-8 -103H8" stroke="#945628" stroke-width="3"/></g>'%(45*i))
			parts.append("""
			<circle r="79" fill="none" stroke="#91532b" stroke-width="14"/><circle r="82" fill="none" stroke="url(#gold)" stroke-width="4"/><circle r="70" fill="none" stroke="url(#gold)" stroke-width="6"/><circle r="62" fill="url(#ink)" stroke="#6c9d98" stroke-width="2"/>
			<path d="M-60 25Q-40 5 -20 28T20 26T59 24M-56 36Q-37 21 -20 39T21 37T53 34" stroke="#72afaa" fill="none" stroke-width="4"/>
			<circle cy="-37" r="14" fill="none" stroke="url(#gold)" stroke-width="8"/>
			<path d="M-5 -25V-14H-31L-34 -7H-5L-7 36Q-28 36 -38 13L-25 16L-53 -3L-50 30L-43 21Q-31 44 0 57Q31 44 43 21L50 30L53 -3L25 16L38 13Q28 36 7 36L5 -7H34L31 -14H5V-25Z" fill="url(#gold)" stroke="#381d12" stroke-width="2"/>
			<path d="M-2 -20V38M-37 23Q-29 38 -8 43M37 23Q29 38 8 43" stroke="#fff5d0" fill="none" stroke-width="2"/>
			<path d="M24 -67Q26 -38 0 -34Q-29 -30 -14 -7C-12 0 21 4 15 13Q11 22 -14 26" stroke="#d17a3a" fill="none" stroke-width="5"/>
			""")
			for i in 16:
				parts.append('<g transform="rotate(%s)"><circle cy="-76" r="3.8" fill="#572714"/><circle cx="-1" cy="-77" r="2.4" fill="#ffdf8e"/></g>'%(i*22.5+11.25))
		2:
			parts.append("""
			<circle r="88" cy="-6" fill="url(#ink)" stroke="#e6c9fd" stroke-width="3"/>
			<path d="M38 -89A88 88 0 1 0 87 7Q61 68 2 50Q-46 34 -39 -27Q-31 -79 38 -89Z" fill="url(#gold)" stroke="#fff9dc" stroke-width="2"/>
			<path d="M-12 -83Q-87 -40 -57 26M-58 31Q-37 68 0 70" stroke="#f1a456" stroke-width="2" fill="none"/>
			<path d="M-24 -5C-8 12 -46 31 -17 57Q-9 64 -18 93M1 -4C26 39 -23 60 12 101M30 -7C26 20 66 42 21 92M52 -10C69 15 40 29 66 51" fill="none" stroke="#5a3073" stroke-width="9"/>
			<path d="M-24 -5C-8 12 -46 31 -17 57Q-9 64 -18 93M1 -4C26 39 -23 60 12 101M30 -7C26 20 66 42 21 92M52 -10C69 15 40 29 66 51" fill="none" stroke="#f2bcff" stroke-width="4"/>
			<path d="M-39 -2C-33 -85 45 -84 67 -6Q58 12 42 1Q28 17 13 0Q1 15 -10 1Q-26 14 -39 -2Z" fill="url(#ink)" stroke="#ffe5ff" stroke-width="4"/>
			<path d="M-33 -5Q10 -33 64 -5M-14 0Q-13 -44 4 -58M16 -1Q18 -40 8 -58M43 -2Q32 -48 8 -58" stroke="#eda4ff" stroke-width="2.5" fill="none"/>
			<circle cx="14" cy="-24" r="8" fill="#fee7b0"/><circle cx="60" cy="-62" r="5" fill="#ffffff"/>
			<path d="M-8 -38L-3 -29L7 -29L-2 -24L-5 -14L-9 -23L-19 -25L-11 -29Z" fill="#fafaff"/>
			<circle cx="12" cy="100" r="8" fill="#fee0f8"/><circle cx="-18" cy="93" r="5" fill="#ffe1ae"/><circle cx="66" cy="50" r="7" fill="#fff5fc"/>
			""")
			for j in [-1,1]:
				parts.append('<g transform="translate(%s 2)"><path d="M0 -48V60" fill="none" stroke="#ffffdf" stroke-width="2"/><circle cy="28" r="5" fill="#d7aff8"/><circle cy="-21" r="7" fill="#fff4ed"/><path d="M-6 66L0 51L6 66L0 82Z" fill="#f9e9bf"/></g>'%(j*83))
		3:
			parts.append("""
			<path d="M-79 -26Q-86 -57 -74 -101Q-51 -97 -31 -78M79 -26Q86 -57 74 -101Q51 -97 31 -78Z" fill="#ce6b26" stroke="#ffdb95" stroke-width="5"/>
			<circle r="87" fill="url(#ink)" stroke="#753218" stroke-width="5"/><circle r="82" fill="none" stroke="#fee78d" stroke-width="6"/><circle r="68" fill="#963f17" stroke="#7e3320" stroke-width="5"/><circle r="65" fill="url(#ink)" stroke="#f6c067" stroke-width="3"/>
			<rect x="-25" y="-25" width="50" height="50" fill="#63331f" stroke="#ffe89a" stroke-width="6"/>
			<path d="M-71 10Q-94 29 -106 2Q-111 28 -90 37Q-110 54 -103 72Q-90 53 -72 57Q-52 89 15 83Q60 80 98 41Q77 20 44 19Q1 20 -20 42Q-57 36 -71 10Z" fill="#e05d21" stroke="#ffdb83" stroke-width="4"/>
			<path d="M65 24Q37 46 55 70M86 46L98 41M-65 40Q-22 93 81 56" fill="none" stroke="#ffcf66" stroke-width="3"/>
			<circle cx="70" cy="35" r="6" fill="#461b16" stroke="#ffd99b" stroke-width="2"/>
			<path d="M-25 49Q-24 63 -10 60Q-8 73 7 65Q12 74 27 64M-7 43Q-8 55 5 52Q11 63 23 54Q25 61 37 51" fill="none" stroke="#ffb045" stroke-width="3"/>
			<g transform="translate(-19 -27) rotate(-15)" stroke="#7f2e12" stroke-width="4" fill="#fff1be"><path d="M-27 -3C-10 -33 11 -35 25 -7Q53 23 21 31Q-4 22 -20 30Q-53 21 -27 -3Z"/><ellipse cx="-40" cy="-27" rx="12" ry="17" transform="rotate(-17 -40 -27)"/><ellipse cx="-17" cy="-47" rx="12" ry="17"/><ellipse cx="12" cy="-46" rx="12" ry="17"/><ellipse cx="38" cy="-29" rx="12" ry="17" transform="rotate(14 38 -29)"/></g>
			<path d="M66 -45L70 -31L84 -27L70 -23L66 -8L62 -23L48 -27L62 -31Z" fill="#fee8af"/>
			""")
	parts.append('</g></svg>')
	var image=Image.new()
	if image.load_svg_from_string("".join(parts))!=OK:return null
	image.generate_mipmaps()
	_signs[hero]=ImageTexture.create_from_image(image)
	return _signs[hero]

func _badge(p,c:Vector2,r:float,alpha:float=1):
	var tex=_engraving(p.v.d.hero)
	if tex==null:return
	var rect=Rect2(c-Vector2.ONE*r,Vector2.ONE*r*2)
	if alpha>.9:p.draw_texture_rect(tex,Rect2(rect.position+Vector2(2,r*.08),rect.size),false,Color("21162874"))
	p.draw_texture_rect(tex,rect,false,Color(1,1,1,alpha))

func _small_mark(p,c:Vector2,r:float,shade:Color):
	match p.v.d.hero:
		0:
			p.poly(PackedVector2Array([c+Vector2(-.96,.79)*r,c+Vector2(-.40,-.22)*r,c+Vector2(.94,-.9)*r,c+Vector2(.54,-.14)*r,c+Vector2(.08,.01)*r,c+Vector2(.37,.1)*r]),shade)
			p.line(c+Vector2(-1,.89)*r,c+Vector2(.66,-.44)*r,CABIN[0],r*.12)
		1:
			for i in 4:
				var d=Vector2.from_angle(i*.7854)*r
				p.line(c-d,c+d,shade,r*.17)
			p.draw_arc(c,.68*r,0,TAU,24,shade,r*.24,true)
			p.dot(c,r*.29,shade)
		2:
			p.draw_arc(c,r*.72,-.4,4.15,28,shade,r*.22,true)
			p.diamond(c+Vector2(.42,-.44)*r,.49*r,shade)
			p.dot(c+Vector2(-.14,.05)*r,r*.16,shade)
		3:
			p.dot(c+Vector2(0,.32)*r,.47*r,shade)
			for i in 4:p.dot(c+Vector2((i-1.5)*.47,(-.59 if i in [1,2] else -.19))*r,.22*r,shade)

func _lanyard(p,start:Vector2,end:Vector2,r:float):
	var hero=p.v.d.hero
	var n=maxi(2,roundi(start.distance_to(end)/(r*.62)))
	var gold=METAL[hero]
	p.line(start,end,CABIN[hero],4)
	p.line(start,end,gold,1.5)
	for j in n:
		var c=start.lerp(end,(j+.5)/n)
		match hero:
			0:
				p.poly(PackedVector2Array([c+Vector2(-r*.19,-r*.29),c+Vector2(r*.19,-r*.38),c+Vector2(.14*r,.18*r),c+Vector2(-.3*r,.35*r)]),LACQUER[hero])
				p.line(c-Vector2(.19*r,-.24*r),c+Vector2(.12*r,.09*r),gold,1.8)
			1:
				var pts=PackedVector2Array()
				for k in 15:
					var v=Vector2.from_angle(TAU*k/14)*Vector2(.17 if j%2==0 else .078,.42)*r
					pts.append(c+v.rotated(.19 if j%2==0 else -.19))
				p.draw_polyline(pts,Color("422319"),5,true)
				p.draw_polyline(pts,gold,2.2,true)
			2:
				var radius=r*(.19 if j%3==0 else .10)
				p.dot(c,radius*1.44,Color("c682fb46"))
				p.dot(c,radius,LACQUER[hero])
				p.dot(c-Vector2(.20,.3)*radius,.69*radius,gold)
			3:
				p.dot(c,r*.29,Color("904923"))
				p.dot(c,r*.24,gold)
				p.draw_rect(Rect2(c-Vector2.ONE*r*.12,Vector2.ONE*r*.24),Color("70331d"))

func _brush(p,r:Rect2,words:String,size:float,ink:Color,align:int=1):
	if p.has_method("brush"):
		p.brush(r,words,size,ink,align)
	else:
		p.txt(r,words,size,ink,align,true)

func _tilt(p,center:Vector2,angle:float=0.0,scale:float=1):
	p.draw_set_transform(p.offset+p.zoom*(center-center.rotated(angle)*scale), angle, Vector2.ONE*p.zoom*scale)

func _reset(p):
	p.draw_set_transform(p.offset,0,Vector2.ONE*p.zoom)

func _fiber():
	if _noise_source==null:
		var noise=FastNoiseLite.new()
		noise.seed=332609
		noise.frequency=.026
		noise.fractal_octaves=7
		noise.fractal_gain=.78
		_noise_source=ImageTexture.create_from_image(noise.get_image(708,448))

func _paper(p,r:Rect2,base:Color,amount:float=.26,grain:bool=true):
	_fiber()
	p.draw_rect(r,base)
	p.draw_texture_rect(_noise_source,r,false,Color(.99,.8,.55,amount))
	if grain:
		p.draw_texture_rect_region(_noise_source,r,Rect2(17,32,567,285),Color(1,.88,.70,.10),false,true)
	p.shade(r,Color("fff6cf33"),Color("a66b281c"))
	p.shade(Rect2(r.position,Vector2(r.size.x*.19,r.size.y)),Color("84411b22"),Color("7e330300"),true)
	p.shade(Rect2(r.end-Vector2(r.size.x*.21,r.size.y),Vector2(r.size.x*.21,r.size.y)),Color("8e370c00"),Color("6e391225"),true)

func _torn(p,r:Rect2,seed_value:int,base:Color=Color("f4e2bf"),depth:float=1.0):
	var key="%d/%d/%d"%[seed_value,r.size.x,r.size.y]
	if not _tiles.has(key):
		var rng=RandomNumberGenerator.new()
		rng.seed=seed_value*193+183
		var pts=PackedVector2Array()
		var corners=[Vector2.ZERO,Vector2(r.size.x,0),r.size,Vector2(0,r.size.y)]
		for i in 4:
			var start=corners[i]
			var dir=corners[(i+1)%4]-start
			var n=ceili(dir.length()/15)
			var across=dir.normalized().rotated(-PI*.5)
			for j in n:
				var t=j/float(n)
				var amount=rng.randf_range(.6,5.1)
				if rng.randf()<.05:
					amount*=2
				pts.append(start+dir*t+across*amount)
		_tiles[key]=pts
	var points=Transform2D(0,r.position)*_tiles[key]
	p.poly(Transform2D(0,Vector2(3,9)*depth)*points,Color("08091057"))
	p.poly(Transform2D(0,Vector2(1,4)*depth)*points,Color("a6703f"))
	p.poly(points,base.darkened(.09))
	_paper(p,r,base)

func _ribbon(p,r:Rect2,col:Color,stroke:Color):
	var a=r.position
	var b=r.end
	var h=r.size.y
	var m=r.get_center()
	var pts=PackedVector2Array([
		Vector2(a.x+9,a.y),Vector2(b.x-8,a.y),Vector2(b.x,a.y+h*.22),
		Vector2(b.x-4,m.y),Vector2(b.x,b.y-9),Vector2(b.x-12,b.y),
		Vector2(a.x+8,b.y),Vector2(a.x,b.y-h*.22),Vector2(a.x+4,m.y),Vector2(a.x,a.y+8)
	])
	p.poly(Transform2D(0,Vector2(0,4))*pts,Color("0b142046"))
	p.poly(pts,col)
	p.line(a+Vector2(12,4),Vector2(b.x-11,a.y+4),stroke,1.5)
	p.line(Vector2(a.x+9,b.y-5),b-Vector2(13,5),stroke,1.4)

func _chevron(p,c:Vector2,size:float,col:Color):
	p.line(c-Vector2(size,0),c+Vector2(size,0),col,2.8)
	p.poly(PackedVector2Array([c+Vector2(size*1.2,0),c+Vector2(-1,-size*.60),c+Vector2(3,0),c+Vector2(-1,size*.60)]),col)

func _wax(p,c:Vector2,r:float,label:String,col:Color=SEAL):
	var pts=PackedVector2Array()
	for i in 47:
		var a=TAU*i/47.0
		pts.append(c+Vector2.from_angle(a)*r*(1+.05*cos(7*a)+.043*sin(9*a)+.02*cos(21*a)))
	p.poly(Transform2D(0,Vector2(2,5))*pts,col.darkened(.6))
	p.poly(pts,col)
	p.draw_arc(c,r*.78,0,TAU,48,col.darkened(.4),3,true)
	p.draw_arc(c,r*.85,2.7,5.5,24,Color("ffc88584"),2.5,true)
	p.draw_arc(c,r*.69,0,TAU,48,Color("ffd9918e"),1.3,true)
	if label!="":
		p.txt(Rect2(c-Vector2(.63,.65)*r, Vector2(1.26,1.30)*r),label,r*.92,Color("ffdf99"),1,true)
	else:
		p.icon_mail(c,r*.95,Color("f4bd75"))

func _headline(p,w:float,h:float):
	var hero=p.v.d.hero
	var r=Rect2(0,0,w,h)
	var gold=METAL[hero]
	var hue=LACQUER[hero]
	p.draw_rect(r,CABIN[hero])
	p.shade(r,Color(hue,.64),Color("0f132420"))
	match hero:
		0:
			var a=PackedVector2Array([Vector2(0,0),Vector2(196,0),Vector2(121,h-8),Vector2(0,h-8)])
			p.poly(a,hue)
			for i in range(7):
				var point=Vector2(145+i*13,9)
				p.line(point,point+Vector2(-55,56),Color("ffc69148"),2)
			for j in 11:
				var c=Vector2(w-175+j*32,7)
				p.line(c,c+Vector2(-63,h-18),Color("ffbd8038"),3)
		1:
			for i in 18:
				for y in [6,h-12]:
					var c=Vector2((i+.42)*w/18.,y)
					p.dot(c,3.85,Color("8c5033"))
					p.dot(c-Vector2.ONE,2.3,gold)
			for x in [24,186]:
				p.draw_arc(Vector2(x,h*.5),58,-1.29,1.29,24,Color("b4f4f316"),9,true)
		2:
			for i in 35:
				var c=Vector2(25+fmod(i*199,w),3+fmod(i*14,h-15))
				p.dot(c,2.9+i%3,Color("d8b8ff18"))
				if i%3==0:p.diamond(c,3.4,Color("f3bfff77"))
			for i in 9:
				p.draw_arc(Vector2(143+i*41,-36),63+i%4*.9,.38,2.77,22,Color("d69aff30"),1,true)
		3:
			for i in 42:p.line(Vector2(w*i/42.,0),Vector2(w*i/42.,h-8),Color("cf8b3521"),1)
			for y in [10,h*.5,h-16]:p.line(Vector2(0,y),Vector2(w,y),Color("f8ad551b"),1)
			for i in 7:
				_small_mark(p,Vector2(w-130-i*30,24+sin(i*2)*11),14,Color("ffab3b33"))
	p.line(Vector2(0,h-7),Vector2(w,h-7),gold.darkened(.15),2)
	p.line(Vector2(0,h-3),Vector2(w,h-3),Color("7c4928"),1)
	if w>1000 and p.v.d.relics.size()<=2:
		for dir in [-1,1]:
			var origin=Vector2(w*.5+dir*238,39)
			_small_mark(p,origin,22,gold)
			p.line(origin-Vector2(24*dir,0),origin-Vector2(56*dir,0),gold,1.7)
			p.diamond(origin-Vector2(55*dir,0),5,gold)

func _border(p,r:Rect2,light:bool=false):
	var hero=p.v.d.hero
	var dye=LACQUER[hero]
	var gold=METAL[hero]
	var a=r.position
	var b=r.end
	var h=r.size.y
	match hero:
		0:
			p.poly(PackedVector2Array([a,a+Vector2(77,0),a+Vector2(38,12),a+Vector2(15,11),a+Vector2(0,61)]),dye)
			p.poly(PackedVector2Array([b,b-Vector2(92,0),b-Vector2(38,10),b-Vector2(13,11),b-Vector2(0,58)]),dye)
			for i in 3:
				p.line(a+Vector2(3,41+i*12),a+Vector2(26+i*10,3),Color(dye,.56),1.6)
				p.line(b-Vector2(3,41+i*12),b-Vector2(26+i*10,3),Color(dye,.56),1.6)
		1:
			p.draw_rect(r.grow(-6),Color(dye,.46),false,1.4)
			for x in [a.x+10,b.x-10]:
				for y in [a.y+10,b.y-10]:
					p.dot(Vector2(x,y),7,Color("593426"))
					p.dot(Vector2(x-1,y-1),4.5,gold)
					p.line(Vector2(x-4,y-3),Vector2(x+2,y+1),Color("85461e"),1.6)
				for i in range(5):
					var y=a.y+(i+1)*h/6.
					p.draw_rect(Rect2(x-2,y-3,4,6),Color(dye,.6))
		2:
			for i in 10:
				var v=Vector2.from_angle(i*PI*.69)*(15+i*2.7)
				p.dot(a+Vector2(18,14)+v,4+i%4,Color("62286e43"))
				p.dot(b-Vector2(27,27)+v,7+i%3,Color("712b6749"))
			p.draw_arc(a+Vector2(10,10),39,0,PI*.5,27,dye,2.1,true)
			for j in 3:
				p.draw_arc(b-Vector2(8,9),22+j*11,PI,1.5*PI,20,Color(dye,.45),1.4,true)
				p.dot(b-Vector2(12,31+j*11),3.6,dye)
		3:
			for i in 4:p.line(a+Vector2(6,13+i*4),Vector2(b.x-9,a.y+13+i*4),Color("8b37192e"),1)
			for tr in [a+Vector2(18,25),b-Vector2(24,20),b-Vector2(53,12)]:
				_small_mark(p,tr,13,Color(dye,.56))
	if not light:
		for y in [a.y+24,b.y-24]:
			_small_mark(p,Vector2(r.get_center().x,y),11,Color(dye,.71))

func _banner(p,c:Vector2,r:float,top:float):
	var hero=p.v.d.hero
	var gold=METAL[hero]
	var dark=LACQUER[hero]
	var end=c.y+r*1.68
	var l=c.x-r*.52
	var t=c.x+r*.52
	match hero:
		0:
			var pts=PackedVector2Array([Vector2(l,top),Vector2(t,top),Vector2(t,end-r*.2),Vector2(c.x+5,end-r*.76),Vector2(l,end)])
			p.poly(pts,dark)
			p.draw_polyline(pts,gold,2.2,true)
			p.line(Vector2(l+8,top),Vector2(l+8,end-r*.31),gold,1.6)
			p.line(Vector2(t-7,top),Vector2(t-7,end-r*.44),gold,1.6)
			for i in [-1,1]:
				_small_mark(p,Vector2(c.x+i*r*.45,end+r*(.3-i*.2)),r*.23,gold)
		1:
			for x in [l+3,t-3]:_lanyard(p,Vector2(x,top),Vector2(x,c.y+.4*r),r*.49)
			p.dot(c,r*.79,CABIN[hero])
			p.draw_arc(c,r*.86,0,TAU,64,gold,3,true)
		2:
			for i in [-1,0,1]:
				var x=c.x+i*r*.65
				var y=c.y+r*(1.8 if i==0 else (1.52 if i<0 else .69))
				_lanyard(p,Vector2(x,top),Vector2(x,y),r*.42)
				p.diamond(Vector2(x,y+8),r*.14,Color("fabefc"))
			p.dot(c,r*1.4,Color("bc6be130"))
			p.dot(c,r*1.2,Color("9234db39"))
		3:
			_lanyard(p,Vector2(c.x,top),Vector2(c.x,end),r*.56)
			for i in [-1,1]:
				_small_mark(p,Vector2(c.x+i*r*.58,c.y+r*(1.32+i*.26)),r*.25,gold)
	_badge(p,c,r)

func _small_button(p,r:Rect2,label:String,action:String):
	var hovered=p.hover(r)
	_ribbon(p,r,Color("a44a2b") if hovered else LACQUER[p.v.d.hero],METAL[p.v.d.hero])
	p.txt(r.grow(-6),label,25,CREAM,1,true)
	p.hit(r,action)

func _header(p,title:String,sub:String=""):
	var d=p.v.d
	var tall=p.portrait
	var width=p.w
	var h=96 if tall else 84
	_headline(p,width,h)
	var left=p.relics.paint(p,h)
	var name=p.book.hero(d.hero).name
	var icon_center=Vector2(left+30,h/2.0-2)
	p.dot(icon_center,31,Color("c79145"))
	p.dot(icon_center,29,Color("563335"))
	p.draw_arc(icon_center,32,0,TAU,42,GILT,1.4,true)
	p.hero_art(Rect2(icon_center-Vector2(32,34),Vector2(65,68)),d.hero)
	p.txt(Rect2(left+72,2,132,h*.42),name,26,CREAM,0,true)
	var hp=Rect2(left+72,h*.42,132,h*.40)
	p.txt(hp,"%d / %d"%[d.hp,d.max_hp],25,Color("ffcfad"),0,true)
	var baseline=h-15.0
	p.line(Vector2(hp.position.x,baseline),Vector2(hp.position.x+117,baseline),Color("0c161b"),6)
	p.line(Vector2(hp.position.x,baseline),Vector2(hp.position.x+117*d.hp/float(d.max_hp),baseline),Color("f88360"),4)
	var coin=Vector2(left+216,h*.60 if tall else h*.5-3)
	p.dot(coin,14,Color("d88930"))
	p.draw_arc(coin,14,0,TAU,24,GILT,2.3,true)
	p.draw_rect(Rect2(coin-Vector2(4,4),Vector2(8,8)),Color("583d2c"))
	p.txt(Rect2(coin.x+22,coin.y-19,103,38),"%d 邮贝"%d.gold,24,GILT,0)
	if not tall:
		var mid=p.w*.5+(45 if d.relics.size()>2 else 0)
		_brush(p,Rect2(mid-177,9,354,60),title.replace(" · ","  "),39,CREAM)
		p.txt(Rect2(width-530,15,128,46),sub,20,Color("e6cb93"),1)
	else:
		p.txt(Rect2(coin.x+22,3,106,37),CHAPTERS[d.chapter-1],23,GILT,0)
	if p.v.d.stage!="map" and p.v.d.stage!="ending":
		_small_button(p,Rect2(width-388,12,104,56),"海图","chart")
	_small_button(p,Rect2(width-275,12 if not tall else 16,141,56 if not tall else 61),"牌组 "+str(d.deck.size()),"deck")
	_small_button(p,Rect2(width-126,12 if not tall else 16,103,56 if not tall else 61),"菜单","pause")

func _medal(p,c:Vector2,r:float):
	p.dot(c+Vector2(2,6),r+2,Color("26170970"))
	p.dot(c,r+2,Color("643821"))
	p.dot(c,r,Color("cd964d"))
	p.dot(c,r*.94,Color("653f2b"))
	p.dot(c,r*.89,Color("163d46"))
	for j in 3:
		p.draw_arc(c,r*[.98,.84,.65][j],0,TAU,64,[GILT,GILT,Color("d49351")][j],r*.025,true)
	for j in 64:
		var a=Vector2.from_angle(TAU*j/64.0)
		p.line(c+a*r*.82,c+a*r*(.68 if j%4==0 else .77),GILT if j%4==0 else Color("c9a677"),1.6 if j%4==0 else 1)
	for j in 8:
		var a=Vector2.from_angle(TAU*j/8.0)
		var b=a.orthogonal()
		var extension=.92 if j%2==0 else .52
		var point=c+a*r*extension
		var pale=Color("ec673b") if j==6 else (GILT if j%2==0 else Color("98b5a5"))
		p.poly(PackedVector2Array([c+b*r*.145,point,c]), pale)
		p.poly(PackedVector2Array([c-b*r*.145,point,c]), pale.darkened(.33))
	p.dot(c,r*.146,Color("773423"))
	p.dot(c,r*.09,Color("f9b45f"))
	p.dot(c-Vector2(1,2),r*.047,CREAM)

func _island_svg(center:Vector2,scale:Vector2,n:int,rng:RandomNumberGenerator,rotation:float=0.0)->String:
	var points=PackedVector2Array()
	var phi=rng.randf()*TAU
	for i in n:
		var a=float(i)*TAU/n
		var s=1+.13*sin(4*a+phi)+.17*cos(3*a-2*phi)+.064*sin(13*a+phi)+rng.randf_range(-.074,.07)
		points.append((Vector2.from_angle(a)*scale*s).rotated(rotation))
	var s=PackedStringArray()
	for j in 5:
		var path=PackedStringArray()
		for i in points.size():
			var v=center+points[i]*(1.52-j*.13)
			path.append("%s%d %d"%["M" if i==0 else "L",v.x,v.y])
		s.append('<path d="%sZ" stroke="#3a5f55" fill="%s" opacity="%.3f" stroke-width="%.2f"/>'%["".join(path),"none" if j<4 else "#85a581",.34 if j<4 else .83,1.0 if j<4 else 2.2])
	for j in 22:
		var v=center+Vector2(rng.randf_range(-.8,.8),rng.randf_range(-.4,.36))*scale
		var a=rng.randf_range(4,23)
		s.append('<path d="M%d %dl%d %d %d %dz" fill="#315d50" opacity=".58"/>'%[v.x,v.y,a,-a,a*.6,a])
		s.append('<path d="M%d %dl%d %d %d %d" fill="none" stroke="#fff7d6" stroke-width="1.6"/>'%[v.x,v.y,a,-a,a*.6,a])
	return "".join(s)

func _beast_svg()->String:
	return """
	<g stroke="#234c49" fill="#548573" stroke-width="2" stroke-linecap="round">
	<path d="M9 54C42 11 104 24 133 48S187 68 215 51L240 24Q249 8 222-3Q252-6 265 10Q286 1 313 17Q274 18 264 40C239 82 180 97 140 92Q77 100 37 84L4 68Z"/>
	<path d="M4 61Q53 76 101 59L140 73C99 130 12 90 4 61Z" fill="#dbe2bb"/>
	<path d="M15 64Q80 96 123 62M23 71Q75 104 115 69M37 81Q78 109 124 78M52 88Q86 104 114 87" fill="none"/>
	<path d="M87 58C133 61 121 108 202 106Q168 125 133 108L112 96Q92 77 87 58Z"/>
	<path d="M95 59Q122 105 169 112M114 50q33 6 41 21M66 38Q30 41 20 53M209 68Q230 60 240 44M249 33Q259 17 273 19" fill="none" stroke="#d8e4bf"/>
	<circle cx="57" cy="52" r="4.2" fill="#1b3533"/>
	<path d="M65 31Q67 4 40-10Q64-8 72 16Q67-27 100-40Q82-21 77 16Q91-20 135-7Q98-2 81 29" fill="none" stroke-width="3"/>
	<g fill="none" stroke-width="1.5"><path d="M0 95 Q32 86 54 102T115 108M17 100q24-2 37 7t48 3M213 82q26-2 44-11t40 0M219 90q28-4 56-16"/></g>
	</g>
	"""

func _ferry_svg()->String:
	return """
	<g fill="#97593b" stroke="#6e442b" stroke-width="2" stroke-linejoin="round">
	<path d="M0 123Q94 132 183 112L143 139 105 149H22Z"/>
	<path d="M4 129H151M12 139H104" stroke="#f4ce95"/>
	<path d="M28 121V86H84L121 117ZM95 122V96H125L147 120Z" fill="#e5c587"/>
	<path d="M81 120L79 4M132 116L128 40M51 108L43 36M13 96L81 28L165 110" stroke-width="3" fill="none"/>
	<path d="M77 24Q36 54 51 99L80 102ZM86 7L92 114 137 99Q138 31 86 7ZM135 49L140 93 173 87Z" fill="#b85837"/>
	<path d="M51 56L77 43M47 77L80 69M53 92L79 84M89 27L117 40M88 49L127 60M89 69L137 79M94 90L130 91" stroke="#f4d396"/>
	<path d="M79 10Q58 17 40 3L48 21 75 25Z"/>
	<path d="M2 157Q26 151 38 155T102 156T176 149M9 163Q31 159 59 163T120 160M144 148Q153 142 192 141" fill="none" stroke-width="1.7"/>
	</g>
	"""

func _geo(tall:bool):
	if _charts.has(tall): return _charts[tall]
	var rng=RandomNumberGenerator.new()
	rng.seed=100714
	var w=900 if tall else 1600
	var h=1080 if tall else 640
	var paths=PackedStringArray(['<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d"><g fill="none" stroke-linejoin="round">'%[w,h]])
	for i in 30:
		var pos=Vector2(735,178) if tall else Vector2(1435,135)
		var go=Vector2.from_angle(TAU*i/30)*2280
		paths.append('<path d="M%d %dl%d %d" stroke="#805133" stroke-width="1.4" opacity=".24"/>'%[pos.x,pos.y,go.x,go.y])
	for i in range(15):
		paths.append('<path d="M-30 %dq490 20 902 0T1660 %d" stroke="#4a6961" opacity=".32"/>'%[i*86+31,i*86+18])
		paths.append('<path d="M%d 0l-31 1190" stroke="#4a6961" opacity=".32"/>'%[i*133+71])
	for i in 130:
		var x=rng.randi_range(0,w)
		var y=rng.randi_range(0,h)
		paths.append('<path d="M%d %dq7 -9 16 0t16 0t16 0m-41 5q7 -7 16 0t16 0" stroke="#405c54" opacity=".31" stroke-width="1"/>'%[x,y])
	var ranges=[
		[64,44,205,75,-.05],[445,4,78,30,.12],[968,10,151,49,-.19],[1612,279,68,81,0],
		[1493,615,182,78,-.4],[1020,642,122,66,-.16],[522,589,113,59,.16],
		[327,585,26,24,.18],[23,427,54,117,.13],[866,249,48,29,.22],[1174,456,64,28,.23],
		[685,262,52,24,.05],[1255,85,52,62,-.5],[234,198,27,15,-.51]
	] if not tall else [
		[143,0,165,83,.14],[755,20,95,53,-.22],[768,1030,132,78,.38],[33,798,65,116,-.25],
		[111,463,33,69,.27],[19,265,56,43,.15],[882,682,44,100,-.04],[516,547,55,31,.22],
		[791,398,34,18,.15],[329,819,39,23,.03]
	]
	for q in ranges:
		paths.append(_island_svg(Vector2(q[0],q[1]),Vector2(q[2],q[3]),73,rng,q[4]))
	paths.append('<g transform="translate(81 %d) scale(.66)" opacity=".85">'%(986 if tall else 528)+_beast_svg()+'</g>')
	paths.append('<g transform="translate(%d %d) scale(.58)" opacity=".78">'%[663 if tall else 1140,887 if tall else 510]+_ferry_svg()+'</g>')
	paths.append('</g></svg>')
	var im=Image.new()
	if im.load_svg_from_string("".join(paths))!=OK: return null
	_charts[tall]=ImageTexture.create_from_image(im)
	return _charts[tall]

static func port_choice(p,index:int)->bool:
	# Number keys use chart positions, not the compact list of reachable
	# options. Enter can only depart from a numbered preview on this row.
	if p.screen!="run" or p.modal not in ["","port"] or p.v.d.get("stage")!="map":return false
	var d=p.v.d
	if d.floor<0 or d.floor>=d.rows.size():return false
	var row=d.rows[d.floor]
	var depart=index==-1
	if depart:
		if p.modal!="port" or p.overlay_index<0:return false
		index=p.overlay_index
	if index<0 or index>=row.size():return false
	var options=p.v.info().options
	for n in options.size():
		var opt=options[n]
		if opt.arg!=index or opt.action!="voy_node" or not opt.get("enabled",true):continue
		if depart:
			if not is_same(row[index],p.port_tip):return false
			p.close_overlay()
			p.act("choose",n)
		else:
			if p.modal=="":p.act("port",d.floor*10+index)
			else:p.port_tip=row[index]
			if p.modal!="port":return false
			p.overlay_index=index
		p.queue_redraw()
		return true
	return false

func _pt(row:int,col:int,n:int,total:int,tall:bool) -> Vector2:
	var sign_col=float(col)-(n-1)*.5
	var t=float(row)/(total-1)
	if tall:
		var x=450+sign_col*265+sin(row*2.13+1.4)*38
		var y=230+848*t+sin(row*3.8+col*1.87)*7
		return Vector2(x,y)
	# Keep one axis per station. A row must not wander into a neighbour's
	# text or input area even on a chart with three berths at all nine forks.
	var x=134+1328*t+sin(row*4.61)*6
	if total>=10:
		x=119.+149.3*row+sin(row*4.61)*2.
		if row==total-1:x+=14.
	var y=417+sign_col*(159. if n==3 else 211.)+sin(row*1.7)*8.
	return Vector2(x,y)

func _trail(p,a:Vector2,b:Vector2,tall:bool,mode:int):
	var tangent=b-a
	var delta=Vector2(0,tangent.y*.35) if tall else Vector2(tangent.x*.35,0)
	var control1=a+delta+Vector2.from_angle(a.x*.05+a.y*.02)*22
	var control2=b-delta+Vector2.from_angle(b.y*.05+b.x*.02)*19
	var pts=PackedVector2Array()
	for j in 19:
		pts.append(a.bezier_interpolate(control1,control2,b,j/18.0))
	var color=Color("563b28ab") if mode==0 else SEAL
	if mode==1:
		color=Color("29716b")
	p.draw_polyline(pts,Color("fff5c881" if mode==0 else "ffe9b4cb"),4 if mode==0 else 8,true)
	if mode==2:
		p.draw_polyline(pts,color,4.5,true)
	else:
		for i in range(0,18,2):
			p.line(pts[i],pts[i+1],color,2.6 if mode==0 else 4.5)
	if mode>0:
		var m=pts[9]
		var v=(pts[10]-pts[8]).normalized()*10
		var y=v.orthogonal()*.7
		p.poly(PackedVector2Array([m+v,m-v+y,m-v*.65,m-v-y]),color)

const Mist=preload("res://scripts/mist_chart.gd")
const BASE_INK=Color("020817")
var _emblems={}

func marker(p,node:Dictionary,c:Vector2,radius:float):
	var boss=node.kind=="boss"
	var elite=node.kind=="elite"
	var slot=Mist.index(node)
	var index=slot-8 if boss else slot
	var cols=6 if boss else 4
	var sheet="seaemblems" if boss else "waymarks"
	var tex=p._tex(sheet)
	if index<0 or tex==null:
		push_error("Missing chart emblem "+str(slot))
		return
	var r=radius-3
	var line=Color("a96923") if boss else (Color("a53619") if elite else Color("765127"))
	p.dot(c+Vector2(1,2.6),radius+2,Color("31190762"))
	p.dot(c,radius+1.,line)
	p.dot(c,radius-.7,GILT)
	p.dot(c,radius-2.,BASE_INK)
	if not _emblems.has(slot):
		var area=Vector2(1./cols,1./3.)
		var origin=Vector2(index%cols,floori(float(index)/cols))*area
		var cell=Rect2(origin,area)
		var inset=([.88,1.,1.,1.,.91,.98,.99,.93][index] if not boss else [.92,.94,.84,.91,.94,.80,.92,.91,.88,.91,.87,.89,.91,.91,.88,.92,.89,.90][index])
		var points=PackedVector2Array()
		var uv=PackedVector2Array()
		for j in 60:
			var axis=Vector2.from_angle(TAU*j/60.)
			var edge=axis*minf(.992,inset*.984/maxf(absf(axis.x),absf(axis.y)))
			points.append(edge)
			uv.append(cell.get_center()+edge*area*(.5/inset))
		_emblems[slot]=[points,uv]
	var plate=_emblems[slot]
	p.draw_polygon(Transform2D(0,Vector2.ONE*r,0,c)*plate[0],PackedColorArray([Color.WHITE]),plate[1],tex)
	if boss:
		p.draw_arc(c,radius+4.5,0,TAU,60,SEAL,2.,true)
		for i in 8:
			var pt=c+Vector2.from_angle(TAU*i/8.)*(radius+5.)
			p.diamond(pt,5.,SEAL)
			p.diamond(pt,2.8,GILT)
	elif elite:
		for direction in [-1.,1.]:
			var at=c+Vector2(radius*direction,0)
			p.diamond(at,5.8,SEAL)
			p.diamond(at,3.1,GILT)

func _pin(p,c:Vector2,node:Dictionary,focus:bool,done:bool,future:bool,row:int,idx:int,index:int):
	var boss=node.kind=="boss"
	var radius=(48. if p.portrait else 64.) if boss else (35. if p.portrait else 38.)
	var edge=radius+14.
	var hitrect=Rect2(c-Vector2.ONE*edge,Vector2.ONE*edge*2.)
	var hovered=p.hover(hitrect) and (focus or future)
	var r=radius+(2. if hovered else 0.)
	var masked=Mist.visible(node)
	if focus:
		var wave=1.5*sin(p.t*2.72) if p._motion else 0.
		p.dot(c,r+10.,Color("ffedbfce"))
		p.draw_arc(c,r+9.+wave,0,TAU,60,Color("ac392bcf"),2.6,true)
		for side in [-1,1]:
			p.diamond(c+Vector2((r+11.)*side,0),5.5,SEAL)
		p.poly(PackedVector2Array([c+Vector2(-10,-r-24),c+Vector2(10,-r-24),c+Vector2(0,-r-11)]),SEAL)
	marker(p,masked,c,r)
	if done:
		p.dot(c,r-2.,Color("d6b174bc"))
		_wax(p,c,r*.81,"到")
	elif not focus and not future:
		p.dot(c,r+2.,Color("e3c58a86"))
	if focus:
		var pos=c+Vector2(-r*.84,-r*.68)
		p.dot(pos,16.5,GILT)
		p.dot(pos,14.,SEAL)
		p.txt(Rect2(pos-Vector2(13,15),Vector2(26,30)),str(idx+1),21,CREAM,1,true)
		p.hit(hitrect,"choose",index)
	elif future and p.modal!="chart":
		p.hit(hitrect,"port",row*10+idx)

func chart(p,info):
	var overlay=p.modal=="chart"
	var tall=p.portrait
	var d=p.v.d
	var bottom=1168 if tall else 716
	var line=info.get("shore_line","")
	var effect=info.get("shore_effect","")
	var slip=0. if line.is_empty() else (74. if tall else 56.)
	p.draw_rect(Rect2(0,0,p.w,p.h),CABIN[d.hero])
	var sea=Rect2(21,91 if tall else 77,p.w-42,bottom-slip-(91 if tall else 77))
	_torn(p,sea,158+d.map_id,LETTERHEAD[d.hero])
	var tile=_geo(tall)
	if tile!=null: p.draw_texture_rect(tile,sea,false,Color(1,1,1,.76))
	for i in [0,1,2]:
		var rect=sea.grow(-9-i*4)
		p.draw_rect(rect,Color("774c2b85"),false,1.3 if i!=1 else 2.8)
	for j in 38:
		var x=sea.position.x+20+(sea.size.x-40)*j/37
		var len=11 if j%4==0 else 5
		p.line(Vector2(x,sea.end.y-10),Vector2(x,sea.end.y-10-len),SEPIA,1.4)
		p.line(Vector2(x,sea.position.y+10),Vector2(x,sea.position.y+10+len),SEPIA,1.4)
	var desk=Vector2(775,170) if tall else Vector2(1493,150)
	_medal(p,desk,43)
	_badge(p,desk,37)
	_badge(p,sea.get_center(),184 if tall else 214,.15)
	_border(p,sea.grow(-16),true)
	var hmeta=Rect2(59,116 if tall else 102,250,62)
	_ribbon(p,hmeta,LACQUER[d.hero],METAL[d.hero])
	_brush(p,hmeta.grow(-7),info.title,40,CREAM)
	var hint="第 %d / %d 站"%[mini(d.floor+1,info.rows.size()),info.rows.size()]
	if overlay:hint+="   ·   本章航线"
	else:hint+="   ·   点击亮起的图标前往"
	p.txt(Rect2(321,104,422,52),hint,23,INK,0,true)
	if overlay:p.txt(Rect2(780,104,611,52),"按住右键画线，画错了按 Ctrl+Z 撤销",24,SEPIA,2)
	if not overlay:p.itinerary.tools(p,self,false)
	var rows=info.rows
	var route=info.path
	var locs=[]
	var legal={}
	for i in info.options.size():
		legal[info.options[i].arg]=i
	for i in rows.size():
		var column=[]
		for j in rows[i].size():
			var loc=_pt(i,j,rows[i].size(),rows.size(),tall)
			if slip>0:
				loc.y-=slip*clampf((loc.y-225.)/858.,0.,1.) if tall else 14.
			column.append(loc)
		locs.append(column)
	for pass_id in range(2):
		for i in rows.size()-1:
			for j in rows[i].size():
				var is_prev= i<route.size() and route[i]==j
				var edges=rows[i][j].next.duplicate()
				if is_prev and i+1<route.size() and route[i+1] not in edges:
					edges.append(route[i+1])
				for c in edges:
					var mode=0
					if is_prev and i+1==d.floor: mode=1
					if is_prev and i+1<route.size() and c==route[i+1]: mode=2
					if int(mode>0)!=pass_id:continue
					_trail(p,locs[i][j],locs[i+1][c],tall,mode)
	p.itinerary.render(p)
	for i in rows.size():
		for j in rows[i].size():
			var active=i==d.floor and legal.has(j)
			var done=i<route.size() and route[i]==j
			_pin(p,locs[i][j],rows[i][j],active,done,i>=d.floor if overlay else i>d.floor,i,j,legal.get(j,-1))
			if overlay and done and i==route.size()-1:
				var r=75. if rows[i][j].kind=="boss" else 49.
				p.draw_arc(locs[i][j],r,0,TAU,54,COAST,4.,true)
				p.diamond(locs[i][j]-Vector2(0,r+4),9,COAST)
	if overlay:
		p.hits.clear()
		_headline(p,p.w,84)
		_brush(p,Rect2(545,10,510,58),"航 海 图",39,CREAM)
		_small_button(p,Rect2(1410,12,155,56),"返回","back")
		p.shade(Rect2(0,bottom,p.w,p.h-bottom),LACQUER[d.hero].darkened(.30),CABIN[d.hero])
		p.itinerary.tools(p,self,true)
		return
	_header(p,"航 海 图",CHAPTERS[d.chapter-1])
	if slip>0:
		# The ink dries beneath the chart, leaving every landing target available.
		var middle=bottom-slip*.5
		var fs=29 if tall else 26
		var amount_width=0. if effect.is_empty() else minf(248.,p._width(effect,fs-3)+36.)
		var message=Rect2(39,bottom-slip+2,p.w-78-amount_width,slip-4)
		p.txt(message,line,fs,CREAM,1)
		if amount_width>0:
			var x=message.end.x
			p.diamond(Vector2(x,middle),6,GILT)
			p.txt(Rect2(x+14,message.position.y,amount_width-12,slip-4),effect,fs-3,GILT,1,true)
	# Lower ledge lists all currently reachable landing choices.
	p.shade(Rect2(0,bottom,p.w,p.h-bottom),LACQUER[d.hero].darkened(.30),CABIN[d.hero])
	p.line(Vector2(0,bottom+3),Vector2(p.w,bottom+3),GILT,2.3)
	var count=info.options.size()
	p.txt(Rect2(45,bottom+7,p.w-90,49),info.text,24,GILT,1)
	for j in count:
		var opt=info.options[j]
		var caption=str(opt.arg+1)+"  "+opt.label if not tall else opt.label
		if opt.get("detour",false):caption="近道 · "+caption
		var width=(p.w-110)/count
		var step = minf(150,356.0/count)
		var at=Rect2(46,bottom+56+(356-step*count)*.5+j*step,810,step-3) if tall else Rect2(56+j*width,bottom+52,width-6,112)
		if p.hover(at):
			p.shade(at,Color("ebc77c22"),Color("edc17d07"))
		if j:
			if tall: p.line(at.position,Vector2(at.end.x,at.position.y),Color("b8946096"),1)
			else: p.line(at.position+Vector2(0,16),Vector2(at.position.x,at.end.y-12),Color("b8946096"),1.3)
		var cy=at.get_center().y
		var x=at.position.x
		var masked=Mist.visible(opt)
		caption=str(opt.arg+1)+"  "+masked.label
		if opt.get("detour",false):caption+="   ·   近道"
		var width_needed=p._width(caption,31)+104.
		var x0=at.get_center().x-width_needed*.5
		marker(p,masked,Vector2(x0+30,cy),41.)
		p.txt(Rect2(x0+91,cy-33,at.end.x-x0-133,66),caption,31,CREAM,0,true)
		_chevron(p,Vector2(at.end.x-30,cy),14,GILT)
		p.hit(at,"choose",j)

func _choice_bar(p,r:Rect2,label:String,highlighted:bool):
	_ribbon(p,r,Color("ac392b") if highlighted else LACQUER[p.v.d.hero],METAL[p.v.d.hero])
	_small_mark(p,Vector2(r.position.x+36,r.get_center().y),15,METAL[p.v.d.hero])
	p.txt(Rect2(r.position+Vector2(20,5),r.size-Vector2(68,10)),label,28,CREAM,1,true)
	_chevron(p,r.end-Vector2(40,r.size.y*.5),17,GILT)

func region(p,info):
	var d=p.v.d
	var tall=p.portrait
	var chosen=0
	if info.options.size()>1:chosen=Mist.sea(d.seed_value,d.chapter)%2
	var id=info.options[chosen].map_id
	var zone=p.v.region(id)
	var h=813. if tall else 571.
	p.draw_rect(Rect2(0,0,p.w,p.h),CABIN[d.hero])
	p.picture(Rect2(0,72,p.w,h),"sea"+str(id))
	p.shade(Rect2(0,72,p.w,138),Color("091931ad"),Color("07162500"))
	p.shade(Rect2(0,h-224,p.w,296),Color("09192400"),Color("040d1bd4"))
	var sky=Rect2(78,h-172,p.w-156,110)
	_brush(p,sky.grow(2),zone.name,79,Color("082032dd"),0)
	_brush(p,sky,zone.name,78,CREAM,0)
	p.txt(Rect2(84,h-68,p.w-168,51),zone.subtitle,31,GILT,0,true)
	var letter=Rect2(28,h+31,p.w-56,p.h-h-56)
	_torn(p,letter,431+id,LETTERHEAD[d.hero])
	_border(p,letter,true)
	var endorsed=not zone.boon.is_empty()
	if tall:
		p.wrap(letter.grow_individual(-52,-56,-52,-368 if endorsed else -195),info.text+"\n"+zone.text,32,INK,0)
		if endorsed:p.txt(Rect2(79,p.h-304,p.w-158,78),zone.boon,31,BLUE,1,true)
	else:
		p.wrap(Rect2(86,h+84,842,145),info.text+"\n"+zone.text,26,INK,0)
		p.line(Vector2(997,h+70),Vector2(997,p.h-70),Color("a86c3c69"),1.6)
		if endorsed:p.txt(Rect2(1043,h+69,468,70),zone.boon,26,BLUE,1,true)
	var bar=Rect2(109,p.h-174,p.w-218,92) if tall else Rect2(1050,h+156 if endorsed else h+111,459,83)
	_choice_bar(p,bar,"启航",p.hover(bar))
	p.hit(bar,"choose",chosen)
	_header(p,info.title,info.subtitle)

func _specimen(p,c:Vector2,id:int,radius:float):
	# 铜质舷窗中的图鉴标本，按图集每格的真实边界采样。
	var edge=[0,309,620,920,1278]
	var tex=p._tex("objects")
	if tex==null:
		_medal(p,c,radius)
		return
	var row=floori(id/4.0)
	var size=tex.get_size()
	var origin=Vector2((id%4+.5)*size.x/4.0,(edge[row]+edge[row+1])*.5)
	var extent=minf(size.x/4.,edge[row+1]-edge[row])*.49
	_porthole(p,c,radius,tex,origin,extent)

func _shore_memory(p,c:Vector2,id:int,radius:float):
	var page=id-Shore.FIRST
	var chart=0 if page<3 else 1
	var tex=p._tex(ALONGSHORE[chart])
	if tex==null:
		push_error("Missing story painting "+str(id))
		return
	var size=tex.get_size()
	var cell=size/Vector2(3,1 if chart==0 else 3)
	var row=0 if page<3 else floori(page/3.)-1
	var origin=Vector2(page%3+.5,row+.5)*cell
	_porthole(p,c,radius,tex,origin,minf(cell.x,cell.y)*.487)
	if page==1:
		# 两张作业各有一个月字。保留纸缝，留到孩子们揭晓怎么拼。
		for j in 2:
			var at=c+radius*[Vector2(-.32,.19),Vector2(.203,.275)][j]
			_tilt(p,at,.19 if j==0 else .103)
			p.brush(Rect2(at-Vector2(32,32),Vector2(64,64)),"月",39 if j==0 else 36,Color("392329e8"))
			_reset(p)

func _porthole(p,c:Vector2,radius:float,tex:Texture2D,origin:Vector2,extent:float):
	var size=tex.get_size()
	var pts=PackedVector2Array()
	var uv=PackedVector2Array()
	for i in 84:
		var d=Vector2.from_angle(TAU*i/84.0)
		pts.append(c+d*(radius-7))
		uv.append((origin+d*extent)/size)
	p.dot(c+Vector2(4,7),radius+6,Color("35180893"))
	p.dot(c,radius+2,Color("9b5b32"))
	p.draw_polygon(pts,PackedColorArray([Color.WHITE]),uv,tex)
	for a in [radius-9,radius+4]:
		p.draw_arc(c,a,0,TAU,96,GILT,2.1,true)
	for i in 24:
		var spot=c+Vector2.from_angle(TAU*i/24.0)*(radius-3)
		p.dot(spot,3.5,Color("60321a"))
		p.dot(spot-Vector2.ONE,2.4,GILT)
	for i in [-1,1]:
		var corner=c+Vector2(i*radius,0)
		p.diamond(corner,18,Color("724223"))
		p.diamond(corner,12,GILT)
		p.diamond(corner,6,SEAL)

func _letter(p,center:Vector2,size:float):
	var r=Rect2(center-Vector2(1,.56)*size*.5,Vector2(1,.56)*size)
	var a=r.position
	var b=r.end
	_tilt(p,center,-.14)
	_torn(p,r.grow(-6),739,Color("f5ca85"))
	p.poly(PackedVector2Array([a,Vector2(center.x,center.y+13),Vector2(a.x,b.y)]),Color("d9a861"))
	p.poly(PackedVector2Array([Vector2(b.x,a.y),Vector2(center.x,center.y+13),b]),Color("d9a861"))
	p.poly(PackedVector2Array([Vector2(a.x,b.y),center-Vector2(0,14),b]),Color("f7d495"))
	p.line(Vector2(a.x,b.y),center-Vector2(0,14),Color("a45f2b"),2.4)
	p.line(b,center-Vector2(0,14),Color("a45f2b"),2.4)
	p.poly(PackedVector2Array([a,Vector2(b.x,a.y),center+Vector2(0,30)]),Color("ffe2ab"))
	p.line(a,center+Vector2(0,30),SEPIA,2.4)
	p.line(Vector2(b.x,a.y),center+Vector2(0,30),SEPIA,2.4)
	_badge(p,center+Vector2(0,8),size*.141)
	_reset(p)

func _talent_order(p,r:Rect2,opt:Dictionary):
	# 旧存档可能停在领悟页。按选项的原编号读现行文字，不改保存的选项。
	var talent=p.book.talent(p.v.d.hero,p.v.d.chapter,opt.arg)
	var x=r.position.x+142.
	var y=r.position.y
	var width=r.size.x-201.
	p.txt(Rect2(x,y+12,width,52),talent.name,38,INK,0,true)
	p.line(Vector2(x,y+70),Vector2(x+width,y+70),Color(SEPIA,.34),1.5)
	# 每句话的第一处逗号分开动作与收益。小本生意有两个独立的条件。
	var clauses=talent.text.split("。",false)
	var pairs=[]
	var column=0.
	for clause in clauses:
		var pair=clause.split("，",true,1)
		pairs.append(pair)
		column=maxf(column,p._width(pair[0],29)+22.)
	for j in pairs.size():
		var pair=pairs[j]
		var row=y+79+j*48.
		var beside=pairs.size()>1
		p.txt(Rect2(x,row,column if beside else width,44),pair[0],29 if beside else 31,SEAL,0)
		if pair.size()>1:
			var dx=column if beside else 0.
			p.txt(Rect2(x+dx,row+(0 if beside else 48),width-dx,44),pair[1]+"。",28,INK,0)

# 签条左半只供查看。付款和领取都从右侧的独立朱印进入。
func _offer_icon(p,r:Rect2,which:Dictionary):
	if which.kind=="relic":
		p.relic_art(r,which.id)
	else:
		var face=p.book.card(which.id)
		var frame=Rect2(r.position+Vector2(0,r.size.y*.16),Vector2(r.size.x,r.size.y*.68))
		p.box(frame.grow(2.5),Color("312424"),SEPIA,3,1.5)
		p.card_art(frame,face.hero,face.art)

func _offer_order(p,r:Rect2,opt:Dictionary,index:int,offers:Array):
	var x=r.position.x
	var y=r.position.y
	var ink=LACQUER[p.v.d.hero]
	_torn(p,r,150+index*800,LETTERHEAD[p.v.d.hero] if opt.enabled else Color("e2d4b8"))
	_border(p,r,true)
	var action=Rect2(r.end.x-130,y+22,108,r.size.y-44)
	var w=action.position.x-x-40
	var price=p.v._price_on_slip(Shore.entry(p.v.d,p.v.d.page.event_id)[2][index][3])
	var glow=p.hover(action) and opt.enabled
	p.box(action,ink.lightened(.10) if glow else (ink if opt.enabled else Color("81735f")),Color("bf8742"),8,2.)
	p.box(action.grow(-5.),Color.TRANSPARENT,Color(CREAM,.5),5,1.)
	p.txt(action.grow(-7.),"选这个" if opt.enabled else ("邮贝不足" if price.begins_with("付") else "生命不足"),26,CREAM,1,true)
	p.hit(action,"choose",index,opt.enabled)
	p.txt(Rect2(x+24,y+9,w,45),opt.label,27,INK,0,true)
	p.line(Vector2(x+25,y+55),Vector2(x+w+23,y+55),Color(SEPIA,.48),1.)
	var row=Rect2(x+20,y+59,w+8,r.size.y-71)
	if offers.is_empty():
		p.wrap(row.grow_individual(-5,-4,-8,-5),opt.desc,24,COAST,0)
	elif offers.size()==1:
		var prize=offers[0]
		var card=prize.kind=="card"
		if p.hover(row):p.box(row,Color("77441114"),Color(SEPIA,.42),6.,1.4)
		var slot=Rect2(row.position+Vector2(5,1),Vector2(82,70))
		_offer_icon(p,slot,prize)
		p.txt(Rect2(slot.position.x,slot.end.y-2,82,30),"看详情",18,SEAL,1,true)
		var info=Rect2(row.position+Vector2(99,0),Vector2(row.size.x-107,32))
		var label="信物"
		if card:
			var face=p.book.card(prize.id)
			label=["刃","潮","星"][face.suit]+"牌 · %d能"%face.cost
		p.txt(info,prize.name+"   "+label,22,SEAL,0,true)
		var rules=Rect2(info.position+Vector2(0,33),Vector2(info.size.x,row.size.y-35))
		if card:p.wrap(rules,prize.text,20,COAST,0)
		else:p.relic_terms.effect(p,rules,prize.text,20,COAST,0)
		p.hit(row,"shore_detail",index*3)
	else:
		var text="卡牌三选一" if offers[0].kind=="card" else "信物三选一"
		p.txt(Rect2(row.position+Vector2(5,0),Vector2(w-7,31)),(price+"  ·  " if price!="" else "")+text+"    点图看效果",20,SEAL if price!="" else COAST,0)
		var step=row.size.x/3.
		for j in 3:
			var cell=Rect2(row.position+Vector2(j*step,34),Vector2(step-5,row.size.y-37))
			var hot=p.hover(cell)
			p.box(cell,Color("fdf3d1") if hot else Color("8b502012"),SEAL if hot else Color(SEPIA,.46),5,1.3)
			_offer_icon(p,Rect2(cell.position+Vector2(5,6),Vector2(54,cell.size.y-12)),offers[j])
			p.txt(cell.grow_individual(-63,-2,-4,-2),offers[j].name,20,INK,1,true)
			p.hit(cell,"shore_detail",index*3+j)

func _choice_order(p,r:Rect2,opt:Dictionary,index:int,seq:int,letter:bool):
	if opt.action=="voy_event":
		var offers=p.v.event_offer(index)
		if not offers.is_empty() or not p.v.event_offer(0).is_empty() or not p.v.event_offer(1).is_empty() or not p.v.event_offer(2).is_empty():
			_offer_order(p,r,opt,index,offers)
			return
	var target=r
	var hovered=p.hover(r) and opt.enabled
	var ink=INK if opt.enabled else Color("615039")
	var tint=LACQUER[p.v.d.hero].darkened(seq*.104) if opt.enabled else Color("7a725f")
	var cut= (-.019 if seq==0 else (.012 if seq==1 else -.008))
	if hovered:
		r.position.x-=9
		r.position.y-=4
	_tilt(p,r.get_center(),cut)
	_torn(p,r,150+seq*800,Color("ffebba") if hovered else (LETTERHEAD[p.v.d.hero] if opt.enabled else Color("c5bb9d")))
	_border(p,r,true)
	p.line(r.position+Vector2(17,11),Vector2(r.position.x+17,r.end.y-12),Color(tint,.68),2.2)
	p.line(r.position+Vector2(23,12),Vector2(r.position.x+23,r.end.y-11),Color(tint,.46),1.2)
	var badge=r.position+Vector2(80,r.size.y*.5)
	if p.v.d.hero==0:
		_wax(p,badge,37,opt.label.left(1) if letter else NUMBERS[seq],tint)
	else:
		p.dot(badge,38,tint)
		p.draw_arc(badge,34,0,TAU,48,CREAM,2,true)
		match p.v.d.hero:
			1:
				for j in 8:
					var dir=Vector2.from_angle(TAU*j/8)
					p.line(badge+dir*32,badge+dir*43,tint,5)
					p.dot(badge+dir*41,4,Color("b5763c"))
			2:
				p.draw_arc(badge,44,-1.2,3.4,43,tint,2,true)
				p.diamond(badge-Vector2(25,35),10,tint)
				p.dot(badge+Vector2(-6,46),6,tint)
			3:
				for j in 4:
					var spot=badge+Vector2.from_angle(-2.43+j*.55)*47
					p.dot(spot,10,tint)
		p.txt(Rect2(badge-Vector2(25,27),Vector2(50,54)),opt.label.left(1) if letter else NUMBERS[seq],32,CREAM,1,true)
	var x=r.position.x+142
	var width=r.size.x-201
	var y=r.position.y
	var cost=" · %d 邮贝"%opt.price if opt.has("price") else ""
	if opt.action=="voy_talent":
		_talent_order(p,r,opt)
	elif opt.action=="voy_event":
		var paid=opt.desc.begins_with("付") or opt.desc.begins_with("失去")
		var detail=opt.desc
		if not opt.enabled and paid:detail+=(" · 邮贝不足" if detail.begins_with("付") else " · 生命不足")
		var quiet=detail.is_empty()
		p.txt(Rect2(x,y+(0 if quiet else 12),width,r.size.y*(1. if quiet else .52)),opt.label,36 if quiet else 34,ink,0,true)
		if not quiet:
			var price_ink=(Color("8f2a22") if paid else Color("235552")) if opt.enabled else Color("675546")
			p.txt(Rect2(x,y+r.size.y*.56,width,r.size.y*.34),detail,26,price_ink,0)
	else:
		p.txt(Rect2(x,y+14,width,r.size.y*.37),opt.label+cost,32,ink,0,true)
		p.wrap(Rect2(x,y+r.size.y*.45,width,r.size.y*.47),opt.desc,25,Color("513623") if opt.enabled else Color("5b503e"))
	if opt.enabled:
		_chevron(p,Vector2(r.end.x-32,badge.y),12,tint)
	_reset(p)
	p.hit(target,"choose",index,opt.enabled)

func _lampfish(p,center:Vector2,frame:int,tall:bool):
	var radius=143. if tall else 158.
	var c=center-Vector2(0,17 if tall else 6)
	var rise=(sin(p.t*1.65)*4. if frame!=0 and p._motion else 0.)
	# The ceramic bowl rests on the lower rim. The two swimming poses float.
	p.dot(c+Vector2(3,6),radius+7,Color("291c169a"))
	p.dot(c,radius+4,Color("654031"))
	p.dot(c,radius,Color("113243"))
	for i in 10:
		p.dot(c-Vector2(0,i*3.),radius*(1.-.085*i),Color("59bbbc0d"))
	for edge in [1.,.96,.86]:
		p.draw_arc(c,radius*edge,0,TAU,96,Color(GILT,.9 if edge>.9 else .42),2.5,true)
	for side in [-1,1]:
		var tip=c+Vector2(side*radius,0)
		p.diamond(tip,15,SEPIA)
		p.diamond(tip,10,GILT)
		p.diamond(tip,5,SEAL)
	var side=radius*2.18
	var origin=c-Vector2.ONE*side*.5+Vector2([-4.,5.,0.][frame],rise)
	p.picture(Rect2(origin,Vector2.ONE*side),"lampfish",frame,3,1,true,1.)

func story(p,info):
	var tall=p.portrait
	var d=p.v.d
	p.scene_art(Rect2(0,0,p.w,p.h),d.map_id)
	p.shade(Rect2(0,0,p.w,p.h),Color("0a131835"),Color("071627d6"))
	if not tall:
		p.shade(Rect2(460,0,1140,900),Color("15161a00"),Color("050f1cbb"),true)
	var main=[]
	var tail=[]
	for i in info.options.size():
		if info.options[i].get("foot",false): tail.append(i)
		else: main.append(i)
	var paper=Rect2(59,452,775,370) if tall else Rect2(62,492,694,354)
	var cx=paper.get_center().x
	var y=paper.position.y
	var focus=Vector2(cx,302 if tall else 287)
	var motif=info.kind
	if not tall:
		_banner(p,Vector2(88,209),61,80)
	elif motif!="story":
		_banner(p,Vector2(108,213),69,96)
	if motif=="story":
		p.enemy_art(Rect2(focus-Vector2(227,188),Vector2(465,403)),info.enemy)
	elif motif=="letter":
		_letter(p,focus,392)
	elif motif=="camp" or motif=="drift":
		_specimen(p,focus-Vector2(0,14),13 if motif=="camp" else 3,156 if tall else 167)
	elif motif=="bounty":
		_specimen(p,focus-Vector2(0,14),[8,1,6,15,9][info.payout],156 if tall else 163)
	elif motif=="event" and info.get("event_id",-1) in [16,17,18]:
		_lampfish(p,focus,info.event_id-16,tall)
	elif motif=="event" and Shore.is_page(info.get("event_id")):
		_shore_memory(p,focus-Vector2(0,14),info.event_id,156 if tall else 172)
	elif motif=="event" and info.get("event_id",12) not in range(12,16):
		var samples=[8,6,1,9,10,15,2,2,10,11,0,6,1,1,1,1,4,4,3,1,5,9,14,6]
		_specimen(p,focus-Vector2(0,14),samples[info.event_id%samples.size()],156 if tall else 163)
	else:
		if motif=="talent":
			_medal(p,focus,167)
		p.hero_art(Rect2(focus-Vector2(230,183),Vector2(460,403)),d.hero)
	_tilt(p,paper.get_center(),-.035)
	_torn(p,paper,342,LETTERHEAD[d.hero],1.4)
	_border(p,paper,true)
	p.draw_rect(paper.grow(-13),Color("9b654c83"),false,1.4)
	p.draw_rect(paper.grow(-19),Color("9b654c53"),false,1.0)
	p.line(Vector2(cx-254,y+134),Vector2(cx+254,y+134),Color("995a399e"),1.5)
	p.diamond(Vector2(cx,y+134),5,SEAL)
	p.txt(Rect2(paper.position.x+45,y+26,paper.size.x-90,43),info.subtitle,22,SEPIA)
	_brush(p,Rect2(paper.position.x+47,y+61,paper.size.x-94,68),info.title.replace(" · ","  "),52,Color("392e25"))
	p.wrap(Rect2(paper.position.x+57,y+145,paper.size.x-114,paper.size.y-180),info.text,27,INK)
	_badge(p,Vector2(paper.end.x-34,y+23),60)
	_reset(p)
	var top_y=859 if tall else 130
	var end_y=p.h-(142 if tail.size() else 67)
	var step=minf(200 if tall else 199,(end_y-top_y)/main.size())
	if motif=="talent":step=222.
	var start_y=top_y+(end_y-top_y-step*main.size())*.5
	var rw=777 if tall else 670
	var dx=60 if tall else 838
	for j in main.size():
		var i=main[j]
		var r=Rect2(dx+[0,19,5][j],start_y+j*step,rw-[0,41,14][j],step-27)
		if motif in ["talent","event"]:r=Rect2(dx,start_y+j*step,rw,step-27)
		_choice_order(p,r,info.options[i],i,j,motif=="letter")
	for k in tail.size():
		var i=tail[k]
		var opt=info.options[i]
		var bx=dx+rw*.5+(k-(tail.size()-1)*.5)*330
		var bar=Rect2(bx-154,p.h-124,308,73)
		_choice_bar(p,bar,opt.label,p.hover(bar))
		p.hit(bar,"choose",i,opt.enabled)
	_header(p,CHAPTERS[d.chapter-1]+" · "+p.v.region(d.map_id).name,"第 %d / %d 站"%[d.floor+1,d.get("stations",8)])
