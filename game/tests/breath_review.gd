extends SceneTree
## Headless smoke: geometry, source, shield and contact timing. Running with
## a native renderer also reports CPU command time per stroke after warm-up.
const Weapon=preload("res://scripts/weapon_light.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/fight.gd")
const Foes=preload("res://scripts/foes.gd")
const Rig=preload("res://scripts/combat_pose.gd")
const Score=preload("res://scripts/score.gd")
const Board=preload("res://scripts/battle_view.gd")
const IDs=[16,110,111]
const PATTERNS=["dragon","blizzard","ember"]
const SIZES={"wide":Vector2i(1600,900),"phone":Vector2i(844,390),"pc":Vector2i(1920,1080),"qhd":Vector2i(2560,1440)}
var portrait=false
var v=Voyage.new()
var _motion=true
var _help_layer=false
var t=0.
var shades={}
var mesh_probe
var camera:Camera3D
var samples=[]
var count=0
var fails=0
var tag=""
var board=Board.new()

# Headless still runs the real stroke builder and world transform. Skip
# only submission; the native branch below submits and reads the viewport.
class Capture extends Weapon:
	func end(_p,_area:Rect2):
		vertices=_points.size()
		active=vertices>0

class Probe extends Node2D:
	var _help_layer=false
	var _motion=true
	var portrait=false
	var zoom=1.
	var t=0.
	var samples=[]
	var timings=[]
	var duel
	var camera:Camera3D
	const AREA=Rect2(0,0,1600,590)
	func setup():
		duel=Weapon.new()
		duel.setup(self)
		duel.size_for(self,AREA.size)
		camera=Camera3D.new()
		add_child(camera)
		camera.fov=25.5
		camera.position=Vector3(0.,2.9,9.)
		camera.rotation.x=-.13
	func _draw():
		var start=Time.get_ticks_usec()
		duel.paint(self,camera,AREA,samples if _motion else [])
		timings.append(Time.get_ticks_usec()-start)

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
	# Controlled phase and block fixtures, real enemy orders and end-turn
	# reports. Archived rank one keeps the historical full-block case.
	v.start(h,1,17017)
	v.d.rules=6
	v.d.map_id=5
	v.d.chapter=3
	v.d.stage="battle"
	var f=Fight.new()
	f.start(v.d,id,false,5661)
	if phase==2:
		f.s.foe_hp=floori(f.s.foe_max*.49)
		Foes.begin(f.s)
	if shield:f.s.block=90
	f._previews.clear()
	var s=f.view().duplicate(true)
	check(s.pattern==PATTERNS[index] and s.phase==phase,"wrong order")
	var stage=board._character_positions(self,590.,true,false,s)
	check(f.end_turn(),"could not end turn")
	board._events.clear()
	board.feedback(s,f.view(),"end",3.3)
	var hit=Score.FOE_HIT
	for step in [0.,.08,.14,.25,.36,.49,.60,.71,.85,.99,1.,1.1,1.19,1.31,1.46]:
		var elapsed=hit+Rig.FLIGHT*(step-1.)
		t=3.3+elapsed
		var poses=board._cast.placement(self,s,stage[0],stage[1],board._events)
		var tracks=board._fx.tracks(self,board._events,board._aim,poses)
		var casts=tracks.filter(func(line):return line.style=="breath" and line.enemy_side)
		check(casts.size()==1,"missing breath or duplicate")
		if casts.is_empty():continue
		var event=casts[0]
		var start=event.tip
		var end=event.target
		check(event.enemy==id and event.pattern==PATTERNS[index] and event.unleashed==(phase==2),"wrong material")
		check(event.points.size()==9 and event.points[-1]==poses.target.fire and start==poses.target.fire,"jaw detached")
		check(event.guarded==shield and end==(poses.player.guard if shield else poses.player.heart),"wrong contact")
		check(absf(event.impact-(elapsed-hit))<.00001,"relative time drifted")
		if display=="wide" and step in [.36,.71,.99,1.1]:
			samples.append(event)
		check(end.x<start.x and start.distance_to(end)>300.,"wrong breath direction")
		check(event.u>=0. and event.u<=1.,"invalid normalized time")
		check(is_equal_approx(event.age,event.u*hit) if step<1. else is_equal_approx(event.u,1.),"wrong strike phase")
		for point in [start,end]:
			var pixel=(area.position+point*zoom).round()
			check(area.has_point(pixel),"jaw or impact outside viewport")
		for point in event.points:
			check(point.is_finite() and poses.target.box.grow(18).has_point(point),"jaw trail left the actor")
		if display=="wide" and step in [.36,.71,.99,1.1]:
			measure(event)
			if h==0 and phase==1 and not shield and step==.71:
				shades[id]=mesh_probe._colors.duplicate()
	t=3.3+hit+.45
	var after=board._cast.placement(self,s,stage[0],stage[1],board._events)
	check(not board._fx.tracks(self,board._events,board._aim,after).is_empty(),"premature end")
	t=3.3+hit+.49
	var remaining=board._fx.tracks(self,board._events,board._aim,after)
	check(not remaining.any(func(a):return a.enemy_side),"breath afterimage")
	if remaining:
		# Unplayed ram cards can legitimately strike after the breath.
		check(h==1 and board._events.back().deferred_target>=0 and remaining.size()==1 and remaining[0].style=="wave","unexpected later hit")
	t=3.3+preload("res://scripts/score.gd").NEXT_HIT+.46
	check(board._fx.tracks(self,board._events,board._aim,after).is_empty(),"lingering opening hit")
	_motion=false
	t=3.3+hit
	check(board._fx.tracks(self,board._events,board._aim,after).is_empty(),"disabled motion")
	_motion=true

func measure(track:Dictionary):
	mesh_probe.paint(self,camera,Probe.AREA,[track])
	check(mesh_probe.active and mesh_probe.hits.size()==1,"no emitted mesh")
	var points=mesh_probe._points
	check(points.size()%2==0 and points.size()==mesh_probe._colors.size(),"broken edges or colors")
	check(points.size()==mesh_probe._coords.size() and points.size()==mesh_probe._channels.size(),"incomplete shader inputs")
	check(mesh_probe._tris.size()>0 and mesh_probe._tris.size()%6==0,"unfinished strip")
	var start=track.tip
	var end=track.target
	var root_distance=INF
	var end_distance=INF
	var width=0.
	var span=0.
	var axis=start.direction_to(end)
	# Invert projection to inspect the actual mesh in logical field units.
	# A spark may fly beyond the tip; only the continuous brush body must
	# stay attached. Wisps that pass the opponent are counted separately.
	for j in range(0,points.size(),2):
		var a=points[j]-mesh_probe._origin
		var b=points[j+1]-mesh_probe._origin
		var joint=(a+b)*.5
		var depth=-joint.dot(mesh_probe._camera_z)
		check(depth>.1 and depth<40. and a.is_finite() and b.is_finite(),"clipped or invalid cross section")
		var size=mesh_probe._tan*depth
		var mid=Probe.AREA.get_center()+Vector2(joint.dot(mesh_probe._camera_x),-joint.dot(mesh_probe._camera_y))/size
		root_distance=minf(root_distance,mid.distance_to(start))
		end_distance=minf(end_distance,mid.distance_to(end))
		span=maxf(span,(mid-start).dot(axis))
		width=maxf(width,a.distance_to(b)/size)
	check(width>2.,"zero cross section")
	if track.impact<-.02:check(root_distance<58.,"breath separated from jaw")
	if track.impact>=0.:check(end_distance<28.,"missed hero or shield")
	if track.impact>=-.014:check(span>start.distance_to(end)*.65,"short cast")

func _native(display:String):
	tag=display
	var vp=SubViewport.new()
	vp.size=SIZES[display]
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	var actor=Probe.new()
	actor.zoom=minf(vp.size.x/1600.,vp.size.y/900.)
	actor.scale=Vector2.ONE*actor.zoom
	actor.position=(Vector2(vp.size)-Vector2(1600,900)*actor.zoom)*.5
	vp.add_child(actor)
	actor.setup()
	for n in 128:
		var sample=samples[(n*13)%samples.size()]
		actor.t=3.3+sample.age
		actor.samples=[sample]
		actor._motion=n>0
		actor.queue_redraw()
		vp.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if n==0:
			check(not actor.duel.active and actor.duel.vertices==0,"low motion created a glow")
			continue
		check(actor.duel.active and actor.duel.vertices>3,"no rendered breath")
		check(actor.duel.hits.size()==1 and actor.duel.hits[0].enemy==sample.enemy,"wrong rendered stroke")
		check(actor.duel._tris.size()%3==0,"incomplete triangles")
		for vertex in actor.duel._points:check(vertex.is_finite(),"invalid mesh point")
	check(actor.timings.size()==128,"missed a rendered frame")
	var times=actor.timings.slice(8)
	times.sort()
	if not times.is_empty():
		print(display," intake + cast + impact median ",times[times.size()>>1]," us, p95 ",times[floori(.95*times.size())]," us.")
	vp.queue_free()
	await process_frame

func _run():
	mesh_probe=Capture.new()
	mesh_probe.setup(root)
	camera=Camera3D.new()
	root.add_child(camera)
	camera.fov=25.5
	camera.position=Vector3(0.,2.9,9.)
	camera.rotation.x=-.13
	for display in SIZES:
		for id in IDs:
			for h in 4:
				for phase in [1,2]:
					for cover in [false,true]:_lane(h,id,phase,cover,display)
		if DisplayServer.get_name()!="headless":await _native(display)
	check(shades.size()==3 and shades[16]!=shades[110] and shades[16]!=shades[111] and shades[110]!=shades[111],"identical sea, frost and fire materials")
	mesh_probe.screen.queue_free()
	camera.queue_free()
	await process_frame
	print("Dragon breath: ",count," checks, ",fails," failures.")
	quit(int(fails>0))
