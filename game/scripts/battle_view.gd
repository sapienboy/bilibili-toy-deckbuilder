extends RefCounted
## Battle stage, mail-stamp tray and visual feedback. No combat state is mutated.
const Case = preload("res://scripts/guild_skin.gd")

const NIGHT = Color("#09152a")
const DEEP = Color("#051022")
const SLATE = Color("#152f47")
const PARCHMENT = Color("#fff1d2")
const SAND = Color("#f8c77b")
const SOFT = Color("#c6d7e6")
const SILVER = Color("#98b2cb")
const FIRE = Color("#ff9779")
const JADE = Color("#83ead0")
const RIM = Color("#547080")
const SUITS = ["刃","潮","星"]
const SIGNS = [Color("#ff9a7c"),Color("#82ebd7"),Color("#d3b0ff")]
const STAMP_INKS = [Color("#902f2e"),Color("#14635f"),Color("#55377c")]
const GUILDS = [Color("#ff9571"),Color("#80ddd2"),Color("#cfafff"),Color("#ffc263")]
const AURAS = [Color("#68ebd0"),Color("#ffd06e"),Color("#edacff"),Color("#ffc766"),Color("#8feaff"),Color("#ffa272")]
const SEPIA = Color("#3b201c")
const COAL = Color("#241b23")
const COPPER = Color("#e7ae67")
const VARMINE = Color("#ac3425")
const INSTRUMENTS = """
<defs>
<linearGradient id="brass" x2="0" y2="1">
 <stop stop-color="#ffefb7"/><stop offset=".18" stop-color="#b56e39"/><stop offset=".40" stop-color="#ffd68b"/><stop offset=".65" stop-color="#a65b2d"/><stop offset=".88" stop-color="#ffdb8e"/><stop offset="1" stop-color="#89502e"/>
</linearGradient>
<linearGradient id="parchment" x2=".1" y2="1">
 <stop stop-color="#cf9455"/><stop offset=".16" stop-color="#f5dda9"/><stop offset=".52" stop-color="#ffedbf"/><stop offset=".84" stop-color="#ecd09c"/><stop offset="1" stop-color="#b4773d"/>
</linearGradient>
<linearGradient id="inked" x2="0" y2="1">
 <stop stop-color="#39303a"/><stop offset=".42" stop-color="#1d202c"/><stop offset=".64" stop-color="#141826"/><stop offset="1" stop-color="#172336"/>
</linearGradient>
<linearGradient id="vermilion" x1="0" y1="0" x2=".35" y2="1">
 <stop stop-color="#f17d3f"/><stop offset=".25" stop-color="#cb4126"/><stop offset=".68" stop-color="#902623"/><stop offset="1" stop-color="#541e22"/>
</linearGradient>
<linearGradient id="amber" x2="0" y2="1">
 <stop stop-color="#ffd07d"/><stop offset=".21" stop-color="#ffdfa2"/><stop offset=".77" stop-color="#e7a65f"/><stop offset="1" stop-color="#99502c"/>
</linearGradient>
<linearGradient id="wood" x2=".12" y2="1">
 <stop stop-color="#2a1a1d"/><stop offset=".14" stop-color="#3b2524"/><stop offset=".61" stop-color="#211921"/><stop offset="1" stop-color="#110f19"/>
</linearGradient>
<radialGradient id="shine"><stop stop-color="#ffe4a4" stop-opacity=".45"/><stop offset="1" stop-color="#d5984d" stop-opacity="0"/></radialGradient>
<radialGradient id="dial"><stop stop-color="#21737b"/><stop offset=".67" stop-color="#0c414d"/><stop offset="1" stop-color="#0e2131"/></radialGradient>
</defs>
"""
const CHAPTERS = ["第一章", "第二章", "第三章"]
const REGIONS = ["回信港", "折帆集", "倒悬戏台", "无昼钟庭", "鲸骨星海", "归墟龙门"]

var _events = []
var _fx = preload("res://scripts/battle_fx.gd").new()
var _curtain = preload("res://scripts/stagecraft.gd").new()
var _cast = preload("res://scripts/actor_light.gd").new()
var _actor_pose = {}
var _aim = preload("res://scripts/targeting.gd").new()
var _cached_index = -1
var _cached_hand_rect = Rect2()
var _origins = {}
var lift_index=-1
var lift_rect=Rect2()
var _lift_home_y=0.
var _poses = {}
var _hand_time = -100.0
var _chosen_index = -1
var _chosen_mouse = Vector2(-10000,-10000)
var _hand_signature = ""
var _enter_time = -100.0
var _last_fight = -1
var _printed = {}

func _mot(p) -> bool:
	return p.get("_motion") != false

func skip_intro(now:float)->bool:
	return _curtain.skip(now)

func _elite(s:Dictionary)->bool:
	return bool(s.get("elite",false)) or "精英" in str(s.get("foe_status",""))

func _scroll(p, r: Rect2, fill: Color, rim: Color, bevel: float = 10.0) -> void:
	var a = r.position
	var b = r.end
	var corners = PackedVector2Array([
		a + Vector2(bevel, 0), Vector2(b.x - bevel, a.y), Vector2(b.x, a.y + bevel),
		b - Vector2(0, bevel), b - Vector2(bevel, 0), Vector2(a.x + bevel, b.y),
		Vector2(a.x, b.y - bevel), a + Vector2(0, bevel)
	])
	p.poly(corners, fill)
	if rim.a > 0:
		corners.append(corners[0])
		p.draw_polyline(corners, rim, 1.6, true)

func _star(p, center: Vector2, size: float, col: Color) -> void:
	if size<1.0:return
	var a = size * 0.19
	p.poly(PackedVector2Array([
		center - Vector2(0, size), center + Vector2(a, -a), center + Vector2(size * 0.78, 0),
		center + Vector2(a, a), center + Vector2(0, size), center + Vector2(-a, a),
		center + Vector2(-size * 0.78, 0), center - Vector2(a, a)
	]), col)



func _hud_button(p, r: Rect2, title: String, action: String) -> void:
	var over = p.hover(r)
	if over:
		p.box(r.grow(-3), Color(SAND, 0.12), Color(SAND, 0.33), 8, 1)
	p.txt(r, title, 30 if p.portrait else 24, SAND if over else PARCHMENT)
	p.hit(r, action)

func _header(p, s: Dictionary, map_id: int, boss: bool) -> void:
	var tall = p.portrait
	var bar = 92.0 if tall else 68.0
	var wing=preload("res://scripts/foundation.gd").gutter(p)
	var base = Rect2(-wing, 0, p.w+wing*2., bar)
	var hero=int(s.get("hero",p.v.d.hero))
	var case_ink=Color(Case.PALETTE[hero][1])
	p.shade(base.grow_individual(0,0,0,45),Color(case_ink,.99),Color(case_ink,0))
	p.shade(base,Color(DEEP,.78),Color(DEEP,.15))
	p.line(Vector2(18,bar-3), Vector2(p.w-18,bar-3), Color(SAND,0.28),1.4)
	p.diamond(Vector2(17,bar-3),3.5,SAND)
	p.diamond(Vector2(p.w-17,bar-3),3.5,SAND)
	var region = REGIONS[map_id] if map_id >= 0 and map_id < REGIONS.size() else "鲸落邮局"
	var chapter = CHAPTERS[clampi(int(p.v.d.get("chapter", 1)) - 1, 0, 2)]
	var menu_w = 104.0 if tall else 98.0
	var right = p.w - menu_w * 4.0 - (14.0 if tall else 28.0)
	var labels = ["牌组", "玩法", "有声" if p.muted else "静音", "暂停"]
	var actions = ["deck","help","sound","pause"]
	for i in 4:
		var r = Rect2(right + i * menu_w, 0, menu_w, bar)
		if i > 0:
			p.line(r.position + Vector2(0,bar*0.33),r.position+Vector2(0,bar*0.67),Color(RIM,0.6),1)
		if i==0 and tall:
			var counts = "抽%d 弃%d"%[s.draw,s.discard]
			p.txt(Rect2(r.position.x,5,r.size.x,45),labels[i],30,SAND if p.hover(r) else PARCHMENT)
			p.txt(Rect2(r.position.x+3,49,r.size.x-6,33),counts,21,SOFT)
			p.hit(r,"deck")
		else:
			_hud_button(p, r, labels[i], actions[i])
	var turn_label = "第 %d 回合" % s.turn
	var quest = p.v.d.get("contract",{})
	var delivery = p.v.d.get("delivery",{})
	var is_route = quest.is_empty() and not delivery.is_empty()
	if is_route: quest=delivery
	var has_quest = not quest.is_empty() and quest.has("field") and quest.has("goal")
	var badge = "契约" if is_route else "委托"
	var progress = ""
	var tint = SAND
	if has_quest:
		var required = int(quest.goal)
		var count = int(not str(s.get("sent","")).is_empty()) if quest.field=="sent" else mini(required,int(s.get(quest.field,0)))
		var objective = str(quest.get("objective",quest.get("title","")))
		progress = "%s   %d/%d" % [objective,count,required]
		if count>=required: tint = JADE
		if is_route:
			var check_at=int(p.v.d.get("crossing_at",5))
			if int(p.v.d.get("floor",0))!=check_at:
				badge = "第%d站"%(check_at+1)
				progress = objective
				tint = SOFT
			elif quest.field=="turn":
				progress = "%s   %d/%d"%[objective,s.turn,required]
				tint = FIRE if s.turn>required else SAND
	var left=p.relics.paint(p,bar,has_quest)
	if tall:
		var width=right-left-6
		if has_quest:
			var tag=badge.length()*22+6
			p.txt(Rect2(left,3,width-tag,42),region+" · "+turn_label,27,PARCHMENT,0,true)
			p.txt(Rect2(right-6-tag,3,tag,42),badge,22,tint,2,true)
			p.txt(Rect2(left,45,width,41),progress.replace("   "," "),26,tint,0,true)
		else:
			p.txt(Rect2(left,3,width,39),chapter+" · "+region,25,PARCHMENT,1)
			p.txt(Rect2(left,39,width,47),turn_label,33,SAND,1,true)
	else:
		var middle = p.w * 0.5
		var width=middle-170-left
		if has_quest:
			if p.get("pocket")==true and not is_route:
				# The goal and the counter have separate columns on a phone.
				# Drop only a repeated quantity or unit, never the condition.
				var goal=int(quest.goal)
				var counter="%d/%d"%[mini(goal,int(s.get(quest.field,0))),goal]
				var task=str(quest.objective).trim_suffix("%d次"%goal).trim_suffix("满%d轮"%goal)
				p.txt(Rect2(left,0,width-61,32),chapter+" · "+region,25,PARCHMENT,0)
				p.txt(Rect2(left+width-61,0,61,32),counter,26,tint,2,true)
				p.txt(Rect2(left,31,width,33),task,25,tint,0,true)
			else:
				p.txt(Rect2(left,0,width,33),chapter+"  ·  "+region,23,PARCHMENT,0)
				p.txt(Rect2(left,31,width,32),badge+" · "+progress,21,tint,0,true)
		else:
			Case.print_plate(p,"mark",hero,Rect2(left,5,57,57))
			p.txt(Rect2(left+65,0,width-65,bar),chapter+"  ·  "+region,25,PARCHMENT,0)
		_fixture(p,"turn",Rect2(middle-167,-2,334,69))
		p.txt(Rect2(middle-101,0,202,52),turn_label,30,SAND if boss else PARCHMENT,1,true)

func _shield(p, at: Vector2, size: float) -> void:
	var poly = PackedVector2Array()
	for dir in [Vector2(0, -1),Vector2(0.90, -0.63),Vector2(0.77, 0.37),Vector2(0, 1.0),Vector2(-0.77, 0.37),Vector2(-0.90,-0.63)]:
		poly.append(at + dir * size)
	p.poly(poly, JADE)
	for i in poly.size():
		poly[i] = at + (poly[i]-at)*0.70
	p.poly(poly, Color("#154257"))
	p.line(at - Vector2(0,size*0.59),at + Vector2(0,size*0.59),JADE,1.6)

func _tide_mark(p,center:Vector2,r:float,hero:int,full:bool,pulse:float):
	var color=GUILDS[hero]
	var tint=color.lerp(PARCHMENT,pulse*.55) if full else Color("#564c50")
	var edge=Color("#ffe5a0") if full else Color("#a08971")
	if pulse>0:p.dot(center,r*(1.0+pulse*.52),Color(color,.22*pulse))
	match hero:
		0:
			var shape=PackedVector2Array([center+Vector2(-1.08,.83)*r,center+Vector2(-.56,-.39)*r,center+Vector2(1.08,-.89)*r,center+Vector2(.68,.30)*r])
			p.poly(shape,tint)
			shape.append(shape[0])
			p.draw_polyline(shape,edge,1.4,true)
			p.line(center+Vector2(-1,.77)*r,center+Vector2(.61,-.44)*r,DEEP,1.8)
		1:
			_scroll(p,Rect2(center-Vector2(1.03,.83)*r,Vector2(2.06,1.66)*r),tint,edge,3.5)
			p.line(center-Vector2(r*.79,0),center+Vector2(r*.79,0),DEEP,1.8)
			p.dot(center,2.6,DEEP)
		2:
			var leaf=PackedVector2Array([center-Vector2(0,r*1.19),center+Vector2(.84,0)*r,center+Vector2(.49,.69)*r,center+Vector2(0,.99)*r,center+Vector2(-.49,.69)*r,center+Vector2(-.84,0)*r])
			p.poly(leaf,tint)
			leaf.append(leaf[0])
			p.draw_polyline(leaf,edge,1.45,true)
			p.diamond(center,r*.32,DEEP)
		3:
			p.dot(center,r,tint)
			p.draw_arc(center,r,0,TAU,21,edge,1.5,true)
			p.draw_rect(Rect2(center-Vector2.ONE*r*.34,Vector2.ONE*r*.68),DEEP)

func _tide(p,s:Dictionary,panel:Rect2,hero:int,status:String):
	var tall=p.portrait
	var r=Rect2(panel.position.x+9,panel.end.y-4,panel.size.x-18,47 if tall else 41)
	var shade=Color(Case.PALETTE[hero][0])
	var rim=GUILDS[hero]
	var split=not status.is_empty()
	var count=int(s.get("tide",0))
	var capacity=maxi(1,int(s.get("tide_max",3)))
	var pulse=0.0
	var burst=false
	if _mot(p):
		for i in range(_events.size()-1,-1,-1):
			var e=_events[i]
			if not (e.surge or e.filling):continue
			var age=p.t-e.time
			if age>=.86:break
			pulse=sin(clampf(age/.86,0,1)*PI)
			burst=e.surge and age<.55
			break
	if burst:count=capacity
	_scroll(p,r,Color(shade.lerp(DEEP,.44),.956),Color(rim,.97 if p.hover(r) or burst else .62),10)
	var x=r.position.x+12
	var width=108.0 if split else 199.0
	var title=str(s.get("tide_name","潮汐"))
	p.txt(Rect2(x,r.position.y,width,r.size.y),title if split else "潮汐  ·  "+title,23 if tall else 20,rim,0,true)
	var step=29 if split else 41
	var x0=x+width+12.0
	var center=r.get_center().y
	for j in capacity:
		var at=Vector2(x0+step*j,center)
		_tide_mark(p,at,11.4 if tall else 10.1,hero,j<count,pulse if burst or j==count-1 else 0.0)
	var end=x0+step*(capacity-1)+21
	if not split:
		p.txt(Rect2(end,r.position.y,r.end.x-end-18,r.size.y),"%d / %d"%[count,capacity],23 if tall else 21,PARCHMENT,2,true)
	else:
		p.line(Vector2(end,center-10),Vector2(end,center+10),Color(COPPER,.68),1.35)
		var detail=Rect2(end+9,r.position.y+3,r.end.x-end-17,r.size.y-6)
		if status.length()>=12:p.wrap(detail,status,20 if tall else 18,SAND,1)
		else:p.txt(detail,status,22 if tall else 20,SAND)
	p.hit(r.grow_individual(0,-5,0,0),"buffs")

func _vitals(p, s: Dictionary, r: Rect2, hero: int, enemy: bool, boss: bool) -> void:
	var tall = p.portrait
	var health = int(s.foe_hp if enemy else s.hp)
	var cap = maxi(1,int(s.foe_max if enemy else s.max_hp))
	var ratio = clampf(float(health)/cap,0,1)
	var shield = int(s.foe_block if enemy else s.block)
	var color = FIRE if enemy else GUILDS[hero]
	var name = str(p.book.enemy(int(s.enemy)).name if enemy else p.book.hero(hero).name)
	var aux = str(s.resource) if not enemy else ("精英" if "精英" in str(s.foe_status) else "")
	var status = str(s.foe_status if enemy else s.status).replace("精英","").strip_edges()
	if enemy:status=status.get_slice("再出",0).strip_edges()
	if boss and enemy:
		aux = "首领 · "+("觉醒" if int(s.phase)>=2 else "初相")
		if s.get("phase_warning",false):aux="下轮觉醒"
	var height = 107.0 if tall else 94.0
	if boss:height=79.0
	var panel = Rect2(r.position,Vector2(r.size.x,height))
	var tint=Color("#fff4ce") if p.hover(panel) else Color.WHITE
	if enemy:_fixture(p,"gauge",panel,1,tint)
	else:Case.print_plate(p,"gauge",hero,panel,0,tint)
	# The first 78 px of the enemy frame belong to its intent seal.
	p.hit(panel.grow_individual(-78 if enemy else 0,-5,0,0),"buffs")
	if enemy and not _aim.slots.is_empty():
		_aim.slots[0].intent_rect=Rect2(panel.position+Vector2(1.0,4.0),Vector2(76.0,height-7))
	var crest_width = 82.0 if tall else 78.0
	var crest = Rect2(r.end.x-crest_width if enemy else r.position.x,r.position.y+6,crest_width,height-13)
	_fixture(p,"heart",crest,0,Color.WHITE if shield>0 else Color("#c4c0b9"))
	p.txt(crest.grow_individual(-10,-4,-10,-4),str(shield),29 if tall else 27,JADE if shield>0 else SOFT,1,true)
	var left = r.position.x+crest_width+9 if not enemy else r.position.x+78
	var right = r.end.x-96 if not enemy else r.end.x-crest_width-9
	var top_h = height*.43
	var y = panel.position.y+5
	var content_width = right-left
	var title_width = minf(name.length()*32.5+8,content_width*.54)
	p.txt(Rect2(left,y,title_width,top_h),name,30 if tall else 27,PARCHMENT,0,true)
	p.txt(Rect2(left+title_width,y,content_width-title_width,top_h),aux,24,color,2,true)
	var hp_text="%d / %d"%[health,cap]
	var hp_w = clampf(hp_text.length()*16.2,112,155) if p.get("pocket")==true else clampf(hp_text.length()*14.5,92,126)
	var bar_x = left if enemy else left+hp_w+3
	var gauge = Rect2(bar_x,panel.position.y+height*.515,content_width-hp_w-3,height*.22)
	p.box(gauge,COAL,Color.TRANSPARENT,0)
	var dark = Color("#802e2a") if enemy else (Color("#9c3f20") if ratio<.30 else Color("#146163"))
	var bright = Color("#e56c58") if enemy else (Color("#ff9959") if ratio<.30 else Color("#58ccb8"))
	if ratio>0:
		p.shade(Rect2(gauge.position,Vector2(gauge.size.x*ratio,gauge.size.y)),bright,dark)
	for j in range(1,10):
		var tick_x = gauge.position.x + gauge.size.x*j/10
		var ticks = Color(PARCHMENT,.68) if j==5 else Color(PARCHMENT,.40)
		var extent = 9.0 if j==5 and boss and enemy else 4.0
		p.line(Vector2(tick_x,gauge.position.y),Vector2(tick_x,gauge.position.y+extent),ticks,1.5)
	p.line(gauge.position,Vector2(gauge.end.x,gauge.position.y),Color(PARCHMENT,.8),1)
	var badge = Rect2(right-hp_w if enemy else left,gauge.position.y-5.0,hp_w,gauge.size.y+10)
	_scroll(p,badge,Color("#181523ee"),Color("#9e7851"),8)
	p.txt(badge.grow_individual(-6,0,-6,0),hp_text,23 if tall else 21,PARCHMENT,1,true)
	if not enemy and s.has("tide"):
		_tide(p,s,panel,hero,status)
	elif status!="":
		var width=clampf(status.length()*21+42,112,r.size.x*.73)
		var anchor_x = (r.end.x-width-10) if enemy else r.position.x+10
		var active = Rect2(anchor_x,panel.end.y-5,width,35 if tall else 31)
		if boss and enemy and not tall:active=Rect2(976,12,194,42)
		_scroll(p,active,Color("#21161beb"),Color("#b3804c"),8)
		p.txt(active.grow_individual(-9,0,-9,0),status,22 if tall else 20,SAND)
		p.hit(active.grow_individual(0,-6,0,0),"buffs")

func _seal(p, center: Vector2, suit: int, radius: float, active: bool = true) -> void:
	var tone = SIGNS[suit] if active else SILVER
	p.dot(center,radius,Color(tone,0.93 if active else 0.44))
	p.dot(center,radius-2,STAMP_INKS[suit] if active else NIGHT)
	p.txt(Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2),SUITS[suit],radius*1.31,PARCHMENT if active else SILVER,1,true)

func _is_boss(p,enemy:int)->bool:
	if p.book.has_method("is_boss"):return p.book.is_boss(enemy)
	return enemy in range(11,17)

func _base(p,s:Dictionary)->int:
	var id=int(s.enemy)
	if s.has("base_enemy"):return int(s.base_enemy)
	if p.book.has_method("chapter_boss") and _is_boss(p,id):return int(p.book.chapter_boss(id))
	return id

func _counter_visible(p,s:Dictionary,boss:bool)->bool:
	if not boss or not s.has("pattern"):return false
	if not s.get("mechanic_progress",{}).is_empty():return true
	var base=_base(p,s)
	if base!=int(s.enemy):return false
	if base==11:return s.pattern=="bell"
	if base==12:return s.pattern=="wind"
	return base in range(13,17)

func _challenge(p, s: Dictionary, r: Rect2) -> void:
	# Each counter mirrors the combat engine, never the wording of a translated hint.
	var center = r.get_center()
	var x = r.position.x
	var y = center.y
	var large = 25 if p.portrait else 21
	var chip = 20.5 if p.portrait else 16.5
	var pitch = chip * 2.24
	var caption = Rect2(x,r.position.y,large*2.4,r.size.y)
	var left = caption.end.x + chip
	var gauge=s.get("mechanic_progress",{})
	if not gauge.is_empty():
		# A full count may still miss a colour condition. Only the engine
		# can tell us when to mark it complete.
		var met=bool(gauge.met)
		var ink=JADE if met else (FIRE if gauge.target==0 or gauge.value>=gauge.target else SAND)
		var amount=str(gauge.value)
		if int(gauge.target)>0:amount+="/"+str(gauge.target)
		var origin=Vector2(x+15,y)
		p.draw_arc(origin,11,0,TAU,22,ink,2.0,true)
		if met:
			p.draw_polyline(PackedVector2Array([origin+Vector2(-6,0),origin+Vector2(-2,5),origin+Vector2(6,-5)]),ink,2.5,true)
		else:
			p.diamond(origin,5,ink)
		p.txt(Rect2(x+34,r.position.y,r.size.x-111,r.size.y),gauge.label,large,ink,0,true)
		p.txt(Rect2(r.end.x-73,r.position.y,69,r.size.y),amount,large+1,ink,2,true)
		return
	match _base(p,s):
		11:
			var broken = int(s.foe_block)<=0 or s.get("hammer_broken",false)
			_shield(p,center-Vector2(58,0),chip*.9)
			var state="钟槌已破" if s.get("hammer_broken",false) else ("钟甲已破" if broken else "钟甲 %d"%s.foe_block)
			p.txt(r.grow_individual(-51,0,0,0),state,large,JADE if broken else SAND,1,true)
		12:
			var mark_goal=int(s.get("wind_goal",s.phase+1))
			p.txt(caption,"需%d色"%mark_goal,large,JADE if s.marks.size()>=mark_goal else SAND)
			for i in 3:
				_seal(p,Vector2(left+i*pitch,y),i,chip,s.marks.has(i))
		13:
			if s.order.is_empty():
				p.txt(r,"傀儡线已断",large,JADE,1,true)
			else:
				p.txt(caption,"依次",large,SAND)
				_seal(p,Vector2(left,y),int(s.order[0]),chip)
				if s.order.size()>1:
					var tip = Vector2(left+pitch*1.22,y)
					p.line(tip-Vector2(chip*1.24,0),tip,SOFT,2)
					p.line(tip-Vector2(7,6),tip,SOFT,2)
					p.line(tip-Vector2(7,-6),tip,SOFT,2)
					_seal(p,Vector2(left+pitch*1.88,y),int(s.order[1]),chip)
		14:
			var result = JADE if s.get("dial_ok",s.played==s.ticks) else (FIRE if s.played>s.ticks else SAND)
			var copy = "出牌 %d/%d"%[s.played,s.ticks]
			p.txt(Rect2(x,r.position.y,r.size.x*0.54,r.size.y),copy,large,result,0,true)
			for i in s.ticks:
				var a = Vector2(r.end.x-12.0-(int(s.ticks)-i-1)*20.0,y)
				p.diamond(a,9,result)
				if i>=s.played: p.diamond(a,6,NIGHT)
		15:
			p.txt(caption,"胃中",large,SAND)
			for i in 5:
				var at = Vector2(left+(chip+6)*i,y)
				var c = SAND if i<int(s.stars) else SILVER
				_star(p,at,chip*.88,c)
				if i>=s.stars: _star(p,at,chip*.60,NIGHT)
		16:
			p.txt(caption,"逆鳞",large,FIRE,1,true)
			_seal(p,Vector2(left+3,y),int(s.ban),chip)
			p.txt(Rect2(left+chip+15,r.position.y,r.end.x-left-chip-15,r.size.y),"× %d"%s.scales,large,FIRE if s.scales>0 else SOFT,0,true)





func _character_positions(p, tray_top: float, boss: bool, elite:bool=false, s:Dictionary={}) -> Array:
	var tall=p.portrait
	var foot=673.0 if tall else 554.0
	var hero=int(s.get("hero",p.v.d.hero))
	var foe=int(s.get("enemy",11 if boss else (30 if elite else 0)))
	var many=s.get("targets",[]).size()
	var team=many>1 and not boss
	# Identical scale for the humans, with the child-sized cat courier standing
	# lower. Foot locations are measured on the original square stamp proofs.
	var actor=[295.0,314.0,286.0,231.0][hero]
	var x=399.0 if not team else 298.0
	if tall:
		actor*=.93 if not team else (.79 if many==3 else .85)
		x=(154 if many==3 else 173) if team else (174 if boss else 204)
	var boot=_cast.boot_ratio(hero)
	var a=Rect2(x-actor*.5,_cast.hero_floor(tall)-actor*boot,actor,actor)
	var right=(651.0 if tall else 1239.0) if boss else (680.0 if tall else 1193.0)
	var span=420.0 if boss else 340.0
	var enemy=_aim.body(foe,right,foot,span,boss,elite,tall)
	if tall and foe==1 and not team:
		# Keep the paper crane's flight line fixed. The stage and pointer
		# planner both use this rectangle, including the space above its wings.
		var extra=maxf(0.,202.-enemy.size.x)
		var baseline:float=_aim.SCALE[foe][1]
		enemy=enemy.grow_individual(extra*.5,extra*baseline,extra*.5,extra*(1.-baseline))
	return [a,enemy]

func _boss_aura(p, s: Dictionary, at: Vector2, radius: float) -> void:
	var second = int(s.phase)>=2
	var time = float(p.t) if _mot(p) else 0.0
	var phase = time*(0.36 if second else 0.14)
	var base = _base(p,s)
	if base not in range(11,17):return
	var color = AURAS[base-11]
	var stroke = Color(color,0.87 if second else 0.66)
	var light = Color(color,0.44)
	p.dot(at,radius,Color(NIGHT,0.15))
	p.draw_arc(at,radius,0,TAU,80,stroke,2.2,true)
	if second:
		p.draw_arc(at,radius-10,0,TAU,70,Color(FIRE,0.75),2,true)
	match base:
		11: # Sound waves break around the bell armour.
			for i in 3:
				var pos = fposmod(time*0.49+float(i)/3,1)
				var r = radius*(0.90+pos*0.41)
				for j in [0.0,PI]:
					p.draw_arc(at,r,j-0.73,j+0.73,25,Color(color,(1-pos)*0.90),3.5-2.0*pos,true)
		12: # Circling gilt feathers.
			for i in 12:
				var dir = Vector2.from_angle(phase + TAU*i/12)
				var start = at + dir*(radius+1)
				var wind = dir.orthogonal()
				p.poly(PackedVector2Array([start,start+wind*37+dir*14,start+wind*17+dir*2]),stroke)
				p.line(start+wind*6,start+wind*20,light,1.4)
		13: # Two sets of puppet strings hanging from the proscenium.
			for side in [-1,1]:
				for n in 3:
					var a = at + Vector2(side*(radius-4.0-n*16.0),-radius)
					var b = a + Vector2(11*sin(time+n),radius*(0.76+0.35*sin(n*2.3+time)))
					p.line(a,b,light,1.7)
					p.diamond(b,6,stroke)
					p.line(b,b+Vector2(0,14),stroke,1.5)
		14: # A moving tide clock with four main compass bearings.
			for n in 24:
				var dir = Vector2.from_angle(n*TAU/24)
				var a = at+dir*(radius+4.0)
				p.line(a,at+dir*(radius-(17.0 if n%6==0 else 7.0)),stroke,4.0 if n%6==0 else 2.0)
			var hand = Vector2.from_angle(phase*1.4)
			p.line(at,at+hand*radius,stroke,3.2)
			p.diamond(at+hand*radius,8.5,SAND)
		15: # Stars held in the whale's throat join a shifting constellation.
			var prev = Vector2.ZERO
			for n in 9:
				var dir = Vector2.from_angle(phase*.55 + n*TAU/9)
				var point = at+dir*radius*(.94+.12*sin(time+n*1.4))
				if n>0: p.line(prev,point,stroke,1.6)
				_star(p,point,14 if n%3==0 else 8,color)
				prev=point
		16: # Scales spiral around the seal of the forbidden element.
			var seal = SIGNS[int(s.get("ban",0))]
			for i in 12:
				var a = phase+i*TAU/12
				var start = at+Vector2.from_angle(a)*(radius-11)
				var end = at+Vector2.from_angle(a-0.25)*(radius+13)
				var tip = at+Vector2.from_angle(a-0.11)*(radius+1)
				p.poly(PackedVector2Array([start,end,tip]),Color(seal,0.9))
				p.draw_arc(at,radius+4,a-0.12,a+.18,7,stroke,2.0,true)

func _lineup(p,s:Dictionary,hero:Rect2,map_id:int,travel:float):
	# A lane retains its original ground shadow and hit box throughout a lunge.
	# All shadows go down first, so a second rank can never cover the front one.
	for node in _aim.slots:
		if not node.live and (_events.is_empty() or not _fx.falling(_events.back(),p.t-_events.back().time,node.i)):continue
		var actor=_aim.actor_state(s,node)
		var r=node.rect
		r.position.x+=travel
		var beats=[]
		if _mot(p) and not _events.is_empty():
			for i in range(maxi(0,_events.size()-3),_events.size()):
				var cue=_fx.cue_for(_events[i],node.i)
				if not cue.is_empty():beats.append(cue)
		var pose=_cast.placement(p,actor,hero,r,beats,true)
		node.actor=actor
		node.pose=pose
		node.aim=pose.target.body
		_cast.enemy_shadow(p,actor,pose.b,node.ground,map_id)
		_aim.halo(p,s,node,pose.b)
	for node in _aim.slots:
		if not node.has("pose"):continue
		var elite=_elite(s) and node.i==0
		if elite:_curtain.elite(p,node.pose.b,int(s.enemy),true)
		_cast.enemy(p,node.actor,node.pose,map_id,_curtain,false,elite,_aim.selected_strength(node.i))

func _stage(p, s: Dictionary, hero: int, boss: bool, y: float, map_id: int, a: Rect2, b: Rect2) -> void:
	var tall=p.portrait
	var h=y+6
	var scene=Rect2(0,0,p.w,h)
	var private_stage=false
	var hd=p.get("hd")
	if hd!=null:
		hd.impact(p,scene,_events,a,b,_aim.slots)
		hd.paint(p,scene,s,map_id)
	if boss:
		var visible=scene
		if hd!=null and not hd.composited:
			var surround=preload("res://scripts/foundation.gd").gutter(p)
			visible=scene.grow_individual(surround,0,surround,0)
		private_stage=_curtain.backdrop(p,visible,s,map_id,hd!=null and hd.composited)
	elif hd==null:
		var sea="sea"+str(map_id)
		if p._tex(sea)!=null:p.picture(scene,sea)
		else:p.scene_art(scene,map_id)
	var wing=preload("res://scripts/foundation.gd").gutter(p)
	p.shade(Rect2(-wing,36,p.w+wing*2.,h*.34),Color(NIGHT,.36),Color(NIGHT,0.0))
	var falloff=.145 if hd!=null else (.29 if private_stage else .34)
	p.shade(Rect2(-wing,y-h*.37,p.w+wing*2.,h*.37),Color(DEEP,0.0),Color(DEEP,falloff))
	if _mot(p) and not private_stage and hd==null:p.sparks(scene,.72)
	var elapsed=p.t-_enter_time
	var delay=pow(1.0-clampf(elapsed/.41,0,1),3) if _mot(p) else 0.0
	var travel=(21 if tall else 64)*delay
	a.position.x-=travel
	b.position.x+=travel
	var staged=s
	if boss and _curtain.prior_form(p.t):
		staged=s.duplicate()
		staged.phase=1
	var poses=_cast.placement(p,staged,a,b,_events)
	_actor_pose=poses
	a=poses.a
	b=poses.b
	_cast.shadows(p,s,poses,map_id,_aim.group)
	if tall and int(s.enemy)==1 and not _aim.group:
		# Quiet the sunlit building behind the folds without marking a target.
		_cast._glow(p,b.get_center(),b.size.x*.86,NIGHT,.52)
	Case.print_plate(p,"sky",hero,a.grow(10),0,Color(Color.WHITE,.43 if hd!=null else .50))
	if boss:
		_boss_aura(p,s,b.get_center(),b.size.x*.455)
		_curtain.second_crown(p,b,s)
		if _aim.parts:
			for node in _aim.slots:
				if node.i==0:node.aim=poses.target.body
				else:
					node.aim=poses.target.root*(b.position+b.size*node.mark)
					node.mark=(node.aim-b.position)/b.size
			_aim.halo(p,s,_aim.slots[0],b)
	elif _elite(s) and not _aim.group:
		_curtain.elite(p,b,int(s.enemy))
	_cast.hero(p,s,poses,map_id)
	if _aim.group:
		_lineup(p,s,a,map_id,travel)
	else:
		_cast.enemy(p,s,poses,map_id,_curtain,boss,_elite(s),_aim.selected_strength(0))
	if hd!=null:hd.foreground(p,scene,s,map_id)
	if _mot(p):
		for i in range(maxi(0,_events.size()-3),_events.size()):
			var event=_events[i]
			_fx.paint_targeted(p,event,float(p.t)-float(event.time),a.get_center(),b.get_center(),_aim,poses)
	_header(p,s,map_id,boss)
	var badge_w=510.0 if p.get("pocket")==true else 459.0
	var pad=11.0 if tall else 21.0
	var badge_y=95.0 if tall else 65.0
	_vitals(p,s,Rect2(pad,badge_y,badge_w,160),hero,false,boss)
	if not _aim.group:_vitals(p,s,Rect2(p.w-pad-badge_w,badge_y,badge_w,160),hero,true,boss)
	_aim.paint(p,s,b)

func _stamps(p, s: Dictionary, selected: Dictionary, where: Vector2, radius: float) -> void:
	var d=radius*2.50
	var count=s.stamps.size()
	for i in 3:
		var at=where+Vector2(d*i,0)
		if i>0:
			p.line(at-Vector2(d-radius,0),at-Vector2(radius,0),Color(COPPER,.59),2)
		var tentative=count==i and not selected.is_empty()
		p.dot(at,radius+2,Color("#281820"))
		p.draw_arc(at,radius+1,0,TAU,32,Color(COPPER,.73),1.4,true)
		if i<count:
			p.cards.stamp(p,at,radius*1.14,int(s.stamps[i]))
		elif tentative:
			var pending=int(s.get("stance",-1))
			var suit=pending if pending>=0 else int(selected.suit)
			var col=SIGNS[suit]
			p.dot(at,radius*.93,Color(STAMP_INKS[suit],.58))
			for k in 12:
				var angle=float(k)*TAU/12+(float(p.t)*1.2 if _mot(p) else 0.0)
				p.draw_arc(at,radius,angle,angle+PI/10,5,col,2,true)
			p.txt(Rect2(at-Vector2.ONE*radius,Vector2.ONE*radius*2),SUITS[suit],radius*1.06,col,1,true)
		else:
			p.dot(at,radius-4,Color("#1c151a"))
			p.draw_arc(at,radius-5,0,TAU,32,Color(COPPER,.34),1.4,true)
			_star(p,at,radius*.38,Color(COPPER,.70))

## Clockwise energy from twelve o'clock. Reserved segments are still lit
## until the engine accepts the action. An unaffordable card spends nothing.
static func energy_segments(energy:int,capacity:int,cost:int=0)->Array:
	var remaining=maxi(0,energy)
	var total=maxi(remaining,capacity)
	var held=cost if cost>0 and cost<=remaining else 0
	var free=remaining-held
	var top=-PI*.5
	var arcs=[]
	if total==0:return arcs
	# Above 24, gaps would be smaller than one pixel on a phone. Retain
	# the proportions and the exact number without a capacity-sized loop.
	if total>24:
		var first=0
		for last in [free,remaining,total]:
			if last>first:
				arcs.append({"start":top+TAU*float(first)/total,"end":top+TAU*float(last)/total,
					"lit":first<remaining,"preview":first>=free and first<remaining})
				first=last
		return arcs
	var step=TAU/float(total)
	var inset=minf(.131,step*.16)
	for i in total:
		arcs.append({"start":top+i*step+inset,"end":top+(i+1)*step-inset,
			"lit":i<remaining,"preview":i>=free and i<remaining})
	return arcs

func _energy(p,s:Dictionary,at:Vector2,r:float,selected:Dictionary={}) -> void:
	var amount=maxi(0,int(s.energy))
	var capacity=maxi(amount,int(s.get("energy_capacity",amount)))
	var cost=int(selected.get("cost",0)) if str(s.get("outcome","")).is_empty() else 0
	var shade=Color.WHITE if amount>0 else Color("#b9b6be")
	var hero=int(s.get("hero",p.v.d.hero))
	Case.print_plate(p,"dial",hero,Rect2(at-Vector2.ONE*r,Vector2.ONE*r*2),0,shade)
	# The dark channel separates the inlaid glass from the casing, including
	# the coin's fixed ornamental notches. Only the glass conveys charge.
	# Give double digits room at the lower corners without resizing the type.
	var wide=capacity>=10
	var radius=r*(.702 if wide else .63)
	var width=r*(.109 if wide else .145)
	p.draw_arc(at,radius,0,TAU,65,Color("#170f1e"),width+2.1,true)
	var pulse=.5+.5*sin(p.t*4.6) if _mot(p) else .5
	for arc in energy_segments(amount,capacity,cost):
		if arc.end-arc.start<.0001:continue
		var glass=Color("#506073")
		var edge=Color("#91a7bb")
		if arc.preview:
			glass=Color("#fa943a").lerp(Color("#ffd76a"),pulse*.68)
			edge=Color("#fff2be")
		elif arc.lit:
			glass=Color("#5ce0c8")
			edge=Color("#b7fff3")
		var steps=maxi(4,ceili((arc.end-arc.start)*10.)+1)
		p.draw_arc(at,radius,arc.start,arc.end,steps,glass,width,true)
		p.draw_arc(at,radius+width*.29,arc.start,arc.end,steps,edge,width*.25,true)
		if arc.preview and capacity<=12:
			var focus=at+Vector2.from_angle((arc.start+arc.end)*.5)*radius
			p.diamond(focus,width*.54,Color("#fff8d9"))
	var number=Rect2(at-Vector2(r*.589,r),Vector2(r*1.178,r*2))
	if amount>=10:number.position.y-=r*.052
	p.txt(number,str(amount),r*.92,SAND if amount>0 else SILVER,1,true)

func _pile(p, s: Dictionary, r: Rect2) -> void:
	var over = p.hover(r)
	if over:
		p.box(r,Color(SILVER,0.13),Color(RIM,0.35),10,1)
	var font_size = 26 if p.portrait else 23
	var middle = r.get_center().x
	var margin = 7
	p.txt(Rect2(r.position.x+margin,r.position.y,r.size.x*.5-margin*2,r.size.y),"抽 %d" % s.draw,font_size,SOFT)
	p.txt(Rect2(middle+margin,r.position.y,r.size.x*.5-margin*2,r.size.y),"弃 %d" % s.discard,font_size,SOFT)
	p.line(Vector2(middle,r.get_center().y-10),Vector2(middle,r.get_center().y+10),Color(SILVER,0.54),2)
	p.hit(r,"deck")

func _ability(p,s:Dictionary,info:Dictionary,r:Rect2) -> void:
	# A brass-edged railway ticket remains readable and interactive after use.
	var ready = false
	for opt in info.get("options",[]):
		if opt.get("enabled",false):
			ready=true
			break
	var title = str(info.get("title","战技"))
	var summary = str(info.get("summary",s.resource))
	var hero = int(s.get("hero",p.v.d.hero))
	# Do not reprint the active gauge from beside the courier's name.
	# Cargo, dream age and other values not on the gauge are retained.
	var parts=summary.split(" · ")
	if parts.size()==2:
		var repeated=str(s.resource).replace(" ","")
		if hero==3:repeated=repeated.trim_prefix("铃").get_slice("/",0)+"铃"
		if repeated==parts[0]:summary=parts[1]
		elif repeated==parts[1]:summary="本轮已用" if parts[0]=="已用" else parts[0]
	if hero==3 and s.hand.size()>=p.book.HAND_LIMIT and summary.begins_with("零费"):
		summary="手牌已满"
	var over = p.hover(r)
	var lit = over or ready
	var tint = Color.WHITE if lit else Color("#c7c5bb")
	var metal = GUILDS[hero] if lit else Color("#d4c6af")
	Case.print_plate(p,"control",hero,r,4,tint)
	var at = r.position+Vector2(r.size.x*.196,r.size.y*.327)
	if ready:
		var breathing = sin(float(p.t)*3) if _mot(p) else 0
		p.dot(at,14,Color(SAND,.20+.05*breathing))
		_star(p,at,11+1.5*breathing,SAND)
	else:
		p.diamond(at,8,COPPER)
		p.diamond(at,5,COAL)
	var arrow = Vector2(r.end.x-r.size.x*.184,at.y)
	p.line(arrow+Vector2(-4,-5),arrow+Vector2(3,0),SAND,2.7)
	p.line(arrow+Vector2(-4,5),arrow+Vector2(3,0),SAND,2.7)
	var gap=7. if p.get("pocket")==true else 12.
	p.txt(Rect2(at.x+gap,r.position.y+r.size.y*.12,arrow.x-at.x-2*gap+1.,r.size.y*.38),title,27 if p.get("pocket")==true else 25,PARCHMENT,1,true)
	p.txt(Rect2(r.position.x+16,r.get_center().y,r.size.x-32,r.size.y*.345),summary,23 if p.portrait else 21,metal)
	p.hit(r,"ability",-1,str(s.outcome).is_empty())

func _message(s:Dictionary,fight,pick:int,selected:Dictionary)->String:
	# The action rail reports a combo, a resolved move, or useful preview
	# differences. The full rule remains on the card; the enemy owns its intent.
	var text=str(s.log).strip_edges()
	var target=""
	if pick<0 and text.begins_with("瞄准「"):return ""
	if pick>=0:
		if int(selected.cost)>int(s.energy):return ""
		text=str(fight.preview(pick)).strip_edges()
		if text==selected.name or text==selected.text:return ""
		var targets=s.get("targets",[])
		var slot=int(s.get("target",0))
		if slot>=0 and slot<targets.size():target=targets[slot].name
	var visible=PackedStringArray()
	for part in text.split(" · ",false):
		if "预计" in part or "失血" in part or "无伤" in part or "不会受伤" in part:continue
		if pick>=0:
			# The cursor identifies the target. A shield gain under the name
			# of a boss looks like a shield awarded to the boss.
			if part==target:continue
			if part.begins_with("盾+") and str(selected.text).begins_with(part.substr(2)+"盾"):continue
			if part.begins_with("伤") and str(selected.text).begins_with(part.substr(1)+"伤"):continue
		if visible.has(part):continue
		visible.append(part)
	return "  ·  ".join(visible)

func mail_zone(p)->Rect2:
	# The portrait tab has a little more finger room in the gaps between
	# the two levers. Coordinates are in the same canvas space as finger_pos.
	if p.portrait:
		var space=p.w-51.
		return Rect2(23.+space*.39,p.h-124.,space*.29,90.).grow_individual(7.,13.,7.,13.)
	return Rect2(p.w-207.,(637.+p.h)*.5-112.,185.,60.)

func _mail(p, s: Dictionary, pick: int) -> void:
	var zone=mail_zone(p)
	var r=zone.grow_individual(-7.,-13.,-7.,-13.) if p.portrait else zone
	var sent = str(s.get("sent",""))
	var arrived = str(s.get("delivered",""))
	var permitted = bool(s.get("can_mail",false))
	var dragging = permitted and pick>=0 and p.get("lifting")==true
	var over = permitted and (zone.has_point(p.finger_pos) if dragging else p.hover(zone))
	var label = "寄信 · 1能"
	if not sent.is_empty():
		label="已寄 "+str(p.book.card(sent).name)
	elif _is_boss(p,int(s.enemy)) and _base(p,s) in [15,16]:
		label="终站封邮"
	elif dragging and not over:
		label="拖来寄信"
	elif pick<0 and not arrived.is_empty() and not permitted:
		label="收到 "+str(p.book.card(arrived).name)
	if not permitted:
		var paper=Color("dbc5a3") if p.get("pocket")==true else Color(COPPER,.71 if not sent.is_empty() else .59)
		var mid=r.get_center()
		var font=27 if p.get("pocket")==true else 21
		var label_width=minf(p._width(label,font),r.size.x-51.)
		p.icon_mail(mid-Vector2(label_width*.5+7.,0.),25. if p.portrait else 22.,paper)
		p.txt(Rect2(mid.x-label_width*.5+15,mid.y-r.size.y*.5,label_width+1,r.size.y),label,font,paper,1)
		return
	var face = r
	if over: face.position.y-=3
	if dragging:
		var pulse=.82+.12*sin(p.t*4.) if _mot(p) else .85
		var rim=JADE if over else SAND
		_scroll(p,face.grow(3),Color(rim,.25 if over else .08),Color(rim,1. if over else pulse),10.)
	_fixture(p,"letter",face,0,Color(1.06,1.09,1.06) if over else Color.WHITE)
	p.icon_mail(face.position+face.size*Vector2(.194,.49),face.size.x*.114,PARCHMENT)
	var copy = Rect2(face.position+face.size*Vector2(.29,.18),face.size*Vector2(.613,.594))
	p.txt(copy,label,28 if p.portrait else 23,VARMINE if over else SEPIA,1,true)
	p.hit(zone,"mail")

func _tray(p,s:Dictionary,fight,pick:int,selected:Dictionary,top:float,info:Dictionary) -> void:
	var tall=p.portrait
	var hero=int(s.get("hero",p.v.d.hero))
	Case.desk(p,Rect2(0,top,p.w,p.h-top),hero)
	var incoming=p.get("intercepts")
	var ticket=incoming!=null and incoming.badge(p,s,tall,top)
	if tall:
		_energy(p,s,Vector2(63,top+48),37,selected)
		p.txt(Rect2(110,top,82,93),"能量",24,SAND,0)
		if not ticket:p.txt(Rect2(211,top,106,93),"邮戳",25,PARCHMENT)
		_stamps(p,s,selected,Vector2(355,top+48),29)
		_ability(p,s,info,Rect2(p.w-300,top+3,283,89))
	else:
		if not ticket:p.txt(Rect2(22,top+4,70,41),"邮戳",22,PARCHMENT,0,true)
		_stamps(p,s,selected,Vector2(115,top+25),16.8)
		var line="" if incoming!=null and incoming.active() else _message(s,fight,pick,selected)
		if not line.is_empty() and (lift_index<0 or pick>=0):
			var interval=Rect2(244,top+3,p.w-488,37)
			if lift_rect.has_area():
				if lift_rect.get_center().x<p.w*.5:
					interval=interval.grow_individual(interval.position.x-lift_rect.end.x-23.,0,0,0)
				else:interval.size.x=lift_rect.position.x-interval.position.x-23.
			p.txt(interval,line,21,SAND if pick>=0 else Color(PARCHMENT,.88),1)
		_pile(p,s,Rect2(p.w-210,top+4,198,42))

func _lever(p,r:Rect2,label:String,action:String,state:int,enabled:bool) -> void:
	var over=enabled and p.hover(r)
	if not enabled:
		p.box(r.grow(-5),Color("0f101a55"),Color(SOFT,.21),11,1.2)
		p.txt(r,label,27 if p.portrait else 23,Color(PARCHMENT,.62),1)
		return
	var lifted=r
	if over:lifted.position.y-=3
	if not enabled:state=3
	var tint=Color("#9c9b9d") if not enabled else Color.WHITE
	Case.print_plate(p,"control",int(p.v.d.hero),lifted,state,tint)
	var copy=Rect2(lifted.position+Vector2(r.size.x*.205,r.size.y*.135),Vector2(r.size.x*.642,r.size.y*.68))
	var color=PARCHMENT if state==2 or state==0 else (SEPIA if enabled else Color("#c7bbb0"))
	p.txt(copy,label,28 if p.portrait else 25,color,1,enabled)
	p.hit(r,action,-1,enabled)

func _controls(p,s:Dictionary,pick:int,selected:Dictionary,top:float,bottom:float,info:Dictionary)->void:
	var live=str(s.outcome).is_empty()
	var enough=pick>=0 and int(selected.cost)<=int(s.energy)
	var can_play=live and enough
	var play_label="选择手牌"
	if pick>=0:play_label="打出" if enough else "能量不足"
	var some_legal=false
	for id in s.hand:
		if int(p.book.card(str(id)).cost)<=int(s.energy):
			some_legal=true
			break
	if p.portrait:
		var h=106.0
		var y=bottom-h-26
		var space=p.w-51
		_lever(p,Rect2(11,y,space*.39,h),play_label,"play",1,can_play)
		_mail(p,s,pick)
		_lever(p,Rect2(35+space*.68,y,space*.32,h),"结束回合","end",2 if not some_legal else 0,live)
	else:
		var mid=(top+bottom)*.5
		_energy(p,s,Vector2(112,mid-69),45,selected)
		p.txt(Rect2(22,mid-24,180,30),"能量",21,SAND)
		_ability(p,s,info,Rect2(13,mid+15,201,91))
		var x=p.w-215.0
		_mail(p,s,pick)
		_lever(p,Rect2(x,mid-39,204,76),play_label,"play",1,can_play)
		_lever(p,Rect2(x,mid+50,204,76),"结束回合","end",2 if not some_legal else 0,live)

func _slot(p,s:Dictionary,slot:Dictionary,pick:int,focus:int)->void:
	var i=slot.index
	var visible=slot.face
	var selected=i==pick
	var hover=focus==i and not selected
	var card=str(s.hand[i])
	var overdraw=int(p.book.card(card).cost)>int(s.energy)
	_origins[i]=visible.get_center()
	if selected:
		_cached_hand_rect=visible
		_cached_index=i
	# Rotate the paper around its own centre. Hit boxes are independent,
	# anchored to the unraised seats and deliberately never transformed.
	var angle=slot.angle
	var center=visible.get_center()
	var shift=center-center.rotated(angle)
	p.set_print_transform(p.offset+shift*p.zoom,angle,Vector2.ONE*p.zoom)
	if selected and p.get("lifting")==true and p.get("scrub_index")==i:
		# Main draws the actual card at the pointer. A blind stamp on the desk
		# marks the empty position without exposing another card underneath it.
		var hero=int(s.hero)
		var tone=Color(Case.PALETTE[hero][3])
		var size=visible.size.x*.51
		p.box(visible,Color(Case.PALETTE[hero][0]),Color(tone,.87),12,2)
		var edge=visible.grow(-9)
		var corners=[edge.position,Vector2(edge.end.x,edge.position.y),edge.end,Vector2(edge.position.x,edge.end.y)]
		for j in 4:p.draw_dashed_line(corners[j],corners[(j+1)%4],Color(tone,.55),1.5,9)
		Case.print_plate(p,"mark",hero,Rect2(center-Vector2.ONE*size*.5,Vector2.ONE*size),0,Color(Color.WHITE,.53))
		for sign_y in [-1,1]:
			var at=center+Vector2(0,sign_y*visible.size.y*.347)
			p.line(at-Vector2(size*.31,0),at+Vector2(size*.31,0),Color(tone,.5),1.75)
			p.diamond(at,5,tone)
	else:
		p.cards.paint(p,card,visible,selected,overdraw and not selected and not hover,hover)
	p.set_print_transform(p.offset,0,Vector2.ONE*p.zoom)

# Cards are always printed at the same dimensions, including while dragged.
# The flat seat remains an input target even while its card is in the air.
func hand_size(p)->Vector2:
	return Vector2(220,258) if p.get("pocket")==true else Vector2(186,249)

func _seats(p,s:Dictionary)->Array:
	var tall=p.portrait
	var count=s.hand.size()
	var rows=2 if tall and count>3 else 1
	var columns=ceili(float(count)/rows)
	var size=hand_size(p)
	var width=p.w-(52 if tall else 458)
	var seats=[]
	for j in rows:
		var first=j*columns
		var n=mini(columns,count-first)
		var spread=minf(width,size.x*n+(10. if p.get("pocket")==true else 17.)*(n-1))
		var start=(p.w-spread)*.5
		var pitch=(spread-size.x)/maxi(1,n-1)
		var overlap=n>1 and pitch<size.x
		var rail_y=(961.+251.*j if rows==2 else 1086.) if tall else 637.
		var y=635. if p.get("pocket")==true else 644.
		var rise=(30. if rows==2 else 78.) if tall else 57.
		for k in n:
			var x=roundf(start+pitch*k)
			var left=x if overlap else roundf(start+k*spread/n)
			var right=roundf(start+pitch*(k+1)) if overlap and k<n-1 else roundf(start+(k+1)*spread/n)
			var basis=Rect2(left,rail_y,right-left,247 if tall else 262)
			var body=Rect2(Vector2(x,y),size)
			var edge=(k-(n-1)*.5)/maxf(.5,(n-1)*.5)
			seats.append({"index":first+k,"hit":basis,"home":body,"face":body,
				"tilt":0. if p.get("pocket")==true else edge*.037,"rise":rise,"edge":edge})
	return seats

func dismiss_hover(p)->bool:
	if lift_index<0:return false
	_chosen_mouse=p.mouse
	_chosen_index=-1
	lift_index=-1
	lift_rect=Rect2()
	p.queue_redraw()
	return true

func raised_at(point:Vector2,over_seat:bool=false)->Array:
	# The protruding top and both seals belong to the lifted card. Across
	# the bodies, retain the stationary lanes for swiping through a full hand.
	if lift_index>=0 and lift_rect.has_point(point) and (not over_seat or point.y<_lift_home_y):
		return [lift_rect,"hand",lift_index]
	return []

func _prepare_hand(p,s:Dictionary,pick:int)->Array:
	_cached_hand_rect=Rect2()
	_cached_index=-1
	_origins.clear()
	var signature=str(_last_fight)+"/"+str(p.portrait)+"/"+str(s.turn)+"/"+str(s.plays)+"/"+str(s.hand.size())
	if _hand_signature!=signature:
		_hand_signature=signature
		_poses.clear()
		lift_index=-1
		lift_rect=Rect2()
		_chosen_index=-1
		_chosen_mouse=Vector2(-10000,-10000)
	if s.hand.is_empty():return []
	var seats=_seats(p,s)
	var live=str(s.outcome).is_empty()
	var intercept=p.get("intercepts")
	var free=live and not p._help_layer and (intercept==null or not intercept.active())
	var scrub=p.get("scrub_index")
	if pick!=_chosen_index:
		_chosen_index=pick
		_chosen_mouse=p.mouse if pick>=0 else Vector2(-10000,-10000)
	elif _chosen_mouse.distance_squared_to(p.mouse)>=16:
		_chosen_mouse=Vector2(-10000,-10000)
	var can_hover=free and p.get("_touch_mode")!=true and _chosen_mouse.distance_squared_to(p.mouse)>=16
	var under=-1
	for slot in seats:
		p.hit(slot.hit,"hand",slot.index,live)
		if can_hover and p.hover(slot.hit):under=slot.index
	# A pointer may follow the pulled card up past the original row. The
	# next seat still wins when the player sweeps horizontally across it.
	if can_hover and not raised_at(p.mouse,under>=0).is_empty():under=lift_index
	var focus=under if under>=0 else pick
	if scrub!=null and scrub>=0 and scrub<s.hand.size():focus=int(scrub)
	if not free:focus=-1
	lift_index=focus
	lift_rect=Rect2()
	var elapsed=float(p.t)-_hand_time
	var blend=1.-exp(-elapsed*26.) if _mot(p) and elapsed>0. and elapsed<.25 else 1.
	_hand_time=float(p.t)
	var result=[]
	var raised={}
	for slot in seats:
		var i=slot.index
		var front=i==focus
		var inset=0.
		if front:
			inset=clampf(slot.hit.get_center().x-slot.home.get_center().x,-31.,31.)
			var limit=26. if p.portrait else 229.
			inset=clampf(slot.home.position.x+inset,limit,p.w-limit-slot.home.size.x)-slot.home.position.x
		var y=-slot.rise if front else (1.6 if p.portrait else 2.)*slot.edge*slot.edge
		if front and p.get("lifting")==true:y=0.
		var goal=Vector3(inset,y,0. if front else slot.tilt)
		var pose=_poses.get(i,goal).lerp(goal,blend)
		if pose.distance_squared_to(goal)<.003:pose=goal
		_poses[i]=pose
		slot.face.position+=Vector2(pose.x,pose.y)
		slot.angle=pose.z
		if front:
			raised=slot
			if p.get("lifting")!=true:
				lift_rect=slot.face
				_lift_home_y=slot.home.position.y
		else:
			result.append(slot)
	if not raised.is_empty():result.append(raised)
	return result

func _hand(p,s:Dictionary,pick:int,top:float,bottom:float,seats:Array)->void:
	if seats.is_empty():
		p.txt(Rect2(0,top,p.w,bottom-top),"手牌已用完",33,SOFT)
		return
	for slot in seats:
		if slot.index==lift_index and lift_rect.has_area():
			var shadow=Rect2(slot.face.position+Vector2(0,9),slot.face.size)
			for n in [9.,5.,2.]:p.box(shadow.grow(n),Color("08071236"),Color.TRANSPARENT,15.+n)
		_slot(p,s,slot,pick,lift_index)

func feedback(old_view: Dictionary, new_view: Dictionary, action: String, now: float, index:int=-1) -> void:
	var stamp = -1
	var event = {
		"time": now, "action": action,
		"hp": int(new_view.hp) - int(old_view.hp),
		"foe": int(new_view.foe_hp) - int(old_view.foe_hp),
		"shield": int(new_view.block) - int(old_view.block),
		"shell": int(new_view.foe_block) - int(old_view.foe_block),
		"phase": int(old_view.phase) != int(new_view.phase),
		"combo": str(new_view.get("combo","")),
		"win": str(new_view.outcome) == "win",
		"lose": str(new_view.outcome) == "lose",
		"from": _cached_hand_rect.get_center(),
		"stamp_index": old_view.stamps.size(),
		"stance": int(old_view.get("stance",-1))
	}
	event["branch"]=index if action=="art" else -1
	event["surge"]=int(new_view.get("tide_bursts",0))>int(old_view.get("tide_bursts",0))
	event["filling"]=int(new_view.get("tide",0))>int(old_view.get("tide",0))
	event["title"]=str(new_view.get("tide_name","潮汐"))
	if event.phase:_curtain.phase(new_view,now)
	var slot=index if index>=0 else _cached_index
	if action in ["play","reply","mail"] and _origins.has(slot):event["from"]=_origins[slot]
	if action in ["play","reply"] and slot>=0 and slot<old_view.hand.size():
		event["played"] = old_view.hand[slot]
	if old_view.stamps.size() < new_view.stamps.size() and new_view.stamps.size()>0:
		stamp = int(new_view.stamps[-1])
	event["stamp"] = stamp
	_fx.prepare(event,old_view,new_view)
	_events.append(event)
	while _events.size()>6:
		_events.pop_front()

func _gain_text(p, point: Vector2, line: String, color: Color, life: float) -> void:
	if line.is_empty() or life<0.0 or life>1.0:return
	var fade = clampf(2.0-2.0*life,0.0,1.0)
	var place = point + Vector2(0,-74.0*life)
	var size = 50.0 if p.portrait else 44.0
	var half=clampf(line.length()*size*.48+10,56,128)
	place.x=clampf(place.x,half+4,p.w-half-4)
	var r = Rect2(place-Vector2(half,38),Vector2(half*2,76))
	for shift in [Vector2(3,3),Vector2(-2,-2)]:
		p.txt(Rect2(r.position+shift,r.size),line,size,Color(DEEP,fade),1,true)
	p.txt(r,line,size,Color(color,fade),1,true)

func _notice(p, s: Dictionary, label: String, pos: Vector2, col: Color, life: float) -> void:
	if life<0 or life>1: return
	var fade = clampf(minf(life*9, (1-life)*4),0.0,1.0)
	var half = maxf(126, label.length()*24.0 + 56)
	pos.x=clampf(pos.x,half+6,p.w-half-6)
	var r = Rect2(pos - Vector2(half,39) - Vector2(0,18*life), Vector2(half*2,78))
	_scroll(p,r,Color(DEEP,0.88*fade),Color(col,fade),24)
	if s.outcome.is_empty():
		for dir in [-1,1]:
			_star(p,r.get_center()+Vector2(dir*(half-31),0),12.0*fade,Color(col,fade))
	p.txt(r.grow(-7),label,42,Color(col,fade),1,true)

func _effects(p,s:Dictionary,a:Rect2,b:Rect2,tray_y:float) -> void:
	while not _events.is_empty() and p.t - _events[0].time > 1.15:
		_events.pop_front()
	# The flash belongs behind the damage numbers and never obscures them.
	if p.get("intercepts")!=null:p.intercepts.flight(p)
	var center = Vector2(p.w*0.5,a.get_center().y+34.0)
	if _aim.group:center=Vector2(208,325) if p.portrait else Vector2(529,302)
	elif _aim.parts:center=Vector2(341,538) if p.portrait else Vector2(591,351)
	for event in _events:
		var k = p.t - float(event.time)
		var from = _actor_pose.get("player",{}).get("body",a.get_center())
		var to = _aim.destination(event.target_idx,_actor_pose.get("target",{}).get("body",b.get_center()))
		var lift=Vector2(0.,-48. if p.portrait else -42.) if event.action=="redirect" else Vector2.ZERO
		var ending = event.action == "end"
		if _mot(p):
			if event.action == "mail" and k<0.62:
				var wrist=_actor_pose.get("player",{}).get("grip",from)
				_fx.postage(p,event,k,wrist,Vector2(p.w*.51,center.y-36.0))
			if not ending and event.has("played") and k<0.29:
				var stamp = int(p.book.card(event.played).suit)
				if event.stance>=0: stamp=event.stance
				var dest = Vector2(355+72.5*event.stamp_index,tray_y+48) if p.portrait else Vector2(115+42.*event.stamp_index,tray_y+25)
				var origin = Vector2(event.from)
				if event.from.x<=p.w and event.from.y<=p.h:
					var f = k/0.29
					var pos = origin.lerp(dest,1.0-(1.0-f)*(1.0-f))
					pos.y -= sin(f*PI)*100
					p.dot(pos,23,Color(STAMP_INKS[stamp],0.91))
					p.draw_arc(pos,23,0,TAU,18,SIGNS[stamp],2,true)
					p.txt(Rect2(pos-Vector2(21,21),Vector2(42,42)),SUITS[stamp],25,Color.WHITE,1,true)
			var impact=event.hero_impact
			var enemy_impact=event.foe_time
			if not event.changes.is_empty():
				for change in event.changes:
					var pos=_aim.destination(change.i,to)
					if _aim.group:
						var leaf=_aim.slots[change.i]
						pos.y=maxf(leaf.plate.end.y+106,pos.y)
					elif _aim.parts:pos.y=maxf(333 if p.portrait else 250,pos.y)
					var dt=(k-change.beat)/.54
					if change.hp!=0:_gain_text(p,pos+lift,"%+d"%change.hp,SAND if change.hp<0 else JADE,dt)
					elif change.shield!=0:_gain_text(p,pos+lift,"盾%+d"%change.shield,JADE,dt)
			elif event.foe!=0:
				_gain_text(p,to+lift,"%+d" % event.foe,SAND,(k-enemy_impact)/0.58)
			elif event.shell!=0:
				_gain_text(p,to,"盾%+d" % event.shell,JADE,(k-enemy_impact)/0.58)
			if event.received.size()>1:
				var rolling=0
				for point in event.received:
					if point.at<=k:rolling+=point.loss
				if rolling>0:_gain_text(p,from,"-%d"%rolling,FIRE,(k-impact)/.63)
			elif event.hp!=0:
				_gain_text(p,from+lift,"%+d" % event.hp,FIRE if event.hp<0 else JADE,(k-impact)/0.59)
			elif ending and event.hits>0:
				_gain_text(p,from,"格挡",JADE,(k-impact)/.49)
			elif not ending and event.shield>0:
				_gain_text(p,from,"盾+%d" % event.shield,JADE,(k-impact)/0.57)
		if event != _events.back(): continue
		var moment=maxf(event.hit_time,event.foe_time)
		if ending and not event.received.is_empty():moment=maxf(moment,event.received.back().at)
		if event.win or event.lose:
			_notice(p,s,"已击退" if event.win else "航路中断",center,SAND if event.win else FIRE,(k-moment)/(.99-moment))
		elif event.action == "mail" and k>=0.42:
			_notice(p,s,"信已寄出",center,JADE,(k-.42)/.68)
		elif event.surge:
			_notice(p,s,event.title,center,GUILDS[event.hero],(k-moment)/.88)
		elif not str(event.combo).is_empty():
			_notice(p,s,str(event.combo),center,SAND,(k-moment)/.72)
		elif ending and event.interrupted:
			_notice(p,s,"已打断",center,JADE,(k-moment)/.56)
		elif ending and event.reply>0:
			_notice(p,s,"反击 %d"%event.reply,center,JADE,(k-moment)/.52)

func paint(p, fight, selected: int) -> void:
	var s = fight.view()
	if _last_fight!=fight.get_instance_id():
		lift_index=-1
		lift_rect=Rect2()
	if not _mot(p) and not _events.is_empty():_events.clear()
	if _last_fight != fight.get_instance_id():
		_last_fight = fight.get_instance_id()
		_enter_time = p.t
		_events.clear()
		_curtain.enter(s,p.t,_mot(p))
	var map_id = int(p.v.d.get("map_id", -1))
	var hero = int(s.get("hero",p.v.d.hero))
	var boss = _is_boss(p,int(s.enemy))
	if not _mot(p) or p.get("_help_layer")==true:
		_curtain.skip(p.t)
	elif boss and _curtain.active(p.t):
		_curtain.performance(p,s,map_id)
		return
	var pick = selected if selected>=0 and selected<s.hand.size() and str(s.outcome).is_empty() else -1
	var card = p.book.card(str(s.hand[pick])) if pick>=0 else {}
	var y = 862.0 if p.portrait else 590.0
	var top = 960.0 if p.portrait else 637.0
	var bottom = p.h - (145.0 if p.portrait else 0.0)
	var stage = _character_positions(p,y,boss,_elite(s),s)
	_aim.plan(p,s,stage[1],boss,_elite(s),_curtain.prior_form(p.t))
	if _aim.group:stage[1]=_aim.slots[0].rect
	var ability = fight.ability_info() if fight.has_method("ability_info") else {}
	_stage(p,s,hero,boss,y,map_id,stage[0],stage[1])
	var hand=_prepare_hand(p,s,pick)
	_tray(p,s,fight,pick,card,y,ability)
	_controls(p,s,pick,card,top,p.h,ability)
	_hand(p,s,pick,top,bottom,hand)
	_effects(p,s,stage[0],stage[1],y)

# The fixtures are engraved once. Dynamic labels, gauges and hit targets are
# drawn separately, so the artwork stays independent of text and game logic.
func _fixture(p, id: String, r: Rect2, variant: int = 0, tint: Color = Color.WHITE) -> void:
	var key = id+str(variant)
	if not _printed.has(key):
		var dimensions = Vector2i(320,112)
		var body = ""
		match id:
			"gauge":
				dimensions = Vector2i(450,112)
				body = _gauge_svg(variant!=0)
			"heart":
				dimensions = Vector2i(100,110)
				body = _heart_svg()
			"turn":
				dimensions = Vector2i(334,75)
				body = _turn_svg()
			"letter":
				body = _mail_svg()
		var svg='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" stroke-linecap="round" stroke-linejoin="round">'%[dimensions.x,dimensions.y]
		var image=Image.new()
		if image.load_svg_from_string(svg+INSTRUMENTS+body+'</svg>')!=OK:
			push_error("Unable to print instrument "+key)
			return
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_printed[key]=ImageTexture.create_from_image(image)
	p.draw_texture_rect(_printed[key],r,false,tint)





func _gauge_svg(enemy: bool) -> String:
	var body="""
	<path d="M28 12Q187 3 382 8L433 2 410 21 442 25 420 39 449 41 423 61 435 69 407 84 419 103 14 99Z" fill="#110f19" opacity=".54"/>
	<path d="M14 13Q181 5 360 8L427 3 403 20 437 18 412 42 447 38 393 60 419 67 378 82 407 93 40 94Z" fill="url(#inked)" opacity=".96"/>
	<path d="M36 12Q165 7 365 12L408 10 388 21 412 19 390 40 419 37 379 52M41 93H401L370 87" fill="none" stroke="url(#brass)" stroke-width="2.5"/>
	<path d="M57 52H412L390 89H50Z" fill="#110e18" stroke="#956034" stroke-width="2.5"/>
	<path d="M24 28H51L81 53 73 86H15ZM386 53H408L391 88H375L386 66Z" fill="url(#brass)" stroke="#603521" stroke-width="2"/>
	<path d="M56 41Q151 30 183 43T387 38" fill="none" stroke="#ebba78" stroke-opacity=".2" stroke-width="1"/>
	<path d="M383 97Q262 104 59 98" fill="none" stroke="#ffd59a" stroke-opacity=".41"/>
	"""
	if enemy:return '<g transform="translate(450,0) scale(-1,1)">'+body+'</g>'
	return body

func _heart_svg() -> String:
	return """
	<path d="M50 3Q78 23 97 20Q99 80 50 107Q2 88 3 20Q23 21 50 3Z" fill="url(#brass)" stroke="#322326" stroke-width="3.5"/>
	<path d="M50 14Q72 27 87 27Q87 80 50 96Q13 76 13 27Q27 25 50 14Z" fill="url(#dial)" stroke="#48321e" stroke-width="3"/>
	<path d="M50 22L78 32Q78 70 50 87Q22 70 22 32Z" fill="#102633" stroke="#acdcca" stroke-width="2"/>
	<path d="M50 20V35M42 25L50 34 58 25M50 73V85" fill="none" stroke="#fee49a" stroke-width="3"/>
	<circle cx="50" cy="12" r="4.5" fill="#ffe198"/><path d="M9 28L19 57M91 28L81 57" stroke="#ffeeae" stroke-width="3"/>
	"""



func _turn_svg() -> String:
	return """
	<path d="M10-8H324V9L278 23Q276 61 214 57Q194 56 167 71Q139 55 117 57Q55 61 55 23L10 9Z" fill="url(#inked)" stroke="#361f25" stroke-width="5"/>
	<path d="M8 5L60 20Q63 57 117 52Q144 50 167 65Q193 50 218 52Q273 56 276 19L325 3" stroke="url(#brass)" stroke-width="3" fill="none"/>
	<path d="M18 8L5 17 63 29 84 41 65 17 48 11ZM316 8L329 17 271 29 250 41 269 17 286 11Z" fill="url(#brass)" stroke="#713a24" stroke-width="1.5"/>
	<path d="M10 12L75 28M324 11L259 28" stroke="#fef2c8" fill="none" stroke-width="1.5"/>
	<path d="M166 52L157 61 166 73 175 61Z" fill="#d75b37" stroke="#ffca75" stroke-width="2"/>
	"""



func _mail_svg() -> String:
	return """
	<path d="M9 18L310 10 315 102 13 111Z" fill="#100d17" opacity=".7"/>
	<path d="M8 11L304 4 311 98 17 105Z" fill="url(#parchment)" stroke="#6e4028" stroke-width="4"/>
	<path d="M281 11L304 8 310 95 288 96Z" fill="url(#vermilion)"/>
	<path d="M20 93L65 53 292 92M10 14L61 61 303 8" fill="none" stroke="#9e663a" stroke-width="3"/>
	<path d="M49 72L60 102 69 91 79 102 82 64Z" fill="#8e2422" stroke="#532018" stroke-width="2"/>
	<circle cx="62" cy="55" r="32" fill="url(#vermilion)" stroke="#892324" stroke-width="3"/>
	<circle cx="62" cy="55" r="25" fill="none" stroke="#ec905a" stroke-width="2"/>
	<path d="M106 30L289 27V76H106Z" fill="#f7d994" opacity=".90"/>
	"""



# End of the chart table.
