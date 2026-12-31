extends RefCounted
## Squad lanes stay put through a lunge. A keeper's mechanisms travel with
## its body, while the associated name plates remain stationary.
const GOLD=Color("#ffdc8c")
const HOT=Color("#ff966a")
const SEA=Color("#95eee0")
const CREAM=Color("#fff0d9")
const NIGHT=Color("#091522")
const INK=Color("#241b25")
const Hud=preload("res://scripts/sea_hud.gd")
const Plates=preload("res://scripts/boss_plates.gd")
const Foes=preload("res://scripts/foes.gd")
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
var link_area=Rect2()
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
	if id==112:scale=[447,.976,0]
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
	# Put both names on the battle rail. The body remains unobstructed.
	# Slots follow the same order as keyboard cycling and never swap on a turn.
	if loose:markers[1]+=Plates.pearl_offset(p.t,p._motion)/300.
	var masks=int(s.enemy)==13 and Plates.available(13,phase)
	for i in range(1,items.size()):
		var data=items[i]
		var alive=bool(data.get("alive",int(data.get("hp",1))>0))
		var point=master.position+master.size*markers[i-1]
		var label=Rect2(620.+(i-1)*220.,88.,204.,53.)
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
	link_area=Rect2()
	locked=-1
	hover=-1
	focus=-1
	var items=s.get("targets",[])
	if s.get("life_bar",{}).get("down",false):items=[]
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
	for node in slots:
		if node.live and (node.i==0 or group):
			node.order_word=order_word(node.record,s.get("pattern","") if node.i==0 else "")
			if node.i==0 and not s.get("threat",{}).is_empty():
				node.record.threat=s.threat
	locked=clampi(int(s.get("target",0)),0,slots.size()-1)
	if not slots[locked].live:
		for node in slots:
			if node.live:
				locked=node.i
				break
	_update_focus(p,s)

func _update_focus(p,s:Dictionary):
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
	var occupied=preload("res://scripts/condition_icons.gd").enemy_space(p,s)
	for node in slots:
		if not node.live:continue
		if occupied.has_area() and node.i==0:
			var pieces=[]
			for r in node.hits:pieces.append_array(_without(r,occupied))
			node.hits=pieces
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

# The name and the unmitigated attack share a seal. The values here come
# from the same order as the tooltip, never the projected loss of life.
static func strike_number(unit:Dictionary)->String:
	var count=int(unit.get("hits",0))
	var damage=int(unit.get("per_hit",0))
	if count<=0 or damage<=0 or not unit.get("alive",true):return ""
	return str(damage)+("×%d"%count if count>1 else "")

static func order_word(unit:Dictionary,_pattern:String)->String:
	var order=str(unit.get("intent",""))
	if unit.has("crossfire") and unit.per_hit==0:return "挡下"
	if unit.has("backstitch"):
		if unit.backstitch.snapped:return "自伤"
		return "治疗" if unit.restored>0 else "满血"
	if order=="倒地":return "倒地"
	if "打断" in order or "失效" in order or "线断" in order:return "打断"
	if "待续线" in order:return "待命"
	if unit.get("heal",0)>0:return "治疗" if unit.get("recipient",-1)>=0 else "待命"
	if unit.get("hits",0)>0 and unit.get("per_hit",0)>0:
		return "连击" if unit.hits>1 else "攻击"
	if order.begins_with("援盾"):return "护盾"
	if order.begins_with("励+"):return "强化"
	return "护盾" if _guarding(unit) else "蓄势"

static func _guarding(target:Dictionary)->bool:
	var order=str(target.get("intent",""))
	return target.get("attack_kind","")=="parry" or "盾" in order or "甲" in order or "守" in order or "防" in order

func _kind(target:Dictionary)->int:
	var order=str(target.get("intent",""))
	if target.has("crossfire") and target.per_hit==0:return 1
	if target.has("backstitch"):return 0 if target.backstitch.snapped else 3
	if order=="倒地":return 4
	if "打断" in order or "失效" in order or "线断" in order:return 4
	if "待续线" in order:return 2
	if int(target.get("heal",0))>0 and target.get("recipient",-1)>=0:return 3
	if int(target.get("hits",0))>0 and int(target.get("per_hit",0))>0:
		return 5 if int(target.get("hits",0))>1 else 0
	if _guarding(target):return 1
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
			# A lacquer vent for the number. The blade forms a fine divider.
			source+='<path d="M18 26L28 17H84L94 26V58H18Z" fill="#681a21" opacity=".85"/><path d="M24 62L75 59 92 61 75 64 24 64ZM16 62L29 61 29 65Z" fill="#ffdf8e"/><path d="M34 57V68" stroke="#ffd477" stroke-width="3"/>'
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
	# 招式与数字、悬停说明始终来自同一份快照。前一次攻击的数字由跳字负责。
	var unit=node.record
	var word=node.order_word
	var tex=_intent_mark(_kind(unit))
	if tex:p.draw_texture_rect(tex,art,false,Color(1.26,1.23,1.14) if hot else Color.WHITE)
	if _kind(unit) in [0,5] or unit.get("restored",0)>0:
		# A woven pennant for announced strikes. Its inner field stays plain behind the damage.
		var top=art.position
		var edge=art.size
		var bind=PackedVector2Array([Vector2(.14,.23),Vector2(.255,.124),Vector2(.74,.124),Vector2(.866,.23),Vector2(.852,.73),Vector2(.5,.888),Vector2(.148,.73)])
		Hud.Case._face(p,art,1 if unit.get("restored",0)>0 else 0,bind,Color(.96,.86,.81,.66),Rect2(.31,.12,.39,.72))
		p.line(top+edge*Vector2(.17,.515),top+edge*Vector2(.83,.515),Color(GOLD,.72),1.5)
	var number=strike_number(unit)
	if word=="自伤" and unit.has("backstitch"):number=str(unit.backstitch.power)
	elif unit.get("restored",0)>0:number="+%d"%unit.restored
	elif number=="" and unit.get("cover",0)>0:number=str(unit.cover)
	if not number.is_empty():
		var stripe=Rect2(art.position+art.size*Vector2(.13,.11),art.size*Vector2(.74,.395))
		p.txt(stripe,number,size*.355,Color("fff3d5"),1,true)
	var name=Rect2(art.position+art.size*Vector2(.12,.523),art.size*Vector2(.76,.32))
	p.txt(name,word,size*.30,CREAM,1,true)
	var danger=unit.get("threat",{})
	# 附效解除时只在名称旁标注。绿勾压在攻击牌上会让人误以为整招已停。
	if not danger.is_empty() and not danger.answered:_warning(p,art)

func _warning(p,art:Rect2):
	var r=clampf(art.size.x*.163,7.,12.)
	var c=art.position+art.size*Vector2(.932,.116)
	p.dot(c+Vector2(.7,1.8),r+1.4,Color("110e1ab7"))
	p.dot(c,r+.85,Color("ffcb7c"))
	p.dot(c,r-.9,Color("751d14"))
	var k=r*.62
	var link=maxf(1.65,r*.21)
	p.line(c-Vector2(0,k*.93),c+Vector2(0,k*.25),CREAM,link)
	p.dot(c+Vector2(0,k*.83),link*.63,CREAM)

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
	Hud.nameplate(p,Rect2(a+Vector2(1.,1.),Vector2(right-a.x-1.,h-1.)),s.hero,true,strength>0,true)
	var title=str(data.get("name",""))
	if group and node.live:
		var tag=data.get("move_name","")
		if not data.get("threat",{}).is_empty():tag=("免" if data.threat.answered else "")+data.threat.label
		if s.get("ink_stop",-1)==node.i:tag="墨先结算"
		if tag!="" and tag!=title:title+=" · "+tag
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
		Hud.health(p,Rect2(stem-Vector2(0,5.),Vector2(full,9.)),s.hero,ratio,true,[],"")
	if strength>0:
		p.line(Vector2(x,a.y+3),Vector2(x+full,a.y+1),Color(ink,strength),2)
		p.diamond(Vector2(x+full,a.y+1),4.3,ink)

func _part_focus(p,node:Dictionary,master:Rect2,ink:Color,strength:float,hero:int):
	# Two short glints, never an opaque bullseye or a leader over the eyes.
	var center=node.aim
	var beat=sin(p.t*3.5) if p._motion else 0.
	var radius=clampf(master.size.x*.069,22.,37.)+beat*1.45
	if node.has("detached"):
		var gap=10. if node.i==1 else Plates.DragonParts.radius(node.detached)+1.
		radius=gap*master.size.x/300.+6.+beat*1.5
	if node.has("face"):
		center=node.rect.get_center()
		radius=maxf(node.rect.size.x,node.rect.size.y)*.51
	_spark(p,center,radius*2.2,ink,.22*strength)
	for j in 2:
		var start=PI*j-.43
		p.draw_arc(center,radius+1.,start,start+.84,14,Color(NIGHT,.61*strength),3.5,true)
		p.draw_arc(center,radius,start,start+.84,14,Color(ink,.96*strength),1.8,true)
	if focus==node.i:
		_marker(p,center-Vector2(0,radius+15.),18,ink,strength,hero)

func _part_name(p,s:Dictionary,node:Dictionary):
	var r=node.plate
	var d=node.record
	var lit=node.live and selected_strength(node.i)>0.
	var ink=p.ACCENTS[int(s.hero)].lerp(GOLD,.52) if lit else Color("ffe3b6")
	if not node.live:ink=Color("b6ada2")
	var paper=Color("16111bef") if lit else Color("101625d8")
	p.box(r,Color(paper,.90 if node.live else .64),Color(ink,.78 if lit else .33),5.,1.2)
	var left=r.position+Vector2(13,1)
	var title=Rect2(left,Vector2(100,44))
	p.txt(title,d.name,23,ink,0,true)
	var label="%d/%d"%[d.hp,d.max_hp] if node.live else "已破"
	p.txt(Rect2(r.end.x-95.,left.y,83.,44.),label,22,CREAM if node.live else ink,2)
	if not node.live:return
	var a=Vector2(r.position.x+10,r.end.y-6)
	var b=Vector2(r.end.x-10,a.y)
	p.line(a,b,Color(ink,.19),1.9)
	p.line(a,a.lerp(b,float(d.hp)/maxi(1,d.max_hp)),ink,2.)
	if lit:p.diamond(Vector2(r.get_center().x,r.end.y+1),4.2,ink)

# A pending hit delays only the painted label. Keep registration, inspection
# and targeting on the resolved slot even if that hit broke a part.
func _caption(node:Dictionary,pending:Dictionary)->Dictionary:
	if not pending.has(node.i):return node
	var result=node.duplicate(false)
	result.record=node.record.duplicate(false)
	var d=result.record
	d.hp=clampi(d.hp-pending[node.i].x,0,d.max_hp)
	d.block=maxi(0,d.get("block",0)-pending[node.i].y)
	result.live=d.hp>0
	return result

# Two live nameplates share one stitch. Its arrow points to the unit hit
# first. It has no hit box, and never borrows the hand's selection colour.
func _pair_link(p,front:Dictionary,rear:Dictionary):
	if not front.live or not rear.live:return
	var order=rear.record
	var shot=order.get("crossfire",{})
	var stitch=order.get("backstitch",{})
	if shot.is_empty() and (stitch.is_empty() or stitch.snapped):return
	if not shot.is_empty() and shot.hp+shot.shield==0:return
	var a=Vector2(rear.plate.position.x+4.,rear.plate.get_center().y)
	var b=Vector2(front.plate.end.x-3.,front.plate.get_center().y)
	if a.x-b.x<104.:return
	var delta=a.direction_to(b)
	var n=delta.orthogonal()
	var tint=GOLD if not shot.is_empty() else SEA
	var low=Color("#47201d") if not shot.is_empty() else Color("#103037")
	var center=(a+b)*.5
	# Reserve space for the detail sheet without turning the stitch into
	# a third clickable target. This matters on smaller landscape displays.
	link_area=Rect2(b,a-b).abs().grow(9.)
	if not shot.is_empty():link_area=link_area.merge(Rect2(center-Vector2(40.,18.),Vector2(80.,36.)))
	var head=b-delta*5.
	p.line(a,head,Color(NIGHT,.85),6.)
	p.line(a,head,low,4.)
	p.line(a,head,tint,1.65)
	p.diamond(a,5.,low)
	p.diamond(a,3.,tint)
	if p._motion:
		var at=a.lerp(head,fposmod(float(p.t)*.81,1.))
		p.diamond(at,3.7,tint)
	for j in 2:
		var tip=head-delta*(4.+10.*j)
		for signum in [-1.,1.]:
			var tail=tip-delta*7.+n*signum*5.
			p.line(tip,tail,NIGHT,5.)
			p.line(tip,tail,tint,2.)
	if shot.is_empty():
		# The twin silk stitches arrive at the healer's patient.
		for signum in [-1.,1.]:
			var last=a
			for k in range(1,25):
				var u=k/24.
				var at=a.lerp(head-delta*20.,u)+n*signum*5.*sin(TAU*1.5*u)
				p.line(last,at,low,3.)
				p.line(last,at,Color(SEA,.89),1.4)
				last=at
		return
	var label="挡%d"%(shot.hp+shot.shield)
	var half=32.
	var dark=Color("#231a23")
	var points=PackedVector2Array([Vector2(-half-7.,0.),Vector2(-half+2.,-15.),Vector2(half-3.,-15.),
		Vector2(half+3.,0.),Vector2(half-3.,15.),Vector2(-half+2.,15.)])
	var face=PackedVector2Array()
	for pt in points:face.append(center+pt)
	p.poly(face,dark)
	face.append(face[0])
	p.draw_polyline(face,Color(GOLD,.8),1.55,true)
	p.txt(Rect2(center-Vector2(half,15.),Vector2(half*2.,30.)),label,20.,tint,1,true)

func paint(p,s:Dictionary,master:Rect2,pending:Dictionary={},prior:Dictionary={}):
	if s.get("bowed",false):
		var main=slots[0]
		main.record={"intent":"倒地","hits":0,"per_hit":0,"alive":true}
		main.order_word="倒地"
		_intent_button(p,main)
		if main.intent_rect.has_area():p.hit(main.intent_rect,"intent",0)
		return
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
	var display=slots
	if group and (slots.size()==2 or not prior.is_empty()):
		display=[]
		var was=prior.get("targets",[])
		for slot in slots:
			var shown=_caption(slot,pending)
			if was.size()==slots.size() and was[slot.i].get("id",-1)==slot.record.id:
				# Keep the old orders while the shot crosses the stage. Use
				# live gauges underneath so wounds still land on contact.
				shown=shown.duplicate()
				var unit=was[slot.i].duplicate()
				unit.hp=shown.record.hp
				unit.block=shown.record.block
				shown.record=unit
				shown.order_word=order_word(unit,"")
			display.append(shown)
		if display.size()==2:_pair_link(p,display[0],display[1])
	for node in display:
		var n=int(node.i)
		var strength=selected_strength(n)
		var on=strength>0
		if parts and n>0:
			node.aim=master.position+master.size*node.mark
			if node.live and on:_part_focus(p,node,master,color,strength,hero)
			_part_name(p,s,_caption(node,pending))
			continue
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
		_name_tag(p,s,node if group and (slots.size()==2 or not prior.is_empty()) else _caption(node,pending))
		_intent_button(p,node)
	register(p,s)
