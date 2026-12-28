extends "res://tests/interaction_review.gd"
## Dense HUD fixtures only. Legality and durations are tested by playing the
## actual encounters in tide_rules_test and encounter_marks_test.
const Badges=preload("res://scripts/condition_icons.gd")
const Aim=preload("res://scripts/targeting.gd")

func _check_numbers():
	for node in p.board._aim.slots:
		if not node.live or not node.intent_rect.has_area():continue
		var unit=node.record
		var value=Aim.strike_number(unit)
		var numbers=p.texts.filter(func(it):return node.intent_rect.has_point(it[1].get_center()) and it[0]==value and it[2]>=14)
		if unit.hits>0 and unit.per_hit>0:
			check(numbers.size()==1 and value==str(unit.per_hit)+("×%d"%unit.hits if unit.hits>1 else ""),"unreadable attack "+str([node.i,value,numbers]))
		else:check(value.is_empty(),"interruption left stale damage")

func _cases():
	for size in [Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(844,390)]:
		vp.size=size
		p.size=size
		prefix=str(size.y)
		for enemy in [0,30,11,14,16,107]:
			var h=[0,30,11,14,16,107].find(enemy)%4
			await setup(h,enemy)
			p._motion=false
			var s=p.fight.s
			s.hand=["%d_00"%h,"%d_01"%h,"%d_02"%h,"%d_03"%h,"wet"]
			s.weak=2
			s.open=1
			s.rage=3
			s.fragile=1
			s.weakened=1
			s.sealed=3
			s.singed=["%d_00"%h]
			s.postmark=[3,1]
			s.last_attack={"actions":[{"drain":1,"bind":2}]}
			p.fight._previews.clear()
			await frame("pressure_"+str(enemy))
			_check_numbers()
			var before=p.fight.save_data()
			var badges=Badges.collect(p.fight.view(),p.book)
			check(badges.size()>=10,"missing badge under pressure")
			for badge in badges:
				check(pos("condition",badge.id).x>0,"badge is untappable "+str(badge.id))
			key(KEY_B)
			await frame()
			check(p.intel.pinned=="condition" and p.words.any(func(x):return x.ends_with("易伤")),"keyboard did not inspect status")
			key(KEY_ESCAPE)
			await frame()
			click("condition",Badges.OPEN)
			await frame("notice_"+str(enemy) if enemy==11 else "")
			check(p.words.has("敌方 · 破绽") and p.words.has("余1轮"),"wrong subject or duration")
			click("postmark")
			await frame("postmark" if enemy==30 else "")
			check(p.words.has("三色截击"),"missing stamp inspection")
			key(KEY_ESCAPE)
			await frame()
			move(pos("condition",Badges.WEAK))
			await frame()
			await frame()
			check(p.words.has("敌方 · 虚弱"),"hover did not identify weakened attacker")
			check(before==p.fight.s,"status inspection changed combat")
			s.erase("fragile")
			s.erase("weakened")
			s.erase("sealed")
			s.erase("postmark")
			s.hand.erase("wet")
			s.open=0
			s.weak=0
			s.rage=0
			s.last_attack={}
			s.erase("singed")
			p.fight._previews.clear()
			move(Vector2.ONE)
			await frame("clean_"+str(enemy) if enemy in [0,30,16] else "")
			_check_numbers()
			check(pos("condition",Badges.WEAK).x<0,"expired status still clickable")
