extends RefCounted
## 甲板柜台与装订簿。薄纸、铜件及导航沿用海图的绘制规范。
const Fight=preload("res://scripts/fight.gd")
const Stationery=preload("res://scripts/atlas.gd")
const DARK=Color("142b30")
const VERDIGRIS=Color("164944")
const BROWN=Color("583827")
const CLOUD=Color("fae6bc")
const INK=Color("352c23")
const STAMP=Color("a63a25")
const CREAM=Color("fff2cf")
const GOLD=Color("f4cb7a")
const LOAN=Color("c58842")
const RED=Color("cf4f32")
const MUTED=Color("c9dbca")
const DYES=[Color("953727"),Color("1c5a58"),Color("523c70"),Color("924013")]
var kit=Stationery.new()
var _prints={}
var _rings={}

func _texture(code:StringName, source:String):
	if not _prints.has(code):
		var image=Image.new()
		if image.load_svg_from_string(source)!=OK:
			return null
		image.generate_mipmaps()
		_prints[code]=ImageTexture.create_from_image(image)
	return _prints[code]

func _lantern(p,x:float,y:float,size:float):
	var tex=_texture("lantern","""<svg xmlns="http://www.w3.org/2000/svg" width="224" height="320" viewBox="0 0 224 320">
	<defs>
	<radialGradient id="o"><stop offset="0" stop-color="#ffd67b"/><stop offset="1" stop-color="#f87935" stop-opacity="0"/></radialGradient>
	<radialGradient id="a"><stop offset="0" stop-color="#fff8c4"/><stop offset=".64" stop-color="#ffb34a"/><stop offset="1" stop-color="#b73417"/></radialGradient>
	</defs>
	<ellipse cx="112" cy="151" rx="112" ry="144" fill="url(#o)"/>
	<g stroke-linejoin="round" stroke-linecap="round">
	<path d="M112 0V86M85 110Q112 58 139 110" stroke="#412315" stroke-width="8" fill="none"/>
	<path d="M112 0V86M85 110Q112 58 139 110" stroke="#e5b858" stroke-width="3" fill="none"/>
	<ellipse cx="112" cy="156" rx="60" ry="63" fill="url(#a)" stroke="#9e271c" stroke-width="5"/>
	<g fill="none" stroke="#b63c25" stroke-width="2.6">
	<path d="M89 100C53 140 50 173 89 211 M101 100Q73 155 101 214M111 100V214M123 100Q152 155 123 214M135 100C170 139 174 177 135 211"/>
	<path d="M74 111Q112 131 150 111M59 133Q113 150 165 133M55 162Q112 179 170 162M64 188Q112 205 160 188"/>
	</g>
	<path d="M78 92H146V106H78ZM78 205H146V220H78Z" fill="#552a1a" stroke="#e7aa53" stroke-width="2"/>
	<path d="M112 220l10 12-10 10-10-10Z" fill="#ffcc63" stroke="#9c390f" stroke-width="2"/>
	<path d="M106 243Q115 255 94 304L104 299 101 310 112 298 117 301 124 291 130 297Q129 249 118 243Z" fill="#c54522" stroke="#813117" stroke-width="2"/>
	<path d="M110 247L106 299M115 244L114 293M118 247L123 287" stroke="#ff9b50" stroke-width="2"/>
	</g></svg>""")
	if tex!=null:
		p.draw_texture_rect(tex,Rect2(x-size*.35,y,size*.70,size),false)

func _timber(p,top:float):
	var id="desk_m" if p.portrait else "desk_w"
	if not _prints.has(id):
		var source=PackedStringArray(['<svg xmlns="http://www.w3.org/2000/svg" width="1600" height="790"><defs><linearGradient id="w" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#965335"/><stop offset=".32" stop-color="#69412e"/><stop offset="1" stop-color="#361c20"/></linearGradient><radialGradient id="v" r=".72"><stop offset=".1" stop-color="#f6a95a" stop-opacity=".12"/><stop offset="1" stop-color="#160d1f" stop-opacity=".7"/></radialGradient></defs><rect width="1600" height="790" fill="url(#w)"/>'])
		var random=RandomNumberGenerator.new()
		random.seed=27039 if p.portrait else 9452
		for i in 8:
			var y=i*99
			source.append('<path d="M0 %dh1600" stroke="#25151a" stroke-width="5"/><path d="M0 %dh1600" stroke="#f6a466" stroke-width="2" opacity=".58"/>'%[y,y+4])
			for j in 17:
				var v=y+random.randi_range(5,94)
				var x=random.randi_range(-380,1470)
				var w=random.randi_range(120,948)
				source.append('<path d="M%d %dq%d %d %d 0t%d 0" stroke="%s" stroke-width="%d" opacity=".29" fill="none"/>'%[x,v,w*.24,random.randi_range(-12,12),w*.5,w*.5,"#d98a48" if j%3==0 else "#29121b",random.randi_range(1,3)])
			for j in 4:
				var gx=random.randi_range(-85,1557)
				var gy=random.randi_range(22,80)+y
				source.append('<path d="M%d %dq68-2 108 0c21 1 57 17 88 6q20-6 84-6m-198-2q47-1 80 0t51 0m-25-5q-40-11-70-1" stroke="#361817" stroke-width="2" opacity=".45" fill="none"/>'%[gx,gy])
		source.append('<rect width="1600" height="790" fill="url(#v)"/></svg>')
		_texture(id,"".join(source))
	var h=p.h-top
	var area=Rect2(0,top,p.w,h)
	p.draw_texture_rect(_prints[id],area,false)
	p.shade(area,Color("8b542b00"),Color("170b1dc5"))
	p.draw_rect(Rect2(0,top-14,p.w,15),Color("582c1d"))
	for j in [0,1]:
		p.line(Vector2(0,top-11+j*9),Vector2(p.w,top-11+j*9),Color("d99445"),2.1)
	for i in 15:
		var pt=Vector2(p.w*(i+.5)/15.0,top-7)
		p.dot(pt,4,Color("331f18"))
		p.dot(pt-Vector2(1.3,1),2.8,GOLD)

func _canopy(p):
	var top=84 if not p.portrait else 96
	var hero=p.v.d.hero
	var hue=DYES[hero]
	var side=p.w*.5
	for dir in [-1,1]:
		for i in 6:
			var a=Vector2(side+dir*(side-5)*i/6.0,top-10)
			var b=Vector2(side+dir*(side-5)*(i+1)/6.0,top-10)
			var c=b+Vector2(18*dir,42+pow(i+1,2)*1.53)
			var d=a+Vector2(18*dir,42+i*i*1.53)
			var e=(c+d)*.5+Vector2(0,14)
			var shade=hue.darkened((i%2)*.18)
			match hero:
				0:
					e.y+=13
					e.x+=22*dir
				1:
					e.y-=14
					shade=[Color("175056"),Color("143a42")][i%2]
				2:
					e.y+=7
					shade=[Color("602b71"),Color("43224f")][i%2]
				3:
					shade=[Color("bc4a1e"),Color("ca712a")][i%2]
			p.poly(PackedVector2Array([a,b,c,e,d]),shade)
			var center=(c+d)*.5-Vector2(0,14)
			match hero:
				0:
					kit._small_mark(p,center,16,kit.METAL[hero])
				1:
					for k in [.18,.50,.82]:
						var stud=c.lerp(d,k)-Vector2(0,12)
						p.dot(stud,5,Color("713315"))
						p.dot(stud-Vector2.ONE,3.2,GOLD)
				2:
					kit._lanyard(p,e,e+Vector2(0,18+i*3),15)
					p.diamond(e+Vector2(0,19+i*3),6,kit.METAL[hero])
				3:
					if i%2==0:
						kit._small_mark(p,center,15,Color("ffdd81"))
					else:
						p.dot(center,11,GOLD)
						p.draw_rect(Rect2(center-Vector2.ONE*4,Vector2.ONE*8),shade)
			p.line(c,e,GOLD,2.5)
			p.line(e,d,GOLD,2.5)
			p.line(c-Vector2(0,7),e-Vector2(0,7),Color("d68b55"),1.6)
			p.line(e-Vector2(0,7),d-Vector2(0,7),Color("d68b55"),1.6)
			p.dot(e+Vector2(0,5),4.5,GOLD)
			p.line(a,d,Color("3d1915"),2)
			p.line(a+Vector2(4,0),d+Vector2(4,0),Color("be5b39"),2)
		if hero==3:_lantern(p,side+dir*(side-171),top+35,125)

func _back(p,kind:String):
	var area=Rect2(0,0,p.w,p.h)
	p.scene_art(area,p.v.d.map_id)
	p.draw_rect(area,Color("05122270"))
	p.shade(area,Color("0b182bb4"),Color("0a132a5e"))
	var hero=p.v.d.hero
	if kind=="shop":_canopy(p)
	var height=158 if kind=="deck" else (240 if kind=="shop" else 194)
	for x in [81 if p.portrait else 87,p.w-(81 if p.portrait else 87)]:
		var size=42 if kind=="deck" else (62 if p.portrait else 81)
		if p.portrait:height=146 if kind=="deck" else 171
		var focus=Vector2(x,height)
		if not p.portrait:
			p.shade(Rect2(x-100,80,199,421),Color(kit.CABIN[hero],.85),Color(kit.CABIN[hero],0))
		kit._banner(p,focus,size,92 if p.portrait else 80)
		if kind!="shop" and not p.portrait and hero==3:_lantern(p,x+(67 if x<200 else -67),72,121)
	p.sparks(area,.62)
	var y = 392 if p.portrait else 514
	if kind=="deck":
		y=250 if p.portrait else 212
	_timber(p,y)
	p.draw_rect(Rect2(0,y,p.w,p.h-y),Color(kit.CABIN[hero],.34))

func _top(p,info,merchant:bool=false):
	var sub=info.subtitle
	var title=info.title.replace(" · ","  ")
	kit._header(p,"行商柜台" if merchant else title,sub)
	var tall=p.portrait
	if tall or merchant:
		var wide=540 if merchant else 696
		var r=Rect2((p.w-wide)*.5,118 if tall else 84,wide,77 if tall else 68)
		if merchant:
			kit._ribbon(p,r,kit.CABIN[p.v.d.hero],kit.METAL[p.v.d.hero])
			for dir in [-1,1]:
				kit._small_mark(p,r.get_center()+Vector2(dir*(wide*.5-39),0),16,kit.METAL[p.v.d.hero])
		kit._brush(p,r.grow(-5),title,55 if tall else 48,CREAM)
	var note=info.text
	if merchant:
		note=("本区八折    " if p.v.d.map_id==1 else "")+"每样只此一件。点图案细看。"
	var box=Rect2(47,192 if not merchant else 209,p.w-94,97 if not merchant else 64) if tall else Rect2(183,96 if not merchant else 155,p.w-366,81 if not merchant else 48)
	if tall:
		# Keep both wrapped lines inside the paired crests at the sides.
		box=Rect2(153,193,594,102)
	elif merchant:
		box=box.grow_individual(-49,0,-49,0)
	p.wrap(box,note,26 if tall else 25,CREAM,1,true)

func _firm(p,r:Rect2,label:String,action:String,arg:int=-1,enabled:bool=true,accent:Color=VERDIGRIS):
	var hovered=enabled and p.hover(r)
	if accent==VERDIGRIS:
		accent=kit.LACQUER[p.v.d.hero]
	var dye=Color("aa4623") if hovered else (accent if enabled else Color("52463d"))
	kit._ribbon(p,r,dye,GOLD if enabled else Color("90816e"))
	if enabled:
		kit._small_mark(p,Vector2(r.position.x+22,r.get_center().y),11,kit.METAL[p.v.d.hero])
		kit._chevron(p,Vector2(r.end.x-25,r.get_center().y),10,GOLD)
	p.txt(r.grow_individual(-33,-5,-39,-6),label,27 if p.portrait else 25,CREAM if enabled else Color("d9cab6"),1,true)
	p.hit(r,action,arg,enabled)

func _accept(p,r:Rect2,opt:Dictionary,index:int):
	var title = "带上信物" if opt.has("relic") else "加入牌组"
	var sold=opt.get("sold",false)
	if opt.has("price"):
		var cost=opt.price
		if sold:
			title="已售出"
		elif not opt.enabled:
			title="差 %d 邮贝"%(cost-p.v.d.gold) if cost>p.v.d.gold else "没有合适的牌"
		else:
			var purchase="选牌" if opt.kind in ["upgrade","erase"] else "买下"
			title=purchase+" · %d 邮贝"%cost
	_firm(p,r,title,"choose",index,opt.enabled)

func _pendant(p,c:Vector2,r:float,id:int,relic:bool=true,bright:bool=false):
	# Relics sit in brass mounts. Atlas cells vary in height, so the optical crop uses the true row edges.
	p.dot(c+Vector2(4,9),r+3,Color("180c1587"))
	p.dot(c,r+1,Color("4c2f1e"))
	p.dot(c,r*.966,Color("bb8246"))
	p.dot(c,r*.898,DARK)
	if relic:
		if not p.relic_plates.round_plate(p,c,r*.882,id):
			var extent=r*1.25
			p.relic_art(Rect2(c-Vector2.ONE*extent*.5,Vector2.ONE*extent),id)
	else:
		var tex=p._tex("objects")
		if not tex:return
		if not _rings.has(id):
			var area=p.relic_plates.crop("objects",id,4)
			var circle=PackedVector2Array()
			var uv=PackedVector2Array()
			for i in 76:
				var d=Vector2.from_angle(TAU*i/76)
				circle.append(d)
				uv.append(area.get_center()+d*area.size*.496)
			_rings[id]=[circle,uv]
		var points=Transform2D(0,Vector2.ONE*r*.882,0,c)*_rings[id][0]
		p.draw_polygon(points,PackedColorArray([Color.WHITE]),_rings[id][1],tex)
	for radius in [.98,.896]:
		p.draw_arc(c,radius*r,0,TAU,84,GOLD if not bright else CREAM,2.6,true)
	p.draw_arc(c,r*.93,0,TAU,84,Color("5d331f"),3,true)
	for i in 32:
		var d=Vector2.from_angle(i*TAU/32)
		if i%8==0:
			p.diamond(c+d*r*.965,10,Color("5e311c"))
			p.diamond(c+d*r*.965,6,GOLD)
			p.diamond(c+d*r*.965,3,STAMP)
		else:
			p.dot(c+d*r*.929,2.25,GOLD)
	if bright:
		p.draw_arc(c,r+5,0,TAU,90,GOLD,3,true)

func _copies(p,r:Rect2,id:String,ink:Color=INK):
	var basic=id.trim_suffix("+")
	var deck=p.v.d.deck
	var count=deck.count(basic)+deck.count(basic+"+")
	var text="牌组里还没有这张牌" if count==0 else "已有同名牌 %d 张"%count
	p.txt(r,text,23 if p.portrait else 21,ink,1,true)

func _face(p,id:String,r:Rect2,i:int,angle:float=0,dim:bool=false):
	var hovering=p.hover(r)
	var view=Rect2(r.position-Vector2(0,6 if hovering and p._motion else 0),r.size)
	kit._tilt(p,r.get_center(),angle*.4 if hovering else angle)
	p.cards.paint(p,id,view,false,dim,hovering)
	kit._reset(p)
	p.hit(r,"card_detail",i)

func _footer(p,info,secondary:Array):
	var tall=p.portrait
	var y=p.h-(122 if tall else 96)
	var center=p.w*.5
	var is_card=info.kind=="card"
	if info.kind=="relic":
		p.txt(Rect2(60,y,p.w-120,75),"点开看看旧字迹，挑一件信物带上船。",24,MUTED)
		return
	var scout=is_card and p.v.d.get("scouted_chapter",0)!=p.v.d.chapter
	var width=344 if tall else 342
	var n=secondary.size()+int(scout)
	var start=center-(n*width+(n-1)*39)*.5
	var step=width+39
	if scout:
		_firm(p,Rect2(start,y,width,78 if tall else 64),"退回重寄","scout",-1,true,Color("953a29"))
		start+=step
	for i in secondary.size():
		var opt=info.options[secondary[i]]
		_firm(p,Rect2(start+i*step,y,width,78 if tall else 64),opt.label,"choose",secondary[i],opt.enabled,Color("373b3d"))
	if is_card and not tall:
		p.txt(Rect2(42,y,355,63),"点选卡面可查看升级效果",21,CREAM)
		p.txt(Rect2(p.w-395,y,354,63),"每章可退回重寄一次" if scout else "本章已重寄",21,CREAM)

func _cards(p,info,ids:Array):
	var tall=p.portrait
	if tall:
		_manifest(p,info,ids)
		return
	for j in ids.size():
		var i=ids[j]
		var opt=info.options[i]
		var data=p.book.card(opt.card)
		var cx=800.0+(j-(ids.size()-1)*.5)*454
		var y=191 if j==1 else 213
		var r=Rect2(cx-152,y,304,431)
		var turn=(j-1)*.066
		# The loose fan rests on a bundle of letters with a binding cord.
		kit._tilt(p,r.get_center(),-turn*.68)
		kit._torn(p,r.grow(9),882+j,kit.LETTERHEAD[p.v.d.hero])
		kit._border(p,r.grow(9),true)
		p.draw_rect(r.grow(-1),Color("7f4c30"),false,2)
		kit._reset(p)
		_face(p,opt.card,r,i,turn)
		var label=Rect2(cx-174,666,348,40)
		kit._torn(p,label,30+j,Color("f7e8c2"),.50)
		_copies(p,label.grow(-3),opt.card,DYES[data.hero])
		_accept(p,Rect2(cx-162,718,324,65),opt,i)

func _relics(p,info,ids:Array):
	if p.portrait:
		_manifest(p,info,ids)
		return
	var r=Rect2(57,448,1486,327)
	kit._torn(p,r,812,kit.LETTERHEAD[p.v.d.hero])
	kit._border(p,r,true)
	p.draw_rect(r.grow(-11),Color("83431f80"),false,2)
	for j in ids.size():
		var i=ids[j]
		var opt=info.options[i]
		var x=r.position.x+r.size.x*(j+.5)/ids.size()
		var y=332+(12 if j!=1 else -8)
		if j!=0:
			var x0=r.position.x+r.size.x*j/ids.size()
			p.draw_dashed_line(Vector2(x0,r.position.y+24),Vector2(x0,r.end.y-25),Color("7a47367f"),1.8,10,true)
		_hang(p,Vector2(x,y),134,174)
		var hit=Rect2(x-168,y-137,336,362)
		var hover=p.hover(hit)
		_pendant(p,Vector2(x,y),139 if hover else 134,opt.relic,true,hover)
		kit._brush(p,Rect2(x-209,480,418,67),opt.label,47,INK)
		p.hit(hit,"relic_detail",opt.relic)
		p.line(Vector2(x-161,550),Vector2(x+161,550),Color("86512c7d"),1.7)
		p.diamond(Vector2(x,550),5,STAMP)
		p.wrap(Rect2(x-204,559,408,101),opt.desc,26,BROWN,1)
		_accept(p,Rect2(x-169,677,338,67),opt,i)

func _hang(p,c:Vector2,r:float,y:float):
	for direction in [-1,1]:
		var pin=Vector2(c.x+direction*131,y+3)
		var ring=c+Vector2(direction*.72,-.68)*r
		p.line(pin,ring,Color("381807"),5)
		p.line(pin+Vector2(0,-1),ring-Vector2(0,1),GOLD,2.0)
		p.dot(pin+Vector2(0,2),6,Color("4a2510"))
		p.dot(pin,4.4,LOAN)
		p.dot(pin-Vector2(1,1),2,GOLD)

func _shop_name(p,opt:Dictionary)->String:
	if opt.has("card"):
		return p.book.card(opt.card).name
	if opt.has("relic"):
		return p.book.relic(opt.relic).name
	return "重写信笺" if opt.kind=="upgrade" else "洗去墨迹"

func _sold(p,c:Vector2):
	kit._tilt(p,c,-.17)
	var r=Rect2(c-Vector2(90,38),Vector2(180,76))
	p.draw_rect(r,Color("a83424ee"))
	p.draw_rect(r.grow(-4),CREAM,false,2.1)
	kit._brush(p,r.grow(-8),"已售出",42,CREAM)
	kit._reset(p)

func _stock_name(p,r:Rect2,opt:Dictionary):
	var label=_shop_name(p,opt)
	var ink=DYES[p.v.d.hero] if opt.has("card") else INK
	kit._brush(p,r,label.trim_suffix("+"),42,ink)
	if label.ends_with("+"):
		p.txt(Rect2(r.end.x-95,r.position.y,95,r.size.y),"已升级",20,VERDIGRIS,2,true)

func _shop(p,info,ids:Array):
	if p.portrait:
		_manifest(p,info,ids)
		return
	# Three objects, one long cabinet. The purchased lot remains on display with its sold seal.
	for j in ids.size():
		var idx=ids[j]
		var opt=info.options[idx]
		var x=800+(j-1)*471
		var sold=opt.get("sold",false)
		if opt.has("card"):
			var card_rect=Rect2(x-133,227,266,382)
			for side in [-1,1]:
				var a=Vector2(x+side*65,250)
				var b=Vector2(x+side*129,657)
				p.line(a,b,Color("271614"),22)
				p.line(a,b,Color("ba7752"),14)
			_face(p,opt.card,card_rect,idx,-.04 if j==0 else .03,sold)
			var slip=Rect2(x-176,618,352,46)
			kit._torn(p,slip,970+j,Color("edd6a3"),.53)
			_copies(p,slip,opt.card,DYES[p.v.d.hero])
		else:
			var note=Rect2(x-201,451,402,219)
			kit._torn(p,note,901+j,kit.LETTERHEAD[p.v.d.hero])
			kit._border(p,note,true)
			p.draw_rect(note.grow(-11),Color("a6795287"),false,1.6)
			var c=Vector2(x,340)
			var itemhit=Rect2(x-146,218,292,305)
			if opt.has("relic"):
				_pendant(p,c,125,opt.relic,true,p.hover(itemhit))
				p.hit(itemhit,"relic_detail",opt.relic)
			else:
				_pendant(p,c,122,8 if opt.kind=="upgrade" else 6,false)
				kit._wax(p,c+Vector2(110,88),33,"改" if opt.kind=="upgrade" else "退")
			_stock_name(p,Rect2(x-185,479,370,57),opt)
			p.wrap(Rect2(x-168,539,336,103),opt.desc,25,BROWN,1)
		if sold:
			_sold(p,Vector2(x,403))
		_accept(p,Rect2(x-171,698,342,71),opt,idx)
		if not sold and not opt.enabled and opt.price>p.v.d.gold:
			p.txt(Rect2(x-180,775,360,42),"售价 %d 邮贝"%opt.price,22,CREAM)

func _manifest(p,info,ids:Array):
	var shop=info.kind=="shop"
	var relics=info.kind=="relic"
	var leaf=Rect2(51,303,798,1126)
	kit._torn(p,leaf,130 if shop else 95,kit.LETTERHEAD[p.v.d.hero])
	kit._border(p,leaf,true)
	p.draw_rect(leaf.grow(-15),Color("9a623780"),false,1.8)
	for j in ids.size():
		var idx=ids[j]
		var opt=info.options[idx]
		var y=323+j*362
		var x=216
		var c=Vector2(x,y+174)
		var sold=opt.get("sold",false)
		if j!=0:
			p.draw_dashed_line(Vector2(84,y-4),Vector2(815,y-4),Color("7849299e"),2.1,9,true)
			p.dot(Vector2(51,y-4),12,Color("653825"))
			p.dot(Vector2(849,y-4),12,Color("653825"))
		var column=369 if opt.has("card") else 375
		var col_width=790-column
		var imagearea=Rect2(x-143,y+26,286,290)
		if opt.has("card"):
			_face(p,opt.card,Rect2(x-112,y+15,224,318),idx,[-.045,.033,-.032][j],sold)
		elif opt.has("relic"):
			_pendant(p,c,123,opt.relic,true,p.hover(imagearea))
			p.hit(imagearea,"relic_detail",opt.relic)
		else:
			_pendant(p,c,119,8 if opt.kind=="upgrade" else 6,false)
		if sold:
			_sold(p,c)
		if opt.has("relic"):
			kit._brush(p,Rect2(column,y+34,col_width,62),_shop_name(p,opt),48,INK,0)
		else:
			_stock_name(p,Rect2(column,y+16,col_width,62),opt)
		if opt.has("card"):
			_copies(p,Rect2(column-5,y+78,col_width+10,42),opt.card,VERDIGRIS)
		elif relics:
			p.line(Vector2(column,y+109),Vector2(784,y+109),Color("87512b80"),2)
		var note=opt.desc
		if shop and not opt.enabled and not sold and opt.price>p.v.d.gold:
			note+=" 售价%d邮贝。"%opt.price
		p.wrap(Rect2(column,y+(118 if opt.has("card") else 98),col_width,125),note,27,BROWN)
		_accept(p,Rect2(column-4,y+260,col_width+5,74),opt,idx)

func choice(p,info):
	var ids=[]
	var footer=[]
	for i in info.options.size():
		if info.options[i].get("foot",false):
			footer.append(i)
		else:
			ids.append(i)
	_back(p,info.kind)
	_top(p,info,info.kind=="shop")
	match info.kind:
		"card":_cards(p,info,ids)
		"relic":_relics(p,info,ids)
		"shop":_shop(p,info,ids)
	_footer(p,info,footer)

func _ledger_row(p,opt:Dictionary,r:Rect2,index:int):
	var data=p.book.card(opt.card)
	var chosen=p.overlay_index==index
	var hover=p.hover(r)
	var ink=DYES[data.hero].darkened(.10)
	if chosen:
		kit._ribbon(p,r,kit.LACQUER[p.v.d.hero],kit.METAL[p.v.d.hero])
	elif hover:
		p.draw_rect(r,Color("b9773835"))
	if not chosen:
		p.line(Vector2(r.position.x+3,r.end.y),r.end-Vector2(6,0),Color("85502e65"),1.5)
	var cx=r.position.x
	var cy=r.get_center().y
	var accent=CREAM if chosen else INK
	var num=opt.get("arg",index)+1
	var icon=Rect2(cx+47,cy-30,60,60)
	p.txt(Rect2(cx+1,cy-21,45,42),"%02d"%num,19,GOLD if chosen else BROWN)
	p.card_art(icon,data.hero,data.art)
	p.draw_rect(icon,accent,false,1.4)
	p.txt(Rect2(cx+120,cy-39,r.size.x-165,42),data.name,25,accent,0,true)
	p.txt(Rect2(cx+120,cy+1,r.size.x-157,36),p.RANKS[data.rank]+"   "+p.SUITS[data.suit]+"   "+str(data.cost)+" 能",20,GOLD if chosen else ink,0)
	if chosen:
		kit._chevron(p,Vector2(r.end.x-22,cy),10,GOLD)
	else:
		kit._small_mark(p,Vector2(r.end.x-20,cy),9,ink)
	p.hit(r,"inspect",index)

func _ledger(p,info,ids:Array,start:int,shown:int):
	var tall=p.portrait
	var paper=Rect2(45,250,810,470) if tall else Rect2(52,203,800,514)
	var center=paper.get_center()
	kit._tilt(p,center,-.022)
	kit._torn(p,paper.grow(4),825,Color("c28f54"))
	kit._reset(p)
	kit._torn(p,paper,424,kit.LETTERHEAD[p.v.d.hero])
	kit._border(p,paper,true)
	p.draw_rect(paper.grow(-10),Color("91593680"),false,1.5)
	var midpoint=center.x
	p.shade(Rect2(midpoint-47,paper.position.y+11,47,paper.size.y-22),Color("5d321500"),Color("5d321540"),true)
	p.shade(Rect2(midpoint,paper.position.y+11,47,paper.size.y-22),Color("5d321540"),Color("5d321500"),true)
	p.line(Vector2(midpoint,paper.position.y),Vector2(midpoint,paper.end.y),Color("976736"),2)
	for j in 9:
		var y=paper.position.y+30+j*(paper.size.y-59)/8
		p.dot(Vector2(midpoint-6,y),3,BROWN)
		p.dot(Vector2(midpoint+6,y-2),3,BROWN)
		p.line(Vector2(midpoint-6,y),Vector2(midpoint+6,y-2),GOLD,2.1)
	var width=paper.size.x*.5-40
	var stride=(paper.size.y-37)/(shown*.5)
	for k in mini(ids.size()-start,shown):
		var idx=ids[start+k]
		var row=Rect2(paper.position.x+21+(k%2)*paper.size.x*.5,paper.position.y+19+floori(k/2.0)*stride,width,stride-4)
		_ledger_row(p,info.options[idx],row,idx)
	var pages=ceili(ids.size()/float(shown))
	var page=floori(start/float(shown))
	var y=755 if tall else 772
	var x=450 if tall else 544
	_firm(p,Rect2(x-242,y,168,70),"上页","overlay_page",page-1,page>0,Color("3c3127"))
	_firm(p,Rect2(x+74,y,168,70),"下页","overlay_page",page+1,page+1<pages,Color("3c3127"))
	p.txt(Rect2(x-66,y,132,72),"%d / %d"%[page+1,pages],24,GOLD)

func _proof(p,info,index:int,upgrade:bool):
	var tall=p.portrait
	var cx=450 if tall else 1225
	var y=869 if tall else 196
	var color=VERDIGRIS if upgrade else STAMP
	var footer=1454 if tall else 772
	if index<0:
		var c=Vector2(cx,y+(234 if tall else 213))
		kit._specimen(p,c,8 if upgrade else 6,159 if tall else 146)
		kit._brush(p,Rect2(cx-310,c.y+178,620,75),"重写信笺" if upgrade else "洗去墨迹",43,CREAM)
		p.txt(Rect2(cx-338,c.y+253,676,59),"挑一张看看，没落笔就能换。",24,GOLD)
		_firm(p,Rect2(cx-229,footer,458,78),"确认升级" if upgrade else "确认移除","choose",-1,false,color)
		return
	var opt=info.options[index]
	var original=p.book.card(opt.card)
	var d=p.v.d
	var before=Fight.parcel_card(d.deck,d.mail_id,d.mail_stars)
	var after_deck=d.deck.duplicate()
	if upgrade:after_deck[opt.arg]=opt.get("upgraded",opt.card)
	else:after_deck.remove_at(opt.arg)
	var arriving=Fight.parcel_card(after_deck,d.mail_id,d.mail_stars)
	if upgrade:
		var new_id=opt.get("upgraded",opt.card)
		var updated=p.book.card(new_id)
		var side=Vector2(298,423) if tall else Vector2(264,378)
		var delta=(side.x+76)*.5
		for n in 2:
			var mid=cx+(n*2-1)*delta
			var card=Rect2(mid-side.x*.5,y+61,side.x,side.y)
			var label="原 牌" if n==0 else "升 级 后"
			p.txt(Rect2(card.position.x,y-8,side.x,59),label,29,GOLD if n else CREAM,1,true)
			p.cards.paint(p,opt.card if n==0 else new_id,card,false,false,p.hover(card))
			p.hit(card,"card_detail",index)
		kit._chevron(p,Vector2(cx,y+61+side.y/2),23,GOLD)
		var note="费用 %d 能"%original.cost if original.cost==updated.cost else "费用 %d 能降至 %d 能"%[original.cost,updated.cost]
		if original.cost==updated.cost:note+="，升级后效果见右图"
		if arriving!=before and not arriving.is_empty():note="下一战起手收到「"+p.book.card(arriving).name+"」"
		p.txt(Rect2(cx-308,y+side.y+83,616,55),note,24,CREAM)
	else:
		var side=Vector2(310,443) if tall else Vector2(277,393)
		var r=Rect2(cx-side.x*.5,y+3,side.x,side.y)
		_face(p,opt.card,r,index,-.038)
		kit._wax(p,r.end-Vector2(0,82),43,"退")
		var count=0
		var suits=[0,0,0]
		var bare=opt.card.trim_suffix("+")
		for id in p.v.d.deck:
			if id.trim_suffix("+")==bare: count+=1
			suits[p.book.card(id).suit]+=1
		suits[original.suit]-=1
		var note="移除后   刃 %d   ·   潮 %d   ·   星 %d"%suits
		if before!=arriving:
			note="下战只收回执，首轮仍多 1 能" if arriving.is_empty() else "下一战起手改收「"+p.book.card(arriving).name+"」"
		elif not arriving.is_empty() and arriving.trim_suffix("+")==bare:
			note="下一战仍会收到「"+p.book.card(arriving).name+"」"
		var left="同名还剩 %d 张"%maxi(0,count-1)
		if suits[original.suit]==0:left="这是最后一张%s牌"%p.SUITS[original.suit]
		p.txt(Rect2(cx-312,r.end.y+23,624,50),left,26,GOLD,1,true)
		p.txt(Rect2(cx-336,r.end.y+73,672,47),note,23,CREAM)
	var button=Rect2(cx-258,footer,516,78)
	var label=("确认升级" if upgrade else "确认移除")+"「"+original.name+"」"
	_firm(p,button,label,"choose",index,opt.enabled,color)

func deckpick(p,info):
	var ids=[]
	var back=-1
	for i in info.options.size():
		if info.options[i].has("card"):
			ids.append(i)
		elif info.options[i].get("foot",false):
			back=i
	var upgrade=info.kind=="upgrade"
	var tall=p.portrait
	var shown=8 if tall else 10
	var page=clampi(p.overlay_page,0,maxi(0,ceili(ids.size()/float(shown))-1))
	var start=page*shown
	var index=p.overlay_index
	if not index in ids.slice(start,start+shown):
		index=-1
	_back(p,"deck")
	kit._header(p,info.title,"装订簿   /   %d 张可选"%ids.size())
	if tall:
		kit._brush(p,Rect2(76,101,748,80),info.title,50,CREAM)
	var s=info.subtitle+"    ·    选择后请确认"
	p.txt(Rect2(68,172 if tall else 99,p.w-136,57),s,25,CREAM,1,true)
	_ledger(p,info,ids,start,shown)
	_proof(p,info,index,upgrade)
	if back>=0:
		var r=Rect2(61,1454,182,78) if tall else Rect2(63,772,182,74)
		if tall: r=Rect2(33,1454,148,78)
		_firm(p,r,"返回","choose",back,true,Color("443527"))
