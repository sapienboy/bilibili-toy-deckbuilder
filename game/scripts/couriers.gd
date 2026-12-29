extends RefCounted
## Embarkation portraits, personal insignia and the three dispatch sheets.
## The host keeps input, navigation and the voyage data. The material palette
## and printing dies also appear on this courier's case during battle.
const Case=preload("res://scripts/guild_skin.gd")
const Trials=preload("res://scripts/sea_trials.gd")
const PASSIVES=["飞羽追斩","棘甲反震","墨海侵蚀","鸣铃连锁"]
const Route=preload("res://scripts/passage_hud.gd")
const Hud=preload("res://scripts/sea_hud.gd")
const INKS=[Color("321c1b"),Color("132832"),Color("2a1b37"),Color("3b2116")]
const TITLES=Route.ACCENT
const SMALL=[Color("6b3e2c"),Color("264342"),Color("553952"),Color("704329")]
const GOLD=Color("ffdb91")
const CREAM=Color("fff2d9")
const DARK=Color("111624")

static func _rule(p,r:Rect2,hero:int)->void:
	Route.rule(p,Vector2(r.position.x,r.get_center().y),Vector2(r.end.x,r.get_center().y),TITLES[hero])

static func _surface(p,r:Rect2,hero:int):
	Route.sheet(p,r,hero)

static func _button(p,r:Rect2,hero:int,text:String,action:String,arg:int=-1,enabled:bool=true,bold:bool=false,fs:float=30.)->void:
	Route.button(p,r,hero,text,action,arg,enabled,bold,roundi(fs))

static func _selector(p,hero:int,r:Rect2,index:int):
	var selected=index==hero
	var lit=selected or p.hover(r)
	var mid=r.get_center()
	var face=mid-Vector2(0.,20.+(4. if lit else 0.))
	var gold=Route.dye(index)
	if selected:
		var window=r.grow_individual(-5,-4,-5,-3)
		Route.frame(p,window,index,true)
	elif p.hover(r):Route.frame(p,r.grow(-6.),index,false)
	Hud.portrait(p,index,face,51. if lit else 44.)
	var best=p.level_wins(index)
	if best>0:
		var at=face+Vector2(37.,31.)
		p.dot(at,17.,DARK)
		p.draw_arc(at,16.,0.,TAU,32,gold,1.65,true)
		p.txt(Rect2(at-Vector2(16.,17.),Vector2(32.,34.)),str(best),21,gold,1,true)
	p.brush(Rect2(mid.x-74.,r.end.y-55.,148.,40.),p.book.hero(index).name,33 if selected else 29,gold if lit else CREAM)
	p.hit(r,"crew",index)

static func _profile(p,r:Rect2,hero:int):
	var member=p.book.hero(hero)
	var art=p.book.art(hero)
	Route.frame(p,r,hero,true)
	var x=r.position.x+40.
	var w=r.size.x-80.
	var y=r.position.y+18.
	var edge=Route.dye(hero)
	p.brush(Rect2(x,y,166.,78.),member.name,63,CREAM,0)
	p.txt(Rect2(x+157.,y+11.,242.,54.),member.title,29,edge,0,true)
	p.txt(Rect2(x+w-177.,y+9.,170.,54.),"生命 "+str(member.hp),25,CREAM,2,true)
	Hud.health(p,Rect2(x+w-148.,y+58.,148.,11.),hero,1.,false,[],"")
	var page=Rect2(r.position.x+16.,r.position.y+105.,r.size.x-32.,r.size.y-203.)
	Route.page(p,page,hero)
	var dark=INKS[hero]
	var title=TITLES[hero]
	_copy(p,Rect2(x,page.position.y+8.,w,90.),member.lore,23,dark)
	_rule(p,Rect2(x,page.position.y+101.,w,3.),hero)
	for j in 2:
		var at=page.position.y+113.+109.*j
		var c=Vector2(x+37.,at+49.)
		if j==0:
			Hud.icon(p,12+hero,Rect2(c-Vector2(37.,37.),Vector2(74.,74.)))
		else:
			var tex=p._tex("confluence")
			p.draw_texture_rect_region(tex,Rect2(c-Vector2(42.,42.),Vector2(84.,84.)),Rect2(tex.get_size()*Vector2(hero*.25,0),tex.get_size()*Vector2(.25,.5)))
		var label="天赋" if j==0 else "合印"
		var section=Rect2(x+89.,at,w-89.,40.)
		p.txt(section,PASSIVES[hero] if j==0 else art.name,32,title,0,true)
		p.txt(Rect2(x+w-107.,at+2.,105.,35.),label,22,SMALL[hero],2)
		if j==1:
			for suit in 3:p.cards.stamp(p,Vector2(x+134.+art.name.length()*32.+suit*44.,at+19.),20.,suit)
		_copy(p,Rect2(x+89.,at+39.,w-89.,65.),member.passive if j==0 else art.text,23,dark)
	var info=Rect2(x-6.,r.end.y-85.,w+12.,62.)
	var hot=p.hover(info)
	Hud.icon(p,0,Rect2(info.position.x,info.position.y+8.,45.,45.))
	p.txt(info.grow_individual(-54.,0.,-30.,0.),"查看初始牌和进阶",25,edge if hot else CREAM,0,true)
	var tip=Vector2(info.end.x-(3. if hot else 11.),info.get_center().y)
	p.line(tip-Vector2(46.,0),tip,edge,2.2)
	p.diamond(tip,5.,edge)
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

# 上沿的印记只显示此人的进度。未开启的海况仍可查阅。
static func _trial_tabs(p,r:Rect2,hero:int,chosen:int,peek:int):
	var last=p.level_cap(hero)
	var passed=p.level_wins(hero)
	var stride=r.size.x/5.
	for level in range(1,6):
		var spot=Rect2(r.position+Vector2(roundf((level-1)*stride),0),Vector2(roundf(stride),r.size.y))
		var tab=spot.grow_individual(-4,0,-4,0)
		var active=(peek if peek>0 else chosen)==level
		var locked=level>last
		var hot=p.hover(spot)
		if active or hot:tab.position.y-=2.
		Route.frame(p,tab,hero,active or hot,true)
		var hue=Route.dye(hero)
		var tint=hue if active or hot else (Color("bdada9") if locked else CREAM)
		var mid=Vector2(tab.position.x+28.,tab.get_center().y)
		if locked:
			p.draw_arc(mid+Vector2(0.,-3.),8.,PI,TAU,24,tint,2.1,true)
			p.box(Rect2(mid-Vector2(14,5),Vector2(28.,25.)),Color("141321"),tint,4.,1.25)
			mid.y+=7.
		else:
			p.dot(mid,16.,Route.dye(hero,1) if level<=passed else DARK)
			p.draw_arc(mid,16.,0.,TAU,32,tint,1.6,true)
		p.txt(Rect2(mid-Vector2(14.,15.),Vector2(28.,30.)),str(level),20 if locked else 22,tint,1,true)
		p.brush(Rect2(tab.position.x+47.,tab.position.y-1.,tab.size.x-53.,tab.size.y),p.LEVELS[level],30,tint)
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

static func _landing(p,h:int):
	var edge=Route.dye(h)
	var r=Rect2(0.,600.,p.w,87.)
	p.shade(Rect2(0.,548.,p.w,61.),Color(DARK,0.),Color(DARK,.57))
	p.draw_rect(r,Color("231723"))
	Case.cloth(p,r,h,Color(.45,.43,.49,.56))
	p.shade(r,Color("d8975733"),Color("120f1bc0"))
	var y=600.
	for j in 5:
		var gap=11.+j*3.
		p.line(Vector2(0,y),Vector2(p.w,y),Color("140d1bb0"),1.7)
		p.line(Vector2(0,y+1.4),Vector2(p.w,y+1.4),Color(edge,.20 if j==0 else .11),1.1)
		for k in 6:
			var x=(k*184.+fmod(j*107.,173.)-77.)
			p.line(Vector2(x,y),Vector2(x+(x-412.)*.032,y+gap),Color(DARK,.54),1.2)
		y+=gap
	var feet=[[Vector2(186,659),Vector2(588,664)],[Vector2(216,665),Vector2(562,639)],[Vector2(398,651),Vector2(594,635)],[Vector2(250,661),Vector2(554,649)]][h]
	for j in 3:
		var center=Vector2(415.,649.) if j==0 else feet[j-1]
		var radius=Vector2(283.,28.) if j==0 else Vector2([62.,78.,44.,52.][h],11.)
		p.draw_set_transform(p.offset+center*p.zoom,0.,p.zoom*Vector2(1.,radius.y/radius.x))
		for band in 7:p.dot(Vector2.ZERO,radius.x*(1.-band*.116),Color("090815",.096 if j==0 else .21))
	p.draw_set_transform(p.offset,0.,Vector2.ONE*p.zoom)

static func crew(_host,p):
	var hero=int(p.crew)
	var area=Rect2(0,0,p.w,p.h)
	var dye=Route.dye(hero,0)
	p.scene_art(area,[1,0,4,3][hero])
	p.shade(area,Color(dye,.10),Color(DARK,.80),true)
	p.shade(Rect2(0.,0.,p.w,274.),Color(DARK,.58),Color(DARK,0.))
	p.shade(Rect2(0.,378.,p.w,336.),Color(DARK,0.),Color(dye,.98))
	if p._motion:p.sparks(Rect2(24.,92.,769.,548.),.48)
	# 四张立绘各自按鞋底位置落在湿木上，保留靴底与衣摆的空隙。
	_landing(p,hero)
	var span=[639.,615.,589.,649.][hero]
	var x=[418.,420.,418.,412.][hero]
	var top=[66.,76.,95.,63.][hero]
	p.hero_art(Rect2(x-span*.5,top,span,span),hero)
	Route.rail(p,hero,687.)
	Route.heading(p,hero,"今夜谁送信")
	Route.button(p,Rect2(28,11,124,49),hero,"返回","back",-1,true,false,24)
	Hud.menu(p,Rect2(p.w-155,1,132,74),hero,4,"设置","options")
	for i in 4:_selector(p,hero,Rect2(40.+i*188.,705.,176.,180.),i)
	Route.rule(p,Vector2(808.,713.),Vector2(808.,876.),Color(Route.dye(hero),.74))
	var current=clampi(int(p.difficulty),1,5)
	var peek=int(p.preview_level)
	var card=Rect2(834.,103.,714.,558.)
	if peek in range(1,6):_trial_sheet(p,card,hero,peek)
	else:_profile(p,card,hero)
	_trial_tabs(p,Rect2(830.,716.,722.,64.),hero,current,peek)
	_trial_footer(p,Rect2(834.,802.,714.,72.),hero,current,peek)

static func _abilities(p,outer:Rect2,hero:int,x:float,divider:float,width:float):
	var info=p.fight.ability_info()
	var area=Rect2(x+width*.283,divider+65,width*.68,300)
	p.draw_texture_rect_region(p._tex("confluence"),Rect2(x+15,divider+74,width*.235,width*.235),Rect2(p._tex("confluence").get_size()*Vector2(hero*.25,0),p._tex("confluence").get_size()*Vector2(.25,.5)))
	var marks=p.fight.s.stamps
	var dot=area.position+Vector2(24.,28.)
	for j in 3:
		var pos=dot+Vector2(52.*j,0.)
		if j<marks.size():p.cards.stamp(p,pos,25.,marks[j])
		else:preload("res://scripts/sea_hud.gd").icon(p,11,Rect2(pos-Vector2(24.,24.),Vector2(48.,48.)))
	p.txt(Rect2(area.position+Vector2(171.,0),Vector2(area.size.x-171.,55)),info.summary,33,INKS[hero],0,true)
	_copy(p,Rect2(area.position+Vector2(0,78),Vector2(area.size.x,166)),info.detail,31,INKS[hero])
	_copy(p,Rect2(area.position+Vector2(0,262),Vector2(area.size.x,115)),"刃、潮、星各盖一枚，立即发动。邮戳可以留到下轮。",26,INKS[hero])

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
	Hud.portrait(p,hero,Vector2(x+37.,y+40.),36.)
	p.brush(Rect2(x+94,y,width-257,83),label,57,TITLES[hero],0)
	_button(p,Rect2(x+width-145,y+10,150,65),hero,"返回","back",-1,true,false,28)
	var divider=y+93
	_rule(p,Rect2(x,divider,width,4),hero)
	match mode:
		"ability":_abilities(p,outer,hero,x,divider,width)
		"introduction":_introduction(p,outer,hero,x,divider,width)
		"scout":_exchange(p,outer,hero,x,divider,width)
