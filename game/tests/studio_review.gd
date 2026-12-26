extends SceneTree
## Preview a candidate at actual battle scale with normal stage lights.
## Run with a renderer and -- OUT [ENEMY_ID [absolute_candidate_webp [column row]]].
## All fixture data stays in memory, never user:// or a real voyage.
class Trial extends "res://scripts/main.gd":
	var paint_id=-1
	var proof:Texture2D
	var crop=Rect2()
	var missing={}
	func _read(path):return {"muted":true} if path==SETTINGS else {}
	func _write(_path,_data):pass
	func _erase_backup():pass
	func txt(rect:Rect2,caption:String,font_size:float,col:Color,align:int=1,bold:bool=false):
		for c in caption:
			var key=c.unicode_at(0)
			if key>127 and not font.has_char(key):missing[c]=1
		super.txt(rect,caption,font_size,col,align,bold)
	func enemy_art(r:Rect2,id:int,brush=null):
		if id!=paint_id or not proof:
			super.enemy_art(r,id,brush)
			return
		var painter=brush if brush!=null else self
		var dim=crop.size*minf(r.size.x/crop.size.x,r.size.y/crop.size.y)
		painter.draw_texture_rect_region(proof,Rect2(r.get_center()-dim*.5,dim),crop)
var app
var vp
var out=""
var count=0
var errors=0
var images=0
var api=preload("res://scripts/soundstage.gd")
var selected=-1

func _initialize():
	call_deferred("run")

func check(condition:bool,why:String):
	count+=1
	if condition:return
	errors+=1
	if errors<12:push_error(why)

func action(key:String,arg:int=-1):
	app.t+=.7
	app._until=0
	app.act(key,arg)

func render(label:String,capture:bool=true):
	app.queue_redraw()
	await RenderingServer.frame_post_draw
	var frame=Rect2(0,0,app.w,app.h)
	for h in app.hits:
		check(frame.encloses(h[0]),"out of frame "+str(h))
		var hit=app.at(h[0].get_center()*app.zoom+app.offset)
		check(hit and h[1]==hit[1] and h[2]==hit[2],"blocked "+str(h)+" by "+str(hit))
	if out!="" and capture:
		var img=vp.get_texture().get_image()
		check(img.save_png(out+"/"+label+".png")==OK,"could not save "+label)
		images+=1

func arena(id:int,hero:int,tag:String):
	app.screen="run"
	app.crew=hero
	app.modal=""
	app.v.start(hero,1,8277)
	var sea=app.book.chapter_boss(id)-11
	app.v.d.chapter=1+floori(sea*.5)
	app.v._depart(sea)
	app.v._battle(id,false)
	app.enter_stage()
	app._transition=0.
	app.selected=-1
	await render("warmup",false)
	app.board.skip_intro(app.t+.1)
	app.t+=2.4
	# The board changes 3D cameras after the entrance curtain. Let the new
	# viewport present before accepting an eye, weapon or ground position.
	await render("lighting",false)
	await render("exposure",false)
	await render(tag+"_"+str(id)+"_"+str(hero))
	check(app.fight.view().enemy==id,"wrong battle")

func album(tag:String):
	app.screen="home"
	app.modal=""
	action("archive")
	action("tab",2)
	app.t+=1.
	await render(tag+"_index")
	var first=app.hits.filter(func(a):return a[1]=="listen")
	check(not app.portrait and first.size()==3,"missing landscape listening links")
	if first.is_empty():return
	action("listen",first[0][2])
	for guard in app.album_room.KEEPER:
		check(app.modal=="listening" and app.album_room.keeper==guard,"keeper ordering")
		for side in 2:
			action("album_phase",side)
			app.t+=1.05
			check(api.pick(app).track==api.pair(guard)[side],"score mismatch")
			await render(tag+"_listen_"+str(guard)+"_"+str(side),guard in [11,13,14,15,16,107])
			check(app.hits.size()==6,"missing album controls")
		action("album_step",1)
	check(app.album_room.keeper==11,"wrap around")
	action("back")
	check(app.screen=="archive" and app.modal=="" and app.cat_tab==2,"return to bestiary")
	# Inspect a reply card and its upgrade without changing the voyage.
	action("tab",0)
	action("catalog_card",2)
	await render(tag+"_reply")
	action("back")
	action("back")

func run():
	if DisplayServer.get_name()=="headless":
		printerr("A real renderer is needed for the visual proofs")
		quit(2)
		return
	var args=OS.get_cmdline_user_args()
	if not args.is_empty():
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	if args.size()>=2:selected=int(args[1])
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.size=Vector2i(1600,900)
	root.add_child(vp)
	app=Trial.new()
	vp.add_child(app)
	app.set_process(false)
	app.set_process_input(false)
	app._motion=true
	app.t=2.
	if args.size()>2:
		var img=Image.load_from_file(args[2])
		if not img or img.is_empty():
			printerr("Missing proof image")
			quit(1)
			return
		img.generate_mipmaps()
		app.proof=ImageTexture.create_from_image(img)
		app.paint_id=selected
		var span=app.proof.get_size()
		app.crop=Rect2(Vector2.ZERO,span)
		if args.size()>=5:app.crop=Rect2(Vector2(int(args[3]),int(args[4]))*span*.5,span*.5)
	for tag in ["wide","phone"]:
		vp.size=Vector2i(844,390) if tag=="phone" else Vector2i(1600,900)
		app.size=vp.size
		app._touch_mode=tag=="phone"
		if selected==-1:await album(tag)
		var group=[selected] if selected!=-1 else app.album_room.KEEPER
		for id in group:
			if not app.book.is_boss(id):
				check(false,"choose a keeper")
				continue
			if selected!=-1:
				for hero in 4:await arena(id,hero,tag)
			else:await arena(id,app.book.chapter_boss(id)%4,tag)
	check(app.missing.is_empty(),"missing glyphs "+str(app.missing.keys()))
	print("Studio: ",count," checks, ",images," captures, ",errors," errors. Missing ",app.missing.keys())
	vp.queue_free()
	await process_frame
	quit(int(errors>0))
