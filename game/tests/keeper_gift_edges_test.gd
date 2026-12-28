extends SceneTree
## Counterexamples for the boundary between a card being played, its
## individual effects, and the final postmark. All hands are arranged
## before the normal shuffle. No state is patched during the action.
const Fight=preload("res://scripts/fight.gd")
const Book=preload("res://scripts/book.gd")
const Seal=preload("res://scripts/day_seal.gd")
const SEED=78012
var book=Book.new()
var label=""
var failures=0
var count=0
var hands=0
var actions=0

func check(ok:bool,why:String)->bool:
	count+=1
	if not ok:
		failures+=1
		if failures<=36:printerr("FAIL ",label," ",why)
	return ok

func reload_fight(f):
	var peer=Fight.new()
	var json=JSON.parse_string(JSON.stringify(f.save_data(),"",false,true))
	if not check(peer.load_data(json),"invalid save before turn "+str(f.s.turn)):return f
	check(peer.s==f.s and peer.view()==f.view(),"reloaded state or visible hand differs")
	return peer

func deal(id:int,h:int,order:Array,enemy:int=11,options:Dictionary={})->Array:
	label="%d %s %s"%[id,book.relic(id).name,str(order)]
	var final=enemy==Seal.ID
	var d={"hero":h,"rules":7,"chapter":4 if final else 3,"difficulty":5 if final else 1,
		"path":[2,1,0],"wins":11,"talent":0,"awakening":0,"relics":[],"hp":book.hero(h).hp,"max_hp":book.hero(h).hp}
	d.merge(options,true)
	var ids=[]
	for i in maxi(order.size(),18):
		var n=order[i] if i<order.size() else 0
		ids.append("%d_%02d"%[h,absi(n)]+("+" if n<0 else ""))
	d.deck=book.collection_ids(h).slice(0,ids.size())
	var layout=d.duplicate(true)
	layout.erase("mail_id")
	var p=Fight.new()
	p.start(layout,enemy,false,SEED)
	var stack=p.s.draw.duplicate()
	stack.reverse()
	var positions=p.s.hand+stack
	for i in positions.size():d.deck[book.card(positions[i]).art]=ids[i]
	var duo=[]
	for carrying in [false,true]:
		var f=Fight.new()
		if carrying:d.relics=d.relics+[id]
		f.start(d,enemy,false,SEED)
		if not d.has("mail_id"):check(f.s.hand==ids.slice(0,5),"opening order")
		if final:check(f.s.enemy==112 and f.s.sides.is_empty() and f.s.foe_block>0,"final encounter")
		duo.append(reload_fight(f))
	hands+=1
	return duo

func step(t:Array,method:String="play",n:int=0):
	for f in t:
		var mirror=reload_fight(f)
		if method=="play":
			var old=f.save_data()
			check(f.preview(n)!="" and old==f.s,"preview mutated live state")
		var args=[] if method=="end_turn" else [n]
		check(f.callv(method,args) and mirror.callv(method,args),"illegal action "+method+" "+str(n))
		check(f.s==mirror.s and f.s.hand.size()<=10,"different result after reload")
		reload_fight(f)
		actions+=1

func play(t:Array,n:int):
	for i in n:step(t)

func change(t:Array,key:String)->int:
	if key=="hand":return t[1].s.hand.size()-t[0].s.hand.size()
	return t[1].s[key]-t[0].s[key]

func delta(t:Array,key:String,expected:int):
	var amount=change(t,key)
	check(amount==expected,"%s was %+d, expected %+d"%[key,amount,expected])

func delivery():
	for mode in ["none","removed","real"]:
		var opts={} if mode=="none" else {"mail_id":"0_03"}
		var order=[0,0,1,1,1,3] if mode=="real" else [0,0,1,1,1,0]
		var t=deal(83,0,order,11,opts)
		label+=" "+mode
		check(t[1].s.receipt==(mode!="none") and t[1].s.delivered==("0_03" if mode=="real" else ""),"parcel status")
		delta(t,"block",8)
		delta(t,"cut",6 if mode=="removed" else 0)
		delta(t,"hand",2 if mode=="real" else 0)
		if mode=="real":check(t[1].s.hand.front()=="0_03","real parcel was not delivered first")
		if mode=="removed":check(not "0_03" in t[1].s.hand,"empty receipt revived card")
		step(t,"end_turn")
		delta(t,"hand",0)

func first_set():
	for third in [33,47]:
		var t=deal(100,0,[0,1,third])
		play(t,2)
		check(t[0].s.stamps.size()==2 and t[0].s.combos==0,"two marks before third")
		step(t)
		check(t[0].s.combos==1 and t[0].s.stamps.size()==(1 if third==33 else 2),"extra stamp did not finish a set")
		delta(t,"temp",0)
	var earlier=deal(100,0,[33,0,1])
	play(earlier,2)
	check(earlier[0].s.combos==1,"earlier combo")
	step(earlier)
	check(earlier[0].s.combos==1,"no new combo on third play")
	delta(earlier,"temp",3)
	var empty=deal(94,1,[0,54,8,1])
	play(empty,3)
	check(empty[0].s.block==0 and empty[0].s.seen.size()==3,"all suits and no shield")
	delta(empty,"block",4)
	delta(empty,"slow",0)
	step(empty)
	delta(empty,"slow",0)
	var guarded=deal(94,1,[0,1,8])
	play(guarded,3)
	check(guarded[0].s.block>0,"existing shield")
	delta(guarded,"slow",8)
	delta(guarded,"block",0)
	# Orange draws three blades after the first, empty blade combo.
	# An active second combo must not replace the first reward.
	var twice=deal(166,3,[0,0,0,35,1,0,0,0],112)
	play(twice,3)
	check(twice[1].s.combos==1 and twice[1].s.hand==["3_35","3_01"],"no spare blade")
	delta(twice,"extra",1)
	step(twice)
	step(twice,"play",1)
	step(twice,"play",1)
	check(twice[1].s.combos==2 and "3_00" in twice[1].s.hand,"second blade set")
	delta(twice,"repeat",0)
	delta(twice,"extra",1)
	step(twice,"end_turn")
	delta(twice,"hand",1)
	var spare=deal(166,3,[0,0,0,0,1],112)
	play(spare,3)
	delta(spare,"repeat",1)
	delta(spare,"extra",0)

func hand_edges():
	var t=deal(139,0,[0,0,0,1,2])
	step(t)
	delta(t,"hand",0)
	delta(t,"cut",0)
	step(t)
	delta(t,"hand",1)
	delta(t,"cut",4)
	t=deal(148,0,[0,1,0,2,0])
	step(t)
	delta(t,"next",0)
	step(t)
	delta(t,"next",8)
	for id in [139,148]:
		label=book.relic(id).name
		check(not "每轮首次出牌后" in book.relic(id).text,"wrong timing on "+str(id))
	# Last card replaces itself; the resulting hand is not empty.
	t=deal(145,0,[11,6,0,1,2])
	play(t,4)
	check(t[1].s.hand==["0_02"],"draw as last card")
	delta(t,"cut",0)
	step(t)
	check(t[1].s.hand.size()==1,"replacement draw")
	delta(t,"cut",7)
	# One copy is stowed by White Gull. A second iron ball only qualifies
	# when *its own* eight-cargo condition is met.
	for ready in [false,true]:
		t=deal(145,1,[21,18,18,0,0],11,{"talent":0 if ready else 1})
		label+=" "+("full" if ready else "short")
		step(t)
		check(t[1].s.returning==["1_18"] and (t[1].s.cargo>=8)==ready,"stow leftmost paid copy")
		delta(t,"cut",0)
		step(t)
		check(t[1].s.returning.count("1_18")==1+int(ready),"count physical returning copies")
		delta(t,"cut",7 if ready else 0)
	t=deal(145,0,[12,12,1])
	play(t,2)
	check(t[1].s.returning.count("0_12")==2,"two distinct reservations")
	delta(t,"cut",7)

func before_art():
	var hits=deal(114,1,[28,1,1])
	step(hits,"ability",1)
	check(hits[1].s.impacts==1,"opening cannon")
	step(hits)
	check(hits[1].s.impacts==3 and hits[1].s.energy>0,"two oars plus cannon")
	delta(hits,"block",8)
	check("战技" in book.relic(114).text,"unclear hit source")
	for paid in [false,true]:
		# Draw past the revealed top to make both guesses legal. The
		# insurance refunds energy *inside* the wrong guess.
		var order=[17,2,3 if paid else 0,1,0,0,0,1]
		var t=deal(159,3,order)
		play(t,3)
		var start=t[1].s.energy
		check((start==0)==paid and t[1].s.hedge==1 and t[1].s.known_top=="","insured, hidden top")
		step(t,"ability",1)
		check(not t[1].s.win_bet and t[1].s.energy==start+1,"wrong guess refunded")
		delta(t,"foe_hp",-9 if paid else 0)

func final_seal():
	# These three gifts only have one possible opponent. The boss has no
	# alternative targets, so break its armour with real zero-cost attacks.
	for n in [0,2,4]:
		var t=deal(111,3,[-30,-30,-30,-30,3,1,1],112)
		label+=" prior blades "+str(n)
		play(t,n)
		check((t[0].s.foe_block>0)==(n<4),"shield before heavy card")
		step(t,"play",4-n)
		# Completing the blade set does not strike again. With two blades
		# spent, the trident still sees armor on the heavy card.
		if n==2:check(t[0].s.foe_block>0 and t[0].s.combos==1,"delayed mark hit early")
		delta(t,"foe_hp",-12 if n<4 else -7)
		delta(t,"foe_block",0)
	for cracked in [false,true]:
		var t=deal(165,3,[-30,-30,-30,-30,1,1,1],112,{"talent":1})
		label+=" "+("cracked" if cracked else "intact")
		if cracked:play(t,4)
		check((t[0].s.foe_block==0)==cracked,"shield before art")
		step(t,"ability",1)
		check(t[1].s.win_bet,"paid top, no art damage")
		delta(t,"cut",0 if cracked else 9)
		delta(t,"foe_hp",-9 if cracked else 0)
		delta(t,"foe_block",0)
	# The armoured street and the opening shield give Black Tide 24
	# shield damage after its 13-point shot. The cannon breaks the last
	# five points. Only the post-art target state determines the steering gift.
	var cannon=deal(165,1,[-27],112,{"path":[0],"relics":[6]})
	step(cannon)
	check(cannon[0].s.foe_block==5,"five points left on the seal")
	step(cannon,"ability",1)
	check(cannon[1].s.foe_block==0,"cannon removed the shield")
	delta(cannon,"cut",0)
	delta(cannon,"foe_hp",-9)
	for row in [[[0,0,0,0,0],0,0],[[1,16,1,1,1],0,0],[[0,1,0,0,0],1,0],[[0,16,0,0,0],0,1],[[0,1,2,0,0],1,0]]:
		var t=deal(171,0,row[0],112)
		step(t,"end_turn")
		check(t[0].s.hurt and t[1].s.hurt and t[0].s.turn==2,"first attack went through")
		delta(t,"hand",row[1])
		delta(t,"energy",row[2])

func overkill():
	# 保命后从5血退到1血，按真正少掉的4点算。致死溢出不应变成盾或治疗。
	for id in [187,153]:
		for life in [1,5,25]:
			var t=deal(id,0,[],0,{"hp":life,"relics":[10]})
			label+=" life "+str(life)
			step(t,"end_turn")
			var lost=life-t[0].s.hp
			if life<=5:check(t[0].s.hp==1 and 10 in t[0].s.used,"rescued at 1")
			else:check(lost>=6 and 10 not in t[0].s.used,"nonlethal wound")
			if id==187:
				delta(t,"block",mini(18,lost))
				delta(t,"hand",int(lost>0))
			else:
				delta(t,"hp",mini(10,lost))
				delta(t,"energy",int(lost>0))
			check((id in t[1].s.extra_once)==(lost>0),"once marker requires actual loss")

func _init():
	delivery()
	first_set()
	hand_edges()
	before_art()
	final_seal()
	overkill()
	print("Keeper edges ",hands," paired hands / ",actions," actions replayed / ",count," checks / ",failures," failed.")
	quit(int(failures>0))
