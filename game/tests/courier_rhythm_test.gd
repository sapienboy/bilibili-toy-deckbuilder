extends SceneTree
## 固定出牌顺序。面板、合印和存档必须看到同一张牌、同一个对象。
const Fight=preload("res://scripts/stage_fight.gd")
const Book=preload("res://scripts/book.gd")
var book=Book.new()
var checks=0
var bad=0
func expect(value:bool,why:String):
	checks+=1
	if value:return
	bad+=1
	printerr("FAIL ",why)

func playfield(h:int,hand:Array):
	var f=Fight.new()
	var cap=book.hero(h).hp
	f.start({"hero":h,"hp":cap,"max_hp":cap,"rules":7,"difficulty":1,"chapter":1,
		"wins":1,"relics":[],"deck":book.starter(h)},11,false,992+h)
	f.s.foe_block=0
	f.s.ward=0
	f.s.hand=hand.duplicate()
	f.s.energy=4
	f.s.energy_capacity=4
	return f

func saved(f):
	var copy=Fight.new()
	expect(copy.load_data(f.save_data()) and copy.s==f.s,"save and restore "+str(f.s.hero))
	return copy

func sword():
	var f=playfield(0,["0_01","0_00","0_02","0_00"])
	expect(not f.ability(0) and f.play(0) and f.play(0),"tide and blade")
	expect(f.condition_ready(0) and f.outlook(0).seal.contains("燕返"),"third suit highlighted")
	expect(f.play(0) and f.s.echo_suit==0 and f.s.stamps.is_empty(),"remember middle blade")
	f=saved(f)
	var loss=f.outlook(0).loss
	var hp=f.s.foe_hp
	expect(f.condition_ready(0) and f.play(0) and hp-f.s.foe_hp==loss and loss==12,"return with exact preview")
	expect(f.s.last==0 and f.s.flashes==2 and not f.s.has("echo_suit"),"single use")
	var miss=playfield(0,["0_01","0_01"])
	miss.s.stamps=[2,0]
	expect(miss.play(0) and miss.play(0) and miss.s.flashes==1 and not miss.s.has("echo_suit"),"wrong color lets it go")
	var g=playfield(0,["0_25","0_46"])
	expect(g.play(0) and g.s.feather==2 and g.condition_ready(0),"feather conversion")
	var energy=g.s.energy
	expect(g.play(0) and g.s.feather==0 and g.s.energy==energy,"trade feathers for energy")

func captain():
	for armor in [0,12,13]:
		var f=playfield(1,["1_01","1_24"])
		f.s.cargo=9
		f.s.block=8
		f.s.stamps=[0,2]
		f.s.foe_block=armor
		var before=f.s.foe_hp
		expect(f.play(0) and f.s.cargo==5 and f.s.foe_block==maxi(0,armor-12),"payload cap")
		expect(f.s.block==18 and before-f.s.foe_hp==maxi(0,12-armor),"keeps guard and respects armor")
	var g=playfield(1,["1_24","1_04"])
	g.s.foe_block=10
	expect(g.play(0) and g.s.block==5 and g.s.foe_block==0 and g.s.resource==2,"steal shield before hit")
	expect(not g.condition_ready(0),"no free clean bonus turn one")
	g.s.turn=2
	g.s.clean=true
	g._previews.clear()
	expect(g.condition_ready(0),"held line")
	g.s.hurt=true
	g.s.clean=false
	g._previews.clear()
	expect(not g.condition_ready(0),"clean round broken")

func ink():
	var f=playfield(2,["2_06","2_02","2_29","2_07"])
	f.s.resource=3
	f.s.stamps=[0,2]
	expect(f.ability_info().slot==0 and f.condition_ready(3),"real margin on a second card")
	f.s.draw=["2_00"]
	expect(f.play(3) and f.s.energy==4 and f.s.hand[0]=="2_06" and f.s.future==0 and f.s.resource==3,"take energy now")
	expect(f.play(0) and f.s.future==0 and f.s.resource==7,"can still play the copied card")
	f._pass_hand()
	expect(f.s.slow==4 and f.s.delay==9 and f.s.hand.is_empty() and f.s.future==0,"unplayed cards remain separate")
	var g=playfield(2,["2_06","2_22","2_02","2_53","2_05"])
	g.s.resource=4
	g.s.stamps=[1,2]
	g.s.sealed=0
	g.s.kindled=1
	expect(g.ability_info().slot==2 and g.play(4) and g.s.block==4,"skip locked and burning margins")
	expect(not g.s.has("sealed") and g.s.hand[2]=="2_02","seal opens lock and keeps margin")
	var prior=g.s.energy
	expect(g.play(3) and g.s.block==15 and g.s.energy==prior-1,"right margin skips earlier energy and reads 点梦")
	var w=playfield(2,["2_19","2_07","2_03"])
	expect(not w.condition_ready(0) and not w.condition_ready(1),"blank future and no other left card")
	w.s.extra=1
	w._previews.clear()
	expect(w.condition_ready(0),"stored draw activates margin bridge")

func market():
	var f=playfield(3,["3_23","3_08","3_10"])
	expect(f.s.known_top==f.s.draw.back(),"show opening top")
	f.s.draw=["3_12","3_00"]
	f.s.known_top="3_00"
	f.s.stamps=[0,2]
	expect(f.condition_ready(2) and f.play(0) and f.s.chips==2 and f.s.known_top=="","read then consume free top")
	expect(not f.condition_ready(0) and not f.condition_ready(1),"drawing is not playing")
	expect(f.play(2) and f.condition_ready(0),"free then paid")
	f=saved(f)
	expect(f.condition_ready(0) and f.play(0) and not f.s.last_free,"paid resets rhythm")
	var g=playfield(3,["3_04","3_03"])
	g.s.draw=["3_03"]
	g.s.known_top="3_03"
	g.s.stamps=[1,2]
	expect(g.condition_ready(0) and g.play(0) and g.hand_card(1).cost==0 and g.hand_card(0).cost==2,"discount belongs to pulled copy")
	g=saved(g)
	expect(g.play(0) and g.hand_card(0).cost==0 and g.s.gratis==[0],"free index moved with card")
	var energy=g.s.energy
	expect(g.play(0) and not g.s.has("gratis") and g.s.last_free and g.s.energy==energy,"played free once")

func _initialize():
	sword()
	captain()
	ink()
	market()
	print("Courier decisions | ",checks," checks, ",bad," failures")
	quit(int(bad>0))
