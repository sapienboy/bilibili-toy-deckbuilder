extends SceneTree
## Review actual runtime parent and awakened portraits using a real renderer.
class Studio extends "res://scripts/canvas.gd":
	const Form=preload("res://scripts/ascension.gd")
	var portraits=[]
	var form=Form.new()
	var book=preload("res://scripts/book.gd").new()
	var page=0
	func _ready():
		init_canvas()
		_motion=false
		# A contact sheet shows several opponents simultaneously. Each has
		# a separate cache, as each battle controller would in normal play.
		for i in 6:portraits.append(Form.new())
	func _draw():
		begin_canvas()
		var full=Rect2(0,0,1600,900)
		draw_rect(full,Color("0d1a29"))
		if page<2:
			for i in 3:
				var id=11+page*3+i
				var x=8+i*530
				for row in 2:
					var rect=Rect2(x,8+row*446,520,436)
					draw_rect(rect,Color("334255") if i%2==0 else Color("594b49"))
					if row==0:enemy_art(rect,id)
					else:portraits[id-11].paint(self,rect,id)
					txt(Rect2(x+10,rect.end.y-46,144,40),book.enemy(id).name if row==0 else "觉醒",25,IVORY,0,true)
		elif page==2:
			for i in 6:
				var box=Rect2((i%3)*530+7,floori(i/3.0)*446+7,520,435)
				scene_art(box,i)
				draw_rect(box,Color("0a0f2468"))
				portraits[i].paint(self,box,11+i)
		else:
			var id=8+page
			form.paint(self,Rect2(100,91,720,720),id)
			enemy_art(Rect2(899,90,600,600),id)
			for i in 4:form.paint(self,Rect2(914+142*i,701,95+12*i,95+12*i),id)

func _initialize():call_deferred("_run")
func _run():
	if OS.get_cmdline_user_args().is_empty():
		print("Pass a local output directory after --")
		quit(1)
		return
	var path=OS.get_cmdline_user_args()[0]
	var view=SubViewport.new()
	view.size=Vector2i(1600,900)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	root.add_child(view)
	var studio=Studio.new()
	view.add_child(studio)
	studio.size=view.size
	var names=["rulers","elders","seas","crab","wings","opera","giant","whale","dragon"]
	for i in names.size():
		studio.page=i
		studio.queue_redraw()
		view.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var img=view.get_texture().get_image()
		if img.save_png(path+"/"+names[i]+".png")!=OK:
			quit(1)
			return
	print("Awakening contact sheets: ",names.size())
	view.queue_free()
	await process_frame
	quit()
