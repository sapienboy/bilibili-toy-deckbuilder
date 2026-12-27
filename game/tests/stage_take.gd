extends "res://tests/order_motion_review.gd"
## Actor, attack and card-motion proof using real card IDs. This is a staging
## harness with chosen opponents, not evidence of difficulty or run time.
var capture=false
var tick=0
var rate=60.
var stamp=""
var seq=0
var total=0
var totals={}
var maximum=0
var measures=[]
var clips=[]
var counts={}

func run():
	var argv=OS.get_cmdline_user_args()
	if not argv or DisplayServer.get_name()=="headless":
		quit(2)
		return
	out=argv[0]
	DirAccess.make_dir_recursive_absolute(out)
	capture="--film" in argv
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.size=Vector2i(2560,1440) if "--qhd" in argv else Vector2i(1920,1080)
	root.add_child(vp)
	p=Post.new()
	vp.add_child(p)
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.size=vp.size
	p.t=2.
	await shot("pursuit",0,0,0,false,["2","0","."])
	if not "--first" in argv:
		await shot("helm",1,30,0,false,["3","."])
		await shot("ink",2,3,2,false,["0","."])
		await shot("bell",3,30,0,true,["0","2","."])
		await shot("dragon",0,16,5,false,["1","."])
		await shot("ward",1,0,0,false,["2","1","s0",".","s1"])
	measure()
	print("Stage | ",checks," checks | ",failures," failures, ",total," frames, ",maximum," peak vertices, ",totals)
	if capture:
		var list=FileAccess.open(out.path_join("cuts.json"),FileAccess.WRITE)
		list.store_string(JSON.stringify(clips,"  "))
		list.close()
	p.queue_free()
	vp.queue_free()
	await process_frame
	quit(1 if failures else 0)

func shot(label:String,hero:int,enemy:int,zone:int,party:bool,moves:Array):
	await scene(hero,enemy,zone,party)
	p.board.skip_intro(p.t)
	await frame(p.t+.65)
	await frame(p.t+.55)
	await frame(p.t+.05)
	var first=tick
	seq=0
	if capture:await hold(.32)
	for move in moves:
		var action="end"
		var slot=-1
		var label_id=move
		if move==".":
			label_id="foe"
		elif move.begins_with("s"):
			action="art"
			slot=int(move[-1])
			p.act("ability")
			await frame(p.t+.3)
		else:
			var id="%d_%02d"%[hero,int(move)]
			slot=p.fight.s.hand.find(id)
			if not check(slot>=0,"no "+id+" in "+str(p.fight.s.hand)):return
			p.act("hand",slot)
			if capture:await hold(.25)
			else:await frame(p.t+.38)
			action="play"
		var before=p.fight.save_data()
		p.act(action,slot)
		if not check(p.fight.save_data()!=before,"failed "+label+" "+move):return
		stamp=label+"_"+label_id
		var start=p.t
		var record=p.fight.save_data()
		var e=p.board._events.back()
		var time=e.foe_time if action!="end" else e.hero_impact
		if time<.04 or time>.45:time=.25
		var any=false
		for j in (60 if capture else 11):
			var delta=float(j)/rate if capture else [.02,time*.34,time*.57,time*.77,time*.91,time+.004,time+.045,time+.104,time+.17,.51,.98][j]
			var tag=stamp+"_%02d"%j if not capture and j in [1,3,4,5,6,7,8] else ""
			await expose(start+delta,tag)
			var fx=p.hd.duel
			if fx.active:
				for h in fx.hits:
					totals[h.style]=int(totals.get(h.style,0))+1
					expect_path(h)
					any=true
				maximum=maxi(maximum,fx.vertices)
		check(any,"no visible stroke for "+stamp)
		check(p.fight.save_data()==record,"frame advanced the fight")
		p.t=start+1.1
	if capture:await hold(.32)
	clips.append([label,first,tick])

func expect_path(h:Dictionary):
	check(h.target.is_finite() and h.tip.is_finite(),"invalid spatial position")
	check(h.style in ["blade","ward","wave","heal","ink","brush","charge","pulse","wind","breath","dot","counter"],"unknown attack")
	if h.hero==0 and not h.enemy_side and h.style=="blade":
		check(h.tip.distance_to(h.points[-1])<.1,"edge not anchored")
		check(h.grip.distance_to(h.tip)>3.,"weapon missing")

func hold(seconds:float):
	var t=p.t
	for i in roundi(seconds*rate):await expose(t+float(i+1)/rate,"")

func expose(at:float,tag:String):
	var begin=Time.get_ticks_usec()
	p.t=at
	p.queue_redraw()
	await RenderingServer.frame_post_draw
	measures.append(Time.get_ticks_usec()-begin)
	total+=1
	if capture:
		var image=vp.get_texture().get_image()
		check(image.save_jpg(out.path_join("%05d.jpg"%tick),.965)==OK,"failed capture")
		tick+=1
	elif tag!="":
		var image=vp.get_texture().get_image()
		check(image.save_png(out.path_join(tag+".png"))==OK,"failed "+tag)

func measure():
	if measures.is_empty():return
	measures.sort()
	print("GPU readback excluded, not live FPS. Median and p95 frame us ",measures[measures.size()/2]," ",measures[int(measures.size()*.95)])
