extends RefCounted
## Keep rarity, cost, suit and the printed type intact. The outer light follows
## the paper (including its rotation); the inner wash follows the actual glyphs.
const READY=Color("81efd0")
const SEAL=Color("ffce63")
const KEPT=Color("cebaff")
const TARGET=Color("f0d5ff")
const PEARL=Color("fff5ce")

static func dye(flag:String)->Color:
	match flag:
		"合印":return SEAL
		"留手":return KEPT
		"照抄","拓梦","置顶":return TARGET
		_:return READY

static func outline(r:Rect2,cut:float)->PackedVector2Array:
	var a=r.position
	var b=r.end
	return PackedVector2Array([Vector2(a.x+cut,a.y),Vector2(b.x-cut,a.y),Vector2(b.x,a.y+cut),
		Vector2(b.x,b.y-cut),Vector2(b.x-cut,b.y),Vector2(a.x+cut,b.y),
		Vector2(a.x,b.y-cut),Vector2(a.x,a.y+cut),Vector2(a.x+cut,a.y)])

static func rim(p,r:Rect2,flag:String,unit:float):
	if flag=="":return
	var tint=dye(flag)
	var partner=flag in ["照抄","拓梦","置顶"]
	var shine=1. if p.get("_motion")==false else .88+.12*sin(p.t*3.8)
	var path=outline(r.grow(unit*.005),unit*.065)
	if partner:
		p.draw_polyline(path,Color(tint,.28),unit*.042,true)
		p.draw_polyline(path,Color(tint,.95),unit*.012,true)
		for side in [r.position.x,r.end.x]:
			p.diamond(Vector2(side,r.position.y+r.size.y*.72),unit*.027,tint)
		return
	# A continuous edge stays legible down the exposed side of a ten-card hand.
	p.draw_polyline(path,Color(tint,.14*shine),unit*.058,true)
	p.draw_polyline(path,Color(tint,.41*shine),unit*.028,true)
	p.draw_polyline(path,Color(tint,.98),unit*.012,true)
	var anchor=Vector2(r.position.x,r.position.y+unit*.30)
	var pass_at=.38 if p.get("_motion")==false else .38+.16*sin(p.t*2.1)
	var pin=anchor+Vector2(0,pass_at*unit)
	p.line(pin-Vector2(0,unit*.065),pin+Vector2(0,unit*.065),PEARL,unit*.012)
	p.diamond(pin,unit*.027,PEARL)

static func glint(p,at:Vector2,unit:float,flag:String):
	if flag=="":return
	var target=flag in ["照抄","拓梦","置顶"]
	var tint=dye(flag)
	var weight=1. if p.get("_motion")==false else .90+.10*sin(p.t*3.8)
	# Cost is the one seal which is never hidden by the card to its right.
	var rad=unit*.12
	p.draw_arc(at,rad,0,TAU,40,Color(tint,.38),unit*.026,true)
	p.draw_arc(at,rad,0,TAU,40,tint,unit*.009,true)
	var heart=at+Vector2(rad*.70,rad*.70)
	var reach=unit*(.036 if target else .055)*weight
	p.dot(heart,reach*.75,Color(tint,.34))
	p.poly(PackedVector2Array([heart-Vector2(0,reach),heart+Vector2(reach*.23,-reach*.2),
		heart+Vector2(reach,0),heart+Vector2(reach*.23,reach*.2),heart+Vector2(0,reach),
		heart+Vector2(-reach*.23,reach*.2),heart-Vector2(reach,0),heart-Vector2(reach*.23,reach*.2)]),PEARL)
	p.diamond(heart,reach*.36,tint)

# Ranges are measured on the exact printed string. No reflow or font changes.
static func spans(card:Dictionary,active:Array,branches:Dictionary={})->Array:
	if active.is_empty():return []
	var result=[]
	# Some guard cards state the fixed amount first and the conditional
	# amount second. Locate the exact clause, including sentence boundaries.
	var paper="。"+card.text
	for j in active:
		var phrase:String=card.clauses[j]
		var start=paper.find("。"+phrase+"。")
		if start<0:continue
		# The paid, fallback and guaranteed effects can share one print row.
		# Keep offsets relative to the actual face, including tuned numbers.
		var left=0
		var right=phrase.length()
		match branches.get(j,""):
			"borrow":right=phrase.find("，否则")
			"load","haul":left=phrase.find("。")+1
			"guard","pay","stow","sink":right=phrase.find("。")
			"free":left=phrase.find("追斩")
		if left>=0 and right>left:result.append(Vector2i(start+left,start+right))
	return result

static func wash(p,face:Font,origin:Vector2,text:String,px:int,offset:int,rows:Array,flag:String):
	var ink=Color("019a75") if flag not in ["留手","照抄","拓梦"] else Color("8050b1")
	for active in rows:
		var left=maxi(0,active.x-offset)
		var right=mini(text.length(),active.y-offset)
		if left>=right:continue
		var x=origin.x+p._width(text.left(left),px)
		var end=origin.x+p._width(text.left(right),px)
		if end<=x:continue
		var y=origin.y-face.get_ascent(px)+px*.09
		var h=minf(px*1.02,face.get_height(px))
		p.poly(PackedVector2Array([Vector2(x-1,y+h*.14),Vector2(end+1,y),
			Vector2(end-1,y+h*.92),Vector2(x-2,y+h)]),Color(ink,.165))
		p.line(Vector2(x,y+h*.989),Vector2(end-1,y+h*.94),Color(ink,.69),maxf(.9,px*.068))
