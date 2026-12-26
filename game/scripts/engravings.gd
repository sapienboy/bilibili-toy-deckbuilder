extends RefCounted
## Illustrated letterpress cards. Each composition below is keyed to the index
## in mail_cards.gd, including upgrades. The built-in SVG renderer rasterizes
## the hand-drawn curves once, not every frame. No external art dependency.
##
## The full plate is 432 x 240. Keep the important contours within the middle
## 320 x 160 to allow the landscape and condensed portrait frames to crop.

const WIDTH = 432
const HEIGHT = 240
const LIMIT = 36
const NONE = "none"
const INK = "#0a1729"
const BLACK = "#090d1a"
const W = "#fff7da"
const L = "#ffdb85"
const B = "#965030"
const D = "#482537"
const R = "#d03530"
const JADE = "#84f4dc"
const M = "url(#metal)"
const P = "url(#paper)"
const F = "url(#flame)"
const S = "url(#steel)"
const A = "url(#enamel)"
const V = "url(#pearl)"
const K = "url(#ink)"
const T = "url(#tide)"
const SILK = "url(#silk)"
const LIGHT = "url(#light)"
const SWATCHES = [
	# Night ink, horizon, landscape, accent from the printing plate, sky detail.
	[
		["#42152a","#f59754","#70283a","#ff6542","#ffc47b"],
		["#142544","#ef7656","#4b2840","#ffb23a","#ff8e53"],
		["#441136","#dd3d32","#650f29","#ffe17d","#ff6842"],
		["#1d2049","#b0444c","#241d3d","#fe5d3e","#d57169"],
		["#1f2b43","#fdc687","#743834","#ea422c","#ffe4ac"],
		["#141e3a","#5c2341","#27193c","#ffab49","#dc5b42"]
	],
	[
		["#041c31","#158990","#0b4258","#35dac6","#78ddc2"],
		["#1d2d47","#dab37a","#134a5d","#42e8de","#fdcd8c"],
		["#081933","#14618a","#122e51","#5adeff","#49bae3"],
		["#02303f","#478879","#0f4c56","#ffeeaf","#7ac3a5"],
		["#0c1836","#335064","#1a2b47","#69ebd4","#c49667"],
		["#14213d","#5b9ab2","#175465","#52bef7","#c4eaf5"]
	],
	[
		["#191432","#744eaa","#352653","#b596ff","#9d8ad9"],
		["#171339","#227880","#3a285e","#9bffdc","#58cfea"],
		["#150e31","#8d397d","#4f2861","#f081ef","#f499c5"],
		["#191737","#5b5aaf","#322363","#78ebff","#baa4fc"],
		["#261641","#db78a0","#584082","#c59dff","#ffb2ad"],
		["#181632","#244173","#1d1f4c","#a9aaff","#53addf"]
	],
	[
		["#3a1929","#de8f47","#722f26","#ffac25","#ffd172"],
		["#0b333a","#cf9d51","#343b36","#f69625","#fcd487"],
		["#372239","#a4472d","#612933","#ffe27e","#e38636"],
		["#11263a","#136364","#1e3a40","#f3ad3c","#89cdc0"],
		["#40162e","#ec652b","#592333","#ffc850","#ffb04e"],
		["#191e3e","#755244","#252a43","#f38528","#f7be6b"]
	]
]
var _textures = {}
var _recent = []
var _rng = RandomNumberGenerator.new()
var _pal = []
var _sky = ""
var _far = ""
var _near = ""
var _light = ""
var _mist = ""

func paint(p, r:Rect2, hero:int, index:int) -> void:
	if r.size.x<1 or r.size.y<1: return
	var key = hero*52 + index
	if not _textures.has(key):
		var image = render_image(hero,index)
		if image == null: return
		image.generate_mipmaps()
		if _recent.size()>=LIMIT:
			_textures.erase(_recent.pop_front())
		_textures[key]=ImageTexture.create_from_image(image)
	else:
		_recent.erase(key)
	_recent.append(key)
	var texture = _textures[key]
	var dims = texture.get_size()
	var extent = r.size / maxf(r.size.x/dims.x, r.size.y/dims.y)
	p.draw_texture_rect_region(texture,r,Rect2((dims-extent)*0.5,extent),Color.WHITE,false,true)
	if p.get("_motion") == false or r.size.y<38: return
	# A traveling specular glint, deliberately limited to the picture well.
	var t = p.t*0.71+key*2.27
	for i in 3:
		var light = maxf(0,cos(t*2.5+i*2.15))
		if light<.48: continue
		var point = Vector2(.27+.23*i+sin(t+i)*.087,.45+.26*cos(t*1.2+i*3.74))
		var pos = r.position+point*r.size
		var span = r.size.y*(light-.37)*.075
		var col = Color(Color(W),light*.80)
		p.draw_line(pos-Vector2(0,span),pos+Vector2(0,span),col,1.15,true)
		p.draw_line(pos-Vector2(span*.6,0),pos+Vector2(span*.6,0),col,1.1,true)

func render_image(hero:int, index:int, scale:float=1.0) -> Image:
	var img = Image.new()
	var err = img.load_svg_from_string(plate(hero,index),scale)
	if err!=OK:
		push_error("Engraving %d/%d: %s"%[hero,index,error_string(err)])
		return null
	return img

func plate(hero:int, index:int) -> String:
	var seed_value=hero*104729+index*173+97
	_rng.seed=seed_value
	var variant=(index*5+int(index/5.0)+2*hero)%6
	_pal=SWATCHES[hero][variant]
	_sky=_pal[0]
	_far=_pal[1]
	_near=_pal[2]
	_light=_pal[3]
	_mist=_pal[4]
	var svg='<svg xmlns="http://www.w3.org/2000/svg" width="432" height="240" viewBox="0 0 432 240" stroke-linecap="round" stroke-linejoin="round">'
	svg+=_definitions()
	svg+=_landscape(hero,index)
	svg+=_main_plate(hero,index)
	svg+=_dust(hero,index)
	return svg+'</svg>'

func _defs(id:String, cols:Array, diagonal:bool=false) -> String:
	var result='<linearGradient id="%s" x1="0" y1="0" x2="%s" y2="1">'%[id,".6" if diagonal else "0"]
	for i in cols.size():
		result+='<stop offset="%.3f" stop-color="%s"/>'%[float(i)/(cols.size()-1),cols[i]]
	return result+'</linearGradient>'

func _definitions() -> String:
	var s="<defs>"
	s+=_defs("sky",[_sky,_near,_far,_mist])
	s+=_defs("water",[_far,_near,_sky,INK])
	s+=_defs("metal",["#fffbc0","#edaa48","#954522","#ffbf52","#fff1a1","#c86023"],true)
	s+=_defs("paper",["#fffcec","#ffe4a2","#cea05b"])
	s+=_defs("steel",["#dbfffc","#487182","#fff7da","#7db8be","#1f4860"],true)
	s+=_defs("enamel",[W,_light,_far,_near],true)
	s+=_defs("ink",[_near,_sky,INK,"#050b1c"],true)
	s+=_defs("pearl",["#f4fffb","#bef9e0","#8ac3eb","#ab7bdb","#562d83"],true)
	s+=_defs("flame",["#fff3af","#ffae39","#fa4a1a","#a20b2b"])
	s+=_defs("silk",["#ffbb56","#e64424","#bd1e28","#641e33"],true)
	s+=_defs("tide",["#c5fff2","#5ad5ca","#137986","#0e394d"])
	s+='<radialGradient id="light"><stop stop-color="%s" stop-opacity=".94"/><stop offset="1" stop-color="%s" stop-opacity="0"/></radialGradient>'%[W,_light]
	s+='<radialGradient id="pool"><stop stop-color="%s" stop-opacity=".72"/><stop offset="1" stop-color="%s" stop-opacity="0"/></radialGradient>'%[_light,_light]
	s+='<radialGradient id="edge" r=".69"><stop offset=".44" stop-color="%s" stop-opacity="0"/><stop offset="1" stop-color="%s" stop-opacity=".68"/></radialGradient>'%[INK,BLACK]
	return s+"</defs>"

# Short drawing primitives. All paths are local to this page, with no external
# links, fonts, filters, WebGL shaders, or text in the artwork.
func _p(d:String, fill:String, edge:String=INK, line:float=3) -> String:
	return '<path fill="%s" stroke="%s" stroke-width="%.1f" d="%s"/>'%[fill,edge,line,d]

func _l(d:String, c:String=L, w:float=2) -> String:
	return _p(d,NONE,c,w)

func _s(d:String, c:String) -> String:
	return _p(d,c,NONE)

func _e(x:float,y:float,rx:float,ry:float,c:String,edge:String=NONE,w:float=2) -> String:
	return '<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="%s" stroke="%s" stroke-width="%.2f"/>'%[x,y,rx,ry,c,edge,w]

func _c(x:float,y:float,r:float,c:String,edge:String=NONE,w:float=2) -> String:
	return _e(x,y,r,r,c,edge,w)

func _g(s:String,x:float,y:float,z:float=1,angle:float=0,flip:bool=false) -> String:
	return '<g transform="translate(%.1f %.1f) rotate(%.1f) scale(%.3f %.3f)">%s</g>'%[x,y,angle,-z if flip else z,z,s]

func _fade(s:String, opacity:float) -> String:
	return '<g opacity="%.2f">%s</g>'%[opacity,s]

func _rand(a:int,b:int) -> int:
	return _rng.randi_range(a,b)

func _spark(x:float,y:float,size:float,c:String=W) -> String:
	return _g(_s("M0-12L2-2 9 0 2 2 0 12-2 2-9 0-2-2Z",c),x,y,size/12.0)

func _haze(x:float,y:float,w:float,h:float) -> String:
	return _e(x,y,w,h,"url(#pool)")

func _cloud() -> String:
	return _s("M-112 17Q-55 12-62 5C-76-10-31-17-30-6C-27-43 28-43 30-13C53-19 73-12 61 2L107 10 12 11 42 16Z",_mist)+_l("M-68 0Q-51-16-35-7M-26-12C-18-41 28-35 24-12C21 1 1-1 1-9C1-16 12-17 14-12M33-8Q67-12 55 2M-30 3H24",W,2)

func _hills(y:int,c:String,front:bool) -> String:
	var d="M-12 %d"%y
	var strokes=""
	var x=-12
	while x<442:
		var right=x+_rand(61,134)
		var peak=x+_rand(22,43)
		var top=y-_rand(20,65)
		var dent=_rand(5,13)
		d+="L%d %d %d %d %d %d %d %d %d %d"%[peak-11,top+16,peak,top,peak+dent,top+12,peak+21,top+13,right,y]
		if front:
			strokes+=_s("M%d %d l-18 34 19-16-14 28 37-25-16-7Z"%[peak,top],_far)
			strokes+=_l("M%d %d l-14 25 10-6m2 6-13 15"%[peak,top+6],_mist,1.3)
		x=right
	return _s(d+"V246H-12Z",c)+_fade(strokes,.58)

func _wave() -> String:
	var s=_p("M-149 65C-74 55-67-37-9-30C10-29 17-10 6 0C-5 9-17 4-15-4C-6 2 2-14-11-14C-47-15-19 63 72 32Q105 27 145 43Q111 39 73 59Q16 84-25 60Q-10 71 29 76Q-37 81-68 65L-53 64Q-89 81-149 65Z",K,_mist,2)
	s+=_s("M-128 59C-73 44-67-35-4-30Q31-23 12 0Q23-21-5-20C-58-20-33 56-128 59Z",A)
	s+=_l("M-99 57C-58 43-59-7-20-17M-100 63C-46 45-54 6-28-7C-45 15-35 51 34 52M-57 56Q-30 41-28 13Q-20 46 10 45M-6 38Q16 51 68 39M-44 43Q-22 68 7 66M12 55 Q58 68 87 44",_mist,2.4)
	s+=_s("M-63 5Q-37-42-7-33Q4-42 5-29Q27-33 19-19Q29-8 18 0Q20-12 10-14Q4-33-24-20L-22-27Q-43-23-63 5Z",W)
	return s

func _main_plate(hero:int,index:int) -> String:
	match hero:
		0: return _red(index)
		1: return _teal(index)
		2: return _violet(index)
		3: return _amber(index)
	return ""

# Salvage yard. Old-gold hardware is lacquered over a dark, cold steel relief.
func _anchor() -> String:
	var s=_c(0,-77,18,K,INK,5)+_c(0,-77,14,NONE,M,6)
	s+=_p("M-9-63H9L12 41Q53 37 60 9L43 10 75-30 82 19 71 12Q63 61 16 73L0 89-16 73Q-66 58-71 12L-82 19-75-30-43 10-60 9Q-51 34-12 41Z",M,INK,5)
	s+=_s("M-1-58H6V55Q50 51 66 19Q58 59 12 65L0 79Z",K)
	s+=_p("M-41-55H41L52-46 40-36H-40L-52-46Z",S,INK,4)
	s+=_l("M-39-51H37M-7-28L-10 49M-64 22Q-57 47-23 56",W,2.8)
	return s+_c(0,-46,8,M,B,2)

func _wheel() -> String:
	var s=_c(0,0,65,NONE,INK,24)+_c(0,0,65,NONE,M,17)+_c(0,0,63,NONE,B,6)
	var peg=_p("M-4 0V-45Q-9-50-7-65L-3-76Q-9-91 0-97Q9-91 3-76L7-65Q9-50 4-45V0Z",M,INK,2.2)
	peg+=_c(0,-65,6,P,B)+_l("M-2-15V-48M-3-85V-79",W,2.3)
	for i in 8:s+=_g(peg,0,0,1,45*i)
	s+=_c(0,0,26,M,INK,3)+_c(0,0,19,T,INK)
	s+=_l("M-13 4Q-6-16 8-1Q12 1 15-3C11 15 3 7 0 4S-7 0-13 4",P,4)
	return s

func _lantern() -> String:
	var s=_c(0,0,117,LIGHT)+_c(0,-65,31,NONE,K,6)+_c(0,-66,29,NONE,M,3)
	s+=_p("M-49-42L-29 56H29L49-42Z",M,INK,5)
	s+=_p("M-43-39L-24 51H23L43-39Z",F,D,3)
	s+=_g(_flame(P),0,12,.40,6)
	s+=_p("M-62-36Q-17-51-10-74H10Q17-51 62-36V-29H-62Z",K,M,4)
	s+=_l("M-43-37H39M-24-26L-12 51M26-27L10 53",INK,5)
	s+=_p("M-32 52H32L46 71H-46Z",K,M,4)+_s("M-28 58H28L29 61H-29Z",L)
	return s+_spark(38,-37,14)

func _ship(junk:bool=true,wreck:bool=false) -> String:
	var s=_p("M-118 18L-52 33 27 30 103 14 83 53 58 72-85 68-104 41Z",K,INK,4)
	s+=_l("M-105 25Q-65 46 27 38L99 21M-90 49H78M-82 63H54",M,4)
	s+=_l("M-14-89V37M56-62V27M-82 33L-14-88M86 24L56-59",INK,5)
	s+=_l("M-11-83V35M58-55V25",L,1.5)
	if not wreck:
		var sail=_p("M-5 18Q-24-8-5-75L-58-53Q-89-12-75 21Z",SILK if junk else P,INK,3)
		sail+=_s("M-9-61Q-42-7-20 15L-7 15Q-23-19-9-61Z",B)
		sail+=_l("M-58-49L-9-67M-67-34L-12-48M-73-16L-14-28M-76 0L-15-8M-76 15L-10 11",L if junk else B,2)
		s+=_g(sail,-9,0,1)+_g(sail,-7,5,.76,0,true)+_g(sail,59,10,.62,0,true)
	else:
		s+=_p("M-17-75L-64-56-74-6-56-34-57-13-34-42-46-3-20-24Z",P,INK)+_g(_split(),-20,4,.89,-17)
	s+=_p("M-15-91L-15-72 43-78Z",SILK,D,2)
	for i in 7:s+=_c(-76+i*22,47,3,L)
	return s+_l("M-119 55Q-67 87 95 57M-87 81Q0 76 74 82",W,3)

func _diver() -> String:
	var s=_p("M-75 47L-64 19Q-94-49-29-74Q27-97 62-45Q89-17 68 30L85 57 55 80H-51L-91 62Z",M,INK,4)
	s+=_p("M-57 46L-53 22Q-85-61 1-74Q55-74 61-32L50 21Z",T,INK)
	s+=_p("M-80-16H-50V24H-80L-89 16V-10Z",S,INK)
	s+=_l("M-81-4H-57M-81 7H-57M-81 18H-59",INK,4)
	s+=_c(21,-3,49,M,INK,4)+_c(21,-3,40,K,INK,4)+_c(21,-3,32,T,L,2)
	s+=_l("M-14-13H56M-14 8H56M12-39V30M31-38V30",INK,5)
	s+=_l("M-14-15H56M-14 6H56M10-38V30M29-38V30",L,2)
	s+=_p("M-82 45Q-18 67 74 30L86 49Q21 84-90 61Z",M,INK)
	for i in 7:s+=_c(i*24-73,58-pow(i-2.3,2),4,K,P,1)
	return s+_l("M-60-30Q-47-63 5-68",W,3)+_spark(45,-37,13)

func _trident() -> String:
	var s=_p("M-138-7H20L1-40 14-42 39-9H76L67-17 134 0 67 17 76 9H39L14 42 1 40 20 7H-138Z",M,INK,4)
	s+=_p("M75-7L22-4 4-27 19-50 57-48 52-59 106-42 48-27 57-38H28L24-32 47-10ZM75 7L22 4 4 27 19 50 57 48 52 59 106 42 48 27 57 38H28L24 32 47 10Z",M,INK,3)
	s+=_l("M-130-4L16-4M51 0H122M28-45H74M28 45H74",W,2)
	s+=_c(25,0,15,T,INK,3)+_spark(25,0,12)
	for i in 5:s+=_l("M%d-9l3 18"%(i*7-48),D,3)
	return s

func _rope() -> String:
	var d="M-137 36C-75 59-106-98-24-67C44-35-75 99 17 62C115 38 10-59-47-37C-123-9-67 99-2 35C54-28 25-59 81-48C129-39 61 41 137 19"
	var s=_l(d,INK,25)+_l(d,M,17)+_l(d,P,3)
	s+=_l("M-59-66C-25-100 22-48 3 0M2 22Q28-17 53-43",INK,24)
	s+=_l("M-59-66C-25-100 22-48 3 0M2 22Q28-17 53-43",M,17)
	return s+_l("M-59-66C-25-100 22-48 3 0M2 22Q28-17 53-43",W,2.3)

func _buoy() -> String:
	var s=_c(0,-55,23,NONE,M,7)+_p("M-78 45L-70-7-19-54H19L70-7 78 45Q0 79-78 45Z",SILK,INK,4)
	s+=_s("M-64-8Q-2 10 64-8L72 21Q4 43-72 21Z",P)
	s+=_l("M-61-12L-22-46M-72 38Q-12 59 65 43",L,4)
	return s+_c(0,2,15,K,L,3)+_spark(0,2,18)

func _cannon() -> String:
	var s=_c(-42,30,46,M,INK,4)+_c(-42,30,32,K,INK,3)
	s+=_p("M-94-40Q-105-2-75 10L74 3 77-62-87-49Z",K,M,4)
	s+=_l("M-87-37L61-49M-68-5L65-13",T,7)
	for i in 3:
		s+=_l("M%d-48q-18 21 0 59"%(i*47-63),INK,15)
		s+=_l("M%d-48q-18 21 0 59"%(i*47-63),M,9)
	s+=_e(76,-30,24,40,M,INK,4)+_e(79,-30,16,29,INK,L,3)
	s+=_p("M-92 43L-36-3 10-7 55 56H-119Z",SILK,INK,4)+_g(_wheel(),-34,39,.50)
	s+=_l("M-34-25H28",L,2)
	return s

func _hammer() -> String:
	var s=_p("M-97-10H92L86 9H-112Z",SILK,INK,3)
	s+=_l("M-95-5H72M-55-10L-44 8-35-8-27 8-18-8-8 8",M,3)
	s+=_p("M27-80H93V-55L80-39V20Q89 51 37 81Q59 41 41 29L39-44 27-53Z",S,INK,4)
	s+=_l("M27-56H92M34-77V-62M49-41V9",W,3)
	return s+_c(59,-11,15,M,INK)+_c(59,-11,8,T,INK)

func _tower(fortress:bool=false) -> String:
	var s=_p("M-49 91H54L29-44H-29Z",P,INK,4)
	s+=_s("M1 88H47L26-42H0Z",K)+_s("M-35-9L32-25 36 0-38 20ZM-40 49L40 21 45 47-45 74Z",SILK)
	s+=_p("M-34-49V-83L0-102 35-84V-49Z",M,INK)
	s+=_p("M-45-83L0-113 47-83ZM-44-49H44V-39H-44Z",K,L)
	s+=_l("M-14-81V-48M15-81V-48",INK,4)
	s+=_flare(0,-65,.68)
	if fortress:
		s+=_p("M-128 99L-116 37-116-5H-88V17H-63V-5H-42V41H46V-7H71V17H96V-5H119V37L129 99Z",K,M,3)
		for i in 9:s+=_s("M%d 61h7v19h-7Z"%(i*24-108),L)
	else:
		s+=_fade(_s("M-8-71L-223-102V-12L-8-62ZM9-70L207-131V-61L9-58Z",P),.37)
	return s

func _iceberg() -> String:
	var s=_p("M-140 57L-96 6-74-25-57-12-22-77-15-92 15-41 27-17 61-73 84-18 139 56Z",V,INK,4)
	s+=_s("M-137 54L-93 9-83 27-73-22-67 30-17-87-43 47-13 8 1 29 23 1 59-68 39 18 66-15 86 43 74 22 115 48Z",T)
	s+=_s("M-104 57L-71 40-41 52-19-50-11 11 12-21 16 17 57-64 19 47 64 22 61 45 78 29 96 57Z",K)
	s+=_l("M-131 57H113M-55 26L-17-85-26 24M31-5L60-66",W,3.7)
	return s+_s("M-123 71L135 65-77 77-1 87-142 78Z",S)

func _fishbone() -> String:
	var s=_p("M-126 0L-96-37-89-11H48V10H-89L-103 37Z",P,INK,4)
	s+=_p("M42 42Q22 0 45-45Q98-41 127 1Q94 37 42 42Z",P,INK,4)
	s+=_s("M46 34Q82 34 119 5L91 8Z",B)
	s+=_c(78,-9,16,K,INK,2)+_c(82,-12,4,JADE)
	for i in 5:
		var x=i*23-79
		s+=_p("M%d 0q12-18 2-38q23 11 13 38q12 26-13 37q13-20-2-37Z"%x,P,INK,3)
	return s

func _bell() -> String:
	var s=_c(0,-65,20,K,M,5)+_c(0,48,27,M,INK,4)
	s+=_p("M-68 47L-59 32Q-43 23-48-20Q-49-62 0-65Q50-64 48-20Q45 22 59 32L68 47Z",M,INK,5)
	s+=_s("M12-58Q44-52 42-21Q38 17 51 32H22Q13 14 19-15Q22-42 12-58",K)
	s+=_l("M-32-36Q-25-51-2-53M-62 35H58M-63 42H63",W,3)
	s+=_c(-9,-7,16,INK,L,2)+_spark(-9,-7,11)
	return s

func _coral() -> String:
	var s=""
	for col in [INK,SILK,P]:
		for i in [-1,1]:
			var thickness=22 if col==INK else (16 if col==SILK else 2)
			s+=_g(_l("M0 82Q24 49 15 9Q-4-29 19-78M18 44Q78 27 56-22Q44-47 63-68M58 14Q99 1 90-38M15-8Q-5-20 2-51",col,thickness),0,0,1,(10 if i==-1 else -8),i<0)
	return s

func _pipe() -> String:
	var s=_p("M-101-35H-42L-43-1Q-26 50 46-21Q88-68 123-25L110-11Q86-37 67-6Q-13 92-81 48Q-108 39-101-35Z",SILK,INK,4)
	s+=_p("M-42 15Q-3 45 56-25Q91-50 117-26L104-12Q77-24 63-5Q-2 72-44 42Z",K,INK)
	s+=_e(-72,-35,32,10,K,M,5)+_l("M-96 2Q-73 14-48 2M-47 8L-34 44",M,6)
	s+=_l("M-72-41C-134-80-19-62-49-101M-60-47C-59-78 29-63 24-98",P,5)
	return s

func _flag() -> String:
	var s=_l("M-76-90V95",INK,12)+_l("M-77-90V95",M,5)+_c(-76,-90,8,P)
	s+=_p("M-69-72C21-129-2-9 116-71L82-20 119 16C18 78 2-49-69 18Z",SILK,INK,4)
	s+=_l("M-60-67C12-108 3-1 91-47M-62 2C24-39 26 60 98 10",P,3)
	return s+_g(_anchor(),0,-32,.43,-6)


func _whale() -> String:
	var s=_p("M-28 2Q16-62 91-46C150-39 156 17 113 39Q26 84-57 9Q-92-31-115-21Q-152-13-166-49Q-142-44-126-48Q-111-56-112-81Q-67-87-92-44Q-65-34-32 1Z",K,INK,4)
	s+=_s("M-65-12Q-20 38 25 23Q96 0 136 15Q133 47 64 50Q-3 59-65-12Z",P)
	s+=_s("M-56-14Q-31 11 1-6Q84-75 131-19Q69-51 11-3Q-23 21-56-14Z",T)
	s+=_l("M-112-73Q-99-63-103-41M-103-39Q-136-31-155-42M-43-13Q-17 18 17-7Q83-68 127-25M58 13Q107 5 139 11",L,2.6)
	s+=_c(86,-3,6,L,INK,2)+_c(88,-4,2,W)
	for i in 10:s+=_l("M%d %dq13 18 29 %d"%[12+i*10,20-i,20+int(10*sin(i*.34))],B,1.7)
	s+=_p("M23 9Q14 45-48 60Q14 77 53 10Z",T,L,3)+_l("M38 18Q15 56-28 60",W,2)
	return s

func _fish(shark:bool=false) -> String:
	var s=_p("M-73 3Q-87-29-72-42Q-43-21-44-14Q10-56 76-27L113 4Q89 23 57 35Q0 51-38 12L-88 52Q-89 20-73 3Z",T if shark else SILK,INK,3.3)
	s+=_p("M-27-23L-38-70Q-12-69 17-37Z" if shark else "M-39-21Q-12-76 28-59L19-29Z",K if shark else M,INK)
	s+=_s("M-27 9Q53 31 105 4L62 32Q5 53-27 9Z",P)
	s+=_p("M29 8Q0 14-37 48Q21 53 41 17Z",K if shark else M,INK,2)
	s+=_c(62,-10,8,K,L)+_c(63,-11,2,W)
	if shark:
		s+=_p("M51 7L111 3Q71 38 51 7Z",D,INK,2)
		s+=_s("M55 8L60 15 64 8 70 15 76 8 81 13 87 6 68 7Z",W)
		s+=_l("M34-17Q26-7 33 2M26-18Q18-7 26 2M17-18Q12-7 18 4",INK,2.8)
	else:
		s+=_l("M-77-32L-46-1-76 36M7 27L29 18M0-27L7-53M15-28L19-56M49-29Q32-2 48 8",L,2)
		for i in 5:s+=_l("M%d-20q-15 9 0 20M%d-7q-15 9 0 20"%[30-13*i,29-13*i],L,1.5)
	return s

func _turtle() -> String:
	var s=_p("M-42 15Q-91 3-111 52Q-77 60-39 42ZM39 14Q91 8 74 77Q26 77 21 37Z",T,INK,4)
	s+=_p("M30 8Q68 11 78-15Q98-41 123-7Q128 20 66 40L20 26Z",T,INK,3)
	s+=_c(104,-8,6,INK,P)+_l("M117 4Q100 13 92 7",INK,2)
	s+=_p("M-107 29Q-90-75 0-61Q57-58 63 20Q-13 49-107 29Z",K,L,4)
	for i in 3:
		var facet=_p("M-24-14L-4-30 25-21 30 10 0 29-23 13Z",T,M,3)+_l("M-15-11L-2-21 15-15",W)
		s+=_g(facet,-68+45*i,[-2,-24,-6][i],.75,i*16)
	return s+_l("M-89 31Q-11 52 57 13",M,5)

func _mirror() -> String:
	var s=_p("M-10 16L-16 102H17L12 14Z",M,INK,4)
	s+=_c(0,-13,72,M,INK,4)+_c(0,-13,60,INK,D,2)+_c(0,-13,55,V,W,2)
	s+=_s("M-53-14L-1-67 19-63-50-2ZM-35 20L28-56 35-49-31 24Z",W)
	for i in 12:s+=_g(_c(0,-67,3,INK),0,-13,1,i*30)
	return s+_spark(31,-37,15)+_c(0,82,6,T,INK)

func _water_spin() -> String:
	var s=_e(0,0,150,94,K,JADE,3)
	for i in range(6):
		s+=_g(_p("M-110-44C-49-122 102-73 6 17Q47-55-110-44Z",T,JADE,2)+_l("M-74-55Q35-77 18 1",W),0,0,1,i*60)
	return s+_c(0,0,44,K,_light,1)+_c(0,0,34,K,W)+_c(0,0,29,K)

func _tide_bow(x:int,y:int,z:float=1.0) -> String:
	return _g(_wave(),x-87*z,y+15*z,z*.90,-6,true)+_g(_wave(),x+83*z,y+9*z,z,0)

func _palace() -> String:
	return _g(_pagoda(2),-80,15,.86)+_g(_pagoda(2),77,16,.86)+_g(_pagoda(),0,-33,1.23)+_l("M-125 76H124",M,8)

func _teal(i:int) -> String:
	match i:
		0:return _g(_wave(),128,149,1.42)+_g(_anchor(),222,114,1.12,19)+_flare(249,47,.5)
		1:return _g(_wheel(),219,119,1.06,-15)+_flare(171,79,.62)
		2:return _g(_ship(false),321,131,.64)+_g(_lantern(),191,124,1.15,-8)
		3:return _rush()+_g(_ship(),193,100,1.22,-17)+_g(_wave(),302,167,.93)+_flare(310,116,.85)
		4:return _g(_shield(),213,123,1.13,-16)+_g(_anchor(),217,117,.58,-17)
		5:return _g(_diver(),221,113,1.19,-13)+_c(158,65,19,NONE,JADE,2)+_c(118,83,8,NONE,W,2)
		6:return _g(_chain(),219,66,1.40,-19)+_g(_glove(),218,120,1.19,29)+_g(_wheel(),204,150,.37,15)
		7:return _g(_ship(false),215,122,1.18)+_g(_shield(),211,153,.77)+_tide_bow(224,214,.95)
		8:return _g(_chain(10),150,112,1.43,-26)+_g(_chain(9),137,76,1.37,24)+_flare(223,89,.74)
		9:return _rush()+_g(_trident(),214,120,1.16,-31)+_flare(330,68,.61)
		10:return _g(_diver(),216,91,.94,23)+_tide_bow(221,140,1.31)
		11:return _g(_rope(),217,113,1.1,-13)+_g(_anchor(),242,158,.49,28)
		12:return _g(_buoy(),227,122,1.06,15)+_flare(243,78,.90)+_g(_wave(),134,182,.76)
		13:return _g(_chain(7),141,65,.81,25)+_g(_anchor(),250,139,.98,-32)+_g(_wave(),341,202,.82)
		14:
			var s=_g(_shield(),219,117,1.17)
			for j in 3:
				var scale=_p("M-29-22H29Q28 19 0 24Q-29 12-29-22Z",T,M,2.2)
				s+=_g(scale,189+j*29,100+(j%2)*30)
			return s+_flare(177,78,.43)
		15:return _g(_hammer(),163,116,1.17,25)+_g(_flame(),251,121,.79)+_flare(273,92,.78)
		16:return _g(_cannon(),195,112,1.16,-11)+_flare(308,65,.87)
		17:return _g(_arrow(),239,96,1.22,-16,true)+_g(_arrow(),265,142,.91,22,true)+_g(_shield(),166,125,.91,13)
		18:return _g(_chain(),180,52,.98,33)+_c(249,138,75,K,M,4)+_l("M192 135Q197 84 263 78",S,8)+_flare(211,102,.77)
		19:return _g(_water_spin(),205,146,.79,-19)+_g(_wave(),118,80,1.07,-7,true)+_g(_wave(),327,164,1.1,5)
		20:return _g(_hammer(),213,119,1.07,-22)+_g(_sash(),151,165,.69,-6)+_flare(254,49,.65)
		21:return _g(_ship(false),225,132,1.11)+_g(_swallow(),141,78,.73,19)+_g(_swallow(),335,63,.37,25)
		22:return _g(_ship(),208,105,1.42,9)+_g(_wave(),70,178,.84)+_g(_wave(),334,188,.65)
		23:return _g(_tower(),229,126,1.0)+_g(_wave(),125,189,.89)
		24:return _g(_shield(),194,127,.84,24)+_g(_blade(3),222,135,1.31,-22)+_flare(216,135,.87)
		25:return _g(_tower(true),229,114,1.02)+_g(_wave(),322,202,.80)+_g(_flag(),226,71,.45,-9)
		26:return _g(_chain(),212,27,.74,78)+_g(_bell(),216,147,1.08,-16)+_flare(165,151,.49)
		27:return _g(_cannon(),189,147,1.13,-27)+_g(_flame(),300,68,.67,53)+_flare(242,111,.62)
		28:return _g(_blade(3),216,122,1.02,31)+_g(_trident(),216,122,1.02,-31)+_g(_wheel(),214,126,.60,11)
		29:return _g(_coral(),148,115,1.04,10)+_g(_coral(),267,145,.95,-9)+_g(_fish(),255,94,.52,-16)
		30:return _g(_fishbone(),215,120,1.21,-17)+_g(_blade(),177,161,.86,15,true)
		31:return _g(_whale(),186,83,.84,-14)+_g(_lantern(),246,131,.84,14)
		32:return _g(_ship(true,true),213,123,1.2,18)+_tide_bow(203,194,1)
		33:return _g(_tower(),123,112,.96)+_g(_ship(),283,152,.85)+_g(_swallow(),253,71,.48)
		34:return _g(_pipe(),210,129,1.19,10)+_g(_cloud(),255,74,.73)
		35:return _g(_fish(true),205,130,1.27,-17)+_flare(271,85,.36)
		36:return _g(_mirror(),222,115,1.08,23)+_g(_ship(false),225,102,.41)
		37:return _g(_iceberg(),222,113,1.29)+_g(_ship(false),109,165,.45,-8)+_flare(197,31,.64)
		38:return _g(_fish(true),172,90,.70,-12)+_g(_fish(true),264,157,.81,-17)+_g(_fish(true),309,51,.52,-11)
		39:return _g(_split(),248,109,1.31,38)+_g(_flag(),207,116,1.17,12)+_flare(214,99,.5)
		40:return _g(_palace(),222,124,1.23)+_g(_coral(),95,177,.73,8)+_g(_coral(),345,184,.69,-17)
		41:return _g(_cloud(),267,60,1.2)+_g(_cannon(),180,150,1.15,7)+_g(_cannon(),236,85,.81,-11)+_flare(324,69,.8)
		42:return _g(_iceberg(),149,122,1.23,6)+_g(_wave(),292,125,1.35,-13)+_g(_tower(),134,53,.49)
		43:return _g(_water_spin(),212,123,.94,17)+_g(_compass(),212,123,.49,-21)
		44:return _g(_ship(false,true),220,124,1.18,-9)+_g(_fishbone(),190,176,.79,-10)
		45:return _g(_whale(),187,103,.77,11)+_g(_trident(),221,116,1.22,4)
		46:
			var s=_e(218,121,124,90,K,T,8)+_e(218,121,112,76,D,R,3)
			for j in 11:
				var x=127+18*j
				var dy=absi(5-j)
				s+=_p("M%d %d l10 34 10-34ZM%d %d l10-34 10 34Z"%[x-12,43+dy*5,x-12,198-dy*5],P,INK,2.3)
			return s+_g(_ship(),222,126,.46,-27)
		47:return _g(_turtle(),207,123,1.28,-10)+_g(_palace(),182,66,.43,-10)
		48:return _g(_diver(),211,130,.96,-24)+_g(_flower(P),283,144,.75,-16)+_g(_sash(),245,174,1.2,-5)
		49:return _g(_whale(),217,141,1.22,-6)+_g(_diver(),190,81,.63,15)+_g(_shield(),250,100,.58,-7)+_flare(274,78,.62)
		50:return _g(_fishbone(),229,136,1.21,-26)+_g(_wheel(),144,160,.58)+_flare(293,61,.67)
		51:return _g(_rays(),218,110)+_g(_tower(),106,123,.91)+_g(_lantern(),227,130,1.13,9)+_g(_flame(),302,110,.73,19)
	return ""

# The ink gardens. Tentacles, petals, smoke and threads are separate paths.
func _jelly(c:String=V) -> String:
	var s=""
	for i in 7:
		var x=16*i-48
		var reach=81+int(18*sin(i*2.3))
		var d="M%d-11C%d 26 %d 29 %d 46S%d %d %d %d"%[x,x+24,x-41,x-10,x+6,reach-25,x-18,reach]
		s+=_l(d,INK,9)+_l(d,c,5.5)+_l(d,W,1.1)
		s+=_c(x-18,reach,2.9,W)
	s+=_p("M-85-10C-85-113 83-113 85-10Q59 2 41-6Q20 16 0 2Q-24 16-44-5Q-67 4-85-10Z",c,INK,4)
	s+=_s("M-78-19C-78-61 13-111 60-47Q11-74-24-46T-78-19Z",W)
	s+=_l("M-80-15Q-15-38 81-15M-30-71Q-61-52-57-22M28-69Q53-53 59-20",_near,2.7)
	s+=_l("M-70-13Q-52-1-43-14T-18-10Q0 9 17-9T43-13Q58-1 68-13",JADE,3)
	for i in 7:
		s+=_c(-50+i*16,-31-abs(sin(i*.5)*18),4.1 if i%2==1 else 2.7,JADE,_near,1.2)
	return s+_spark(21,-52,14)+_spark(-21,-22,7)

func _bottle() -> String:
	var s=_p("M-22-89H22V-48C88-20 96 82 4 85H-4C-97 82-82-23-22-48Z",V,INK,4)
	s+=_p("M-60-2Q-26-26 6-2Q28 12 61-5C83 91-83 94-60-2Z",K,_near,3)
	s+=_s("M-25-51C-75-20-80 14-37 55Q-60 0-18-44Z",W)
	s+=_l("M-48 1Q-26-11 0 4T54 0",JADE,3)
	s+=_p("M-27-97H27L21-68H-21Z",M,INK,4)+_p("M-31-77H30V-65H-31Z",SILK,INK)
	s+=_l("M-29-70Q17-57 54-66M15-66Q47-49 46-18",L,4)+_c(48,-33,9,M,INK)
	return s+_spark(-46,-25,13)

func _lotus(c:String=V) -> String:
	var s=""
	var petal=_p("M0 45C-49 18-30-33 0-83C30-33 49 18 0 45Z",c,INK,3)
	petal+=_l("M1 34Q-22-4-2-67M1 33Q19-5 3-39",W,2.2)
	for i in [-1,1]:
		s+=_g(petal,25*i,15,1.09,46*i)
		s+=_g(petal,37*i,40,.96,77*i)
	s+=petal
	for i in [-1,1]:s+=_g(petal,i*16,25,.85,i*38)
	s+=_p("M-60 43Q-11 34 0-3Q10 34 60 43Q0 88-60 43Z",c,INK)
	s+=_spark(0,25,22,L)
	s+=_l("M-86 71Q0 67 83 72M-56 80H42",JADE,3)
	return s

func _moon() -> String:
	var s=_p("M57-72C-51-90-34 79 76 39C20 121-96 72-83-17Q-56-108 57-72Z",V,INK,4)
	s+=_l("M-67-24Q-74 56 23 65M44-66Q-8-52-2 1",W,3.3)
	s+=_c(-52,16,6,T,L)+_c(-36,48,2.5,W)
	return s+_spark(37,-19,35,L)+_spark(61,9,13,W)

func _drop() -> String:
	var s=_p("M0-88C-9-41-64-17-57 38C-49 101 49 101 57 38C64-17 9-41 0-88Z",V,INK,4)
	s+=_s("M19-14Q53 4 46 33T-21 61Q24 61 19-14Z",T)
	s+=_l("M-28 45C-58 22-27-17-12-22",W,8)
	return s+_c(-12,56,4,W)+_spark(12,4,22,W)

func _mask() -> String:
	var s=_p("M-66-76Q-22-69 0-54Q22-69 66-76Q93 29 0 88Q-93 29-66-76Z",P,INK,4)
	s+=_s("M1-45Q26-63 62-57Q69 26 1 81Z",SILK)
	s+=_p("M-62-18Q-23-23-9 15Q-45 19-62-18ZM62-18Q23-23 9 15Q45 19 62-18Z",K,INK,2)
	s+=_l("M-57-30Q-29-42-10-5M57-30Q29-42 10-5M-17 40Q-5 55 18 41",D,6)
	s+=_l("M-49 18Q-11 28-26 32M49 18Q11 28 26 32M0 3V32",L,3.4)
	s+=_p("M0-49L10-34 0-14-10-34Z",V,D)
	return s+_spark(33,-1,8)+_spark(-36,0,8)

func _mushroom() -> String:
	var s=_p("M-26-13Q-8 27-33 65Q7 92 35 61Q10 38 25-7Z",P,INK,4)
	s+=_l("M-35-9L-1 44M1-18L17 54M19-11L9 25",B,2.4)
	s+=_p("M-80-8C-60-96 32-127 81-9Q6 43-80-8Z",A,INK,4)
	s+=_p("M-73-5Q-8-22 74-4Q6 40-73-5Z",K,JADE,3)
	for i in 6:s+=_e(-50+i*19,-22-23*sin(i*.59),10 if i%2 else 6,8,P,INK,2)
	return s+_l("M-51-11Q-11 15 49-8M-19 9L-28-7M12 10L22-7",JADE,3)+_spark(34,-44,16)

func _kelp() -> String:
	var s=""
	for i in 5:
		var leaf=_p("M0 75C-47 35 7 13-4-9C-28-46-27-70 15-100C-13-47 18-53 16-7C-6 43 33 45 0 75Z",T,INK,3)
		leaf+=_l("M0 68C9 41-20 30 1 1Q6-13-11-54",JADE,2.2)
		s+=_g(leaf,i*35-70,i%2*20,_rand(76,105)*.01,_rand(-22,17),i%2==0)
	return s

func _shell() -> String:
	var s=_p("M113-62Q32-62 27-13Q-13-84-72-39Q-141 38-11 65Q34 74 48 28Q58 14 91 47Q69 0 113-62Z",V,INK,4)
	s+=_l("M106-57Q39-4 81 35M87-52Q25-13 66 11M58-41Q21-13 51 13",_near,4)
	s+=_p("M-69 42C-100-50-13-70 18-12C49 69-75 60-59-3C-51-33-6-22-10 7Q-19 33-43 8Q-20 19-24-2Q-42-28-50 1C-58 33 16 51 9-7Q-20-66-66-19Z",K,_near,2)
	return s+_l("M22-14Q38 56-30 54M-88-12Q-65-58-20-46",W,2.7)+_spark(68,-28,15)

func _clamshell() -> String:
	var s=_p("M-65 30Q-130-33-65-48Q-73-79-24-72Q0-100 25-70Q67-81 67-49Q122-33 68 28Z",V,INK,4)
	s+=_l("M-66-48L0 22-23-71M25-71L0 22 66-48",_near,3)
	s+=_e(0,35,91,25,K,JADE,3)
	s+=_p("M-91 35Q0 71 91 35Q82 67 38 67Q0 91-38 67Q-73 68-91 35Z",V,INK,3)
	s+=_c(0,4,44,V,L,3)+_c(-11,-8,21,LIGHT)
	return s+_spark(-13,-18,17)

func _moth(c:String=V) -> String:
	var s=""
	for i in [-1,1]:
		var wing=_p("M7 7C3-59 77-68 113-80Q104-1 54 4Q100 37 45 61Q34 75 30 84Q33 47 7 7Z",c,INK,4)
		wing+=_p("M20-15Q54-60 92-57Q84-3 20-15ZM31 13Q60 11 57 41Q23 35 31 13Z",K,JADE,2)
		wing+=_l("M14 3Q43-10 92-55M14 6L48 46M5-17Q11-58 31-59",W,2.7)
		wing+=_c(58,-30,8,M)+_c(47,23,6,P)
		s+=_g(wing,0,0,1,0,i<0)
	return s+_e(0,5,9,40,M,INK,4)+_c(0,-33,11,T,L)+_spark(2,-4,13)

func _fox() -> String:
	var s=_p("M-89-80L-32-47Q0-65 30-48L88-82 69-4 86 8 64 16Q47 21 30 57L0 83-28 57Q-46 20-68 12L-84 8-69-4Z",V,INK,4)
	s+=_s("M-80-69L-33-42-61-23ZM80-69L33-42 61-23Z",K)
	s+=_s("M-56-8Q-13-10-8 24Q-47 23-56-8ZM56-8Q13-10 8 24Q47 23 56-8Z",K)
	s+=_l("M-57 20L-19 30-42 30M57 20L19 30 42 30M-3-39V-7",R,4)
	s+=_p("M-14 57L0 52 14 57 0 69Z",K,INK,2)
	return s+_spark(28,10,12,JADE)+_spark(-28,10,12,JADE)

func _lotus_umbrella() -> String:
	var s=_p("M-110-8Q-95-57-12-62L0-86 10-60Q86-59 110-13Q55-42 52-4Q-3-39-8 6Q-40-45-67-4Q-89-27-110-8Z",V,INK,4)
	s+=_l("M-61-16Q-61-41-4-62L-7-10M5-62Q39-42 52-19",_near,2.5)
	s+=_l("M-4-13V58C-4 96 42 85 27 53",INK,11)+_l("M-4-13V58C-4 96 42 85 27 53",L,5)
	for i in [-1,1]:s+=_l("M%d-12V32"%(81*i),L,3)+_c(81*i,34,7,T,L)
	return s

func _brush() -> String:
	var s=_p("M-129-10H59L66 0 59 10H-129Z",SILK,INK,4)
	s+=_p("M51-14Q11-13 11 14H51Q83 43 132-4Q91-35 51-14Z",P,INK,3)
	s+=_s("M73 16Q99-6 82-21Q106-23 131-5Q96 23 73 16Z",K)
	s+=_p("M8-16H54V16H8Z",M,INK,3)+_l("M17-15V15M41-15V15",D,4)
	return s+_l("M-118-6H5M76 14L104 1",W,2)

func _splash() -> String:
	var s=_p("M-82-48Q-9-6-12-97Q48-38 62-12Q79-24 111-62Q108-15 74 22Q39 83-49 59Q-96 46-125 63Q-124 10-74 16Z",K,_light,3)
	s+=_s("M-49-13Q46-52 60-75Q59-23 6 3Q-49 33-63 19Z",A)
	s+=_l("M-42 39Q23 52 63-14M-85-5Q-31-29 5-6",JADE,3)
	for i in 9:
		s+=_c(_rand(-120,117),_rand(-78,78),_rand(3,12),K,_mist,1.2)
	return s

func _wisp() -> String:
	var s=_p("M-26-50C-68-60-89-7-67 21Q-29 72 59 43L86 23Q38 23 54-14Q63-63 34-75Q-4-94-26-50Z",V,INK,3.5)
	s+=_s("M-65 7Q-56 32 19 16L12 22 66 35Q48 56-18 47Q-57 41-65 7Z",T)
	s+=_e(-38,-11,6,12,K)+_e(-6,-12,6,12,K)+_c(-19,3,3,K)
	return s+_spark(23,-44,21,L)

func _dream_gate() -> String:
	var s=_c(0,0,85,K,L,3)+_c(0,0,78,A,JADE,4)
	s+=_s("M-66 39H66V64H-65Z",K)
	s+=_p("M-85-73H-65L-59 75H-78ZM85-73H65L59 75H78Z",K,L)
	s+=_p("M-124-88Q-93-58-11-84L0-93 17-81Q88-59 124-88Q123-51 90-51H-90Q-123-51-124-88Z",K,M)
	s+=_l("M-102-42H102M-81 56H81M-93 69H93M-103 82H103",L,5)
	return s+_spark(0,0,41,W)

func _tree() -> String:
	var s=_p("M-110 88Q-33 66-12 19Q-15-5-65-23L-104-56-64-35-43-32-55-69-24-27-5-13-15-99 10-52 54-96 17-32 93-58 22-8Q32 48 100 75L47 67 65 95 7 58-21 84-7 64-65 95-44 71Z",K,M,3)
	s+=_l("M-78 80Q-12 60 0 21L-2-53M8 41Q49 69 80 70M-9-4L-56-26",L,2.4)
	for t in [[-96,-49],[-54,-62],[53,-87],[92,-53],[8,-63]]:
		s+=_g(_flower(V),t[0],t[1],.38)
	return s

func _bowl() -> String:
	var s=_p("M-96-19Q-52 99 58 44Q88 21 94-19Z",V,INK,4)
	s+=_e(0,-19,95,29,P,INK,3)+_e(0,-17,83,21,K,_light,3)
	s+=_l("M-51 40Q6 54 59 34M-73 8Q0 38 74 8",_near,4)
	s+=_l("M-30 55H35",M,9)
	return s+_g(_flower(),1,28,.33)

func _snake() -> String:
	var path = "M-112 65C-20 85 105 64 41 6Q-13-44-81 4C-124 45-12 73 65-11T38-65"
	var s=_l(path,INK,32)+_l(path,T,24)+_l(path,JADE,4)
	s+=_p("M78-67L46-83 1-56 33-25 66-35Z",T,INK,4)
	s+=_c(28,-58,7,R,M)+_l("M8-40L-22-31-34-42M-23-30L-31-24",R,4)
	return s


func _violet(i:int) -> String:
	match i:
		0:return _g(_splash(),208,132,1.12,-11)+_g(_brush(),212,113,1.16,-23)+_g(_drop(),321,119,.34)
		1:return _g(_moon(),212,113,1.21,19)+_g(_sash(V),250,163,1.35,-15)
		2:return _g(_jelly(),216,119,1.09,13)+_flare(168,144,.58)+_g(_moth(),341,99,.48,-11)
		3:return _g(_flame(V),222,109,1.38,-12)+_g(_wisp(),230,140,.7,23)
		4:
			var s=""
			for j in [-1,1,0]:
				var card=_p("M-46-63H46V63H-46Z",K,M,5)+_l("M-37-54H37V54H-37Z",JADE,1.5)
				if j==0:card+=_g(_moon(),0,0,.4,8)
				elif j<0:card+=_spark(0,0,39,L)
				else:card+=_g(_flower(V),0,0,.55)
				s+=_g(card,219+j*76,128-abs(j)*-6,1.05,j*20)
			return s+_flare(273,66,.44)
		5:return _g(_splash(),169,136,.83,12)+_g(_blade(1),218,121,1.09,-27)+_g(_drop(),318,110,.39,29)
		6:return _g(_bottle(),217,125,1.05,13)+_g(_jelly(),210,146,.29,-3)+_flare(187,90,.46)
		7:return _g(_wisp(),157,99,.64,22)+_g(_wisp(),257,147,.96,-9)+_g(_wisp(),331,65,.42,-1)
		8:return _g(_lotus(),218,128,1.15,-6)+_g(_drop(),327,75,.39,-8)
		9:return _g(_fish(),192,138,1.08,-9)+_g(_fish(),305,63,.67,17,true)+_g(_fish(),280,189,.44,-19)
		10:return _g(_splash(),213,103,1.30)+_g(_glove(),197,121,1.05,18)+_g(_wisp(),313,103,.43)
		11:return _g(_lotus_umbrella(),228,107,1.12,-21)+_g(_lantern(),237,138,.52)
		12:return _g(_lantern(),188,124,1.12,18)+_g(_wisp(),294,83,.59,13)+_flare(281,142,.60)
		13:return _g(_mask(),215,120,1.09,15)+_g(_sash(V),121,156,.75,-30)+_flare(148,83,.53)
		14:return _g(_mushroom(),193,119,1.13,-13)+_g(_mushroom(),294,153,.74,18)
		15:return _g(_drop(),214,116,1.10)+_e(215,209,93,9,NONE,JADE,2)+_g(_drop(),312,84,.27,-12)
		16:return _g(_water_spin(),213,124,1.21,26)+_g(_wisp(),188,105,.55,12)+_g(_wisp(),276,161,.45,146)
		17:return _g(_kelp(),216,142,1.29)+_g(_fish(),159,79,.48,32)+_g(_fish(),277,136,.51,-17,true)
		18:return _g(_shell(),226,116,1.19,-11)+_g(_lotus(),154,169,.48)
		19:return _g(_moon(),225,111,1.04,47)+_tide_bow(206,167,.92)
		20:return _g(_bowl(),222,147,1.25)+_g(_drop(),216,64,.51)+_flare(206,109,.61)
		21:return _g(_mirror(),212,117,1.03,14)+_g(_lotus(),218,103,.42,-9)+_flare(259,65,.54)
		22:return _g(_moon(),217,104,1.08,-8)+_g(_flute(),219,143,1.08,-13)
		23:return _g(_clamshell(),216,126,1.14,12)+_g(_wisp(),324,75,.36,12)
		24:return _g(_splash(),224,110,1.1,8)+_g(_drop(),186,116,1.08,23)+_g(_comet(),270,95,.93,-6)
		25:return _g(_moth(),197,119,.98,-17)+_g(_moth(),322,151,.42,26)+_flare(179,108,.32)
		26:return _g(_dream_gate(),216,124,1.08)+_g(_wisp(),188,140,.47,11)
		27:return _g(_drop(),254,101,.87,15)+_g(_drop(),174,136,.88,-13)+_flare(218,139,.67)
		28:return _g(_iceberg(),202,139,.90)+_g(_drop(),216,90,.73)+_g(_split(),287,111,.6,18)
		29:return _g(_fox(),221,118,1.09,-6)+_g(_flame(T),119,123,.44,-33)+_g(_flame(T),324,99,.50,36)
		30:return _g(_splash(),214,130,1.35,12)+_g(_bottle(),238,117,.79,-66)+_g(_drop(),135,144,.43,-17)
		31:return _g(_lotus_umbrella(),224,119,1.14,16)+_g(_moth(P),125,144,.46,-8)+_g(_moth(V),322,116,.32,25)
		32:return _g(_flame(V),220,118,1.31)+_g(_flower(SILK),216,145,.54)
		33:return _g(_disc(V),217,120,1.20,-15)+_g(_moon(),221,121,.62,29)+_g(_arrow(),211,125,.73,-25)
		34:return _g(_coral(),204,137,1.1)+_g(_flower(V),206,99,1.2,-22)+_g(_splash(),331,141,.36)
		35:return _g(_whale(),223,115,1.28,-13)+_g(_jelly(),89,63,.47,12)+_flare(321,87,.49)
		36:return _g(_kelp(),213,186,.92)+_g(_flower(V),159,116,1.04,26)+_g(_flower(P),264,104,1.02,-18)
		37:return _g(_ship(false),219,119,1.12)+_g(_wisp(),141,61,.48)+_g(_wave(),310,174,.98)
		38:return _g(_tree(),218,132,1.04,-5)+_g(_jelly(),333,142,.60)
		39:return _g(_wisp(),211,107,.78,33)+_g(_lotus(V),208,157,.88)+_g(_flame(V),111,130,.48)+_g(_flame(V),326,98,.44)
		40:return _g(_glove(),198,142,.98,-48)+_flare(232,86,1.69)+_g(_moth(),310,64,.42,14)
		41:return _g(_wave(),193,138,1.56,8)+_g(_fish(),228,110,1.01,-22)+_g(_wave(),292,173,.80,0,true)
		42:return _g(_fishbone(),232,110,.91,25)+_g(_flute(),207,136,1.08,-28)
		43:return _g(_moon(),232,107,1.16,19)+_g(_fish(true),201,122,1.29,-15)
		44:return _g(_moth(),182,87,.70,-26)+_l("M115 3Q103 133 208 112T336 176Q351 221 273 245",R,4)+_g(_drop(),274,169,.57,1)
		45:return _g(_iceberg(),219,146,1.08)+_g(_lotus(P),224,117,1.09)
		46:return _g(_mirror(),204,106,1.0,10)+_g(_moon(),201,95,.49)+_tide_bow(210,185,.88)
		47:return _g(_ship(false,true),216,116,.97,-3)+_g(_jelly(),239,94,.75)+_g(_lotus(),138,168,.51)
		48:return _g(_snake(),227,118,1.18,-8)+_g(_drop(),199,159,.42)
		49:return _g(_rays(),217,116)+_g(_jelly(),129,147,.72,25)+_g(_jelly(),309,132,.81,-15)+_g(_jelly(P),223,110,1.13)+_flare(220,109,.63)
		50:return _g(_rays(),218,93,1.25)+_g(_splash(),207,129,1.4)+_g(_whale(),211,131,1.26,-14)+_g(_split(),251,107,1.13,35)+_flare(249,105,1.06)
		51:return _g(_moon(),237,89,.98,-30)+_g(_lotus(P),216,146,1.28)+_flare(219,167,.66)
	return ""

# The night market. Cat claws, bell ribbons and cast coins repeat in this suit.
func _coin() -> String:
	var s=_c(0,0,68,M,INK,4)+_c(0,0,60,P,B,2.3)+_c(0,0,55,M,D,2)
	s+=_p("M-22-22H22V22H-22Z",P,B,3)+_p("M-14-14H14V14H-14Z",K,D,3)
	for j in 4:
		s+=_g(_l("M-22-39Q0-62 22-39L14-33 8-41 0-34-9-41-15-33Z",B,3),0,0,1,j*90)
	s+=_l("M-59-18Q-49-52-16-59M-10 61Q27 68 50 34",W,3)
	return s

func _coin_storm() -> String:
	var s=""
	for j in range(7):
		var a=j*TAU/7
		s+=_g(_coin(),cos(a)*127,sin(a)*78,.30+(j%3)*.14,j*35)
	return s

func _bell_cat() -> String:
	var s=_p("M-16-55V-83H17V-55Z",M,INK,4)
	s+=_c(0,4,66,M,INK,4)
	s+=_p("M-69-6Q0-18 69-6L68 13Q0 5-68 13Z",P,B,3)
	s+=_p("M-65-3Q0-11 65-3L64 3Q0-1-64 3Z",M,D,2)
	s+=_c(0,36,12,K,B,3)+_l("M0 38V68",INK,4)
	s+=_l("M-56-21Q-43-54-12-52",W,4)
	s+=_p("M-4-70Q-31-111-64-77Q-38-46-1-69Q33-104 61-77Q34-43-4-70Z",SILK,INK,3)+_c(0,-70,12,R,B,3)
	return s+_spark(-39,-41,13)

func _tabby(nap:bool=false, bandit:bool=false) -> String:
	var s=_p("M-78-69L-39-44Q-3-56 36-44L74-69Q86-41 79-15Q105 60 1 64Q-103 60-79-15Z",M,INK,4.5)
	s+=_s("M-70-55L-44-37-70-22ZM69-56L44-37 69-22Z",SILK)
	s+=_s("M0-48L-10-46 0-21 8-46ZM-27-44L-19-20-15-47ZM17-46L21-19 30-43ZM-81-6L-55 2-85 6ZM80-6L54 4 83 5Z",B)
	s+=_s("M-21 9Q0-15 21 9Q50 2 77 22Q64 59 0 60Q-68 59-78 22Q-45 6-21 9",P)
	if bandit:
		s+=_p("M-78-21Q-16-31 0-11Q42-34 77-19Q50 30 0 11Q-53 34-78-21Z",K,INK,2)
	for j in [-1,1]:
		var eye=_l("M-14 3Q-3-12 13 3",INK,5) if nap else _e(0,0,8.5,12,INK,W if bandit else B,2)+_c(-3,-5,3.2,W)
		s+=_g(eye,32*j,-1,1,0,j<0)
		s+=_e(j*54,18,12,5,"#fa9978")
		var hairs=_l("M-53-3L-88-13M-53 3L-92 5M-53 9L-88 22",INK,2.2)
		s+=_g(hairs,0,23,1,0,j>0)
	s+=_p("M-7 14Q0 12 7 14L0 21Z",R,INK,2)
	s+=_l("M-16 26Q-7 35 0 23Q7 35 16 26",INK,3.8)
	return s

func _hat() -> String:
	var s=_p("M-126 15L-9-49Q8-55 21-47L129 14Q51 42-124 24Z",M,INK,4)
	s+=_l("M-120 17Q-38 4 124 17M-82-6L-14-16 64-10M-56-18Q0-11 55-21",B,2.8)
	for i in range(-3,4):s+=_l("M3-42L%d 12"%(i*25),B,2.1)
	s+=_l("M-111 21Q0 14 111 21",W,4)
	s+=_g(_letter(),58,-6,.22,14)
	return s

func _leap() -> String:
	var s=_l("M72 18Q149 38 146-30Q136-81 96-41",INK,28)+_l("M72 18Q149 38 146-30Q136-81 96-41",M,21)
	s+=_p("M-57 17Q-3-42 81-12Q95-2 87 17L119 57Q125 76 102 73L50 38-12 40-96 76Q-140 71-114 58Z",M,INK,4)
	s+=_l("M119-38L132-58M138-6H151M134 21L140 33M44-8L51 10M23-9L27 8M62-7L67 15",B,6)
	s+=_s("M-23 28Q30 14 62 26L-12 36-99 73-114 69Z",W)
	s+=_g(_sash(),-7,-4,.63,-16,true)+_g(_tabby(),-76,-22,.72,-9)
	s+=_g(_bell_cat(),-42,33,.24,17)
	return s

func _key() -> String:
	var s=_p("M-60 8H114V-8H99V-32H80V-10H68V-25H49V-8H-60Z",M,INK,4)
	s+=_l("M-52 0H101",W,2)
	s+=_p("M-115-47L-88-32Q-75-40-62-34L-36-48-33-3Q-34 41-76 42Q-129 38-115-47Z",M,INK,4)
	s+=_g(_paw(),-76,-1,.45)
	return s+_l("M-17-9V10M-8-9V10",B,5)

func _bag() -> String:
	var s=_p("M-14-49L-45-76Q-25-93-9-77Q7-97 30-75L16-51Q99-8 79 42Q73 85-2 78Q-107 76-75 13Q-61-33-14-49Z",SILK,INK,4)
	s+=_l("M-30-38Q0-45 24-35M-67 28Q-72 67-8 64M-14-37L-34-4M11-37L34-4",P,3)
	s+=_l("M-24-53L25-44M-18-43Q-6-56 14-50Q60-76 79-48T85 5",M,6)
	return s+_g(_coin(),-1,11,.57,11)+_g(_bell_cat(),82,9,.27)

func _chest() -> String:
	var s=_p("M-90 1V-39Q-88-80-50-80H50Q86-80 89-39V3Z",SILK,INK,4)+_p("M-79-8V-38Q-75-69-50-69H50Q76-69 77-42V-7Z",K,M,3)
	for j in 5:s+=_g(_coin(),j*34-68,-15-(j%2)*16,.34+j*.03,j*18)
	s+=_p("M-96-1H96L85 71H-85Z",M,INK,4)+_p("M-82 9H82L74 56H-73Z",SILK,INK,3)
	s+=_l("M-58 0L-54 63M57 0L54 64",M,12)+_p("M-16-1H16V26L0 42-16 26Z",M,D,3)+_c(0,13,6,K)
	return s+_spark(-33,-51,17)+_spark(56,-21,11)

func _dice() -> String:
	var s=_p("M-66-42L-11-74 65-42V25L-1 70-66 35Z",P,INK,4)
	s+=_p("M-66-43L0-10 65-42-11-75Z",W,INK,2)
	s+=_p("M0-10L65-42V25L0 69Z",SILK,INK,3)
	s+=_e(-4,-43,17,10,R,D)
	for i in 2:
		for row in 2:
			s+=_e(-48+i*27,-11+39*row+i*10,8,10,INK)
	s+=_e(16,0,6.2,9,P)+_e(31,13,6.2,9,P)+_e(47,25,6.2,9,P)
	return s

func _hook() -> String:
	var s=_p("M22-58V13C20 84-63 69-57 10L-37 15-59-29C-67-27-83 3-77 32C-70 103 39 95 42 17V-58Z",M,INK,4)
	s+=_c(32,-62,18,NONE,INK,12)+_c(32,-62,18,NONE,M,7)
	return s+_l("M33-46V12Q36 54-3 67",W,3)+_l("M32-60Q91-75 70-128",P,3)

func _spool() -> String:
	var s=_c(0,0,66,SILK,INK,5)
	for i in 5:
		s+=_l("M%d-51Q%d 9-59 %d"%[8+9*i,10-20*i,6+i*6],P,2.4)
		s+=_l("M-49 %dQ21 %d %d 46"%[15+5*i,18-9*i,22+6*i],L,3)
	s+=_l("M70-39Q99-21 73 23Q66 59 101 51T147 71",R,5)
	return s

func _wine() -> String:
	var s=_p("M-25-64H22L14-33C123 29 67 83 8 81H-19C-104 66-77-4-15-33Z",T,INK,5)
	s+=_p("M-30-85H30V-64H-30Z",M,INK,4)+_s("M-28-80H35L57-41 17-53-35-47Z",SILK)
	s+=_l("M-22-60H27M31-53Q50-66 73-38",M,5)+_g(_seal(),0,23,.62)
	return s+_l("M-33-5Q-66 29-45 44",W,4)

func _eyes() -> String:
	var s=_p("M-128 3Q-9-104 116-6Q-7 114-128 3Z",P,INK,5)
	s+=_c(-4,0,49,T,INK,3)+_e(-4,0,11,45,K,L)
	s+=_l("M-114-8Q-6-101 116-15",K,9)+_c(10,-22,11,W)
	return s+_spark(-19,-12,24)

func _market() -> String:
	var s=_l("M-8-26Q15 54 230 23Q396 8 450-39",INK,4)
	for i in 7:
		var x=36+i*61
		var y=48-int(absf(i-3.0)*14)
		var lamp=_e(0,0,18,26,SILK,INK,2)+_l("M-9-23H9M-8 23H8M0 23V37",M,4)+_l("M-13-13V12M-15-4H15",L,1.8)
		s+=_g(lamp,x,y,.72+(i%3)*.14,-10+i*4)
	return s

func _boots() -> String:
	var s=_p("M-61-70H21L25-11Q42 8 76 16Q104 39 89 62Q64 83-23 53L-29 62-78 53Q-58 3-61-70Z",T,INK,5)
	s+=_p("M-68-75H28V-51H-65ZM-76 37Q39 64 86 48L93 62Q72 84-78 50Z",M,INK,3)
	s+=_l("M-56 4L26-20M-59-16L30 0",SILK,10)
	return s+_g(_wing(),-47,-15,.71,-3,true)+_g(_coin(),-20,-7,.29)

func _whistle() -> String:
	var s=_p("M-112 22L-71-31 53-22Q85-49 101 2Q98 39 53 37Z",S,INK,4)
	s+=_l("M-81 6L-65-17 33-9",W,4)+_c(71,3,49,S,INK,4)+_c(71,3,35,K,M,3)
	return s+_g(_paw(),73,7,.38)+_p("M-32-27L-9-26-1-14-37-16Z",INK,INK)

func _fireworks() -> String:
	var s=""
	for j in 18:
		var ray=_l("M0 15Q-9 39 0 73",P if j%3 else JADE,3)+_c(0,80,4,W)
		s+=_g(ray,0,0,.62+(j%3)*.23,j*20)
	return s+_flare(0,0,.78)

func _tail() -> String:
	var d="M-116 68C-6 122 158-12 71-69C7-112-76-42-33-14Q-6 9 13-31"
	return _l(d,INK,50)+_l(d,M,41)+_l("M-79 53L-89 85M-23 43L-17 76M40 16L63 40M64-34L104-41M25-58L20-88",B,10)+_l("M-39-34Q-39 0 8-25",W,15)

func _amber(i:int) -> String:
	match i:
		0:return _rush()+_g(_fishbone(),218,121,1.16,-23)+_flare(314,87,.45)
		1:return _market()+_g(_tabby(),216,141,1.15)+_g(_hat(),213,88,1.13,-9)
		2:return _g(_sash(),202,63,1.15,7)+_g(_bell_cat(),224,126,1.14,17)+_flare(254,83,.5)
		3:
			var s=_g(_paw(),229,140,1.36,12)
			for j in range(3):
				s+=_g(_p("M-95 81Q-37-28 114-55Q-25-4-95 81Z",P,B),189+j*38,116+j*7,1.0,-7)
			return s
		4:return _g(_coin_storm(),213,119)+_g(_coin(),213,119,1.02,12)
		5:return _g(_paw(),176,135,1.13,-9)+_g(_comet(),311,69,.87,-17)+_flare(277,89,1.11)
		6:return _market()+_g(_fish(),221,139,1.17,-18)+_g(_bell_cat(),331,134,.53,11)
		7:return _g(_tabby(false,true),139,138,.85,-15)+_g(_bell_cat(),267,117,.97,21)+_g(_paw(),220,161,.61,18)
		8:return _rush(false)+_g(_leap(),218,124,1.11,-14)+_g(_fish(),303,38,.45,2,true)
		9:return _g(_splash(),218,139,1.06,-31)+_g(_brush(),212,118,1.20,-28)+_g(_coin(),316,110,.34)
		10:return _g(_key(),224,115,1.29,-17)+_flare(135,106,.57)
		11:return _g(_coin(),134,108,.65)+_g(_coin(),298,91,.75)+_g(_bag(),216,124,1.07,16)
		12:return _g(_rays(),219,104,.98)+_g(_chest(),223,130,1.16,6)
		13:return _g(_coin_storm(),204,124,.98,-18)+_g(_dice(),204,123,.93,12)
		14:return _g(_fish(),173,76,.87,12)+_g(_fish(),263,160,.87,180)+_flare(213,106,.64)
		15:return _g(_fish(),170,145,.96,-11)+_g(_hook(),290,86,.96,15)+_g(_coin(),225,116,.34)
		16:return _market()+_g(_tabby(),214,100,.93)+_g(_bell_cat(),219,176,.52)+_g(_paw(),314,94,.65,18)+_g(_coin(),143,160,.51)
		17:return _g(_dice(),159,112,.90,-21)+_g(_dice(),260,111,.99,10)+_g(_bell_cat(),221,162,.48)
		18:return _market()+_g(_bowl(),213,138,1.21)+_g(_fish(),216,83,.79,-12)+_l("M184 44Q171 19 205 9M248 38Q239 17 278 4",P,3)
		19:return _g(_tail(),219,111,.99,-12)+_g(_bell_cat(),165,113,.56,17)
		20:return _g(_bag(),163,97,.88,117)+_g(_coin(),239,146,.68,12)+_g(_coin(),326,177,.31)
		21:
			var s=_g(_bowl(),220,133,1.29)
			for j in 4:
				s+=_l("M%d 109q-21-7-11-24t5-29"%(199+j*12),L,6)
			return s+_l("M153 58L362 24M156 61L369 36",R,6)+_g(_fishbone(),272,94,.43,18)
		22:return _g(_spool(),180,133,1.14,6)+_g(_tabby(),292,82,.68,15)
		23:return _g(_paw(),154,134,.96,-24)+_g(_paw(),270,113,1.12,21)+_g(_coin(),217,179,.31,8)
		24:return _g(_cage(),167,136,1.07,-8)+_g(_bird(),272,87,.87,19)+_g(_key(),307,167,.50,-5)
		25:return _g(_bowl(),209,87,.95,178)+_g(_coin(),187,153,.58)+_g(_fishbone(),236,146,.86,23)
		26:return _g(_rays(),213,123)+_g(_fish(),217,112,1.20,-20)+_g(_coin(),240,161,.59)
		27:return _g(_tail(),166,146,.85,15)+_g(_tabby(true),228,134,1.07,12)+_g(_moon(),307,61,.39,-17)
		28:return _g(_flare_wheel(),205,124,1.12,15)+_g(_coin(),205,124,.49)+_flare(264,52,.57)
		29:return _l("M142-9Q154 143 271 72T308-10",M,6)+_g(_fishbone(),213,125,.93,-11)+_g(_bell_cat(),233,182,.39)
		30:return _g(_wine(),199,112,1.03,9)+_g(_tabby(false,true),295,123,.74,20)+_g(_paw(),254,152,.59)
		31:return _market()+_g(_bell(),214,114,1.03,17)+_g(_sash(),190,183,.69,-11)
		32:return _g(_tabby(),161,155,.81,-12)+_g(_moth(M),271,99,.88,16)
		33:
			var s=""
			for j in 8:
				var a=j*PI/4
				s+=_g(_tabby(),216+cos(a)*131,123+sin(a)*82,.39,sin(a)*17)
			return s+_g(_tabby(false,true),214,122,.89,-10)
		34:return _g(_coin_storm(),210,125)+_g(_bag(),207,116,.79,-12)+_g(_coin(),285,160,.51)
		35:return _g(_letter(),221,125,1.23,13)+_g(_compass(),254,110,.56)+_g(_paw(),157,116,.46)
		36:return _g(_whistle(),219,125,1.18,-22)+_flare(297,82,.69)+_g(_sash(),132,151,.64,11)
		37:return _g(_moon(),175,113,1.22,-11)+_g(_leap(),246,139,.90,-31,true)
		38:return _g(_arrow(),228,118,1.12,-20,true)+_g(_bowl(),202,126,1.11,-57)+_g(_tabby(),117,112,.73)
		39:return _market()+_g(_chest(),208,138,1.02)+_g(_hook(),302,75,.82,-7)+_flare(213,102,.81)
		40:return _g(_bell_cat(),148,113,.84,-17)+_g(_bell_cat(),272,102,.94,15)+_flare(225,151,.86)
		41:
			var s=_g(_tree(),208,126,1.05)
			for a in [[106,77],[151,53],[210,61],[267,57],[307,76],[171,109],[252,114]]:s+=_g(_coin(),a[0],a[1],.41,_rand(-40,50))
			return s
		42:return _g(_rays(),208,100)+_g(_tabby(false,true),216,121,1.18,-8)+_g(_key(),237,174,.75,7)
		43:return _g(_boots(),216,119,1.1,-20)+_g(_cloud(),326,149,.83,2)
		44:return _market()+_g(_leap(),124,111,.72,-11)+_g(_leap(),229,149,.83,9)+_g(_leap(),305,87,.66,-29)
		45:return _g(_tower(),188,123,.96,17)+_g(_disc(),245,104,.91,-9)+_l("M246 61V106L277 97",L,6)+_g(_paw(),237,151,.47,18)
		46:return _g(_eyes(),215,124,1.21,-12)+_flare(163,117,.53)
		47:return _g(_moon(),161,126,.94,-18)+_g(_moon(),277,101,.87,12,true)+_g(_bell_cat(),219,133,.54,6)
		48:return _market()+_g(_fireworks(),136,87,.86)+_g(_fireworks(),289,109,1.12)+_g(_tabby(),218,179,.69,4)
		49:return _g(_palace(),220,146,.94)+_g(_fish(),200,107,1.10,-30)+_g(_fish(),300,149,.8,-42)+_tide_bow(211,196,.96)
		50:return _g(_coin_storm(),212,107,1.19,9)+_g(_tabby(),215,115,1.25,-8)+_g(_hat(),211,69,1.19,-9)+_g(_bell_cat(),221,184,.53)
		51:return _g(_wing_mail(),157,76,.63,-19)+_g(_letter(true),229,127,1.18,7)+_g(_paw(),313,162,.49,31)+_flare(228,136,.54)
	return ""

# End of the printing plates.

func _paw() -> String:
	var s=_p("M-34 11Q-24-26-1-22Q20-28 33 7Q78 39 41 53Q19 59 0 42Q-25 59-42 54Q-71 35-34 11Z",SILK,D,4)
	for i in [-1,1]:
		s+=_g(_e(0,0,14,22,R,D,3)+_l("M-8-7Q-3-19 4-15",L,2),i*57,-24,1,i*28)
		s+=_g(_e(0,0,17,24,SILK,D,3)+_l("M-8-7Q-3-19 4-15",W,2),i*21,-48,1,i*11)
	return s+_l("M-44 26Q-30 12-24-2M-30 40Q-10 30 1 35",L,3)

func _bow() -> String:
	var s=_p("M25-98C-57-85-45-32-73-5L-72 6C-43 41-64 83 24 98C-67 76-18 33-52 0C-21-31-47-75 25-98Z",M,INK,4)
	s+=_l("M21-93L-19 0 21 93",W,2.5)
	return s+_g(_arrow(),5,0,.94)

func _wing_mail() -> String:
	return _g(_wing(),36,-5,.94,-6)+_g(_wing(),-36,-5,.94,-6,true)+_g(_letter(),0,13,.71)

func _bird() -> String:
	var s=_p("M-41 23Q-52-41-14-51Q16-71 46-36L52-20 74-7 49 0Q65 74-27 51L-99 63Z",SILK,INK,4)
	s+=_s("M-21 6Q18-1 44 5Q53 55-23 48L-59 51Z",P)
	s+=_p("M-7-17Q-44-26-90 37Q-17 34 3-6Z",K,INK,2)
	s+=_p("M48-18L75-9 46-4Z",M,D)+_c(23,-27,9,INK,W,3)+_c(25,-30,3,W)
	s+=_l("M-72 34Q-36 15-15-8M-63 19Q-26-8-22-11M-10 48L-16 67 1 65M18 41V67L31 66",M,3)
	return s

func _kite() -> String:
	var s=_p("M0-85L74-21 18 22 0 78-20 21-73-22Z",P,INK,4)
	s+=_s("M0-80V68L15 16 66-19Z",SILK)+_s("M0 62L-18 14-67-19 0-28Z",K)
	s+=_l("M-69-20Q0-43 70-20M0-78V74",L,4)
	s+=_g(_seal(),0,-24,.38,14)
	return s+_l("M0 72Q-18 40-75 74T-145 79",R,4)+_s("M-57 62L-38 79-34 58-62 80Z",M)

func _flare_wheel() -> String:
	var s=""
	for i in 7:
		s+=_g(_p("M-17-38Q53-133 84-49Q50-90 10-20Z",M,INK,3)+_l("M0-42Q24-72 45-72",W),0,0,1,i*360.0/7)
	return s+_c(0,0,44,K,L,4)+_c(0,0,26,SILK,L,3)+_spark(0,0,22)

func _bridge() -> String:
	var s=_p("M0 22Q66 19 170-64L223-60 201-39Q76-31 0 73Z",K,M,4)
	for i in 7:
		var y=roundi(16-pow(i,1.6)*4.0)
		var x=14+27*i
		s+=_l("M%d %d v-38"%[x,y],M,4)+_c(x,y-37,4,P)
	return s+_l("M8-12Q57-9 181-100",B,5)

func _candle() -> String:
	return _e(0,64,80,15,M,INK,4)+_p("M-22 61V-18Q-19-35 0-35Q22-33 22-18L21 61Z",P,D)+_s("M9-24Q22-40 23-8L18 59H9Z",SILK)+_l("M0-18V-45",INK,4)+_g(_flame(),0,-63,.52,8)+_flare(-15,-69,.53)

func _courier() -> String:
	var s=_g(_sash(),-60,-26,1.07,11)
	s+=_p("M-33 10L-59 47-105 43-119 25-124 48-111 70-39 77 1 37 44 52 19 111 35 117 76 47 67 30 11-5Z",K,INK,4)
	s+=_l("M-101 48L-105 65M45 61L60 68M19 31L54 46",M,4)
	s+=_p("M-6-37C-29-25-39-4-101 2L-71 10-103 27Q-40 32 2 15L31 26 34 4Q51 16 71-1L68-23 50-15 25-39Z",P,D,3)
	s+=_s("M-11-8L-72 22-34 21 2 7 9 17 17 0 26-27Z",M)
	s+=_p("M-4-36Q-44-40-22-79Q-6-103 30-79L28-62 36-53 30-51 28-43 12-38Z",P,D)
	s+=_p("M20-77L19-59 8-72Q14-54 3-43L-22-49-38-34-34-53-72-48Q-46-65-34-69Q-8-113 25-87L39-67Z",K,INK,2)
	s+=_l("M-40-60Q-5-105 27-84M-34-51L-16-59",L,2.5)
	s+=_s("M20-61L27-62 26-56Z",INK)+_g(_flower(),-16,-73,.17)
	s+=_s("M-32-34Q10-48 28-38L20-24-45-20Z",SILK)
	s+=_l("M-23-25L0-6-66 38M34-8L58 1M-79 19L-61 15",B,4)
	s+=_g(_letter(),-35,11,.30,-13)+_g(_blade(),100,-38,.40,-37)
	return s+_p("M71-22L77-24 84-15 77-10 67-12Z",M,D,2)

func _comet() -> String:
	return _s("M-96 65Q-27 16 17-19Q55-47 118-60Q42-31 25-12Q-9 38-96 65Z",F)+_l("M-56 47L74-44M-103 61Q-33 26 7-24",W,2.7)+_flare(-38,27,.72)

func _blossom_stem() -> String:
	var s=_p("M-172 76Q-71 71-18-32Q10-78 85-70L5-54-6-33 48-46-15-17Q-76 85-170 89Z",K,INK)
	s+=_l("M-134 74Q-68 71-12-28",L,2)
	for petal in [[-65,28,45],[-28,-9,63],[25,-65,42],[74,-70,31],[11,-37,32]]:
		s+=_g(_flower(),petal[0],petal[1],petal[2]*.01,_rand(0,90))
	return s

func _red(i:int) -> String:
	match i:
		0:return _rush()+_g(_swallow(),211,96,.86,-6)+_g(_blade(),223,136,1.24,-17)+_flare(330,81,.51)
		1:return _g(_letter(),219,125,1.23,-12)+_g(_seal(),248,131,.76,-10)
		2:return _g(_comet(),153,167,1.5)+_g(_arrow(),221,126,1.31,-30)+_flare(348,52,.73)
		3:return _g(_cloud(),116,111,1.19)+_g(_cloud(),315,159,1.22)+_g(_blade(1),188,118,.98,-34)+_g(_blade(1),251,141,1,-34)+_flare(258,74,.65)
		4:return _rush()+_g(_sash(),110,150,1.1,-18)+_g(_blade(),253,122,1.18,-32)+_flare(196,151,.87)
		5:return _g(_pagoda(),56,117,1)+_g(_pagoda(),367,111,.95)+_g(_wing_mail(),216,120,1.04,-11)
		6:return _rush(false)+_g(_pagoda(2),100,175,1.66)+_g(_courier(),204,111,.93,14)
		7:return _g(_arrow(),212,122,1.15,-28)+_g(_blade(),223,119,1.05,-132)+_flare(220,109,1.07)
		8:return _g(_flame(),177,138,.89,-62)+_g(_feather(),244,112,1.28,0)+_flare(288,71,.53)
		9:return _g(_rays(),230,109)+_g(_glove(),221,126,1.12,21)+_flare(244,69,.65)
		10:return _g(_blade(),205,115,1.0,-124)+_g(_blade(1),226,123,1.06,-39)+_flare(216,106,.62)
		11:return _g(_flame(),190,98,1.28,-16)+_g(_letter(),221,139,.95,15)+_g(_flame(),265,160,.7,18)
		12:return _g(_flare_wheel(),218,123,1.09)+_flare(288,87,.61)
		13:return _g(_blossom_stem(),259,128,1.12,13)+_g(_bird(),226,114,.92,-19)
		14:return _rush()+_g(_flame(),157,93,.93,-48)+_g(_blade(3),218,124,1.31,20)+_g(_flame(),273,98,.56,-24)
		15:return _g(_blade(2),204,102,1.26,21)+_g(_blade(2),217,140,1.17,-9,true)+_flare(209,132,.76)
		16:return _g(_rays(),212,101,1)+_c(212,101,69,F,W,4)+_g(_cloud(),220,152,1.61)+_g(_swallow(),260,97,.45)
		17:return _g(_sash(),233,22,.96,20)+_g(_blade(1),217,104,1.05,90)+_flare(217,216,.86)
		18:return _rush(false)+_g(_compass(),226,123,1.03,31)+_g(_sash(),306,175,.75)
		19:return _g(_comet(),153,115,1.23,180)+_g(_flame(),229,122,1.17,-29)+_g(_flame(),291,72,.32,47)
		20:return _g(_blossom_stem(),224,128)+_g(_flute(),212,111,1.08,-21)+_flare(295,87,.64)
		21:return _g(_kite(),228,113,1.1,18)+_g(_cloud(),121,167,.69)
		22:return _g(_feather(),163,83,.96,25,true)+_g(_feather(),283,70,.79,-12)+_g(_letter(),219,148,1,-11)
		23:
			var s=_rush()
			for j in 5:s+=_g(_arrow(),87+73*j,97+(j%2)*44,1.02,127)
			return s+_flare(119,204,.9)
		24:return _g(_blossom_stem(),176,127,1.42,18)+_g(_blade(),219,114,1.21,32)+_g(_flower(),266,158,.43,26)
		25:return _g(_wing(),109,153,1.38,-9)+_g(_bird(),244,110,1.34,9)+_flare(268,76,.40)
		26:return _g(_blade(3),229,103,1.19,-18)+_g(_sash(),160,144,.94,16)+_g(_seal(),178,132,.47)
		27:return _g(_drum(),191,128,1.11,-7)+_flare(242,103,.76)
		28:return _g(_swallow(),139,143,.92,-11)+_g(_swallow(),293,96,.84,18,true)
		29:return _g(_rays(),176,112)+_g(_flame(),228,134,1.4,14)+_g(_cloud(),218,161,1.74,-7)
		30:return _g(_shield(),223,117,1.09,14)+_g(_flower(),222,119,.72,11)
		31:return _g(_pagoda(),204,96,1.62)+_g(_wing_mail(),300,126,.54,-28)+_g(_comet(),142,159,.94)
		32:return _g(_seal(),220,123,1.45)+_g(_split(),214,120,1.36,-25)+_flare(225,121,.92)
		33:return _g(_flare_wheel(),203,129,.90,37)+_g(_sash(),284,90,.97,-23)+_g(_swallow(),296,65,.54,25)
		34:return _g(_bridge(),0,183)+_g(_bridge(),440,203,.92,15,true)+_g(_split(),218,108,1.29,33)
		35:return _c(219,124,87,P,L,4)+_c(247,99,76,K)+_g(_blade(),225,140,1.25,-17)+_flare(318,87,.6)
		36:return _g(_candle(),223,128,1.13,9)+_g(_swallow(),316,90,.53,4)
		37:return _g(_sash(),211,128,1.6,-11)+_g(_seal(),155,94,.62)+_g(_seal(),291,138,.62)+_l("M147 94Q119 210 237 146T294 136",R,7)
		38:return _g(_bow(),213,115,1.12,-18)+_flare(323,69,.82)
		39:return _g(_sash(),141,152,.92,-27)+_g(_fan(),226,119,1.17,18)
		40:
			var s=""
			for j in 5:s+=_g(_comet(),56+j*85.0,163 if j%2==0 else 67,.87,-14)
			return s+_g(_comet(),222,125,1.55,-4)
		41:
			var s=""
			for j in [-3,-2,-1,3,2,1,0]:
				s+=_g(_blade(1),216+j*31,124+abs(j)*14,.78,-90+j*17.5)
			return s+_flare(215,66,.66)
		42:return _g(_feather(),134,109,.88,-32)+_g(_feather(),222,95,1.05,10)+_g(_feather(),300,133,.97,44)+_g(_flame(),219,173,.66)
		43:return _g(_wave(),98,123,1.85)+_g(_wave(),352,112,1.95,0,true)+_g(_blade(1),217,119,1.10,101)+_flare(211,172,.9)
		44:return _g(_hourglass(),218,118,1.09,27)+_g(_comet(),251,107,.80,69)
		45:return _rush()+_g(_sash(),96,120,1.42,20)+_g(_courier(),234,116,1.03,-11)
		46:return _g(_cage(),160,146,.96,-9)+_g(_split(),160,141,.80,19)+_g(_swallow(),286,104,1.07,27)
		47:return _g(_rays(),219,119)+_c(219,119,72,F,L,3)+_rush()+_g(_arrow(),190,114,1.18,124)+_g(_arrow(),280,118,.80,122)
		48:return _g(_blossom_stem(),215,131,1.41,20)+_g(_flower(),215,109,1.27,13)+_flare(263,134,.47)
		49:return _g(_rays(),215,119)+_g(_flame(),169,126,1.24)+_g(_swallow(true),238,115,1.13,2)
		50:return _g(_rays(),200,120,1.27)+_c(196,111,70,F,W,3)+_g(_split(),197,118,1.6,33)+_g(_blade(2),221,118,1.51,-17)+_flare(318,76,.86)
		51:return _g(_flower(),136,116,1.26)+_g(_wing_mail(),231,107,1.1,-17)+_g(_sash(),200,188,1.23,-4)+_flare(247,94,.55)
	return ""

# Courier relief blocks. Each blade has its own chamfer, sharpened glint and
# knot. All small motifs use their own axes so they can be reused in a scene.
func _blade(mode:int=0) -> String:
	var s=""
	match mode:
		0:
			s+=_p("M-64-12Q16-10 128-36Q89 5-64 14Z",S,INK,4)
			s+=_s("M-56-5Q67-14 116-31Q73-4-56 7Z",K)
			s+=_l("M-60 10Q60 1 113-27",W,2.4)
		1:
			s+=_p("M-65-14H79L126 0 79 13H-65Z",S,INK,4)
			s+=_s("M-49-10L119 0-49 5-36-3Z",K)
			s+=_l("M-41-6L93-1-40 1",L,1.5)
			s+=_s("M-54 9L119 0 76 10Z",W)
		2:
			s+=_p("M-67-10L-17-27-25-18 45-31 35-20 80-24 124-45C102-2 12 40-66 17Z",SILK,INK,4)
			s+=_s("M-53 4Q56-5 116-37Q81 5-31 20L-4 8Z",M)
			s+=_l("M-25 18Q57 7 108-30",W,2)
		3:
			s+=_p("M-62-9L71-12 57-24 129 0 57 24 71 11-62 9Z",M,INK,4)
			s+=_s("M-47-5H68L118 0 68 5-47 4Z",INK)
			s+=_l("M62-6L108 0 62 7",W,2)
	s+=_p("M-118-7H-54V8H-118L-126 0Z",SILK)
	s+=_l("M-113-6L-105 6-97-6-89 6-81-6-73 6-65-6",L,3)
	s+=_p("M-73-28Q-43-23-42-37L-44-20-60-4-44 16-40 34Q-54 21-73 25L-64 7-64-8Z",M)
	s+=_c(-54,0,10,M,INK,2)+_c(-54,0,5,SILK,INK)
	s+=_c(-118,0,9,M,INK)+_l("M-58 8L-45 22M-58-9L-50-18",W)
	return s

func _sash(fabric:String=SILK) -> String:
	return _p("M98 8C50-76 6 28-48-8Q-76-20-120-4Q-85-4-55 31L-51 16C-5 71 55-42 91 21L107 40Z",fabric,INK,2.5)+_l("M-103-4C-52-15-44 43 9 12S76-28 92 7",L,2.7)+_l("M-53 6Q-28 45 13 13M33-9Q73-40 86-3",R,3.4)

func _arrow() -> String:
	var s=_p("M-109-5H66V5H-109Z",M,INK,2.4)
	s+=_p("M47-1L24-19Q81-14 121 0Q77 14 24 19Z",S,INK,3)
	s+=_s("M49 0L30-15 111 0Z",W)+_s("M43 0H108L56 6Z",INK)
	s+=_p("M-106 0L-124-19-69-15-46 0-69 15-124 19Z",SILK)
	s+=_l("M-111 0H35M-96-13L-82 0-96 14M-81-12L-67 0-80 12",L,2.6)
	return s

func _seal() -> String:
	var s=_p("M-23-54Q-9-73 8-57Q30-67 36-41Q62-38 53-12Q73 7 50 23Q46 50 32 47Q18 66-4 57Q-30 69-36 46Q-67 39-55 20Q-72 1-55-7Q-65-29-42-34Q-43-56-23-54Z",SILK,D,4)
	s+=_c(0,0,48,R,D,4)+_c(0,0,42,SILK,"#ff8a4a",2.7)
	s+=_p("M-29-15L0-5 29-15 18-5 31-8 0 20-34-8-18-5Z",M,D,2)
	s+=_l("M-21-19L0-11 18-19M-17 15L0 27 20 13",L,2.2)
	s+=_p("M0-29L5-16 0-10-5-16Z",P,D)
	s+=_l("M-51 1Q-51-44-8-50M12 50Q41 40 47 22",L,2.7)
	return s

func _letter(paw:bool=false) -> String:
	var s=_p("M-95-56L95-56V56H-95Z",P,INK,5)
	s+=_l("M-88-49H88V49H-88ZM-92 55L-20-6M22-6L92 55",B,2)
	s+=_s("M-88-43Q0 80 89-42L88-49H-88Z","#b87839")
	s+=_p("M-95-56L-10 6Q0 12 10 6L95-56Z",P,B,3)
	s+=_s("M-82-48H82L0-35Z",W)+_l("M-88-46L-13 8M88-46L14 8",L,2.8)
	s+=_g(_seal(),0,5,.41)
	if paw: s+=_g(_paw(),35,13,.49,-14)
	return s

func _feather() -> String:
	var s=_p("M-75 52Q-92-4-27-30L-43-13Q-17-40 7-45L-4-30Q25-55 86-68L63-39 70-40Q33 20 6 16L15 6Q-9 29-42 28L-31 17-68 55Z",M,INK,4)
	s+=_s("M80-65L-71 47Q-67-4-10-31L-29-14 46-48Z",SILK)
	s+=_l("M-108 69Q-63 42 74-61",W,4)
	for i in 7:
		var x=-64+i*17
		var y=44-i*13
		s+=_l("M%d %d q7-20 21-33 M%d %d l27-7"%[x,y-7,x+6,y],L,1.6)
	return s

func _wing() -> String:
	var s=_p("M-22 40Q1-10 97-65L80-41 109-54C99-16 44-2 33-1Q69-5 79-8Q56 17 14 18L42 21Q16 42-22 40Z",P,INK,3)
	s+=_s("M-18 37Q43-48 90-54Q32-12 29-4L13 8Q32 1 60 0Q42 11 0 18Z",SILK)
	s+=_l("M-15 36L83-52M48-23L100-47M17 14L43 8",L,2.1)
	return s

func _swallow(phoenix:bool=false) -> String:
	var s=_p("M-25 17Q-62 3-88-67Q-50-57-14-29L7 4Z",K,INK,4)
	s+=_s("M-33 6L-76-55-58-45-63-49-36-12-48-37-20-11Z",A)
	s+=_p("M-64 10C-24 4 6-27 44-19Q61-44 80-18L102-13 82-7Q77 7 53 8C25 27 1 34-29 32Q-59 55-113 74L-53 28-111 45Z",K,INK,4)
	s+=_s("M-37 29Q8 21 22-6Q42-3 63 5Q28 31-37 29Z",P)
	s+=_s("M45-21L78-15 70 2 54 1Z",SILK)
	s+=_p("M0-6C18-51 59-78 74-84Q62-39 43-9L43-21Q27 5-7 15Z",K,INK,3)
	s+=_l("M5 4Q15-45 67-77L22-17 57-53 32-6M-87-64L-27-12",M,3)
	s+=_p("M76-18L103-13 80-10Z",M,INK,2)+_c(68,-16,3.6,W)+_c(69,-16,1.7,INK)
	if phoenix:
		s+=_s("M-47 19C-100 56-115-29-160 5Q-130-29-91-2Q-67 18-33 12Z",F)
		s+=_l("M-28 24C-89 77-134 26-156 39M40-22Q39-45 58-50M44-20Q58-54 79-47",L,4)
		s+=_g(_feather(),-82,51,.61,15)
	return s

func _flower(c:String=SILK) -> String:
	var s=""
	var petal=_p("M0 0C-12-9-36-42-19-55Q-8-64 0-53Q12-69 24-54C40-36 13-3 0 0Z",c,D,2)
	petal+=_l("M-7-9Q-12-31-22-38M6-7L16-29M4-10L6-41",P,1.6)
	for i in 5:s+=_g(petal,0,0,1,i*72)
	s+=_c(0,0,12,M,D)
	for i in 9:
		s+=_g(_l("M0 0V-22",L,1.2)+_c(0,-22,3.4,W),0,0,1,i*40)
	return s

func _flame(c:String=F) -> String:
	var s=_p("M5 78C-63 75-77 29-53-13L-47 6C-37-13-36-32-18-41L-24-16Q1-45-7-87C47-41 22-29 37-1Q54-13 47-34C95 23 52 72 5 78Z",c,D,3)
	s+=_s("M5 69Q-37 68-42 23L-26 35Q-22 12-2-11L-4 6Q11-6 9-42Q40-30 28 25L44 3Q60 60 5 69Z",L)
	s+=_s("M4 60C-15 50-10 25 14 9L24 35Q21 57 4 60Z",W)
	s+=_l("M-47 28Q-50 56-17 68M45 41Q33 70 11 70",W,3)
	return s

func _flare(x:int,y:int,z:float=1) -> String:
	return _g(_c(0,0,64,LIGHT)+_spark(0,0,46,L)+_spark(0,0,29,W),x,y,z,15)

func _rush(up:bool=true) -> String:
	var s=""
	for i in 14:
		var y=_rand(0,302)
		s+=_l("M-19 %d l%d %d"%[y,_rand(38,264),-_rand(38,108)],_mist,_rand(2,17)*.1)
	return _fade(_g(s,0 if up else 432,0,1,0,not up),.68)

func _split() -> String:
	return _p("M-40-99L-2-22-22-34 18 21 5 17 39 97 24 21 44 28 4-27 16-21Z",P,INK,2)+_l("M-39-95L6-14-10-21 33 56",W,3)

func _chain(num:int=6) -> String:
	var d=""
	for i in num:
		d+=_e(i*30-73,0,21,12,INK,B,9)+_e(i*30-73,0,21,12,NONE,M,6)
		if i>0:d+=_l("M%d 0h30"%(i*30-103),L,4)
	return d

func _shield() -> String:
	var s=_p("M-83-52Q-29-52 0-83Q30-52 83-52Q78 46 0 87Q-75 45-83-52Z",M,INK,4)
	s+=_p("M-69-40Q-16-45 0-65Q18-45 69-40Q50 41 0 70Q-48 42-69-40Z",K,INK,3)
	s+=_s("M-63-35Q-27-39 0-59V64Q-51 29-63-35",A)
	s+=_l("M0-61V68M-67-40Q-46 14 0 37Q44 16 68-41",L,2.6)
	for i in [-1,1]:
		for j in 4:
			s+=_c(i*(73-5*j-j*j*2),-44+j*26,3.6,P,INK,1.4)
	s+=_c(0,-4,27,M,INK,3)+_c(0,-4,19,A,INK)+_spark(0,-4,17)
	return s

func _rays() -> String:
	var s=""
	for i in 18:
		s+=_g(_s("M-2-60L0-196 3-60Z",L),0,0,.75+(i%3)*.12,i*20)
	return _fade(s,.68)

func _disc(c:String=M) -> String:
	var s=_c(0,0,75,c,INK,4)+_c(0,0,66,K,INK,2)+_c(0,0,60,NONE,L,2)
	for i in 24:
		s+=_g(_l("M0-63V-56" if i%3==0 else "M0-63V-59",W,1.5),0,0,1,i*15)
	return s

func _compass() -> String:
	var s=_c(0,-80,18,NONE,M,8)+_disc()
	for i in 4:
		s+=_g(_s("M0-58L-13-10 0 0Z",SILK if i==0 else P)+_s("M0-58L13-10 0 0Z",M),0,0,1,i*90)
		s+=_g(_s("M-12-12L-37-37-22-8Z",M),0,0,1,i*90)
	return s+_c(0,0,11,SILK,INK,2)+_c(-2,-3,3,W)

func _glove() -> String:
	var s=_p("M-45 76L-51 40-75 8Q-87-34-62-20L-46 4-60-47Q-58-76-40-52L-28-5-35-69Q-32-93-11-65L-4-16 0-73Q17-90 24-69L19-13 35-57Q57-76 57-50L47 4Q77-30 85-11C94 7 56 22 38 50L32 80Z",M,INK,4)
	s+=_s("M-39 16L-12-2 30 7 34 40Q0 60-38 40Z",K)
	s+=_l("M-53-34L-39-37M-36-45H-14M0-47H23M31-34L51-27M-40 31L1 45 24 32",INK,3)
	s+=_p("M-56 42L-36 39 0 55 37 43 41 82H-58Z",SILK,INK,3)+_l("M-55 62H39M-55 71H39",M,4)
	return s+_spark(0,18,21,L)

func _drum() -> String:
	var s=_p("M-86-3Q-55-121 32-63L75-20 33 80H-42Q-87 65-86-3Z",K,INK,4)
	s+=_p("M-85-12Q-51-112 32-63L79-17-12 70-78 38Z",SILK,INK,3)
	s+=_l("M-75 32L-33-47-44 59 4-42-11 60M-80 6Q-58-89 21-61",M,5)
	s+=_c(16,12,72,SILK,INK,4)+_c(16,12,61,P,D,2)
	for i in 19:s+=_g(_c(0,-66,3.2,L),16,12,1,i*360.0/19)
	return s+_g(_flower(),16,12,.62)+_g(_l("M0 0H105",INK,13)+_l("M0 0H105",M,8)+_c(0,0,13,SILK,INK),38,-13,1.45,-42)

func _flute() -> String:
	var s=_p("M-129-12L114-12 133-5 125 12H-129Z",M,INK,4)
	s+=_l("M-108 0H112",B,3)
	for i in 7:s+=_c(-73+i*22,0,6,INK,L)
	for i in [-119,-99,91,99,115]:s+=_l("M%d-11v22"%i,BLACK,4)
	return s+_l("M-91 10Q-100 45-74 49T-58 74",R,5)+_c(-76,51,9,T,L,3)+_g(_sash(),-9,80,.64,20)

func _fan() -> String:
	var s=_p("M0 72L-108 2Q-70-120 74-60L104-18Z",P,INK,4)
	s+=_p("M0 72L-43 37Q-17-3 39 39Z",SILK,INK,2)
	for i in 10:
		var angle=-54+i*11
		s+=_g(_l("M0 0V-121",B,2.7)+_l("M0 0V-51",M,4),0,72,1,angle)
	return s+_g(_flower(),-9,-24,.45,-10)+_c(0,72,8,M,INK)

func _hourglass() -> String:
	var s=_p("M-55-62H57Q51-15 6 0Q48 25 57 60H-55Q-47 23-6 1Q-49-27-55-62Z",K,L,4)
	s+=_s("M-43-42H45Q21-12 0-5Q-32-18-43-42M-43 55L0 28 43 55Z",M)
	s+=_l("M0-8V30",P,4)
	for i in [-1,1]:
		s+=_l("M-62-60V60" if i<0 else "M62-60V60",M,7)
		s+=_p("M-73 %dh146v14h-146Z"%(i*73-7),M,INK,3)
	return s

func _cage() -> String:
	var s=_c(0,-72,14,NONE,M,6)
	s+=_p("M-64 57V-13C-60-80 60-80 64-13V57Z",K,M,6)
	for i in [-1,0,1]:
		s+=_l("M%d 58V-20Q%d-42 0-63"%[34*i,34*i],M,4)
	return s+_p("M-76 53H76V74H-76Z",M,INK,3)+_l("M-65-9H65",M,5)

func _pagoda(rows:int=3) -> String:
	var s=_p("M-26 93L-26-5H26V93Z",K,INK,2)
	for i in rows:
		var n=rows-1-i
		var z=1.0-i*.14
		var b=_s("M-31 2H31V26H-31Z",_near)+_s("M-24 5H-18V18H-24ZM-14 5H-8V18H-14ZM8 5H14V18H8ZM18 5H24V18H18Z",L)
		b+=_p("M-53-4Q-28 3-11-18L0-22 11-18Q26 2 53-4Q39 7 0 4Q-42 8-53-4Z",K,INK,1.5)
		b+=_l("M-51-4Q-30 2-10-18M10-18Q28 2 51-4M-35 2Q-14 4 0 3",_mist,2)
		s+=_g(b,0,n*23,z)
	return s+_l("M0-13V-38",L,3)+_c(0,-33,4,M,INK)

func _landscape(hero:int,index:int) -> String:
	var sunx=_rand(79,158)
	if index%3==1 or index%7==3:sunx=432-sunx
	var suny=_rand(56,133)
	var radius=_rand(32,90)
	var s=_s("M0 0H432V240H0Z","url(#sky)")
	var rays=""
	for i in 13:
		var angle=_rand(-170,145)
		rays+=_g(_s("M0 0L474-9 481 19Z" if i%2 else "M0 0L480-1 480 3Z",_mist),sunx,suny,1,angle)
	s+=_fade(rays,.11)
	s+=_haze(sunx,suny,radius*2.4,radius*1.9)
	if index%5!=3:
		s+=_fade(_c(sunx,suny,radius,P)+_c(sunx,suny,radius+6,NONE,L,1.5),.85)
		if hero==2 or index%7==0:
			s+=_c(sunx+int(radius*.28),suny-int(radius*.16),radius*.87,K)
		for i in 5:
			var y=suny+int(radius*(.18+i*.15))
			s+=_fade(_l("M%d %d h%d"%[sunx-radius-_rand(5,60),y,radius*2+_rand(30,78)],_near,1.1+i*.72),.32)
	for i in 4:
		s+=_fade(_g(_cloud(),_rand(-20,455),_rand(25,148),_rand(45,132)*.01,0,i%2==1),.11+i*.048)
	s+=_fade(_hills(168,_near,false),.58)
	s+=_fade(_hills(188,_sky,true),.85)
	s+=_s("M0 187Q155 178 432 187V240H0Z","url(#water)")
	var lines=""
	for i in 24:
		lines+=_l("M%d %d h%d"%[_rand(-30,420),_rand(186,239),_rand(18,92)],_mist,_rand(7,22)*.1)
	s+=_fade(lines,.48)
	match hero:
		0,3:
			if index%3!=1:
				var x = _rand(20,81) if sunx>216 else _rand(351,414)
				s+=_g(_pagoda(3),x,_rand(96,131),_rand(66,127)*.01)
				s+=_g(_pagoda(2),x-58 if x>216 else x+58,148,.67)
		1:
			s+=_g(_wave(),53,166,1.2,0,true)+_g(_wave(),380,176,.94)
			for j in 6:
				s+=_fade(_c(_rand(9,423),_rand(10,185),_rand(3,17),NONE,JADE,1.8),.46)
		2:
			var lane=""
			for j in 3:
				lane+=_l("M-2 %dQ120 -14 219 67T454 %d"%[_rand(20,150),_rand(4,135)],JADE,1.3)
			s+=_fade(lane,.28)
			for j in 18:
				s+=_spark(_rand(10,430),_rand(8,167),_rand(3,10),JADE if j%4==1 else W)
	s+=_haze(217,115,191,132)
	return s

func _dust(hero:int,index:int) -> String:
	var s=""
	for i in 9:
		var x=_rand(17,128) if i%2==0 else _rand(305,421)
		var y=_rand(49,221)
		match hero:
			0:
				s+=_g(_s("M-13-5Q2-9 13 0Q-1 12-13-5",L if i%4==0 else R),x,y,_rand(5,13)*.06,_rand(-70,55))
			1:
				s+=_c(x,y,_rand(1,5),W)
			2:
				s+=_c(x,y,_rand(2,6),JADE)
			3:
				s+=_g(_s("M-12 3L-5-6 10-1 7 6Z",M),x,y,_rand(5,14)*.05,_rand(-60,30))
	for i in 7:
		var x=_rand(1,425)
		var y=_rand(5,238)
		s+=_spark(x,y,_rand(3,11),L if i%2 else W)
	s+=_s("M0 0H432V240H0Z","url(#edge)")
	if index>=40:
		s+=_spark(144,39,17)+_spark(343,181,14)
	return s
