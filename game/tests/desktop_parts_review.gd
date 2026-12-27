extends "res://tests/battle_bookmark_review.gd"
## Desktop only. Pass an absolute output folder after --, optionally --1080
## or --1440 for one display and --overview for the twelve intact scenes.
## Both phases replay reached voyages. Only the break test injects damage.
const Paths=preload("res://tests/dragon_break_review.gd")
const Plates=preload("res://scripts/boss_plates.gd")
const Board=preload("res://scripts/battle_view.gd")
const SIZES=[Vector2i(1920,1080),Vector2i(2560,1440)]
const AWAY=Vector2(2,2)

# --timing uses the OS window directly, without the review scene's text
# instrumentation, screenshot readback or a synthetic clock.
class LiveDesk extends "res://scripts/main.gd":
	func _read(file):return {"muted":true} if file==SETTINGS else {}
	func _write(_file,_data):pass
	func _erase_backup():pass

var redraw_us=[]

func _run():
	if "--timing" not in OS.get_cmdline_user_args():
		await super._run()
		return
	# Windows may initially subtract the caption height at desktop resolution.
	# Request the client size again after the native border has gone away.
	var extent=SIZES[1] if DisplayServer.window_get_size().x==2560 else SIZES[0]
	root.borderless=true
	await process_frame
	root.size=extent
	await process_frame
	var world=Bookmark.open("K3.8")
	world.seconds=0.
	p=LiveDesk.new()
	root.add_child(p)
	check(p._resume_world(world),"cannot load K3.8")
	await RenderingServer.frame_post_draw
	p.board.skip_intro(p.t)
	var first=Time.get_ticks_usec()
	while Time.get_ticks_usec()-first<2100000:await RenderingServer.frame_post_draw
	var ready=Time.get_ticks_usec()
	check(DisplayServer.window_get_size()==extent and root.size==extent and Vector2(extent)==root.get_texture().get_size(),"wrong window dimensions "+str(root.size))
	check(p.size==Vector2(extent) and p._motion and p.hd.running and p.hd.composited,"HD battle missing")
	check(p.fight.s.enemy==16 and p.fight.s.phase==1 and p.fight.s.target==0,"wrong sample scene")
	check(DisplayServer.window_get_vsync_mode()==DisplayServer.VSYNC_DISABLED,"vsync enabled")
	check(Engine.max_fps==60,"build is not capped at 60")
	var present_us=[ready]
	p.draw.connect(_mark_draw)
	while present_us.size()<241 or redraw_us.size()<181:
		await RenderingServer.frame_post_draw
		present_us.append(Time.get_ticks_usec())
		if present_us.back()-ready>60000000:break
	p.draw.disconnect(_mark_draw)
	check(redraw_us.size()>=181 and present_us.size()>=241,"sample too short")
	check(DisplayServer.window_get_size()==extent and p.hd.composited,"window or scene changed")
	print("K3.8 ",DisplayServer.window_get_size()," HD ",p.hd.vp.size," warmup_ms=",(ready-first)*.001," cap=",Engine.max_fps," vsync=",DisplayServer.window_get_vsync_mode()," errors=",errors.size())
	_intervals("frame_post_draw",present_us)
	_intervals("canvas_draw",redraw_us)
	p.queue_free()
	await process_frame
	quit(int(not errors.is_empty()))

func _mark_draw():redraw_us.append(Time.get_ticks_usec())

func _intervals(label:String,times:Array):
	var ms=[]
	for j in range(1,times.size()):ms.append((times[j]-times[j-1])*.001)
	if ms.is_empty():return
	ms.sort()
	var n=ms.size()
	var median=(ms[floori((n-1)*.5)]+ms[floori(n*.5)])*.5
	print("%s n=%d median=%.3f ms p95=%.3f ms"%[label,n,median,ms[ceili(n*.95)-1]])

func _point(index:int)->Vector2:
	return p.board._aim.slots[index].aim*p.zoom+p.offset

func _settle():
	p.board.skip_intro(p.t)
	move(AWAY)
	await frame("",2.5)
	await frame("",.1)

func _scene(stage:int,mask:int):
	var w=p.fight.view()
	var aim=p.board._aim
	check(not p.pocket and not p.portrait and p.size==Vector2(vp.size),"desktop fit")
	check(p.hd.running and p.hd.composited,"stage has not settled")
	check(w.phase==stage and aim.parts and aim.slots.size()==3,"wrong phase or parts")
	check(aim.locked==w.target and aim.slots[aim.focus].live,"invalid aim focus")
	# The copper clock's first pose is the original on the rivals sheet.
	var key="rivals" if w.enemy==14 and stage==1 else Plates.key(w.enemy,stage)
	check(p.textures.get(key)!=null and (key=="rivals" or key in p._pinned),"missing battle texture "+key)
	check(pos("end").x>0 and pos("pause").x>0,"battle HUD missing")
	for i in w.hand.size():check(pos("hand",i).x>0,"missing hand slot "+str(i))
	for i in [1,2]:
		var live=(mask&(1<<(i-1)))==0
		var node=aim.slots[i]
		check(node.live==live and w.targets[i].alive==live,"wrong part state "+str(i))
		check((w.targets[i].hp>0)==live,"part health "+str(i))
		check((pos("aim",i).x>0)==live,"part control "+str(i))
		check((p._aim_at(_point(i))==i)==live,"artwork hit area "+str(i))
		check((p._aim_at(node.plate.get_center()*p.zoom+p.offset)==i)==live,"label hit area "+str(i))

func _intact(tag:String,stage:int):
	p.t=13.
	move(AWAY)
	await load_scene(tag,0)
	if stage==2:
		var path=Paths.CONTROL if tag=="K3.8" else Paths.COASTS[tag][0]
		for command in path:
			if p.fight.s.phase==2:break
			check(Bookmark.move(p.fight,command),"phase replay "+tag)
		p.board=Board.new()
		await frame()
	var id=int(p.fight.s.enemy)
	prefix="%d_%02d_p%d"%[vp.size.y,id,stage]
	spot=tag
	await _settle()
	await frame("intact",.1)
	check(p.fight.s.target==0 and p.board._aim.hover<0,"unintended part selection")
	_scene(stage,0)
	return id

func _break_part(i:int,stage:int,mask:int,label:String):
	# Local break fixture only. Send the mechanism's exact remaining HP
	# through normal defeat dispatch without editing the body or either HP.
	var before=p.fight.view()
	var old_point=_point(i)
	check(before.target==i and before.targets[i].alive,"fixture needs a live lock")
	p.fight._damage(before.targets[i].hp,true)
	p.fight._previews.clear()
	move(AWAY)
	await frame("",.15)
	await frame(label,.85)
	_scene(stage,mask)
	check(p.fight.s.foe_hp==before.foe_hp and p.fight.s.target==0,"break damaged the body or left a stale lock")
	check(p._aim_at(old_point)!=i and not p.fight.aim(i),"destroyed part can still be selected")
	check(not p.hits.any(func(h):return h[1] in ["aim","intent"] and h[2]==i),"destroyed part has an active control")

func _exercise(stage:int):
	var intact=p.fight.save_data().duplicate(true)
	for i in [1,2]:
		if i==2:
			check(p.fight.load_data(intact.duplicate(true)),"same phase restore")
			p.board=Board.new()
			await frame()
			await _settle()
		move(_point(i))
		await frame("hover%d"%i,.08)
		var aim=p.board._aim
		check(aim.hover==i and aim.focus==i and p.fight.s.target==0,"hover changed lock or missed artwork")
		var point=_point(i)
		button(point,true)
		button(point,false)
		move(AWAY)
		await frame("locked%d"%i,.24)
		check(aim.hover<0 and aim.locked==i and aim.focus==i and p.fight.s.target==i,"mouse lock lost")
		_scene(stage,0)
		await _break_part(i,stage,1<<(i-1),"broken%d"%i)
	click("aim",1)
	await frame("",.24)
	await _break_part(1,stage,3,"both")

func _cases():
	var args=OS.get_cmdline_user_args()
	for dim in SIZES:
		if ("--1080" in args and dim.y!=1080) or ("--1440" in args and dim.y!=1440):continue
		vp.size=dim
		p.size=vp.size
		await process_frame
		var seen={}
		for tag in Paths.COASTS.keys()+["K3.8"]:
			for stage in [1,2]:
				var id=await _intact(tag,stage)
				seen[id]=seen.get(id,0)+1
				if "--overview" not in args:await _exercise(stage)
		for id in range(11,17):check(seen.get(id,0)==2,"missing boss "+str(id))
		print("Desktop parts ",dim," ",seen)
