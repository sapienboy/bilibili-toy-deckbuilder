extends SceneTree
## Exact same hand, different play orders. Only setup selects the act and
## health for these edge cases. The real campaign runs in trial_campaign.
const Fight=preload("res://scripts/fight.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Seal=preload("res://scripts/day_seal.gd")
const Form=preload("res://scripts/formation.gd")
const Registry=preload("res://scripts/registry.gd")
const Trial=preload("res://scripts/sea_trials.gd")
var checks=0
var failures=0

func check(ok:bool,why:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(why)

func restore(f):
	var c=Fight.new()
	check(c.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"load in chapter four")
	check(c.s==f.s and c.view()==f.view(),"load changed seal or next draw")
	return c

func begin(phase:int,hand:Array=["3_00","3_01","3_00","3_02","3_01"]):
	var f=Fight.new()
	var cfg={"hero":3,"rules":7,"difficulty":5,"chapter":4,"map_id":6,"wins":13,"hp":72,"max_hp":72,"path":[2,1,0],"relics":[],"deck":hand}
	f.start(cfg,Seal.ID,false,18042)
	f.s.phase=phase
	f.s.foe_hp=[Seal.HP,320,128][phase-1]
	f.s.plan=Seal.plan(phase,1)
	f.s.foe_block=f.s.plan[2]
	check(f.s.energy==4 and f.s.energy_capacity==4,"public route bonus pays exactly once")
	check(not f.view().can_mail and f.view().last_battle and not f.mail(0),"no mail after the last destination")
	check(f.view().targets.is_empty() and not f.aim(1),"there are no false targets on the seal")
	return f

func play(f,id:String):
	var spot=f.s.hand.find(id)
	var old=f.save_data()
	check(spot>=0 and f.preview(spot)!="","missing move "+id)
	check(old==f.save_data(),"preview paid the seal")
	var twin=restore(f)
	check(f.play(spot) and twin.play(spot) and f.s==twin.s,"play after save "+id)

func resolve(f):
	var old=f.view()
	var twin=restore(f)
	check(f.end_turn() and twin.end_turn() and f.s==twin.s,"different seal after reload")
	var effect=f.s.last_attack
	check(effect.hits==old.hits and effect.per_hit==old.per_hit,"attack differs from displayed strike")
	check(effect.loss==old.hp-f.s.hp,"actual loss disagrees with animation")
	return effect

func first():
	var a=begin(1)
	var b=restore(a)
	play(a,"3_00")
	play(a,"3_00")
	check(a.view().ink_colors==[0] and a.view().per_hit==46,"duplicate hue cannot lift paw")
	play(b,"3_00")
	play(b,"3_02")
	check(b.view().ink_colors==[0,2] and b.view().per_hit==14,"different hit hues lift paw")
	check(Seal.piercing(a.s)==24 and Seal.piercing(b.s)==11,"claw bypass tracks real counter")
	check(resolve(a).loss>resolve(b).loss,"first impression changes the cost of the hand")
	var c=begin(1)
	c.s.foe_block=2
	play(c,"3_00")
	check(c.s.foe_block==0 and c.view().per_hit==14,"brute-force route via breaking guard")

func second():
	var a=begin(2)
	var b=restore(a)
	for id in ["3_00","3_01","3_00"]:play(a,id)
	for id in ["3_01","3_00","3_00"]:play(b,id)
	check(a.view().per_hit==9 and b.view().per_hit==28,"identical hand, different closing order")
	check(a.s.energy==b.s.energy and a.s.hand==b.s.hand,"two lines spend the same")
	var c=restore(a)
	play(c,"3_02")
	check(c.view().per_hit==9,"third change keeps the thread")
	play(c,"3_01")
	check(c.view().per_hit==9,"non-repeating tail")
	check(Seal.piercing(b.s)==20 and Seal.piercing(a.s)==11,"ink bypass tracks card order")
	check(resolve(a).loss<resolve(b).loss,"a good close reduces both strokes")
	var pure=begin(2,["3_00","3_00","3_00","3_01","3_01"])
	for i in 3:play(pure,"3_00")
	play(pure,"3_01")
	play(pure,"3_01")
	check(pure.view().pure_stamp and pure.view().per_hit==9,"pure stamp is a second answer for a single colour deck")
	var tail=begin(2,["3_00","3_00","3_00","3_01","3_02"])
	for id in ["3_00","3_01","3_00"]:play(tail,id)
	check(tail.view().mechanic_progress.met,"wash off ink")
	play(tail,"3_00")
	check(not tail.view().mechanic_progress.met and tail.view().per_hit==28,"last same colour brings the ink back")

func third():
	var f=begin(3)
	check(f.view().hits==1 and f.view().kept_suits.size()==3,"full hand gives one strike")
	var other=restore(f)
	play(f,"3_01")
	check(f.view().hits==1,"a duplicate can safely be played")
	play(f,"3_01")
	check(f.view().hits==2 and 1 not in f.view().kept_suits,"last tide colour increases strike count")
	play(f,"3_00")
	play(f,"3_00")
	check(f.view().hits==3,"last blade spent")
	check(f.view().intent.contains("×3"),"remaining suits exposed on demand")
	check(f.view().per_hit==22 and Seal.piercing(f.s)==19 and Seal.piercing(other.s)==11,"signature tracks the hand")
	var old=f.save_data()
	old.kept_suits=[0,1,2]
	check(not Fight.new().load_data(old),"forged kept suits")
	check(resolve(f).hits==3 and resolve(other).hits==1,"real attack count follows sheets left in hand")
	var empty=begin(3,["3_00","3_00","3_00"])
	for i in 3:play(empty,"3_00")
	check(empty.view().hits==4 and empty.view().kept_suits.is_empty(),"empty hand takes full seal")
	check(resolve(empty).hits==4,"four impressions settled")

func borders():
	for phase in [1,2]:
		var f=begin(phase)
		var hp=floori(Seal.HP*Seal.BREAKS[phase-1]/100.)
		f.s.foe_hp=hp+1
		check(not f.view().phase_warning,"transition not yet reached")
		f.s.foe_hp=hp
		var w=f.view()
		check(w.phase_warning and Seal.STEPS[phase] in w.next_intent,"correct next impression")
		resolve(f)
		check(f.s.phase==phase+1 and f.s.pturn==1 and f.s.plan==Seal.plan(phase+1,1),"one phase at the next turn")
		check(restore(f).s.energy==3,"opening energy cannot recur")

func closing():
	for h in 4:
		for rank in range(1,6):
			var v=Voyage.new()
			v.start(h,rank,651)
			var d=v.d
			d.history=[1,2,5]
			d.chapter=3
			d.map_id=5
			d.keepers=[11,12,13,14,15,16]
			d.letters=["守灯","放海","归岸"]
			d.light=true
			d.seen_events=[16]
			d.mail_count=3
			d.talent=0
			d.awakening=1
			var f=Fight.new()
			f.start(d,16,false,512)
			check(f.view().can_mail==(rank==5) and f.view().last_battle==(rank<5),"mail to last encounter matches difficulty")
			v._ending(true)
			check(not Registry.completed(d),"no early letterbox")
			if rank!=5:continue
			var record={"rank_clears":{str(h):4}}
			check(not Trial.clear(record,d),"ordinary ending cannot pass the final test")
			v._fourth()
			check(v.act("voy_last_path",1) and v.act("voy_last_rest",0) and v.act("voy_last_knock",0),"take the same way down")
			var checkpoint=v.save_data()
			var raw=Voyage.new()
			check(raw.load_data(checkpoint),"final battle can reload")
			var invalid=checkpoint.duplicate(true)
			invalid.difficulty=4
			check(not raw.load_data(invalid),"lower rank forged a chapter")
			invalid=checkpoint.duplicate(true)
			invalid.page.enemy=15
			check(not raw.load_data(invalid),"other keeper appeared in the office")
			check(raw.finish_battle({"hp":0,"enemy":112,"outcome":"lose"}),"resolve a test defeat")
			check(not Registry.completed(raw.d) and not Trial.clear(record,raw.d),"loss does not unseal")
			# The real victory trace runs in trial_campaign and seal_stage_review.
			check(v.finish_battle({"hp":13,"enemy":112,"outcome":"win"}),"resolve a test victory")
			check(d.stage=="choice" and not Registry.completed(d) and d.page.step==3,"wait until the receipt is read")
			check(v.act("voy_last_open",0) and Trial.clear(record,d) and Registry.completed(d),"old clues and final keeper")
			d.mail_count=2
			check(not Registry.completed(d),"ordinary route still available without all clues")

func _init():
	first()
	second()
	third()
	borders()
	closing()
	print("Fourth chapter and three impressions ",checks," checks, ",failures," failures.")
	quit(int(failures>0))
