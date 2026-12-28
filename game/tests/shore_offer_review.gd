extends "res://tests/interaction_review.gd"
const Landing=preload("res://tests/shore_fixture.gd")

func _cases():
	for device in ["wide","tablet","phone"]:
		await display_case(device)
		for story in [2,-1]:
			await setup(2,11)
			p.v=Landing.offered(2,story)
			p.enter_stage()
			await frame("offers"+str(story))
			var old=p.v.save_data()
			for i in 2:
				var choices=p.v.event_offer(i)
				check(not choices.is_empty(),"awaiting real prizes")
				for j in choices.size():
					var item=choices[j]
					click("shore_detail",3*i+j,touch_input())
					await frame(("inspect_"+item.kind) if story==2 else "")
					if item.kind=="card":check(p.modal=="card" and p.cat_item==item.id,"wrong card")
					else:check(p.modal=="relic_detail" and p._relic_id==item.id and p.library._relic_visible(p,item.id),"wrong relic")
					key(KEY_ESCAPE)
					await frame()
					check(p.modal=="" and p.v.save_data()==old,"inspection paid or changed the outcome")
			click("choose",0,touch_input())
			await frame()
			check(p.v.d.page.kind!="event","actual choice refused")
