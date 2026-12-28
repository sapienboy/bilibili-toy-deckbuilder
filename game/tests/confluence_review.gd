extends "res://tests/interaction_review.gd"
## Presentation fixture only. The third card goes through the same action and hit receipts as live play.
func _cases():
	for device in ["wide","phone","tablet"]:
		await display_case(device)
		for h in 4:
			await setup(h,0)
			var f=p.fight
			var s=f.s
			var id=["0_02","1_02","2_00","3_01"][h]
			s.hand=["%d_00"%h,"%d_01"%h,id,"%d_06"%h,"%d_05"%h]
			var suit=p.book.card(id).suit
			s.stamps=[(suit+1)%3,(suit+2)%3]
			if h==1:s.cargo=5
			if h==3:
				s.draw.append("3_08")
				s.known_top="3_08"
			f._previews.clear()
			await frame("desk"+str(h) if prefix=="wide" else "")
			var before=f.save_data().duplicate(true)
			key(KEY_Q)
			await frame("info"+str(h) if prefix=="wide" else "",.19)
			check(p.modal=="ability" and f.save_data()==before,"Q spends a resource or does not explain")
			if p.modal!="":p.close_overlay()
			await frame("",.1)
			p.selected=2
			await frame("ready"+str(h) if prefix=="wide" else "",.1)
			p._play("play")
			check(s.art_count==1 and not p.board._events.is_empty(),"did not play")
			if p.board._events.is_empty():continue
			var event=p.board._events.back()
			check(event.has("seal_cue") and event.seal_cue.colors.size()==3,"no receipt")
			for t in [.183,.33,.45,.578,.662,.936,1.21]:
				await frame("seal%d_%03d"%[h,roundi(1000.*t)] if prefix=="wide" or t==.45 else "",t-(p.t-event.time))
			check(f.s.stamps.is_empty(),"paint changed stamps")
