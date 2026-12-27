extends "res://tests/order_motion_review.gd"
## 前六海普通战和守门人布景摆拍。直接指定敌手，只检查实画、时钟、景深层与显示边界。
## godot --path game --audio-driver Dummy --script res://tests/sea_breeze_review.gd -- <目录>
## --quick 仅 1080p。--sequence 多留 .28 秒与 .83 秒的动作校样。
var sequence=false
var model:Mesh
var sheet:MultiMeshInstance3D

func _changes(a:Image,b:Image,zone:int)->int:
	if not check(a.get_size()==b.get_size() and a.get_width()>=1280,"景片分辨率异常"):return 0
	# Compare the actual miniatures at the same tick. The stage camera and
	# the separate actor drawings never move during this A/B exposure.
	var n=0
	var washed=0
	var left=a.get_width()
	var right=0
	var top=a.get_height()
	var bottom=0
	for y in range(0,a.get_height(),2):
		for x in range(0,a.get_width(),2):
			var c=a.get_pixel(x,y)
			var raw=b.get_pixel(x,y)
			var diff=c-raw
			if maxf(absf(diff.r),maxf(absf(diff.g),absf(diff.b)))<.052:continue
			n+=1
			left=mini(x,left)
			right=maxi(x,right)
			top=mini(y,top)
			bottom=maxi(y,bottom)
			if minf(c.r,minf(c.g,c.b))>.965:washed+=1
	check(n>(3 if zone==3 else 10),"动态层在校样里不可见 "+str(n))
	check(n<a.get_width()*a.get_height()/320 and washed<4+n*.025,"动态层过亮或过密")
	check(top>67 and bottom<a.get_height()-3,"飞过了布景边缘 "+str([top,bottom]))
	print(spot," samples ",n," bounds ",[left,top,right,bottom])
	return n

func _sample(zone:int,boss:bool):
	p.t=1.
	await scene((zone+int(boss))%4,11+zone if boss else p.book.foe_pool(zone)[0],zone,false)
	var layer=p.hd.breeze
	var name=("keeper" if boss else "sea")+str(zone)
	spot=str(vp.size.y)+" "+name
	if not check(layer.layer==sheet and sheet.visible and sheet.get_parent()==p.hd.vp,"没有共用场景子视口"):return
	check(layer.place==zone and layer.room==boss and layer.layer.multimesh.mesh==model,"换海复用错误")
	check(sheet.multimesh.visible_instance_count==layer.COUNTS[zone],"本海的运动物件数量不符")
	var when=4.8
	await frame(when)
	await frame(when,name)
	var first=p.hd.vp.get_texture().get_image()
	var seats=p.hits.duplicate(true)
	# Advance only this material. No bird, lamp, camera, actor or water
	# movement can substitute for a missing vertex animation.
	layer.update(when+.37,p.hd.lit)
	await RenderingServer.frame_post_draw
	check(first.get_data()!=p.hd.vp.get_texture().get_image().get_data(),"只有原场景在动")
	sheet.visible=false
	await frame(when)
	var clean=p.hd.vp.get_texture().get_image()
	check(seats==p.hits,"打开动态层改变了界面")
	_changes(first,clean,zone)
	sheet.visible=true
	await frame(when)
	check(first.get_data()==p.hd.vp.get_texture().get_image().get_data(),"同一舞台时刻不能复现")
	if sequence:
		for ms in [280,830]:
			await frame(when+ms*.001)
			await frame(when+ms*.001,name+"_"+str(ms))
	check(is_equal_approx(layer.paint.get_shader_parameter("clock"),p.t),"未按战斗时钟运动")
	p._motion=false
	await frame(p.t+.17)
	await frame(p.t+.1)
	var quiet=p.hd.vp.get_texture().get_image()
	var settled=p.hits.duplicate(true)
	# Creature targets follow the idle pose, which changes on switching
	# motion off. The fixed hand and its controls must not shift with them.
	for h in seats:
		if h[1] in ["hand","end","pause","mail","ability"]:
			check(h in settled,"切换动效移动了操作位置 "+str(h[1]))
	await frame(p.t+1.3)
	check(layer.paint.get_shader_parameter("clock")==0. and quiet.get_data()==p.hd.vp.get_texture().get_image().get_data(),"低动效后未停稳")
	check(settled==p.hits,"低动效下热区移动")
	p._motion=true

func run():
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var args=OS.get_cmdline_user_args()
	if args:
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	sequence="--sequence" in args
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.size=Vector2i(1920,1080)
	root.add_child(vp)
	p=Post.new()
	vp.add_child(p)
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	sheet=p.hd.breeze.layer
	model=sheet.multimesh.mesh
	for dims in [Vector2i(1920,1080),Vector2i(2560,1440)]:
		vp.size=dims
		p.size=dims
		await process_frame
		for zone in 6:
			await _sample(zone,false)
			await _sample(zone,true)
		if "--quick" in args:break
	p.hd.breeze.set_view(p.hd.cam,Rect2(0,0,1600,590),6,true,p.hd.harbour)
	check(not sheet.visible,"第六海落叶留到下一处")
	print("Sea breeze ",checks," checks, ",failures," failures, ",saved," images")
	await finish_review()
