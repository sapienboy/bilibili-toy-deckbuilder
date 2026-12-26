extends SceneTree
## Use a renderer, not --headless. Originals, upgrades and compact proofs are written outside res://.
class Proof extends "res://scripts/canvas.gd":
	var book=preload("res://scripts/book.gd").new()
	var cards=preload("res://scripts/cards_view.gd").new()
	var hero=0
	var page=0
	var mode=0
	var traced=[]
	func _ready():
		init_canvas()
		_motion=false
	func picture(r:Rect2,key:String,index:int=0,cols:int=1,rows:int=1,fit=false,pad:float=0,tint:Color=Color.WHITE,anchor:Vector2=Vector2(.5,.5)):
		if key.begins_with("tale"):
			traced.append([key,index,cols,rows,pad,anchor])
		super.picture(r,key,index,cols,rows,fit,pad,tint,anchor)
	func _draw():
		begin_canvas()
		zoom=1.
		offset=Vector2.ZERO
		draw_set_transform(Vector2.ZERO)
		traced.clear()
		var ids=book.collection_ids(hero)
		for k in 16:
			var n=page*16+k
			if n>=ids.size():break
			var origin=Vector2((k%4)*304,floori(k/4.)*448)
			var id=ids[n]
			if mode==2:
				for j in 2:
					cards.paint(self,id+("+" if j else ""),Rect2(origin+Vector2(9+146*j,16),Vector2(138,196)))
				card_art(Rect2(origin+Vector2(30,229),Vector2(244,140)),hero,n)
				card_art(Rect2(origin+Vector2(20,377),Vector2(56,56)),hero,n)
			else:
				cards.paint(self,id+("+" if mode==1 else ""),Rect2(origin+Vector2(15,18),Vector2(274,389)))
			txt(Rect2(origin+Vector2(12,411 if mode!=2 else 386),Vector2(280,32)),book.hero(hero).name+"   "+id,19,ACCENTS[hero])

var failed=0
var samples={}
var seen={}
func _check(ok:bool,label:String):
	if not ok:
		failed+=1
		if failed<14:printerr(label)
func _initialize():call_deferred("_run")
func _run():
	if DisplayServer.get_name()=="headless":
		printerr("A Godot renderer is required for offscreen proof sheets.")
		quit(1)
		return
	var folder=ProjectSettings.globalize_path("res://../.work/illustration/")
	DirAccess.make_dir_recursive_absolute(folder)
	var vp=SubViewport.new()
	vp.size=Vector2i(1216,1792)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var proof=Proof.new()
	vp.add_child(proof)
	proof.size=vp.size
	for mode in 3:
		proof.mode=mode
		for group in 20:
			proof.hero=floori(group/5.)
			proof.page=group%5
			var entries=8 if proof.page==4 else 16
			var key="tale%d%d"%[proof.hero,proof.page]
			proof.queue_redraw()
			await RenderingServer.frame_post_draw
			var img=vp.get_texture().get_image()
			_check(img!=null and img.get_size()==vp.size,"invalid frame "+key)
			var stem=folder+key+["","-plus","-small"][mode]
			_check(img.save_png(stem+".png")==OK,"failed writing "+stem)
			var stride=4 if mode==2 else 1
			_check(proof.traced.size()==entries*stride,"missing art "+key)
			for i in proof.traced.size():
				var t=proof.traced[i]
				_check(t[0]==key and t[1]==floori(i/float(stride)) and t[2]*t[3]==entries and t[3]==4 and t[4]>=4 and t[5].x>=0 and t[5].y>=0 and t[5].x<=1 and t[5].y<=1,"atlas address "+key+str(t))
			if mode==2:continue
			var crops=Image.create(1216,226*entries/4,false,img.get_format())
			for i in entries:
				var origin=Vector2i((i%4)*304,floori(i/4.)*448)
				var mid=Rect2i(origin+Vector2i(75,80),Vector2i(154,76))
				var data=img.get_region(mid).get_data()
				var id=group*16+i
				if mode==0:
					var token=hash(data)
					_check(not seen.has(token) or samples[seen[token]]!=data,"duplicate "+str(id))
					samples[id]=data
					seen[token]=id
				else:_check(samples[id]==data,"upgrade changed art "+str(id))
				crops.blit_rect(img,Rect2i(origin,Vector2i(304,226)),Vector2i(origin.x,floori(i/4.)*226))
			if mode==0:crops.save_png(stem+"-art.png")
		print("Rendered 20 illustration sheets, pass ",mode," errors ",failed)
	_check(seen.size()==288,"expected 288 paintings")
	print("Unique central image regions ",seen.size(),"/288, errors ",failed)
	vp.queue_free()
	await process_frame
	quit(int(failed>0))
