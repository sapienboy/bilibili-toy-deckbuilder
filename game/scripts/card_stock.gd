extends RefCounted
## 印在绵纸上的套色边栏。整套合用五块花版、四条姓名笺和一张纸纹。
## 图案用印版坐标绘制一次，手牌、图鉴与升级复用，不随帧重新排版。
const RIMS=["#392532","#552722","#102a4b","#301b48","#6a191d"]
const PIGMENT=["#a18465","#d1a465","#69b8e3","#ce91ef","#ffae33"]
const LINING=["#e3c598","#ffe1a3","#d1f6ff","#ffe4fc","#fff1ac"]
const PAPER=["#faedcf","#eeead3","#f2e9ed","#f8edce"]
const RICE=["#e8cfab","#cfdec9","#e0d2e3","#efd4a9"]
const DYE=["#852f2c","#154c50","#514062","#994722"]
const DARK=["#561f25","#14363c","#312443","#5f2c20"]
const PRINT=["#f7d59e","#bee1cc","#edd0ef","#ffe1a4"]
var _plates={}
var _paper:Texture2D

func _plate(key:String,w:int,h:int,content:String):
	var svg='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" stroke-linejoin="round" stroke-linecap="round">'%[w,h]+content+'</svg>'
	var sheet=Image.new()
	if sheet.load_svg_from_string(svg,1.65)!=OK:
		push_error("印版载入失败 "+key)
		return
	sheet.fix_alpha_edges()
	sheet.generate_mipmaps()
	_plates[key]=ImageTexture.create_from_image(sheet)

func _fiber(p,rect:Rect2,depth:float):
	if not _paper:
		var pulp=FastNoiseLite.new()
		pulp.seed=1701
		pulp.frequency=.184
		pulp.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		pulp.fractal_octaves=4
		var source=pulp.get_image(384,376,true)
		source.generate_mipmaps()
		_paper=ImageTexture.create_from_image(source)
	p.draw_texture_rect(_paper,rect,false,Color(.96,.85,.66,depth))

func _line(d:String,c:String,w:float=1.6,a:float=1.)->String:
	return '<path d="%s" fill="none" stroke="%s" stroke-width="%s" opacity="%s"/>'%[d,c,w,a]

func _fill(d:String,c:String,a:float=1.)->String:
	return '<path d="%s" fill="%s" opacity="%s"/>'%[d,c,a]

func _dot(x:float,y:float,r:float,c:String)->String:
	return '<circle cx="%s" cy="%s" r="%s" fill="%s"/>'%[x,y,r,c]

func _press(dye:String,shadow:String)->String:
	return '<defs><linearGradient id="wash" x1="0" x2="0" y1="0" y2="1"><stop stop-color="'+shadow+'"/><stop offset=".14" stop-color="'+dye+'"/><stop offset=".86" stop-color="'+dye+'"/><stop offset="1" stop-color="'+shadow+'"/></linearGradient></defs>'

# 和战斗回合牌、状态牌共用的折角。色带在内，外沿只留一线漆金。
# 牌冠随品阶展开，最上沿的菱纹永远留在手牌遮挡线以上。
func _enamel(low:String,mid:String,high:String)->String:
	var art='<defs>'
	art+='<linearGradient id="edge" x1="0" x2=".34" y1="0" y2="1">'
	for row in [[0,high],[.11,mid],[.23,low],[.38,mid],[.52,high],[.69,low],[.95,mid],[1,high]]:
		art+='<stop offset="%s" stop-color="%s"/>'%row
	art+='</linearGradient><linearGradient id="shell" x1=".2" x2=".18" y1="0" y2="1">'
	for row in [[0,mid],[.065,low],[.36,low],[.55,mid],[.66,low],[.92,low],[1,mid]]:
		art+='<stop offset="%s" stop-color="%s"/>'%row
	art+='</linearGradient></defs>'
	return art

func _crest(rank:int)->String:
	var n=rank
	var w=13+13*n
	var glint=LINING[rank]
	var patina=RIMS[rank]
	var visor="M%d 3L%d 17Q%d 25 0 25Q%d 25 %d 17L%d 3Z"%[-w-18,-w,-w+7,w-7,w,w+18]
	var design='<g transform="translate(180 -1)">'
	design+=_fill(visor,"#1c111a",.83)
	design+=_fill(visor,patina)+_line(visor,"url(#edge)",2.8)
	design+=_line("M%d 5L%d 15H%dL%d 5"%[-w-10,-w,w,w+10],PIGMENT[rank],1.5,.65)
	if n==0:design+=_line("M-14 10Q0 21 14 10",glint,1.65,.44)
	for i in n:
		var at=26*i-13*(n-1)
		design+='<g transform="translate(%s 13)">'%at
		design+=_fill("M-10 0L0-9L10 0L0 10Z","#220f1f")
		design+=_fill("M-9 0L0-9L9 0L0 9Z",glint)
		design+=_fill("M-8 0H8L0 9Z",PIGMENT[rank])
		design+=_line("M-4 0L0-4", "#fffcdf",1.8)
		design+="</g>"
	if n>=2:
		var wing="M%d 5Q%d 18 %d 20L%d 12L%d 13L%d 5Z"%[w+17,w+5,w-1,w+17,w+12,w+35]
		var branch=_fill(wing,"url(#edge)") + _line(wing,patina,1.3)
		design+=branch+'<g transform="scale(-1 1)">'+branch+'</g>'
	if n==4:
		var sun="M-10 24L0 31L10 24L0 20Z"
		design+=_fill(sun,"#af4018")+_line(sun,glint,2.)
	return design+"</g>"

func _carve(rank:int)->String:
	var patina=RIMS[rank]
	var color=PIGMENT[rank]
	var pale=LINING[rank]
	var ink="#28151c"
	var art=_enamel(patina,color,pale)
	var edge="M24 5H336L355 24V452L333 475H27L5 452V24Z"
	var inner="M30 16H330L344 30V447L328 463H32L16 447V30Z"
	art+=_line(edge,ink,10.)+_line(edge,"url(#edge)",5.5)
	art+=_line("M27 11H333L349 27V450L330 469H30L11 450V27Z",patina,9.5)
	art+=_line(inner,color,2.35)+_line(inner,ink,1.05,.68)
	art+=_line("M19 76V197M341 76V197",ink,4.8,.5)
	art+=_line("M19 276V429M341 276V429",patina,3.,.68)
	# 承接名签的束带和两处拢角，不往画心伸出铆钉。
	var corner=_fill("M4 34L6 18L20 4H72L53 12H27L13 28V66L5 83Z",patina)
	corner+=_line("M5 79L9 62V26L26 9H59L71 5",pale,2.,.78)
	corner+=_line("M4 76V196M4 282V427",pale,1.28,.64)
	var joint="M5 193L16 203V263L5 275L1 256V212Z"
	corner+=_fill(joint,patina)+_line(joint,"url(#edge)",2.5)
	corner+=_line("M11 209V255",color,2.,.92)
	corner+=_fill("M1 232L9 219L17 232L9 246Z",color)+_fill("M5 232L9 225L13 232L9 239Z",pale)
	var cut="M3 421L15 435L27 451Q39 464 66 465L76 476H21L4 458Z"
	corner+=_fill(cut,patina)+_line(cut,"url(#edge)",2.7)
	corner+=_line("M9 438L12 454L27 469H52",color,2.1,.89)
	if rank>0:
		corner+=_line("M11 107V163L7 178M11 294V411",color,1.8,.83)
		corner+=_fill("M13 445L34 465L20 460Z",pale)
	if rank>=2:
		corner+=_line("M10 26V191M10 290V431",color,4.2,.86)
		corner+=_fill("M1 201L8 181L20 194L17 211L9 218Z",patina)
		corner+=_line("M3 202L8 183L18 194L16 207L9 216Z",pale,1.7,.89)
		corner+=_fill("M6 200L10 191L15 200L10 211Z",color)
		corner+=_fill("M5 411Q21 443 56 442L43 451L75 463L29 461L11 439Z",patina)
		corner+=_line("M5 411Q21 443 56 442L43 451L75 463",color,2.7)
		corner+=_line("M22 439Q27 449 51 456L31 455",pale,2.)
	if rank>=3:
		corner+=_line("M6 85L12 71L15 98L8 128L14 161L10 183M8 287L14 300L7 338L14 378L8 409",pale,1.9,.9)
		corner+=_fill("M14 408Q28 436 70 435Q48 459 26 444Z","url(#shell)")
		corner+=_line("M14 408Q28 436 70 435Q48 459 26 444",pale,2.4,.84)
		corner+=_fill("M27 428L35 421L45 438L31 438Z",color)
	if rank>=4:
		corner+=_fill("M0 63L17 82L8 111ZM0 308L16 346L5 381Z","url(#edge)")
		corner+=_fill("M1 398Q6 421 39 424L28 432Q43 442 65 433L49 450Q63 456 86 459Q67 470 40 467Q7 458 1 431Z",patina)
		corner+=_line("M2 401Q6 421 39 424L28 432Q43 442 65 433L49 450Q63 456 86 459Q67 470 40 467Q7 458 1 431","url(#edge)",3.4)
		corner+=_fill("M5 416Q27 450 51 444Q35 452 69 461Q28 462 12 442Z","url(#edge)")
		corner+=_line("M17 430Q18 451 43 457",pale,3.1)
	art+=corner+'<g transform="translate(360 0) scale(-1 1)">'+corner+"</g>"
	art+=_crest(rank)
	return art

func _frame(p,r:Rect2,rank:int):
	var key="grade"+str(rank)
	if not _plates.has(key):_plate(key,360,480,_carve(rank))
	p.draw_texture_rect(_plates[key],r,false)

func _mark(hero:int,dye:String)->String:
	match hero:
		0: # 飞燕
			return _fill("M4 13Q24 13 34 29Q41 20 58 17L43 30L56 33Q41 39 30 36L10 51L17 36L3 40Q16 33 26 31Q19 24 4 13",dye)
		1: # 锚
			return _line("M29 20V49M16 27H42 M9 31Q8 44 29 50Q50 44 49 31M5 39L8 30L16 35M42 35L50 30L53 39",dye,3.1)+_line("M29 9C37 9 37 21 29 21C21 21 21 9 29 9Z",dye,3)
		2: # 弯月和星芒
			return _fill("M39 9C12 10 6 42 31 50Q48 54 55 37Q41 47 30 37C19 26 27 15 39 9Z M44 14L47 23L55 26L47 28L44 36L41 28L32 26L41 23Z",dye)
		_: # 脚印
			return _fill("M15 39Q28 20 36 31Q54 48 37 47Q29 44 21 47Q9 48 15 39Z",dye)+_dot(12,29,5,dye)+_dot(23,20,5.3,dye)+_dot(35,19,5.4,dye)+_dot(46,27,4.9,dye)

func _ribbon(p,r:Rect2,hero:int):
	var tex=p._tex("titlecloth")
	var src=Rect2(0.,tex.get_height()*.25*hero,tex.get_width(),tex.get_height()*.25)
	src=src.grow_individual(-3.,-1.8,-3.,-1.8)
	p.draw_texture_rect_region(tex,r,src)

func _field(hero:int)->String:
	var art=_press(PAPER[hero],RICE[hero])
	art+='<rect width="360" height="160" fill="url(#wash)"/>'
	var tint=DYE[hero]
	var coast=""
	for i in 4:
		var lift=3*i
		coast+=_line("M0 %dQ18 %d 41 %dT122 160"%[131+lift,158+lift,148+lift],tint,1.35,.14)
	art+=coast+'<g transform="translate(360 0) scale(-1 1)">'+coast+'</g>'
	art+='<g opacity=".052" transform="translate(116 11) scale(2.15)">'+_mark(hero,tint)+'</g>'
	return art

func _cost(hero:int)->String:
	var c=DARK[hero]
	var pale=PRINT[hero]
	var ink=DYE[hero]
	var art=_enamel(c,"#d2995a","#fff3be")+_press(ink,c)
	var rosette="M44 4L66 4L82 11L89 21L102 37L103 63L97 76L95 88L78 96L64 103L44 103L23 93L10 79L7 63L3 47L10 29L23 15Z"
	art+=_fill(rosette,"#24151f")+_line(rosette,c,3.1)
	art+=_dot(54,53,46,"url(#wash)")
	art+=_line("M10 53A44 44 0 1 1 98 53A44 44 0 1 1 10 53","url(#edge)",4.7)
	art+=_line("M17 53A37 37 0 1 1 91 53",pale,1.9,.69)
	art+=_line("M23 75Q52 104 84 75",pale,2.4,.5)
	return art

func apply(p,r:Rect2,hero:int,kind:String):
	if kind=="frame":
		_frame(p,r,hero)
		return
	if kind=="ribbon":
		_ribbon(p,r,hero)
		return
	var key=kind+str(hero)
	if not _plates.has(key):
		match kind:
			"badges":_plate(key,108,108,_cost(hero))
			"field":_plate(key,360,160,_field(hero))
			_:return
	if _plates.has(key):p.draw_texture_rect(_plates[key],r,false)
	if kind=="field":_fiber(p,r,.119)
