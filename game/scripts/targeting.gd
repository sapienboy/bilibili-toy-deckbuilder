extends RefCounted
## Squad lanes stay put through a lunge. A keeper's mechanisms travel with
## its body, while the associated name plates remain stationary.
const GOLD=Color("#ffdc8c")
const HOT=Color("#ff966a")
const SEA=Color("#95eee0")
const CREAM=Color("#fff0d9")
const NIGHT=Color("#091522")
const INK=Color("#241b25")
const Plates=preload("res://scripts/boss_plates.gd")
# Width of each stamp on the deck at the courier's scale, baseline inside
# the source art, and height above the deck (floating and flying creatures).
const SCALE=[
	[137,.904,0],[124,.912,117],[173,.953,0],[151,.942,94],
	[214,.84,86],[260,.958,12],[217,.865,98],[209,.918,0],
	[274,.91,0],[191,.90,0],[138,.87,68],
	[422,.96,0],[437,.93,20],[413,.96,16],[409,.958,0],[440,.909,22],[436,.948,15],
	[146,.944,0],[149,.934,0],[139,.897,119],[230,.951,46],[192,.692,113],
	[148,.91,0],[177,.945,0],[177,.864,83],[184,.906,90],[228,.837,93],
	[233,.908,45],[190,.906,0],[184,.887,81],
	[256,.90,0],[245,.917,0],[268,.856,0],[243,.93,0],[320,.924,31],[271,.931,0],
	[281,.97,23],[241,.955,58],[286,.954,0],[220,.894,38],[279,.918,43],[260,.941,0],
	[300,.939,47],[241,.94,70],[291,.919,29],[319,.94,0],[281,.931,0],[241,.905,66]
]
const FIRST={
	11:[Vector2(.575,.17),Vector2(.32,.795)],
	12:[Vector2(.194,.352),Vector2(.37,.301)],
	13:[Vector2(.168,.583),Vector2(.778,.645)],
	14:[Vector2(.211,.574),Vector2(.551,.224)],
	15:[Vector2(.477,.422),Vector2(.296,.611)],
	16:[Vector2(.535,.394),Vector2(.384,.505)]
}
const SECOND={
	11:[Vector2(.495,.187),Vector2(.29,.791)],
	12:[Vector2(.18,.33),Vector2(.41,.278)],
	13:[Vector2(.194,.63),Vector2(.805,.63)],
	14:[Vector2(.097,.826),Vector2(.492,.522)],
	15:[Vector2(.399,.542),Vector2(.161,.721)],
	16:[Vector2(.525,.463),Vector2(.309,.641)]
}
var slots=[]
var group=false
var parts=false
var locked=-1
var focus=-1
var hover=-1
var _glow:GradientTexture2D
var _letters={}

func body(id:int,x:float,ground:float,limit:float,boss:bool,elite:bool,tall:bool)->Rect2:
	var fallback=[420,.93,14] if boss else ([250,.94,0] if elite else [168,.95,0])
	var scale=SCALE[id] if id in range(SCALE.size()) else fallback
	if id in [100,101] and Plates.available(id):scale=[420,.939 if id==100 else .956,0]
	if id==107 and Plates.available(id):scale=[420,.927,0]
	var off=scale[2]*(.85 if tall else 1.0)
	var ceiling=226.0 if tall else 150.0
	var pressure=1.0 if not boss else (1.02 if id<100 else 1.04)
	var size=minf(limit,minf(scale[0]*pressure,(ground-off-ceiling)/scale[1]))
	return Rect2(x-size*.5,ground-off-scale[1]*size,size,size)

func _whole(r:Rect2)->Rect2:
	var a=r.position.round()
	return Rect2(a,r.end.round()-a)

func _without(box:Rect2,hole:Rect2)->Array:
	var clip=box.intersection(hole)
	if not clip.has_area():return [box]
	var all=[]
	for item in [
		Rect2(box.position.x,box.position.y,box.size.x,clip.position.y-box.position.y),
		Rect2(box.position.x,clip.end.y,box.size.x,box.end.y-clip.end.y),
		Rect2(box.position.x,clip.position.y,clip.position.x-box.position.x,clip.size.y),
		Rect2(clip.end.x,clip.position.y,box.end.x-clip.end.x,clip.size.y)
	]:
		if item.size.x>=2.0 and item.size.y>=2.0:all.append(item)
	return all

func _new_slot(i:int,info:Dictionary,r:Rect2,plate:Rect2,live:bool)->Dictionary:
	return {"i":i,"record":info,"rect":r,"plate":plate,"live":live,"intent_rect":Rect2(),
		"aim":r.get_center(),"hits":[],"depth":r.end.y,"role":str(info.get("kind","main"))}

func _formation(p,s:Dictionary,items:Array,elite:bool):
	var tall=p.portrait
	var n=items.size()
	var three=n==3
	var centers=[588,381,785] if three else [492,751]
	var spread=[210,177,176] if three else [233,223]
	var steps=[614,673,667] if three else [656,646]
	if not tall:
		centers=[1118,802,1413] if three else [937,1340]
		spread=[286,260,256] if three else [314,312]
		steps=[520,556,547] if three else [552,540]
	for i in n:
		var target=items[i]
		var id=int(target.get("id",s.enemy))
		var limit=float(spread[i]+(0 if tall else 8))
		var box=body(id,centers[i],steps[i],limit,false,elite and i==0,tall)
		var height=80 if tall else 67
		var plate_w=minf(spread[i],250 if not tall else 224)
		var left=centers[i]-plate_w*.5
		# Reserve the upper-left gauges, then fit each animal and its name
		# within a lane. Birds can descend before their wings need scaling.
		var ceiling=256 if tall and left<444 else 134
		if not tall:ceiling=121
		var floor_y=float(steps[i])
		var clearance=ceiling+height+35
		if box.position.y<clearance:
			var feet=SCALE[id][1] if id in range(SCALE.size()) else .93
			var room=(floor_y-clearance)/feet
			var side=minf(box.size.x,room)
			box=Rect2(centers[i]-side*.5,clearance,side,side)
		var max_top=(284 if i==0 and three else 359) if tall else 311
		var top=clampf(box.position.y-height-34,ceiling,max_top)
		var plate=_whole(Rect2(left,top,plate_w,height))
		var alive=target.get("alive",int(target.get("hp",1))>0)
		var item=_new_slot(i,target,box,plate,alive)
		var wide=minf(spread[i]+8,201 if tall and three else 322)
		var hit=_whole(Rect2(centers[i]-wide*.5,top,wide,(693 if tall else 580)-top))
		var seal=74 if tall else 65
		item.intent_rect=Rect2(plate.end.x-seal,plate.position.y,seal,height)
		item.hits=_without(hit,item.intent_rect)
		if not tall and hit.position.x<710:
			var available=[]
			for zone in item.hits:
				available.append_array(_without(zone,Rect2(0,520,710,70)))
			item.hits=available
		item.hits.sort_custom(func(a,b):return a.get_area()>b.get_area())
		item.ground=steps[i]
		slots.append(item)

func _weak_points(p,s:Dictionary,items:Array,master:Rect2,former:bool):
	var tall=p.portrait
	var anchor=SECOND if s.phase>=2 and not former else FIRST
	var phase=1 if former else int(s.phase)
	var loose=int(s.enemy)==16 and Plates.single(16,phase)
	var markers=Plates.mechanisms(int(s.enemy),phase)
	if markers.is_empty():markers=anchor.get(int(s.enemy),[Vector2(.38,.28),Vector2(.60,.69)])
	var main=_new_slot(0,items[0],master,Rect2(),items[0].get("alive",true))
	slots.append(main)
	var first_y=231 if tall else 272
	var second_y=316 if tall else 410
	var x=76 if tall else 728
	var size=Vector2(252,69) if tall else Vector2(221,56)
	if items.size()==3 and not (int(s.enemy)==13 and Plates.available(13)):
		var wire=Vector2(x+size.x+30,size.y*.5)
		var upper=wire+Vector2(0,first_y)
		var lower=wire+Vector2(0,second_y)
		if Geometry2D.segment_intersects_segment(upper,master.position+master.size*markers[0],lower,master.position+master.size*markers[1])!=null:
			var swap=first_y
			first_y=second_y
			second_y=swap
	# Decide the label order before the pearl starts to move. The contact
	# centre and hit box use the same local offset as the painted sphere.
	if loose:markers[1]+=Plates.pearl_offset(p.t,p._motion)/300.
	var masks=int(s.enemy)==13 and Plates.available(13,phase)
	for i in range(1,items.size()):
		var data=items[i]
		var alive=bool(data.get("alive",int(data.get("hp",1))>0))
		var point=master.position+master.size*markers[i-1]
		var label=Rect2(Vector2(x,first_y if i==1 else second_y),size)
		var item=_new_slot(i,data,Rect2(),label,alive)
		item.aim=point
		item.mark=markers[i-1]
		item.local_pin=item.mark
		if masks:item.face=Plates.MASK_BOUNDS[phase][i-1]
		if loose:item.detached=phase
		slots.append(item)
	_place_parts(p,master)

func _place_parts(p,master:Rect2):
	# The board has already moved both wire anchors by the same rigid
	# transform. Their current direction gives the rotation of each mask.
	var angle=0.
	if slots.size()==3 and slots[1].has("face"):
		angle=(slots[2].local_pin-slots[1].local_pin).angle_to(slots[2].aim-slots[1].aim)
	var field=Rect2(0,222 if p.portrait else 146,p.w,480 if p.portrait else 433)
	var uncovered=[_whole(master.grow(5.).intersection(field))]
	var taken=[]
	for i in range(1,slots.size()):taken.append(slots[i].plate)
	for i in range(1,slots.size()):
		var item=slots[i]
		var center=item.aim
		var side=88. if p.portrait else 76.
		if item.has("detached") and i==2:side=99. if p.portrait else 94.
		var size=Vector2.ONE*side
		if item.has("face"):
			var face=item.face
			var local=face.get_center()/300.-item.local_pin
			center+=(local*master.size).rotated(angle)
			var full=master.size*face.size/300.
			size=(full*absf(cos(angle))+Vector2(full.y,full.x)*absf(sin(angle))).max(size)
		var hit=_whole(Rect2(center-size*.5,size).intersection(field))
		item.rect=hit
		item.hits=[item.plate]
		if not item.live or not hit.has_area():continue
		var fragments=[hit]
		for reserved in taken:
			var pieces=[]
			for chunk in fragments:pieces.append_array(_without(chunk,reserved))
			fragments=pieces
		for chunk in fragments:
			if chunk.has_area():item.hits.append(chunk)
		var leftover=[]
		for area in uncovered:leftover.append_array(_without(area,hit))
		uncovered=leftover
		taken.append(hit)
	uncovered.sort_custom(func(a,b):return a.get_area()>b.get_area())
	slots[0].hits=uncovered

func plan(p,s:Dictionary,master:Rect2,boss:bool,elite:bool,former:bool):
	slots=[]
	locked=-1
	hover=-1
	focus=-1
	var items=s.get("targets",[])
	parts=items.size()>1 and boss and items[1].get("kind","")=="part"
	group=items.size()>1 and not parts
	if parts:_weak_points(p,s,items.slice(0,3),master,former)
	elif group:_formation(p,s,items.slice(0,3),elite)
	else:
		var target={"id":int(s.enemy),"name":p.book.enemy(s.enemy).name,"kind":"main",
			"hp":s.foe_hp,"max_hp":s.foe_max,"block":s.foe_block,"alive":s.foe_hp>0,
			"trait":s.mechanic,"intent":s.intent,"hits":s.get("hits",0),
			"per_hit":s.get("per_hit",0),"attack_kind":s.get("attack_kind","slash")}
		var body_slot=_new_slot(0,target,master,Rect2(),target.alive)
		var top=(218 if boss else 246) if p.portrait else (146 if boss else 196)
		var plane=Rect2(0,top,p.w,(698 if p.portrait else 580)-top)
		body_slot.hits.append(_whole(master.grow(9).intersection(plane)))
		slots.append(body_slot)
	locked=clampi(int(s.get("target",0)),0,slots.size()-1)
	if not slots[locked].live:
		for node in slots:
			if node.live:
				locked=node.i
				break
	_update_focus(p,s)

func _update_focus(p,s:Dictionary):
	if p.get("intercepts")!=null:
		var current=p.intercepts.recipient(s) if p.intercepts.active() else p.intercepts.impact_focus(p)
		if current>=0 and current<slots.size() and slots[current].live:
			hover=current
			focus=current
			return
	hover=-1
	if str(s.get("outcome","")).is_empty():
		for node in slots:
			if not node.live:continue
			for r in node.hits:
				if p.hover(r):hover=node.i
		var drag=p.get("aim_hover")
		if drag!=null and drag>=0 and drag<slots.size() and slots[drag].live:hover=drag
	focus=hover if hover>=0 else locked

func register(p,s:Dictionary):
	if not str(s.get("outcome","")).is_empty():return
	for node in slots:
		if not node.live:continue
		for rect in node.hits:
			if rect.has_area():p.hit(rect,"aim",node.i)
		if node.intent_rect.has_area():p.hit(node.intent_rect,"intent",node.i)

func destination(index:int,fallback:Vector2)->Vector2:
	if slots.size()==1:return fallback
	return slots[index].aim if index>=0 and index<slots.size() else fallback

func selected_strength(i:int)->float:
	if focus==-1:return 0.0
	if slots.size()==1:return .62 if i==hover else 0.0
	if i==hover:return 1.0
	if i==locked:return .47 if hover>=0 else .83
	return 0.0

func actor_state(s:Dictionary,slot:Dictionary)->Dictionary:
	if slot.i==0:return s
	var target=slot.record
	return {"enemy":int(target.id),"hero":s.hero,"phase":1,"foe_status":"","status":"","turn":s.turn}



func _spark(p,at:Vector2,d:float,c:Color,k:float):
	if _glow==null:
		var ramp=Gradient.new()
		ramp.offsets=PackedFloat32Array([0,.32,.56,1])
		ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.68),Color(1,1,1,.33),Color(1,1,1,0)])
		_glow=GradientTexture2D.new()
		_glow.width=96
		_glow.height=96
		_glow.fill=GradientTexture2D.FILL_RADIAL
		_glow.fill_from=Vector2(.5,.5)
		_glow.fill_to=Vector2(.5,0)
		_glow.gradient=ramp
	p.draw_texture_rect(_glow,Rect2(at-Vector2.ONE*d,Vector2.ONE*d*2),false,Color(c,k))

func _marker(p,c:Vector2,side:float,color:Color,active:float,hero:int):
	var lift=(sin(p.t*5.8)*2.6 if p._motion else 0.0)
	var mid=c+Vector2(0,lift)
	_spark(p,mid,side*1.42,color,.33*active)
	for sign_x in [-1,1]:
		var tip=mid+Vector2(0,side*.55)
		var wing=mid+Vector2(sign_x*side,-side*.52)
		var elbow=mid+Vector2(sign_x*side*.31,-side*.44)
		var triangle=PackedVector2Array([tip,wing,elbow])
		p.poly(triangle,Color(color,active))
		p.draw_polyline(PackedVector2Array([tip,wing,elbow,tip]),INK,1.75,true)
		p.line(tip,wing,Color(CREAM,active),1.7)
	if hero==1:p.dot(mid-Vector2(0,6),side*.27,CREAM)
	elif hero==3:
		for n in range(-1,2):p.dot(mid+Vector2(n*6,-6-3*(1-abs(n))),2.5,CREAM)
	else:p.diamond(mid-Vector2(0,6),side*.30,CREAM)

func halo(p,s:Dictionary,slot:Dictionary,b:Rect2):
	if not slot.live:return
	var strength=selected_strength(slot.i)
	if strength<=0.0:
		if group:
			_spark(p,b.get_center(),b.size.x*.73,NIGHT,.58)
			_spark(p,b.get_center(),b.size.x*.54,GOLD,.19)
		return
	var ink=p.ACCENTS[int(s.hero)].lerp(GOLD,.37)
	_spark(p,b.get_center(),b.size.x*.63,ink,.25*strength)
	var at=Vector2(b.get_center().x,float(slot.get("ground",673 if p.portrait else 554)))
	var w=b.size.x*.53
	var edge=PackedVector2Array()
	for j in 45:
		var a=j*TAU/44
		edge.append(at+Vector2(cos(a)*w,sin(a)*w*.105))
	p.draw_polyline(edge,Color(ink,.82*strength),2.1,true)
	for sign_x in [-1,1]:
		var pos=at+Vector2(sign_x*w,0)
		p.diamond(pos,6,ink)
		p.diamond(pos,2.9,CREAM)

func _kind(target:Dictionary)->int:
	var strike=str(target.get("attack_kind",""))
	var order=str(target.get("intent",""))
	if "打断" in order or "失效" in order:return 4
	if int(target.get("heal",0))>0 or "治疗" in order or "回复" in order:return 3
	if int(target.get("hits",0))>0 and int(target.get("per_hit",0))>0:
		return 5 if int(target.get("hits",0))>1 else 0
	if strike=="parry" or "盾" in order or "甲" in order or "守" in order or "防" in order:return 1
	return 2

func _intent_mark(kind:int)->Texture2D:
	if _letters.has(kind):return _letters[kind]
	var palette=[
		["ea6344","852a2b","451625"],["51adcc","195b75","10253f"],
		["b882de","613783","2e1745"],["5dc1a1","196954","103a37"],
		["8e97a9","3d4556","242633"],["ea6344","852a2b","451625"]
	][kind]
	var source="""
	<svg xmlns="http://www.w3.org/2000/svg" width="112" height="120" stroke-linecap="round" stroke-linejoin="round">
	<defs>
	 <linearGradient id="ink" x2=".13" y2="1"><stop stop-color="#%s"/><stop offset=".48" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient>
	 <linearGradient id="leaf" x2=".21" y2="1"><stop stop-color="#fffade"/><stop offset=".18" stop-color="#ffdf80"/><stop offset=".55" stop-color="#a86029"/><stop offset=".9" stop-color="#ffd884"/><stop offset="1" stop-color="#ad663e"/></linearGradient>
	</defs>
	<path d="M9 25L22 9 47 10 56 3 67 10 88 8 104 22 100 93 92 105 56 117 20 105 11 94Z" fill="#181626" stroke="#130f18" stroke-width="5"/>
	<path d="M11 25L24 11 47 12 56 5 66 12 88 10 101 23 98 93 90 103 56 114 22 103 13 93Z" fill="url(#ink)" stroke="url(#leaf)" stroke-width="4"/>
	<path d="M18 61V26L29 16H41M94 61V26L83 16H71" stroke="#fff7c4" stroke-width="2.4" fill="none" opacity=".74"/>
	<path d="M23 99L56 108 89 99" stroke="#f5c178" stroke-width="2" fill="none"/>
	"""%palette
	match kind:
		0,5:
			var blade="""
			<path d="M31 63L39 53 31 46 34 42 41 45 63 20 78 17 75 31 50 52 55 61 50 64 43 57 34 67Z" stroke="#6a201b" stroke-width="3.6" fill="#fff7dc"/>
			<path d="M46 48L74 21 69 30 49 52ZM33 63L41 54 44 56 36 65Z" fill="#f6a351"/>
			<path d="M33 44L54 62" stroke="#ffdf7b" stroke-width="4.1"/>
			"""
			if kind==5:source+='<g transform="translate(112,0) scale(-1,1)">'+blade+'</g>'
			source+=blade
		1:
			source+="""
			<path d="M56 15L82 22V36Q82 55 56 68Q30 55 30 36V22Z" fill="#b9f5ff" stroke="#152940" stroke-width="4"/>
			<path d="M56 22L74 29Q75 47 56 60Q37 48 38 29Z" fill="#185670"/>
			<path d="M56 23V59Q76 44 74 29Z" fill="#74c6da"/>
			<path d="M56 26L64 39 56 52 47 39Z" fill="#fff6c4"/>
			"""
		2:
			source+="""
			<path d="M60 14L31 44 52 43 45 68 84 33 63 35 72 14Z" fill="#ffed9e" stroke="#532248" stroke-width="4.6"/>
			<path d="M61 18L38 40 56 39 51 61 70 41H58Z" fill="#fff"/>
			"""
		3:
			source+='<path d="M33 48Q17 16 43 17Q50 17 56 26Q65 12 79 20Q96 33 77 50L56 67Z" fill="#baefd8" stroke="#153538" stroke-width="4"/><path d="M56 29V51M43 40H69" stroke="#285451" stroke-width="6"/>'
		4:
			source+='<path d="M33 24L79 62M76 24L35 63" stroke="#ffe3bb" stroke-width="8"/>'
	var image=Image.new()
	if image.load_svg_from_string(source+'</svg>')!=OK:return null
	image.fix_alpha_edges()
	image.generate_mipmaps()
	_letters[kind]=ImageTexture.create_from_image(image)
	return _letters[kind]

func _intent_button(p,node:Dictionary):
	if not node.live:return
	var zone=node.intent_rect
	if not zone.has_area():return
	var hot=p.hover(zone)
	var size=minf(zone.size.y,zone.size.x*1.07)
	var art=Rect2(zone.get_center()-Vector2(size*.462,size*.5),Vector2(size*.924,size))
	if hot:_spark(p,art.get_center(),size*.82,GOLD,.57)
	var tex=_intent_mark(_kind(node.record))
	if tex:p.draw_texture_rect(tex,art,false,Color(1.26,1.23,1.14) if hot else Color.WHITE)
	var name=Rect2(art.position+art.size*Vector2(.146,.532),art.size*Vector2(.71,.30))
	p.txt(name,"意图",size*.286,CREAM,1,true)

func _name_tag(p,s:Dictionary,node:Dictionary):
	var r=node.plate
	if not r.has_area():return
	var data=node.record
	var strength=selected_strength(node.i)
	var ink=p.ACCENTS[int(s.hero)].lerp(GOLD,.34) if strength>0 else Color("#e8d2ae")
	if not node.live:ink=Color("#999aa4")
	var a=r.position
	var b=r.end
	var h=r.size.y
	var x=a.x+10
	var full=(node.intent_rect.position.x if group and node.live else b.x-10)-x
	var right=b.x-(22 if group and node.live else 0)
	var strip=PackedVector2Array([a+Vector2(3,4),Vector2(right-11,a.y),Vector2(right,a.y+9),Vector2(right-3,b.y-8),Vector2(right,b.y),Vector2(x,b.y-3),Vector2(a.x,b.y-12),a+Vector2(5,h*.57)])
	p.poly(strip,Color(NIGHT,.90 if node.live else .53))
	var title=str(data.get("name",""))
	var hp=maxi(0,int(data.get("hp",0)))
	var cap=maxi(1,int(data.get("max_hp",1)))
	var guard=int(data.get("block",0))
	var readout="%d/%d"%[hp,cap]
	if guard>0:readout+="  盾%d"%guard
	if not node.live:readout="已破" if parts else "击退"
	if parts or not node.live:
		p.txt(Rect2(x,a.y+4,full*.56,h-19),title,25 if p.portrait else 22,CREAM if node.live else ink,0,true)
		p.txt(Rect2(x+full*.56,a.y+4,full*.44,h-19),readout,23 if p.portrait else 20,ink,2,true)
	else:
		p.txt(Rect2(x,a.y+3,full,h*.43),title,23 if p.portrait else 22,CREAM,1,true)
		p.txt(Rect2(x,a.y+h*.43,full,h*.36),readout,21 if p.portrait else 19,ink,1,true)
	var ratio=clampf(float(hp)/cap,0,1)
	var stem=Vector2(x,b.y-11)
	var tip=stem+Vector2(full,0)
	if parts:
		p.line(stem,tip,Color(ink,.41),1.45)
		if ratio>0:p.line(stem,stem.lerp(tip,ratio),ink,2.1)
		p.diamond(stem.lerp(tip,ratio),4.9,ink)
	else:
		p.line(stem,tip,Color("#613632"),5.0)
		if ratio>0:p.line(stem,stem.lerp(tip,ratio),Color("#ff9573") if strength>0 else Color("#cc6a57"),5.0)
	if strength>0:
		p.line(Vector2(x,a.y+3),Vector2(x+full,a.y+1),Color(ink,strength),2)
		p.diamond(Vector2(x+full,a.y+1),4.3,ink)

func _wire(node:Dictionary,master:Rect2,id:int)->PackedVector2Array:
	var start=Vector2(node.plate.end.x,node.plate.get_center().y)
	var elbow=start+Vector2(30,0)
	var path=PackedVector2Array([start,elbow])
	var scale=master.size.x/300.
	var tall=node.plate.end.x<420.
	if tall and node.has("detached") and node.i==1:
		# Enter from the mane, keeping the leader clear of the eye and jaws.
		path.append(Vector2(maxf(elbow.x+20.,node.aim.x-56.*scale),minf(elbow.y+17.*scale,node.aim.y-33.*scale)))
	elif tall and id in [11,15] and node.plate.position.y<300. and Plates.available(id):
		# Enter from above the shell or keel, clear of the eyes.
		path.append(Vector2(maxf(elbow.x+24.,node.aim.x-26.*scale),elbow.y+43.*scale))
	elif not tall and id==12 and node.i==2 and Plates.available(id):
		# Follow the brow horizontally, above the beak.
		path.append(Vector2(maxf(elbow.x+6.,node.aim.x-46.*scale),node.aim.y))
	elif id==13 and node.i==2 and Plates.available(id):
		# The red mask hangs in front of the line to the blue one. Thread
		# the leader beneath both chins so it cannot pass through either eye.
		var red=slots[1].aim
		var below=maxf(red.y+76.*scale,node.aim.y+14.*scale)
		path.append(Vector2(maxf(elbow.x+8.,red.x-59.*scale),below))
		path.append(Vector2(node.aim.x-36.*scale,below))
	var endpoint=node.aim
	if node.has("detached"):
		var radius=12. if node.i==1 else (23. if node.detached>1 else 21.)
		endpoint=endpoint.move_toward(path[-1],radius*scale)
	path.append(endpoint)
	return path

func _along(path:PackedVector2Array,progress:float)->Vector2:
	var span=0.
	for i in range(2,path.size()):span+=path[i-1].distance_to(path[i])
	var rest=span*progress
	for i in range(2,path.size()):
		var segment=path[i-1].distance_to(path[i])
		if rest<=segment:return path[i-1].move_toward(path[i],rest)
		rest-=segment
	return path[-1]

func paint(p,s:Dictionary,master:Rect2):
	if not group and not parts:
		if slots.size()==1:
			slots[0].aim=master.get_center()
			_intent_button(p,slots[0])
			register(p,s)
		return
	if parts:
		_place_parts(p,master)
		_update_focus(p,s)
	var hero=int(s.hero)
	var color=p.ACCENTS[hero].lerp(GOLD,.38)
	var time=float(p.t) if p._motion else 0.0
	for node in slots:
		var n=int(node.i)
		var strength=selected_strength(n)
		var on=strength>0
		if parts and n>0:
			if not node.live and (node.has("detached") or int(s.enemy) in Plates.Wear.SUBJECTS):
				_name_tag(p,s,node)
				continue
			var pos=master.position+master.size*node.mark
			node.aim=pos
			var cut=_wire(node,master,int(s.enemy))
			var elbow=cut[1]
			var c=color if on else Color("#ffe3ae")
			p.draw_polyline(cut,Color(INK,.67 if node.live else .36),4.5,true)
			p.draw_polyline(cut,Color(c,.99 if node.live else .26),2.4 if on else 1.5,true)
			p.diamond(elbow,5.3,Color(c,1 if node.live else .44))
			if node.live:
				var pulse=.5+.5*sin(time*4.3+n)
				if p._motion:p.dot(_along(cut,fposmod(time*.74+.39*n,1)),3.1,c)
				if node.has("detached"):
					# The pearl and inverted scale are painted objects in their
					# own right. The leader touches the rim, leaving the face clear.
					var radius=(13. if n==1 else (24. if node.detached>1 else 22.))*master.size.x/300.
					p.diamond(cut[-1],3.6 if on else 2.7,c)
					if on:
						for j in 3:
							var begin=j*TAU/3.+.5+.11*pulse
							p.draw_arc(pos,radius+3.+pulse,begin,begin+.96,12,Color(INK,.79),4.1,true)
							p.draw_arc(pos,radius+3.+pulse,begin,begin+.96,12,c,2.2,true)
						_marker(p,pos-Vector2(0,radius+22),20,c,strength,hero)
					_name_tag(p,s,node)
					continue
				var r=(18 if on else 12)+pulse*(3.5 if on else 2.5)
				_spark(p,pos,38 if on else 23,c,.78 if on else .47)
				p.draw_arc(pos,r,0,TAU,36,Color(INK,.85),4.9,true)
				p.draw_arc(pos,r,0,TAU,36,c,2.7,true)
				p.diamond(pos,6.2,CREAM)
				if focus==n:
					var tip=pos-Vector2(0,r+19)
					if node.has("face"):
						# The blue wire ends near the chin. Place its arrow above
						# the carved forehead, not directly across the eyes.
						tip=Vector2(node.rect.get_center().x,node.rect.position.y-14.)
					_marker(p,tip,21,c,strength,hero)
			else:
				p.line(pos-Vector2(6,6),pos+Vector2(6,6),Color(INK,.84),3)
				p.line(pos-Vector2(6,-6),pos+Vector2(6,-6),Color(INK,.84),3)
		elif on and node.live:
			var place=node.rect
			var c=Vector2(place.get_center().x,place.position.y-17)
			if parts:
				c=Vector2(master.get_center().x,master.position.y+9)
			else:
				c.y=maxf(node.plate.end.y+15,c.y)
			if focus==n:_marker(p,c,23 if p.portrait else 26,color,strength,hero)
			else:
				p.diamond(c,9,INK)
				p.diamond(c,6,color)
		_name_tag(p,s,node)
		_intent_button(p,node)
	register(p,s)
