extends "res://tests/interaction_review.gd"
## 仅校样压到管末，蓄意留一手多段剑。行动、回合交接、姿势和血条走正式界面。
const Life=preload("res://scripts/boss_life.gd")
func touch_input()->bool:return false

func _dragon_parts(rig,view:Dictionary):
	# 同一个战场依次查看两种读档。上一次的龙珠或逆鳞不能留在缓存里。
	var sample=view.duplicate(true)
	var intact=rig.skin.mesh.size()
	for bits in [1,2,3,0]:
		for slot in [1,2]:sample.targets[slot].alive=(bits&(1<<(slot-1)))==0
		rig.bind(p,sample)
		var hidden=int((bits&1)!=0)+2*int((bits&2)!=0)
		check(rig.skin.mesh.size()==intact-hidden,"wrong scale or pearl on reload "+str(bits))


func _cases():
	for res in [Vector2i(1920,1080),Vector2i(2560,1440)]:
		vp.size=res
		p.size=res
		await process_frame
		for id in [11,12,13,14,15,16,100,101,102,103,104,105,106,107,108,109,110,111]:
			prefix="fall%d_%d"%[res.x,id]
			await setup(0,id)
			var f=p.fight
			var s=f.s
			p.v.d.map_id=preload("res://scripts/boss_plates.gd").sea(id)
			s.hand=["0_03","0_02","0_01","0_20","0_00"]
			s.foe_hp=Life.reserve(s)+5
			s.foe_block=0
			s.ward=0
			f._previews.clear()
			var full=id in [11,12,14,16]
			var proof=full or (res.x==1920 and id<100)
			await frame("before" if full else "")
			var first=Life.readout(s)
			check(p.words.has("5 / %d"%first.cap),"first bar")
			p.selected=0
			p.act("play")
			var board=p.board
			var at=board.collapse.start
			check(at>0. and Life.down(s) and board.departures.lanes.is_empty(),"one knockdown")
			await frame("drop" if proof else "",maxf(.01,at+.36-p.t))
			await frame("land" if proof else "",.16)
			check(not board._actor_pose.is_empty() and board._actor_pose.target.has("resting"),"not fallen")
			if board._actor_pose.is_empty() or not board._actor_pose.target.has("resting"):continue
			await frame("rest" if proof else "",.57)
			var actor=board._actor_pose.target
			check(actor.resting==1. and absf(actor.impact_on_deck.y-actor.ground)<.2,"not grounded")
			check(p.words.has("0 / %d"%first.cap) and p.words.has("倒地"),"no fallen readout")
			check(pos("intent",0).x>0 and pos("aim",1).x<0,"no floating parts")
			check(p.words.all(func(t):return "已击倒" not in t),"death announced")
			var still=actor.body-actor.mass_center
			await frame("",.34)
			check((board._actor_pose.target.body-board._actor_pose.target.mass_center).distance_to(still)<.6,"still body moved after fall")
			p.selected=1
			p.act("play")
			await frame("",.68)
			check(board.collapse.start==at and Life.down(s),"no new fall or extra damage")
			p.act("end")
			check(s.phase==2 and s.pturn==1 and s.foe_hp==first.reserve,"second pool")
			await frame("curtain" if full else "",.17)
			check(board._curtain.prior_form(p.t) and board._actor_pose.target.get("resting",0.)==1.,"stood up early")
			await frame("",.66)
			await frame("second" if proof else "",1.66)
			var second=Life.readout(s)
			check(p.words.has("%d / %d"%[second.cap,second.cap]),"new bar not full")
			check(not board._actor_pose.target.has("resting"),"slumped after phase")
			if id<100:check(pos("aim",1).x>0,"lost parts")
			p._motion=false
			await frame()
			check(board.collapse.start<0.,"low motion clears stale fall")
			if id==16:
				var sample=f.view().duplicate(true)
				sample.phase=1
				var rig=board.collapse.rig
				rig.bind(p,sample)
				_dragon_parts(rig,sample)
