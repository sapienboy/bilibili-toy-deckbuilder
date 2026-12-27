extends RefCounted
## The host owns the snapshots, their validation and all file operations.
## A ticket has one hit target, including the button printed on its right.
const Foundation=preload("res://scripts/foundation.gd")
const Folio=preload("res://scripts/archive.gd")
const WHALE=preload("res://assets/whale_seal.png")
const NAMES=["自动存档","快速存档","手动档一","手动档二","手动档三"]
const INKS=[Color("922c20"),Color("104d4e"),Color("5a3763"),Color("893c12")]
# Centre and width of each bust on the 1254 px heroes plate.
const BUSTS=[Vector3(339,156,297),Vector3(943,153,327),Vector3(320,760,286),Vector3(941,834,366)]

func _portrait(p,r:Rect2,hero:int):
	var tex=p._tex("heroes")
	var bust=BUSTS[hero]
	var frame=Vector2(bust.z,bust.z*r.size.y/r.size.x)
	var centre=Vector2(bust.x,bust.y)
	var scale=tex.get_width()/1254.0
	var crop=Rect2((centre-frame*.5)*scale,frame*scale)
	p.draw_rect(r.grow(3),Folio.PENCIL)
	p.shade(r,INKS[hero],Folio.NAVY)
	p.draw_texture_rect_region(tex,r,crop)
	p.library._trim_photo(p,r)

func _button(p,r:Rect2,label:String,action:String,style:String="blue"):
	var hot=p.hover(r)
	var front=r
	if hot:front.position.y-=3
	p.library._print(p,"gold" if hot else style,front)
	p.brush(front.grow_individual(-r.size.x*.14,0,-r.size.x*.14,-6),label,41 if p.portrait else 33,Folio.DARK if hot or style=="gold" else Folio.WHITE)
	p.hit(r,action)

func _heading(p,r:Rect2,mode:String,can_save:bool):
	var tall=p.portrait
	var y=r.position.y
	var cx=r.get_center().x
	_button(p,Rect2(r.position.x+49,y+(21 if tall else 9),171,108 if tall else 102),"返回","back")
	if not tall:
		p.library._rule(p,Rect2(r.position.x+252,y+57,248,4),Folio.BRASS)
		p.library._rule(p,Rect2(cx+201,y+57,120 if can_save else 248,4),Folio.BRASS)
	if can_save:
		for i in 2:
			var active=(mode=="save")==(i==0)
			var tab=Rect2(r.end.x-355+i*162,y+6,159,126 if tall else 102)
			p.library._print(p,"opened" if active else "closed",tab)
			var tone=Folio.HONEY if active or p.hover(tab) else Folio.WHITE
			p.brush(tab.grow_individual(-14,0,-14,-tab.size.y*.22),["存档","读档"][i],43 if tall else 34,tone)
			if not active:p.hit(tab,"slot_mode",i)
	if tall and can_save:cx-=62
	p.brush(Rect2(cx-121,y+13,242,119 if tall else 88),"航程存档" if can_save else "读取存档",54,Folio.HONEY)

func _place(e:Dictionary)->String:
	return "第%d章 · 第%d站"%[e.chapter,e.station]

func _event(e:Dictionary)->String:
	if e.region in ["","选海图",e.title]:return e.title
	if e.title=="":return e.region
	return e.region+" · "+e.title

func _summary(p,r:Rect2,e:Dictionary):
	var x=r.position.x
	var y=r.position.y
	var name=Foundation.HEROES[e.hero]
	var hp="生命 %d/%d"%[e.hp,e.max_hp]
	var detail="第%d回合"%e.turn if e.turn>0 else ""
	var clock="航行 "+e.clock
	var stamp=e.stamp if e.stamp!="" else "时间未记录"
	var location=_event(e)
	# A long noncombat title gets the entire line. The sea can use the free
	# turn field, keeping both the place and the decision legible in the list.
	var limit=375 if p.portrait else 311
	var min_type=29 if p.portrait else 25
	if e.turn==0 and p._width(location,min_type)>limit:
		location=e.title
		detail=e.region
	if p.portrait:
		p.brush(Rect2(x+207,y+19,94,48),name,43,INKS[e.hero],0)
		p.txt(Rect2(x+304,y+23,81,43),e.level,32,Folio.PENCIL,0)
		p.txt(Rect2(x+389,y+23,193,43),_place(e),32,Folio.DARK,2)
		p.txt(Rect2(x+207,y+66,375,48),location,34,Folio.JADE,0,true)
		p.txt(Rect2(x+207,y+116,207,44),hp,32,Folio.WINE,0)
		p.txt(Rect2(x+418,y+116,164,44),detail,31,Folio.PENCIL,2)
		p.line(Vector2(x+207,y+166),Vector2(r.end.x-34,y+166),Color("a5703c88"),1.4)
		p.txt(Rect2(x+207,y+169,300,46),stamp,32,Folio.DARK,0)
		p.txt(Rect2(x+514,y+169,246,46),clock,31,Folio.PENCIL,2)
	else:
		p.brush(Rect2(x+334,y+17,95,47),name,37,INKS[e.hero],0)
		p.txt(Rect2(x+334,y+64,95,35),e.level,27,Folio.PENCIL,0)
		p.txt(Rect2(x+436,y+19,311,41),location,30,Folio.JADE,0,true)
		p.txt(Rect2(x+436,y+62,311,38),_place(e),27,Folio.PENCIL,0)
		p.txt(Rect2(x+760,y+19,179,41),hp,28,Folio.WINE,0)
		p.txt(Rect2(x+760,y+62,179,38),detail,27,Folio.PENCIL,0)
		p.txt(Rect2(x+966,y+19,214,41),stamp,27,Folio.DARK,0)
		p.txt(Rect2(x+966,y+62,214,38),clock,27,Folio.PENCIL,0)

func _ticket(p,r:Rect2,e:Dictionary,i:int,save:bool):
	var tall=p.portrait
	var x=r.position.x
	var y=r.position.y
	var enabled=i>0 if save else not e.empty
	var hot=enabled and p.hover(r)
	var face=Rect2(x+31,y+72,143,128) if tall else Rect2(x+193,y+17,117,83)
	var label=Rect2(x+20,y+15,165,50) if tall else Rect2(x+21,y+18,153,80)
	var button=Rect2(r.end.x-188,y+51,165,101) if tall else Rect2(r.end.x-153,y+23,133,72)
	p.library._paper(p,r,false,i)
	if not enabled:p.draw_rect(r,Color("6c59462a"))
	if hot:
		p.draw_rect(r,Color("fffcd032"))
		p.draw_rect(r.grow(-5),Folio.HONEY,false,4)
	var tone=Folio.JADE if i==0 else (Folio.WINE if i==1 else Folio.DARK)
	p.brush(label,NAMES[i],36 if tall else 32,tone)
	var cut=x+(191 if tall else 176)
	p.draw_dashed_line(Vector2(cut,y+18),Vector2(cut,r.end.y-18),Color("825a3caa"),1.6,7)
	if e.empty:
		p.library._print(p,"letter",face,Color("c09a76bb"))
		var text="存档损坏" if e.broken else "空档"
		var zone=Rect2(x+218,y+26,348,178) if tall else Rect2(x+334,y+18,670,80)
		p.txt(zone,text,37 if tall else 29,Folio.WINE if e.broken else Folio.PENCIL,0)
	else:
		_portrait(p,face,e.hero)
		_summary(p,r,e)
	if e.get("previous",false):
		var tag=Rect2(button.position.x,y+15,button.size.x,42) if tall else Rect2(button.position.x,y+10,button.size.x,34)
		p.txt(tag,"上次备份",29 if tall else 22,Folio.WINE)
		button.position.y+=12 if tall else 18
		button.size.y-=8 if tall else 10
	if enabled:
		var word=("存入" if e.empty and not e.broken else "覆盖") if save else "读取"
		p.library._print(p,"gold" if hot else ("red" if save else "blue"),button)
		p.brush(button.grow_individual(-19,0,-19,-5),word,41 if tall else 31,Folio.DARK if hot else Folio.WHITE)
		p.hit(r,"slot_pick",i)
	elif save:
		p.txt(button,"只读",32 if tall else 26,Folio.PENCIL)

func _confirm(p,save:bool,e:Dictionary,i:int):
	var tall=p.portrait
	var wh=Vector2(838,922) if tall else Vector2(976,630)
	if e.empty and tall:wh.y=756
	var r=Rect2((Vector2(p.w,p.h)-wh)*.5,wh)
	var cx=r.get_center().x
	var y=r.position.y
	p.library._cloth(p,r)
	var title=("覆盖" if save else "读取")+NAMES[i]+"？"
	p.brush(Rect2(cx-352,y+21,704,104 if tall else 82),title,61 if tall else 51,Folio.HONEY)
	var sheet=r.grow_individual(-37,-142 if tall else -113,-37,-336 if tall else -236)
	p.library._paper(p,sheet)
	var face=Rect2(sheet.position+Vector2(38,42),Vector2(207,181) if tall else Vector2(227,194))
	var x=face.end.x+30
	var top=sheet.position.y+20
	var width=sheet.end.x-x-36
	var warning="此存档将被当前进度覆盖，无法撤销。" if save else "读取后将覆盖自动存档，未保存的进度会丢失。"
	if i==0:warning="将回到上次自动保存的位置。"
	if e.empty:
		p.library._print(p,"letter",face)
		p.txt(Rect2(x,top,width,226),"存档损坏",44,Folio.WINE)
	else:
		_portrait(p,face,e.hero)
		p.brush(Rect2(x,top,width,68),Foundation.HEROES[e.hero]+" · "+e.level,45,INKS[e.hero],0)
		p.txt(Rect2(x,top+70,width,57),_event(e),37,Folio.JADE,0,true)
		var where=_place(e)+(" · 第%d回合"%e.turn if e.turn>0 else "")
		p.txt(Rect2(x,top+130,width,48),where,33 if tall else 29,Folio.DARK,0)
		p.txt(Rect2(x,top+184,width,48),"生命 %d/%d   航行 %s"%[e.hp,e.max_hp,e.clock],32 if tall else 28,Folio.PENCIL,0)
		if e.previous:warning="当前显示的是备份。确认后将覆盖此存档。" if save else "将从上次备份继续，并更新自动存档。"
	if tall and not e.empty:
		p.library._rule(p,Rect2(cx-323,top+238,646,12),Color("9d6b41"))
		p.txt(Rect2(cx-324,top+260,648,62),e.stamp,40,Folio.DARK)
		p.txt(Rect2(cx-324,top+325,648,58),"航程编号 "+str(e.seed),32,Folio.PENCIL)
	elif not e.empty:
		p.txt(Rect2(cx-392,sheet.end.y+4,784,52),e.stamp+"     ·     航程编号 "+str(e.seed),24,Folio.SILVER)
	var stamp_size=121 if tall else 93
	p.draw_texture_rect(WHALE,Rect2(sheet.end-Vector2(stamp_size*.8,stamp_size*.82),Vector2.ONE*stamp_size),false)
	p.txt(Rect2(cx-352,r.end.y-(309 if tall else 183),704,76 if tall else 51),warning,38 if tall else 28,Folio.WHITE)
	var button_y=r.end.y-(182 if tall else 130)
	var height=121 if tall else 102
	_button(p,Rect2(cx-330,button_y,307,height),"取消","back")
	_button(p,Rect2(cx+23,button_y,307,height),"确认覆盖" if save else "确认读取","slot_confirm","red" if save else "gold")

func paint(p:Control,mode:String,entries:Array,chosen:int=-1):
	var can_save=p.screen=="run" and p.v.d.stage!="ending"
	if mode in ["overwrite","restore_slot"] and chosen>=0 and chosen<entries.size():
		var e=entries[chosen]
		if (mode=="overwrite" and can_save and chosen>0) or (mode=="restore_slot" and not e.empty):
			_confirm(p,mode=="overwrite",e,chosen)
			return
	var save=can_save and mode in ["save","overwrite"]
	var tall=p.portrait
	var r=Rect2(22,36,856,1516) if tall else Rect2(91,29,1418,838)
	p.library._cloth(p,r)
	_heading(p,r,"save" if save else "load",can_save)
	for i in entries.size():
		var row=Rect2(54,194+i*247,792,230) if tall else Rect2(128,146+i*130,1344,116)
		_ticket(p,row,entries[i],i,save)
	var hint="F5 覆盖快速档    ·    F9 确认后读回" if can_save else "按 F9 读快速档，确认后生效"
	if not tall:
		var keys="1 快速档   2 至 4 手动档" if save else "0 自动   1 快速   2 至 4 手动"
		hint=keys+"     /     "+hint
	var footer=Rect2(r.position.x+44,r.end.y-(119 if tall else 77),r.size.x-88,84 if tall else 61)
	p.txt(footer,hint,33 if tall else 25,Folio.SILVER)
