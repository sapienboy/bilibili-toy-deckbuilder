extends SceneTree
## Run against the production data in-process with one known test rig. No
## player's data is read or written. Type and range violations fail atomically.
const Shelf=preload("res://lab/sheets.gd")
const Bench=preload("res://lab/practice.gd")
const Tune=preload("res://scripts/tuning.gd")
const Book=preload("res://scripts/book.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/fight.gd")
const Desk=preload("res://lab/run.gd")
const Foes=preload("res://scripts/foes.gd")
var model=Shelf.new()
var checks=0
var errors=0

func expect(is_ok:bool,msg:String):
	checks+=1
	if is_ok:return
	errors+=1
	if errors<=16:printerr("FAIL ",msg)

func rig():
	var v=Voyage.new()
	Bench.stage(v,model.game)
	var f=Fight.new()
	f.start(v.d,model.game.enemy,v.d.page.elite,model.game.seed)
	return f

func content():
	var vanilla=Book.new()
	var effects=vanilla._cards
	model.open(false)
	expect(effects==model.book._cards,"untouched cards changed")
	expect(model.sections.map(func(items):return items.size())==[304,154,4,61],"coverage")
	for group in model.index:
		expect(group in Tune.groups and Tune.groups[group].size()>=1,"missing "+group)
		if group.begins_with("card/"):
			expect(Tune.groups[group].size()>=2,"cost only "+group)
			var card=model.book.card(model.index[group].id)
			expect(card.text==model.face(group),"printed card effect "+group)
	for k in Tune.fields:
		var p=Tune.fields[k]
		expect(p.lo<=p.base and p.hi>=p.base and p.group in model.index and k in Tune.groups[p.group],"invalid "+k)
	# Change every value once. Each new effect must reach the parsed table,
	# not just the label or the displayed price.
	var data=model.document()
	for key in Tune.fields:
		var f=Tune.fields[key]
		data.values[key]=f.base+1 if f.base<f.hi else f.base-1
	expect(model.load_text(JSON.stringify(data)),"full plan refused "+model.last_error)
	for group in model.index:
		var item=model.index[group]
		if item.section==0:
			var before=effects[item.id]
			var after=model.book.card(item.id)
			expect(after.cost!=before.cost and before.fx!=after.fx,"unchanged operation "+group)
			expect(after.text!=before.text,"stale card text "+group)
			for key in Tune.groups[group]:
				if key.ends_with("/cost"):continue
				var code=key.get_file().split("_",true,1)[1]
				var amount=data.values[key]
				var op_name="coin" if code=="twocoin" else code
				expect(after.fx.any(func(op):return op[0]==op_name and op[1]==amount),"missing numeric operation "+key)
		elif item.section==1:
			expect(item.text!=model.book.relic(item.id).text,"stale token "+group)
		elif item.section==2:expect(model.book.hero(item.id).hp==data.values[group+"/hp"],"wrong life")
		else:
			var choice=Shelf.DEFAULT_GAME.duplicate()
			choice.enemy=item.id
			if item.id==112:choice.rank=5
			model.game=choice
			var f=rig()
			var save=f.save_data()
			expect(f.s.foe_hp>0 and f.s.hp==model.book.hero(0).hp and f.s.hand.front()==choice.card,"ready "+group)
			expect(f.s.hand.size()==6 and f.s.energy==4,"resource "+group)
			var loaded=Fight.new()
			expect(loaded.load_data(JSON.parse_string(JSON.stringify(save))) and loaded.s==save,"restore "+group)
			expect(f.end_turn(),"no turn "+group)
	model.game=Shelf.DEFAULT_GAME.duplicate()
	model.reset()

func one_at_a_time():
	var base={}
	for k in model.index:
		if model.index[k].section<2:base[k]=model.face(k)
	for column in 6:
		var targets={}
		var data=model.document()
		data.values={}
		for key in base:
			if Tune.groups[key].size()<=column:continue
			var field_key=Tune.groups[key][column]
			if field_key.ends_with("/cost"):continue
			var f=Tune.fields[field_key]
			data.values[field_key]=f.base+1 if f.base<f.hi else f.base-1
			targets[key]=field_key
		expect(model.load_text(JSON.stringify(data)),model.last_error)
		for k in targets:
			var text=model.face(k)
			if text==base[k]:print("STALE ",targets[k]," ",base[k])
			expect(text!=base[k],"value not reflected "+targets[k])
	model.reset()

func contact():
	var before=rig()
	# The training opponent has no extra hull, so each point can be tracked.
	var hp=before.s.foe_hp
	expect(before.s.hand[0]=="0_00" and before.play(0),"first sword")
	var initial=hp-before.s.foe_hp
	var change={"card/0_00/fx0_a":19,"card/0_00/cost":2,"card/0_00+/cost":0,
		"relic/2/0":11,"enemy/0/hp":150,"enemy/0/0_0_power":18,
		"hero/0/hp":99,"hero/0/energy":5,"hero/0/draw":7}
	var source=model.document()
	source.values=change
	source.bench.relic=2
	expect(model.load_text(JSON.stringify(source)),"integrated trial "+model.last_error)
	var f=rig()
	var target=f.s.foe_hp
	var view=f.view()
	expect(target==150 and f.s.max_hp==99 and f.s.hand.size()==7 and f.s.energy==5,"stats "+str([target,f.s.max_hp,f.s.hand.size(),f.s.energy]))
	expect(view.per_hit==21 and f.s.plan[0]==18,"intent "+str([view.per_hit,f.s.plan]))
	expect(f.s.hand.front()=="0_00" and f.play(0) and f.s.energy==3,"cost")
	expect(target-f.s.foe_hp==19 and initial==5,"blade opener ignores seal")
	var other=rig()
	other.s.hand=["0_01","0_00","0_00"]
	expect(other.play(0) and other.play(0) and target-other.s.foe_hp==30,"first blade after tide adds edited seal")
	expect(other.play(0) and target-other.s.foe_hp==49,"second blade does not repeat seal")
	expect(model.book.card("0_00+").cost==0,"upgrade separate")
	var old_life=f.s.hp
	expect(f.end_turn() and f.s.hp==old_life-view.per_hit,"attack shown != contacted")
	var code=model.signature()
	var copy=JSON.stringify(model.document())
	var prior=model.decode(copy.replace(Shelf.VERSION,"0.8.0"))
	expect(prior.get("base")==Shelf.VERSION and prior.get("values")==model.document().values and prior.get("bench")==model.document().bench,"0.8.0 workshop draft")
	for bad in ["{}","[]","not json",copy.replace("19","99.5"),copy.replace("11","-55"),
		copy.replace("card/0_00/fx0_a","script"),copy.replace(Shelf.VERSION,"0.7.3"),copy.replace("whalefall.numeric.v2","whalefall.numeric.v1"),copy.replace("19","true"),copy.replace("0_00\"","2_00\"")]:
		expect(not model.load_text(bad) and model.signature()==code,"bad file changed settings "+bad.left(30))
	expect(model.undo() and model.changes.is_empty(),"one undo after import")
	expect(model.undo(true) and model.signature()==code,"redo entire import")
	expect(model.reset("card/0_00") and model.book.card("0_00").cost==1 and model.book.card("0_00+").cost==0,"independent reset")
	model.reset()
	model.remove_pin("relic")
	for h in 4:
		for suffix in ["","+"]:
			for slot in 76:
				var id="%d_%02d"%[h,slot]+suffix
				model.equip("card/"+id)
				var fair=rig()
				expect(fair.s.hand[0]==id and fair.s.hero==h,"opening card "+id)
				var first=fair.s.hand.duplicate()
				expect(fair.play(0),"could not play "+id)
				var next=rig()
				expect(next.s.hand==first,"restart "+id)

func authored_stats():
	# Isolate Q timing with a specific amount of the required resource. No
	# test setup enters the actual editor or alters a full voyage.
	var data=model.document()
	data.bench=Shelf.DEFAULT_GAME.duplicate()
	data.values={"hero/0/sword":16,"hero/1/cannon":5,"hero/2/splash":17,"hero/3/flip":4,
		"enemy/11/part0":25,"enemy/11/part1":33,"enemy/101/2_0_power":16,"enemy/101/2_1_power":30}
	expect(model.load_text(JSON.stringify(data)),model.last_error)
	var sword=rig()
	sword.s.hand=["0_02","0_00"]
	sword.s.stamps=[1,0]
	expect(not sword.ability(0) and sword.play(0),"prime second blade")
	var before=sword.s.foe_hp
	expect(sword.play(0) and before-sword.s.foe_hp==21,"extra sword damage")
	model.equip("hero/1")
	var cannon=rig()
	cannon.s.cargo=4
	cannon.s.hand=["1_02"]
	cannon.s.stamps=[0,1]
	var enemy=cannon.s.foe_hp
	expect(cannon.play(0) and enemy-cannon.s.foe_hp==5 and cannon.s.cargo==0,"cannon")
	model.equip("hero/2")
	var ink=rig()
	ink.s.resource=18
	ink.s.hand=["2_01"]
	ink.s.stamps=[0,2]
	enemy=ink.s.foe_hp
	expect(ink.play(0) and ink.s.resource==18 and enemy-ink.s.foe_hp==17,"ink")
	model.equip("hero/3")
	var cat=rig()
	cat.s.draw.push_back("3_05")
	cat.s.hand=["3_01"]
	cat.s.stamps=[0,2]
	expect(cat.play(0) and cat.s.chips==4 and cat.s.hand.back()=="3_05","free catch")
	model.equip("enemy/11")
	var crab=rig()
	expect(crab.s.sides[0].hp==25 and crab.s.sides[1].hp==33,"part overrides")
	model.equip("enemy/101")
	var phase=rig()
	expect(Foes.sequence(phase.s,2,1)[0]==16 and Foes.sequence(phase.s,2,2)[0]==30,"second movement plan")
	model.reset()

func old_plans():
	# A real 0.8 print, including both effects of the card whose order changed.
	var before=model.document()
	var data=before.duplicate(true)
	var expected={"card/0_03+/fx1_glide":2,"card/1_09+/fx0_breach":9,"card/1_20+/fx1_refit":10,
		"card/2_26+/fx0_page_draw":3,"card/3_35/fx1_cheap_draw":3,"card/3_35/fx0_b":4}
	data.values={"card/0_03+/fx1_flash":2,"card/1_09+/fx0_hit":9,"card/1_20+/fx1_b":10,
		"card/2_26+/fx0_draw":3,"card/3_35/fx0_cheap_draw":3,"card/3_35/fx1_b":4}
	for origin in ["0.8.0","0.8.1"]:
		data.base=origin
		var applied=model.load_text(JSON.stringify(data))
		expect(applied and model.document().values==expected,"import "+origin+" "+model.last_error)
		if not applied:continue
		var current=model.document()
		expect(current.base==Shelf.VERSION and model.decode(JSON.stringify(current))==current,"save under current version")
		var collide=data.duplicate(true)
		collide.values["card/3_35/fx0_b"]=2
		expect(not model.load_text(JSON.stringify(collide)) and model.document()==current,"two keys would edit one number")
		expect(model.undo() and model.document()==before,"undo "+origin)
	data.base=Shelf.VERSION
	expect(not model.load_text(JSON.stringify(data)) and model.document()==before,"do not reinterpret an invalid new document")

func _init():
	content()
	one_at_a_time()
	contact()
	authored_stats()
	old_plans()
	print("Desk rules ",checks," checks, ",errors," errors. Registered ",Tune.fields.size()," values across ",Tune.groups.size()," faces")
	quit(1 if errors else 0)
