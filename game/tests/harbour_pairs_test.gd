extends SceneTree
## One fixed opening per comparison. The deal is prescribed before combat;
## every branch below uses play, ability, mail and end_turn, never state edits.
const Fight=preload("res://scripts/fight.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Book=preload("res://scripts/book.gd")
const Ink=preload("res://scripts/harbour_prints.gd")
const SEED=41923
var book=Book.new()
var checks=0
var failures=0
var actions=0
var focus=""

func check(ok:bool,detail:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		if failures<25:printerr("FAIL ",focus," ",detail)
	return ok

func code(h:int,n:int)->String:
	return "%d_%02d"%[h,absi(n)]+("+" if n<0 else "")

func deal(h:int,rows:Array,talent:int=-1,enemy:int=11):
	var v=Voyage.new()
	v.start(h,1,SEED)
	var d=v.d
	d.wins=1
	d.map_id=0
	d.talent=talent
	d.relics=[]
	var wanted=[]
	for n in rows:wanted.append(code(h,n))
	for i in range(wanted.size(),18):wanted.append(code(h,2))
	# Invert the engine's shuffle with distinct indices, as in character_review.
	d.deck=book.collection_ids(h).slice(0,wanted.size())
	var probe=Fight.new()
	probe.start(d,enemy,false,SEED)
	var next=probe.s.draw.duplicate()
	next.reverse()
	var sequence=probe.s.hand+next
	for i in sequence.size():d.deck[book.card(sequence[i]).art]=wanted[i]
	var f=Fight.new()
	f.start(d,enemy,false,SEED)
	check(f.s.hand==wanted.slice(0,5),"起手错误 "+str(f.s.hand))
	return f

func restore(f):
	var old=f.save_data()
	var copy=Fight.new()
	check(copy.load_data(JSON.parse_string(JSON.stringify(old))),"存档读回失败")
	check(copy.s==f.s,"存读档改变当轮决定")
	return copy

func play(f,n:int):
	var id=code(f.s.hero,n)
	var slot=f.s.hand.find(id)
	actions+=1
	check(slot>=0 and f.play(slot),"不能出 "+id)

func art(f,n:int):
	actions+=1
	check(f.ability(n),"战技分支未生效 "+str(n))

func finish(f):
	var turn=f.s.turn
	actions+=1
	check(f.end_turn() and f.s.turn==turn+1,"换轮失败")

func catalogue():
	var printed=[]
	for h in 4:
		for id in book.collection_ids(h):
			var c=book.card(id)
			var key=[c.cost,c.suit,c.text]
			check(key not in printed,"同费同色同效果 "+c.name)
			printed.append(key)
	for h in [1,2]:
		check(book.collection_ids(h).size()==72 and book.starter(h).size()==10,"总数或起手变化")
		check(Ink.ROWS[h].size()>=24,"改动牌不足")
		var original=(Book.CardSet.SETS[h].strip_edges()+"\n"+Book.CardSet.SECRETS[h].strip_edges()).split("\n",false)
		for i in 64:
			var base=code(h,i)
			var row=original[i].split(" ",false)
			var pair=book.card(base)
			var upgraded=book.card(base+"+")
			check(pair.art==i and pair.hero==h and pair.name==row[0] and upgraded.name==row[0]+"+","身份 "+base)
			check(pair.suit==["刃","潮","星"].find(row[2]) and pair.rank==upgraded.rank,"花色或品阶 "+base)
			if not Ink.ROWS[h].has(i):continue
			var line=Ink.ROWS[h][i]
			check(line!=original[i] and line.begins_with(pair.name+" "),"牌表未变化 "+base)
			check(pair.text!=upgraded.text,"升级无变化 "+base)
			check(not ("returnhand" in line and (" ex" in line or pair.kind=="power")),"能力或移除牌重复收回")
			for n in [i,-i] if i!=0 else [0]:
				focus=code(h,n)
				var f=deal(h,[n])
				play(f,n)
				check(f.s.total_played==1 and f.s.energy>=0 and f.s.hand.size()<=10,"出牌或能量异常")
				restore(f)

func left_cards():
	for row in [[1,3,0,0,0,0],[1,5,0,0,6,0],[1,12,1,0,0,0],[1,23,0,2,0,0],
			[2,1,0,0,2,0],[2,4,1,0,0,0],[2,10,0,0,0,6],[2,37,0,2,0,0]]:
		var h=row[0]
		var n=row[1]
		focus="留牌 "+code(h,n)
		var kept=deal(h,[n])
		var played=restore(kept)
		var sent=restore(kept)
		var old=kept.s.foe_hp
		play(played,n)
		check(sent.mail(0),"无法寄出")
		var after=played.s.foe_hp
		finish(kept)
		finish(played)
		finish(sent)
		check([kept.s.energy,kept.s.hand.size(),kept.s.block,old-kept.s.foe_hp]==[3+row[2],5+row[3],row[4],row[5]],"留在手里的收益不符")
		check(kept.s.discard.has(code(h,n)) and kept.s.total_played==0 and kept.s.stamps.is_empty(),"留牌被当成打出或未弃掉")
		# The mailing shield earns Clock's first two thorns. The single
		# physical opener reflects exactly those two, with no delayed damage.
		var counter=2 if h==1 else 0
		check(sent.s.last_attack.reflected==counter,"寄牌护盾的棘反击不符")
		check([sent.s.energy,sent.s.hand.size(),sent.s.block,sent.s.foe_hp]==[3,5,0,old-counter],"寄走仍享受留牌效果")
		check(played.s.energy==3 and played.s.hand.size()==5 and played.s.block==0,"打出又触发留牌")
		if row[5]>0:
			var ink=4 if h==2 else 0 # 噩梦挥手施2墨，本轮首张星牌另施2墨。
			check(played.s.last_attack.ink==ink and played.s.foe_hp==after-ink,"打出又触发下轮伤害")
		var copy=restore(kept)
		finish(copy)
		check(copy.s.energy==3 and copy.s.hand.size()==5 and copy.s.block==0,"同一留牌重复兑现")

func ship():
	focus="破浪锚和压舱的先后"
	var a=deal(1,[1,0])
	play(a,1)
	var b=restore(a)
	play(a,0)
	art(a,0)
	art(b,0)
	play(b,0)
	check([a.s.resource,a.s.cargo]==[2,8] and [b.s.resource,b.s.cargo]==[2,6],"船技前后不分棘和舱")
	focus="先用船技再看引航浮标"
	a=deal(1,[1,12])
	play(a,1)
	b=restore(a)
	art(a,0)
	play(a,12)
	play(b,12)
	art(b,0)
	check(a.s.hand==b.s.hand and a.s.hand.size()==5 and a.s.cargo==8 and b.s.cargo==6,"引航浮标没等船技或没抽两张")
	focus="起锚炮与舷炮共用舱量"
	a=deal(1,[65,16],0)
	play(a,65)
	b=restore(a)
	play(a,16)
	art(b,1)
	play(b,16)
	check([a.s.energy,a.s.cargo,a.s.resource]==[1,2,1],"4舱回能或倒钩藤未触发")
	check(b.s.energy==0 and b.s.cargo==0 and b.s.foe_hp<a.s.foe_hp,"先清舱还能回能")
	focus="最后两能留住船舷垒"
	a=deal(1,[0,-7])
	b=restore(a)
	play(a,0)
	play(a,-7)
	play(b,-7)
	play(b,0)
	a=restore(a)
	finish(a)
	finish(b)
	check(a.s.hand.size()==6 and a.s.hand.count("1_07+")==1,"升级牌未额外收回")
	check(b.s.hand.size()==6 and b.s.hand.count("1_07+")==1,"升级后应取消收回的能量限制")

func sleep_and_ash():
	focus="点梦接刺墨，封梦在先或在后"
	var a=deal(2,[2,0])
	play(a,2)
	var b=restore(a)
	play(a,0)
	art(a,0)
	art(b,0)
	play(b,0)
	check([a.s.dream,a.s.ash,a.s.resource]==[6,0,0] and [b.s.dream,b.s.ash,b.s.resource]==[4,2,1],"有梦与无梦结果相同")
	focus="梦种养一轮再问卜"
	a=deal(2,[6,4,2,2,2,-4])
	play(a,6)
	b=restore(a)
	play(b,4)
	check(b.s.hand.size()==5 and b.s.ash==0,"新梦未长就得烬或未抽两张")
	finish(a)
	play(a,-4)
	check(a.s.hand.size()==6 and a.s.ash==2 and a.s.dream==8,"绀潮问卜未额外留烬、少抽或消耗梦种")
	focus="三烬换能与萤灯渡"
	a=deal(2,[67,14,18])
	play(a,67)
	b=restore(a)
	play(a,14)
	var hp=a.s.foe_hp
	play(a,18)
	play(b,18)
	play(b,14)
	check(a.s.energy==1 and a.s.ash==0 and hp-a.s.foe_hp==4,"回能或耗烬追伤错误")
	check(b.s.energy==0 and b.s.ash==3,"没有烬也回能")
	focus="夜蝶先查三烬再花烬"
	a=deal(2,[14,25])
	b=restore(a)
	play(a,14)
	play(a,25)
	play(b,25)
	play(b,14)
	check(a.s.ash==0 and a.s.hand.size()==4 and b.s.ash==3 and b.s.hand.size()==3,"花烬抽牌顺序不符")
	a=restore(a)
	finish(a)
	finish(b)
	check(a.s.hand.size()==6 and a.s.hand.has("2_25") and b.s.hand.size()==5,"耗烬后丢失回手条件")
	focus="等一轮再用彼岸舟或惊醒"
	a=deal(2,[6,2,2,2,2,47])
	play(a,6)
	finish(a)
	check(a.s.dream_age==1 and a.s.dream==8,"梦种未成长")
	b=restore(a)
	play(a,47)
	art(b,1)
	play(b,47)
	check(a.s.dream==0 and b.s.dream==0 and a.s.resource>b.s.resource,"碎梦与惊醒没有取舍")
	finish(a)
	finish(b)
	check(a.s.hand.has("2_47") and not b.s.hand.has("2_47"),"先碎梦再查回手条件")

func forks():
	focus="鲸骨三叉，先开炮或留舱连刺"
	var a=deal(1,[29,45])
	play(a,29)
	var b=restore(a)
	art(b,1)
	# The cannon landing also counts as a hit. Compare the card alone.
	var cannon=b.s.impacts
	play(a,45)
	play(b,45)
	check([a.s.cargo,a.s.impacts,a.s.slow]==[1,3,0],"有舱应花1舱，三击不另留盾")
	check(cannon==1 and [b.s.cargo,b.s.impacts-cannon,b.s.slow]==[0,1,9],"开炮后空舱只刺一次")
	finish(b)
	check(b.s.block==9,"下轮未收盾")
	focus="深渊巨口，先咬钟甲或用起锚炮破甲"
	a=deal(1,[1,2,2,2,2,2,46],1)
	play(a,1)
	play(a,2)
	art(a,0)
	finish(a)
	play(a,2)
	b=restore(a)
	var spikes=a.s.resource
	var hp=a.s.foe_hp
	check(a.s.foe_block==13 and spikes>0,"开口前须有甲有棘")
	play(a,46)
	check(a.s.foe_block==0 and a.s.resource==spikes and hp-a.s.foe_hp==10,"咬甲后不应再消耗棘")
	art(b,1)
	hp=b.s.foe_hp
	check(b.s.foe_block==0,"起锚炮未先破甲")
	play(b,46)
	check(b.s.resource==0 and hp-b.s.foe_hp==10+5*spikes,"无甲没按原棘数追击")
	focus="敬无名者，回血或留手"
	a=deal(1,[2,2,2,2,2,48])
	finish(a)
	b=restore(a)
	play(a,48)
	check(a.s.hp==b.s.hp+7 and a.s.gone.has("1_48"),"救急后未移除")
	finish(a)
	finish(b)
	check(a.s.hand.size()==5 and b.s.hand.size()==7 and b.s.discard.has("1_48"),"没打出的牌不应被移除")
	focus="测天盘，封梦前后"
	a=deal(2,[14,33])
	play(a,14)
	b=restore(a)
	art(a,0)
	play(a,33)
	play(b,33)
	art(b,0)
	check([a.s.energy,a.s.hand.size()]==[1,5] and [b.s.energy,b.s.hand.size()]==[3,3],"测天盘混合两种收益")
	focus="枯骨笛，先封梦收烬或先吹笛削攻"
	a=deal(2,[14,42])
	play(a,14)
	b=restore(a)
	art(a,0)
	play(a,42)
	play(b,42)
	art(b,0)
	check([a.s.dream,a.s.ash,a.s.weak]==[14,0,0] and [b.s.dream,b.s.ash,b.s.weak]==[12,3,2],"有梦添梦、无梦减攻")
	focus="白莲生，先留三烬或先养墨"
	a=deal(2,[2,2,2,2,2,14,51])
	finish(a)
	b=restore(a)
	play(a,14)
	play(a,51)
	play(b,51)
	play(b,14)
	check(a.s.block==20 and b.s.block==20 and a.s.hp==b.s.hp+10,"莲生应只在有烬时回血")
	check(a.s.ash==0 and b.s.ash==3 and b.s.resource==a.s.resource+6,"没花烬就不该失去墨")

func upgrades():
	for plus in [false,true]:
		var wind=-54 if plus else 54
		focus="借风抬船，升级保留船舷的盾"
		var f=deal(1,[1,wind,18])
		play(f,1)
		play(f,wind)
		var body=book.card(code(1,wind)).text
		check(("装2舱" in body)==plus and "装0舱" not in body,"额外舱量只印在升级牌上")
		check(f.s.block==1 and f.s.cargo==(7 if plus else 5) and f.s.resource==2,"只搬5盾，不多拿盾或触发棘")
		var iron=restore(f)
		play(iron,18)
		check(iron.s.foe_max-iron.s.foe_hp==(21 if plus else 12),"升级能供铁球三次连击")
		finish(f)
		check(f.s.last_attack.loss==13,"升级没有削弱本轮防御")
		var empty=deal(1,[wind])
		play(empty,wind)
		check(empty.s.block==0 and empty.s.cargo==(2 if plus else 0) and empty.s.resource==0,"空盾时只得额外舱量")
		focus="星坠海床，裸打、穿甲与留梦"
		var star=-60 if plus else 60
		var lower=12 if plus else 10
		var bare=deal(2,[star])
		play(bare,star)
		check(bare.s.foe_max-bare.s.foe_hp==lower and bare.s.ash==(2 if plus else 0),"无梦无墨也有基础伤害")
		var armored=deal(2,[6,star],-1,2)
		play(armored,6)
		var dream=restore(armored)
		art(dream,0)
		play(dream,star)
		play(armored,star)
		check(armored.s.foe_block==8 and armored.s.foe_max-armored.s.foe_hp==lower and armored.s.ash==2,"浅梦全额穿甲并留烬")
		check(armored.s.resource==5 and armored.s.dream==4,"保留原墨，不提前碎梦")
		check(dream.s.foe_block==8 and dream.s.foe_max-dream.s.foe_hp==lower+(10 if plus else 8),"梦值每满6点再穿甲")
		check(dream.s.dream==14 and dream.s.ash==2 and dream.s.resource==0,"有盾只留一次烬，梦种仍可惊醒")

func _initialize():
	catalogue()
	left_cards()
	ship()
	sleep_and_ash()
	forks()
	upgrades()
	print("Harbour pairs: ",actions," actions, ",checks," checks, ",failures," failures")
	quit(int(failures>0))
