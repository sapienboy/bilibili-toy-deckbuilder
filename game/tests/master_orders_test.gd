extends SceneTree
## godot --headless --path game --script res://tests/master_orders_test.gd
## 阿翎种子 4 的原牌组起手为潮潮刃刃星，3 能。除注明的部位与换幕单测，不改战斗状态。
const Fight=preload("res://scripts/fight.gd")
const Master=preload("res://scripts/master_orders.gd")
const Form=preload("res://scripts/formation.gd")
const Book=preload("res://scripts/book.gd")
var book=Book.new()
var checks=0
var failures=0

func check(ok:bool,why:String):
	checks+=1
	if ok:return
	if failures<12:printerr("FAIL ",why)
	failures+=1

func battle(id:int,level:int=5,group:bool=false,hero:int=0,serial:int=4):
	var zone=Master._sea(id)
	var elite=id in range(30,48)
	var hp=book.hero(hero).hp
	var data={"map_id":zone,"hero":hero,"hp":hp,"max_hp":hp,"deck":book.starter(hero),"wins":1,
		"difficulty":level,"relics":[],"chapter":1+floori(zone*.5)}
	if group:data.formation=Form.lineup(zone,id,elite)
	var f=Fight.new()
	f.start(data,id,elite,serial)
	return f

func replay(f,order:String):
	var g=Fight.new()
	check(g.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"读取同档")
	for suit in order:
		var index=g.s.hand.find("0_0"+str("刃潮星重".find(suit)))
		check(index>=0 and g.play(index),"手牌不符 "+order)
	return g

func roster():
	var count=0
	for zone in 6:
		for id in book.foe_pool(zone)+book.elite_pool(zone)+book.boss_pool(zone):
			count+=1
			var f=battle(id,5,false,id%4)
			var old=battle(id,4,false,id%4)
			var before=f.save_data()
			check(Master._sea(id)==zone and Master.valid(f.s),"海域或开局 "+str(id))
			check(f.s.hand==old.s.hand and f.s.energy==old.s.energy and f.s.seed==old.s.seed,"起手变化 "+str(id))
			check(not old.s.has("master") and Master.hint(old.s)=="" and Master.attack(old.s,17)==17,"影响险途 "+str(id))
			var tip=Master.hint(f.s)
			check(f.view().mechanic.ends_with(tip) and tip.length()<=32,"意图提示 "+str(id))
			f.preview(0)
			check(before==f.save_data() and Master.attack(f.s,0)==0,"预览写回或复活已断招式 "+str(id))
			check(f.play(0) and replay(f,"").save_data()==f.save_data(),"出牌后续读 "+str(id))
			if not book.is_boss(id):
				var party=battle(id,5,true)
				check(Form.squad(party.s),"多人阵型 "+str(id))
				# 隔离领队阵亡状态，搭档不继承领队招式。
				party._damage(party.s.foe_hp,true,0)
				check(party.s.outcome=="" and Master.hint(party.s)=="" and Fight.Foes.attack(party.s)==0,"领队阵亡 "+str(id))
			else:
				# 只压低守门人至半血，照常结算本轮，检查换幕重置。
				f._damage(ceili(f.s.foe_hp*.5),true,0)
				f.end_turn()
				check(f.s.phase==2 and f.s.master.names.is_empty() and f.s.master.previous==1 and not f.s.master.reward,"换幕 "+str(id))
				check(Master.valid(f.s) and Master.hint(f.s).length()<=32,"二幕读招 "+str(id))
	check(count==60,"名录遗漏")
	for level in 5:
		var low=battle(15,level)
		check(low.s.stars==1 and not low.s.has("master") and replay(low,"").save_data()==low.save_data(),"旧档 "+str(level))

func contrasts():
	var f=battle(0)
	check(f.s.hand==["0_01","0_01","0_00","0_00","0_02"] and f.s.energy==3,"阿翎起手")
	var a=replay(f,"潮刃")
	var b=replay(f,"刃潮")
	check(a.s.cut==2 and b.s.cut==0 and a.s.block==b.s.block,"回信港先护再攻")
	check(replay(a,"刃").s.cut==2,"多次达标不能重复领取")
	f=battle(33)
	a=replay(f,"刃潮")
	b=replay(f,"潮刃")
	check(a.view().per_hit+4==b.view().per_hit,"折帆集命中后收手")
	check(Master.attack(replay(a,"星").s,10)==14,"再攻会重新迎风")
	f=battle(36)
	a=replay(f,"刃刃潮")
	b=replay(f,"潮刃刃")
	check(a.view().per_hit+4==b.view().per_hit,"戏台同名收尾")
	f=replay(battle(39),"刃潮")
	f.end_turn()
	check(f.s.master.previous==2 and f.play(0) and Master.attack(f.s,10)==10,"钟庭换奇偶")
	check(f.play(0) and Master.attack(f.s,10)>10,"钟庭重回偶数")
	f=battle(15)
	a=replay(f,"刃潮星")
	b=replay(f,"刃刃潮")
	check(f.s.stars==2 and a.s.stars==0 and b.s.stars==1,"星海释放额外一星")
	f=battle(45)
	a=replay(f,"刃星")
	b=replay(f,"刃潮星")
	check(a.s.open==1 and b.s.open==0 and Master.attack(a.s,10)==10 and Master.attack(b.s,10)==14,"龙门连续命中")
	var bad=a.save_data()
	bad.master.hit.pop_back()
	check(not f.load_data(bad),"拒绝张数不符的历史")

func forecast():
	# 覆海第二轮原招按段取整。首章 ×1.62，后两章 ×1.69，守门人不再乘章节系数。
	# 钟鸣 20，俯冲 22 再加收帆 5。反击 8 另乘第二章 1.33，摆锤 14 再加回摆 5。
	# 鲸歌 6 加四星分到每段的 8，逆鳞 15 再加叩关 5。穿盾只在主敌首击生效，不加进攻击值。
	var openings={
		11:"钟鸣 32 · 首击穿盾8",12:"俯冲 41 · 首击穿盾8",8:"反击 18 · 首击穿盾8",
		14:"摆锤 29 · 首击穿盾8",15:"鲸歌 18×3 · 首击穿盾8",16:"逆鳞 30 · 首击穿盾8"
	}
	for id in openings:
		var f=replay(battle(id),"潮")
		var next=Fight.Foes.forecast(f.s)
		f.end_turn()
		check(next.contains(openings[id].split(" ")[0]) and f.view().intent==openings[id],"首招预告 "+str(id))
	# 破坏星囊不复原，转幕依旧封顶一星。
	var whale=battle(15)
	whale._damage(whale.s.sides[0].hp,true,1)
	whale._damage(ceili(whale.s.foe_hp*.5),true,0)
	whale.end_turn()
	check(whale.s.phase==2 and whale.s.stars==1,"星囊破坏失效")

func conditional_orders():
	# 阿翎只出首张朱印封缄。下轮张数、费用、能量须按实际新回合计算。
	# 现行四档、五档首章倍率分别为 1.54、1.62，后两章为 1.615、1.69，首击穿盾 6、8。
	# 先乘非首领章节倍率 1/1.33/1.68 和精英倍率 1.30，再四舍五入，最后逐段计入怒气和招式。
	# 0、2 的原招 5、13 分别加 4、2。10 的飞轮 6 加 1 怒气，覆海再加 1。13 的操丝先取 5+4 再乘倍率。
	# 31、40、42 的原招均为 5，首轮只出潮各留 1 怒气。覆海的 40 另有回摆，每段加 2。
	# 104、105 未对色，原招 12、11 各加 6。106、107 的原招 16、17 偏离目标 3 点，各加 9，覆海另加 5。
	var cases={
		0:["盾未破时加攻","盾撞 12 · 首击穿盾6","盾撞 12 · 首击穿盾8"],
		2:["未出刃牌时加攻","斩击 22 · 首击穿盾6","斩击 23 · 首击穿盾8"],
		10:["本轮不破甲会加攻","飞轮 14×2 · 首击穿盾6","飞轮 15×2 · 首击穿盾8"],
		13:["面具刃","操丝 15×2 · 首击穿盾6","操丝 15×2 · 首击穿盾8"],
		31:["本轮未集戳会加攻","钳击 11×2 · 首击穿盾6","钳击 12×2 · 首击穿盾8"],
		40:["本轮不用战技会加攻","斩击 15×2 · 首击穿盾6","斩击 18×2 · 首击穿盾8"],
		42:["本轮吞掉残戳会加攻","刃羽 19×2 · 首击穿盾6","刃羽 19×2 · 首击穿盾8"],
		104:["至少2张，首尾异色","换面 25 · 首击穿盾6","换面 26 · 首击穿盾8"],
		105:["刃牌引线","穿针 24 · 首击穿盾6","穿针 25 · 首击穿盾8"],
		106:["牌费合计3","落砂 35 · 首击穿盾6","落砂 41 · 首击穿盾8"],
		107:["至少一张，余0能","裁时 36 · 首击穿盾6","裁时 43 · 首击穿盾8"]
	}
	for level in [4,5]:
		for id in cases:
			var f=battle(id,level)
			var a=replay(f,"潮")
			var before=a.save_data()
			var order=a.view().next_intent.trim_suffix("*")
			var want=cases[id][level-3]
			var prefix="若未换幕 · " if book.is_boss(id) else ""
			check(order==prefix+want.split(" ")[0]+" · "+cases[id][0] and a.s==before,"预告内容 "+str(id))
			a.end_turn()
			check(a.view().intent==want,"首招不符 "+str([id,level,want,a.view().intent]))
			if id in [10,31,40,42]:
				var b=replay(f,"刃" if id in [10,40] else "刃潮星")
				if id==40:check(b.ability(1),"回鞘")
				check(not b.view().next_intent.contains("加攻"),"已打断仍预告加攻 "+str(id))
				b.end_turn()
				check(b.s.rage==0 and a.s.rage==1,"加攻结算 "+str(id))
	# 半血是受控的转幕样本，验证首招从第一招重新算，总轮次不回退。
	for id in [13,104,105,106,107]:
		var f=battle(id)
		f._damage(ceili(f.s.foe_hp*.5),true)
		var tip=f.view().next_intent
		var cue={13:"面具刃、星",104:"至少3张，首尾异色",105:"刃牌引线后集戳",106:"牌费合计3",107:"至少一张，余0能"}
		check(tip.begins_with("换幕后") and tip.contains(cue[id]),"换幕条件 "+str(id))
		f.end_turn()
		check(f.s.phase==2 and f.s.pturn==1 and f.s.turn==2,"换幕轮次 "+str(id))

func signatures():
	# 「重」为穿云破，种子 2 原手牌潮刃重星刃。重费和普通牌都从同一副起始牌中抽出。
	var f=battle(3)
	var a=replay(f,"潮刃")
	var b=replay(f,"刃潮")
	check(a.s.cut==4 and b.s.cut==0 and a.s.block==b.s.block,"麻痹先护身")
	f=battle(5)
	f.end_turn()
	a=replay(f,"重")
	b=replay(f,"刃潮")
	check(a.s.impacts==2 and a.view().per_hit==0 and b.view().per_hit>0,"封线两击剪断")
	a.end_turn()
	b.end_turn()
	check(a.s.hand.size()==5 and b.s.hand.size()==3,"封线是否少抽")
	f=battle(4,5,false,0,2)
	a=replay(f,"重刃")
	b=replay(f,"刃重")
	check(a.s.open==1 and a.s.foe_hp<b.s.foe_hp,"先破磨刃再追击")
	b=replay(f,"刃潮")
	a.end_turn()
	b.end_turn()
	check(a.s.rage==0 and b.s.rage==1,"磨刃永久加攻")
	f=battle(29,5,false,0,2)
	a=replay(f,"重")
	b=replay(f,"刃潮星")
	var c=replay(f,"刃")
	check(c.ability(1) and c.view().per_hit==b.view().per_hit and b.view().per_hit+6==a.view().per_hit,"战技或集戳扇回吹焰")
	f=battle(6)
	a=replay(f,"刃刃")
	b=replay(f,"刃潮")
	a.end_turn()
	b.end_turn()
	check(a.s.stamps==[0,0] and b.s.stamps.is_empty(),"星鳐抹印只留同色双戳")
	f=battle(6,5,true)
	# 隔离双敌分支，先击倒搭档，再以同样的混色残戳结束回合。
	a=replay(f,"刃潮")
	b=replay(f,"刃潮")
	a._damage(a.s.sides[0].hp,true,1)
	a.end_turn()
	b.end_turn()
	check(a.s.stamps==[0,1] and b.s.stamps.is_empty(),"先拆阵保护混色戳")
	f=battle(25)
	a=replay(f,"刃")
	b=replay(f,"刃潮")
	check(a.view().per_hit==0 and b.view().per_hit==f.view().per_hit+6,"只留一戳打断食星")
	a.end_turn()
	b.end_turn()
	check(a.s.hp==f.s.hp and b.s.hp<f.s.hp and a.s.stamps.is_empty() and b.s.stamps.is_empty(),"幼鳐须吃掉诱饵")
	f=battle(29,4,false,0,2)
	check(replay(f,"重").view().per_hit+6==replay(f,"刃潮星").view().per_hit,"险途仍用重牌灭火")
	for id in [3,5,4,29,6,25]:
		f=battle(id,4)
		if id==5:f.end_turn()
		check(Master.signature(f.s)=="" and not Master.keep_stamps(f.s),"变招影响旧档 "+str(id))

func _init():
	roster()
	contrasts()
	forecast()
	conditional_orders()
	signatures()
	print("覆海读招 60 敌、42 阵、18 次换幕、六海对照，",checks," 项核对，",failures," 项失败")
	quit(int(failures>0))
