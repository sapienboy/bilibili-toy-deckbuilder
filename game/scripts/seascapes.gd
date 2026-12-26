extends RefCounted
## 三幅横卷采用同一套套色版画图元。首次进入海域时生成一次笔触，随后只画裁切过的贴图。
## 也可将 svg(map_id) 的烘焙结果放在 assets/art/print0、print2、print4.webp。
const WIDTH = 1920.0
const HEIGHT = 800.0
const INK = "101d32"
const CITRON = "ffde94"
var _papers = {}
var _s = PackedStringArray()
var _rng = RandomNumberGenerator.new()

func paint(p, r:Rect2, map_id:int):
	if r.size.x<=0 or r.size.y<=0:
		return
	var id = map_id if map_id in [0,2,4] else 0
	if not _papers.has(id):
		var baked = "res://assets/art/print%d.webp"%id
		if ResourceLoader.exists(baked):
			_papers[id]=load(baked)
		else:
			var im=Image.new()
			if im.load_svg_from_string(svg(id))!=OK:
				p.draw_rect(r,Color(INK))
				return
			_papers[id]=ImageTexture.create_from_image(im)
	var texture = _papers[id]
	var native = texture.get_size()
	var ratio=r.size/native
	var span=r.size/maxf(ratio.x,ratio.y)
	var origin=(native-span)*0.5
	if r.size.x/r.size.y>4.8:
		origin.y*=0.90
	p.draw_texture_rect_region(texture,r,Rect2(origin,span),Color.WHITE,false,true)

func svg(map_id:int) -> String:
	_rng.seed = 7761+map_id*709
	_s.clear()
	_s.append('<svg xmlns="http://www.w3.org/2000/svg" width="1920" height="800" viewBox="0 0 1920 800" stroke-linecap="round" stroke-linejoin="round"><defs>')
	_glow("lamp","fff6a9","ffb543","ee5026")
	_glow("sun","fff6cd","ffce7e","f7804f")
	_glow("jelly","eaffff","73f6f3","00abdc")
	_glow("violet","fffbe2","ffaeec","b64ee6")
	_glow("blue","9bedff","1b97d9","03224d")
	_glow("deep","233456","12243f","111327")
	_linear("glass",["fffadb","ffe07e","ef643f","962735"])
	_linear("shell",["ffffdf","ffca61","e98d38","713a30"],true)
	_linear("stone",["81acb4","416b87","204464","193153"])
	_linear("bone",["f3daa7","aba59a","466082","1d3559"],true)
	_linear("bloom",["feefed","af84ee","753b92"])
	_s.append('<radialGradient id="patina" r=".72"><stop offset=".3" stop-color="#091738" stop-opacity="0"/><stop offset="1" stop-color="#00091b" stop-opacity=".57"/></radialGradient>')
	match map_id:
		0:
			_linear("sky",["214363","a56272","f39d67","ffe4a5"])
			_linear("sea",["fca16a","c36153","674259","293651","152035"])
			_linear("sail",["ffcf70","f7843e","b64431","76283a"],true)
			_linear("deck",["604446","332c39","131f37"])
			_linear("cliff",["88474a","542f40","32253e"])
			_linear("tile",["516174","273d55","14273c"])
		2:
			_linear("sky",["19194b","543877","b76fc3","f5bfd5"])
			_linear("sea",["d98bbe","744985","2c326a","162952","0f1234"])
			_linear("deck",["443661","26274c","111730"])
			_linear("cliff",["554578","2a2858","182445"])
			_linear("tile",["805f9f","47395d","202440"])
			_linear("silk",["ba477a","8f2559","5e235f","2d1949"],true)
			_linear("lilac",["f9fbf7","cd82f2","7672f8","5442cc"])
		_:
			_linear("sky",["050f29","0a2856","0d537c","298aac"])
			_linear("sea",["4baac7","18547a","0f325d","0b1a3b","07152e"])
			_linear("deck",["173856","122748","071528"])
			_linear("cliff",["104368","112d53","0d1930"])
			_linear("tile",["2c6086","112643","051326"])
	_s.append('</defs>')
	_rect(0,0,1920,810,INK)
	_rect(0,0,1920,458,"@sky")
	match map_id:
		0: _harbour()
		2: _opera()
		_: _whale()
	_paper_grain()
	_rect(0,0,1920,800,"@patina")
	_s.append('</svg>')
	var out="".join(_s)
	_s.clear()
	return out

func _paper_grain():
	# Group fine dry-brush traces into two paths rather than emitting thousands of tags.
	var bright=PackedStringArray()
	var dark=PackedStringArray()
	for i in 3200:
		var x=_r(0,1920)
		var y=_r(0,800)
		var lens=_r(1.7,6.0) if i%12 else _r(8,48)
		var dab="M%d %dl%.1f %.1f"%[x,y,lens,_r(-1,1)]
		if i%2==0:
			bright.append(dab)
		else:
			dark.append(dab)
	_stroke("".join(bright),"fff2cf",.6,.18)
	_stroke("".join(dark),"040d20",1.2,.14)

func _r(low:float,high:float) -> float:
	return _rng.randf_range(low,high)

func _at(values:Array):
	return values[_rng.randi_range(0,values.size()-1)]

func _c(col:String) -> String:
	if col=="none":
		return col
	return "url(#"+col.substr(1)+")" if col.begins_with("@") else "#"+col

func _linear(key:String,colors:Array,across:bool=false):
	_s.append('<linearGradient id="'+key+'" x1="0" y1="0" '+('x2="1" y2="0">' if across else 'x2="0" y2="1">'))
	for i in colors.size():
		_s.append('<stop offset="%.3f" stop-color="#%s"/>'%[i/float(colors.size()-1),colors[i]])
	_s.append('</linearGradient>')

func _glow(key:String,a:String,b:String,c:String):
	_s.append('<radialGradient id="%s"><stop offset="0" stop-color="#%s"/><stop offset=".33" stop-color="#%s" stop-opacity=".52"/><stop offset="1" stop-color="#%s" stop-opacity="0"/></radialGradient>'%[key,a,b,c])

func _group(x:float,y:float,k:float=1.0,angle:float=0.0,alpha:float=1.0,flip:bool=false):
	_s.append('<g transform="translate(%.1f %.1f) rotate(%.1f) scale(%.3f %.3f)" opacity="%.3f">'%[x,y,angle,-k if flip else k,k,alpha])

func _end():
	_s.append('</g>')

func _path(d:String,col:String,ink:String="",width:float=1.0,alpha:float=1.0):
	var stroke = '' if ink=="" else ' stroke="%s" stroke-width="%.2f"'%[_c(ink),width]
	_s.append('<path d="%s" fill="%s" opacity="%.3f"%s/>'%[d,_c(col),alpha,stroke])

func _stroke(d:String,col:String,width:float=1.0,alpha:float=1.0):
	_path(d,"none",col,width,alpha)

func _line(x1:float,y1:float,x2:float,y2:float,col:String,width:float=1.0,alpha:float=1.0):
	_stroke("M%.1f %.1fL%.1f %.1f"%[x1,y1,x2,y2],col,width,alpha)

func _rect(x:float,y:float,w:float,h:float,col:String,alpha:float=1.0):
	_s.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s" opacity="%.3f"/>'%[x,y,w,h,_c(col),alpha])

func _oval(x:float,y:float,w:float,h:float,col:String,alpha:float=1.0):
	_s.append('<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="%s" opacity="%.3f"/>'%[x,y,w,h,_c(col),alpha])

func _ring(x:float,y:float,radius:float,col:String,width:float=1.0,alpha:float=1.0):
	_s.append('<circle cx="%.1f" cy="%.1f" r="%.2f" fill="none" stroke="%s" stroke-width="%.2f" opacity="%.3f"/>'%[x,y,radius,_c(col),width,alpha])

func _star(x:float,y:float,k:float,ink:String=CITRON,alpha:float=1.0):
	_group(x,y,k,0,alpha)
	_path("M0-10 Q1-1 7 0 Q1 1 0 10 Q-1 1-7 0 Q-1-1 0-10",ink)
	_end()

func _stars(count:int,ceiling:float,col:String):
	for i in count:
		var x=_r(0,1920)
		var y=_r(0,ceiling)
		var k=_r(.4,2)
		_oval(x,y,k,k,col,_r(.4,.85))
		if i%12==0:
			_oval(x,y,14*k,14*k,"@lamp",.50)
			_star(x,y,k*.6,col)

func _pines(x:float,y:float,k:float,color:String,glint:String):
	_group(x,y,k,_r(-10,10))
	_path("M-4 0L1-31 -5-66 5-37 8-17 4 0M0-27L24-40 5-25M2-19L-26-29 1-16",color)
	for pt in [[-8,-64,15],[12,-44,24],[-21,-35,19],[-3,-27,12]]:
		var r=pt[2]
		_oval(pt[0],pt[1],r,r*.32,color)
		_oval(pt[0]-r*.23,pt[1]-r*.2,r*.69,r*.38,color)
		_stroke("M%d %dq%d -8 %d -2"%[pt[0]-r,pt[1],r*.6,r*1.1],glint,1.6,.78)
	_end()

func _ridge(y:float,depth:float,ink:String,light:String,shade:String,offset:float=0):
	var pts=[]
	var x=-60.0
	var contour="M-80 477"
	while x<1990:
		var height = depth*(.5+.26*sin(.014*x+offset)+.17*sin(.03*x+.7+offset)+.09*cos(.049*x))
		var gorge = maxf(0,.98-absf(x-947)/355.0)
		var py=minf(454,y-height*(1.0-gorge*.80)+_r(-.065,.065)*depth)
		pts.append(Vector2(x,py))
		contour+=" L%d %d"%[x,py]
		x+=_r(8,26)
	_path(contour+"L2010 478Z",ink)
	for i in range(1,pts.size()-1):
		var a=pts[i]
		var b=pts[i+1]
		var sign_dir=1 if a.x<940 else -1
		var dx=sign_dir*_r(5,58)
		var h=minf(461-a.y,_r(.4,1.2)*depth)
		var highlight = b.y>a.y if sign_dir==1 else b.y<a.y
		var color = light if highlight else shade
		_path("M%d %dL%d %dL%d %dL%d %dL%d %dZ"%[a.x,a.y,b.x,b.y,b.x+dx*.45,a.y+h*.4,a.x+dx,a.y+h,a.x+dx*.3,a.y+h*.45],color,"",0,_r(.13,.48))
		if i%3!=0:
			_line(a.x,a.y,b.x,b.y,light,.9,.56)
			_line(a.x+3,a.y+5,a.x+dx*.65,a.y+h*.61,color,1.1,.65)
		if pts[i-1].y>a.y and b.y>a.y and _rng.randf()<.43:
			_pines(a.x,a.y+2,_r(.13,.44),ink,light)

func _wisps(x:float,y:float,k:float,col:String,edge:String,alpha:float,flip:bool=false):
	_group(x,y,k,0,alpha,flip)
	_path("M-245 6 Q-207 6-168 0C-167-13-141-26-117-20C-110-42-74-45-59-37C-55-67 5-67 21-37C44-42 67-31 63-17Q78-25 95-10Q144-12 211 3L108 6Q69 18-13 12Q-98 9-132 12Z",col)
	_stroke("M-185 0Q-167-3-151-2Q-132-8-116-5C-99-22-84-25-61-23Q-62-32-49-43C-23-59-4-38-23-31Q-42-29-31-38M-14-43Q0-47 12-26Q53-34 65-11Q91-4 166 0",edge,2.3,.75)
	_stroke("M-196 3Q-134-1-88 3M-32-5Q24-12 71-3M-115 15Q7 2 177 12",edge,1.6,.75)
	_end()

func _waves(glint:String,deep:String,center:float,glow:String):
	_rect(0,449,1920,357,"@sea")
	_oval(center,444,383,237,glow,.72)
	for i in 420:
		var x=_r(0,1920)
		var y=_r(452,635)
		var w=_r(11,86)
		_path("M%d %dq%d -4 %d 0t%d 0l%d 3q%d -2 %d 1Z"%[x,y,w*.18,w*.42,w*.58,-w*.7,-w*.2,-w*.3],glint if i%4==0 else deep,"",0,_r(.1,.36))
	for i in 108:
		var y=_r(449,618)
		var w=_r(2,32)*(1.5-(y-449)/175.0)
		var x=center+_rng.randfn(0,22+(y-450)*.48)
		_line(x-w,y,x+w,y+_r(-.9,.9),glint,_r(.7,3.3),_r(.24,.91))
	for i in 16:
		var x=_r(0,1920)
		var y=_r(505,685)
		if absf(x-center)<180:
			continue
		_group(x,y,_r(.3,.94),_r(-5,5),.57)
		_path("M-152 15C-88 13-47-6-13-18Q12-26 15-13Q2-18-2-12Q15-6 30 1Q52 10 120 16L16 25Z",deep)
		_stroke("M-143 15C-82 8-40-17-12-20Q15-24 17-13C9-18-4-12 7-8Q24-5 27 0Q43 10 82 12M-108 16Q-19-19-12-11M0 2Q25 10 51 14",glint,2.1,.81)
		_end()

func _terrace(shadow:String,glint:String):
	_path("M-5 596l76-17 48-1 22 7 79-6 58 10 142-8 231 13 131-5 150 5 102-4 231 5 125-10 160 6 81-7 51 2 64-8 52 6 120-7 88 4v240H-5Z","@deck",shadow,6)
	for row in range(6):
		var y=604+row*row*7.5
		var depth=6+row*7
		_stroke("M0 %dQ240 %d 496 %dT960 %dT1430 %dT1920 %d"%[y,y-5,y+3,y,y+2,y],shadow,2+row*.55,.9)
		var x=_r(-180,35)
		while x<1920:
			var nx=x+_r(95,303)
			var px=nx+(nx-960)*depth/520
			_line(x+7,y+3,nx-7,y+3,glint,_r(.8,2),_r(.18,.57))
			_stroke("M%d %dl8 3L%d %d"%[nx,y,px,y+depth],shadow,2,.82)
			_path("M%d %d l-17 -1 -16 6 -21 -2 -39 6 41 0 12 2 21-4 19 0Z"%[nx-2,y+9],shadow,"",0,.42)
			x=nx
	for i in 180:
		var x=_r(10,1910)
		var y=_r(602,795)
		_line(x,y,x+_r(2,66),y+_r(-2.2,2.2),glint if i%3==0 else shadow,_r(.6,2.6),_r(.19,.61))
	for side in [false,true]:
		_group(1920 if side else 0,0,1,0,1,side)
		for i in 14:
			var x=_r(-55,310)
			var y=512+x*.27+_r(0,72)
			_group(x,y,_r(.4,1.0),_r(-8,8))
			_path("M-91 74L-71 7-39-24 1-30 27-5 66 4 85 33 141 45 163 81Z",shadow)
			_path("M-80 55L-71 7-39-24 1-30-16-6 10 14-32 24-58 53Z","@cliff")
			_path("M-39-24L1-30 13-21-3-24-21-18-38-14-68 4Z",glint,"",0,.48)
			_stroke("M2-26L28 1 64 6L79 23 M-44-9L-56 8 L-39 4L-66 42M88 35L131 46",glint,1.4,.45)
			_end()
		_end()

func _lantern(x:float,y:float,k:float):
	_group(x,y,k)
	_oval(0,4,58,64,"@lamp",.91)
	_line(0,-44,0,-20,"632d2d",3)
	_path("M-4 20L-5 37L-1 43L1 35L2 45L6 39L4 19Z","c34b38")
	_oval(0,0,19,24,"@glass")
	_stroke("M-6-22Q-22 0-6 22M5-22Q21 0 5 22M-15-13Q-1-7 15-13M-15 13Q-1 18 15 13","a33a2d",1.4)
	_rect(-11,-24,22,5,"522c32")
	_rect(-10,20,20,6,"572932")
	_line(-8,25,8,25,"fab356",1.8)
	_end()

func _roof(k:float,y:float,trim:String):
	_group(0,y,k)
	_path("M-106-31Q-78-10-53-32L-25-49 25-49Q78-13 105-33L93-17 60-2 0 3-84-11Z","@tile","141b2c",3)
	_path("M-104-27Q-61-4-4-21Q31-4 102-29L79-7Q9 14-77-5Z","17233d")
	for i in range(-6,7):
		var j=i/6.0
		_stroke("M%.1f -47L%.1f %d"%[j*26,j*71,-17-5*j*j],trim,1.3,.32)
		_oval(j*75,-10-6*j*j,2,2,trim,.83)
	_stroke("M-108-35Q-102-18-83-20Q-37-7-1-16Q31-9 89-24Q103-22 108-37M-40-53Q0-46 39-53",trim,2.3)
	_stroke("M-83-9Q0 10 81-11",trim,1.3,.75)
	_path("M-4-49L0-72 4-49Z",trim)
	_oval(0,-57,4,4,trim)
	_end()

func _house(x:float,y:float,k:float,levels:int,trim:String,wall:String,window:String):
	_group(x,y,k)
	for floor_i in levels:
		var at=-floor_i*68.0
		_group(0,at,1.0-floor_i*.065)
		_rect(-72,-63,144,69,"17223a")
		_rect(-68,-61,136,57,wall)
		for j in range(-2,3):
			var wx=j*25
			_rect(wx-9,-44,18,28,window if _rng.randf()>.21 else "1b243c")
			_rect(wx-1,-44,2,30,wall)
			_line(wx-9,-37,wx+9,-37,wall,2)
			_line(wx-9,-22,wx+9,-22,wall,1.5)
			_line(wx-12,-50,wx-12,-4,trim,1.6,.86)
		_rect(-85,-10,169,10,"15223a")
		_rect(-83,-12,166,3,trim)
		_line(-76,-23,76,-23,trim,2.5)
		for j in range(-4,5):
			_line(j*18,-10,j*18,-23,"472b31",3)
		_roof(.98,-54,trim)
		if k>.45 and floor_i==0:
			_lantern(-75,-28,.5)
			_lantern(75,-28,.5)
		_end()
	_end()

func _bridge(x:float,y:float,k:float,wall:String,top:String):
	_group(x,y,k)
	for dir in [-1,1]:
		_group(0,0,1,0,1,dir<0)
		_rect(169,7,109,18,wall)
		_path("M156 27L156 21 167 15 179 15 186 10 207 4 222 -8 258 -3 263 8 305 21 321 28Z",wall)
		for n in 5:
			_rect(161+n*17,10,11,27,wall,.60)
			_line(166+n*17,15,170+n*17,35,top,1.5,.48)
		_line(153,30,319,30,wall,5,.7)
		_line(200,33,296,33,top,2.4,.7)
		_line(155,39,235,39,wall,3,.42)
		_stroke("M60 21h29M65 26h21M62 32h25",wall,3,.52)
		_end()
	_path("M-248 18L-222-9 Q0-169 222-9L248 18L142 20Q142-50 89 1L83 18H61Q0-135-61 18H-87Q-112-47-142 18Z",wall,INK,3)
	_stroke("M-248 10Q0-189 248 10M-230 11Q0-175 230 11M-61 18Q0-135 61 18M-139 19Q-110-44-87 16M87 17Q118-48 140 18",top,2.2,.89)
	_stroke("M-245-8Q0-215 245-8",wall,6)
	_stroke("M-245-8Q0-218 245-8",top,2.4)
	_stroke("M-185-3L-158-3L-166-18L-144-21M-137-17L-151-27L-135-32M-92-8L-105-34L-94-45M-10-67H12M75-23L122-32M113-48L87-43L79-55M143-19H163L153-26M162-15L149-4H183",top,1.8,.54)
	for j in range(-7,8):
		_group(0,14,1,j*10)
		_line(0,-72,0,-89,top,1.8,.55)
		_end()
	_oval(0,-74,10,9,top,.4)
	for i in range(-9,10):
		var px=i*25
		var py=-87+px*px*.00152
		_rect(px-2,py-29,5,32,wall)
		_oval(px,py-29,4,4,top)
		if i%3==0:
			_lantern(px,py-42,.4)
	_end()

func _gunwale(x:float,y:float,k:float,flip:bool):
	_group(x,y,k,0,1,flip)
	for j in 5:
		var waterline=12+j*5
		_line(-121+j*11,waterline,114-j*15,waterline+1,"442134",6-j,.59-j*.09)
		_line(-98+j*13,waterline+1,34-j*18,waterline+2,CITRON,1.4,.68-j*.09)
	_path("M-164-47Q-43-11 118-36 Q165-39 166-68Q201-27 110-10Q61 19-119 7Z","442538","12192c",5)
	_stroke("M-166-49Q-52-15 122-37 Q166-43 166-69M-144-22Q-80-6 129-25M-122-2Q-66 7 81-3","efb068",3)
	for j in range(-4,5):
		var xx=j*24
		_line(xx-4,-25,xx,-5,"1b263c",4)
		_oval(xx+8,-14,3,3,"f1b367")
	_path("M-142-41L-147-77H45L61-36Z","7e3934",INK,3)
	_rect(-143,-69,181,24,"@glass")
	for i in 15:
		_line(-142+i*13,-72,-138+i*13,-39,"512933",4)
	_path("M-172-75L-140-103H36L63-78Z","@tile",INK,3)
	_stroke("M-173-78Q-95-70 65-79","fbbb66",3)
	for mast in [[0,-223,1.0],[80,-157,.62]]:
		_group(mast[0],0,mast[2])
		_line(0,-40,-4,-250,"302231",7)
		_path("M-5-247Q29-267 78-238Q58-228 67-214L3-230Z","af3132")
		_path("M4-230Q88-196 98-86L5-66Q-32-112 4-230Z","@sail","652e34",3.4)
		_path("M26-219L61-82 34-75 14-201Z","ffc56d","",0,.42)
		for i in range(1,7):
			var ht=i*22
			var left=-.16*ht+ht*ht*.00094
			var rt=11+1.08*ht-ht*ht*.00341
			_stroke("M%d %dQ8 %d %d %d"%[left,-232+ht,-223+ht,rt,-222+ht*.96],"843c31",2.7)
			_line(left,-230+ht,rt,-221+ht*.96,"ffba65",1.3,.9)
		_stroke("M-3-236L-76-69M-3-236L130-51","342739",2.4)
		_stroke("M-3-247L-49-72M-3-214L106-65M43-76L26-217","ffd696",1.2,.76)
		_end()
	for j in 5:
		_lantern(-135+j*41,-59,.31)
	_end()

func _harbour():
	_oval(1030,315,720,546,"@sun",.90)
	_stars(73,182,"ffd99d")
	for p in [[278,196,1.3],[176,228,1.2],[487,238,.78],[1312,142,1.12],[1429,118,.7],[1633,174,.71],[898,112,.75]]:
		_wisps(p[0],p[1],p[2],"b76b6f","ffd692",.68)
	for i in 39:
		var x=_r(0,1900)
		var y=_r(60,335)
		_stroke("M%d %dq%d %d %d -7"%[x,y,_r(20,89),_r(-8,10),_r(180,340)],"ffd28a",_r(.5,2),_r(.18,.45))
	_oval(1030,320,91,91,"fff7c0")
	_ring(1030,320,101,"fff8c7",1.7,.7)
	_ring(1030,320,124,"fff4bd",1.2,.35)
	_wisps(1140,302,.89,"f4ae6f","fff1bb",.68)
	_wisps(805,360,1.8,"ffcd92","fff7d8",.9)
	_ridge(425,196,"d28876","fde09d","984f6b",2.7)
	_ridge(457,173,"966078","ffc27b","673e5a",4.4)
	for bird in [[811,207,1.2],[877,237,.89],[901,182,.6],[1234,201,1.23],[1185,229,.64],[858,296,.74],[1318,217,.55]]:
		_group(bird[0],bird[1],bird[2],_r(-18,20))
		_path("M-22-4Q-4-6 0 2Q9-9 21-6Q5-2 0 9Q-9 1-22-4","55384e")
		_end()
	_waves("ffe4a0","492c51",1030,"@sun")
	# 岛镇依山而建。屋檐的浅色轮廓让缩小的房子仍可辨认。
	_path("M0 394Q211 333 316 368L489 329 527 289 558 303 588 291 618 293 634 321 692 342 739 371 821 385 860 421 943 461 554 501 0 493Z","@cliff")
	for p in [[548,306,.48,5],[680,354,.41,2],[481,348,.45,3],[750,397,.44,3],[834,430,.38,2],[359,377,.52,2],[575,393,.53,2],[647,406,.55,1],[448,437,.68,2],[760,459,.38,2],[310,478,.85,3],[555,467,.64,2],[647,469,.49,1]]:
		_house(p[0],p[1],p[2],p[3],"faaf5f","973b33","@glass")
	for tree in [[388,338],[498,307],[595,319],[725,394],[603,454],[328,440],[789,460]]:
		_pines(tree[0],tree[1],_r(.5,1.1),"3a2d45","de7b4e")
	_path("M1206 441L1265 377 1320 338 1351 340 1372 304 1394 332 1517 348 1746 313 1920 355V461H1205Z","66405b")
	for p in [[1340,380,.38,4],[1466,405,.52,3],[1259,428,.43,1],[1297,436,.41,1],[1410,448,.5,2],[1666,443,.71,2]]:
		_house(p[0],p[1],p[2],p[3],"fdad61","963f38","@glass")
	for j in 62:
		var x = _r(280,816) if j<46 else _r(1181,1666)
		_line(x,455,x+_r(-8,8),_r(461,542),"ffc774",_r(1,4),_r(.18,.45))
	_bridge(693,495,.88,"3e2b43","ef9060")
	_bridge(1305,455,.55,"4e3547","ffbd68")
	_house(906,508,.375,1,"fecd87","922a37","@glass")
	_house(1175,459,.34,1,"fed888","83362e","@glass")
	for i in range(12):
		var a=572+_r(-45,45)
		var x=480+i*22
		_line(x,527,x+_r(33,58),527+_r(0,2),"f8c172",1.7,.46)
		_line(x+820,a,x+850,a-1,"e7af68",1.6,.59)
	_gunwale(1018,474,.38,false)
	_gunwale(1180,508,.27,true)
	_gunwale(1599,565,1.52,true)
	_gunwale(398,561,.58,false)
	_terrace("151f36","df955d")
	# 近处水阁与石岸。
	_house(83,512,1.8,3,"f5ae57","933333","@glass")
	_group(45,580,2.1)
	_rect(-51,-230,58,230,"272739")
	_rect(-11,-208,12,208,"963f36")
	_rect(-8,-208,3,208,"ff9961")
	_rect(86,-200,16,212,"642c34")
	_rect(86,-200,3,199,"ee8157")
	_roof(1.56,-199,"f1ac65")
	for i in range(6):
		_line(20*i,0,20*i,-27,"272037",4)
	_line(1,-29,135,-29,"3d2534",9)
	_line(2,-31,132,-31,"eaaa56",2.4)
	_lantern(44,-146,1.24)
	_lantern(118,-167,.84)
	_end()
	_stroke("M280 143Q457 403 681 340M1666 187Q1748 312 1963 244","36233e",3.2)
	_stroke("M1665 198Q1714 219 1778 212M1769 212L1763 307","382438",2.8)
	for j in 7:
		var u=(j+1)*.119
		var pos=Vector2(280,143).bezier_interpolate(Vector2(398,316.33),Vector2(531.67,382),Vector2(681,340),u)
		var sz=1.1-j*.11
		_lantern(pos.x,pos.y+40*sz,sz)
	for j in 4:
		var u=(j+1)*.18
		var pos=Vector2(1666,187).bezier_interpolate(Vector2(1720.67,270.33),Vector2(1819.67,289.33),Vector2(1963,244),u)
		var sz=.8+j*.19
		_lantern(pos.x,pos.y+40*sz,sz)
	for i in 18:
		_oval(_r(200,1853),_r(484,609),_r(1,4),1.8,"fcb556",.8)


func _jelly(x:float,y:float,k:float,angle:float,pink:bool=false):
	_group(x,y,k,angle)
	var tint="ffcfee" if pink else "b8ffff"
	var rim="ff8aca" if pink else "78e1fa"
	var light="@violet" if pink else "@jelly"
	var base="793979" if pink else "1175af"
	_oval(0,18,128,150,light,.33)
	for i in range(-5,6):
		var px=9*i
		var n=_r(40,166)*(1-.025*absf(i))
		var bend=_r(2,19)
		var dx=px+_r(-48,14)
		var body="M%.1f 9C%d 44 %d %d %d %d S%d %d %d %d Q%d %d %d %d"%[
			px,px+bend,px-bend,n*.26,px,n*.54,
			dx,n*.77,dx-3,n*.94,dx-5,n,dx+3,n+10]
		_stroke(body,rim,_r(1.3,4),.5)
		_stroke(body,tint,_r(.7,1.8),.75)
		if i%3==0:
			_oval(dx+3,n+11,3.5,5,tint,.94)
			_oval(dx+3,n+11,14,19,light,.64)
	for i in [-1,0,1]:
		_group(i*20,0,.84+_r(0,.25))
		_path("M-3 16C-26 52 33 56-6 76C-28 93 14 99-19 124C31 102-8 91 6 83C43 58-10 37 13 23Z",tint,rim,1,.55)
		_end()
	_path("M-68 14C-63-80 60-94 71 9Q61 4 45 14Q29 25 13 17Q-3 10-21 19Q-37 25-54 16Q-63 9-68 14Z",base,tint,2.4,.78)
	_oval(0,-6,65,54,light,.8)
	_oval(-11,-27,21,10,tint,.21)
	_path("M-65 6Q-61-49-5-56Q-23-49-27-39Q-54-24-65 6",tint,"",0,.45)
	_stroke("M-65 13Q-45-45 0-57M-36 18Q-32-33 0-57M-2 16Q7-39 0-57M37 18Q43-34 0-57M62 8Q59-32 0-57",tint,1.4,.75)
	_stroke("M-61-7Q-37 0-27-6Q-10 5 2-6Q25 3 36-7Q49-1 63-8M-48-31Q0-17 51-33",tint,1.2,.6)
	for i in 9:
		_oval(-56+i*14,8+_r(-4,4),_r(1.3,3.3),2.4,tint,.9)
	_oval(4,0,26,29,light,.99)
	_star(3,-6,1.1,"fffbd5")
	_end()

func _wisteria(x:float,y:float,k:float,angle:float=0.0):
	_group(x,y,k,angle)
	var length=_r(93,180)
	_stroke("M3 0Q-12 54 0 "+str(int(length)),"7c5693",1.3,.83)
	var parts=PackedStringArray()
	var bright=PackedStringArray()
	var dark=PackedStringArray()
	for j in 19:
		var t=j/19.0
		for a in [-1,1]:
			var px=a*_r(2,17)*(1-t)-3*sin(t*3)
			var py=t*length+_r(-4,3)
			var w=_r(13,20)*(1.0-.73*t)*a
			var petal="M%.1f %.1fq%.1f %.1f %.1f %.1fq%.1f %.1f %.1f %.1fz"%[px,py,w*.9,absf(w)*-.28,w*.86,absf(w)*1.22,-w*.84,absf(w)*.18,-w*.86,-absf(w)*1.22]
			if j<8 and _rng.randf()>.62:
				dark.append(petal)
			elif j>10 or _rng.randf()<.23:
				bright.append(petal)
			else:
				parts.append(petal)
	_path("".join(dark),"4a347b")
	_path("".join(parts),"@bloom")
	_path("".join(bright),"@lilac")
	_end()

func _leafy_bough(flip:bool):
	_group(1920 if flip else 0,0,1,0,1,flip)
	_path("M-6-4V331Q76 188 285 181T515 122Q557 86 644 94Q614 61 561 43L554-4Z","201b40")
	_path("M-15 164Q163 170 314 132Q620 34 730 76Q561 8 363 86L299 101Q126 114-15 88Z","3c2658")
	_stroke("M-26 235Q140 140 310 147T653 82M-9 217Q197 133 296 140T493 97","88509a",3,.84)
	_stroke("M214 131Q409 260 492 113M433 91Q568 207 633 65","402456",5.5)
	_stroke("M191 126Q390 265 491 110M407 98Q568 234 650 59","c57ace",1.7,.8)
	for j in 24:
		var x=_r(4,610)
		var y=183-(x*.2)+cos(x*.017)*12
		_wisteria(x,y,_r(.5,1.32),_r(-15,14))
	for i in 14:
		var x=_r(-45,681)
		var y=138-x*.136
		_group(x,y,_r(.43,1.05),_r(-15,27))
		_path("M-16 18Q23-14 38-5Q6 17-16 18M-14 13Q1-28 22-38Q19-6-14 13M-10 25Q6-7-58-12Q-35 19-10 25","354277","5a5482",1)
		_stroke("M-20 17Q-1 2 29-4M-20 16Q-9 3-8-6","bc89cd",1.3,.7)
		_end()
	_end()

func _moon_gate():
	_group(960,423)
	_ring(0,0,257,"332644",44)
	_ring(0,0,257,"625176",33)
	for r in [233,245,271,278]:
		_ring(0,0,r,"efae94",2)
	for i in range(-15,16):
		_group(0,0,1,i*8)
		_path("M-17-267H17V-251H-10V-261H0","none","ce8b92",2)
		if i%3==0:
			_path("M0-287L10-279 0-266-10-279Z","c26c86","ffd5ba",2)
		_end()
	for side in [false,true]:
		_group(0,0,1,0,1,side)
		_path("M-279-53H-397L-409 155H-222L-205 103-247 59Z","@tile","241b39",5)
		_rect(-366,-49,62,190,"662952")
		_rect(-356,-49,42,195,"@silk")
		_rect(-358,-49,3,183,"efa08e")
		_rect(-324,-49,3,183,"c96382")
		_rect(-283,-27,14,177,"753166")
		_rect(-284,-27,2,177,"f4ab96")
		_rect(-417,-57,158,13,"322440")
		_rect(-412,-53,148,4,"fac692")
		_group(-334,-45,.92)
		_roof(.99,-9,"ffd398")
		_lantern(-71,31,.56)
		_lantern(60,30,.6)
		_end()
		_path("M-242-72Q-395-81-452-183L-495-85Q-363-11-242-72","@silk","e885a1",2)
		_stroke("M-252-73Q-394-78-457-152M-255-70Q-367-47-481-106","f28c92",1.8)
		_path("M-150-209C-171-118-256-78-311-48Q-287-14-308 92L-333 69-358 96Q-325 36-330-52Q-221-150-231-211Z","@silk","ffafab",2)
		_stroke("M-164-190Q-207-115-325-52Q-306-18-339 67M-173-194Q-228-122-310-55M-323-30Q-303-10-320 71","ffacad",2.8,.78)
		_path("M-348-50Q-328-61-295-51V-40Q-321-47-347-37Z","e6a270")
		for i in 9:
			var x=-272+i*21
			_wisteria(x,-sqrt(maxf(1,273*273-x*x)),_r(.22,.62),_r(-18,11))
		_end()
	_path("M0-313L13-289Q46-294 75-272Q27-276 14-256L0-246-14-256Q-39-278-75-272Q-44-295-15-289Z","792d67","e9aa98",2.4)
	_star(0,-278,2.6,"ffdea3")
	_end()

func _opera():
	_stars(178,405,"e7d6ff")
	_oval(962,302,695,465,"@violet",.74)
	_oval(959,297,102,102,"fff1d2")
	_ring(959,297,116,"ffe4b5",1.9,.94)
	_ring(959,297,148,"dfb7df",1,.87)
	_oval(963,292,190,190,"@sun",.47)
	for p in [[385,240,1.63],[661,310,.88],[1143,304,1.34],[848,342,.7],[1495,261,1.56]]:
		_wisps(p[0],p[1],p[2],"974e97","ffd2cb",.54)
	_ridge(422,227,"715286","f7b5c4","4b4774",.75)
	for i in 9:
		var x=_r(136,1826)
		if absf(x-960)>240:
			_house(x,_r(346,415),_r(.23,.49),_at([1,2,3]),"d697b7","5f3d6a","@glass")
	_ridge(467,192,"35426c","dc94b8","413060",2.45)
	_house(967,428,.54,3,"fec797","962558","@glass")
	_house(1025,438,.28,2,"ffc09a","803861","@glass")
	_house(899,438,.29,1,"ffb396","853966","@glass")
	for i in 5:
		_pines(843+i*58,443,_r(.33,.71),"392753","db7caf")
	_waves("ecb8fe","283060",954,"@violet")
	_oval(950,425,400,73,"@violet",.29)
	for x in [369,566,1319,1550]:
		_group(x,20,_r(.5,.96),180,.81)
		_house(0,0,1,3,"dbb2bc","5e295c","@glass")
		_end()
	for i in 10:
		var x=_r(70,1805)
		if absf(x-960)<196:
			x+=301
		_jelly(x,_r(110,434),_r(.18,.41),_r(-28,36),i%2==0)
	_moon_gate()
	_bridge(954,544,1.0,"343053","dc84a3")
	for i in 7:
		if i==3:
			continue
		var x=28+i*297
		for j in range(-2,3):
			_rect(x-3+j*22,507,8,73,"342040")
			_rect(x-3+j*22,508,2,65,"f8c997",.62)
		_house(x,507,.66,1,"ee9b8c","8c4366","@glass")
	_terrace("0e1631","996098")
	for side in [false,true]:
		_group(1920 if side else 0,0,1,0,1,side)
		_path("M0 333Q98 464 561 515L561 543Q191 474 0 408Z","4a2649")
		_stroke("M-1 334Q183 473 561 515M0 404L560 541","e49299",3.4)
		_stroke("M-18 368Q245 554 551 520","ffc99b",3)
		for i in range(8):
			var x=35+i*70
			var y=404+i*12
			_line(x,y-6,x,585,"401d39",10)
			_lantern(x,y+37,.32+i*.03)
		_rect(66,0,54,589,"@silk")
		_line(111,0,111,571,"ffa487",4.8)
		for j in 6:
			_stroke("M%d 0Q%d 259 152 387Q156 525 %d 600"%[142+j*20,191+j*15,97+j*20],"993d67",16)
		_stroke("M219 0Q273 237 166 390Q174 514 217 624","ffa98e",5)
		_lantern(241,376,1.60)
		_end()
	_leafy_bough(false)
	_leafy_bough(true)
	_jelly(783,337,.70,-17,false)
	_jelly(1177,318,.59,24,true)
	_jelly(1445,259,1.01,13,false)
	_jelly(147,264,1.32,17,true)
	_jelly(1754,314,1.6,-15,false)
	for i in 104:
		var x=_r(0,1920)
		var y=_r(221,638)
		_path("M%d %dq-10 -6-9 1q5 7 9-1"%[x,y],_at(["e698d6","f6b0cb","f9e0f3"]),"",0,_r(.22,.7))


func _constellations():
	for branch in range(8):
		var x=branch*246.0+_r(-20,85)
		var y=_r(38,204)
		var prev=Vector2(x,y)
		for i in _rng.randi_range(4,8):
			x+=_r(19,70)
			y=clampf(y+_r(-93,94),24,385)
			_line(prev.x,prev.y,x,y,"c1f3ff",1.1,.47)
			prev=Vector2(x,y)
			var r=_r(1.5,3.5)
			_oval(x,y,r*7,r*7,"@jelly",.48)
			_oval(x,y,r,r,"f9f9d2")
			if i%3==1:
				_ring(x,y,r+3,"ebdcba",.9,.65)
				_star(x,y,_r(.7,1.2),"ffdd92",.94)

func _astrolabe():
	_group(963,342)
	_oval(0,0,372,369,"@blue",.78)
	_oval(0,0,250,250,"0c2451",.59)
	for c in [[292,1,"f1cd81"],[263,1,"d4936d"],[253,6,"935943"],[251,3,"f6d589"],[238,1.2,"ffd682"],[213,3,"ffd682"],[209,8,"583f46"],[206,2,"fcdf98"],[169,1.5,"fbbe7c"],[148,1,"fbbe7c"],[92,2,"ffd486"],[88,1,"ffc570"]]:
		_ring(0,0,c[0],c[2],c[1],.86)
	for i in 144:
		_group(0,0,1,i*2.5)
		_line(0,-235,0,-219 if i%3==0 else -229,"ffd791",2.7 if i%3==0 else 1.4,.85)
		if i%12==0:
			_path("M0-271L12-251 0-225-12-251Z","8c6449","edbc67",2.6)
			_path("M0-262L6-249 0-239-6-249Z","fff0b6")
			_star(0,-271,1.4)
			_stroke("M-8-210L0-188 9-211M-2-198L0-96 3-194","f8d997",1.4,.67)
			_oval(0,-168,4,4,"e3b97d")
		if i%12==6:
			_star(0,-249,.9,"ffe895")
			_ring(0,-184,9,"e4b570",1.9)
			_oval(0,-184,4.5,4.5,"ffe4aa")
		if i%6==3:
			_path("M-4-178L0-188 4-178 0-172Z","ffc273","754634",.7,.76)
			_stroke("M-6-163L-11-157 -5-152M6-163L11-157 5-152M1-163L0-156","f2c66b",1.7,.91)
		_end()
	for alpha in [22,-26]:
		_group(0,0,1,alpha)
		_stroke("M-334 0a334 94 0 1 0 668 0a334 94 0 1 0-668 0","de9f48",6,.72)
		_stroke("M-338 0a338 97 0 1 0 676 0a338 97 0 1 0-676 0","ffe7a7",1.7,.93)
		_oval(-327,-29,38,38,"@lamp",.62)
		_oval(-327,-29,9,9,"fff2bb")
		_ring(-327,-29,14,"f6ce93",1.9)
		_end()
	for i in 8:
		_group(0,0,1,45*i+9)
		_path("M0-134Q16-61 38-25L0-32-36-20Q-13-62 0-134","674744","ffcf78",1.6,.72)
		_path("M0-128L0-62 29-31Z","f9c879")
		_end()
	_oval(0,0,180,180,"@lamp",.93)
	_ring(0,0,53,"fff6d8",2.5)
	_ring(0,0,47,"fff6d8",1.1)
	_star(0,0,4.3,"fffada")
	_oval(0,0,25,26,"fff7bb")
	_oval(9,-5,20,20,"f6ae61")
	_star(9,-3,1.7,"fffbe1")
	_end()

func _growing_coral(x:float,y:float,k:float,col:String,light:String,flipped:bool=false):
	_group(x,y,k,0,1,flipped)
	_path("M-13 0C-5-27-21-50-50-60Q-57-75-74-84Q-60-83-55-77Q-57-102-46-113Q-52-68-33-67L-24-91-19-89Q-30-52-13-50L-10-79-32-123-20-129-11-111-2-146 0-109 9-106 7-84 2-36Q33-51 31-70Q23-76 15-112L24-106 31-86Q42-105 46-134Q59-105 39-79L39-66Q59-76 69-101Q81-91 58-62L12-23 6 5Z",col)
	_stroke("M-6-14Q0-74-44-64M-6-58Q-3-111-25-117M5-30Q52-70 41-99M26-49L63-82",light,3.4,.85)
	_end()

func _whale_skull():
	_group(-44,-7)
	_oval(347,397,469,296,"@blue",.35)
	_path("M-22 437Q80 335 178 296L192 212Q296 127 391 181L476 235 653 261 785 338 731 374Q521 382 395 422L348 495 260 516 81 453Z","101d42","274764",4)
	# 扇形鲸须藏在下颌后面，保留一道深蓝的口腔阴影。
	for j in 38:
		var x=379+j*9
		var y=330+.0012*(x-483)*(x-483)
		var w=_r(5,10)
		var h=maxf(9,98-(x-380)*.19+_r(-16,11))
		_path("M%d %dl%d 0 -24 %dZ"%[x,y,w,h],_at(["56718a","7593a3","345172"]),"",0,.72)
	_path("M59 239Q61 165 123 125Q217 46 359 131L410 176 425 205Q561 220 718 275Q788 291 790 330Q796 353 771 350Q602 312 458 329Q392 336 357 381L313 395Q283 432 233 404L170 429 173 353Q122 328 132 298L82 303Z","@bone","142744",7)
	_path("M57 232Q62 180 118 130Q177 90 233 98L203 113Q246 96 294 116Q344 119 384 166Q325 128 253 147L210 162 142 170Q88 194 57 232Z","d7c796")
	_path("M165 143Q269 119 334 157Q254 145 227 176Q190 206 126 211L90 228 114 191Z","7188a2")
	_path("M304 181Q375 161 411 211L492 235 426 246 350 222 277 214Z","394d71")
	_path("M405 210Q530 227 722 282Q792 308 781 337Q711 301 667 302Q535 250 421 239Z","a8bdc4")
	_path("M397 244Q524 245 702 306L674 312Q550 294 416 296L365 321Z","345673")
	_path("M241 341Q316 332 364 253Q346 303 342 328L295 388 240 388Z","a39887")
	_path("M92 262L133 257L175 315L163 352 104 297 23 366 78 291Z","263b60")
	_path("M304 390C388 333 471 310 677 323L775 345Q454 318 336 406Z","61859c","2f466c",2)
	_stroke("M125 140Q227 39 370 152L415 204Q632 241 745 288Q796 302 785 337","f8d794",6,.94)
	_stroke("M161 354L179 330M112 273L136 267M153 193Q209 175 275 177M380 276Q459 221 695 304M416 302Q551 278 676 309M319 367Q375 312 488 310","d7d1af",3.4,.87)
	_path("M177 206Q239 166 296 207Q357 255 290 317L223 332Q148 305 155 250Z","182848","8a8d90",8)
	_path("M183 218Q242 181 291 219Q320 242 303 261L271 241 233 252 200 265 169 256Z","0c1633")
	_oval(226,247,99,91,"@blue",.55)
	_ring(230,248,43,"ffd882",3,.8)
	_ring(230,248,57,"ffd487",1.4,.67)
	_oval(230,248,39,40,"@lamp",.9)
	_star(230,248,2.2,"fff6d7")
	for j in 6:
		_oval(428+j*26,280-j*2,_r(6,11),4,"0d2b4f",.73)
	# 双层下颌和金缮裂缝。
	_path("M136 356Q192 397 228 438L295 448Q566 449 794 343C711 443 471 485 251 481L195 469 118 399Z","@bone","131e40",6)
	_stroke("M196 417Q288 517 736 377M337 468Q632 441 788 353","b6c0ae",3.8,.86)
	_stroke("M91 369L143 357Q238 453 330 436L305 454Q214 479 190 430Q167 399 91 369","7d99aa",2.6,.79)
	_path("M55 308Q87 341 147 361L122 416 79 384 58 411 46 374 3 399 9 344Z","@bone","152a4e",5)
	_stroke("M48 344L91 354 109 370 84 368 73 389","5382a0",3,.82)
	_path("M-8 208L55 180 14 249 34 265 115 190 84 243 108 271 139 312 84 318 57 289 16 302-8 336Z","@bone","15304a",4)
	_stroke("M-4 295Q73 278 90 237M10 253L54 201 10 210","ead196",2,.79)
	_stroke("M309 125L316 158 298 170 330 189 317 221M311 158L353 160 376 190M622 260L594 282 604 285 585 311M401 455L389 469 422 462","ffca71",3.1)
	_oval(339,165,60,45,"@lamp",.46)
	for j in 24:
		var x=_r(112,330)
		var y=_r(125,175)
		_line(x,y,x+_r(9,32),y-_r(2,11),"fff7d5",_r(.75,1.8),.55)
	for j in 7:
		var x=_r(337,662)
		var y=429-(x-350)*.27
		_stroke("M%d %dq18 14 2 51t-1 45"%[x,y],"91ecd9",1.5,.52)
		_oval(x+1,y+99,3,6,"67efe0",.91)
	_end()

func _spine():
	_path("M1126 396C1286 277 1305 245 1474 207Q1749 126 2018 18L2010 107Q1751 203 1528 241Q1269 284 1126 396","284c6e","0c2b44",6)
	for i in 12:
		var t=i/11.0
		var px=1182+t*643
		var py=335-t*386+t*t*174
		_group(px,py,.30+t*.91,8-t*7)
		_path("M-35-13L-12-46L2-17 45-23 58 3 32 21 -21 29-44 14Z","@bone","1b3258",3.6)
		_stroke("M-40-13L-12-46 4-21 52-27","efda99",3,.94)
		_path("M-31 4Q-183 81-136 228Q-120 311-24 367Q-119 294-102 153Q-89 72 17 21L34 6 25-18Z","@bone","0c2543",4)
		_path("M-12-1Q-167 89-135 213Q-123 278-102 297C-148 148-101 70 3 6Z","a7bcb9")
		_stroke("M-30 9C-207 129-133 298-31 357M22 16C-126 75-120 243-68 319","ddcfa2",3.4,.95)
		if i%3==1:
			_stroke("M-120 108L-103 123-116 134-101 153M-94 134L-110 129M-45 45L-53 25","ffc767",2.3,.9)
			_oval(-112,128,20,26,"@lamp",.54)
		else:
			_stroke("M-118 121L-111 137-124 146-100 168M-80 52L-69 63-46 35","918778",1.8,.71)
		for j in 3:
			var dx=_r(-30,17)
			var dy=_r(124,245)
			_line(dx,10,dx,dy,"9eb9b0",1.3,.58)
			_oval(dx,dy,17,22,"@jelly",.73)
			_oval(dx,dy,3,6,"affff3",.91)
		_end()

func _whale():
	for p in [[353,215,611,302],[1053,268,861,417],[1785,355,415,533]]:
		_oval(p[0],p[1],p[2],p[3],"@blue",.49)
	for i in 13:
		var x=_r(600,2038)
		_path("M%d -10l%d 0 -861 556 -120 27z"%[x,_r(8,188)],"62c6ee","",0,_r(.012,.048))
	for i in 15:
		var x=_r(0,1920)
		var y=_r(57,357)
		_stroke("M%d %dq487 -130 772 -81"%[x-670,y],"78dafa",_r(.6,1.2),.2)
	_stars(307,447,"d6f6ff")
	_constellations()
	_astrolabe()
	_ridge(459,130,"234370","49acc6","151b42",3)
	_waves("aef9f2","192955",958,"@jelly")
	_oval(969,471,231,211,"@lamp",.48)
	for i in 55:
		var x=_r(854,1085)
		var y=_r(460,572)
		_line(x,y,x+_r(6,61),y+_r(-1,2),"ffce70",_r(.5,3),_r(.26,.84))
	_spine()
	_whale_skull()
	# 海水拍打着鲸的下颌。远处的光压过近处的影子。
	for j in 2:
		_group(207 if not j else 1587,472+j*36,1.3 if not j else .9,0,.84,j==1)
		_path("M-93 7Q-85 2-64 1Q-37-12-1-6L38-2Q72-15 120-4L190 0 236-7Q265-3 304-18L293-9Q267 4 215 4L168 8 114 4Q59 12 9 8L-32 13-135 7Z","184b6a")
		_stroke("M-99 7Q-71 6-57 1Q-34-9-2-3L44 2 70-5M76-4Q90-7 126-1L118 1 177 2M219-4Q254-6 275-11Q249 2 213 2M16 7L72 6M105 11L184 8","91e5db",2.5,.79)
		_end()
	for i in 9:
		var x=_r(360,1560)
		var y=_r(136,574)
		if absf(x-963)<98 and absf(y-342)<78:
			x+=130
		var k=_r(.41,1.14)
		_group(x,y,k,_r(-19,18))
		_oval(0,0,42,46,"@lamp",.7)
		_path("M-11-14L11-14 9 11 -9 11Z","ffce81","e88567",1)
		_rect(-7,-10,14,16,"fffabe")
		_line(0,13,0,25,"fdc78a",1.3)
		_end()
	# 星灯和海浪的高光把上下两层连在一起。
	for i in 12:
		var px=_r(86,1830)
		var py=_r(420,567)
		_stroke("M%d %dq21 4 39 0t34 1t66 1"%[px,py],"84e8de",1.9,_r(.31,.77))
		_star(px,py,_r(.4,1.2),"a1e9ed",.78)
	_terrace("081632","396288")
	for i in 20:
		var left=i%2==0
		var px=_r(25,342) if left else _r(1590,1913)
		var s=absf(960-px)*.001
		_growing_coral(px,_r(567,725),_r(.38,1.42)*s,_at(["123956","0f2750","19577c","15547a"]),"60c4c5",left)
		_oval(px,530,83,79,"@jelly",.18)
	for i in 44:
		var x=_r(9,1816)
		var y=_r(283,610)
		var rad=_r(1,6)
		_ring(x,y,rad,"9ff3ed",1.1,.75)
		_oval(x-rad*.2,y-rad*.4,1.7,1.7,"d4fbef",.83)
