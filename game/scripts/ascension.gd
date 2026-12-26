extends "res://scripts/variants.gd".Brush
## Alternate first-party engravings for the original six keepers. All geometry
## is in one 720-unit square. Only the current opponent retains a GPU texture.
const EYES={
	11:Vector2(314,374),12:Vector2(243,287),13:Vector2(290,223),
	14:Vector2(294,215),15:Vector2(222,241),16:Vector2(242,231)
}

func paint(p,r:Rect2,id:int,tint:Color=Color.WHITE):
	if not EYES.has(id) or minf(r.size.x,r.size.y)<=0:return
	if preload("res://scripts/boss_plates.gd").paint(p,r,id,2,tint):return
	if not _cache.has(id):
		_cache.clear()
		var img=render(id)
		if img.is_empty():return
		img.fix_alpha_edges()
		img.generate_mipmaps()
		_cache[id]=ImageTexture.create_from_image(img)
	var size=Vector2.ONE*minf(r.size.x,r.size.y)
	p.draw_texture_rect(_cache[id],Rect2(r.get_center()-size*.5,size),false,tint)

func render(id:int,scale:float=1.0)->Image:
	if not EYES.has(id) or scale<=0:return Image.new()
	var body=""
	match id:
		11:body=_cleft_bell()
		12:body=_flagship()
		13:body=_curtain()
		14:body=_escapement()
		15:body=_starfall()
		16:body=_monsoon()
	var pigments={BLACK:"#292438",INK:"#382331",TEAL:"#a7ddd5",FROST:"#d8ebdb",WHITE:"#fff3ce",GLINT:"#f7d895",GOLD:"#e5b469"}
	for value in pigments:body=body.replace(value,pigments[value])
	return plate(_at(body,10.8,10.8,0,.97),scale)

func _enamel()->String:
	var palette=super._enamel()
	var swatches={
		"ffffff":"fff2d6","ffffed":"fff4d8","fffde4":"fff1cb","fff292":"f5d489",
		"ffb24f":"dca865","c6552b":"a15c36","ff7254":"ea845a","db2745":"b73532",
		"eb75da":"ca86bb","9047c6":"805899","3be9ee":"78c4c2","168eb3":"428996",
		"15bad3":"629da8","05688d":"2e6878","ffe359":"f5c66a","ff982b":"e79547",
		"f43a25":"b63d2c","ffce6e":"efc179","b97531":"af6f3a","a2ffff":"c4e6dd"
	}
	for key in swatches:palette=palette.replace("#"+key,"#"+swatches[key])
	return palette

func _glaze(img:Image):
	# A short wet edge underneath the dry-brush glaze, followed by paper grain.
	# Expand a small pigment tile with native operations, never a pixel loop
	# over the full 720-pixel illustration in the browser.
	var wet=img.duplicate()
	var small=Vector2i(maxi(1,img.get_width()/2),maxi(1,img.get_height()/2))
	wet.resize(small.x,small.y,Image.INTERPOLATE_BILINEAR)
	wet.resize(img.get_width(),img.get_height(),Image.INTERPOLATE_BILINEAR)
	var area=Rect2i(Vector2i.ZERO,img.get_size())
	wet.blend_rect(img,area,Vector2i.ZERO)
	img.copy_from(wet)
	img.adjust_bcs(.99,.97,.87)
	const EDGE=92
	var paper=Image.create(EDGE,EDGE,false,Image.FORMAT_RGBA8)
	var noise=FastNoiseLite.new()
	noise.seed=7139
	noise.frequency=.14
	for y in EDGE:
		for x in EDGE:
			var stain=noise.get_noise_2d(x*.42,y*.64)
			var brush=noise.get_noise_2d(x*.85+y*.62,y*2.3+x*.4)
			var n=stain*.39+brush*.39+noise.get_noise_2d(y*15,x*10)*.25
			var hue=Color(.99,.85,.56) if n>-.04 else Color(.18,.045,.056)
			hue.a=clampf(absf(n+.025)*.43+.018,0,.30)
			paper.set_pixel(x,y,hue)
	for y in range(0,area.size.y,EDGE):
		for x in range(0,area.size.x,EDGE):
			var piece=img.get_region(Rect2i(x,y,EDGE,EDGE))
			img.blend_rect_mask(paper,piece,Rect2i(0,0,EDGE,EDGE),Vector2i(x,y))

func _eye(x:float,y:float,a:float,scale:float,flame:bool=false)->String:
	var color="flame" if flame else "mist"
	var rim=GOLD if flame else TEAL
	var eye=_oval(0,0,64,45,"ember" if flame else "tide")
	eye+=_p("M-38 -9Q-7 -20 35 -4Q14 22-16 15L-36 1Z",BLACK,INK,4)
	eye+=_p("M-32 -7Q-5 -12 27 -2Q4 16-18 7Z",color,rim,2)
	eye+=_p("M-4 -10L2 9 8 -10Z",BLACK)+_star(-5,-4,9,WHITE)
	eye+=_l("M-36 -8Q0 -21 38 -3",rim,3)
	return _at(eye,x,y,a,scale)

# Once the bell is broken its two ragged halves turn outward like pauldrons.
# Steam pours from the split lip. Both claws now face the player.
func _shell_half()->String:
	var s=_p("M-30-214Q-94-265-167-221L-194-201Q-192-120-256-52L-313-28-325 7-313 41Q-211 83-103 54L-25 20-45-17-17-60-70-118-37-139-64-173Z","green",INK,8)
	s+=_p("M-152-217Q-117-235-44-206L-81-183-49-142-81-116-39-60-61-23-131-7C-103-85-128-143-152-217Z","brassgreen",OXIDE,4)
	s+=_p("M-166-209L-174-167-184-101-212-56-241-28-202-29Q-154-117-166-209Z","#95ccc0","",0,.46)
	s+=_p("M-314-24Q-218 22-46-19L-26 18Q-200 86-326 7ZM-202-155L-197-179Q-147-136-71-166L-53-146Q-128-114-202-155ZM-192-203Q-147-251-32-217L-54-196Q-133-218-194-184Z","goldfoil",BLACK,4)
	s+=_p("M-324 9Q-195 79-26 16L-47 52Q-173 118-308 45ZM-247-64Q-170-28-74-44L-67-26Q-124-7-261-44Z","bronze",OXIDE,4)
	s+=_l("M-311-21Q-200 18-51-16M-318 17Q-189 80-45 27M-189-198Q-143-232-47-216M-195-172Q-134-138-74-160M-186-150L-204-119",GLINT,4)
	s+=_p("M-30-214L-63-174-36-140-70-117-15-61-43-15-27 19-45 55-20 27-24-13 1-63-44-113-19-135-44-173Z","lava",INK,3)
	s+=_l("M-34-208L-60-173-32-139-62-117-9-64-36-13-26 13M-64-118L-119-93-96-74-141-57M-78-99L-97-114",GOLD,4)
	for i in 5:
		var dx=31*i
		s+=_stud(-236+dx,-51+6*sin(i*.86),6.9)
		s+=_stud(-201+dx,-121+13*sin(i*.75),8.6)
	for i in 7:
		s+=_at(_l("M-12 8V-8H11V8H2V0H-5",OXIDE,4),-290+i*36,5+22*sin(i*.45),17-6*i)
	s+=_curl(-174,-82,-5,.93,GLINT)
	s+=_curl(-263,-46,-6,.62,BRASS)
	s+=_patina(-115,-156,63,47,51,GLINT,-4)
	s+=_knot(-208,-15,11,.83)
	s+=_writ(-258,-4,29,.73)
	return s

func _ember_visor()->String:
	var s=_p("M-179-74L-145-38-113-84-44-38 0-61 44-38 113-84 145-38 179-74 156 15 119 45 158 84 85 91 47 127 0 105-47 127-85 91-158 84-119 45-156 15Z","coals",BLACK,7)
	var half=_p("M-135-21L-118-67-200-140-165-58-188-75-183-9-138 40-92 56-114 89-60 71-32 34Z","coral",INK,5)
	half+=_p("M-146-41Q-100-58-29-24L-8 15-33 24-104-8-132 6-169-1-187-46Z","blood",INK,4)
	half+=_p("M-194-133L-144-67-113 15-127 2-156-17-175-73-156-59ZM-112-31L-34-16-16 15-72-5Z","whitegold",OXIDE,2.9)
	half+=_l("M-143-42L-118-31M-110 61L-83 50-92 75-68 67M-98 29L-40 40-11 27",GLINT,3)
	half+=_p("M-127 56L-110 31-84 32-53 74-39 146-68 122-74 92-102 65Z","gold",INK,4)
	half+=_p("M-90 69Q-81 107-46 139L-58 108-56 91-68 94Z","silkwhite",OXIDE,2)
	half+=_eye(-47,3,21,1.08,true)
	half+=_stud(-134,-17,8)+_stud(-114,-26,5)
	s+=half+_at(half,0,0,0,-1,1)
	s+=_p("M0-124L43-65 6-18 24 2 0 41-24 1-9-19-43-64Z","goldfoil",INK,5)
	s+=_jewel(0,-58,24,"lava")+_star(-5,-60,19,WHITE)
	s+=_p("M-47 52L-23 38 4 55 26 38 43 53 28 116-3 131-31 105Z","lava",INK,4)
	for i in 4:s+=_tooth(-29+19*i,50+absf(i-1.5)*4,-8+i*5,.68,.63)
	s+=_p("M-38 103L-10 78-6 98 9 78 26 109 42 93 20 128-15 133Z","bright",OXIDE,3)
	return s

func _cleft_bell()->String:
	var s=""
	for sign_ in [-1,1]:
		s+=_at(_crab_leg(),360+sign_*54,385,-sign_*17,sign_*1.11,1.16)
		s+=_at(_crab_leg(),360+sign_*46,432,sign_*3,sign_*1.05,1.09)
		s+=_at(_crab_leg(),360+sign_*53,461,sign_*25,sign_*1.03,.73)
		s+=_flame(360+sign_*127,276,sign_*20,1.20,1.54)
		s+=_flame(360+sign_*204,240,sign_*37,.74,1.12)
	s+=_p("M145 354Q159 251 351 231Q586 218 600 375L547 508 433 609 360 632 282 609 179 509Z","coals",INK,7)
	s+=_dot(360,224,204,"ember")
	s+=_flame(360,275,3,2.04,1.68)
	s+=_flame(314,241,-19,.81,1.04)
	s+=_flame(411,259,24,.91,1.14)
	s+=_at(_shell_half(),360,313,-5)
	s+=_at(_shell_half(),360,313,5,-1,1)
	s+=_p("M313 271L285 197 307 207 291 157 332 189 360 91 395 182 432 135 412 201 438 180 398 287 363 312Z","bronze",INK,5)
	s+=_p("M350 155L363 129 376 172 366 218 406 185 395 226 357 266 310 193 348 217Z","flame",GLINT,3)
	s+=_jewel(360,242,25)+_star(360,231,18,WHITE)
	for i in 4:
		s+=_at(_p("M-120 0L-57 20 0 9 52 19 120-3 92 41 5 54-92 43Z","bronze",BLACK,5)+_l("M-89 16L-43 29 1 23 53 30 88 18",GLINT,3)+_stud(0,39,7),360,442+39*i,0,1.11-.145*i)
	s+=_at(_ember_visor(),360,371)
	var hand=_dye(_claw(),{"coral":"blood","green":"brassgreen","blade":"whitegold"})
	hand+=_l("M71 58L105 52 92 84 153 58 120 99 151 103M183 143L205 99 213 114 245 71M222 204L204 190 215 176",AMBER,6)
	hand+=_l("M71 58L105 52 92 84 153 58M184 142L205 99 213 114 245 71",PEARL,2.4)
	hand+=_jewel(280,132,26)
	s+=_at(hand,29,424,6,.89,.95)
	s+=_at(hand,691,424,-6,-.89,.95)
	s+=_chain(Vector2(270,522),Vector2(444,522),101,16)
	s+=_knot(360,606,0,.97)+_letter(394,586,18,.70)
	s+=_star(127,488,21)+_star(617,503,16)
	return s
# Cloth sails unfold into two banks of rigid gilded pinions. The bird folds
# its neck into a dive with both sets of talons opened below its breastplate.
func _vane(metal:bool,tip:bool)->String:
	var col="whitegold" if metal else "blood"
	var inside="flame" if metal else "temple"
	var bright=WHITE if metal else GOLD
	var s=_p("M0 0Q31-37 98-36L76-21 128-43 116-27Q206-45 286-116L257-55 231-45 243-41C191 4 107 30 70 24L94 13 52 19Z",col,INK,4.7)
	s+=_p("M14-2Q162-12 273-103Q227-29 146-4L177-23Q97 2 23 6Z",inside)
	s+=_p("M35-11L68-27 60-17 116-33 92-21 172-36 133-22 211-55Q188-33 100-18Z",bright)
	s+=_l("M14 2C137 4 226-51 281-111M69 17L123 0M175-18L199-21 228-39",bright,3)
	for i in 4:
		s+=_l("M%d %dl15-12"%[91+i*17,-12-i*4],PEARL,1.4)
	if tip:
		s+=_at(_p("M-50 0Q-11-40 44 0Q-8 35-50 0Z","trench",GLINT,2.4)+_jewel(0,-1,13,"lava"),195,-40,-27,.85)
	else:s+=_curl(180,-34,-31,.72,GLINT)
	return s

func _flame_wing(x:float,y:float,ends:Array,mirror:bool)->String:
	var s=""
	for i in ends.size():
		var delta=ends[i]-Vector2(x,y)
		var sc=delta.length()/309.0
		var angle=rad_to_deg(delta.angle())+(158 if mirror else 22)
		s+=_at(_vane(i%2==0,i%3==1),x,y,angle,-sc if mirror else sc,sc)
	var delta=ends[0]-Vector2(x,y)
	var dir=rad_to_deg(delta.angle())+(158 if mirror else 22)
	var sign_=-1 if mirror else 1
	var trim=_p("M0 4Q-4-31 82-65L65-45 117-66 101-48 182-72 157-44 201-52Q148-6 114 6L134 8 78 25 99 32 32 40Z","whitegold",BLACK,5)
	trim+=_p("M10-7L64-47 51-22 135-53 111-28 164-44 97-9 117-6 85 7 89 11 54 20Z","silkwhite")
	trim+=_l("M10 14Q72-22 129-33M41 20L86-1",WHITE,3.6)
	for i in 3:s+=_at(trim,x,y,dir+sign_*(28+15*i),sign_*(.99-i*.13),.88-i*.10)
	return s

func _flagship()->String:
	var s=_flame_wing(274,299,[Vector2(197,35),Vector2(136,29),Vector2(86,62),Vector2(42,111),Vector2(44,169),Vector2(26,228),Vector2(55,291)],true)
	# Scarlet tail coverts with gold eyes, curling around the rear foot.
	var streamer=_p("M0 0C152 28 248-5 299 138L251 91 268 145Q202 81 133 104L158 92Q86 115 0 0Z","blood",INK,5)
	streamer+=_p("M7 9Q268 35 259 111Q228 71 107 73L141 60Q89 73 7 9Z","flame")
	streamer+=_l("M9 8C102 66 205-3 285 118M52 42L123 61M148 68L213 68",GLINT,3.2)
	streamer+=_at(_p("M-49 0Q-5-45 54 0Q0 47-49 0Z","trench","gold",3.4)+_jewel(1,0,15,"jade"),205,72,18)
	for k in 4:s+=_at(streamer,358,402,33-20*k,.93+.04*k,.9)
	s+=_p("M346 395L451 403Q475 488 441 525L418 569 388 560 401 515 367 505Z","blood",BLACK,6)
	s+=_at(_talons(),414,595,-25,-.85,.88)
	s+=_dye(_flame_wing(369,305,[Vector2(508,28),Vector2(596,26),Vector2(633,51),Vector2(666,110),Vector2(690,168),Vector2(693,236),Vector2(684,300),Vector2(668,384)],false),{"temple":"rosewood"})
	s+=_p("M254 235Q307 271 372 243Q405 234 453 312L506 346 481 346 521 394 465 377 486 422 417 410 381 475 311 519 293 483 262 525 249 472 192 526 218 431 207 398 194 418 199 350Z","coals",BLACK,6)
	s+=_p("M277 293Q265 371 334 408L389 365 374 410 415 385 398 422 355 442 363 460 322 452 306 483 290 451 273 459 259 411 222 452 237 376Z","silkwhite",OXIDE,4)
	s+=_p("M261 411L250 491 199 500 220 465 174 486 234 437Z","whitegold",BLACK,4)
	s+=_p("M259 437Q260 539 197 549L156 595 105 587 151 523 132 541 165 481 195 455Z","goldfoil",INK,6)
	s+=_p("M200 468L180 515 233 485 190 543 157 552 172 529 155 524Z","silkwhite")
	s+=_dye(_at(_talons(),174,607,-4,1.19),{"cloud":"gold","snow":"whitegold"})
	s+=_chain(Vector2(77,626),Vector2(202,536),34,10)
	s+=_letter(195,609,-15,.98)+_knot(183,565,17,.54)
	# The expanded vanes pivot on an enamel sun, not a detached halo.
	s+=_p("M428 261Q422 321 506 304L477 320 542 341 490 364 515 377 465 382 422 344 365 347 399 253Z","whitegold",INK,5)
	s+=_p("M466 303L426 321 446 350 460 337 480 354 510 344 461 329Z","carmine")
	for i in 4:s+=_quill(319,386,1+i*15,.64,.57,"bright" if i%2 else "blood")
	s+=_at(_sun(67,12),340,369,-17,.78)
	s+=_dot(340,369,50,"trench",GLINT,4)+_curl(335,369,-12,1.07,GOLD)
	s+=_jewel(343,373,26,"lava")+_star(338,366,18,WHITE)
	s+=_p("M192 247Q184 198 243 209Q310 182 366 225L421 199 412 223 474 225 419 253 449 270 353 277 390 312 334 302 352 336 292 305 278 337 260 313 251 362 230 328 187 348Z","blood",INK,6)
	s+=_p("M245 227Q242 184 307 161L262 201Q292 171 398 118L369 158 447 109 410 168 438 168Q419 187 290 230Z","whitegold",OXIDE,4)
	s+=_p("M258 207L317 161 292 201 415 139 375 174 405 167 314 206Z",WHITE)
	s+=_p("M195 262L213 216 259 229 304 204 277 237 370 213 336 235 401 241 334 254 365 275 311 277 329 304 267 284 247 320 223 310 214 337 178 305Z","silkwhite",INK,4)
	s+=_p("M247 254L317 236 295 252 349 245 272 274 297 281 250 303 234 303Z","whitegold",OXIDE,2)
	# Hooked beak in two halves, open in mid-cry.
	s+=_p("M130 321Q129 347 187 361L239 304 218 289Z","char",INK,4)
	s+=_p("M141 346Q168 392 230 316Q202 388 125 375Z","whitegold",BLACK,4)
	s+=_p("M155 338Q184 345 216 311L188 355Z","lava")
	s+=_p("M198 250L231 277 209 313Q166 328 129 319L104 343Q81 290 146 271Z","goldfoil",BLACK,5)
	s+=_p("M106 321Q131 273 192 269L171 289 183 284Q132 299 106 321Z",WHITE)
	s+=_l("M143 312L196 304M171 278L183 276",OXIDE,3.5)
	s+=_p("M189 264L165 245 213 251 202 234 247 256 283 239 271 281 230 305Z","trench",BLACK,4)
	s+=_eye(239,285,-18,.91,true)
	s+=_p("M157 240L233 260 279 250 310 227 293 267 274 280 201 269Z","goldfoil",OXIDE,3)
	s+=_jewel(202,250,14,"jade")+_star(202,249,13,WHITE)
	s+=_l("M287 309L329 357M281 349L309 364 M283 241L243 250",GLINT,3.5)
	s+=_star(513,150,14,WHITE)+_star(79,170,18)+_star(569,317,16,WHITE)
	return s
# Where the stage strings snapped the two puppets have taken on the weight
# of the actor. They pull the passing moon apart around a broken opera mask.
func _silk_sleeve()->String:
	var s=_p("M-18 21Q-33 105-155 78C-258 56-248-35-299-43Q-248-48-219-34L-196-77Q-175-29-151-48Q-116-71-45-45Z","deep",INK,5)
	s+=_p("M-19 10Q-101 70-151 45Q-198 30-203-32L-235-19-245-37-263-36Q-219 32-216 80L-185 46Q-150 104-118 76L-98 99-63 63Z","irisink",BLACK,4)
	s+=_p("M-37 17Q-156 79-211-2Q-168 86-88 63L-114 78Q-67 69-37 17Z","lilac")
	s+=_p("M-189-81Q-236-66-245-29Q-198 65-151 67L-170 45-155 36Q-198 1-189-81Z","midsea",INK,4)
	s+=_l("M-198-72Q-229 31-158 64M-238-30Q-219 16-201 29M-90 43L-121 47M-190-52Q-165-5-135-21",GLINT,3)
	s+=_curl(-192,9,41,.68,TEAL)
	s+=_jewel(-222,-27,10,"irisink")
	return s

func _dance_ribbon()->String:
	var s=_p("M-9 0C-148 73-56 185-250 211Q-180 232-168 214C-167 281-262 294-315 262Q-282 318-213 306C-54 291-93 96 39 45Z","irisink",BLACK,5)
	s+=_p("M-36 40C-106 126-96 190-217 210Q-139 197-145 229C-156 281-218 309-276 284C-208 329-132 270-131 216Q-96 98-36 40Z","lilac")
	s+=_l("M-11 25C-89 94-105 281-207 294M-187 209Q-112 186-88 100",GLINT,3)
	s+=_patina(-96,144,59,16,69,"#ffe8ba",-61)
	s+=_curl(-129,219,117,.62,GLINT)
	return s

func _split_face()->String:
	var s=_p("M230 182Q238 129 313 114Q400 103 445 203L427 271 403 311 337 360 274 314 234 261Z","ebony",BLACK,8)
	s+=_p("M222 199L190 155 258 172 285 130 319 153 348 143 316 188 342 211 306 249 324 269 280 331 271 325 244 276 222 265 231 237Z","silkwhite",INK,4.4)
	s+=_p("M227 207L219 177 270 195 287 172 302 201 272 256 259 233 252 247 243 221Z","blood")
	s+=_p("M242 271L260 293 269 268 275 281 310 247 286 296 268 314Z","temple")
	s+=_eye(288,219,16,.97)
	s+=_l("M238 192L276 201 289 181M265 304L250 275M309 188L291 206",OXIDE,3)
	s+=_p("M348 164L389 175 452 129 427 181 458 210 417 219 440 237 415 248 399 292 373 295 360 321 347 279 362 253 336 229 358 195Z","irisink",BLACK,5)
	s+=_p("M400 186L429 151 414 190 428 208 391 245 423 237 381 270 387 248 369 263 376 213Z","ivory")
	s+=_eye(391,212,-30,.93,true)
	s+=_l("M374 183L405 161M413 256L384 276M363 298L374 267",GLINT,3)
	s+=_p("M254 259L241 275 259 284 273 247Z M386 292L405 284 403 313 371 321Z","opal",INDIGO,2.1)
	s+=_p("M333 235L317 258 344 242 332 270 345 283 332 291 347 306 316 328 308 316 316 301 310 284 330 266 317 276Z","mist")
	s+=_p("M291 305Q333 285 358 311Q329 369 291 305Z","blood",BLACK,3)
	s+=_p("M297 307L326 311 348 302 339 330 334 314 309 321 310 329Z",PEARL)
	s+=_jewel(331,178,15,"mint")
	return s

func _curtain()->String:
	var s=""
	for i in 11:
		var len_=.88+.09*(i%2)
		var blade=_p("M-12 0L-54-242-22-222 0-284 29-219 61-230 15 0Z","ebony" if i%2 else "irisink",BLACK,5)
		blade+=_p("M-20-173L-36-210 0-256 32-206 15-169 0-212Z","opal" if i%2 else "goldfoil",INK,3)
		blade+=_l("M-6-7L-13-164M12-7L26-168 40-191",GLINT,3)+_jewel(0,-188,17,"iris")
		s+=_at(blade,345,301,-71+i*14.2,1.06,len_)
	for side in [-1,1]:
		s+=_at(_dance_ribbon(),351,318,-side*6,side*1.06,.96)
		s+=_at(_dance_ribbon(),360,393,-side*1,side*.63,.94)
		s+=_at(_silk_sleeve(),355,300,side*33,side*.95,.81)
		s+=_at(_fingers(),355-side*130,166,side*46,.94*side,.90)
		s+=_at(_silk_sleeve(),362,324,side*4,side*1.04,1)
		s+=_at(_fingers(),362-side*224,284,side*3,.67*side,.84)
		s+=_at(_silk_sleeve(),354,368,-side*33,side*.98,.89)
		s+=_at(_fingers(),354-side*190,437,-side*25,side*.80,.83)
	var hanging="M79 292L115 169 127 174 71 375 115 466 162 154 182 327 104 454 106 521M74 457L59 503M176 398L188 536"
	s+=_l(hanging,GLINT,2.5)+_at(_l(hanging,TEAL,2.7),720,0,0,-1,1)
	s+=_at(_mask(),132,502,-17,1.20)
	s+=_at(_mask(true),580,499,22,1.16)
	s+=_p("M268 243L330 224 430 254 473 323 447 377 418 423 409 468 473 527 435 577Q483 643 560 602C505 688 409 685 368 612Q339 664 283 689L300 635Q244 669 194 633Q318 576 275 517L240 475 298 446 276 382 221 360Z","deep",INK,6)
	s+=_p("M256 343L300 359 372 435 399 434 429 367 475 335 433 398 425 466 405 488 339 471 307 445Z","irisink",BLACK,3.8)
	s+=_p("M253 300Q312 374 350 390Q387 365 461 274Q428 359 377 405L344 443Q280 396 253 300Z","whitegold",INK,4)
	s+=_p("M259 295L328 377 355 394 325 363 363 359 433 306 362 404 346 416 297 376Z","silkwhite")
	s+=_p("M332 421L300 508 337 488 304 566 321 554 306 611 365 554 397 626 383 555 451 629 414 516 437 533 418 485 389 460Z","lilac",BLACK,4)
	s+=_l("M327 483L318 535M339 527L332 561M379 502Q419 555 421 579M312 615Q388 554 361 497",GLINT,2.8)
	s+=_p("M297 412L416 398 432 446 301 466Z","blood",INK,5)
	s+=_l("M305 431L406 418 411 432 354 441",GOLD,4)
	s+=_letter(391,439,-6,.80)+_knot(320,438,8,.86)
	s+=_split_face()
	# Stacked amber hairpins, blossoms and the two winged ornaments.
	for i in 7:
		var flower=_dot(0,0,19,"iris",GLINT,2)
		for petal in 5:flower+=_at(_oval(0,-17,8,13,"ivory",INK,1.8),0,0,72*petal)
		flower+=_jewel(0,0,9,"jade")
		s+=_at(flower,229+i*37,159-54*sin(i*PI/6),i*20,.71+sin(i*PI/6)*.3)
	for side in [-1,1]:
		s+=_at(_wingpin(),330,129,0,side,1)
		s+=_chain(Vector2(330+side*109,167),Vector2(333+side*163,206),47,7)
		for i in 5:s+=_dot(330+side*(110+i*11),154+18*i,6-i*.35,"opal",BLACK,1.7)
	s+=_p("M302 161L273 97 321 125 335 49 355 116 395 79 371 146 339 168Z","gold",INK,4)
	s+=_p("M293 117L326 139 337 82 352 133 377 112 345 151 323 154Z",PEARL)
	s+=_jewel(337,142,20,"irisink")+_star(333,141,14)
	s+=_silk("M192 139C205 251 69 249 88 390Q97 422 64 438","iris",6,INK,"irisink",WHITE)
	s+=_silk("M502 120Q643 207 604 310Q596 389 659 439","mist",6,INK,"midsea",TEAL)
	s+=_star(66,420,17)+_star(605,334,18,TEAL)+_star(331,590,15)
	return s

func _wingpin()->String:
	var s=_p("M-11 12L-89-13-135-52-107-9-174-26-158-9-205-5-142 12-199 26-123 34-146 59-99 44-75 19Z","goldfoil",INK,4)
	s+=_p("M-63 15L-101 21-126 34-119 16-167 7-137 6-154-12-95 0Z","jade",OXIDE,2)
	s+=_jewel(-112,28,12,"irisink")
	return s
# The dial drops into the torso. Four jewelled hands become lances and
# two pendulums descend from the shoulders of the bronze timekeeper.
func _pointer_blade()->String:
	var s=_p("M-19 10L-29-44-16-72-19-125-40-165-19-157 0-288 21-151 43-167 21-123 16-68 26-51 19 7Z","goldfoil",BLACK,5)
	s+=_p("M-10-105L0-265 6-141 31-152 12-123 0-60-19-129Z","silkwhite",OXIDE,2.5)
	s+=_p("M-4-246L4-129-1-89-10-128Z","midsea")
	s+=_l("M-16-77L-13-105M-11-194L0-278 5-221M14-47L10-28",GLINT,3)
	s+=_jewel(0,-55,14,"jade")
	return s

func _bridge_joint(x:float,y:float,sx:float,sy:float,a:float)->String:
	var s=_p("M-69-18L-58-63 8-83 52-49 63-1 44 32 41 120-48 117-39 43Z","smokegold",BLACK,6)
	s+=_p("M-19-57L6-65 35-44 44-20 27 3 25 105 8 110-8 91-14 102Z","goldfoil",INK,3.8)
	s+=_p("M-42 29L37 31 56 97 23 83 0 99-41 91-67 105Z","malachite",BLACK,4)
	s+=_l("M-34 39L37 42M-51 90L-39 68 M-39-39L-30-51",GLINT,3)
	s+=_curl(-3,69,0,.70,GOLD)
	s+=_dot(-8,-13,51,"goldfoil",BLACK,5)
	s+=_dot(-8,-13,40,"trench",OXIDE,4)
	for i in 6:
		s+=_at(_at(_stud(0,0,5),0,-37),-8,-13,60*i)
	s+=_jewel(-8,-13,21,"jade")
	return _at(s,x,y,a,sx,sy)

func _brass_fist()->String:
	var s=_p("M-71 13L-55-69 46-65 70-21 49 30-23 43Z","goldfoil",BLACK,5)
	for i in 4:
		var claw=_p("M-18-16Q-22-42 6-38L19-25 23 20 8 64-13 54-15 29Z","bronze",BLACK,4)
		claw+=_p("M-10 36L10 22 17 47 2 81-17 95-3 68Z","blade",INK,3)
		claw+=_l("M-12-27L-5-33 8-21M-9 12H12M-10 19L16 16M8 45L3 71",GLINT,2.6)
		claw+=_stud(1,-11,7)
		s+=_at(claw,-57+34*i,12+6*absf(i-2),9-4*i,.94,.89-.14*absf(i-2))
	s+=_p("M38-23L77-1 74 39 43 54 10 37 14 22 41 26Z","gold",BLACK,4)
	s+=_l("M61 5L64 21M28 28L51 34",PEARL,3.2)
	return s

func _gait()->String:
	var s=_p("M-64-8L-85-64-77-109-46-132 19-155 72-76 55-35 93-4 71 39-114 36-137 19-115-8Z","goldfoil",BLACK,6)
	s+=_p("M-130 20L-77-2-39 2-12-30 36-20 46-42 84-3 67 18Z","trench",BLACK,4)
	s+=_p("M-102 18L-63-37-71-67-43-57-29-21-47 19Z","bronze",BLACK,3)
	s+=_p("M-54-58 L-73-100-15-124-39-101-5-93-32-80 45-96 25-66Z","malachite",OXIDE,4)
	s+=_l("M-94 32L58 35M36-110L53-88M-93-4L-60-13M-77 10L-59-6",GLINT,4)
	s+=_jewel(-31,-48,18)+_stud(41,-68,7)+_stud(52,0,6)
	return s

func _escapement()->String:
	var s=""
	for side in [-1,1]:
		s+=_at(_pointer_blade(),370,307,side*27,1.36,1.08)
		s+=_at(_pointer_blade(),370,289,side*58,.96,1.14)
		s+=_at(_pointer_blade(),370,321,side*87,.89,1.11)
		s+=_at(_pointer_blade(),370,337,side*124,.93,1.22)
		s+=_at(_gear(87,16),367+side*146,233,17*side,.84)
		s+=_at(_gear(61,14),367+side*218,301,11,.72)
		s+=_pendulum(369+side*238,258,-side*14,.86)
	s+=_p("M312 419Q407 365 490 485L560 553 525 604 468 580 412 511 359 485 251 560 248 618 185 585 154 487 209 448Z","ebony",BLACK,7)
	s+=_at(_gait(),518,606,-6,-.86,.84)
	s+=_bridge_joint(461,491,-.82,.75,-26)
	s+=_at(_gait(),180,642,-2,1.08,1)
	s+=_bridge_joint(221,495,1.13,1.01,18)
	s+=_p("M226 202Q340 105 505 232L516 284 451 375 442 469 420 507 381 511 342 493 303 516 258 481 255 403 213 306Z","smokegold",INK,6)
	s+=_p("M291 374Q361 399 451 367L442 505 501 586 452 559 468 624 423 601 413 674 364 640 399 664 332 639Q303 594 322 505Z","blood",BLACK,5)
	s+=_p("M363 489L421 478 403 536 435 590 395 563 413 633 363 598 374 556 342 572Z","silkwhite",OXIDE,3)
	s+=_l("M346 525Q309 607 381 646M415 535L433 568",GLINT,3)
	s+=_p("M218 235L295 191 435 174 517 233 448 390 395 289 315 302 246 363Z","malachite",BLACK,4)
	# The far arm reaches for a back pendulum. The near fist is on a
	# forward-swinging heavy crank, with a larger knuckle in perspective.
	s+=_bridge_joint(193,276,.87,.91,37)
	s+=_bridge_joint(125,368,.82,.73,13)
	s+=_at(_brass_fist(),102,462,24,.81,.83)
	s+=_bridge_joint(513,248,-1.20,1.10,-27)
	s+=_bridge_joint(579,374,-1.18,.94,23)
	s+=_at(_brass_fist(),523,471,24,1.26,1.18)
	s+=_chain(Vector2(587,322),Vector2(653,456),23,8)
	s+=_pendulum(653,456,7,.67)
	s+=_chain(Vector2(138,335),Vector2(62,509),0,12)
	s+=_pendulum(62,509,1,.47)
	# An intact central clock face with the escapement laid bare on its left.
	var works=_dye(_gear(114,20),{"malachite":"goldfoil","trench":"smokegold","jade":"blade"})
	works+=_dot(0,0,90,"goldfoil",INK,5)+_dot(0,0,78,"paper",OXIDE,4)
	works+=_dot(0,0,54,"bright",OXIDE,2.8)
	for j in 12:
		var tick=_p("M-5-73L3-73 8-65 0-52-8-66Z","coals",INK,1.5)
		works+=_at(tick,0,0,j*30)
	works+=_p("M-70-36L-32-14-43 25 5 38-20 72Q-90 55-70-36Z","trench",BLACK,3)
	works+=_at(_gear(35,10),-43,21,14,.57)+_at(_gear(31,9),-16,52,24,.37)
	works+=_p("M-71 13L-12-11 8-9 35-76 34-12 19 12 11 27-15 14Z","coals",OXIDE,3)
	works+=_l("M-61 12L-15 4 0-2 31-60",AMBER,4)+_jewel(0,0,20,"lava")
	works+=_star(-4,1,14,WHITE)
	s+=_at(works,354,376,-7,1.03,.98)
	# Old white lacquered visage. Hair, beard, bronze eye socket and keys.
	s+=_p("M272 134L249 75 292 99 306 66 350 96 412 59 399 96 464 92 435 153 473 188 407 204 448 244 386 232 396 269 301 252 250 221 218 142Z","ebony",BLACK,5)
	s+=_p("M371 139L411 107 395 153 454 162 397 184 417 212 374 204Z","bronze",OXIDE,4)
	s+=_p("M246 158L291 119 357 137 379 177 360 224 343 245 321 278 283 293 256 275 247 259 230 249 240 228 231 221 244 207Z","ivory",BLACK,6)
	s+=_p("M245 157L281 159 253 207 269 223 248 247 276 260 244 267 235 248 244 234 230 224 246 206Z","silkwhite",OXIDE,2.5)
	s+=_p("M297 158L348 154 335 170 362 190 332 198 325 220 310 218 287 237 300 251 263 260 276 237 265 216Z","temple")
	s+=_p("M262 199L277 226 239 247 259 232 254 221ZM234 248L282 244 299 234 285 252 265 261Z","rosewood")
	s+=_eye(292,211,-18,.84,true)
	s+=_p("M229 158L259 118 290 131 315 84 341 126 394 99 377 144 415 164 349 177 336 189 284 174 242 184Z","bronze",BLACK,4.7)
	s+=_p("M244 164L310 143 359 154 369 131 347 142 316 109 302 145 269 130Z","whitegold",INK,2)
	s+=_jewel(315,152,20,"jade")+_at(_gear(47,12),372,193,20,.64)
	s+=_p("M257 256L276 259 321 233 305 277 338 266 297 315 244 338 258 309 226 328 260 290Z","ivory",BLACK,4)
	s+=_l("M270 274L253 307 280 286M284 282L271 311M295 265L278 285",BRASS,3.1)
	s+=_chain(Vector2(359,232),Vector2(443,295),42,8)
	s+=_knot(426,475,-28,.62)+_letter(428,534,18,.94)
	s+=_star(145,194,16)+_star(565,276,19)+_star(303,414,16)
	return s
# The heart's armillary housing comes apart. Its latitude bands bend out
# into a ribcage, framing a star that has slipped into the open whale mouth.
func _rib_piece()->String:
	var s=_p("M-37-10Q-32-41-4-45L26-24 46 31 43 97Q29 153-28 170L6 116-5 109 5 54-27 25Z","ivory",BLACK,6)
	s+=_p("M-18-21L20-8 23 29 33 82 15 121-15 159 13 138 39 102 43 55 20-19Z","gold")
	s+=_l("M-13-31L-25-11-10 18 11 45 8 92M2 103L11 108M-7 134L-21 161",PEARL,4)
	s+=_p("M-28-1L-20-21 6-29 22-14 0-6 22 10 8 20Z","bronze",BLACK,3)
	s+=_jewel(0,-7,11,"lava")
	return s

func _breach_fin()->String:
	var s=_p("M-9-37C20-60 54-71 98-64Q144-33 149 19C171 103 154 168 254 187Q208 201 157 183L184 205C61 223-4 110-33 8Z","night",INDIGO,7)
	s+=_p("M43-36Q89-50 127 5Q143 50 151 119L143 104Q136 162 212 185Q87 174 50 31L30 4 24 37-20-1Z","navy")
	s+=_p("M35 21Q97 188 167 194Q21 185-19 10L13 39 4 12Z","trench")
	s+=_l("M0 19Q68 194 178 198Q110 166 96 109M30-42Q129-101 146 50Q152 147 221 178",GOLD,5)
	s+=_l("M44-16L63 4 70 37 56 66 86 87M61 136L101 170 122 171",GLINT,2.6)
	s+=_constellation([[36,-10,10],[70,-28,7],[108,-19,8],[120,56,19],[94,94,9],[148,151,10],[171,156,8]],PEARL)
	s+=_curl(124,165,39,.70,GOLD)
	s+=_patina(115,104,69,20,55,GLINT,63)
	return s

func _rift()->String:
	var s=_dot(0,0,139,"ember")
	for i in 10:
		var flare=_p("M-9-55L-16-78-49-121-27-106-14-114-18-164-2-127 2-142 6-130 4-95 16-119 14-77 40-101 15-61Z","flame",OXIDE,2)
		flare+=_p("M-7-62L-16-98-20-124-8-105-1-110-1-84 11-95 6-59Z",GLINT)
		s+=_at(flare,0,0,i*36,1,.74+.117*(i%3))
	s+=_dot(0,0,91,"lava",INK,5)+_dot(0,0,83,"ember",GOLD,4)
	for i in 3:s+=_at(_oval(0,0,98,38,"none",GLINT,4),0,0,60*i-16)
	s+=_dot(0,0,64,"bright",INK,2.5)
	s+=_p("M-1-59L11-16 55-30 22 3 48 46 7 24-21 60-18 17-61 15-25-9-48-45-9-22Z","whitegold",OXIDE,2.6)
	s+=_star(0,0,59,WHITE)+_star(16,27,18,WHITE)
	s+=_dot(0,0,17,WHITE)
	return s

func _starfall()->String:
	# Hinged tail swept up, with two separated lobes and exposed spars.
	var s=_p("M436 259Q557 251 564 143Q581 51 692 29L666 55 675 51 637 135 641 202 624 227Q663 201 702 140L690 240 667 286 632 302 604 299 511 383Z","night",BLACK,7)
	s+=_p("M536 252C601 178 547 82 670 42L613 114 636 95 604 165 611 209 596 248 691 175Q670 253 627 264L652 241 609 281Z","midsea",INDIGO,3)
	s+=_l("M499 265C615 193 543 87 683 36M636 153L627 219 577 269M655 246L681 204M598 134L628 76",GOLD,4)
	s+=_constellation([[591,139,11],[631,76,9],[609,140,13],[618,182,6],[598,254,19],[660,217,8]])
	s+=_p("M233 236Q298 32 530 70L482 92 507 98Q417 106 415 252Z","abyss",BLACK,6)
	s+=_p("M265 204Q323 71 501 74Q405 94 377 193Z","navy",BRASS,4)
	s+=_p("M271 191Q364 35 464 40L417 67 455 71 374 95 333 122Z","ivory",OXIDE,4)
	s+=_at(_breach_fin(),276,501,30,.69,.63)
	# Curving skull and enamel shell have separated around a black throat.
	s+=_p("M35 255Q44 144 167 134Q291 119 430 207Q547 281 592 188L641 246 580 338Q499 472 426 526Q304 641 135 576Q33 539 37 472L144 454Q236 434 206 354L156 304 71 308Z","night",BLACK,7)
	s+=_p("M72 295Q287 239 400 322Q510 409 393 488L146 570 53 502Q127 443 197 439L210 363 68 309Z","char",INK,6)
	s+=_p("M153 293Q274 260 367 319Q393 363 377 449Q332 500 132 521L95 495Q213 440 198 375Z","rosewood",OXIDE,4)
	s+=_p("M336 216Q473 335 587 232L607 271 532 388 420 471 331 535 364 447 346 340Z","lava",BLACK,4)
	s+=_p("M367 269L460 353 520 330 570 273 548 358 460 410 392 467 400 399Z","flame",GLINT,3)
	s+=_l("M388 319L447 358 498 349 568 301M393 441L467 386 578 328",PEARL,6)
	for i in range(6,-1,-1):
		var u=i/6.0
		s+=_at(_rib_piece(),366+207*u,253+44*sin(u*PI)-17*u,-3+u*21,1.04-.42*u,1.36-.73*u)
	# Hooked baleen curves around the spiral swallowing the stray mail.
	for i in 11:
		var u=i/10.0
		s+=_tooth(66+188*u,486-39*u*u,-22+15*u,1-.40*u,-1.84+.94*u)
		s+=_tooth(58+191*u,288+39*u*u,-29+26*u,1.08-.23*u,2.03-.98*u)
	s+=_at(_rift(),285,391,-21,1.02,.93)
	s+=_l("M40 386C184 291 271 356 290 384M103 452Q241 444 288 398",GOLD,2.9)
	s+=_constellation([[31,386,12],[81,360,9],[128,370,15],[163,397,11],[208,372,10],[242,375,22]],PEARL)
	s+=_letter(78,397,-21,.74)+_letter(171,415,31,.54)+_letter(212,365,-13,.37)
	# The upper jaw and the bone mask flow into the exposed dorsal ribs.
	s+=_p("M29 280Q38 125 203 116Q346 106 457 236L428 229 441 264 396 255 399 291 352 277 343 325 296 304 263 334 218 320 166 299 115 290 65 302Z","navy",BLACK,6)
	s+=_p("M44 242Q112 117 245 128L192 155 251 146 209 175 270 166 205 226 160 221 97 245Z","cloud",INDIGO,3)
	s+=_p("M41 255Q146 196 246 167L347 180 311 194 375 210 351 223 390 255 321 244 329 291 273 266 260 302 186 273 96 270Z","abyss",INDIGO,4)
	s+=_p("M33 267C160 170 287 205 375 210L290 189Q343 151 415 205L395 182Q349 128 229 117Q321 149 295 159L260 182Q161 164 36 248Z","ivory",OXIDE,3.4)
	s+=_p("M27 255L64 251 45 272Q111 242 179 262L152 265 197 292 224 280 315 313 275 331 186 307 131 293 110 307 57 299 30 285Z","goldfoil",BLACK,5)
	s+=_p("M35 272L78 258 167 278 106 269 169 295 94 287 102 300 43 285Z",GLINT)
	s+=_p("M113 250L182 206 297 199 254 252 180 260Z","goldfoil",BLACK,5)
	s+=_eye(218,237,-15,1.34,true)
	s+=_l("M129 228L167 202 271 194M273 201L317 222M51 238Q65 200 104 184",GLINT,3.5)
	s+=_constellation([[96,201,16],[131,165,7],[160,172,9],[192,153,13],[250,140,9],[270,172,7]],INDIGO)
	s+=_patina(251,194,119,29,102,PEARL,8)
	s+=_p("M37 461Q147 490 226 449L290 452 333 429 375 475 341 529Q245 579 153 566L104 556 131 571Q59 558 37 461Z","abyss",BLACK,6)
	s+=_p("M39 459Q132 497 227 445L286 447 244 466 268 466Q126 548 50 499Z","goldfoil",BLACK,5)
	s+=_p("M49 474Q158 510 240 453Q212 499 115 509L91 497 87 506Z",PEARL)
	s+=_l("M66 528Q203 583 326 458M83 543Q222 597 319 478M141 563L170 556M182 567L236 545",BRASS,4)
	s+=_curl(293,501,-29,.8,GLINT)
	s+=_at(_breach_fin(),413,462,5,.96,1)
	s+=_at(_gear(67,13),411,455,8,1.03)
	s+=_jewel(411,455,41,"lava")+_star(407,452,25,WHITE)
	s+=_chain(Vector2(463,505),Vector2(588,563),41,11)
	s+=_knot(584,566,-15,.70)
	s+=_star(97,288,15)+_star(489,283,17)+_star(604,132,17)
	return s
# A new spline gives the dragon an upright neck instead of the broad figure
# eight. The arm crosses the coil to catch the storm pearl under its jaw.
func _storm_coil()->String:
	var chain=_spine([
		[Vector2(327,229),Vector2(406,148),Vector2(558,145),Vector2(594,278),97,87],
		[Vector2(594,278),Vector2(630,426),Vector2(527,513),Vector2(352,480),87,72],
		[Vector2(352,480),Vector2(228,456),Vector2(142,505),Vector2(212,586),72,51],
		[Vector2(212,586),Vector2(311,692),Vector2(567,566),Vector2(614,532),51,17]
	])
	var s=""
	for i in range(1,chain.size()-4,2):
		var pt=_axis(chain,i,.84)
		var mid=_axis(chain,i+1,1.43)
		var tip=_axis(chain,i+2,1.25)
		var tail=_axis(chain,i+2,.87)
		s+=_p("M"+_xy(pt)+"Q"+_xy(mid)+_xy(tip)+"L"+_xy(tail)+"Z","whitegold" if i%4==3 else "jade",BLACK,3.6)
		s+=_l("M"+_xy(pt)+"Q"+_xy(mid)+_xy(tip),GLINT,2.5)
	s+=_band(chain,-1,1,"navy",INDIGO,7)
	s+=_band(chain,-1,-.66,"ivory",OXIDE,3)
	s+=_band(chain,.81,.99,"goldfoil",OXIDE,3)
	var colors=["trench","midsea","opal","malachite"]
	for i in range(chain.size()-2,0,-1):
		var bottom=_axis(chain,i,-1.0)
		var crest=_axis(chain,i,-.59)
		var ridge=_axis(chain,i+1,-.8)
		s+=_l("M"+_xy(bottom)+"Q"+_xy(ridge)+_xy(crest),OXIDE,2.9)
		s+=_l("M"+_xy(bottom.lerp(crest,.16))+"Q"+_xy(ridge)+_xy(crest.lerp(bottom,.12)),PEARL,1.5)
		for row in 4:
			var q=-.63+.355*row
			var a=_axis(chain,i-1,q).lerp(_axis(chain,i,q),.35*(row%2))
			var b=_axis(chain,i-1,q+.37).lerp(_axis(chain,i,q+.37),.35*(row%2))
			var t=_axis(chain,i+1,q+.15).lerp(_axis(chain,i,q+.15),.42)
			var lower=_axis(chain,i,q-.08)
			var upper=_axis(chain,i,q+.48)
			s+=_p("M"+_xy(a)+"Q"+_xy(lower)+_xy(t)+"Q"+_xy(upper)+_xy(b),colors[row],INDIGO,2.1)
			s+=_l("M"+_xy(a.lerp(b,.12))+"Q"+_xy(lower.lerp(upper,.15))+_xy(t.lerp(a,.13)),TEAL if row<2 else PEARL,2.1,.85)
	for k in range(2,chain.size()-3,3):
		var p=_axis(chain,k,.88)
		s+=_stud(p.x,p.y,4)
	s+=_p("M579 533L608 496 622 464 632 482 668 421 649 509 693 497 661 532 593 561Z","jade",INDIGO,4)
	s+=_l("M594 544L634 509 656 465M632 516L668 512",GLINT,3.4)
	return s

func _storm_beard()->String:
	var s=_p("M-10-8Q80-85 180-67L144-52 219-61 169-34 219-35 193-14 253 10 211 22 242 47Q184 55 139 31L168 67 123 53 158 102 108 85 116 123 49 69 68 86 3 49Z","midsea",INDIGO,5.8)
	s+=_p("M-3 5Q42-47 145-52L97-35 183-46 113-15 171-14 139 7 215 26 178 24 203 37 86 18 127 58 85 51 97 78 42 44 32 56Z","cloud",INDIGO,2.8)
	s+=_p("M26 19L76-16 53-12 104-27 87-5 121 0 92 15 116 34 55 18 72 41Z","snow")
	s+=_l("M22-12L72-39 127-48M178 11L208 19M89 76L111 93M136 55L155 81",GLINT,3.8)
	s+=_curl(118,-11,-18,.68,GOLD)
	return s

func _monsoon()->String:
	var s=""
	# Cloud and rain stream behind the horn tips and the kink of the tail.
	for strand in [[151,263,-21,.88],[411,149,-7,1.13],[561,471,24,.9],[460,604,-1,1.14],[127,594,-4,.96]]:
		s+=_at(_vapor(),strand[0],strand[1],strand[2],strand[3])
	# Wind socks splitting into lightning. Silver finials on the brow and
	# antlers mark the forbidden scales without using the game's suit icons.
	s+=_p("M447 174L497 91 502 123 646 18 587 122 628 93 600 160 683 140 604 224Z","navy",INDIGO,5.3)
	s+=_p("M449 150L536 88 522 122 633 37 578 138 617 114 575 179 662 146 582 210Z","cloud",OXIDE,3)
	s+=_l("M490 144L600 86 565 143 613 142M611 173L648 156",GLINT,3.3)
	s+=_p("M153 203L46 173 82 153 39 77 154 134 117 45 224 143Z","midsea",INDIGO,5)
	s+=_p("M95 182L123 170 56 94 160 149 137 81 199 166 175 161 168 207Z","snow",OXIDE,2.5)
	s+=_p("M476 107L519 58 512 97 585 39 535 114 592 100 519 187 526 153 449 219Z","whitegold",OXIDE,3)
	s+=_p("M329 333Q217 297 183 378L209 409 139 469 82 455 60 476 102 508 192 503 287 446Z","navy",INDIGO,5)
	s+=_at(_talons(),114,489,6,.8)
	s+=_storm_coil()
	s+=_at(_vapor(),550,424,9,.93)
	s+=_at(_vapor(),489,568,-19,.80)
	# Strong forearm reaching through its own coil towards the mail in the eye
	# of a storm. The paper seal inside is the same seal carried in phase one.
	s+=_p("M461 207C549 275 553 339 489 373L454 396 420 409 393 456 312 494 292 445 331 381 366 369 395 345 417 260Z","midsea",INDIGO,7)
	s+=_p("M431 251Q494 297 444 335L388 374 371 399 331 426 372 443 414 390 443 378 468 333 483 342 486 289Z","snow",OXIDE,3)
	s+=_p("M456 279L508 290 521 348 491 329 503 351 476 368 480 346Z","jade",INDIGO,4)
	s+=_l("M377 390L407 362 457 371M348 421L382 435M410 380L430 392M417 340L470 370",GLINT,3.2)
	s+=_dot(218,464,124,"tide")
	s+=_dot(218,464,94,"navy",INK,6)
	s+=_dot(218,464,86,"jade",GLINT,3)
	s+=_p("M149 448Q172 365 251 393L214 405 254 409 180 441 187 424Z",WHITE,"",0,.75)
	s+=_p("M192 498Q233 553 291 461L274 515 231 539 184 528 153 491Z","trench")
	s+=_at(_compass(88,36),218,464,22,.9)
	s+=_p("M220 383L186 466 216 448 190 527 266 431 231 445 263 389Z","whitegold",OXIDE,3)
	s+=_letter(221,467,10,.91)+_star(201,419,24,WHITE)
	s+=_at(_talons(),358,483,-4,1.21,1.25)
	s+=_rope("M363 407Q408 466 472 451",5)+_knot(451,445,-24,.75)
	# Silver mane thrown backwards. Antlers emerge in two different planes.
	s+=_at(_antler(),189,155,-2,1.13,1.07)
	s+=_at(_storm_beard(),258,175,-17,1.08,1.06)
	s+=_at(_storm_beard(),275,236,14,1.06,1.04)
	s+=_at(_storm_beard(),251,276,39,.83,1.02)
	s+=_p("M104 314L169 230 311 185 338 258 289 299 248 342 187 373 132 375Z","rosewood",BLACK,5)
	s+=_p("M102 318Q133 350 207 322L255 309Q238 371 160 364Z","lava",OXIDE,3)
	s+=_p("M135 361L188 356 236 338 257 308 245 357 209 383 155 402 121 375Z","ice",INDIGO,5)
	for i in 4:s+=_tooth(144+24*i,359-2*i*i,-6+i*8,.70,-.82)
	for i in 4:s+=_tooth(108+26*i,297-3*i,-14+3*i,.92,1.22-.06*i)
	s+=_tooth(87,305,3,1.58,1.69)
	s+=_p("M98 249L158 198 174 157 235 141 288 173 354 146 339 190 406 167 360 231 321 242 309 272 273 264 233 288 251 272 184 300 168 286 103 319 66 319 48 286Z","ice",INDIGO,6.5)
	s+=_p("M77 269L158 219 161 241 181 196 214 179 256 195 221 228 171 241 134 276 109 280Z","silkwhite")
	s+=_p("M281 241L374 183 350 219 295 247Z","rose",OXIDE,3)
	s+=_p("M69 261L102 260 133 286 107 315 75 340 58 323 34 317 43 296Z","jade",BLACK,5)
	s+=_p("M48 302Q78 265 84 303L67 293 57 307Z",BLACK)
	s+=_p("M148 221L187 181 224 180 260 196 307 185 276 232 238 258 221 250 201 277 165 249Z","trench",INDIGO,4)
	s+=_eye(238,227,-13,1.27,true)
	s+=_p("M145 198L173 118 196 165 256 134 233 181 306 172 263 201 294 202 227 216 194 214Z","goldfoil",OXIDE,4)
	s+=_p("M161 195L173 153 190 191 225 157 207 198 278 182 221 207Z",WHITE)
	s+=_p("M145 258L207 277 237 253 236 269 280 239 264 268 335 236 311 270 351 266 311 293 277 290 254 315 266 300 215 308 165 285Z","snow",INDIGO,3.5)
	s+=_l("M91 264L128 251 155 262M156 236L167 252M246 287L277 267M315 220L357 193M197 225L209 220",BRASS,3.8)
	s+=_at(_antler(),299,182,-7,1.39,1.16)
	s+=_jewel(298,198,19,"jade")
	var whisker="M80 295C208 237 157 394 67 409C2 417 34 536 118 504Q204 474 253 542"
	var twin="M96 291C30 271 17 199 87 209Q163 215 132 142C103 76 70 118 87 140"
	s+=_l(whisker,INDIGO,10)+_l(whisker,GLINT,6)
	s+=_l(twin,OXIDE,8)+_l(twin,PEARL,4)
	s+=_p("M114 379L88 454 124 437 102 474 152 406 120 419Z","whitegold",OXIDE,3)
	s+=_at(_vapor(),292,598,-3,1.05)+_at(_vapor(),194,652,4,.82)
	s+=_star(194,206,17)+_star(314,144,21)+_star(139,449,17,TEAL)+_star(482,155,17)
	return s
