extends "res://tests/order_motion_review.gd"
## 实机布景校样。角色与对手是摆拍搭配，不改牌、费用、奖励或战斗结果。
func run():
	var args=OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		quit(2)
		return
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
	p.t=2.
	var boards=Image.create(1440,1614,false,Image.FORMAT_RGB8)
	for dims in [Vector2i(1920,1080),Vector2i(2560,1440)]:
		vp.size=dims
		p.size=dims
		var samples=range(6)
		if "--one" in args:samples=[0]
		elif "--rigging" in args:samples=[0,1,3,5]
		for region in samples:
			await scene(region%4,p.book.foe_pool(region)[0],region,false)
			var props=p.hd.harbour
			check(props.zone==region and props.bank.visible,"台前构件未就位")
			await frame(p.t+.82,"sea"+str(region))
			_tile(boards,Vector2i(0,region*269))
			_geometry(props,false)
			if region==3:
				var mesh=props.water.mesh
				p._motion=false
				await frame(p.t+.122)
				var frozen=props.water.transform
				await frame(p.t+.72)
				check(props.water.transform.is_equal_approx(frozen),"低动效下钟摆未停")
				check(props.water.mesh==mesh,"原地切换动效重复建模")
				p._motion=true
			if region==0 and "--timing" in args:await _timing()
			print("sea",region," ",str(vp.size)," geometry ",props.panels," pivot ",p.hd._lamp_pivot)
			if "--one" in args:continue
			await scene((region+1)%4,11+region,region,false)
			await frame(p.t+.55,"keeper"+str(region))
			_geometry(p.hd.harbour,true)
			_tile(boards,Vector2i(720,region*269))
		boards.save_png(out.path_join("stage_"+str(dims.y)+".png"))
		if "--quick" in args:break
	print("Harbour ",checks," checks, ",failures," failed, ",saved," images")
	vp.queue_free()
	await process_frame
	quit(int(failures>0))

func _tile(sheet:Image,at:Vector2i):
	var shot=p.hd.vp.get_texture().get_image()
	shot.resize(720,269,Image.INTERPOLATE_LANCZOS)
	shot.convert(Image.FORMAT_RGB8)
	sheet.blit_rect(shot,Rect2i(0,0,720,269),at)

func _geometry(props,boss:bool):
	check(props.panels>300 and props.panels<4200,"网格数量异常")
	var clear=not boss and props.zone in [0,1,4,5]
	for method in ["_kite","_skiff","_mail_boat","_sealight","_sail","_canopy"]:
		check(not props.has_method(method),"不应保留船只构件 "+method)
	check(props.motion!="fly","埠外仍有飞船")
	if clear:
		check(not props.water.visible and props.water.mesh==null,"普通战水面残留船只或悬空构件")
		check(not props.lamp.visible and props.water.transform==Transform3D.IDENTITY,"空景残留船灯或位移")
	for node in [props.bank] if clear else [props.bank,props.water]:
		check(node.visible and node.mesh!=null,"构件缺失")
		if node.mesh==null:continue
		check(node.mesh.get_surface_count()==1,"单层重复绘制")
		var aabb=node.get_aabb()
		var center=node.global_transform*aabb.get_center()
		var mark=p.hd.cam.unproject_position(center)/Vector2(p.hd.vp.size)
		check(aabb.size.z>.05 and center.is_finite() and mark.is_finite(),"薄片或无效坐标")
		if node==props.bank:check(absf(mark.x-.5)>.361,"近景压入角色区")
		else:check(center.z < -2.65,"中景跨过台面")
	if props.lamp.visible:check(props.lamp.position.length()<3.5,"灯具偏离系泊点")
	check(props.moored.visible==(props.zone==4),"骨灯留在别的海域")
	var before=props.water.transform
	props.update(p.t,p.hd.lit,0.)
	check(props.water.transform.is_equal_approx(before),"同一时点布景漂移")

func _timing():
	var props=p.hd.harbour
	var frames=[[],[]]
	var active=[props.bank,props.water] if props.water.visible else [props.bank]
	for mode in [0,1,1,0]:
		for node in active:node.visible=mode==1
		for i in 25:
			var tick=Time.get_ticks_usec()
			p.t+=1./60.
			p.queue_redraw()
			await RenderingServer.frame_post_draw
			if i>=4:frames[mode].append(Time.get_ticks_usec()-tick)
	for node in active:node.visible=true
	for mode in 2:
		var values=frames[mode]
		values.sort()
		print("Frame ",vp.size.y," props=",mode," n=",values.size()," med/us=",values[21]," p95/us=",values[39])
