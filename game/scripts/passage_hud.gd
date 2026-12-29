extends RefCounted
## 选人、靠岸、分路和战利品都从同一卷名签裁布，画布和触区沿用战斗的横屏坐标。
const Hud=preload("res://scripts/sea_hud.gd")
const Case=preload("res://scripts/guild_skin.gd")
const IVORY=Color("fff1d4")
const INK=Color("2b1a24")
const DEEP=Color("120e1b")
const ACCENT=[Color("922923"),Color("075454"),Color("623577"),Color("933512")]

static func dye(h:int,j:int=3)->Color:
	return Color(Case.PALETTE[h][j])

static func rule(p,a:Vector2,b:Vector2,ink:Color):
	p.line(a,b,Color(ink,.52),1.3)
	p.diamond(a,3.8,ink)
	p.diamond(b,3.8,ink)

static func rail(p,h:int,y:float):
	var r=Rect2(0,y,p.w,p.h-y)
	var rim=dye(h)
	p.shade(Rect2(0,y-22,p.w,30),Color(DEEP,0.),Color(DEEP,.68))
	p.draw_rect(r,DEEP)
	Case.cloth(p,r,h,Color(.67,.64,.68,.66))
	p.shade(r,Color(dye(h,0),.69),Color(DEEP,.88))
	p.line(Vector2(0,y),Vector2(p.w,y),Color(rim,.81),1.6)
	p.line(Vector2(0,y+6),Vector2(p.w,y+6),Color(rim,.26),1.1)
	for side in [-1,1]:
		var corner=Vector2(0. if side==1 else p.w,y)
		for j in 5:p.diamond(corner+Vector2((19+j*13)*side,0),5.-j*.7,Color(rim,.94-j*.15))

# 暗面沿用战场木牌削角。纸心只承载需要细读的正文。
static func frame(p,r:Rect2,h:int,bright:bool=false,small:bool=false):
	var cut=9. if small else 17.
	var path=Hud._path(r,cut)
	var rim=dye(h)
	p.poly(Transform2D(0.,Vector2(0,4))*path,Color("0b08129e"))
	p.poly(path,DEEP)
	Hud._leaf(p,r,h,path,.69 if bright else .48)
	p.poly(path,Color(dye(h,0),.32 if bright else .48))
	Hud._trace(p,path,Color(rim,.93 if bright else .52),1.75)
	if not small:
		var style=Hud._path(r.grow(-5),cut-3.)
		Hud._trace(p,style,Color(rim,.39),1.05)
		for x in [r.position.x+10,r.end.x-10]:
			for y in [r.position.y+10,r.end.y-10]:p.diamond(Vector2(x,y),4.2,rim)
	if bright:
		var y=r.end.y-4.
		var c=Vector2(r.get_center().x,y)
		for side in [-1,1]:
			p.line(c+Vector2(side*8.,0),c+Vector2(side*(r.size.x*.5-cut),0),Color(rim,.74),1.8)
		p.diamond(c,5.2,rim)

static func page(p,r:Rect2,h:int):
	p.paper(r,h+1)
	p.shade(r,Color("fff5d9cb"),Color("f3d8ab83"))
	p.draw_rect(r.grow(-4.),Color(ACCENT[h],.32),false,1.1,true)
	for i in [0,1]:
		var x=r.position.x+4 if i==0 else r.end.x-4
		for y in [r.position.y+4,r.end.y-4]:p.diamond(Vector2(x,y),3.1,ACCENT[h])

static func sheet(p,r:Rect2,h:int):
	frame(p,r,h)
	page(p,r.grow(-13.),h)

static func button(p,r:Rect2,h:int,label:String,command:String,arg:int=-1,enabled:bool=true,primary:bool=false,fs:int=26):
	var hot=enabled and p.hover(r)
	var front=r
	if hot:front.position.y-=2.
	var tint=IVORY if enabled else Color("b4a59c")
	if primary:
		Case.ticket(p,front,h,enabled,not enabled)
		if enabled:
			var rim=dye(h)
			for side in [-1,1]:
				var at=Vector2(front.get_center().x+side*(r.size.x*.5-24.),front.get_center().y)
				p.diamond(at,5.5,rim)
				p.diamond(at,2.6,dye(h,1))
	else:frame(p,front,h,hot,true)
	var inset=minf(front.size.x*.135,32.) if primary else 9.
	p.txt(front.grow_individual(-inset,0,-inset,0),label,fs,dye(h) if hot else tint,1,true)
	p.hit(r,command,arg,enabled)

static func heading(p,h:int,title:String,height:float=76.):
	Hud.canopy(p,h,Rect2(0,0,p.w,height))
	Hud.round_mark(p,h,height,title,false)

static func status(p,title:String,sub:String=""):
	var data=p.v.d
	var h=int(data.hero)
	var bar=78.
	heading(p,h,title.replace(" · ","·").replace("航 海 图","航海图"),bar)
	var a=p.relics.paint(p,bar)
	var x=a+68.
	Hud.portrait(p,h,Vector2(a+30.,36.),28.)
	p.txt(Rect2(x,2.,98.,34.),p.book.hero(h).name,25,IVORY,0,true)
	Hud.health(p,Rect2(x,38.,213.,26.),h,float(data.hp)/maxi(1,data.max_hp),false,[],"%d / %d"%[data.hp,data.max_hp])
	var coin=Vector2(x+100.,20.)
	p.dot(coin,11.,Color("562a17"))
	p.dot(coin,9.8,Color("efbd68"))
	p.draw_arc(coin,7.7,0.,TAU,30,Color("b56e35"),1.5,true)
	p.diamond(coin,4.8,INK)
	p.txt(Rect2(coin+Vector2(16.,-17.),Vector2(101.,34.)),str(data.gold)+" 邮贝",21,dye(h),0)
	var has_chart=data.stage!="map" and data.stage!="ending"
	var start=p.w-306.-(119. if has_chart else 0.)
	if sub!="":p.txt(Rect2(963.,9.,start-974.,bar-24.),sub,22,dye(h),1)
	if has_chart:Hud.menu(p,Rect2(start,1,119,bar-1.),h,1,"海图","chart")
	Hud.menu(p,Rect2(p.w-306,1,162,bar-1.),h,0,"牌组 "+str(data.deck.size()),"deck")
	Hud.menu(p,Rect2(p.w-144,1,128,bar-1.),h,4,"菜单","pause")
