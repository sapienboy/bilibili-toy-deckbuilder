extends SceneTree
## 真实渲染校样。群敌拆招另用升级值夜与双噩梦挥手两套展示牌组。开战后不改手牌和数值。
## godot --path game --disable-vsync --audio-driver Dummy --script res://tests/impact_light_review.gd
const Score=preload("res://scripts/score.gd")
const Form=preload("res://scripts/formation.gd")
const SEED=5 # 首战三色引导后，阿翎的五张牌依次为刃、潮、星、潮、刃。
class Desk extends "res://scripts/main.gd":
	func _read(file):return {"muted":true} if file==SETTINGS else {}
	func _write(_file,_data):return true
	func _erase_backup():pass

var p:Desk
var vp:SubViewport
var touch=false
var spot=""
var checks=0
var errors=0
var frames=0
var scenes=0
var out=""

func _initialize():call_deferred("run")

func check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		if errors<36:printerr("FAIL ",spot," ",why)
		errors+=1
	return ok

func frame(at:float,name:String=""):
	var state=p.fight.save_data()
	p.t=at
	p.queue_redraw()
	await RenderingServer.frame_post_draw
	frames+=1
	check(p.fight.s==state,"渲染改变战斗")
	if not name.is_empty() and not out.is_empty():
		check(vp.get_texture().get_image().save_png(out.path_join(name+".png"))==OK,"未保存命中校样 "+name)

func silent(reason:String):
	check(is_zero_approx(p.hd.impact_point.z),reason+" 地面误闪 "+str(p.hd.impact_point))
	var marker=p.hd.deck.get_shader_parameter("strike")
	check(marker is Vector3 and is_zero_approx(marker.z),reason+" 地面材质残留闪光")

func pulse(slot:int,kind:String):
	# 场景按 1600 逻辑宽布局。落点来自当前实战角色和瞄准槽，不依赖着色器的内部纹理坐标。
	var current=p.fight.view()
	var actor=p.board._character_positions(p,590.,false,p.fight.s.elite,current)[0]
	# 受击后躯干会移动，站位中心与地面阴影的基准不跟着移。
	var x=actor.get_center().x if slot<0 else p.board._aim.slots[slot].rect.get_center().x
	if slot<0 and p.hd.composited:
		# Independent reference: project the rough floor directly through
		# the live camera. Do not use the light's own coordinates here.
		var base=p.hd.profile.anchor(p.hd,x,p.board._cast.hero_floor(p.portrait))
		var px=p.hd.cam.unproject_position(base).x
		x=px*p.hd._view_size.x/p.hd.vp.size.x-p.hd._wing
	check(p.hd._strike_slot==slot,"光效指向错误的受击位")
	var hit=p.hd.impact_point
	check(hit.z>.30 and absf(hit.x-x/1600.)<.001 and hit.y>.75 and hit.y<1.0,
		"%s 落点应在 %.1f，实际 %s"%[kind,x,hit])
	var marker=p.hd.deck.get_shader_parameter("strike")
	var projected=(p.offset.x+x*p.zoom)/vp.size.x
	check(marker is Vector3 and absf(marker.x-projected)<.001 and is_equal_approx(marker.z,hit.z),"地面材质与屏幕落点不符")
	var tint=p.hd.impact_tint
	if kind=="护盾":check(tint.b>tint.r and tint.g>tint.r,"护盾误报失血")
	if kind=="受伤":check(tint.r>tint.g and tint.r>tint.b,"受伤反馈颜色错误")

func setup(hero:int,enemy:int,team:bool=false,level:int=1,motion:bool=true,legacy:bool=false):
	scenes+=1
	spot="%d / %d / %d"%[hero,enemy,level]
	p.release_pointer()
	p._modal_stack.clear()
	p._battle_result.clear()
	p.screen="run"
	p.modal=""
	p._motion=motion
	p._touch_mode=touch
	p.crew=hero
	p.difficulty=level
	var seed_id=85 if hero==2 and enemy==19 else SEED
	p.v.start(hero,level,seed_id)
	var d=p.v.d
	# 只改开战前展示牌组，保留洗牌、抽牌、三色截击、反伤和轮末留牌结算。
	if level==4 and enemy==0 and hero==1:d.relics=[21]
	if enemy==19:
		if hero==1:d.deck[d.deck.find("1_02")]="1_02+"
		if hero==2:d.deck.append_array(["2_10","2_10","2_54"])
	if legacy:d.erase("rules")
	d.map_id=1 if enemy==19 else 0
	d.stage="battle"
	var elite=enemy in range(30,48)
	d.page={"kind":"battle","battle_seed":seed_id,"enemy":enemy,"elite":elite}
	if team:d.page.formation=Form.lineup(d.map_id,enemy,elite)
	p.enter_stage()
	await frame(p.t+.5)
	await frame(p.t+1.)
	await frame(p.t+.1)
	check(p.hd.running and p.board._aim.group==team and p.fight.s.played==0,"场景未就绪")
	silent("入场")

func input(point:Vector2,drag:bool,down:bool=false):
	var e
	if touch:
		e=InputEventScreenDrag.new() if drag else InputEventScreenTouch.new()
		e.index=1
	else:
		e=InputEventMouseMotion.new() if drag else InputEventMouseButton.new()
		if drag:e.button_mask=MOUSE_BUTTON_MASK_LEFT
		else:e.button_index=MOUSE_BUTTON_LEFT
	e.position=point
	if not drag:e.pressed=down
	vp.push_input(e,true)

func cancel():
	var before=p.fight.save_data()
	var cards=p.hits.filter(func(h):return h[1]=="hand" and h[2]==0)
	if not check(not cards.is_empty(),"首张手牌缺失"):return
	var start=cards[0][0].get_center()*p.zoom+p.offset
	var goal=p.board._aim.slots.back().aim*p.zoom+p.offset
	input(start,false,true)
	input(goal,true)
	await frame(p.t+.18)
	check(p.lifting and p.aim_hover==p.board._aim.slots.back().i,"未进入实战瞄准")
	silent("拖出")
	input(start,true)
	input(start,false)
	await frame(p.t+.23)
	check(not p.lifting and p.selected==-1 and before==p.fight.save_data(),"取消改动手牌或战斗")
	silent("拖回")

func play(number:int,slot:int):
	var id="%d_%02d"%[p.crew,number]
	if id+"+" in p.fight.s.hand:id+="+"
	var index=p.fight.s.hand.find(id)
	if not check(index>=0,"固定起手没有"+id):return
	if slot>0:p.act("aim",slot)
	var before=p.fight.save_data()
	p.act("hand",index)
	await frame(p.t+.19)
	check(p.selected==index and p.fight.s==before,"单选即出牌")
	silent("选牌")
	var tick=p.t
	p.act("play")
	check(p.fight.s.played==before.played+1,"未正常打出"+id)
	if slot>=0:
		check(Form.health_total(p.fight.s)<Form.health_total(before),"命中未伤敌")
	else:check(p.fight.s.block>before.block,"护盾未生效")
	await frame(tick+Score.FIRST-.012)
	silent("命中前")
	await frame(tick+Score.FIRST+.003)
	if p._motion:pulse(slot,"出牌" if slot>=0 else "护盾")
	else:silent("低动效出牌")
	if p.crew==0 and slot==0:
		p.act("motion")
		await frame(tick+Score.FIRST+.03)
		check(not p._motion,"无法在命中时切换低动效")
		silent("关闭动效")
		p.act("motion")
		await frame(tick+Score.FIRST+.06)
		silent("重新开启动效")
	await frame(tick+1.4)
	silent("出牌余光结束")

func finish(beat:float,hurt:bool,counter:int=-1,late:int=-1,split:bool=false,second:bool=false):
	var tick=p.t
	var before=p.fight.save_data()
	p.act("end")
	var s=p.fight.s
	check(s.turn==before.turn+1 and (s.hp<before.hp)==hurt,"轮末受击或失血不符")
	check(s.last_attack.actions.any(func(a):return a.hits>0),"没有敌人实际出手")
	if counter>=0:
		var source=s.last_attack.actions.filter(func(a):return a.reflected>0)
		check(source.size()==1 and source[0].index==counter,"反击者与预定站位不符")
		check(Form.hp(s,counter)<Form.hp(before,counter),"反击未落在攻击者身上")
	if late>=0:
		check(before.hand.count("2_10")==2 and before.cut==3 and s.last_attack.ink==2,"三色截击或墨伤未实结")
		await frame(tick+.058)
		silent("墨伤前")
		await frame(tick+.073,"ink")
		pulse(late,"墨伤")
	var ink=p.hd.impact_point
	if second:
		await frame(tick+Score.FOE_HIT+.003)
		pulse(-1,"护盾")
	await frame(tick+beat-.012)
	if late>=0:
		# 0.07 秒的墨伤尚有微光，只能衰减，不能抢先移到己方受击位。
		var tail=p.hd.impact_point
		var strike=p.hd.deck.get_shader_parameter("strike")
		check(p.hd._strike_slot==late and absf(tail.x-ink.x)<.001 and tail.z<.10 and tail.z<ink.z,"反击前墨伤余光错位")
		check(strike is Vector3 and is_equal_approx(strike.z,tail.z),"墨伤余光与地面材质不同步")
	elif second:
		check(p.hd.impact_tint.b>p.hd.impact_tint.r,"援敌破盾前已报失血")
	else:silent("敌招命中前")
	await frame(tick+beat+.003,"blocked" if split else "")
	if split:
		pulse(-1,"护盾")
		var hurt_at=beat+Score.FOLLOW+.036
		await frame(tick+hurt_at-.012)
		check(p.hd.impact_tint.b>p.hd.impact_tint.r,"破盾时提前报失血")
		await frame(tick+hurt_at+.003,"hurt")
		check(s.last_attack.loss==2,"前一击留一盾，后一击只能失2血")
	if p._motion:pulse(-1,"受伤" if hurt else "护盾")
	else:silent("低动效受击")
	if counter>=0:
		await frame(tick+Score.REFLECT-.012)
		if p._motion:check(p.hd.impact_point.x<.4,"反击早于回击时刻")
		else:silent("低动效回击前")
		await frame(tick+Score.REFLECT+.003,"counter" if late>=0 else "")
		if p._motion:pulse(counter,"反击")
		else:silent("低动效反击")
	elif s.last_attack.ink==0:
		# 多人退盾会在换轮时生成部位差异，必须等到反击时刻再核实一次。
		await frame(tick+Score.REFLECT+.003)
		var mark=p.hd.impact_point
		check(is_zero_approx(mark.z) or mark.x<.4,"无人反击却在敌方落光 "+str(mark))
	if late>=0:
		var due=s.last_attack.get("deferred_hit",{})
		check(due.get("index",-1)==late and due.get("loss",0)==12 and Form.hp(before,late)-Form.hp(s,late)==2+12,"领队应先受2墨，再受两张噩梦挥手各6伤")
		var event=p.board._events.back()
		check(event.changes.any(func(a):return a.i==counter and a.hp<0 and is_equal_approx(a.beat,Score.REFLECT)),"反击未指向后排")
		check(event.changes.any(func(a):return a.i==late and a.hp==-12 and is_equal_approx(a.beat,Score.NEXT_HIT)),"留牌没有分开显示")
		await frame(tick+Score.NEXT_HIT-.012)
		check(p.hd._strike_slot==counter,"留牌抢了反击的落点")
		await frame(tick+Score.NEXT_HIT+.003,"held")
		pulse(late,"留牌")
		check(p.hd.duel.hits.any(func(a):return a.style=="dot" and a.index==late),"开轮穿盾轨迹")
	await frame(tick+1.4)
	silent("轮末余光结束")

func guard(level:int,legacy:bool=false):
	await setup(1,0,false,level,true,legacy)
	await play(1,-1)
	await play(2,-1)
	check(p.fight.s.block==6+3+(3 if level==4 else 0),"稳舵6盾，值夜3盾，狂澜装配黄铜哨")
	var hp=p.fight.s.hp
	var bypass=0
	await finish(Score.FOE_HIT,bypass>0,0)
	check(hp-p.fight.s.hp==bypass,"护盾充足时首击仍失血")
	check(p.fight.s.last_attack.get("pierced",0)==bypass,"错误的绕盾战报")

func expiry(team:bool):
	# 螺甲武士的 8 盾随招式自然消失，双敌还有 4 援盾。这次没有反击。
	await setup(0,2,team)
	var aid=4 if team else 0
	await play(1,-1)
	await play(1,-1)
	check(p.fight.s.foe_block==8+aid,"敌盾未保留到轮末")
	await finish(Score.FOE_HIT+(Score.FORMATION+.036 if team else 0.),team,-1,-1,false,team)
	check(p.fight.s.foe_block==aid and p.fight.s.last_attack.reflected==0,"退盾误算反击")

func run():
	if DisplayServer.get_name()=="headless":
		printerr("命中光效需要真实渲染器")
		quit(2)
		return
	var args=OS.get_cmdline_user_args()
	if args:
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	vp=SubViewport.new()
	vp.size=Vector2i(1600,900)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	p=Desk.new()
	vp.add_child(p)
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.size=vp.size
	p.t=2.
	for hero in [0,2,3]:
		await setup(hero,0)
		if hero==0:await cancel()
		await play(0,0)
		if hero==0:await finish(Score.FOE_HIT,true)
	await guard(1,true)
	await guard(1)
	await guard(4)
	await expiry(false)
	# 缺版本号的旧航程仍先亮破盾，再亮受击。
	await setup(0,0,false,1,true,true)
	await play(1,-1)
	await finish(Score.FOE_HIT+.036,true)
	touch=true
	vp.size=Vector2i(844,390)
	p.size=vp.size
	await expiry(true)
	for hero in [0,2,3]:
		await setup(hero,30,true)
		if hero==0:await cancel()
		await play(0,1 if hero==0 else 2)
	# 值夜+得4盾并打断领队，后排连打两段各3，反击须去第二个站位。
	await setup(1,19,true)
	await play(2,-1)
	check(p.fight.view().per_hit==0 and p.fight.s.target==0,"未打断领队")
	await finish(Score.FOE_HIT+Score.FORMATION,true,1,-1,true)
	# 同档再加一张潮，截掉后排一段并全挡。
	await setup(1,19,true)
	await play(2,-1)
	await play(1,-1)
	await finish(Score.FOE_HIT+Score.FORMATION,false,1)
	# 砚璃以点梦开场，月纱、穿风针凑三色，刺墨接戳。反击打后排，留在手里的两张噩梦挥手命中领队。
	await setup(2,19,true)
	for id in ["2_02","2_01","2_54","2_00"]:
		var index=p.fight.s.hand.find(id)
		if not check(index>=0 and p.fight.can_use(index),"展示牌组未抽到可用的 "+id):break
		p.act("hand",index)
		await frame(p.t+.19)
		p.act("play")
		await frame(p.t+1.4)
	check(p.fight.view().per_hit==0 and p.fight.s.target==0,"未打断领队")
	await finish(Score.FOE_HIT+Score.FORMATION,false,1,0)
	await setup(3,0,false,1,false)
	await play(0,0)
	await finish(Score.FOE_HIT,true)
	vp.queue_free()
	await process_frame
	print("命中光效 ",scenes," 场，",frames," 帧，",checks," 项，",errors," 失败")
	quit(int(errors>0))
