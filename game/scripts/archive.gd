extends RefCounted
## A bookcloth catalogue, loose case files and the purser's log.
## Only draw and register targets here. All modal navigation belongs to Main.
const Reliquary = preload("res://scripts/reliquary.gd")
const Mist = preload("res://scripts/mist_chart.gd")
const Case = preload("res://scripts/guild_skin.gd")
const Words=preload("res://scripts/foundation.gd")
const TABS = ["卡牌",Words.KEEPSAKE,"敌人","档案","邮戳",Words.CORRESPONDENCE]
const BLUE = Color("#102539")
const NAVY = Color("#081728")
const WINE = Color("#862822")
const SEAL = Color("#b04329")
const BRASS = Color("#d9aa65")
const HONEY = Color("#ffdb91")
const WHITE = Color("#fff1ce")
const SILVER = Color("#bfd2d4")
const DARK = Color("#362521")
const PENCIL = Color("#634432")
const JADE = Color("#13534f")
const STAMP_INKS = [Color("#a03621"),Color("#914626"),Color("#6a4060"),Color("#795028"),Color("#234362"),Color("#17614f")]
const PORT_NAMES = {"fight":"遭遇","elite":"精英","event":"奇遇","camp":"休整","shop":"商店","chest":"宝藏","boss":"首领","commission":"委托"}
const CLUES = ["纸角有一粒干硬的米。","封皮上压着朵槐花。","灯芯落下一截，烫穿了信纸。","封口处有两道浅浅的指痕。","闻得出一点糯米香。","纸边沾了几星油。","这里留着一行空白。","信封背面，一道银光倏地游了过去。"]
const MANUAL=preload("res://scripts/field_notes.gd").PAGES
const INLAYS = """
<defs>
 <linearGradient id="cloth" x2=".28" y2="1">
  <stop stop-color="#203e50"/><stop offset=".34" stop-color="#162e43"/><stop offset=".70" stop-color="#102739"/><stop offset="1" stop-color="#071520"/>
 </linearGradient>
 <linearGradient id="gold" x2="0" y2="1">
  <stop stop-color="#ffecb5"/><stop offset=".20" stop-color="#c48b48"/><stop offset=".38" stop-color="#fff0b7"/><stop offset=".65" stop-color="#a16c39"/><stop offset=".83" stop-color="#ffdd8d"/><stop offset="1" stop-color="#674023"/>
 </linearGradient>
 <linearGradient id="silk" x2="0" y2="1">
  <stop stop-color="#601e20"/><stop offset=".19" stop-color="#b5442b"/><stop offset=".82" stop-color="#8a2723"/><stop offset="1" stop-color="#4f1718"/>
 </linearGradient>
 <linearGradient id="page" x2="0" y2="1">
  <stop stop-color="#ca9159"/><stop offset=".18" stop-color="#f7deb4"/><stop offset=".74" stop-color="#ffe7ad"/><stop offset="1" stop-color="#b67b43"/>
 </linearGradient>
 <linearGradient id="ink" x2="0" y2="1">
  <stop stop-color="#0a1320"/><stop offset=".3" stop-color="#224354"/><stop offset=".7" stop-color="#122f40"/><stop offset="1" stop-color="#071825"/>
 </linearGradient>
</defs>
"""
var _silks = {}

func _print(p,key:String,r:Rect2,shade:Color=Color.WHITE):
	if not _silks.has(key):
		var wh=Vector2i(260,86)
		var content=""
		match key:
			"cloth":
				wh=Vector2i(1000,700)
				content=_weave()
			"curl":
				wh=Vector2i(116,116)
				content=_curl()
			"corners":
				wh=Vector2i(480,340)
				content=_corners()
			"opened","closed":
				wh=Vector2i(200,110)
				content=_ribbon(key=="opened")
			"letter":
				wh=Vector2i(480,340)
				content=_envelope()
			"wax":
				wh=Vector2i(144,144)
				content=_wax()
			"gold","red","blue":
				content=_ticket(key)
		var svg='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" stroke-linejoin="round" stroke-linecap="round">'%[wh.x,wh.y]+INLAYS+content+'</svg>'
		var image=Image.new()
		if image.load_svg_from_string(svg)!=OK:
			push_error("Cannot load folio plate "+key)
			return
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_silks[key]=ImageTexture.create_from_image(image)
	p.draw_texture_rect(_silks[key],r,false,shade)

func _weave()->String:
	var s="""
	<path d="M0 0H1000V700H0Z" fill="url(#cloth)"/>
	<g stroke="#c6a970" stroke-opacity=".055" fill="none">
	"""
	for i in 151:
		s+='<path d="M0 %dh1000"/>'%(i*5)
	for i in 162:
		s+='<path d="M%d 0v700"/>'%(i*6)
	s+="</g>"
	for x in [0,1000]:
		s+='<g transform="translate(%d 0) scale(%d 1)" fill="none" stroke="#e6ba74" opacity=".14">'%[x,1 if x==0 else -1]
		s+="""
		<path d="M-22 580C150 581 84 349 240 398C274 410 239 457 208 432Q219 413 232 424C219 385 148 461 212 482C316 522 370 384 472 442C539 472 411 532 398 471Q436 506 460 471Q421 436 365 502Q325 558 188 531"/>
		<path d="M0 595Q92 577 126 481Q150 391 213 391M0 615Q81 615 145 452Q101 518 206 540Q290 568 369 517M0 644Q74 636 121 535Q138 509 165 544Q234 583 352 539"/>
		<path d="M50 75Q132 29 195 97Q231 119 238 99Q229 76 209 96Q209 94 207 88Q215 69 238 78Q272 95 249 113C196 157 93 50 87 113C75 147 200 126 240 156"/>
		<circle cx="204" cy="347" r="167"/><circle cx="204" cy="347" r="176"/>
		</g>"""
	s+='<g fill="#ffd686" opacity=".20">'
	for i in 60:
		s+='<circle cx="%d" cy="%d" r="%.2f"/>'%[(i*911)%995,(i*29*i+17)%697,.6+i%3*.55]
	return s+'</g>'

func _ribbon(active:bool)->String:
	var col="silk" if active else "ink"
	return """
	<path d="M3 5H195V105L101 86 5 105Z" fill="#100e15" opacity=".82"/>
	<path d="M5 3H192V100L100 80 8 100Z" fill="url(#%s)" stroke="#754624" stroke-width="3"/>
	<path d="M13 6V93L100 74 186 93V7" stroke="#f1cf87" fill="none" stroke-width="2" opacity=".77"/>
	<path d="M5 4H192M5 11H192" stroke="url(#gold)" stroke-width="3"/>
	<circle cx="18" cy="15" r="4" fill="url(#gold)"/><circle cx="181" cy="15" r="4" fill="url(#gold)"/>
	"""%col

func _ticket(style:String)->String:
	var fill={"gold":"page","red":"silk","blue":"ink"}[style]
	return """
	<path d="M2 18L18 6 244 7 259 20V70L244 84H16L2 71Z" fill="#1c1217" opacity=".64"/>
	<path d="M3 18Q17 16 18 4H240Q240 16 256 18V65Q242 68 240 78H18Q17 68 3 65Z" fill="url(#%s)" stroke="url(#gold)" stroke-width="3"/>
	<path d="M11 21Q21 19 23 11H234Q237 20 248 21V61Q237 65 234 71H24Q22 64 11 61Z" fill="none" stroke="#d59b54" stroke-width="1.5"/>
	<path d="M17 42L25 34 33 42 25 50ZM226 42L234 34 242 42 234 50Z" fill="url(#gold)" stroke="#72512c"/>
	"""%fill

func _curl()->String:
	return """
	<path d="M0 0H112L82 14H21L14 82 0 111Z" fill="url(#gold)" stroke="#623b25" stroke-width="2"/>
	<path d="M18 64C42 49 77 39 80 61C82 79 50 79 54 59C64 72 69 57 59 55C39 50 25 88 0 86M27 45C37 27 36 14 78 14Q46 18 56 29Q47 27 43 37" fill="url(#gold)" stroke="#714822"/>
	<path d="M14 56L24 39 39 23 16 23ZM48 10Q32 42 10 50L7 7Z" fill="#242537"/>
	<path d="M13 16Q50 54 90 15M14 15Q27 45 11 67" stroke="#f2c575" stroke-width="2" fill="none"/><circle cx="10" cy="10" r="4.5" fill="url(#gold)"/>
	"""

func _corners()->String:
	var s=""
	for i in 4:
		var fx=1 if i%2==0 else -1
		var fy=1 if i<2 else -1
		s+='<g transform="translate(%d %d) scale(%d %d)">'%[0 if fx==1 else 480,0 if fy==1 else 340,fx,fy]
		s+='<path d="M0 0H62L0 62Z" fill="#4b2e21" stroke="#2c1a16" stroke-width="2"/><path d="M0 0H55L0 55Z" fill="url(#gold)"/><path d="M6 6H38L6 38Z" fill="#7b3027"/><circle cx="13" cy="13" r="4" fill="#ffdb8e"/></g>'
	return s

func _wax()->String:
	return """
	<path d="M11 55Q8 32 33 28Q47 1 69 13Q84-1 113 20Q122 31 131 43Q141 59 132 79Q147 99 114 114Q106 136 85 133Q55 149 32 123Q3 111 15 91Q-7 77 11 55Z" fill="url(#silk)" stroke="#5b171b" stroke-width="4"/>
	<circle cx="72" cy="71" r="51" fill="url(#silk)" stroke="#601c20" stroke-width="6"/>
	<circle cx="72" cy="71" r="45" fill="none" stroke="#fa915e" stroke-width="3"/>
	<path d="M24 51Q42 11 81 21M52 114Q96 135 119 88" fill="none" stroke="#f6804b" stroke-width="3"/>
	"""
func _envelope()->String:
	return """
	<path d="M11 14H468V328H11Z" fill="url(#page)" stroke="#693123" stroke-width="6"/>
	<path d="M23 313L198 146H271L462 319Z" fill="url(#page)" stroke="#9a673b" stroke-width="3"/>
	<path d="M10 20L218 196Q237 215 254 200L471 24Z" fill="#aa7952"/>
	<path d="M11 14H468L251 190Q240 199 223 189Z" fill="#f9e6b9" stroke="#a47540" stroke-width="3"/>
	<path d="M18 16L233 179 464 15" stroke="#fffcde" stroke-width="4" fill="none"/>
	<path d="M26 28H451M26 311H449" stroke="#a44a2a" stroke-dasharray="14 14" stroke-width="6"/>
	"""

# Page bindings and controls shared by the collection and the pause menu.
func _tool(p,r:Rect2,label:String,action:String,arg:int=-1,style:String="blue",enabled:bool=true)->void:
	var focus=enabled and p.hover(r)
	var front=r
	if focus: front.position.y-=2
	var shade=Color.WHITE if enabled else Color("#939093")
	var selected=style if not focus else "gold"
	_print(p,selected,front,shade)
	var tone=DARK if selected=="gold" else WHITE
	var area=front.grow_individual(-front.size.x*.129,0,-front.size.x*.129,-5)
	p.txt(area,label,minf(front.size.y*.405,30),tone,1,true)
	p.hit(r,action,arg,enabled)

func _seal(p,at:Vector2,size:float,stamp:String):
	var r=Rect2(at-Vector2.ONE*size,Vector2.ONE*size*2)
	_print(p,"wax",r)
	var zone=r.grow(-size*.39)
	if stamp=="":p.icon_mail(at,size*.91,HONEY)
	else:p.brush(zone,stamp,size*1.01,HONEY)

func _rule(p,r:Rect2,tone:Color):
	var center=r.get_center()
	var y=center.y
	p.line(Vector2(r.position.x,y),center-Vector2(12,0),tone,1.35)
	p.line(Vector2(r.end.x,y),center+Vector2(12,0),tone,1.35)
	p.diamond(center,6,tone)
	p.diamond(Vector2(r.position.x,y),3,tone)
	p.diamond(Vector2(r.end.x,y),3,tone)

func _fold(p,r:Rect2,vertical:bool=true):
	var width=minf(36,r.size.x*.038)
	if vertical:
		var x=r.get_center().x
		p.shade(Rect2(x-width,r.position.y,width,r.size.y), Color("#6c381000"),Color("#57311f6e"),true)
		p.shade(Rect2(x,r.position.y,width,r.size.y),Color("#7d441e54"),Color("#7f471300"),true)
		p.line(Vector2(x,r.position.y),Vector2(x,r.end.y),Color("#69402196"),1.55)
		for i in 4:
			var at=Vector2(x,r.position.y+r.size.y*(.095+i*.27))
			p.line(at-Vector2(12,1),at+Vector2(12,-1),DARK,4)
			p.line(at-Vector2(12,3),at+Vector2(12,-4),BRASS,1.65)
	else:
		var y=r.get_center().y
		p.shade(Rect2(r.position.x,y-24,r.size.x,24),Color("#6c381000"),Color("#57311f34"))
		p.line(Vector2(r.position.x,y),Vector2(r.end.x,y),Color("#8451277a"),1.0)

func _paper(p,r:Rect2,spine:bool=false,seed_value:int=0):
	p.draw_rect(Rect2(r.position+Vector2(0,7),r.size),Color("#241a1aac"))
	for i in [5,3]:
		p.draw_rect(Rect2(r.position+Vector2(-2,i),r.size+Vector2(4,0)),Color("#dba364"))
		p.draw_rect(Rect2(r.position+Vector2(-2,i),r.size+Vector2(4,0)),Color("#59351e"),false,1)
	p.paper(r,seed_value)
	p.shade(Rect2(r.position,Vector2(27,r.size.y)),Color("#84431755"),Color("#c8861c00"),true)
	p.shade(Rect2(r.end-Vector2(27,r.size.y),Vector2(27,r.size.y)),Color("#c8861c00"),Color("#84431744"),true)
	p.draw_rect(r.grow(-9),Color("#8a5b3488"),false,1.0)
	p.draw_rect(r.grow(-13),Color("#955c293d"),false,1.0)
	if spine: _fold(p,r)

func _cloth(p,r:Rect2):
	_print(p,"cloth",r)
	p.draw_rect(r.grow(-8),Color(BRASS,.8),false,2)
	p.draw_rect(r.grow(-13),Color(BRASS,.34),false,1.3)
	_print(p,"curl",Rect2(r.position,Vector2(78,78)))
	p.line(Vector2(r.end.x-62,r.end.y-20),r.end-Vector2(20,20),BRASS,2)
	p.line(r.end-Vector2(20,62),r.end-Vector2(20,20),BRASS,2)
	p.diamond(r.end-Vector2(21,21),7,HONEY)
	var y=r.position.y+73
	while y<r.end.y-35:
		var point=Vector2(r.position.x+13,y)
		p.dot(point,5,NAVY)
		p.line(point-Vector2(8,0),point+Vector2(8,0),BRASS,3)
		y+=68

func _pager(p,cy:float,page:int,pages:int,action:String,center:float):
	var count=maxi(1,pages)
	var height=80.0 if p.portrait else 63.0
	var width=170.0 if p.portrait else 157.0
	var top=cy-height*.5
	var pairs=113.0
	_tool(p,Rect2(center-pairs-width,top,width,height),"上页",action,page-1,"blue",page>0)
	_tool(p,Rect2(center+pairs,top,width,height),"下页",action,page+1,"blue",page+1<count)
	p.txt(Rect2(center-pairs,top,2*pairs,height),"%02d   /   %02d" % [page+1,count],27 if p.portrait else 25,HONEY)
	for side in [-1,1]:
		var x=center+side*(pairs+width+43)
		p.line(Vector2(x,cy),Vector2(x+side*(72 if p.portrait else 136),cy),Color(BRASS,.58),1.3)
		p.diamond(Vector2(x,cy),4,BRASS)

func _folio_area(p)->Rect2:
	return Rect2(42,207,p.w-84,p.h-332)

func _trim_photo(p,r:Rect2)->void:
	p.draw_rect(r,BRASS,false,3)
	p.draw_rect(r.grow(-6),Color("#fff1bb85"),false,1)
	_print(p,"corners",r.grow(2))

func _page_index(page:int,number:int,per:int)->int:
	return clampi(page,0,maxi(0,ceili(float(number)/per)-1))

func _title(p):
	var tall=p.portrait
	_cloth(p,Rect2(0,0,p.w,p.h))
	_tool(p,Rect2(57,24,140,70),"返回","back")
	_tool(p,Rect2(p.w-192,24,139,70),"设置","options")
	p.brush(Rect2(p.w*.5-194,12,380,86),"航海图鉴",59,HONEY)
	_seal(p,Vector2(p.w*.5+159,56),31,"藏")
	if not tall:
		_rule(p,Rect2(245,49,359,20),Color(BRASS,.74))
		_rule(p,Rect2(p.w-581,49,334,20),Color(BRASS,.74))
	var span=minf(1310,p.w-82)
	var width=span/TABS.size()
	var left=(p.w-span)*.5
	p.line(Vector2(37,108),Vector2(p.w-37,108),Color(BRASS,.66),3)
	for i in TABS.size():
		var active=p.cat_tab==i
		var height=100.0 if active else 85.0
		var r=Rect2(left+i*width+4,104,width-8,height)
		if not active and p.hover(r):r.size.y+=7
		_print(p,"opened" if active else "closed",r)
		p.brush(Rect2(r.position.x+4,r.position.y+11,r.size.x-8,56),TABS[i],37 if active else 33,WHITE if active or p.hover(r) else HONEY)
		p.hit(r,"tab",i)

func paint(p):
	_title(p)
	match p.cat_tab:
		0: _cards(p)
		1: _relics(p,_catalog_relics(p),false)
		2: _foes(p)
		3: _tale(p)
		4: _stamps(p)
		5: _epilogues(p)

func _filter(p,r:Rect2,label:String,action:String,arg:int,active:bool,tone:Color):
	var over=p.hover(r)
	var c=HONEY if over or active else SILVER
	if active:
		var sx=r.position.x
		var sy=r.end.y-12
		var ink=Color(tone,.91)
		var width=r.size.x
		p.poly(PackedVector2Array([Vector2(sx+6,sy+3),Vector2(sx+11,sy-3),Vector2(sx+width*.52,sy-5),Vector2(sx+width-5,sy-1),Vector2(sx+width-13,sy+3),Vector2(sx+width*.76,sy+2),Vector2(sx+width*.67,sy+3)]),ink)
		p.line(Vector2(sx+width*.32,sy+6),Vector2(sx+width-21,sy+4),Color(tone,.8),1)
		c=WHITE
	p.txt(Rect2(r.position, r.size-Vector2(0,8)),label,28 if p.portrait else 26,c,1,active)
	p.hit(r,action,arg)

func _open_card(p,hero:int,index:int)->bool:
	return index<52 or (p.has_method("card_open") and p.card_open(hero,index))

func _closed_card(p,r:Rect2,hero:int,index:int)->void:
	var region=floori((index-52)/2.0)
	var c=Color(Case.PALETTE[hero][3])
	var inner=Color(Case.PALETTE[hero][0])
	var center=r.get_center()
	p.box(r,inner,c,14,3)
	p.draw_rect(r.grow(-9),Color(c,.69),false,1.4)
	var face=r.grow(-15)
	p.scene_art(face,region)
	p.draw_rect(face,Color(inner,.77))
	_print(p,"corners",face,Color(c,.78))
	p.draw_arc(center-Vector2(0,21),79,0,TAU,64,Color(c,.64),1.7,true)
	p.draw_arc(center-Vector2(0,21),73,0,TAU,64,Color(c,.34),1.6,true)
	_print(p,"letter",Rect2(center-Vector2(68,69),Vector2(136,96)),Color(c,.82))
	_seal(p,center-Vector2(0,16),31,"封")
	p.txt(Rect2(face.position.x+21,face.position.y+23,face.size.x-42,38),"密件  %02d"%(index-51),24,c)
	p.txt(Rect2(face.position.x+7,face.end.y-88,face.size.x-14,36),"初次闯过",25,c)
	p.brush(Rect2(face.position.x+12,face.end.y-56,face.size.x-24,42),p.v.region(region).name,34,WHITE)

func _cards(p):
	p.cards.terms.clear_layer()
	var tall=p.portrait
	var active=int(p.cat_hero)
	var chosen=int(p.cat_rank)
	var ids=p.book.collection_ids(active) if p.book.has_method("collection_ids") else p.book.ids(active)
	var filtered=[]
	var opened=0
	for i in ids.size():
		if not p.book.is_card(ids[i],active):continue
		if chosen==5:
			if p.book.card(ids[i]).kind!="power":continue
		elif chosen>=0 and p.book.card(ids[i]).rank!=chosen:continue
		if _open_card(p,active,i):opened+=1
		filtered.append(i)
	var count=filtered.size()
	var hero_y=205
	var h=70 if tall else 59
	var hero_w=190 if tall else 136
	for i in 4:
		var r=Rect2(64+i*hero_w,hero_y,hero_w-4,h)
		var art=Rect2(r.position+Vector2(0,1),Vector2(h-4,h-4))
		p.hero_art(art,i)
		var offset=h-4
		_filter(p,Rect2(r.position+Vector2(offset,0),r.size-Vector2(offset,0)),p.book.hero(i).name,"filter_hero",i,active==i,p.ACCENTS[i])
		p.hit(art,"filter_hero",i)
	var rx=53 if tall else 679
	var rw=(p.w-rx-53)/7.0
	var rank_y=279 if tall else 205
	if not tall:p.line(Vector2(650,213),Vector2(650,251),Color(BRASS,.55),1.4)
	for i in 7:
		var label="能力" if i==6 else ("全部" if i==0 else p.RANKS[i-1])
		var col=Color("84e8c9") if i==6 else (HONEY if i==0 else p.RANK_COLOR[i-1])
		var r=Rect2(rx+i*rw,rank_y,rw-5,h)
		_filter(p,r,label,"rank",i-1,chosen==i-1,col)
		if i>0:p.diamond(Vector2(r.position.x+15,r.get_center().y-4),6,col)
	var hint=p.book.hero(active).title+"   ·   %d/%d 张   ·   点选查看升级"%[opened,count]
	var hint_y=352 if tall else 279
	p.txt(Rect2(56,hint_y,p.w-112,41),hint,25,SILVER)
	for side in [-1,1]:
		var line_w=92 if tall else 359
		var x=p.w*.5+259 if side==1 else p.w*.5-259-line_w
		_rule(p,Rect2(x,hint_y+16,line_w,10),Color(BRASS,.52))
	var per=9 if tall else 6
	var cols=3 if tall else 6
	var page=_page_index(p.cat_page,count,per)
	var item=Vector2(237,334) if tall else Vector2(228,359)
	var gap=20 if tall else 22
	var step=item.x+gap
	var n_rows=ceili(float(mini(per,count-page*per))/cols)
	var base_y=408.0 if tall else 365.0
	if tall and n_rows<3:base_y+=(3-n_rows)*181
	for j in mini(per,count-page*per):
		var idx=filtered[page*per+j]
		var row=floori(float(j)/cols)
		var n=mini(cols,count-page*per-row*cols)
		var left=(p.w-n*step+gap)*.5
		var cr=Rect2(Vector2(left+(j%cols)*step,base_y+row*(item.y+28)),item)
		if not _open_card(p,active,idx):
			_closed_card(p,cr,active,idx)
			continue
		var active_card=p.hover(cr)
		if active_card:cr.position.y-=5
		var id=ids[idx]
		p.cards.paint(p,id,cr,false,false,active_card)
		p.hit(cr,"catalog_card",idx)
	if count==0:
		_seal(p,Vector2(p.w*.5,p.h*.56),62,"空")
		p.txt(Rect2(52,p.h*.56+75,p.w-104,65),"没有符合条件的牌，试试选择「全部」。",29,SILVER)
	_pager(p,p.h-(64 if tall else 76),page,ceili(count/float(per)),"catalog_page",p.w*.5)
	if count>0:p.cards.terms.peek(p,312)


func relic_page_size(p)->int:
	return 6 if p.portrait else 8

func _catalog_relics(p)->Array:
	var items=Reliquary.catalogue().filter(func(id):return id<Reliquary.Gifts.LIMIT)
	# 沿途朋友送来的物件，收到才装订。不替未曾相遇的人留空页。
	for id in range(Reliquary.Gifts.LIMIT,Words.RELICS):
		if p.relic_open(id):items.append(id)
	return items

func _relic_visible(p,id:int)->bool:
	if id<0 or id>=Words.RELICS:return false
	# A voyage restored from another profile can carry an object the local
	# catalogue has never recorded. Reveal that object, not its whole set.
	if p.screen=="run":
		if id in p.v.d.get("relics",[]) or p.v.preview_relic(id):return true
		# 跨设备续航时，首胜收条可能还留在上一台。只准看摊开的三件。
		var reward=p.v.d.get("page",{})
		if id in range(Words.COMMON_RELICS,Words.ORDINARY_POOL_END) and reward.get("kind") in ["shop","relic"]:
			for offered in reward.get("options",[]):
				if offered.get("relic",-1)==id:return true
		if Reliquary.Gifts.valid(id) and reward.get("kind")=="relic" and reward.get("source")=="boss" and reward.get("enemy")==Reliquary.keeper(id):
			for offered in reward.get("options",[]):
				if offered.get("relic",-1)==id:return true
	return id<Words.COMMON_RELICS or (p.has_method("relic_open") and p.relic_open(id))

func _relics(p,items,owned:bool):
	var tall=p.portrait
	var per=relic_page_size(p)
	var columns=1 if tall else 2
	var rows=6 if tall else 4
	var page=_page_index(p.overlay_page if owned else p.cat_page,items.size(),per)
	var r=_folio_area(p)
	if owned:
		r=Rect2(85,215,p.w-170,p.h-437) if tall else Rect2(140,167,p.w-280,p.h-339)
	_paper(p,r,not tall,2)
	var spacing=40 if tall else 72
	var width=(r.size.x-spacing*2-(columns-1)*spacing)/columns
	var step=(r.size.y-45)/rows
	var edge=minf(step-24,143)
	for i in mini(per,items.size()-page*per):
		var row=floori(float(i)/columns)
		var id=int(items[page*per+i])
		var open=_relic_visible(p,id)
		var item=p.book.relic(id) if open else {}
		var target=Rect2(r.position.x+spacing+(i%columns)*(width+spacing),r.position.y+23+row*step,width,step-1)
		var center=target.get_center()
		var art=Rect2(target.position.x+5,center.y-edge*.5,edge,edge)
		if open:p.relic_art(art,id)
		else:
			item={"name":"守门人的密匣","text":"打赢相应的守门人，才可查阅。"}
			p.draw_rect(art,NAVY)
			_seal(p,art.get_center(),edge*.33,"封")
		_trim_photo(p,art)
		if open:
			var ribbon=Rect2(art.get_center().x-32,art.end.y-24,64,29)
			p.box(ribbon,Color("201825"),item.color,4.,1.4)
			p.txt(ribbon,item.rarity,20,item.color,1,true)
		var x=art.end.x+22
		var line_w=target.end.x-x-4
		var hover=open and p.hover(target)
		var owner=p.book.hero(floori((id-36)/6.0)).name if id>=36 and id<60 else ""
		var tag=72
		if id>=Reliquary.Gifts.LIMIT:
			owner="奇遇"
		elif id>=Words.COMMON_RELICS:
			owner="待启"
			if open:
				owner=p.book.enemy(Reliquary.keeper(id)).name+(" · 专属" if Reliquary.Gifts.valid(id) else " · 首胜")
				tag=196
		p.brush(Rect2(x,target.position.y+6,line_w-tag-10,step*.43),item.name,39 if tall else 35,WINE if hover else DARK,0)
		p.txt(Rect2(target.end.x-tag-8,target.position.y+8,tag,step*.39),owner if owner!="" else "%02d"%(id+1),23,WINE,2)
		var y=target.position.y+step*.46
		var body=Rect2(x,y,line_w,target.end.y-y-10)
		if open:p.relic_terms.effect(p,body,item.text,26 if tall else 23,PENCIL)
		else:p.wrap(body,item.text,26 if tall else 23,PENCIL)
		if row<rows-1:
			p.draw_dashed_line(Vector2(target.position.x,target.end.y),target.end,Color(PENCIL,.39),1.4,7)
		if hover:
			p.line(Vector2(x,y-1),Vector2(x+82,y-1),SEAL,2.4)
			p.diamond(Vector2(x+85,y-1),5,SEAL)
		p.hit(target,"relic_detail",id,open)
	if items.is_empty():
		_seal(p,r.get_center()-Vector2(0,55),66,"藏")
		p.txt(Rect2(r.position.x,r.get_center().y+55,r.size.x,64),"沿途取得的信物会收在这里。",29,PENCIL)
	var cy=p.h-(150 if tall else 110) if owned else p.h-66
	_pager(p,cy,page,ceili(items.size()/float(per)),"overlay_page" if owned else "catalog_page",p.w*.5)
	if not tall and not items.is_empty():
		var label="随身 %d 件"%items.size() if owned else "信物 %d 至 %d  /  共 %d 件"%[page*per+1,mini((page+1)*per,items.size()),items.size()]
		p.txt(Rect2(48 if not owned else 149,cy-27,284 if not owned else 188,54),label,22,HONEY)

func _boss(p,id:int)->bool:
	return p.book.is_boss(id) if p.book.has_method("is_boss") else id in range(11,17)

func _foe_region(p,id:int)->int:
	if _boss(p,id):
		var base=p.book.chapter_boss(id) if p.book.has_method("chapter_boss") else id
		return clampi(int(base)-11,0,5)
	if p.book.has_method("foe_pool") and p.book.has_method("elite_pool"):
		for i in 6:
			if id in p.book.foe_pool(i) or id in p.book.elite_pool(i):return i
	for n in 6:
		var zone=p.v.region(n)
		if id in zone.foes or id in zone.guards:return n
	return 0

var _bestiary=[]
func _populate_foes(p):
	if not _bestiary.is_empty():return
	var groups=[[],[],[]]
	var listed=p.book.enemy_ids() if p.book.has_method("enemy_ids") else range(p.book.ENEMIES.size())
	for id in listed:
		var enemy=p.book.enemy(id)
		if enemy==null or not enemy.has("name") or str(enemy.name).is_empty():continue
		var region=_foe_region(p,id)
		var elite=p.book.has_method("elite_pool") and id in p.book.elite_pool(region)
		var role=0 if _boss(p,id) else (1 if elite else 2)
		groups[role].append({"id":id,"region":region,"role":role})
	for cards in groups:
		cards.sort_custom(func(a,b):return a.region<b.region if a.region!=b.region else a.id<b.id)
		_bestiary.append_array(cards)

func _foes(p):
	_populate_foes(p)
	var known=p.Registry.snapshot(p._record,0).bosses
	var tall=p.portrait
	var per=4 if tall else 3
	var page=_page_index(p.cat_page,_bestiary.size(),per)
	var sheet=_folio_area(p)
	_paper(p,sheet,false,4)
	var extent=(sheet.size.y-55)/per if tall else (sheet.size.x-53)/per
	var last=mini(per,_bestiary.size()-page*per)
	for j in last:
		var position=page*per+j
		var item=_bestiary[position]
		var id=item.id
		var open=item.role!=0 or id in known
		var foe=p.book.enemy(id)
		var map_id=item.region
		var extra=(per-last)*extent*.5
		var core=Rect2(sheet.position+Vector2(28,29+extra+j*extent),Vector2(sheet.size.x-56,extent)) if tall else Rect2(sheet.position+Vector2(27+extra+j*extent,27),Vector2(extent,sheet.size.y-54))
		var art=Rect2(core.position+Vector2(8,16),Vector2(268,core.size.y-32)) if tall else Rect2(core.position+Vector2(23,10),Vector2(core.size.x-46,292))
		p.scene_art(art,map_id)
		p.shade(art,Color("#0d1a2314"),Color("#0b1c37a6"))
		p.enemy_art(art.grow(-10),id)
		_trim_photo(p,art)
		if item.role==0:
			var tab=Rect2(art.end.x-113,art.end.y-49,106,42)
			p.box(tab,Color("091527eb"),HONEY if p.hover(core) else BRASS,6)
			p.txt(tab,"听潮室",23,HONEY,1,true)
			p.hit(core.grow(-1),"listen",id)
		var left=art.end.x+19 if tall else art.position.x
		var width=core.end.x-left-7 if tall else art.size.x
		var y=core.position.y+20 if tall else art.end.y+12
		var role=["守门人","精英","生灵"][item.role]+"  ·  "+p.v.region(map_id).name
		if open and str(foe.get("skill",""))!="":role+="  ·  "+foe.skill
		p.txt(Rect2(left,y,width,36),role,24 if tall else 21,WINE if item.role==0 else JADE)
		var second=str(foe.get("phase2","")) if open else ""
		var title_h=69 if tall or second=="" else 55
		p.brush(Rect2(left,y+36,width,title_h),foe.name,43 if tall else 42,DARK)
		_rule(p,Rect2(left+width*.21,y+title_h+36,width*.58,12),Color(PENCIL,.62))
		if not open:
			p.wrap(Rect2(left+4,y+128,width-8,112 if tall else 74),"打赢这位守门人，招式就记在这里。",26 if tall else 23,PENCIL,1)
		elif second!="":
			var guide=foe.get("counter",foe.trait)
			p.wrap(Rect2(left+4,y+title_h+49,width-8,66 if tall else 53),guide,25 if tall else 22,PENCIL,1)
			var onset=y+(192 if tall else 162)
			p.wrap(Rect2(left+4,onset,width-8,65 if tall else 50),"觉醒 · "+second,24 if tall else 21,WINE,1)
		else:
			p.wrap(Rect2(left+4,y+128,width-8,112 if tall else 74),foe.trait,26 if tall else 23,PENCIL,1)
		if j+1<last:
			var edge=Vector2(core.position.x+25,core.end.y) if tall else Vector2(core.end.x,core.position.y+22)
			var end=core.end-Vector2(25,0) if tall else core.end-Vector2(0,22)
			p.draw_dashed_line(edge,end,Color(PENCIL,.37),1.3,6)
	_pager(p,p.h-65,page,ceili(float(_bestiary.size())/per),"catalog_page",p.w*.5)

func _tale(p):
	var tall=p.portrait
	var items=p.v.archives()
	var i=clampi(p.cat_page,0,items.size()-1)
	var record=items[i]
	var sheet=_folio_area(p)
	_paper(p,sheet,not tall,3+i)
	var art=Rect2(sheet.position+Vector2(42,54),Vector2(sheet.size.x-84,455)) if tall else Rect2(sheet.position+Vector2(53,84),Vector2(sheet.size.x*.5-108,356))
	p.scene_art(art,record.get("map_id",-1))
	_trim_photo(p,art)
	var caption=Rect2(art.position.x,art.end.y+16,art.size.x,61)
	p.txt(caption,("沿海见闻" if i<6 else "旧日卷宗")+"   ·   %02d"%(i+1),24,PENCIL)
	var x=sheet.position.x+55 if tall else sheet.get_center().x+66
	var span=sheet.end.x-x-61
	var y=caption.end.y+20 if tall else sheet.position.y+49
	p.brush(Rect2(x,y,span,86),record.title,54,DARK,0)
	p.txt(Rect2(x,y+91,span,47),record.subtitle,30 if tall else 24,WINE,0,true)
	p.line(Vector2(x,y+151),Vector2(x+span,y+151),Color(PENCIL,.48),1.3)
	p.wrap(Rect2(x,y+165,span,sheet.end.y-y-224),record.text,31 if tall else 27,DARK)
	_seal(p,Vector2(art.end.x-32,art.end.y-9),54,"阅")
	_pager(p,p.h-65,i,items.size(),"catalog_page",p.w*.5)

func _imprint(p,at:Vector2,r:float,ink:Color,text:String,number:int):
	p.draw_arc(at,r,0,TAU,50,ink,2.5,true)
	p.draw_arc(at,r*.89,0,TAU,50,ink,1.3,true)
	for i in 18:
		var dir=Vector2.from_angle(i*TAU/18.0)
		p.line(at+dir*r*.89,at+dir*r,ink,1.7)
	p.brush(Rect2(at+Vector2(-r*.79,-r*.58),Vector2(r*1.58,r*.88)),text,r*.65,ink)
	p.line(at+Vector2(-r*.61,r*.31),at+Vector2(r*.61,r*.31),ink,1.45)
	p.txt(Rect2(at+Vector2(-r*.47,r*.3),Vector2(r*.94,r*.46)),"%02d"%number,r*.32,ink)

func _stamps(p):
	var records=p._record.get("stamps",[])
	var tall=p.portrait
	var page=clampi(p.cat_page,0,5)
	var sheet=_folio_area(p)
	_paper(p,sheet,false,14+page)
	var all=p.v.postmarks()
	var collected={}
	for mark in records:
		collected["%d/"%int(mark.map_id)+str(mark.kind)]=true
	var height=143 if tall else 93
	var pos=sheet.position
	var cx=sheet.get_center().x
	var total=p._record.get("unlocked",[]).size()
	var summary="收藏 %d/48    送达 %d 次    回信 %d/8"%[collected.size(),int(p._record.get("wins",0)),total]
	p.brush(Rect2(pos.x+38,pos.y+20,sheet.size.x-76 if tall else 480,62),p.v.region(page).name+"邮印",42,DARK,1 if tall else 0)
	var sx=pos.x+33 if tall else cx-150
	p.txt(Rect2(sx,pos.y+(79 if tall else 25),sheet.end.x-sx-40,53),summary,26,PENCIL,1 if tall else 2)
	_rule(p,Rect2(pos.x+38,pos.y+height-7,sheet.size.x-76,12),Color(SEAL,.62))
	var width=(sheet.size.x-86)*.5
	var stride=(sheet.size.y-height-23)*.25
	for i in 8:
		var item=all[page*8+i]
		var found=collected.has("%d/"%page+item.kind)
		var x=pos.x+32+(i%2)*(width+22)
		var y=pos.y+height+floori(i*.5)*stride
		var radius=53 if tall else 45
		var stamp=Vector2(x+width*.5,y+67) if tall else Vector2(x+radius+17,y+stride*.5)
		var ink=STAMP_INKS[page] if found else Color(PENCIL,.40)
		_imprint(p,stamp,radius,ink,PORT_NAMES[item.kind],page*8+i+1)
		var left=x+8 if tall else x+125
		var w=width-(left-x)-9
		var top=y+(127 if tall else 9)
		var name=item.title if found else "待盖 · "+PORT_NAMES[item.kind]
		var copy=item.text if found else ("接下守门人的委托，办妥后取戳。" if item.kind=="commission" else "在此地完成一次"+PORT_NAMES[item.kind]+"。")
		p.txt(Rect2(left,top,w,43),name,28 if tall else 25,WINE if found else PENCIL,1 if tall else 0,true)
		p.wrap(Rect2(left,top+44,w,stride-(top-y)-51),copy,24 if tall else 22,DARK if found else PENCIL,1 if tall else 0)
		if i<6:
			p.draw_dashed_line(Vector2(x,y+stride),Vector2(x+width,y+stride),Color(PENCIL,.34),1.2,7)
	p.line(Vector2(cx,pos.y+height+16),Vector2(cx,sheet.end.y-29),Color(PENCIL,.27),1.4)
	_pager(p,p.h-65,page,6,"catalog_page",p.w*.5)

func _epilogues(p):
	var album=p._record.get("album",{})
	var tall=p.portrait
	var ix=clampi(p.cat_page,0,7)
	var entry=album.get(str(ix),{})
	var found=not entry.is_empty()
	var sheet=_folio_area(p)
	_paper(p,sheet,not tall,71+ix)
	var portrait=Rect2(175,249,550,342) if tall else Rect2(139,247,543,331)
	if found:
		var route=entry.get("route",[])
		if not route.is_empty():p.scene_art(portrait,int(route[-1]))
		p.shade(portrait,Color("#131b2720"),Color("#122137af"))
		p.hero_art(portrait.grow(-13),int(entry.who))
		_trim_photo(p,portrait)
	else:
		_print(p,"letter",portrait)
		_seal(p,portrait.get_center(),70,"封")
	var count="回信 %d / 8    ·    各留最近一封"%album.size()
	p.txt(Rect2(portrait.position.x,portrait.end.y+7,portrait.size.x,51),count,23,PENCIL)
	var played=p.Registry.has_final(p._record) and p._record.get("true_ending",false)
	var ready=p.Registry.has_final(p._record)
	var clue="蓝信箱底刻了几行小字。拿到灯下照照。"
	if played:clue="值夜簿就搁在灯下。"
	elif ready:clue="蓝信箱的门关不上了，像是卡着什么。"
	var button=Rect2(118,658,239,80) if tall else Rect2(128,657,206,76)
	_tool(p,button,"灯下回信","office",2,"red" if ready and not played else "blue")
	var end=782 if tall else 716
	p.wrap(Rect2(button.end.x+16,button.position.y,end-button.end.x-16,button.size.y),clue,25 if tall else 23,WINE)
	var x=110 if tall else 849
	var w=sheet.end.x-x-63
	var y=750 if tall else 257
	p.txt(Rect2(x,y,w,37),"回信第 %02d 号"%(ix+1),24,WINE)
	p.brush(Rect2(x,y+44,w,86),entry.name if found else "尚未寄达",51,DARK)
	_rule(p,Rect2(x+26,y+138,w-52,9),Color(SEAL,.55))
	if found:
		var meta=p.book.hero(int(entry.who)).name+"    /    "+" · ".join(entry.letters)+"    /    "+entry.duration
		p.txt(Rect2(x,y+165,w,42),meta,24,JADE)
		p.wrap(Rect2(x,y+226,w,sheet.end.y-y-258),entry.text,29 if tall else 25,DARK)
	else:
		p.wrap(Rect2(x,y+203,w,160),CLUES[ix],32,PENCIL,1)
	_pager(p,p.h-65,ix,8,"catalog_page",p.w*.5)


# Modal pages use the same cloth cover. Opening one never changes a selection.
func _overlay_header(p,r:Rect2,title:String,hero:int=-1):
	if hero in range(4):
		Case.desk(p,r,hero,true)
	else:_cloth(p,r)
	_tool(p,Rect2(r.end.x-158,r.position.y+21,128,67),"返回","back")
	p.brush(Rect2(r.position.x+155,r.position.y+16,r.size.x-310,78),title,49,HONEY)
	var cx=r.get_center().x
	if r.size.x>1050:
		_rule(p,Rect2(cx-433,r.position.y+49,273,10),Color(BRASS,.65))
		_rule(p,Rect2(cx+160,r.position.y+49,271,10),Color(BRASS,.65))

const NOTE_PICTURES=["鲸落邮局 · 夜航","阿翎的燕尾斩","刃、潮、星","阿翎、钟伯、砚璃、橘九","钟伯的破晓铁舟","折帆集","无昼钟庭","鲸骨星海 · 星骨鲸","柜台上的鲸印","碎镜伶人、白面武生、灯水母","阿翎的出征鼓","阿翎的一声笛"]
const NOTE_TOPICS=["出海","出牌","集戳","合印","手牌","选牌","海图","来信","存档","瞄准","能力","留手"]

func _notes_index(p,r:Rect2):
	var tall=p.portrait
	var body=r.grow_individual(-35,-109,-35,-120)
	_paper(p,body,not tall,7)
	var step=(body.size.y-48.)/6.
	var column=body.size.x*.5
	for i in MANUAL.size():
		var x=body.position.x+floori(i/6.)*column+30
		var y=body.position.y+24+(i%6)*step
		var row=Rect2(x,y,column-60,step)
		var hot=p.hover(row) or i==p.overlay_page
		if hot:p.draw_rect(row.grow(-2),Color(WINE,.085))
		if i%6!=5:p.draw_dashed_line(Vector2(x,row.end.y),row.end,Color(PENCIL,.55),1.5,6)
		var width=82. if tall else 117.
		var item=Rect2(x,y,width,step)
		p.txt(item,"%02d"%(i+1),28 if tall else 26,WINE,1,true)
		if tall:
			p.brush(Rect2(x+width,y+13,row.size.x-width,step*.44),NOTE_TOPICS[i],39,WINE,0)
			p.txt(Rect2(x+15,y+step*.55,row.size.x-30,step*.35),MANUAL[i][0],27,DARK,1)
		else:
			p.brush(Rect2(x+width-14,y,117,step),NOTE_TOPICS[i],33,WINE,0)
			p.txt(Rect2(x+width+101,y,row.size.x-width-120,step),MANUAL[i][0],26,DARK,0)
		p.hit(row,"overlay_page",i)
	_tool(p,Rect2(r.get_center().x-159,r.end.y-101,318,73),"接着读","manual_index",-1,"gold")

func _help(p,r:Rect2):
	if p.overlay_index==-2:
		_notes_index(p,r)
		return
	_tool(p,Rect2(r.position.x+31,r.position.y+21,134,67),"目录","manual_index")
	var j=clampi(p.overlay_page,0,MANUAL.size()-1)
	var page=MANUAL[j]
	var tall=p.portrait
	var copy=page[1]
	var rect=r.grow_individual(-37,-110,-37,-128)
	_paper(p,rect,not tall,j)
	var art=Rect2(rect.position.x+79,rect.position.y+48,rect.size.x-158,395) if tall else Rect2(rect.position+Vector2(59,61),Vector2(rect.size.x*.5-120,350))
	if j==2:
		p.scene_art(art,0)
		p.shade(art,Color("#06182857"),Color("#071422da"))
		for i in 3:p.cards.stamp(p,art.get_center()+Vector2((i-1)*143,0),63,i)
	elif j==3:
		p.scene_art(art,1)
		p.shade(art,Color("#08152309"),Color("#0b1728cc"))
		for i in 4:
			var size=art.size.x*.38
			var mark=art.position+Vector2((i%2)*art.size.x*.49+26,floori(i/2.0)*art.size.y*.46+13)
			p.hero_art(Rect2(mark,Vector2(size,art.size.y*.43)),i)
	elif j in [0,5,6]:
		p.scene_art(art,[-1,1,3][[0,5,6].find(j)])
	elif j==8:
		p.scene_art(art,-1)
		p.shade(art,Color("#071929cc"),Color("#07183150"))
		var edge=art.size.y*.78
		p.draw_texture_rect(preload("res://assets/whale_seal.png"),Rect2(art.get_center()-Vector2.ONE*edge*.5,Vector2.ONE*edge),false)
	elif j in [10,11]:
		p.scene_art(art,1 if j==10 else 0)
		p.draw_rect(art,Color("0a163ab5"))
		var cx=art.get_center()
		var size=minf(215,art.size.y*.57)
		p.cards.paint(p,"0_27" if j==10 else "0_20",Rect2(cx.x-size*.5,cx.y-size*.71,size,size*1.42))
	elif j==9:
		p.scene_art(art,2)
		p.draw_rect(art,Color("0c153780"))
		for k in 3:
			var img=Rect2(art.position+Vector2(art.size.x*(.04+.30*k),art.size.y*(.30-.11*(k%2))),Vector2(art.size.x*.33,art.size.y*.65))
			p.enemy_art(img,[20,38,3][k])
	elif j==7:
		p.scene_art(art,4)
		p.enemy_art(art.grow(-8),15)
	elif j==4:p.card_art(art,1,63)
	elif j==1:p.card_art(art,0,0)
	else:p.card_art(art,0,int(page[2]))
	_trim_photo(p,art)
	var left=rect.position.x+47 if tall else rect.get_center().x+47
	var ww=rect.end.x-left-45
	var y=art.end.y+95 if tall else rect.position.y+34
	p.txt(Rect2(art.position.x,art.end.y+11,art.size.x,69),NOTE_PICTURES[j],24,PENCIL)
	p.brush(Rect2(left,y,ww,81),page[0],45,DARK)
	_rule(p,Rect2(left+20,y+84,ww-40,11),Color(SEAL,.58))
	p.wrap(Rect2(left,y+106,ww,rect.end.y-y-142),copy,31 if tall else 26,DARK)
	_pager(p,r.end.y-69,j,MANUAL.size(),"overlay_page",r.get_center().x)

const PILE_NAMES={"draw_pile":"抽牌堆","discard_pile":"弃牌堆","played_pile":"本轮打出","removed_pile":"本战移除"}

func deck_contents(p)->Array:
	if p.modal in PILE_NAMES:return p.fight.pile(p.modal)
	return p.v.d.deck

func _deck(p,r:Rect2):
	p.cards.terms.clear_layer()
	var tall=p.portrait
	var deck=deck_contents(p)
	var per=9 if tall else 10
	var cols=3 if tall else 5
	var h=351 if tall else 254
	var w=230 if tall else 186
	var gap=16 if tall else 33
	var page=_page_index(p.overlay_page,deck.size(),per)
	var cx=r.get_center().x
	var y=r.position.y+103
	var count=mini(per,deck.size()-page*per)
	var navigation=[["信物 "+str(p.v.d.relics.size()),"owned"]]
	if p.modal in PILE_NAMES:
		navigation=[]
		for key in PILE_NAMES:navigation.append([PILE_NAMES[key]+" "+str(p.fight.pile(key).size()),key])
	else:
		navigation.append(["成长","growth"])
		if p.v.d.stage=="battle": navigation.append(["状态","buffs"])
	var stride=202 if tall else (213 if p.modal in PILE_NAMES else 178)
	var left=cx-navigation.size()*stride*.5
	for i in navigation.size():
		var target=Rect2(left+i*stride+4,y,stride-8,72 if tall else 58)
		var over=p.hover(target)
		Case.print_plate(p,"control",p.v.d.hero,target,1 if over else 0)
		p.txt(target.grow_individual(-target.size.x*.21,0,-target.size.x*.17,-3),navigation[i][0],25 if tall else 23,DARK if over else WHITE,1,true)
		p.hit(target,navigation[i][1])
	var start_y=y+(99 if tall else 80)
	for j in count:
		var n=page*per+j
		var row=floori(float(j)/cols)
		var in_row=mini(cols,count-row*cols)
		var x=cx-(in_row*(w+gap)-gap)*.5
		var card=Rect2(x+(j%cols)*(w+gap),start_y+row*(h+17),w,h)
		p.cards.paint(p,deck[n],card,false,false,p.hover(card))
		p.hit(card,"my_card",n)
	if deck.is_empty():p.txt(r,"这里暂时没有牌",28,SILVER)
	if p.modal in PILE_NAMES:
		var note={"draw_pile":"按牌面归类，不显示抽取顺序","discard_pile":"抽牌堆用完时，洗回这些牌","played_pile":"轮末才进入弃牌堆，收回的牌会回到手中","removed_pile":"这些牌本战不会再抽到"}[p.modal]
		p.txt(Rect2(r.position.x+28,r.end.y-81,449,45),note,20,SILVER,0)
	_pager(p,r.end.y-64,page,ceili(deck.size()/float(per)),"overlay_page",cx)
	if not deck.is_empty():p.cards.terms.peek(p,91)

func _compare(p,r:Rect2):
	p.cards.terms.clear_layer()
	var base=p.cat_item.trim_suffix("+")
	var data=p.book.card(base)
	var owner=p.book.hero(data.hero).name
	var tall=p.portrait
	var cx=r.get_center().x
	var subtitle=owner+"    /    "+p.SUITS[data.suit]+"戳"
	if p.screen=="run":
		var note=preload("res://scripts/lampfish.gd").margin(p.v.d,base)
		if not note.is_empty():
			p.txt(Rect2(r.position.x+40,r.position.y+92,r.size.x-80,49),note,31 if tall else 27,Color("#8de4e0"))
			subtitle=""
	p.txt(Rect2(r.position.x+40,r.position.y+95,r.size.x-80,43),subtitle,25,SILVER)
	var art=Vector2(365,514)
	var first=r.position.x+55
	var terms=p.cards.terms
	var keys=terms.words(data)
	for word in terms.words(p.book.card(base+"+")):
		if word not in keys:keys.append(word)
	var focus=""
	for i in 2:
		var x=first+i*456
		var y=r.position.y+220
		var cr=Rect2(Vector2(x,y),art)
		var title="原牌" if i==0 else "升级后"
		var ink=WHITE if i==0 else Color("#9fe5c9")
		p.brush(Rect2(x,y-62,art.x,56),title,37,ink)
		_rule(p,Rect2(x,y-40,art.x*.29,10),Color(ink,.62))
		_rule(p,Rect2(x+art.x*.71,y-40,art.x*.29,10),Color(ink,.62))
		var id=base+("+" if i==1 else "")
		p.cards.paint_edition(p,id,cr)
		var term=terms.pointed(p,id,cr)
		if term!="":focus=term
	_seal(p,Vector2(first+410,r.get_center().y+62),36,"升")
	var column=Rect2(first+865,r.position.y+216,435,522)
	p.brush(Rect2(column.position.x,column.position.y-62,column.size.x,56),"牌上用语",35,HONEY)
	terms.sheet(p,[focus] if focus!="" else keys,column)

func _relic_detail(p,r:Rect2):
	var id=p._relic_id
	var tall=p.portrait
	var page=r.grow_individual(-45,-118,-45,-61)
	if not _relic_visible(p,id):
		_paper(p,page,not tall,2)
		_seal(p,page.get_center()-Vector2(0,53),57,"封")
		p.txt(Rect2(page.position.x,page.get_center().y+42,page.size.x,64),"还没收到这件信物。" if id>=Reliquary.Gifts.LIMIT else "打赢相应的守门人，才可查阅。",29,PENCIL)
		return
	var offered=p.screen=="run" and p.v.preview_relic(id)
	var item=p.book.relic(id)
	_paper(p,page,not tall,2+id)
	var side=361 if tall else 336
	var photo=Rect2(page.get_center().x-side*.5,page.position.y+87,side,side) if tall else Rect2(page.position+Vector2(152,45),Vector2(side,side))
	p.relic_art(photo,id)
	_trim_photo(p,photo)
	_seal(p,photo.end-Vector2(19,26),56,"览" if offered else "藏")
	var owner=p.book.hero(floori((id-36)/6.0)).name+"专属" if id>=36 and id<60 else "四人通用"
	if id>=Reliquary.Gifts.LIMIT:
		owner="奇遇"
		if not offered:p.txt(Rect2(photo.position.x-22,photo.end.y+83,photo.size.x+44,43),"沿途结识的朋友送给你的。",23,PENCIL)
	elif id>=Words.COMMON_RELICS:
		var gift=Reliquary.Gifts.valid(id)
		owner=p.book.enemy(Reliquary.keeper(id)).name+("专属" if gift else "首胜")
		var source="只有打赢这位守门人，才有机会领到。" if gift else "下趟起，四人都有机会领到。"
		p.txt(Rect2(photo.position.x-22,photo.end.y+83,photo.size.x+44,43),source,23,PENCIL)
	p.txt(Rect2(photo.position.x,photo.end.y+20,photo.size.x,65),item.rarity+"  ·  "+owner,25,item.ink)
	var x=page.position.x+64 if tall else page.get_center().x+56
	var width=page.end.x-x-52
	var y=photo.end.y+123 if tall else page.position.y+22
	p.brush(Rect2(x,y,width,94),item.name,59,item.ink)
	var copy=Rect2(x,y+88,width,124)
	p.relic_terms.effect(p,copy,item.text,31 if tall else 29,DARK,1)
	var column=Rect2(x-9,copy.end.y+10,width+18,page.end.y-copy.end.y-56)
	var note=Reliquary.fragment(id) if id>=24 else p.v.fragment(id)
	var story=Rect2(page.position.x+57,page.position.y+519,534,102)
	if tall:
		story=Rect2(x,page.end.y-133,width,108)
		column.end=Vector2(column.end.x,story.position.y-8)
	_rule(p,Rect2(story.position.x+25,story.position.y-16,story.size.x-50,13),Color(SEAL,.55))
	p.wrap(story,"合上可回到奇遇，还没做选择。" if offered else "「"+note+"」",24,PENCIL,1)
	p.relic_terms.explain(p,copy,item.text,column)

func _growth(p,r:Rect2):
	var d=p.v.d
	var rect=r.grow_individual(-50,-117,-50,-60)
	_paper(p,rect,false,1)
	var x=rect.position.x+65
	var w=rect.size.x-130
	var y=rect.position.y+27
	var hero=p.book.hero(d.hero)
	p.brush(Rect2(x,y,w,68),hero.name+"  ·  "+hero.title,43,WINE,0)
	var rows=[["天赋",hero.passive],["合印",p.book.art(d.hero).name+"  ·  "+p.book.art(d.hero).text]]
	for stage in 2:
		var choice=d.get(["talent","awakening"][stage],-1)
		var words="尚未选择"
		if choice in [0,1]:
			var gift=p.book.talent(d.hero,stage+1,choice)
			words=gift.name+"  ·  "+gift.text
		rows.append([["领悟","觉醒"][stage],words])
	for i in 4:
		var band=Rect2(x,y+88+i*119,w,104)
		p.line(band.position,Vector2(band.end.x,band.position.y),Color(WINE,.24),1.5)
		p.txt(Rect2(band.position,Vector2(125,100)),rows[i][0],31,WINE,0,true)
		p.wrap(band.grow_individual(-137,-6,0,-6),rows[i][1],26,DARK,0)

func _list(p,r:Rect2,is_log:bool):
	var tall=p.portrait
	var state={} if is_log else p.fight.view()
	var entries=p.v.d.journal.duplicate() if is_log else state.buffs.duplicate()
	if is_log:entries.reverse()
	else:
		var d=p.v.d
		var own=p.book.hero(d.hero)
		var skill=p.fight.ability_info()
		var start=[own.name+" · "+state.resource+"  "+state.status, "天赋 · "+own.passive,
			skill.title+" · "+skill.detail+("（"+skill.summary+"）" if state.art_used else "")]
		if d.hero==2 and p.fight.s.resource>0:
			start.append("轮末墨伤 · 本轮锁血，不造成伤害。" if state.get("life_bar",{}).get("down",false) else "轮末墨伤 · "+str(p.fight.ink_due())+"点穿盾伤害。")
		for tier in 2:
			var choice=d.get(["talent","awakening"][tier],-1)
			if choice in [0,1]:
				var talent=p.book.talent(d.hero,tier+1,choice)
				start.append(["领悟","觉醒"][tier]+" · "+talent.name+"  "+talent.text)
		for power in state.powers:start.append("能力 · "+power.name+"  "+power.text)
		for effect in preload("res://scripts/condition_icons.gd").collect(state,p.book):
			if effect.id<preload("res://scripts/condition_icons.gd").OPEN:start.append(effect.name+" · "+effect.text)
		for extra in entries:
			var key=extra.get_slice(" · ",0)
			if key in ["易伤","虚弱","锁牌","湿信","已烧毁","墨潮","落墨"]:continue
			if not start.any(func(line):return line.begins_with(key+" · ")):start.append(extra)
		entries=start
	var per=(13 if tall else 9) if is_log else (9 if tall else 7)
	var page=_page_index(p.overlay_page,entries.size(),per)
	var rect=r.grow_individual(-42,-112,-42,-118)
	_paper(p,rect,false,1+page)
	var stride=(rect.size.y-60)/per
	var inner=rect.grow_individual(-43,-30,-43,-30)
	var number_w=80.0 if is_log else 48.0
	if entries.is_empty():
		p.txt(rect,"第一站尚未抵达" if is_log else "当前没有持续状态",30,PENCIL)
	for j in mini(per,entries.size()-page*per):
		var i=page*per+j
		var line=Rect2(inner.position.x,inner.position.y+stride*j,inner.size.x,stride)
		var c=Vector2(line.position.x+number_w*.44,line.get_center().y)
		if is_log:
			p.txt(Rect2(line.position,Vector2(number_w*.85,line.size.y)),"%02d"%(entries.size()-i),23,WINE)
		else:
			p.diamond(c,8,SEAL if i==0 else JADE)
			p.diamond(c,4,WHITE)
		var row=Rect2(line.position+Vector2(number_w,3),line.size-Vector2(number_w+2,6))
		p.wrap(row,entries[i],(25 if is_log else 28) if tall else (23 if is_log else 25),DARK if is_log or i>0 else WINE,0)
		if j+1<per:p.draw_dashed_line(Vector2(line.position.x,line.end.y),line.end,Color(PENCIL,.32),1.3,7)
	_pager(p,r.end.y-63,page,ceili(entries.size()/float(per)),"overlay_page",r.get_center().x)

func _port(p,r:Rect2):
	# 旧档的泊位可能还留有敌阵和招式。预览永远与海图共用同一份可见内容。
	var port=Mist.visible(p.port_tip)
	var desc=port.desc
	if desc.is_empty():
		desc={
			"fight":"靠岸后，看看这回是谁拦船。",
			"elite":"靠岸后再看对手。打赢了，选牌时至少一张史诗或传说。",
			"event":"靠岸听一听。若不想插手，也可以悄悄离开。",
			"camp":"在这里歇一歇，整顿行装。",
			"shop":"用邮贝添置行装。",
			"chest":"靠岸打开宝匣。",
			"boss":"打赢守门人，拆开这一章的信。",
			"dock":"修船、卸货，或卖掉多余的木料。",
			"freight":"接下差事，记好交货的渡口。"
		}.get(port.get("service",port.kind),"")
	var sheet=r.grow_individual(-34,-105,-34,-44)
	_paper(p,sheet)
	var art=Rect2(sheet.position+Vector2(28,39),Vector2(225,225))
	p.panels.atlas.marker(p,port,art.get_center(),92.)
	var x=art.end.x+13
	var width=sheet.end.x-x-32
	p.brush(Rect2(x,sheet.position.y+23,width,64),port.label,37,WINE,0)
	p.wrap(Rect2(x,sheet.position.y+91,width,152),desc,25,DARK)
	p.txt(Rect2(x,sheet.end.y-57,width,43),"回车启航，数字键换一处，Esc 收起" if p.overlay_index>=0 else "这处泊位还在前头",21,PENCIL,0)

func _settings(p,name:String,r:Rect2):
	var cx=r.get_center().x
	var y=r.position.y
	var sound_on=not p.muted and p.loudness>0
	_rule(p,Rect2(cx-281,y+101,562,10),Color(BRASS,.58))
	var levels=["关","低","中","高"]
	_tool(p,Rect2(cx-308,y+131,303,82),"总音量 · "+levels[p.loudness] if sound_on else "声音已关闭","sound" if not sound_on else "volume")
	_tool(p,Rect2(cx+6,y+131,302,82),"动效 · "+("开" if p._motion else "关"),"motion")
	_tool(p,Rect2(cx-308,y+226,303,81),"音乐 · "+levels[p.music_level],"music_level")
	_tool(p,Rect2(cx+6,y+226,302,81),"音效 · "+levels[p.fx_level],"fx_level")
	if name=="pause":
		_tool(p,Rect2(cx-308,y+324,201,79),"玩法手册","help")
		_tool(p,Rect2(cx-100,y+324,201,79),"航行日志","journal")
		_tool(p,Rect2(cx+107,y+324,201,79),"灯下回信","office",2)
		_tool(p,Rect2(cx-308,y+420,201,79),"存档","save")
		_tool(p,Rect2(cx-100,y+420,201,79),"读档","load")
		_tool(p,Rect2(cx+107,y+420,201,79),"字样·"+("印本" if p.print_type else "手书"),"typeface")
		_tool(p,Rect2(cx-308,y+516,201,82),Words.TRIAL_HEADING,"trial_rules")
		if p.video.host:
			_tool(p,Rect2(cx-100,y+516,201,82),"分辨率","video")
			_tool(p,Rect2(cx+107,y+516,201,82),"继续航行","back",-1,"gold")
		else:_tool(p,Rect2(cx-100,y+516,408,82),"继续航行","back",-1,"gold")
		_tool(p,Rect2(cx-308,y+609,386,82),"保存并返回邮局","home")
		_tool(p,Rect2(cx+90,y+609,218,82),"放弃本局","abandon",-1,"red")
		p.txt(Rect2(cx-321,y+704,642,45),(p.LEVELS[0] if p.v.d.get("old_course",false) else p.LEVELS[p.difficulty])+"   ·   航程编号 "+str(p.v.d.seed_value)+"    ·    航行 "+p.clock_text(),22,SILVER)
	else:
		_tool(p,Rect2(cx-308,y+321,616,83),"切换字样 · "+("印本" if p.print_type else "手书"),"typeface")
		_seal(p,Vector2(cx-216,y+467),38,"鲸")
		p.txt(Rect2(cx-163,y+430,452,74),"鲸落邮局  ·  "+str(ProjectSettings.get_setting("application/config/version")),31,HONEY,0)
		if p.video.host:
			_tool(p,Rect2(cx-308,y+520,616,83),"分辨率   ·   "+p.video.describe(p.video.host.size),"video")
		else:p.wrap(Rect2(cx-266,y+515,532,92),"按 M 键开关声音。画面随窗口大小调整。",24,WHITE,1)
		if p.screen=="home" and not OS.has_feature("web"):
			_tool(p,Rect2(cx-308,y+636,214,86),"制作与许可","licenses")
			_tool(p,Rect2(cx-86,y+636,193,86),"退出游戏","quit")
			_tool(p,Rect2(cx+115,y+636,193,86),"完成","back",-1,"gold")
		else:
			_tool(p,Rect2(cx-308,y+636,296,86),"制作与许可","licenses")
			_tool(p,Rect2(cx+12,y+636,296,86),"完成","back",-1,"gold")

func _licenses(p,r:Rect2):
	var tabs=["引擎","字体","第三方库"]
	var index=clampi(p.overlay_page,0,2)
	var x=r.position.x+48
	var width=r.size.x-96
	var top=r.position.y+102
	p.txt(Rect2(x,top,width,51),"鲸落邮局  ·  美术与配乐  OpenAI     音效  Earshot 与 OpenAI Sound",24,SILVER)
	for i in 3:
		var span=width/3.
		_tool(p,Rect2(x+i*span+6,top+64,span-12,68),tabs[i],"overlay_page",i,"gold" if i==index else "blue")
	var body=r.grow_individual(-45,-253,-45,-47)
	p.box(body,Color("081521de"),BRASS,8,1.5)
	p.notices.display(p,body.grow(-23),index)

func _confirm(p,name:String,r:Rect2):
	var sheet=r.grow_individual(-38,-113,-38,-163)
	_paper(p,sheet)
	var description="开始新航程会覆盖自动存档。\n快速存档、手动存档和已收集的邮戳不会丢失。"
	if name=="retry":
		var enemy=p.book.enemy(int(p._checkpoint.fight.enemy)).name
		description="重新挑战「"+enemy+"」，恢复到开战时的生命和手牌。\n本场进度将被覆盖。快速存档和手动存档不变。"
	if name=="abandon":description="放弃本局将删除自动存档。\n快速存档、手动存档和已收集的邮戳保留。"
	p.wrap(sheet.grow_individual(-40,-25,-40,-25),description,28,DARK,1)
	var label={"retry":"从头再战","replace":"开启新航程","abandon":"确认放弃"}[name]
	var action={"retry":"confirm_retry","replace":"confirm_start","abandon":"retire"}[name]
	var cx=r.get_center().x
	_tool(p,Rect2(cx-308,r.end.y-129,288,82),"取消","back")
	_tool(p,Rect2(cx+20,r.end.y-129,288,82),label,action,-1,"red" if name=="abandon" else "gold")

func folio_bounds(p)->Rect2:
	return Rect2(40,68,820,1464) if p.portrait else Rect2(97,35,1406,830)

func overlay(p,name:String):
	var large=name in PILE_NAMES or name in ["growth","help","card","deck","journal","owned","relic_detail","buffs","licenses"]
	var tall=p.portrait
	var bounds=folio_bounds(p)
	if not large:
		var wh=Vector2(760,783 if name in ["pause","options","video"] else 481)
		bounds=Rect2((Vector2(p.w,p.h)-wh)*.5,wh)
	var title={
		"video":"分辨率","pause":"暂停航行","help":"玩法手册" if p.overlay_index!=-2 else "手册目录","options":"设置","replace":"重新启程？","licenses":"制作与许可",
		"retry":"重打这一场？","abandon":"放弃本次投递？","card":"卡牌详情","deck":"本局牌组","journal":"航行日志",
		"owned":"随身信物","relic_detail":"信物详情","growth":"本局成长","buffs":"本战状态","port":"航线预览"
	}.get(name,"鲸落邮局")
	var hero=-1
	if name=="card":hero=p.book.card(p.cat_item).hero
	elif name in ["deck","owned","buffs"]:hero=int(p.v.d.get("hero",-1))
	if name in PILE_NAMES:title=PILE_NAMES[name]+"  ·  "+str(deck_contents(p).size())+"张"
	if hero>=0 and name=="deck":title=p.book.hero(hero).name+"  ·  牌组"
	_overlay_header(p,bounds,title,hero)
	match name:
		"help": _help(p,bounds)
		"licenses":_licenses(p,bounds)
		"card": _compare(p,bounds)
		"deck","draw_pile","discard_pile","played_pile","removed_pile": _deck(p,bounds)
		"growth": _growth(p,bounds)
		"journal": _list(p,bounds,true)
		"buffs": _list(p,bounds,false)
		"relic_detail": _relic_detail(p,bounds)
		"owned": _relics(p,p.v.d.relics,true)
		"port": _port(p,bounds)
		"replace","abandon","retry": _confirm(p,name,bounds)
		"video":p.video.paint(p,self,bounds)
		"pause","options": _settings(p,name,bounds)

# Archive bindery.
