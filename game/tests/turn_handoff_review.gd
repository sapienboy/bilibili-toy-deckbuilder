extends "res://tests/interaction_review.gd"
## 换轮的时钟用秒。单击 .260，三连 .260/.325/.390，三只各一下 .260/.350/.440。
## 普通单击最迟 .380 能选牌，群敌 .580。末击偏晚时只给整手发牌留至少 .076 秒。
## 验收下限前 1 毫秒和下限后 1 毫秒的真实点按。低动效不排发牌，不额外等候。
## 首战走平潮 17。换幕在实战规则下定位到两条血线，用测试血量隔离落点，不计入过关。
## 旧战况示例沿用命中测试的种子 5，先出一张防牌。破盾后 .036 秒才受击。
## 直接打空与反伤打空分别检查，反伤必须在旧形态落地，倒地演出结束再交接。
## godot --path game --audio-driver Dummy --script res://tests/turn_handoff_review.gd -- <目录>
const Life=preload("res://scripts/boss_life.gd")
const Formation=preload("res://scripts/formation.gd")
const Slots=preload("res://scripts/save_slots.gd")

class Fan extends "res://scripts/hand_motion.gd":
	var seats=[]
	var upper=1000.
	func paper(host,center:Vector2,angle:float,factor:float):
		var size=host.board.hand_size(host)
		var up=Vector2(-size.x if angle>=0 else size.x,-size.y)*.5
		upper=minf(upper,center.y+up.rotated(angle).y*factor)
		super.paper(host,center,angle,factor)
	func sync(host,board,data:Dictionary,animate:bool):
		seats.clear()
		upper=1000.
		super.sync(host,board,data,animate)
	func apply(host,slot:Dictionary,held:bool):
		super.apply(host,slot,held)
		seats.append(slot.duplicate())

var fan:Fan
var mark=0.

func before(now:float,label:String=""):
	var saved=p.fight.save_data()
	await frame(label,mark+now-p.t)
	check(saved==p.fight.s,"显示改变了已经结算的战况")

func init_board():
	p.release_pointer()
	p._modal_stack.clear()
	p._battle_result.clear()
	p._until=0.
	p._flash_until=-1.
	p._transition=-1.
	p._touch_mode=false
	p._motion=true
	p.modal=""
	p.screen="run"
	p.selected=-1
	p.crew=0
	p.difficulty=1
	p.v=p.make_voyage()
	p.fight=p.make_fight()
	fan=Fan.new()

func arrange(enemy:int,group:bool=false,many:bool=false,motion:bool=true,legacy:bool=false):
	init_board()
	p._motion=motion
	p.v.start(0,1,17)
	move(Vector2(1,1))
	for i in 3:
		var opt=p.v.info().options.front()
		check(p.v.act(opt.action,opt.arg),"第一片海的首战未开启")
	var d=p.v.d
	check(d.stage=="battle" and d.page.enemy==1,"首站锚点改变")
	if enemy!=1:
		d.page.enemy=enemy
		d.page.elite=enemy>=30
		if group:d.page.formation=Formation.lineup(d.map_id,enemy,d.page.elite)
	if legacy:
		d.erase("rules")
		d.page.battle_seed=5
	p.enter_stage()
	p.board.sheets=fan
	if many:
		p.fight.s.extra=5
		p.fight._previews.clear()
	await frame("",.35)
	await frame("",1.4)
	check(p.words.has("第 1 回合") and pos("hand",0).x>0,"起手不完整")

func poised(label:String):
	spot=label
	mark=p.t
	var turn=p.fight.s.turn
	key(KEY_E)
	check(p.fight.s.turn==turn+1,"收手未在输入时结算")
	check(p._checkpoint.get("fight",{})==p.fight.s,"自动档滞后于真实战况")

func concealed(turn:int):
	check(p.words.has("第 %d 回合"%turn) and not p.words.has("第 %d 回合"%(turn+1)),"上方回合号抢在最后一击前跳变")
	check(fan.seats.is_empty() and pos("hand").x<0 and p.board.lift_index==-1,"命中前偷发下一轮的牌")
	check(not p.words.has("手牌已用完"),"轮末夹进一帧空手提示")

func counter_figures()->int:
	var digits=p.board.figures.active(p.t,true)
	return digits.filter(func(m):return m.slot==0 and m.loss==5 and not m.guard and m.has("origin") and m.origin.x>800.).size()

func guard_visible(amount:int)->bool:
	return p.texts.any(func(row):return row[0]==str(amount) and row[1].get_center().x>1510 and row[1].get_center().y<135)

func real():
	await arrange(1)
	poised("real")
	var settled=p.fight.save_data()
	check(settled.last_attack.hits==2 and settled.last_attack.loss==10,"双击样本改变")
	var world=Slots.decode(p,p._checkpoint)
	if world.is_empty():
		check(false,"真实首战在出招时不能读档")
		return
	check(world.fight.s==settled,"存进了上一回合的手牌")
	await before(.26)
	concealed(1)
	await before(.324,"double")
	concealed(1)
	check(p._resume_world(world),"途中续航失败")
	await frame("resume",.26)
	check(p.fight.s==settled and p.words.has("第 2 回合") and p.board.sheets._starts.is_empty(),"读档重播旧手或旧招")
	click("hand",0)
	check(p.selected==0,"续读后第一张点不中")

func ordinary(title:String,who:int,hit:int,last:float,ready:float,many:bool=false,touch:bool=false):
	await arrange(who,who==30,many)
	poised(title)
	var settled=p.fight.save_data()
	var sent=0
	for source in settled.last_attack.actions:sent+=source.hits
	check(hit==sent and p.board._events.size()==1,"确实完成每一次出手")
	check(absf((p._until-mark)-ready)<.0001,"输入锁偏离设计 "+str(p._until-mark))
	await before(.14,title+"_windup")
	concealed(1)
	check(fan.upper>=589.99 and fan.upper<900.,"轮末收回的牌盖住了战斗")
	await before(last-.001,title+"_contact")
	concealed(1)
	await before(last+.029,title+"_draw")
	check(p.words.has("第 2 回合") and not fan.seats.is_empty(),"末击后迟迟看不到新回合")
	check(fan.seats.any(func(s):return s.zoom>0 and s.zoom<1.),"发牌少了中间过程")
	for seat in fan.seats:
		var extent=absf(sin(seat.angle))*seat.face.size.x+absf(cos(seat.angle))*seat.face.size.y
		check(seat.face.get_center().y-.5*extent*seat.zoom>=589.99,"补牌弧线压住战斗落点")
	await before(ready-.001)
	check(pos("end").x<0,"手牌没落稳，结束回合已提前亮起")
	click("hand",0,touch)
	check(p.selected==-1 and p.pointer_id==-2,"尚未落位便响应按下")
	await before(ready+.001,title+"_ready")
	check(pos("end").x>0,"输入开放后结束回合未亮起")
	check(p.fight.s==settled and p.fight.s.hand.size()==(10 if many else 5),"手牌数量或状态改变")
	check(fan._starts.is_empty() and fan.seats.all(func(s):return is_equal_approx(s.zoom,1.)),"输入刚开放时还未摆好")
	if many:key(KEY_0)
	else:click("hand",0,touch)
	var choice=9 if many else 0
	check(p.selected==choice and p.fight.s==settled,"首个点按被吞、点错或误出")
	await frame("",.04)
	key(KEY_ENTER)
	if who==30:
		# 三人敌阵首招塞来湿信。第一格能点开看，不能打。下一格才是可出的牌。
		check(settled.hand[0]=="wet" and not p.fight.can_use(0) and p.fight.s==settled,"湿信被打出或抢走一次行动")
		await frame("",.04)
		click("hand",1,touch)
		check(p.selected==1 and p.fight.can_use(1) and p.fight.s==settled,"湿信旁的首张牌不能选")
		key(KEY_ENTER)
	check(p.fight.s.total_played==settled.total_played+1,"第二次输入没有恰好打出一张")

func split():
	await arrange(0,false,false,true,true)
	var pick=p.fight.s.hand.find("0_01")
	if pick<0:
		check(false,"旧战况缺少防牌")
		return
	click("hand",pick)
	await frame("",.1)
	key(KEY_ENTER)
	await frame("",.6)
	check(p.fight.s.block>0,"未垫盾")
	poised("crack")
	check(p.fight.s.last_attack.loss>0,"未破盾失血")
	await before(.295)
	concealed(1)
	await before(.297)
	check(p.words.has("第 2 回合") and not fan.seats.is_empty(),"迟于破盾失血仍未发牌")
	await before(.381)
	click("hand",0)
	check(p.selected==0,"破盾另加了无谓等待")

func quiet():
	await arrange(1,false,false,false)
	poised("low_motion")
	await before(.002,"still")
	check(p.words.has("第 2 回合") and p.board._events.is_empty() and fan._starts.is_empty() and fan._out.is_empty(),"低动效仍延迟更新")
	key(KEY_1)
	check(p.selected==0,"关闭动效后仍有多余输入锁")

func curtain(early:bool,counter:bool):
	init_board()
	p.crew=1
	p.difficulty=5
	p.v.start(1,5,651)
	var d=p.v.d
	d.history=[1,2,5]
	d.chapter=3
	d.map_id=5
	d.keepers=[11,12,13,14,15,16]
	d.letters=["守灯","放海","归岸"]
	d.upgrades=3
	d.light=true
	d.seen_events=[16]
	d.talent=0
	d.awakening=1
	p.v._fourth()
	move(Vector2.ONE)
	for opt in [["voy_last_path",1],["voy_last_rest",0],["voy_last_knock",0]]:
		check(p.v.act(opt[0],opt[1]),"进门操作不符")
	p.fight.start(d,d.page.enemy,false,d.page.battle_seed)
	var s=p.fight.s
	var first=2 if counter else 1
	if counter:
		s.foe_hp=Life.reserve(s)
		check(p.fight.end_turn() and s.phase==2,"第二幕开场")
	var round_no=s.turn
	s.resource=5 if counter else 0
	s.foe_block=0
	s.foe_hp=Life.reserve(s)+5
	s.block=100 if counter else 0
	var cap=Life.readout(s).cap
	if not counter:
		s.hand[0]="1_00"
		check(p.fight.play(0) and Life.down(s),"先打空这一管")
	p.fight._previews.clear()
	var hp=s.hp
	var reveal=1.25 if counter else .49
	check(p.fight.view().phase_warning!=counter,"交接前时点")
	p.board=preload("res://scripts/battle_view.gd").new()
	p.board.sheets=fan
	await frame("",.6)
	poised(("early_skip" if early else "curtain") if counter else "ordinary_curtain")
	var settled=p.fight.save_data()
	check(settled.phase==first+1 and settled.hp==hp,"换幕未真实结算")
	var stage=p.board._curtain
	check(absf(stage._starts-mark-reveal)<.00001 and absf(stage._ends-mark-reveal-1.04)<.00001,"旧形态未完整倒地或换幕时长不符")
	check(settled.last_attack.reflected==(5 if counter else 0),"两种收手的反击样本不符")
	await before(.110)
	if early:key(KEY_1)
	await before(.255)
	concealed(round_no)
	check(p.board._actor_pose.target.phase==first and p.selected<0 and not p.board._events.is_empty(),"请求跳幕吞掉了命中或误出牌")
	await before(.488,spot+"_before")
	concealed(round_no)
	check(p.board._actor_pose.target.phase==first,"换幕前把模型换成下一幕")
	check(guard_visible(0),"下一幕的起手盾抢在旧幕显示")
	var following="落款" if counter else "涂日"
	var old_visible="涂日  2/3" if counter else "下轮起身"
	check(p.words.has(old_visible) and (following+"  ") not in "".join(p.words),"当前动作还在收势，题签已跳到下一幕")
	if counter:
		check(p.words.has("28×2") and not p.words.has("22"),"下一击尚未到，预告已经换了")
		await before(.497)
		check(counter_figures()==0 and not p.words.has("-5") and p.words.has("5 / %d"%cap),"跳幕提前扣除了反击血量")
		await before(.510,spot+"_hit")
		concealed(round_no)
		check(stage.prior_form(p.t) and counter_figures()==1 and p.words.has("0 / %d"%cap),"旧形态未接到实际反击")
		await before(.530,spot+"_recoil")
		check(p.words.has("反击") and not p.words.has("反击 5") and p.board._actor_pose.target.phase==first,"反击过早收势或重复报数")
		check(p.texts.filter(func(a):return a[0].begins_with("-") and a[1].get_center().x<800. and a[1].position.y<580).is_empty() and counter_figures()==1 and not p.words.has("-5") and guard_visible(0),"全挡时误报失血、反击重复或混入起手盾")
		await before(reveal-.019)
		check(p.words.has("倒地") and p.words.has("0 / %d"%cap) and guard_visible(0),"倒地未完就出现下一管的护盾")
	await before(reveal+.014,spot+"_after")
	check(p.board._curtain.active(p.t)!=early,"跳幕请求没有遵照这次输入")
	if not early:
		key(KEY_1)
		await frame("",.022)
	check(p.selected<0 and p.fight.s==settled,"跳幕键误出牌或重算")
	check(p.board._actor_pose.target.phase==first+1 and p.words.has("第 %d 回合"%(round_no+1)) and fan._starts.is_empty(),"揭幕未带回正确的新手牌")
	check(p.words.has("%s  %d/3"%[following,first+1]),"揭幕后的招式和阶段不符")
	check(guard_visible(28 if counter else 26),"揭幕后少了起手盾")
	key(KEY_1)
	check(p.selected==0 and p.fight.s==settled,"揭幕后无法立刻选牌")

func _cases():
	for dim in [Vector2i(1920,1080),Vector2i(2560,1440)]:
		prefix=str(dim.y)
		vp.size=dim
		p.size=dim
		await process_frame
		await real()
		await ordinary("one",0,1,.260,.380)
		await ordinary("three",9,3,.390,.466,false,true)
		await ordinary("company",30,3,.440,.580)
		await ordinary("ten",0,1,.260,.380,true)
		await split()
		await quiet()
		await curtain(dim.y==1080,true)
		await curtain(false,false)
