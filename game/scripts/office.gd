extends RefCounted
## Postal registry and the fourth envelope. All sorting and profile mutations
## belong to Registry / main; drawings never grant items.
const Ledger=preload("res://scripts/registry.gd")
const Tide=preload("res://scripts/tide_archive.gd")
const Relics=preload("res://scripts/reliquary.gd")
const Ink=Color("382923")
const Rust=Color("992e24")
const Indigo=Color("1c5057")
const Gray=Color("7a5c41")
const HONEY=Color("ffdd95")
const LETTER=Color("fff0c7")
const LINE=Color("8f5a3970")
const SEALS=[Color("9c3225"),Color("155961"),Color("735181")]
const MARKS=["归","海","灯"]
const REELS=[
	["十三年前，照潮城发大水。槐花街沉下去的时候，卖粥的老梁还在扯着嗓子吆喝。","那夜，活下来的人挨个儿往蓝信箱塞信。写下哪桩伤心事，吹熄心灯，就能忘了哪一桩。","今夜，箱口挤出三封退信。你还没拆，屋里忽然响起一声吆喝。\n“滚烫的粥哎——”"],
	["雨下了一路，那只小纸船也跟了一路。\n你拿桨轻轻一拨，一纸发黄的寄存公约贴上了船舷。","鲸使劲往上游。系在它身上的万盏心灯，跟着往上挪了一寸。\n浪一打，又沉了下去。","公约末尾的浓墨叫雨冲开了。第七条，底下有鲸的鳍印。\n“受寄者若不堪其重，得退。凡同舟者，共担之。”"],
	["第四封信终于送到了。鲸给城里人写了一张借条。\n“借一夜好睡。夜里若是魇住了，烦请哪位摇醒我。”","最先按手印的是个卖粥的老汉。\n“寅时到卯时归我。横竖得起来熬粥。”","@","那夜，鲸做了十三年来头一个自己的梦。它游进槐花街，两边人家把屋檐往上托了托，好让它的双鳍也能过去。","“粥里搁葱么？”\n鲸想了好半天。还从来没人问过它的口味呢。“多搁些。”"]
]
const AFTER=[
	"阿翎提起灯，在前头走三步，停一下，跟娘当年一样。\n身后，一城人的脚步声慢慢跟了上来。",
	"钟伯点到自己。海上也跟着应了声“到”。\n“谁让你替我答的？”他笑着骂，“睡你的去！”",
	"砚璃在伞下挪出个空，拍拍身边的草席。\n“你也来守夜呀？”七岁的她点点头，分给她半块糖。",
	"橘九刚按下爪印，十二只小手就挤了上来。\n“给我留块地方！还有一条没写呢。值夜的，得管饭。”"
]
const TITLES=["蓝信箱","第七条","有你的那一页"]
const CHAPTERS=["序    ·    槐花街","幕间    ·    第七条","终    ·    有你的那一页"]

func frame_count(id:int)->int:
	return REELS[id].size()

func paint(p):
	match p.modal:
		"office":_office(p)
		"receipt":_receipt(p)
		"reel":_reel(p)
		"puzzle":_puzzle(p)

func _chip(p,r,label,key,arg,chosen=false):
	var over=p.hover(r)
	var ink=Rust if chosen or over else Indigo
	if chosen:
		p.draw_rect(r,ink)
		p.draw_rect(r.grow(-4),Color(HONEY,.82),false,1.1)
	else:
		p.line(Vector2(r.position.x+5,r.end.y-3),r.end-Vector2(5,3),Color(ink,.72),1)
	p.brush(r.grow(-6),label,34 if p.portrait else 31,LETTER if chosen else ink)
	p.hit(r,key,arg)

func _office(p):
	var tall=p.portrait
	var a=Rect2(30,70,840,1460) if tall else Rect2(107,42,1386,810)
	p.panels._letter(p,a)
	var x=a.position.x+(39 if tall else 61)
	var y=a.position.y+31
	var width=a.size.x-2*(x-a.position.x)
	p.panels._seal(p,Vector2(x+36,y+37),32,"局")
	p.brush(Rect2(x+87,y,width-270,75),"邮局扩建",54,Ink,0)
	p.panels._ribbon(p,Rect2(x+width-168,y,168,72),"合上","back")
	var top=y+(105 if tall else 86)
	for i in 3:
		_chip(p,Rect2(x+i*width/3,top,width/3-4,75 if tall else 59),["专属信笺","首领信物","灯下回信"][i],"office_tab",i,i==p.office_tab)
	top+=103 if tall else 75
	var panel=Rect2(x,top,width,a.end.y-top-(54 if tall else 41))
	match p.office_tab:
		0:_cards(p,panel)
		1:_relics(p,panel)
		2:_letters(p,panel)

func _cards(p,r):
	var tall=p.portrait
	var h=p.office_hero
	var pool=Ledger.snapshot(p._record,h)
	var x=r.position.x
	var y=r.position.y
	var width=r.size.x
	var each=width*.25
	for i in 4:
		var a=Rect2(x+i*each,y,each-3,107 if tall else 74)
		var c=p.panels.PAINT[i]
		if h==i or p.hover(a):p.draw_rect(a,Color(c,.19 if h==i else .11))
		p.hero_art(Rect2(a.position,Vector2(84 if tall else 88,a.size.y)),i)
		p.brush(Rect2(a.position.x+84,a.position.y,each-96,a.size.y),p.book.hero(i).name,31 if tall else 36,c,0)
		if h==i:p.line(Vector2(a.position.x,a.end.y),a.end,c,4)
		p.hit(a,"office_hero",i)
	y+=137 if tall else 85
	p.txt(Rect2(x,y,width,48),"%s   ·   %d / %d 张已入册    ·   已渡海域 %d / %d"%[p.book.hero(h).name,p.Foundation.STARTING_POOL+2*pool.seas.size(),p.Foundation.COLLECTION_SIZE,pool.seas.size(),p.Foundation.FIRST_CLEAR_PAIRS],27 if tall else 24,Indigo,0,true)
	y+=72 if tall else 49
	var step=(r.end.y-y-(165 if tall else 71))/6.0
	for sea in 6:
		var unlocked=sea in pool.seas
		var a=Rect2(x,y+sea*step,width,step)
		p.line(a.position,Vector2(a.end.x,a.position.y),LINE,1.4)
		var image=Rect2(a.position+Vector2(0,8),Vector2(120 if tall else 116,a.size.y-16))
		p.scene_art(image,sea)
		if not unlocked:p.draw_rect(image,Color("201c328a"))
		p.draw_rect(image,Gray,false,1.3)
		p.brush(Rect2(x+134,a.position.y,196 if tall else 244,a.size.y),Tide.ZONES[sea].name,33 if tall else 31,Ink,0)
		var start=x+(339 if tall else 389)
		var cell=(a.end.x-start)*.5
		for j in 2:
			var idx=52+sea*2+j
			var id=p.book.collection_ids(h)[idx]
			var b=Rect2(start+cell*j,a.position.y+7,cell-7,a.size.y-14)
			if unlocked:
				p.draw_rect(b,Color(p.panels.PAINT[h],.19 if p.hover(b) else .08))
				if not tall:p.card_art(Rect2(b.position+Vector2(5,3),Vector2(76,b.size.y-6)),h,idx)
				var left=7 if tall else 96
				var card=p.book.card(id)
				p.txt(Rect2(b.position.x+left,b.position.y,b.size.x-left-7,b.size.y),card.name,27 if tall else 24,p.panels.PAINT[h],1 if tall else 0,true)
				p.hit(b,"office_card",idx)
			else:
				var at=b.get_center()
				p.icon_mail(at,56 if tall else 47,Gray)
				p.dot(at+Vector2(0,3),7,Rust)
				if p.hover(b):p.draw_rect(b,Color(Gray,.06))
	y+=step*6
	p.line(Vector2(x,y),Vector2(x+width,y),LINE,1.5)
	p.wrap(Rect2(x,y+5,width,r.end.y-y-5),"这位投递员每闯过一片新海，邮局便拆两封信。下趟再来，选牌和逛店时便有机会遇上。",26 if tall else 22,Gray)

func _relics(p,r):
	var tall=p.portrait
	var x=r.position.x
	var y=r.position.y
	var width=r.size.x
	var z=p.office_sea
	var pool=Ledger.snapshot(p._record,0).bosses
	var cols=3 if tall else 6
	for i in 6:
		var w=width/cols
		var box=Rect2(x+(i%cols)*w,y+floori(i/float(cols))*81,w-5,74 if tall else 54)
		_chip(p,box,Tide.ZONES[i].name,"office_sea",i,z==i)
	y+=185 if tall else 65
	p.txt(Rect2(x,y,width,50),"首胜入匣 %d / 18 件    ·    四人共用"%pool.size(),27 if tall else 25,Indigo,0,true)
	y+=68 if tall else 54
	var step=(r.end.y-y-(143 if tall else 58))/3.0
	for i in 3:
		var boss=p.book.boss_pool(z)[i]
		var id=60+Relics.KEEPERS.find(boss)
		var open=boss in pool
		var area=Rect2(x,y+step*i,width,step)
		p.line(area.position,Vector2(area.end.x,area.position.y),LINE,1)
		var middle=area.get_center().y
		var length=minf(step-12,158 if tall else 123)
		var foe=Rect2(x+7,middle-length*.5,length,length)
		p.enemy_art(foe,boss)
		var text=Rect2(foe.end.x+24,area.position.y,area.end.x-foe.end.x-24,area.size.y)
		p.brush(Rect2(text.position.x,text.position.y+(14 if tall else 5),text.size.x-125,54),p.book.enemy(boss).name,36 if tall else 32,Ink,0)
		if open:
			var item=p.book.relic(id)
			p.txt(Rect2(text.position.x,text.position.y+(69 if tall else 53),text.size.x-122,41),item.name+"   ·   "+item.rarity,29 if tall else 24,item.ink,0,true)
			p.relic_terms.effect(p,Rect2(text.position.x,text.position.y+(115 if tall else 91),text.size.x-135,88 if tall else 40),item.text,25 if tall else 22,Ink)
			p.relic_art(Rect2(area.end.x-119,middle-54,108,108),id)
			p.hit(area.grow(-4),"relic_detail",id)
		else:
			p.wrap(Rect2(text.position.x,text.position.y+(74 if tall else 51),text.size.x-133,103 if tall else 73),"还没收到这位守门人的信物。",25 if tall else 22,Gray)
			p.panels._seal(p,Vector2(area.end.x-63,middle),39,"封",Gray)
	y+=step*3
	p.line(Vector2(x,y),Vector2(x+width,y),LINE,1.5)
	p.wrap(Rect2(x,y+5,width,r.end.y-y-5),"头一回打赢守门人，它便留下一件信物。下趟起，谁出海都能在行装、途中或店里遇见它。",26 if tall else 22,Gray)

func _letters(p,r):
	var tall=p.portrait
	var w=r.size.x
	var x=r.position.x
	var y=r.position.y
	var played=p.Registry.has_final(p._record) and p._record.get("true_ending",false)
	var ready=p.Registry.has_final(p._record)
	var title="有你的那一页" if played else ("箱里有封回信" if ready else "蓝信箱")
	var rubbing=p.read_hints and not ready
	p.brush(Rect2(x,y,w,70),title,48,Ink,0)
	y+=78
	var paper=Ledger.letterbox(ready,played,rubbing)
	p.wrap(Rect2(x,y,w,120 if tall else 60),paper[0],27 if tall else 23,Gray)
	y+=147 if tall else 77
	var step=124 if tall else 73
	for i in 3:
		var row=Rect2(x,y,w,step)
		p.line(row.position,Vector2(row.end.x,row.position.y),LINE)
		var mid=Vector2(x+34,row.get_center().y)
		if ready:p.panels._seal(p,mid,24,MARKS[i],SEALS[i])
		else:
			p.diamond(mid,9,Gray)
			p.diamond(mid,5,LETTER)
		p.wrap(Rect2(x+82,y,w-100,step),paper[i+1],28 if tall else 26,Ink,0)
		y+=step
	p.line(Vector2(x,y),Vector2(x+w,y),LINE)
	y+=40 if tall else 18
	if ready:
		p.panels._ribbon(p,Rect2(x+w*.16,y,w*.68,95 if tall else 73),"再读一遍" if played else "拆开回信","reel" if played else "puzzle",2,true)
	else:
		p.panels._ribbon(p,Rect2(x+w*.24,y,w*.52,93 if tall else 70),"收好拓片" if rubbing else "拓下小字","read_hints",-1,false,true)
	y+=148 if tall else 86
	p.txt(Rect2(x,y,w,54),"灯下旧影",27 if tall else 23,Indigo,0,true)
	y+=65 if tall else 51
	for i in 2:
		var seen=i==0 or p._record.get("seen_1",false)
		var box=Rect2(x+w*i*.504,y,w*.492,r.end.y-y)
		if seen:p.picture(box,"cinema",i,1,3,false,5)
		else:p.draw_rect(box,Indigo)
		p.draw_rect(box,Color("021221").lerp(Color("222323"),.5)*Color(1,1,1,.30 if p.hover(box) and seen else .61))
		p.brush(box.grow(-12),CHAPTERS[i] if seen else "尚未寄达",36 if tall else 32,LETTER)
		p.hit(box,"reel",i,seen)

func _receipt(p):
	var tall=p.portrait
	var note=p._record.last_receipt
	var who=int(note.hero)
	var relic=int(note.relic)
	var count=note.cards.size()+int(relic>=0)
	var w=816 if tall else 1142
	var h=1090 if tall else 716
	var sheet=Rect2((p.w-w)*.5,(p.h-h)*.5,w,h)
	p.panels._letter(p,sheet)
	var x=sheet.position.x+50
	var y=sheet.position.y+42
	w-=100
	p.panels._seal(p,Vector2(x+w-48,y+54),44,"收",Rust)
	p.brush(Rect2(x,y,w-100,70),"邮局扩建回执",55,Ink,0)
	var title="%s  ·  %s  ·  击败%s"%[p.book.hero(who).name,Tide.ZONES[int(note.sea)].name,p.book.enemy(int(note.boss)).name]
	p.txt(Rect2(x,y+77,w-82,52),title,28 if tall else 24,Indigo,0,true)
	y+=150
	p.line(Vector2(x,y),Vector2(x+w,y),LINE,2)
	var cw=minf(w/float(count),300 if tall else 321)
	var span=cw*count
	var left=x+(w-span)*.5
	var card_h=(426 if tall else 305)
	var top=y+(76 if tall else 17)
	for i in count:
		var area=Rect2(left+cw*i,top,cw,card_h)
		var label="专属信笺"
		var center=area.get_center()
		if i<note.cards.size():
			var n=int(note.cards[i])
			var id=p.book.collection_ids(who)[n]
			var sz=Vector2(minf(cw-14,card_h*.685),minf((cw-14)*1.46,card_h))
			p.cards.paint(p,id,Rect2(center-sz*.5,sz))
			p.hit(area,"office_card",n)
		else:
			var len_=minf(cw*.71,194)
			var image=Rect2(center-Vector2(len_*.5,len_*.5+28),Vector2.ONE*len_)
			p.relic_art(image,relic)
			var token=p.book.relic(relic)
			p.txt(Rect2(area.position.x,image.end.y+8,cw,51),token.name,27,token.ink,1,true)
			label=token.rarity+"信物"
			p.hit(area,"relic_detail",relic)
		p.txt(Rect2(area.position.x,area.end.y+2,cw,43),label,25 if tall else 22,Indigo,1,true)
	var foot=sheet.end.y-(297 if tall else 150)
	p.wrap(Rect2(x,foot,w,134 if tall else 46),"已替你收进图鉴。下趟出海，沿途就有机会遇见。",29 if tall else 23,Ink,1)
	p.panels._ribbon(p,Rect2(p.w*.5-184,sheet.end.y-(147 if tall else 94),368,94 if tall else 65),"收好回执","back",-1,true)

func _puzzle(p):
	var tall=p.portrait
	var a=Rect2(42,75,816,1450) if tall else Rect2(177,59,1246,782)
	p.panels._letter(p,a)
	var x=a.position.x+58
	var w=a.size.x-116
	var y=a.position.y+39
	p.brush(Rect2(x,y,w-190,69),"回寄第四封信",52,Ink,0)
	p.panels._ribbon(p,Rect2(a.end.x-211,y,159,71),"稍后","back")
	y+=90
	p.wrap(Rect2(x,y,w,164 if tall else 76),"每封信匀一枚戳给下一封，第三封匀给第一封。三封都凑齐归岸、放海、守灯，鲸就能把信寄出去。",30 if tall else 26,Ink)
	y+=204 if tall else 95
	var result=Ledger.transfer(p.picks)
	var step=228 if tall else 111
	var labels=["寄回岸上","留在海里","留给灯下"]
	for i in 3:
		p.line(Vector2(x,y),Vector2(x+w,y),LINE,1.2)
		p.brush(Rect2(x,y+4,190,74 if tall else step-7),labels[i],36 if tall else 34,Ink,0)
		var radius=52 if tall else 34
		for j in 3:
			var idx=Ledger.POCKETS[i][j]
			var point=Vector2(x+(94+j*182 if tall else 326+j*189),y+(142 if tall else step*.5))
			var box=Rect2(point-Vector2.ONE*radius*1.4,Vector2.ONE*radius*2.8)
			p.panels._seal(p,point,radius,MARKS[idx],SEALS[idx])
			if p.picks[i]==j or p.hover(box):
				p.draw_arc(point,radius*1.24,0,TAU,50,Ink,3 if p.picks[i]==j else 1,true)
				if p.picks[i]==j:p.diamond(point-Vector2(0,radius*1.25),7,Ink)
			p.hit(box,"move_seal",3*i+j)
		var picked=p.picks[i]!=-1
		var hint="挑一枚戳" if not picked else "交给第%s封"%["二","三","一"][i]
		if result:
			var row=result[i]
			hint="抵达  ·  "+" ".join([MARKS[row[0]],MARKS[row[1]],MARKS[row[2]]])
		p.txt(Rect2(x+w-(355 if tall else 252),y,355 if tall else 252,74 if tall else step),hint,27 if tall else 25,Indigo if picked else Gray,2,true)
		y+=step
	p.line(Vector2(x,y),Vector2(x+w,y),LINE)
	var txt="哪种戳多了一枚？看看下一封正缺什么。" if p.puzzle_sent else "点一枚戳，再点别的便能换。三封都挑好，先看看戳落在哪封信上。"
	p.wrap(Rect2(x,y+10,w,142 if tall else 75),txt,29 if tall else 23,Rust if p.puzzle_sent else Gray,1)
	p.panels._ribbon(p,Rect2(p.w*.5-193,a.end.y-(154 if tall else 116),386,100 if tall else 76),"交给鲸","deliver",-1,true,not result.is_empty(),38)

# 雨只落在第二幅。水纹跟着画里的灯影和日光，不跨进窗框、纸船和前景。
func _current(p,pic:Rect2,i:int):
	if p.portrait:
		return
	var tide=p.t
	if i==0:
		for k in 12:
			var pt=pic.position+pic.size*Vector2(.33+.375*fposmod(k*.37,1.)+.008*cos(tide*.35+k),.13+.4*fposmod(k*.651,1.)+.042*sin(tide*.54+4*k))
			var glow=maxf(0.,sin(k*13+tide*.94))
			p.dot(pt,5,Color("efa045",.084*glow))
			p.dot(pt,1.+k%3*.37,Color("ffea89",.84*glow))
	elif i==1:
		for k in 62:
			var u=fposmod(.377*k-tide*(.078+.006*(k%7)),1.)
			var v=fposmod(k*.618+tide*(.91+.068*(k%7)),1.)
			var pt=pic.position+Vector2(u,v)*(pic.size-Vector2(14,50))
			var drop=Vector2(-8,28+8*(k%3))
			p.line(pt+Vector2(11,0),pt+Vector2(11,0)+drop,Color("c1dbf0",.13*sin(v*PI)),1.15)
		for k in 14:
			var age=fposmod(k*.52+tide*(.82+.04*(k%9)),1.)
			var water=pic.position+pic.size*Vector2(.405+.559*fposmod(.237*k,1.),.512+.421*fposmod(.624*k,1.))
			var a=Vector2(19.,3.8)*sqrt(age)
			var pts=PackedVector2Array()
			for j in 15:
				pts.append(water+Vector2.from_angle(j*.43+k)*a)
			p.draw_polyline(pts,Color("dcf3ff",.42*pow(1.-age,1.7)),1.12,true)
	var axis=[.615,.233,.55][i]
	var horizon=[.727,.702,.595][i]
	for k in 27:
		var depth=fposmod(k*.381,1.)
		var phase=tide*(2.1+k%4*.39)+k*51.
		var ux=axis+(.026+.043*depth)*sin(7.31*k)+.006*sin(phase*.36)
		var uy=horizon+(.87-horizon)*depth+.004*cos(phase*.91)
		var spot=pic.position+pic.size*Vector2(ux,uy)
		var light=maxf(sin(phase),0.)
		var half=Vector2(1.+(6.2+k%3*1.8)*light*depth,sin(k*5.21+phase*.44)*depth)
		var glint=Color("ffca84" if i==0 else "fff4b8",[.31,.46,.52][i]*light)
		p.line(spot-half,spot+half,glint,.9+depth*.96)

func _reel(p):
	var tall=p.portrait
	var i=p.reel_id
	var f=p.reel_frame
	var t=p.t-p.frame_time
	var title=CHAPTERS[i]
	var words=REELS[i][f]
	if words=="@":words=AFTER[clampi(int(p._record.get("messenger",0)),0,3)]
	var full=Rect2(0,0,p.w,p.h)
	p.draw_rect(full,Color("05101b"))
	var pic=Rect2(0,271,900,703) if tall else Rect2(0,90,1600,532)
	var crop=[[.65,.12,.055],[.072,.382,.21],[.91,.48,.038,.73,.52]][i][f] if tall else .5
	p.picture(pic,"cinema",i,1,3,false,3,Color.WHITE,Vector2(crop,.5))
	p.shade(Rect2(0,pic.end.y-141,p.w,141),Color("03112200"),Color("03112297"))
	if p._motion:
		_current(p,pic,i)
	p.line(pic.position,Vector2(pic.end.x,pic.position.y),HONEY,1.5)
	p.line(Vector2(0,pic.end.y),pic.end,HONEY,1.5)
	p.brush(Rect2(43,60 if tall else 6,p.w-286,141 if tall else 76),title,52 if tall else 43,LETTER,0)
	var back=Rect2(p.w-205,82 if tall else 16,169,87 if tall else 57)
	p.txt(back,"跳过",28 if tall else 24,p.GOLD if p.hover(back) else p.IVORY)
	p.hit(back,"back")
	var text=Rect2(60,1020,780,319) if tall else Rect2(135,642,1330,121)
	var fade=clampf(.37+t*2.55,0,1.0) if p._motion else 1
	p.wrap(text,words,40 if tall else 34,Color(p.IVORY,fade),1)
	var end=frame_count(i)
	var y=1463 if tall else 825
	for j in end:
		var pt=Vector2(p.w*.5+34*(j-(end-1)*.5),y)
		p.diamond(pt,10 if j==f else 6,p.GOLD if j<=f else Color("415764"))
	var next=Rect2(p.w-(289 if tall else 319),y-62,242,124)
	p.brush(next,"合 卷" if f+1==end else "翻 页  〉",41 if tall else 34,HONEY)
	p.hit(Rect2(0,pic.position.y,p.w,p.h-pic.position.y),"next_frame")
