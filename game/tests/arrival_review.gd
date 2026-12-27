extends SceneTree
## godot --path game --audio-driver Dummy --script res://tests/arrival_review.gd -- <目录>
## 可指定演出的独立随机源。战斗、旅程、手牌和复战都走正式接口，存档仅存在内存中。
const Open=preload("res://scripts/arrivals.gd")
const Rig=preload("res://scripts/combat_pose.gd")
const Cast=preload("res://scripts/actor_light.gd")
const Form=preload("res://scripts/formation.gd")
const Slots=preload("res://scripts/save_slots.gd")
class Desk extends "res://scripts/main.gd":
	var memory={}
	func _write(path,data):
		memory[path]=JSON.stringify(data,"",false,true)
		return true
	func _read(path):
		if memory.has(path):return JSON.parse_string(memory[path])
		return {"muted":true} if path==SETTINGS else {}
	func _erase_backup():pass

var vp:SubViewport
var p:Desk
var out=""
var spot=""
var passes=0
var failures=0
var captures=0
var rolls={}
var sheets=[]

func _initialize():call_deferred("run")

func check(ok:bool,note:String)->bool:
	if ok:passes+=1
	else:
		failures+=1
		if failures<15:printerr("FAIL ",spot," ",note)
	return ok

func save(image:Image,name:String):
	if out.is_empty():return
	if check(image!=null and image.save_png(out.path_join(name+".png"))==OK,"未保存 "+name):captures+=1

func frame(now:float,name=""):
	var state=p.fight.save_data()
	var voyage=p.v.save_data()
	p.t=now
	p.queue_redraw()
	await RenderingServer.frame_post_draw
	check(state==p.fight.s and voyage==p.v.d,"演出改变手牌或航程")
	if name and out:save(vp.get_texture().get_image(),name)

func press(keyboard:bool,slot:int=-1,keycode:int=KEY_1):
	var e
	if keyboard:
		e=InputEventKey.new()
		e.keycode=keycode
	else:
		e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.position=Vector2(790,285)*p.zoom+p.offset
		if slot!=-1:
			var target=p.hits.filter(func(hit):return hit[1]=="hand" and hit[2]==slot)
			if not check(not target.is_empty(),"缺少手牌点击范围"):return
			e.position=target[0][0].get_center()*p.zoom+p.offset
	e.pressed=true
	vp.push_input(e,true)
	e.pressed=false
	vp.push_input(e,true)

func start(h:int,id:int,zone:int,form:int=0,squad:bool=false,motion:bool=true):
	spot="%d/%d/%d"%[h,id,form]
	p.release_pointer()
	p._modal_stack.clear()
	p._battle_result.clear()
	p.screen="run"
	p.modal=""
	p._motion=motion
	p._touch_mode=true
	p.crew=h
	p.difficulty=1
	p.v.start(h,1,5)
	var d=p.v.d
	d.map_id=zone
	d.chapter=1+floori(zone/2.)
	d.stage="battle"
	var elite=id in range(30,48)
	d.page={"kind":"battle","battle_seed":5,"enemy":id,"elite":elite}
	if squad:d.page.formation=Form.lineup(zone,id,elite)
	p.enter_stage()
	p.board._cast.arrivals._rng.seed=rolls[form]
	await frame(p.t+.02)

func rig():
	spot="足底和手腕"
	var entry=Open.new()
	for h in Cast.STEP_CUTS:
		for cut in Cast.STEP_CUTS[h]:
			if cut.is_empty():continue
			var polygon=PackedVector2Array()
			for k in range(0,cut.size(),2):polygon.append(Vector2(cut[k],cut[k+1]))
			check(Geometry2D.triangulate_polygon(polygon).size()==(polygon.size()-2)*3,"靴子切片缝线不闭合")
	check(Open.DURATION>=.55 and Open.DURATION<=.85,"耗时")
	for seed_no in 96:
		entry._rng.seed=seed_no
		entry.enter({},0.,true)
		rolls[entry.variation]=seed_no
		if rolls.size()==4:break
	if not check(rolls.size()==4,"随机取样少于四套"):return
	for h in 4:
		var paths=[]
		for style in 4:
			entry._rng.seed=rolls[style]
			entry.enter({},0.,true)
			var path=[]
			var basis=Rect2(240,215,300,300)
			var reference=Rect2(900,200,320,320)
			var role={"hero":h,"enemy":0}
			for i in 49:
				var t=i*Open.DURATION/48.
				var hero=Rig.hero(basis,h,t,true,Vector4.ZERO,false)
				var other=Rig.foe(reference,0,1,t,true,Vector4.ZERO,false)
				var rest=hero.duplicate()
				entry.pose(t,role,hero,other,false,basis,reference)
				var grip=hero.tool*Rig.mark(hero.box,Rig.HAND[h])
				if h!=2:check(hero.grip.distance_to(grip)<.01,"武器脱手")
				if h==1:check(hero.hook.distance_to(hero.lantern*Rig.mark(hero.box,Vector2(54,146)))<.01,"提灯脱钩")
				check(hero.tip.distance_to(hero.tool*Rig.mark(hero.box,Rig.TIP[h]))<.01,"锋尖错位")
				if h!=2:
					var front=hero.knee*Rig.mark(hero.box,Rig.BOOT[h])
					var back=hero.get("heel",hero.root)*Rig.mark(hero.box,Rig.HIND[h])
					check(maxf(front.y,back.y)<=500.2,"脚穿入地面")
				if i==24:
					var c=entry.cues(t,{"player":hero})
					if not check(c.path.size()==7 and c.grips.size()==7,"七点采样不足"):return
					# Repaint seven absolute times independently. A trail
					# must not depend on the last displayed frame or FPS.
					for k in 7:
						var then=t-.14*(6-k)/6.
						var pose=Rig.hero(basis,h,then,true,Vector4.ZERO,false)
						var foe=Rig.foe(reference,0,1,then,true,Vector4.ZERO,false)
						entry.pose(then,role,pose,foe,false,basis,reference)
						var tip=pose.lamp if h==1 else pose.tip
						check(tip.distance_to(c.path[k])<.01 and pose.grip.distance_to(c.grips[k])<.01,"旧帧尖端/握点偏移")
					if h==2:check(c.tip.distance_to(c.face)>c.face_radius+22.,"灯母遮脸")
				if i==47:check(hero.tip.distance_to(rest.tip)<1.,"最后一帧跳回")
				if i==48:
					check(hero==rest,"落位改变原待机")
					check(entry.cues(t,{"player":hero}).is_empty() and entry.enemy_cues(t,role,{"target":other}).is_empty(),"滞留的轨迹")
				path.append(hero.body)
			for prev in paths:
				var gap=0.
				for i in path.size():gap=maxf(gap,prev[i].distance_to(path[i]))
				check(gap>60.,"重复路径")
			paths.append(path)
	var kinds={}
	for id in Rig.ROSTER:
		kinds[Open.family(id)]=true
		for t in [.1,.34,.68,.99]:
			var enemy=Rig.foe(Rect2(949,193,355,355),id,1,t,true,Vector4.ZERO,false)
			var idle=enemy.duplicate()
			Open._place_enemy(enemy,id,t,false)
			check(enemy.fire.distance_to(enemy.root*Rig.mark(enemy.box,enemy.local))<.01,"施力点未跟随 %d"%id)
			if t==.99:check(enemy.body.distance_to(idle.body)<.5,"敌人落位 %d"%id)
	check(kinds.size()>=6,"敌人少于六类")

func gallery():
	for i in 2:sheets.append(Image.create(4*456,4*270,false,Image.FORMAT_RGB8))
	for h in 4:
		var foe=[0,10,3,1][h]
		var deal={}
		for n in 4:
			await start(h,foe,[0,3,2,0][h],n)
			var arrival=p.board._cast.arrivals
			check(p.hd.running and arrival.active(p.t) and arrival.variation==n,"实机未播指定动作")
			if n==0:deal=p.fight.save_data()
			else:check(p.fight.s==deal,"切换演出影响开局")
			var now=p.t
			var first=p.board._actor_pose.player.body
			var other=p.board._actor_pose.target.body
			for i in 2:
				await frame(now+Open.DURATION*[.35,.61][i])
				check(p.board._events.is_empty() and p.hd.impact_point.z<=.001,"入场误报出招或受击")
				check(p.hd.duel.vertices>0 and p.hd.duel.hits.is_empty(),"入场笔触缺失或被登记为命中")
				if not out:continue
				var source=Rect2i(Vector2i(p.offset+Vector2(37,146)*p.zoom),Vector2i(Vector2(684,405)*p.zoom))
				var cell=vp.get_texture().get_image().get_region(source)
				cell.resize(456,270,Image.INTERPOLATE_LANCZOS)
				cell.convert(Image.FORMAT_RGB8)
				sheets[i].blit_rect(cell,Rect2i(Vector2i.ZERO,cell.get_size()),Vector2i(n,h)*cell.get_size())
			await frame(now+.81)
			check(p.hd.duel.vertices==0 and p.hd.duel.hits.is_empty(),"入场光轨残留")
			check(not arrival.active(p.t) and not p.board._waiting_entry,"入场不结束")
			check(first.distance_to(p.board._actor_pose.player.body)>58.,"角色未换位")
			check(other.distance_to(p.board._actor_pose.target.body)>125.,"敌人未换位")
	for i in 2:save(sheets[i],"couriers_"+str(i+1))

func lineup():
	await start(3,30,0,0,true)
	var a=p.board._cast.arrivals
	var now=p.t
	if not check(p.board._aim.group and p.board._aim.slots.size()==3,"三敌人实景"):return
	var seats=[]
	var initial=[]
	for node in p.board._aim.slots:
		seats.append(node.plate)
		initial.append(node.pose.b.position.x-node.rect.position.x)
		check(a._order[node.record.id]==node.i,"出场排位")
		var mark=a.enemy_cues(now,node.actor,node.pose)
		check(mark.age<0 and is_equal_approx(mark.foot.y,node.ground),"入场前敌人踩地过早或离地")
	await frame(now+.14)
	for node in p.board._aim.slots:
		var travel=initial[node.i]-node.pose.b.position.x+node.rect.position.x
		# The leader is moving. The last member is still on its mark, apart
		# from a subpixel change in the ordinary idle sway.
		if node.i==0:check(travel>24.,"领队没有先行")
		if node.i==2:check(absf(travel)<2.,"最后一名没有错峰")
	await frame(now+.34,"squad")
	for node in p.board._aim.slots:
		check(node.plate==seats[node.i],"入场移动了名牌")
		check(node.aim.distance_to(node.pose.target.body)<.01,"目标未跟随本人")
	for i in 3:
		await frame(now+.43+.082*i,"squad_contact" if i==1 else "")
		for node in p.board._aim.slots:
			var mark=a.enemy_cues(p.t,node.actor,node.pose)
			check((mark.age>=0)==(node.i<=i),"领队与后排没有分步着地")
	await frame(now+.84)
	for node in p.board._aim.slots:
		var expected=Rig.foe(node.rect,node.record.id,1,p.t,true,Vector4.ZERO,false,true)
		check(expected.body.distance_to(node.pose.target.body)<.01,"组员落点错误")
	await start(1,30,0,1)
	await frame(p.t+.29,"elite")
	press(false)
	check(not p.board._cast.arrivals.active(p.t),"点击没有跳过")
	await frame(p.t+.01)
	check(not p.board._cast.arrivals.active(p.t),"点击后重播")
	await start(2,19,1,3,true)
	await frame(p.t+.29,"wing")
	press(true)
	check(p.selected==0 and not p.board._cast.arrivals.active(p.t),"跳过吞掉选牌按键")
	await frame(p.t+.05)
	check(p.board._aim.slots.size()==2,"两人组")
	await start(0,0,0)
	await frame(p.t+.03)
	press(true)
	check(p.selected==0 and not p.board._cast.arrivals.active(p.t),"开战0.05秒数字键未选中首牌")
	await start(0,0,0)
	await frame(p.t+.03)
	var card=p.fight.s.hand[0]
	press(false,0)
	check(p.selected==0 and not p.board._cast.arrivals.active(p.t),"开战0.05秒点击未选中首牌")
	press(true,-1,KEY_ENTER)
	if not check(p.board._events.size()==1 and p.board._events[0].played==card,"跳过后立即出牌失败"):return
	var event=p.board._events[0]
	await frame(event.time+event.hit_time*.73,"first_play")
	var tip=p.board._actor_pose.player.tip
	check(p.hd.duel.hits.any(func(hit):return hit.tip==tip and hit.points[-1]==tip),"跳过后武器动作与光轨脱节")

func keeper():
	await start(1,14,3,0)
	var old=p.board._curtain
	var a=p.board._cast.arrivals
	check(old.active(p.t) and not a.active(p.t),"首领演出前抢先登场")
	await frame(old._ends-.20,"keeper_intro")
	check(old.active(p.t) and a.variation==-1,"旧幕中开始第二次演出")
	await frame(old._ends+.01)
	var now=p.t
	check(not old.active(now) and a.active(now) and not p.board._waiting_entry,"没有承接首领演出")
	var before=p.board._actor_pose.target.body
	await frame(now+.24,"keeper")
	await frame(now+.79)
	var travel=before.distance_to(p.board._actor_pose.target.body)
	check(travel>20. and travel<95.,"守门人未落位或重新冲入画面")
	await frame(now+1.3)
	check(not old.active(p.t) and not a.active(p.t) and a._starts==now,"重复开幕")
	for keyboard in [false,true]:
		await start(0,16,5)
		check(p.board._curtain.active(p.t),"龙未开幕")
		press(keyboard)
		await frame(p.t+.01)
		check(p.selected==-1 and not p.board._curtain.active(p.t) and p.board._cast.arrivals.variation==-1,"跳过幕布误选牌或二次入场")
	for id in [0,11]:
		await start(1,id,0,0,false,false)
		await frame(p.t+.33)
		check(not p.board._curtain.active(p.t) and p.board._cast.arrivals.variation==-1,"低动效仍入场")
		p._motion=true
		await frame(p.t+.01)
		check(not p.board._cast.arrivals.active(p.t),"中途开启动效重播")

func go(action:String):
	p.t+=1.
	p.act(action)

func resume():
	spot="同档复战"
	p.release_pointer()
	p._motion=true
	# This assigned coast has a normal encounter on its first row.
	p.v.start(0,1,223)
	p.crew=0
	p.screen="run"
	p.modal=""
	var routes=p.v.info().options
	if not check(routes.size()==1 and not routes[0].has("enemy") and not routes[0].has("risk"),"起航只给一片海，不揭守门人"):return
	if not check(p.v.act(routes[0].action,routes[0].arg),"按来信启航"):return
	var token=p.v.info().options[0]
	check(p.v.act(token.action,token.arg),"选信物")
	var port=p.v.info().options.filter(func(o):return o.get("kind","")=="fight")
	check(port.all(func(o):return not o.has("enemy") and not o.has("formation")),"靠岸前不显示敌阵")
	if not check(not port.is_empty() and p.v.act(port[0].action,port[0].arg),"实战入口"):return
	p.enter_stage()
	check(p.fight.s.enemy==p.v.d.rows[0][port[0].arg].enemy,"靠岸后出现的是本泊位的对手")
	await frame(p.t+.01)
	check(p.board._cast.arrivals.active(p.t),"首次开战未播")
	var opening=p.fight.save_data()
	var voyage=p.v.save_data()
	var checkpoint=Slots.snapshot(p)
	var random_state=p.board._cast.arrivals._rng.state
	await frame(p.t+.28,"first_fight")
	check(p.board._cast.arrivals._rng.state==random_state,"每帧重抽入场")
	var after=Slots.snapshot(p)
	# Timestamps are taken from wall time, independently of p.t.
	checkpoint.erase("created")
	after.erase("created")
	check(after==checkpoint,"入场参数写进存档")
	go("home")
	go("resume")
	await frame(p.t+.02)
	check(p.screen=="run" and p.fight.s==opening and p.v.d==voyage,"续读未恢复原盘面")
	check(p.board._cast.arrivals.variation==-1 and not p.board._curtain.active(p.t),"首轮原样续读重播")
	go("end")
	check(p.fight.s.turn>1,"没有进入下一轮")
	go("home")
	go("retry_battle")
	if not check(p.modal=="retry","找不到重开确认"):return
	go("confirm_retry")
	await frame(p.t+.02)
	check(p.screen=="run" and p.fight.s==opening and p.v.d==voyage,"从头打改变开局")
	check(p.board._cast.arrivals.active(p.t),"从头打没有登场")
	await frame(p.t+.33)
	press(true)
	check(p.selected==0 and not p.board._cast.arrivals.active(p.t),"复战无法立刻选牌")

func run():
	rig()
	if DisplayServer.get_name()!="headless" and rolls.size()==4:
		var args=OS.get_cmdline_user_args()
		if args:
			out=args[0]
			DirAccess.make_dir_recursive_absolute(out)
		vp=SubViewport.new()
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		vp.size=Vector2i(1920,1080)
		root.add_child(vp)
		p=Desk.new()
		vp.add_child(p)
		p.set_process(false)
		p.set_anchors_preset(Control.PRESET_TOP_LEFT)
		p.size=vp.size
		p.t=2.
		await gallery()
		await resume()
		vp.size=Vector2i(2560,1440)
		p.size=vp.size
		await lineup()
		await keeper()
		vp.queue_free()
		await process_frame
	print("Arrivals ",passes," passed, ",failures," failures, ",captures," sheets")
	quit(1 if failures else 0)
