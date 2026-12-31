extends SceneTree
## 固定同一手牌，仅调换先后或保留至下一轮。仅作结算校样，不计入航程胜率。
const Fight=preload("res://scripts/stage_fight.gd")
const Book=preload("res://scripts/book.gd")
const Post=preload("res://scripts/postmarks.gd")
const Light=preload("res://scripts/card_light.gd")
var book=Book.new()
var checked=0
var failed=0

func check(ok:bool,why:String):
	checked+=1
	if ok:return
	if failed<24:printerr("FAIL ",why)
	failed+=1

func board(h:int,cards:Array,changes:Dictionary={}):
	var hp=book.hero(h).hp
	var f=Fight.new()
	f.start({"hero":h,"chapter":1,"rules":7,"difficulty":1,"relics":[],"hp":hp,"max_hp":hp,
		"deck":book.starter(h),"wins":2},11,false,4181)
	f.s.hand=cards.duplicate()
	f.s.foe_block=0
	f.s.ward=0
	f.s.known_top=""
	f.s.merge(changes,true)
	return f

func copy(f):
	var saved=f.save_data()
	var clone=Fight.new()
	check(clone.load_data(JSON.parse_string(JSON.stringify(saved))) and clone.s==saved,"读档改变了手牌或储备")
	return clone

func cast(f,slot:int=0)->Dictionary:
	var before=f.save_data()
	var card=f.hand_card(slot)
	var w=f.outlook(slot)
	check(w==f.outlook(slot) and f.s==before and f.take_contacts().is_empty(),"悬停改变战局 "+card.id)
	check(Light.spans(card,w.active_rows,w.branches).size()==w.active_rows.size(),"高亮位置 "+card.id)
	check(f.play(slot),"打不出 "+card.id)
	check(w.loss==before.foe_hp-f.s.foe_hp and w.shield==maxi(0,f.s.block-before.block),"预览不符 "+card.id)
	return w

func catalogue():
	# 牌槽不因平衡调整更换，升级须改变用途、时机、门槛或费用。
	for h in 4:
		for i in 76:
			var id="%d_%02d"%[h,i]
			var a=book.card(id)
			var b=book.card(id+"+")
			check(a.art==i and b.art==i and b.name==a.name+"+" and a.rank==b.rank and a.suit==b.suit,id+" 卡位")
			var shape=func(c):return c.fx.map(func(op):return [op[0],op[2]])
			check(b.cost<=a.cost and (b.cost<a.cost or shape.call(a)!=shape.call(b)),id+" 只改数字")
			for face in [a,b]:
				check(face.fx.filter(func(op):return op[0]!="ex").size() in [1,2] and face.text.length()<=42,face.id+" 字段")

func courier():
	for plus in ["","+"]:
		for wings in [0,1]:
			var field=board(0,["0_03"+plus],{"feather":wings})
			var w=cast(field)
			check((1 in w.active_rows)==(wings>0) and field.s.feather==0 and field.s.flashes==wings,"花羽追斩 "+plus)
			var reel=board(0,["0_00","0_06+","0_03"+plus],{"feather":wings})
			cast(reel)
			cast(reel)
			check(reel.s.hand==["0_03"+plus,"0_00"],"收回本轮打过的剑")
			var again=copy(reel)
			var report=cast(again)
			check(again.s.flashes==int(plus!="" or wings>0),"收剑免羽 "+plus)
			check(again.s.feather==(wings if plus else 0),"免羽仍扣羽 "+plus)
			if plus:check("不花羽" in report.benefit and 1 in report.active_rows,"收剑优惠提示")
	var paid=board(0,["0_65","0_03+"],{"feather":1})
	cast(paid)
	cast(paid)
	check("brush_cloak" in paid.s.boon_marks,"实际花羽应触发拂衣诀")
	var free=board(0,["0_65+","0_00","0_06+","0_03+"],{"feather":1})
	cast(free)
	cast(free)
	cast(free)
	cast(free)
	check(free.s.feather==1 and "brush_cloak" not in free.s.boon_marks,"免羽没有付费收益")
	for plus in ["","+"]:
		var chain=board(0,["0_00","0_09+","0_23"+plus])
		cast(chain)
		cast(chain)
		check((0 in cast(chain).active_rows)==(plus!=""),"骤雨中间能否插潮")

func shipwright():
	for stock in [0,1,2,3,4,5,6,10,24]:
		for plus in ["","+"]:
			var f=board(1,["1_20"+plus],{"cargo":stock})
			var paid=stock>=4
			var w=cast(f)
			var kept=stock-4 if paid else stock+(2 if plus else 0)
			check(f.s.cargo==kept and f.s.block==(8 if plus else 7)+(8 if paid else 0),"修船锤 "+str(stock)+plus)
			if plus:check(("消耗4舱" if paid else "装入2舱") in w.benefit,"锤子只提示当前分支")
			check(f.s.resource==2,"分两次得盾只给一次棘")
	for stock in [3,4]:
		var f=board(1,["1_65","1_20+"],{"cargo":stock})
		cast(f)
		cast(f)
		check(("hook_vine" in f.s.boon_marks)==(stock==4),"倒钩藤只能认实付")
		var stamp=board(1,["1_20+"],{"cargo":stock,"postmark":[1,1]})
		cast(stamp)
		check(stamp.s.block==(16 if stock==4 else 8)+Post.value([1,1]) and not stamp.s.has("postmark"),"潮戳只加一次盾")
	for plus in ["","+"]:
		var guard=board(1,["1_20"+plus,"1_18"],{"cargo":6})
		var iron=copy(guard)
		var hp=guard.s.foe_hp
		cast(guard)
		cast(guard)
		cast(iron,1)
		cast(iron)
		check(hp-guard.s.foe_hp==11 and guard.s.block==(16 if plus else 15),"先修船，把舱留给盾")
		check(hp-iron.s.foe_hp==23 and iron.s.block==(8 if plus else 7),"先发铁球，把舱留给连击")
		check(guard.s.cargo==2 and iron.s.cargo==(2 if plus else 0),"铁球后的舱位")
		check(guard.end_turn() and iron.end_turn() and guard.s.hp>iron.s.hp,"牌序应改变实际战损")
		var fork=board(1,["1_09"+plus],{"foe_block":25,"relics":[41]})
		cast(fork)
		check(fork.s.foe_block==25 and fork.s.foe_max-fork.s.foe_hp==(14 if plus else 12),"破空叉须穿盾")
		check(fork.s.open==int(plus!=""),"双段穿盾仍算连击")
		var shelter=board(1,["1_40"+plus,"1_20+"],{"cargo":4})
		var repair=copy(shelter)
		cast(shelter)
		cast(shelter)
		cast(repair,1)
		cast(repair)
		check(shelter.s.block==repair.s.block and shelter.s.cargo==repair.s.cargo,"海皇宫只查舱，不抢修船锤的舱")
		check(shelter.s.hold==2 and repair.s.hold==0,"先观察舱位，再消耗")
		var rail=board(1,["1_07"+plus])
		cast(rail)
		check(rail.s.hold==1,"船舷垒空舱也能留盾")

func dreamer():
	for plus in ["","+"]:
		var held=board(2,["2_04"+plus,"2_02"])
		var quick=copy(held)
		var next_loss=7 if plus else 6
		check(cast(held,1).loss==next_loss,"留下一页可供照抄")
		var hp=held.s.foe_hp
		# 点梦是首张星牌。敌人行动前那次墨潮不算进下轮问卜。
		var ink=held.s.resource
		check(held.end_turn() and hp-held.s.foe_hp==next_loss+ink,"问卜留到下轮 "+plus)
		cast(quick)
		check(quick.s.hand.size()==3 and quick.s.delay==0 and quick.s.read_pages==1,"问卜打出后只抽牌")
		var page=board(2,["2_25"+plus,"2_04+"])
		cast(page)
		check(page.s.future==int(plus!=""),"夜蝶只检查其余留手牌")
	var echo=board(2,["2_55+","2_42+","2_04+","2_42+"],{"sealed":3})
	var hit=cast(echo)
	check(hit.loss==14 and hit.subject=={2:"照抄"},"右页跳过同名锁牌，连续照抄两次")
	var dark=board(2,["2_52+"],{"draw":["2_04+","2_10","2_12"]})
	var w=dark.outlook(0)
	dark.s.draw.reverse()
	dark._previews.clear()
	check(w==dark.outlook(0),"定向抽留手页泄漏牌序")
	cast(dark)
	check(dark.s.hand==["2_04+"] and dark.s.returning==["2_52+"],"水井回音读刚抽到的牌")
	var saved=copy(dark)
	check(saved.end_turn() and saved.s.hand.count("2_52+")==1,"只收回一份水井回音")

func cat():
	for plus in ["","+"]:
		var map=board(3,["3_35"+plus,"3_01","3_02"],{"draw":["3_01","3_04","3_00"]})
		cast(map)
		check(map.s.hand.size()==4 and map.s.block==(7 if plus else 0),"猫步地图先数手牌还是先补牌")
		var ring=board(3,["3_26"+plus,"3_26"+plus])
		cast(ring)
		check(ring.s.chips==1 and ring.s.chimes==0,"招财鱼空筹不响")
		cast(ring)
		check(ring.s.chips==0 and ring.s.chimes==1,"凑齐两筹只响一次")
	for id in ["3_16+","3_40+","3_46+"]:
		var hidden=board(3,[id],{"draw":["3_01","3_00","3_02"]})
		var prediction=hidden.outlook(0)
		hidden.s.draw.reverse()
		hidden._previews.clear()
		check(prediction==hidden.outlook(0) and 1 not in prediction.active_rows,"暗牌不能满足明牌条件 "+id)
		for face in ["3_00","3_02"]:
			var shown=board(3,[id],{"draw":["3_00","3_02",face],"known_top":face})
			check(1 in cast(shown).active_rows,"已亮牌按出手前算 "+id)

func _init():
	catalogue()
	courier()
	shipwright()
	dreamer()
	cat()
	print("Card trade-offs | ",checked," checks, ",failed," failures")
	quit(int(failed>0))
