extends SceneTree
## 原大印版集中比较同一位角色的五档印刷与相同稀有度下的桌面辨识度。
class Proof extends "res://scripts/canvas.gd":
	var book=preload("res://scripts/book.gd").new()
	var cards=preload("res://scripts/cards_view.gd").new()
	const LEAVES=[[0,13,28,45,49],[1,12,34,43,51],[2,15,35,47,49],[0,18,33,46,50]]
	var seals=[]
	func picture(r:Rect2,key:String,index:int=0,cols:int=1,rows:int=1,fit=false,pad:float=0,tint:Color=Color.WHITE,anchor:Vector2=Vector2(.5,.5)):
		if key=="watchmarks" and index in range(8,11):seals.append([index-8,r])
		super.picture(r,key,index,cols,rows,fit,pad,tint,anchor)
	func _ready():
		init_canvas()
		_motion=false
	func _draw():
		seals.clear()
		begin_canvas()
		zoom=1.
		offset=Vector2.ZERO
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(Vector2.ZERO,size),Color("221c1f"))
		for h in 4:
			for j in 5:
				var id="%d_%02d"%[h,LEAVES[h][j]]
				assert(book.card(id).rank==j)
				var r=Rect2(27+j*247,24+h*341,226,320)
				cards.paint(self,id,r)
func _initialize():call_deferred("run")
func run():
	var vp=SubViewport.new()
	vp.size=Vector2i(1270,1390)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var p=Proof.new()
	p.size=vp.size
	vp.add_child(p)
	await RenderingServer.frame_post_draw
	if p.seals.size()!=20:
		push_error("每张卡的右上角应使用一枚桌面圆戳")
		quit(1)
		return
	for i in 20:
		var h=floori(i/5.)
		var seal=p.seals[i]
		var r=seal[1]
		var card=p.book.card("%d_%02d"%[h,Proof.LEAVES[h][i%5]])
		if seal[0]!=card.suit or not is_equal_approx(r.size.x,r.size.y) or r.get_center().x<27+i%5*247+170 or r.get_center().y>24+h*341+60:
			push_error("牌角花色、比例或位置不符 "+card.name)
			quit(1)
			return
	if not OS.get_cmdline_user_args().is_empty():
		var file=OS.get_cmdline_user_args()[0].path_join("paper.png")
		if vp.get_texture().get_image().save_png(file)!=OK:quit(1);return
	vp.queue_free()
	await process_frame
	print("四种底色与五档边框印刷校样")
	quit()
