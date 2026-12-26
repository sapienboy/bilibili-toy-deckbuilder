extends SceneTree
## 真实 OpenGL 校样。原图采样与 K3.8 的镜头隔离分别检查，测试纹理和存档只在内存里。
## godot --path game --rendering-method gl_compatibility --script res://tests/figure_print_test.gd
const EDGE=432
const GAP=12
const TONES=[Color.RED,Color.GREEN,Color.BLUE,Color.YELLOW]
const UI=Vector2i(12,1512)
const SIZE=Vector2i(1788,1548)
const Route=preload("res://tests/route_bookmark.gd")

class Desk extends "res://scripts/main.gd":
	func _read(file):return {"muted":true} if file==SETTINGS else {}
	func _write(_file,_data):return true
	func _erase_backup():pass
	func begin_canvas():
		super.begin_canvas()
		mouse=Vector2(-999,-999)

class Sheet extends Control:
	var cast=preload("res://scripts/actor_light.gd").new()
	var ink:ImageTexture
	var ui:ImageTexture
	var cells=[]

	func setup(source:Image,lines:Image):
		ink=ImageTexture.create_from_image(source)
		ui=ImageTexture.create_from_image(lines)
		texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		var y=GAP
		for band in 4:
			var span=288 if band%2==0 else 432
			for i in 4:
				var from=Rect2(i%2*EDGE,(i>>1)*EDGE,EDGE,EDGE)
				var to=Rect2(GAP+i*(span+GAP),y,span,span)
				cells.append({"hero":band<2,"from":from,"to":to})
			y+=span+GAP

	func _draw():
		# 走正式图集裁切、轮廓和原始 UV。白色顶点光便于区分色块。
		cast._canvas=self
		for item in cells:
			cast._bounds=item.to
			cast._hero_side=item.hero
			cast.draw_texture_rect_region(ink,item.to,item.from)
		# 界面棋盘的一像素黑白格仍须清楚分离。
		draw_texture(ui,Vector2(UI))

var count=0
var errors=0

func check(ok:bool,label:String):
	count+=1
	if ok:return
	if errors<8:printerr("FAIL ",label)
	errors+=1

func atlas()->Image:
	var source=Image.create(EDGE*2,EDGE*2,false,Image.FORMAT_RGBA8)
	for i in 4:
		var origin=Vector2i(i%2*EDGE,(i>>1)*EDGE)
		source.fill_rect(Rect2i(origin,Vector2i(EDGE,EDGE)),TONES[i])
		# 四个角各有不同颜色，换格或镜像时至少有一处不符。
		for corner in 4:
			var delta=Vector2i(corner%2,corner>>1)*(EDGE-72)
			source.fill_rect(Rect2i(origin+delta,Vector2i(72,72)),TONES[(i+corner+1)%4])
		source.fill_rect(Rect2i(origin+Vector2i(180,180),Vector2i(72,72)),Color.TRANSPARENT)
		for x in range(12,EDGE-12):
			source.fill_rect(Rect2i(origin+Vector2i(x,90),Vector2i(1,36)),Color.WHITE if (x+1)%4<2 else Color.BLACK)
	return source

func inspect_cell(frame:Image,source:Image,item:Dictionary):
	var side=int(item.to.size.x)
	var start=Vector2i(item.to.position)
	var mid=side>>1
	# 不内缩，直接读四角、四条边的末端像素和中心透明孔。
	for y in [0,mid,side-1]:
		for x in [0,mid,side-1]:
			var pos=start+Vector2i(x,y)
			var uv=(Vector2(x,y)+Vector2(.5,.5))/side
			var want=source.get_pixelv(Vector2i(item.from.position+item.from.size*uv))
			var actual=frame.get_pixelv(pos)
			if want.a==0:
				check(actual.a<.02,"透明孔被填色 "+str(pos))
			else:
				var diff=(Vector3(actual.r,actual.g,actual.b)-Vector3(want.r,want.g,want.b)).abs()
				check(actual.a>.98 and diff[diff.max_axis_index()]<.02,"格边串色 "+str([pos,want,actual]))
	# 最近邻按像素中心采样，缩小图和等大图都必须保留原图中的每一条明暗分界。
	var changes=0
	var previous=-1.
	for x in range(32,side-32):
		var pos=start+Vector2i(x,side>>2)
		var uv=(Vector2(pos-start)+Vector2(.5,.5))/side
		var want=source.get_pixelv(Vector2i(item.from.position+item.from.size*uv))
		var actual=frame.get_pixelv(pos)
		var first=actual.r
		check(actual.a>.98 and absf(first-want.r)<.02,"原图条纹错位 "+str(pos))
		if previous>=0 and absf(first-previous)>.5:changes+=1
		previous=first
	check(changes>8,"纹理缺失 "+str(start))

func _initialize():
	call_deferred("run")

func take(p:Desk,vp:SubViewport,enabled:bool)->Image:
	p.hd.lens.visible=enabled
	# 低动效下场景只画一次。先刷新独立视口，再让外层画布取到当前纹理。
	p.hd.vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	for i in 3:
		p.queue_redraw()
		await RenderingServer.frame_post_draw
	check(p.material==null and p.hd.composited,"主画布挂了材质或场景未合成")
	check(p.hd.lens.visible==enabled,"镜头开关未保持")
	return vp.get_texture().get_image()

func same(p:Desk,a:Image,b:Image,box:Rect2,what:String):
	# 只取实色内页。边框、卡角、图标外圈和半透明托底都在采样框外。
	var area=Rect2i((p.offset+box.position*p.zoom).ceil(),(box.size*p.zoom).floor())
	if not area.has_area() or not Rect2i(Vector2i.ZERO,a.get_size()).encloses(area):
		check(false,what+" 取样越界")
		return
	var clip=a.get_region(area)
	check(clip.get_data()==b.get_region(area).get_data(),what+" 受场景镜头影响")
	var light=0.
	var dark=1.
	for y in clip.get_height():
		for x in clip.get_width():
			var l=clip.get_pixel(x,y).get_luminance()
			light=maxf(light,l)
			dark=minf(dark,l)
	check(light-dark>.08,what+" 未取到有效图案")

func compare(p:Desk,vp:SubViewport):
	var label=str(vp.size.x)
	for i in 4:
		p.queue_redraw()
		await RenderingServer.frame_post_draw
	check(p.material==null,"根画布必须无材质")
	if p.hd==null or not p.hd.lens is ColorRect:
		check(false,"未创建独立镜头")
		return
	check(p.hd.lens.get_viewport()==p.hd.vp and p.hd.vp!=vp and p.hd.lens.material is ShaderMaterial,"镜头不在独立场景视口")
	var before=p.fight.save_data()
	var on=await take(p,vp,true)
	var off=await take(p,vp,false)
	var restored=await take(p,vp,true)
	if on.get_size()!=vp.size or off.get_size()!=vp.size:
		check(false,"战斗画面尺寸不符")
		return
	check(p.fight.save_data()==before,"镜头对比改变了战斗")
	var spot=p.board._origins.get(before.hand.size()-1)
	if spot is Vector2:
		var size=p.board.hand_size(p)
		same(p,on,off,Rect2(spot+size*Vector2(-.23,.12),size*Vector2(.46,.18)),label+" 手牌内页")
	else:check(false,"未找到手牌")
	var icons=0
	var buttons=0
	for hit in p.hits:
		var box=hit[0]
		if hit[1]=="relic_detail":
			icons+=1
			same(p,on,off,box.grow(-13),label+" 信物 "+str(hit[2]))
		if hit[1]=="end":
			buttons+=1
			same(p,on,off,Rect2(box.get_center()-Vector2(52,13),Vector2(104,26)),label+" 结束回合")
	check(icons>=1 and buttons==1,"缺少 K3.8 信物或按钮")
	# 左右战场边缘必须随镜头开关变化，并且恢复后与原帧完全相同。
	var differences=0
	var sampled=0
	var drift=0
	for side in [0,1]:
		var width=vp.size.x/12
		for x in range(0,width,2):
			for y in range(460,559,3):
				var pt=Vector2i(x if not side else vp.size.x-1-x,roundi(p.offset.y+y*p.zoom))
				var color=on.get_pixelv(pt)
				differences+=int(color!=off.get_pixelv(pt))
				drift+=int(color!=restored.get_pixelv(pt))
				sampled+=1
	check(differences>sampled*.08 and drift==0,label+" 场景边缘未变化或重采漂移 "+str([differences,sampled,drift]))

func battle():
	var trip=Route.open("K3.8")
	if trip.is_empty():
		check(false,"K3.8 书签读取失败")
		return
	check(trip.voyage.info().battle_seed==474277020 and trip.fight.s.enemy==16,"龙战种子错误")
	var vp=SubViewport.new()
	vp.size=Vector2i(1600,900)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var p=Desk.new()
	vp.add_child(p)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.set_process(false)
	p.set_process_input(false)
	p._touch_mode=true
	p._motion=false
	p.t=10.
	check(p._resume_world({"voyage":trip.voyage,"fight":trip.fight,"seconds":0}),"龙战恢复失败")
	p.t=12.
	for size in [Vector2i(1600,900),Vector2i(915,412)]:
		vp.size=size
		p.size=size
		await compare(p,vp)
	vp.queue_free()
	await process_frame

func run():
	if DisplayServer.get_name()=="headless":
		printerr("印色校验需要图形渲染器")
		quit(2)
		return
	var vp=SubViewport.new()
	vp.size=SIZE
	vp.transparent_bg=true
	vp.disable_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var sheet=Sheet.new()
	var source=atlas()
	var lines=Image.create(864,16,false,Image.FORMAT_RGBA8)
	for y in lines.get_height():
		for x in lines.get_width():lines.set_pixel(x,y,Color.WHITE if (x+y)%2 else Color.BLACK)
	sheet.size=SIZE
	sheet.setup(source,lines)
	vp.add_child(sheet)
	await RenderingServer.frame_post_draw
	var frame=vp.get_texture().get_image()
	if frame==null or frame.is_empty() or frame.get_size()!=SIZE:
		check(false,"未得到校样帧")
	else:
		for cell in sheet.cells:inspect_cell(frame,source,cell)
		for y in lines.get_height():
			for x in lines.get_width():
				var c=frame.get_pixelv(UI+Vector2i(x,y))
				check(c.a>.99 and absf(c.r-lines.get_pixel(x,y).r)<.02,"界面细格受影响 "+str([x,y]))
	vp.queue_free()
	await process_frame
	await battle()
	print("原图 16 格，K3.8 双尺寸镜头隔离，",count," 项，",errors," 失败")
	quit(int(errors>0))
