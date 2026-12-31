extends "res://tests/interaction_review.gd"
## 指定同一组对手与血盾，校对读招、试瞄、真实命中。展示用战况不计入航程成绩。
const Form=preload("res://scripts/formation.gd")

func _ready_pair(main:int,hp:int,guard:int=0,motion:bool=true):
	spot="pair-%d-%d"%[main,hp]
	p.release_pointer()
	p._modal_stack.clear()
	p._battle_result.clear()
	p._until=0.
	p._flash_until=-1.
	p._transition=-1.
	p._touch_mode=false
	p.modal=""
	p.screen="run"
	p.selected=-1
	p.crew=1
	p.difficulty=1
	p.v=p.make_voyage()
	p.fight=p.make_fight()
	p.v.start(1,1,2029)
	for i in 3:
		var opt=p.v.info().options.front()
		check(p.v.act(opt.action,opt.arg),"无法进入第一战")
	var d=p.v.d
	d.map_id=1 if main==9 else 2
	d.floor=5
	d.page.enemy=main
	d.page.elite=false
	d.page.formation=Form.lineup(d.map_id,main,false)
	d.page.battle_seed=23873
	p._motion=false
	p.enter_stage()
	if main==9:p.fight.end_turn()
	var state=p.fight.s
	state.foe_hp=hp
	state.foe_block=guard
	if hp==0:state.target=1
	p.fight._previews.clear()
	p.intel.clear()
	move(Vector2.ONE)
	await frame("",.04)
	p._motion=motion
	await frame("",1.4)

func _look(index:int,touch:bool=false):
	if touch:click("intent",index,true)
	else:move(pos("intent",index))
	await frame("",.02)
	await frame("",.24)

func _inspect_pair(touch:bool):
	await _ready_pair(9,12)
	var stable=p.fight.save_data()
	var current=p.fight.view()
	check(current.targets[1].crossfire.spill==4 and p.words.has("挡12"),"挡伤量")
	await _look(1,touch)
	await frame("volley",.03)
	for copy in p.texts:
		if "前排" in copy[0] or "对你造成" in copy[0]:
			check(not copy[1].intersects(p.board._aim.link_area),"拆招遮住了拦截数值")
	var full="".join(p.words)
	check("对你造成4点伤害" in full and "前排挡下12点" in full,"穿舷详情")
	if touch:click("intent",1,true)
	move(Vector2.ONE)
	await frame("",.13)
	var origin=pos("hand",2)
	button(origin,true,touch)
	for n in [1,0]:
		var slot=p.board._aim.slots[n]
		var destination=slot.hits[0].get_center()*p.zoom+p.offset
		move(destination,touch)
		await frame("",.07)
		check(p.board._forecast.get("target",-1)==n,"拖牌试瞄目标")
		check(p.fight.view().targets==current.targets and "挡12" in p.words,"试瞄改招")
	move(origin,touch)
	button(origin,false,touch)
	await frame("",.13)
	check(stable==p.fight.save_data(),"拖回后改变手牌")
	await _ready_pair(8,9)
	await _look(1,touch)
	await frame("thread",.02)
	check("前排先倒下" in "".join(p.words) and "+6" in p.words,"反缝详情")
	await _ready_pair(8,0)
	check(p.words.has("自伤"),"回针没有自身受损标记")

func _land(main:int,hp:int,label:String):
	await _ready_pair(main,hp)
	var time=p.t
	var stable=p.fight.save_data()
	key(KEY_E)
	var settled=p.fight.save_data()
	check(settled!=stable,"结束回合未提交")
	for dt in [.38,.45,.52,.581,.83,1.46]:
		var capture=label+str(roundi(dt*1000)) if dt in [.38,.45,.52] else ""
		await frame(capture,time+dt-p.t)
		var tracks=p.hd.duel.hits
		if dt==.38:
			var expected="crossfire" if main==9 else "backstitch"
			var slot=1 if hp==0 else 0
			var strike=tracks.filter(func(line):return line.style==expected)
			check(not strike.is_empty(),"武器特效没有进入战场 "+expected)
			if not strike.is_empty():
				check(strike[0].target.distance_to(p.board._aim.slots[slot].aim)<1.,"光效偏离命中目标")
		if dt==.52 and main==9:
			var past=tracks.any(func(line):return line.get("remainder",false))
			check(past==(hp<16),"穿透或全挡轨迹错误")
		if dt==1.46:check(not p.hd.duel.active,"交接后轨迹未消失")
		check(p.fight.save_data()==settled,"画面改变结算")
	await _ready_pair(main,hp,0,false)
	key(KEY_E)
	await frame("",.01)
	check(p.fight.save_data()==settled,"低动效改动战果")
	check(not p.hd.duel.active and p.board._events.is_empty(),"关闭动效仍在等待")

func _cases():
	for resolution in [Vector2i(1920,1080),Vector2i(2560,1440)]:
		prefix=str(resolution.x)
		vp.size=resolution
		p.size=resolution
		await process_frame
		await process_frame
		await _inspect_pair(false)
	for device in ["tablet","phone"]:
		await display_case(device)
		await _inspect_pair(true)
	await display_case("wide")
	await _land(9,12,"cross")
	await _land(9,19,"block")
	await _land(8,9,"heal")
	await _land(8,0,"snap")
