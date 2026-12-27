extends RefCounted
## Six stage sets, each with three different guardian mechanisms.
## Only the current encounter's plates are retained. Rendering is local and
## deterministic, independent of the run's RNG, the HUD and the card resolver.
const Menagerie=preload("res://scripts/menagerie.gd")
const FRAME=Vector2(1600,504)
const STANDING=Vector2(900,765)
const OBJECT=Vector2(540,254)
var _uv=PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN])
const WHITE="fff9d8"
# Midnight, sky, horizon, backlight, magic, front plane, rim light.
const INKS={
	11:["232443","723744","e76a37","ffd890","ef642e","311f30","ffbf65"],
	100:["0a2035","144d5a","3c9988","dcffa0","36edc4","10283a","f0c357"],
	101:["0d1127","482441","ae293b","ffac72","fa373c","29192b","ff7145"],
	12:["162953","2d6d93","79bcbf","fff1bf","f27a36","29223b","fdd07d"],
	102:["392654","b44d4a","ffad51","fff6ce","ffdc57","3f2139","ffe39a"],
	103:["111632","433d80","9666c7","f5b5ff","cd5dff","161935","a4e5ff"],
	13:["16113a","422369","9c55a9","ffd2cb","b464ff","271639","f4b578"],
	104:["221029","72142c","d53849","ffe5bc","ff5551","250e26","ffca8a"],
	105:["0a1246","25417b","517fd0","e6ffff","94e8ff","13193c","bceeff"],
	14:["211d3f","614144","bc7531","fff4af","ff9138","251e30","ffcf71"],
	106:["271d26","9b5127","f4923f","ffefbc","ffe671","422537","ffe3a0"],
	107:["071628","0e3b4a","208480","baffde","46ffbd","101d32","8eedcf"],
	15:["070c2f","102860","1766a7","93f9ff","459cff","111938","f3c480"],
	108:["150e26","551e33","c34231","ffcf78","ff6332","251429","ffac56"],
	109:["081339","133c68","1d8b99","cafff3","71ffdb","0b2043","85ecee"],
	16:["193c58","176978","48b8a9","fcf2cf","f5d356","142437","ffd37b"],
	110:["121b4d","384d93","76b0e1","d4ffff","a2f6ff","0f2449","d7fcff"],
	111:["29102c","901d30","ee5b2e","ffefa0","ff6e18","361528","ffcc58"]
}
var _key=Vector2i(-1,-1)
var _art={}
var _phase=1
var _switch_at=-10.0
var _ink:Color
var _rim:Color
var _lamp:Texture2D
var _paper:Texture2D
var _painting:Texture2D
var _tiled=Image.new()

# Share a coherent source colour and direction with the foreground 3D deck.
# Coordinates cover the scene viewport, not the whole UI. No texture required.
static func lights(s:Dictionary,t:float=0.0,motion:bool=true)->Dictionary:
	var who=int(s.get("enemy",11))
	if who==112:
		var beat=sin(t*.96)*.055 if motion else 0.
		var heat=clampf((float(s.phase)-1.)*.5,0.,1.)
		return {"ambient":Color("31404a").lerp(Color("553432"),heat),
			"rim":Color("ffe1a5").lerp(Color("ff9954"),heat),"glow":Color("86daca").lerp(Color("f97b55"),heat),
			"power":.97+.28*heat+beat,"source":Vector2(.505+beat*.2,.42)}
	var palette=INKS.get(who,INKS[11])
	var zone=Menagerie.base(who)-11 if INKS.has(who) else 0
	var touch=t if motion else 0.0
	var boost=1.0 if int(s.get("phase",1))>=2 else (.28 if s.get("phase_warning",false) else 0.0)
	var pulse=sin(touch*(1.48+.14*zone)+who)*.11+sin(touch*3.15+zone)*.049
	var x=[.48,.37,.53,.67,.44,.58][zone]+sin(touch*.68+zone)*(.038 if motion else 0.0)
	var source=Vector2(x,[.61,.32,.43,.5,.38,.41][zone])
	return {"ambient":Color(palette[1]).lerp(Color(palette[0]),.32*boost),
		"rim":Color(palette[6]).lerp(Color("ffd18e"),.33),"glow":Color(palette[4]).lerp(Color(palette[3]),.27),
		"power":.85+pulse+boost*.54,"source":source}

func render(id:int,tall:bool)->Dictionary:
	if not INKS.has(id):return {}
	return Press.new().compose(id,tall,INKS[id])

func fibre(tall:bool)->Image:
	# One dry-brush tile is enough for all eighteen rooms. It is blended over
	# the finished painting, never over a transparent cutout or the HUD.
	if _tiled.is_empty():
		var ink=FastNoiseLite.new()
		ink.seed=18873
		ink.frequency=.173
		ink.fractal_octaves=3
		_tiled=Image.create(165,147,false,Image.FORMAT_RGBA8)
		for y in _tiled.get_height():
			for x in _tiled.get_width():
				var grain=ink.get_noise_2d(x*11,y*16)
				var stain=ink.get_noise_2d(x*.41,y*.64)
				var trace=ink.get_noise_2d(x*.88+y*.7,y*2.1)
				var n=stain*.39+trace*.31+grain*.31
				var color=Color("ffdb9c") if n>.008 else Color("0b112d")
				color.a=clampf(.013+absf(n)*.38,.014,.184)
				_tiled.set_pixel(x,y,color)
	var unit=Vector2i(748,636) if tall else Vector2i(1270,400)
	var layer=Image.create(unit.x,unit.y,false,Image.FORMAT_RGBA8)
	var step=_tiled.get_size()
	for y in range(0,unit.y,step.y):
		for x in range(0,unit.x,step.x):
			layer.blit_rect(_tiled,Rect2i(Vector2i.ZERO,step),Vector2i(x,y))
	return layer

func _load(id:int,tall:bool,painting:Texture2D=null)->bool:
	_painting=painting
	var art=Press.new().compose(id,tall,INKS[id],true) if painting else render(id,tall)
	if art.size()!=(1 if painting else 4):return false
	_art.clear()
	if painting:
		_paper=null
	elif _paper==null or _key.y!=int(tall):
		var wash=fibre(tall)
		wash.generate_mipmaps()
		_paper=ImageTexture.create_from_image(wash)
	if _lamp==null:
		var lamp=Image.new()
		var source='<svg xmlns="http://www.w3.org/2000/svg" width="256" height="192"><defs><radialGradient id="s"><stop offset="0" stop-color="#ffffff"/><stop offset=".39" stop-color="#ffffff" stop-opacity=".41"/><stop offset="1" stop-color="#ffffff" stop-opacity="0"/></radialGradient></defs><rect width="256" height="192" fill="url(#s)"/></svg>'
		if lamp.load_svg_from_string(source)!=OK:return false
		lamp.fix_alpha_edges()
		_lamp=ImageTexture.create_from_image(lamp)
	for k in art:
		var img:Image=art[k]
		if k=="subject":
			if painting:_relief(img,id)
			img.fix_alpha_edges()
		img.generate_mipmaps()
		_art[k]=ImageTexture.create_from_image(img)
	_key=Vector2i(id,int(tall))
	_ink=Color(INKS[id][4])
	_rim=Color(INKS[id][6])
	_switch_at=-10
	return true

func _relief(img:Image,id:int):
	# Retain just the bright incised lines, removing hard silhouettes. The
	# mechanism is light reflected in the painting, not a second opaque cutout.
	img.resize(270,127,Image.INTERPOLATE_BILINEAR)
	var ink=Color(INKS[id][6]).lerp(Color("ffdaa3"),.42)
	for y in 127:
		for x in 270:
			var pixel=img.get_pixel(x,y)
			if pixel.a<=0.0:continue
			var value=pixel.get_luminance()
			var gleam=smoothstep(.19,.96,value)
			var wash=ink.lerp(Color("fff6d8"),gleam*.64)
			wash.a=gleam*pixel.a
			img.set_pixel(x,y,wash)

func _painted_room(p,r:Rect2,id:int,tint:Color,breeze:float,height:float,light:Dictionary,fury:float):
	var canvas=_painting.get_size()
	var fit=maxf(r.size.x/canvas.x,r.size.y/canvas.y)*1.026
	var crop=r.size/fit
	var rest=canvas-crop
	var anchor=Vector2(.5,.59)+Vector2(.011*breeze,.014*height)
	var pos=rest*anchor+Vector2(breeze*crop.x*.006,height*crop.y*.004)
	pos=pos.clamp(Vector2.ZERO,rest)
	var dye=Color.WHITE.lerp(Color(INKS[id][3]),.145)
	p.draw_texture_rect_region(_painting,r,Rect2(pos,crop),tint*dye,false,true)
	_light(p,r,light.source,Vector2(.78,1.48),Color(light.glow,.142*light.power))
	if fury>0:
		_light(p,r,Vector2(.77,.45),Vector2(.93,1.77),Color(light.glow,.22*fury))
		_light(p,r,Vector2(.2,.64),Vector2(.75,.98),Color(light.rim,.12*fury))

func paint(p,r:Rect2,s:Dictionary,lit_stage:bool=false):
	var id=int(s.get("enemy",-1))
	if not INKS.has(id) or minf(r.size.x,r.size.y)<1:return
	var tall=r.size.x/r.size.y<1.85
	var phase=int(s.get("phase",1))
	if _key!=Vector2i(id,int(tall)):
		_phase=phase
		var map_id=Menagerie.base(id)-11
		var painting=p._tex("boss"+str(map_id)) if p.has_method("_tex") else null
		if not _load(id,tall,painting):
			p.draw_rect(r,Color(INKS[id][0]))
			return
	var motion=p.get("_motion")!=false
	var t=float(p.t) if motion else 0.0
	if phase!=_phase:
		_switch_at=t
		_phase=phase
	var fury=0.0
	if phase>=2:
		fury=smoothstep(0.0,.78,t-_switch_at) if motion else 1.0
	elif s.get("phase_warning",false):
		fury=.18+.055*sin(t*3.4) if motion else .17
	var tint=Color.WHITE.lerp(Color("e4c6df") if id in [11,101,102,104,106,108,111] else Color("b3c9ee"),fury*.89)
	var breeze=sin(t*.32+id*.3) if motion else 0.0
	var height=cos(t*.29+id) if motion else 0.0
	# The distant plate is deliberately defocused. A slow lateral track moves
	# the nearer carved frame across it while both feet remain on the same line.
	var light=lights(s,t,motion)
	if _painting:
		if not lit_stage:_painted_room(p,r,id,tint,breeze,height,light,fury)
		else:
			_light(p,r,light.source,Vector2(.73,1.18),Color(light.glow,.095*light.power))
			if fury>0:_light(p,r,Vector2(.77,.45),Vector2(.87,1.12),Color(light.glow,.21*fury))
	else:
		var sky_size=_art.far.get_size()
		var sky_cut=Rect2(sky_size*Vector2(.018+.012*breeze,.013+.008*height),sky_size*Vector2(.964,.974))
		p.draw_texture_rect_region(_art.far,r,sky_cut,tint,false,true)
		_light(p,r,light.source,Vector2(.69,1.32),Color(light.glow,.24*light.power))
		var plane=_art.base.get_size()
		var cut=Rect2(plane*Vector2(.004-.003*breeze,0),plane*Vector2(.992,1))
		p.draw_texture_rect_region(_art.base,r,cut,tint,false,true)
		if fury>0:
			p.draw_texture_rect(_art.rupture,r,false,Color(1,1,1,fury*(.92+.075*sin(t*2.3))))
	var frame=STANDING if tall else FRAME
	var ratio=r.size/frame
	var center=Vector2(frame.x*.5,383.0 if tall else 333.0)
	var scale=.83 if tall else .735
	if _painting:scale=.56 if tall else .53
	var zone=Menagerie.base(id)-11
	var counter=bool(s.get("mechanic_progress",{}).get("met",false)) or (int(s.get("per_hit",1))==0 and int(s.get("hits",1))>0)
	var pose=pose_for(id,zone,t,fury,motion)
	var echo=(.61 if counter else 1.0)*light.power
	for i in 2:
		var point=Vector2(.134 if i==0 else .866,(.57 if tall else .69)+.027*height)
		var flash=sin(t*1.83+i*1.7)*.074 if motion else 0.0
		_light(p,r,point,Vector2(.32,.53),Color(_ink,echo*(.17+flash)))
	_light(p,r,center/frame,Vector2(.38,.38),Color(_rim,(.115 if _painting else .18)*echo))
	center+=Vector2(pose.x,pose.y)
	var color=Color("e9ded5").lerp(Color("a0a6bb"),.38 if counter else 0.0)
	if _painting:color=Color(1,1,1,.112+.063*echo+.036*fury)
	var corners=PackedVector2Array()
	for point in _uv:
		var local=((point-Vector2(.5,.5))*OBJECT*scale).rotated(pose.z)
		corners.append(r.position+(center+local)*ratio)
	p.draw_polygon(corners,PackedColorArray([color]),_uv,_art.subject)
	# Keep the silhouettes legible, especially when the aperture widens.
	var veil=.47
	if _painting:
		# Brass clockwork and gold wings can disappear against brass skies.
		# Recede the painted set behind the actors, never the actors themselves.
		veil=.41 if id in [12,14,16,102,106,111] else .275
	for x in [.222,.786]:
		_light(p,r,Vector2(x,.55 if tall else .63),Vector2(.53,.85),Color("0c1631",veil+.075*fury))
	_light(p,r,center/frame,Vector2(.38,.43),Color(_ink,(.117 if _painting else .17)+.04*fury))
	if not _painting:p.draw_texture_rect(_paper,r,false,Color(1,1,1,.96))
	_embers(p,r,id,zone,t,fury,frame,center,counter)

func _light(p,area:Rect2,source:Vector2,scale:Vector2,tint:Color):
	var size=area.size*scale
	var glow=Rect2(area.position+area.size*source-size*.5,size)
	var crop=glow.intersection(area)
	if minf(crop.size.x,crop.size.y)<=0:return
	var inv=_lamp.get_size()/glow.size
	p.draw_texture_rect_region(_lamp,crop,Rect2((crop.position-glow.position)*inv,crop.size*inv),tint,false,true)

func pose_for(id:int,zone:int,t:float,fury:float,motion:bool)->Vector3:
	if not motion:return Vector3.ZERO
	var strength=1.0+.75*fury
	match zone:
		0:
			var swing=sin(t*1.56)*strength
			return Vector3(-swing*6,-absf(swing)*1.6,swing*.046)
		1:return Vector3(11*sin(t*.64),5*sin(t*1.03),.034*sin(t*1.31)*strength)
		2:return Vector3(7*sin(t*.65),4*cos(t*1.36),.031*sin(t*1.51)*strength)
		3:
			if id==14:
				var swing=sin(t*1.84)*strength
				return Vector3(-swing*9,-absf(swing)*2.5,swing*.076)
			if id==107:return Vector3(0,0,sin(t*1.28)*.065*strength)
			return Vector3(0,-sin(t*.93)*2,0)
		4:return Vector3(sin(t*.56)*9 if id==109 else 0.0,5*sin(t*.93),.028*cos(t*.71))
		_:return Vector3(0,5*sin(t*1.66),.026*cos(t*.83))

func _embers(p,r:Rect2,id:int,zone:int,t:float,fury:float,frame:Vector2,center:Vector2,quiet:bool):
	var k=r.size/frame
	var h=frame.y
	var w=frame.x
	var ground=525.0 if h>600 else 425.0
	var weight=minf(k.x,k.y)
	var power=(.55+.39*fury)*(.56 if quiet else 1.0)
	var col=_ink.lerp(_rim,.33)
	var heavy=id in [100,101,104,106,110]
	var mist=id in [12,102,103,109]
	var drift=43 if zone in [0,2] else 86
	for i in (26 if h>600 else 42):
		var seed_angle=(i+1.0)*2.39996+float(id)*.57
		var height=ground+8
		var speed=13+6*(i%4)
		var px=fposmod(i*381.4+drift*t*(1.42 if mist else .23)+sin(t*.8+seed_angle)*19,w+60)-30
		var py=fposmod(i*113.1+(1 if heavy else -1)*t*speed,height)
		if px<27 or px>w-27 or py<31:continue
		var pt=r.position+Vector2(px,py)*k
		var spread=1.3+sin(seed_angle*.8)*.63
		var alpha=power*(.72+.24*cos(t*1.3+seed_angle))
		if mist:
			var direction=Vector2(12.4,sin(seed_angle+t)*3.3)*spread*k
			p.draw_line(pt-direction,pt,Color(col,alpha*.79),weight*1.55,true)
			p.draw_circle(pt,1.42*weight,Color("fffbd4",alpha))
		elif id in [101,104] or zone==2:
			var a=Vector2.from_angle(seed_angle+t*.74)*spread*3.6*k
			var b=a.orthogonal()*.46
			p.draw_colored_polygon(PackedVector2Array([pt+a,pt+b,pt-a,pt-b]),Color(_rim if i%3==0 else _ink,alpha))
		else:
			p.draw_circle(pt,3.7*weight*spread,Color(col,alpha*.18))
			p.draw_circle(pt,1.4*weight*spread,Color("fffaca",alpha))
	if zone==3 and id==106:
		for i in 19:
			var u=fposmod(t*1.02+i*.162,1.0)
			var at=center+Vector2(sin(i*3.7+t)*u*u*13,6+u*52)
			p.draw_circle(r.position+at*k,(1.2+i%3*.6)*weight,Color("fff3bf",.89))
	if zone==4 and id!=108:
		for i in 5:
			var a=Vector2(w*.29+i*w*.1,ground-42+sin(i+t*.41)*21)
			var q=r.position+a*k
			var d=Vector2(0,2.2+cos(t*1.4+i)*1.2)*k
			var c=Color(_rim,power)
			p.draw_line(q-d*2,q+d*2,c,weight*1.4,true)
			p.draw_line(q-d.orthogonal(),q+d.orthogonal(),c,weight*1.4,true)
	# Reflected light from the moving mechanism travels over the slats.
	for i in 11:
		var offset=9+fposmod(i*9.75+t*3.4,60)
		var spot=Vector2(center.x+sin(i*2+t*.89)*offset*.9,ground+offset)
		var half=Vector2(6+i*3.3,0)
		p.draw_line(r.position+(spot-half)*k,r.position+(spot+half)*k,Color(col,.19*power),weight*2.3,true)

class Press:
	extends "res://scripts/seascapes.gd"
	var id:int
	var zone:int
	var variant:int
	var tall:bool
	var w:float
	var h:float
	var cx:float
	var cy:float
	var ground:float
	var horizon:float
	var high:String
	var middle:String
	var edge:String
	var light:String
	var magic:String
	var dark:String
	var rim:String
	var backdrop:Image
	const WHITE="fff9d8"
	const NIGHT="0b1128"
	const BRONZE="7e492e"
	const RED="b52837"

	func compose(who:int,portrait:bool,palette:Array,project_only:bool=false)->Dictionary:
		id=who
		tall=portrait
		zone=Menagerie.base(id)-11
		variant=0 if id<100 else 1+(id-100)%2
		w=900.0 if tall else 1600.0
		h=765.0 if tall else 504.0
		cx=w*.5
		cy=383.0 if tall else 333.0
		ground=525.0 if tall else 425.0
		horizon=ground-90.0
		high=Color(palette[0]).lerp(Color("131c36"),.21).to_html(false)
		middle=palette[1]
		edge=palette[2]
		light=Color(palette[3]).lerp(Color("ffeabf"),.19).to_html(false)
		magic=Color(palette[4]).lerp(Color("ffdb9b"),.12).to_html(false)
		dark=Color(palette[5]).lerp(Color("101934"),.29).to_html(false)
		rim=Color(palette[6]).lerp(Color("ffd18e"),.33).to_html(false)
		var result={}
		for layer in (["subject"] if project_only else ["base","subject","rupture"]):
			var icon=layer=="subject"
			var width=540 if icon else int(w)
			var height=254 if icon else int(h)
			_start(width,height)
			_rng.seed=71931+id*17+layer.length()*521
			if layer=="base":
				_sky()
				match zone:
					0:_shrine()
					1:_aerie()
					2:_theatre()
					3:_foundry()
					4:_starfall()
					5:_heavens()
				_stage()
				_grain(1850 if not tall else 1450,width,height)
				_rect(0,0,w,h,"@edgewash")
			elif icon:
				_group(270,127)
				match zone:
					0:_toll()
					1:_wing()
					2:_face()
					3:_keeper()
					4:_orbit()
					5:_scale()
				_end()
			else:
				_rupture()
			_s.append("</svg>")
			var img=Image.new()
			var err=img.load_svg_from_string("".join(_s))
			if err!=OK:
				push_error("Boss %d, %s: failed to rasterize (%d)"%[id,layer,err])
				return {}
			result[layer]=img
		_s.clear()
		if project_only:return result
		if not backdrop or backdrop.is_empty():return {}
		result.far=backdrop
		return result

	func _separate():
		_grain(810,w,horizon)
		_s.append("</svg>")
		backdrop=Image.new()
		var err=backdrop.load_svg_from_string("".join(_s),.72)
		if err!=OK:push_error("Distant stage could not be rendered: %d"%err)
		_start(int(w),int(h))

	func _start(width:int,height:int):
		_s.clear()
		_s.append('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d" stroke-linecap="round" stroke-linejoin="round"><defs>'%[width,height,width,height])
		_linear("sky",[high,middle,edge,light])
		_linear("sea",[edge,middle,high,dark])
		_linear("cliff",[edge,middle,high,dark])
		_linear("tile",[middle,dark,NIGHT])
		_linear("floor",[middle,dark,high,NIGHT])
		_linear("metal",[dark,BRONZE,rim,BRONZE,dark],true)
		_linear("gold",[WHITE,rim,"b7652e","70332a"])
		_linear("glass",[WHITE,rim,magic,"7c1c36"])
		_linear("velvet",[high,middle,magic,middle,dark],true)
		_linear("candle",[WHITE,light,magic,edge])
		_linear("bone",[WHITE,light,edge,middle,high],true)
		_linear("silk",[edge,middle,high,dark])
		_linear("shard",[light,magic,edge,middle])
		_linear("steel",[light,middle,dark])
		_linear("pillar",[NIGHT,dark,middle,edge,dark],true)
		_glow("blue","9bedff","1b97d9","03224d")
		_glow("lamp",WHITE,"ffb74b","f33e1a")
		_glow("jelly",WHITE,"a2ffff","06c6f7")
		_glow("violet",WHITE,"f7a1f6","9253d1")
		_glow("sun",WHITE,light,edge)
		_glow("aura",light,magic,edge)
		_glow("haze",edge,middle,high)
		_glow("dusk",NIGHT,high,dark)
		_s.append('<radialGradient id="edgewash" r=".72"><stop offset=".29" stop-color="#07091d" stop-opacity="0"/><stop offset=".79" stop-color="#070a20" stop-opacity=".24"/><stop offset="1" stop-color="#03061a" stop-opacity=".75"/></radialGradient></defs>')

	func _grain(n:int,width:float,height:float):
		var a=PackedStringArray()
		var b=PackedStringArray()
		for i in n:
			var dab="M%.1f %.1fl%.1f %.1f"%[_r(0,width),_r(0,height),_r(2,6) if i%14 else _r(9,39),_r(-.8,.8)]
			if i%2==0:a.append(dab)
			else:b.append(dab)
		_stroke("".join(a),WHITE,.6,.21)
		_stroke("".join(b),NIGHT,1.2,.16)

	func _sky():
		_rect(-2,-2,w+4,h+4,NIGHT)
		_rect(-2,-2,w+4,horizon+49,"@sky")
		_oval(cx,horizon-30,w*.56,horizon,"@sun",.84 if zone in [0,1,5] else .36)
		if zone in [2,4] or variant==2:
			for i in 96:
				var x=_r(0,w)
				var y=_r(0,horizon)
				_oval(x,y,_r(.55,1.8),1.1,light,_r(.28,.81))
				if i%11==0:_star(x,y,_r(.5,.92),light)
		for i in 12:
			var x=_r(-150,w)
			var y=_r(0,horizon*.8)
			_wisps(x,y,_r(.3,1.12),light,WHITE,.1+i%5*.022,i%2==0)
		for i in 3:
			var p=cx+_r(-100,100)
			var q=p+_r(-310,310)
			_path("M%d 0h%dL%d %dH%dZ"%[p,32+21*i,q+230,horizon+10,q],light,"",0,.08)

	func _ridges(y:float,height:float,color:String,lit:String,offset:float):
		var points=[]
		var x=-92.0
		var d="M-100 %d"%[horizon+70]
		while x<w+92:
			var quiet=smoothstep(.0,.76,absf(cx-x)/cx)
			var n=.44+.25*sin(x*.015+offset)+.12*cos(x*.043+offset*.4)+_r(.03,.12)
			var py=y-n*height*(.36+.87*quiet)
			d+="L%d %d"%[x,py]
			points.append(Vector2(x,py))
			x+=_r(9,43)
		_path(d+"L%d %dZ"%[w+111,horizon+77],color)
		for i in range(1,points.size()):
			var a=points[i-1]
			var b=points[i]
			var dir=signf(cx-a.x)
			if (b.y-a.y)*dir>0:
				_path("M%d %dL%d %dL%d %dL%d %dZ"%[a.x,a.y,b.x,b.y,b.x+dir*23,b.y+61,a.x+dir*5,a.y+24],lit,"",0,.32)
				_line(a.x,a.y,b.x,b.y,light,1,.44)
			elif i%4==0:
				_pines(a.x,a.y+3,_r(.24,.49),color,lit)

	func _water(deep:String,shine:String):
		_rect(-2,horizon,w+4,h-ground+125,"@sea")
		_oval(cx,horizon+6,w*.33,85,"@aura",.55)
		for i in 131:
			var x=_r(0,w)
			var y=_r(horizon+2,ground)
			var d=_r(10,78)
			_path("M%d %dq%d -5 %d 0t%d 2l-%d 3Z"%[x,y,d*.14,d*.48,d*.52,d*.5],shine if i%3==0 else deep,"",0,_r(.16,.5))
		for i in 72:
			var x=cx+_r(-105,105)
			var y=_r(horizon,ground)
			_line(x,y,x+_r(4,64),y+_r(-1,1),shine,_r(.75,2.6),_r(.32,.85))

	func _stud(x:float,y:float,r:float=5.0):
		_oval(x,y,r+1.8,r+1.8,NIGHT)
		_oval(x,y,r,r,"@gold")
		_oval(x-r*.28,y-r*.26,r*.3,r*.28,WHITE)

	func _cord(x:float,y:float,x2:float,y2:float,bow:float,thick:float=7,trim:String=""):
		var d="M%d %dQ%d %d %d %d"%[x,y,(x+x2)*.5,(y+y2)*.5+bow*2,x2,y2]
		_stroke(d,NIGHT,thick+2)
		_stroke(d,trim if trim!="" else rim,thick,.84)
		_stroke(d,WHITE,thick*.26,.56)
		for i in 17:
			var u=(i+.5)/17.0
			var pos=Vector2(lerpf(x,x2,u),lerpf(y,y2,u)+4*bow*u*(1-u))
			_line(pos.x-thick*.2,pos.y-thick*.6,pos.x+thick*.3,pos.y+thick*.6,dark,1.5,.6)

	func _mist(y:float,opacity:float=1.0):
		for i in 9:
			_wisps(i*w/8,y+_r(-13,25),_r(.58,1.17),middle,light,opacity*_r(.28,.62),i%2==0)
		for i in 26:
			var x=_r(-75,w)
			var v=_r(y-12,y+24)
			_line(x,v,x+_r(19,152),v+_r(-1,1),light,_r(.6,2),opacity*.27)

	func _stage():
		# Shaded player and keeper recesses. In portrait the calligraphy and
		# upper health rail cover a different portion of the scroll.
		var side=w*(.242 if tall else .215)
		for x in [side,w-side]:
			_oval(x,ground-118,267 if tall else 342,230,"@dusk",.75)
			_oval(x,ground-26,227,127,"@dusk",.64)
		_group(cx,ground)
		_rect(-cx-2,-4,w+4,h-ground+8,"@floor")
		_line(-cx,-5,cx,-5,NIGHT,9)
		_line(-cx,-6,cx,-6,rim,2.7,.92)
		_line(-cx,-2,cx,-2,light,1.3,.61)
		match zone:
			0,1:
				for row in range(9):
					var y=2+row*row*3.6
					var d=7+7.4*row
					for j in range(-5,6):
						var x=j*192+cos(row)*83
						var dx=x*(1+d/540)
						_line(x,y,dx,y+d,NIGHT,2.4)
						_line(x+7,y+3,x+180,y+3,rim,_r(.9,1.6),_r(.25,.62))
						_path("M%d %dq53 -6 63 1l-30 1 12 4 -55 -5Z"%[x+23,y+d*.53],dark,"",0,.65)
						_oval(x+8,y+d*.5,2.7,1.6,NIGHT)
					_line(-cx,y,cx,y,NIGHT,2.2+row*.45)
				if zone==1:
					for side_sign in [-1,1]:
						_group(0,0,1,0,1,side_sign==1)
						_path("M-131 0 L-490 331 H-334 L-86 0Z",dark,BRONZE,3)
						_stroke("M-128 4L-372 231M-88 1L-238 196",rim,2.8,.89)
						for j in 7:
							_stud(-127-j*22,15+j*22,3.7+j*.27)
						_end()
			2:
				_rect(-cx,-2,w,37,"@silk")
				_line(-cx,29,cx,29,rim,3.4,.66)
				for j in range(-19,20):
					_group(j*46,12,.76)
					_path("M-22 3Q-3 0 0-12Q0 0 21 3Q2 5 0 16Q-4 7-22 3Z",rim,"",0,.7)
					_oval(0,3,5,3,dark)
					_end()
				_path("M-210 30H210L511 276H-511Z","@velvet",rim,3.5)
				_stroke("M-183 33L-412 264M183 33L412 264",rim,4.6,.8)
				for i in 8:
					_group(0,66,.72,i*45)
					_path("M0 0Q-31 -12 -8-58L0-65Q33-37 0 0Z",edge,rim,2,.66)
					_end()
			3:
				_rect(-cx,0,w,16,"@metal")
				_rect(-cx,16,w,21,NIGHT)
				for j in range(-24,25):
					_path("M%d 12h21l8 23h-28Z"%(j*36),"@metal",NIGHT,1.9)
				_line(-cx,39,cx,39,light,2.5,.73)
				for j in range(-12,13):
					var x=j*86
					_path("M%d 43h78l%d 207h-161Z"%[x,x*.96+79],"@steel",NIGHT,3,.57)
					_stud(x+9,48,3.8)
				_stroke("M-390 4Q0 166 390 4",dark,15)
				_stroke("M-390 4Q0 166 390 4",rim,4)
				for i in range(-6,7):_stud(i*47,85-i*i*1.18,5.4)
			4:
				for j in range(-11,12):
					var x=j*98
					_group(x,0,1,x*.016)
					_path("M-52 -9 Q-18 7 41 -8L76 132L65 237H-68Z","@cliff",NIGHT,3)
					_path("M-51 -8 Q-22 6 43 -7L29 3L23 8L-23 9Z","@bone")
					_stroke("M-31 10L-15 17L-28 24L-14 42L-27 60M-24 25L-36 33M30 8L26 28L36 34",magic,2,.81)
					_end()
				_oval(0,48,288,58,"@aura",.33)
				for i in range(-7,8):
					_star(i*39,16+sin(i*2.1)*7,.56 if i%2 else 1.05,light)
			_:
				for j in range(-8,9):
					var x=j*127
					_group(x,0)
					_path("M-62 -4L44 -7L69 1L98 190H-82Z","@steel",NIGHT,3)
					_stroke("M-61 -1 H36 L60 8 M-34 29H28L51 44L62 97",light,2.2,.88)
					_stroke("M-12 0L2 8L-7 17L24 23M-4 15L-23 22",magic,2.2,.82)
					_end()
				for side_sign in [-1,1]:
					_group(0,0,1,0,.92,side_sign<0)
					_stroke("M0 19 Q99 82 188 23Q228 -2 260 28Q293 62 245 69C197 71 225 21 250 44Q229 37 232 56Q251 73 270 42M261 66Q376 74 479 14",rim,3)
					_end()
		for i in 158:
			var px=_r(-cx,cx)
			var py=_r(4,h-ground+2)
			_line(px,py,px+_r(2,58),py+_r(-1,1),light if i%3==0 else NIGHT,_r(.6,1.9),_r(.17,.5))
		_end()
		# Near-field corner props extend to the silhouette, not the hand tray.
		for i in 2:
			_group(w*i,ground,1,0,1,i==1)
			match zone:
				0,1:
					_path("M-47 67L-42 -113 L16 -128 L48 -44 L158 -3 L142 73Z","@tile",NIGHT,5)
					_stroke("M-17 -90L64 -41 L111 -11 M-8 -77L56 -31L111 -8",rim,2.2,.76)
					_rect(43,-81,32,129,"@metal")
					_rect(38,-83,42,9,NIGHT)
					_cord(-140,-102,58,-52,36,11)
					_cord(59,-49,148,14,18,7)
					if zone==0:_lantern(56,-109,.98)
					else:_pennant(48,-69,.56,32,"@velvet")
				2:
					_path("M-25 74L-14 -156 C58 -112 16 -44 110 -7L169 62Z","@velvet",rim,3.6)
					_stroke("M17 -52C36 -8 86 21 119 14M22 -34Q40 23 145 44",light,3.2,.64)
					_wisteria(72,-42,.54,17)
				3:
					_toothwheel(8,12,80,17,9)
					_toothwheel(119,71,56,13,-15)
				4:
					_growing_coral(41,42,1.04,dark,magic)
					_growing_coral(112,33,.74,middle,light,true)
				5:
					_wisps(31,-11,.74,middle,light,.89,i==1)
					_wisps(59,32,1.04,dark,rim,.88)
			_end()

	func _pennant(x:float,y:float,k:float,angle:float,cloth:String):
		_group(x,y,k,angle)
		_stroke("M0 28 L0 -146",NIGHT,8)
		_stroke("M-2 19 L-2 -146",rim,2)
		_path("M0 -134 C54 -156 65 -99 137 -123 Q106 -84 45 -96 L87 -75 Q40 -68 0 -80Z",cloth,NIGHT,3)
		_stroke("M6 -128 Q35 -137 64 -116T122 -114 M5 -86L30 -81",rim,2.5)
		_path("M21 -120 L37 -114 L42 -99 L25 -94 L12 -107Z",light)
		_stud(0,-145,6)
		_end()

	func _toothwheel(x:float,y:float,radius:float,n:int,tilt:float):
		_group(x,y,radius/100.0,tilt)
		_oval(0,0,90,90,NIGHT)
		for i in n:
			_group(0,0,1,i*360.0/n)
			_path("M-11 -77 L-12 -103 H11 L12 -77Z","@metal",NIGHT,3)
			_line(-7,-100,7,-100,rim,2.2)
			_end()
		_ring(0,0,79,"@gold",16)
		_ring(0,0,67,middle,6)
		for i in 5:
			_group(0,0,1,i*72.0)
			_path("M-18 -68H17L9 -17H-9Z","@metal",NIGHT,3.4)
			_stud(0,-59,6)
			_end()
		_oval(0,0,26,26,"@gold")
		_oval(0,0,17,17,dark)
		_stud(0,0,9)
		_end()

	func _wash():
		_rect(0,0,w,ground,magic,.06)
		_oval(cx,cy,342,152,"@aura",.78)
		for i in 2:
			_oval(i*w,cy-34,312,382,"@aura",.53)
		_oval(cx,ground,302,67,"@aura",.58)

	func _rupture():
		_wash()
		match zone:
			0:_broken_shrine()
			1:_squall()
			2:_curtain_call()
			3:_overrun()
			4:_nova()
			5:_torrent()
		# Light from the second-phase event sneaks through the floor joints.
		for i in range(-3,4):
			var x=cx+i*116
			var u=signf(i+.1)
			var d="M%d %dl%d 12 -16 4 %d 8 %d 18 -22 6 %d 9"%[x,ground,_r(-16,16),int(u*31),int(u*28),int(u*44)]
			_stroke(d,magic,5,.54)
			_stroke(d,light,1.55,.95)
			_oval(x,ground+5,43,19,"@aura",.93)

	# 回信港 · 潮庙。潮闸里外各有一排旧港，三个守门人守的不是同一扇门。
	func _shrine():
		_ridges(horizon-25,205,middle,edge,.6)
		_ridges(horizon+30,148,high,middle,-1.3)
		for i in 11:
			var x=w*i/10+_r(-18,18)
			if absf(x-cx)<86:continue
			_house(x,horizon+6,.33+absf(x-cx)/w*.66,2+i%3,rim,dark,light)
		_separate()
		_water(high,light)
		_bridge(cx,ground-53,.78 if tall else 1.23,dark,rim)
		var gap=187.0 if tall else 286.0
		for i in 2:
			_group(cx,ground-21,1,0,1,i==1)
			_house(-gap-83,-8,.62 if tall else .89,4,rim,dark,light)
			_path("M-780 30Q-559 -132 -310 -32Q-210 5 -154 9L-91 44H-780Z",dark,NIGHT,4)
			_stroke("M-718 -3 Q-562 -119 -349 -52 Q-243 -10 -163 -1",edge,4)
			for j in 8:
				_group(-342-j*46,-54-10*sin(j*.56))
				_rect(-6,-17,12,61,"@metal")
				_oval(0,-17,7,6,light)
				_line(0,-8,47,-11,rim,2)
				_end()
			_end()
		_mist(horizon,.62)
		_group(cx,ground-19,.81 if tall else .93)
		# A deep lintel hangs behind the intent. The two scaly piers frame it.
		for i in 2:
			_group(0,0,1,0,1,i==1)
			_group(-262,-3)
			_rect(-32,-368,64,380,"@pillar")
			_rect(-27,-364,10,360,magic,.46)
			_line(-19,-363,-19,-16,rim,2,.84)
			for j in 5:
				_group(0,-56-j*65)
				_path("M-32 -3 Q0 1 33 -6 L36 12 Q0 21 -35 10Z","@gold",NIGHT,3)
				_stud(-5,6,5)
				_stroke("M-23 -15 Q-1 -24 11 -43Q15 -12 -9 -6 M3 -17L23 -22",rim,2.6,.72)
				_end()
			_path("M-29 -40H29L61 -14 V15 H-58V-18Z","@tile",NIGHT,4)
			_stroke("M-55 -12H56M-48 -21H47",rim,3,.76)
			_end()
			_house(-413,13,.85,3,rim,dark,light)
			_cord(-751,-317,-248,-237,85,8)
			for j in 7:
				var u=(j+.5)/7.0
				var x=lerpf(-751,-248,u)
				var y=lerpf(-317,-237,u)+340*u*(1-u)+23
				if id==101:_tab(x,y,10*sin(j),.57)
				else:_lantern(x,y,.58+.19*cos(j))
			_end()
		_rect(-361,-326,722,40,"@metal")
		_stroke("M-361 -321H361 M-355 -294H355",rim,3)
		for j in range(-10,11):
			_group(j*34,-306)
			_path("M-19 -11L-3 3L10 -9L10 2L-2 12L-24 -7Z",dark)
			_stroke("M-15 -11L-2 3L9 -9",rim,2.7)
			_stud(16,-1,3.1)
			_end()
		for i in [-1,1]:
			_group(i*283,-288,1,0,1,i>0)
			_path("M-61 32H62V22H11L-7 -46H-76L-42 -26Z","@tile",NIGHT,3)
			_stroke("M-57 -38L-19 -23L-37 25 M-57 23H14",rim,3)
			_end()
		_rect(-348,-269,696,18,dark)
		_roof(3.81,-310,rim)
		_cord(-342,-250,338,-250,45,10)
		if id==11:
			for j in range(-3,4):
				var y=-189-4*j*j
				_lantern(j*73,y,.58 if j%2 else .87)
		elif id==100:
			for j in range(-4,5):
				_group(j*61,-211-3*j*j,.42+.06*absf(j))
				_path("M-11 -7 H12L19 90L34 123 L-26 123L-15 89Z","@metal",NIGHT,4)
				_stroke("M-17 12H19M-19 79H23M-25 111H31",light,4)
				_oval(0,129,7,14,magic)
				_end()
		else:
			for i in [-1,1]:
				_group(0,0,1,0,1,i>0)
				_rect(-231,-227,229,231,"@tile")
				for j in 8:_line(-220+28*j,-220,-220+28*j,3,middle,9,.66)
				for j in 5:
					_rect(-228,-190+j*40,223,9,"@metal")
					_stud(-210,-186+j*40)
				_cord(-264,-253,50,-61,10,11,magic)
				_end()
		_end()
		for i in 2:
			_group(w*i,0,1,0,1,i==1)
			_pines(35,ground-44,3.42,dark,rim)
			_cord(-28,79,261,16,75,11)
			_lantern(51,186,1.17)
			if id!=11:_tab(134,144,13,.85)
			_end()

	func _tab(x:float,y:float,a:float,k:float):
		_group(x,y,k,a)
		_path("M-18 0H19V94L3 81L-4 103L-18 94Z","@glass",NIGHT,3)
		_stroke("M-12 87V8H13V77 M-10 18L-2 23L0 14L9 22 M-1 22L-4 53L7 39L-9 35 M-10 50L8 61L-3 70L8 73",RED,2.8)
		_stud(0,0,4)
		_end()

	func _toll():
		_oval(0,6,227,118,"@aura",.8)
		if id==11:
			_stroke("M0 -129 V-83 M-22 -89Q-25 -119 0 -106Q26 -116 26 -84",NIGHT,17)
			_stroke("M0 -129 V-83 M-22 -89Q-25 -119 0 -106Q26 -116 26 -84",rim,8)
			_oval(0,74,145,22,high)
			_oval(0,85,24,30,"@metal")
			_path("M-136 76 Q-94 35 -81 -59 Q-67 -102 -6 -100 Q73 -108 87 -50 Q101 34 137 75 L149 90 Q-4 59 -146 91Z","@pillar",NIGHT,5)
			_path("M-109 48Q0 29 114 52L137 77Q0 57 -136 77Z M-89 -58 Q0 -86 91 -59L96 -39Q0 -61 -93 -38Z","@metal",NIGHT,4)
			_stroke("M-129 69Q0 52 131 71M-89 -40Q0 -64 92 -41M-89 -56Q0 -80 89 -55",rim,3.5)
			_cord(-108,-28,109,-28,23,13)
			for j in range(-2,3):
				_group(j*24,-34,1,j*4.2)
				_stroke("M-8 -8H8V4H-4V-2H2",rim,2.2,.84)
				_end()
			for i in range(-4,5):
				_stud(i*21,51+.51*i*i,5.2)
				if i!=0:_stud(i*18,23-.25*i*i,4.1)
			for x in [-1,1]:
				_group(0,0,1,0,1,x>0)
				_path("M-53 -7Q-92 -22 -157 6 Q-116 -22 -92 -23L-128 -55Q-66 -36 -53 -17Z",RED,NIGHT,3)
				_tab(-84,-22,29,.67)
				_end()
			_oval(0,-3,39,42,"@gold")
			_oval(0,-3,30,30,dark)
			_path("M-21 -19L0 -6L22 -19L14 4L0 22L-18 2Z",light)
			_oval(0,-3,24,24,"@lamp")
			_star(0,-1,1.5)
		elif id==100:
			for side in 2:
				_group(0,0,1,0,1,side==1)
				_path("M-14 -20Q-108 -55 -116 -87Q-179 -43 -225 -113Q-243 -20 -162 -24L-193 0L-155 18L-178 31L-92 57L-79 99L-3 69Z","@metal",NIGHT,6)
				_path("M-19 -17L-116 -56L-116 -35L-157 -41Q-144 -15 -106 -6L-138 9L-52 27L-98 52L-24 57Z",high,NIGHT,3)
				_path("M-106 -18Q-73 -14 -32 4Q-86 34 -106 -18Z",magic,light,2.6)
				_oval(-76,0,71,37,"@aura")
				_oval(-66,3,7,12,NIGHT)
				_path("M-68 44Q-71 95 -25 109Q-40 84 -31 55Z","@gold",NIGHT,3.2)
				_stroke("M-11 -29L-67 -55L-37 -21L-98 -43 M-116 30L-143 42L-94 50L-77 73M-149 -32Q-192 -22 -214 -85",rim,3.3)
				_end()
			_path("M0 -112L39 -45L29 42L0 68L-31 43L-42 -45Z","@gold",NIGHT,5)
			_path("M0 -81L19 -30L-1 32L-19 -38Z","@shard",high,3.5)
			_star(-2,-31,2.3,WHITE)
		else:
			_cord(-205,-114,204,89,18,14)
			_cord(-201,92,203,-103,19,14)
			_cord(-228,-33,228,-33,44,9,magic)
			for i in range(-4,5):_tab(50*i,10-2*i*i,-7.5*i,.59 if absf(i)>1 else .81)
			_path("M-59 -55L0 -108L59 -55L81 2L35 57L0 73L-38 49L-68 -3Z","@velvet",rim,4)
			_path("M-47 -36L1 -6L49 -39L28 5L3 38L-7 6L-40 -4Z",NIGHT,light,2.7)
			_star(0,-11,2.3,WHITE)
			for side in [-1,1]:
				_tab(side*102,-47,-19*side,1.55)
				_tab(side*139,-27,-22*side,.83)
				_lantern(side*203,52,.83)

	func _broken_shrine():
		for i in 2:
			_group(cx,ground,1,0,1,i==1)
			if id==11:
				for j in 4:
					_group(-199-j*122,1,.68+j*.14)
					_path("M-158 -2Q-111 -106 -176 -184 Q-117 -171 -91 -100 Q-61 -188 -134 -268 Q-44 -211 -33 -97 Q-30 -53 -2 -88L39 0Z","@shard",light,3,.79)
					for j2 in 16:
						var x0=_r(-164,-34)
						var y0=_r(-223,-19)
						_oval(x0,y0,_r(1.4,4),_r(1.9,6),light,.78)
					_stroke("M-164 -166Q-108 -128 -129 -65 M-105 -229Q-40 -143 -67 -88L-47 -68",WHITE,3.1,.82)
					_end()
			elif id==100:
				for j in 5:
					_group(-195-j*102,0,.78+j*.22,-15+j*4)
					_path("M-65 0L-37 -134L-13 -160L6 -233L39 -126L57 -105L69 0Z","@pillar",NIGHT,4)
					_path("M-69 -48L-61 -72L62 -92L68 -56Z M-42 -130L-27 -148L36 -154L44 -124Z","@metal",NIGHT,3)
					_stroke("M-51 -62L60 -76 M-33 -137L38 -144 M-45 -97Q-16 -86 29 -113 M-20 -123L-13 -111L18 -118L28 -124",rim,2.2)
					for v in [-39,-12,19,42]:_stud(v,-69-v*.13,4.6)
					_oval(7,-178,43,54,"@aura")
					_star(5,-178,1.45,light)
					_stroke("M8 -230L-6 -155L15 -124L-6 -92L-3 -6 M16 -125L30 -100",magic,4)
					_stroke("M8 -228L-6 -155L15 -121L-6 -92L-3 -6",light,1.6)
					_end()
			else:
				_group(-150,0,1.3)
				_path("M-580 0V-172Q-433 -71 -284 -156 Q-124 -297 -24 -192Q-125 -237 -139 -146Q-155 -38 27 -3Z","@velvet",rim,3.9,.89)
				for j2 in 5:
					_stroke("M-581 %dQ-314 -63 -240 %dT-124 -183"%[-92+j2*21,-141+j2*23],rim,2.4,.67)
				for j2 in 29:
					var x0=_r(-457,-121)
					var y0=_r(-197,-118)
					_oval(x0,y0,_r(2,5),_r(2,5),light,.76)
				_stroke("M-479 -124Q-380 -43 -256 -156 Q-170 -251 -67 -211M-266 -104Q-151 -193 -186 -114Q-186 -38 -74 -35",light,3.7,.92)
				_end()
				for j in 7:_tab(-167-_r(0,cx-153),_r(-390,-112),_r(-67,77),_r(.32,.85))
			_end()

	# 折帆集 · 高空船坞。市集逼近云海，桥索在剪云鸢后手里断开。
	func _outcrop(x:float,y:float,k:float,mirror:bool,trees:bool=true):
		_group(x,y,k,0,1,mirror)
		_path("M-147 18L-119 -5L-92 4L-36 -11L-17 -7L0 0L58 -13L98 -3L126 20L94 42L77 79L64 74L21 149L7 124L-9 167L-41 98L-69 108L-81 64L-113 66Z","@cliff",high,4)
		_path("M-144 16L-91 6L-34 -8L-1 3L57 -8L91 1L121 20L48 12L0 28L-81 24Z",edge)
		_path("M-104 24L-57 39L-33 92L-51 73L-60 89L-75 44L-102 52Z M-10 33L11 89L35 48L5 133L-18 124Z M57 23L114 22L80 43L63 67L66 32L40 46Z",dark)
		_stroke("M-129 16L-92 9L-35 -5L-8 0 M34 0L68 -7L96 5 M34 40L27 55 M-99 33L-81 42L-70 64",rim,3,.86)
		for j in 4:
			var y0=23+11*j
			_stroke("M-69 %dl18 5 20 -5 12 8 M12 %dl17 -8 17 3"%[y0,y0+9],light,1.1,.58)
		_house(-13,9,.59,2+int(mirror),rim,middle,light)
		if trees:
			_pines(-96,14,.79,high,rim)
			_pines(71,3,.68,dark,rim)
		_end()

	func _sail(x:float,y:float,k:float,a:float,mirror:bool,col:String):
		_group(x,y,k,a,1,mirror)
		_path("M-12 -31L-5 -279L1 -292L9 -13Z","@metal",NIGHT,3)
		_path("M-5 -256 Q158 -209 177 -74L185 -43 Q110 -68 1 -24L24 -80L5 -100Q49 -138 -5 -256Z",col,NIGHT,4)
		_path("M4 -243Q76 -209 108 -148Q101 -110 116 -65L83 -83L35 -58L67 -123L29 -112Q65 -148 4 -243Z",high,"",0,.27)
		for j in 6:
			var y0=-225+32*j
			var dx=42+j*30-j*j
			var d="M-11 %dq%d -21 %d 3"%[y0,dx*.53,dx]
			_stroke(d,NIGHT,6)
			_stroke(d,rim,2.6)
			_stud(-8,y0,4.3)
		_stroke("M-3 -252Q145 -197 179 -54M14 -83Q62 -125 5 -237",light,3)
		_path("M59 -168L92 -141L76 -143L111 -125L69 -133L51 -113L53 -139L29 -135L48 -148Z",light)
		_pennant(0,-268,.48,14,col)
		_end()

	func _aerie():
		if id==102:
			_oval(cx,cy-53,315,312,"@sun",.93)
			_oval(cx,cy-46,154,154,light,.94)
			for i in range(-10,10):
				_group(cx,cy-60,1,i*17)
				_path("M-9 -137L-41 -461L14 -445L8 -138Z",light,"",0,.24 if i%2 else .09)
				_end()
		else:
			_oval(w*.34,horizon-131,81,81,light,.68)
		_ridges(horizon+23,255,middle,edge,.37)
		for j in 9:
			var x=(j+.07)*w*.128
			if absf(cx-x)<62:continue
			_outcrop(x,horizon-110-_r(-69,45),_r(.35,.59),j%2==1)
		_separate()
		_rect(0,horizon,w,h,"@sea")
		_mist(horizon+12,.96)
		for i in 2:
			_group(cx,ground,1,0,1,i==1)
			_cord(-cx-14,-182,-67,-89,60,4)
			for j in range(13):
				var u=j/13.0
				var x=lerpf(-cx-14,-67,u)
				var y=lerpf(-182,-89,u)+240*u*(1-u)
				_group(x,y,.9,25*sin(j*.67))
				_path("M-13 -1L10 -1L5 28L2 24L-7 42Z",edge if j%3 else rim,high,2)
				_end()
			_outcrop(-253,-88,.66 if tall else .89,i==1)
			_sail(-cx+31,-16,1.52 if tall else 1.81,7,false,"@velvet" if id==103 else "@glass")
			_cord(-cx-20,-319,-cx+196,-129,55,8)
			_cord(-cx,-263,-cx+224,-79,34,5)
			_path("M-904 -113 Q-742 -52 -503 -82L-457 -67L-392 -55L-358 -26L-313 -13H-922Z","@tile",NIGHT,4)
			_stroke("M-843 -92Q-581 -39 -488 -70L-419 -49L-350 -17",rim,3)
			if id==103:
				_path("M-243 -201L-124 -157L-167 -143L-120 -128L-158 -88L-179 -57L-231 -29Z",high,NIGHT,4)
				_stroke("M-234 -168L-148 -151L-163 -127L-125 -116L-171 -90",rim,3)
			_end()
		_mist(ground-39,.8)
		for i in 15:
			var x=_r(125,w-140)
			var y=_r(87,ground-85)
			_group(x,y,_r(.22,.61),_r(-24,12))
			_path("M-34 -10Q-7 -13 1 3Q13 -15 39 -13Q15 -7 2 13Q-8 -4 -34 -10Z",high,rim,.88,.7)
			_end()

	func _wing():
		_oval(0,2,251,114,"@sun",.78)
		if id==12:
			_sail(-41,84,.58,-11,false,"@glass")
			_sail(67,90,.45,9,false,"@silk")
			_sail(-107,53,.41,-5,false,"@glass")
			_cord(-211,-20,136,-12,41,4)
			_path("M-239 -21L-172 -1Q-86 57 134 35L228 -9L196 51L155 76L14 103L-156 75Z","@metal",NIGHT,5)
			_path("M-211 1Q-74 68 197 20Q70 100 -137 57Z",dark,rim,3)
			_stroke("M-160 58Q-29 109 165 57M-213 -5 Q-70 62 211 7",light,3.4)
			for j in range(-5,6):_stud(j*26,55-j*j*.48,5)
			_pennant(126,29,.72,26,"@velvet")
			for v in [-163,-96,-36,63,127]:_lantern(v,65-absf(v)*.1,.42)
		elif id==102:
			for i in 2:
				_group(0,0,1,0,1,i==1)
				_path("M14 34Q-125 -28 -244 -113L-220 -64L-238 -62L-174 -27L-209 -25L-139 9L-184 21L-91 55L-125 64L-39 79L-31 106L29 67Z","@gold",high,5)
				for j in 5:
					_group(-74+14*j,19+j*10,.89,-6*j)
					_path("M9 7Q-32 1 -117 -44Q-76 13 2 24Z","@candle",BRONZE,3)
					_stroke("M-12 14L-82 -22",WHITE,3)
					_end()
				_end()
			_path("M-47 -39L-44 -101L-5 -54L15 -110L59 -60L31 -42L59 12L0 88L-37 51L-31 7L-81 -10Z","@gold",high,4)
			_path("M-72 -12L-29 -40L-13 -87L8 -58L17 -86L44 -63L27 -23L54 12L36 44L14 8L-1 66L-13 12L-33 49L-27 -8Z","@metal",BRONZE,3)
			_stroke("M-25 -7L-20 34L3 1L30 15L41 -35 M-36 -68L-11 -46L17 -82",rim,3.4)
			_stud(1,-38,7)
			_path("M-37 -21L20 -37L-2 -8L-34 -6Z",dark)
			_oval(-19,-18,9,5,WHITE)
			_star(9,31,2.7,WHITE)
		else:
			_cord(-230,-88,151,89,-16,4)
			_cord(232,-94,-171,75,37,5)
			for i in 2:
				_group(0,0,1,0,1,i==1)
				_path("M-7 -31L-91 -80L-214 -103L-176 -21L-134 -18L-129 21L-73 22L-43 53L-6 39Z","@silk",NIGHT,5)
				_stroke("M-206 -94L-47 -10L-90 -76 M-150 -36L-81 8L-87 -36 M-173 -18L-76 -57L-136 -50",rim,3.2)
				_path("M-47 -6L-221 97L-73 53L-134 83L6 48Z","@bone",NIGHT,4)
				_end()
			_path("M-9 -100L46 -44L51 29L-1 107L-53 39L-46 -53Z","@velvet",rim,4)
			_path("M0 -76L18 -9L0 45L-24 -21Z","@candle",high,2)
			_star(0,-12,1.8,WHITE)
			for sign_x in [-1,1]:
				_group(0,0,1,0,1,sign_x==1)
				_path("M-57 -19L-103 -38L-139 -13L-162 -41L-124 -69L-79 -38Z","@metal",dark,3)
				_stroke("M-135 -28L-107 -51L-85 -37L-101 -22",light,3)
				_stud(-101,-38,7)
				_cord(-160,-32,-81,93,8,4)
				_tab(-98,52,-14,.6)
				_end()

	func _bolt(x:float,y:float,length:float,k:float):
		var a=PackedStringArray()
		var b=PackedStringArray()
		var walk=x
		a.append("M%d %d"%[x,y])
		for i in range(1,10):
			walk+=_r(-57,61)*k
			var bend=y+i*length/9
			a.append("L%d %d"%[walk,bend])
			if i%2==1:
				b.append("M%d %dl%d %d %d -10 %d 37"%[walk,bend,_r(-51,51)*k,_r(10,39),_r(-35,35),_r(-38,38)])
		_stroke("".join(a),magic,17*k,.25)
		_stroke("".join(a),light,5*k,.8)
		_stroke("".join(a),WHITE,2.3*k,.98)
		_stroke("".join(b),light,1.6*k,.83)
		_oval(walk,y+length,84*k,61*k,"@aura",.8)

	func _squall():
		if id==102:
			for i in 2:
				_group(cx,cy,1,0,1,i==1)
				for j in 8:
					_group(-162-j*46,-134+j*22,.79+j*.06,15-j*4)
					_path("M0 0Q-103 -16 -213 -129 Q-185 -29 -121 -12L-117 -25L-70 -4L-81 -3Q-64 19 0 0Z","@candle",rim,3,.75)
					_stroke("M-195 -103Q-154 -49 -34 -3",WHITE,2.8)
					_end()
				_end()
		else:
			for i in 5:_bolt(w*(i+.45)/5,-14,ground-_r(40,139),_r(.55,1.33))
			for j in 61:
				var x=_r(-130,w)
				var y=_r(48,ground)
				_stroke("M%d %dq46 -4 73 -16l55 -17"%[x,y],light,_r(.8,2.3),_r(.23,.78))
			if id==103:
				for i in 2:
					_group(cx,cy,1,0,1,i==1)
					_path("M-635 -337 L-134 -68L-248 -125L-42 23L-352 -143L-227 -94Z",light,magic,3,.82)
					_stroke("M-415 -180L-45 13M-574 -291L-341 -147",WHITE,4.1)
					_end()

	# 倒悬戏台 · 一座淹没在海下的戏院。水面以上的观众在倒影中入座。
	func _folded_fan(x:float,y:float,size:float,a:float):
		_group(x,y,size,a)
		for j in range(-5,6):
			_group(0,0,1,j*14.0)
			_path("M0 1L-18 -135L0 -149L19 -135Z","@velvet" if j%2==0 else "@silk",dark,1.3)
			_stroke("M0 17V-148M-13 -113L0 -120L13 -113 M-7 -44L7 -44",rim,2.1,.86)
			_path("M0 -101L-8 -87L0 -69L9 -87Z",light,"",0,.62)
			_end()
		_stud(0,0,14)
		_end()

	func _loom(x:float,y:float,size:float,a:float):
		_group(x,y,size,a)
		_path("M-8 1L-9 -85Q-10 -129 0 -131Q12 -129 8 -83L6 23L0 153Z","@bone",high,3.4)
		_oval(0,-102,4,19,dark)
		_stroke("M-6 -82L-1 122M-7 -73H7M-7 -63H7",WHITE,2.5)
		_star(3,-69,1.1,light)
		_end()

	func _theatre():
		_group(cx,47,1,180,.56)
		for j in range(-6,7):
			_house(j*149,-11,.49+_r(.2,.39),2+j%2,rim,middle,light)
		_end()
		for j in 32:
			var x=_r(0,w)
			var y=_r(46,231)
			_oval(x,y,1.9,1.9,light,.81)
			_line(x,y-84,x,y-7,light,1.2,.43)
		if id==105:
			_oval(cx,cy-102,241,241,"@sun",.84)
			_oval(cx,cy-102,137,137,light,.77)
			_oval(cx+41,cy-119,121,121,middle,.89)
		for i in 8:
			_jelly(_r(0,w),_r(84,horizon-83),_r(.31,.71),_r(-33,33),variant==1)
		_separate()
		_water(high,light)
		for i in 2:
			_group(cx,ground,1,0,1,i==1)
			_group(-218,-41,1.09 if tall else 1.43)
			_folded_fan(-139,-31,1.09,-39)
			_path("M-350 33L-302 -14L-192 2L-138 -6L-81 4L-44 -8L75 37Z","@tile",NIGHT,4)
			_stroke("M-331 8L-233 8L-203 22 M-82 22L-38 -1L-1 13",rim,3)
			for j in 5:
				_rect(-222+45*j,-22,8,42,"@gold")
				_oval(-218+45*j,-26,7,9,"@glass")
			_end()
			_end()
		# The proscenium is cut from silk, opening onto the wrecked theatre.
		for i in 2:
			_group(w*i,0,1,0,1,i==1)
			var stretch=w/1450.0
			_s.append('<g transform="scale(%.3f %.3f)">'%[stretch,ground/425.0])
			_path("M-40 -30H894Q671 94 518 152 Q389 249 211 278L106 323 L153 441L-30 495Z","@velvet",NIGHT,5)
			for j in 8:
				var x=138+j*83
				var y0=236-j*17
				_path("M%d -40 Q%d 120 127 277 Q%d 178 %d -40Z"%[x,x*.79,x*.52+53,x+62],dark,"",0,.24+.037*j)
				_stroke("M%d -38Q%d 152 126 273"%[x+26,x*.79+19],light,2.7,.31)
				if j%2==0:_wisteria(x,y0-16,.45+.08*j,-14)
			_stroke("M869 -20 Q639 142 516 151 Q376 266 143 289 Q118 300 81 327",NIGHT,21)
			_stroke("M869 -20 Q639 142 516 151 Q376 266 143 289 Q118 300 81 327",rim,12)
			_stroke("M867 -44 Q637 119 509 133 Q365 242 158 270 Q127 272 80 300",light,3.1)
			for j in 24:
				var x=154+j*25
				var y0=279-119*pow(j/18.0,1.27)
				if j>14:y0-=19
				_line(x,y0,x,y0+16,rim,2.4)
				_oval(x,y0+17,3.4,6.2,light)
			_end()
			_group(67,ground-176,.99 if tall else 1.16,-11)
			_path("M-77 173 Q-40 52 -26 -11 L31 -29 Q49 91 129 181 L56 170 L82 212 H-66Z","@velvet",NIGHT,3.7)
			_stroke("M-31 22L38 -4 M-38 33L45 5 M5 12Q8 93 68 173",rim,5)
			_oval(17,10,31,31,"@gold")
			_oval(17,10,19,19,high)
			_star(17,10,1.47,light)
			_end()
			_end()
		if id==105:
			for j in range(-2,3):
				_loom(cx+147*j,cy-22,.9,17*j)
				_stroke("M%d 0 L%d %d Q%d %d %d %d"%[cx+j*218,cx+j*145,cy-106,cx,ground+17,cx+144*(j+1),cy-101],light,2,.84)
		else:
			for j in range(-5,6):
				var x=cx+j*46
				var y=cy-104+18*cos(j)
				_line(x,0,x,y,light,1.55,.72)
				_oval(x,y,4,7,"@gold")
			if id==104:_folded_fan(cx,cy+48,1.83,0)
		_mist(ground-17,.68)

	func _mask(x:float,y:float,k:float,angle:float,other:bool=false):
		_group(x,y,k,angle)
		_path("M-74 -76L-43 -68Q-28 -97 1 -91 Q46 -98 55 -65 L89 -79L75 -30L92 8L70 18L57 49Q29 99 0 101 Q-39 90 -66 44 L-75 13 L-93 8L-76 -26Z","@bone",NIGHT,6)
		var trim=magic if other else middle
		for i in 2:
			_group(0,0,1,0,1,i==1)
			_path("M-71 -29L-96 -92L-53 -55L-58 -81Q-11 -65 -18 -31L-31 -40L-15 9 L-41 3L-59 -26Z",trim,dark,3.1)
			_path("M-66 -18Q-31 -10 -16 12L-48 12Z",NIGHT)
			_path("M-57 -10 Q-36 0 -28 7 L-45 5Z",light)
			_path("M-56 10L-16 30L-31 29L-19 55L-48 42L-57 21L-33 33Z",trim)
			_stroke("M-65 -55L-52 -41L-34 -41M-59 -48L-70 -65",rim,2.3)
			_stud(-71,-17,7)
			_end()
		_path("M0 -58L12 -28L0 -11L-13 -28Z","@candle",high,2.5)
		_stroke("M-19 -62L-7 -55L0 -75L10 -54L22 -62M-17 41L-9 45L0 37L9 45L16 41",rim,2.8)
		_path("M-29 56Q-2 61 24 53L6 74L-11 70Z",RED,NIGHT,2.5)
		_stroke("M-8 29L1 24L11 27M-17 60L7 61",dark,2.4)
		_star(0,-32,1.07,WHITE)
		_end()

	func _face():
		if id==13:
			for i in range(-3,4):
				_line(i*63,-122,i*61,38+26*cos(i),rim,2.4,.94)
				_oval(i*62,40+26*cos(i),6,8,light)
			_folded_fan(0,73,1.27,0)
			_mask(0,4,1.08,-9)
			for i in [-1,1]:
				_tab(i*111,23,11*i,.96)
				_jelly(i*191,-3,.53,11*i,true)
		elif id==104:
			for i in [-1,1]:
				_mask(i*79,0,.93,i*12,i<0)
				_tab(i*173,6,-i*21,.92)
			_stroke("M-216 -109 C-249 81 21 111 119 65 Q237 33 221 -101",NIGHT,9.5)
			_stroke("M-216 -109 C-249 81 21 111 119 65 Q237 33 221 -101",RED,5.7)
			_stud(0,76,11)
		else:
			_loom(82,0,.8,36)
			_loom(-82,0,.8,-36)
			_stroke("M-189 -58 C-222 104 117 20 126 -61 Q129 -97 84 -68 L51 -39 C-58 67 -181 -4 -133 -58 Q-92 -88 -81 -58 C-25 75 160 142 185 -2",light,3.1)
			_path("M28 -112 C-127 -74 -104 84 19 110 Q83 109 108 38 Q33 91 -23 26 Q-79 -54 28 -112Z","@bone",NIGHT,4.7)
			_stroke("M4 -100Q-139 30 16 100",WHITE,4)
			_star(28,-11,3.4,WHITE)
			_oval(28,-11,73,65,"@jelly",.69)
			_star(73,7,1.4,WHITE)

	func _curtain_call():
		for i in 2:
			_group(cx,ground,1,0,1,i==1)
			match id:
				13:
					# The hidden puppeteer's knuckles and ivory finger guards.
					_group(-143,-327,.93 if tall else 1.23,5)
					_path("M-447 -48L-273 -2L-173 36L-94 79L-13 137L-4 177L-26 169L-48 147L-97 123L-88 180L-97 237L-114 249L-124 182L-150 143L-155 209L-178 259L-190 240L-189 171L-217 140L-239 178L-282 212L-258 150L-272 115L-374 82Z","@silk",rim,4.5,.93)
					_path("M-424 -26L-314 8L-322 51L-282 43L-291 90L-248 63L-247 132L-307 108L-316 71L-397 64Z","@velvet",rim,4)
					_path("M-214 35L-129 70L-76 113L-180 90L-216 103L-233 68Z",edge)
					_stroke("M-226 38L-140 73L-102 110M-97 137L-124 144 M-156 169L-190 162 M-272 154L-243 170 M-49 156L-21 137",rim,4)
					_stud(-166,94,16)
					_oval(-166,94,9,9,magic)
					_stroke("M-281 28L-188 97L-126 124 M-191 143L-175 193L-175 221 M-98 91L-33 146M-235 109L-263 58",light,3.7)
					for a in [[-13,168],[-109,233],[-184,237],[-273,204]]:
						_oval(a[0],a[1],13,10,"@lamp")
						_line(a[0],a[1],a[0]+11,281,light,2.2)
					_end()
				104:
					for j in 7:
						var px=-188-j*91
						var py=-98+j%2*(-76)
						_oval(px,py,81,125,"@lamp",.83)
						_mask(px,py,.47+.12*sin(j*.76),-17+4*j,j%2==0)
						_line(px,-510,px,py-46,light,2.1,.84)
				105:
					for j in 7:
						var px=-195-j*81
						var u=54*sin(1.52*j)
						_loom(px,-193+u,1.37,-27+j*4)
						_stroke("M%d -467 L%d -135 L%d %d Q%d 10 -41 -63"%[px-45,px+17,px-52,-218+u,px+166],light,2.1,.79)
					_stroke("M-741 -74 C-266 -338 -377 -52 -7 -83 M-721 -82 C-284 -309 -399 -52 -64 -76",light,3,.72)
			_end()

	# 无昼钟庭 · 铸钟厂。透过闸窗可见水下输送管、电梯和往复擒纵轮。
	func _pipe(x:float,y:float,size:float,a:float,turn:bool=false):
		_group(x,y,size,a,1,turn)
		_path("M-33 42V-126Q-33 -208 37 -208H147V-147H42Q28 -147 28 -120V42Z","@metal",NIGHT,4)
		_stroke("M-17 23V-127Q-17 -186 39 -186H147",dark,5,.56)
		_stroke("M9 17V-123Q9 -162 46 -162H136",rim,4)
		for v in [-117,-102,-11]:
			_rect(-43,v,81,13,NIGHT)
			_rect(-42,v+1,78,8,"@gold")
			_stud(-26,v+5,4)
		_rect(72,-213,24,80,"@gold")
		_line(78,-200,78,-143,dark,3.8)
		_end()

	func _window(x:float,y:float,scale:float):
		_group(x,y,scale)
		_path("M-68 0V-243 Q-68 -299 0 -326 Q68 -292 68 -243V0Z","@tile",dark,12)
		_path("M-52 -12V-241 Q-53 -278 0 -304 Q53 -276 52 -241V-12Z","@candle",dark,3)
		_stroke("M-19 -1V-278L14 -206L43 -250M19 -1V-278L-16 -206L-41 -251 M0 -308V-5M-53 -125H53 M-53 -61H53 M-53 -186H53",dark,7)
		_stroke("M-59 -17V-239Q-59 -282 1 -316 M52 -250V-14",rim,3,.77)
		_end()

	func _foundry():
		_rect(0,horizon-55,w,horizon+88,"@sea")
		for j in range(-5,6):
			_window(cx+j*167,ground-33,1.16 if j%2 else 1.37)
			for v in range(4):
				_rect(cx+j*170+79,125+v*72,16,58,"@metal")
			_line(cx+j*168,-3,cx+j*168-50,ground+38,light,1.8,.32)
		for i in range(11):
			var x=w*i/10
			_toothwheel(x,horizon-41+(i%2)*68,_r(53,121),12,i*29)
		_rect(0,0,w,h,high,.29)
		_separate()
		for j in 2:
			_group(cx,ground,1,0,1,j==1)
			_path("M-880 11V-490H-696L-403 -320L-146 -287L-88 -203L-481 -161L-419 0Z","@tile",NIGHT,5)
			_pipe(-353,-63,1.28,-6)
			_pipe(-169,-68,.87,0,true)
			_pipe(-cx+54,-115,1.45,8)
			_group(-155,-118)
			_path("M-151 -327L-107 -154L-41 -69L0 24L-24 108L-72 89L-58 32L-112 -40L-148 -118L-218 -331Z","@metal",NIGHT,5)
			_stroke("M-162 -290L-118 -153L-51 -58L-20 24L-32 86",rim,3.9)
			for i in range(5):_stud(-128+i*22,-158+i*42,7)
			_end()
			_toothwheel(-268,-196,95,18,9)
			_toothwheel(-477,-48,131,23,-8)
			_toothwheel(-cx+21,-126,117,17,41)
			_toothwheel(-cx+54,-326,72,16,24)
			for v in range(6):
				var px=-136-v*121
				_line(px,-509,px,-103,NIGHT,6)
				_line(px+2,-509,px+2,-103,rim,2)
				for n in range(11):
					_ring(px,-26*n-141,5,rim,1.5,.76)
				_stud(px,-103,8.9)
			if id==107:
				_path("M-589 -104L-547 -147L-427 -161L-321 -135L-139 -120L-58 -86L-167 -93L-358 -89L-433 -106L-514 -84Z","@metal",NIGHT,4)
				_stroke("M-511 -139L-431 -148L-396 -131L-107 -104",light,2.6)
			if id==106:
				_path("M-905 -187Q-702 -91 -488 -121C-371 -132 -326 -4 -95 -41L-157 21H-900Z","@cliff",rim,4)
				for n in 9:
					_stroke("M-792 %dq159 54 283 23t244 61"%[-136+n*11],rim,2,.54)
			_end()
		for i in range(4):
			var offset=-98+i*63
			_pipe(cx+offset,ground+6,.54,0)
		_group(cx,ground)
		_path("M-283 12V-17L-238 -33H-151L-142 -47H136L161 -34H245L276 -19V19Z","@metal",NIGHT,5)
		for i in range(-9,10):_stud(i*27,-21+absf(i)*.69,5.3)
		_end()
		_mist(ground-17,.49)

	func _keeper():
		if id==14:
			_rect(-18,-151,36,209,"@metal")
			_path("M-7 -131H7V-11H-7Z",rim)
			_path("M-187 -44L-143 -86L-52 -44L0 -98L42 -50L134 -77L188 -45L140 9L161 49L64 36L37 73L0 111L-64 35L-157 49L-127 14Z","@metal",NIGHT,6)
			_toothwheel(0,0,93,16,-21)
			for i in range(12):
				_group(0,0,1,i*30)
				_rect(-2,-77,5,16,light)
				_end()
			_stroke("M-16 53L0 -4L57 -31",NIGHT,12)
			_stroke("M-16 53L0 -4L57 -31",WHITE,5.8)
			_stud(0,-4,12)
			_oval(-1,-4,48,48,"@aura",.81)
			for i in [-1,1]:
				_stud(126*i,-11,14)
				_path("M%d -53l36 22 -18 36 -19 11Z"%(i*115),"@gold",dark,2.7)
		elif id==106:
			for i in 2:
				_group(0,0,1,180*i)
				_path("M-112 -112H112L82 -66L6 4L-12 3L-76 -60Z","@tile",rim,5)
				_stroke("M-89 -84L-39 -32M-82 -89L-67 -71M89 -98L52 -58",light,3.3)
				_path("M-133 -118H135L123 -91H-122Z","@metal",NIGHT,3.7)
				for j in range(-4,5):_stud(j*27,-105,4.2)
				_stroke("M-127 -100Q-177 -19 -127 100",NIGHT,19)
				_stroke("M-127 -100Q-177 -19 -127 100","@gold",14)
				_stud(-153,0,13)
				_end()
			_path("M-68 -66 Q-43 -46 4 -62 T71 -69 L0 -4Z","@candle",BRONZE,2.8)
			_path("M-101 91Q0 20 93 91Z","@candle",BRONZE,2.8)
			_stroke("M0 -19 L-1 16M-68 76Q0 41 50 70",WHITE,3.8)
			_oval(0,6,52,83,"@lamp",.83)
			for i in 19:
				_oval(_r(-71,71),_r(66,87),1.7,1.7,WHITE)
		else:
			_path("M-204 -34V-59L-229 -94L-184 -79L-65 -88L0 -114L63 -88L184 -79L231 -99L204 -54V-37L18 -49L12 91H-15L-16 -49Z","@metal",NIGHT,5)
			_stroke("M-190 -71Q-127 -55 -8 -92T185 -72",rim,3.3)
			for i in [-1,1]:
				_group(i*162,-62)
				_stud(0,0,16)
				_stroke("M-66 111L0 7L63 111M-7 104V8",light,2.8)
				_path("M-82 101 Q0 127 84 101 Q37 170 0 171 Q-46 164 -82 101Z","@gold",NIGHT,4)
				_stroke("M-65 115Q0 154 69 113M-33 123 Q0 183 33 123",dark,3)
				_oval(0,72,67,78,"@aura")
				_star(0,73,2.5,WHITE)
				_end()
			_path("M-42 -46L0 -85L44 -45L35 20L0 91L-33 20Z","@tile",rim,3.5)
			_path("M-25 -37L0 -62L26 -36L0 47Z","@shard")
			_star(-1,-11,1.63,WHITE)

	func _overrun():
		for side in 2:
			_group(cx,ground,1,0,1,side==1)
			if id==14:
				_toothwheel(-240,-142,116,16,-4)
				_toothwheel(-555,-254,175,21,8)
				_toothwheel(-723,-81,81,17,-14)
				for v in range(15):
					var x=-122-47*v
					_stroke("M%d -83l14 -92 7 18 25 -113"%x,magic,4.1,.72)
			elif id==106:
				_path("M-650 -460Q-429 -331 -323 -332L-177 -420L-241 -343Q-369 -290 -265 -219Q-97 -132 -115 -11L-662 -9Z","@candle",rim,3.2,.48)
				for i in 12:
					_stroke("M-736 %dQ-432 -283 -318 %d T-135 -29"%[-330+i*23,-155+i*10],light,_r(1.2,3),.69)
				for v in 84:_oval(_r(-688,-160),_r(-430,-38),_r(1,4),2,light,.91)
			else:
				_group(-198,-292,1.0,-20)
				_path("M-19 -185H29V17L17 11L22 59H-17L-4 125L-60 72L-41 -11Z","@shard",light,3,.78)
				_path("M-1 118L15 67L53 81L19 219L-24 236L-40 176Z","@shard",light,3,.81)
				_end()
				for v in range(6):
					_stroke("M%d -400L%d -30"%[-741+v*89,-574+v*81],magic,10,.65)
					_stroke("M%d -400L%d -30"%[-741+v*89,-574+v*81],light,3,.89)
			_end()

	# 鲸骨星海 · 被鲸吞进腹中的夜航船。肋骨之间还能看见旧航线。
	func _nebula(y:float,k:float,flip:bool):
		_group(cx,y,k,0,1,flip)
		_path("M-1020 117Q-640 -186 -307 -64C-98 13 237 46 452 -61Q718 -182 1002 -92L986 14Q738 -39 519 54Q29 239 -400 42Q-680 -19 -1014 186Z","@aura","",0,.73)
		for i in 16:
			var d=i*6
			_stroke("M-902 %d Q-590 %d -338 %d C-124 %d 185 %d 439 %d Q702 %d 1012 %d"%[73+d,-185+d,-77+d,6+d,57+d,-55+d,-172+d,-68+d],light,1.3+i%4*.8,.09+.02*(i%3))
		for i in 67:
			var x=_r(-700,700)
			var y0=_r(-57,45)+64*cos(x*.006)
			_oval(x,y0,_r(.4,1.9),1.6,light,.78)
			if i%6==0:_star(x,y0,_r(.4,1.2),WHITE)
		_end()

	func _rib(x:float,y:float,size:float,angle:float,damaged:bool):
		_group(x,y,size,angle)
		_path("M-43 -14L-27 -46L11 -52L54 -28L42 -12L69 4L34 26L3 15L-18 33L-62 19Z","@bone",dark,5)
		_path("M-8 -4C-84 73 -129 160 -93 280Q-61 364 69 389Q-26 387 -82 357C-202 248 -172 110 -62 9L-80 7L-48 -25L-7 -9Z","@bone",high,6)
		_path("M-44 26 Q-222 203 -71 342L-101 299Q-170 188 -44 26Z",light,"",0,.81)
		_stroke("M-41 8 Q-214 191 -85 342M-16 9Q-114 121 -106 209 M-56 -13L-17 -36L14 -23",rim,3.2,.93)
		if damaged:
			_path("M-137 142L-111 151L-98 176L-120 190L-143 184L-118 168Z",high)
			_stroke("M-141 130L-119 145L-107 171L-122 188L-138 177 M-130 154L-143 146",magic,5.1)
			_oval(-123,166,47,69,"@aura")
		else:
			_stroke("M-145 187L-132 205L-138 221L-118 239L-100 234 M-142 194L-137 177L-128 170",high,2.5,.87)
		for i in 4:
			var dx=-34+i*17
			var n=142+72*cos(i*1.7)
			_line(dx,15,dx+6,n,light,1.45,.65)
			_oval(dx+6,n,16,26,"@aura")
			_oval(dx+6,n,3.1,7.2,light)
		_end()

	func _wreck(x:float,y:float,size:float,a:float):
		_group(x,y,size,a)
		_sail(-43,12,.74,-6,false,"@silk")
		_sail(102,24,.56,9,true,"@velvet")
		_path("M-214 -40 L-158 -34 L-121 -17L-80 -26L-64 -3L-35 -18L13 6L79 -8L148 -4L216 -67L192 -14L181 -17L177 27L116 72L-63 74L-133 52Z","@tile",NIGHT,5)
		_stroke("M-176 -27 Q-118 41 165 4L186 -21M-119 12Q-20 51 154 23M62 39L115 44L151 32",rim,3.5)
		for j in 7:
			_rect(-131+j*44,20,18,16,light if j%2 else dark,.89)
			_line(-121+j*44,3,-112+j*44,58,NIGHT,3)
		_end()

	func _starfall():
		_nebula(horizon-209,1,false)
		_nebula(horizon-158,.82,true)
		for i in 164:
			var x=_r(-8,w)
			var y=_r(0,horizon)
			_oval(x,y,_r(.5,1.7),1.2,WHITE,.86)
			if i%7==0:_star(x,y,_r(.21,.72),light)
		for j in 6:
			var start=_r(0,w)
			var y0=_r(50,horizon-133)
			_group(start,y0,_r(.36,.83),_r(-38,35))
			var stars=[[-153,-16],[-74,49],[-26,15],[3,-45],[117,-26],[154,31],[226,-32]]
			for i in stars.size():
				var point=stars[i]
				_star(point[0],point[1],1.1,light)
				if i>0:_line(stars[i-1][0],stars[i-1][1],point[0],point[1],light,1.4,.57)
			_end()
		if id==108:
			_oval(cx,cy-99,298,211,"@lamp")
			_oval(cx,cy-99,142,142,high)
			_stroke("M%d %da146 146 0 0 0 286 0"%[cx-143,cy-91],rim,7)
			for n in 9:
				var x=w*n/8.0
				_wreck(x,horizon-12,_r(.21,.68),_r(-27,26))
		elif id==109:
			for i in 7:
				var x=w*i/6.0
				_house(x,horizon+13,_r(.34,.65),2+i%4,rim,high,magic)
			for i in 3:_jelly(_r(0,w),_r(81,horizon-148),_r(.41,.7),_r(-25,25))
		else:
			for i in range(-4,5):_rib(cx+i*124,horizon-185-absf(i)*36,.52+.07*absf(i),-8*i,false)
		_separate()
		_water(high,light)
		for side in 2:
			_group(cx,ground,1,0,1,side==1)
			if id==108:
				_wreck(-234,-28,.82,-19)
				_wreck(-cx+114,-94,1.26,-15)
			else:
				_path("M-921 -314 Q-744 -455 -383 -321 Q-241 -236 -142 -228 Q-357 -246 -470 -303 Q-686 -369 -933 -225Z","@bone",dark,4.3)
				for j in 5:
					_rib(-156-j*139,-234-j*26,.61+j*.174,-9-j*4,j%2==0)
				_growing_coral(-cx+23,-7,1.64,dark,edge,false)
				_growing_coral(-cx+89,-19,1.22,high,magic,true)
			_path("M-924 -56 Q-736 -112 -582 -72L-426 -95L-369 -24L-261 -57L-85 -16L-61 14H-920Z","@tile",NIGHT,4)
			_stroke("M-698 -72L-547 -61L-401 -75L-358 -21L-268 -48L-156 -24",rim,3,.67)
			for j in 9:
				var x=-217-j*66
				var y=-58-_r(0,22)
				_oval(x,y,38,41,"@aura")
				_star(x,y,_r(.65,1.29),WHITE)
			_end()
		_mist(ground-15,.48)

	func _whaleling(x:float,y:float,size:float,a:float,paint:String):
		_group(x,y,size,a)
		_path("M-229 13Q-207 -74 -92 -64 C51 -48 62 15 141 -23 Q113 -53 194 -97Q173 -51 192 -28Q217 -53 247 -47Q217 -23 204 21L152 8 Q41 75 -112 68Q-212 66 -229 13Z",paint,NIGHT,5)
		_path("M-220 23Q-99 -3 49 42Q-101 103 -199 51Z","@bone",high,2.4)
		_stroke("M-195 -27 Q-124 -75 -36 -46 T99 -9 M-203 18 Q-107 -11 -41 25 M142 -24 Q175 -23 187 0",light,3.5)
		for j in 8:
			_stroke("M%d 18q21 17 13 37"%[-191+19*j],high,2.9,.79)
		_path("M-26 5Q36 25 93 96Q-19 80 -62 21Z",paint,light,3.5)
		_stroke("M-33 23Q19 55 72 83",rim,3.6)
		_oval(-144,-14,26,23,"@aura")
		_oval(-144,-14,8,7,WHITE)
		_star(-144,-14,1.08,light)
		_end()

	func _orbit():
		if id==15:
			# An enormous broken baleen vault, lit from its empty eye socket.
			_group(-208,-156,.58)
			_whale_skull()
			_end()
		elif id==108:
			_wreck(-27,41,.77,-12)
			_wreck(103,35,.56,21)
			_path("M-222 40Q-82 81 3 69L171 33L227 1Q154 114 -23 107Q-151 105 -222 40Z","@silk",NIGHT,4)
			_stroke("M-186 57 Q-52 123 147 59M-139 66L-94 78L-51 66",rim,4)
			_oval(-40,48,138,63,"@lamp",.63)
		else:
			_whaleling(-26,-11,.84,-9,"@shard")
			_whaleling(110,66,.33,17,"@bone")

	func _fire(x:float,y:float,size:float,angle:float):
		_group(x,y,size,angle)
		_path("M-72 -6 Q-77 -29 -61 -46L-74 -93L-47 -56L-51 -114Q-17 -89 -36 -56C-39 -119 19 -127 2 -194Q68 -141 26 -74 L52 -99L41 -65Q91 -110 75 -146Q97 -112 71 -67L89 -69Q43 -24 71 -5L50 13L30 9L3 24L-41 10L-53 23Z","@glass",dark,3.2)
		_path("M-34 -27Q-24 -79 -8 -93L-6 -135L13 -109L21 -132L32 -112Q-13 -43 8 -34L-16 -11Z",rim)
		_stroke("M-65 -19L-55 -42L-66 -68 M53 -53Q46 -20 60 -27 M-31 4L-9 -2M17 -131L6 -170",light,2.6)
		_oval(4,-40,89,86,"@lamp",.69)
		_path("M-33 -26 Q-2 -57 9 -120Q31 -96 9 -41L34 -69Q47 -42 27 -12L8 9L-23 -4Z","@candle")
		_path("M-14 -14L0 -62L14 -4L6 13Z",WHITE)
		_end()

	func _nova():
		for i in 2:
			_group(cx,ground,1,0,1,i==1)
			if id==108:
				for j in range(8):
					var x=-142-j*81
					var y=_r(-80,-32)
					_oval(x,y,129,174,"@lamp",.78)
					_fire(x,y,_r(.41,1.27),_r(-26,15))
					for mote in 9:_oval(x+_r(-40,33),y-_r(64,260),_r(1.2,4.1),_r(1.4,5.1),rim,.87)
			elif id==109:
				_nebula_local()
				for j in range(6):
					_whaleling(-149-j*112,-226+61*sin(j*1.92),.21+.025*j,9*j-16,"@bone")
			else:
				_group(-117,-87)
				_path("M-629 23Q-365 -149 -21 9L-98 -74Q-390 -207 -622 -91Z","@bone",NIGHT,4)
				for j in range(8):
					_group(-65-77*j,-19-51*sin(j*PI/7),1+j*.04,j*6-20)
					_path("M-25 -28Q-42 -116 13 -188Q-8 -95 25 -12Z","@shard",light,3.9,.88)
					_stroke("M-25 -47Q-34 -101 4 -166",WHITE,3.2)
					_end()
				_end()
			_end()

	func _nebula_local():
		for n in range(12):
			var d=n*6
			_stroke("M-919 %dQ-522 %d -363 %dT-91 %d"%[-139-d,-379+d,-173+d,-55-d],magic,2.6,.78)
			_star(-681+39*n,-194+sin(n*.71)*21,1.09,light)

	# 归墟龙门 · 海倒流向天宫，山腹里埋着最后一封没有寄出的信。
	func _karst(x:float,y:float,size:float,a:float,mirror:bool):
		_group(x,y,size,a,1,mirror)
		_path("M-134 61L-141 -88L-121 -95L-111 -149L-90 -151L-79 -230L-56 -226L-47 -319L-18 -335L21 -329L64 -289L69 -205L84 -232L101 -210L131 -114L137 51Z","@cliff",high,4.6)
		_path("M-29 -319L-6 -332L43 -305L54 -253L38 -275L23 -226L32 -57L6 -94L22 -6L-26 -18L-9 -180L-23 -155Z",high,"",0,.72)
		_path("M-92 -145 L-65 -218L-43 -230L-54 -187L-60 -39L-113 -33Z M43 -262L64 -293L62 -186L87 -219L96 -192L77 -139L70 -71Z",edge)
		_stroke("M-108 -90L-99 -132L-71 -154L-64 -214 M-49 -222L-39 -310L-21 -319L12 -312M49 -289L57 -266L50 -217M98 -173L117 -112",light,3.1,.85)
		_pines(-22,-307,1.35,high,rim)
		_pines(56,-222,.78,dark,rim)
		_pines(-79,-146,.91,dark,rim)
		for i in range(4):
			var u=-71+i*11
			_path("M%d -243L%d -243L%d 43L%d 43Z"%[u,u+9,u+4,u-23],light if i%2==0 else magic,"",0,.48)
			_stroke("M%d -207q-13 128 -21 220"%u,WHITE,1.6,.72)
		_end()

	func _heavens():
		_ridges(horizon,288,middle,edge,.4)
		for i in 7:
			var x=i*w/6
			_karst(x,horizon+32,.61+.37*sin(i*1.6),i%3*3-4,i%2==0)
		_group(cx,cy-79)
		_oval(0,-78,226,201,"@sun",.74)
		_oval(0,-78,107,107,light,.86)
		_house(0,8,.75,3,rim,dark,light)
		_house(-164,48,.69,2,rim,dark,light)
		_house(166,45,.63,2,rim,dark,light)
		_end()
		_rect(0,horizon,w,h,"@sea")
		_mist(horizon,.89)
		_separate()
		for i in 2:
			_group(cx,ground,1,0,1,i==1)
			_karst(-cx+114,-92,.98,-11,i==0)
			_karst(-337,-36,.91,3,i==1)
			_house(-393,-294,.73,2,rim,dark,light)
			_path("M-921 -17Q-666 -117 -443 -195L-386 -205L-303 -260L-219 -243Q-131 -278 -83 -286L-134 -227L-176 -214L-228 -154L-276 -102L-275 -47L-211 -17L-212 13H-931Z","@tile",high,4)
			_stroke("M-931 -38Q-687 -127 -449 -207L-388 -219L-306 -268L-233 -246Q-184 -272 -83 -286Q-151 -256 -210 -195",rim,4.4)
			_stroke("M-452 -197L-406 -114L-382 -152L-361 -113L-315 -197 M-535 -139L-454 -111L-415 -151",edge,6)
			# Water spills into a basin above the cloud deck.
			_path("M-224 -244L-185 -255Q-163 -189 -197 -114Q-235 -59 -158 -17L-295 -20Q-230 -93 -241 -154Z","@shard",light,3,.75)
			for j in 8:
				var x=-227+5*j
				_stroke("M%d -234Q%d -182 %d -114T%d -24"%[x,x+3,x-14,x+21],light,2,.83)
			if id==110:
				for j in range(8):
					_group(-125-71*j,-240+28*sin(j),.77+.31*sin(j*.72),-16+4*j)
					_crystal()
					_end()
				_cord(-671,-287,-57,-112,59,10)
				_cord(-357,-337,-120,-71,2,8)
			else:
				_dragon_head(-183,-203,.83,i==1)
				_cord(-491,-188,-124,-154,103,5)
				for j in range(6):
					var u=j/6.0
					_lantern(-491+367*u,-188+34*u+412*u*(1-u)+23,.61)
			_end()
		_mist(ground-35,1.14)
		for i in 2:
			_group(cx,ground,1,0,1,i>0)
			_wisps(-275,-23,1.24,high,rim,.82)
			_wisps(-515,-58,.87,dark,light,.82)
			if id==111:
				_fire(-380,-74,1.27,8)
				_fire(-542,-71,.85,-11)
			_end()

	func _dragon_head(x:float,y:float,size:float,_flip:bool=false):
		_group(x,y,size,-7)
		_path("M-247 -87Q-165 -107 -105 -71L-126 -111L-41 -74L-61 -111L8 -62L122 -15L136 15L94 21L119 66L70 71L12 49L-14 96L-53 73L-99 107L-146 58L-193 90L-177 29L-246 47L-205 -5L-269 -31L-151 -31Z","@pillar",NIGHT,5)
		_path("M-173 -98L-83 -76L-94 -129L-42 -78L-65 -111L-7 -57L-108 -57L-54 -33L-143 -42L-97 -15L-211 -35L-171 -45Z","@gold",dark,4)
		_stroke("M-241 -29L-178 -7L-137 -38L-86 -8L-72 -21M-159 -88L-107 -66L-141 -68M-62 -68L-75 -88L-51 -71",light,2.6)
		for i in 4:
			_group(-183+i*31,16+13*sin(i*1.83),.74)
			_path("M-23 -8L0 -18L33 -2L0 28Z","@metal",NIGHT,2.5)
			_stroke("M-12 -8L1 13L13 -2",rim,2.4)
			_end()
		_path("M-155 30L-82 2L-101 25L-42 6L-70 42L-34 37L-66 64L-54 35L-156 68Z",middle)
		_path("M-21 -16L68 -5L93 20L31 11L83 37L111 58L54 57L-37 1Z",dark,NIGHT,3)
		_path("M0 -6L19 10L50 24L17 47L-18 26L-45 31Z",magic)
		_path("M-51 -61L-19 -24L58 -26L119 -8L129 19L92 17L81 8L32 4L-16 17L-62 -4Z","@metal",NIGHT,3.2)
		_path("M-61 -36L9 -17L-25 -4L-46 -11Z",dark)
		_path("M-53 -29L-12 -17L-36 -12Z",light)
		_oval(-37,-21,38,23,"@aura")
		_path("M97 16L111 15L94 40Z M-5 14L13 9L8 32Z M26 49L42 58L29 27Z","@bone",NIGHT,2.8)
		_stroke("M61 32Q174 67 144 -8Q126 -47 109 -18Q127 -26 124 -11 M13 45Q37 62 18 104Q81 83 71 53",rim,4.5)
		_stroke("M-242 -23Q-170 -13 -137 4L-177 18L-126 13L-168 54 M-144 50L-69 2M-90 -47L-41 -32L-16 -47",rim,3.1)
		_stud(-82,-14,11)
		_end()

	func _crystal():
		_path("M-35 36L-31 -32L-7 -137L23 -73L36 -12L29 29L0 52Z","@shard",high,4)
		_path("M-32 -24L-8 -126L1 -33L-18 22Z",WHITE,"",0,.74)
		_path("M0 38L3 -26L-5 -112L26 -20L32 0Z",middle)
		_stroke("M-29 -37L-7 -22L20 -48 M-5 -29L-3 35M-32 15L-3 -5L24 2",light,2.9)

	func _scale():
		if id==16:
			# Gold leaf gate with two raised dragon-tail eaves.
			for j in [-1,1]:
				_group(j*105,0,1,0,1,j>0)
				_rect(-19,-95,38,198,"@metal")
				for i in 4:
					_rect(-25,-54+i*42,50,11,"@gold")
					_stud(-6,-49+i*42,4.5)
				_path("M-20 -61 Q-118 -77 -105 -113Q-13 -71 90 -95L32 -68L74 -46L-19 -35Z","@gold",NIGHT,4.2)
				_stroke("M-27 -55L-75 -77L-23 -64L42 -79 M-44 -59L-33 -49",light,3.7)
				_path("M-67 109L-37 61H28L41 108Z","@tile",rim,3.4)
				_end()
			_rect(-118,-78,236,27,"@metal")
			_cord(-169,-59,169,-59,44,7)
		elif id==110:
			for i in 2:
				_group(0,0,1,0,1,i>0)
				_cord(-247,-88,9,29,11,11)
				_cord(-218,42,-37,-42,3,7)
				for j in 3:
					_group(-69-j*44,66-j*16,.85-j*.12,-32-j*26)
					_crystal()
					_end()
				_end()
		else:
			for i in 2:
				_group(0,0,1,0,1,i>0)
				_fire(-83,71,.89,-24)
				_fire(-154,83,.58,-42)
				_fire(-27,11,.55,22)
				_end()
		_oval(0,28,111,91,"@aura",.9)
		_oval(0,29,51,51,NIGHT)
		_oval(0,27,47,47,"@gold")
		_oval(0,27,41,41,"@shard")
		_path("M-28 41Q18 -48 27 28Q-4 6 -28 41Z",light,"",0,.82)
		_star(0,24,2.4,WHITE)
		_oval(11,31,6,5,WHITE)

	func _torrent():
		if id==16:
			for i in range(7):
				var x=w*(i+.41)/7.0
				_path("M%d -40L%d -40L%d %dL%d %dZ"%[x,x+31,x-51,ground-19,x-123,ground-15],"@candle","",0,.46)
				_bolt(x,-17,ground-54,.67)
		for side in 2:
			_group(cx,ground,1,0,1,side==1)
			match id:
				16:
					_dragon_head(-313,-187,1.31)
					_wisps(-317,-97,1.28,edge,light,.91)
				110:
					for i in range(8):
						_group(-171-85*i,-52,1.21+.62*sin(i*.97),-35+12*sin(i*2.4))
						_crystal()
						_end()
					for i in range(5):
						_group(-182-139*i,-299+21*sin(i*2.33),.93,165-16*i)
						_crystal()
						_end()
					_wisps(-209,-65,1.18,edge,WHITE,.57)
				111:
					for i in range(8):
						_fire(-197-i*83,-42-19*sin(i),1.04+.47*cos(i*.74),18*sin(1.8*i))
					_dragon_head(-268,-219,1.22)
					_fire(-112,-137,.81,109)
			_end()
