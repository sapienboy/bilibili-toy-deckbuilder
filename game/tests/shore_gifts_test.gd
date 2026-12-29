extends SceneTree
## Fixed hands for the four errand gifts. Place each physical card by running
## the real shuffle twice, then only use legal public battle actions. Each
## action also runs on a save restored immediately before it.
const Book=preload("res://scripts/book.gd")
const Fight=preload("res://scripts/fight.gd")
const SEED=19873
var b=Book.new()
var count=0
var failures=0
var deals=0
var actions=0
var label=""

func check(valid:bool,why:String)->bool:
	count+=1
	if not valid:
		failures+=1
		if failures<=18:printerr("FAIL ",label," ",why)
	return valid

func resume(f):
	var copy=Fight.new()
	var data=JSON.parse_string(JSON.stringify(f.save_data(),"",false,true))
	if not check(copy.load_data(data),"invalid save at turn "+str(f.s.turn)):return f
	check(copy.s==f.s and copy.view()==f.view(),"different state or view after restore")
	return copy

func pair(gift:int,hero:int,order:Array,enemy:int=0,extra:Array=[],rank:int=1)->Array:
	var ids=[]
	while ids.size()<maxi(20,order.size()):
		var n=order[ids.size()] if ids.size()<order.size() else 0
		# 本组只测信物的花色顺序。橘九换用不移动别张牌的潮牌，避免笠下藏身抽走下一张。
		if hero==3 and n==1:n=23
		if hero==3 and n==0 and gift==186:n=19
		ids.append("%d_%02d"%[hero,n])
	label="%d h%d foe%d %s"%[gift,hero,enemy,str(order)]
	var d={"hero":hero,"chapter":3,"rules":7,"difficulty":rank,"wins":10,"talent":0,"awakening":1,
		"deck":b.collection_ids(hero).slice(0,ids.size()),
		"hp":b.hero(hero).hp,"max_hp":b.hero(hero).hp,"relics":extra.duplicate()}
	var marker=Fight.new()
	marker.start(d,enemy,false,SEED)
	var later=marker.s.draw.duplicate()
	later.reverse()
	var positions=marker.s.hand+later
	for i in positions.size():d.deck[b.card(positions[i]).art]=ids[i]
	var result=[]
	for owner in [false,true]:
		var f=Fight.new()
		if owner:d.relics.append(gift)
		f.start(d,enemy,false,SEED)
		check(f.s.hand==ids.slice(0,(6 if 15 in extra else 5)),"opening cards")
		result.append(resume(f))
	var stripped=result[1].save_data()
	stripped.relics.erase(gift)
	check(stripped==result[0].s,"gift should be dormant at opening")
	deals+=1
	return result

func step(twins:Array,method:String="play",index:int=0):
	for f in twins:
		var loaded=resume(f)
		var args=[] if method=="end_turn" else [index]
		if method=="play":
			var old=f.save_data()
			check(not f.preview(index).is_empty() and f.s==old,"preview changed gift state")
		check(f.callv(method,args) and loaded.callv(method,args),"illegal or unreplayable "+method)
		check(f.s==loaded.s and f.s.hand.size()<=10,"resume diverged after "+method)
		actions+=1

func equal(twins:Array,reason:String):
	var plain=twins[1].save_data()
	plain.relics.pop_back()
	check(plain==twins[0].s,"false trigger "+reason)

func kites():
	for h in 4:
		var t=pair(186,h,[0,1,0])
		step(t)
		step(t)
		equal(t,"two colours")
		var incoming=t[1].s.draw.back()
		step(t)
		check(t[1].s.hand==t[0].s.hand+[incoming] and t[1].s.cut==t[0].s.cut+5,"ordered ABA")
		step(t,"end_turn")
		check(t[1].s.last_attack.reflected==t[0].s.last_attack.reflected+3 and t[1].s.cut==0,"spend cut, round reflection up")
	for order in [[0,0,0],[0,1,2],[1,0,0],[1,1,0,1]]:
		var t=pair(186,3,order)
		for play in order.size():step(t)
		equal(t,"not ABA in the opening three")
	var six=pair(186,3,[0,1,0,1,0,1,1],0,[15]) # 两组都起手六张，才能同序打六次
	for play in 6:step(six)
	check(six[1].s.cut==5 and six[1].s.hand.size()==six[0].s.hand.size()+1,"only one trigger")
	# 三色合印不能改写第三张的花色，也不能算作额外出牌。
	var fold=pair(186,0,[0,1,2])
	for i in 3:step(fold)
	check(fold[1].s.cut==0 and fold[1].s.played_colors==[0,1,2],"no artificial turn")
	var reset=pair(186,3,[0,1,0,0,0,1,0,1,0],11)
	for i in 3:step(reset)
	step(reset,"end_turn")
	# The first bonus draw changes the next hand. Choose by ID, not slot.
	for n in [0,1,0]:
		for f in reset:step([f],"play",f.s.hand.find("3_%02d"%(23 if n==1 else 19)))
	check(reset[1].s.cut==5 and reset[0].s.cut==0,"usable again in the next round")

func bowls():
	for h in 4:
		var t=pair(187,h,[1])
		var life=t[0].s.hp
		step(t)
		step(t,"end_turn")
		var loss=life-t[0].s.hp
		check(loss>0 and loss<18 and t[1].s.hp==t[0].s.hp,"first hit did not heal or prevent loss")
		check(t[1].s.block==loss and t[0].s.block==0 and t[1].s.hand.size()==6 and t[0].s.hand.size()==5,"exact lost HP as shield and draw")
		check(t[1].s.extra_once.count(187)==1 and t[0].s.extra_once.is_empty(),"spent once")
		var damaged=resume(t[1]).save_data()
		damaged.relics.erase(187)
		check(not Fight.new().load_data(damaged),"forged once marker")
		step(t,"end_turn")
		step(t,"end_turn")
		check(t[1].s.hurt and t[1].s.block==0 and t[1].s.hand.size()==5,"second wound after reload")
	# The whole opening hit is covered by armor. A new mark stays for the next play.
	var blocked=pair(187,0,[22,48,2],0,[6])
	step(blocked)
	step(blocked)
	step(blocked)
	step(blocked,"end_turn")
	check(blocked[0].s.clean and blocked[0].s.last_attack.loss==0,"real interception without wounds")
	equal(blocked,"unhurt")
	step(blocked,"end_turn")
	check(blocked[1].s.block>0 and blocked[1].s.hand.size()==6,"first wound was delayed")
	var paid=pair(187,0,[11],5)
	step(paid)
	step(paid,"end_turn")
	check(paid[1].s.last_attack.loss==0 and paid[1].s.block==2 and paid[1].s.hand.size()==6,"self-paid life also counts")
	var heavy=pair(187,1,[],14,[],5)
	step(heavy,"end_turn")
	check(heavy[1].s.last_attack.loss>18 and heavy[1].s.block==18,"heavy hit capped at 18")

func gongs():
	# 以已存下的两枚异色戳开局，实打第三张牌。锣只认合印后的第一张。
	for h in 4:
		for n in [0,1,2]:
			var t=pair(188,h,[1,n,1,0,0,1,1],11)
			for f in t:f.s.stamps=[0,2]
			step(t)
			equal(t,"third stamp alone")
			check(t[0].s.art_used and t[1].s.art_count==1,"seal occurred")
			step(t)
			var blade=int(n==0)
			check(t[0].s.foe_hp-t[1].s.foe_hp==9*blade and t[0].s.foe_block==t[1].s.foe_block,"piercing only on blade")
			check(t[1].s.block-t[0].s.block==5*(1-blade) and t[1].s.hand.size()-t[0].s.hand.size()==1-blade,"otherwise shield and draw")
			step(t)
			check(t[1].s.block-t[0].s.block==5*(1-blade) and t[1].s.hand.size()-t[0].s.hand.size()==1-blade,"no repeat")

func bamboo():
	for h in 4:
		for n in 4:
			var t=pair(189,h,[0,0,0],11)
			for i in n:step(t)
			equal(t,"not yet past the attack")
			check(t[1].s.stamps.size()==n%3,"stamp count")
			step(t,"end_turn")
			check(t[1].s.energy==t[0].s.energy+int(n==1) and t[1].s.stamps==t[0].s.stamps,"count after enemy action")
			if n==1:
				step(t,"end_turn")
				check(t[1].s.energy==t[0].s.energy+1,"same stamp still carried")
	var wipe=pair(189,0,[0],6)
	step(wipe)
	check(wipe[1].s.plan[3]=="wipe" and wipe[1].s.stamps==[0],"one stamp before wipe")
	step(wipe,"end_turn")
	check(wipe[1].s.stamps.is_empty(),"enemy really did wipe")
	equal(wipe,"wiped stamp")
	var odd=pair(189,3,[0,1,0,1],11)
	for play in 4:step(odd)
	check(odd[1].s.stamps==[1],"one new stamp after combo")
	step(odd,"end_turn")
	check(odd[1].s.energy==odd[0].s.energy+1,"one stamp, not one play")

func _init():
	kites()
	bowls()
	gongs()
	bamboo()
	print("Shore gifts ",deals," paired hands / ",actions," actions replayed / ",count," checks / ",failures," failed.")
	quit(int(failures>0))
