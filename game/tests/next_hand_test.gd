extends SceneTree
## Full JSON round trips and a synthetic capacity boundary. Unless marked,
## inputs are ordinary cards, a sealed letter or the public end-turn action.
const Next=preload("res://scripts/next_hand.gd")
const Fight=preload("res://scripts/fight.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Travel=preload("res://scripts/arrivals.gd")
const Score=preload("res://scripts/score.gd")
var total=0
var failed=0

class Ear:
	var sounds=[]
	var _motion=true
	func sound(key:String,volume:float,pitch:float,pan:float):
		sounds.append([key,volume,pitch,pan])

func check(ok:bool,why:String):
	total+=1
	if not ok:
		push_error(why)
		failed+=1

func deal(hero:int,deck:Array):
	var v=Voyage.new()
	v.start(hero,1,2987)
	v.d.deck=deck.duplicate()
	var f=Fight.new()
	f.start(v.d,0,false,9311)
	return f

func clone(f):
	var other=Fight.new()
	var state=JSON.parse_string(JSON.stringify(f.save_data()))
	check(other.load_data(state),"cannot resume")
	check(other.view()==f.view(),"view differs after JSON")
	return other

func waiting():
	var f=deal(0,["0_20","0_20+","0_12","0_16","0_13"])
	var before=f.save_data()
	var w=f.view()
	check(w.waiting.size()==4 and w.returning.is_empty(),"visible sheet promises")
	var hint=Next.hint(f.book,w)
	check("加2能" in hint and "多抽1张" in hint and "得6盾" in hint,"combined note "+hint)
	for i in f.s.hand.size():
		f.preview(i)
		Next.hint(f.book,f.view())
	check(f.s==before,"hover changed combat")
	var played=clone(f)
	var sent=clone(f)
	var used=clone(f)
	check(played.play(played.s.hand.find("0_12")),"spend one")
	var checkpoint=clone(played)
	check(played.s.returning==["0_12"] and "收回「环锋」" in Next.hint(played.book,played.view()),"receipt for a return")
	for scene in [played,checkpoint]:
		check(scene.end_turn(),"end present")
		check(scene.s.hand.size()==5 and scene.s.hand.front()=="0_12" and scene.s.hand.count("0_12")==1,"physical copy")
		check(scene.s.energy==5 and scene.s.block==6,"next benefits paid")
	check(played.s==checkpoint.s,"save after reserving changed shuffle or effects")
	check(sent.mail(sent.s.hand.find("0_20+")) and sent.view().waiting.size()==3 and sent.end_turn(),"post a held sheet")
	check(sent.s.energy==4 and "0_20+" not in sent.s.hand and sent.s.gone==["0_20+"],"sent also paid")
	check(used.play(used.s.hand.find("0_20")) and used.end_turn() and used.s.energy==4,"spent also paid")
	var simple=deal(0,["0_20","0_00","0_00","0_00","0_00"])
	check(Next.hint(simple.book,simple.view())=="留下「一声笛」，下轮加1能。","single promise")
	check(simple.mail(simple.s.hand.find("0_20")) and Next.hint(simple.book,simple.view())=="","posted hint remained")
	for form in ["", "+"]:
		var op=deal(0,["0_12"+form,"0_00","0_00","0_00","0_00"])
		var id="0_12"+form
		check(op.play(op.s.hand.find(id)),"spent")
		var original=op.save_data()
		for invalid in [[id,id],["0_12+" if form.is_empty() else "0_12"],["0_00"],[null],"bad"]:
			var bad=original.duplicate(true)
			bad.returning=invalid
			check(not Fight.new().load_data(bad),"forged claim "+str(invalid))
		check(op.s==original,"rejected state leaked")

func overflow():
	# Synthetic stress fixture. Queue twelve already spent copies of two
	# real returnable prints. Never give a player this setup for balance.
	var queue=[]
	for i in 12:queue.append(["0_12","0_28+","0_28","0_12+"][i%4])
	var f=deal(0,queue+["0_00","0_20"])
	f.s.hand=[]
	f.s.discard=[]
	f.s.spent=queue.duplicate()
	f.s.returning=queue.duplicate()
	f.s.draw=["0_00","0_20"]
	var repeat=clone(f)
	for g in [f,repeat]:
		check(g.end_turn(),"cannot finish over-cap turn")
		check(g.s.hand==queue.slice(0,10) and g.s.draw==["0_00","0_20",queue[11],queue[10]],"ten plus ordered overflow")
		check(g.s.discard.is_empty() and g.s.spent.is_empty() and g.s.returning.is_empty(),"copies outside cap")
		check(g.s.known_top==queue[10],"lost known overflow")
	check(f.s==repeat.s,"overflow not durable")

func entries():
	# Dispatch follows the rig clock. Repainting a still frame is silent.
	var score=Score.new()
	for hero in 4:
		for form in 4:
			var ear=Ear.new()
			var rig={"hero":hero,"form":form,"steps":Travel.STEPS[hero][form]}
			var previous=-1.
			for i in 46:
				rig.age=i/60.
				score.arrival(ear,rig,previous)
				previous=rig.age
				var size=ear.sounds.size()
				score.arrival(ear,rig,previous)
				check(ear.sounds.size()==size,"double cue")
			check(ear.sounds.size()==1+rig.steps.size(),"missing step %s"%str([hero,form,ear.sounds]))
			for note in ear.sounds:
				check(note[1]<=-12. and note[2]>.7 and note[2]<1.25 and note[3]<0.,"wrong landing mix")
			ear._motion=false
			ear.sounds.clear()
			for i in 46:
				rig.age=i/60.
				score.arrival(ear,rig,rig.age-1./60.)
			check(ear.sounds.is_empty(),"reduced motion still playing an entrance")

func _initialize():
	waiting()
	overflow()
	entries()
	print("Between turns, slots and entrance cues  ",total," checks  ",failed," failures")
	quit(int(failed>0))
