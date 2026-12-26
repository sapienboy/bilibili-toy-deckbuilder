extends SceneTree
## 相同种子、相同海域、相同先手的对照。人为设置的护盾和截击只用于分段结算单测。
const Trial=preload("res://scripts/sea_trials.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/fight.gd")
const Foes=preload("res://scripts/foes.gd")
const Form=preload("res://scripts/formation.gd")
const Book=preload("res://scripts/book.gd")
var book=Book.new()
var checks=0
var errors=0

func check(ok:bool,why:String):
	checks+=1
	if ok:return
	errors+=1
	if errors<=8:printerr("FAIL ",why)

func rig(h:int,rank:int,zone:int,id:int,team:bool=false):
	var elite=id in range(30,48)
	var d={"hero":h,"chapter":1+floori(zone/2.),"map_id":zone,"difficulty":rank,
		"hp":book.hero(h).hp,"max_hp":book.hero(h).hp,"deck":book.starter(h),"relics":[]}
	if team:d.formation=Form.lineup(zone,id,elite)
	var f=Fight.new()
	f.start(d,id,elite,111)
	return f

func compare_foes(rank:int):
	for zone in 6:
		for id in book.foe_pool(zone)+book.elite_pool(zone)+book.boss_pool(zone):
			for team in ([false] if book.is_boss(id) else [false,true]):
				var reference=[]
				for hero in 4:
					var f=rig(hero,rank,zone,id,team)
					var s=f.s
					var pre=f.save_data()
					var v=f.view()
					var row=[s.foe_max,s.foe_block,s.plan,s.sides,Foes.surge_guard(s),Foes.pursuit_rate(s),Trial.piercing(s),v.intent,v.mechanic,v.targets]
					if hero==0:reference=row
					else:check(reference==row,"同档敌方规则不同 "+str([hero,zone,id,rank]))
					check("首击穿盾" in v.intent if rank>1 and v.per_hit>0 and v.hits>0 else "首击穿盾" not in v.intent,"穿盾意图与行动不符 "+str(id))
					check(s==pre,"读意图修改战局")
					check((s.has("master"))==(rank==5),"变招开关不符")

func impact(rank:int):
	for hero in 4:
		for intercepted in [0,3,10,20]:
			var f=rig(hero,rank,0,0,true)
			var s=f.s
			var original=s.hp
			s.block=40
			s.cut=intercepted
			var hit=f._receive_hits(10,2,0)
			var through=maxi(0,[0,0,2,4,6,8][rank]-intercepted)
			check(hit.count==2 and original-s.hp==through,"仅领队首段穿盾 "+str([hero,rank,intercepted]))
			check(s.block==40-(20-intercepted-through) and s.cut==0,"截击、护盾重复扣减")
			f._receive_hits(10,1,1)
			check(original-s.hp==through and s.block==40-(30-intercepted-through),"同伴另算了穿盾")
		var f=rig(hero,rank,0,0)
		f.s.block=20
		f._receive_hits(2,1,0)
		check(f.s.taken==(2 if rank>=2 else 0),"穿盾超过招式伤害")
		var v=Voyage.new()
		v.start(hero,rank,111)
		check(v.d.difficulty==rank and v.d.gold==Trial.GOLD[rank] and v.d.max_hp==book.hero(hero).hp,"起航条件不一致")
		check(v._crossing_heal()==ceili(v.d.max_hp*Trial.CROSSING[rank]/100.),"渡海未按上限折算")
		v.d.map_id=1
		for price in [Trial.MERCHANT[rank],Trial.LAMP[rank]]:
			check(v._price(price)==ceili(price*.8),"折帆集折扣不符")

func _init():
	for rank in range(1,6):
		compare_foes(rank)
		impact(rank)
		var copy=" ".join(Trial.rules(rank))
		for n in [Trial.GOLD[rank],Trial.LAMP[rank],Trial.MERCHANT[rank],Trial.REST[rank],Trial.CROSSING[rank]]:
			check(str(n) in copy,"介绍遗漏数值 "+str([rank,n]))
		if rank>=2:
			for arr in [Trial.STRIKE,Trial.LATE,Trial.PARTNER,Trial.HP,Trial.PIERCE]:
				check(arr[rank]>arr[rank-1],"档位次序")
			for arr in [Trial.GOLD,Trial.CROSSING,Trial.REST]:check(arr[rank]<arr[rank-1],"补给次序")
			check(("穿盾%d点"%Trial.PIERCE[rank]) in copy,"穿盾说明错档")
	for rank in [0,1,4]:
		check(Trial.piercing({"difficulty":rank,"old_course":true})==0,"旧航程多算穿盾")
		check(not "穿盾" in " ".join(Trial.rules(rank,true)),"旧航程误报新限制")
	check(Trial.strike(4,1,true)==1.46 and Trial.strike(4,3,true)==1.46,"旧档倍率")
	print("五档海况同档对照  ",checks," 项  ",errors," 项失败")
	quit(int(errors>0))
