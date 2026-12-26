extends SceneTree
## Local contact sheets, using the actual runtime drawing functions and fonts.
class Exhibit extends "res://scripts/canvas.gd":
	var book=preload("res://scripts/book.gd").new()
	var cards=preload("res://scripts/cards_view.gd").new()
	var group=0
	var ids=[]
	func _ready():
		init_canvas()
		_motion=false
	func _draw():
		begin_canvas()
		draw_rect(Rect2(0,0,1600,900),Color("102840"))
		if group<=1:
			var controls=range(24,60) if group==0 else range(60,78)
			for idx in controls.size():
				var id=controls[idx]
				var col=idx%9
				var row=floori(idx/9.0)
				var pt=Vector2(87+col*178,92+row*224+(180 if group==1 else 0))
				relic_art(Rect2(pt-Vector2(80,80),Vector2(160,160)),id)
				txt(Rect2(pt.x-87,pt.y+81,174,43),"%d  %s"%[id,book.relic(id).name],21,IVORY)
		elif group<5:
			ids=range(11)+range(17,30) if group==2 else (range(30,48) if group==3 else range(11,17)+range(100,112))
			var rows=4 if group==2 else 3
			for i in ids.size():
				var id=ids[i]
				var x=10+(i%6)*264
				var y=floori(i/6.0)*900.0/rows
				var r=Rect2(x,y,252,900.0/rows-46)
				draw_rect(r,Color("253a4a"))
				enemy_art(r,id)
				txt(Rect2(x,r.end.y,252,40),"%d · %s"%[id,book.enemy(id).name],24,IVORY)
		else:
			var hero=group-5
			for i in 12:
				var index=52+i
				var pos=Vector2(30+(i%6)*260,34+floori(i/6.0)*440)
				cards.paint(self,book.collection_ids(hero)[index],Rect2(pos,Vector2(246,372)))
func _initialize():call_deferred("_run")
func _run():
	var path=OS.get_cmdline_user_args()[0]
	var vp=SubViewport.new()
	vp.size=Vector2i(1600,900)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var p=Exhibit.new()
	vp.add_child(p)
	p.size=vp.size
	var names=["curios","heirlooms","patrol","elite","keepers","air","brine","night","cat"]
	for j in names.size():
		p.group=j
		p.queue_redraw()
		await RenderingServer.frame_post_draw
		var img=vp.get_texture().get_image()
		if img.save_png(path+"/"+names[j]+".png")!=OK:
			quit(1)
			return
	print("Rendered all 54 new relics, 60 enemies and 48 collector cards.")
	vp.queue_free()
	await process_frame
	quit()
