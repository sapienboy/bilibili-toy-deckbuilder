extends RefCounted
## The clasp always opens the whole collection. The seals beside it retain
## acquisition order, including after changing orientation or loading a run.
const NONE=-2
const CASE=-1
var _hover=NONE
var _since=0.
var _tip=Rect2()
var _leave_at=-1.
var _hidden_at=Vector2(-999,-999)

func dismiss(p)->bool:
	if _hover==NONE:return false
	_hover=NONE
	_hidden_at=p.mouse
	return true

func paint(p,bar:float,objective:bool=false)->float:
	var tall=p.portrait
	var items=p.v.d.relics
	var count=mini(items.size(),(1 if objective else 2) if tall else 5)
	var step=(78. if objective else 82.) if tall else 52.
	var size=step-(10. if tall else 6.)
	var left=9. if tall else 14.
	var center=roundf(bar*.5)-3.
	var enabled=p.modal=="" and not p.lifting and p._battle_result.is_empty()
	if p.mouse.distance_squared_to(_hidden_at)>9:_hidden_at=Vector2(-999,-999)
	var cursor=enabled and not p._touch_mode and p.pointer_id==-2 and _hidden_at.x<0
	var current=NONE
	for i in count+1:
		var id=CASE if i==0 else int(items[i-1])
		var cell=Rect2(left+i*step,center-step*.5,step,step)
		var hot=cursor and p.hover(cell)
		if hot:current=id
		var art=Rect2(cell.get_center()-Vector2.ONE*size*.5,Vector2.ONE*size)
		if hot:
			p.box(art.grow(2),p.GOLD,p.IVORY,7,1)
			art=art.grow(1)
		if id==CASE:
			p.relic_case(art)
			if items:
				var radius=16. if tall else 11.
				var at=cell.end-Vector2.ONE*radius
				p.dot(at,radius+1.2,p.GOLD)
				p.dot(at,radius,Color("702a22"))
				p.txt(Rect2(at-Vector2.ONE*radius,Vector2.ONE*radius*2.),str(items.size()),radius*1.54,p.IVORY,1,true)
			p.hit(cell,"owned",-1,enabled)
		else:
			p.relic_art(art,id)
			var item=p.book.relic(id)
			var gap=8. if tall else 6.5
			var at=Vector2(art.get_center().x,art.end.y-3.)
			var band=Rect2(at.x-item.rank*gap*.5-3,at.y-4,item.rank*gap+6,8)
			p.box(band,Color("100e18"),Color(item.color,.67),3.,1.)
			for notch in item.rank:
				p.diamond(at+Vector2((notch-(item.rank-1)*.5)*gap,0),gap*.41,item.color)
			p.hit(cell,"relic_detail",id,enabled)
	# Let the pointer cross the space between the rack and its explanation.
	if current==NONE and cursor and _hover>=0 and _tip.has_area() and _hover in items:
		if _tip.has_point(p.mouse):_leave_at=p.t+.22
		if p.t<_leave_at and p.mouse.y>bar*.7 and p.mouse.y<_tip.end.y and p.mouse.x<=_tip.end.x:
			current=_hover
	elif current>=0:_leave_at=p.t+.22
	if current!=_hover:
		_tip=Rect2()
		_hover=current
		_since=p.t
	var edge=left+(count+1)*step+11
	p.line(Vector2(edge,center-bar*.29),Vector2(edge,center+bar*.29),Color(p.GOLD,.45),1.5)
	return edge+13

## Prefer the space beneath the left gauge and avoid active controls. A
## pinned order returns as soon as the pointer leaves the rack.
func peek(p,state:Dictionary={},cells:Array=[])->bool:
	if _hover==NONE or p.t-_since<.12:return false
	var area=Rect2(19,105,510,136) if p.portrait else Rect2(21,93,466,124)
	if state:area=p.intel._area(p,state,cells,0,false,true)
	var item=p.book.relic(_hover) if _hover!=CASE else {
		"name":"随身信物","text":"沿途取得的信物会收在这里。" if p.v.d.relics.is_empty() else "点开信物匣，查看全部%d件信物。"%p.v.d.relics.size()}
	_tip=area
	p.intel._bubble(p,area,item.name,item.rarity+"   ·   L 信物匣" if _hover!=CASE else "L",item.text,item.get("color",p.GOLD),p.portrait,_hover>=0)
	return true
