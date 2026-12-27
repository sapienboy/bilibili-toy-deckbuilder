extends SceneTree
## Isolated mobile host. Test the same input packets with a sideways canvas
## and a physical landscape window, including a rotation in the middle of a drag.
const Route=preload("res://tests/route_bookmark.gd")
class Host extends "res://scripts/main.gd":
	var touch=true
	func _touch_host():return touch
	func _read(path):return {"muted":true,"seen_0":true} if path==SETTINGS else {}
	func _write(_path,_data):return true
	func _erase_backup():pass

var p:Host
var vp:SubViewport
var dest=""
var checks=0
var errors=0

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		if errors<9:printerr("FAIL ",msg)
		errors+=1

func _initialize():call_deferred("run")

func frame(tag:String=""):
	p.t+=.5
	p.queue_redraw()
	await RenderingServer.frame_post_draw
	if tag!="" and dest!="":check(vp.get_texture().get_image().save_png(dest.path_join(tag+".png"))==OK,"capture "+tag)

func fit(dim:Vector2i,side:bool,handheld:bool=true):
	p.touch=handheld
	vp.size=dim
	await frame()
	await frame()
	check(not p.portrait and p.w==1600 and p.h==900,"only one landscape frame")
	check(p.rotated_for_touch==side,"orientation "+str(dim))
	check(p.size==Vector2(dim.y,dim.x) if side else p.size==Vector2(dim),"local extents "+str(p.size))
	for h in p.hits:
		var tap=physical(h[0].get_center())
		check(Rect2(Vector2.ZERO,dim).has_point(tap),"control is cropped "+str(h[1]))
		var local=p.get_global_transform_with_canvas().affine_inverse()*tap
		var actual=p.at(local)
		check(not actual.is_empty() and h[1]==actual[1] and h[2]==actual[2],"overlapped button "+str(h[1]))

func physical(v:Vector2)->Vector2:
	return p.get_global_transform_with_canvas()*(p.offset+p.zoom*v)

func center(action:String,arg:int=-100)->Vector2:
	for h in p.hits:
		if h[1]==action and (arg==-100 or h[2]==arg):return physical(h[0].get_center())
	check(false,"missing button "+action)
	return Vector2.ZERO

func send(at:Vector2,phase:int):
	var input
	if phase==1:input=InputEventScreenDrag.new()
	else:
		input=InputEventScreenTouch.new()
		input.pressed=phase==0
	input.index=2
	input.position=at
	vp.push_input(input,true)

func tap(action:String,arg:int=-100):
	var pt=center(action,arg)
	send(pt,0)
	send(pt,2)
	await frame()

func run():
	var args=OS.get_cmdline_user_args()
	if args:
		dest=args[0]
		DirAccess.make_dir_recursive_absolute(dest)
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.size=Vector2i(844,390)
	root.add_child(vp)
	p=Host.new()
	vp.add_child(p)
	p.set_process(false)
	p._attach_display()
	await fit(Vector2i(390,844),true)
	await tap("new")
	check(p.screen=="crew","sideways touch opens selection")
	await tap("crew",1)
	await tap("preview_level",5)
	check(p.crew==1 and p.preview_level==5 and p.difficulty==1,"rotated crew selection")
	await fit(Vector2i(844,390),false)
	await tap("preview_level",0)
	await tap("start")
	check(p.screen=="run" and p.v.d.stage=="region","start after rotate")
	var snapshot=p.v.save_data()
	await fit(Vector2i(375,812),true)
	await tap("pause")
	await tap("trial_rules")
	check(p.modal=="trial_rules","rotated pause help")
	await tap("back")
	await tap("back")
	check(snapshot==p.v.save_data(),"resize altered map")
	# The sideways host must expose one departure and the same icon-only
	# chart, including touch preview of a distant berth before committing.
	var routes=p.v.info().options
	check(routes.size()==1 and p.hits.filter(func(hit):return hit[1]=="choose").size()==1,"one departure after rotation")
	await tap("choose",0)
	check(p.v.d.map_id==routes[0].arg and p.v.info().kind=="relic","land in the assigned sea")
	await tap("choose",0)
	var chart=p.v.info()
	check(chart.kind=="map" and chart.rows.size()==10,"touch opens the chart")
	check(chart.options.all(func(o):return o.desc=="" and not o.has("enemy") and not o.has("event")),"visible encounter before landing")
	var start_chart=p.v.save_data()
	await tap("port",90)
	check(p.modal=="port" and p.port_tip.kind=="boss","rotated preview touch")
	await tap("back")
	check(p.modal=="" and p.v.save_data()==start_chart,"a preview changed the route")
	# Replay a reached encounter from a fixed archived voyage. No synthetic cards.
	var state=Route.open("K3.8")
	p._motion=false
	p._resume_world({"voyage":state.voyage,"fight":state.fight,"seconds":0.})
	await frame()
	await frame()
	await frame("phone_sideways")
	var start=p.fight.save_data()
	var seat=center("hand",0)
	send(seat,0)
	await frame("phone_reading")
	check(p._reading_card and not p.lifting,"long touch preview")
	send(seat,2)
	await frame()
	check(start==p.fight.save_data() and p.selected==-1 and not p._reading_card,"preview released a card")
	send(seat,0)
	send(physical(Vector2(740,410)),1)
	check(p.lifting,"drag on a sideways host")
	await fit(Vector2i(812,375),false)
	check(not p.lifting and p.pointer_id==-2 and start==p.fight.save_data(),"rotation did not cancel drag")
	send(seat,2)
	check(start==p.fight.save_data(),"stale touch played a card")
	await fit(Vector2i(412,915),true)
	await tap("aim",2)
	check(p.fight.s.target==2,"target after orientation change")
	var n=p.fight.s.total_played
	var hit=center("aim",2)
	send(center("hand",0),0)
	send(hit,1)
	send(hit,2)
	await frame()
	check(p.fight.s.total_played==n+1,"play on a rotated canvas")
	await fit(Vector2i(915,412),false)
	await frame("phone_wide")
	await fit(Vector2i(1830,824),false)
	check(p.pocket,"high DPI phone lost touch sizing")
	await frame("phone_retina")
	await fit(Vector2i(600,840),false,false)
	await fit(Vector2i(1440,810),false,false)
	check(p.size.x>p.size.y and p.rotation==0.,"desktop did not reset")
	print("Landscape display & input  ",checks," checks  ",errors," failures")
	vp.queue_free()
	await process_frame
	quit(int(errors>0))
