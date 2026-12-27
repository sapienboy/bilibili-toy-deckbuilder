extends "res://tests/order_motion_review.gd"
## 以种子 5 定位战场。原有普通蟹、浮母、三人队和断钳样本沿用同一手牌与出牌次序。
## 其余只切换敌人与站位。所有攻击（包括击破部位）经实战操作，存档只在内存。
## godot --path game --audio-driver Dummy --script res://tests/visitor_light_review.gd -- <绝对目录>
const Visitor=preload("res://scripts/visitor_light.gd")
const SAMPLES=[
	["crab",0,0,0,[],["pincer"]],
	["ink",2,3,2,[0,2],["current"]],
	["squad",3,30,0,[0,2],["reef","rim","plume"]],
	["part",0,11,0,[2,0,0],["bronze"]],
	["keeper",0,11,0,[],["pincer"]],
	["paper",1,1,0,[],["plume"]],
	["bite",3,7,5,[],["bite"]],
	["gear",1,22,3,[],["gear"]],
	["silk",0,36,2,[],["silk"]],
	["feather",3,32,1,[],["plume"]],
	["mallet",0,11,0,[2,0,0],["pincer"]],
	["ember",1,28,5,[],[""]],
	["blade",1,2,0,[],["blade"]]
]
const TIMES=[.074,.138,.181,.223,.267,.334,.388,.447,.656]
var max_vertices=0

func opening(row:Array)->bool:
	await scene(row[1],row[2],row[3],row[0]=="squad")
	spot=row[0]
	var limb=2 if spot=="part" else (1 if spot=="mallet" else 0)
	if limb:
		p.act("aim",limb)
		await frame(p.t+.1)
		if not check(p.fight.s.target==limb,"部位不可瞄准"):return false
	for id in row[4]:
		var index=p.fight.s.hand.find("%d_%02d"%[p.crew,id])
		if not check(index>=0,"缺少固定手牌"):return false
		p.act("hand",index)
		await frame(p.t+.19)
		var plays=p.fight.s.total_played
		p.act("play")
		if not check(p.fight.s.total_played==plays+1,"未打出选牌"):return false
		await frame(p.t+1.24)
	if limb:
		var group=p.fight.view().targets
		check(group[3-limb].alive and not group[limb].alive,"未正确击破所选部位")
	var hp=p.fight.s.hp
	p.act("end")
	if not check(not p.board._events.is_empty() and p.board._events.back().action=="end","缺少出招指令"):return false
	var e=p.board._events.back()
	check(e.loss==hp-p.fight.s.hp,"实际失血与出招不符")
	# 刺墨先打5，点梦给墨。灯水母先受2墨再打出14伤，砚璃64血起手。
	if spot=="ink":check(e.ink==2 and e.loss==14 and p.fight.s.foe_hp==68,"墨伤与麻痹结算不符")
	var benchmark={"crab":59,"ink":50,"squad":32,"part":57}
	if spot in benchmark:check(p.fight.s.hp==benchmark[spot],"与同档原始伤害有异")
	return true

func shape(duel,age:float):
	# Compare actual stroke vertices, ignoring the local glow. A full-width
	# tether cannot stand in for either the moving paper or a broken claw.
	if age!=.181 or spot not in ["crab","paper","keeper","part","ink"]:return
	var world=duel.lens.global_transform.affine_inverse()
	# The jellyfish also takes an independent ink tick here. Measure each
	# connected strip by its own triangle indices, not the empty space
	# between the tick at the creature and the bolt near the player.
	var longest=0.
	var end=-1
	var x0=INF
	var x1=-INF
	for i in range(0,duel._tris.size(),6):
		var start=duel._tris[i]
		if duel._channels[start].x in [1.,6.]:continue
		if end!=start:
			x0=INF
			x1=-INF
		for n in range(start,start+4):
			var v=world*duel._points[n]
			var x=duel._cx-v.x/(v.z*duel._tan)
			x0=minf(x0,x)
			x1=maxf(x1,x)
		end=start+2
		longest=maxf(longest,x1-x0)
	check(longest>0.,"缺少几何笔触")
	var cap={"crab":182.,"part":310.,"paper":240.,"keeper":300.,"ink":301.}
	check(longest<=cap[spot],"出招拖出过长光带 "+str(longest))
	print(spot," 181ms 主笔宽 ",roundi(longest))

func sample(row:Array):
	if not await opening(row):return
	var e=p.board._events.back()
	var sheet=Image.create(896,274*TIMES.size(),false,Image.FORMAT_RGB8)
	var landed={}
	for i in TIMES.size():
		var age=TIMES[i]
		var keep=age==(.447 if spot=="squad" else .223)
		await frame(e.time+age,spot if keep else "")
		var duel=p.hd.duel
		max_vertices=maxi(max_vertices,duel.vertices)
		shape(duel,age)
		for a in duel.hits:
			if not a.enemy_side:continue
			var gesture=Visitor.gesture(a)
			check(gesture==row[5][a.index],"错用招式 "+str([a.enemy,a.pattern,a.contact_kind,gesture]))
			if spot=="ember":check(a.pattern=="cinder" and a.style=="breath","逐火狐的引火不应走爪击")
			if absf(a.impact)>.035:continue
			landed[a.index]=true
			var rig=p.board._actor_pose
			var hero=rig.player
			check(a.target.is_equal_approx(hero.guard if a.guarded else hero.heart),"偏离命中点")
			if spot=="part":
				check(a.part_mask==2 and a.tip.is_equal_approx(rig.target.alt),"断钳后没有改从幸存的撞钟槌发力")
			if spot=="keeper":check(a.part_mask==0 and a.tip.is_equal_approx(rig.target.fire),"未破坏的护门钳被忽略")
			if spot=="mallet":check(a.part_mask==1 and a.tip.is_equal_approx(rig.target.fire),"断槌后不应丢失护门钳")
			if a.enemy==0:check(a.melee and a.tip.distance_to(a.target)<210.,"短钳未贴近")
			if a.enemy==1:check(not a.melee and a.tip.distance_to(a.target)>340.,"羽刃误作近战")
		if out.is_empty():continue
		var image=vp.get_texture().get_image()
		var sample_rect=Rect2i(Vector2i(p.offset+Vector2(0,102)*p.zoom),Vector2i(Vector2(1600,489)*p.zoom))
		var part=image.get_region(sample_rect)
		part.convert(Image.FORMAT_RGB8)
		part.resize(896,274,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(part,Rect2i(0,0,896,274),Vector2i(0,274*i))
	check(landed.size()==row[5].size(),"有队员未真正出招 "+str(landed))
	if not out.is_empty():
		var path=out.path_join("%d_%s_sheet.jpg"%[vp.size.y,spot])
		if check(sheet.save_jpg(path,.95)==OK,"校样写入失败"):saved+=1
	await frame(e.time+1.27)
	check(not p.hd.duel.active,"收势后仍有残影")

func run():
	var args=OS.get_cmdline_user_args()
	if args:
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.size=Vector2i(1920,1080)
	root.add_child(vp)
	p=Post.new()
	vp.add_child(p)
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.size=vp.size
	p.t=3.
	await process_frame
	for row in SAMPLES:
		await sample(row)
	if "--short" not in args:
		vp.size=Vector2i(2560,1440)
		p.size=vp.size
		await process_frame
		for row in SAMPLES.slice(0,6):await sample(row)
		await scene(0,0)
		p._motion=false
		p.act("end")
		await frame(p.t+.19)
		check(p.fight.s.hp==59 and not p.hd.duel.active and p.hd.duel.hits.is_empty(),"低动效误播或未结算")
	print("访客招式顶点峰值 ",max_vertices)
	await finish_review()
