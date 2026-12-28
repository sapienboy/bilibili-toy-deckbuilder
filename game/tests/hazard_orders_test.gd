extends SceneTree
## 危招表的条件对照。以真实牌库起手，随后单独设置招式判定边界。
## 不在这里伪造胜负或结算状态，实际施放另由战斗脚本验收。
const Table=preload("res://scripts/hazard_orders.gd")
const Trial=preload("res://scripts/sea_trials.gd")
const Orders=preload("res://scripts/enemy_orders.gd")
const Foes=preload("res://scripts/foes.gd")
const Fight=preload("res://scripts/fight.gd")
var book=preload("res://scripts/book.gd").new()
var checks=0
var count=0
var errors=0

func check(ok:bool,why:String):
	checks+=1
	if ok:return
	if errors<15:printerr(why)
	errors+=1

func _entry(id:int,zone:int):
	var chapter=1+floori(zone*.5)
	var run={"chapter":chapter,"map_id":zone,"deck":book.starter(0),"relics":[],
		"hero":0,"hp":68,"max_hp":68,"wins":1,"difficulty":1,"floor":4,"rules":7}
	var f=Fight.new()
	f.start(run,id,id in range(30,48),5)
	var s=f.s
	s.erase("hazards")
	check(Table.forecast(s,book).is_empty(),"未启用时出现危招 "+str(id))
	s.hazards=true
	return s

func _state(s:Dictionary,met:bool):
	# Set each counter from what the player actually controls. In
	# particular, no test supplies exposure or elite_force as an input.
	match s.enemy:
		0,5,10,11,17,23:s.foe_block=0 if met else 8
		1,2:s.suits[2 if s.enemy==1 else 0]=int(met)
		4,29:s.heavy_count=int(met)
		6,25,42:s.stamps=[] if met else [0,1]
		8,20,36,103:
			var together=met if s.enemy!=20 else not met
			s.played_colors=[0,0] if together else [0,2]
			s.played=s.played_colors.size()
		9:s.last=1 if met else 0
		12,24,37:s.seen=[0,1,2] if met else [0]
		13:s.need=s.order.size() if met else 0
		14:s.played=s.ticks if met else s.ticks+1
		15,108,109:s.stars=0 if met else 2
		16,110,111:
			s.scales=0 if met else 1
			s.played=3
			s.seen=[0,2]
			s.art_used=true
		18:s.energy=0 if met else 1
		19,28:s.played_colors=[2,1] if met else [1,2]
		21,32:s.energy=int(met)
		22,33:s.played=2 if met else 3
		26:s.hand=s.hand.slice(0,2) if met else ["0_00","0_00","0_00"]
		27:s.played_colors=[0,2,1] if met else [1,2,0]
		30:s.block=s.foe_block if met else s.foe_block-1
		31:s.combos=1;s.stamps=[] if met else [1]
		34:s.impacts=3 if met else 2
		35,102:
			s.played=3
			s.last=Orders.thread(s) if met else (Orders.thread(s)+1)%3
			s.played_colors=[(s.last+1)%3,(s.last+2)%3,s.last] if met else [s.last,0,s.last]
		38:s.played_colors=[1] if met else [0]
		39:s.played=1+(s.turn+int(met))%2
		40:s.art_used=met
		41:s.hand=["0_00","0_01"] if met else ["0_00"]
		43:s.played_colors=[2,0,1] if met else [1,0,2]
		44:s.combo_strike=met
		45:s.last=(Orders.ban(s)+int(met))%3
		46:s.played_colors=[0,2,1] if met else [0,2,0]
		47:s.last=2 if met else 1
		100:s.impacts=s.phase+1 if met else s.phase+2
		101:s.cut=6;s.block=Orders.guard_target(s)-6-int(not met)
		104:
			s.played=2
			s.played_colors=[0,1] if met else [0,0]
			s.last=s.played_colors[-1]
		105:s.seen=[Orders.thread(s)] if met else []
		106:s.paid_sum=s.ticks+int(not met)
		107:s.played=1;s.energy=s.ticks+int(not met)

	# 手工铺出一个最接近达标的失败局面，再只补上差的那一步。
	match s.enemy:
		2:s.block=4
		8:s.paid_sum=2
		9:s.played_colors=[0,s.last]
		17,32:s.impacts=2
		19:s.played_colors=[2,1,0] if met else [2,1,2]
		22,33:
			s.played_colors=[0,1] if met else [0,1,2]
			s.paid_sum=2
		23:s.paid_sum=2
		24:s.played_colors=[0,1] if met else [1,0,1]
		26,29,41,42:s.played_colors=[1,0]
		27:s.played_colors=[0,1] if met else [0,2,1]
		35,45:s.seen=[0,1]
		38:s.played_colors=[1,2] if met else [0,1]
		39:
			s.played_colors=[0,1,2] if (s.turn%2==1)==met else [0,1]
		40:s.paid_sum=2
		47:s.played_colors=[0,s.last]
	if s.enemy in [9,19,22,23,24,26,27,29,38,39,41,42,47]:
		s.played=s.played_colors.size()
		if s.played:s.last=s.played_colors[-1]

func _inspect(s:Dictionary):
	var saved=s.duplicate(true)
	var row=Table.forecast(s,book)
	var name=str([s.enemy,s.phase,s.pturn])
	check(s==saved,"预告改动战斗 "+name)
	if row.is_empty():return false
	check(row.size()==5 and row.has_all(["kind","label","counter","met","wound"]),"返回字段 "+name)
	check(row.kind in ["lock","open","weak","clog","burn"] and row.label.length()==2 and not row.counter.is_empty(),"招名或解除方法 "+name)
	if row.kind in ["lock","clog"]:
		check(s.plan[3] not in ["tax","redthread","veil","frost","drain","bind","steal","mask","twins","stitch"],"同一招同时压手牌和补给 "+name)
	if row.wound:
		check(not row.met and "不失血" in row.counter,"挡住才能拆招 "+name)
	else:
		for answer in [false,true]:
			var fork=s.duplicate(true)
			_state(fork,answer)
			var hint=Table.forecast(fork,book)
			check(hint.get("met") == answer,"拆招边界 "+name+" "+str(answer)+" "+str(hint))
			if s.elite:check((Trial.elite_force(fork)==0)==answer,"与精英加力条件冲突 "+name)
			var counter=Foes.tactic(fork)
			if not counter.is_empty():
				check(counter.rule==hint.counter and counter.met==answer,"拆招文字与伤害判断不同 "+name)
				if counter.interrupt:check((Foes.attack(fork)==0)==answer,"打断结果 "+name)
	return true

func _initialize():
	var roster=[]
	var labels=[]
	for zone in 6:
		for id in book.foe_pool(zone)+book.elite_pool(zone)+book.boss_pool(zone):
			roster.append(id)
			var s=_entry(id,zone)
			var offered=false
			for phase in ([1,2] if book.is_boss(id) else [1]):
				s.phase=phase
				for step in [1,2,3]:
					s.turn=step+3*(phase-1)
					s.pturn=step
					s.plan=Foes.sequence(s,phase,step)
					s.foe_block=s.plan[2]
					if _inspect(s) and phase==1 and step<=2:offered=true
			if id not in Table.ROSTER:continue
			count+=1
			check(offered,"前两招都无压力 "+str(id))
			var label=Table.ROSTER[id][2]
			check(not labels.has(label),"重复招名 "+label)
			labels.append(label)
			s.foe_hp=0
			check(Table.forecast(s,book).is_empty(),"已死领队仍施招 "+str(id))
	check(count==Table.ROSTER.size() and roster.size()==60,"额外编号混进海图")
	check(Table.forecast({"enemy":112,"foe_hp":480,"hazards":true},book).is_empty(),"终战不走普通危招")
	print("Hazard orders ",count," / 60, ",checks," checks, ",errors," failures")
	quit(int(errors>0))
