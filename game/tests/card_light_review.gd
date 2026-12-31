extends "res://tests/clarity_review.gd"
## The capture uses the real card renderer, pointer events, and both typefaces.
## The hands, enemy armour and colours below are staged. No profile is written.
class Stock extends "res://scripts/cards_view.gd":
	var marks={}
	var lit={}
	var labels=[]
	var printed={}
	func _imprint(p,r:Rect2,hero:int,kind:String,unit:float):
		var first=p.texts.size()
		super._imprint(p,r,hero,kind,unit)
		var row=[]
		for i in range(first,p.texts.size()):row.append(p.texts[i][0])
		if row!=[kind]:labels.append(row)
	func paint_hand(p,id:String,r:Rect2,index:int,selected:bool=false,dimmed:bool=false,hovered:bool=false,flag:String="",active:Array=[],branches:Dictionary={}):
		marks[index]=[flag,active.duplicate()]
		var face=p.book.card(id)
		lit[index]=Light.spans(face,active,branches).map(func(span):return face.text.substr(span.x,span.y-span.x))
		var first=p.texts.size()
		super.paint_hand(p,id,r,index,selected,dimmed,hovered,flag,active,branches)
		var lines=[]
		for j in range(first,p.texts.size()):lines.append([p.texts[j][0],p.texts[j][2]])
		printed[index]=lines

func intro(h:int,foe:int,ids:Array):
	await super.intro(h,foe,ids)
	p._motion=prefix=="1080"

func settle(name:String=""):
	p.fight._previews.clear()
	p.cards.marks.clear()
	await frame(name,.19)
	check(p.cards.labels.is_empty(),"extra printed footer "+str(p.cards.labels))

func demo_ink():
	await intro(2,11,["2_00","2_03","2_02","2_07","2_04"])
	var s=p.fight.s
	s.resource=0
	await settle()
	var lines=p.cards.printed[1].duplicate(true)
	check(p.cards.marks[1]==["",[]],"cannot spend zero ink")
	s.resource=3
	await settle("ink")
	check(p.cards.marks[1]==["触发",[1]] and p.cards.marks[2]==["触发",[0]],"wrong ink clauses")
	check(p.cards.printed[1]==lines,"printing moved when a condition changed")
	move(pos("hand",1))
	await frame("",.04)
	await frame("hover",.23)
	check(p.board._forecast.benefit.contains("消耗2墨"),"odd ink spend not shown on hover")
	s.stamps=[1,2]
	p.fight._previews.clear()
	await frame("echo")
	check(p.cards.marks[0]==["拓梦",[1]],"recipient should show its held clause")
	s.stamps=[]
	var end=p.board._end_zone(p).get_center()*p.zoom+p.offset
	move(end)
	await frame("",.08)
	await settle("held")
	check(p.cards.marks[4]==["留手",[1]] and p.cards.marks[2]==["留手",[1]],"leave and play share different lines")
	check(p.cards.marks[1]==["",[]],"consuming ink is not a held effect")
	s.energy=0
	s.sealed=2
	await settle()
	check(p.cards.marks[4]==["留手",[1]] and p.cards.marks[2]==["",[]],"closed copy or zero energy")
	move(Vector2.ONE)
	await settle()

func alternate_lines():
	await intro(1,0,["1_20+","1_02+","1_21+","1_11+","1_18"])
	var s=p.fight.s
	s.cargo=2
	await settle("cargo")
	check(p.cards.lit[0]==["不足4舱时，装入2舱"],"stale repair preview")
	check(p.cards.lit[1][0]=="至少有2舱时，再抽1张牌","do not mark a guaranteed draw")
	check(p.cards.lit[2]==["暂存最贵付费牌，每费装3舱"],"wrong payable cargo branch")
	var lines=p.cards.printed[0].duplicate(true)
	s.cargo=6
	await settle("repair")
	check(p.cards.printed[0]==lines and p.cards.lit[0]==["至少有4舱时，消耗4舱再获得8点护盾"],"repair text moved or lit both branches")

func change_targets():
	await intro(1,11,["1_24","1_01","1_09","1_18","1_04"])
	var s=p.fight.s
	s.cargo=4
	s.foe_block=0
	s.ward=0
	s.sides[0].block=4
	s.sides[1].block=0
	await settle("deckhand")
	var base=p.fight.save_data()
	check(p.cards.marks[0][0]=="" and p.cards.marks[2][1]==[1] and p.cards.marks[3][0]=="","armour or cargo mismatch")
	var start=pos("hand",0)
	move(start)
	await frame("",.16)
	button(start,true)
	for slot in [1,2,1]:
		move(p.board._aim.slots[slot].hits[0].get_center()*p.zoom+p.offset)
		await frame("",.08)
		await frame("drag" if slot==1 else "",.12)
		check(p.cards.marks[0][1]==([0] if slot==1 else []),"drag must follow target armour "+str(slot))
		check(p.lifting and p.board._forecast.get("target",-1)==slot,"drag focus mismatch "+str([slot,p.lifting,p.pointer_id,p.board._forecast]))
	button(start,false)
	move(Vector2.ONE)
	await frame("",.5)
	check(p.fight.save_data()==base and not p.lifting,"drag cancellation")

func show_seal():
	await intro(0,0,["0_04","0_01","0_03","0_02","0_09"])
	var s=p.fight.s
	s.feather=1
	s.stamps=[0,1]
	await settle("colours")
	check(p.cards.marks[3][0]=="合印" and p.cards.marks[2]==["触发",[1]],"gold and jade")
	var before=p.fight.save_data()
	key(KEY_Q)
	await frame()
	key(KEY_ESCAPE)
	await frame()
	check(before==p.fight.save_data(),"reading Q spent an effect")

func fan(device:String):
	await intro(3,0,["3_08","3_03","3_03","3_01","3_04","3_16","3_38","3_07","3_19","3_24"])
	var s=p.fight.s
	s.energy=1
	s.chips=3
	s.gratis=[1]
	s.sealed=2
	s.known_top=""
	await settle("ten")
	check(p.cards.marks.size()==10,"missing paper in full hand")
	check(p.cards.marks[1]==["触发",[1]] and p.cards.marks[2][0]=="","free and sealed duplicates in "+device)
	var state=p.fight.save_data()
	var touch=device in ["phone","tablet"]
	var point=pos("hand",1)
	if touch:button(point,true,true)
	else:move(point)
	await frame("",.06)
	await frame("inspect",.49)
	check(p.cards.marks[1]==["触发",[1]],"raised paper lost its light")
	if touch:
		check(p._reading_card,"touch loupe absent")
		button(point,false,true)
	move(Vector2.ONE)
	await frame("",.23)
	check(state==p.fight.save_data(),"inspection changed hand")

func _cases():
	p.cards=Stock.new()
	for extent in [Vector2i(1920,1080),Vector2i(2560,1440)]:
		prefix=str(extent.y)
		vp.size=extent
		p.size=vp.size
		p.set_typeface(extent.y==1440)
		p._motion=extent.y==1080
		await process_frame
		await demo_ink()
		await alternate_lines()
		await change_targets()
		await show_seal()
		await fan(prefix)
	for device in ["tablet","phone"]:
		await display_case(device)
		await fan(device)
	check(p.cards.labels.is_empty(),"marked card changed its footer")
