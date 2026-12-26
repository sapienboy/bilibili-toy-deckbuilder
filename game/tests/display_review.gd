extends SceneTree
const Modes=preload("res://scripts/display_modes.gd")
class Desk extends "res://scripts/main.gd":
	func _read(_path):return {"muted":true}
	func _write(_path,_data):return true
	func _erase_backup():pass
var errors=0
func check(pass_:bool,message:String):
	if not pass_:printerr("FAIL ",message); errors+=1
func _initialize():call_deferred("run")
func run():
	var p=Desk.new()
	root.add_child(p)
	p.video.attach(root,{})
	p.t+=.55
	p.act("options")
	p.t+=.55
	p.act("video")
	await RenderingServer.frame_post_draw
	check(p.modal=="video" and p.video.host==root and Engine.max_fps==60,"display settings")
	for size in [Vector2i(1920,1080),Vector2i(2560,1440)]:
		check(Modes.fits(size,size,size-Vector2i(0,40)),"native mode")
		check(not Modes.fits(size,Vector2i(1366,768),Vector2i(1366,728)),"unsupported screen")
	for i in [0,2,3]:
		var dim=Modes.PICKS[i]
		if dim==p.video.screen or not Modes.fits(dim,p.video.screen,p.video.desk.size):continue
		p.t+=.55
		p.act("res_pick",i)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		check(root.size==dim and p.size==Vector2(dim),"window resize")
		check(p._record.get("window_size")==Modes.describe(dim),"remembered preset")
		check(p.material==null and not p.portrait,"independent landscape UI")
		var args=OS.get_cmdline_user_args()
		if args:root.get_texture().get_image().save_png(args[0].path_join("settings_"+str(dim.x)+".png"))
	p.t+=.55
	p.act("back")
	check(p.modal=="options","settings return")
	p.queue_free()
	await process_frame
	print("Display presets, fit and save. Failures ",errors)
	quit(int(errors>0))
