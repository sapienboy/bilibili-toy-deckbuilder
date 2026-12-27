extends SceneTree
## A compact, versioned visual record of changed cards. The standard
## illustration_review still renders the entire 288-card catalogue.
class Printed extends "res://scripts/canvas.gd":
	var book=preload("res://scripts/book.gd").new()
	var cards=preload("res://scripts/cards_view.gd").new()
	var samples=[[0,2],[0,9],[0,12],[0,14],[0,23],[0,28],[0,32],[0,33],[0,34],[0,35],[0,36],[0,37],
		[0,38],[0,39],[0,40],[0,41],[0,42],[0,43],[0,44],[0,45],[0,46],[0,47],[1,18],
		[1,21],[1,28],[1,31],[2,33],[2,42],[2,44],[2,46],[2,53],[2,54],[3,32],[3,33],[3,39],[3,58]]
	var faces={}
	var plus=false
	var invalid=0
	func _ready():
		init_canvas()
		_motion=false
	func _draw():
		begin_canvas()
		zoom=1.
		offset=Vector2.ZERO
		draw_set_transform(Vector2.ZERO)
		faces.clear()
		draw_rect(Rect2(Vector2.ZERO,size),Color("0f1723"))
		for i in samples.size():
			var h=samples[i][0]
			var id="%d_%02d"%samples[i]+("+" if plus else "")
			var card=book.card(id)
			if card.hero!=h or card.art!=samples[i][1] or faces.has(id):
				invalid+=1
				continue
			faces[id]=true
			var point=Vector2(17+(i%6)*236,16+floori(i/6.)*312)
			cards.paint(self,id,Rect2(point,Vector2(219,293)))
		var caption=Rect2(32,1882,636,74)
		brush(caption,"鲸落邮局   ·   信笺校样",45,Color("f5d19d"))
		txt(Rect2(758,1891,586,52),("升级版" if plus else "原版")+"    /    三十六张",28,Color("b9ccca"))

func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	if not args or DisplayServer.get_name()=="headless":
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(args[0])
	var vp=SubViewport.new()
	vp.size=Vector2i(1424,1974)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var proof=Printed.new()
	vp.add_child(proof)
	proof.size=vp.size
	for upgraded in [false,true]:
		proof.plus=upgraded
		for i in 3:
			proof.queue_redraw()
			await RenderingServer.frame_post_draw
		var file=args[0].path_join("cards-up.webp" if upgraded else "cards.webp")
		if proof.faces.size()!=36 or proof.invalid or vp.get_texture().get_image().save_webp(file,false,.93)!=OK:
			push_error("Invalid art proof "+file)
			quit(1)
			return
	vp.queue_free()
	await process_frame
	print("Continuity | 36 faces and 36 upgrades.")
	quit()
