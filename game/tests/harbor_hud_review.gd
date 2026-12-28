extends "res://tests/interaction_review.gd"
## 展示用血量和站点。只改变试场，验证读数、点击范围和信息层次。
func _cases():
	for edge in [Vector2i(1920,1080),Vector2i(2560,1440)]:
		vp.size=edge
		p.size=edge
		prefix="desk"+str(edge.x)
		await process_frame
		for h in 4:
			var enemy=[11,30,14,0][h]
			await setup(h,enemy)
			var s=p.fight.s
			p._motion=false
			p.v.d.relics=[0,1,2,5,8,9]
			p.v.d.contract=preload("res://scripts/tide_archive.gd").QUESTS[h].duplicate()
			s.hand=[]
			for n in [0,1,2,3,4]:s.hand.append("%d_%02d"%[h,n])
			s.hp=[34,2,39,56][h]
			s.foe_hp=ceili(s.foe_max*[.36,.50,.64,.05][h])
			s.block=[0,18,9,2][h]
			s.foe_block=[0,4,3,24][h]
			s.stamps=[[],[2],[0,1],[1,1]][h].duplicate()
			p.fight._previews.clear()
			await frame()
			await frame("pressure"+str(h))
			check(pos("chart").x>0 and pos("pause").x>0 and pos("help").x>0,"missing top button")
			check(p.words.has("%d / %d"%[s.hp,s.max_hp]),"player hp")
			check(pos("postmark").x>0 and pos("intent",0).x>0,"intent or seal not accessible")
			var initial=p.fight.save_data().duplicate(true)
			move(pos("intent",0))
			await frame("",.08)
			await frame("inspection"+str(h),.34)
			move(Vector2(1.,1.))
			await frame()
			click("ability")
			await frame()
			check(p.modal=="ability" and p.fight.save_data()==initial,"inspecting a seal used it")
			key(KEY_ESCAPE)
			await frame()
