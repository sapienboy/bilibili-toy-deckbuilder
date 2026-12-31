extends SceneTree
## Each edited field is local to a rules fixture. No home save, RNG or pilot.
const Fight=preload("res://scripts/stage_fight.gd")
const Book=preload("res://scripts/book.gd")
const Trace=preload("res://scripts/card_feedback.gd")
const Light=preload("res://scripts/card_light.gd")
var book=Book.new()
var checks=0
var errors=0
var templates={}

func check(ok:bool,why:String):
	checks+=1
	if ok:return
	if errors<24:printerr("FAIL ",why)
	errors+=1

func board(hero:int,hand:Array,fields:Dictionary={}):
	if not templates.has(hero):
		var fixture=Fight.new()
		var hp=book.hero(hero).hp
		fixture.start({"hero":hero,"hp":hp,"max_hp":hp,"deck":book.starter(hero),"relics":[],
			"chapter":1,"rules":7,"difficulty":1,"wins":1},11,false,8115+hero)
		templates[hero]=fixture.save_data()
	var f=Fight.new()
	f.s=templates[hero].duplicate(true)
	f.s.hand=hand.duplicate()
	f.s.energy=3
	f.s.foe_block=0
	f.s.ward=0
	f.s.merge(fields,true)
	return f

func inspect(f,target:int=0,index:int=0)->Dictionary:
	var state=f.save_data()
	var label=f.s.hand[index]+" "+str(target)
	var info=f.outlook(index,target)
	check(f.condition_ready(index,target)==info.get("ready",false),label+" disagreement")
	check(f.outlook(index,target)==info and f.s==state and f.take_contacts().is_empty(),label+" mutated preview")
	if not info.has("active_rows"):return info
	var card=f.hand_card(index)
	var spans=Light.spans(card,info.active_rows)
	check(spans.size()==info.active_rows.size(),label+" missing clause")
	for j in spans.size():
		var row=info.active_rows[j]
		var pos=spans[j]
		check(info.ready and card.fx[row][0]!="ex" and card.fx[row][2]!="left",label+" not an instant clause")
		check(card.text.substr(pos.x,pos.y-pos.x)==card.clauses[row],label+" misplaced brush")
	return info

func resources():
	for x in [["0_03","feather",1],["0_19","feather",3],["0_24","resource",2],["0_39","feather",2],
			["1_03","block",2],["1_09","cargo",2],["1_18","cargo",6],["1_38","resource",5],
			["2_03","resource",3],["2_32","resource",4],["2_47","resource",2],
			["3_03","chips",3],["3_09","free",1],["3_19","resource",3]]:
		var id=x[0]
		var h=int(id[0])
		var f=board(h,[id])
		var off=inspect(f)
		check(not off.ready and off.active_rows.is_empty(),id+" unpaid")
		f.s[x[1]]=x[2]
		f._previews.clear()
		var on=inspect(f)
		check(on.ready and on.active_rows==[1],id+" did not light "+str(on))
		var before=f.s.foe_hp
		check(f.play(0) and before-f.s.foe_hp==on.loss,id+" actual loss")
		if id=="2_03":check("消耗2墨" in on.benefit and "4点伤害" in on.benefit,"odd ink rounding")
	for example in [["1_20","cargo",4,7,8],["2_11","resource",4,5,2],["2_11+","resource",4,6,2]]:
		var id=example[0]
		var h=int(id[0])
		var f=board(h,[id])
		var plain=inspect(f)
		check(plain.shield==example[3] and not plain.ready,id+" guaranteed guard")
		f.s[example[1]]=example[2]
		f._previews.clear()
		var result=inspect(f)
		var face=f.hand_card(0)
		check(result.shield==example[3]+example[4] and result.active_rows==[0],id+" additional guard")
		check(face.text.begins_with(face.clauses[1]) and Light.spans(face,[0])[0].x==face.clauses[1].length()+1,id+" underline bonus only")
	var lock=board(0,["0_04","0_04"],{"sealed":0})
	check(not inspect(lock).ready and inspect(lock,0,1).ready,"separate sealed copy")
	lock.s.sealed=-1
	lock.s.energy=0
	lock.s.gratis=[1]
	lock._previews.clear()
	check(not inspect(lock).ready and inspect(lock,0,1).ready,"free copy overrides cost, never the condition")
	check(not inspect(board(2,["2_04"])).ready,"keeping a card does not light playing it")
	check(not inspect(board(0,["0_03"],{"feather":2,"energy":0})).ready,"cannot pay")
	check(not inspect(board(0,["0_13"],{"draw":[],"discard":[],"feather":0})).ready,"no draw bonus")
	var full=board(2,["2_07","2_04"],{"draw":[],"discard":[]})
	check(not inspect(full).ready,"draw unavailable")
	var capped=board(0,["0_21"],{"last":0,"feather":6})
	check(not inspect(capped).ready,"no free feather slots")

func ambitions():
	var thorns=board(1,["1_56"],{"resource":1,"used_block":false})
	check(inspect(thorns).active_rows==[1] and thorns.play(0) and thorns.s.cargo==4,"shield granted thorns before the next line")
	var f=board(1,["1_24"])
	f.s.sides[0].block=4
	var original=f.view().intent
	var on=inspect(f,1)
	var off=inspect(f,0)
	check(on.ready and on.active_rows==[0] and on.shield==4 and not off.ready,"armoured part")
	check(f.view().intent==original and f.s.target==0 and inspect(f,1)==on,"preview moved aim")
	var seal=board(0,["0_00"],{"stamps":[1,2]})
	check(inspect(seal).seal!="" and inspect(seal).ready,"three colours")
	var on_return=board(0,["0_00","0_01"])
	check(not inspect(on_return,0,1).ready and on_return.play(0) and inspect(on_return).ready,"newly available blade")
	var trigger=board(0,["0_00"],{"played_colors":[0,2],"last":2,"played":2})
	check(inspect(trigger).active_rows==[1],"alternating return")
	check(inspect(board(0,["0_00"],{"resource":3})).ready,"blade threshold")
	check(inspect(board(3,["3_00"],{"resource":3,"known_top":""})).ready,"bell threshold")
	check(not inspect(board(3,["3_00"],{"resource":3,"bells":2,"known_top":""})).ready,"spent auto bells")
	check(inspect(board(0,["0_00"],{"postmark":[0,1]})).ready,"applicable blade stamp")
	check(not inspect(board(0,["0_00"],{"postmark":[1,1]})).ready,"unusable tide stamp")
	check(not inspect(board(0,["0_00"],{"postmark":[2,1],"draw":[],"discard":[]})).ready,"unusable star draw")
	var captured=board(2,["2_02","2_00","2_00"],{"sealed":1})
	check(inspect(captured).subject=={2:"照抄"} and inspect(captured).active_rows==[0],"copy must skip lock")

func hidden():
	# Equal public composition and different hidden order must give the same preview.
	for pair in [
		[2,["2_72"],["2_12","2_09","2_04"],{}],
		[3,["3_40"],["3_00","3_02"],{}],
		[3,["3_08"],["3_00","3_02"],{"stamps":[1,2],"awakening":1,"boons":{"fish_sticks":4,"moon_debt":2}}],
		[3,["3_59","3_02"],["3_00","3_02"],{}]]:
		var f=board(pair[0],pair[1],pair[3])
		f.s.draw=pair[2].duplicate()
		f.s.known_top=""
		var preview=inspect(f)
		f.s.draw.reverse()
		f._previews.clear()
		check(inspect(f)==preview,"hidden order leaked "+str(pair[1]))
		if pair[0]==2:check(not preview.ready and "抽牌后" in preview.missing,"hidden margin")
	for top in ["3_00","3_02"]:
		var f=board(3,["3_40"],{"draw":["3_01",top],"known_top":top})
		var intent=inspect(f)
		var zero=book.card(top).cost==0
		check(intent.ready==zero,"use visible cost before the bell "+top)
		check(f.play(0) and f.s.hand.size()==(2 if zero else 1),"bell reward "+top)

func spent():
	# Three-colour art and a real payment must be different events.
	for cargo in [0,2]:
		var f=board(1,["1_17","1_02"],{"stamps":[0,2],"cargo":cargo,"boons":{"hook_vine":1}})
		check(inspect(f).seal!="","cannon")
		check(f.play(0) and ("hook_vine" in f.s.boon_marks)==(cargo>0),"hook needs cargo")
		if cargo==0:
			f.s.cargo=2
			check(f.play(0) and "hook_vine" in f.s.boon_marks,"later cargo actually spent")
	var f=board(2,["2_01","2_03"],{"stamps":[0,2],"resource":4,"boons":{"red_incense":2,"firefly":4}})
	check(inspect(f).seal!="" and f.play(0) and f.s.boon_marks.is_empty(),"reading ink is not spending ink")
	check(f.play(0) and f.s.boon_marks.has("red_incense") and f.s.boon_marks.has("firefly"),"ink bonuses on payment")

# Set up a positive and negative case for every printed condition, including upgrades.
# Use only the actual effect index. A seal or a neighbour lighting up is not a pass.
func condition_board(id:String,condition:String,on:bool):
	var h=int(id[0])
	var face=book.card(id)
	var f=board(h,[id])
	var s=f.s
	s.turn=2
	s.hp-=10
	s.draw=[["0_00","0_04","0_08"],["1_03","1_01","1_00"],["2_04","2_00","2_06"],["3_19","3_00","3_04"]][h].duplicate()
	s.foe_block=6
	s.plan=[6,2,6,"claw"]
	s.chips=3 if h==3 else 0
	s.resource=4 if h in [1,2] else 0
	s.block=5
	match condition:
		"edge","sea","sky":s.last=["edge","sea","sky"].find(condition) if on else -1
		"reprise":
			s.played_colors=[face.suit,(face.suit+1)%3 if on else face.suit]
			s.spent=["0_00"]
			s.last=s.played_colors[-1]
			s.played=2
		"other":s.last=(face.suit+1)%3 if on else face.suit
		"used","anchored","cross","before_art":
			s.art_used=not on if condition=="before_art" else on
			s.three_this_turn=s.art_used
		"returned":s.returned_blade=on
		"follow":s.flashes=int(on)
		"winged":s.feather=2 if on else 1
		"feathered":s.feather=int(on)
		"blade_chain":s.suits[0]=int(on)
		"following":s.played=int(on)
		"no_feather":s.feather=int(not on)
		"early","first":s.played=0 if on else 2
		"late":s.played=2 if on else 1
		"att":s.plan[0]=6 if on else 0
		"idle":s.plan[0]=0 if on else 6
		"under_fire":s.plan[1]=2 if on else 1
		"crack":s.open=int(on)
		"foil":s.foe_block=5 if on else 0
		"safe":s.block=int(on)
		"bare":s.block=int(not on)
		"full_guard":s.clean=on
		"unbroken":s.hurt=not on
		"at_anchor":s.bank=4 if on else 0
		"loaded":s.cargo=4 if on else 3
		"heavyhold":s.cargo=8 if on else 7
		"shallow":s.cargo=3 if on else 4
		"emptyhold":s.cargo=int(not on)
		"spiked":
			# A first gain of shield can itself grant two thorns before the check.
			s.used_block=true
			s.resource=3 if on else 2
		"reading","two_pages":
			if on:s.hand.append_array(["2_04","2_00"])
			# 水井回音会先定向抽留手牌。阴性组的牌堆中也不能放有留手效果的泪滴。
			else:s.draw=["2_10","2_12","2_13"]
		"on_credit":s.future=int(on)
		"rich":s.resource=2 if on else 1
		"top_free","top_paid","no_show","shown":
			s.draw.append("3_00" if condition=="top_free" else "3_01")
			s.known_top=s.draw.back() if on!=(condition=="no_show") else ""
		"on_tail","freeplay":
			s.last_free=on
			s.played=1
			s.free=int(on)
		"tiny","vacant":
			if not on:
				for j in 3:s.hand.append("%d_01"%h)
		"bigrack":
			if on:s.hand.append_array(["3_08","3_09","3_02","3_01"])
		_:check(false,"uncovered key "+condition)
	return f

func all_conditions():
	var keys={}
	var count=0
	for h in 4:
		for n in 76:
			for plus in ["","+"]:
				var id="%d_%02d"%[h,n]+plus
				var card=book.card(id)
				for j in card.fx.size():
					var tag=card.fx[j][2]
					if tag in ["","left"]:continue
					count+=1
					keys[tag]=1
					var a=inspect(condition_board(id,tag,true))
					var b=inspect(condition_board(id,tag,false))
					check(j in a.active_rows,id+" missed "+tag+" "+str(a.get("missing","")))
					check(j not in b.active_rows,id+" false light "+tag)
	print("Condition cases ",count," × 2 across ",keys.size()," conditions")
	check(count==214 and keys.size()==45,"incomplete conditional coverage")

func brush(f)->Array:
	var result=inspect(f)
	var face=f.hand_card(0)
	var out=[]
	var areas=Light.spans(face,result.active_rows,result.branches)
	check(areas.size()==result.active_rows.size(),"missing branch "+face.id)
	for pos in areas:
		out.append(face.text.substr(pos.x,pos.y-pos.x))
	return out

func branches():
	var ship=board(1,["1_20+"],{"cargo":3})
	check(brush(ship)==["不足4舱时，装入2舱"],"empty hold must not light the spend")
	ship.s.cargo=4
	ship._previews.clear()
	check(brush(ship)==["至少有4舱时，消耗4舱再获得8点护盾"],"loaded ship must not light the fallback")
	var night=board(1,["1_02+"],{"cargo":2,"draw":["1_00","1_01"],"discard":[]})
	check(brush(night)[0]=="至少有2舱时，再抽1张牌","guaranteed draw lit as a bonus")
	night.s.draw.pop_back()
	night._previews.clear()
	check(0 not in inspect(night).active_rows,"second draw is impossible")
	var blade=board(0,["0_03+"],{"feather":1})
	check(brush(blade)==["消耗1羽，追斩1次"],"ordinary chase did not pay its feather")
	blade.s.returned_blade=true
	blade._previews.clear()
	check(brush(blade)==["追斩1次。本轮已收回刃牌则不花羽"],"free chase lit its waived cost")
	var borrowed=board(0,["0_44+"],{"last":0,"spent":["0_00"],"recent_blade":"0_00"})
	check(brush(borrowed)==["收回上张刃牌并回1能量"],"borrow lit both actions")
	check(brush(board(0,["0_44+"])).is_empty(),"no previous blade, highlight should stay off")
	check(brush(board(1,["1_21+","1_00"]))==["暂存最贵付费牌，每费装3舱"],"cargo lit fallback")
	check(brush(board(1,["1_21+"])).is_empty(),"no hand to stow")
	var fish=board(3,["3_00"],{"draw":["3_03","3_01"],"known_top":"3_01"})
	check(brush(fish)==["有明牌时，先将它沉底"],"do not light the guaranteed reveal")
	fish.s.draw.pop_front()
	fish._previews.clear()
	check(brush(fish).is_empty(),"the last card cannot move to the bottom")
	var trade=board(3,["3_52"],{"chips":0,"art_count":1,"art_used":true,"three_this_turn":true})
	check(inspect(trade).missing=="需要1筹","did not distinguish an unpaid cost from an empty deck")

func _init():
	branches()
	all_conditions()
	resources()
	ambitions()
	hidden()
	spent()
	print("Printed bonuses | ",checks," checks, ",errors," failures")
	quit(int(errors!=0))
