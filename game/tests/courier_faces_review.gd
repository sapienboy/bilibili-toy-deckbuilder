extends "res://tests/interaction_review.gd"
## 定向看同一张牌的原版、升级版、重复副本和右侧提示。不访问玩家档。
func touch_input()->bool:return false
func _cases():
	p.cards=preload("res://tests/card_light_review.gd").Stock.new()
	for edge in [Vector2i(1920,1080),Vector2i(2560,1440)]:
		vp.size=edge
		p.size=edge
		await process_frame
		for h in 4:
			await setup(h,0)
			var f=p.fight
			var s=f.s
			prefix="choose%d_%d"%[edge.x,h]
			s.hand=[
				["0_00","0_00","0_01","0_02","0_03","0_00+"],
				["1_01","1_00","1_03","1_02","1_01","1_02+"],
				["2_03","2_02","2_00","2_06","2_53"],
				["3_00","3_01","3_03","3_03","3_02"]
			][h].duplicate()
			if h==0 or h==1:check(f.play(0),"start one play")
			if h==1:s.cargo=2
			if h==3:
				s.stamps=[0,2]
				s.draw.append("3_02")
				s.known_top="3_02"
			f._previews.clear()
			await frame()
			move(pos("hand",1))
			await frame("",.14)
			await frame("check",.24)
			var snapshot=f.save_data()
			var note=p.board._forecast
			var word=["收回","消耗","照抄","置顶"][h]
			check(word in note.get("card_note","") or word in note.get("subject",{}).values(),"wrong note "+str(note))
			if h==1:
				move(pos("hand",4))
				await frame("",.14)
				await frame("watch",.22)
				check(p.board._forecast.get("card_note","")=="卸2舱 · 抽2张","upgraded watch forecast")
			if h>=2:
				check(note.subject=={2:word} and p.cards.marks[2][0]==word and p.cards.marks[3][0]!=word,"mark the exact copy")
				check(p.cards.labels.is_empty(),"effect labels cannot replace the printed type")
				move(pos("hand",4))
				await frame("",.14)
				await frame("reverse",.22)
				if h==2:
					check(p.board._forecast.get("subject",{})=={3:"照抄"} and p.cards.marks[3]==["照抄",[1]],"rightmost page")
					check(p.cards.labels.is_empty(),"copying on the right must leave the footer alone")
			check(snapshot==f.save_data(),"hover changed battle")
			move(Vector2(20,320))
			await frame()
			s.hand.append_array(s.hand.duplicate())
			f._previews.clear()
			await frame()
			move(pos("hand",6))
			await frame("",.2)
			await frame("ten",.3)
			check(p.board.lift_index==6 and pos("hand",9).x>0,"ten-card hover")
