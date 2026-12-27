extends RefCounted
## Embarkation portraits, personal insignia and the three dispatch sheets.
## The host keeps input, navigation and the voyage data. The material palette
## and printing dies also appear on this courier's case during battle.
const Case=preload("res://scripts/guild_skin.gd")
const Trials=preload("res://scripts/sea_trials.gd")
const PASSIVES=["飞羽追斩","棘甲反震","墨海侵蚀","鸣铃连锁"]
const INKS=[Color("#391d1c"),Color("#f2e4bd"),Color("#fff1ec"),Color("#482b18")]
const TITLES=[Color("#972b22"),Color("#79ecd4"),Color("#e4baff"),Color("#9a3a12")]
const SMALL=[Color("#6b3e2c"),Color("#d0dad3"),Color("#e2d7ed"),Color("#704329")]
const GOLD=Color("#ffdb91")
const CREAM=Color("#fff2d9")
const NAVY=Color("#141120")
const DARK=Color("#111624")
const DYE=Color("#902522")
static var _prints={}

static func _paint(p,hero:int,kind:String,r:Rect2,choice:int=0,shade:Color=Color.WHITE):
	var key=kind+str(hero)+"/"+str(choice)
	if not _prints.has(key):
		var wh=Vector2i(144,144)
		var body=""
		match kind:
			"backdrop":
				wh=Vector2i(688,584)
				body=_scenery(hero)
			"skill":body=_vignette(hero,choice)
			"portrait":body=_stamp(hero)
			"ticket":
				wh=Vector2i(216,116)
				body=_ticket(hero,choice)
			"flutter":body=_mote(hero)
			_ :return
		var svg='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" stroke-linecap="round" stroke-linejoin="round">'%[wh.x,wh.y]
		var image=Image.new()
		if image.load_svg_from_string(svg+Case._paints(hero)+body+'</svg>')!=OK:return
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_prints[key]=ImageTexture.create_from_image(image)
	p.draw_texture_rect(_prints[key],r,false,shade)

static func _wave()->String:
	return """
	<path d="M0 114Q65 109 93 82Q133 31 162 46Q189 64 168 73Q160 66 150 71Q133 91 163 94Q216 99 248 47Q273 11 301 13Q332 10 328 42Q323 56 304 50Q326 33 305 32Q292 32 277 56Q271 67 291 69Q360 65 379 38Q394 23 419 37Q425 49 413 52Q407 43 401 52Q385 74 427 73Q478 67 493 37L485 74 545 55 507 95Q574 80 620 30L593 81 660 67 632 115Z" fill="url(#lake)" stroke="#95d8c4" stroke-width="2"/>
	<path d="M72 104Q159 86 153 67Q162 55 173 62Q158 34 132 58Q142 68 116 73Q118 84 72 104M228 91Q259 77 272 40Q278 27 294 25L281 28Q277 17 291 18Q316 12 325 29Q306 17 283 42L271 69 252 83ZM368 65Q400 22 413 46L392 45Z" fill="#d5f4e6"/>
	<path d="M9 109Q80 98 112 74M169 101Q227 96 250 60M274 78Q321 87 368 53M377 77Q415 116 503 70M295 94Q357 71 410 100T545 94M451 101L516 89" stroke="#71d2c9" stroke-width="3" fill="none"/>
	"""

static func _lantern()->String:
	var s="""
	<path d="M67 122V139M76 122V137M70 128V142" stroke="#fab943" stroke-width="4"/>
	<ellipse cx="72" cy="73" rx="47" ry="49" fill="url(#wax)" stroke="#572014" stroke-width="4"/>
	<path d="M55 24Q25 49 41 101L56 119M72 24Q57 73 72 119M87 24Q111 55 99 99L85 118" fill="none" stroke="#ffe693" stroke-width="2" opacity=".68"/>
	<path d="M47 23H96V31H47ZM48 112H96V123H48Z" fill="url(#brass)" stroke="#6e3219" stroke-width="2"/>
	<path d="M58 23Q69 3 86 23" fill="none" stroke="#e9ae51" stroke-width="4"/>
	"""
	return s+Case._place(Case._paw(),72,72,78,-11)

static func _fish()->String:
	return """
	<path d="M7 70Q34 30 75 44L102 61 132 32 126 72 136 104 101 85Q52 125 7 70Z" fill="url(#honey)" stroke="#5b2516" stroke-width="4"/>
	<path d="M21 56Q39 40 69 49Q50 55 55 73Q40 69 21 56ZM45 92Q66 76 60 100L84 89 86 105 96 82" fill="#d46f21"/>
	<path d="M37 51Q53 70 37 89M73 59Q80 71 65 79M87 64Q99 74 80 81M108 73L126 48M111 74L124 94" fill="none" stroke="#883615" stroke-width="3"/>
	<circle cx="27" cy="67" r="7" fill="#502316"/><circle cx="24" cy="65" r="2.8" fill="#fff9bd"/>
	"""

static func _scenery(hero:int)->String:
	var s='<ellipse cx="344" cy="282" rx="340" ry="271" fill="url(#wash)" opacity=".87"/>'
	match hero:
		0:
			# Long cinnabar ribbons and migrating swifts beside the fastest courier.
			s+="""
			<path d="M5 433Q239 54 611 128Q482 39 258 134Q362 63 499 83Q331 7 160 143Q250 73 340 55Q134 75 49 264L82 229 37 339 86 262Z" fill="#7c1926" opacity=".84"/>
			<path d="M16 312Q108 91 289 72L222 88Q440-18 584 70Q475 47 407 84Q565 94 639 164Q490 51 225 140L256 121Q98 169 16 312Z" fill="url(#wax)"/>
			<path d="M62 226Q143 88 307 71M50 255Q123 149 248 111M351 52Q454 29 516 55M76 142Q127 111 159 106" fill="none" stroke="url(#brass)" stroke-width="3.1"/>
			<path d="M59 291Q30 393 117 463Q181 512 313 504Q205 548 94 471L111 507Q40 466 35 398Q24 330 59 291M308 520Q450 495 564 404Q656 331 659 215Q688 369 573 432Q493 488 308 520" fill="#d94e29"/>
			<path d="M71 328Q4 439 166 512Q247 548 383 507M450 476Q631 427 663 281M497 457Q631 380 646 313M36 380Q50 417 88 437" fill="none" stroke="#ffc77c" stroke-width="2.8"/>
			<path d="M31 414L139 453 80 474 136 523 97 503 114 551 37 473 71 487ZM519 126L600 122 554 86 593 92 560 67 632 98 659 146Z" fill="url(#brass)"/>
			<path d="M460 500Q559 487 617 423L582 486 663 441 619 472 604 493 530 518 584 483Z" fill="#ff9b56"/>
			"""
			for item in [[39,221,74,-24],[161,65,103,18],[567,436,89,-16],[627,359,51,-34]]:
				s+=Case._place(Case._feather(),item[0],item[1],item[2],item[3],182)
		1:
			# Hinged bronze window with a heavy chain and engraved breakers.
			s+="""
			<path d="M34 487L60 373V133L184 29H504L625 132V373L653 487 548 535H148Z" fill="#0b2b30" stroke="#3a2925" stroke-width="10"/>
			<path d="M43 477L72 369V140L189 39H500L614 139V362L645 477 544 525H155Z" fill="url(#lake)" stroke="url(#brass)" stroke-width="13"/>
			<path d="M93 394V153L198 61H493L591 153V391L519 487H159Z" fill="#0b2436" stroke="#042125" stroke-width="9"/>
			<path d="M98 359V155L203 67H489L585 157V376L514 482H164Z" fill="url(#wash)" stroke="#b98b55" stroke-width="2.1"/>
			<path d="M93 241Q193 226 240 246T371 251 582 229M95 262Q198 255 249 267T379 273 582 246" fill="none" stroke="#86f2da" stroke-width="2" opacity=".30"/>
			<path d="M176 40L170 17 221 10 244 42 200 74ZM515 40L509 17 465 10 443 42 485 78Z" fill="url(#iron)" stroke="#753626" stroke-width="4"/>
			<path d="M54 179H88V245H54Z M601 179H634V245H601Z" fill="url(#iron)" stroke="#432418" stroke-width="4"/>
			"""
			for x in [77,609]:
				for y in [143,185,237,342,398,466]:s+=Case._rivet(x,y,9.1)
			for x in [201,263,424,485]:s+=Case._rivet(x,38,11)
			s+='<g transform="translate(62,97) rotate(13)">'+Case._chain(13)+'</g>'
			s+='<g transform="translate(633,79) rotate(-5)">'+Case._chain(16)+'</g>'
			s+='<g transform="translate(21,420)">'+_wave()+'</g>'
			s+=Case._place(Case._anchor(),104,424,148,21)
			s+=Case._place(Case._anchor(),587,431,127,-17)
		2:
			# The moon is a crescent of paper, with hanging jellyfish lanterns.
			s+="""
			<path d="M469 58C307-35 84 38 59 236C31 456 243 595 439 520Q571 482 604 342Q541 468 396 465C242 473 122 328 182 176Q250 17 469 58Z" fill="url(#pearl)" stroke="#7d5786" stroke-width="5"/>
			<path d="M183 78Q19 228 142 404Q188 476 282 500Q48 448 76 228Q90 115 183 78Z" fill="#e6bff9"/>
			<path d="M77 179Q137 32 301 28M93 150Q184 3 409 29M450 505Q561 465 608 357" stroke="#fff1fa" stroke-width="3.5" fill="none"/>
			<path d="M7 416Q73 493 257 485T489 459 669 419M26 439Q91 503 220 509T500 499 648 446" fill="none" stroke="#d8abf9" stroke-width="3" opacity=".69"/>
			<path d="M31 413Q119 540 268 535T517 529 647 480" fill="none" stroke="#915dc9" stroke-width="12" opacity=".63"/>
			"""
			for x in [50,98,125,561,597,653]:
				var start=70+int(x*1.3)%121
				var finish=362+x*5%108
				s+='<path d="M%d %dV%d" stroke="#ffdafa" stroke-width="1.8" opacity=".72"/>'%[x,start,finish]
				for step in 4:
					s+='<circle cx="%d" cy="%d" r="%d" fill="url(#pearl)"/>'%[x,finish-step*17,6-step]
			s+=Case._place(Case._jelly(),93,367,108,-19)
			s+=Case._place(Case._jelly(),612,200,97,15)
			s+=Case._place(Case._jelly(),550,398,64,-12)
		3:
			# Fish stall awning, drifting steam, and hanging receipts.
			s+="""
			<path d="M55 84Q355 143 628 61L626 84Q362 174 58 104Z" fill="url(#brass)" stroke="#472114" stroke-width="4"/>
			<path d="M39 76Q349 120 646 39L648 59Q342 159 37 94Z" fill="#d85e21" stroke="#4f2418" stroke-width="4"/>
			<path d="M51 84Q186 204 327 153Q532 203 635 44" fill="none" stroke="#db9b47" stroke-width="4"/>
			<path d="M26 468Q111 386 232 441T442 422Q554 342 652 403L629 469 654 496 44 534 67 494Z" fill="#75251a" opacity=".8"/>
			<path d="M45 456L609 393 660 444 38 513Z" fill="url(#lake)" stroke="#ebad57" stroke-width="4"/>
			<path d="M49 479L641 426M79 514L651 457" fill="none" stroke="#ffda8d" stroke-width="2.2"/>
			<path d="M83 392Q36 354 96 310T99 239M107 396Q165 339 123 316T104 267M557 366Q483 332 557 301Q615 273 581 233" fill="none" stroke="#fff1ca" opacity=".30" stroke-width="8"/>
			"""
			for branch in [[73,148,112],[166,180,81],[535,154,102],[613,112,86]]:
				s+=Case._place(_lantern(),branch[0],branch[1],branch[2],sin(branch[0])*13)
			s+=Case._place(_fish(),571,453,194,12)
			s+=Case._place(_fish(),121,448,153,-24)
			for item in [[87,520,54,-15],[131,516,71,28],[563,495,76,-10],[611,465,61,3]]:
				s+=Case._place(Case._coin(),item[0],item[1],item[2],item[3])
	return s

static func _mote(hero:int)->String:
	match hero:
		0:return Case._place(Case._feather(),72,72,132,0,182)
		1:return '<circle cx="72" cy="72" r="58" fill="url(#wash)" stroke="#baffea" stroke-width="5"/><path d="M28 60Q30 27 59 24" stroke="#fffdf6" fill="none" stroke-width="9"/><circle cx="40" cy="81" r="6" fill="#f5fffe"/>'
		2:return Case._jelly()
	return _fish()

static func _stamp(hero:int)->String:
	var dye=Case.PALETTE[hero]
	var body=""
	match hero:
		0:
			body="""
			<path d="M15 6H139L126 29 141 37 125 96 136 93 119 132 9 138 14 111 3 118 20 39 7 45Z" fill="url(#lake)" stroke="url(#brass)" stroke-width="4"/>
			<path d="M22 12H121L111 38 131 27M21 122H113L128 96" stroke="#ffdc9b" stroke-width="2" fill="none"/>
			"""
		1:
			body='<path d="M5 25L24 4H120L139 24V115L119 136H26L5 115Z" fill="url(#lake)" stroke="url(#brass)" stroke-width="5"/><path d="M11 30L29 11H116L132 26V112L115 128H31L11 114Z" fill="none" stroke="#c28f58" stroke-width="1.6"/>'
			for x in [16,128]:
				for y in [25,112]:body+=Case._rivet(x,y,8)
		2:
			body="""
			<path d="M72 3Q93 22 119 21Q140 57 133 83L139 116Q96 118 72 139Q49 115 4 116L11 78Q3 51 25 21Q46 21 72 3Z" fill="url(#lake)" stroke="url(#pearl)" stroke-width="4"/>
			<path d="M25 32L19 110 63 124Q18 113 25 32Z" fill="url(#pearl)"/>
			<path d="M92 108L118 86 127 104 100 117Z" fill="#cd97fc"/>
			"""
		3:
			body="""
			<path d="M9 25L18 7 53 32Q84 21 95 32L126 5 135 66 125 131 15 139Z" fill="url(#lake)" stroke="url(#honey)" stroke-width="4"/>
			<path d="M14 43L22 18 45 35M102 36L123 16 128 39" fill="#feb349"/>
			<path d="M16 124H125" fill="none" stroke="#ffdc85" stroke-width="3" stroke-dasharray="8 6"/>
			"""
	return '<g><ellipse cx="74" cy="114" rx="63" ry="20" fill="%s" opacity=".68"/>'%dye[0]+body+'</g>'

static func _vignette(hero:int,j:int)->String:
	var s='<circle cx="72" cy="72" r="65" fill="url(#cloth)" stroke="url(#brass)" stroke-width="6"/>'
	s+='<circle cx="72" cy="72" r="55" fill="none" stroke="%s" stroke-opacity=".76" stroke-width="1.8"/>'%Case.PALETTE[hero][3]
	match hero:
		0:
			match j:
				0:s+="""
				<path d="M27 111L51 77 65 91 35 120Z" fill="#351322" stroke="url(#brass)" stroke-width="3"/>
				<path d="M43 76L59 70 105 21 115 18Q107 57 69 91L61 95Z" fill="url(#honey)" stroke="#732318" stroke-width="3"/>
				<path d="M48 80Q93 51 112 21L69 87Z" fill="#fffef6"/>
				<path d="M34 71L44 66 78 95 72 102Z" fill="url(#brass)" stroke="#541d19" stroke-width="3"/>
				<path d="M32 110L51 111 44 96 59 98M73 32L77 47 90 50 77 52 73 67 69 52 56 50 69 47Z" fill="#fff9ce"/>
				"""
				1:s+="""
				<path d="M21 67Q17 50 29 37Q41 73 65 68Q91 58 112 65L126 52 111 88 33 88Z" fill="#fff9ce"/>
				<path d="M25 90L108 59 118 74 31 103Z" fill="#236b79" stroke="url(#brass)" stroke-width="4"/>
				<path d="M84 58L96 91M39 97L33 84M46 95L40 81" stroke="#ffdb72" stroke-width="5"/>
				<path d="M26 88Q68 52 89 69" stroke="#7defe0" fill="none" stroke-width="6"/>
				"""
				2:
					s+=Case._place(Case._feather(),60,87,97,-19,182)
					s+='<path d="M86 18L95 48 122 54 95 61 86 90 77 62 50 54 77 48Z" fill="url(#pearl)" stroke="#fff3b7" stroke-width="3"/>'
		1:
			match j:
				0:
					s+="""
					<path d="M25 43L82 31 118 52 110 102 58 114 25 91Z" fill="#7f4326" stroke="url(#brass)" stroke-width="4"/>
					<path d="M26 43L62 62 117 53M62 62V113M32 52L49 94 54 61M68 65L107 99M68 104L110 62M41 35L82 56" fill="none" stroke="#ffde9b" stroke-width="4.7"/>
					"""
				1:
					s+="""
					<path d="M25 76L96 32 118 59 49 102Z" fill="url(#iron)" stroke="#391d18" stroke-width="4"/>
					<path d="M40 86L103 47M84 40L102 69M91 36L111 63" stroke="#f3e1bc" stroke-width="5"/>
					<circle cx="48" cy="91" r="25" fill="#145a64" stroke="#ebbb6d" stroke-width="5"/>
					<path d="M48 68V114M25 91H71M31 74L66 107M31 107L66 74" stroke="#f8bd63" stroke-width="4"/>
					<circle cx="48" cy="91" r="7" fill="url(#brass)"/>
					<path d="M112 17L115 32 129 40 114 43 108 55 105 42 94 35 106 32Z" fill="#fff8ad"/>
					"""
				2:
					s+="""
					<path d="M38 46L55 34H91L102 46 119 47V105H27V47Z" fill="url(#honey)" stroke="#59301d" stroke-width="4"/>
					<path d="M54 37V52M90 37V52M31 58H113" stroke="#774222" stroke-width="4"/>
					<path d="M65 57H80V70H95V85H80V100H65V85H50V70H65Z" fill="#ac341c"/>
					"""
		2:
			match j:
				0:
					s+="""
					<path d="M72 23Q97 56 76 110Q42 71 72 23Z" fill="#93efe2"/>
					<path d="M72 115Q31 101 32 44Q76 53 72 115M72 115Q111 102 112 44Q70 57 72 115Z" fill="url(#pearl)" stroke="#eacbfb" stroke-width="2.6"/>
					<path d="M71 117Q31 117 22 82Q56 83 71 117M73 117Q109 119 121 83Q91 84 73 117Z" fill="#81dcc9"/>
					"""
				1:
					for i in 8:s+='<path d="M72 18L81 59 72 75 62 57Z" fill="url(#pearl)" transform="rotate(%d 72 72)"/>'%(45*i)
					s+='<circle cx="72" cy="72" r="19" fill="url(#lake)" stroke="#fff3ba" stroke-width="4"/><circle cx="72" cy="72" r="10" fill="#f8fffa"/>'
				2:
					s+="""
					<path d="M80 21A49 49 0 1 0 117 82A37 37 0 1 1 80 21Z" fill="url(#pearl)"/>
					<path d="M86 29Q82 43 71 55C48 85 113 92 99 58Z" fill="#92f2db" stroke="#edeeff" stroke-width="3"/>
					<path d="M69 59Q62 73 75 71" stroke="#fff9eb" stroke-width="3" fill="none"/>
					"""
		3:
			match j:
				0:s+=Case._place(Case._coin(),72,72,102,17)
				1:
					s+=Case._place(Case._coin(),57,65,87,11)
					s+=Case._place(Case._coin(),89,86,76,-15)
				2:s+=Case._place(_fish(),72,72,127,-29)
	return s

static func identity(p,pt:Vector2,r:float,hero:int):
	var tone=p.ACCENTS[hero]
	var motion=p.t if p._motion else 0.0
	var wh=Vector2(688,584)*r/286.0
	var stage=Rect2(pt-wh*.5,wh)
	_paint(p,hero,"backdrop",stage)
	var shade=Vector2(pt.x,pt.y+r*.87)
	p.line(shade-Vector2(r*.62,1),shade+Vector2(r*.62,1),Color(DARK,.45),13)
	p.line(shade-Vector2(r*.77,1),shade+Vector2(r*.77,1),Color(tone,.72),1.6)
	# Floating heraldry lives outside the portrait. Its centre and aspect stay fixed.
	for j in 5:
		var f=fposmod(j*.231+motion*.048,.99)
		var side=-1 if j%2==0 else 1
		var place=pt+Vector2(side*r*(.98+.14*sin(f*TAU+j)),r*(.78-1.51*f))
		var turn=sin(f*7+j)*.54
		var dim=Vector2.ONE*(31+j*7)
		if hero==0:place.x-=r*.074*sin(PI*f)
		if hero==1:dim*=.64
		p.draw_set_transform(p.offset+p.zoom*place,turn,Vector2.ONE*p.zoom)
		_paint(p,hero,"flutter",Rect2(-dim*.5,dim),0,Color(Color.WHITE,.85*sin(f*PI)))
		p.draw_set_transform(p.offset,0,Vector2.ONE*p.zoom)
	p.hero_art(Rect2(pt-Vector2.ONE*r,Vector2.ONE*r*2),hero)
	var title=p.book.hero(hero).title
	var x=65.0 if not p.portrait else 54.0
	var tag=Rect2(x,pt.y-r*.72,58,254)
	var dye=Case.PALETTE[hero]
	var ink=Color(dye[1])
	var metal=Color(dye[3])
	var a=tag.position
	var b=tag.end
	var points=PackedVector2Array([a,Vector2(b.x,a.y),b,b-Vector2(29,17),Vector2(a.x,b.y),a])
	p.poly(points.slice(0,5),ink)
	p.draw_polyline(points,metal,2.3,true)
	p.line(a+Vector2(7,8),a+Vector2(7,197),Color(metal,.72),1.5)
	p.line(a+Vector2(51,8),a+Vector2(51,197),Color(metal,.72),1.5)
	for i in title.length():
		p.brush(Rect2(a+Vector2(6,10+42*i),Vector2(46,44)),title[i],34,CREAM)
	Case.print_plate(p,"mark",hero,Rect2(a+Vector2(-1,184),Vector2(60,60)))

static func _rule(p,r:Rect2,hero:int)->void:
	var col=SMALL[hero]
	var a=r.position
	var b=Vector2(r.end.x,a.y)
	match hero:
		0:
			p.line(a,b-Vector2(18,0),Color(col,.72),1.8)
			p.line(b-Vector2(57,4),b,Color(col,.65),1.3)
			p.diamond(b-Vector2(18,0),5.4,TITLES[hero])
		1:
			p.line(a,b,Color(GOLD,.55),2)
			for v in [a,b]:
				p.dot(v,6,Color("#7e5431"))
				p.dot(v-Vector2(1,1),3.4,GOLD)
		2:
			p.line(a,b,Color(col,.54),1.4)
			for j in range(-1,2):
				p.diamond(a.lerp(b,.5)+Vector2(j*16,0),7-j*j*3,TITLES[hero])
		3:p.draw_dashed_line(a,b,Color(col,.83),1.75,9)

static func _surface(p,r:Rect2,hero:int):
	var a=r.position
	var b=r.end
	var extent=r.size
	var dye=Case.PALETTE[hero]
	var offset=Vector2(5,8)
	p.draw_rect(Rect2(a+offset,extent),Color("#0d0a14bb"))
	match hero:
		0:
			# Silk-backed hanging paper with twin scroll rollers.
			var spine=Rect2(a-Vector2(8,2),extent+Vector2(16,4))
			p.draw_rect(spine,Color("#7b1b1c"))
			p.paper(r,3)
			for x in [a.x+6,b.x-24]:
				p.draw_rect(Rect2(x,a.y,18,extent.y),Color("#9e291d"))
				p.line(Vector2(x+4,a.y),Vector2(x+4,b.y),Color("#ecaa5e"),1.9)
				p.line(Vector2(x+13,a.y),Vector2(x+13,b.y),Color("#ecaa5e"),1.9)
				for i in floori(extent.y/42.0):p.diamond(Vector2(x+9,a.y+21+i*42),3.8,GOLD)
			for y in [a.y-4,b.y-7]:
				var rail=Rect2(a.x-15,y,extent.x+30,14)
				p.shade(rail,Color("#d78c4a"),Color("#66261b"))
				p.line(rail.position+Vector2(0,3),Vector2(rail.end.x,y+3),GOLD,2.0)
				for x in [a.x-16,b.x+16]:
					p.dot(Vector2(x,y+7),13,Color("#72361d"))
					p.dot(Vector2(x,y+5),9,GOLD)
			_paint(p,hero,"flutter",Rect2(b-Vector2(194,186),Vector2(164,164)),0,Color("#55172016"))
		1:
			# A watertight copper plate with rivets along the folded rim.
			p.draw_rect(r,Color("#693f2d"))
			Case.print_plate(p,"mat",hero,r.grow(-4))
			p.draw_rect(r.grow(-24),Color("#09212dec"))
			p.draw_rect(r.grow(-6),Color("#dea763"),false,4)
			p.draw_rect(r.grow(-14),Color("#583723"),false,2.1)
			p.draw_rect(r.grow(-24),Color("#f0c586"),false,2)
			for x in [a.x+15,b.x-15]:
				for i in 7:
					var c=Vector2(x,a.y+16+(extent.y-32)*i/6)
					p.dot(c,9,Color("#492d24"))
					p.dot(c,6.9,Color("#bf784a"))
					p.dot(c-Vector2(1.2,1.6),5,GOLD)
					p.line(c-Vector2(3,2),c+Vector2(3,2),Color("#5d3326"),1.8)
			Case.print_plate(p,"mark",hero,Rect2(b-Vector2(322,323),Vector2(286,286)),0,Color(Color.WHITE,.048))
		2:
			# Violet gauze edged in nacre, with five hanging beads on the hem.
			p.draw_rect(r,Color("#241333"))
			Case.print_plate(p,"mat",hero,r)
			p.draw_rect(r.grow(-11),Color("#d6b6e4"),false,1.8)
			p.draw_rect(r.grow(-17),Color("#9971be99"),false,1.7)
			p.draw_rect(r.grow(-19),Color("#170e2bc1"))
			p.shade(Rect2(a+Vector2(24,23),Vector2(extent.x-48,99)),Color("#85519a5e"),Color("#301b4950"))
			Case.print_plate(p,"side",hero,Rect2(b-Vector2(239,315),Vector2(219,294)),0,Color(Color.WHITE,.27),true)
			for x in [a.x+18,b.x-18]:
				for j in 4:
					var y=a.y+39+j*18
					p.dot(Vector2(x,y),7-j,Color("#e4c4ff"))
					p.dot(Vector2(x-1,y-2),2,Color.WHITE)
				p.diamond(Vector2(x,b.y-19),13,Color("#cda7ee"))
				p.diamond(Vector2(x,b.y-19),8,CREAM)
			for j in range(-2,3):
				var c=Vector2(r.get_center().x+j*22,b.y-13)
				p.dot(c,7-absf(j)*1.3,Color("#c8a2ff"))
				p.dot(c-Vector2(1,2),2.1,Color.WHITE)
		3:
			# The stallkeeper's tally book: ruled paper, stitches and a copper coin.
			p.draw_rect(Rect2(a+Vector2(-7,5),extent+Vector2(5,0)),Color("#963d15"))
			p.paper(r,5)
			p.draw_rect(r,Color("#ffab3f21"))
			for i in floori(extent.y/33):
				var y=a.y+28+i*33
				p.line(Vector2(a.x+11,y),Vector2(b.x-12,y),Color("#963c181a"),1.35)
			for x in [a.x+32,a.x+38,b.x-25]:
				p.line(Vector2(x,a.y+7),Vector2(x,b.y-7),Color("#ac33234c"),1.8)
			for i in floori(extent.y/37):
				var c=Vector2(a.x+9,a.y+27+i*37)
				p.dot(c,6.5,Color("#452616"))
				p.line(c-Vector2(13,0),c+Vector2(12,0),Color("#863211"),5.7)
				p.line(c-Vector2(14,1),c+Vector2(11,1),Color("#ffcb65"),2.3)
			for x in [a.x+6,b.x-102]:
				Case.print_plate(p,"mark",hero,Rect2(x,b.y-99,90,90),0,Color(Color.WHITE,.20))
			Case.print_plate(p,"rail",hero,Rect2(a-Vector2(0,11),Vector2(extent.x,22)))

static func _button(p,r:Rect2,hero:int,text:String,action:String,arg:int=-1,enabled:bool=true,bold:bool=false,fs:float=30.0)->void:
	var active=enabled and p.hover(r)
	var style=1 if bold!=active else 0
	if not enabled:style=3
	var tint=Color.WHITE if enabled else Color("#afafb9")
	var front=r
	if active:front.position.y-=2
	Case.print_plate(p,"control",hero,front,style,tint)
	var ink=Color("#45271f") if style==1 else (CREAM if enabled else Color("#d4c8b4"))
	var left=r.size.x*.202
	p.brush(front.grow_individual(-left,-2,-left,-6),text,fs,ink)
	p.hit(r,action,arg,enabled)

static func _selector(p,hero:int,r:Rect2,index:int)->void:
	var focus=index==hero
	var lift=8 if focus or p.hover(r) else 0
	var tone=GOLD if focus or lift>0 else p.MUTED
	var size=127 if focus else 113
	var center=r.get_center()-Vector2(0,14+lift)
	var rect=Rect2(center-Vector2.ONE*size*.5,Vector2.ONE*size)
	var shade=Color.WHITE if focus or lift>0 else Color("#c2c9d9")
	_paint(p,index,"portrait",rect,0,shade)
	p.hero_art(rect.grow(-13),index)
	var best=p.level_wins(index)
	if best>0:
		var badge=center+Vector2(size*.41,-size*.35)
		p.dot(badge,21,NAVY)
		p.dot(badge,19,GOLD)
		p.dot(badge,16.5,DYE)
		p.txt(Rect2(badge-Vector2(15,16),Vector2(30,32)),str(best),24,CREAM)
	var text=p.book.hero(index).name
	p.brush(Rect2(r.position.x,r.end.y-45,r.size.x,43),text,33 if focus else 29,tone)
	if focus:
		for side in [-1,1]:
			var at=r.get_center()+Vector2(side*57,63)
			p.diamond(at,5.5,tone)
	p.hit(r,"crew",index)

static func _profile(p,r:Rect2,hero:int):
	_surface(p,r,hero)
	var face=p.book.hero(hero)
	var skill=p.book.art(hero)
	var tall=p.portrait
	var ink=INKS[hero]
	var head=TITLES[hero]
	var x=r.position.x+56
	var y=r.position.y+26
	var w=r.size.x-112
	p.brush(Rect2(x,y,w*.53,88),face.name,75,head,0)
	var life="生命 "+str(face.hp)
	p.txt(Rect2(x+w*.48,y+4,w*.33,83),life,30 if tall else 27,ink,2,true)
	Case.print_plate(p,"mark",hero,Rect2(x+w-84,y,84,84))
	_rule(p,Rect2(x,y+92,w,8),hero)
	_copy(p,Rect2(x,y+104,w,104),face.lore,27 if tall else 24,ink)
	for j in 2:
		var top=y+211+j*114
		# The case badge and the smaller technique stamps belong to this courier.
		p.diamond(Vector2(x+9,top+19),8,head)
		p.diamond(Vector2(x+9,top+19),4,CREAM if hero in [0,3] else NAVY)
		var tag="天赋    "+PASSIVES[hero] if j==0 else "战技    "+skill.name
		p.brush(Rect2(x+24,top-2,w-24,45),tag,33 if tall else 32,head,0)
		_copy(p,Rect2(x,top+41,w,65),face.passive if j==0 else skill.text,26 if tall else 24,ink)
	var info=Rect2(x,y+445,w,59)
	var over=p.hover(info)
	_rule(p,Rect2(x,y+440,w,5),hero)
	p.icon_mail(Vector2(x+25,info.get_center().y+1),38,head)
	p.txt(Rect2(x+62,info.position.y,w-112,info.size.y),"查看初始牌和进阶",27 if tall else 24,ink if over else head,0,true)
	var end=Vector2(info.end.x-(14 if over else 21),info.get_center().y)
	p.line(end-Vector2(49,0),end,head,2.4)
	p.line(end-Vector2(10,7),end,head,2.4)
	p.line(end-Vector2(10,-7),end,head,2.4)
	p.hit(info,"introduction")

static func _copy(p,r:Rect2,text:String,fs:int,ink:Color):
	# Prefer complete short sentences and avoid isolating the unit of a
	# damage value on a line by itself. Extremely long choices use Canvas.
	var width=p._width(text,fs)
	if width<=r.size.x*1.082:
		p.txt(r,text,fs,ink,0)
		return
	var boundaries=[]
	for i in range(1,text.length()-1):
		if text[i] in "，。！？":boundaries.append(i+1)
	var balanced=text
	var best=INF
	for a in boundaries:
		for b in [a]+boundaries:
			if b<a:continue
			var three=a!=b
			if three and r.size.y<fs*3.34:continue
			var front=text.substr(0,a)
			var tail=text.substr(b)
			var middle=text.substr(a,b-a)
			var w1=p._width(front,fs)
			var w2=p._width(tail,fs)
			var w3=p._width(middle,fs) if three else w2
			var widest=maxf(w1,maxf(w2,w3))
			if widest>r.size.x:continue
			var penalty=widest-minf(w1,minf(w2,w3))+(fs*5 if three else 0)
			if not front.ends_with("。"):penalty+=fs*.5
			if penalty<best:
				best=penalty
				balanced=front+"\n"+(middle+"\n" if three else "")+tail
	p.wrap(r,balanced,fs,ink)

# The number stays visible on the lock. A red wax impression records a crossing.
static func _ticket(hero:int,state:int)->String:
	var selected=state in [1,3]
	var cleared=state in [2,3]
	var locked=state>=4
	var rim="#ffd78e" if selected or state==5 else ("#938878" if locked else Case.PALETTE[hero][3])
	var fill="lake" if selected else ("idle" if locked else "cloth")
	var ticket="""
	<path d="M5 25L21 9H195L211 25V92L195 108H21L5 92Z" fill="#100d17" stroke="#100d17" stroke-width="5"/>
	<path d="M5 22L21 6H195L211 22V88L195 104H21L5 88Z" fill="url(#%s)" stroke="%s" stroke-width="%s"/>
	<path d="M14 27L27 15H189L202 27M14 83L27 95H189L202 83" fill="none" stroke="%s" opacity=".66" stroke-width="2"/>
	"""%[fill,rim,5 if selected else 2.6,rim]
	if locked:
		ticket+="""
		<path d="M35 46V38C35 18 63 18 63 38V46" fill="none" stroke="#c5bba8" stroke-width="6"/>
		<path d="M25 45L30 41H68L73 45V80L68 84H30L25 80Z" fill="#141827" stroke="#d4c5ad" stroke-width="3"/>
		"""
	elif cleared:
		ticket+="""
		<path d="M17 51Q16 26 40 23Q65 16 77 37Q90 56 75 77Q61 94 38 87Q13 81 17 51Z" stroke="#ffc992" stroke-width="3" fill="url(#wax)"/>
		<circle cx="49" cy="55" r="26" fill="none" stroke="#f59e69" stroke-width="1.7"/>
		<path d="M60 77L69 85 86 64" stroke="#4f1f13" stroke-width="10" fill="none"/>
		<path d="M60 76L69 84 86 63" stroke="#ffedb2" stroke-width="6" fill="none"/>
		"""
	else:
		ticket+='<circle cx="49" cy="55" r="27" stroke="url(#brass)" stroke-width="4" fill="#181822"/>'
	if selected:
		ticket+='<path d="M91 101L108 90 125 101 108 113Z" fill="url(#honey)" stroke="#63331d" stroke-width="2"/>'
	return ticket

static func _trial_tabs(p,r:Rect2,hero:int,chosen:int,peek:int)->void:
	var tall=p.portrait
	var last=p.level_cap(hero)
	var passed=p.level_wins(hero)
	var stride=r.size.x/5.
	for level in range(1,6):
		var left=roundf((level-1)*stride)
		var spot=Rect2(r.position+Vector2(left,0),Vector2(roundf(level*stride)-left,r.size.y))
		var tab=spot.grow_individual(-2,0,-2,0)
		var active=(peek if peek>0 else chosen)==level
		var locked=level>last
		var hot=p.hover(spot) or active
		var state=(5 if hot else 4) if locked else (2 if level<=passed else 0)+int(active)
		if active or hot:tab.position.y-=4
		_paint(p,hero,"ticket",tab,state)
		var tint=GOLD if active or hot else (Color("#d3c9bd") if locked else CREAM)
		var mid=tab.position+tab.size*Vector2(49./216.,.534 if locked else .466)
		p.txt(Rect2(mid-Vector2(17,21),Vector2(34,42)),str(level),27 if tall else 23,tint,1,true)
		p.brush(Rect2(tab.position.x+tab.size.x*.39,tab.position.y-2,tab.size.x*.54,tab.size.y),p.LEVELS[level],37 if tall else 32,tint)
		p.hit(spot,"preview_level" if locked or peek>0 else "difficulty",level)

static func _trial_sheet(p,r:Rect2,hero:int,rank:int,sailing:bool=false)->void:
	_surface(p,r,hero)
	var tall=p.portrait
	var x=r.position.x+54
	var y=r.position.y+24
	var width=r.size.x-108
	var ink=INKS[hero]
	var head=TITLES[hero]
	var name=p.book.hero(hero).name
	var passed=p.level_wins(hero)
	var locked=rank>p.level_cap(hero)
	var old=sailing and p.v.d.get("old_course",false)
	var state="航行中" if sailing else ("待解锁" if locked else ("已通关" if rank<=passed else "可选"))
	p.brush(Rect2(x,y,width*.46,69),Trials.Words.TRIAL_HEADING,49 if tall else 46,head,0)
	var caption=p.LEVELS[0] if old else "%d   %s"%[rank,p.LEVELS[rank]]
	p.txt(Rect2(x+width*.46,y+6,width*.32,60),caption,37 if tall else 32,ink,1,true)
	p.txt(Rect2(x+width-140,y+6,140,60),state,31 if tall else 27,head,2,true)
	_rule(p,Rect2(x,y+74,width,5),hero)
	var rows=Trials.entries(rank,old,p.v.d.get("rules",6) if sailing else 7)
	var available=r.size.y-211.
	var step=minf(63.,available/rows.size())
	var top=y+92+(available-rows.size()*step)*.5
	var label_w=96. if tall else 82.
	for i in rows.size():
		var line=Rect2(x,top+i*step,width,step)
		p.txt(Rect2(line.position,Vector2(label_w-10,step)),rows[i][0],29 if tall else 25,head,0,true)
		p.txt(Rect2(x+label_w,line.position.y,width-label_w,step),rows[i][1],28 if tall else 24,ink,0)
	_rule(p,Rect2(x,r.end.y-84,width,5),hero)
	var note="用%s通关「%s」后可选。"%[name,p.LEVELS[maxi(0,rank-1)]] if locked else ""
	if old:note="这趟回港后，通关簿仍照旧。"
	elif sailing:note=name+"此行的海况已定。"
	elif not locked:
		if passed==5:note=name+"已走过五种海况。"
		elif rank<=passed:note=name+"已过「"+p.LEVELS[rank]+"」。"
		elif rank==5:note=name+"已可启程。"
		else:note="用%s通关「%s」，下趟可选「%s」。"%[name,p.LEVELS[rank],p.LEVELS[rank+1]]
	p.txt(Rect2(x,r.end.y-78,width,55),note,28 if tall else 24,SMALL[hero],0)

static func at_sea(p)->void:
	var size=Vector2(820,668) if p.portrait else Vector2(860,616)
	var sheet_rect=Rect2((Vector2(p.w,p.h)-size)*.5-Vector2(0,55),size)
	_trial_sheet(p,sheet_rect,p.crew,p.difficulty,true)
	_button(p,Rect2(p.w*.5-173,sheet_rect.end.y+23,346,82),p.crew,"返回","back",-1,true,false,36)

static func _trial_footer(p,r:Rect2,hero:int,rank:int,peek:int)->void:
	var tall=p.portrait
	var action_width=291 if tall else 267
	var info=Rect2(r.position,Vector2(r.size.x-action_width-16,r.size.y))
	var button=Rect2(r.end-Vector2(action_width,r.size.y),Vector2(action_width,r.size.y))
	var inspected=peek>0
	var label="已选  "+p.LEVELS[rank]
	p.txt(Rect2(info.position,Vector2(info.size.x*.43,info.size.y)),label,30 if tall else 25,GOLD,0,true)
	if inspected:
		_button(p,button,hero,"返回人物","preview_level",0,true,false,36)
	else:
		var tab=Rect2(info.position+Vector2(info.size.x*.43,5),Vector2(info.size.x*.57,info.size.y-10))
		_button(p,tab,hero,Trials.Words.TRIAL_HEADING,"preview_level",rank,true,false,31 if tall else 27)
		_button(p,button,hero,"接下差事","start",-1,rank<=p.level_cap(hero),true,39)

static func crew(host,p):
	var tall=p.portrait
	var hero=int(p.crew)
	var area=Rect2(0,0,p.w,p.h)
	var ink=Color(Case.PALETTE[hero][0])
	p.scene_art(area,[1,0,4,3][hero])
	p.draw_rect(area,Color(DARK,.33))
	p.shade(area,Color(ink,.48),Color(DARK,.84))
	p.shade(Rect2(0,0,p.w,132),Color(DARK,.83),Color(DARK,0))
	p.shade(Rect2(0,p.h-271,p.w,271),Color(ink,0),Color(ink,.84))
	p.sparks(area,.65)
	var pt=Vector2(448,373) if tall else Vector2(462,389)
	host._identity(p,pt,250 if tall else 286,hero)
	_button(p,Rect2(36,26,146,66),hero,"返回","back",-1,true,false,30)
	_button(p,Rect2(p.w-182,26,146,66),hero,"设置","options",-1,true,false,30)
	p.brush(Rect2(184,23,p.w-368,63),"今夜，谁去送信？",51,CREAM)
	var base_y=684 if tall else 762
	var dx=190 if tall else 181
	for i in 4:
		var center=Vector2(pt.x+(i-1.5)*dx,base_y)
		var cell=Rect2(center-Vector2(78,67),Vector2(156,171))
		_selector(p,hero,cell,i)
	var current=clampi(int(p.difficulty),1,5)
	var peek=int(p.preview_level)
	var sheet_rect=Rect2(41,811,818,550) if tall else Rect2(825,134,694,548)
	if peek in range(1,6):
		_trial_sheet(p,sheet_rect,hero,peek)
	else:
		_profile(p,sheet_rect,hero)
	var tabs=Rect2(39,1380,822,94) if tall else Rect2(820,705,704,77)
	var footer=Rect2(44,1489,812,90) if tall else Rect2(825,792,694,87)
	_trial_tabs(p,tabs,hero,current,peek)
	_trial_footer(p,footer,hero,current,peek)

static func _abilities(p,outer:Rect2,hero:int,x:float,divider:float,width:float):
	var info=p.fight.ability_info()
	var ready=info.options.any(func(o):return o.enabled)
	var tall=p.portrait
	var head=TITLES[hero]
	var ink=INKS[hero]
	p.txt(Rect2(x,divider+15,width,48),info.summary,35 if tall else 31,head,0,true)
	_copy(p,Rect2(x,divider+76,width,151 if tall else 85),info.detail,30 if tall else 26,ink)
	var y=divider+(260 if tall else 182)
	for j in 3:
		var opt=info.options[j]
		var r=Rect2(x,y+j*205,width,180) if tall else Rect2(x+j*width/3.0,y,width/3.0-11,220)
		var tone=ink if opt.enabled else SMALL[hero]
		var size=92 if tall else 77
		var at=Vector2(r.position.x+(49 if tall else 42),r.get_center().y if tall else r.position.y+55)
		var label=Rect2(r.end.x-210,r.position.y+47,210,83) if tall else Rect2(r.position.x+29,r.position.y+133,r.size.x-58,77)
		var body=Rect2(r.position.x+112,r.position.y+4,r.size.x-332,170) if tall else Rect2(r.position.x+91,r.position.y-4,r.size.x-105,119)
		if j>0:
			if tall:_rule(p,Rect2(r.position.x,r.position.y-10,r.size.x,4),hero)
			else:
				var mark=r.position+Vector2(-5,6)
				p.draw_dashed_line(mark,mark+Vector2(0,202),Color(head,.48),1.4,6)
		_paint(p,hero,"skill",Rect2(at-Vector2.ONE*size*.5,Vector2.ONE*size),j,Color.WHITE if opt.enabled else Color("#a5a7ac"))
		_copy(p,body,opt.desc,27 if tall else 24,tone)
		_button(p,label,hero,opt.label,"art",j,opt.enabled,true,32)
	var hint="每轮一次，不费能量，不算出牌。" if ready else ("本轮已用过战技。" if p.fight.view().art_used else "还缺些火候，看看上面的条件。")
	p.txt(Rect2(x,outer.end.y-96,width,54),hint,26 if tall else 24,SMALL[hero])

static func _introduction(p,outer:Rect2,hero:int,x:float,divider:float,width:float):
	var tall=p.portrait
	var starter=p.book.starter(hero)
	var rw=width*.25
	var cw=232 if tall else 196
	var h=294 if tall else 278
	for i in 4:
		var id=p.book.ids(hero)[i]
		var xx=x+(i%2)*315+80 if tall else x+rw*i+(rw-cw)*.5
		var yy=divider+22+(floori(i/2.0)*309 if tall else 0)
		p.cards.paint(p,id,Rect2(xx,yy,cw,h))
		var at=Vector2(xx-25,yy+h*.54)
		p.txt(Rect2(at-Vector2(21,21),Vector2(42,42)),"×"+str(starter.count(id)),23,TITLES[hero],1,true)
	var top=divider+(662 if tall else 318)
	for tier in 2:
		var y=top+tier*(210 if tall else 91)
		if tier==1:_rule(p,Rect2(x,y-3,width,4),hero)
		for path in 2:
			var talent=p.book.talent(hero,tier+1,path)
			var left=x+path*width*.5+7
			var title=["领悟","觉醒"][tier]+"    "+talent.name
			p.brush(Rect2(left,y+3,width*.5-23,40 if not tall else 53),title,35 if tall else 30,TITLES[hero],0)
			_copy(p,Rect2(left,y+(56 if tall else 42),width*.5-23,119 if tall else 45),talent.text,28 if tall else 22,INKS[hero])
	p.txt(Rect2(x,outer.end.y-77,width,44),"第一章末选领悟，第二章末选觉醒，各带一项上船。",26 if tall else 22,SMALL[hero])

static func _exchange(p,outer:Rect2,hero:int,x:float,divider:float,width:float):
	var tall=p.portrait
	var opts=p.v.info().options
	var hint="选一张牌，随机换成同品质的另一张。保留升级状态，每章限一次。"
	p.wrap(Rect2(x,divider+12,width,110 if tall else 53),hint,29 if tall else 24,INKS[hero],1)
	var y=divider+(160 if tall else 83)
	var rw=width/3
	for i in mini(3,opts.size()):
		var r=Rect2(x+rw*i+9,y,rw-19,317 if tall else 275)
		var cw=minf(r.size.x,201)
		var cr=Rect2(r.get_center().x-cw*.5,y,cw,r.size.y)
		var active=p.scout_slot==i
		p.cards.paint(p,opts[i].card,cr,active,false,p.hover(cr))
		if active:
			var mark=Vector2(cr.get_center().x,cr.end.y+(33 if tall else 16))
			p.diamond(mark,10,TITLES[hero])
			p.diamond(mark,5,CREAM)
		p.hit(cr,"slot",i)
	var base=p.book.card(opts[p.scout_slot].card)
	var pool=p.v.scout_pool(p.scout_slot)
	var line_y=y+(398 if tall else 294)
	var text="将换掉「"+base.name+"」    /    "+p.RANKS[base.rank] if pool else "已没有同品质的牌可换"
	p.txt(Rect2(x,line_y,width,65),text,31,TITLES[hero],1,true)
	var send=Rect2(p.w*.5-200,line_y+(143 if tall else 70),400,74)
	_button(p,send,hero,"确认换牌","recruit",-1,not pool.is_empty(),true,36)
	if tall:
		var tray=Rect2(x+8,send.end.y+43,width-16,outer.end.y-send.end.y-103)
		_rule(p,tray,hero)
		var cy=tray.get_center().y
		Case.print_plate(p,"mark",hero,Rect2(tray.position.x+16,cy-58,117,117))
		var title=base.name+"   /   "+str(base.cost)+" 费   /   "+p.SUITS[base.suit]+"戳"
		p.txt(Rect2(tray.position.x+164,cy-67,tray.size.x-174,47),title,28,TITLES[hero],0,true)
		_copy(p,Rect2(tray.position.x+164,cy-13,tray.size.x-174,99),base.text,29,INKS[hero])

static func sheet(p,mode:String):
	var tall=p.portrait
	var hero=int(p.crew)
	var outer=Rect2(48,145,804,1310) if tall else Rect2(164,83,1272,734)
	if mode=="ability":outer=Rect2(48,218,804,1170) if tall else Rect2(168,130,1264,640)
	_surface(p,outer,hero)
	var x=outer.position.x+48
	var y=outer.position.y+32
	var width=outer.size.x-96
	var art=p.book.art(hero)
	var label={"introduction":"随身信笺","scout":"换一张牌","ability":art.name}.get(mode,"投递员须知")
	Case.print_plate(p,"mark",hero,Rect2(x-1,y,79,79))
	p.brush(Rect2(x+94,y,width-257,83),label,57,TITLES[hero],0)
	_button(p,Rect2(x+width-145,y+10,150,65),hero,"返回","back",-1,true,false,28)
	var divider=y+93
	_rule(p,Rect2(x,divider,width,4),hero)
	match mode:
		"ability":_abilities(p,outer,hero,x,divider,width)
		"introduction":_introduction(p,outer,hero,x,divider,width)
		"scout":_exchange(p,outer,hero,x,divider,width)
