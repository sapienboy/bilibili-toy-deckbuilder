extends SceneTree
## A printed deck for each timing. Use the unmodified engine for shuffle,
## play, targeting, mail, arts, enemy action, victory and save round trips.
## No chosen start, reward or health here enters the voyage panel.
const Gifts=preload("res://scripts/keeper_gifts.gd")
const Rel=preload("res://scripts/reliquary.gd")
const Fight=preload("res://scripts/fight.gd")
const Formation=preload("res://scripts/formation.gd")
const SEED=1575
# Lower case plays the named card. Upper case reserves a card in hand.
# m sends a starter blade. y uses the second art. t aims. A dot ends a turn.
const CARDS={"a":0,"b":1,"c":2,"d":3,"u":4,"q":7,"w":33,"s":29,"j":47,"z":6,"e":12,"r":22,
	"m":0,"R":0,"B":1,"G":2,"L":20,"H":3,"Z":6}
# Gift, actions, observed field, exact change from the same hand without
# the gift, optional enemy (default 11). Negative HP means enemy damage.
const CASES=[
	[78,"s","next",5,2],
	[79,"bd","cut",7],
	[80,"a","foe_block",-2,2],
	[81,"bba","foe_hp",-10],
	[82,"bbb.","block",6,0],
	[83,"","block",8],
	[84,"aba","block",6],
	[85,"a.","hand",1],
	[86,"am","energy",1],
	[87,"ab","next",8],
	[88,"c","hand",1],
	[89,"abc","cut",8],
	[90,"aa","block",8],
	[91,"ay","next",4],
	[92,"da","hp",4],
	[93,"az","repeat",1],
	[94,"abc","slow",8],
	[95,"a.y","temp",2],
	[96,"aa.","next",12],
	[97,"aa.","energy",1],
	[98,"az","cut",6],
	[99,"b","block",7],
	[100,"a.aaa","temp",3],
	[101,"a.a","hand",2],
	[102,"abc","energy",1],
	[103,"aab","hand",3],
	[104,"cca","foe_hp",-3],
	[105,"ay","extra",2],
	[106,"ca","foe_hp",-6],
	[107,"RBG","cut",9],
	[108,"db","cut",8],
	[109,"bB","block",5],
	[110,"bq","hold",1],
	[111,"d","foe_hp",-7],
	[112,"abc","energy",1],
	[113,"abc","cut",10,1],
	[114,"rd","block",8],
	[115,"u","future",1,2],
	[116,"aa.","block",9],
	[117,"d","pow",1],
	[118,"dy","open",1],
	[119,"uuu.a","bonus_gold",3,0],
	[120,"","block",12,1],
	[121,"bd","next",8],
	[122,"qq.","energy",1,0],
	[123,"m","cut",10],
	[124,"b","hand",1],
	[125,"bb","weak",2],
	[126,"a","temp",2],
	[127,"abc","delay",7],
	[128,"a.","hand",2],
	[129,"a","cut",7],
	[130,"abc.","foe_hp",-6],
	[131,"aby","hand",1],
	[132,"aa","foe_hp",-4],
	[133,"zz","future",1],
	[134,"aaa","hand",2],
	[135,"aR","block",5],
	[136,"aab","energy",1],
	[137,"aa.","block",5],
	[138,"aab","next",4],
	[139,"aRBGG","hand",1],
	[140,"aby","energy",1],
	[141,"aabz","hp",4],
	[142,"aaa","cut",9],
	[143,"ab.","block",7],
	[144,"ay","block",5],
	[145,"e","cut",7],
	[146,"bc","hand",1],
	[147,"muu.aaa","bonus_gold",8,0],
	[148,"aGB","next",8],
	[149,"aG.","foe_hp",-8,0],
	[150,"da","block",6],
	[151,"aaH.","energy",1],
	[152,"d","weak",2],
	[153,"a.","hp",9,0],
	[154,"aa.","foe_hp",-4,0],
	[155,"aab","hand",1],
	[156,"bba","foe_hp",-7],
	[157,"azba","cut",6],
	[158,"azb","energy",1],
	[159,"aabyZ","foe_hp",-9],
	[160,"aab.","block",4,0],
	[161,"ad","cut",5],
	[162,"d","foe_hp",-5],
	[163,"ab","cut",7],
	[164,"da","foe_hp",-12],
	[165,"ay","foe_hp",-9],
	[166,"aabR","repeat",1],
	[167,"c","cut",6],
	[168,"cL","slow",3],
	[169,"abc","energy",1],
	[170,"aybG","block",5],
	[171,"abcL.","energy",1,0],
	[172,"ay","temp",2],
	[173,"ec","energy",1],
	[174,"abc","weak",2],
	[175,"b","open",1,2],
	[176,"aba","cut",7],
	[177,"aby","next",6],
	[178,"aab","hp",5],
	[179,"aa","open",1],
	[180,"aab","delay",6],
	[181,"ayb","foe_hp",-6],
	[182,"aa","cut",11],
	[183,"abc","weak",1],
	[184,"aaa","pow",2],
	[185,"cd","cut",4],
]
var original=Fight.new()
var with_gift=Fight.new()
var restored=Fight.new()
var checks=0
var errors=0
var shuffle=[]
var covered={}

func check(ok:bool,why:String):
	checks+=1
	if ok:return
	errors+=1
	if errors<=36:printerr("FAIL ",why)

func data(h:int,deck:Array,gifts:Array)->Dictionary:
	return {"hero":h,"difficulty":1,"chapter":1,"wins":1,"rules":7,"map_id":0,
		"hp":54,"max_hp":original.book.hero(h).hp,"deck":deck,"relics":gifts}

func card(letter:String)->String:
	return "0_%02d"%CARDS[letter]+("+" if letter in ["u","q"] else "")

func fixed_deck(sequence:String)->Array:
	# Determine the permutation once, using distinct legal cards. Then
	# arrange the input deck, without replacing any cards after a deal.
	if shuffle.is_empty():
		var probe=[]
		for i in 16:probe.append("0_%02d"%i)
		original.start(data(0,probe,[]),11,false,SEED)
		var rest=original.s.draw.duplicate()
		rest.reverse()
		for id in original.s.hand+rest:shuffle.append(probe.find(id))
		check(shuffle.size()==16 and -1 not in shuffle,"shuffle probe")
	var hand=[]
	for ch in sequence.get_slice(".",0):
		if ch in CARDS:hand.append(card(ch))
	check(hand.size()<=5,"oversized fixture "+sequence)
	while hand.size()<5:hand.append(card("b"))
	var pile=[]
	pile.resize(shuffle.size())
	for i in shuffle.size():pile[shuffle[i]]=hand[i] if i<5 else card("a" if ".a" in sequence else "b")
	return pile

func act(f,ch:String)->bool:
	match ch:
		".":return f.end_turn()
		"m":return f.mail(f.s.hand.find(card("m")))
		"y":return f.ability(1)
		"t":return f.aim(1)
		"R","G","B","L","H","Z":return true
		_:return f.play(f.s.hand.find(card(ch)))

func amount(s:Dictionary,key:String)->int:
	if key=="hand":return s.hand.size()
	if key=="side":return s.sides[0].hp
	return s[key]

func compare(test:Array):
	var id=test[0]
	var sequence=test[1]
	var field=test[2]
	var expected=test[3]
	var enemy=test[4] if test.size()>=5 else 11
	var label=str(id)+" "+Gifts.item(id).name+" "+sequence
	var deck=fixed_deck(sequence)
	original.start(data(0,deck,[]),enemy,false,SEED)
	with_gift.start(data(0,deck,[id]),enemy,false,SEED)
	for ch in sequence:
		if not act(original,ch) or not act(with_gift,ch):
			check(false,label+" illegal move "+ch)
			return
	var before=amount(original.s,field)
	var after=amount(with_gift.s,field)
	check(expected!=0 and after-before==expected,"%s %s expected %d, got %d (%d -> %d)"%[label,field,expected,after-before,before,after])
	var save=with_gift.save_data()
	check(restored.load_data(JSON.parse_string(JSON.stringify(save))) and restored.save_data()==save,label+" missing state after JSON")
	if after-before==expected:covered[id]=true

func catalog():
	check(Gifts.KEEPERS==Rel.KEEPERS and Gifts.KEEPERS.size()==18,"owner order")
	check(Gifts.pool(404).is_empty() and Gifts.owner(77)==-1 and Gifts.owner(186)==-1,"range")
	for value in [null,77,186,-1,"78",78.5,true]:
		check(not Gifts.valid(value),"invalid ID "+str(value))
	var names={}
	for id in Gifts.BASE:names[original.book.relic(id).name]=true
	var texts={}
	var lore={}
	for i in Gifts.KEEPERS.size():
		var boss=Gifts.KEEPERS[i]
		var pool=Gifts.pool(boss)
		check(pool.size()==6,"reward count for "+str(boss))
		for slot in pool.size():
			var id=pool[slot]
			check(id==78+6*i+slot and Gifts.valid(id) and Gifts.owner(id)==boss,"owner mismatch "+str(id))
			var item=Gifts.item(id)
			var actual=original.book.relic(id)
			check(not item.name.is_empty() and not names.has(item.name),"duplicate name "+item.name)
			check(not item.text.is_empty() and not texts.has(item.text),"duplicate effect "+item.name)
			check(not item.lore.is_empty() and not lore.has(item.lore),"duplicate object story "+item.name)
			check(actual.name==item.name and actual.text==item.text and Rel.fragment(id)==item.lore,"catalog mismatch "+item.name)
			check(Gifts.rank(id)==5 and actual.rarity=="镇海" and actual.rank==Gifts.rank(id),"rarity "+item.name)
			names[item.name]=true
			texts[item.text]=true
			lore[item.lore]=true

func crew():
	# Independent starters, a real squad and no fixed draw order. This pass
	# checks the common interface for all four couriers, not victory rates.
	for h in 4:
		for id in range(Gifts.BASE,Gifts.LIMIT):
			var d=data(h,original.book.starter(h),[id])
			d.formation=Formation.lineup(0,0,false)
			with_gift.start(d,0,false,id+791)
			check(not with_gift.s.sides.is_empty(),"missing squad")
			for n in 3:
				if not with_gift.s.outcome.is_empty():break
				var slot=-1
				for i in with_gift.s.hand.size():
					if original.book.card(with_gift.s.hand[i]).cost<=with_gift.s.energy:
						slot=i
						break
				if slot<0:break
				check(with_gift.play(slot),"starter rejected "+str([h,id]))
			if with_gift.s.outcome.is_empty():check(with_gift.end_turn(),"starter turn "+str([h,id]))
			check(with_gift.s.hand.size()<=10 and with_gift.s.energy>=0,"limits "+str([h,id]))

func boundaries():
	# At 5 shield per seal, a pair of basic cards no longer reaches either
	# threshold. Upgrading one of them in CASES reaches both at the same cost.
	var f=with_gift
	f.start(data(0,fixed_deck("bb."),[110,122]),0,false,SEED)
	check(act(f,"b") and act(f,"b") and f.s.block==10 and f.s.hold==0 and f.s.hand.size()==3,"ten shield must not trigger the scale")
	check(act(f,".") and f.s.energy==3,"one shield left must not trigger the stone")
	# The old finishing hands now leave the foe alive. Neither spending a
	# point nor mailing alone is enough to award the victory purse.
	for sequence in ["uua.a","muu.aa"]:
		f.start(data(0,fixed_deck(sequence),[119,147]),0,false,SEED)
		for ch in sequence:check(act(f,ch),"preparing an unfinished fight "+sequence)
		check(f.s.outcome=="" and f.s.foe_hp>0 and f.s.bonus_gold==0,"premature victory payment "+sequence)
	# Extra stamps can complete a set during the printed effect, before
	# the previous card's color is replaced by the current one.
	compare([169,"abj","energy",1])
	compare([178,"aaw","hp",5])
	compare([111,"td","side",-7,15])
	compare([79,"d","block",9])
	compare([86,"m","block",5])
	compare([91,"ay","open",1,2])
	compare([105,"abcyZ","cut",9])
	compare([113,"abc","weak",1])
	compare([155,"azb","block",5])
	compare([165,"tay","side",-9,15])
	compare([173,"c","cut",7])
	compare([184,"aab","block",7])
	f.start(data(0,fixed_deck("abc"),[163]),11,false,SEED)
	for letter in "ab":check(act(f,letter),"preparing a two-color pair")
	check(f.view().cut==7 and not f.view().three_this_turn and not f._when("cross"),"gift counted as a three-suit stamp")
	check(act(f,"c") and f.view().three_this_turn and f._when("cross"),"real three-suit set missed")
	# Cross a save boundary right before the second eligible trigger.
	f.start(data(0,fixed_deck("azaz"),[87]),11,false,SEED)
	for letter in "aza":check(act(f,letter),"preparing repeat")
	check(f.s.next==0 and f.s.extra_turn.count(87)==1,"first repeat")
	check(restored.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"repeat read")
	check(act(restored,"z") and restored.s.next==0,"once-per-round was claimed twice")
	check(act(restored,".") and 87 not in restored.s.extra_turn,"round mark not cleared")
	f.start(data(0,fixed_deck("aa.aaa"),[182]),11,false,SEED)
	for letter in "aa.aaa":check(act(f,letter),"preparing battle limit")
	check(f.s.extra_once.count(182)==1 and f.s.cut==0 and f.s.energy==0,"once-per-battle was claimed twice")
	# Two different keepers can reward the same damage. Neither listener
	# may enter a free play loop, consume another's mark, or skip a save.
	f.start(data(0,fixed_deck("s"),[78,115]),2,false,SEED)
	check(act(f,"s"),"breaking a shield")
	check(f.s.next==5 and f.s.future==1 and f.s.extra==1 and f.s.total_played==1,"stacked break")
	check(restored.load_data(JSON.parse_string(JSON.stringify(f.save_data()))) and restored.save_data()==f.save_data(),"stacked save")
	# Final-chapter gifts must function before the next fight or shop.
	for boss in [15,16,108,109,110,111]:
		for id in Gifts.pool(boss):
			var row=Gifts.item(id)
			for phrase in ["寄牌","寄过","邮贝","商店","获胜","下战","渡海"]:
				check(phrase not in row.text,"final gift needs travel "+row.name)

func _init():
	catalog()
	for test in CASES:compare(test)
	boundaries()
	check(covered.size()==108,"distinct gifts="+str(covered.size()))
	crew()
	print("Keeper gifts ",covered.size()," unique effects, ",checks," checks, ",errors," failures")
	quit(int(errors>0))
