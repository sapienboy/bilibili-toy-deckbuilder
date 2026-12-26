extends RefCounted
## 航路、海域与信件共用纸张纤维和铜件。墨迹与地形按海域预印，航迹根据本局选择描绘。
const Fight=preload("res://scripts/fight.gd")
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
		p.txt(Rect2(width-530,15,207,46),sub,20,Color("e6cb93"),1)
	else:
		p.txt(Rect2(coin.x+22,3,106,37),CHAPTERS[d.chapter-1],23,GILT,0)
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

func _pt(row:int,col:int,n:int,total:int,tall:bool) -> Vector2:
	var sign_col=float(col)-(n-1)*.5
	var t=float(row)/(total-1)
	if tall:
		var x=450+sign_col*265+sin(row*2.13+1.4)*38
		var y=230+848*t+sin(row*3.8+col*1.87)*7
		return Vector2(x,y)
	var x=134+1328*t+sin(row*4.61+col*3.02)*14
	var y=414+sign_col*155+sin(row*1.7+col*.78)*24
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

func _glyph(p,c:Vector2,kind:String,col:Color):
	if kind=="dock":
		p.draw_arc(c-Vector2(0,14),5,0,TAU,20,col,2.8,true)
		p.line(c-Vector2(0,9),c+Vector2(0,16),col,3.8)
		p.line(c-Vector2(10,6),c+Vector2(10,-6),col,3.4)
		p.draw_arc(c-Vector2(0,2),18,0,PI,24,col,3.3,true)
		for k in [-1,1]:
			var v=c+Vector2(17*k,-1)
			p.poly(PackedVector2Array([v+Vector2(0,-7),v+Vector2(-6,4),v+Vector2(6,4)]),col)
	elif kind=="ferry":
		p.poly(PackedVector2Array([c+Vector2(-20,6),c+Vector2(20,6),c+Vector2(11,15),c+Vector2(-11,15)]),col)
		p.line(c-Vector2(2,20),c+Vector2(-2,8),col,2.6)
		p.poly(PackedVector2Array([c+Vector2(-5,-14),c+Vector2(-5,2),c+Vector2(-18,2)]),col)
		p.poly(PackedVector2Array([c+Vector2(2,-18),c+Vector2(2,2),c+Vector2(17,2)]),col)
	elif kind=="event":
		p.icon_mail(c,41,col)
		p.dot(c+Vector2(0,6),6,SEAL)
		p.draw_arc(c+Vector2(0,6),5,0,TAU,20,GILT,1.3,true)
	elif kind=="camp":
		for i in [-1,1]:
			p.line(c+Vector2(-15,15*i*.34+14),c+Vector2(15,-15*i*.34+14),col,3.7)
		p.poly(PackedVector2Array([c+Vector2(-14,-2),c+Vector2(-8,-10),c+Vector2(-6,-3),c+Vector2(3,-24),c+Vector2(6,-10),c+Vector2(14,-13),c+Vector2(13,4),c+Vector2(6,8),c+Vector2(-8,7)]),col)
		p.poly(PackedVector2Array([c+Vector2(-5,7),c+Vector2(2,-7),c+Vector2(6,7)]),SEAL)
	elif kind=="shop":
		p.poly(PackedVector2Array([c+Vector2(-22,-1),c+Vector2(-15,-14),c+Vector2(15,-14),c+Vector2(22,-1)]),col)
		for j in 5:
			p.dot(c+Vector2((j-2)*8,0),4.3,col)
			p.line(c+Vector2((j-2)*8.5-4,-1),c+Vector2((j-2)*6-3,-13),BLUE,1.2)
		p.draw_rect(Rect2(c-Vector2(16,2),Vector2(32,18)),col,false,2.5,true)
		p.draw_rect(Rect2(c+Vector2(-5,6),Vector2(11,10)),col)
	elif kind=="chest":
		p.draw_rect(Rect2(c-Vector2(19,11),Vector2(38,25)),col,false,3,true)
		p.draw_arc(c+Vector2(0,-6),15,PI,TAU,30,col,2.5,true)
		p.line(c-Vector2(19,0),c+Vector2(19,0),col,3.2)
		p.diamond(c,6,col)

func _pin(p,c:Vector2,node:Dictionary,focus:bool,done:bool,future:bool,row:int,idx:int,index:int):
	var boss=node.kind=="boss"
	var elite=node.kind=="elite"
	var tall=p.portrait
	var radius= (48 if tall else 64) if boss else (34 if tall else 39)
	var label=node.label
	var location=node.desc.split(" · ")[0]
	var text=location if node.kind!="event" else (label if node.has("dock") else location)
	if done and node.kind=="event" and not node.has("dock"):
		text=preload("res://scripts/shore_events.gd").ENTRIES[node.event][0]
	if node.get("crossing",false) or elite:
		text=label+"·"+location
	if node.has("formation"):
		text=label+" · "+("双敌" if node.formation.size()==2 else "三敌")
	var length=168 if not tall else 181
	var label_height=33 if tall else 36
	var hitrect=Rect2(c-Vector2(length*.50,radius+3),Vector2(length,2*radius+label_height+10))
	var hovered=p.hover(hitrect) and (focus or future)
	var accent=Color("ae382a") if focus else (Color("1b4549") if future else Color("685543"))
	if done:
		accent=Color("a94430")
	var ground=Color("ffedbc") if focus or hovered else Color("eed39c")
	if focus:
		var wave=2+1.9*sin(p.t*3) if p._motion else 2
		p.draw_arc(c,radius+9+wave,0,TAU,56,Color("af34267f"),2.8,true)
		for angle in [PI,TAU]:
			p.diamond(c+Vector2.from_angle(angle)*(radius+12),5.5,accent)
		p.poly(PackedVector2Array([c+Vector2(-10,-radius-23),c+Vector2(10,-radius-23),c+Vector2(0,-radius-11)]),SEAL)
	p.dot(c+Vector2(1,5),radius+2,Color("4d301f41"))
	p.dot(c,radius+2,CREAM)
	p.dot(c,radius,accent)
	p.draw_arc(c,radius-3,0,TAU,48,Color("ffd185") if focus else Color("e6bd7c"),1.7,true)
	if node.has("enemy"):
		p.dot(c,radius-6,ground if not boss else Color("60342c"))
		if elite:
			for k in range(5):
				var at=c+Vector2.from_angle(PI+k*PI*.25)*(radius+3)
				p.diamond(at,6,SEAL)
		var ext=radius*(2.19 if not boss else 2.20)
		if hovered:
			ext+=6
		p.enemy_art(Rect2(c-Vector2(ext,ext)*.5,Vector2(ext,ext)),node.enemy)
		if node.has("formation") and not done:
			var total=node.formation.size()
			var pt=c+Vector2(radius*.84,-radius*.56)
			p.dot(pt,16,Color("f9d684"))
			p.dot(pt,14,Color("853021"))
			p.txt(Rect2(pt-Vector2(13,15),Vector2(26,30)),str(total),20,CREAM,1,true)
	else:
		_glyph(p,c,["dock","ferry"][node.dock] if node.has("dock") else node.kind,CREAM)
	if done:
		p.dot(c,radius-3,Color("e8be83be"))
		_wax(p,c,radius*.83,"到")
	# A small rice-paper label sits over the route rather than boxing in the illustration.
	var tw=minf(length,p._width(text,24)+29)
	var r=Rect2(c.x-tw*.5,c.y+radius-2,tw,label_height)
	var tone=accent if focus or hovered else Color("f6e3b2ed")
	p.poly(PackedVector2Array([r.position+Vector2(3,0), Vector2(r.end.x-2,r.position.y),r.end-Vector2(0,5),r.end-Vector2(5,0),Vector2(r.position.x,r.end.y),r.position+Vector2(5,18),r.position+Vector2(0,7)]),tone)
	p.txt(r.grow(-3),text,22 if tall else 23,CREAM if focus or hovered else (SEPIA if done else INK),1,focus or boss)
	if focus:
		p.hit(hitrect,"choose",index)
	elif future:
		p.hit(hitrect,"port",row*10+idx)

func chart(p,info):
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
	var desk=Vector2(775,170) if tall else Vector2(1440,177)
	_medal(p,desk,51 if tall else 68)
	_badge(p,desk,45 if tall else 60)
	_badge(p,sea.get_center(),184 if tall else 214,.15)
	_border(p,sea.grow(-16),true)
	var hmeta=Rect2(59,116 if tall else 102,250,62)
	_ribbon(p,hmeta,LACQUER[d.hero],METAL[d.hero])
	_brush(p,hmeta.grow(-7),info.title,40,CREAM)
	var details=Rect2(321,hmeta.position.y,373 if tall else 944,62)
	var hint="点守门人应战" if d.floor+1==info.rows.size() else "点红签出发"
	if not d.mail_id.is_empty():
		var next=Fight.parcel_card(d.deck,d.mail_id,d.mail_stars)
		var parcel_name="回执在途" if next.is_empty() else "在途 · "+p.book.card(next).name
		if tall:hint=parcel_name
		else:
			p.icon_mail(Vector2(967,133),25,SEAL)
			p.txt(Rect2(1000,107,273,53),parcel_name,25,SEAL,0,true)
	elif not tall:
		p.txt(Rect2(939,107,308,53),"点远处泊位可预览",23,SEPIA,2)
	p.txt(details,"第 %d / %d 站    ·    %s"%[d.floor+1,info.rows.size(),hint],24,INK,0,true)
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
				var start=225. if tall else 196.
				loc.y-=slip*clampf((loc.y-start)/(858. if tall else 407.),0.,1.)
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
	for i in rows.size():
		for j in rows[i].size():
			var active=i==d.floor and legal.has(j)
			var done=i<route.size() and route[i]==j
			_pin(p,locs[i][j],rows[i][j],active,done,i>d.floor,i,j,legal.get(j,-1))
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
		if opt.has("formation"):
			var n=opt.formation.size()
			var band_names=[]
			for k in n:
				var size=66 if n==2 else 60
				var xy=Vector2(x+3+41*(n-k-1),cy-size*.5+9*(k%2))
				p.enemy_art(Rect2(xy,Vector2.ONE*size),opt.formation[n-1-k])
			for id in opt.formation:band_names.append(p.book.enemy(id).name)
			var start=x+58+36*n
			var ww=at.end.x-start-48
			p.txt(Rect2(start,cy-47,ww,42),opt.label+"  ·  "+("双敌" if n==2 else "三敌"),28,GILT,0,true)
			p.wrap(Rect2(start,cy-2,ww,56),"、".join(band_names)+"  /  "+("多得14邮贝，不选牌" if n==2 else "升级牌三选一，无信物"),22,CREAM)
			_chevron(p,Vector2(at.end.x-30,cy),14,GILT)
			p.hit(at,"choose",j)
			continue
		if opt.get("kind")=="boss" and tall:
			p.enemy_art(Rect2(at.position.x-3,cy-95,171,194),opt.enemy)
			p.txt(Rect2(x+177,cy-100,at.size.x-239,57),"守门人 · "+p.book.enemy(opt.enemy).name,32,CREAM,0,true)
			p.wrap(Rect2(x+177,cy-34,at.size.x-239,80),p.book.enemy(opt.enemy).trait,26,Color("c9e0d4"),0)
			p.txt(Rect2(x+177,cy+59,at.size.x-239,45),"靠岸后可接委托",23,GILT,0)
			_chevron(p,Vector2(at.end.x-31,cy),16,GILT)
			p.hit(Rect2(at.position-Vector2(0,45),at.size+Vector2(0,90)),"choose",j)
			continue
		elif opt.has("enemy"):
			p.enemy_art(Rect2(x+15,cy-43,88,86),opt.enemy)
		else:
			if opt.kind=="event" and not opt.has("dock"):
				_badge(p,Vector2(x+57,cy),43)
			else:
				p.dot(Vector2(x+57,cy),36,CABIN[d.hero])
				p.draw_arc(Vector2(x+57,cy),34,0,TAU,40,METAL[d.hero],2,true)
				_glyph(p,Vector2(x+57,cy),["dock","ferry"][opt.dock] if opt.has("dock") else opt.kind,CREAM)
		p.txt(Rect2(x+119,cy-45,at.size.x-169,42),("近道 · " if opt.get("detour",false) else "")+opt.label,28,CREAM,0,true)
		p.wrap(Rect2(x+119,cy-4,at.size.x-170,55),opt.desc,22,Color("c9e0d4"))
		_chevron(p,Vector2(at.end.x-31,cy),14,GILT)
		p.hit(at,"choose",j)

func _slant_plan(p,id:int,idx:int,y:float,h:float):
	# 双景以不对称斜线拼合，中缝是指南针吊绳。竖屏直接分层呈现。
	var tex
	var atlas_area=Rect2(0,0,1,1)
	if p._tex("sea"+str(id))!=null:
		tex=p._tex("sea"+str(id))
	elif id%2==1:
		tex=p._tex("islands")
		atlas_area=Rect2(0,floori(id/2.0)/3.0+.004,1,1.0/3-.008)
	else:
		tex=p._tex("print"+str(id))
		if tex==null:
			if not _surface.has(id):
				var im=Image.new()
				if im.load_svg_from_string(p.seascapes.svg(id))==OK:
					_surface[id]=ImageTexture.create_from_image(im)
			tex=_surface.get(id)
	if tex==null:
		p.scene_art(Rect2(800*idx,y,800,h),id)
		return
	var left=0 if idx==0 else 746
	var top=Vector2(858,y)
	var bottom=Vector2(746,y+h)
	var pts=PackedVector2Array([Vector2(0,y),top,bottom,Vector2(0,y+h)]) if idx==0 else PackedVector2Array([top,Vector2(1600,y),Vector2(1600,y+h),bottom])
	var uv=PackedVector2Array()
	var widths=tex.get_size()*atlas_area.size
	var source=Vector2(858,h)
	var crop=source/maxf(source.x/widths.x,source.y/widths.y)
	for v in pts:
		var normal=(v-Vector2(left,y))/source
		uv.append(atlas_area.get_center()+(normal-Vector2(.5,.5))*crop/tex.get_size())
	p.draw_polygon(pts,PackedColorArray([Color.WHITE]),uv,tex)

func _choice_bar(p,r:Rect2,label:String,highlighted:bool):
	_ribbon(p,r,Color("ac392b") if highlighted else LACQUER[p.v.d.hero],METAL[p.v.d.hero])
	_small_mark(p,Vector2(r.position.x+36,r.get_center().y),15,METAL[p.v.d.hero])
	p.txt(Rect2(r.position+Vector2(20,5),r.size-Vector2(68,10)),label,28,CREAM,1,true)
	_chevron(p,r.end-Vector2(40,r.size.y*.5),17,GILT)

func region(p,info):
	var tall=p.portrait
	var d=p.v.d
	p.draw_rect(Rect2(0,0,p.w,p.h),CABIN[d.hero])
	if not tall:
		for i in 2:
			_slant_plan(p,info.options[i].map_id,i,77,467)
		p.shade(Rect2(0,76,1600,179),Color("071625ee"),Color("08162c00"))
		p.shade(Rect2(0,282,1600,252),Color("09171d00"),Color("051326e6"))
		for delta in [-3,2]:
			p.line(Vector2(858+delta,78),Vector2(746+delta,544),Color("ffdc9a"),2.4)
		p.line(Vector2(858,77),Vector2(746,544),Color("784021"),3.2)
		_lanyard(p,Vector2(835,167),Vector2(746,536),26)
		_badge(p,Vector2(792,355),76)
		_torn(p,Rect2(25,523,1550,353),410,LETTERHEAD[d.hero])
		_border(p,Rect2(25,523,1550,353),true)
		p.line(Vector2(800,553),Vector2(800,848),Color("9f643f89"),1.7)
		for y in [569,837]:
			p.diamond(Vector2(800,y),7,SEPIA)
		p.shade(Rect2(91,100,1418,64),Color("06162580"),Color("0b161922"))
		p.txt(Rect2(120,94,1360,65),info.text,25,CREAM,1,true)
	else:
		p.wrap(Rect2(47,110,806,85),info.text,25,CREAM,1)
	for i in 2:
		var id=info.options[i].map_id
		var zone=p.v.region(id)
		var name=p.book.enemy(zone.boss).name
		var pane=Rect2(0,211+i*685,900,679) if tall else Rect2(i*800,169,800,710)
		var hovered=p.hover(pane)
		var x=pane.position.x+(55 if tall else 78)
		var y=pane.position.y+(290 if tall else 354)
		var width=790 if tall else 655
		if tall:
			p.scene_art(Rect2(0,pane.position.y,900,340),id)
			p.shade(Rect2(0,pane.position.y,900,297),Color("07192711"),Color("0c142fdb"))
			_torn(p,Rect2(19,y,862,365),432+i,LETTERHEAD[d.hero])
			_border(p,Rect2(19,y,862,365),true)
			_badge(p,Vector2(816,y),51)
		var cx=x+(22 if tall else 25)
		var angle=(-.10 if i==0 else .08)
		var chop=Rect2(cx-4,y-163,60,104)
		_tilt(p,chop.get_center(),angle)
		p.draw_rect(chop,LACQUER[d.hero])
		p.draw_rect(chop.grow(-5),GILT,false,1.6)
		p.txt(Rect2(chop.position+Vector2(8,6),Vector2(44,46)),"海",33,CREAM,1,true)
		p.txt(Rect2(chop.position+Vector2(8,49),Vector2(44,46)),NUMBERS[i],33,CREAM,1,true)
		_reset(p)
		var title_size=73 if tall or zone.name.length()<4 else 61
		var main_title=Rect2(x+98,y-193,width*.52,102)
		_brush(p,Rect2(main_title.position+Vector2(2,5),main_title.size),zone.name,title_size+7,Color("0c1328c0"),0)
		_brush(p,main_title,zone.name,title_size+7,CREAM,0)
		p.txt(Rect2(x+101,y-99,width*.54,51),zone.subtitle,29,GILT,0,true)
		var ext=318 if tall else (310 if zone.name.length()>=4 else 335)
		var center_x=pane.end.x-(199 if tall else (213 if i==0 else 185))
		var img_center=Vector2(center_x,y-(132 if tall else 151))
		if hovered and p._motion:
			img_center.y-=5
		p.enemy_art(Rect2(img_center-Vector2.ONE*ext*.5,Vector2.ONE*ext),zone.boss)
		p.wrap(Rect2(x,y+42,width,89),zone.text,28,INK,0,true)
		p.line(Vector2(x,y+143),Vector2(x+width,y+143),Color("85522a7a"),1.2)
		p.txt(Rect2(x,y+151,132,45),"海域恩惠",23,Color("22594b"),0,true)
		p.txt(Rect2(x+139,y+151,width-139,45),zone.boon,23,BLUE,0)
		p.txt(Rect2(x,y+197,132,45),name,23,SEAL,0,true)
		p.txt(Rect2(x+139,y+197,width-139,45),zone.risk,23,SEPIA,0)
		var bar=Rect2(x,y+258,width,73)
		_choice_bar(p,bar,"驶往"+zone.name,hovered)
		if tall:
			p.hit(pane,"choose",i)
		else:
			p.hit(Rect2(858*i,169,742,354),"choose",i)
			p.hit(Rect2(i*800,523,800,348),"choose",i)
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

func _choice_order(p,r:Rect2,opt:Dictionary,index:int,seq:int,letter:bool):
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
	if opt.action=="voy_event":
		var paid=not opt.desc.is_empty()
		var detail=opt.desc if opt.enabled else (opt.desc+" · 暂不可选" if paid else "眼下办不到")
		var quiet=detail.is_empty()
		p.txt(Rect2(x,y+(0 if quiet else 12),width,r.size.y*(1. if quiet else .52)),opt.label,36 if quiet else 34,ink,0,true)
		if not quiet:
			var price_ink=Color("8f2a22") if paid and opt.enabled else Color("675546")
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
	var start_y=top_y+(end_y-top_y-step*main.size())*.5
	var rw=777 if tall else 670
	var dx=60 if tall else 838
	for j in main.size():
		var i=main[j]
		var r=Rect2(dx+[0,19,5][j],start_y+j*step,rw-[0,41,14][j],step-27)
		_choice_order(p,r,info.options[i],i,j,motif=="letter")
	for k in tail.size():
		var i=tail[k]
		var opt=info.options[i]
		var bx=dx+rw*.5+(k-(tail.size()-1)*.5)*330
		var bar=Rect2(bx-154,p.h-124,308,73)
		_choice_bar(p,bar,opt.label,p.hover(bar))
		p.hit(bar,"choose",i,opt.enabled)
	_header(p,CHAPTERS[d.chapter-1]+" · "+p.v.region(d.map_id).name,"第 %d / %d 站"%[d.floor+1,d.get("stations",8)])
