extends SceneTree
## Test both uses from identical legal saves. All extra actions are normal plays.
const Fight=preload("res://scripts/fight.gd")
const Book=preload("res://scripts/book.gd")
const Reply=preload("res://scripts/reply.gd")
var book=Book.new()
var checks=0
var failed=0
var section=""

func verify(condition:bool,why:String):
	checks+=1
	if not condition:
		failed+=1
		if failed<15:push_error(section+" "+why)

func opening(h:int,version:String,hp:int):
	var card="%d_02"%h+version
	var deck=[]
	for i in 10:deck.append(card)
	var f=Fight.new()
	f.start({"hero":h,"max_hp":book.hero(h).hp,"hp":hp,"wins":1,"difficulty":1,
		"chapter":1,"relics":[],"deck":deck},11,false,9207)
	return f

func copy(f):
	var fresh=Fight.new()
	verify(fresh.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"resume")
	return fresh

func reply_and_return(h:int,version:String):
	section="%d_02"%h+version
	var plus=int(version=="+")
	var f=opening(h,version,40)
	var a=copy(f)
	var prev=f.save_data()
	verify(f.reply_info(0).enabled and f.reply_info(0).price==2,"visible cost")
	verify(f.save_data()==prev,"inspecting option is free")
	var count=f.s.hand.size()
	verify(f.play(0,true),"addresses self")
	verify(f.s.hp==38 and f.s.taken==2 and f.s.block==0,"payment")
	verify(f.s.energy==2 and f.s.stamps==[2] and f.s.total_played==1,"suit, cost, play count")
	verify(f.s.spent==[section] and f.s.hand.size()==count-1,"spent without front draw")
	verify(f.s.resource==[2,1,6,1][h],"initial star trigger is preserved")
	verify([f.s.feather,f.s.cargo,f.s.ash,f.s.chips][h]==[1,4,2,2][h]+plus,"secondary resources")
	verify(f.s.reply_used and not f.reply_info(0).enabled,"once this turn")
	prev=f.save_data()
	verify(not f.play(0,true) and f.save_data()==prev,"no double payment")
	f=copy(f)
	verify(not f.play(0,true) and f.s.hp==38,"reload does not reset")
	verify(f.play(0) and f.s.hp==38 and f.s.hand.size()==count-1,"front remains playable")
	verify(f.end_turn() and not f.s.reply_used and f.reply_info(0).enabled,"next round")
	verify(a.play(0) and not a.s.reply_used and a.s.hand.size()==count,"ordinary play still draws")
	verify(a.s.hp==40 and a.s.energy==2 and a.s.stamps==[2],"ordinary play keeps HP")
	if h==1:
		var block=a.s.block
		verify(block>0 and a.play(0,true) and a.s.block==block and a.s.hp==38,"cannot pay with block")
	for hp in [1,2,3]:
		var edge=opening(h,version,hp)
		prev=edge.save_data()
		verify(edge.play(0,true)==(hp==3),"cannot pay with the last point")
		verify(edge.s.hp==1 if hp==3 else edge.save_data()==prev,"preserve all state when rejected")
	var legacy=opening(h,version,40).save_data()
	legacy.erase("reply_used")
	var old=Fight.new()
	verify(old.load_data(legacy) and old.reply_info(0).enabled,"legacy save")
	legacy.reply_used="twice"
	verify(not old.load_data(legacy),"bad reply flag")
	var exhausted=opening(h,version,40)
	for n in 3:verify(exhausted.play(0),"three stars")
	verify(exhausted.s.energy==2,"pure star post refunds two")
	for n in 2:verify(exhausted.play(0),"spend refund")
	verify(exhausted.s.energy==0 and exhausted.reply_info(0).reason=="能量不足","out of energy")
	prev=exhausted.save_data()
	verify(not exhausted.play(0,true) and exhausted.save_data()==prev,"cannot pay without energy")

func _init():
	for h in 4:
		var marked=[]
		for id in book.collection_ids(h):
			if Reply.marked(book.card(id)):marked.append(id)
		verify(marked==["%d_02"%h],"one reply per courier")
		reply_and_return(h,"")
		reply_and_return(h,"+")
		var run=Fight.new()
		run.start({"hero":h,"max_hp":50,"hp":50,"difficulty":0,"chapter":1,"relics":[],"deck":book.starter(h)},0,false,425)
		var before=run.save_data()
		for idx in range(-1,run.s.hand.size()+1):
			if not run.reply_info(idx).is_empty():continue
			verify(not run.play(idx,true) and before==run.save_data(),"unmarked or invalid slot")
	print("Reply: %d checks, %d failures."%[checks,failed])
	quit(int(failed>0))
