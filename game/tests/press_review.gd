extends "res://tests/chart_ink_review.gd"
## Marketing captures are drawn by the actual renderer. The patrol is a
## fixed training deal. No unlock, later encounter or story preview is used.
func _cases():
	vp.size=Vector2i(1920,1080)
	p.size=vp.size
	p.screen="run"
	p.modal=""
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
	p.v.start(1,1,6200124)
	p.crew=1
	p.v.d.map_id=0
	p.v._camp()
	p.v._deck_page("upgrade","camp")
	await frame()
	click("inspect",3)
	move(Vector2(2,2))
	await frame("helm")
	await setup(3,30)
	p._motion=false
	p.v.d.relics=[58]
	p.fight.start(p.v.d,30,true,8833)
	p.board.skip_intro(p.t)
	await frame()
	await frame("harbor")
	var notice=p.fight.view()
	for enemy in notice.targets:
		if enemy.per_hit>0 and enemy.hits>0:
			check(p.words.has(preload("res://scripts/targeting.gd").strike_number(enemy)),"missing strike")
	await setup(0,11)
	p._motion=false
	p.fight.start(p.v.d,11,false,8833)
	p.fight.s.foe_hp=68
	p.fight.s.block=20
	p.fight.end_turn()
	await frame()
	await frame("clock")
	check(p.fight.view().response.title=="合钳","second form went missing")
	click("condition",preload("res://scripts/condition_icons.gd").ANSWER)
	await frame("clock_rule")
	check(p.words.has("敌方 · 合钳"),"second-form inspection")
