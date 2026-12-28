extends RefCounted
## 甲板柜台与装订簿。薄纸、铜件及导航沿用海图的绘制规范。
const Fight=preload("res://scripts/fight.gd")
const Stationery=preload("res://scripts/atlas.gd")
const KeeperStage=preload("res://scripts/keeper_stage.gd")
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
const LEAF=10

func _keepsake_page(info:Dictionary)->bool:
	return info.get("kind","")=="relic" and info.get("source","")=="boss" and info.has("enemy")

func keeper_key(p,code:int)->bool:
	var info=p.v.d.get("page",{})
	if not _keepsake_page(info):return false
	var n=info.options.size()
	var at=p.overlay_index
	var chosen=at in range(n)
	if n==0:return false
	match code:
		KEY_ESCAPE:
			if not chosen:return false
			p.act("inspect",at)
		KEY_I:
			if chosen:p.act("relic_detail",info.options[at].relic)
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
			if chosen and info.options[at].get("enabled",true):p.act("choose",at)
		KEY_DOWN,KEY_RIGHT,KEY_UP,KEY_LEFT,KEY_TAB:
			var dir=-1 if code in [KEY_UP,KEY_LEFT] else 1
			var start=at if chosen else (-1 if dir>0 else 0)
			var slot=posmod(start+dir,n)
			if slot!=at:p.act("inspect",slot)
		KEY_1,KEY_2,KEY_3:
			var slot=code-KEY_1
			if slot<n and slot!=at:p.act("inspect",slot)
		_:return false
	return true

func deck_step(p,step:int):
	var count=p.v.info().options.filter(func(opt):return opt.has("card")).size()
	var page=p.overlay_page+step
	if page>=0 and page*LEAF<count:p.act("overlay_page",page)

func deck_key(p,code:int)->bool:
	var opts=p.v.info().options
	var slot=p.overlay_index
	var first=p.overlay_page*LEAF
	var chosen=slot>=first and slot<mini(first+LEAF,opts.size()) and opts[slot].has("card")
	match code:
		KEY_LEFT,KEY_PAGEUP:deck_step(p,-1)
		KEY_RIGHT,KEY_PAGEDOWN:deck_step(p,1)
		KEY_ESCAPE:
			if chosen:p.act("inspect",slot)
			else:
				for n in opts.size():
					if opts[n].get("foot",false):p.act("choose",n); break
		KEY_I:
			if chosen:p.act("card_detail",slot)
		KEY_ENTER,KEY_KP_ENTER:
			if chosen and opts[slot].enabled:p.act("choose",slot)
		_:
			if code<KEY_0 or code>KEY_9:return false
			var index=first+posmod(code-KEY_1,LEAF)
			if index<opts.size() and opts[index].has("card"):p.act("inspect",index)
	return true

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
		note=("本区八折    " if p.v.legacy_perk(1) else "")+"点击查看效果，每件商品只能购买一次。"
	var box=Rect2(47,192 if not merchant else 209,p.w-94,97 if not merchant else 64) if tall else Rect2(183,96 if not merchant else 155,p.w-366,81 if not merchant else 48)
	if tall:
		# Keep both wrapped lines inside the paired crests at the sides.
		box=Rect2(153,193,594,102)
	elif merchant:
		box=box.grow_individual(-49,0,-49,0)
	return [box,note]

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
		p.txt(Rect2(60,y,p.w-120,75),"点击图标查看效果，再选一件信物。",24,MUTED)
		return
	var scout=is_card and p.v.d.get("scouted_chapter",0)!=p.v.d.chapter
	var width=344 if tall else 342
	var n=secondary.size()+int(scout)
	var start=center-(n*width+(n-1)*39)*.5
	var step=width+39
	if scout:
		_firm(p,Rect2(start,y,width,78 if tall else 64),"换一张","scout",-1,true,Color("953a29"))
		start+=step
	for i in secondary.size():
		var opt=info.options[secondary[i]]
		_firm(p,Rect2(start+i*step,y,width,78 if tall else 64),opt.label,"choose",secondary[i],opt.enabled,Color("373b3d"))
	if is_card and not tall:
		p.txt(Rect2(42,y,355,63),"点选卡面可查看升级效果",21,CREAM)
		p.txt(Rect2(p.w-395,y,354,63),"每章可换一次牌" if scout else "本章已换过牌",21,CREAM)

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
		var y=202
		var r=Rect2(cx-152,y,304,431)
		var turn=(j-1)*.042
		# The loose fan rests on a bundle of letters with a binding cord.
		kit._tilt(p,r.get_center(),-turn*.68)
		kit._torn(p,r.grow(9),882+j,kit.LETTERHEAD[p.v.d.hero])
		kit._border(p,r.grow(9),true)
		p.draw_rect(r.grow(-1),Color("7f4c30"),false,2)
		kit._reset(p)
		_face(p,opt.card,r,i)
		var label=Rect2(cx-174,666,348,40)
		kit._torn(p,label,30+j,Color("f7e8c2"),.50)
		_copies(p,label.grow(-3),opt.card,DYES[data.hero])
		_accept(p,Rect2(cx-162,718,324,65),opt,i)

func _rank_tag(p,item:Dictionary,x:float,y:float):
	var band=Rect2(x-60,y,120,38)
	p.box(band,Color("26212a"),item.color,8,1.6)
	p.txt(band,item.rarity,22,item.color,1,true)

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
		var y=326
		if j!=0:
			var x0=r.position.x+r.size.x*j/ids.size()
			p.draw_dashed_line(Vector2(x0,r.position.y+24),Vector2(x0,r.end.y-25),Color("7a47367f"),1.8,10,true)
		_hang(p,Vector2(x,y),134,174)
		var hit=Rect2(x-168,y-137,336,362)
		var hover=p.hover(hit)
		_pendant(p,Vector2(x,y),139 if hover else 134,opt.relic,true,hover)
		var item=p.book.relic(opt.relic)
		kit._brush(p,Rect2(x-209,482,418,62),opt.label,44,INK)
		_rank_tag(p,item,x,443)
		p.hit(hit,"relic_detail",opt.relic)
		p.line(Vector2(x-161,550),Vector2(x+161,550),Color("86512c7d"),1.7)
		p.diamond(Vector2(x,550),5,STAMP)
		p.relic_terms.effect(p,Rect2(x-204,559,408,101),opt.desc,26,BROWN,1)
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
	return "升级卡牌" if opt.kind=="upgrade" else "移除卡牌"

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
			_face(p,opt.card,card_rect,idx,0.,sold)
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
				_rank_tag(p,p.book.relic(opt.relic),x,444)
				p.hit(itemhit,"relic_detail",opt.relic)
			else:
				_pendant(p,c,122,8 if opt.kind=="upgrade" else 6,false)
				kit._wax(p,c+Vector2(110,88),33,"改" if opt.kind=="upgrade" else "退")
			_stock_name(p,Rect2(x-185,479,370,57),opt)
			var copy=Rect2(x-168,539,336,103)
			if opt.has("relic"):p.relic_terms.effect(p,copy,opt.desc,25,BROWN,1)
			else:p.wrap(copy,opt.desc,25,BROWN,1)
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
		var copy=Rect2(column,y+(118 if opt.has("card") else 98),col_width,125)
		if opt.has("relic"):p.relic_terms.effect(p,copy,note,27,BROWN)
		else:p.wrap(copy,note,27,BROWN)
		_accept(p,Rect2(column-4,y+260,col_width+5,74),opt,idx)

func choice(p,info):
	if _keepsake_page(info):
		_back(p,"relic")
		KeeperStage.paint(self,p,info)
		return
	var ids=[]
	var footer=[]
	for i in info.options.size():
		if info.options[i].get("foot",false):
			footer.append(i)
		else:
			ids.append(i)
	_back(p,info.kind)
	var header=_top(p,info,info.kind=="shop")
	match info.kind:
		"card":_cards(p,info,ids)
		"relic":_relics(p,info,ids)
		"shop":_shop(p,info,ids)
	_footer(p,info,footer)
	var center=175 if info.kind=="shop" else 136
	if info.kind in ["relic","shop"] and p.relic_terms.peek(p,center):return
	if info.kind in ["card","shop"] and p.cards.terms.peek(p,center):return
	p.wrap(header[0],header[1],25,CREAM,1,true)

func _gallery(p,info,ids:Array,start:int,chosen:int)->int:
	var preview=-1
	for n in mini(LEAF,ids.size()-start):
		var index=ids[start+n]
		if preview<0:preview=index
		var col=n%5
		var row=floori(n/5.)
		var x=44.+col*186.
		var y=164.+row*302.
		var card=Rect2(x,y,171,240)
		var title=Rect2(x,y+244,171,40)
		var hit=Rect2(x-4,y-5,179,291)
		var active=chosen==index
		var over=p.hover(hit) and not p._touch_mode
		if over:preview=index
		if active:
			p.box(card.grow(7),Color("f3c47445"),GOLD,13,3.)
		p.cards.paint(p,info.options[index].card,card,active,false,over)
		if active or over:
			kit._ribbon(p,title,kit.LACQUER[p.v.d.hero] if active else Color("533628"),GOLD)
			p.txt(title,"已选定" if active else "点选",22,CREAM,1,true)
		else:
			var center=title.get_center()
			for sign_x in [-1,1]:
				p.line(center+Vector2(sign_x*21,0),center+Vector2(sign_x*52,0),Color(GOLD,.51),1.5)
			p.txt(title,str((n+1)%LEAF),22,GOLD)
		p.hit(hit,"inspect",index)
	return chosen if chosen>=0 else preview

# Match clauses by their action, not by their place in the sentence. Inserting
# an opening action must not make every later clause look like a replacement.
static func changes(old:Dictionary,updated:Dictionary)->Array:
	var rows=[]
	if old.cost!=updated.cost:rows.append(["%d 能"%old.cost,"%d 能"%updated.cost])
	var before=Array(old.get("clauses",[old.text]))
	var after=Array(updated.get("clauses",[updated.text]))
	var prev=Array(old.get("tags",["text"]))
	var next=Array(updated.get("tags",["text"]))
	for i in range(after.size()-1,-1,-1):
		var j=before.find(after[i])
		if j<0:continue
		after.remove_at(i)
		next.remove_at(i)
		before.remove_at(j)
		prev.remove_at(j)
	for i in after.size():
		var j=prev.find(next[i])
		if j<0:
			rows.append(["新增",after[i]])
			continue
		rows.append([before[j],after[i]])
		prev.remove_at(j)
		before.remove_at(j)
	for line in before:rows.append([line,"不再需要" if line.begins_with("失去") else "移除这条"])
	if rows.is_empty() and old.text!=updated.text:rows.append(["顺序调整","按新顺序生效"])
	return rows

func _diff(p,old:Dictionary,updated:Dictionary):
	var rows=changes(old,updated)
	var stride=minf(52.,122./maxi(1,rows.size()))
	var y=620.-rows.size()*stride*.5
	for row in rows:
		if row[0]=="新增":
			p.txt(Rect2(1000,y,100,stride),"新增",21,GOLD,1,true)
			p.txt(Rect2(1103,y,439,stride),row[1],22,Color("93f5d5"),1,true)
		else:
			for side in 2:
				var r=Rect2(997+294*side,y,258,stride)
				var copy=str(row[side])
				var ink=CREAM if side==0 else Color("93f5d5")
				if stride>=39 and p._width(copy,18)>r.size.x:
					p.wrap(r,copy,17,ink,1)
				else:p.txt(r,copy,22,ink,1,side==1)
			kit._chevron(p,Vector2(1274,y+stride*.5),9,GOLD)
		y+=stride

func _upgrade(p,opt,index:int):
	var changed=p.book.card(opt.upgraded)
	for n in 2:
		var left=1006+n*293
		var face=Rect2(left,210,244,342)
		var ink=Color("9ff7db") if n else CREAM
		p.txt(Rect2(left,161,244,44),"升级后" if n else "原牌",26,ink,1,true)
		p.cards.paint(p,opt.upgraded if n else opt.card,face,false,false,p.hover(face))
		p.hit(face,"card_detail",index)
	kit._chevron(p,Vector2(1274,382),16,GOLD)
	_diff(p,p.book.card(opt.card),changed)

func _erase(p,opt,index:int,remaining:Array):
	var item=p.book.card(opt.card)
	var face=Rect2(1004,211,254,359)
	p.txt(Rect2(face.position.x,161,face.size.x,44),"要移除的牌",25,Color("ffb69a"),1,true)
	_face(p,opt.card,face,index)
	var bare=opt.card.trim_suffix("+")
	var copies=remaining.count(bare)+remaining.count(bare+"+")
	var suit=0
	for code in remaining:
		if p.book.card(code).suit==item.suit:suit+=1
	var slip=Rect2(1283,213,251,357)
	kit._torn(p,slip,517,kit.LETTERHEAD[p.v.d.hero])
	kit._border(p,slip,true)
	p.txt(Rect2(1298,239,221,43),"移除以后",28,STAMP,1,true)
	for j in 3:
		var y=305+j*77
		var rows=["牌组","同名",p.SUITS[item.suit]+"牌"]
		var number=[remaining.size(),copies,suit][j]
		p.txt(Rect2(1305,y,83,62),rows[j],23,BROWN,0)
		p.txt(Rect2(1386,y,42,62),str(number+1),24,INK)
		kit._chevron(p,Vector2(1446,y+31),8,STAMP)
		p.txt(Rect2(1461,y,52,62),str(number),29,STAMP if number==0 else VERDIGRIS,1,true)
		if j<2:p.line(Vector2(1311,y+71),Vector2(1505,y+71),Color("92613e70"),1.)
	var note="同名还剩 %d 张"%copies
	if copies==0:note="这是最后一张「"+p.book.card(bare).name+"」"
	if suit==0:note="这是最后一张"+p.SUITS[item.suit]+"牌"
	p.txt(Rect2(993,586,564,72),note,26,GOLD,1,true)

func _proof(p,info,index:int,chosen:int):
	if index<0:return
	var upgrade=info.kind=="upgrade"
	var opt=info.options[index]
	var d=p.v.d
	var after=d.deck.duplicate()
	if upgrade:after[opt.arg]=opt.upgraded
	else:after.remove_at(opt.arg)
	var tray=Rect2(981,149,585,608)
	p.box(tray,Color("101927ec"),Color("aa7541"),16,2)
	p.box(tray.grow(-7),Color.TRANSPARENT,Color("bd8f515c"),11,1)
	if upgrade:_upgrade(p,opt,index)
	else:_erase(p,opt,index,after)
	var before=Fight.parcel_card(d.deck,d.mail_id,d.mail_stars)
	var arriving=Fight.parcel_card(after,d.mail_id,d.mail_stars)
	var note="先选一张牌，确认后生效" if chosen<0 else "点右侧卡面或按 I 看详情"
	if before!=arriving:
		note="下战收不到牌，首轮仍多 1 能" if arriving.is_empty() else "下一战起手改收「"+p.book.card(arriving).name+"」"
	elif not arriving.is_empty() and arriving.trim_suffix("+")==opt.card.trim_suffix("+"):
		note="下一战仍会收到「"+p.book.card(arriving).name+"」"
	p.line(Vector2(1015,680),Vector2(1532,680),Color("d19d675e"),1.4)
	p.txt(Rect2(1001,686,544,56),note,22,GOLD)
	if chosen<0 or chosen!=index:
		_firm(p,Rect2(1007,782,533,75),"确认升级" if upgrade else "确认移除","choose",-1,false)
		return
	var label=("确认升级" if upgrade else "确认移除")+"「"+p.book.card(opt.card).name+"」"
	var fee=int(d.previous.get("fee",0))
	if fee>0:label+=" · %d邮贝"%fee
	elif fee<0:label+=" · %d血"%(-fee)
	_firm(p,Rect2(1007,782,533,75),label,"choose",chosen,opt.enabled,VERDIGRIS if upgrade else STAMP)

func deckpick(p,info):
	var ids=[]
	var back=-1
	for i in info.options.size():
		if info.options[i].has("card"):ids.append(i)
		elif info.options[i].get("foot",false):back=i
	var pages=maxi(1,ceili(ids.size()/float(LEAF)))
	var page=clampi(p.overlay_page,0,pages-1)
	var start=page*LEAF
	var chosen=p.overlay_index if p.overlay_index in ids.slice(start,start+LEAF) else -1
	_back(p,"deck")
	kit._header(p,info.title,"可选 %d 张"%ids.size())
	var index=_gallery(p,info,ids,start,chosen)
	_proof(p,info,index,chosen)
	if back>=0:_firm(p,Rect2(43,784,180,70),"返回","choose",back,true,Color("443527"))
	_firm(p,Rect2(272,784,154,70),"上页","overlay_page",page-1,page>0,Color("3c3127"))
	p.txt(Rect2(437,784,129,70),"%d / %d"%[page+1,pages],25,GOLD)
	_firm(p,Rect2(577,784,154,70),"下页","overlay_page",page+1,page+1<pages,Color("3c3127"))
	p.txt(Rect2(750,785,210,69),"滚轮或左右键翻页",21,CREAM)
	if not p.cards.terms.peek(p,118):
		p.txt(Rect2(110,84,1380,61),info.subtitle,26,CREAM,1,true)
