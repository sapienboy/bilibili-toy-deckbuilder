extends SceneTree
## 同一种子、海域、先手的对照。人为设置的战斗状态只用于单招结算单测。
const Trial=preload("res://scripts/sea_trials.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/fight.gd")
const Foes=preload("res://scripts/foes.gd")
const Form=preload("res://scripts/formation.gd")
const Book=preload("res://scripts/book.gd")
const Gifts=preload("res://scripts/keeper_gifts.gd")
const FinalRoute=preload("res://scripts/fourth.gd")
const Mist=preload("res://scripts/mist_chart.gd")
const Orders=preload("res://scripts/enemy_orders.gd")
var book=Book.new()
var checks=0
var errors=0

func check(ok:bool,why:String):
	checks+=1
	if ok:return
	errors+=1
	if errors<=8:printerr("FAIL ",why)

func rig(h:int,rank:int,zone:int,id:int,team:bool=false,version:int=7):
	var elite=id in range(30,48)
	var d={"hero":h,"chapter":1+floori(zone/2.),"map_id":zone,"difficulty":rank,
		"hp":book.hero(h).hp,"max_hp":book.hero(h).hp,"deck":book.starter(h),"relics":[]}
	if team:d.formation=Form.lineup(zone,id,elite)
	if version==7:d.rules=7
	var f=Fight.new()
	f.start(d,id,elite,111)
	return f

func compare_foes(rank:int,version:int):
	for zone in 6:
		for id in book.foe_pool(zone)+book.elite_pool(zone)+book.boss_pool(zone):
			for team in ([false] if book.is_boss(id) else [false,true]):
				var reference=[]
				for hero in 4:
					var f=rig(hero,rank,zone,id,team,version)
					var s=f.s
					check(s.get("rules",6)==version,"进战规则版本不一致")
					var pre=f.save_data()
					var v=f.view()
					var row=[s.foe_max,s.foe_block,s.plan,s.sides,Foes.surge_guard(s),Foes.pursuit_rate(s),Trial.exposure(s),v.intent,v.mechanic,v.targets]
					if hero==0:reference=row
					else:check(reference==row,"同档敌方规则不同 "+str([hero,zone,id,rank]))
					check("首击穿盾" not in v.intent,"穿盾意图与行动不符 "+str(id))
					check(s==pre,"读意图修改战局")
					check((s.has("master"))==(rank==5),"变招开关不符")

func impact(rank:int,version:int):
	for hero in 4:
		for intercepted in [0,3,10,20]:
			var f=rig(hero,rank,0,0,true,version)
			var s=f.s
			var original=s.hp
			s.block=40
			s.cut=intercepted
			var hit=f._receive_hits(10,2,0)
			check(hit.count==2 and s.hp==original,"领队首段未被挡下 "+str([hero,rank,intercepted]))
			check(s.block==40-(20-intercepted) and s.cut==0,"截击、护盾重复扣减")
			f._receive_hits(10,1,1)
			check(s.hp==original and s.block==40-(30-intercepted),"同伴另算了穿盾")
		var f=rig(hero,rank,0,0,false,version)
		f.s.block=20
		f._receive_hits(2,1,0)
		check(f.s.taken==0 and f.s.block==18,"护盾没有按实际伤害抵扣")
		var v=Voyage.new()
		if version==7:v.start(hero,rank,111)
		else:v._start_chart(hero,rank,111)
		check(v.d.rules==version,"起航规则版本")
		check(v.d.difficulty==rank and v.d.gold==Trial.GOLD[rank] and v.d.max_hp==book.hero(hero).hp,"起航条件不一致")
		v._battle(11,false)
		check(v.finish_battle({"outcome":"win","hp":1,"enemy":11}) and v.d.hp==v.d.max_hp,"首领奖励前未回满生命")
		v.d.map_id=1
		for price in [Trial.MERCHANT[rank],Trial.LAMP[rank]]:
			check(v._price(price)==(price if version==7 else ceili(price*.8)),"选海旧档保留折扣，分海新档按原价")

func elite_moves():
	# 每行是同一招的失手和拆招状态。比的是在原有效果之外增添的整轮伤害。
	var cases=[
		[{"block":0},{"block":30}],
		[{"combos":0},{"combos":1}],
		[{"impacts":2,"energy":0},{"impacts":2,"energy":1}],
		[{"played_colors":[1,2,0],"paid_sum":2},{"played_colors":[1,2],"paid_sum":2}],
		[{"impacts":2},{"impacts":3}],
		[{"seen":[1,2],"last":1},{"seen":[1,2],"last":2}],
		[{"played_colors":[1,2]},{"played_colors":[1,1]}],
		[{"seen":[0,2]},{"seen":[0,1,2]}],
		[{"played_colors":[0,1]},{"played_colors":[1,0]}],
		[{"played_colors":[0,1]},{"played_colors":[0,1,2]}],
		[{"art_used":false},{"art_used":true}],
		[{"played_colors":[0,1],"hand":["0_01"]},{"played_colors":[0,1],"hand":["0_01","0_02"]}],
		[{"played_colors":[0,1,2],"stamps":[1]},{"played_colors":[0,1,2],"stamps":[]}],
		[{"played_colors":[1,2]},{"played_colors":[2,0,1]}],
		[{"combo_strike":false},{"combo_strike":true}],
		[{"seen":[0,2],"last":0},{"seen":[0,2],"last":2}],
		[{"played_colors":[0,1,0]},{"played_colors":[0,1,2]}],
		[{"played_colors":[0,0]},{"played_colors":[0,2]}],
	]
	for i in cases.size():
		var id=30+i
		var zone=floori(i/3.)
		for team in [true,false]:
			var first=rig(0,1,zone,id,team).s
			var previous=rig(0,1,zone,id,team,6).s
			check(Foes.elite_force(previous)==-1 and first.foe_max>previous.foe_max and first.foe_block>previous.foe_block,"旧精英误用新属性")
			if zone<2:
				check(Foes.surge_guard(first)==4 and Foes.surge_guard(previous)==0,"首章潮甲")
				check(Foes.pursuit_rate(first)==4 and Foes.pursuit_rate(previous)==0,"首章追击")
			for mode in 2:
				var s=first.duplicate(true)
				s.merge(cases[i][mode],true)
				# 同状态剥去新招式，保持属性、目标和当轮牌序完全相同。
				var baseline=s.duplicate(true)
				baseline.erase("rules")
				var added=(Foes.attack(s)-Foes.attack(baseline))*s.plan[1]
				var budget=[6,8,10][s.chapter-1]
				var expected=budget-budget%maxi(1,s.plan[1]) if mode==0 else 0
				check(added==expected,"精英反制 "+str([id,team,mode,added,expected]))
				check(Foes.elite_force(s)*s.plan[1]==added,"精英意图与伤害不符")
				check(not Trial.elite_opening(id).is_empty() and ("伤" in Foes.hint(s,book) or "打断整招" in Foes.hint(s,book)),"精英预告不全")
				check("穿盾" not in Foes.hint(previous,book),"旧版平潮精英穿盾")
				for level in range(1,6):
					s.difficulty=level
					check(Foes.elite_force(s)*s.plan[1]==expected,"精英额外伤害与拆招不符")
				s.difficulty=1
				check(("已加" in Foes.hint(s,book) or "可打断整招" in Foes.hint(s,book))==(mode==0),"精英首击描述错位 "+str(id))

func postage():
	# 同档只改变这轮送往台面的戳。用纯星排除盾、截击和击杀对追邮的干扰。
	for version in [6,7]:
		for count in [0,2,3,4,5,6]:
			var f=rig(0,1,0,31,false,version)
			for i in count:f._stamp(2)
			var paid=count>=3 and (version==6 or count%3==0)
			var now=f.view()
			check(Orders.paid_postage(f.s)==paid,"邮戳结算条件")
			check(("加攻" in now.next_intent)!=paid,"追邮预告与怒气不一致")
			check(("余戳" in now.mechanic)==(version==7),"旧追邮说明混入新规则")
			check("穿盾" not in now.intent and "穿盾" not in now.mechanic,"追邮不许穿盾")
			check(f.end_turn() and f.s.rage==int(not paid),"追邮未按预告加攻")
			check(f.s.energy==(3 if paid else 2),"伤到生命时才锁能")
	var guarded=rig(0,1,0,31)
	guarded.s.block=50
	guarded.s.cut=8
	for i in 4:guarded._stamp(2)
	check(guarded.end_turn() and guarded.s.rage==1 and guarded.s.energy==3,"未失血仍被锁能")

func patrol(id:int,station:int,rank:int,version:int=7):
	# 站次与招式的隔离夹具。整航抽图、抢先瞄准、存读另由 trial_campaign 真打。
	var v=Voyage.new()
	v._start_chart(1,rank,111,false,version)
	v.d.floor=station-1
	v.d.map_id=0 if id==0 else 1
	var f=Fight.new()
	f.start(v.d,id,false,223)
	return f

func later_patrols():
	for rank in [1,5]:
		for id in [0,1,4]:
			for station in [1,2,3,9]:
				for rules in [6,7]:
					var f=patrol(id,station,rank,rules)
					var alert=rules==7 and station>=3
					check(f.s.get("patrol",false)==alert,"普通战站次门槛")
					var copy=Fight.new()
					check(copy.load_data(f.save_data()) and copy.view()==f.view(),"巡哨重读变招")
					if not alert:
						check(f.s.plan==Foes.PATTERNS[id][0],"旧航程或前两站提前变招")
						check(not f.view().mechanic.contains("连出两张同色"),"先期剑鱼误报后段解法")
						continue
					var first=f.view()
					var attack=first.per_hit
					if id==0:
						var shield=17 if rank==5 else 14 # 覆海护箱另有 3 盾。
						check(first.pattern=="guard" and first.foe_block==shield and ("%d点"%shield) in first.mechanic,"信箱蟹未先举盾")
						f._damage(6)
						check(f.view().per_hit==attack-6 and ("%d点"%(shield-6)) in f.view().mechanic,"余盾变化与盾撞不同步")
						f._damage(shield-6)
						check(f.view().per_hit==attack-shield and "已破" in f.view().mechanic,"破盾后仍按满盾撞")
						check(f.end_turn() and f.s.plan[3]=="claw","先举盾后挥钳")
					elif id==1:
						check(first.pattern=="buff" and first.hits==1 and attack>0 and "星牌" in first.mechanic,"磨羽短击不可读")
						check(copy.end_turn() and copy.s.rage==1 and copy.s.hp==copy.s.max_hp-attack,"漏拆磨羽应先出击后加攻")
						f.s.hand=["1_02"]
						check(f.play(0) and f.view().per_hit==0 and "打断" in f.view().mechanic,"星牌未打断磨羽")
						check(f.end_turn() and f.s.rage==0 and f.s.hp==f.s.max_hp and f.s.plan[3]=="flap","磨羽已断仍扣血")
					else:
						check("连出两张同色" in first.mechanic and "加8攻" in first.mechanic,"卸磨刃缺提示")
						check(copy.end_turn() and copy.s.rage==1,"磨刃未解不加攻")
						# 钟伯的四种初始牌全部只需 1 能，后段仍可用同色连招。
						f.s.hand=["1_00","1_03"]
						check(f.play(0) and f.play(0) and not Orders.can_buff(f.s),"两刃未卸磨刃")
						check(f.view().per_hit==attack-8 and f.s.open==0,"同色连招误领重费破绽")
						check(f.end_turn() and f.s.rage==0,"磨刃已断仍加攻")
						var heavy=rig(0,rank,1,4)
						heavy.s.patrol=true
						heavy.s.hand=["0_03"]
						check(heavy.play(0) and not Orders.can_buff(heavy.s) and (heavy.s.open>0)==(rank==5),"重费破绽错档")
	var corrupt=patrol(0,3,1).save_data()
	corrupt.patrol="false"
	check(not Fight.new().load_data(corrupt),"误读非布尔巡哨")

func fourth_supply():
	for hero in 4:
		var v=Voyage.new()
		v.start(hero,5,111)
		var d=v.d
		d.hp=2
		FinalRoute.enter(v)
		check(d.hp==d.max_hp and "多抽2张牌" in d.page.options[1].desc,"满血后仍卖治疗")
		d.hp=2 # 旧存档仍须能兑现已标明的治疗。
		d.path=[0]
		d.floor=1
		FinalRoute.show(v,1)
		check(d.page.options[0].amount==ceili(d.max_hp*.20),"末章歇脚未用本档调养")
		check(FinalRoute.page_valid(d,d.page),"末章新休整页失效")
		var old=d.page.duplicate(true)
		old.options[0].amount=ceili(d.max_hp*.26)
		old.options[0].desc="回复%d点生命"%old.options[0].amount
		check(FinalRoute.page_valid(d,old),"已打开的旧休整页无法继续")
		old.options[0].amount+=1
		check(not FinalRoute.page_valid(d,old),"异常休整数额未拒绝")
		d.hp=d.max_hp-1
		FinalRoute.show(v,1)
		check(d.page.options[0].amount==1,"末章休整超过上限")

func keeper_moves():
	# 用同一招检验额外攻击。挑战未拆开、正常拆开、破部位、截击分别观察。
	for id in [11,12,13,14,15,16,100,101,102,103,104,105,106,107,108,109,110,111]:
		var zone=preload("res://scripts/menagerie.gd").base(id)-11
		var f=rig(0,1,zone,id)
		var s=f.s
		if zone<2:s.plan=Foes.sequence(s,1,2).duplicate()
		s.foe_block=s.plan[2]
		# The live hand can already contain 109's requested star. Isolate
		# the unresolved move first, then cover live hand changes below.
		if id==109:s.stars=s.opening_stars
		var old=s.duplicate(true)
		old.erase("rules")
		if id==16:s.scales=1
		var extra=Trial.exposure(s)
		check(extra>0 and Trial.exposure(old)==0,"守门人旧版误用加攻 "+str(id))
		check(Foes.attack(s)>0 and ("已加" in Foes.hint(s,book) or "星" in Foes.hint(s,book) or "打断" in Foes.hint(s,book)),"额外伤害预告缺失 "+str(id))
		match id:
			11:s.foe_block=0
			12:s.seen=[1,2]
			13:s.need=s.order.size()
			14:s.played=s.ticks
			15,108,109:s.stars=0
			16:
				s.scales=0
				s.seen=[1,2]
			100:s.impacts=2
			101:s.block=8
			102:
				s.played=2
				s.played_colors=[0,1]
				s.last=1
			103:s.played_colors=[0,0]
			104:
				s.played=2
				s.played_colors=[1,1]
				s.last=1
			105:s.seen=[2]
			106:s.paid_sum=s.ticks
			107:
				s.played=1
				s.energy=s.ticks
			110,111:
				s.played=1
				s.last=2
				s.seen=[2]
		check(Trial.exposure(s)==0,"守门人应对后仍然追加伤害 "+str(id))
		if zone<2:check(Foes.attack(s)==0,"打断后仍有攻击 "+str(id))
	for version in [6,7]:
		var whale=rig(1,1,4,15,false,version).s
		check(whale.stars==(2 if version==7 else 1),"两版起星错位")
		whale.sides[0].hp=0
		check(Foes._new_stars(whale,2,1,0)==1,"星核破损后仍有多星")
		whale.sides[1].hp=0
		check(Trial.exposure(whale)==0,"胃骨已破仍然追加伤害")
		var dial=rig(0,1,3,14,false,version).s
		check(dial.ticks==(2 if version==7 else 3),"首轮刻度跨版")

func opening_breaks():
	for id in [11,12,100,101,102,103]:
		for phase in [1,2]:
			var zone=preload("res://scripts/menagerie.gd").base(id)-11
			var f=rig(0,1,zone,id)
			var s=f.s
			s.phase=phase
			s.plan=Foes.sequence(s,phase,2 if phase==1 else 1).duplicate()
			s.foe_block=s.plan[2]
			var old=s.duplicate(true)
			old.erase("rules")
			var charge=14 if phase==1 else 18
			check(Foes.attack(s)==Foes.attack(old)+charge,"first keeper charge "+str([id,phase]))
			check(Trial.exposure(s)==14 and Trial.exposure(old)==0,"opening charge")
			var forecast=f.view()
			check("穿盾" not in forecast.intent and forecast.per_hit==Foes.attack(s) and "打断" in forecast.mechanic,"opening preview "+str([id,phase,forecast.mechanic]))
			for state in [s,old]:
				match id:
					100:
						state.impacts=phase+1
						check(Foes.attack(state)==0,"strike count should interrupt")
						state.impacts+=1
					101:
						state.played=2
						state.block=4
						state.cut=4 if phase==1 else 8
						check(Foes.attack(state)==0,"shield plus cut should interrupt")
						state.played=3
						check(Orders.guard_target(state)==state.block+state.cut+(4 if Trial.current(state) else 0),"guard progression")
					102:
						state.played=3
						state.played_colors=[0,0,1]
						state.last=1
						check(Foes.attack(state)==0,"new last suit should interrupt")
						state.played_colors=[0,1,1]
					_:continue
				check((Foes.attack(state)>0)==Trial.current(state),"changed a historic counter "+str([id,phase]))
				check(Orders.progress(state).met==(not Trial.current(state)),"progress mismatch")
				if id==101:
					state.block+=4
					check(Foes.attack(state)==0,"more armour should recover silence")
	# Real card order at the same three-energy opening. The shot that
	# breaks the bell shield counts. A further hit starts it again.
	var v=Voyage.new()
	v.start(0,1,211)
	var d=v.save_data()
	d.deck=["0_03","0_00","0_01","0_02","0_02"]
	var duel=Fight.new()
	duel.start(d,100,false,211)
	duel.s.plan=Foes.sequence(duel.s,1,2).duplicate()
	duel.s.foe_block=duel.s.plan[2]
	check(duel.play(duel.s.hand.find("0_03")) and duel.s.impacts==2 and duel.view().intent=="已打断","twin hit break")
	check(duel.play(duel.s.hand.find("0_00")) and duel.view().per_hit>0 and not duel.view().mechanic_progress.met,"overstruck the bell")

func star_orders():
	# 同一阶段、同一招，单改胃中星数。多段鲸歌只穿一次，
	# 三种吞星招清空后都能打断。旧航程保持原伤害。
	for rank in [1,5]:
		for version in [6,7]:
			for id in [15,108,109]:
				var f=rig(0,rank,4,id,false,version)
				var s=f.s
				check(s.get("opening_stars",s.stars)==1+int(version==7)+int(rank==5),"起星与海况不符")
				check(s.has("opening_stars")== (version==7),"旧星海误用新招")
				for phase in [1,2]:
					s.phase=phase
					for step in [1,2,3]:
						s.plan=Foes.sequence(s,phase,step).duplicate()
						var song=s.plan[3]=="star"
						var hits=int(s.plan[1])
						var base=Foes.amount(s,s.plan[0],hits)
						var force=(6 if song else 5)+(3 if version==7 else 0)
						for held in 6:
							s.stars=held
							var expected=base*hits+force*held if song or held>0 else 0
							check(Foes.attack(s)*hits==expected,"星伤按段重复或吞星未打断 "+str([rank,version,id,phase,step,held]))
							check(Trial.exposure(s)==(3*held if version==7 else 0),"余星加攻错位")
						var hint=Foes.hint(s,book)
						check("穿盾" not in hint,"逐星穿盾说明跨版")
						if version==7:
							check(("伤害增加%d点"%floori(float(force)/hits)) in hint,"星伤与意图不符")
							check(("清空所有星可打断" in hint)==(not song),"鲸歌误写成能清空打断")
							if id!=15:check("胃骨" not in hint and "星核" not in hint,"变体误报部位")
				if id==15:
					s.sides[1].hp=0
					for step in [1,2,3]:
						s.plan=Foes.sequence(s,2,step).duplicate()
						var base=Foes.amount(s,s.plan[0],s.plan[1])
						check(Foes.attack(s)==(base-3 if s.plan[3]=="star" else base+2*s.stars),"破胃骨后仍按整骨加伤")
						check(Trial.exposure(s)==0 and "穿盾+4" not in Foes.hint(s,book),"破胃骨后多穿盾")
	# 只改实出的起手牌。出第三张可让已拆的招重新生效。
	for id in [15,108,109]:
		var v=Voyage.new()
		v.start(0,1,713)
		var d=v.save_data()
		d.chapter=3
		d.map_id=4
		d.deck=["0_00","0_01","0_02","0_00","0_01"]
		var f=Fight.new()
		f.start(d,id,false,314)
		check(f.view().stars==(0 if id==109 else 2),"未按起手花色放星")
		for card in ["0_00","0_01"]:check(f.play(f.view().hand.find(card)),"起手放星出牌失败")
		var safe=f.view()
		check(safe.stars==0 and Trial.exposure(f.s)==0 and "穿盾" not in safe.intent,"放星没有更新首击")
		if id!=15:check(safe.mechanic_progress.met and safe.mechanic_progress.value==0,"剩星进度错位")
		var saved=f.save_data()
		var third=f.view().hand.find("0_02")
		f.preview(third)
		check(f.save_data()==saved,"读牌改变剩星")
		var copy=Fight.new()
		check(copy.load_data(JSON.parse_string(JSON.stringify(saved))) and copy.view()==safe,"读档未保留放星")
		check(f.play(third) and copy.play(third) and f.save_data()==copy.save_data(),"追加一张后放星不同")
		var exposed=f.view()
		check(exposed.stars==2 and exposed.per_hit-safe.per_hit==18 and Trial.exposure(f.s)==6,"继续出牌未恢复两颗星的威胁")
		check("穿盾" not in exposed.intent and str(exposed.per_hit) in exposed.intent,"追加一张后未更新攻击")
		if id!=15:check(not exposed.mechanic_progress.met and exposed.mechanic_progress.value==2,"进度未恢复")
		for bad in [0,6,1.5,"2"]:
			var invalid=saved.duplicate(true)
			invalid.opening_stars=bad
			check(not Fight.new().load_data(invalid),"错误星数通过存档检查")
		saved.stars=2
		check(not Fight.new().load_data(saved),"与当前手牌冲突的星数通过存档检查")
		var old=Fight.new()
		d.rules=6
		old.start(d,id,false,314)
		for card in ["0_00","0_01","0_02"]:check(old.play(old.view().hand.find(card)),"旧航线放星失败")
		check(old.s.stars==0 and not old.s.has("opening_stars"),"旧航线误读新放星条件")
	star_boundaries()

func star_boundaries():
	var v=Voyage.new()
	v.start(0,1,711)
	var d=v.save_data()
	d.chapter=3
	d.map_id=4
	d.deck=["0_03","0_06","0_06","0_01","0_00"]
	var f=Fight.new()
	f.start(d,108,false,31)
	check(f.play(f.s.hand.find("0_03")) and f.s.stars==2,"单打两费牌误放星")
	check(f.play(f.s.hand.find("0_06")) and f.s.stars==0,"两费接零费未放星")
	f.start(d,108,false,31)
	for i in 2:check(f.play(f.s.hand.find("0_06")) and f.s.stars==2,"零费两张误放星")
	d.difficulty=5
	d.deck=["0_00","0_01","0_02","0_06","0_22"]
	f.start(d,15,false,31)
	for c in ["0_00","0_01"]:check(f.play(f.s.hand.find(c)),"两戳准备失败")
	check(f.s.stars==1 and not f.s.master.reward,"覆海初始三颗只放两颗")
	check(f.play(f.s.hand.find("0_02")) and f.s.stars==2 and f.s.master.reward,"捞灯与出牌混算")
	for c in ["0_06","0_22"]:check(f.play(f.s.hand.find(c)),"捞灯后再留异色戳")
	check(f.s.stars==0 and f.s.master.reward,"捞灯与异色戳未同时生效")
	f.start(d,109,false,31)
	check(f.s.stars==1 and f.play(f.s.hand.find("0_02")) and f.s.stars==3,"打出最后的引路色未恢复威胁")
	# No suitable draw and even an empty hand are legal. Take the hit.
	v.start(3,1,711)
	d=v.save_data()
	d.chapter=3
	d.map_id=4
	d.deck=["3_00","3_00","3_00","3_00","3_00"]
	f.start(d,109,false,31)
	for i in 5:check(f.play(0),"打空手牌失败")
	check(f.s.hand.is_empty() and f.s.stars==2,"无引路色误放星")
	check(f.end_turn() and f.s.turn==2 and f.s.last_attack.loss>0,"空手无法接招")

func new_routes():
	var historic={}
	var seen={}
	for region in 6:
		for number in 20:
			var v=Voyage.new()
			var serial=829+2677*number+73*region
			var chapter=1+floori(region/2.)
			while Mist.sea(serial,chapter)!=region:serial+=10007
			v.start(number%4,1+number%5,serial)
			v.d.chapter=chapter
			v._region_page()
			var entry=v.info().options
			check(entry.size()==1 and entry[0].arg==region and not entry[0].has("enemy"),"分配海图及保密")
			check(not v.act("voy_region",region^1),"可越过分配另选海域")
			check(v.act(entry[0].action,entry[0].arg),"未能进入唯一海域")
			v._map_page()
			var public_rows=v.info().rows
			var peaceful=false
			for node in v.d.rows[0]:
				check(node.kind!="elite","第一站不应出现精英")
				peaceful=peaceful or not node.has("enemy")
			check(peaceful,"第一站缺非战斗路线")
			for i in v.d.rows.size():
				var row=v.d.rows[i]
				for j in row.size():
					var node=row[j]
					var shown=public_rows[i][j]
					check(shown.kind==node.kind and shown.desc.is_empty(),"未抵达时只给类型")
					check(not (shown.has("enemy") or shown.has("event") or shown.has("formation") or shown.has("bounty")),"未开战泄露身份")
					check(shown.has("emblem")==(node.kind=="boss"),"守门印记范围")
					if node.kind=="elite":
						seen[node.enemy]=true
						var encounter=rig(0,1,region,node.enemy)
						check(not Foes.hint(encounter.s,book).is_empty(),"开战后缺精英首招提示")
			if historic.is_empty() and region<2:
				var old=Voyage.new()
				old._start_chart(number%4,1,serial)
				old._depart(region)
				for node in old.d.rows[0]:
					if node.kind=="elite":historic=old.save_data()
	check(seen.size()==18,"未覆盖18种精英")
	check(not historic.is_empty(),"没有找到历史首站精英")
	if historic.is_empty():return
	var restored=Voyage.new()
	historic.erase("rules")
	check(restored.load_data(historic) and not Trial.current(restored.d) and not restored.d.get("old_course",false),"旧五档航程无法继续")
	check(restored.d.rows==historic.rows and restored.d.page==historic.page,"旧海图或旧奖励发生变化")
	for bad in [7,8,6.5,false]:
		var corrupt=historic.duplicate(true)
		corrupt.rules=bad
		check(not Voyage.new().load_data(corrupt),"错误规则版本或首站精英被接受")

func relic_offers():
	var counts=[0,0,0,0,0]
	for id in 78:
		var item=book.relic(id)
		check(item.rank in range(1,5) and item.rarity==Trial.Words.RARITIES[item.rank],"信物品级不匹配")
		check(item.color is Color and item.ink is Color and item.color.get_luminance()>item.ink.get_luminance(),"信物深浅配色颠倒")
		counts[item.rank]+=1
	check(counts==[0,29,25,17,7],"信物品级分布改变 "+str(counts))
	for hero in 4:
		for number in 18:
			var v=Voyage.new()
			v.start(hero,1,111+number*1777)
			var boss=Gifts.KEEPERS[number]
			var zone=preload("res://scripts/menagerie.gd").base(boss)-11
			v.d.chapter=1+floori(zone/2.)
			v.d.map_id=zone
			v.d.keepers[zone]=boss
			v.d.relics=[0,36+hero*6]
			if number%2:v.d.unlocks.bosses=Voyage.Reliquary.KEEPERS.duplicate()
			var saved=v.save_data()
			var raw=v._relic_pool()
			var after=v.d.rng
			check(raw.all(func(id):return id<Gifts.BASE),"专属信物混进普通奖励")
			v.d=saved.duplicate(true)
			var expected=v._mixed(Gifts.pool(boss))
			var rolled=v.d.rng
			v.d=saved.duplicate(true)
			var pool=v._relic_pool("boss")
			check(pool.size()==4 and pool==expected and v.d.rng==rolled,"守门人信物未在本组中洗牌")
			for id in pool:check(pool.count(id)==1 and Gifts.owner(id)==boss and id not in raw,"守门人信物越组")
			v.d=saved.duplicate(true)
			v._relic_page("boss")
			var offers=v.d.page.options
			check(offers.size()==3 and v.d.page.enemy==boss and v.d.rng==rolled,"守门人三选一来源或抽数不符")
			for i in offers.size():check(offers[i].relic==expected[i] and offers[i].enabled,"守门人选项乱序或禁用")
			v.d=saved.duplicate(true)
			v.d.erase("rules")
			check(v._relic_pool("boss")==raw and v.d.rng==after,"旧守门人未沿用原信物池")
			for source in ["starter","elite","shop","event","chest","star"]:
				v.d=saved.duplicate(true)
				var ids=v._relic_pool(source)
				check(v.d.rng==after,"筛选信物多耗随机数")
				var ranks=[]
				for i in 3:
					var id=ids[i]
					check(id not in saved.relics and ids.count(id)==1 and id in raw,"非法或重复信物")
					ranks.append(book.relic(id).rank)
				if source=="starter":check(ranks.max()<=2 and ranks.count(2)<=1,"行装过早给出上位信物")
				elif source=="elite":check(ranks.max()>=3,"精英无史诗信物")
				elif source=="shop":check(ranks[0]>=2 and ranks[0]<=saved.chapter+1,"商铺与章节品级不符")
				elif source=="star":check(ranks.max()<=2,"星海赠礼越级")
				else:check(ranks.max()<=3 and ranks.count(3)<=1 and (saved.chapter>1 or ranks.max()<=2),"宝箱与奇遇过早给出上位信物")
				v.d=saved.duplicate(true)
				v.d.erase("rules")
				check(v._relic_pool(source)==raw,"旧信物顺序变化")

func neutral_ports():
	# Isolate the six old passage bonuses from earned post-battle, encounter,
	# delivery, relic and elite rewards. Same state and RNG for all six.
	for hero in 4:
		for rank in range(1,6):
			var baseline=[]
			for zone in 6:
				var v=Voyage.new()
				v.start(hero,rank,7153)
				v.d.map_id=zone
				v.d.chapter=1+floori(zone/2.)
				check(v.region(zone).boon.is_empty(),"新海域仍显示加成")
				check(v._price(81)==81 and v._price(29)==29,"自动分海的商店与灯价必须一致")
				v.d.hp=10
				v.d.stage="battle"
				v.d.page={"enemy":v.book.foe_pool(zone)[0],"elite":false}
				v.d.path=[0]
				v.d.rows=[[{"kind":"fight"}]]
				v.d.queue=[]
				var before=v.d.gold
				check(v.finish_battle({"outcome":"win","hp":10}),"区域无加成战后结算")
				var delta=v.d.gold-before
				check(v.d.hp==10 and delta in range(18,24),"不得额外回血或添贝")
				check(not v.d.star_gift and v.d.queue.is_empty(),"不得补发星海信物")
				var first=[delta,v.d.page.options.slice(0,3).map(func(o):return o.card)]
				if zone==0:baseline=first
				else:check(first==baseline,"普通战同抽签不得按海域改品级")
				v._camp()
				v._deck_page("upgrade","camp")
				check(not "回复" in v.d.page.subtitle,"不再许诺升级回血")
				v.d.queue=[["map"]]
				v.d.rows=[[{"kind":"fight","label":"交锋","desc":"","next":[]}]]
				v.d.path=[]
				v._commit_card(0)
				check(v.d.hp==10 and v.d.deck[0].ends_with("+"),"升级不回血")
				if zone==5:
					var arrived=Voyage.new()
					arrived.start(hero,rank,7153)
					arrived.d.chapter=3
					arrived.d.hp=10
					arrived._region_page()
					var cap=arrived.d.max_hp
					arrived._depart(5)
					check(arrived.d.hp==10 and arrived.d.max_hp==cap,"龙门不许加血或加上限")

func _init():
	neutral_ports()
	new_routes()
	relic_offers()
	elite_moves()
	postage()
	later_patrols()
	fourth_supply()
	keeper_moves()
	opening_breaks()
	star_orders()
	for rank in range(1,6):
		for version in [6,7]:
			compare_foes(rank,version)
			impact(rank,version)
		var copy=" ".join(Trial.rules(rank))
		check("首章起" in copy and "二章起" in " ".join(Trial.rules(rank,false,6)),"潮甲说明跨版")
		check("穿盾" not in copy and "回满生命" in copy and "先扣护盾" in copy,"护盾与战后恢复说明不全")
		for n in [Trial.GOLD[rank],Trial.LAMP[rank],Trial.MERCHANT[rank],Trial.REST[rank]]:
			check(str(n) in copy,"介绍遗漏数值 "+str([rank,n]))
		if rank>=2:
			for arr in [Trial.STRIKE,Trial.LATE,Trial.PARTNER,Trial.HP,Trial.SEAS_STRIKE,Trial.SEAS_LATE,Trial.SEAS_PARTNER,Trial.SEAS_HP]:
				check(arr[rank]>arr[rank-1],"档位次序")
			for arr in [Trial.GOLD,Trial.REST]:check(arr[rank]<arr[rank-1],"补给次序")
	for rank in [0,1,4]:
		check(not "穿盾" in " ".join(Trial.rules(rank,true)),"旧航程误报新限制")
	check(Trial.strike(4,1,true)==1.46 and Trial.strike(4,3,true)==1.46,"旧档倍率")
	print("五档海况同档对照  ",checks," 项  ",errors," 项失败")
	quit(int(errors>0))
