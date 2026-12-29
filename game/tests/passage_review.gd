extends "res://tests/interaction_review.gd"
## 同一横版桌面检查四套选人、海图、船坞、奇遇、商店和招式说明。
## 按钮通过视口实际命中。用于读图的商店、生命与命中顺序为展柜样例。
const Brief=preload("res://scripts/move_brief.gd")
var layouts=0

func _route(label:String):
	spot=label
	var saved=p.v.save_data()
	await frame(label)
	check(p.v.save_data()==saved,"绘制改变航程")
	for cmd in ["deck","pause","owned"]:check(pos(cmd).x>=0,"缺少船上入口 "+cmd)
	if label not in ["map","arrive"]:check(pos("chart").x>=0,"海图入口消失")
	check(p.words.has(p.book.hero(p.crew).name),"顶栏人物错误")
	check(p.words.has("%d / %d"%[p.v.d.hp,p.v.d.max_hp]),"顶栏生命错误")
	var panel=[]
	for hit in p.hits:
		if hit[1]=="choose" and hit[0].size.y>100:panel.append(hit[0])
	if panel.size()>1:
		for button_rect in panel:
			check(is_equal_approx(button_rect.position.x,panel[0].position.x) and button_rect.size==panel[0].size,"靠岸选择未对齐")

func _read_order(id:int):
	await setup(0,id)
	p._motion=false
	var f=p.fight
	var s=f.s
	s.hand=["0_00","0_01","0_02","0_01","0_03"]
	if id in [0,3,11,102,103]:
		s.block=50
		f.end_turn()
	f._previews.clear()
	await frame()
	var w=f.view()
	var actors=w.targets
	if actors.is_empty():
		actors=[{"name":p.book.enemy(id).name,"kind":"main","intent":w.intent,
			"trait":w.mechanic,"per_hit":w.per_hit,"hits":w.hits}]
	for j in actors.size():
		var actor=actors[j]
		var data=Brief.describe(p,w,actor,j)
		var layout=p.intel._intent_layout(p,[],data.name,data.stamp,data.body)
		check(not layout.is_empty(),"浮窗没有位置 "+data.name)
		if layout.is_empty():continue
		check(layout.fs>=20 and "".join(layout.rows)==data.body.replace("\n",""),"浮窗切字 "+data.name)
		for hit in p.hits:
			if hit[1] in ["intent","condition","power","hand"]:check(not layout.r.intersects(hit[0]),"浮窗遮挡 "+hit[1])
		var save=f.save_data()
		if actor.kind=="part":click("aim",j)
		else:click("intent",j)
		await frame()
		if actor.kind=="part":
			key(KEY_I)
			await frame()
		check(data.name in p.words and data.stamp in p.words,"招式未展开 "+data.name)
		if actor.kind!="part":check(f.save_data()==save,"查招改变战斗")
		p.intel.clear()
		move(Vector2(2,2))
		await frame()
		layouts+=1

func _cases():
	for size in [Vector2i(1920,1080),Vector2i(2560,1440)]:
		vp.size=size
		p.size=size
		await process_frame
		await process_frame
		p._motion=false
		for h in 4:
			prefix="passage%d_%d"%[size.y,h]
			p.screen="crew"
			p.modal=""
			p.difficulty=1
			p.preview_level=0
			p.crew=h
			move(Vector2(3.,400.))
			await frame("person")
			check(p.words.has(p.book.hero(h).title),"身份丢失")
			check(p.words.has(p.book.art(h).name),"合印招名丢失")
			for i in 4:check(pos("crew",i).x>0,"无法切换投递员")
			p.screen="run"
			p.v.start(h,1,1)
			await _route("arrive")
			click("choose",0)
			await _route("first")
			click("choose",0)
			await _route("map")
			p.v.d.relics=range(12)
			p.v.d.gold=1000
			p.v.d.hp=33
			p.v._camp()
			await _route("rest")
			p.v._event_page(2)
			await _route("event")
			p.v._make_shop()
			p.v._shop_page()
			await _route("shop")
			p.v._card_page(1)
			await _route("cards")
			p.v._relic_page("chest")
			await _route("chest")
			p.v._talent_page()
			await _route("talent")
			for mode in ["upgrade","erase"]:
				p.v._camp()
				p.overlay_index=-1
				p.overlay_page=0
				p.v._deck_page(mode,"camp")
				await frame()
				click("inspect",3)
				move(Vector2(2,2))
				await _route(mode)
				check(p.overlay_index==3,"未保留选牌")
		for id in [0,3,11,13,14,15,16,30,31,38,45,102,103,104,105,106,107,110,111]:await _read_order(id)
	print("招式展开 ",layouts," 次")
