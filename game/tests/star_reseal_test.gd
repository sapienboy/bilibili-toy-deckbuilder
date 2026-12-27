extends SceneTree
## Deal the visible hands from the 16812049 and 16812055 comparisons.
## Only the hand, unspent energy and existing stamps are staged. No next
## card, enemy plan or projected action is an input to the pilot.
const Pilot=preload("res://tests/voyage_pilot.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/fight.gd")
const Foes=preload("res://scripts/foes.gd")
var checked=0
var failed=0

func check(ok:bool,why:String):
	checked+=1
	if not ok:
		failed+=1
		printerr(why)

func sample(hero:int,hand:Array,energy:int,stamps:Array,style:String,again:bool):
	var v=Voyage.new()
	var seed=16812049 if hero==1 else 16812055
	v.start(hero,1,seed)
	var d=v.save_data()
	d.chapter=3
	d.map_id=4
	d.page={"elite":false}
	d.deck=hand.duplicate()
	var f=Fight.new()
	f.start(d,15,false,seed)
	f.s.stamps=stamps.duplicate()
	f.s.energy=energy
	Foes.update_stars(f.s,f.book)
	var player=Pilot.new(hero,"",style)
	player.embark(d)
	var w=f.view()
	var command=player.move(f,w)
	if style=="rush":
		check(command=="a","left-to-right policy changed")
		return
	if command in Pilot.TARGETS:
		check(player.apply(f,w,command),"target not available")
		w=f.view()
		command=player.move(f,w)
	check(w.stars==0 and w.targets[1].alive and w.targets[2].alive,"fixture lost a part")
	if not again:
		check(command==".","spent the two stamps without a payable replacement "+str(hand)+" "+style)
		return
	for i in 3:
		if command not in Pilot.HAND:
			check(false,"waited on a playable hand "+command)
			return
		check(player.apply(f,w,command),"could not play "+command)
		w=f.view()
		command=player.move(f,w)
	check(w.stamps.size()==2 and w.stamps[0]!=w.stamps[1] and w.stars==0,"did not restore the pair")
	check(w.energy==0 and w.played==3,"spent a different hand")

func _initialize():
	var cards=["1_00","1_01+","1_01+","1_00","1_01+"]
	sample(1,cards,3,[2,1],"plan",true)
	sample(1,cards,2,[2,1],"plan",false)
	sample(1,cards,3,[2,1],"basic",false)
	sample(1,cards,3,[2,1],"rush",false)
	sample(3,["3_02","3_72+","3_02"],3,[1,0],"plan",false)
	print("Star reseal ",checked," checks, ",failed," failures")
	quit(int(failed>0))
