extends "res://tests/order_motion_review.gd"
## Live 1080p card cues. Only the first hand slot and the named setup
## resources are test fixtures. Never call a stroke or fake a damage event.
## -- "output folder" [--raw] [--compare] [0_08 1_08+ ...]
const CARDS=[
	"0_08","0_08+","0_50","0_49","0_40","0_63","0_51","0_61",
	"1_08","1_08+","1_49","1_63","1_51","1_18","1_00","1_50","1_61",
	"2_08","2_08+","2_50","2_63","2_48","2_51","2_49","2_61",
	"3_08","3_08+","3_49","3_61","3_40","3_50","3_51","3_63"]
const PRESET={
	"0_50":{"resource":2,"feather":1},
	"0_63":{"feather":2},"1_18":{"cargo":8},
	"1_49":{"cargo":5},"1_63":{"resource":4},
	"2_50":{"dream":12,"dream_age":1},"2_48":{"dream":12,"dream_age":2},
	"2_63":{"ash":5},"2_51":{"ash":4,"hp":50},
	"3_49":{"chips":2},"3_61":{"chips":2}}
const TILE=Vector2i(720,256)
const Flow=preload("res://scripts/courier_flow.gd")
var peak=0
var raw=false
var proofs=0
var legends={}
var profiles={}

func _strike(id:String,fixture:Dictionary,save:bool):
	var card=p.book.card(id)
	if card.rank==4:legends[id.trim_suffix("+")]=true
	await scene(card.hero,11)
	spot=id
	p.fight.s.hand[0]=id
	p.fight.s.merge(fixture,true)
	p.fight._previews.clear()
	await frame(p.t+.4)
	p.act("hand",0)
	await frame(p.t+.23)
	var before=p.fight.save_data()
	p.act("play")
	if not check(not p.board._events.is_empty() and p.fight.s.played==before.played+1,"未能打出"):return
	var event=p.board._events.back()
	if not check(event.played==id,"原牌和升级身份混淆"):return
	var beat=event.foe_time
	var count=event.strikes if event.attack else 1
	var last=beat+Score.FOLLOW*(count-1)
	var times=[beat*.46,beat*.81,beat+.008,last+.056,last+.16,last+.29]
	var sheet:Image
	var seen={}
	var series=[]
	var draws=0
	for i in times.size():
		var at=event.time+times[i]
		await frame(at)
		var plane=p.hd.duel
		var lines=plane.hits.filter(func(a):return not a.enemy_side and a.card_id==id)
		if i in [1,2]:check(not lines.is_empty() and plane.active,"缺少出手或落点")
		if event.attack and i==1:
			check(lines.any(func(a):return a.style==["blade","wave","ink","brush"][card.hero]),"兵器错位")
		for line in lines:
			if line.style in ["blade","wave","ink","brush"]:
				check(event.attack and line.tip.distance_to(p.board._actor_pose.player.tip)<.1,"出手与手中兵器脱离")
				check(line.index==event.target_idx,"击中错误目标")
				var wave=Flow.stroke(plane,line)
				check(wave.end.is_finite() and wave.tip.is_finite(),"光轨失去前沿")
				if i==2 and line.hit==0:
					check(wave.tip.distance_to(line.tip)>line.tip.distance_to(line.target)*.27,"收手时武器仍牵着整条光")
					check(wave.end.distance_to(line.target)<18.,"首击未抵达实际目标")
				seen[line.hit]=true
			check(line.chain==event.chain,"连招标记错误")
			check(line.follows==p.fight.s.flashes-before.flashes and line.rings==p.fight.s.chimes-before.chimes,"追斩或响铃与结算不同")
			check(line.seed_change==p.fight.s.dream-before.dream and line.deposit==p.fight.s.cargo-before.cargo,"梦和舱变化不符")
		if plane.active:
			draws+=1
			peak=maxi(plane.vertices,peak)
			check(plane._tris.size()%3==0 and plane._points.size()==plane._coords.size(),"网格残缺")
			for j in range(0,plane.vertices,7):
				if not plane._points[j].is_finite():check(false,"无效顶点")
		series.append(plane.vertices)
		if out=="" or not save:continue
		var image=vp.get_texture().get_image()
		check(image.get_size()==Vector2i(1920,1080),"渲染尺寸变化")
		if raw and check(image.save_png(out.path_join("%s_%d.png"%[id,i]))==OK,"实图写入失败"):saved+=1
		var tile=image.get_region(Rect2i(96,143,1728,614))
		tile.resize(TILE.x,TILE.y,Image.INTERPOLATE_LANCZOS)
		if sheet==null:sheet=Image.create(TILE.x*2,TILE.y*3,false,tile.get_format())
		sheet.blit_rect(tile,Rect2i(Vector2i.ZERO,TILE),Vector2i(i%2,floori(i/2.))*TILE)
	if sheet!=null and check(sheet.save_png(out.path_join(id+".png"))==OK,"连帧写入失败"):saved+=1
	check(draws>=3,"出手缺帧")
	if event.attack:check(seen.has(0) and seen.has(count-1),"缺失首击或末击")
	if profiles.has(id):check(profiles[id]!=series,"同一张牌触发前后未分开")
	elif id.ends_with("+"):check(profiles.get(id.trim_suffix("+"),[])!=series,"升级与原版同一套轨迹")
	profiles[id]=series
	await frame(event.time+1.32)
	check(not p.hd.duel.active,"回位后仍有残影")
	proofs+=1
	print(id,"  ",card.name,"  ",series)

func _quiet(hero:int):
	await scene(hero,11)
	p._motion=false
	var id="%d_08"%hero
	p.fight.s.hand[0]=id
	p.fight._previews.clear()
	p.act("hand",0)
	await frame(p.t+.24)
	p.act("play")
	await frame(p.t+.125)
	check(p.fight.s.played==1 and not p.hd.duel.active and p.hd.duel.vertices==0,"低动效仍有光轨 "+id)
	await frame(p.t+.7)
	p._motion=true

func _compare(name:String,ids:Array,early:bool=false):
	# Left column is the preserved run, right the latest. These are
	# corresponding unmodified tiles from each combat recording.
	var sheet:Image
	for i in ids.size():
		var id=ids[i]
		var clip=Rect2i(Vector2i(TILE.x,0) if early or id=="3_40" else Vector2i(0,TILE.y),TILE)
		for column in 2:
			var path=out.get_base_dir().path_join("before") if column==0 else out
			var img=Image.load_from_file(path.path_join(id+".png"))
			if not check(img!=null and img.get_size()==TILE*Vector2i(2,3),"缺少同帧对照 "+id):return
			if sheet==null:sheet=Image.create(TILE.x*2,TILE.y*ids.size(),false,img.get_format())
			sheet.blit_rect(img,clip,Vector2i(column,i)*TILE)
	if check(sheet.save_png(out.path_join(name+".png"))==OK,"写入同帧对照"):saved+=1

func run():
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var args=OS.get_cmdline_user_args()
	if args:
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	raw="--raw" in args
	var chosen=CARDS.filter(func(id):return id in args)
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.size=Vector2i(1920,1080)
	root.add_child(vp)
	p=Post.new()
	vp.add_child(p)
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.size=vp.size
	p.t=2.
	for id in CARDS if chosen.is_empty() else chosen:
		await _strike(id,PRESET.get(id,{}),true)
	if "--compare" in args:
		_compare("strikes",["0_50","1_49","2_50","3_49"])
		_compare("cues",["0_49","1_08+","2_08+","3_40"])
		_compare("release",["0_50","1_49","2_50","3_49"],true)
	if chosen.is_empty():
		check(legends.size()==20,"未覆盖二十张传说")
		# Same face with and without the prerequisite.
		for id in ["0_08","1_18","2_48","3_61"]:
			await _strike(id,{"resource":3,"stamps":[1,2]} if id=="0_08" else {},false)
		for hero in 4:await _quiet(hero)
	print("Courier light: ",proofs," plays, peak ",peak," vertices")
	await finish_review()
