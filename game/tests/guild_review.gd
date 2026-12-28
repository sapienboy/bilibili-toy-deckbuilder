extends "res://tests/interaction_review.gd"
## Four desks at full size and at ten cards. Display-only hands do not touch profiles.
const LEAVES=[[0,13,28,45,49],[1,12,34,43,51],[2,15,35,47,49],[0,18,33,46,50]]
func _cases():
	for device in ["wide","tablet","phone"]:
		await display_case(device)
		for h in 4:
			await setup(h,0)
			var s=p.fight.s
			s.stamps=[0,1]
			s.hand=[]
			for n in LEAVES[h]:s.hand.append("%d_%02d"%[h,n])
			s.energy=4
			s.energy_capacity=4
			if h==1:s.cargo=5
			if h==2:s.resource=4
			p.fight._previews.clear()
			await frame("guild"+str(h))
			for n in [0,1,2,3,4]:s.hand.append("%d_%02d+"%[h,n])
			p.fight._previews.clear()
			await frame("",.1)
			await frame("full"+str(h),.85)
			check(pos("ability").x>0 and pos("buffs").x>0 and pos("end").x>0,"missing controls")
			if prefix=="wide":
				move(pos("hand",4))
				await frame("",.09)
				await frame("lift"+str(h),.52)
				move(Vector2(1,1))
				await frame()
			p.v._card_page(1)
			p.enter_stage()
			await frame("",.11)
			await frame("reward"+str(h),.69)
			check(pos("choose",0).x>0,"reward unavailable")
