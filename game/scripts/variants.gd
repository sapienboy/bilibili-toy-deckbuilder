extends RefCounted
## The twelve regional challengers share the local courier bestiary's ink
## brushes. Each has its own silhouette, enamel palette and hand-drawn gear.
## A square brush space keeps the thin ornaments inside the battle hit box.
const BASE = preload("res://scripts/menagerie.gd")
var _brush=Brush.new()
var _textures={}

func paint(p,r:Rect2,id:int):
	if id not in range(100,112) or r.size.x<=0 or r.size.y<=0:return
	if not _textures.has(id):
		var layers=render(id)
		if layers.is_empty():return
		var images=[]
		for img in layers:
			img.fix_alpha_edges()
			img.generate_mipmaps()
			images.append(ImageTexture.create_from_image(img))
		_textures[id]=images
	var textures=_textures[id]
	var edge=minf(r.size.x,r.size.y)
	var box=Rect2(r.get_center()-Vector2.ONE*edge*.5,Vector2.ONE*edge)
	p.draw_texture_rect(textures[0],box,false)
	if textures.size()==2:
		p.base_enemy_art(base_rect(box,id),BASE.base(id),base_tint(id))
		p.draw_texture_rect(textures[1],box,false)

func base_rect(box:Rect2,id:int)->Rect2:
	var inset=69.3 if id in [102,103] else 80.0
	var base=box.grow(-inset*box.size.x/720.0)
	base.position.y+=(14.0 if id in [102,103] else 22.0)*box.size.x/720.0
	return base

func base_tint(id:int)->Color:
	return Color({102:"fff0d1",103:"c3abe2",106:"ffebcf",107:"b7d8e6"}.get(id,"ffffff"))

# Expose CPU layers for deterministic geometry tests on a headless server.
func render(id:int,scale:float=1.0)->Array:
	if id not in range(100,112) or scale<=0:return []
	var layers=_brush.drawings(id)
	var result=[]
	for body in layers:
		if layers.size()==2:
			# Mix the metal highlights back into the indigo of the base sprite.
			body=body.replace("#75ffe3","#b5dbca").replace("#57dac3","#77ac9c").replace("#cb91fc","#cbafdf").replace("#f7b8ff","#e2c6eb").replace("#ffffe8","#ffebcd")
		var img=_brush.plate(body,scale)
		if img.is_empty():return []
		result.append(img)
	return result

class Brush:
	extends "res://scripts/guardians.gd"

	const BLACK="#14162b"
	const GOLD="#fac463"
	const WHITE="#ffffe8"
	const TEAL="#75ffe3"
	const RED="#ff5750"
	const FROST="#c4f5ff"

	func plate(body:String,scale:float)->Image:
		var source='<svg xmlns="http://www.w3.org/2000/svg" width="720" height="720" viewBox="0 0 720 720" stroke-linejoin="round" stroke-linecap="round">'
		source+=_colors()+_enamel()+body+'</svg>'
		var img=Image.new()
		var err=img.load_svg_from_string(source,scale)
		if err!=OK:
			push_error("Guardian variant SVG error %d"%err)
		else:
			_glaze(img)
		return img

	func _enamel()->String:
		var list={
			"malachite":["aaffbc","35c4a1","1b7c80","133550","11142c"],
			"brassgreen":["f6dd8f","a39f5c","536e4a","144144","111f30"],
			"whitegold":["fffde4","fff292","ffb24f","c6552b","843133"],
			"blood":["ffe888","ff7254","db2745","7c122d","390e21"],
			"rosewood":["eb9154","8b3542","402033","201324","120f20"],
			"coals":["ea5c39","72303c","482032","180f25","08091a"],
			"ebony":["867191","493e64","272644","19182d","090d20"],
			"irisink":["ffbcfc","eb75da","9047c6","4e236f","1e163c"],
			"silkwhite":["ffffed","f9e5c8","ffbf98","d67171","834560"],
			"goldfoil":["fff5d5","ffce6e","b97531","885023","472332"],
			"sulphur":["fff5ad","dfb648","ae5735","6f352c","36172a"],
			"smokegold":["dca04e","926340","563932","2e212a","1b1625"],
			"opal":["ffffff","b7fcff","6394cb","2c569c","232556"],
			"deepblue":["7ac7ff","3f75b9","314588","222453","171334"],
			"mist":["e7fbff","a2ffff","3be9ee","168eb3","203670"],
			"midsea":["95ffd8","15bad3","05688d","06294f","121128"],
			"trench":["13688c","114866","132845","0d1b37","070a19"],
			"winter":["fcffff","9ff9ff","50bbf7","4370c1","282561"],
			"indigoice":["839ff7","484aba","313077","12184b","0a1535"],
			"pearlfrost":["ffffff","b9faff","87d6f8","6ca1de","4e619f"],
			"flame":["fffac9","ffe359","ff982b","f43a25","a40f33"],
			"temple":["ffe191","f58035","c13322","802125","381126"],
			"ashen":["a4462a","621f30","3b1427","200f1e","0a0c19"]
		}
		var defs="<defs>"
		for k in list:
			defs+='<linearGradient id="'+k+'" x1="10%" y1="0%" x2="28%" y2="100%">'
			for i in 5:
				defs+='<stop offset="'+str(i*25)+'%" stop-color="#'+list[k][i]+'"/>'
			defs+='</linearGradient>'
		return defs+"</defs>"

	func _dye(ink:String,map:Dictionary)->String:
		for k in map:ink=ink.replace('url(#'+k+')','url(#'+map[k]+')')
		return ink

	func drawings(id:int)->Array:
		match id:
			100:return [_taotie()]
			101:return [_silent()]
			102:return _dawn()
			103:return _shears()
			104:return [_twins()]
			105:return [_weaver()]
			106:return _sand()
			107:return _judge()
			108:return [_eclipse()]
			109:return [_dreamer()]
			110:return [_snowbound()]
			111:return [_firelord()]
		return []

	# Small repeating motifs. All positions and rotations belong to the
	# creature itself; the scene supplies any motion and background glow.
	func _chain(a:Vector2,b:Vector2,slack:float,n:int,metal:String="goldfoil")->String:
		var s=""
		for i in n:
			var u=(i+.5)/n
			var at=a.lerp(b,u)+Vector2(0,slack*4*u*(1-u))
			var axis=b-a+Vector2(0,4*slack*(1-2*u))
			var rx=axis.length()/n*.65
			var ry=5.4 if i%2==0 else 2.5
			var link=_oval(0,0,rx,ry,"none",BLACK,7.6)+_oval(0,0,rx,ry,"none",metal,4.8)
			link+=_l("M-4 -4 H3",PEARL,1.5)
			s+=_at(link,at.x,at.y,rad_to_deg(axis.angle()))
		return s

	func _shard(x:float,y:float,angle:float,scale_x:float,scale_y:float,tone:String="winter",light:String=WHITE)->String:
		var s=_p("M0 7 L-23 -13 L-16 -75 L7 -134 L24 -68 L16 -5Z",tone,BLACK,3.8)
		s+=_p("M-20 -15 L-14 -74 L5 -126 L-3 -54Z",light,"",0,.86)
		s+=_p("M-4 -53 L7 -124 L20 -69 L13 -30Z",light,"",0,.32)
		s+=_p("M-19 -14 L-4 -53 L14 -6 L6 -25 L-4 -38Z",BLACK,"",0,.4)
		s+=_l("M-16 -70 L-4 -54 L19 -66 M-5 -49 L0 3 M-8 -83 L-1 -99",light,2.5)
		return _at(s,x,y,angle,scale_x,scale_y)

	func _sun(size:float,spokes:int,tone:String="whitegold",dark:String=OXIDE)->String:
		var s=_dot(0,0,size,"none",dark,13)+_dot(0,0,size,"none",tone,9)
		s+=_dot(0,0,size+4,"none",GLINT,2.4)+_dot(0,0,size-14,"none",GOLD,3)
		for i in spokes:
			var ray=_p("M-10 8 L-16 -18 L-6 -27 L0 -68 L7 -27 L16 -17 L9 9 L0 15Z",tone,dark,3)
			ray+=_p("M-9 -14 L0 -60 L-1 -18 L9 -13 L-1 0Z",WHITE)
			ray+=_stud(0,0,7)
			s+=_at(_at(ray,0,-size,0,.84,1 if i%2==0 else .49),0,0,i*360.0/spokes)
		return s

	func _flame(x:float,y:float,angle:float,sx:float,sy:float,tone:String="flame",core:String="#fff1a4")->String:
		var s=_p("M-13 20 C-62 5 -43 -32 -70 -50 Q-39 -49 -30 -26 C-60 -74 4 -83 -9 -151 C43 -102 -3 -65 16 -53 Q30 -89 46 -81 C18 -49 65 -17 19 19 Q25 7 19 3 Q17 26 -13 20Z",tone,INK,3.6)
		s+=_p("M-13 14 Q-39 4 -45 -28 Q-26 -22 -20 -5 C-32 -50 3 -60 -4 -118 Q10 -80 1 -55 C-10 -22 18 -21 23 -54 C45 -15 10 18 -2 17Z",core)
		s+=_p("M-14 16 Q-31 -11 -7 -40 Q-10 -18 2 -10 L16 -23 Q17 2 -3 16Z",WHITE)
		return _at(s,x,y,angle,sx,sy)

	func _taotie()->String:
		var s=_dye(_crab(),{"green":"malachite","coral":"brassgreen","carmine":"midsea","gold":"whitegold","lava":"mist","ember":"tide"})
		# Symmetrical relief plates on the temple bell end in two swept horns.
		var half=_p("M-6 -19 Q-42 -18 -65 -63 L-76 -38 L-111 -63 L-100 -33 L-139 -40 L-114 -5 L-125 36 L-99 22 L-116 64 L-85 48 Q-69 87 -27 74 L-8 54Z","goldfoil",INK,5)
		half+=_p("M-37 -18 C-99 -19 -95 -87 -165 -82 C-218 -75 -201 -139 -169 -165 Q-183 -110 -144 -119 Q-179 -131 -131 -172 C-151 -114 -91 -130 -64 -97 Q-44 -78 -42 -52 Q-36 -72 -42 -109 Q-10 -81 -17 -55Z","whitegold",BLACK,5)
		half+=_p("M-174 -152 Q-197 -95 -143 -99 C-93 -104 -58 -64 -63 -35 Q-81 -80 -145 -84 C-197 -81 -204 -123 -174 -152Z","malachite",OXIDE,2.6)
		half+=_l("M-185 -105 C-170 -76 -102 -111 -74 -62 M-123 -123 Q-73 -110 -62 -81 M-100 -117 L-106 -101 M-78 -106 L-83 -90 M-61 -91 L-69 -72",PEARL,3.5)
		half+=_p("M-15 4 L-99 -22 L-78 -3 L-110 1 L-83 24 L-52 33 L-26 22Z","trench",INK,3)
		half+=_p("M-25 12 L-82 -6 Q-67 24 -35 23Z",TEAL,OXIDE,2)
		half+=_p("M-53 5 L-46 16 L-42 7Z",BLACK)+_l("M-76 -5 L-49 5",WHITE,3)
		half+=_l("M-87 48 L-98 30 L-73 40 L-55 40 L-48 60 L-39 62 L-36 48 L-61 44 M-15 1 L-59 -12 L-90 -25",GLINT,4)
		half+=_p("M-48 51 Q-68 63 -54 100 Q-54 74 -28 63","bright",INK,3)
		half+=_stud(-103,-6,7)
		s+=_at(half,414,199)+_at(half,414,199,0,-1,1)
		s+=_p("M384 142 L414 91 L445 145 L432 184 L437 232 L414 265 L388 234 L399 188Z","brassgreen",INK,4)
		s+=_p("M414 112 L428 143 L412 195 L400 145Z","mist",GLINT,3)
		s+=_jewel(414,227,15,"jade")
		s+=_l("M308 265 L293 281 L307 289 L289 315 M455 263 L473 278 L459 287 L484 325 M276 191 L234 204 L238 222 L207 267 M579 200 L574 226 L598 254",BLACK,8)
		s+=_l("M308 265 L293 281 L307 289 L289 315 M455 263 L473 278 L459 287 L484 325 M276 191 L234 204 L238 222 L207 267 M579 200 L574 226 L598 254",TEAL,3)
		# A second dragon jaw grows along the back of the pincer.
		s+=_p("M216 487 Q261 472 304 455 L315 421 L340 452 L394 390 L386 443 L454 418 L426 460 L474 452 L437 495 L399 524 L369 556 L324 536 L268 535 L281 518 L194 540 L246 503 L190 510Z","goldfoil",INK,4.5)
		s+=_p("M231 497 L302 480 L364 450 L349 478 L429 436 L378 489 L419 477 L385 513 L344 531 L303 517 L332 495 L260 514Z","malachite",OXIDE,2.6)
		s+=_p("M274 512 L357 478 Q346 511 306 510Z",BLACK)
		s+=_p("M300 506 L344 486 Q329 508 300 506",TEAL)
		s+=_l("M237 485 L311 466 L327 470 M378 453 L387 412 M413 464 L434 445 M393 518 L422 502",GLINT,3)
		s+=_curl(371,514,-17,.53,GLINT)
		s+=_star(321,500,15,WHITE)+_star(213,93,20,TEAL)+_star(561,139,13,WHITE)
		return _at(s,16,13,0,.956)

	func _demon_bell(x:float,y:float,angle:float,size:float)->String:
		var s=_oval(0,-93,20,26,"none",BLACK,18)+_oval(0,-93,20,26,"none","bronze",11)
		s+=_dot(0,91,25,"blood",INK,5)+_p("M-85 68 Q-60 33 -56 -34 Q-50 -94 0 -92 Q50 -94 56 -34 Q60 33 85 68 L86 90 Q0 70 -86 90Z","ebony",BLACK,5)
		s+=_p("M-85 62 Q0 46 85 62 L86 86 Q0 73 -86 86Z M-62 -38 Q0 -58 62 -38 L63 -22 Q0 -43 -63 -22Z","goldfoil",INK,3.5)
		s+=_l("M-77 67 Q0 52 77 67 M-46 -59 Q0 -77 46 -59",GLINT,3.5)
		s+=_l("M-33 -28 L0 -6 L33 -28 L29 3 L6 23 L0 44 L-6 23 L-29 3Z",GOLD,4)
		s+=_dot(0,9,47,"ember")
		s+=_p("M0 -10 L16 9 L0 34 L-16 9Z","lava",OXIDE,3)+_star(0,8,16,WHITE)
		for i in 5:s+=_stud(-54+27*i,69+pow(i-2,2)*1.4,4.5)
		return _at(s,x,y,angle,size)

	func _writ(x:float,y:float,a:float,size:float)->String:
		var s=_p("M-25 -7 L23 -7 L24 134 L10 123 L2 143 L-8 129 L-23 147Z","blood",BLACK,3.5)
		s+=_l("M-20 2 H18 L19 115 M-19 127 V10 M-12 20 L-6 11 L-1 28 L8 10 L14 19 M-12 35 H11 M-6 34 L-7 52 L7 40 L1 72 M-12 54 L12 65 L5 81 H-10 V70 L7 74 M-14 95 L11 87 M-7 84 L6 102 L-9 112 L10 111",GLINT,3)
		s+=_stud(0,-1,9)
		return _at(s,x,y,a,size)

	func _silent()->String:
		var s=_dye(_crab(),{"green":"coals","coral":"rosewood","carmine":"blood","bronze":"smokegold","gold":"sulphur"})
		s+=_chain(Vector2(387,75),Vector2(199,67),46,15)
		s+=_chain(Vector2(431,77),Vector2(614,128),34,15)
		s+=_demon_bell(173,157,17,.83)+_demon_bell(592,184,14,.81)
		s+=_chain(Vector2(189,210),Vector2(558,214),82,21)
		s+=_chain(Vector2(338,104),Vector2(592,293),64,18)
		s+=_chain(Vector2(477,104),Vector2(246,292),68,18)
		s+=_p("M379 149 L337 92 L363 113 L362 70 L410 132 L457 74 L464 115 L487 103 L443 157 L468 207 L442 198 L411 242 L380 202 L355 213Z","blood",BLACK,5)
		s+=_p("M383 152 L370 114 L408 156 L447 122 L436 165 L452 190 L416 182 L397 199 L372 184Z","coals",GLINT,2.8)
		s+=_p("M386 162 L406 173 L391 177Z M414 172 L437 157 L428 178Z",GOLD)
		s+=_jewel(411,143,12,"lava")
		for v in [[251,223,16,.77],[329,276,9,.73],[399,294,-5,.95],[500,263,-17,.96],[546,242,-30,.79]]:
			s+=_writ(v[0],v[1],v[2],v[3])
		s+=_chain(Vector2(541,380),Vector2(313,582),35,18)
		s+=_writ(455,479,-18,.76)
		s+=_writ(305,476,-14,.52)
		s+=_flame(93,236,-32,.52,.73)+_flame(585,403,36,.39,.56)
		s+=_star(102,127,14,GOLD)+_star(630,104,18,WHITE)
		return _at(s,14,29,0,.95)

	func _quill(x:float,y:float,angle:float,sx:float,sy:float,tone:String,edge:String=GLINT)->String:
		var s=_p("M0 4 Q25 -45 79 -55 L66 -45 L114 -73 L101 -57 Q203 -80 263 -111 Q237 -53 162 -21 L168 -31 L122 -10 L127 -22 Q60 17 0 4Z",tone,INK,4.4)
		s+=_p("M8 2 Q168 -47 253 -102 Q200 -37 125 -28 L136 -37 Q71 -4 8 2Z",edge,"",0,.63)
		s+=_p("M46 -14 L85 -47 L73 -28 L121 -49 L118 -39 L171 -68 L164 -54 L216 -87 Q159 -51 46 -14Z",WHITE,"",0,.58)
		s+=_l("M8 0 Q181 -52 253 -107 M23 -12 L58 -34 M56 -7 L95 -19 M132 -48 L156 -64 M191 -64 L212 -81",edge,3.3)
		s+=_p("M15 -3 L46 -24 L65 -18 L49 -10Z","gold",OXIDE,2.4)
		s+=_stud(52,-18,5)
		return _at(s,x,y,angle,sx,sy)

	func _dawn()->Array:
		var back=_dot(302,292,221,"none",GLINT,3.4,.82)
		back+=_at(_sun(206,26),302,292,-6)
		back+=_at(_compass(170,48),302,292,9)
		for v in [[172,332,-103,.81,.9],[184,316,-88,1,1.15],[191,304,-67,.96,.92],[430,218,-15,.95,.97],[427,311,-3,1.03,1.05],[491,317,16,.74,.8]]:
			back+=_quill(v[0],v[1],v[2],v[3],v[4],"whitegold")
		var s=""
		for v in [[426,203,-19,.84,.87],[448,254,-4,.88,.81],[466,311,9,.85,.84],[473,354,19,.76,.82],[121,179,-82,.55,.68],[123,244,-102,.57,.69],[141,311,-110,.54,.64]]:
			s+=_quill(v[0],v[1],v[2],v[3],v[4],"whitegold",WHITE)
		# Hand-wrought crest flares high behind the brow, leaving the beak clear.
		s+=_p("M222 284 L235 249 L255 237 Q238 206 265 171 L274 211 L308 132 L307 194 L359 166 Q314 235 309 253 L273 274Z","whitegold",INK,4)
		s+=_p("M252 268 L274 235 L264 212 L283 222 L300 170 L299 221 L334 189 L298 242 L316 240Z","goldfoil",OXIDE,2.4)
		s+=_jewel(279,238,22,"jade")+_star(273,232,19,WHITE)
		s+=_p("M218 282 L242 266 L282 260 L325 241 L307 267 L331 275 L290 277 L273 294 L263 283Z","whitegold",OXIDE,3)
		s+=_l("M230 280 L274 269 L312 254 M267 286 L281 268",WHITE,3.2)
		var pin=_dot(0,0,42,"gold",BLACK,4)+_sun(38,12)+_jewel(0,0,29,"lava")+_star(0,0,26,WHITE)
		s+=_at(pin,256,425,-11,.85)
		s+=_chain(Vector2(257,430),Vector2(486,452),46,15)
		s+=_quill(297,464,56,.84,.70,"whitegold")+_quill(323,468,39,.85,.62,"whitegold")
		for v in [[106,327,15],[302,117,17],[394,238,16],[545,291,17],[605,208,16],[465,500,18],[233,430,15],[170,141,13]]:
			s+=_star(v[0],v[1],v[2],WHITE)
		s+=_patina(495,173,74,13,81,OXIDE,-41)
		s+=_patina(518,251,79,10,83,GLINT,-25)
		s+=_patina(565,319,65,12,72,OXIDE,-18)
		s+=_patina(321,475,48,11,44,GLINT,21)
		return [_at(back,18,32,0,.95),_at(s,18,32,0,.95)]

	func _razor(x:float,y:float,a:float,sx:float,sy:float)->String:
		var s=_p("M-41 -12 Q74 -7 189 -49 L138 -15 L85 4 L-33 20Z","opal",BLACK,5)
		s+=_p("M-30 -7 Q63 0 167 -39 L87 -15 L12 6Z","irisink")
		s+=_l("M-14 13 L76 1 L139 -18 L180 -45",WHITE,3)
		s+=_p("M-13 -14 L-57 -16 Q-78 -61 -125 -34 C-182 1 -127 62 -71 21 Q-40 5 -10 9Z","irisink",BLACK,5)
		s+=_oval(-101,-3,32,23,"deep",GOLD,3.5)
		s+=_l("M-124 4 Q-104 -26 -80 -12",FROST,4)
		s+=_stud(-47,-3,7)
		return _at(s,x,y,a,sx,sy)

	func _shears()->Array:
		var back=_at(_oval(0,0,314,74,"none",BLACK,13)+_oval(0,0,314,74,"none","#9c73e1",6),350,348,-35)
		back+=_quill(371,505,49,1.05,.94,"irisink",FROST)+_quill(391,486,17,1.08,1.12,"ebony",FROST)
		back+=_quill(444,176,6,.97,.84,"irisink",FROST)
		back+=_quill(407,258,20,1.02,.86,"ebony",FROST)
		var s=""
		for v in [[428,210,-17,.89,1.04],[452,277,3,.9,1.1],[471,343,22,.77,1.17],[169,235,-79,.7,.75],[162,274,-107,.68,.75],[156,318,-128,.47,.61]]:
			s+=_quill(v[0],v[1],v[2],v[3],v[4],"ebony","#cb91fc")
		s+=_p("M194 281 L223 264 L212 237 L236 250 L225 191 L251 225 L292 173 L287 216 L367 165 L319 239 L338 236 L303 272 L283 292 L274 278 L253 291 L243 286Z","ebony",BLACK,4.7)
		s+=_p("M221 275 L250 260 L250 237 L272 251 L335 197 L288 257 L310 252 L278 275Z","irisink",FROST,2)
		s+=_jewel(269,254,14,"irisink")
		s+=_p("M214 302 L240 286 L264 291 L304 272 L296 295 L278 310 L254 305Z","ebony",BLACK,3)
		s+=_l("M225 299 L244 290 L267 298 M274 301 L293 282","#f7b8ff",3.8)
		s+=_p("M218 308 L248 301 L264 308 L246 322 L215 317 L192 333 Q192 312 218 308Z","opal",BLACK,3.5)
		s+=_p("M231 303 L271 296 L256 311 L244 313Z",BLACK)
		s+=_p("M237 303 L261 301 L251 309 L241 309Z",WHITE)+_dot(245,305,2.5,"#650c3c")
		s+=_at(_mask(true),253,418,-12,.57)
		s+=_chain(Vector2(286,436),Vector2(482,492),49,16,"opal")
		s+=_razor(502,505,-18,.99,.96)+_razor(502,505,36,1.06,-1.1)
		s+=_at(_compass(39,24),502,505,-15,.79)+_jewel(502,505,26,"irisink")
		s+=_star(495,497,20,WHITE)
		s+=_patina(531,246,68,14,73,GLINT,-33)
		s+=_patina(565,327,67,12,66,BRASS,-11)
		s+=_patina(472,495,46,10,45,GLINT,17)
		for v in [[118,419,-12],[584,361,34],[665,608,69],[332,615,-40]]:
			s+=_at(_p("M-23 24 L-7 -15 L27 -36 L18 -6Z","irisink",BLACK,3)+_l("M-15 16 L17 -25",WHITE,2.5),v[0],v[1],v[2],.7)
		return [_at(back,18,32,0,.95),_at(s,18,32,0,.95)]

	func _opera_face(x:float,y:float,a:float,sx:float,sy:float)->String:
		var s=_p("M-79 -45 Q-88 -92 -121 -128 Q-58 -125 -30 -71 Q-10 -94 4 -111 L28 -71 Q56 -126 117 -129 Q88 -96 82 -43 L97 -7 L69 3 L83 39 L59 40 L46 76 Q16 120 -7 105 Q-48 90 -58 44 L-80 44 L-71 8 L-98 1Z","blood",BLACK,5)
		s+=_p("M-81 -65 Q-45 -99 0 -64 Q44 -99 80 -66 L75 -16 L57 44 Q27 105 0 100 Q-31 99 -61 45 L-73 -17Z","silkwhite",INK,4)
		for sign_x in [-1,1]:
			var part=_p("M-75 -19 L-100 -70 Q-62 -48 -39 -45 L-42 -65 L-18 -41 L-10 -8 L-26 -19 L-19 -2 L-66 -1Z","goldfoil",OXIDE,3)
			part+=_p("M-74 -29 Q-43 -33 -9 6 Q-15 -4 -6 20 L-31 9 Q-58 15 -74 -29Z","coals",BLACK,3)
			part+=_p("M-63 -19 L-29 -1 Q-49 4 -63 -19",GOLD)
			part+=_p("M-18 17 Q-61 3 -57 -3 C-72 22 -46 35 -34 51 L-46 28 L-20 39 L-43 15Z","blood")
			part+=_l("M-60 -43 L-25 -23 M-78 -54 L-95 -83",WHITE,3)
			s+=_at(part,0,0,0,sign_x,1)
		s+=_p("M0 -41 L12 -23 L0 4 L-12 -23Z","blood",OXIDE,2)
		s+=_p("M-34 54 Q0 72 41 45 Q31 62 12 69 L0 80 L-17 72Z",BLACK)
		s+=_p("M-23 58 L-13 61 L-18 77Z M19 60 L31 54 L27 73Z",GLINT,OXIDE,1.6)
		s+=_jewel(0,-60,15,"lava")+_star(0,-61,13,WHITE)
		s+=_l("M-9 39 L-2 35 L10 38 M-7 83 L-1 89 L10 83","#d55342",3.8)
		return _at(s,x,y,a,sx,sy)

	func _twins()->String:
		var s=_dye(_queen(),{"deep":"coals","lilac":"blood","iris":"temple","rose":"silkwhite","jade":"goldfoil","mint":"bright","green":"rosewood"})
		# Two wooden horns emerge from the veils. Ivory opera masks replace
		# the smaller puppets and pull against opposing crimson strings.
		var crest=_p("M-11 16 C-87 15 -92 -98 -208 -79 Q-187 -130 -107 -108 L-120 -131 Q-60 -122 -23 -45 L-24 -79 L29 -9Z","coals",INK,5)
		crest+=_p("M-190 -87 Q-92 -106 -55 -36 Q-76 -58 -122 -78 L-80 -74 Q-121 -97 -190 -87Z","flame")
		crest+=_l("M-148 -102 Q-77 -118 -21 -26 M-94 -108 L-97 -75 M-75 -98 L-84 -70",GOLD,3)
		crest+=_curl(-52,-52,25,.68,GLINT)
		s+=_at(crest,292,138,7)+_at(crest,387,150,-4,-1.19,.98)
		s+=_p("M224 149 L259 112 L297 138 L331 43 L365 132 L432 108 L401 147 L449 150 Q371 175 327 152 Q281 172 224 149Z","blood",INK,4.6)
		s+=_p("M281 139 L317 124 L331 63 L351 125 L389 135 L345 145 L321 140Z","bright")
		s+=_jewel(334,130,22,"blood")+_star(330,126,16,WHITE)
		s+=_rope("M40 276 Q70 302 58 380 M65 274 Q102 314 117 383 M103 277 L162 386 M538 329 Q517 360 504 453 M561 324 L585 418 M598 322 Q624 354 635 443",4.2)
		s+=_opera_face(109,413,15,.92,.95)+_opera_face(573,477,-12,-1.02,1.02)
		s+=_knot(107,507,13,.69)+_knot(586,577,-13,.67)
		s+=_chain(Vector2(249,327),Vector2(473,321),107,19)
		s+=_flame(323,446,-2,.5,.35)
		return _at(s,22,31,0,.94)

	func _needle(x:float,y:float,a:float,size:float)->String:
		var s=_p("M-10 0 Q0 -34 10 0 L6 80 L0 232 L-7 81Z","opal",BLACK,3.6)
		s+=_oval(0,13,3.7,14,"night",WHITE,1.6)
		s+=_l("M-5 1 L-1 198",WHITE,2.8)
		s+=_l("M-7 35 H7 M-7 43 H7 M-6 51 H6",GOLD,4.4)
		s+=_star(2,68,11,FROST)
		return _at(s,x,y,a,size)

	func _crescent()->String:
		var s=_p("M-41 -130 C-169 -75 -119 146 36 123 Q108 114 130 49 Q36 134 -39 61 Q-111 -24 -41 -130Z","opal",BLACK,4.7)
		s+=_p("M-59 -108 Q-175 75 -3 116 Q-134 59 -59 -108Z",WHITE)
		s+=_l("M-42 -124 C-128 8 -15 171 123 60",FROST,3.2)
		s+=_star(29,99,17,WHITE)+_star(-85,-37,11,WHITE)
		return s

	func _weaver()->String:
		var back=_dot(375,313,288,"tide","",0,.52)
		back+=_at(_crescent(),416,282,-138,2.06)
		var s=_dye(_queen(),{"deep":"trench","lilac":"opal","iris":"deepblue","rose":"mist","jade":"opal","green":"indigoice","carmine":"deepblue","gold":"pearlfrost","lava":"mist","solar":"tide"})
		s+=_at(_crescent(),471,211,-142,1.62)
		# Silk streams from her comb, passes through the eye of each needle,
		# and catches starlight in the finished stitch below.
		s+=_at(_crescent(),332,97,-36,.67)
		s+=_star(342,97,39,WHITE)+_jewel(341,105,15,"mist")
		s+=_p("M285 363 Q351 387 444 344 L415 393 Q366 435 294 408Z","opal",INDIGO,4)
		s+=_l("M305 396 Q365 407 423 372 M328 384 L344 403 M367 375 L381 398",WHITE,3)
		s+=_at(_crescent(),368,390,14,.38)
		s+=_dot(386,374,24,"tide")+_star(386,373,13,WHITE)
		for v in [[42,286,-26,.88],[74,293,-6,1.05],[124,285,16,.95],[538,334,20,.92],[571,343,-7,1.17],[616,336,-17,.98]]:
			s+=_needle(v[0],v[1],v[2],v[3])
		s+=_silk("M334 62 C176 8 78 79 43 290 C34 345 145 264 122 299 C93 338 16 400 88 497 C191 637 467 444 543 349 Q601 393 613 342 C659 143 499 211 407 158",INDIGO,5,INDIGO,"#6ae8ff",WHITE)
		s+=_l("M31 393 C28 640 349 630 477 522 C538 459 706 457 626 320 M129 327 Q285 576 516 514 C673 465 664 292 565 358",FROST,2.7)
		for v in [[68,193,14],[128,111,16],[282,51,9],[546,341,14],[606,438,19],[408,511,16],[190,549,12],[83,449,19],[634,213,17]]:
			s+=_star(v[0],v[1],v[2],WHITE)
		return _at(back+s,26,37,0,.93)

	func _glass()->String:
		var s=_p("M-84 -117 Q-83 -51 -12 -7 Q-9 -2 -12 8 Q-84 52 -84 117 H84 Q84 53 13 8 Q9 3 13 -8 Q84 -49 84 -117Z","ebony",BLACK,6)
		s+=_p("M-81 -112 Q-76 -64 -5 -7 L-5 9 Q-78 57 -78 114 H80 Q74 46 6 9 V-7 Q79 -53 80 -112Z","midsea",GLINT,3.5)
		s+=_p("M-59 -73 Q-23 -88 7 -72 T59 -75 Q27 -37 3 -12 L3 68 Q39 79 70 107 H-69 Q-47 86 -3 65 L-3 -12Z","whitegold",OXIDE,2.7)
		s+=_p("M-62 -71 Q-24 -90 2 -75 T60 -76 Q30 -55 -2 -68 Q-20 -75 -62 -71 M-51 101 Q0 48 47 103 Q-8 74 -51 101",WHITE)
		s+=_l("M-70 -97 Q-63 -62 -32 -45 M-20 30 Q-59 57 -64 80 M61 89 L53 72 M-58 -89 L-52 -74",FROST,5)
		for i in 14:s+=_dot((i%2*2-1)*(1+i%4)*3,(i*23)%70,1.9,GOLD if i%3 else WHITE)
		for dx in [-1,1]:
			s+=_p("M-113 -137 L-88 -141 Q2 -122 94 -142 L110 -131 L99 -106 Q9 -91 -107 -107Z" if dx==-1 else "M-104 112 Q26 102 105 115 L113 142 Q12 133 -116 144Z","goldfoil",BLACK,5)
			s+=_l("M-91 -112 Q-131 -17 -94 110" if dx==-1 else "M91 -112 Q131 -17 94 110",OXIDE,17)
			s+=_l("M-91 -112 Q-131 -17 -94 110" if dx==-1 else "M91 -112 Q131 -17 94 110","gold",11)
			s+=_stud(92*dx,-120,10)+_stud(95*dx,123,10)+_jewel(108*dx,0,18,"lava")
		s+=_l("M-79 -129 Q0 -109 79 -129 M-73 120 Q-3 114 71 120",GLINT,3)
		return s

	func _pendulum(x:float,y:float,angle:float,scale:float)->String:
		var s=_p("M-12 -8 H12 L8 151 L26 188 L0 238 L-25 188 L-8 150Z","goldfoil",BLACK,4.4)
		s+=_l("M-3 15 L-2 157 M4 25 V61",GLINT,3.5)
		s+=_jewel(0,0,21,"lava")
		s+=_p("M-23 154 L0 132 L24 154 L54 196 L0 263 L-55 196Z","smokegold",INK,4)
		s+=_p("M-44 195 L0 150 L42 195 L0 245Z","gold",BLACK,3.5)
		s+=_p("M-32 194 L0 162 L26 191 L0 232Z","midsea",GLINT,2)
		s+=_star(0,195,26,WHITE)+_dot(0,196,9,"bright")
		return _at(s,x,y,angle,scale)

	func _jurist(fierce:bool)->String:
		var metal="malachite" if fierce else "goldfoil"
		var enamel="opal" if fierce else "silkwhite"
		var line="#233864" if fierce else "#953639"
		var glow=TEAL if fierce else RED
		var s=_p("M-50 -38 L-78 -64 L-41 -58 L-25 -98 L-10 -80 L51 -92 L39 -75 L81 -59 L67 -15 L85 33 L48 27 L54 57 L32 67 L4 40 L-34 76 L-30 34 L-70 25 L-52 8Z","ebony",BLACK,5)
		s+=_p("M-45 -44 Q-9 -72 40 -31 L40 1 L9 38 L-28 62 L-49 56 L-52 33 L-57 23 L-55 15 L-64 10 L-51 -6Z",enamel,BLACK,4)
		s+=_p("M-32 58 L-3 26 L4 6 L33 -7 L9 32 L-19 49Z",line,"",0,.4)
		s+=_p("M-57 14 L-64 10 L-49 -3 L-44 -16 L-45 9 L-37 14Z",line,"",0,.5)
		s+=_p("M-52 -20 L-31 -7 L10 -20 L-15 6 L-31 7 L-40 -2 L-52 3Z",BLACK)
		s+=_p("M-33 -3 L-3 -13 L-19 0 L-29 2Z",glow)+_dot(-20,-4,2.8,WHITE)
		s+=_l("M-40 -17 L-16 -29 L3 -33 M-23 10 L5 -2 L-2 9 L22 0 M-45 18 L-40 18 M-50 31 L-33 29 L-24 32 L-45 36",line,3)
		s+=_p("M-51 -35 L-66 -81 L-34 -59 L-22 -92 L-1 -65 L36 -88 L42 -52 L77 -57 L53 -18 L31 2 L13 -24 L-23 -34Z",metal,BLACK,4)
		s+=_p("M-55 -61 L-36 -45 L-16 -47 L-23 -72 L-6 -50 L31 -75 L14 -44 L40 -42 L27 -32 L-30 -38Z",GLINT)
		s+=_jewel(1,-43,14,"jade" if fierce else "lava")
		s+=_jewel(35,-5,19,"jade" if fierce else "lava")
		s+=_l("M34 9 L40 55 L30 78 M43 6 L52 39 L48 62",GOLD,4)
		s+=_p("M30 65 L40 78 L25 104 L22 79Z",metal,BLACK,3)
		s+=_star(30,-11,13,WHITE)
		if fierce:
			s+=_p("M-27 38 L-12 57 L-18 105 L3 75 L19 50 L32 14 L-9 40Z","trench",BLACK,3.4)
			s+=_l("M-2 53 L-7 79 L8 57",TEAL,3)
		return _at(s,280,278,-9,.84)

	func _sabatons(cool:bool)->String:
		var plating="malachite" if cool else "goldfoil"
		var spray="jade" if cool else "bright"
		var toe=_p("M-80 7 Q-73 -27 -16 -31 L1 -61 L31 -64 L63 -33 L79 12 L55 16 L44 8 L36 19 H-52Z",plating,BLACK,4.3)
		toe+=_p("M-69 4 L-41 -15 L-17 -14 L-4 4 L2 -19 L26 -37 L56 -21 L65 6 L29 -5 L15 10Z","ebony",INK,2.5)
		toe+=_l("M-70 2 L-26 3 L-10 10 M10 -39 L23 -49 L52 -29 M49 0 L67 3",GLINT,3.6)
		toe+=_p("M-56 -17 L-95 -33 L-80 -4 L-60 9 L-36 9Z",spray,INK,3)
		toe+=_jewel(14,-18,13,spray)+_stud(49,-17,6)
		var s=_at(toe,184,614,-2,1.05)
		s+=_at(toe,520,611,0,.70)
		s+=_p("M351 415 L392 422 C375 484 463 519 403 600 L404 566 L383 593 L385 545 Q338 483 351 415Z",plating,BLACK,4)
		s+=_p("M361 434 Q363 479 400 521 L411 553 L405 518 Q369 474 375 432Z",spray)
		s+=_stud(368,434,8)
		return s

	func _sand()->Array:
		var back=_at(_sun(174,20,"sulphur"),369,268,-4)
		back+=_at(_compass(169,48),367,268,-6)
		back+=_chain(Vector2(112,245),Vector2(393,124),68,18)
		back+=_chain(Vector2(365,124),Vector2(596,195),56,18)
		var s=_at(_glass(),379,178,7,.99,.98)
		s+=_pendulum(188,246,29,1.16)+_pendulum(550,199,-19,1.19)
		s+=_chain(Vector2(218,277),Vector2(119,410),27,11)
		s+=_chain(Vector2(504,202),Vector2(616,356),32,11)
		s+=_p("M332 365 L360 352 L404 383 L390 413 L352 424 L322 412Z","goldfoil",BLACK,4)
		s+=_jewel(363,386,25,"jade")
		s+=_at(_glass(),510,473,-12,.37)
		s+=_sabatons(false)+_jurist(false)
		s+=_patina(382,65,82,8,74,OXIDE,7)
		s+=_patina(375,161,29,20,86,GLINT,0)
		s+=_patina(368,299,94,7,80,OXIDE,7)
		# Loose sand describes the two bobs' arcs, leaving the face legible.
		s+=_l("M33 490 Q149 642 278 486 M446 407 Q506 610 687 463",GOLD,4)
		s+=_l("M57 525 Q156 638 251 518 M560 520 Q620 556 679 487",GLINT,2.4)
		for i in 56:
			var a=i*.2
			var b=i/55.0
			s+=_dot(51+b*214,512+69*sin(b*PI)+14*sin(7*a),2+i%3,GLINT if i%2 else BRASS)
			s+=_dot(471+b*212,472+63*sin(b*PI)+19*cos(8*a),2+i%3,GLINT if i%2 else BRASS)
		for pt in [[99,559],[180,580],[490,501],[606,535],[390,71],[379,198]]:
			s+=_star(pt[0],pt[1],13,WHITE)
		return [_at(back,0,22),_at(s,0,22)]

	func _gear(radius:float,teeth:int)->String:
		var s=_dot(0,0,radius,"trench",BLACK,8)
		for i in teeth:
			var t=_p("M-15 4 L-15 -22 L-11 -30 H12 L15 -23 L17 6Z","malachite",BLACK,4.5)
			t+=_l("M-9 -22 H10",TEAL,3)
			s+=_at(_at(t,0,-radius),0,0,i*360.0/teeth)
		s+=_dot(0,0,radius-5,"none","gold",8)
		s+=_dot(0,0,radius-18,"none","#57dac3",3)
		for i in 12:
			s+=_at(_at(_p("M0 22 L-8 -5 L0 -17 L8 -5Z","jade",INK,1.7),0,-radius+23),0,0,i*30)
		return s

	func _scale_pan(x:float,y:float,a:float,size:float)->String:
		var s=_chain(Vector2(0,0),Vector2(-66,156),0,13,"jade")+_chain(Vector2(0,0),Vector2(61,156),0,13,"jade")
		s+=_jewel(0,0,21,"jade")
		s+=_p("M-82 144 Q0 166 82 144 Q55 193 0 193 Q-60 188 -82 144Z","malachite",BLACK,5)
		s+=_l("M-68 156 Q-4 177 65 157 M-52 172 Q18 199 51 169",GLINT,3.8)
		s+=_jewel(0,180,16,"jade")
		s+=_flame(0,136,0,.61,.58,"mist",TEAL)+_star(0,126,21,WHITE)
		return _at(s,x,y,a,size)

	func _judge()->Array:
		var back=_at(_gear(209,26),373,285,8)
		back+=_at(_gear(70,11),184,240,9)+_at(_gear(66,10),534,154,23)
		var s=_at(_gear(130,17),373,190,-8)
		# Counter-clockwise marks and a snapped ivory minute hand.
		s+=_p("M301 143 Q351 56 446 127 Q375 91 332 147 L359 144 L296 177 L280 117Z","mist",BLACK,3.5)
		s+=_p("M447 232 Q407 308 314 251 Q386 287 416 225 L392 230 L450 199 L469 257Z","jade",BLACK,3.5)
		s+=_p("M376 203 L337 137 L357 141 L349 121 L375 134 L390 199Z M352 107 L324 72 L338 59 L358 72 L356 88 L368 102 L351 96Z M380 175 L467 143 L451 171 L388 205Z","ice",BLACK,3.8)
		s+=_p("M372 172 L363 141 L382 183 M406 178 L449 158 L436 174",TEAL)
		s+=_jewel(375,192,25,"jade")+_star(368,185,21,WHITE)
		s+=_p("M77 301 L110 251 L164 285 L216 222 L233 254 L170 313 L119 288Z M469 239 L559 208 L603 138 L642 165 L625 211 L569 241Z","malachite",BLACK,5)
		s+=_l("M99 275 L164 298 L219 235 M499 234 L564 218 L616 157",GLINT,4.2)
		s+=_scale_pan(111,275,4,.98)+_scale_pan(608,182,-5,1.02)
		s+=_p("M482 407 L524 432 L517 480 L481 488 L456 450Z","trench",BLACK,4)
		s+=_at(_gear(49,10),491,447,12,.68)
		s+=_chain(Vector2(494,449),Vector2(610,525),24,9,"jade")
		s+=_at(_letter(0,0,0,1),616,530,23,1.05)
		s+=_sabatons(true)+_jurist(true)
		s+=_patina(377,177,119,95,247,BRASS,-9)
		s+=_patina(352,230,95,34,151,GLINT,12)
		for v in [[193,194],[387,88],[509,202],[329,377],[578,236],[97,388],[661,269]]:
			s+=_star(v[0],v[1],13,FROST)
		return [_at(back,0,22),_at(s,0,22)]

	func _wreck_mast(x:float,y:float,a:float,size:float,use_red:bool)->String:
		var cloth="blood" if use_red else "coals"
		var s=_p("M-11 7 L-3 -209 L5 -223 L7 -177 L12 15Z","gold",BLACK,4.4)
		s+=_p("M0 -201 Q44 -230 65 -207 Q99 -182 127 -214 Q88 -162 49 -190 L56 -182 L6 -188Z",cloth,INK,4)
		s+=_p("M-10 -176 Q-98 -129 -95 -39 L-70 -57 L-83 -7 Q-38 -53 2 -41 L65 -32 L53 -56 L103 -29 C62 -70 104 -125 -10 -176Z",cloth,BLACK,5.5)
		s+=_p("M-58 -137 Q-81 -98 -74 -70 Q-50 -100 -19 -100 L-53 -78 L-23 -80 L-36 -63 L-5 -64 L-8 -156Z","temple","",0,.82)
		s+=_p("M6 -164 L55 -123 L13 -122 L42 -108 L28 -102 L64 -90 L65 -74 L52 -86 L58 -64 L11 -87Z","smokegold")
		for i in 4:
			var w=46+18*i
			s+=_at(_l("M-%d 0 Q12 -30 %d 6"%[w,w],BLACK,7)+_l("M-%d 0 Q12 -30 %d 6"%[w,w],GOLD,3.5),0,-121+i*26)
		s+=_l("M-7 -154 L-6 -54 M-1 -191 L2 -33",GLINT,2.2)
		s+=_curl(-5,-101,19,.76,GLINT)
		s+=_stud(1,-178,8)
		return _at(s,x,y,a,size)

	func _eclipse()->String:
		var s=_dye(_whale(),{"abyss":"coals","navy":"rosewood","night":"ashen","green":"blood","jade":"flame","solar":"ember","gold":"sulphur"})
		# An old junk, complete with broken masts, rides the whale's spine.
		s+=_wreck_mast(222,218,-24,.87,false)
		s+=_wreck_mast(449,224,21,.98,false)
		s+=_chain(Vector2(151,95),Vector2(314,57),46,12)
		s+=_chain(Vector2(310,52),Vector2(522,101),59,15)
		s+=_wreck_mast(314,219,-3,.985,true)
		s+=_p("M142 167 L218 191 L236 171 L266 187 L475 194 L555 141 L537 199 L493 231 L314 235 L177 200Z","coals",BLACK,5)
		s+=_l("M158 181 L233 201 L466 212 L535 167 M230 212 L274 218 M479 217 L520 196",GOLD,4.4)
		for i in 9:s+=_stud(226+i*29,209+minf(i*2,13),5.3)
		s+=_at(_sun(110,22,"flame"),341,308,-5)
		s+=_dot(341,308,112,"flame",BLACK,5)
		s+=_dot(341,308,100,"none",WHITE,4)
		s+=_dot(352,301,89,"ashen",GLINT,3.3)
		s+=_dot(359,298,76,BLACK)
		s+=_p("M264 277 C242 355 307 430 391 400 Q331 442 282 401 L238 401 Q270 389 244 354 L258 358 Q231 319 264 277Z","flame",INK,3.5)
		s+=_star(287,375,29,WHITE)+_star(422,264,18,GLINT)
		s+=_l("M269 325 Q282 388 357 400 M280 353 Q304 385 332 389",WHITE,3)
		s+=_flame(578,240,26,.75,1.28)+_flame(610,249,45,.47,.84)
		s+=_flame(472,552,96,.73,1.29)+_flame(421,593,114,.63,.98)
		s+=_chain(Vector2(483,332),Vector2(593,413),96,14,"goldfoil")
		s+=_chain(Vector2(238,421),Vector2(338,489),88,13,"goldfoil")
		s+=_p("M82 337 L176 282 L139 318 L203 312 L150 331Z","flame",INK,3)
		s+=_p("M101 332 L172 297 L153 316Z",WHITE)
		return _at(s,21,23,0,.94)

	func _dreamfin(x:float,y:float,a:float,sx:float,sy:float)->String:
		var s=_p("M0 0 Q21 -49 115 -63 Q229 -79 276 -158 Q279 -100 213 -47 L260 -67 Q228 -10 114 11 L160 13 C146 33 63 51 0 0Z","midsea",BLACK,5)
		s+=_p("M19 1 Q162 0 267 -141 Q241 -86 181 -45 L212 -54 L150 -18 L201 -34 Q132 21 19 1Z","mist")
		s+=_p("M16 -5 L69 -23 L50 -32 L104 -33 Q189 -66 218 -91 Q147 -22 16 -5Z",FROST)
		s+=_l("M40 -28 Q116 -60 174 -71 Q241 -98 274 -150 M58 13 Q198 14 251 -54 M44 19 C95 63 242 -19 273 15",TEAL,3.2)
		s+=_constellation([[75,-41,12],[116,-25,10],[161,-51,17],[198,-49,9],[229,-78,15]],FROST)
		return _at(s,x,y,a,sx,sy)

	func _spirit_fish(x:float,y:float,a:float,size:float)->String:
		var s=_p("M-51 1 Q-23 -34 21 -4 L42 -19 L37 1 L46 16 L19 5 Q-21 39 -51 1Z","mist",INDIGO,3.4)
		s+=_p("M-42 2 Q-2 -5 26 3 Q-8 29 -42 2Z",WHITE)
		s+=_dot(-24,-3,5,BLACK)+_star(-11,6,9,TEAL)
		return _at(s,x,y,a,size)

	func _dreamer()->String:
		var back=_dye(_at(_compass(254,48),353,339,3),{"bronze":"mist","gold":"opal"})
		back+=_silk("M37 447 C-6 268 278 50 562 66 C678 67 755 218 644 323",INDIGO,6,BLACK,TEAL,WHITE)
		var s=_dye(_whale(),{"abyss":"midsea","navy":"deepblue","night":"trench","green":"opal","solar":"tide","gold":"opal","bronze":"mist","lava":"mist","ember":"tide","bright":"pearlfrost"})
		s+=_dreamfin(241,190,-6,1.08,.75)
		s+=_dreamfin(426,222,-13,.70,.68)
		s+=_dreamfin(382,490,41,1.01,.96)
		s+=_dreamfin(363,513,61,.85,.74)
		s+=_dye(_at(_compass(108,36),341,306,31),{"bronze":"opal","lava":"mist"})
		s+=_dot(341,306,97,"trench",TEAL,5)
		s+=_at(_crescent(),344,299,-25,.73)
		s+=_star(363,301,40,TEAL)+_star(363,301,22,WHITE)+_star(378,255,16,FROST)
		s+=_p("M74 334 L102 299 L186 289 L134 327Z","mist",INDIGO,3)
		s+=_p("M90 323 L173 300 L126 321Z",WHITE)
		s+=_l("M37 353 Q149 205 406 193 C632 184 758 299 656 357 C504 447 203 498 38 570",TEAL,2.8)
		s+=_l("M113 597 C298 491 579 659 678 447",FROST,2.5)
		s+=_constellation([[65,557,23],[161,519,14],[215,553,21],[263,503,15],[339,488,11],[386,462,25],[436,471,13],[509,425,14],[559,462,21],[631,383,22]],WHITE)
		s+=_spirit_fish(155,565,13,.89)+_spirit_fish(230,579,-24,.57)+_spirit_fish(612,438,-25,.94)
		s+=_spirit_fish(574,491,12,.55)+_spirit_fish(131,137,-47,.62)
		return _at(back+s,17,11,0,.94)

	func _snowflake(x:float,y:float,angle:float,size:float)->String:
		var s=""
		var branch=_l("M0 -2 V-39 M-10 -30 L0 -21 L10 -30",INDIGO,7.8)+_l("M0 -2 V-39 M-10 -30 L0 -21 L10 -30",FROST,4.6)
		for i in 6:s+=_at(branch,0,0,60*i)
		s+=_dot(0,0,11,"winter",INDIGO,3)+_star(0,0,14,WHITE)
		return _at(s,x,y,angle,size)

	func _fetter(x:float,y:float,a:float,sx:float,sy:float)->String:
		var s=_p("M-76 -38 Q0 3 73 -38 L79 22 Q-1 69 -79 22Z","indigoice",BLACK,5)
		s+=_l("M-73 -30 Q0 12 70 -30 M-75 12 Q0 56 74 12",TEAL,4.5)
		for i in [-1,1]:s+=_jewel(49*i,3,8,"mist")
		s+=_snowflake(0,14,22,.74)
		return _at(s,x,y,a,sx,sy)

	func _lacquer(ink:String,fire:bool)->String:
		var base=["b2d2d9","9ac1d2","c2d9dc","e6efdc","b9dcdf","f2ecda","fff7d9","fffce7","e5efec","a6dfdf","97c2ca","e7f1dc","467287"]
		var pale=["67bde4","5b97d9","aadaff","d7f8ff","bff1fb","eef9ff","fbfcff","eaf9ff","9cecff","9bd5ff","699bf7","e6f6ff","2e446b"]
		var hot=["b1192d","84122c","c53a27","f2954e","f75e3a","db492a","ffcb7f","ffe292","ff9959","d14a33","8d2a29","e98a42","682136"]
		for i in base.size():
			ink=ink.replace("#"+base[i],"#"+(hot[i] if fire else pale[i]))
		return ink

	func _snowbound()->String:
		var s=_dye(_dragon(),{"snow":"pearlfrost","cloud":"deepblue","jade":"indigoice","ice":"winter","gold":"opal","bronze":"midsea","mint":"mist","lava":"mist","ember":"tide","carmine":"indigoice"})
		s=_lacquer(s,false)
		# A crown of hollow ice splits the ruyi mane, then follows the coils.
		for v in [[233,153,-14,.78,.84],[263,130,6,.87,.87],[293,134,29,1.02,1.1],[308,135,48,.72,.98],[316,157,62,.90,1.10],[350,188,79,.82,1.18],[336,203,98,.95,1.20],[311,216,114,.8,1.01],[294,248,136,.7,.84]]:
			s+=_shard(v[0],v[1],v[2],v[3],v[4],"winter")
		s+=_p("M198 154 L184 110 L213 129 L231 91 L247 121 L310 84 L278 132 L338 122 L279 171 L243 163 L222 178Z","indigoice",BLACK,4.4)
		s+=_p("M208 155 L225 145 L231 108 L239 146 L283 112 L251 155 L228 155Z","mist")
		s+=_jewel(284,168,22,"mist")+_star(282,165,20,WHITE)
		s+=_p("M161 194 L194 187 L236 174 L211 201 L187 207Z","indigoice",INDIGO,2)
		s+=_p("M173 195 L223 182 L192 201Z",WHITE)
		for v in [[523,103,26,.84,.75],[572,132,60,.84,.92],[596,164,74,.75,.87],[607,207,88,.86,.7],[594,273,116,.6,.72],[595,532,113,.58,.77],[575,564,136,.71,.97],[531,592,147,.64,.86]]:
			s+=_shard(v[0],v[1],v[2],v[3],v[4],"opal")
		s+=_fetter(548,150,36,.91,1.01)+_fetter(179,463,-52,.89,.96)+_fetter(528,547,-42,.88,.93)
		s+=_chain(Vector2(537,155),Vector2(424,346),62,14,"opal")
		s+=_chain(Vector2(422,363),Vector2(186,473),54,18,"opal")
		s+=_chain(Vector2(183,471),Vector2(534,559),67,22,"opal")
		s+=_shard(298,418,-27,.78,.63)+_shard(299,423,11,1.13,.83)
		s+=_snowflake(269,383,7,1.21)
		s+=_snowflake(112,86,-9,.69)+_snowflake(672,331,-4,.63)+_snowflake(360,592,0,.53)
		s+=_star(312,124,20,WHITE)+_star(520,542,26,WHITE)
		return _at(s,22,20,0,.94)

	func _firelord()->String:
		var back=_dot(355,348,249,"none","#964239",8,.75)
		back+=_at(_sun(261,30,"flame"),355,349,-2)
		var s=_dye(_dragon(),{"snow":"whitegold","cloud":"rosewood","jade":"blood","ice":"temple","gold":"whitegold","bronze":"goldfoil","mint":"flame","carmine":"temple","tide":"ember","solar":"ember"})
		s=_lacquer(s,true)
		for v in [[258,141,2,.67,.77],[285,130,26,.62,.8],[344,147,45,.64,1.03],[373,154,69,.65,1.26],[373,202,85,.78,1.31],[368,241,109,.85,.95],[314,259,124,.64,.84],[597,175,36,.53,.9],[622,219,57,.47,.6],[597,535,104,.51,.63],[554,574,122,.56,.75],[499,602,150,.58,.76]]:
			s+=_flame(v[0],v[1],v[2],v[3],v[4])
		# The horn line bends backward above the near eye. Lacquered bands
		# and red-hot plates turn the original dragon into the coastal emperor.
		s+=_p("M157 168 L174 112 L202 147 L201 80 L239 106 L257 31 L285 102 L330 77 L313 128 L361 133 L292 177 L250 156 L204 179Z","ashen",INK,4.5)
		s+=_p("M177 153 L181 136 L214 152 L210 101 L243 129 L259 56 L275 126 L307 106 L298 144 L268 146 L214 165Z","bright",OXIDE,2.6)
		s+=_jewel(258,123,22,"lava")+_star(256,116,18,WHITE)
		s+=_at(_antler(),302,136,5,1.08,.95)
		s+=_p("M158 187 L205 186 L255 161 L217 206 L176 207Z","ashen",INK,3.6)
		s+=_p("M176 190 L224 182 L190 202Z",WHITE)
		s+=_p("M194 189 L203 198 L203 186Z",RED)
		s+=_l("M330 160 Q293 204 248 225 L301 231 L281 248 L341 262",GOLD,6)
		s+=_chain(Vector2(285,175),Vector2(507,142),62,15)
		s+=_chain(Vector2(511,148),Vector2(585,306),44,12)
		s+=_knot(551,260,-4,.83)
		s+=_jewel(544,227,20,"lava")
		for v in [[283,374,9,.57,.77],[289,386,77,.52,.64],[283,385,140,.56,.63],[266,374,-45,.5,.67],[271,382,-112,.49,.68]]:
			s+=_flame(v[0],v[1],v[2],v[3],v[4])
		s+=_at(_sun(58,14,"flame"),277,379,8,.8)
		s+=_dot(277,379,41,"lava",OXIDE,4)+_dot(277,379,32,"none",WHITE,3)
		s+=_star(279,374,32,WHITE)
		s+=_flame(113,281,-134,.36,.59)+_flame(130,292,-157,.32,.55)
		s+=_l("M36 497 Q85 638 408 551 T692 314",GOLD,4.2)
		s+=_star(102,566,17,WHITE)+_star(534,494,22,WHITE)+_star(64,248,15,WHITE)
		return _at(back+s,20,19,0,.94)
