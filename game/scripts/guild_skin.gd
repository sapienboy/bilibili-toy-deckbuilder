extends RefCounted
## Each courier carries a different writing case. One set of plates supplies the
## battle table and the matching deck binder. Geometry lives in virtual units.
const PALETTE=[
	["#2c101d","#712027","#bd3a28","#ffd290","#ff8b61"],
	["#061b22","#12414a","#24746b","#edbd74","#7ae1cb"],
	["#150f2a","#392754","#684297","#eecefa","#d29cff"],
	["#321819","#743315","#ab571c","#ffdb85","#ffc253"]
]
const COMMON="""
<defs>
<linearGradient id="brass" x2=".14" y2="1">
 <stop stop-color="#fff4c1"/><stop offset=".17" stop-color="#db9845"/><stop offset=".38" stop-color="#794324"/>
 <stop offset=".56" stop-color="#f8d490"/><stop offset=".77" stop-color="#b36b37"/><stop offset=".92" stop-color="#ffe9a6"/><stop offset="1" stop-color="#895022"/>
</linearGradient>
<linearGradient id="pearl" x2=".19" y2="1">
 <stop stop-color="#fff8fa"/><stop offset=".32" stop-color="#ffdbf8"/><stop offset=".66" stop-color="#b182e2"/><stop offset="1" stop-color="#624c97"/>
</linearGradient>
<linearGradient id="honey" x2="0" y2="1">
 <stop stop-color="#d99146"/><stop offset=".18" stop-color="#ffde9c"/><stop offset=".45" stop-color="#fff0bd"/><stop offset=".8" stop-color="#f4b966"/><stop offset="1" stop-color="#a85929"/>
</linearGradient>
<linearGradient id="wax" x2=".13" y2="1">
 <stop stop-color="#ff9255"/><stop offset=".3" stop-color="#d64125"/><stop offset=".7" stop-color="#8b1b21"/><stop offset="1" stop-color="#501420"/>
</linearGradient>
<linearGradient id="iron" x2="1" y2=".1">
 <stop stop-color="#583d2e"/><stop offset=".2" stop-color="#b58d59"/><stop offset=".51" stop-color="#eed09b"/><stop offset=".74" stop-color="#774731"/><stop offset="1" stop-color="#c79058"/>
</linearGradient>
<linearGradient id="idle" x2=".2" y2="1">
 <stop stop-color="#544552"/><stop offset=".31" stop-color="#2f2c39"/><stop offset="1" stop-color="#111421"/>
</linearGradient>
</defs>
"""
static var _plates={}

static func _paints(hero:int)->String:
	var dye=PALETTE[hero]
	return COMMON+"""
	<defs>
	<linearGradient id="cloth" x2=".06" y2="1">
	 <stop stop-color="%s"/><stop offset=".22" stop-color="%s"/><stop offset=".56" stop-color="%s"/><stop offset="1" stop-color="%s"/>
	</linearGradient>
	<linearGradient id="lake" x2=".05" y2="1">
	 <stop stop-color="%s"/><stop offset=".28" stop-color="%s"/><stop offset=".6" stop-color="%s"/><stop offset="1" stop-color="%s"/>
	</linearGradient>
	<radialGradient id="wash">
	 <stop stop-color="%s" stop-opacity=".92"/><stop offset=".51" stop-color="%s" stop-opacity=".6"/><stop offset="1" stop-color="%s" stop-opacity="0"/>
	</radialGradient>
	</defs>
	"""%[dye[1],dye[0],dye[1],dye[0],dye[2],dye[1],dye[1],dye[0],dye[2],dye[1],dye[0]]

# 只取名签中段的实物纹理做底。名签两端的主图留在牌上，桌案不反复贴图标。
static func cloth(p,r:Rect2,h:int,shade:Color,uv:Rect2=Rect2(.24,.11,.47,.78)):
	if r.size.x<1. or r.size.y<1.:return
	var image=p._tex("titlecloth")
	if image==null:return
	var box=image.get_size()*Vector2(1.,.25)
	p.draw_texture_rect_region(image,r,Rect2((uv.position+Vector2(0,h))*box,uv.size*box),shade,false,true)

static func _face(p,r:Rect2,h:int,border:PackedVector2Array,shade:Color,uv:Rect2):
	var points=PackedVector2Array()
	var coords=PackedVector2Array()
	for v in border:
		points.append(r.position+r.size*v)
		coords.append((uv.position+v*uv.size+Vector2(0,h))*Vector2(1.,.25))
	p.draw_colored_polygon(points,shade,coords,p._tex("titlecloth"))

# 同一块漆底，按使用位置裁成不同形制，给正文和徽记都留足空位。
static func ticket(p,r:Rect2,hero:int,lit:bool=false,plain:bool=false):
	var rim=Color(PALETTE[hero][3])
	var inner=Color(PALETTE[hero][4])
	var rise=[.045,.079,.11,.057][hero]
	var a=r.position
	var b=r.end
	var pts=PackedVector2Array([Vector2(rise,.01),Vector2(1.-rise,.01),Vector2(1.,.18),Vector2(.98,.5),Vector2(1.,.82),Vector2(1.-rise,.99),Vector2(rise,.99),Vector2(0,.82),Vector2(.02,.5),Vector2(0,.18)])
	var cut=PackedVector2Array()
	for u in pts:cut.append(a+u*r.size)
	p.draw_colored_polygon(Transform2D(0.,Vector2(0.,3.))*cut,Color("100b17b5"))
	p.draw_colored_polygon(cut,Color("150f1d"))
	var opacity=.27 if plain else (.8 if lit else .54)
	_face(p,r,hero,pts,Color(1.,1.,1.,opacity),Rect2(.196,.04,.56,.90))
	cut.append(cut[0])
	p.draw_polyline(cut,Color(rim,.91 if lit else .54),1.55,true)
	for j in [0,1]:
		var start=a.x+r.size.x*rise
		var end=b.x-r.size.x*rise
		var y=lerpf(a.y+4.,b.y-4.,j)
		p.line(Vector2(start,y),Vector2(end,y),Color(rim,.42 if lit else .22),1.05)
		for x in [start,end]:p.diamond(Vector2(x,y),2.1,Color(inner,.8))

static func _overlay(p,kind:String,h:int,r:Rect2,state:int):
	if kind=="control" and state in [0,2,4]:
		var narrow=h==2
		var band=r.grow_individual(-r.size.x*.125,-r.size.y*(.28 if narrow else .21),-r.size.x*.128,-r.size.y*(.31 if narrow else .23))
		var pts=PackedVector2Array([Vector2(0,.5),Vector2(.09,.05),Vector2(.48,0.),Vector2(.91,.05),Vector2(1.,.5),Vector2(.91,.95),Vector2(.48,1.),Vector2(.09,.95)])
		_face(p,band,h,pts,Color(1.,1.,1.,.52),Rect2(.245,.13,.46,.68))
	elif kind=="gauge":
		var front=r.grow_individual(-r.size.x*.16,-r.size.y*.163,-r.size.x*.162,-r.size.y*.544)
		var pts=PackedVector2Array([Vector2(0.,.05),Vector2(.99,0.),Vector2(.95,.5),Vector2(1.,1.),Vector2(0.,.96)])
		_face(p,front,h,pts,Color(.95,.93,.9,.8),Rect2(.202,.07,.562,.76))
		var start=front.position+Vector2(6.,0.)
		var end=start+Vector2(front.size.x-24.,0.)
		p.line(start,end,Color(PALETTE[h][3],.38),1.03)

static func print_plate(p,kind:String,hero:int,r:Rect2,state:int=0,shade:Color=Color.WHITE,mirror:bool=false)->void:
	var key=kind+str(hero)+"/"+str(state)
	if not _plates.has(key):
		var size=Vector2i(144,144)
		var body=""
		match kind:
			"mat":
				size=Vector2i(1024,436)
				body=_fabric(hero)
			"side":
				size=Vector2i(232,328)
				body=_sides(hero)
			"rail":
				size=Vector2i(824,38)
				body=_rail(hero)
			"control":
				size=Vector2i(320,112)
				body=_control(hero,state)
			"gauge":
				size=Vector2i(450,112)
				body=_gauge(hero)
			"dial":body=_dial(hero)
			"mark":body=_badge(hero)
			"sky":
				size=Vector2i(300,300)
				body=_sky(hero)
			_:return
		var markup='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" stroke-linecap="round" stroke-linejoin="round">'%[size.x,size.y]
		var img=Image.new()
		if img.load_svg_from_string(markup+_paints(hero)+body+'</svg>')!=OK:
			push_error("Failed to draw case "+key)
			return
		img.fix_alpha_edges()
		img.generate_mipmaps()
		_plates[key]=ImageTexture.create_from_image(img)
	if mirror:r.size.x=-r.size.x
	p.draw_texture_rect(_plates[key],r,false,shade)
	if not mirror and shade.a>.88:_overlay(p,kind,hero,r,state)

static func _table(p,r:Rect2,hero:int)->void:
	# A continuous shadow connects the real fighting surface and the tabletop.
	# Reserve the bright brass fittings for controls the player can use.
	var dye=PALETTE[hero]
	var deep=Color("081322").lerp(Color(dye[0]),.57)
	var rim=Color(dye[3])
	var start=r.position.y
	var wing=145. if p.portrait else 172.
	var margin=preload("res://scripts/foundation.gd").gutter(p)
	var top=Rect2(-margin,start-39,r.size.x+margin*2.,39)
	p.shade(top,Color(deep,0.),deep)
	p.draw_rect(r.grow_individual(margin,0,margin,0),deep)
	print_plate(p,"mat",hero,r.grow_individual(margin,0,margin,0),0,Color(Color.WHITE,.31))
	var panel=r.grow_individual(margin,0,margin,0)
	cloth(p,panel,hero,Color(.89,.84,.9,.39),Rect2(.168,.07,.632,.86))
	p.shade(panel,Color(deep,.59),Color(deep,.35))
	var strip=Rect2(panel.position,panel.size*Vector2(1.,0)+Vector2(0,46))
	cloth(p,strip,hero,Color(.88,.77,.73,.72),Rect2(.208,.115,.533,.73))
	p.shade(strip,Color(deep,.3),Color(deep,.8))
	for offset in [0.,43.]:
		var a=strip.position+Vector2(0,offset)
		p.line(a,a+Vector2(strip.size.x,0.),Color(rim,.6 if offset==0 else .28),1.35)
	# The centre stays quiet for temporary card tips. Marks on the wings stay outside the hand.
	for x in [15.,216.,r.end.x-216.,r.end.x-15.]:
		p.diamond(Vector2(x,start+43.),3.,Color(rim,.82))
	for x in [216.,r.end.x-216.]:
		var start_pin=Vector2(x,start+55.)
		var stop_pin=Vector2(x,r.end.y-13.)
		p.line(start_pin,stop_pin,Color(rim,.32),1.25)
		p.diamond(start_pin,3.,Color(rim,.58))
		p.diamond(stop_pin,3.,Color(rim,.58))
	for side in [-1,1]:
		var x=r.end.x-wing if side>0 else 0.
		var rect=Rect2(x,r.end.y-wing*1.42,wing,wing*1.42)
		print_plate(p,"side",hero,rect,0,Color(Color.WHITE,.115),side>0)
		var line_width=191. if not p.portrait else 274.
		var a=Vector2(14. if side<0 else r.end.x-14.,start+1)
		var axis=Vector2(-side,0)
		p.line(a,a+axis*line_width,Color(rim,.48),1.14)
		p.diamond(a+axis*(line_width+3),2.7,Color(rim,.66))
	if not p.portrait:
		for x in [216.,r.end.x-216.]:
			p.shade(Rect2(x,start+28,1.25,r.size.y-47),Color(rim,.26),Color(rim,.04))
	else:
		p.shade(Rect2(0,r.end.y-135,r.size.x,135),Color(deep,.14),Color(deep,.83))
		p.line(Vector2(31,start+94),Vector2(r.end.x-31,start+94),Color(rim,.32),1.)

static func desk(p,r:Rect2,hero:int,bound:bool=false)->void:
	if not bound:
		_table(p,r,hero)
		return
	# Horizontal rail and spine stay at their natural aspect in both layouts.
	var dye=PALETTE[hero]
	var c=Color(dye[3])
	var width=r.size.x
	var height=r.size.y
	var extent=clampf(width*.19,162,274) if not bound else clampf(width*.15,94,190)
	if not bound and not p.portrait:extent=minf(extent,height*.567)
	var strip=25 if not bound else 30
	var rail=Rect2(r.position-Vector2(0,strip*.47),Vector2(width,strip))
	print_plate(p,"mat",hero,r)
	cloth(p,r,hero,Color(.73,.69,.73,.32))
	for right in [false,true]:
		var x=r.end.x-extent if right else r.position.x
		var y=r.end.y-extent*1.41
		if p.portrait and not bound:y-=89
		print_plate(p,"side",hero,Rect2(x,y,extent,extent*1.41),0,Color(Color.WHITE,.52 if bound else .49),right)
		if bound and height>900:
			print_plate(p,"side",hero,Rect2(x,r.position.y+68,extent,extent*1.41),0,Color(Color.WHITE,.45),right)
	if bound:
		rail.position.y=r.position.y
		p.draw_rect(r.grow(-8),Color(c,.84),false,2.2)
		p.draw_rect(r.grow(-14),Color(c,.32),false,1.5)
		var rect=Rect2(r.position+Vector2(16,18),Vector2(20,height-36))
		p.shade(rect,Color(dye[0],.7),Color(dye[1],.23),true)
		p.line(rect.position+Vector2(16,0),rect.end-Vector2(4,0),Color(c,.64),1.3)
		var y=rect.position.y+48
		while y<rect.end.y:
			var at=Vector2(rect.position.x+3,y)
			if hero==0:
				p.line(at-Vector2(10,-8),at+Vector2(9,-5),c,2.5)
				p.line(at-Vector2(10,5),at+Vector2(9,8),c,2.5)
			elif hero==1:
				p.dot(at,7.5,Color(dye[0]))
				p.draw_arc(at,7,0,TAU,15,c,2.2,true)
				p.line(at-Vector2(3,1),at+Vector2(3,1),c,1.6)
			elif hero==2:
				p.dot(at,6,c)
				p.dot(at-Vector2(2,2),2.7,Color.WHITE)
				p.diamond(at-Vector2(0,14),3,c)
			else:
				p.line(at-Vector2(10,0),at+Vector2(11,0),Color("#572318"),8)
				p.line(at-Vector2(10,1),at+Vector2(11,1),c,3)
			y+=55 if hero==3 else 73
		var badge=Rect2(r.position+Vector2(51,25),Vector2(78,78))
		print_plate(p,"mark",hero,badge)
		p.line(Vector2(r.position.x+145,r.position.y+95),Vector2(r.end.x-143,r.position.y+95),Color(c,.54),1.45)
		var bottom=rail
		bottom.position.y=r.end.y-strip
		print_plate(p,"rail",hero,bottom)
	else:
		p.line(Vector2(r.position.x+4,r.end.y-2),r.end-Vector2(4,2),Color(c,.63),2)
		var edge=142 if p.portrait else 99
		var band=Rect2(r.position.x,r.end.y-edge,width,edge)
		p.shade(band,Color(dye[0],0),Color(dye[0],.91))
	print_plate(p,"rail",hero,rail)

static func _fabric(hero:int)->String:
	var s='<path d="M0 0H1024V436H0Z" fill="url(#cloth)"/>'
	var base=PALETTE[hero]
	match hero:
		0:
			# Scarlet lacquer rubbed with long strokes and two cut corners.
			s+="""
			<path d="M0 329L388 43 247 188 591 0H1024L758 150 931 98 418 436H0Z" fill="#f74828" opacity=".13"/>
			<path d="M512 436Q363 336 101 368T-62 296M-81 320Q193 476 361 312T785 189 1166 41" fill="none" stroke="#f27a3d" stroke-width="28" opacity=".11"/>
			<path d="M0 18L159 32 251 21 373 26 413 12 705 16 769 32 899 25 1024 42V0H0Z" fill="#e04722" opacity=".20"/>
			<path d="M0 0H1024V436H0Z" fill="#270c13" opacity=".24"/>
			"""
			for j in 44:
				s+='<path d="M%d 453l341 -219 114 -56 314 -216" fill="none" stroke="#ffbc6a" opacity=".077" stroke-width="%d"/>'%[(j*313)%1397-481,(j%3)+1]
		1:
			# Teak planks below the salt-stained bronze of the engine room.
			for j in 11:
				var x=j*98
				s+='<path d="M%d 0V436" stroke="#071a23" stroke-width="6"/><path d="M%d 0V436" stroke="#7cd1b9" opacity=".26" stroke-width="1.7"/>'%[x,x+4]
				for n in 3:
					s+='<path d="M%d 0q-11 63 4 119t-2 102 0 164t4 55" stroke="#70cdc4" opacity=".095" fill="none" stroke-width="2"/>'%(x+n*28+19)
			s+="""
			<path d="M0 0H1024V75H0Z" fill="#071820" opacity=".47"/>
			<path d="M0 78H1024M0 428H1024" stroke="#d19868" opacity=".36" stroke-width="3"/>
			<ellipse cx="540" cy="318" rx="574" ry="247" fill="url(#wash)" opacity=".62"/>
			"""
		2:
			s+="""
			<ellipse cx="47" cy="394" rx="382" ry="289" fill="url(#wash)"/>
			<ellipse cx="962" cy="413" rx="432" ry="296" fill="url(#wash)"/>
			<path d="M0 98Q183 31 353 73T724 91Q921 106 1024 53V0H0Z" fill="#9b54d2" opacity=".17"/>
			<path d="M-50 391Q119 317 285 348T541 374 762 362 1101 292" stroke="#edbaff" stroke-width="2.2" opacity=".26" fill="none"/>
			<path d="M-30 410Q118 324 262 362T587 390 843 371 1081 337" stroke="#af7be6" stroke-width="17" opacity=".13" fill="none"/>
			"""
			for j in 111:
				var x=(j*331+71)%1024
				var y=(j*163+102)%436
				s+='<circle cx="%d" cy="%d" r="%.1f" fill="#eadbff" opacity=".39"/>'%[x,y,.65+.42*(j%4)]
		3:
			# A market ledger with red rulings and torn account slips.
			s+="""
			<path d="M0 0H1024V436H0Z" fill="#422315" opacity=".38"/>
			<path d="M0 0H1024V74L856 65 803 76H0Z" fill="#6f2f16"/>
			<path d="M19 23H1009V415H19Z" fill="none" stroke="#f0aa4f" opacity=".49" stroke-width="2.5" stroke-dasharray="10 7"/>
			"""
			for j in 14:
				s+='<path d="M0 %dH1024" stroke="#f6a75a" opacity=".14" stroke-width="1.5"/>'%(83+j*25)
			for x in [42,84,142,194,837,887,945,986]:
				s+='<path d="M%d 22V436" stroke="#ffc676" opacity=".17" stroke-width="2.5"/>'%x
			for j in 16:
				s+='<path d="M%d 79v343" stroke="#ec5e24" opacity=".08" stroke-width="3"/>'%(120+j*56)
	for j in 34:
		var y=j*359%430
		s+='<path d="M%d %dl%d 1" stroke="%s" stroke-width="1.4" opacity=".073"/>'%[(j*117)%878,y,42+(j*57)%164,base[3]]
	return s

static func _feather()->String:
	return """
	<path d="M9 144Q29 98 84 60L111 47 101 45Q127 22 181 9Q162 41 147 48L160 47 127 74 114 73 122 79 94 99 80 98 83 105Q43 120 9 144Z" fill="url(#honey)" stroke="#733324" stroke-width="3"/>
	<path d="M14 135Q95 58 166 20Q137 59 40 119L17 137" fill="#a94725"/>
	<path d="M71 89L108 55M95 78L129 48M78 91L106 88M59 107L85 99M89 72L94 66" fill="none" stroke="#ffc575" stroke-width="2"/>
	<path d="M4 151Q41 95 157 28" fill="none" stroke="#fff0bc" stroke-width="3"/>
	"""

static func _anchor()->String:
	return """
	<circle cx="72" cy="27" r="14" fill="none" stroke="#361920" stroke-width="11"/>
	<circle cx="72" cy="27" r="14" fill="none" stroke="url(#brass)" stroke-width="7"/>
	<path d="M66 41H78L82 115Q108 113 115 89L103 94 125 67 132 99 122 92Q116 123 84 132L72 140 60 132Q29 123 22 92L12 99 19 67 41 94 29 89Q36 113 62 115Z" fill="url(#brass)" stroke="#2e1a24" stroke-width="4"/>
	<path d="M39 48H106L110 59 102 65H42L34 58Z" fill="url(#honey)" stroke="#4a3123" stroke-width="3"/>
	<path d="M70 70L69 123M34 106Q51 123 66 119M120 85L126 76M41 52H103" stroke="#fff4c2" fill="none" stroke-width="3.2"/>
	"""

static func _jelly()->String:
	return """
	<path d="M20 69Q13 46 32 26Q48 7 73 8Q98 5 117 29Q135 52 124 69Q114 84 101 68Q88 87 73 69Q51 90 44 67Q22 84 20 69Z" fill="url(#pearl)" stroke="#522856" stroke-width="3"/>
	<path d="M27 61Q34 47 54 67Q66 49 83 65Q96 48 117 61C124 45 105 18 80 17Q39 10 27 61Z" fill="url(#lake)"/>
	<path d="M42 78Q25 95 51 128M56 79Q79 90 60 122M74 77Q59 91 82 131M95 76Q82 103 106 114M111 78Q129 98 112 123" stroke="url(#pearl)" fill="none" stroke-width="4.5"/>
	<path d="M71 14L76 32 92 38 77 43 71 58 64 43 50 38 64 32Z" fill="#fff7ff"/>
	<circle cx="51" cy="127" r="5" fill="#fce2ff"/><circle cx="82" cy="132" r="6" fill="#efdbff"/><circle cx="113" cy="122" r="4" fill="#fff"/>
	"""

static func _paw()->String:
	return """
	<path d="M30 98C25 84 40 77 49 67Q57 49 71 54Q84 49 97 67C112 83 119 84 114 101Q103 124 83 115Q71 109 59 115C47 119 32 115 30 98Z" fill="url(#honey)" stroke="#8b3b24" stroke-width="4"/>
	<ellipse cx="26" cy="61" rx="12" ry="16" transform="rotate(-28 26 61)" fill="url(#honey)" stroke="#8b3b24" stroke-width="3"/>
	<ellipse cx="53" cy="37" rx="13" ry="19" transform="rotate(-12 53 37)" fill="url(#honey)" stroke="#8b3b24" stroke-width="3"/>
	<ellipse cx="92" cy="37" rx="13" ry="19" transform="rotate(12 92 37)" fill="url(#honey)" stroke="#8b3b24" stroke-width="3"/>
	<ellipse cx="118" cy="61" rx="12" ry="16" transform="rotate(28 118 61)" fill="url(#honey)" stroke="#8b3b24" stroke-width="3"/>
	<path d="M42 98Q57 79 73 80Q89 81 97 96" stroke="#fff3c0" stroke-width="3.8" fill="none"/>
	"""

static func _coin()->String:
	return """
	<circle cx="72" cy="72" r="67" fill="url(#brass)" stroke="#54261d" stroke-width="5"/>
	<circle cx="72" cy="72" r="55" fill="#844222" stroke="#ffc85f" stroke-width="4"/>
	<circle cx="72" cy="72" r="49" fill="url(#honey)" stroke="#b2662b" stroke-width="2"/>
	<path d="M45 45H99V99H45Z" fill="#d8903a" stroke="#853c22" stroke-width="4"/>
	<path d="M53 53H91V91H53Z" fill="#562115" stroke="#f8cd7a" stroke-width="3"/>
	<path d="M34 37Q61 8 106 28M91 112L117 87M102 105L112 94" stroke="#ffefaa" stroke-width="4" fill="none"/>
	<path d="M60 34H83M60 111H83M32 62V84M112 62V84" stroke="#773419" stroke-width="3"/>
	"""

static func _place(image:String,x:float,y:float,w:float,angle:float=0.0,size:float=144.0)->String:
	return '<g transform="translate(%.1f,%.1f) rotate(%.1f) scale(%.4f) translate(%.1f,%.1f)">'%[x,y,angle,w/size,-size*.5,-size*.5]+image+'</g>'

static func _rivet(x:float,y:float,size:float=8)->String:
	return '<g transform="translate(%.1f,%.1f) scale(%.3f)"><circle r="10" fill="#341a1c"/><circle r="8" fill="url(#brass)"/><path d="M-3 4L3 -4" stroke="#7b3922" stroke-width="2.5"/></g>'%[x,y,size/10.0]

static func _chain(count:int,angle:float=0)->String:
	var s='<g transform="rotate(%.2f)">'%angle
	for j in count:
		s+='<g transform="translate(0,%d)">'%(j*19)
		s+='<rect x="-9" y="0" width="18" height="27" rx="9" fill="#122832" stroke="#1c171b" stroke-width="9"/>'
		s+='<rect x="-9" y="0" width="18" height="27" rx="9" fill="none" stroke="url(#iron)" stroke-width="5"/>'
		if j!=0:
			s+='<path d="M0 -2V13" stroke="#221a1e" stroke-width="9"/><path d="M0 -2V13" stroke="url(#brass)" stroke-width="5"/>'
		s+='</g>'
	return s+'</g>'

static func _badge(hero:int)->String:
	var s=""
	match hero:
		0:
			s+="""
			<path d="M22 26Q25 10 44 16Q61 2 82 10Q110 3 116 27Q144 33 134 58Q148 73 129 92Q128 124 109 120Q100 138 84 133Q60 145 45 126Q19 130 20 110Q-1 104 10 81Q-1 54 13 52Q9 35 22 26Z" fill="url(#wax)" stroke="#4b1820" stroke-width="4"/>
			<circle cx="72" cy="72" r="52" fill="url(#wax)" stroke="#6c1b19" stroke-width="5"/>
			<circle cx="72" cy="72" r="45" fill="none" stroke="#ffd289" stroke-width="2.6"/>
			"""
			s+=_place(_feather(),72,79,93,-5,182)
		1:
			s+='<circle cx="72" cy="72" r="66" fill="url(#lake)" stroke="url(#brass)" stroke-width="9"/>'
			for j in 8:
				var tip=Vector2(72,72)+Vector2.from_angle(j*TAU/8)*63
				s+=_rivet(tip.x,tip.y,6.8)
			s+=_place(_anchor(),72,72,109)
		2:
			s+="""
			<path d="M113 12Q52 35 70 82Q88 120 133 90A63 63 0 1 1 113 12Z" fill="url(#pearl)" stroke="#a768b0" stroke-width="2"/>
			<circle cx="76" cy="69" r="51" fill="#361c48" opacity=".83"/>
			"""
			s+=_place(_jelly(),76,72,97)
		3:
			s+=_coin()
			s+='<circle cx="72" cy="72" r="48" fill="#7a301b" stroke="url(#brass)" stroke-width="3"/>'
			s+=_place(_paw(),72,74,96,-13)
	return s

static func _rail(hero:int)->String:
	var s=""
	match hero:
		0:
			s+="""
			<path d="M0 8L280 19 342 9 492 16 568 9 824 7V27L664 23 572 30 371 23 225 29 127 23 0 30Z" fill="url(#wax)" stroke="#491522" stroke-width="2"/>
			<path d="M0 10L275 19 340 14 534 22 595 12 824 10M0 27L106 20 179 24M575 28L739 20" fill="none" stroke="url(#brass)" stroke-width="2.7"/>
			"""
			for i in [0,28,137,165,601,629,727,756]:
				s+='<path d="M%d 16l41 -9 -14 8 25 2 -56 4Z" fill="#ffedac" opacity=".86"/>'%i
		1:
			s+='<path d="M0 10H824V29H0Z" fill="url(#brass)" stroke="#321b1b" stroke-width="3"/><path d="M0 14H824V23H0Z" fill="#285151"/>'
			for j in 23:s+=_rivet(8+j*37,18,7)
		2:
			s+="""
			<path d="M0 25Q79 7 138 19T273 15Q333 6 412 24Q490 6 549 15T686 19Q766 7 824 25V37Q761 16 686 29T569 24Q503 15 412 35Q338 13 250 24T140 29Q79 13 0 37Z" fill="url(#lake)"/>
			<path d="M0 25Q79 7 138 19T273 15Q333 6 412 24Q490 6 549 15T686 19Q766 7 824 25" fill="none" stroke="url(#pearl)" stroke-width="2.4"/>
			"""
			for j in 35:
				var x=8+j*24
				s+='<circle cx="%d" cy="%.1f" r="%.1f" fill="url(#pearl)"/>'%[x,23.0+4.3*cos(x*.032),5.5 if j%3==0 else 2.5]
		3:
			s+='<path d="M0 9H824V28H0Z" fill="url(#honey)" stroke="#582818" stroke-width="3"/>'
			for j in 52:
				var x=j*16
				s+='<path d="M%d 11h9l3 15h-10Z" fill="#b64a1b"/>'%x
			for j in 8:s+=_place(_coin(),36+j*108,18,34)
	return s

static func _sides(hero:int)->String:
	var s=""
	match hero:
		0:
			s+="""
			<path d="M-5 22L54 61 17 30 122 71 49 58 195 133 93 87-8 86ZM-4 206L126 116 60 185 174 125 59 205 5 268Z" fill="#db5a2f" opacity=".52"/>
			<path d="M-3 166Q116 84 198 106Q241 112 207 145L194 151 195 134Q154 192 81 203L106 184Q77 207 29 204" fill="none" stroke="#f29550" stroke-width="2"/>
			<path d="M-10 322Q63 280 103 274Q153 265 215 222L178 259 221 242 121 288 167 279 74 305 84 308 21 330Z" fill="#eb6839"/>
			"""
			s+='<g opacity=".7">'+_place(_feather(),39,252,129,-18,182)+_place(_feather(),170,31,133,23,182)+'</g>'
		1:
			s+='<path d="M-7 4H195L227 40V284L197 314H0Z" fill="#0b262c" stroke="url(#brass)" stroke-width="4"/>'
			s+='<circle cx="99" cy="134" r="115" fill="url(#lake)" stroke="#281a1a" stroke-width="19"/><circle cx="99" cy="134" r="115" fill="none" stroke="url(#brass)" stroke-width="11"/>'
			s+='<circle cx="99" cy="134" r="99" fill="#0d2633" stroke="#9e7951" stroke-width="3"/>'
			for j in 17:
				var dot=Vector2(99,134)+Vector2.from_angle(TAU*j/17)*114
				s+=_rivet(dot.x,dot.y,6)
			s+='<g opacity=".28">'+_place(_anchor(),104,132,179)+'</g>'
			s+='<g transform="translate(4,192)">'+_chain(9,-47)+'</g>'
			s+='<g transform="translate(213,12)">'+_chain(16,2)+'</g>'
		2:
			s+="""
			<circle cx="127" cy="121" r="103" fill="url(#wash)" stroke="#f5cdff" stroke-width="1.3"/>
			<path d="M60 31A105 105 0 0 0 175 215A92 92 0 1 1 60 31Z" fill="url(#pearl)" opacity=".8"/>
			<path d="M2 246C20 204 97 260 71 286Q53 305 42 285M77 285Q87 303 133 294T232 309" fill="none" stroke="#cfb2ff" stroke-width="2"/>
			<path d="M96 296Q145 301 198 290T234 276" fill="none" stroke="#caabe1" stroke-width="1.3"/>
			"""
			for j in [17,37,204,218]:
				var end=151+j%3*42
				s+='<path d="M%d 0V%d" stroke="#c693f5" stroke-width="1.7"/>'%[j,end]
				for n in 3:
					s+='<circle cx="%d" cy="%d" r="%d" fill="url(#pearl)"/>'%[j,end-21*n,6-n]
			s+='<g opacity=".53">'+_place(_jelly(),153,123,167,24)+'</g>'
		3:
			s+="""
			<path d="M-3 19L125-3 157 31 228 35 186 245 3 219Z" fill="#bb7631" stroke="#ffd185" stroke-width="3" opacity=".45"/>
			<path d="M21 20L209 45 177 233-6 198Z" fill="#612c19"/>
			<path d="M-6 185L152 214M-2 93L162 127M14 45L167 69" stroke="#fcaf6a" stroke-width="2" opacity=".45"/>
			<path d="M0 6H224V318H0" stroke="#ffcc6c" opacity=".48" stroke-width="3" fill="none" stroke-dasharray="10 6"/>
			"""
			s+=_place(_coin(),189,62,67,21)+_place(_coin(),193,104,45,-12)
			s+=_place(_coin(),22,304,115,-21)
			s+='<g opacity=".52">'+_place(_paw(),145,271,92,24)+_place(_paw(),58,151,64,-36)+'</g>'
	return s

static func _control(hero:int,state:int)->String:
	# 0 end, 1 play, 2 urgent end, 3 disabled, 4 career technique.
	var fill=["lake","honey","wax","idle","lake"][state]
	var rim="#ffebb7" if state in [1,2] else PALETTE[hero][3]
	var ink="#793b20" if state==1 else PALETTE[hero][3]
	var s=""
	var split=state==4
	match hero:
		0:
			s+="""
			<path d="M6 15L49 24 59 7 266 6 311 19 289 44 317 49 292 71 302 85 266 91 254 107 41 103 7 98 30 73 14 58 30 36Z" fill="#200d1c" stroke="#30121a" stroke-width="5"/>
			<path d="M6 11L49 20 59 6 266 5 309 17 286 42 316 47 288 68 299 82 260 88 250 101 42 99 9 94 33 72 19 57 33 34Z" fill="url(#%s)" stroke="url(#brass)" stroke-width="3.7"/>
			<path d="M37 28L58 25 70 13 266 14 298 20 278 45M280 76L255 80 241 92H47L31 89" fill="none" stroke="%s" opacity=".76" stroke-width="1.8"/>
			<path d="M23 27L58 29 43 43 30 39ZM34 86L56 65 39 90M288 59L304 50 281 50Z" fill="url(#brass)"/>
			"""%[fill,rim]
			s+=_place(_feather(),40,58,61,-29,182)
			s+=_place(_feather(),281,66,47,171,182)
		1:
			s+="""
			<path d="M6 35L23 18H47L58 6H271L284 18H299L315 36V80L297 98H276L263 107H57L45 97H23L6 76Z" fill="#27191b" stroke="#241619" stroke-width="5"/>
			<path d="M8 33L22 17H47L58 4H271L284 15H299L313 31V78L298 94H276L263 103H57L45 94H22L8 77Z" fill="url(#brass)" stroke="#704128" stroke-width="3"/>
			<path d="M17 37L27 24H53L62 14H268L278 23H294L305 37V74L294 85H271L259 95H60L50 85H28L17 74Z" fill="url(#%s)" stroke="#1b2021" stroke-width="3"/>
			<path d="M58 25L65 19H256M63 88H256L269 78" stroke="%s" opacity=".72" stroke-width="1.75" fill="none"/>
			"""%[fill,rim]
			s+=_place(_anchor(),35,54,55)
			for x in [21,299]:
				for y in [27,82]:s+=_rivet(x,y,7)
			s+='<g transform="translate(291,33)">'+_chain(2)+'</g>'
		2:
			s+="""
			<path d="M7 56Q53 47 67 15Q137 26 160 4Q184 25 253 15Q267 47 313 56Q271 70 251 95Q175 85 160 107Q130 87 67 95Q44 65 7 56Z" fill="#191122" stroke="#22142f" stroke-width="7"/>
			<path d="M6 54Q45 35 64 13Q134 21 160 3Q186 21 256 13Q272 39 315 54Q272 70 253 92Q184 84 160 105Q135 86 67 92Q44 70 6 54Z" fill="url(#%s)" stroke="url(#pearl)" stroke-width="4"/>
			<path d="M41 44L72 20Q132 26 161 9Q180 25 248 20L279 44M65 81Q104 75 161 97Q199 79 243 83" fill="none" stroke="%s" stroke-width="1.5" opacity=".76"/>
			<path d="M53 23Q7 48 54 81A28 28 0 0 1 53 23Z" fill="url(#pearl)"/>
			<path d="M279 36L282 50 297 54 282 57 279 74 275 57 261 54 275 50Z" fill="url(#pearl)"/>
			"""%[fill,rim]
			s+=_place(_jelly(),42,56,49)
			for x in [32,290]:
				for j in 3:
					s+='<circle cx="%d" cy="%d" r="%d" fill="url(#pearl)"/>'%[x,64+j*12,3+j]
		3:
			s+="""
			<path d="M14 16L300 7 311 96 30 108Z" fill="#542016" stroke="#261315" stroke-width="3"/>
			<path d="M15 5L306 12 308 41 297 49 308 59 303 95 12 100 15 71 25 57 14 41Z" fill="url(#%s)" stroke="url(#brass)" stroke-width="4"/>
			<path d="M23 15L292 19 291 40M25 75L25 89 293 87 294 70" stroke="%s" stroke-dasharray="9 6" stroke-width="1.9" fill="none"/>
			<path d="M271 93L291 80 307 72 304 95Z" fill="url(#honey)" stroke="#874523" stroke-width="2"/>
			"""%[fill,rim]
			s+=_place(_coin(),32,53,58,16)
			s+=_place(_paw(),288,52,52,16)
	if split:
		s+='<path d="M57 54H263" stroke="%s" stroke-width="1.7" fill="none" opacity=".61" stroke-dasharray="8 4"/>'%ink
	return s

static func _gauge(hero:int)->String:
	var s=""
	match hero:
		0:
			s+="""
			<path d="M6 13L333 8 423 2 392 21 443 16 391 46 430 41 389 71 427 78 364 91 333 103 21 96Z" fill="url(#lake)" stroke="#451419" stroke-width="4"/>
			<path d="M27 17L367 11 396 9 371 24 406 21 365 49M43 92L364 92 383 82" fill="none" stroke="url(#brass)" stroke-width="3.2"/>
			<path d="M50 54H391L365 93H49Z" fill="#240f1a" stroke="#ae6c3b" stroke-width="2"/>
			"""
			s+=_place(_feather(),387,56,99,-14,182)
		1:
			s+="""
			<path d="M23 5H374L388 19H415L433 36V72L415 91H390L374 102H25Z" fill="url(#brass)" stroke="#341918" stroke-width="4"/>
			<path d="M35 14H369L381 27H407L424 41V65L408 82H384L370 94H35Z" fill="url(#lake)" stroke="#142126" stroke-width="3"/>
			<path d="M58 51H382L366 88H58Z" fill="#091e25" stroke="#9e6841" stroke-width="2.5"/>
			"""
			for x in [109,252,368]:
				for y in [10,98]:s+=_rivet(x,y,6)
			s+=_place(_anchor(),399,53,56)
		2:
			s+="""
			<path d="M29 38Q58 5 131 12Q251 19 348 9Q375 6 418 39Q428 49 448 48Q402 59 387 85Q266 97 62 87Z" fill="url(#lake)" stroke="#652f6f" stroke-width="5"/>
			<path d="M38 26Q65 5 144 12Q250 20 343 9Q374 5 425 43M60 92Q123 101 218 92T378 86" stroke="url(#pearl)" stroke-width="3" fill="none"/>
			<path d="M58 51H388L369 88H58Z" fill="#181028" stroke="#ae8dc5" stroke-width="2"/>
			"""
			s+=_place(_jelly(),398,54,87)
			for j in 3:s+='<circle cx="%d" cy="%d" r="4" fill="url(#pearl)"/>'%[377+j*16,86+(j%2)*15]
		3:
			s+="""
			<path d="M32 12L399 11 431 35 413 90 37 102Z" fill="#652313" stroke="#51201c" stroke-width="4"/>
			<path d="M17 7L413 11 422 78 392 92 18 92Z" fill="url(#lake)" stroke="url(#brass)" stroke-width="3"/>
			<path d="M88 15H394M93 84H401" stroke="#e3b76b" stroke-width="2" stroke-dasharray="10 6" fill="none"/>
			<path d="M51 51H388V86H49Z" fill="#29141a" stroke="#b17543" stroke-width="2.5"/>
			"""
			s+=_place(_coin(),402,48,82,21)+_place(_paw(),401,48,58,-8)
	return s

static func _dial(hero:int)->String:
	var s=""
	match hero:
		0:
			s+="""
			<path d="M12 45Q5 29 29 24Q38 6 51 14Q66 0 88 12Q110 3 118 28Q145 33 132 58Q144 77 130 89Q130 112 111 117Q103 138 86 132Q60 144 40 127Q13 131 18 109Q1 98 12 82Q0 66 12 45Z" fill="url(#wax)" stroke="#491722" stroke-width="4"/>
			<circle cx="72" cy="72" r="56" fill="url(#lake)" stroke="url(#brass)" stroke-width="4"/>
			<path d="M46 22Q100 4 120 49M117 101Q107 126 83 127" fill="none" stroke="#ffd79b" stroke-width="3.6"/>
			"""
		1:
			s+='<circle cx="72" cy="72" r="66" fill="url(#brass)" stroke="#52291d" stroke-width="3"/><circle cx="72" cy="72" r="52" fill="url(#lake)" stroke="#573022" stroke-width="4"/>'
			for j in 12:
				var tip=Vector2(72,72)+Vector2.from_angle(TAU*j/12)*59.0
				s+=_rivet(tip.x,tip.y,6.0)
			for j in 4:s+='<path d="M65 7L72 0 79 7 72 22Z" fill="url(#iron)" stroke="#3c241f" stroke-width="2" transform="rotate(%d 72 72)"/>'%(j*90)
		2:
			s+="""
			<circle cx="72" cy="72" r="56" fill="url(#lake)" stroke="url(#pearl)" stroke-width="3"/>
			<path d="M72 5A66 66 0 1 0 136 87A60 60 0 1 1 72 5Z" fill="url(#pearl)" stroke="#b891ee" stroke-width="2"/>
			<path d="M119 6L124 22 138 28 123 33 119 50 114 33 101 28 114 23Z" fill="#fff5f8"/>
			<circle cx="99" cy="12" r="4.5" fill="#ffe7ff"/><circle cx="129" cy="72" r="6" fill="url(#pearl)"/>
			"""
		3:
			s+=_coin()
			s+='<circle cx="72" cy="72" r="50" fill="url(#lake)" stroke="#69221e" stroke-width="3"/>'
			for j in 8:s+='<path d="M67 8H77L72 17Z" fill="#ffe6a2" stroke="#763819" stroke-width="2" transform="rotate(%d 72 72)"/>'%(j*45)
	return s

static func _sky(hero:int)->String:
	var s='<circle cx="150" cy="150" r="148" fill="url(#wash)" opacity=".69"/>'
	match hero:
		0:
			s+="""
			<path d="M10 218Q16 104 111 45T283 69Q252 49 211 50Q129 28 53 111L91 92Q48 124 10 218Z" fill="url(#wax)"/>
			<path d="M17 204Q26 75 164 39M201 38L269 56M192 35Q258 19 277 59M16 235Q23 175 46 160" fill="none" stroke="#ffd58c" stroke-width="2"/>
			"""
			s+=_place(_feather(),43,121,57,-15,182)+_place(_feather(),79,62,71,9,182)+_place(_feather(),221,45,52,57,182)
		1:
			s+='<circle cx="150" cy="150" r="127" fill="none" stroke="#a47440" stroke-width="9"/><circle cx="150" cy="150" r="130" fill="none" stroke="url(#brass)" stroke-width="4"/>'
			for j in 12:
				s+='<path d="M145 9H155V31L174 36 153 44V145H147V44L126 36 145 31Z" fill="url(#brass)" transform="rotate(%d 150 150)"/>'%(j*30)
		2:
			s+="""
			<path d="M217 30A131 131 0 1 0 277 167A114 114 0 1 1 217 30Z" fill="url(#pearl)"/>
			<circle cx="150" cy="150" r="127" fill="none" stroke="#fff0ff" stroke-width="1.6"/>
			"""
			for j in 15:
				s+='<circle cx="150" cy="15" r="%.1f" fill="url(#pearl)" transform="rotate(%d 150 150)"/>'%[3.2+j%3*1.4,j*24]
		3:
			s+="""
			<path d="M33 225Q-7 137 79 70Q203-13 264 113Q199 7 91 74Q14 114 33 225Z" fill="url(#honey)"/>
			<path d="M21 212Q-1 81 126 43Q207 30 251 79" stroke="#ffc771" stroke-width="2" fill="none"/>
			"""
			s+=_place(_coin(),39,103,49,24)+_place(_coin(),92,49,63,-10)+_place(_coin(),157,41,32,13)
			s+=_place(_paw(),227,58,57,22)
	return s
