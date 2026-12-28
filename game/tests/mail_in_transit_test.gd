extends SceneTree
## 仅重放已有航线。每组从同一份战后 JSON 出发，经正式改牌选项到下一战。
## Godot --headless --path game --script res://tests/mail_in_transit_test.gd
const Bookmark=preload("res://tests/route_bookmark.gd")
const Review=preload("res://tests/level_review.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/fight.gd")
var checks=0
var failures=0
var location=""

func check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		push_error(location+" "+why)
	return ok

func travel(v,path:String)->bool:
	for token in path.split(" ",false):
		var arg=int(token.substr(1)) if token.length()>1 else -1
		if not check(v.act("voy_"+Review.COMMANDS[token[0]],arg),"无法选择 "+token):return false
	return true

func checkpoint(tag:String,lead:String,mail:String,stars:int,copies:int)->String:
	location=tag
	var start=Bookmark.open(tag)
	if not check(not start.is_empty(),"未能抵达寄信战"):return ""
	var v=start.voyage
	var f=start.fight
	for action in start.keys:
		if not check(Bookmark.move(f,action),"寄信战操作失效 "+action):return ""
	var report=f.view()
	if not check(report.outcome=="win" and report.sent==mail,"未按原路线投递"):return ""
	if not check(v.finish_battle(report),"战报未结算") or not travel(v,lead):return ""
	check(v.d.mail_id==mail and v.d.mail_stars==stars and v.d.deck.count(mail)==copies,"寄件或同版数量不符")
	return JSON.stringify(v.save_data())

func next_battle(raw:String,path:String,battle_seed:int,expected:String,first:String)->Dictionary:
	var v=Voyage.new()
	if not check(v.load_data(JSON.parse_string(raw)),"共同存档无法恢复"):return {}
	var envelope=[v.d.mail_id,v.d.mail_stars,v.d.mail_count]
	if not travel(v,path):return {}
	var info=v.info()
	if not check(v.d.stage=="battle" and info.battle_seed==battle_seed,"下一战种子变化 "+path):return {}
	check([v.d.mail_id,v.d.mail_stars,v.d.mail_count]==envelope,"改牌或换海提前结清了邮件")
	var before=v.save_data()
	var prediction=Fight.parcel_card(v.d.deck,v.d.mail_id,v.d.mail_stars)
	check(prediction==expected,"在途预判错误 "+path)
	check(v.save_data()==before,"预判改动了航程或牌序")
	# 再经一次存档边界，防止升级及移除后的选择只在当前内存中生效。
	var restored=Voyage.new()
	if not check(restored.load_data(JSON.parse_string(JSON.stringify(before))),"改牌后无法继续航行"):return {}
	var d=restored.d
	var f=Fight.new()
	f.start(d,info.enemy,info.elite,info.battle_seed)
	var state=f.view()
	check(state.delivered==expected and state.delivered==prediction,"实际收信与预判不同 "+path)
	check(state.hand[0]==first,"起手首牌不符 "+path)
	check(f.save_data().receipt and state.energy==4 and state.energy_capacity==4,"实卡或空回执的额外能量有误")
	check(state.draw+state.hand.size()==d.deck.size(),"收件后牌组数量改变")
	var resume=Fight.new()
	check(resume.load_data(JSON.parse_string(JSON.stringify(f.save_data()))) and resume.view()==state,"战内续读重复收件或丢失手牌")
	print(location," ",path," → ",info.title," ",state.log,"  首牌 ",first)
	return {"fight":f,"run":d}

func aling():
	# B2.5 浮铜督邮。下一站的发条井能升级，也能删掉唯一一张红衣掠影。
	var raw=checkpoint("B2.5","c2","0_45",0,1)
	if raw.is_empty():return
	var up=next_battle(raw,"n1 p1 k13 n0",662520008,"0_45+","0_45+")
	var gone=next_battle(raw,"n1 p2 k13 n0",662520008,"","0_44+")
	if up.is_empty() or gone.is_empty():return
	check(up.run.gold==152 and gone.run.gold==152 and up.run.hp==68 and gone.run.hp==63,"发条井升级回血与移除分支不符")
	check("0_45" not in gone.run.deck and "0_45+" not in gone.run.deck,"最后一张仍在")
	# 同档改走修表摊。购买朱批后，只改变重写对象，随后按同一顺序寄牌出招。
	# 破笼不再自发追斩。两条路都只触发一次自然追斩，护盾相差2。
	for variant in [["k13","0_45+",17],["k0","0_45",15]]:
		var path="n0 $1 $2 "+variant[0]+" x n0"
		var branch=next_battle(raw,path,980467594,variant[1],variant[1])
		if branch.is_empty():return
		check(branch.run.hp==68 and branch.run.gold==44,"修表摊结算不符")
		var f=branch.fight
		for action in "Cba":
			if not check(Bookmark.move(f,action),"修表摊后前三步失效"):return
		check(f.view().block==variant[2] and f.view().energy==1 and f.s.flashes==1,"升级对象没有正确影响护盾")
		for action in "aa.c":
			if not check(Bookmark.move(f,action),"报丧剑鱼收尾失效"):return
		check(f.s.foe_hp==10 and f.s.energy==2,"改版后还差两剑 "+str([f.s.foe_hp,f.s.energy]))
		if not check(Bookmark.move(f,"d"),"穿云破补足最后两剑"):return
		check(f.view().outcome=="win" and f.view().turn==2 and f.view().hp==68,"报丧剑鱼战果改变")

func jujiu():
	# G2.6 的鱼骨镖和鱼骨镖+各一张。寄出前已有的升级版不能替代已移除的普通件。
	var raw=checkpoint("G2.6","b1","3_00",1,1)
	if raw.is_empty():return
	var normal=next_battle(raw,"k8 n1 l25 n0 h2",1799043892,"3_00","3_00")
	var erased=next_battle(raw,"k1 n1 l25 n0 h2",1799043892,"","3_02")
	var kept=next_battle(raw,"k0 n1 l25 n0 h2",1799043892,"3_00","3_00")
	if normal.is_empty() or erased.is_empty() or kept.is_empty():return
	check("3_00" not in erased.run.deck and erased.run.deck.count("3_00+")==1,"删普通版后升级版应保留")
	check("3_00+" not in kept.run.deck and kept.run.deck.count("3_00")==1,"删升级版不应丢普通件")

func zhong():
	# C2.8 戏偶女王。章末盖放海，三张同版破浪锚删去一张，跨海托运后仍应实收。
	var raw=checkpoint("C2.8","c0 l47 t1","1_00",0,3)
	if raw.is_empty():return
	for variant in [["k0",2],["k4",3]]:
		var branch=next_battle(raw,variant[0]+" a1 r5 n0 f1 n1",321368654,"1_00","1_00")
		if branch.is_empty():return
		var d=branch.run
		check(d.chapter==3 and d.map_id==5 and d.deck.count("1_00")==variant[1],"换海后的破浪锚副本数不符")
		check(d.delivery.get("index")==1,"战中投递与纸船托运相互干扰")

func _initialize():
	aling()
	jujiu()
	zhong()
	print("在途寄件  ",checks," 项核对，",failures," 项失败")
	quit(int(failures>0))
