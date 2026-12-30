extends "res://tests/chart_ink_review.gd"
## Marketing captures are drawn by the actual renderer. The patrol is a
## fixed training deal. No unlock, later encounter or story preview is used.
func _print_page(page_name:String):
	if out=="":return
	var path=out.path_join(page_name+".webp")
	check(vp.get_texture().get_image().save_webp(path,true,.94)==OK,"cannot print "+page_name)

func _cases():
	vp.size=Vector2i(1920,1080)
	p.size=vp.size
	p.screen="crew"
	p.modal=""
	p.crew=3
	p.difficulty=1
	p._motion=false
	await frame()
	_print_page("courier")
	p.screen="run"
	p.crew=0
	p.difficulty=1
	p._motion=false
	p.v.start(0,1,1)
	await frame()
	click("choose",0)
	await frame()
	click("choose",0)
	await frame()
	var anchor=-1
	var last=Vector2.ZERO
	var rows=p.v.d.rows
	for i in 7:
		var choices=[0,1] if i==0 else rows[i-1][anchor].next
		anchor=choices[0]
		var here=p.panels.atlas._pt(i,anchor,rows[i].size(),rows.size(),false)*p.zoom+p.offset
		if i==0:right(here,true)
		else:
			for j in range(1,19):
				var fraction=j/18.
				move(last.lerp(here,fraction)+Vector2(0,sin(fraction*PI)*(14 if i%2==0 else -10)))
		last=here
	right(last,false)
	move(Vector2(2,2))
	await frame("passage")
	_print_page("passage")
	p.v._event_page(2)
	await frame()
	_print_page("shore")
	p.v.start(1,1,6200124)
	p.crew=1
	p.v.d.map_id=0
	p.v._camp()
	p.v._deck_page("upgrade","camp")
	await frame()
	click("inspect",3)
	move(Vector2(2,2))
	await frame("helm")
	_print_page("helm")
	await setup(3,30)
	p._motion=false
	p.v.d.relics=[58]
	p.fight.start(p.v.d,30,true,8833)
	p.board.skip_intro(p.t)
	await frame()
	await frame("harbor")
	_print_page("harbor")
	var notice=p.fight.view()
	for enemy in notice.targets:
		if enemy.per_hit>0 and enemy.hits>0:
			check(p.words.has(preload("res://scripts/targeting.gd").strike_number(enemy)),"missing strike")
	await setup(0,0)
	p._motion=false
	p.fight.start(p.v.d,0,false,8833)
	p.fight.end_turn()
	p.board.skip_intro(p.t)
	await frame()
	click("intent",0)
	await frame("order")
	check(p.words.has(p.intel.strike_label(p.fight.view())),"实际敌招不符")
	_print_page("order")
	p.intel.clear()
	await setup(0,11)
	p._motion=false
	p.fight.start(p.v.d,11,false,8833)
	p.fight._damage(500,true,0)
	p.fight.s.block=20
	p.fight.end_turn()
	await frame()
	await frame("clock")
	check(p.fight.view().response.title=="护盾","second form went missing")
	_print_page("second-tide")
	click("condition",preload("res://scripts/condition_icons.gd").ANSWER)
	await frame("clock_rule")
	check(p.words.has("敌方 · 护盾"),"second-form inspection")

	if p.modal:click("back")
	p.intel.clear()
	vp.size=Vector2i(2560,1440)
	p.size=vp.size
	await setup(2,11)
	p._motion=false
	p.v.d.map_id=0
	p.v.d.keepers[0]=11
	p.v.d.relics=[48]
	p.v.d.deck=["2_00","2_01","2_02","2_03","2_04","2_05","2_06","2_07","2_12","2_15"]
	p.fight.start(p.v.d,11,false,8833)
	p.fight.s.hand=["2_01","2_03","2_02","2_07","2_00"]
	p.fight.s.stamps=[1,2]
	p.fight.s.resource=4
	p.fight.s.draw=["2_04","2_05","2_06","2_12","2_15"]
	p.fight._previews.clear()
	p.board.skip_intro(p.t)
	await frame()
	move(pos("hand",1))
	await frame("",.07)
	await frame("ink_preview")
	check(p.board._forecast.get("damage",0)==14 and p.board._forecast.get("shield",0)==4,"printed preview")
	check(p.board._ready_cards.get(1)=="合印" and p.board._ready_rows.get(1)==[1],"missing spend or seal on the cover")
	check(p.board._forecast.subject.get(2)=="拓梦","wrong copied card")
	_print_page("letter-in-hand")
	move(Vector2(2,2))
	p.v._relic_page("boss")
	await frame()
	await frame("token")
	check(p.v.info().options.size()==3,"expected three choices")
	_print_page("token")
