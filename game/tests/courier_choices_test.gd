extends SceneTree
## 牌序、选中的实体、升阶、预览遮蔽与轮末回收。手牌只供校样，战损另用 courier_balance。
const Fight=preload("res://scripts/stage_fight.gd")
const Book=preload("res://scripts/book.gd")
const Life=preload("res://scripts/boss_life.gd")
var book=Book.new()
var n=0
var failed=0

func check(ok:bool,why:String):
	n+=1
	if not ok:
		failed+=1
		printerr("FAIL ",why)

func table(h:int,hand:Array):
	var f=Fight.new()
	var hp=book.hero(h).hp
	f.start({"hero":h,"chapter":1,"rules":7,"difficulty":1,"relics":[],"hp":hp,"max_hp":hp,
		"deck":book.starter(h),"wins":2},11,false,4181)
	f.s.hand=hand.duplicate()
	f.s.foe_block=0
	f.s.ward=0
	return f

func tally(s:Dictionary)->Array:
	var pile=s.draw+s.hand+s.discard+s.spent+s.gone
	pile.sort()
	return pile

func cast(f,slot:int):
	var old=f.save_data()
	var w=f.outlook(slot)
	var pile=tally(f.s)
	check(old==f.s and w==f.outlook(slot),"read-only forecast")
	check(f.play(slot),"legal play")
	check(pile==tally(f.s),"no duplication, including reservations")
	if w.get("damage",0)>0:check(old.foe_hp-f.s.foe_hp==w.loss,"loss preview")
	return w

func roundtrip(f):
	var t=Fight.new()
	check(t.load_data(JSON.parse_string(JSON.stringify(f.save_data()))) and t.s==f.s and t.view()==f.view(),"readback hero "+str(f.s.hero))

func sword():
	var cards=["0_00","0_01","0_02","0_03","0_01"]
	var f=table(0,cards)
	cast(f,0)
	check(f.condition_ready(0),"blade can be picked up")
	var note=cast(f,0)
	check("燕尾斩" in note.card_note and f.s.hand.back()=="0_00" and f.s.spent==["0_01"],"return the actual sword")
	check(f.view().returned_blade and f.s.energy==1 and f.condition_ready(0),"sword unlocks star refund")
	roundtrip(f)
	cast(f,f.s.hand.size()-1)
	check(f.s.foe_max-f.s.foe_hp==10 and f.s.block==5 and f.s.feather==2 and f.s.energy==0,"reprise earns feathers, no double slash")
	var chain=table(0,cards)
	for slot in [0,0,0]:cast(chain,slot)
	check(chain.s.echo_suit==1 and chain.s.energy==1 and chain.s.flashes==1,"paid star refunds only after pickup")
	cast(chain,1)
	check(chain.s.flashes==2 and chain.s.block==14 and chain.s.energy==0,"echo by spending the refunded energy on tide")
	f.end_turn()
	check(not f.view().returned_blade and f.s.feather==2,"only feathers persist")
	var miss=table(0,cards)
	cast(miss,0)
	cast(miss,1)
	check(not miss.condition_ready(0) or miss.outlook(0).seal!="","sword window expires")
	cast(miss,0)
	check("0_00" not in miss.s.hand,"no pickup after intervening star")
	var first=table(0,["0_28+","0_02","0_01+","0_28+"])
	cast(first,1)
	cast(first,0)
	check(first.s.returning==["0_28+"],"book a sword for next hand")
	cast(first,0)
	check(first.s.hand==["0_28+"] and first.s.spent.count("0_28+")==1,"reserved copy left alone")
	var before=tally(first.s)
	first.end_turn()
	check(tally(first.s)==before and first.s.hand[0]=="0_28+","return once before drawing")
	var held=table(0,["0_00","0_02","0_01+"])
	cast(held,0)
	cast(held,0)
	check("燕尾斩" in cast(held,0).card_note and held.s.hand==["0_00"],"upgraded reach")

func cargo():
	var f=table(1,["1_01","1_01","1_03"])
	f.s.block=6 # 敌方本轮15伤，留盾与撞击恰差3舱。
	cast(f,0)
	cast(f,0)
	check(f.s.bank==8 and f.s.block==18 and f.s.cargo==0,"stack allowance without cashing out")
	roundtrip(f)
	var fork=Fight.new()
	check(fork.load_data(f.save_data()),"repeatable turn")
	var strike=cast(fork,0)
	check(strike.damage==11 and fork.s.block==15 and "3" in strike.card_note,"ram pays three")
	check(f.end_turn() and fork.end_turn(),"land attacks")
	check(f.s.cargo==3 and fork.s.cargo==0 and not f.s.has("bank") and f.s.block==0,"spending shield changes next hold")
	var shared=table(1,["1_01"])
	shared.s.cargo=23
	shared.s.block=10
	shared.s.hold=1
	cast(shared,0)
	shared.end_turn()
	check(shared.s.cargo==24 and shared.s.block==16-shared.s.last_attack.per_hit-1,"kept shield not duplicated")
	var upgrade=table(1,["1_06+","1_02+"])
	cast(upgrade,0)
	check(upgrade.s.cargo==3 and upgrade.s.resource==0,"empty thorn upgrade still loads")
	var watch=cast(upgrade,0)
	check(upgrade.s.cargo==1 and upgrade.s.block==6 and upgrade.s.energy==1,"a loaded watch still costs energy")
	check(upgrade.s.hand.size()==2 and "抽2张" in watch.card_note,"two cargo draw bonus")
	for stock in [0,1,2]:
		var loadout=table(1,["1_02+"])
		loadout.s.cargo=stock
		loadout.s.draw=["1_00","1_01"]
		var next=cast(loadout,0)
		var count=2 if stock==2 else 1
		check(loadout.s.hand.size()==count and "抽%d张"%count in next.card_note,"count before unloading")
		check(loadout.s.cargo==0 and loadout.s.block==3*stock and loadout.s.energy==2,"paid watch "+str(stock))
	var full=table(1,["1_02+","1_01","1_01","1_01","1_01","1_01","1_01","1_01","1_01","1_01"])
	full.s.cargo=2
	check("抽1张" in cast(full,0).card_note and full.s.hand.size()==10,"respect remaining hand room")
	var empty=table(1,["1_02+"])
	empty.s.draw=[]
	empty.s.discard=[]
	empty.s.cargo=2
	check("无牌可抽" in cast(empty,0).card_note and empty.s.hand.is_empty(),"empty draw and discard")
	var corrupt=f.save_data()
	corrupt.bank=25
	check(not Fight.new().load_data(corrupt),"reject a forged allowance")

func ink():
	var f=table(2,["2_02","2_00","2_06","2_53"])
	var w=cast(f,0)
	check(w.subject=={1:"照抄"} and w.loss==3 and f.s.hand[0]=="2_00","copy left without spending it")
	var e=f.s.energy
	check(cast(f,2).subject=={1:"照抄"} and f.s.energy==e,"rightmost page gives energy")
	f.end_turn()
	check(f.s.energy==4 and f.s.last_attack.deferred_hit.loss==3,"the original pages still resolve")
	var g=table(2,["2_00","2_02","2_02","2_06"])
	g.s.sealed=0
	g.s.kindled=3
	check(g.outlook(1).subject=={2:"照抄"} and g.outlook(2).subject=={1:"照抄"},"same name, no self-copy, no burning or sealed page")
	var moon=table(2,["2_00","2_02","2_01+"])
	cast(moon,0)
	roundtrip(moon)
	check(cast(moon,1).shield==7,"月纱+ counts one held and one already played")
	moon.end_turn()
	check(not moon.s.has("read_pages"),"page history ends with the turn")
	var no=table(2,["2_02","2_03"])
	check(no.outlook(0).subject.is_empty() and not no.condition_ready(0),"no other page")
	var stop=table(2,["2_00","2_02"])
	stop.s.foe_hp=Life.reserve(stop.s)
	stop.s.stamps=[0,1]
	w=cast(stop,1)
	check(w.locked and w.damage==0 and "锁血" in w.card_note and "锁血" in w.seal,"no phantom copy loss")

func market():
	var f=table(3,["3_00","3_02","3_01","3_03","3_03"])
	f.s.draw=["3_03","3_00"]
	f.s.known_top="3_00"
	cast(f,0)
	check(f.s.known_top=="3_03" and f.s.draw==["3_00","3_03"],"sink visible only")
	check("2筹" in cast(f,0).card_note and f.s.chips==2,"price leaves top intact")
	check(cast(f,0).subject=={1:"置顶"} and f.s.hand==["3_03","3_03"] and f.s.gratis==[1],"left tie is the actual free catch")
	roundtrip(f)
	var hit=cast(f,1)
	check(hit.damage==14 and f.s.chips==0 and f.s.energy==1,"free finisher spends only stakes")
	var other=table(3,["3_01","3_00","3_03"])
	cast(other,0)
	check("猫爪剪影" in other.outlook(0).card_note,"warn before sinking your card")
	var shadows=table(3,["3_33","3_00","3_03","3_00"])
	shadows.s.gratis=[2]
	shadows.s.art_count=1
	shadows.s.sealed=3
	var nine=cast(shadows,0)
	check(nine.damage==18 and "2张零费牌" in nine.card_note,"count free copies but not a locked card")
	check(shadows.s.hand.size()==3 and shadows.s.gratis==[1],"counting free cards never spends them")
	var bell=table(3,["3_01+","3_03"])
	bell.s.resource=3
	bell.s.stamps=[0,2]
	bell.s.draw=["3_00"]
	bell.s.known_top="3_00"
	var catch=cast(bell,0)
	check("先抽" in catch.card_note and bell.s.hand[0]=="3_03" and bell.hand_card(0).cost==2,"fourth bell precedes seal")
	var a=table(3,["3_00"])
	a.s.draw=["3_03","3_00","3_02"]
	a.s.known_top="3_02"
	a.s.stamps=[1,2]
	a.s.awakening=1
	a.s.chime=7
	a.s.den=5
	var b=table(3,["3_00"])
	b.s=a.s.duplicate(true)
	b.s.draw=["3_00","3_03","3_02"]
	check(a.outlook(0)==b.outlook(0) and a.s.known_top==b.s.known_top,"hidden second card cannot signal bell, damage, or shield")
	a.play(0)
	b.play(0)
	check(a.s.chimes==1 and b.s.chimes==0,"only actual play can reveal the difference")

func tutor():
	for row in [[0,"0_13","0_03","0_01"],[2,"2_33","2_02","2_03"],[3,"3_35","3_00","3_03"]]:
		var f=table(row[0],[row[1]])
		f.s.discard=[row[2]]
		f.s.draw=[row[2],row[3]]
		f.s.known_top=row[3]
		var before=f.s.seed
		var w=cast(f,0)
		check(f.s.hand==[row[2]] and f.s.draw==[row[3]] and f.s.known_top==row[3],"only matching print")
		check(f.s.seed==before and f.s.discard==[row[2]] and not book.card(row[2]).name in w.text,"no shuffle or hidden name")

func _initialize():
	sword()
	cargo()
	ink()
	market()
	tutor()
	print("Courier choices | ",n," checks, ",failed," failures")
	quit(int(failed>0))
