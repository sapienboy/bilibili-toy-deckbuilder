extends RefCounted
## The left leaf stays with the keeper. The right leaf uses the counter's
## ordinary inspect, relic_detail and choose actions. Only choose settles it.
const PORTRAIT=Rect2(188,136,416,520)
const STORY=Rect2(103,729,586,107)
const LEAF=Rect2(67,113,1466,743)
const SEAM=738.
const ROW=Rect2(784,219,707,154)
const STEP=169.
const CONFIRM=Rect2(1054,755,434,70)
const INK=Color("31271e")
const UMBER=Color("67442e")
const WINE=Color("922f21")
const JADE=Color("154843")
const GILT=Color("ebc176")
const BONE=Color("fff0c8")

static func _binding(p,kit):
	var r=LEAF
	var fold=Vector2(SEAM,r.position.y)
	# Board, stacked leaves and the narrow gutter all follow the same paper.
	var shadow=r.grow(14)
	shadow.position.y+=8
	p.draw_rect(shadow,Color("080b19b3"))
	p.draw_rect(r.grow(13),Color("452117"))
	p.draw_rect(r.grow(10),Color("9c5e32"),false,2.)
	for k in [8,5,2]:
		var leaf=r.grow(k)
		p.draw_rect(leaf,Color("c69a66"))
		p.draw_rect(leaf,Color("87633d"),false,1.5)
	kit._paper(p,r,Color("f6e6bd"),.23)
	p.draw_rect(r.grow(-10),Color("8b532659"),false,1.)
	for side in [-1,1]:
		var left=SEAM-38. if side<0 else SEAM
		var inside=Color("5a2d196b")
		var outside=Color("b1864e00")
		p.shade(Rect2(left,r.position.y,38,r.size.y),outside if side<0 else inside,inside if side<0 else outside,true)
		p.line(fold+Vector2(side*2,1),fold+Vector2(side*2,r.size.y-1),Color("fff1a967"),1.)
	p.line(fold,fold+Vector2(0,r.size.y),Color("6237119d"),2.)
	for y in [164,192,442,470,773,801]:
		for sign_x in [-1,1]:
			p.dot(Vector2(SEAM+sign_x*13,y),4.6,Color("562513"))
		p.line(Vector2(SEAM-13,y+2),Vector2(SEAM+13,y-1),Color("794127"),5.)
		p.line(Vector2(SEAM-13,y+1),Vector2(SEAM+13,y-2),Color("dea05b"),2.)

static func _portrait(p,info):
	var r=PORTRAIT
	var frame=r.grow(6)
	var shadow=frame
	shadow.position+=Vector2(4,5)
	p.draw_rect(shadow,Color("511e116b"))
	p.draw_rect(frame,Color("56311e"))
	p.draw_rect(r.grow(3),Color("eca958"),false,1.7)
	if not p.relic_plates.afterword(p,r,int(info.enemy)):
		push_error("Missing keeper portrait "+str(info.enemy))
	# The brass corners hold the mount. They do not cover the painted face.
	for ix in [-1,1]:
		for iy in [-1,1]:
			var corner=frame.get_center()+Vector2(ix,iy)*frame.size*.5
			var a=corner-Vector2(ix*38,0)
			var b=corner-Vector2(0,iy*38)
			p.poly(PackedVector2Array([corner,a,b]),Color("a66d30"))
			p.line(a,b,GILT,2.)
			p.diamond(corner-Vector2(ix*10,iy*10),4.,BONE)
	var center=r.get_center().x
	var half=minf(187.,22.*info.title.length()+23.)
	for sign_x in [-1,1]:
		var end=Vector2(center+sign_x*(half+5.),694)
		p.line(Vector2(center+sign_x*234.,694),end,Color("9d642b95"),1.6)
		p.diamond(end,5.,WINE)
	p.brush(Rect2(center-half,664,half*2.,60),info.title,42,WINE)
	p.wrap(STORY,info.text,25,INK)

static func _option(counter,p,info,i:int):
	var opt=info.options[i]
	var item=p.book.relic(opt.relic)
	var row=ROW
	row.position.y+=i*STEP
	var chosen=p.overlay_index==i
	var enabled=opt.get("enabled",true)
	var select=row.grow_individual(0,0,-89,0)
	var detail=Rect2(select.end.x+2,row.position.y,87,row.size.y)
	var emblem=Rect2(row.position,Vector2(142,row.size.y))
	select=select.grow_individual(-142,0,0,0)
	var hover=p.hover(select) and enabled
	var ink=JADE if chosen else (WINE if hover else UMBER)
	var face=Color("fff5d6") if chosen else (Color("ffefcb") if hover else Color("f2d7a3"))
	var shadow=row
	shadow.position+=Vector2(1,4)
	p.draw_rect(shadow,Color("8243174d"))
	p.draw_rect(row,face)
	p.shade(row,Color("f8d47600"),Color("c791481c"))
	p.draw_rect(row,ink,false,3. if chosen else 1.4)
	if chosen:
		p.draw_rect(row.grow(-6),Color(ink,.58),false,1.3)
		p.draw_rect(Rect2(row.position,Vector2(8,row.size.y)),JADE)
	var middle=row.get_center().y
	var disk=Vector2(row.position.x+76,middle)
	counter._pendant(p,disk,55.,opt.relic,true,chosen or hover or p.hover(emblem))
	var badge=Vector2(row.position.x+27,middle-48)
	p.dot(badge,16,ink)
	p.draw_arc(badge,13.,0.,TAU,24,GILT,1.3,true)
	p.txt(Rect2(badge-Vector2(11,14),Vector2(22,28)),str(i+1),21,BONE,1,true)
	var x=row.position.x+151
	var top=row.position.y
	var text_width=select.end.x-x-16.
	p.brush(Rect2(x,top+10,279,48),item.name,34,ink,0)
	var tag=Rect2(select.end.x-110,top+16,94,35)
	p.box(tag,Color("093b37"),GILT,7,1.6)
	for sign_x in [-1.,1.]:
		var point=tag.get_center()+Vector2(sign_x*35.,0.)
		p.diamond(point,4.6,GILT)
		p.diamond(point,2.4,item.color)
	p.txt(tag,item.rarity,21,item.color,1,true)
	p.relic_terms.effect(p,Rect2(x,top+53,text_width,87),item.text,24,INK)
	var sep=detail.position.x
	p.line(Vector2(sep,top+15),Vector2(sep,row.end.y-15),Color(ink,.35),1.4)
	var hot=p.hover(detail)
	if hot:p.draw_rect(detail.grow(-7),Color("b56d2537"))
	p.txt(Rect2(sep,middle-23,detail.size.x,43),"细看",23,WINE if hot else ink,1,true)
	for sign_y in [-1,1]:
		p.diamond(Vector2(detail.get_center().x,middle+sign_y*34),4.,ink)
	p.hit(select,"inspect",i,enabled)
	p.hit(detail,"relic_detail",opt.relic)
	p.hit(emblem,"relic_detail",opt.relic)

static func paint(counter,p,info:Dictionary):
	var kit=counter.kit
	var who=p.book.enemy(info.enemy).name
	kit._header(p,who,p.v.region(p.v.d.map_id).name)
	_binding(p,kit)
	_portrait(p,info)
	var chosen=p.overlay_index
	var valid=chosen in range(info.options.size()) and info.options[chosen].get("enabled",true)
	var caption="挑一件信物，带往下一程" if info.get("bequest",false) else "挑一件信物，带上船"
	var cx=ROW.get_center().x
	p.brush(Rect2(810,130,655,69),caption,41,JADE)
	for side in [-1,1]:kit._small_mark(p,Vector2(cx+side*297,164),17,Color("914321"))
	for i in info.options.size():_option(counter,p,info,i)
	p.txt(Rect2(775,752,276,37),"点文字或按 1–3 选择",21,UMBER)
	p.txt(Rect2(775,788,276,37),"点图标细看   回车确认",21,UMBER)
	var label="先选一件信物"
	if valid:label="收下「"+p.book.relic(info.options[chosen].relic).name+"」"
	counter._firm(p,CONFIRM,label,"choose",chosen,valid,WINE)
