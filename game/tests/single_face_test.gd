extends SceneTree
## Authored hands. Map each slot through the engine's real shuffle; only the
## capacity check below starts with an artificially enlarged hand.
const Fight=preload("res://scripts/fight.gd")
const Book=preload("res://scripts/book.gd")
const Cards=preload("res://scripts/mail_cards.gd")
var b=Book.new()
var checks=0
var failures=0

func check(ok:bool,message:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(message)

func deal(h:int,order:Array,flags:Dictionary={}):
	var deck=[]
	for n in order:deck.append("%d_%02d"%[h,absi(n)]+("+" if n<0 else ""))
	var data={"hero":h,"rules":7,"difficulty":1,"chapter":2,"wins":2,"hp":77,"max_hp":77,
		"deck":b.collection_ids(h).slice(0,deck.size()),"relics":[]}
	data.merge(flags,true)
	var f=Fight.new()
	f.start(data,14,false,3921)
	var reverse=f.s.draw.duplicate()
	reverse.reverse()
	var indices=f.s.hand+reverse
	for i in indices.size():data.deck[b.card(indices[i]).art]=deck[i]
	f.start(data,14,false,3921)
	check(f.s.hand==deck.slice(0,5),"shuffled deal")
	return f

func physical(s:Dictionary):
	var all=s.draw+s.hand+s.discard+s.spent+s.gone
	all.sort()
	return all

func restore(f):
	var twin=Fight.new()
	check(twin.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"invalid mid-turn save")
	check(twin.s==f.s and f.view()==twin.view(),"reloaded sheet identity differs")
	return twin

func play(f,id:String):
	var before=f.save_data()
	var slot=f.s.hand.find(id)
	check(slot>=0 and f.preview(slot)!="","missing legal play "+id)
	check(f.s==before,"preview changed "+id)
	var peer=restore(f)
	check(f.play(slot) and peer.play(slot) and f.s==peer.s,"resume action "+id)
	check(physical(f.s)==physical(before) and f.s.hand.size()<=10,"physical card conservation "+id)
	return f

func blade(up:bool):
	var a="0_44"+("+" if up else "")
	var slot=-44 if up else 44
	var open=deal(0,[0,slot,0,1,2,5,6,7])
	var f=restore(open)
	play(f,"0_00")
	check(f.view().recent_blade=="0_00" and "燕尾斩" in f.preview(0),"known blade still face up")
	play(f,a)
	check(f.s.energy==3 and f.s.spent.is_empty() and f.s.hand.count("0_00")==2,"retake one of two copies")
	check(f.view().recent_blade=="" and f.s.gone==[a],"no recurring zero-cost loop")
	play(open,a)
	check(open.s.hand.size()==(6 if up else 5) and open.s.energy==3,"fallback draw")
	var self_return=deal(0,[12,slot,0,0,0,1,1,1,1])
	play(self_return,"0_12")
	check(self_return.view().recent_blade=="","cannot redeem a reservation twice")
	play(self_return,a)
	check(self_return.s.returning==["0_12"] and not ("0_12" in self_return.s.hand),"preserve next hand")
	var gone=deal(0,[22,slot,1,1,1,3,2,1])
	play(gone,"0_22")
	play(gone,a)
	check(not "0_22" in gone.s.hand and gone.s.gone.size()==2,"exhaust is final")
	var turn=deal(0,[11,1,slot,0,0,1,1,1])
	play(turn,"0_11")
	check(turn.ability(0),"first change into a blade")
	play(turn,"0_01")
	check(turn.view().recent_blade=="0_01","new colour determines return")
	play(turn,a)
	check(turn.s.hand[2]=="0_01" and turn.s.energy==3 and turn.s.combo=="星邮" and turn.s.postmark==[2,1],"stance transfer and star readiness")
	var wash=deal(0,[0,slot,1,1,1,1,1,1,1,1])
	play(wash,"0_00")
	check(wash.end_turn() and wash.view().recent_blade=="","no cross-turn retake")
	var changed=deal(0,[0,0,slot,1,1,1,1,1])
	play(changed,"0_00")
	check(changed.ability(1),"change away from blade")
	play(changed,"0_00")
	check(changed.view().recent_blade=="","old blade underneath is ineligible")
	var bad=restore(f).save_data()
	bad.recent_blade="0_01"
	check(not Fight.new().load_data(bad),"forged retake")

func hold(up:bool):
	var a="1_21"+("+" if up else "")
	var slot=-21 if up else 21
	var f=deal(1,[16,slot,25,0,1,11,12,13,14,15])
	check("舷炮" in f.preview(1) and "海上堡垒" not in f.preview(1),"same-cost leftmost preview")
	play(f,a)
	check(f.s.returning==["1_16"] and f.s.cargo==(6 if up else 4) and f.s.spent==["1_16"],"stow paid sheet")
	var invalid=restore(f).save_data()
	invalid.returning.append("1_25")
	invalid.hand.erase("1_25")
	invalid.spent.append("1_25")
	check(not Fight.new().load_data(invalid),"one ship cannot stow two cards")
	var peer=restore(f)
	check(f.end_turn() and peer.end_turn() and peer.s==f.s and f.s.hand.front()=="1_16","stowed sheet first")
	check(f.s.hand.size()==6 and f.s.returning.is_empty(),"ordinary five still drawn")
	var free=deal(1,[slot,10,10,10,10,10])
	play(free,a)
	check(free.s.cargo==1 and free.s.hand.size()==4 and free.s.returning.is_empty(),"no paid sheet")
	var waiting=deal(1,[slot,12,10,10,10,0,1,2,3,4])
	play(waiting,a)
	check(waiting.end_turn() and waiting.s.energy==3 and waiting.s.hand[0]=="1_12","stowing forfeits leave-in-hand clause")

func vigil(up:bool):
	var id="1_51"+("+" if up else "")
	var f=deal(1,[-51 if up else 51,1,0,2,3,4])
	var stocked=restore(f)
	play(f,id)
	check(f.s.hold==1 and f.s.plate==(4 if up else 3) and f.s.stay==(2 if up else 0),"unguarded night, single interval")
	play(stocked,"1_01")
	check(stocked.ability(0),"stow the guard before the night watch")
	play(stocked,id)
	check(stocked.s.hold==8 and stocked.s.plate==f.s.plate,"art before lantern extends the watch")
	check(f.end_turn() and f.s.hold==0 and stocked.end_turn() and stocked.s.hold==7,"count only real nights")

func dream(up:bool):
	var a="2_48"+("+" if up else "")
	var slot=-48 if up else 48
	var f=deal(2,[slot,0,2,3,4,1])
	play(f,a)
	check(f.s.resource==4 and f.s.dream==0 and f.s.dream_age==0,"unsealed ink")
	var ripe=deal(2,[slot,slot,slot,0,1,2,3,4],{"relics":[48]})
	for i in 3:
		var before=ripe.s.foe_hp
		var armor=ripe.s.foe_block
		play(ripe,a)
		check(ripe.s.turn==1 and ripe.s.pturn==1 and ripe.s.dream_age==(i+1)%3,"only the dream ages")
		check(ripe.s.dream==[10,14,0][i],"one growth per tear")
		if i==2:
			var strike=(8 if up else 5)
			check(before-ripe.s.foe_hp==maxi(0,strike-armor)+9 and ripe.s.postmark==[0,2],"natural rupture leaves the stamp ready")
	check(ripe.s.energy==0,"growth does not pay energy")

func swap_sheet(up:bool):
	var a="3_59"+("+" if up else "")
	var slot=-59 if up else 59
	var f=deal(3,[slot,3,3,0,1,4,8,1])
	var text=f.preview(0)
	check("猫爪剪影" in text and "掷钱" not in text and f.view().known_top=="","sealed draw is private")
	play(f,a)
	check(f.s.known_top=="3_03" and f.s.draw.back()=="3_03" and f.s.hand==["3_03","3_00","3_01","3_04"],"swap one physical copy")
	check(f.s.block==(11 if up else 7) and f.s.hand.size()==4 and f.s.resource==0,"no phantom ringing")
	var empty=deal(3,[slot,3,0,0,1])
	play(empty,a)
	check(empty.s.known_top=="" and empty.s.draw.is_empty() and empty.s.hand.size()==4,"empty deck keeps card")
	var zero=deal(3,[slot,0,0,0,0,1])
	play(zero,a)
	check(zero.view().known_top=="3_00" and zero.s.hand.back()=="3_01","zero-cost tie still swaps")

func basics():
	var f=deal(0,[0,1,2,0,1,2,0,0])
	check(not f.has_method("intercept") and not f.view().has("intercept") and not f.s.has("tide"),"one face, no alternate action")
	var old=f.save_data()
	old.merge({"intercepted":true,"tide":2,"reply_used":true,"tide_bursts":3,"log":"自拆旧信"},true)
	var back=Fight.new()
	check(back.load_data(old) and not back.s.has("intercepted") and back.s.log=="","retired state migration")
	check(back.s.hp==f.s.hp and back.s.energy==f.s.energy and back.s.hand==f.s.hand,"no replay on migration")
	check(back.mail(0) and back.s.sent=="0_00","ordinary forwarding retained")
	for id in ["0_00","0_01","0_02"]:play(f,id)
	check(f.s.total_3colors==1 and f.view().three_this_turn and f.s.cut==0 and f.s.postmark==[3,1],"three suits wait for a paid follow-up")
	var capped=deal(0,[0,-44,0,0,1,2,1,2,3,0,1,1,1])
	capped._draw(5)
	play(capped,"0_44+")
	check(capped.s.hand.size()==10,"draw two respects ten")
	var h=deal(0,[1,62,0,2,1,2])
	var high=Fight.new()
	high.start({"hero":0,"hp":68,"max_hp":68,"wins":1,"chapter":1,"difficulty":5,"rules":7,"deck":["0_01","0_62","0_00","0_02","0_01"],"relics":[]},3,false,3921)
	play(high,"0_01")
	check(high.s.cut>0 and not high.view().three_this_turn,"a free interception is not a three-colour stamp")
	play(high,"0_62")
	check(high.s.flashes==0,"no false follow-up from counter bonus")
	check(h.view().three_this_turn==false,"new round starts clear")

func _init():
	basics()
	for up in [false,true]:
		blade(up)
		hold(up)
		vigil(up)
		dream(up)
		swap_sheet(up)
	print("Card links and physical transfers ",checks," checks, ",failures," failures.")
	quit(int(failures>0))
