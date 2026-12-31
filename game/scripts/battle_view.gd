extends RefCounted
## Battle stage, mail-stamp tray and visual feedback. No combat state is mutated.
const Hud=preload("res://scripts/sea_hud.gd")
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
const CHAPTERS = ["第一章", "第二章", "第三章"]
const REGIONS = ["回信港", "折帆集", "倒悬戏台", "无昼钟庭", "鲸骨星海", "归墟龙门"]

var collapse=preload("res://scripts/keeper_fall.gd").new()
var departures=preload("res://scripts/farewell.gd").new()
var _events = []
var figures=preload("res://scripts/hit_figures.gd").new()
var sheets=preload("res://scripts/hand_motion.gd").new()
var _fx = preload("res://scripts/battle_fx.gd").new()
const Confluence=preload("res://scripts/confluence_fx.gd")
const Gauges=preload("res://scripts/impact_gauges.gd")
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
var _entry_audio=-1.
var _opening=false
var _waiting_entry=false
var _skip_deal=false
var _handoff={}
var _last_ability={}
var _forecast={}
var _ready_cards={}
var _ready_rows={}
var _ready_branches={}
var turn_ready=0.
var _last_fight = -1

func _mot(p) -> bool:
	return p.get("_motion") != false

func arm_arrival():
	_opening=true

func skip_intro(now:float)->bool:
	# A tap can dismiss the forthcoming title but cannot cancel an attack
	# which has already been paid for and has not yet reached its target.
	if _curtain.prior_form(now) and _handoff.get("phase",false):
		_handoff.skip=true
		return true
	var screen_cut=_curtain.skip(now)
	var entering=_cast.arrivals.skip(now)
	_waiting_entry=false
	_opening=false
	if screen_cut or entering:_events.clear()
	if screen_cut:
		_handoff.clear()
		_skip_deal=true
	elif entering:sheets.settle_deal()
	return screen_cut or entering

func _schedule_turn(old:Dictionary,current:Dictionary,event:Dictionary):
	_handoff.clear()
	turn_ready=0.
	if event.action!="end" or old.turn==current.turn or not current.outcome.is_empty():return
	# The last enemy contact can be a blocked blow. A shield break may
	# land its wound 36 ms later. Ignore reflections and next-turn strikes.
	var reveal=event.time+event.hit_time
	for strike in event.in_flight.values():reveal=maxf(reveal,strike.until)
	for wound in event.received:reveal=maxf(reveal,event.time+wound.at)
	if event.phase:
		reveal=maxf(reveal,_curtain._starts)
		# Foes.begin replaces the boss's guard with the next move's. Only
		# defer a clean award from zero. Mixed losses still land as recorded.
		if old.foe_block==0 and current.foe_block>0:
			var steps=event.gauges.get(0,[])
			for step in steps:
				if step.delta.y!=current.foe_block or step.at>=reveal-event.time:continue
				# Damage in the same receipt belongs to the counter, not the new guard.
				if step.delta.x==0:step.at=reveal-event.time
				else:
					step.delta.y=0
					steps.append({"at":reveal-event.time,"delta":Vector2i(0,current.foe_block)})
				steps.sort_custom(func(a,b):return a.at<b.at)
				break
		# Keep the outgoing move on its seal as long as the old actor is
		# visible. Explicit inspection still reads the live order.
		for strike in event.in_flight.values():strike.until=reveal
		turn_ready=reveal
	else:
		var ordinary=event.time+(.58 if event.formation else .38)
		turn_ready=maxf(ordinary,reveal+sheets.TURN_MIN)
	_handoff={"at":reveal,"phase":event.phase,"skip":false,"prior":old}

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



func _header(p, s: Dictionary, map_id: int, boss: bool) -> void:
	var tall = p.portrait
	var bar = 92.0 if tall else 68.0
	var wing=preload("res://scripts/foundation.gd").gutter(p)
	var base = Rect2(-wing, 0, p.w+wing*2., bar)
	var hero=int(s.get("hero",p.v.d.hero))
	Hud.canopy(p,hero,base)
	var region = REGIONS[map_id] if map_id >= 0 and map_id < REGIONS.size() else "鲸落邮局"
	if int(s.enemy)==112:region="水下邮局"
	var chapter = "第四章" if int(s.enemy)==112 else CHAPTERS[clampi(int(p.v.d.get("chapter", 1)) - 1, 0, 2)]
	var menu_w = 104.0 if tall else 102.0
	var right = p.w - menu_w * 5.0 - (14.0 if tall else 15.0)
	var labels = ["牌组", "海图", "玩法", "静音" if p.muted else "有声", "暂停"]
	var actions = ["deck","chart","help","sound","pause"]
	for i in actions.size():
		var r = Rect2(right + i * menu_w, 0, menu_w, bar)
		Hud.menu(p,r,hero,i,labels[i],actions[i])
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
		var count = mini(required,int(s.get(quest.field,0)))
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
			Hud.icon(p,12+hero,Rect2(left+1.,6.,54.,52.))
			var badge_rect=Rect2(left+60.,14.,86.,35.)
			var flag=Hud._path(badge_rect,6.)
			p.poly(flag,Color(Case.PALETTE[hero][1],.9))
			Hud._trace(p,flag,Color(Case.PALETTE[hero][3],.72),1.2)
			p.txt(badge_rect,chapter,21,Color(Case.PALETTE[hero][3]),1,true)
			p.txt(Rect2(left+156.,0,width-138.,bar-5),region,26,PARCHMENT,0,true)
		Hud.round_mark(p,hero,bar,turn_label,boss)

func _shield(p, at: Vector2, size: float) -> void:
	var poly = PackedVector2Array()
	for dir in [Vector2(0, -1),Vector2(0.90, -0.63),Vector2(0.77, 0.37),Vector2(0, 1.0),Vector2(-0.77, 0.37),Vector2(-0.90,-0.63)]:
		poly.append(at + dir * size)
	p.poly(poly, JADE)
	for i in poly.size():
		poly[i] = at + (poly[i]-at)*0.70
	p.poly(poly, Color("#154257"))
	p.line(at - Vector2(0,size*0.59),at + Vector2(0,size*0.59),JADE,1.6)

func _vitals(p, s: Dictionary, r: Rect2, hero: int, enemy: bool, boss: bool, pending:Vector2i=Vector2i.ZERO) -> void:
	var tall = p.portrait
	var cap = maxi(1,int(s.foe_max if enemy else s.max_hp))
	var health = clampi(int(s.foe_hp if enemy else s.hp)-pending.x,0,cap)
	var bar=s.get("life_bar",{}) if enemy and boss else {}
	if bar:
		cap=maxi(1,bar.cap)
		health=clampi(s.foe_hp-pending.x-bar.reserve,0,cap)
	var ratio = clampf(float(health)/cap,0,1)
	var shield = maxi(0,int(s.foe_block if enemy else s.block)-pending.y)
	var color = FIRE if enemy else GUILDS[hero]
	var name = str(p.book.enemy(int(s.enemy)).name if enemy else p.book.hero(hero).name)
	var aux = str(s.resource) if not enemy else ("精英" if "精英" in str(s.foe_status) else "")
	var status = str(s.foe_status if enemy else s.status).replace("精英","").strip_edges()
	if not enemy:
		var named=PackedStringArray()
		for i in 2:
			var choice=s.get(["talent","awakening"][i],-1)
			if choice in [0,1]:named.append(p.book.talent(hero,i+1,choice).name)
		if named:status=" · ".join(named)+("  "+status if status!="" else "")
	if enemy:status="" # Condition icons carry the duration and belong to the correct side.
	if boss and enemy:
		aux = "首领 · "+("觉醒" if int(s.phase)>=2 else "初相")
		if s.get("phase_warning",false):aux="下轮进入二阶段"
		if s.enemy==112:aux="下轮换幕" if s.get("phase_warning",false) else ["第一幕","第二幕","第三幕"][int(s.phase)-1]
		if bar:
			var move=s.get("move_name","") if not bar.down else ""
			aux="下轮起身" if bar.down and health==0 else "%s  %d/%d"%[move if move!="" else ["初相","再起","终相"][s.phase-1],s.phase,bar.count]
	if enemy and s.foe_hp>0 and not s.get("threat",{}).is_empty():
		var notice="免"+s.threat.label if s.threat.answered else s.threat.label
		if not s.get("phase_warning",false):
			aux=(aux+" · " if aux!="" else "")+notice
			if s.threat.answered and s.per_hit<=0:color=JADE
	if enemy and s.get("ink_stop",-1)==0:aux="墨先结算"
	elif enemy and not boss and s.get("move_name","")!="" and not s.get("has_squad",false):
		aux=s.move_name+(" · "+aux if aux!="" else "")
	var height = 107.0 if tall else 94.0
	if boss:height=79.0
	var panel = Rect2(r.position,Vector2(r.size.x,height))
	# The cameo and the enemy's intent are aligned with the name, not the edge of the screen.
	var crest=minf(height-3.,82.)
	var a=panel.position
	var y0=a.y+height*.50
	var leather=Rect2(a.x+crest*.35,a.y+7.,panel.size.x-crest*.35-9.,height-12.)
	Hud.nameplate(p,leather,hero,enemy,p.hover(panel))
	var click_w=78. if enemy else 0.
	var area=panel.grow_individual(-click_w,-5,0,0)
	if enemy:
		# 点招名与点攻击数都能查招。血条仍打开状态页，两个热区不重叠。
		var seam=panel.position.y+8.+height*.424
		p.hit(Rect2(area.position,Vector2(area.size.x,seam-area.position.y)),"intent",0)
		p.hit(Rect2(area.position.x,seam,area.size.x,area.end.y-seam),"buffs")
	else:p.hit(area,"buffs")
	if enemy:
		if not _aim.slots.is_empty():
			_aim.slots[0].intent_rect=Rect2(a.x+1.,a.y+4.,76.,height-7.)
	else:Hud.portrait(p,hero,Vector2(a.x+crest*.5,y0+1.),crest*.453)
	var shield_side=minf(height*.80,68.)
	Hud.shield(p,Vector2(leather.end.x-shield_side*.54-1.,y0+1.),shield_side,shield,enemy)
	var left=a.x+(83. if enemy else crest+6.)
	var right=leather.end.x-shield_side-4.
	var content_width=right-left
	var title_w=minf(name.length()*29.5+6,content_width*(.62 if enemy else .42))
	if aux=="":title_w=content_width
	var top_h=height*.424
	var title_y=a.y+8.
	p.txt(Rect2(left,title_y,title_w,top_h),name,26 if not boss else 24,PARCHMENT,0,true)
	if aux!="":
		p.txt(Rect2(left+title_w,title_y,content_width-title_w,top_h),aux,22 if not boss else 20,color,2,true)
	var hp_text="%d / %d"%[health,cap]
	var gauge=Rect2(left,a.y+height*.54,content_width,height*.303)
	if bar:Hud.keeper_health(p,gauge,hero,ratio,bar,hp_text)
	else:Hud.health(p,gauge,hero,ratio,enemy,[],hp_text)
	if not enemy and hero==3 and s.get("known_top","")!="":
		var known=p.book.card(s.known_top)
		var cost="零费" if known.cost==0 else str(known.cost)+"能"
		var preview="牌顶  "+known.name+" · "+cost
		status=preview+("    "+status if not status.is_empty() else "")
	if status!="":
		if status.length()>20:status=status.left(18)+"…"
		var width=clampf(status.length()*21+42,112,r.size.x*(.73 if enemy else .965))
		var anchor_x = (r.end.x-width-10) if enemy else r.position.x+10
		var active = Rect2(anchor_x,panel.end.y-5,width,35 if tall else 31)
		if boss and enemy and not tall:active=Rect2(976,12,194,42)
		Hud.nameplate(p,active,hero,enemy,false,true)
		p.txt(active.grow_individual(-9,0,-9,0),status,22 if tall else 20,SAND)
		p.hit(active.grow_individual(0,-6,0,0),"buffs")

func _seal(p, center: Vector2, suit: int, radius: float, active: bool = true) -> void:
	if active:p.cards.stamp(p,center,radius*1.12,suit)
	else:
		Hud.icon(p,11,Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2.))
		p.txt(Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2),SUITS[suit],radius,SILVER,1,true)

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
	if s.enemy==112:return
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

func _lineup(p,s:Dictionary,hero:Rect2,map_id:int):
	# A lane retains its original ground shadow and hit box throughout a lunge.
	# All shadows go down first, so a second rank can never cover the front one.
	for node in _aim.slots:
		if not node.live and not departures.visible(p.t,node.i):continue
		var actor=_aim.actor_state(s,node)
		var r=node.rect
		var beats=[]
		if _mot(p) and not _events.is_empty():
			for i in range(maxi(0,_events.size()-3),_events.size()):
				var cue=_fx.cue_for(_events[i],node.i)
				if not cue.is_empty():beats.append(cue)
		var pose=_cast.placement(p,actor,hero,r,beats,true)
		node.actor=actor
		pose.target.ground=node.ground
		departures.dress(pose.target,node.i,p.t)
		node.pose=pose
		node.aim=pose.target.body
		_cast.enemy_shadow(p,actor,pose.b,node.ground,map_id)
		_aim.halo(p,s,node,pose.b)
	for node in _aim.slots:
		if not node.has("pose"):continue
		var elite=_elite(s) and node.i==0
		if elite and node.live:_curtain.elite(p,node.pose.b,int(s.enemy),true)
		_cast.enemy(p,node.actor,node.pose,map_id,_curtain,false,elite,_aim.selected_strength(node.i))

func _entrance(p,s:Dictionary,poses:Dictionary)->Dictionary:
	if not _cast.arrivals.active(p.t) or not _mot(p):return {}
	var hero=_cast.arrivals.cues(p.t,poses)
	if hero.is_empty():return {}
	var score=p.get("score")
	if score!=null and score.has_method("arrival"):score.arrival(p,hero,_entry_audio)
	_entry_audio=hero.age
	var foes=[]
	if _aim.group:
		for node in _aim.slots:
			if not node.has("pose") or not node.live:continue
			var part=_cast.arrivals.enemy_cues(p.t,node.actor,node.pose)
			if not part.is_empty():foes.append(part)
	else:
		var one=_cast.arrivals.enemy_cues(p.t,s,poses)
		if not one.is_empty():foes.append(one)
	return {"hero":hero,"foes":foes}

# Fight has already committed the new turn and its checkpoint. The HUD
# keeps the current order and its colour until the last visible contact.
# Read health and armour from the settled view plus the timed receipts.
func _order_frame(current:Dictionary)->Dictionary:
	if _handoff.is_empty():return current
	var sheet=current.duplicate()
	var prior=_handoff.prior
	for key in ["move_name","pattern","intent","hits","per_hit","attack_kind","ink_stop","threat","response"]:
		if prior.has(key):sheet[key]=prior[key]
	return sheet

func _stage(p, s: Dictionary, hero: int, boss: bool, y: float, map_id: int, a: Rect2, b: Rect2) -> void:
	var tall=p.portrait
	var h=y+6
	var scene=Rect2(0,0,p.w,h)
	var private_stage=false
	var hd=p.get("hd")
	var hero_floor=_cast.hero_floor(tall)
	var foe_floor=673. if tall else 554.
	var staged=s
	if boss and _curtain.prior_form(p.t):
		staged=s.duplicate()
		staged.phase=maxi(1,s.phase-1)
		staged.phase_warning=true
		if _handoff.has("prior") and _handoff.prior.has("life_bar"):
			staged.life_bar=_handoff.prior.life_bar.duplicate()
			staged.life_bar.down=staged.life_bar.down or (collapse.start>=0. and p.t>=collapse.start)
			staged.phase=_handoff.prior.phase
	if hd!=null:
		hd.impact(p,scene,_events,a,b,_aim.slots)
		hd.paint(p,scene,staged,map_id)
		if not tall and hd.composited:
			var left=hd.profile.offset(hd,a.get_center().x,hero_floor)
			var right=hd.profile.offset(hd,b.get_center().x,foe_floor)
			a.position+=left
			hero_floor+=left.y
			if _aim.group:
				for node in _aim.slots:
					var anchored=hd.profile.offset(hd,node.rect.get_center().x,node.ground)
					node.rect.position+=anchored
					node.ground+=anchored.y
				b=_aim.slots[0].rect
			else:
				b.position+=right
				foe_floor+=right.y
				_aim.plan(p,s,b,boss,_elite(s),_curtain.prior_form(p.t))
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
	var player_ground_x=a.get_center().x
	var kick=_fx.kick(p,_events)
	a.position+=kick
	b.position+=kick
	if _aim.group:
		for node in _aim.slots:node.rect.position+=kick
	var fall_age=collapse.age(p.t,staged,_mot(p)) if boss else -1.
	if fall_age>=0.:
		staged=staged.duplicate()
		staged.bowed=true
	var poses=_cast.placement(p,staged,a,b,_events)
	poses.player.ground=hero_floor+kick.y
	poses.target.ground=foe_floor+kick.y
	if fall_age>=0.:collapse.dress(p,staged,poses.target,b,fall_age)
	departures.dress(poses.player,-1,p.t)
	if not _aim.group:departures.dress(poses.target,0,p.t)
	_actor_pose=poses
	a=poses.a
	b=poses.b
	_cast.shadows(p,s,poses,map_id,_aim.group)
	if tall and int(s.enemy)==1 and not _aim.group:
		# Quiet the sunlit building behind the folds without marking a target.
		_cast._glow(p,b.get_center(),b.size.x*.86,NIGHT,.52)
	Case.print_plate(p,"sky",hero,a.grow(10),0,Color(Color.WHITE,.43 if hd!=null else .50))
	if boss and fall_age<0. and not poses.target.has("exit_u"):
		_boss_aura(p,s,b.get_center(),b.size.x*.455)
		_curtain.second_crown(p,b,staged)
		if _aim.parts:
			for node in _aim.slots:
				if node.i==0:node.aim=poses.target.body
				else:
					node.aim=poses.target.root*(b.position+b.size*node.mark)
					node.mark=(node.aim-b.position)/b.size
			_aim.halo(p,s,_aim.slots[0],b)
	elif _elite(s) and not _aim.group and s.foe_hp>0:
		_curtain.elite(p,b,int(s.enemy))
	if hd!=null:hd.actors.configure(p,hd,scene,boss,_aim.slots.size() if _aim.group else 1)
	_cast.hero(p,s,poses,map_id)
	if _aim.group:
		_lineup(p,s,a,map_id)
	else:
		# 换幕前半仍由旧身发力，画稿与骨架必须取同一幕。
		_cast.enemy(p,staged,poses,map_id,_curtain,boss,_elite(s),_aim.selected_strength(0))
	if hd!=null:
		hd.anchor_strike(scene,player_ground_x,_aim.slots)
		hd.actors.resolve()
		hd.foreground(p,scene,s,map_id)
		var tracks=_fx.tracks(p,_events,_aim,poses)
		var arrival=_entrance(p,staged,poses)
		hd.light_path(tracks,arrival)
		hd.duel.paint(p,hd.cam,scene.grow_individual(wing,0,wing,0),tracks,arrival)
	if _mot(p):
		collapse.dust(p,poses.target,fall_age)
		departures.motes(p,poses.player,-1)
		if _aim.group:
			for node in _aim.slots:
				if node.has("pose"):departures.motes(p,node.pose.target,node.i)
		else:departures.motes(p,poses.target,0)
		for i in range(maxi(0,_events.size()-3),_events.size()):
			var event=_events[i]
			_fx.paint_targeted(p,event,float(p.t)-float(event.time),a.get_center(),b.get_center(),_aim,poses)
	_header(p,_handoff.get("prior",s),map_id,boss)
	var badge_w=510.0 if p.get("pocket")==true else 459.0
	var pad=11.0 if tall else 21.0
	var badge_y=95.0 if tall else 65.0
	var pending=Gauges.pending(_events,p.t) if _mot(p) else {}
	_vitals(p,s,Rect2(pad,badge_y,badge_w,160),hero,false,boss,pending.get(-1,Vector2i.ZERO))
	if not _aim.group:_vitals(p,staged,Rect2(p.w-pad-badge_w,badge_y,badge_w,160),hero,true,boss,pending.get(0,Vector2i.ZERO))
	_aim.paint(p,staged,b,pending,_handoff.get("prior",{}))

func _stamps(p, s: Dictionary, selected: Dictionary, where: Vector2, radius: float) -> void:
	var d=radius*2.50
	var count=s.stamps.size()
	var inks=Color(Case.PALETTE[s.hero][3])
	for i in 3:
		var at=where+Vector2(d*i,0.)
		var rad=radius*1.28
		var rect=Rect2(at-Vector2.ONE*rad,Vector2.ONE*rad*2.)
		if i>0:p.line(at-Vector2(d-radius,0),at-Vector2(radius,0),Color(inks,.87),2.2)
		var tentative=count==i and not selected.is_empty()
		if i<count:
			p.cards.stamp(p,at,rad,int(s.stamps[i]))
			continue
		Hud.icon(p,11,rect,Color(.82,.77,.78))
		if tentative:
			var pending=int(s.get("stance",-1))
			var suit=pending if pending>=0 else int(selected.suit)
			Hud.icon(p,8+suit,rect,Color(1.,1.,1.,.59))
			p.txt(rect,SUITS[suit],rad*1.06,Color(SIGNS[suit]).lerp(PARCHMENT,.69),1,true)
			for j in 3:
				var angle=float(j)*TAU/3.+(float(p.t)*1.5 if _mot(p) else 0.)
				p.draw_arc(at,rad*.97,angle,angle+.96,14,Color(PARCHMENT,.94),2.,true)
		elif i==2 and count==2 and s.stamps[0]!=s.stamps[1]:
			var missing=3-s.stamps[0]-s.stamps[1]
			_star(p,at,rad*.42,Color(SIGNS[missing],.96))
		else:_star(p,at,radius*.34,Color(inks,.45))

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
	var accent=Color(Case.PALETTE[hero][3])
	for side in [-1.,1.]:
		var t0=at+Vector2(side*(r-2.),0.)
		p.line(t0,t0+Vector2(44.*side,0.),Color(accent,.68),1.55)
		p.line(t0+Vector2(3.*side,4.),t0+Vector2(29.*side,4.),Color(accent,.35),1.15)
		p.diamond(t0+Vector2(side*44.,0.),3.4,accent)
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
			glass=Color(["#eb995c","#42cbb9","#ba99ed","#ffc057"][hero])
			edge=Color(["#ffe7ad","#bcf6dc","#f8deff","#fff3ab"][hero])
		var steps=maxi(4,ceili((arc.end-arc.start)*10.)+1)
		p.draw_arc(at,radius,arc.start,arc.end,steps,glass,width,true)
		p.draw_arc(at,radius+width*.29,arc.start,arc.end,steps,edge,width*.25,true)
		if arc.preview and capacity<=12:
			var focus=at+Vector2.from_angle((arc.start+arc.end)*.5)*radius
			p.diamond(focus,width*.54,Color("#fff8d9"))
	var number=Rect2(at-Vector2(r*.589,r),Vector2(r*1.178,r*2))
	if amount>=10:number.position.y-=r*.052
	p.txt(number,str(amount),r*.92,SAND if amount>0 else SILVER,1,true)

func _pile(p,s:Dictionary,draw:bool):
	var mid=sheets.pile(p,draw)
	var r=Rect2(mid-Vector2(51,20),Vector2(102,40))
	# A lifted card physically covers the counter. Never let a click fall
	# through the card into an invisible deck button.
	if lift_rect.has_area() and r.intersects(lift_rect):return
	var hot=p.hover(r)
	var age=p.t-(sheets.draw_beat if draw else sheets.discard_beat)
	var pop=sin(PI*age/.23) if _mot(p) and age>0 and age<.23 else 0.
	var tint=SAND if hot else PARCHMENT.lerp(SAND,pop)
	if hot:p.box(r,Color(SILVER,.12),Color(RIM,.35),8,1.)
	var c=mid-Vector2(31,1.+pop*3.)
	for i in 3:
		var back=Rect2(c+Vector2(-11+3*i,-8-2*i),Vector2(15,21))
		p.box(back,Color(Case.PALETTE[s.hero][1]),Color(tint,.55+i*.19),2.,1.4)
	p.diamond(c+Vector2(2,-1),3.6,Color(Case.PALETTE[s.hero][3]))
	p.txt(Rect2(r.position+Vector2(34,0),Vector2(68,40)),("抽 " if draw else "弃 ")+str(s.draw if draw else s.discard),22,tint,1)
	p.hit(r,"draw_pile" if draw else "discard_pile")

func _ability(p,s:Dictionary,info:Dictionary,r:Rect2) -> void:
	var hero=int(s.get("hero",p.v.d.hero))
	var ready=info.get("ready",false) or _forecast.get("seal","")!=""
	var title=str(info.get("title","合印"))
	var summary=str(info.get("summary","三色合印"))
	if _forecast.get("seal","")!="":summary="打出这张就合印"
	var over=p.t>=turn_ready and p.hover(r)
	var ink=Color(Case.PALETTE[hero][3])
	var pulse=.5+.5*sin(float(p.t)*3.5) if _mot(p) else .5
	Case.ticket(p,r,hero,ready or over)
	var center=r.position+Vector2(34.,r.size.y*.352)
	var rad=26.+(pulse*2. if ready else 0.)
	p.dot(center,rad-3,Color(DEEP,.70))
	if ready:
		p.draw_arc(center,rad,0,TAU,44,Color(ink,.32+pulse*.36),1.9,true)
		p.dot(center,rad+4,Color(ink,.12))
	p.picture(Rect2(center-Vector2.ONE*rad,Vector2.ONE*rad*2),"confluence",hero,4,2,true,1.,Color.WHITE if ready or over else Color("ede9da"))
	var label=Rect2(r.position.x+61,r.position.y+7,r.size.x-98,42)
	p.txt(label,title,27,PARCHMENT,1,true)
	var badge=Rect2(r.end.x-35.,r.position.y+17.,23.,23.)
	p.diamond(badge.get_center(),13.,Color(ink,.45))
	p.diamond(badge.get_center(),11.5,Color(DEEP,.88))
	p.txt(badge,"Q",16,ink,1,true)
	p.line(r.position+Vector2(59.,50.),Vector2(r.end.x-19.,r.position.y+50.),Color(ink,.35),1.3)
	p.txt(Rect2(r.position.x+8,r.end.y-37,r.size.x-16,30),summary,21,ink if ready else PARCHMENT,1)
	p.hit(r,"ability",-1,str(s.outcome).is_empty())
	if over and p.modal=="" and not p.lifting:
		var info_box=Rect2(24,top_for_skill(p)-30.,426,162)
		p.box(info_box,Color("091726f7"),Color(SAND,.8),11,1.6)
		p.txt(Rect2(info_box.position+Vector2(17,7),Vector2(360,35)),title+"  ·  三色合印    Q 查看",23,SAND,0,true)
		p.wrap(info_box.grow_individual(-17,-47,-15,-10),info.get("detail",""),22,PARCHMENT,0)

func top_for_skill(p)->float:
	return 685. if p.portrait else 450.

func _message(s:Dictionary,fight,pick:int,_selected:Dictionary)->String:
	var note=_forecast.get("card_note","")
	if _forecast.get("knockdown",false):return "首领倒地 · "+(note if note!="" else "本轮不再行动")
	if s.get("life_bar",{}).get("down",false):
		return (note if "锁血" in note else "本轮锁血 · "+note) if note!="" else "首领倒地，本轮锁血 · 结束回合后起身"
	if note=="":note=_forecast.get("benefit","")
	# The action ticket already displays the total for shield-only plays.
	if not _forecast.is_empty() and _forecast.get("damage",0)==0 and note=="获得%d点护盾"%_forecast.get("shield",0):note=""
	if _forecast.get("seal","")!="":return (note+" · " if note!="" else "三色合印 · ")+_forecast.seal
	if note!="":return note
	if _forecast.get("missing","")!="":return _forecast.missing
	if pick<0:return "" if str(s.log).begins_with("瞄准") else s.log
	if not fight.has_method("outlook") or _forecast.get("damage",0)>0 or _forecast.get("shield",0)>0:return ""
	var line:String=fight.preview_on(pick,_aim.focus)
	# 抽起的牌上已经印有全文。留出这行给本次出牌的实际变化。
	if lift_index==pick and pick in range(s.hand.size()) and _available(s,pick):
		var shown=fight.hand_card(pick)
		if line==shown.text:return "本战持续生效" if shown.get("kind","")=="power" else ""
	return line

func _readout(p,s:Dictionary,area:Rect2):
	var data={} if p.lifting else _forecast
	var tint=JADE if data.get("ready",false) else SAND
	var title="角色状态  ·  B"
	var note="查看成长与能力"
	if not data.is_empty():
		var name=p.book.enemy(s.enemy).name
		if _aim.focus in range(s.get("targets",[]).size()):name=s.targets[_aim.focus].name
		if data.get("damage",0)>0:
			title="%s  ·  %d伤"%[name,data.damage]
			note="抵挡%d  扣血%d"%[data.armor,data.loss] if data.armor else ("击破" if "击破" in data.text else ("击倒" if "击倒" in data.text else "预计伤害"))
			if data.spill:note+="  转火%d"%data.spill
			if data.get("knockdown",false):note="本管扣血%d · 倒地"%data.loss
		elif data.get("shield",0)>0:
			title="获得%d点护盾"%data.shield
			note="本次出牌"
		else:
			title="角色状态  ·  B"
			note="查看成长与能力"
			if not data.has("damage"):note=data.text.get_slice("。",0)
	if data.get("locked",false):
			title="锁血 · 下轮起身"
			note="获得%d点护盾"%data.shield if data.get("shield",0)>0 else "不能继续造成伤害"
	var hot=p.hover(area)
	Case.ticket(p,area,int(s.hero),hot or not data.is_empty(),data.is_empty())
	p.txt(Rect2(area.position+Vector2(4,3),Vector2(area.size.x-8,31)),title,22,tint,1,true)
	p.txt(Rect2(area.position+Vector2(4,34),Vector2(area.size.x-8,28)),note,18,SOFT,1)
	p.hit(area,"buffs")

func _end_zone(p)->Rect2:
	if p.portrait:return Rect2(35.+(p.w-51.)*.68,p.h-132.,(p.w-51.)*.32,106.)
	return Rect2(p.w-215.,(637.+p.h)*.5+50.,204.,76.)

func _tray(p,s:Dictionary,fight,pick:int,selected:Dictionary,top:float,info:Dictionary) -> void:
	var tall=p.portrait
	var hero=int(s.get("hero",p.v.d.hero))
	Case.desk(p,Rect2(0,top,p.w,p.h-top),hero)
	if tall:
		_energy(p,s,Vector2(63,top+48),37,selected)
		p.txt(Rect2(110,top,82,93),"能量",24,SAND,0)
		p.txt(Rect2(211,top,106,93),"邮戳",25,PARCHMENT)
		_stamps(p,s,selected,Vector2(355,top+48),29)
		_ability(p,s,info,Rect2(p.w-300,top+3,283,89))
	else:
		p.txt(Rect2(22,top+1,70,41),"邮戳",22,PARCHMENT,0,true)
		_stamps(p,s,selected,Vector2(102,top+22),16.8)
		var pending=s.get("postmark",[])
		if not pending.is_empty() and not lift_rect.intersects(Rect2(347,top+5,139,34)):
			const Post=preload("res://scripts/postmarks.gd")
			var stamp_band=Rect2(347,top+5,139,34)
			var ink=Color(Post.INK[pending[0]])
			p.box(stamp_band,Color("171319d0"),Color(ink,.47),8,1.2)
			p.txt(stamp_band,"下张"+Post.label(pending),19,ink,1,true)
			p.hit(stamp_band,"postmark")
		if not lift_rect.intersects(Rect2(78,top+4,128,40)):p.hit(Rect2(78,top+4,128,40),"postmark")
		var line=_message(s,fight,lift_index if lift_index>=0 else pick,selected) if _handoff.is_empty() else ""
		if pick<0 and _events and p.t<_events.back().get("summary_at",0.):line=""
		if p.t>=turn_ready and p.hover(_end_zone(p)):
			line=preload("res://scripts/next_hand.gd").hint(p.book,s)
		if not line.is_empty() and not p.lifting:
			var cap=491. if not pending.is_empty() else 347.
			var interval=Rect2(cap,top+3,p.w-347.-cap,37)
			if lift_rect.has_area():
				var left=lift_rect.position.x-interval.position.x-23.
				var right=interval.end.x-lift_rect.end.x-23.
				if right>left:
					interval=interval.grow_individual(minf(0.,interval.position.x-lift_rect.end.x-23.),0,0,0)
				else:interval.size.x=minf(interval.size.x,left)
			p.txt(interval,line,21,SAND if pick>=0 else Color(PARCHMENT,.88),1)
		_pile(p,s,true)
		_pile(p,s,false)

func _lever(p,r:Rect2,label:String,action:String,state:int,enabled:bool) -> void:
	var over=enabled and p.hover(r)
	if not enabled:
		Case.ticket(p,r.grow(-5),int(p.v.d.hero),false,true)
		p.txt(r,label,27 if p.portrait else 23,Color(PARCHMENT,.62),1)
		return
	var lifted=r
	if over:lifted.position.y-=3
	var tint=Color.WHITE
	Case.print_plate(p,"control",int(p.v.d.hero),lifted,state,tint)
	var copy=Rect2(lifted.position+Vector2(r.size.x*.205,r.size.y*.135),Vector2(r.size.x*.642,r.size.y*.68))
	var color=PARCHMENT if state==2 or state==0 else (SEPIA if enabled else Color("#c7bbb0"))
	p.txt(copy,label,28 if p.portrait else 25,color,1,enabled)
	p.hit(r,action,-1,enabled)

func _available(s:Dictionary,slot:int)->bool:
	return slot>=0 and slot<s.hand.size() and slot!=s.get("sealed",-1) and s.hand[slot]!="wet"

func _controls(p,s:Dictionary,pick:int,selected:Dictionary,top:float,bottom:float,info:Dictionary)->void:
	var live=str(s.outcome).is_empty() and p.t>=turn_ready
	var enough=_available(s,pick) and int(selected.cost)<=int(s.energy)
	var can_play=live and enough
	var play_label="选择手牌"
	if pick>=0:
		if selected.id=="wet":play_label="湿信"
		elif s.get("sealed",-1)==pick:play_label="集齐三戳解锁"
		else:play_label="打出" if enough else "能量不足"
	var some_legal=false
	for i in s.hand.size():
		if _available(s,i) and (i in s.get("gratis",[]) or int(p.book.card(str(s.hand[i])).cost)<=int(s.energy)):
			some_legal=true
			break
	if p.portrait:
		var h=106.0
		var y=bottom-h-26
		var space=p.w-51
		_lever(p,Rect2(11,y,space*.39,h),play_label,"play",1,can_play)
		_lever(p,_end_zone(p),"结束回合","end",2 if not some_legal else 0,live)
	else:
		var mid=(top+bottom)*.5
		_energy(p,s,Vector2(112,mid-69),45,selected if enough else {})
		p.txt(Rect2(22,mid-24,180,30),"能量",21,SAND)
		_ability(p,s,info,Rect2(13,mid+15,201,91))
		var x=p.w-215.0
		_readout(p,s,Rect2(x+7,mid-116,190,65))
		_lever(p,Rect2(x,mid-39,204,76),play_label,"play",1,can_play)
		_lever(p,_end_zone(p),"结束回合","end",2 if not some_legal else 0,live)

func _held_line(card:Dictionary)->Array:
	for j in card.fx.size():
		if card.fx[j][2]=="left":return [j]
	return []

func _slot(p,s:Dictionary,slot:Dictionary,pick:int,focus:int)->void:
	var i=slot.index
	var visible=slot.face
	var selected=i==pick
	var hover=focus==i and not selected
	var card=str(s.hand[i])
	var overdraw=not _available(s,i) or (i not in s.get("gratis",[]) and int(p.book.card(card).cost)>int(s.energy))
	_origins[i]=visible.get_center()
	if selected:
		_cached_hand_rect=visible
		_cached_index=i
	# Rotate the paper around its own centre. Hit boxes are independent,
	# anchored to the unraised seats and deliberately never transformed.
	var angle=slot.angle
	var center=visible.get_center()
	if slot.zoom<=0.:return
	sheets.paper(p,center,angle,slot.zoom)
	if slot.reverse:
		sheets.back(p,visible,s.hero)
	elif selected and p.get("lifting")==true and p.get("scrub_index")==i:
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
		var flag=""
		if _ready_cards.has(i) and (_ready_cards[i]=="留手" or not overdraw):flag=_ready_cards[i]
		var rows=_ready_rows.get(i,[])
		if _available(s,i) and i in _forecast.get("subject",{}):
			# This is a recipient, not a second proposed play. Mark the exact
			# line that will be copied, even if the other line is also playable.
			flag=_forecast.subject[i]
			rows=_held_line(p.book.card(card)) if flag in ["照抄","拓梦"] else []
		p.cards.paint_hand(p,card,visible,i,selected,overdraw and not selected and not hover and flag=="",hover,flag,rows,_ready_branches.get(i,{}) if flag in ["触发","合印"] else {})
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
		var y=rail_y if tall else (635. if p.get("pocket")==true else 644.)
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
	sheets.sync(p,self,s,_mot(p) and not _skip_deal)
	_skip_deal=false
	var signature=str(_last_fight)+"/"+str(p.portrait)+"/"+str(s.turn)+"/"+str(s.plays)+"/"+str(s.hand.size())
	if _hand_signature!=signature:
		_hand_signature=signature
		_poses.clear()
		lift_index=-1
		lift_rect=Rect2()
		_chosen_index=-1
		_chosen_mouse=Vector2(-10000,-10000)
	if s.hand.is_empty() or not _handoff.is_empty():return []
	var seats=_seats(p,s)
	var live=str(s.outcome).is_empty()
	var free=live and not p._help_layer and p.t>=turn_ready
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
	if can_hover and lift_index>=0 and p.get("pointer_id")==-2 and p.cards.has_method("keeps_word") and p.cards.keeps_word(p,lift_index,lift_rect):under=lift_index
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
		sheets.apply(p,slot,front and (pick==i or p.get("lifting")==true))
		if front:
			raised=slot
			if p.get("lifting")!=true and slot.zoom>=.99:
				lift_rect=slot.face
				_lift_home_y=slot.home.position.y
		else:
			result.append(slot)
	if not raised.is_empty():result.append(raised)
	return result

func _hand(p,s:Dictionary,pick:int,top:float,bottom:float,seats:Array)->void:
	if seats.is_empty():
		if sheets._out.is_empty():p.txt(Rect2(0,top,p.w,bottom-top),"手牌已用完",33,SOFT)
		return
	for slot in seats:
		if slot.index==lift_index and lift_rect.has_area():
			var shadow=Rect2(slot.face.position+Vector2(0,9),slot.face.size)
			for n in [9.,5.,2.]:p.box(shadow.grow(n),Color("08071236"),Color.TRANSPARENT,15.+n)
		_slot(p,s,slot,pick,lift_index)

func feedback(old_view: Dictionary, new_view: Dictionary, action: String, now: float, index:int=-1,contacts:Array=[]) -> Dictionary:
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
	event["branch"]=preload("res://scripts/post_arts.gd").FORM[old_view.hero] if action=="art" else -1
	_cast.arrivals.skip(now)
	_waiting_entry=false
	var slot=index if index>=0 else _cached_index
	if action=="play" and _origins.has(slot):event["from"]=_origins[slot]
	if action=="play" and slot>=0 and slot<old_view.hand.size():
		event["played"] = old_view.hand[slot]
	if old_view.stamps.size() < new_view.stamps.size() and new_view.stamps.size()>0:
		stamp = int(new_view.stamps[-1])
	event["stamp"] = stamp
	if action=="play" and new_view.get("art_count",0)>old_view.get("art_count",0):
		event.seal_cue=new_view.get("seal_cue",{}).duplicate(true)
		event.seal_cue.hero=int(old_view.hero)
		event.seal_cue.name=preload("res://scripts/book.gd").ARTS[old_view.hero][0]
	_fx.prepare(event,old_view,new_view)
	Gauges.prepare(event,old_view,new_view,contacts)
	collapse.receive(event,old_view,new_view)
	if event.phase:_curtain.phase(new_view,now,event.counter_time if action=="end" and event.reply>0 else -1.,collapse.ready_at(old_view))
	figures.receive(event)
	departures.receive(event,old_view,new_view,preload("res://scripts/menagerie.gd").boss(int(old_view.enemy)))
	_schedule_turn(old_view,new_view,event)
	sheets.changed(old_view,new_view,action,now,slot,_handoff.get("at",-1.),turn_ready)
	# The action rail includes resolved damage. Do not reveal the total
	# while later members of the formation are still winding up.
	event.summary_at=now
	for steps in event.gauges.values():
		event.summary_at=maxf(event.summary_at,now+steps.back().at)
	# Return only the short-lived sound cues. Audio never holds the scene or a combat save.
	var cues=event.audio_cues
	event.erase("audio_cues")
	if action=="end" and _handoff.has("at"):
		cues.reveal=maxf(0.,_handoff.at-now)
		cues.ready=maxf(cues.reveal,turn_ready-now)
	_events.append(event)
	while _events.size()>6:
		_events.pop_front()
	return cues

func _gain_text(p, point: Vector2, line: String, color: Color, life: float) -> void:
	if line.is_empty() or life<0.0 or life>1.0:return
	var fade = clampf(2.0-2.0*life,0.0,1.0)
	var place = point + Vector2(0,-74.0*life)
	var size = 50.0 if p.portrait else 44.0
	var half=clampf(line.length()*size*.48+10,56,128)
	place.x=clampf(place.x,half+4,p.w-half-4)
	var r = Rect2(place-Vector2(half,38),Vector2(half*2,76))
	# A single impression stays clear over both sunlit brass and deep ink.
	_cast._shadow(p,place,Vector2(half+14.,size*.91),DEEP,.96*fade)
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

func _change_point(p,index:int,fallback:Vector2)->Vector2:
	if index<0:return _actor_pose.get("player",{}).get("body",fallback)
	if _aim.group and index<_aim.slots.size():
		var leaf=_aim.slots[index]
		var at=leaf.get("pose",{}).get("target",{}).get("body",leaf.aim)
		at.y=maxf(leaf.plate.end.y+106,at.y)
		return at
	if _aim.parts and index>0:
		var pin=_aim.destination(index,fallback)
		pin.y=maxf(333 if p.portrait else 250,pin.y)
		return pin
	return _actor_pose.get("target",{}).get("body",fallback)

func _impact_text(p,event:Dictionary,k:float,from:Vector2,to:Vector2):
	var ending=event.action=="end"
	for index in event.gauges:
		var amount=Vector2i.ZERO
		var hp_at=-1.
		var guard_at=-1.
		for step in event.gauges[index]:
			if step.at-k>.00001:break
			if step.delta.x!=0 and hp_at<0.:hp_at=step.at
			if step.delta.y!=0 and guard_at<0.:guard_at=step.at
			amount+=step.delta
		var hero=index==-1
		var pos=_change_point(p,index,from if hero else to)
		if amount.x<0 and not hero:continue
		if amount.x!=0:
			var color=FIRE if amount.x<0 else JADE
			_gain_text(p,pos,"%+d"%amount.x,color,(k-hp_at)/.62)
		elif amount.y>0 and (not hero or not ending):
			if not hero and amount.y>0 and not _aim.group:
				pos.x+=26.
				pos.y=maxf(236.,pos.y-76.)
			_gain_text(p,pos,"盾%+d"%amount.y,JADE,(k-guard_at)/.54)
	if ending and event.hits>0 and event.hp==0 and event.received.is_empty():
		_gain_text(p,from,"格挡",JADE,(k-event.hero_impact)/.49)

func _effects(p,s:Dictionary,a:Rect2,b:Rect2,tray_y:float) -> void:
	while not _events.is_empty() and p.t - _events[0].time > 1.15:
		# A knockdown from a returning hit outlasts the sparks. The new
		# guard must wait for the curtain even after particles fade.
		if _events.size()==1 and not _handoff.is_empty():break
		_events.pop_front()
	var center = Vector2(p.w*0.5,a.get_center().y+34.0)
	if _aim.group:center=Vector2(208,325) if p.portrait else Vector2(529,302)
	elif _aim.parts:center=Vector2(341,538) if p.portrait else Vector2(591,351)
	for event in _events:
		var k = p.t - float(event.time)
		var from = _actor_pose.get("player",{}).get("body",a.get_center())
		var to = _aim.destination(event.target_idx,_actor_pose.get("target",{}).get("body",b.get_center()))
		var ending = event.action == "end"
		if _mot(p):
			if event.has("seal_cue"):
				var cue=event.seal_cue
				var pin=_aim.destination(cue.get("target",-1),to) if cue.get("target",-1)>=0 else to
				Confluence.paint(p,event,k,from,pin,tray_y,_origins)
			elif not ending and event.has("played") and k<0.29:
				var stamp = int(p.book.card(event.played).suit)
				if event.stance>=0: stamp=event.stance
				var dest = Vector2(355+72.5*event.stamp_index,tray_y+48) if p.portrait else Vector2(102+42.*event.stamp_index,tray_y+22)
				var origin = Vector2(event.from)
				if event.from.x<=p.w and event.from.y<=p.h:
					var f = k/0.29
					var pos = origin.lerp(dest,1.0-(1.0-f)*(1.0-f))
					pos.y -= sin(f*PI)*100
					p.cards.stamp(p,pos,24.,stamp)
			_impact_text(p,event,k,from,to)
		if event != _events.back(): continue
		var moment=maxf(event.hit_time,event.foe_time)
		if ending and not event.received.is_empty():moment=maxf(moment,event.received.back().at)
		if event.win or event.lose:
			_notice(p,s,"已击退" if event.win else "航路中断",center,SAND if event.win else FIRE,(k-moment)/(.99-moment))
		elif not event.has("seal_cue") and not str(event.combo).is_empty():
			_notice(p,s,str(event.combo),center,SAND,(k-moment)/.72)
		elif ending and event.interrupted:
			_notice(p,s,"已打断",center,JADE,(k-moment)/.56)
		elif ending and event.reply>0:
			_notice(p,s,"反击",center,JADE,(k-moment)/.52)

func paint(p, fight, selected: int) -> void:
	var s = fight.view()
	if _last_fight!=fight.get_instance_id():
		lift_index=-1
		lift_rect=Rect2()
	if not _mot(p):
		_events.clear()
		collapse.clear()
		departures.clear()
	if _last_fight != fight.get_instance_id():
		_last_fight = fight.get_instance_id()
		figures.clear()
		collapse.clear()
		departures.clear()
		sheets.reset()
		_handoff.clear()
		_last_ability={}
		turn_ready=0.
		_skip_deal=not _opening
		_events.clear()
		_waiting_entry=_opening and _mot(p)
		_cast.arrivals.clear()
		_curtain.enter(s,p.t,_waiting_entry)
		_opening=false
	var map_id = int(p.v.d.get("map_id", -1))
	var hero = int(s.get("hero",p.v.d.hero))
	var boss = _is_boss(p,int(s.enemy))
	if not _handoff.is_empty() and p.t>=_handoff.at:
		if _handoff.skip:
			_curtain.skip(p.t)
			_skip_deal=true
		_handoff.clear()
	if not _mot(p) or p.get("_help_layer")==true:
		_curtain.skip(p.t)
		_handoff.clear()
		turn_ready=0.
		_waiting_entry=false
		_cast.arrivals.clear()
	elif boss and _curtain.active(p.t):
		_curtain.performance(p,s,map_id)
		return
	if _waiting_entry:
		_entry_audio=-1.
		_cast.arrivals.enter(s,p.t,true)
		_waiting_entry=false
	var pick = selected if selected>=0 and selected<s.hand.size() and str(s.outcome).is_empty() else -1
	var card = fight.hand_card(pick) if pick>=0 and fight.has_method("hand_card") else (p.book.card(str(s.hand[pick])) if pick>=0 else {})
	var y = 862.0 if p.portrait else 590.0
	var top = 960.0 if p.portrait else 637.0
	var bottom = p.h - (145.0 if p.portrait else 0.0)
	var stage = _character_positions(p,y,boss,_elite(s),s)
	var order_frame=_order_frame(s)
	_aim.plan(p,order_frame,stage[1],boss,_elite(s),_curtain.prior_form(p.t))
	if _aim.group:stage[1]=_aim.slots[0].rect
	if _handoff.is_empty():_last_ability=fight.ability_info() if fight.has_method("ability_info") else {}
	_stage(p,order_frame,hero,boss,y,map_id,stage[0],stage[1])
	var hand=_prepare_hand(p,s,pick)
	var visible=_handoff.get("prior",s)
	var reading=lift_index if lift_index>=0 else pick
	_ready_cards.clear()
	_ready_rows.clear()
	_ready_branches.clear()
	_forecast={}
	if _handoff.is_empty() and fight.has_method("outlook") and s.outcome=="":
		var ending=p.hover(_end_zone(p)) and not p.lifting
		for i in s.hand.size():
			if not _available(s,i):continue
			if ending:
				if i==s.kindled and s.threat.get("pending",false):continue
				var held=_held_line(p.book.card(s.hand[i]))
				if not held.is_empty():
					_ready_cards[i]="留手"
					_ready_rows[i]=held
			elif fight.condition_ready(i,_aim.focus):
				var data=fight.outlook(i,_aim.focus)
				_ready_cards[i]="合印" if data.get("seal","")!="" else "触发"
				_ready_rows[i]=data.get("active_rows",[])
				if not data.branches.is_empty():_ready_branches[i]=data.branches
		if not ending and reading in range(s.hand.size()):_forecast=fight.outlook(reading,_aim.focus)
	_tray(p,visible,fight,pick,card if _available(visible,pick) else {},y,_last_ability)
	_controls(p,visible,pick,card,top,p.h,_last_ability)
	if _handoff.is_empty():_hand(p,s,pick,top,bottom,hand)
	sheets.outgoing(p,self,s)
	_effects(p,s,stage[0],stage[1],y)
	figures.paint(p,self,_mot(p))
	if lift_index>=0 and p.cards.has_method("hand_notes"):p.cards.hand_notes(p,lift_index,lift_rect)
