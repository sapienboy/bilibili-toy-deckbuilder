extends SceneTree
## Fixed seeds and explicit action lists. Synthetic microstates isolate a
## broken component or a reflected blow; no random decisions or automated AI.
const Fight=preload("res://scripts/fight.gd")
const Book=preload("res://scripts/book.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Foes=preload("res://scripts/foes.gd")
const Form=preload("res://scripts/formation.gd")
const Orders=preload("res://scripts/enemy_orders.gd")
const Mist=preload("res://scripts/mist_chart.gd")
const Shore=preload("res://scripts/shore_return.gd")
const Tide=preload("res://scripts/tide_archive.gd")
var book=Book.new()
var checks=0
var failures=0
var cases=0
var orders=0
var reward_cases=0

class SingleCrossing:
	extends "res://scripts/voyage.gd"
	# Control: pre-formation crossing ports, including their original RNG use.
	func _port(kind:String,row:int,col:int,who:int=-1)->Dictionary:
		if row!=d.crossing_at:return super._port(kind,row,col,who)
		return {"kind":kind,"label":"护送" if kind=="fight" else "闯关",
			"desc":book.enemy(who).name+(" · 多得14邮贝，不选牌" if kind=="fight" else " · 精英，三选一升级牌，无信物"),
			"next":[],"enemy":who,"crossing":true}

func _init():
	_world()
	_parties()
	_orders()
	_synergies()
	_parts()
	_statuses()
	_integrity()
	print("Fixed combat openings ",cases,"; kill orders ",orders,"; reward comparisons ",reward_cases)
	print("formation suite: ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		if failures<=24:printerr("FAIL ",label)

func _cfg(h:int,zone:int,relics:Array=[],level:int=1)->Dictionary:
	return {"map_id":zone,"hero":h,"hp":90,"max_hp":90,"deck":book.starter(h),
		"difficulty":level,"wins":1,"relics":relics,"chapter":1+floori(zone*.5)}

func battle(id:int,h:int=0,relics:Array=[],level:int=1)->RefCounted:
	var z=0
	for i in 6:
		if id in book.foe_pool(i)+book.elite_pool(i)+book.boss_pool(i):
			z=i
			break
	var f=Fight.new()
	var config=_cfg(h,z,relics,level)
	var elite=id in book.elite_pool(z)
	if not book.is_boss(id):config.formation=Form.lineup(z,id,elite)
	f.start(config,id,elite,23873)
	return f

func mirror(f)->RefCounted:
	var clone=Fight.new()
	var saved=f.save_data()
	var ok=clone.load_data(JSON.parse_string(JSON.stringify(saved)))
	check(ok,"JSON load "+str(f.s.enemy))
	if not ok:return f
	check(clone.s==saved and clone.view()==f.view(),"unmodified readback "+str(f.s.enemy))
	return clone

func _approach(v,row:int,choice:int):
	# Other landings are staged to isolate the crossing. Open and leave
	# every shore stop on the route so promised errands move exactly as
	# they do for a player. No story reward is added to either control.
	var d=v.d
	if d.page.kind=="relic":
		var start=v.info().options[0]
		check(v.act(start.action,start.arg),"take the starting item")
	# Parallel patrols may now lead to different exits. Work backwards from
	# this requested crossing and then traverse the chosen real links.
	var route=[choice]
	for i in range(row-1,-1,-1):
		var at=d.rows[i].find_custom(func(n):return route.front() in n.next)
		check(at>=0,"no parent for crossing")
		if at<0:return
		route.push_front(at)
	for i in row:
		var at=route[i]
		check(i==0 or at in d.rows[i-1][d.path.back()].next,"disconnected patrol")
		v._map_page()
		var node=d.rows[i][at]
		if node.has("event"):
			v._map_page()
			check(v.act("voy_node",at) and d.page.kind=="event","open a visited shore stop")
			check(v.act("voy_leave") and d.floor==i+1,"return from shore without a reward")
		else:
			d.path.append(at)
			d.floor+=1
	v._map_page()
	check(v.act("voy_node",choice) and d.stage=="battle","take the actual crossing")

func _world():
	var visited=0
	for z in 6:
		for base_seed in [111,126,2029]:
			var chapter=1+floori(z*.5)
			var serial=base_seed
			while Mist.sea(serial,chapter)!=z:serial+=10007
			var a=Voyage.new()
			var b=SingleCrossing.new()
			for v in [a,b]:
				v.start(0,1,serial)
				while v.d.chapter<chapter:
					v.d.history.append(Mist.sea(serial,v.d.chapter))
					v.d.letters.append(Tide.STAMPS[v.d.chapter-1])
					if v.d.chapter==1:v.d.talent=0
					else:v.d.awakening=0
					v.d.chapter+=1
					v._region_page()
				var assigned=v.info().options
				check(assigned.size()==1 and assigned[0].arg==z,"expected single assigned sea")
				check(v.act(assigned[0].action,assigned[0].arg),"take assigned sea")
			check(a.d.rng==b.d.rng and a.d.keepers==b.d.keepers,"same navigation stream and keepers")
			var row=a.d.crossing_at
			var band_count=0
			var linked=0
			for i in a.d.rows.size():
				var cells=a.d.rows[i]
				for j in cells.size():
					var node=cells[j]
					var base=b.d.rows[i][j]
					if i==row:
						band_count+=1
						var planned=Form.lineup(z,node.enemy,node.kind=="elite")
						check(node.formation==planned and planned[0]==base.enemy,"correct regional escorts")
						check(planned.size()==(3 if node.kind=="elite" else 2),"two and three")
						check(node.next==base.next,"unaltered links")
					elif node.get("company",false):
						linked+=1
						check(node==base and node.kind=="fight" and node.formation==Form.lineup(z,node.enemy,false) and not node.has("crossing"),"additional regional pair outside the freight contract")
					else:check(node==base and not node.has("formation"),"unaltered single encounter")
			check(linked==1,"one independently offered coastal pair")
			check(band_count==2,"exactly one crossing with two choices")
			# These fixtures move the route cursor to the crossing, preserving
			# the generated ports and page RNG. Full journeys are a separate suite.
			for choice in 2:
				var active=[]
				for original in [a,b]:
					var v=Voyage.new() if original==a else SingleCrossing.new()
					v.d=original.d.duplicate(true)
					_approach(v,row,choice)
					active.append(v)
				var run=active[0]
				var solo=active[1]
				var page=run.info()
				check(page.formation==run.d.rows[row][choice].formation,"page references same party")
				check(page.battle_seed==solo.info().battle_seed,"same battle seed")
				var restored=Voyage.new()
				var route="%d / %d / %d"%[z,serial,choice]
				check(restored.load_data(JSON.parse_string(JSON.stringify(run.save_data()))),"route reload "+route)
				check(restored.info()==page,"formation survives route reload "+route)
				var bad=run.save_data()
				bad.page.formation[1]=111
				check(not restored.load_data(bad),"mismatched formation rejected")
				var prior=Voyage.new()
				check(prior.load_data(solo.save_data()) and not prior.info().has("formation"),"legacy crossing remains solo "+route)
				for id in run.d.seen_events:
					if not Shore.opening(id):continue
					visited+=1
					bad=run.save_data()
					bad.seen_events.erase(id)
					check(not restored.load_data(bad),"reject a missing shore stop "+route)
				var f=Fight.new()
				f.start(run.d,page.enemy,page.elite,page.battle_seed)
				check(f.view().targets.size()==page.formation.size(),"battle from actual page")
				f._damage(500,true)
				var snapshot=run.save_data()
				check(f.s.foe_hp==0 and f.s.outcome=="","captain alone is not victory")
				check(not run.finish_battle(f.view()) and snapshot==run.save_data(),"no early settlement")
				var forged=f.view()
				forged.outcome="win"
				check(not run.finish_battle(forged) and snapshot==run.save_data(),"living targets reject victory receipt")
				for i in range(1,page.formation.size()):f._damage(500,true)
				var receipt=f.view()
				check(run.finish_battle(receipt) and solo.finish_battle(receipt),"settle party exactly once")
				check(run.d.rng==solo.d.rng and run.d.gold==solo.d.gold,"rewards use same stream")
				check(run.d.stage==solo.d.stage and run.d.page.options==solo.d.page.options,"same reward options")
				check(not run.finish_battle(receipt),"duplicate receipt rejected")
				reward_cases+=1
	check(visited>=2,"both crossings after an opened errand")

func _parties():
	for z in 6:
		for id in book.foe_pool(z)+book.elite_pool(z):
			for hero in 4:
				for level in 3:
					cases+=1
					var f=battle(id,hero,[],level)
					var s=f.view()
					var total=0
					var actors=[]
					check(s.has_squad and s.target==0,"leader starts selected")
					for i in s.targets.size():
						var slot=s.targets[i]
						total+=slot.max_hp
						check(slot.id not in actors and slot.kind==("main" if i==0 else "ally"),"independent slots")
						actors.append(slot.id)
						check(slot.name==book.enemy(slot.id).name and slot.trait!="" and slot.intent!="","complete intent data")
						check(slot.alive and slot.hp==slot.max_hp,"initial hp")
						var before=f.save_data()
						check(f.aim(i) and f.view().target==i,"switch living target")
						check(f.s.seed==before.seed and f.s.energy==before.energy and f.s.played==before.played,"free aim")
						var aimed=f.save_data()
						check(f.outlook(0).get("target")==i and f.save_data()==aimed,"preview locked, not consumed")
					check(absf(total-Foes.max_health(f.s)*(1.06 if s.targets.size()==3 else 1.04))<=1.51,"split total health")
					var copy=mirror(f)
					check(f.play(0) and copy.play(0),"play one fixed slot")
					check(f.view()==copy.view(),"same reactions after reload")
					var loss=f.view().incoming
					var health=f.s.hp
					check(f.end_turn() and copy.end_turn(),"dispatch all enemies")
					check(f.s.hp==health-loss and f.s==copy.s,"forecast and replay agree")
					var actions=f.s.last_attack.actions
					for i in actions.size():
						var entry=actions[i]
						check(s.targets[entry.index].id==entry.id and entry.kind!="" and entry.hits>=0,"source tagged actions")
					var shown=f.view()
					shown.targets[0].hp=-1
					check(f.s.foe_hp>=0,"targets do not alias")
					check(f.view().targets.size()==s.targets.size(),"stable index after turn")

func _orders():
	for z in 6:
		for trio in [false,true]:
			var id=book.elite_pool(z)[0] if trio else book.foe_pool(z)[0]
			var tapes=[[0,1],[1,0]]
			if trio:tapes=[[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]
			for tape in tapes:
				var f=battle(id,0,[5,14,33])
				f.s.hp=12
				var team=f.view().targets
				for k in tape.size():
					var index=tape[k]
					check(f.aim(index),"select slot before defeat")
					f._damage(500,true)
					var after=f.view()
					check(after.targets.size()==team.size() and not after.targets[index].alive,"keep defeated slot")
					check(after.targets[index].id==team[index].id and after.targets[index].hp==0,"keep identity")
					var old=f.save_data()
					check(not f.aim(index) and old==f.save_data(),"dead cursor rejected")
					if k<tape.size()-1:
						check(f.s.outcome=="" and after.targets[f.s.target].alive,"next target alive")
						check(f.s.hp==12 and f.s.bonus_gold==0,"rewards not paid per foe")
					f=mirror(f)
				check(f.s.outcome=="win" and f.s.hp==22 and f.s.bonus_gold==5,"exactly one victory effect")
				var done=f.save_data()
				f._damage(400,true)
				check(not f.play(0) and not f.aim(0) and not f.end_turn() and f.s==done,"final outcome frozen")
				orders+=1

func _synergies():
	var f=battle(30)
	var original=f.s.foe_block
	var fury=f.view().targets[2].per_hit
	f._damage(500,true,1)
	f._previews.clear() # direct setup, outside play()
	check(f.s.foe_block==original-4 and f.view().targets[2].per_hit==fury+3,"withdraw guard, trigger vengeance")
	f=battle(33)
	check(f.view().targets[1].hits==2,"twin attack")
	f.s.hand=["0_02","0_01"]
	f.play(0)
	check(f.view().targets[2].per_hit==0,"star opener")
	f.play(0)
	check(f.view().targets[1].hits==1,"two suits stop wing")
	f=battle(36)
	f._damage(9,true,0)
	f.s.hand=["0_01","0_01"]
	var twin=mirror(f)
	var health=f.s.foe_hp
	f.end_turn()
	twin.play(0)
	twin.play(0)
	twin.end_turn()
	check(f.s.foe_hp==health+6 and twin.s.foe_hp==health,"same color severs heal")
	check(twin.s.last_attack.actions[2].hits==0,"tide interrupts dance")
	f=battle(39)
	check(Form.defender(f.s)==1 and f.view().targets[1].hits==0,"first shield")
	f.end_turn()
	check(Form.defender(f.s)==2 and f.view().targets[1].hits==1 and f.view().targets[2].hits==0,"rotate shield")
	f=battle(43)
	var base=f.view().targets[1].per_hit
	f._damage(500,true,0)
	f._previews.clear() # direct setup, outside play()
	check(f.view().targets[1].per_hit==base+3,"wail begins")
	f.s.hand=["0_02"]
	f.play(0)
	check(f.view().targets[1].per_hit==base,"star soothes")
	f=battle(45)
	check(f.view().targets[2].hits==2,"ignite two")
	f.s.hand=["0_02"]
	f.play(0)
	check(f.view().targets[1].per_hit==0 and f.view().targets[2].hits==1,"star breaks ignite")

func _parts():
	for id in range(11,17):
		var f=battle(id)
		check(f.view().targets.size()==3 and not f.view().has_squad,"two optional parts")
		for slot in [1,2]:
			var g=battle(id)
			var item=g.view().targets[slot]
			check(item.kind=="part" and item.trait!="" and item.id==200+2*(id-11)+slot-1,"part index")
			var before=g.s.foe_hp
			check(g.aim(slot) and g.outlook(0).get("target")==slot,"part selected")
			g._damage(1000,true)
			check(g.s.foe_hp==before and g.s.target==0 and g.s.outcome=="" and not g.view().targets[slot].alive,"broken part never pays")
			check(not g.aim(slot),"cannot reselect")
			g=mirror(g)
			g.s.foe_hp=floori(g.s.foe_max*.5)
			g.end_turn()
			check(g.s.phase==2 and not g.view().targets[slot].alive,"break survives transition")
			if id==11 and slot==1:check(Foes.attack(g.s)==0,"hammer blocks all bells")
			if id==11 and slot==2:check(g.s.foe_block==14,"claw reduces armor")
			if id==12 and slot==1:check(g.view().wind_goal==2,"two suits in phase 2")
			if id==12 and slot==2:
				g.end_turn()
				check(Foes.attack(g.s)==Foes.amount(g.s,5,3)-3,"crown dulls feathers")
			if id==13 and slot==1:check(Foes.attack(g.s)==Foes.amount(g.s,13,1),"no extra attack")
			if id==13 and slot==2:check(g.s.energy==3 and g.s.order.size()==1,"no lock and short mask")
			if id==14:
				g.s.played=5 if slot==1 else 2
				var damage=Foes.amount(g.s,19,1)
				check(Foes.attack(g.s)==damage-(10 if slot==2 else 0),"pendulum and minute hand")
			if id==15:
				check(g.s.stars==(1 if slot==1 else 2),"star cap")
				if slot==2:check(Foes.attack(g.s)==Foes.amount(g.s,21,1)-3,"reduced whale song")
			if id==16:
				Foes.record_suit(g.s,Foes.forbidden(g.s))
				check(g.s.scales==(0 if slot==1 else 1),"first forbidden allowance")
				if slot==2:check(Foes.surge_guard(g.s)==0 and Foes.attack(g.s)==Foes.amount(g.s,17,1)+3,"pearl broken")
		f._damage(1000,true,0)
		check(f.s.outcome=="" and f.view().life_bar.down and f.end_turn() and f.s.phase==2,"first bar interrupts without payout")
		f._damage(1000,true,0)
		check(f.s.outcome=="win" and f.view().targets[1].alive and f.view().targets[2].alive,"leader-only boss victory")
		mirror(f)
	for id in range(100,112):check(battle(id).view().targets.is_empty(),"variant unchanged")

func _statuses():
	var f=battle(0)
	f.s.hand=["0_03"]
	f.s.sides[0].hp=1
	var before=f.s.foe_hp
	f.aim(1)
	check("击倒" in f.preview(0) and f.play(0),"side knockout preview")
	check(f.s.foe_hp==before-5 and f.s.ward==0,"unused hit transfers")
	f=battle(0,2)
	f.s.resource=f.s.foe_hp
	var loss=f.view().incoming
	f.end_turn()
	check(f.s.foe_hp==0 and f.s.target==1 and f.s.last_attack.ink_kill and f.s.last_attack.actions.size()==1,"ink leaves one attacker")
	check(loss>0 and f.s.last_attack.loss==loss,"partial ink does not stop turn")
	f=battle(0,1)
	f.aim(1)
	f.s.resource=4
	# Do not mix an unplayed 撞角 next-turn strike into the reflection sample.
	f.s.hand=["1_00","1_00"]
	var first=f.s.foe_hp
	var other=f.s.sides[0].hp
	f.end_turn()
	check(f.s.foe_hp==first and f.s.sides[0].hp==other-4,"thorns returned to each attacker")
	f=battle(0,1)
	f.aim(1)
	f.s.cargo=6
	f.s.hand=["1_02"]
	f.s.stamps=[0,1]
	before=f.s.foe_hp
	check(f.play(0) and f.s.foe_hp==before and f.s.sides[0].hp==f.s.sides[0].max_hp-10,"cannon uses cursor")
	f=battle(0,0,[74])
	f.s.hand=["0_01"]
	f.s.stamps=[2,0]
	var helper=f.s.sides[0].hp
	f.aim(1)
	check(f.play(0) and f.s.sides[0].hp==maxi(0,helper-17),"seal and matching relic use cursor")
	f=battle(0)
	f.s.sides[0].hp=1
	f.s.stamps=[1,2]
	f.s.hand=["0_00"]
	f.aim(1)
	before=f.s.foe_hp
	f.play(0)
	check(f.s.foe_hp==before-7 and f.s.cut==0 and f.s.echo_suit==2 and f.s.sides[0].hp==0 and f.s.target==0,"a new follow-up switches away from a defeated target")
	f=battle(30,0,[10])
	f.s.hp=1
	f.end_turn()
	check(f.s.outcome=="" and 10 in f.s.used,"single rescue vs joint attack")
	f.s.hp=1
	f.end_turn()
	check(f.s.outcome=="lose","rescue not repeated")

func _integrity():
	var f=battle(39)
	f.aim(1)
	var snap=f.save_data()
	for field in ["target","id","hp","block","team_zone","alive"]:
		var bad=snap.duplicate(true)
		match field:
			"target":bad.target=5
			"id":bad.sides[0].id=111
			"hp":bad.sides[0].hp=-1
			"block":bad.sides[1].block=-8
			"team_zone":bad.team_zone=0
			"alive":bad.sides[0].hp=0
		check(not f.load_data(bad) and snap==f.save_data(),"reject "+field)
	var old=battle(13).save_data()
	for field in ["sides","target","ward","grace","team_zone","last_break"]:old.erase(field)
	check(f.load_data(old) and f.view().targets.size()==3,"old guardian gains parts")
	var ordinary=Fight.new()
	ordinary.start(_cfg(0,0),0,false,121)
	check(ordinary.view().targets.is_empty() and not ordinary.aim(0),"ordinary single unchanged")
