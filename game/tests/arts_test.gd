extends SceneTree
## Headless scenarios for the automatic three-colour imprints and their interaction with the
## growth choices. Does not require window, art or audio files.
const Fight = preload("res://scripts/fight.gd")
const Book = preload("res://scripts/book.gd")
const Weave = preload("res://scripts/weave.gd")
var book=Book.new()
var total=0
var failures=0

func _init():
	_interfaces()
	_skills()
	_ink()
	print("art checks: ",total,", failures: ",failures)
	quit(1 if failures else 0)

func check(condition:bool,label:String):
	total+=1
	if not condition:
		failures+=1
		if failures<20: printerr("FAIL: ",label)

func start(h:int,t:int=-1,a:int=-1,enemy:int=0) -> RefCounted:
	var f=Fight.new()
	var hp=book.hero(h).hp
	f.start({"hero":h,"hp":hp,"max_hp":hp,"deck":book.starter(h),"relics":[],"chapter":1,
		"difficulty":1,"rules":7,"talent":t,"awakening":a,"delivery":{"objective":"三色合印"}},enemy,false,190)
	return f

func same(f) -> RefCounted:
	var copy=Fight.new()
	check(copy.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"decoded game")
	check(copy.s==f.s and copy.ability_info()==f.ability_info(),"art state survives round trip")
	return copy

func _interfaces():
	var names=[]
	for h in 4:
		var f=start(h)
		var old=f.save_data()
		var info=f.ability_info()
		check(info.options.size()==1 and info.title==book.art(h).name and not info.title in names,"one unique skill")
		names.append(info.title)
		check(f.save_data()==old and not f.ability(1) and not f.ability(2) and f.save_data()==old,"no retired skill")
		for t in [-1,0,1]:
			for a in [-1,0,1]:
				f=start(h,t,a,11)
				f.s.hand=["%d_01"%h,"%d_00"%h]
				f.s.stamps=[2,0]
				if h==1:f.s.cargo=4
				var copy=same(f)
				var view=f.save_data()
				check(f.ability_info().ready and not f.ability(0) and f.save_data()==view,"manual cast unavailable")
				check(f.play(0) and copy.play(0) and copy.s==f.s,"same imprint after restore")
				check(f.s.art_used and f.s.art_count==1 and not f.s.has("postmark"),"on third card")
				check(f.s.played==1 and f.s.stamps.is_empty() and f.s.energy==2+int(h==3 and a==1),"no implicit energy refund, only awakening on catching a free card")
				same(f)
				check(f.end_turn() and not f.s.art_used,"new turn")
				same(f)

func _skills():
	var f=start(0)
	f.s.hand=["0_00","0_01","0_02","0_01"]
	var hp=f.s.foe_hp
	check(f.play(0) and f.play(0) and f.play(0) and f.s.echo_suit==1,"sword")
	check(f.s.stamps.is_empty() and f.s.foe_hp==hp-16 and f.s.flashes==1 and f.s.hand==["0_01","0_00"],"blade then chase")
	check(f.end_turn() and f.s.echo_suit==1,"middle suit remembered")
	f.s.hand=["0_01"]
	check(f.play(0) and f.s.flashes==1 and not f.s.has("echo_suit"),"returning blade")
	f=start(1)
	f.s.hand=["1_00","1_01","1_02"]
	hp=f.s.foe_hp
	check(f.play(0) and f.s.cargo==2 and f.play(0) and f.s.cargo==2 and f.s.bank==4,"load with starters")
	check(f.play(0) and f.s.foe_hp==hp-17 and f.s.cargo==0 and f.s.block==12,"shield cannon")
	f=start(3)
	f.s.draw.append("3_05")
	f.s.hand=["3_01"]
	f.s.stamps=[0,2]
	check(f.play(0) and f.s.chips==2 and f.s.hand.back()=="3_05","already free catch")
	f=start(0)
	f.s.energy=6
	f.s.energy_capacity=6
	f.s.hand=["0_00","0_01","0_02","0_01","0_02","0_00"]
	for i in 6:check(f.play(0),"six real cards")
	check(f.s.art_count==2 and f.s.energy==2,"repeatable, no cooldown")
	f=start(0)
	f.s.postmark=[3,1]
	f.s.triggers=1
	f=same(f)
	f.s.hand=["0_01","0_01"]
	check(f.play(0) and f.s.energy==3 and f.play(0) and f.s.energy==2,"one legacy refund survives")

func _ink():
	var f=start(2)
	f.s.hand=["2_06","2_06"]
	check(f.play(0) and f.s.resource==4 and f.play(0) and f.s.resource==6,"first star only")
	var old=f.s.foe_hp
	f.s.foe_block=20
	f.s.stamps=[0,2]
	f.s.hand=["2_01"]
	check(f.play(0) and f.s.resource==6 and old-f.s.foe_hp==6 and f.s.foe_block==20,"no margin, capped pierce")
	check(f.end_turn() and f.s.resource==4 and old-f.s.foe_hp==12,"ink tick then fade")
	check(f.s.dream==0 and f.s.ash==0 and f.s.dream_age==0,"only ink")
