extends SceneTree
## Roster, boss mechanics, rewards, forecasts and cross-version saves.
const Book=preload("res://scripts/book.gd")
const Fight=preload("res://scripts/fight.gd")
const Foes=preload("res://scripts/foes.gd")
const Orders=preload("res://scripts/enemy_orders.gd")
const Rel=preload("res://scripts/reliquary.gd")
const Route=preload("res://tests/route_bookmark.gd")
var book=Book.new()
var checks=0
var failures=0
var region={}

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		if failures<25: printerr("FAIL ",label)

func _init():
	_roster()
	_round_trips()
	_boss_counters()
	_minions()
	_paired_actions()
	_feedback()
	_cost_feedback()
	_relic_wiring()
	_hand_limits()
	_late_orders()
	_long_turn_stops()
	_scripted_opens()
	print("enemy suite: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func _roster():
	var names=[]
	for i in 6:
		var patrols=book.foe_pool(i)
		var elites=book.elite_pool(i)
		var bosses=book.boss_pool(i)
		check(patrols.size()==4 and elites.size()==3 and bosses.size()==3,"map count")
		for id in patrols+elites+bosses:
			check(id not in region,"shared id "+str(id))
			region[id]=i
			var info=book.enemy(id)
			check(info.name not in names and not info.trait.is_empty() and not info.skill.is_empty(),"distinct named enemy "+str(id))
			names.append(info.name)
			check(book.is_boss(id)==(id in bosses),"type "+str(id))
			if id in bosses:
				check(book.chapter_boss(id)==11+i and not info.phase2.is_empty() and not info.counter.is_empty(),"boss profile")
			else:
				check(book.appearance(id) in range(11),"portrait index")
		patrols.clear()
		check(book.foe_pool(i).size()==4,"pool is not shared")
	var roster=region.keys()
	roster.sort()
	check(roster==book.enemy_ids() and roster.size()==60,"complete roster")
	check(not book.is_boss(17) and not book.is_boss(47) and not book.is_boss(113),"ID gaps")
	check(book.is_boss(112) and book.enemy(112).name=="押日兽" and 112 not in book.enemy_ids(),"sealed keeper stays off the regular chart")
	check(book.boss_pool(-1).is_empty() and book.foe_pool(6).is_empty(),"invalid region")
	for i in 24+Rel.ITEMS.size():
		check(not book.relic(i).text.is_empty(),"all relics")

func create_fight(id:int,h:int=0,serial:int=9173,relics:Array=[],difficulty:int=1):
	var f=Fight.new()
	var chapter=1+floori(region[id]*.5)
	var cfg={"hero":h,"hp":80,"max_hp":80,"deck":book.starter(h),"wins":1,
		"relics":relics,"chapter":chapter,"difficulty":difficulty}
	f.start(cfg,id,id in range(30,48),serial)
	return f

func _cost_feedback():
	# One visible strike, one consequence. The same opening with and without
	# enough armour must not advertise the penalty when it did not trigger.
	for id in [3,31]:
		var struck=create_fight(id)
		var guarded=create_fight(id,0,9173,[6,21])
		check(guarded.s.block>=guarded.view().per_hit*guarded.view().hits,"guard sample requires complete cover")
		check(struck.end_turn() and guarded.end_turn(),"two resolutions")
		check(struck.s.energy==2 and "少1能" in struck.s.log,"missing cost for "+str(id))
		check(guarded.s.energy==3 and "少1能" not in guarded.s.log,"printed unearned penalty")
		if id==3:check(struck.s.log.count("麻痹")==1,"do not name drain twice")
		else:check("敌攻+1" in guarded.s.log and "敌攻+1" in struck.s.log,"missing levy")

func _round_trips():
	for id in book.enemy_ids():
		for h in 4:
			var f=create_fight(id,h,1900+h,[0,24,36+h*6])
			var view=f.view()
			check(view.enemy==id and view.base_enemy==book.appearance(id),"identity "+str(id))
			check(view.can_mail==(book.chapter_boss(id) not in [15,16]),"mail permission "+str(id))
			check(view.attack_kind!="" and view.intent!="" and view.next_intent!="","telegraph")
			check(view.mechanic!="","counter text "+str(id))
			var copy=Fight.new()
			check(copy.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"new ids and relics survive")
			check(copy.view()==view,"stable first turn")
			f.play(0)
			copy.play(0)
			check(copy.view()==f.view(),"stable attack")
			f.end_turn()
			copy.end_turn()
			check(copy.save_data()==f.save_data(),"stable second turn")
			if f.s.turn>1:
				check(f.view().last_attack.get("kind","")==view.attack_kind,"animation source")
			var bad=f.save_data()
			bad.enemy=62
			check(not copy.load_data(bad),"ignore unallocated enemy")
			bad=f.save_data()
			bad.relics=[preload("res://scripts/foundation.gd").RELICS]
			check(not copy.load_data(bad),"ignore unallocated relic")
		if id<17:
			var legacy=create_fight(id).save_data()
			for k in ["base_enemy","paid_sum","played_colors","impacts","combo_strike","heavy_count","extra_once","extra_turn","last_attack"]:
				legacy.erase(k)
			var f=Fight.new()
			check(f.load_data(legacy) and f.s.base_enemy==id,"legacy save "+str(id))

# Isolated counter fixtures start on the relevant action. The attack, card
# resolution, commission and phase transitions all run through the real engine.
func scenario(id:int,phase:int,offset:int):
	var f=create_fight(id)
	f.s.turn=offset
	f.s.phase=phase
	f.s.pturn=offset-1
	f.s.hp=500
	f.s.max_hp=500
	f.s.energy=8
	Foes.begin(f.s)
	return f

func _cast(f,seq:Array):
	f.s.hand=[]
	for num in seq:f.s.hand.append("0_%02d"%num)
	for i in seq.size():
		check(f.play(0),"cast vs "+str(f.s.enemy))

func _counter(f) -> Array:
	var s=f.s
	match s.enemy:
		11:return [3,0] if s.phase==1 else [3,4]
		12:return [0,1] if s.phase==1 else [0,1,2]
		13:return s.order.duplicate()
		14:return [0,0,1,2].slice(0,s.ticks)
		15:return [2,1,0]
		16:return [(Foes.forbidden(s)+1)%3]
		100:return [3] if s.phase==1 else [23]
		101:return [1,16]
		102:return [0,2] if s.phase==1 else [0,1,2]
		103:return [1,1] if s.phase==1 else [0,1,1]
		104:
			if s.turn%2==1:return [0,0] if s.phase==1 else [0,1,0]
			return [0,2] if s.phase==1 else [0,0,2]
		105:return [Orders.thread(s)] if s.phase==1 else [Orders.thread(s),1,1]
		106:return [0,1,2,1].slice(0,s.ticks)
		107:
			s.energy=s.ticks+1
			return [0]
		108:return [3]
		109:return [Orders.beacon(s)]
		110:return [1,2]
		111:return [(Foes.forbidden(s)+1)%3]
	return []

func _boss_counters():
	for zone in 6:
		for id in book.boss_pool(zone):
			var f=create_fight(id)
			f.s.foe_hp=floori(f.s.foe_max*0.5)
			check(f.view().phase_warning,"announce phase "+str(id))
			f.end_turn()
			check(f.s.phase==2 and f.s.pturn==1,"phase 2 "+str(id))
			check(not f.view().phase_warning,"single alert "+str(id))
			for phase in [1,2]:
				var step=1
				if zone in [0,1,4]:step=2 if phase==1 else 1
				if zone==4:step=3 if phase==1 else 2
				f=scenario(id,phase,step)
				# A whale that already surrendered all previous stars.
				if zone==4:f.s.stars=1
				var before=f.view()
				var moves=_counter(f)
				_cast(f,moves)
				var ready=f.view()
				if id>=100:
					check(ready.mechanic_progress.get("met",false),"counter trigger "+str(id)+"/"+str(phase))
				if zone in [0,1,4]:
					check(before.per_hit>0 and ready.per_hit==0,"interrupt "+str(id))
				if zone in [2,3]:
					check(ready.per_hit<before.per_hit,"weaken "+str(id))
				f.end_turn()
				check(f.s[Orders.FLAGS[zone]]==1,"commission "+str(id)+"/"+str(phase))
				if zone in [0,1,4]:
					check(f.view().last_attack.interrupted,"interruption feedback")
				f=scenario(id,phase,step)
				if zone==4:f.s.stars=2
				f.end_turn()
				check(f.s[Orders.FLAGS[zone]]==0,"no free counter "+str(id))

func _minions():
	var unique={}
	for id in range(17,48):
		var f=scenario(id,1,1)
		var tag=f.s.plan[3]
		check(tag not in unique,"different specialties")
		unique[tag]=id
		check(f.view().mechanic!="" and f.view().intent!="","elite warning")
		var old=Foes.attack(f.s)
		match id:
			17,23,30:
				_cast(f,[3,0])
				check(Foes.attack(f.s)<old,"ward broken "+str(id))
			18:
				f.end_turn()
				check(f.s.energy==2,"theft")
			19:
				_cast(f,[2])
				check(Foes.attack(f.s)==0,"star opener")
			20,33,46:
				_cast(f,[0,0,0])
				check(Foes.attack(f.s)>old,"sequence punishment "+str(id))
			21:
				f.s.energy=0
				check(Foes.attack(f.s)==old+6,"last energy")
			22:
				_cast(f,[0,2,0])
				check(Foes.attack(f.s)>old,"exactly three")
				_cast(f,[1])
				check(Foes.attack(f.s)==old,"fourth unwinds")
			24:
				_cast(f,[0,1])
				f.end_turn()
				check(f.s.energy==3,"cold prevented")
			25,42:
				_cast(f,[0,1])
				f.end_turn()
				check(f.s.stamps.is_empty() and (id!=42 or f.s.rage==2),"consume")
			26,41:
				f.s.hand=[]
				var empty=Foes.attack(f.s)
				f.s.hand=["0_00","0_01","0_02"]
				check(Foes.attack(f.s)!=empty,"hand rule")
			27,43:
				_cast(f,[0 if id==27 else 2,1])
				check(Foes.attack(f.s)<old,"two-sign routine")
			28,38:
				_cast(f,[2 if id==28 else 1,0])
				check(f.s.hp==500,"parry disabled")
				f=scenario(id,1,1)
				_cast(f,[0])
				check(f.s.hp==498,"parry actual")
			29:
				_cast(f,[3])
				check(Foes.attack(f.s)<old,"two-cost")
			31:
				f.end_turn()
				check(f.s.rage==1 and f.s.energy==2,"extra tax")
			32:
				f.s.energy=0
				check(Foes.attack(f.s)>old,"reserve energy")
			34:
				_cast(f,[23])
				check(Foes.attack(f.s)<old,"triple hit")
			35,47:
				_cast(f,[2])
				check(Foes.attack(f.s)<old,"finish star")
			36:
				_cast(f,[1,1])
				check(Foes.attack(f.s)<old,"pair cuts thread")
			37:
				_cast(f,[0,1,2])
				check(Foes.attack(f.s)==0,"three hues")
			39:
				_cast(f,[0])
				check(Foes.attack(f.s)<old,"odd")
			40:
				_cast(f,[0])
				f._draw(1)
				check(f.ability(1) and Foes.attack(f.s)<old,"technique against dirge")
			44:
				_cast(f,[0,1,2,0])
				check(Foes.attack(f.s)<old,"hook broken")
			45:
				_cast(f,[Orders.ban(f.s)])
				var damage=Foes.attack(f.s)
				f.end_turn()
				check(f.s.last_attack.loss==damage+4,"thorn poison")
	check(unique.size()==31,"specialty roster")

# Read one authentic combat save twice. The tests below control the five
# cards offered and the enemy action under review. Both sides use the same
# hero, draw pile, energy, health, incoming intent and movement sequence.
# The numbers in the action lists are card numbers, -1 selects 回鞘.
func _paired_actions():
	# id, intent index, hand, matched actions, unmatched actions,
	# field, value(unmatched) - value(matched) or "stop" for full interruption.
	var pairs=[
		[0,2,[4,1,2,3,0],[4],[2],"attack",4],
		[1,2,[0,1,2,3,4],[2],[0],"rage",1],
		[2,1,[0,1,2,3,4],[0],[2],"attack",2],
		[3,1,[1,16,2,3,4],[1,16],[1],"energy",-1],
		[4,1,[0,1,2,3,4],[3],[0,1],"rage",1],
		[5,2,[1,7,45,2,4],[7,45,1],[1],"cards",-2],
		[6,1,[0,1,2,3,4],[0,1,2],[0,1],"erased",1],
		[7,1,[1,1,7,3,4],[1,1,7],[1],"poison",3],
		[8,2,[0,1,2,3,5],[5],[3],"riposte",4],
		[9,2,[0,1,2,3,4],[1],[0],"attack",5],
		[10,1,[0,1,2,3,4],[0],[1],"rage",1],
		[17,1,[23,2,3,0,4],[23],[2],"attack",4],
		[18,1,[0,1,2,3,4],[3,0],[3],"energy",-1],
		[19,1,[0,1,2,3,4],[2,0],[0,2],"attack","stop"],
		[20,1,[0,1,2,3,4],[0,1,4],[0,4,1],"attack",4],
		[21,1,[0,1,2,3,4],[3],[3,0],"attack",6],
		[22,1,[0,1,2,3,6],[0,1,2,6],[0,1,2],"attack",7],
		[23,1,[0,1,2,3,4],[3],[0],"attack","stop"],
		[24,1,[0,1,2,3,4],[0,1],[0,4],"energy",-1],
		[25,1,[0,1,2,3,4],[0,1,2],[0,1],"attack",6],
		[26,1,[0,1,1,3,4],[0,1,1],[0,1],"attack",6],
		[27,1,[0,1,2,3,4],[0,1],[1,0],"attack",7],
		[28,1,[0,1,2,3,5],[5,0],[0,5],"riposte",2],
		[29,1,[0,1,2,3,4],[3],[0,1],"attack",6],
		[30,1,[0,1,7,3,6],[1,7,6],[],"attack",7],
		[31,1,[0,0,2,3,4],[0,0,2],[0,0],"rage",1],
		[32,1,[0,1,2,3,4],[3],[3,1],"attack",2],
		[33,1,[0,1,2,3,4],[0,1],[0,1,2],"attack",3],
		[34,1,[0,1,2,3,23],[23],[3],"attack",8],
		[35,1,[0,1,2,3,4],[0,2],[2,0],"attack",7],
		[36,1,[0,1,1,3,4],[1,1],[0,1],"cards",-2],
		[37,1,[0,1,2,3,4],[0,1,2],[0,1,4],"attack","stop"],
		[38,1,[0,1,2,3,4],[1,0],[0,1],"riposte",2],
		[39,1,[0,1,2,3,4],[0],[0,1],"attack",7],
		[40,1,[0,1,2,3,4],[0,-1],[0],"attack",5],
		[41,1,[0,1,1,3,6],[0,1,1],[0,1,1,6],"attack",6],
		[42,1,[0,1,2,3,4],[0,1,2],[0,1],"rage",2],
		[43,1,[0,1,2,3,4],[2,1],[1,2],"cards",-1],
		[44,1,[0,1,6,22,4],[0,1,6,22],[22,0,1,6],"attack",8],
		[45,1,[0,1,2,3,4],[0,1],[1,0],"poison",4],
		[46,1,[0,0,1,2,4],[0,0,1],[0,1,0],"attack",2],
		[47,1,[0,1,2,3,4],[0,2],[2,0],"attack","stop"]
	]
	var checked=[]
	var skills=[]
	for spec in pairs:
		var id=spec[0]
		var key=spec[5]
		var name=book.enemy(id).name
		var skill=book.enemy(id).skill
		check(id not in checked and not book.is_boss(id) and skill not in skills,"unique encounter "+name)
		checked.append(id)
		skills.append(skill)
		var f=scenario(id,1,spec[1])
		f.s.hand.clear()
		f.s.draw=book.starter(0)
		f.s.energy=3
		for num in spec[2]:f.s.hand.append("0_%02d"%num)
		var state=f.save_data()
		var good=_act_side(state,spec[3])
		var wrong=_act_side(state,spec[4])
		if spec[6] is String:
			check(good.attack==0 and wrong.attack>0 and good.stopped and not wrong.stopped,"interrupt "+name)
		else:
			check(wrong[key]-good[key]==spec[6],"%s %s %d→%d"%[name,key,wrong[key],good[key]])
		match id:
			1:check(good.armor>0 and wrong.armor==0,"crane only reacts to star, not armor")
			2:check(good.armor>0,"sword can be blocked without shattering armor")
			17:check(good.armor>0 and good.impacts==3,"remove salt without breaking shell")
			24:check(wrong.attack-good.attack==3,"cold light also hits harder")
			25,42:check(good.stamps==0 and wrong.stamps==0,"remove only pending stamps")
			30:check(good.armor==wrong.armor,"reef mitigated by matching pure shield")
			31:check(wrong.energy==2 and good.energy==3,"tax also locks energy on penetration")
			32:check(good.hits==3 and wrong.hits==3,"reserve works on all three strikes")
			36:check(wrong.attack-good.attack==4,"red thread weakens as well as drawing")
			40:check(good.rage==0 and wrong.rage==1,"dirge also permanently buffs")
			43:check(wrong.attack-good.attack==5,"veil also weakens")
			46:check(good.hits==2 and wrong.hits==2,"echo adds damage per hit")
	checked.sort()
	check(checked==range(11)+range(17,48),"one meaningful matched comparison per minion")
	print("Matched response tests ",checked.size(),"/42")

func _act_side(state:Dictionary,steps:Array)->Dictionary:
	var f=Fight.new()
	check(f.load_data(state) and state==f.s,"same-state load")
	var name=book.enemy(f.s.enemy).name
	for number in steps:
		var action=f.ability(1) if number<0 else f.play(f.s.hand.find("0_%02d"%number))
		check(action,"legal input for "+name)
	var view=f.view()
	var hp=f.s.hp
	var block=f.s.block
	check(view.impacts==f.s.impacts and view.mechanic!="","readable warning and impacts "+name)
	var riposte=f.s.max_hp-hp
	var stamps=f.s.stamps.size()
	check(f.end_turn() and f.s.turn==state.turn+1,"resolved enemy action "+name)
	var result=f.s.last_attack
	check(view.incoming==result.loss and view.per_hit==result.per_hit,"telegraph matches "+name)
	check(f.view().impacts==0,"impact count cleared "+name)
	var extra=result.loss-maxi(0,result.per_hit*result.hits-block-view.cut)
	return {"attack":view.per_hit,"hits":result.hits,"stopped":result.interrupted,
		"riposte":riposte,"energy":f.s.energy,"cards":f.s.hand.size(),"armor":view.foe_block,
		"rage":f.s.rage,"poison":extra,"stamps":f.s.stamps.size(),"impacts":view.impacts,
		"erased":int(stamps>0 and f.s.stamps.is_empty() and "邮戳消散" in f.s.log)}

func _feedback():
	var f=create_fight(38)
	_cast(f,[0])
	var loss=f.view().incoming
	f.end_turn()
	check(f.s.last_attack.loss==loss,"incoming loss independent of self-pay")
	f=create_fight(100,2)
	f.s.resource=f.s.foe_hp
	f.end_turn()
	check(f.view().last_attack.ink_kill and f.s.last_attack.hits==0,"ink knockout")
	f=create_fight(12,1)
	f.s.resource=f.s.foe_max
	f.end_turn()
	check(f.view().last_attack.reflected_kill and f.s.last_attack.hits==1,"reflect knockout stops combo")

func _relic_wiring():
	var f=create_fight(34,0,21,[0,24,31,33,34,36,37,38,39,40,41])
	check(f.s.feather==2,"open with feathers")
	f.mail(0)
	check(f.s.block==5 and f.s.hand.size()==5,"mail bonus")
	f.s.hp=4
	f.s.foe_hp=1
	_cast(f,[0])
	check(f.s.hp==10 and f.s.bonus_gold==2,"new win effects")
	f=create_fight(32,3,478,[54,55,56,57,58,59])
	check(f.s.resource==1 and f.s.chips==2,"cat starts with chips")
	f.s.luck=2
	var cards=f.s.hand.size()
	f.ability(2)
	check(f.s.chips==4 and f.s.hand.size()==cards+2,"cash-out relic")
	f=create_fight(21,1,221,[42,43,44,45,46,47])
	_cast(f,[1,1,1])
	check(f.s.cargo>=5,"new combo bonus")
	f=create_fight(42,2,222,[48,49,50,51,52,53])
	check(f.s.dream==6,"new dream bonus")
	f.ability(1)
	check(f.s.ash==3 and f.s.energy==4,"new art bonus")

func _hand_limits():
	var f=create_fight(38,3,480,[7,15])
	check(f.s.hand.size()==6 and "10" in book.relic(15).text and "上限10张" in f.rules(),"six from extra draw relic")
	f.s.draw+=["3_02","3_01","3_01","3_00","3_00","3_01","3_00"]
	f.s.resource=2
	f._draw(1)
	for size in range(7,11):
		if size>7:f._draw(1)
		var copy=Fight.new()
		var saved=f.save_data()
		if size==7:saved.erase("base_enemy")
		check(copy.load_data(JSON.parse_string(JSON.stringify(saved))) and copy.s.hand.size()==size,"save at "+str(size))
		check(copy.ability_info().options[0].enabled==(size<10),"wager eligibility "+str(size))
		if size<10:
			check(copy.ability(0 if book.card(copy.s.draw.back()).cost==0 else 1) and copy.s.hand.size()==size+1,"wager draws at "+str(size))
		else:
			var state=copy.save_data()
			check(not copy.ability(0) and not copy.ability(1) and copy.s==state,"full hand never charges")
	var bad=f.save_data()
	bad.hand.append("3_01")
	check(not f.load_data(bad) and f.s.hand.size()==10,"reject eleven without corrupting state")
	var left=f.s.draw.duplicate()
	f._draw(8)
	check(f.s.draw==left and f.s.hand.size()==10,"overdraw stays on deck")
	f.s.discard=f.s.draw
	f.s.draw=[]
	f._draw(1)
	check(f.s.block==0 and f.s.draw.is_empty(),"full hand skips reshuffle and shield")
	check(f.mail(9),"tenth slot mail")
	f._draw(2)
	check(f.s.block==6 and f.s.hand.size()==10,"only refill open slot, apply reshuffle relic once")
	f=create_fight(44)
	_cast(f,[0,0,0])
	check(not f.s.combo_strike,"red combo damage alone cannot sever hook")
	f=create_fight(34,3,205,[34])
	f.s.hand=["3_22"]
	f.s.foe_hp=1
	f.s.foe_block=0
	check(f.play(0) and f.s.outcome=="win" and f.s.bonus_gold==2,"finishing exhaust counts for basket")

# The same controlled timing fixtures as the boss tests. Extra energy here
# isolates order arithmetic. Real hands and their stopping points follow.
func _late_orders():
	for id in [11,32,21,26]:
		check(Foes.pursuit_rate(create_fight(id).s)==0,"early encounters and patrols "+str(id))
	for id in [13,36,109,47]:
		for difficulty in 3:
			check(Foes.pursuit_rate(create_fight(id,0,9173,[],difficulty).s)==[0,4,4][difficulty],"pursuit band "+str(id))
	var f=scenario(109,1,2)
	_cast(f,[1,1,1,1,1,1,1,1])
	var w=f.view()
	check(w.stars==2 and w.hits==3 and w.per_hit==16,"8 base, 4 from stars and 4 pursuit per hit")
	check(w.next_intent=="若未换幕 · 吞梦 · 现在收手预计3星*","forecast held stars and conditional move")
	check(f.end_turn() and f.s.last_attack.per_hit==16 and f.s.last_attack.hits==3,"same three attacks")
	check(f.view().intent=="吞梦 37" and f.s.stars==3 and f.s.played==0,"held stars, fresh play count")
	f=scenario(109,1,3)
	_cast(f,[2,2,2,2,2,2,2])
	check(f.s.stamps==[2] and f.view().per_hit==0,"interrupted song cannot pursue")
	check(f.end_turn() and f.s.last_attack.interrupted and f.s.last_attack.loss==0,"no ghost attack")
	f=create_fight(15)
	check(f.view().per_hit==26,"whale holds one star")
	f._damage(1000,true,2)
	check(f.view().per_hit==17,"broken stomach cancels the star boost and dulls the song")
	f=create_fight(109,0,9173,[32])
	f.s.foe_hp=floori(f.s.foe_max*.5)
	var forecast=f.view().next_intent
	check(f.end_turn() and f.s.stars==2 and f.s.weak==1,"phase reset and weakening relic")
	check(forecast=="换幕后 · 鲸歌 · 现在收手预计2星*" and f.view().intent=="鲸歌 31","forecast uses the next phase and its stars")
	for id in [110,111]:
		f=scenario(id,1,1)
		var before=f.view().per_hit
		if id==110:_cast(f,[1,1,1,1])
		else:
			for i in 3:_cast(f,[Foes.forbidden(f.s)])
		check(f.s.scales==3 and f.view().per_hit==before+(22 if id==110 else 19),"only first two scales gain force "+str(id))

# No changes to the deck, health, energy or draw order. Stop on each
# successive card from the same H3.8 opening, then resume the original.
func _long_turn_stops():
	var opening=Route.open("H3.8")
	check(not opening.is_empty(),"reach the bell keeper's last fight")
	if opening.is_empty():return
	var f=opening.fight
	var losses=[0,5,9,0,11,2,0,0,0]
	var attacks=[21,29,33,21,41,41,21,41,41]
	for key in "baacddggeeabaa":
		check(Route.move(f,key),"play authored card "+key)
		var w=f.view()
		if w.played==4:
			check(w.hand.size()==10 and w.energy==7 and w.block==24 and w.incoming==0,"full opening still possible")
			check("第6张" in w.mechanic and "上限20" in w.mechanic,"warning before committing")
		if w.played<6:continue
		var i=w.played-6
		var fork=Route.Fight.new()
		check(fork.load_data(JSON.parse_string(JSON.stringify(f.save_data()))) and fork.view()==w,"identical stop on reload")
		check(w.per_hit==attacks[i] and w.incoming==losses[i],"announced attack on card "+str(w.played))
		check(fork.end_turn() and w.hp-fork.s.hp==losses[i] and fork.s.last_attack.per_hit==w.per_hit,"resolved stop "+str(w.played))
		check(fork.s.stamps==w.stamps and w.next_intent=="若未换幕 · 鲸歌 · 现在收手预计1星*" and fork.s.stars==1 and fork.view().intent=="鲸歌 10×3","stamps carry, pursuit resets")
	f=Route.open("K3.8").fight
	for key in ">cdcb<cbbb2bcdaba":check(Route.move(f,key),"pearl opening "+key)
	check(f.s.played==14 and f.s.block==81 and f.view().per_hit==53 and f.s.foe_block==0,"25 cap, no pearl armor")
	check(f.end_turn() and f.s.last_attack.loss==0 and f.s.foe_hp==351,"an exceptional guard still works")
	print("H3.8 loss at stops 6–14: ",losses,". K3.8 blocked the capped pursuit.")

func _scripted_opens():
	# Every setup uses the same explicit input sequence. This checks data
	# coverage and persistence, not victory rates or route difficulty.
	var count=0
	for id in book.enemy_ids():
		for h in 4:
			for difficulty in 3:
				var f=create_fight(id,h,603,[0,15],difficulty)
				var copy=Fight.new()
				var view=f.view()
				check(view.hand.size()==6 and view.enemy==id,"defined six-card opening")
				check(f.play(0) and f.play(0),"play slot one twice")
				check(copy.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"midturn decode")
				check(copy.view()==f.view(),"identical telegraph on reload")
				check(copy.end_turn() and f.end_turn(),"resolve first enemy action")
				check(f.s.last_attack.kind==view.attack_kind and f.save_data()==copy.save_data(),"same after action")
				count+=1
	print("Fixed opening scripts ",count)
