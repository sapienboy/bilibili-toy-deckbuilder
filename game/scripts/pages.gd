extends RefCounted
## Postal counter, embarkation manifests, character actions, and the returned letter.
const Ink=Color("352b27")
const Umber=Color("775437")
const Sea=Color("114442")
const Ruby=Color("a73025")
const Ochre=Color("ca9751")
const Cream=Color("ffe7ac")
const Grey=Color("79634e")
const PAINT=[Color("9e3329"),Color("155354"),Color("5b3c6c"),Color("995620")]
const TITLES=["壹","贰","叁","肆"]
const ARTISTS=["飞羽追斩","棘甲反震","墨海侵蚀","鸣铃连锁"]
var atlas=preload("res://scripts/atlas.gd").new()
var counter

func _r(x,y,w,h):
	return Rect2(x,y,w,h)

func _seal(p,pt,r,mark,col=Ruby):
	var edge=PackedVector2Array()
	for i in 40:
		var a=TAU*i/40.0
		edge.append(pt+Vector2.from_angle(a)*r*(1+.045*sin(a*9)+.038*cos(a*6)))
	p.dot(pt+Vector2(0,5),r*1.03,Color("39141bbe"))
	p.poly(edge,col)
	p.draw_arc(pt,r*.85,0,TAU,54,Color("fdbb70"),2,true)
	p.draw_arc(pt,r*.76,.13*PI,1.5*PI,41,Color("662627"),2,true)
	p.brush(_r(pt.x-r*.68,pt.y-r*.62,r*1.36,r*1.28),mark,r*1.22,Cream)

func _ribbon(p,r,label,action,arg=-1,focus=false,enabled=true,letter_size=33):
	var x=r.position.x
	var y=r.position.y
	var w=r.size.x
	var h=r.size.y
	var on=p.hover(r) and enabled
	var bg=(Ruby if focus else Sea) if enabled else Color("594f46")
	if on:bg=bg.lightened(.15)
	var pts=PackedVector2Array([Vector2(x,y+3),Vector2(x+w,y),Vector2(x+w-9,y+h*.5),Vector2(x+w-1,y+h-2),Vector2(x+3,y+h),Vector2(x+10,y+h*.52)])
	var tr=Transform2D(0,Vector2(0,5))
	p.poly(tr*pts,Color("150e1dc0"))
	p.poly(pts,bg)
	for k in [7.,h-7]:
		p.line(Vector2(x+14,y+k),Vector2(x+w-14,y+k-2),Color("d4ac69"),1.7)
	for k in [x+24,x+w-24]:p.diamond(Vector2(k,y+h*.5),4,Ochre)
	p.brush(_r(x+36,y+2,w-72,h-6),label,letter_size if h>66 else 28,Cream if enabled else Color("b8af99"))
	p.hit(r,action,arg,enabled)

func _ticket(p,r,label,action,mark,active):
	var x=r.position.x
	var y=r.position.y
	var w=r.size.x
	var h=r.size.y
	var over=p.hover(r)
	var col=Color("fff0c6") if over else Color("edce94")
	p.draw_rect(Rect2(x+3,y+6,w,h),Color("041328c9"))
	p.draw_rect(r,Color("9f673b"))
	p.paper(r.grow(-3))
	p.draw_rect(r.grow(-3),Color(col,.48))
	p.line(Vector2(x+10,y+10),Vector2(x+w-10,y+10),Umber,1.3)
	p.line(Vector2(x+10,y+h-10),Vector2(x+w-10,y+h-10),Umber,1.3)
	var mid=r.get_center()
	for side in [x,x+w]:
		for i in 7:
			p.dot(Vector2(side,y+(i+.5)*h/7.0),3.3,Color("0a2131"))
	if w<360:
		var seal_w=h*.81
		_seal(p,Vector2(x+seal_w*.61,mid.y),h*.29,mark,Ruby if active else Sea)
		p.draw_dashed_line(Vector2(x+seal_w+9,y+11),Vector2(x+seal_w+9,y+h-11),Color("7e522ba5"),1.4,5)
		p.brush(Rect2(x+seal_w+16,y+2,w-seal_w-30,h-5),label,h*.435,Ink)
		p.hit(r,action)
		return
	var v=Vector2(x+80,mid.y)
	p.draw_dashed_line(Vector2(v.x+4,y+9),Vector2(v.x+4,y+h-10),Color("7e522ba5"),1.4,5)
	_seal(p,Vector2(x+43,mid.y),h*.33,mark,Ruby if active else Sea)
	p.brush(Rect2(x+88,y+3,w-152,h-5),label,h*.50,Ink)
	var tip=Vector2(r.end.x-35+(5 if over else 0),mid.y)
	p.line(tip-Vector2(26,0),tip,Ink,2)
	p.poly([tip+Vector2(6,0),tip-Vector2(9,7),tip-Vector2(6,0),tip-Vector2(9,-7)],Ink)
	p.hit(r,action)

func _bird(p,pt,s,angle):
	var flap=(.50+.45*sin(p.t*3.6+pt.x*.009)) if p._motion else .7
	var tr=Transform2D(angle,Vector2.ONE*s,0,pt)
	var a=Vector2(-16,-7-17*flap)
	var b=Vector2(-8,7+12*flap)
	p.poly(tr*PackedVector2Array([Vector2(-35,5),Vector2(-5,-2),a,Vector2(19,1),Vector2(-10,8)]),Color("fff2c5"))
	p.poly(tr*PackedVector2Array([Vector2(-22,2),b,Vector2(16,0),Vector2(30,-6)]),Color("f0bc6a"))
	p.line(tr*Vector2(-19,2),tr*Vector2(16,0),Color("ffffe4"),1.6)

func home(p):
	var tall=p.portrait
	var w=p.w
	var h=p.h
	var area=Rect2(0,0,w,h)
	p.picture(area,"cover",0,1,1,false,0,Color.WHITE,Vector2(.846 if tall else .5,.5))
	if tall:
		p.shade(Rect2(0,380,w,1220),Color("07162a00"),Color("041426fe"))
		p.shade(Rect2(0,840,w,760),Color("06173100"),Color("041124fc"))
	else:
		p.shade(Rect2(0,0,730,h),Color("02132889"),Color("05163100"),true)
	p.sparks(area,1.05)
	if p._motion:
		var k=fposmod(p.t*.041+.09,1.0)
		var spot=Vector2(lerpf(-90,w+90,k),h*(.64-.47*k)+28*sin(k*9))
		_bird(p,spot,.57,-.28)
		_bird(p,spot+Vector2(-65,22),.38,-.38)
	var cx=418 if tall else 322
	var y=819 if tall else 126
	if not tall:
		for spec in [["鲸",40,-82,185],["落",100,72,162],["邮",-101,-40,157],["局",-69,118,164]]:
			var r=Rect2(cx+spec[1]-110,y+spec[2]+46,222,192)
			p.brush(Rect2(r.position+Vector2(4,6),r.size),spec[0],spec[3],Color("031428ad"))
			p.brush(r,spec[0],spec[3],Color("ffedc6"))
		var sealx=cx+204
		p.draw_rect(Rect2(sealx,y-8,49,88),Ruby)
		p.draw_rect(Rect2(sealx+3,y-5,43,82),Cream,false,1.4)
		p.brush(Rect2(sealx,y-6,49,41),"归",31,Cream)
		p.brush(Rect2(sealx,y+33,49,41),"航",31,Cream)
		y=520
	else:
		p.brush(Rect2(74,746,686,184),"鲸落邮局",147,Color("05152e"))
		p.brush(Rect2(70,738,686,184),"鲸落邮局",147,Color("ffedc6"))
		_seal(p,Vector2(785,855),35,"印")
		y=956
	p.txt(Rect2(cx-245 if not tall else 25,y-33,490 if not tall else w-50,47),"在被海遗忘之前，把信送到。",28,p.GOLD)
	var mid=w*.5 if tall else cx
	var wide=505 if tall else 386
	var hh=96 if tall else 78
	var by=y+48
	var x=mid-wide/2
	if p._can_continue:
		var s=p._checkpoint
		var combat=s.has("fight") and s.get("voyage",{}).get("stage")=="battle"
		if combat:
			var width=312 if tall else 254
			_ticket(p,Rect2(mid-width-9,by,width,hh),"继续战斗","resume","续",true)
			_ticket(p,Rect2(mid+9,by,width,hh),"从头再战","retry_battle","重",false)
		else:_ticket(p,Rect2(x,by,wide,hh),"继续航行","resume","续",true)
		by+=hh+8
		var line="%s    第 %d 章 · %d/%d 站" % [p.book.hero(int(s.hero)).name,int(s.chapter),mini(int(s.stations) if s.has("stations") else 8,int(s.floor)+1),int(s.get("stations",8))]
		if combat:line+="    "+p.book.enemy(int(s.fight.enemy)).name+" · 第%d回合"%int(s.fight.turn)
		p.txt(Rect2(mid-293,by,586,39),line,22,p.IVORY)
		by+=49
	if not p._can_continue:
		_ticket(p,Rect2(x,by,wide,hh),"启    程","new","寄",true)
		by+=hh+24
	var links=[["读档","load"],["航海图鉴","archive"],["玩法手册","help"]]
	if p._can_continue:links.push_front(["新航程","new"])
	var span=738 if tall else 581
	var item=span*1.0/links.size()
	for i in links.size():
		var rect=Rect2(mid-span/2+i*item,by,item,68)
		var c=p.GOLD if p.hover(rect) else p.IVORY
		p.brush(rect,links[i][0],33 if not tall else 39,c)
		if i>0:p.diamond(Vector2(rect.position.x,rect.get_center().y),4,p.GOLD)
		p.hit(rect,links[i][1])
	var desk=Rect2(226,1351,448,109) if tall else Rect2(w-394,h-141,350,90)
	var seen=p.Registry.snapshot(p._record,0).bosses.size()
	var deck=0
	for i in 4:deck+=p.Registry.snapshot(p._record,i).seas.size()*2
	var warm=p._record.has("last_receipt")
	_ticket(p,desk,"邮局扩建","office","册",warm)
	p.txt(Rect2(desk.position.x,desk.end.y+3,desk.size.x,38),"新信笺 %d / 48   ·   信物 %d / 18"%[deck,seen],24 if tall else 21,p.IVORY)
	p.txt(Rect2(31,h-43,w-62,27),"鲸落邮局    /    试航版  "+str(ProjectSettings.get_setting("application/config/version","")),18,Color("d3dfd7bd"),0)
	for i in 2:
		var r=Rect2(w-192+i*85,21,74,81)
		var at=r.get_center()
		p.dot(at,34,Color("092538d7"))
		p.draw_arc(at,33,0,TAU,40,p.GOLD if p.hover(r) else Ochre,2,true)
		if i==0:
			p.poly([at+Vector2(-17,-6),at+Vector2(-10,-6),at+Vector2(0,-15),at+Vector2(0,15),at+Vector2(-10,6),at+Vector2(-17,6)],Cream)
			if not p.muted and p.loudness>0:
				for radius in [10.,17.]: p.draw_arc(at,radius,-.82,.82,13,Cream,2.7,true)
			else:
				p.line(at+Vector2(7,-6),at+Vector2(18,6),Cream,2)
				p.line(at+Vector2(7,6),at+Vector2(18,-6),Cream,2)
		else:
			p.draw_arc(at,13,0,TAU,30,Cream,3,true)
			p.draw_arc(at,5,0,TAU,20,Cream,2,true)
			for k in 8:
				var vec=Vector2.from_angle(PI*k/4)
				p.line(at+vec*12,at+vec*18,Cream,5)
		p.hit(r,"sound" if i==0 else "options")

func inner_bg(p,region=-1):
	var area=Rect2(0,0,p.w,p.h)
	p.scene_art(area,region)
	p.draw_rect(area,Color("041125d1"))
	p.shade(area,Color("0d243627"),Color("031120ef"))
	p.sparks(area,.35)

func top(p,title,sub=""):
	_ribbon(p,Rect2(36,26,146,66),"返回","back")
	p.brush(Rect2(184,23,p.w-368,63),title,51,p.IVORY)
	if sub!="":p.txt(Rect2(70,90,p.w-140,46),sub,23,p.MUTED)
	_ribbon(p,Rect2(p.w-182,26,146,66),"设置","options")

func _letter(p,r):
	var x=r.position.x
	var y=r.position.y
	var h=r.size.y
	var w=r.size.x
	p.draw_rect(Rect2(r.position+Vector2(6,9),r.size),Color("050c17a8"))
	p.draw_rect(Rect2(r.position+Vector2(-4,5),r.size),Color("99724c"))
	p.paper(r)
	p.draw_rect(r.grow(-11),Color("8b5a3075"),false,1.4)
	for sx in [x+20,x+w-20]:
		for sy in [y+20,y+h-20]:
			p.diamond(Vector2(sx,sy),5,Umber)
	for i in 2:
		var xx=x+31+i*(w-62)
		p.line(Vector2(xx,y+22),Vector2(xx,y+h-22),Color("9851323f"),1)

func _identity(p,pt,r,hero):
	preload("res://scripts/couriers.gd").identity(p,pt,r,hero)

func crew_page(p):
	preload("res://scripts/couriers.gd").crew(self,p)

func run_page(p,info):
	match p.v.d.stage:
		"region": atlas.region(p,info)
		"map": atlas.chart(p,info)
		"choice":
			if info.kind=="fourth":preload("res://scripts/last_chapter_page.gd").choice(p,info)
			elif info.kind in ["relic","shop","card"]:
				_get_counter().choice(p,info)
			else: atlas.story(p,info)
		"deckpick": _get_counter().deckpick(p,info)
		"ending": ending(p,info)

func _get_counter():
	if counter==null:counter=load("res://scripts/counter.gd").new()
	return counter

func ending(p,info):
	var tall=p.portrait
	var d=p.v.d
	var area=Rect2(0,0,p.w,p.h)
	p.scene_art(area,d.map_id)
	p.draw_rect(area,Color("081629ad"))
	p.sparks(area)
	var sheet=Rect2(51,349,798,1121) if tall else Rect2(534,72,982,742)
	var art=Rect2(264,30,372,331) if tall else Rect2(13,163,507,548)
	p.hero_art(art,d.hero)
	_letter(p,sheet)
	var x=sheet.position.x+63
	var y=sheet.position.y+46
	var ww=sheet.size.x-126
	p.txt(Rect2(x,y+1,ww-80,51),info.subtitle,25,Umber,0)
	_seal(p,Vector2(x+ww-28,y+46),48,"达" if info.won else "退")
	p.brush(Rect2(x,y+54,ww-63,100),info.title,69,Ink,0)
	p.line(Vector2(x,y+165),Vector2(x+ww,y+165),Umber)
	var passage=Rect2(x,y+176,ww,550 if tall else 278)
	p.wrap(passage,info.text,29 if tall else 26,Ink)
	var yy=passage.end.y+12
	p.txt(Rect2(x,yy,ww,45),"航行 %s   ·   胜利 %d 场   ·   %d 回合   ·   战中寄信 %d 封" % [p.clock_text(),d.wins,d.turns,d.mail_count],23,Sea,0,true)
	p.txt(Rect2(x,yy+57,ww,42),"%s   /   %d 张牌   ·   %d 件信物   ·   集戳 %d 次" % [p.book.hero(d.hero).name,d.deck.size(),d.relics.size(),d.combo_count],22,Umber,0)
	if p.new_rank>0:
		p.txt(Rect2(x+390,y+59,ww-405,80),p.book.hero(d.hero).name+"解锁「"+p.LEVELS[p.new_rank]+"」",29,Sea,2,true)
	if p.Registry.completed(d) and p.Registry.has_final(p._record):
		var slots=[["航行日志","journal"],["拆开回信","puzzle"],["回到邮局","finish"]]
		for i in 3:
			_ribbon(p,Rect2(x+i*ww/3.0,sheet.end.y-123,ww/3.0-4,76),slots[i][0],slots[i][1],-1,i==1,true,32)
	else:
		_ribbon(p,Rect2(x,sheet.end.y-123,ww*.45,76),"航行日志","journal")
		_ribbon(p,Rect2(x+ww*.51,sheet.end.y-123,ww*.49,76),"回到邮局","finish",-1,true)

func sheet(p,mode):
	preload("res://scripts/couriers.gd").sheet(p,mode)
