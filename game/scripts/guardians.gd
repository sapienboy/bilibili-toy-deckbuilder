extends RefCounted
## Four hand-authored ink-and-metal illustrations. SVG source is built only
## once per encounter type. No HTTP, shaders, external files or frame-time parsing.
const INK = "#372337"
const OXIDE = "#51302a"
const BRASS = "#d6a357"
const GLINT = "#ffe6a1"
const PEARL = "#ffefcf"
const AMBER = "#ffa43b"
const INDIGO = "#182541"
var _cache: Dictionary = {}
var _paper: Image

func paint(p, r:Rect2, id:int, tint:Color=Color.WHITE):
	if not id in [11,13,15,16] or r.size.x<=0 or r.size.y<=0:
		return
	if not _cache.has(id):
		var img=render(id)
		if img.is_empty(): return
		img.fix_alpha_edges()
		img.generate_mipmaps()
		_cache[id]=ImageTexture.create_from_image(img)
	var edge=minf(r.size.x,r.size.y)
	var size=Vector2(edge,edge)
	p.draw_texture_rect(_cache[id],Rect2(r.position+(r.size-size)*0.5,size),false,tint)

func render(id:int, scale:float=1.0) -> Image:
	var svg='<svg xmlns="http://www.w3.org/2000/svg" width="720" height="720" viewBox="0 0 720 720" stroke-linejoin="round" stroke-linecap="round">'
	svg+=_colors()
	match id:
		11: svg+=_crab()
		13: svg+=_queen()
		15: svg+=_whale()
		16: svg+=_dragon()
	var img=Image.new()
	var error=img.load_svg_from_string(svg+'</svg>',scale)
	if error!=OK:
		push_error("Guardian artwork failed: %d / %d"%[id,error])
	else:
		_glaze(img)
	return img

func _glaze(img:Image):
	# Warm paper grain at several brush sizes. The transparent silhouette
	# itself acts as a stencil, so the watercolor never bleeds into the board.
	var sz=img.get_size()
	if not _paper or _paper.get_size()!=sz:
		var edge=180
		var tile=Image.create(edge,edge,false,Image.FORMAT_RGBA8)
		var noise=FastNoiseLite.new()
		noise.seed=7139
		noise.frequency=0.14
		noise.fractal_octaves=3
		for y in edge:
			for x in edge:
				var fall=noise.get_noise_2d(x*.42,y*.64)
				var brush=noise.get_noise_2d(x*.85+y*.62,y*2.3+x*.4)
				var grain=noise.get_noise_2d(y*15,x*10)
				var n=fall*.36+brush*.32+grain*.25
				var tint=Color(.99,.85,.56) if n>-.04 else Color(.18,.045,.056)
				tint.a=clampf(absf(n+.025)*.43+.018,0,.30)
				tile.set_pixel(x,y,tint)
		_paper=Image.create(sz.x,sz.y,false,Image.FORMAT_RGBA8)
		for j in range(0,sz.y,edge):
			for i in range(0,sz.x,edge):
				_paper.blit_rect(tile,Rect2i(0,0,edge,edge),Vector2i(i,j))
	var mask=img.duplicate()
	img.blend_rect_mask(_paper,mask,Rect2i(Vector2i.ZERO,sz),Vector2i.ZERO)

func _colors() -> String:
	var defs="<defs>"
	var washes={
		"gold":["ffe9a1","d49a46","804525","cf873a","66402a"],
		"bright":["fff0b9","f9d881","c98537","8b4625"],
		"bronze":["794028","e9b45e","987143","58402a","d09851","5b3023"],
		"green":["25484c","58928b","356462","284841","202136","6f6746"],
		"coral":["ffbe70","e46742","ad3933","702134","341e32"],
		"carmine":["fc9d65","d44736","93302d","4b1b37"],
		"lava":["ffef99","ff9b2f","d43425","6d202c"],
		"seal":["ff9162","da4026","842031","4a2032"],
		"char":["654346","2f2133","161829","502935"],
		"paper":["fff6d9","f7dea6","c39367","946245"],
		"blade":["835345","e9b46f","ffe3aa","be764a"],
		"deep":["372555","382959","1a1a36","150e2a"],
		"iris":["edb8fb","b976e0","6e429d","432454","2c2044"],
		"rose":["ffe4c0","f0a5b0","955b94","57356f"],
		"lilac":["eee2ff","b2a0f4","8a62bf","4a2978"],
		"mint":["eeffda","8fe9d2","549ea7","445579"],
		"ivory":["fff9da","ffebd5","e6b792","99687a"],
		"abyss":["52799a","2d466b","182747","101426","070e1e"],
		"night":["294773","1c3756","111d32","080f19"],
		"navy":["7fbbcf","335377","263c62","172440","0b1121"],
		"ice":["fffbe3","dceceb","94b9c1","597990"],
		"cloud":["fcf5dc","c2e0df","78b1b7","5e829a"],
		"snow":["ffffeb","fff8db","e7d4b3","789ead"],
		"jade":["f5ffe5","99eee1","49b7b7","28758a","20385e"],
		"spine":["fff3cc","fcd793","cc8247","703b34"]
	}
	for k in washes:
		var dir='x1="0%" y1="0%" x2="23%" y2="100%"'
		if k in ["bronze","green","blade"]: dir='x1="0%" y1="0%" x2="100%" y2="10%"'
		defs+='<linearGradient id="'+k+'" '+dir+'>'
		var stops=washes[k]
		for i in stops.size():
			defs+='<stop offset="%0.3f" stop-color="#%s"/>'%[i/float(stops.size()-1),stops[i]]
		defs+='</linearGradient>'
	for k in ["solar","lunar","ember","tide"]:
		var c = {"solar":"ffcb44","lunar":"cb9eff","ember":"ff5307","tide":"7efee3"}[k]
		defs+='<radialGradient id="'+k+'"><stop stop-color="#'+c+'" offset="0" stop-opacity="0.84"/><stop stop-color="#'+c+'" offset="1" stop-opacity="0"/></radialGradient>'
	return defs+"</defs>"

func _color(value:String) -> String:
	if value=="" or value=="none": return "none"
	if value.begins_with("#"): return value
	return "url(#"+value+")"

func _attrs(fill:String,stroke:String="",width:float=2,alpha:float=1) -> String:
	var a=' fill="'+_color(fill)+'"'
	if stroke!="" and width>0:
		a+=' stroke="'+_color(stroke)+'" stroke-width="%.2f"'%width
	if alpha<1:
		a+=' opacity="%.3f"'%alpha
	return a

func _p(d:String,fill:String,stroke:String="",width:float=2,alpha:float=1) -> String:
	return '<path d="'+d+'"'+_attrs(fill,stroke,width,alpha)+'/>'

func _l(d:String,col:String,width:float=2,alpha:float=1) -> String:
	return _p(d,"none",col,width,alpha)

func _dot(x:float,y:float,r:float,fill:String,stroke:String="",w:float=2,alpha:float=1) -> String:
	return ('<circle cx="%.2f" cy="%.2f" r="%.2f"'%[x,y,r])+_attrs(fill,stroke,w,alpha)+'/>'

func _oval(x:float,y:float,rx:float,ry:float,fill:String,stroke:String="",w:float=2,alpha:float=1) -> String:
	return ('<ellipse cx="%.2f" cy="%.2f" rx="%.2f" ry="%.2f"'%[x,y,rx,ry])+_attrs(fill,stroke,w,alpha)+'/>'

func _at(art:String,x:float,y:float,angle:float=0,sx:float=1,sy:float=0,alpha:float=1) -> String:
	return ('<g transform="translate(%.2f %.2f) rotate(%.2f) scale(%.4f %.4f)" opacity="%.3f">'%[x,y,angle,sx,sy if sy else sx,alpha])+art+'</g>'

func _stud(x:float,y:float,r:float=7) -> String:
	return _dot(x,y,r,"gold",OXIDE,r*0.24)+_dot(x-r*0.23,y-r*0.33,r*0.34,GLINT)+_l('M%.2f %.2f l%.2f %.2f'%[x-r*0.56,y+r*0.5,r,0],OXIDE,1,0.6)

func _star(x:float,y:float,r:float,col:String=GLINT) -> String:
	return _at(_p("M0 -12 Q0 -1 8 0 Q0 1 0 12 Q0 1 -8 0 Q0 -1 0 -12",col),x,y,0,r/12.0)

func _jewel(x:float,y:float,r:float,tone:String="lava") -> String:
	var result=_dot(x,y,r*1.14,"bronze",INK,r*.17)
	result+=_dot(x,y,r*.79,tone,GLINT,r*.10)
	result+=_dot(x-r*.2,y-r*.34,r*.28,PEARL)
	result+=_dot(x+r*.18,y+r*.33,r*.15,AMBER)
	return result

func _letter(x:float,y:float,angle:float,size:float) -> String:
	var s=_p("M-39 -24 L39 -24 L39 24 L-39 24Z","paper","#713e32",3)
	s+=_p("M-37 22 L-3 -7 L36 22Z","#ffe0ac",OXIDE,1)
	s+=_p("M-38 -23 L0 7 L38 -23Z","#fff0cc","#985533",1.5)
	s+=_l("M-31 -17 V-11 M-30 16 H-20 M25 -14 H34",BRASS,2)
	s+=_dot(0,1,11,"seal","#6f2424",2)+_dot(0,1,7,"none","#fe8154",1)
	s+=_p("M-5 4 Q-7 -4 4 -4 Q3 2 -5 4",AMBER)
	return _at(s,x,y,angle,size)

func _rope(d:String,width:float=9) -> String:
	return _l(d,OXIDE,width+3)+_l(d,"#bd3b2c",width)+_l(d,"#f58652",width*.26)

func _knot(x:float,y:float,angle:float=0,size:float=1) -> String:
	var s=_rope("M-9 -4 C-46 -45 -66 11 -13 1 Q-37 34 -10 21 L0 10 L10 21 Q37 34 13 1 C66 11 46 -45 9 -4 C-3 22 -23 -13 0 -24 Q21 -12 9 -4 M-3 10 Q-29 36 -16 48 M6 9 Q25 36 14 49",7)
	s+=_p("M-28 43 L-10 46 L-5 78 L-14 70 L-18 81 L-21 76 L-29 87Z M8 44 L24 43 L30 80 L24 76 L22 84 L18 77 L13 87Z","carmine",OXIDE,1.8)
	s+=_l("M-24 44 L-11 46 M10 44 L24 44",GLINT,5)
	s+=_l("M-24 52 L-25 73 M-18 53 L-15 66 M13 49 L18 73 M22 51 L25 69","#ff8861",1.6)
	s+=_jewel(0,0,13)
	return _at(s,x,y,angle,size)

func _curl(x:float,y:float,angle:float,size:float,col:String=BRASS) -> String:
	var s=_p("M-3 11 C7 18 15 15 15 8 C16 -1 3 -8 -6 5 C-5 -6 17 -12 21 5 C25 21 4 27 -3 14 C-8 29 -31 30 -41 19 Q-28 22 -19 15 C-34 19 -46 7 -43 -3 Q-37 10 -20 9 Q-34 6 -29 -8 Q-20 5 -10 0 Q2 -7 4 -23 Q13 -2 -3 11",col)
	s+=_dot(8,7,3,col)
	return _at(s,x,y,angle,size)

func _bell_guardian()->String:
	return _crab()

func _opera_queen()->String:
	return _queen()

func _star_whale()->String:
	return _whale()

func _sky_dragon()->String:
	return _dragon()

func _patina(x:float,y:float,rx:float,ry:float,n:int,tint:String,angle:float=0) -> String:
	var d={}
	var rng=RandomNumberGenerator.new()
	rng.seed=int(x*7291+y*371+rx*13)
	for i in n:
		var key=rng.randi_range(1,3)
		var a=rng.randf_range(0,TAU)
		var t=sqrt(rng.randf())
		var s=rng.randf_range(.6,3.1)
		d[key]=d.get(key,"")+"M%.1f %.1f l%.1f %.1f %.1f %.1f %.1f %.1fZ"%[cos(a)*rx*t,sin(a)*ry*t,s*1.6,s*-.8,s*.5,s*.7,-s*.7,s*1.2]
	var result=""
	for key in d:
		result+=_p(d[key],tint,"",0,.085*key)
	return _at(result,x,y,angle)

func _crab_leg() -> String:
	var s=_p("M3 -23 Q43 -48 84 -19 L130 -39 L120 -7 L148 -25 L146 2 Q178 18 168 56 Q206 89 201 151 L191 139 Q210 197 177 226 L179 183 L156 143 L151 103 L140 116 L123 70 L113 70 L67 35 L8 23Z","char",INK,6)
	s+=_p("M4 -18 Q62 -57 105 -13 L123 -28 L113 1 Q93 -6 75 34 L10 15Z","coral",OXIDE,3)
	s+=_p("M89 34 Q99 -7 137 0 L161 17 L173 31 L153 59 L127 70Z","green",OXIDE,4)
	s+=_p("M142 68 L163 53 Q207 89 198 141 Q176 102 151 104Z","coral",OXIDE,3)
	s+=_p("M158 113 Q201 137 186 202 L180 178 Q149 157 158 113","gold",OXIDE,2.5)
	s+=_p("M183 137 Q207 169 180 220 L178 192 Q189 175 183 137","blade",INK,2.5)
	s+=_l("M34 -17 Q82 -30 102 -9 M133 9 L152 23 M166 66 Q182 84 187 105 M167 127 L171 151",GLINT,3.4)
	s+=_p("M110 -10 Q82 -11 68 31 L78 38 Q92 1 109 -1Z M160 45 L172 52 L134 81 L129 71Z","bright",OXIDE,2.8)
	s+=_stud(130,24,12)+_stud(180,109,6)
	s+=_p("M18 0 L50 3 L76 12 L52 18 M158 76 L172 109 L155 97","char")
	return s

func _claw() -> String:
	# Powerful open chela. Both halves taper to hooked horn-colored tips.
	var s=_p("M307 72 C235 3 111 8 50 50 Q9 79 0 129 Q28 103 70 106 L74 118 L108 106 L113 122 L138 111 L143 125 L173 116 Q207 134 159 154 L136 142 L113 165 L94 153 L70 174 Q43 188 12 171 Q22 203 69 222 Q153 255 219 229 L222 245 L243 225 L260 237 L281 206 Q326 195 342 140Z","coral",INK,6)
	s+=_p("M3 124 Q40 26 163 38 C245 44 265 114 295 124 L231 134 L205 119 Q194 88 144 81 Q38 76 3 124","carmine",OXIDE,2.4)
	s+=_p("M17 96 Q89 2 202 38 Q119 23 82 61 L129 47 Q105 74 51 78 L65 65Z","#ffc67d")
	s+=_p("M0 127 Q9 90 53 71 L83 67 L71 90 L122 75 L107 95 L140 88 L178 104 L182 119 L148 113 L144 124 L139 110 L113 121 L110 105 L73 115 L72 105 Q36 102 0 127Z","blade",OXIDE,2.6)
	s+=_p("M13 171 Q53 195 79 169 L93 154 L113 165 L134 142 L158 154 L181 138 L194 145 L172 169 L184 173 L124 193 L128 180 Q72 220 13 171","blade",OXIDE,3)
	s+=_p("M174 154 Q240 136 285 171 L274 191 L259 210 L248 208 L234 221 L220 211 Q163 248 79 220 C132 235 158 191 202 187Z","#422032")
	s+=_p("M155 222 Q165 194 197 181 Q231 159 253 175 Q213 158 161 178 Q198 132 257 142 L312 151 L286 199 L246 226 L252 201 Q210 194 195 216 L202 198 Q176 197 155 222","carmine",OXIDE,2)
	s+=_p("M17 104 L42 84 L33 99 M85 99 L100 89 L95 103 M137 96 L162 106 L132 105 M41 186 Q94 189 118 165 L99 185 L77 193Z",PEARL)
	s+=_l("M14 104 Q41 69 89 66 M137 53 C176 42 215 74 229 99 M27 191 Q77 232 144 201 M134 207 L153 190 M238 189 L261 187",GLINT,3)
	s+=_p("M218 35 C268 56 285 120 247 196 L240 210 Q270 211 300 193 Q348 147 323 86 Q280 21 218 35Z","green",INK,4)
	s+=_p("M217 36 Q303 110 241 211 L253 209 Q317 119 241 36Z M295 194 Q347 126 288 54 L296 53 Q363 133 304 194Z","gold",OXIDE,2.6)
	s+=_curl(293,114,77,.82,BRASS)
	s+=_stud(282,75,7)+_stud(288,178,6)+_stud(272,194,7)
	s+=_curl(186,78,22,.87,"#e59644")
	s+=_curl(177,195,-22,.8,"#d77c3a")
	s+=_patina(131,52,79,18,38,PEARL)
	s+=_patina(141,215,66,11,27,GLINT)
	s+=_l("M192 99 l6 14 M206 104 l8 20 M116 39 l-6 11 M131 37 l-12 17 M158 40 l-8 9 M263 134 l-9 4 M258 142 l-22 7 M243 206 l-10 10","#6f362b",2)
	return s

func _bell() -> String:
	# Crown, copper bell with cloud scrolls, meander rim and rope braid.
	var s=_p("M325 98 Q303 51 349 60 Q373 41 390 66 Q428 -28 456 54 Q473 85 466 105 L423 135Z","green",INK,6)
	s+=_l("M346 87 Q335 61 357 71 Q384 69 398 92 Q399 29 426 34 Q462 40 451 88","gold",15)
	s+=_l("M351 101 Q384 76 398 103 L406 74 Q413 40 441 50",GLINT,3)
	s+=_p("M381 103 Q399 79 422 83 Q438 100 432 122 L390 126","bronze",OXIDE,4)
	s+=_p("M335 112 Q291 100 269 161 L191 330 L166 354 L173 381 Q316 432 471 416 Q576 410 650 365 L627 326 Q591 272 558 169 Q536 106 469 103Z","green",INK,6)
	s+=_p("M336 115 Q291 103 270 160 Q238 215 198 331 L225 339 Q259 212 338 146 L398 125Z","#7d6738",OXIDE)
	s+=_p("M381 120 Q344 253 352 350 L456 353 L440 119Z","#a58b53","",0,.39)
	s+=_p("M462 119 Q518 175 552 348 L613 328 Q550 128 511 129Z","#b59158","",0,.46)
	s+=_p("M184 339 L202 317 Q343 369 623 319 L647 342 C552 403 307 404 184 339","bronze",OXIDE,5)
	s+=_p("M171 355 Q370 425 645 349 L651 369 Q451 465 166 381Z","gold",INK,5)
	s+=_p("M255 176 Q369 127 565 169 L578 192 Q407 158 247 199Z","bronze",OXIDE,4)
	s+=_p("M279 139 Q399 97 543 144 L535 130 Q403 84 288 127Z","bright",OXIDE,3)
	s+=_p("M285 121 C304 90 446 52 525 109 L540 134 Q406 86 285 129Z","green",OXIDE,4)
	s+=_l("M288 123 Q410 82 531 125 M253 179 Q404 133 564 174 M200 326 Q354 380 619 328 M168 356 Q395 432 648 354 M230 388 Q355 420 543 393",GLINT,3.2)
	for i in 10:
		s+=_stud(296+i*25.2,138-pow(sin(i*PI/9),.85)*17,4)
	for i in 8:
		var x=260+39*i
		var y=214-25*sin(i*PI/7)
		s+=_stud(x,y,7.8)
		s+=_stud(x+2,y+26,6.7)
	for i in 16:
		var x=208+i*27
		var u=(i-7.5)/7.5
		var y=362-26*u*u
		s+=_at(_l("M-8 7 V-6 H8 V7 H0 V0 H-3",OXIDE,3)+_l("M-6 8 V-4 H6","#e6b662",1.8),x,y,-13*u)
	for i in 5:
		s+=_curl(254+84*i,299+20*sin(i*PI/4),-13+10*i,.93,"#cea163")
	s+=_patina(388,227,140,91,136,"#92c5b0")
	s+=_patina(457,241,114,70,91,GLINT)
	s+=_patina(460,184,120,37,73,INK)
	# Braided cord twists around the circumference.
	var curve="M224 205 Q354 286 587 218"
	s+=_l(curve,INK,33)+_l(curve,"#844a25",26)
	for i in range(29):
		var u=i/28.0
		var x=224+260*u+103*u*u
		var y=205+162*u-149*u*u
		s+=_at(_p("M-10 13 Q-16 -3 0 -17 Q18 -8 7 9 L4 17 Q-3 4 -10 13Z","gold",OXIDE,1.8)+_l("M-8 8 Q-6 -7 6 -10 M-5 6 Q-3 -2 5 -6",GLINT,1.25),x,y,30-u*50)
	s+=_p("M209 310 Q233 267 225 248 L236 239 Q249 268 223 326 L205 345Z M583 228 L611 273 L593 274 L616 309 L588 302 L598 344 L554 303 L569 293 L551 264 L565 261 L551 233","paper",OXIDE,3)
	s+=_l("M578 247 L594 269 M564 270 L586 298 M572 298 L594 329","#ae7651",2)
	s+=_knot(337,248,13,1.05)
	s+=_letter(469,297,-9,1.04)
	s+=_knot(567,230,-14,.75)
	return s

func _crab() -> String:
	var s=_p("M388 70 C476 -8 555 112 671 45 C621 130 552 82 509 105 C566 111 603 146 684 124 Q656 162 622 159 L666 189 C580 178 544 130 395 127Z","carmine",INK,4)
	s+=_l("M400 70 Q459 44 530 76 T656 58 M466 111 Q533 107 597 139 T669 143","#f59d54",3)
	s+=_p("M243 367 L144 294 L72 398 Q148 468 271 460 L383 522 L513 452 Q462 333 243 367","char",INK,6)
	s+=_at(_crab_leg(),311,431,-13,-1.09,.96)
	s+=_at(_crab_leg(),378,400,-7,-.88,.96)
	s+=_at(_crab_leg(),440,321,-9,1.12,1.12)
	s+=_at(_crab_leg(),475,377,3,1.05,.99)
	s+=_at(_crab_leg(),493,422,18,1.1,1.03)
	s+=_at(_crab_leg(),435,445,19,1.01,.92)
	s+=_at(_claw(),107,152,55,.66)
	s+=_bell()
	s+=_p("M122 375 Q172 314 311 327 L368 329 Q402 344 422 390 L404 446 L330 508 L184 465 L128 435Z","coral",INK,5)
	s+=_p("M118 408 Q144 370 210 378 L316 345 L333 393 L266 443 L178 465 L130 436Z","char",INK,4)
	s+=_p("M179 428 Q219 412 287 413 L278 449 L234 471 L208 494 L195 459 L170 466Z","#140f22",OXIDE,3.5)
	s+=_p("M174 421 L202 419 L193 454 L207 474 L178 461 L177 479 L158 439Z M250 427 L292 411 L276 454 L245 473 L248 456 L218 478Z","gold",OXIDE,2.5)
	s+=_p("M186 430 L198 434 L188 458 M210 423 L219 425 L211 443 M222 425 L232 424 L222 449 M247 438 L270 427 L244 457","paper",OXIDE,1.5)
	s+=_oval(162,394,46,37,"ember")
	s+=_oval(253,392,60,45,"ember")
	s+=_p("M141 380 L180 404 Q145 415 141 380 M213 403 L277 378 Q265 427 213 403","lava","#ce5126",2)
	s+=_p("M145 387 L170 400 Q148 407 145 387 M225 403 L270 384 Q251 411 225 403",PEARL)
	s+=_p("M110 343 Q210 298 304 330 L333 319 L323 344 L370 325 L341 364 L384 352 L336 397 L287 388 L306 370 L264 379 L198 408 L180 394 L116 377 L146 364 L103 369Z","coral",INK,5)
	s+=_p("M127 342 Q204 325 287 335 L202 356 L196 389 L162 355Z","#ff9e5e")
	s+=_p("M111 363 L142 357 L185 378 L196 403 L160 381 L120 373 L157 372 Z M212 398 L230 366 L301 342 L278 365 L344 344 L317 365 L267 378Z","gold",OXIDE,2.4)
	s+=_p("M182 394 Q198 372 212 393 L198 430 L189 417Z","bright",OXIDE,2)
	s+=_l("M143 343 Q177 333 207 337 M240 365 L285 351 M283 377 L322 362 M250 451 L240 462",GLINT,3)
	s+=_stud(220,353,7)
	s+=_stud(243,347,6)
	s+=_stud(271,341,5)
	s+=_p("M159 436 Q119 444 82 527 Q113 465 174 455 M292 407 Q258 456 226 457 Q285 460 314 392Z","bright",OXIDE,2)
	s+=_p("M358 389 L382 353 Q420 337 490 363 L541 350 L539 372 L572 364 L554 392 L585 424 L566 489 L482 539 L406 465Z","green",INK,5)
	s+=_p("M385 365 Q421 337 516 382 L537 369 L513 402 Q543 411 550 456 L510 484 L457 451 L425 415Z","coral",OXIDE,4)
	s+=_curl(456,394,30,1,GLINT)
	s+=_l("M394 369 Q438 345 507 384 M521 400 Q554 406 558 453",BRASS,3)
	s+=_stud(483,424,13)+_stud(526,441,12)
	s+=_p("M286 398 L319 395 L355 369 Q353 402 323 414 L289 428 L311 427 Q348 420 368 394 Q361 430 336 436 L291 451 L307 452 L344 451 L380 416 Q371 460 340 461 L292 462Z","#612032",OXIDE,2)
	s+=_l("M298 407 L351 380 M299 435 Q339 420 362 406 M302 456 L347 453",BRASS,2.5)
	s+=_stud(365,439,5)+_stud(342,418,4.5)
	s+=_l("M145 424 Q42 358 32 425 Q34 478 76 450 M140 423 Q42 393 98 477",OXIDE,7)
	s+=_l("M145 424 Q42 358 32 425 Q34 478 76 450 M140 423 Q42 393 98 477","#eea35a",3)
	s+=_at(_claw(),96,504,-12,1.3,1.02)
	s+=_knot(493,491,-12,.79)
	s+=_l("M495 66 Q542 87 571 70 M553 118 Q592 138 636 129 M610 159 L633 170",BRASS,2)
	s+=_star(529,231,12)+_star(305,146,9)+_star(184,561,10)+_star(270,499,9)
	return s

func _silk(d:String,base:String,width:float,shadow:String,mid:String,shine:String,alpha:float=1) -> String:
	return _l(d,shadow,width+3,alpha)+_l(d,base,width,alpha)+_l(d,mid,width*.58,alpha)+_l(d,shine,width*.14,alpha)

func _mask(dark:bool=false) -> String:
	# Tiny operatic spirit attendants suspended from the queen's fingers.
	var gold="gold"
	var tint="#327380" if dark else "#ad2e42"
	var color="jade" if dark else "coral"
	var darkline="#1a233d"
	var s=_p("M-63 -25 L-71 -80 L-48 -50 L-24 -62 Q0 -48 23 -59 L44 -49 L72 -92 L66 -14 L45 31 Q34 61 2 78 Q-34 68 -47 35Z",color,darkline,5)
	s+=_p("M-57 -25 L-66 -68 L-43 -36 L-22 -53 L0 -42 L22 -49 L45 -38 L66 -73 L59 -18 L48 -30 L52 3 L31 42 L0 68 L-31 41 L-53 7 L-46 -31Z","ivory",OXIDE,2.6)
	s+=_p("M-45 -31 Q-20 -3 -4 6 L-2 -29 L-27 -49 L-6 -39 L9 -40 L33 -46 L9 -26 L8 7 Q20 -17 48 -28 L41 11 L22 31 L36 2 L16 15 L22 39 L9 26 L0 32 L-14 24 L-24 33 L-21 12 L-38 0 L-26 25 L-44 7Z",tint)
	s+=_p("M-44 -15 Q-22 -12 -7 12 Q-37 18 -44 -15 M9 12 Q26 -16 45 -15 Q37 17 9 12Z",darkline)
	s+=_p("M-37 -7 L-13 8 L-29 5Z M36 -7 L14 9 L31 5Z",GLINT)
	s+=_p("M-26 37 Q0 45 27 33 L16 53 L2 58 L-13 54Z","#190e28")
	s+=_p("M-20 39 L-14 51 L-10 40 M17 37 L12 51 L8 39",PEARL)
	s+=_l("M-31 28 L-41 23 L-27 42 M30 27 L43 16 L30 40 M-12 59 L1 65 L13 56",tint,3)
	s+=_p("M0 -20 L9 6 L3 23 L-10 22 L-7 6Z","gold",OXIDE,2)
	s+=_p("M-24 -59 Q-6 -71 0 -91 Q12 -67 28 -58 L0 -29Z",gold,darkline,3)+_jewel(1,-55,12,"jade" if dark else "lava")
	s+=_stud(-48,9,7)+_stud(45,10,7)
	s+=_l("M-55 18 L-47 46 L-54 78 M53 19 L57 51 L63 72",BRASS,3)
	s+=_dot(-54,77,7,color,OXIDE)+_dot(63,73,7,color,OXIDE)
	return s

func _fingers()->String:
	var s=_p("M0 9 L-40 14 Q-54 18 -66 13 L-77 16 L-86 41 L-89 22 L-83 3 L-99 14 L-110 51 Q-119 50 -116 24 L-110 8 L-125 19 L-143 49 Q-151 43 -143 26 L-129 6 L-142 7 L-163 35 Q-167 33 -161 12 L-151 -2 L-123 -12 Q-102 -26 -75 -17 L-47 -9 L-2 -15Z","ivory",INK,3)
	s+=_p("M-114 -10 L-86 -14 L-59 -5 L-88 -6 L-121 0 L-147 -1 L-136 -8Z","#fff8d5")
	s+=_p("M-71 -13 L-61 9 L-40 15 L-29 -14Z","bronze",OXIDE,2.8)
	s+=_jewel(-48,-2,10,"iris")
	s+=_l("M-126 5 L-93 -2 M-110 7 L-90 6 M-94 -10 L-114 -2 M-117 25 L-109 27 M-142 24 L-132 28 M-159 8 L-152 17","#b96766",1.8)
	s+=_p("M-164 24 L-162 37 L-156 24Z M-145 34 L-144 50 L-137 36Z M-116 38 L-110 53 L-109 40Z M-88 32 L-85 44 L-82 32Z","#a83849")
	return s

func _coronet() -> String:
	var s=_p("M148 164 C139 106 236 30 341 29 Q494 17 552 90 C577 120 622 139 594 173 Q580 194 561 181 Q558 205 525 195 Q504 226 476 188 Q433 217 403 188 L308 174 L252 165 Q217 183 200 172 Q183 186 158 169Z","iris","#442343",5)
	s+=_p("M164 152 Q212 67 324 40 Q214 73 222 148 L256 127 Q254 92 296 61 Q279 94 295 126 L341 116 L350 40 Q384 58 395 121 L458 141 Q450 83 407 49 Q478 70 508 161 L535 166 L549 145 Q518 94 477 76 Q548 96 570 143 C546 94 494 33 380 28 Q220 19 164 152","lilac","#8666b8",2.2,.84)
	s+=_p("M168 135 C214 93 285 103 319 72 C349 45 419 52 481 101 L432 62 Q459 61 498 85 Q428 19 320 36 C249 49 201 76 168 135","#e8b4ff","",0,.33)
	s+=_p("M144 149 Q155 126 192 149 Q221 119 253 139 Q278 108 320 135 Q365 110 402 146 Q444 140 465 160 Q499 145 525 169 Q550 151 572 169 Q594 139 606 151 Q603 183 577 181 Q558 193 532 190 Q495 218 476 186 Q439 214 407 177 L248 160 Q207 182 201 168 Q170 193 144 149Z","rose","#533155",3.5)
	s+=_l("M148 148 Q162 132 190 154 Q220 126 252 145 Q289 119 321 141 Q371 117 404 153 Q445 146 465 166 Q497 151 527 174 Q556 155 576 174 Q594 146 604 152",GLINT,3.5)
	s+=_l("M248 91 Q292 43 352 37 M398 36 Q460 44 498 86 M523 110 L536 128","#fff0c7",2.5,.86)
	s+=_p("M157 154 Q230 148 268 112 L253 68 L294 96 L316 43 L344 96 L388 66 L369 118 Q414 147 464 166 Q385 183 325 157 L289 148 Q225 171 157 154Z","bronze",INK,3)
	s+=_p("M179 151 Q277 138 314 109 L327 113 Q376 156 439 164 Q382 169 317 138 Q247 162 179 151Z","deep",BRASS,2)
	s+=_p("M274 117 L261 84 L298 116 L315 67 L336 116 L378 79 L354 130 L315 158Z","bright",OXIDE,3)
	s+=_p("M319 61 L322 37 L331 29 L333 15 L345 28 L341 44 L329 55 L327 78Z","bright",OXIDE,2)
	s+=_jewel(316,121,20,"iris")
	s+=_patina(409,87,96,36,65,PEARL,10)
	for i in 9:
		var x=190+43*i
		var y=116-52*sin(i*PI/8)+i*3
		s+=_star(x,y,6+2*(i%3),PEARL)
	s+=_curl(436,113,32,.72,GLINT)
	s+=_curl(219,124,-25,.52,GLINT)
	return s

func _queen() -> String:
	var s=""
	# Open veil. Scalloped bell, tendrils and streamers are painted from back to front.
	var trails=[
		"M217 136 C75 272 242 321 159 453 C107 542 202 551 162 628",
		"M249 130 Q188 172 200 217 C299 476 75 570 201 610 Q277 643 221 682",
		"M450 132 C684 166 581 368 643 378 C733 397 662 521 637 566",
		"M463 172 C577 229 459 352 583 441 C755 554 571 596 542 671",
		"M525 162 C576 226 651 156 679 280 C708 405 537 521 680 547",
		"M540 146 C676 192 621 332 688 388",
		"M477 196 Q510 257 468 300 C436 391 619 466 585 532 Q549 603 446 664",
		"M374 352 C268 472 204 522 323 591 C412 643 231 675 343 698",
		"M343 411 C448 523 264 586 502 628 Q561 640 461 689",
		"M302 334 C274 453 375 483 289 548 C205 624 309 654 266 665"
	]
	for i in trails.size():
		var cool = i%2==1
		s+=_silk(trails[i],"#4f387d" if not cool else "#437099",8+5*(i%3),"#28213e","#b994e6" if not cool else "#93dccc","#ffeac9",.84)
	s+=_p("M260 116 Q358 86 451 160 C531 214 621 224 679 158 C616 276 532 223 486 211 Q571 296 640 257 Q586 311 503 262 L433 244 Q558 311 546 374 Q486 316 369 306 L222 291 L242 218 Q172 226 133 209 Q228 206 260 116","deep",INK,4.5)
	s+=_l("M384 152 Q493 235 588 227 M363 170 Q529 279 597 269 M358 181 Q472 250 540 352","#9971bc",3)
	s+=_p("M325 282 C156 433 317 430 167 543 C215 543 226 535 256 515 C201 578 326 569 280 645 C341 625 327 569 345 553 Q360 633 318 672 C405 655 461 573 446 529 Q493 631 548 594 Q455 553 517 501 C605 422 442 442 441 325Z","iris",INK,4.8)
	s+=_p("M338 416 Q235 508 269 596 L270 550 L312 506 L331 449 Q287 607 354 625 L359 573 L382 547 L371 413 L413 473 Q475 495 489 563 L495 525 C551 417 440 488 410 345Z","deep")
	s+=_p("M272 286 Q219 326 189 427 Q175 496 67 540 Q131 560 202 524 C151 574 192 654 102 648 Q202 706 271 523 Q295 444 359 411 L401 355 C445 527 496 592 631 615 Q506 547 574 491 Q655 423 628 354 Q575 499 513 385 L435 293Z","lilac","#402448",4)
	s+=_p("M281 381 Q243 443 192 486 L119 535 Q218 511 257 472 Q249 549 165 631 Q218 607 279 496 L335 428 L315 395 L281 475Z M428 351 Q518 446 522 522 Q533 473 570 463 Q602 453 618 389 Q553 468 527 396Z","#452759")
	s+=_l("M81 540 Q193 514 229 435 Q229 485 178 522 M130 653 Q218 637 243 550 M449 371 C516 447 472 500 551 567 M500 438 Q570 485 621 377",GLINT,2.7)
	s+=_p("M327 360 C303 430 389 444 328 497 C280 544 350 585 307 628 Q378 595 360 559 Q366 594 402 617 C392 512 478 597 414 467 C394 426 418 421 399 351Z","rose",INK,4.4)
	s+=_p("M331 366 L383 367 Q372 407 399 455 Q373 432 358 433 Q346 507 323 524 Q380 497 374 477 Q368 524 347 540 Q409 525 390 458 L399 467 L383 418Z","ivory")
	s+=_l("M344 355 C327 404 408 452 341 515 M392 371 Q395 441 420 475 Q440 536 403 567",GLINT,3)
	s+=_curl(412,494,76,.79,"#ffe7ae")
	s+=_curl(254,502,112,1.1,GLINT)
	s+=_curl(491,439,56,.95,BRASS)
	s+=_patina(217,507,25,77,65,GLINT,24)
	s+=_patina(493,455,21,89,68,PEARL,-28)
	# Puppet strings span the air from fingertips to miniature masks.
	s+=_l("M37 267 L68 370 L114 376 L86 279 M59 279 L87 356 M105 270 L158 390 M505 298 L525 455 M553 329 L564 413 M598 318 L623 423 M530 317 L574 441",GLINT,1.9)
	s+=_l("M50 264 L65 345 M537 314 L538 446 M578 303 L612 405","#e4b2ff",3.5)
	s+=_oval(104,397,92,112,"solar","",0,.34)
	s+=_oval(576,465,112,111,"tide","",0,.37)
	for pt in [Vector2(163,627),Vector2(636,566),Vector2(542,668),Vector2(679,547),Vector2(445,663),Vector2(266,665),Vector2(688,388)]:
		s+=_at(_p("M0 -9 L8 1 L1 23 L-8 3Z","mint",OXIDE,1.5)+_dot(0,-6,4,"gold",OXIDE,1),pt.x,pt.y,-26+fposmod(pt.y,47))
	s+=_at(_mask(),108,414,14,1.01)
	s+=_at(_mask(true),574,471,-11,.99)

	# Sinuous sleeves extend to articulated ivory hands.
	s+=_at(_fingers(),177,227,-5,.87)
	s+=_at(_fingers(),454,268,8,-.92,.95)
	s+=_p("M318 263 L260 239 L216 249 L162 191 L121 217 Q137 314 216 356 Q269 399 311 366 L325 318 L395 309 Q473 383 491 408 Q492 347 529 331 L556 291 L501 223 L456 228 L417 249 L399 251Z","iris",INK,4)
	s+=_p("M169 205 Q194 239 248 251 L312 254 Q271 296 218 300 L267 295 L283 328 Q209 329 169 205 M440 262 L499 239 L546 278 L475 323 L510 284 Q451 275 432 278Z","lilac")
	s+=_p("M111 214 L153 186 Q196 303 245 315 L273 308 L205 352 L226 340 Q145 321 111 214 M434 259 L495 216 L516 246 L462 277 L496 288 L463 312Z","green",OXIDE,3)
	s+=_l("M112 211 L148 194 Q185 280 212 298 M142 254 Q181 324 227 334 M441 260 L493 227 L501 241 L459 273 L476 281 L453 300",GLINT,4)
	s+=_curl(193,307,110,.63,BRASS)
	s+=_curl(468,252,-25,.53,GLINT)
	s+=_p("M295 241 Q248 245 238 305 Q246 356 298 378 L297 402 L421 410 C385 344 471 333 421 262 L359 245 L348 203 L308 205Z","deep",INK,4.8)
	s+=_p("M281 248 Q255 282 296 324 L353 389 L410 378 Q349 347 327 301 L359 260 L349 221 L301 203Z","ivory",OXIDE,2.4)
	s+=_p("M307 238 L342 254 Q292 262 314 310 L295 299 Q267 258 307 238Z","#cca08c")
	s+=_p("M252 245 Q249 275 333 361 L303 386 Q244 341 234 281Z M369 244 L401 256 L405 279 Q365 369 312 382 L273 358 Q319 340 369 244Z","iris",OXIDE,3.6)
	s+=_l("M250 253 Q244 286 305 333 M370 247 Q319 345 268 357 M392 262 Q362 341 316 371",GLINT,3.4)
	s+=_p("M361 245 Q410 212 441 247 L454 238 L447 266 L488 261 Q449 307 388 296 L370 280Z","jade",OXIDE,3.6)
	s+=_p("M399 290 L423 269 L449 268 Q426 288 399 290 M381 251 L402 250 L391 265Z","#ffedc2")
	s+=_curl(414,264,-17,.83,GLINT)
	s+=_p("M285 357 L399 343 L401 381 L293 400Z","carmine",INK,3.5)
	s+=_l("M287 359 L392 349 M294 389 L393 376",GLINT,3)
	s+=_letter(398,380,16,.82)
	s+=_knot(303,369,17,.86)
	# Opera mask in three-quarter view, with a real sliver of the actor's face.
	s+=_p("M258 114 Q196 170 244 225 L255 186 L288 239 Q332 259 378 222 L401 150 L336 107Z","char",INK,4)
	s+=_p("M251 127 Q231 156 248 187 L235 212 L245 218 L248 235 L272 252 Q307 247 341 217 L358 161 L328 125Z","ivory",INK,4.2)
	s+=_p("M246 174 L247 190 L239 212 L256 214 L249 216 L254 232 L272 247 L306 228 L319 200 L273 201Z","#fff1d6")
	s+=_p("M238 150 C259 155 294 129 333 133 L354 171 Q340 214 283 240 L293 210 L267 220 L252 197 L256 181 L237 173Z","lilac",OXIDE,2.7)
	s+=_p("M241 164 L258 170 L269 189 L278 176 L314 157 L344 164 L306 176 L275 203 L269 194 L254 206 L252 188Z","ivory",OXIDE,2)
	s+=_p("M260 178 L276 185 L324 160 L291 194 L273 193 L266 207Z",INK)
	s+=_p("M273 187 L306 174 L285 192 L275 191Z","#9cfff5")
	s+=_p("M238 174 L252 182 L253 194 L243 191Z",INK)
	s+=_l("M278 172 Q298 154 319 162 M283 212 Q313 193 342 177 M253 231 Q276 234 292 219 M258 225 L274 227 L286 223","#af355b",2.8)
	s+=_l("M278 195 L284 198 L303 187 M253 213 L258 214 M256 218 L259 219","#ad2e45",1.9)
	s+=_p("M254 231 L275 229 L288 222 Q273 243 254 231Z","#921747")
	s+=_p("M260 230 L280 228 Q267 236 260 230Z","#f9bcc8")
	s+=_p("M319 216 Q358 173 339 136 L370 125 Q428 183 377 233 L358 260 Q375 234 363 210 Q352 246 326 254 Q351 223 348 190Z","deep",INK,3)
	s+=_l("M322 216 Q358 168 354 146 M380 170 Q400 214 369 235","#ce80dc",3)
	s+=_jewel(347,184,15,"jade")+_l("M347 196 L341 222 L345 239 M364 198 L360 250",BRASS,2.5)
	s+=_p("M342 213 L349 228 L342 247 L335 227Z M360 239 L364 245 L359 259 L354 245Z","mint",OXIDE,1.8)
	s+=_coronet()
	s+=_l("M196 166 Q171 221 211 236 Q222 212 211 175 M495 196 C509 231 538 253 564 226 Q571 207 559 185",BRASS,2.5)
	for i in 8:
		s+=_dot(181+5*i,175+42*sin(i*PI/7),4,"mint",OXIDE,1)
		s+=_dot(502+9*i,197+33*sin(i*PI/7),3.5,"paper",OXIDE,1)
	for p in [Vector2(156,185),Vector2(330,278),Vector2(470,147),Vector2(32,283),Vector2(116,363),Vector2(505,391),Vector2(436,572),Vector2(282,544),Vector2(614,328),Vector2(108,603),Vector2(584,583)]:
		s+=_star(p.x,p.y,11)
	return s

func _compass(radius:float,marks:int) -> String:
	var s=_dot(0,0,radius,"none","#3f2734",17)
	s+=_dot(0,0,radius,"none","bronze",12)
	s+=_dot(0,0,radius+4,"none",GLINT,2.6)
	s+=_dot(0,0,radius-7,"none","#ffe7a7",1.6)
	s+=_dot(0,0,radius-20,"none","#a76938",3)
	for i in marks:
		var angle=i*360.0/marks
		if i%12==0:
			var tip=_p("M-9 28 L-20 5 L0 -36 L23 6 L10 21 L0 40Z","gold",OXIDE,3)
			tip+=_p("M0 -31 L-1 5 L-15 6 L-3 8 L0 33 L6 12 L18 7Z",GLINT)
			tip+=_jewel(0,3,8,"lava")
			s+=_at(_at(tip,0,-radius),0,0,angle)
		elif i%3==0:
			s+=_at(_at(_p("M-5 4 L0 -14 L6 4 L0 25Z","bright",OXIDE,2),0,-radius),0,0,angle)
		else:
			s+=_at(_at(_l("M0 8 V18",BRASS,2.8),0,-radius),0,0,angle)
	return s

func _constellation(points:Array,col:String=GLINT) -> String:
	var d="M"
	for pt in points:
		d+=" %s %s"%[pt[0],pt[1]]
	var s=_l(d,col,1.3,.77)
	for pt in points:
		s+=_dot(pt[0],pt[1],pt[2],"solar","",0,.86)
		s+=_star(pt[0],pt[1],pt[2]*.72,col)
		s+=_dot(pt[0],pt[1],1.9,PEARL)
	return s

func _tooth(x:float,y:float,angle:float,sx:float,sy:float)->String:
	var t=_p("M-12 -1 Q-7 24 6 38 Q0 12 12 -2 L2 -6Z","blade",OXIDE,1.7)
	t+=_p("M-8 2 Q-4 19 3 31 L0 1Z",GLINT)
	return _at(t,x,y,angle,sx,sy)

func _whale()->String:
	var s=""
	# Celestial machinery follows the curvature of the whale's spine.
	s+=_dot(330,285,239,"solar","",0,.4)
	s+=_at(_compass(223,72),330,285,-8)
	s+=_at(_oval(0,0,260,100,"none","#744428",9)+_oval(0,0,260,100,"none",GLINT,3),343,269,38)
	s+=_at(_oval(0,0,276,113,"none","#553146",10)+_oval(0,0,276,113,"none",BRASS,6)+_oval(0,0,269,103,"none",PEARL,1.2),349,282,-39)
	s+=_constellation([[147,177,11],[227,136,9],[263,153,11],[314,96,14],[407,122,8],[463,107,12]])
	s+=_star(92,158,21)+_star(172,160,18)+_star(217,70,11)+_star(505,108,13)
	# Forked tail and swept back fin.
	s+=_p("M476 286 Q569 277 564 218 C552 121 580 79 676 38 Q627 84 638 171 L615 210 Q666 158 702 152 Q668 207 667 283 L649 260 L649 289 C612 285 592 320 542 337 L482 364Z","abyss",INK,5)
	s+=_p("M568 213 Q567 92 659 52 C615 81 593 130 592 189 L585 165 L582 234 Q607 141 638 102 L614 164 L620 161 L601 220 L615 241 C632 197 651 181 693 162 Q652 209 648 255 L641 241 L629 274 L624 254 L614 284 L548 301Z","navy")
	s+=_l("M563 203 C560 126 592 73 674 40 Q612 110 628 173 L605 217 L612 236 Q655 167 699 154 Q668 189 661 251 M609 85 L587 133 L583 192 M647 202 L636 238 L618 262",BRASS,3.5)
	s+=_l("M578 183 Q584 106 627 72 M657 202 L647 234 M576 233 L586 196","#7dbac8",2.5)
	s+=_constellation([[587,138,9],[607,107,5],[617,148,14],[601,185,7],[618,237,10],[647,218,6],[660,188,8]])
	s+=_p("M327 188 Q379 97 526 123 Q471 135 451 210 L439 205 L413 237Z","night",INK,5)
	s+=_p("M365 153 Q399 118 507 125 Q456 134 427 185 L418 176 L407 192Z","navy",BRASS,2)
	s+=_l("M401 166 Q423 150 458 138 M409 178 L433 156",GLINT,2.5)
	s+=_p("M342 434 Q405 393 464 412 C529 445 575 425 638 390 C588 473 537 506 430 478 L441 488 L398 486 L381 469Z","abyss",INK,5)
	s+=_l("M387 445 Q487 492 584 432 M505 471 L553 461",BRASS,2.8)
	# Keel, curved skull and tooth cage.
	s+=_p("M31 343 C48 252 139 181 280 173 Q389 161 478 228 Q543 273 584 217 Q611 221 628 281 C538 352 478 482 312 512 Q176 543 67 459 Q29 427 31 343Z","night",INK,6)
	s+=_p("M36 326 C93 223 172 190 274 180 L238 199 Q388 145 489 248 L461 246 L511 286 Q437 271 362 328 Q299 381 182 379 L41 389Z","abyss")
	s+=_p("M58 329 Q88 242 227 199 L137 252 L198 227 Q171 253 146 267 L166 267 L147 285 L101 298 L124 301Z","#6e91a5","",0,.55)
	s+=_p("M32 368 Q142 422 276 327 C267 402 230 469 162 475 Q72 477 40 427Z","#120e29",OXIDE,4)
	s+=_p("M48 402 Q166 440 247 362 C222 402 162 468 91 434Z","lava")
	s+=_p("M66 415 Q180 439 225 388 Q179 442 107 440Z",GLINT)
	for i in range(10):
		var u=i/9.0
		s+=_tooth(52+186*u,440+32*sin(u*PI)-44*u*u,16*u-.6,.71+.21*sin(u*PI),-(.71+.39*u))
	for i in range(10):
		var u=i/9.0
		s+=_tooth(47+207*u,380+30*sin(u*PI)-28*u,13-23*u,.9+u*.23,.72+u*.41)
	s+=_p("M30 342 Q54 372 101 372 Q181 388 281 316 L264 349 Q211 402 110 406 Q49 402 26 379Z","gold",INK,4)
	s+=_p("M27 369 Q115 429 262 340 L224 372 L129 403 L56 391Z","#704734")
	s+=_p("M49 431 Q156 489 259 371 L286 408 Q211 518 128 494 Q67 481 49 431Z","navy",INK,5)
	s+=_l("M55 444 Q158 495 257 383 M82 470 Q146 509 207 463",BRASS,5)
	s+=_p("M183 477 Q269 402 272 312 C273 244 380 207 437 274 Q464 305 507 285 L572 258 C519 378 409 528 251 513Z","char",INK,5)
	s+=_p("M213 477 Q300 495 390 423 L458 319 L529 281 Q516 386 398 468 Q298 531 213 477Z","abyss",OXIDE,3)
	s+=_p("M246 485 C357 516 464 390 485 331 Q458 464 308 502Z","#9b4b32")
	s+=_l("M256 484 C347 494 415 439 485 333 M293 495 Q404 480 457 398",AMBER,5)
	# Bronze armature and tapered rib shadows.
	for i in range(8):
		var u=i/7.0
		var x=248+287*u
		var y=390-110*u
		var rib=_p("M-21 -8 L23 -9 C27 57 2 113 -61 147 L-97 154 L-72 134 Q-10 98 -21 -8Z","bronze",INK,3.8)
		rib+=_p("M-12 -7 Q7 98 -69 141 C-1 100 27 52 15 -4Z","bright")
		rib+=_l("M-11 1 C-5 60 -8 83 -35 115 M-42 123 L-52 131",GLINT,3)
		rib+=_l("M13 12 L14 48 L6 58 L11 69 L-18 107","#69332a",2.5)
		rib+=_stud(4,27,6)
		s+=_at(rib,x,y,11-4*i,.87-.2*u,.85+.11*sin(u*PI))
	for i in range(5):
		var u=i/4.0
		var b=_p("M-26 -58 C9 -36 35 -23 36 36 L13 53 Q17 -3 -42 -54Z","gold",INK,3.5)
		b+=_l("M-27 -53 Q16 -32 26 32",GLINT,3.5)
		b+=_stud(12,-10,7)
		s+=_at(b,471+119*u,262-15*cos(u*PI*2),-6+5*i,1-.40*u)

	s+=_p("M31 342 Q90 193 284 174 Q391 174 469 232 L431 230 L471 255 L383 243 L273 324 L216 311 L201 294 L147 322 L58 347 L29 367Z","night",INK,4)
	s+=_p("M34 332 Q114 214 226 199 L193 218 L276 198 L225 226 L293 218 L249 245 L134 268 L117 284Z","navy")
	s+=_p("M40 331 L124 246 L185 218 L117 271 L143 269 L96 298 L131 290Z","#9edfe1","",0,.45)
	s+=_l("M35 335 Q110 194 285 174 Q358 171 435 210 M122 255 L140 255 L157 242 M171 234 L192 219",BRASS,4)
	s+=_constellation([[70,306,12],[135,261,7],[198,266,12],[242,219,8],[274,237,15],[325,197,11],[376,222,10],[408,205,5]])
	s+=_patina(289,213,134,24,98,"#93c1cc")
	s+=_p("M31 354 L104 304 Q143 276 230 267 L199 286 L267 259 L238 307 L208 333 L217 315 L183 328 L124 348 L71 366 L56 388 L22 377Z","gold",INK,4)
	s+=_p("M56 351 Q146 268 211 281 Q165 319 91 336 L75 359Z","char",INK,3)
	s+=_oval(131,316,94,58,"ember")
	s+=_p("M95 330 Q150 290 181 300 Q162 334 95 330","lava","#2a1624",3.5)
	s+=_p("M107 328 Q145 303 168 304 Q154 323 107 328",PEARL)
	s+=_p("M49 353 L76 312 L134 282 L117 295 L190 268 L156 290 L188 290 L122 306Z","navy",INK,3.5)
	s+=_l("M66 335 L82 314 L122 293 M67 348 L110 333 M181 310 L207 303 L230 280 M46 362 L75 369",GLINT,2.7)
	s+=_l("M39 351 L67 355 L101 344 M133 358 Q163 370 211 338 M145 357 Q163 360 201 338 M77 449 L91 474 M94 455 L108 477 M108 455 L123 481 M128 457 L145 484 M150 456 L164 478 M171 452 L184 474","#b77a4b",2.8)
	s+=_stud(49,364,9)
	s+=_curl(221,260,-21,.66,BRASS)
	# Far fin is left in shadow while near fin cuts across the rib cage.
	s+=_p("M198 462 Q160 533 67 535 Q152 588 254 523 L271 491Z","abyss",INK,5)
	s+=_l("M81 539 Q158 558 215 500 M169 547 L204 527",BRASS,3.5)
	s+=_p("M292 400 C327 357 400 381 429 438 C483 520 512 533 634 541 L596 558 L623 565 Q543 612 460 600 C510 620 549 639 604 622 Q569 686 456 672 Q328 636 286 488Z","navy",INK,6)
	s+=_p("M304 427 Q346 381 395 422 L467 499 L425 477 Q470 536 571 549 Q443 568 353 481 L388 536 Q304 498 304 427Z","abyss")
	s+=_p("M337 498 Q401 571 460 574 L441 591 Q504 645 584 636 Q457 695 349 533 L368 548Z","night")
	s+=_l("M303 444 C374 562 483 599 617 547 M313 483 C368 610 487 684 583 640",BRASS,6)
	s+=_l("M312 437 Q389 565 561 553 M362 548 L404 588 M397 539 L440 555 M494 657 L527 662",GLINT,3)
	s+=_p("M396 541 Q458 601 575 565 C528 610 441 590 396 541","green",OXIDE,3)
	s+=_constellation([[347,434,9],[399,459,14],[407,499,6],[454,507,18],[506,537,9],[531,534,8],[548,558,7]])
	s+=_constellation([[373,545,8],[421,562,10],[426,593,15],[482,619,10],[535,639,7]])
	s+=_curl(540,583,-20,.93,BRASS)
	s+=_curl(461,573,18,.75,BRASS)
	s+=_patina(474,610,76,10,39,GLINT,17)
	# A glowing mechanical star heart with six overlapping planets.
	var heart=_dot(0,0,105,"abyss",INK,6)
	for i in 12:
		heart+=_at(_p("M-19 -80 L-16 -108 L-11 -121 L13 -120 L20 -99 L18 -75Z","bronze",INK,3)+_l("M-10 -116 L10 -115",GLINT,3),0,0,i*30)
	heart+=_dot(0,0,98,"green",OXIDE,4)
	heart+=_dot(0,0,94,"none",GLINT,3.5)
	heart+=_dot(0,0,84,"none",OXIDE,9)
	heart+=_dot(0,0,81,"none",BRASS,5)
	for i in 12:
		heart+=_at(_p("M-5 -84 L8 -83 L3 -32 L-6 -32Z","gold",INK,2.5)+_stud(0,-83,7),0,0,i*30)
	heart+=_dot(0,0,66,"night",INK,3)
	heart+=_dot(0,0,63,"none","gold",8)
	heart+=_dot(0,0,96,"ember","",0,.82)
	heart+=_dot(0,0,50,"lava",OXIDE,3)
	heart+=_dot(0,0,45,"none",GLINT,2)
	heart+=_at(_oval(0,0,58,20,"none",GLINT,3),0,0,37)
	heart+=_at(_oval(0,0,58,20,"none",PEARL,3),0,0,-36)
	heart+=_star(0,0,39,PEARL)+_dot(0,0,10,"#fffdde")
	heart+=_star(24,-19,11,PEARL)
	s+=_at(heart,341,308,-11,.96,.99)
	s+=_rope("M414 322 Q452 381 433 417 Q424 436 448 450",5)
	s+=_letter(445,437,24,.67)
	s+=_knot(438,410,-13,.42)
	s+=_star(244,321,11)+_star(438,298,17)+_star(140,479,12)+_star(597,276,12)
	return s

func _xy(point:Vector2) -> String:
	return "%.1f %.1f "%[point.x,point.y]

func _spine(segments:Array) -> Array:
	# An arc-length sample keeps the dragon's scale size independent of Bézier speed.
	var chain=[]
	var last=segments[0][0]
	var spacing=0.0
	var distance=0.0
	for seg in segments:
		for i in range(91):
			var u=i/90.0
			var pt=seg[0].bezier_interpolate(seg[1],seg[2],seg[3],u)
			var tangent=seg[0].bezier_derivative(seg[1],seg[2],seg[3],u).normalized()
			var r=lerpf(seg[4],seg[5],u)
			distance+=pt.distance_to(last)
			last=pt
			if distance<spacing: continue
			chain.append([pt,Vector2(tangent.y,-tangent.x)*r])
			spacing=maxf(8,r*.46)
			distance=0
	return chain

func _axis(chain:Array,i:int,h:float) -> Vector2:
	var pair=chain[clampi(i,0,chain.size()-1)]
	return pair[0]+pair[1]*h

func _band(chain:Array,lo:float,hi:float,fill:String,stroke:String="",width:float=1,alpha:float=1) -> String:
	var path="M"
	for i in chain.size():
		path+=_xy(_axis(chain,i,lo))
	for i in range(chain.size()-1,-1,-1):
		path+=_xy(_axis(chain,i,hi))
	return _p(path+"Z",fill,stroke,width,alpha)

func _serpent() -> String:
	var chain=_spine([
		[Vector2(251,209),Vector2(384,117),Vector2(542,134),Vector2(567,228),76,78],
		[Vector2(567,228),Vector2(596,335),Vector2(405,347),Vector2(310,393),78,66],
		[Vector2(310,393),Vector2(215,439),Vector2(156,470),Vector2(175,529),66,57],
		[Vector2(175,529),Vector2(205,616),Vector2(352,619),Vector2(456,583),57,42],
		[Vector2(456,583),Vector2(559,547),Vector2(622,492),Vector2(552,460),42,25],
		[Vector2(552,460),Vector2(510,440),Vector2(448,461),Vector2(478,503),25,11]
	])
	var s=""
	# A cape of lashing gold-and-jade spines with a soft ankle of cloud.
	for i in range(1,chain.size()-1,2):
		var size=chain[i][1].length()
		var a=_axis(chain,i,.72)
		var b=_axis(chain,i+1,1.16)
		var c=_axis(chain,i+2,1.34+(i%4)*.085)
		var e=_axis(chain,i+2,.65)
		var tip=_axis(chain,i+1,1.20)
		if i>chain.size()-11:
			continue
		s+=_p("M"+_xy(a)+"Q"+_xy(b)+_xy(c)+"Q"+_xy(tip.lerp(e,.42))+_xy(e)+"Z","jade" if i%4==3 else "blade",INDIGO,size*.045)
		s+=_l("M"+_xy(_axis(chain,i,.96))+"Q"+_xy(b)+_xy(c),PEARL,1.65)
	s+=_band(chain,-1,1,"ice",INDIGO,6)
	s+=_band(chain,-.98,-.47,"spine",OXIDE,1.8)
	s+=_band(chain,-.85,-.58,"#fff0b9","",0,.7)
	s+=_band(chain,.65,.94,"jade",INDIGO,1.6)
	s+=_band(chain,.26,.61,"#fffcdd","",0,.69)
	s+=_band(chain,-.42,-.08,"#629baf","",0,.54)
	var shades=[["#b2d2d9","#9ac1d2","#c2d9dc"],["#e6efdc","#b9dcdf","#f2ecda"],["#fff7d9","#fffce7","#e5efec"],["#a6dfdf","#97c2ca","#e7f1dc"]]
	for i in range(chain.size()-2,1,-1):
		var r=chain[i][1].length()
		var start=_axis(chain,i,-1.0)
		var end=_axis(chain,i,-.48)
		var center=_axis(chain,i+1,-.74).lerp(_axis(chain,i,-.74),.35)
		s+=_l("M"+_xy(start)+"Q"+_xy(center)+_xy(end),"#744234",maxf(1,r*.032))
		s+=_l("M"+_xy(_axis(chain,i,-.87))+"Q"+_xy(center)+_xy(_axis(chain,i,-.55)),PEARL,1.8)
		for row in range(4):
			var h=-.46+.32*row
			var shift=(row%2)*.45
			var a=_axis(chain,i-1,h).lerp(_axis(chain,i,h),shift)
			var b=_axis(chain,i-1,h+.32).lerp(_axis(chain,i,h+.32),shift)
			var c=_axis(chain,i,h+.15).lerp(_axis(chain,i+1,h+.15),.25+shift)
			var d=_axis(chain,i,h+.37).lerp(_axis(chain,i+1,h+.37),shift)
			var e=_axis(chain,i,h-.06).lerp(_axis(chain,i+1,h-.06),shift)
			var path="M"+_xy(a)+"Q"+_xy(e)+_xy(c)+"Q"+_xy(d)+_xy(b)
			s+=_p(path,shades[row][i%3],"#467287",maxf(.8,r*.025))
			s+=_l("M"+_xy(a.lerp(b,.10))+"Q"+_xy(e.lerp(d,.15))+_xy(c.lerp(a,.11)),PEARL,maxf(1,r*.023))
	for i in range(1,chain.size()-6,4):
		s+=_stud(_axis(chain,i,.84).x,_axis(chain,i,.84).y,3.5)
	s+=_p("M463 485 Q474 526 395 524 Q421 545 453 533 L433 551 Q480 550 499 515 L525 490 Q479 519 477 479Z","jade",INDIGO,3)
	s+=_l("M480 505 Q465 531 426 532",GLINT,2)
	return s

func _vapor() -> String:
	var s=_p("M-84 21 C-70 -3 -26 0 -13 -10 C-21 -38 16 -57 48 -33 Q58 -27 55 -19 C72 -29 94 -10 88 4 Q119 7 130 -2 Q113 29 71 21 Q56 43 20 28 Q-14 56 -55 37 L-26 29 Q-85 41 -111 29Z","cloud",INDIGO,3.4)
	s+=_p("M-91 27 Q-66 11 -27 14 Q-6 6 -6 -13 Q4 -43 35 -33 Q64 -21 34 -7 Q49 -34 20 -27 C-13 -18 20 19 47 3 Q70 -20 80 -1 Q56 -9 53 13 Q24 32 2 14 Q-18 28 -39 19Z","#fff2cb")
	s+=_l("M-57 33 Q-13 32 7 19 Q40 34 70 13 Q97 22 115 11 M17 -18 Q23 -6 37 -10","#537f95",2)
	return s

func _talons()->String:
	var s=_p("M-17 -78 C15 -58 43 -42 35 -19 Q37 -5 17 2 L-24 12 Q-51 37 -64 4 L-68 -25 L-52 -41 L-30 -43 L1 -21 L-12 -50Z","cloud",INDIGO,4)
	s+=_p("M-35 -35 L-71 -47 L-84 -19 L-94 -32 L-83 -66 L-35 -63 L-7 -37Z M-41 -23 L-73 -22 L-86 9 L-100 -1 L-84 -38 L-45 -43 L-23 -33Z M6 -21 L-17 3 L-52 4 L-67 26 L-72 8 L-56 -14 L-29 -16 L-11 -34Z","snow",INDIGO,3.2)
	s+=_p("M-84 -63 Q-112 -55 -107 -28 L-87 -38 L-77 -55Z M-96 -15 Q-105 5 -93 26 L-83 1 L-83 -13Z M-68 6 Q-77 31 -55 42 L-56 25 L-50 9Z","gold",OXIDE,2.5)
	s+=_l("M-103 -38 L-90 -53 M-92 -4 L-93 12 M-65 12 L-60 30",PEARL,2.6)
	s+=_l("M-71 -52 L-69 -64 M-57 -35 L-50 -18 M-33 -8 L-36 0 M12 -48 L25 -23","#4d7b84",2.5)
	s+=_p("M-32 -71 L-8 -95 L37 -58 L22 -29Z","bronze",OXIDE,3)
	s+=_p("M-26 -76 L-16 -87 L31 -49 L23 -38Z","jade",OXIDE,1.6)
	s+=_stud(3,-62,7)
	return s

func _antler()->String:
	var s=_p("M-15 12 Q-2 -21 44 -32 Q91 -53 76 -102 Q106 -87 96 -48 Q148 -50 180 -92 Q173 -40 127 -31 L168 -14 Q117 -15 82 -26 L38 -8 L23 20Z","gold",OXIDE,4)
	s+=_p("M-7 7 L51 -26 L87 -33 Q92 -54 84 -90 L99 -46 L128 -46 L91 -31 L115 -22 L72 -29 L16 8Z",GLINT)
	s+=_l("M90 -34 Q142 -37 169 -70 M23 -18 L29 -5 M9 -12 L18 2 M-3 0 L5 10","#754029",2)
	return s


func _dragon() -> String:
	var s=""
	s+=_at(_compass(202,48),425,266,14)
	s+=_at(_vapor(),243,572,10,1.58)
	s+=_at(_vapor(),596,202,5,.83)
	s+=_at(_vapor(),196,149,-6,1.01)
	s+=_at(_oval(0,0,305,142,"none","#96602d",11)+_oval(0,0,305,142,"none",GLINT,6),378,408,-28)
	# Two distant limbs under the coils.
	s+=_p("M389 173 Q335 249 312 261 L270 301 L222 302 L183 356 L211 383 L274 318 L325 321 L421 227Z","cloud",INDIGO,4.5)
	s+=_at(_talons(),205,382,14,.82)
	s+=_p("M408 532 L446 580 L519 575 L574 544 L610 582 L656 566 L612 524 L567 511 L525 537 L459 525Z","ice",INDIGO,3.5)
	s+=_at(_talons(),585,597,-30,-.69,.74)
	s+=_serpent()
	s+=_at(_vapor(),571,384,-9,1.04)
	s+=_at(_vapor(),474,628,-6,.95)
	# A golden orbit threads between the dragon's coils.
	s+=_l("M88 426 C32 546 234 612 500 514 C592 480 641 438 668 377","#a66530",12)
	s+=_l("M88 426 C32 546 234 612 500 514 C592 480 641 438 668 377",GLINT,6)
	s+=_l("M104 490 C242 598 541 498 656 401","#f8ca72",2.5)
	s+=_star(121,507,24)+_star(504,510,20)+_star(657,407,16)
	s+=_star(607,138,11)+_star(655,285,13)+_star(551,97,13)+_star(432,42,9)
	s+=_p("M409 170 C403 215 487 246 422 271 L368 303 L334 349 Q399 368 438 340 L489 298 C560 254 485 167 409 170Z","ice",INDIGO,5)
	s+=_p("M433 199 Q494 230 457 272 L376 332 L419 324 L458 300 L454 321 Q503 295 509 248 L475 268 Q490 220 433 199Z","jade",INDIGO,2.6)
	s+=_l("M420 213 Q464 247 425 277 M405 295 L435 294 L422 312 L445 305 M468 193 L483 222",PEARL,4)
	s+=_at(_talons(),346,363,25,1.05)
	s+=_rope("M403 295 Q401 342 461 366 C545 399 535 450 564 432",7)
	s+=_letter(472,392,21,.82)
	s+=_knot(419,345,-8,.64)
	# Ruyi cloud mane, high branched antlers, long jaw and whiskers.
	s+=_at(_antler(),216,134,-8,.85,.96)
	s+=_p("M177 171 C196 128 242 123 233 60 L274 101 L333 49 L312 103 L386 79 L339 126 Q403 116 484 148 L416 156 L511 192 Q482 206 455 201 L475 227 L422 217 L454 257 L405 245 Q428 270 435 314 L377 289 L392 319 L347 304 L297 347 L250 278 L271 235Z","jade",INDIGO,5)
	s+=_p("M237 155 L250 104 L266 128 L299 99 L292 128 L330 115 L314 137 L367 140 L341 150 L434 158 L395 169 L476 187 L409 185 L444 214 L403 201 L426 230 L366 201 L411 277 L351 246 L375 291 L318 241 L326 277 L274 244Z","snow")
	s+=_l("M273 148 L312 136 M344 157 L390 160 M406 180 L438 184 M375 212 L402 236 M352 245 L363 271","#916346",3)
	s+=_p("M158 215 L75 247 Q113 281 97 302 L83 297 L99 327 L129 344 Q190 349 228 296 L255 326 L315 300 L285 269 L321 248 L264 209Z","#36162e",INK,5)
	s+=_p("M99 248 C164 275 173 225 216 241 Q213 287 165 310 Q105 336 98 304 Q149 318 154 289Z","lava")
	s+=_l("M111 313 Q187 303 205 252",GLINT,4)
	s+=_p("M93 296 Q150 322 206 275 Q230 268 218 245 L257 250 L228 305 Q158 375 104 336Z","ice",INDIGO,4.4)
	s+=_p("M111 317 Q144 340 208 292 L188 322 L202 318 L164 340 L131 340Z",PEARL)
	for i in 5:
		s+=_tooth(117+i*16,309-i*i*1.25,-32+i*5,.60,-(.76-i*.05))
	for i in 5:
		s+=_tooth(101+i*23,245-3*i,-40+7*i,.87,.83-i*.05)
	s+=_tooth(81,245,-9,1.31,1.37)
	s+=_p("M72 201 L149 183 L185 141 Q222 112 284 136 L338 116 L304 171 Q350 163 392 135 Q381 194 308 207 L311 227 L277 245 L260 307 L236 287 L252 260 L215 273 L226 244 Q199 207 147 236 Q113 254 84 244 L45 258 L33 238 L45 210Z","ice",INDIGO,5)
	s+=_p("M35 237 L50 210 L144 190 L195 148 L248 133 L279 144 L256 159 L285 163 L224 180 L198 214 L164 207 L119 231 L81 229Z","snow")
	s+=_p("M302 171 L375 149 L347 178 L315 192 L286 188Z","rose",OXIDE,2)
	s+=_l("M321 173 L355 161 M70 235 L46 234 M138 200 L145 217 M148 196 L157 212 M166 188 L179 207","#7d4d3c",2.7)
	s+=_at(_antler(),291,139,7,1.06,.95)
	s+=_p("M167 180 Q159 156 199 132 L190 155 L249 130 L231 156 L278 154 L246 178 L224 187 L199 192 L185 189Z","gold",OXIDE,3)
	s+=_p("M172 170 Q207 184 254 160 L221 191 L193 206 L165 197Z","#321831")
	s+=_oval(200,189,68,41,"ember")
	s+=_p("M175 183 Q198 191 234 175 Q184 220 175 183Z","lava",OXIDE,2)
	s+=_p("M180 187 Q198 192 220 182 Q190 208 180 187Z","#fff2a8")
	s+=_p("M194 184 L200 196 L202 182Z","#3b1420")
	s+=_p("M159 175 Q192 188 230 169 L206 172 L222 158 L190 170 L183 161Z","ivory",OXIDE,2.3)
	s+=_p("M26 228 L45 204 L68 192 L80 215 L100 221 L70 247 L41 247Z","jade",INDIGO,3)
	s+=_p("M45 233 Q36 212 65 211 Q74 216 64 220 Q54 216 45 233Z",INK)
	s+=_p("M112 229 Q186 199 232 220 L214 202 L258 208 L286 180 L287 203 L324 211 L273 225 L303 245 L265 239 L283 259 L259 254 L244 237 L252 278 L227 238 L204 245 L215 231 L184 222Z","snow",INDIGO,2.8)
	s+=_l("M253 221 L296 210 M241 215 L267 201 M267 231 L279 235 M67 199 L73 216 M179 154 L210 148",GLINT,2)
	s+=_jewel(282,168,14,"lava")
	s+=_p("M167 333 Q216 306 225 286 C199 361 261 362 235 435 L225 397 L216 430 L206 387 Q207 435 165 461 Q185 398 157 380 L168 410 L135 386 Q146 424 101 440 Q128 390 99 330 L124 342 L145 370 L142 336Z","mint",INDIGO,3.6)
	s+=_p("M112 341 Q185 364 212 315 L185 354 L211 343 Q174 371 189 414 L165 363 L161 377 L151 349Z",PEARL)
	s+=_l("M183 361 Q197 375 192 415 M151 349 L162 371 M126 380 Q137 403 117 425",BRASS,2.5)
	var far="M59 227 C111 175 84 95 34 123 Q1 142 49 169 Q103 198 174 114"
	s+=_l(far,OXIDE,6)+_l(far,GLINT,3)
	var near="M72 235 C130 211 148 252 127 274 C86 330 20 287 25 368 C32 430 111 462 194 405 Q284 342 321 407"
	s+=_l(near,INDIGO,9)+_l(near,"#fee0aa",5.5)
	s+=_l("M70 235 C130 211 148 252 127 274 C86 330 20 287 25 368","#fffbee",2.6)
	s+=_at(_vapor(),154,586,5,1.05)
	s+=_at(_vapor(),286,655,-8,.71)
	s+=_dot(274,373,69,"solar")
	s+=_jewel(274,373,34,"jade")
	s+=_p("M317 319 Q316 348 336 358 Q321 381 311 380 L308 399 L295 390 L280 390 L292 379 L309 369 L319 356 L299 360 L294 354 L300 348Z","snow",INDIGO,2.4)
	s+=_p("M305 349 L291 355 L288 374 L299 362 L306 362Z M300 381 L284 382 L276 399 L289 393 L303 389Z","gold",OXIDE,2)
	s+=_l("M323 353 L318 362 M314 370 L308 379","#7793a1",2)
	s+=_star(262,357,13,PEARL)
	return s
