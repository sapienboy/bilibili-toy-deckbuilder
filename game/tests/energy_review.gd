extends "res://tests/intercept_review.gd"
## Replays real hands and reads both the dial text and its rendered arc pixels.
## The energy values are observations from the route, never edited fixtures.
const EXPECTED={
	0:[4,4],3:[3,4],4:[7,7],5:[5,7],8:[4,7],9:[5,7],17:[0,7],18:[3,3]
}

func _cases():
	for dim in [Vector2i(1600,900),Vector2i(900,1600),Vector2i(390,844)]:
		prefix="wide" if dim.x==1600 else ("tall" if dim.x==900 else "phone")
		vp.size=dim
		p.size=dim
		await process_frame
		await process_frame
		await _dragon(dim.y>dim.x)
		for item in [["A1.6",0,4,4],["C2.8",19,2,2],["C2.8",22,0,2],["E3.7",17,5,5],["H3.8",6,9,9]]:
			await load_scene(item[0],item[1])
			await _read_meter(item[0]+"_"+str(item[1]),item[2],item[3])

func _dragon(touch:bool):
	await load_scene("K3.8",0)
	p.board.skip_intro(p.t)
	await frame()
	var s=p.fight.view()
	check(s.hp==63 and s.foe_hp==372 and s.hero==3 and s.enemy==16 and s.turn==1,"the reported encounter")
	check(s.hand==["3_02","3_49","3_70+","3_50+","3_71"],"the reported hand")
	await _read_meter("opening",4,4)
	# The first card costs one. Selecting it previews only one point,
	# cancelling restores the dial. Clicking again really spends one.
	var saved=p.fight.save_data()
	click("hand",0,touch)
	await _read_meter("one_cost",4,4,1)
	check(p.fight.save_data()==saved,"select must not spend")
	key(KEY_ESCAPE)
	await frame()
	check(p.selected==-1 and p.fight.save_data()==saved,"cancel must not spend")
	click("hand",0,touch)
	await frame()
	click("play",-1,touch)
	await frame()
	await _read_meter("spent_one",3,4)
	for n in EXPECTED:
		if n==0:continue
		await load_scene("K3.8",n)
		var state=EXPECTED[n]
		if n in [4,5,9,17,18]:
			var copy=Bookmark.Fight.new()
			check(copy.load_data(JSON.parse_string(JSON.stringify(p.fight.save_data()))),"restore snapshot")
			check(copy.view()==p.fight.view(),"same capacity after resume")
			p.fight=copy
		await _read_meter("k%02d"%n,state[0],state[1])
		if n==4:
			click("hand",1,touch)
			await _read_meter("two_cost",7,7,2)

func _read_meter(label:String,balance:int,capacity:int,reserved:int=0):
	await frame(label)
	var w=p.fight.view()
	check(w.energy==balance and w.energy_capacity==capacity,label+" balance or peak")
	var radius=37. if p.portrait else 45.
	var center=Vector2.ZERO
	for word in p.texts:
		var rect:Rect2=word[1]
		if word[0]==str(balance) and rect.position.x<150. and is_equal_approx(rect.size.y,radius*2.):
			center=rect.get_center()
			break
	check(center!=Vector2.ZERO,label+" wrong dial number")
	if center==Vector2.ZERO:return
	var im=vp.get_texture().get_image()
	# Sample the center of each expected segment, independently of energy_segments.
	# Skip color-exact checks on the subpixel mobile gaps, not their filled centers.
	for i in capacity:
		var theta=-PI*.5+TAU*i/capacity
		var lit=i<balance
		var preview=lit and i>=balance-reserved
		var color=_sample(im,center,radius,theta+PI/capacity)
		var teal=color.g>color.r+.14 and color.g>.56 and color.b>.46
		var amber=color.r>.74 and color.r>color.b+.09
		# The slate rim is brighter than the core, particularly after
		# touch-screen downsampling. Both are blue, never jade or gold.
		var empty=color.b>color.g and color.g>color.r and color.b<.78
		check(amber if preview else (teal if lit else empty),"%s segment %d wrong fill %s"%[label,i,color])
		if prefix!="phone":
			var gap=_sample(im,center,radius,theta)
			check(gap.g<.30,"%s slot %d has no separator %s"%[label,i,gap])

func _sample(im:Image,center:Vector2,radius:float,theta:float)->Color:
	var pt=(center+Vector2.from_angle(theta)*radius*.63)*p.zoom+p.offset
	return im.get_pixelv(Vector2i(pt.floor()))
