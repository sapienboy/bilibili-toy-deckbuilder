extends SceneTree
## Headless smoke: geometry, source, shield and contact timing. Running with
## a native renderer also reports CPU command time per stroke after warm-up.
const Breath=preload("res://scripts/dragon_breath.gd")
const Ink=preload("res://scripts/breath_ink.gd")
const Effects=preload("res://scripts/battle_fx.gd")
const Rig=preload("res://scripts/combat_pose.gd")
const Score=preload("res://scripts/score.gd")
const Board=preload("res://scripts/battle_view.gd")
const IDs=[16,110,111]
const PATTERNS=["dragon","blizzard","ember"]
const SIZES={"wide":Vector2i(1600,900),"phone":Vector2i(844,390)}
var portrait=false
var v={"d":{"hero":0}}
var count=0
var fails=0
var tag=""
var board=Board.new()

class Probe extends Node2D:
	var _motion=false
	var portrait=false
	var timings=[]
	var stage=0
	var fx=Effects.new()
	var line_count=0
	func line(a:Vector2,b:Vector2,color:Color,width:float):
		line_count+=1
		draw_line(a,b,color,width,true)
	func _draw():
		var e={"kind":"dragon","enemy":IDs[stage%3],"pattern":PATTERNS[stage%3],"unleashed":bool(stage%2)}
		var from=Vector2(1260,272)
		var target=Vector2(361,345)
		var tick=Time.get_ticks_usec()
		var elapsed=Score.FOE_HIT-Rig.FLIGHT*.37
		fx._signal(self,e,.089,from,Breath.tint(e))
		fx._projectile(self,e,from,target,elapsed,Score.FOE_HIT,0,Breath.tint(e))
		Breath.strike(fx,self,e,from,target,.21)
		timings.append(Time.get_ticks_usec()-tick)

func _initialize():call_deferred("_run")

func check(ok:bool,description:String):
	count+=1
	if ok:return
	fails+=1
	if fails<24:printerr("FAIL ",tag," ",description)

func _lane(h:int,id:int,phase:int,shield:bool,display:String):
	tag="%s %d vs %d phase %d shield %s"%[display,h,id,phase,str(shield)]
	var size=Vector2(SIZES[display])
	var zoom=minf(size.x/1600.,size.y/900.)
	var area=Rect2((size-Vector2(1600,900)*zoom)*.5,Vector2(1600,900)*zoom)
	var index=IDs.find(id)
	var event={"enemy":id,"pattern":PATTERNS[index],"unleashed":phase==2}
	check(Breath.style(event)==index,"wrong material")
	var stage=board._character_positions(self,590.,true,false,{"hero":h,"enemy":id})
	var hit=Score.FOE_HIT
	for step in [0.,.08,.14,.25,.36,.49,.60,.71,.85,.99,1.,1.1,1.19,1.31,1.46]:
		var elapsed=hit+Rig.FLIGHT*(step-1.)
		var beat=Rig._effort(elapsed,hit)
		var target=Rig.hero(stage[0],h,3.3+elapsed,true,Vector4.ZERO,portrait)
		var actor=Rig.foe(stage[1],id,phase,3.3+elapsed,true,beat,portrait)
		var start=Rig.socket(actor,"dragon",0)
		var end=target.guard if shield else target.heart
		var axis=(end-start).normalized()
		var line=Breath.sections(start,end,index,step,phase==2,true)
		if step<=0. or step>=1.46:
			check(line.is_empty(),"stroke outside flight")
			continue
		check(line.size()==(Breath.STEPS+1)*2,"incomplete strip")
		if line.is_empty():continue
		var prev=-1.
		for i in Breath.STEPS+1:
			var a=line[2*i]
			var b=line[2*i+1]
			var mid=a.lerp(b,.5)
			var projection=(mid-start).dot(axis)
			check(a.is_finite() and b.is_finite(),"non-finite contour")
			check(projection>prev,"folded path")
			check(absf((a-b).dot(axis))<.002,"twisted section")
			check(a.distance_to(b)>.1,"empty cross section")
			check(projection<=(end-start).length()+.001,"overshot resolved destination")
			if id==16 and mid.x>=728 and mid.x<=949:
				check(mid.y>331 and mid.y<407,"wave hits a label")
			prev=projection
		var root=line[0].lerp(line[1],.5)
		var tip=line[-2].lerp(line[-1],.5)
		for point in [root,tip]:
			var pixel=(area.position+point*zoom).round()
			check(area.has_point(pixel),"stroke clipped by landscape viewport")
		if step<.69:check(root.distance_to(start)<.001,"launch separated from jaw")
		if step<1.:check(tip.distance_to(end)>.1,"arrived before the cue")
		else:check(tip.distance_to(end)<.001,"tip missed the hero or shield")

func _native(display:String):
	tag=display
	var vp=SubViewport.new()
	vp.size=SIZES[display]
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	var actor=Probe.new()
	var zoom=minf(vp.size.x/1600.,vp.size.y/900.)
	actor.scale=Vector2.ONE*zoom
	actor.position=(Vector2(vp.size)-Vector2(1600,900)*zoom)*.5
	vp.add_child(actor)
	for n in 128:
		actor.stage=n
		actor._motion=n>0
		actor.queue_redraw()
		vp.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if n==0:check(actor.fx._halo==null,"low motion created a glow")
	check(actor.timings.size()==128,"missed a rendered frame")
	check(actor.fx._halo!=null,"no rendered breath")
	check(actor.line_count>128,"no frost highlights")
	var times=actor.timings.slice(8)
	times.sort()
	if not times.is_empty():
		print(display," intake + cast + impact median ",times[times.size()>>1]," us, p95 ",times[floori(.95*times.size())]," us.")
	vp.queue_free()
	await process_frame

func _run():
	var source_shapes=[]
	for index in 3:
		var tile=Ink.texture(index)
		check(tile!=null,"brush import")
		if tile==null:continue
		check(tile==Ink.texture(index),"uncached stamp")
		var image=tile.get_image()
		var sample=image.get_pixel(320,80)
		check(sample.a>.5,"missing ink")
		check(image.get_pixel(629,80).a>.35,"missing contact tip")
		check(image.has_mipmaps(),"no downsampling")
		source_shapes.append(image.get_data())
	check(source_shapes.size()==3 and source_shapes[0]!=source_shapes[1] and source_shapes[1]!=source_shapes[2] and source_shapes[0]!=source_shapes[2],"shared silhouettes")
	for display in SIZES:
		for id in IDs:
			for h in 4:
				for phase in [1,2]:
					for cover in [false,true]:_lane(h,id,phase,cover,display)
		if DisplayServer.get_name()!="headless":await _native(display)
	print("Dragon breath: ",count," checks, ",fails," failures.")
	quit(int(fails>0))
