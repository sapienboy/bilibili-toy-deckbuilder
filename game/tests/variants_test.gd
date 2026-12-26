extends SceneTree
## Verify CPU rasterization and the drawing contract without requiring a GPU.
const Variants=preload("res://scripts/variants.gd")
const Book=preload("res://scripts/book.gd")
var book=Book.new()
var area=Rect2()
var current=0
var errors=0
var checks=0
var trace=[]

func verify(ok:bool,what:String):
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",current," ",what)

func draw_texture_rect(texture,rect,tile):
	verify(texture!=null and not tile,"texture")
	verify(area.grow(.002).encloses(rect),"overlay inside target rect")
	verify(is_equal_approx(rect.size.x,rect.size.y),"square overlay")
	verify(rect.get_center().distance_to(area.get_center())<.002,"centered overlay")
	trace.append(texture.get_instance_id())

func base_enemy_art(rect,id,tint):
	verify(id==book.appearance(current) and id in [12,14],"proper atlas figure")
	verify(area.grow(.002).encloses(rect),"base inside target rect")
	verify(tint.a==1.0 and tint!=Color.WHITE,"base enamel")
	trace.append(id)

func _init():
	var art=Variants.new()
	var release=[]
	for id in range(100,112):
		current=id
		var layered=id in [102,103,106,107]
		var layers=art.render(id)
		verify(layers.size()==(2 if layered else 1),"layer count")
		for img in layers:
			verify(img.get_size()==Vector2i(720,720),"full resolution")
			var bounds=img.get_used_rect()
			verify(bounds.get_area()>94000,"nonempty illustration")
			verify(Rect2i(8,8,704,704).encloses(bounds),"transparent border")
		var first=[]
		for size in [Vector2(88.5,90),Vector2(166,122),Vector2(316,280),Vector2(417,525.5),Vector2(220.2,660)]:
			area=Rect2(Vector2(12.1,81.73),size)
			trace.clear()
			art.paint(self,area,id)
			verify(trace.size()==(3 if layered else 1),"correct draw calls")
			if layered:verify(trace[1]==book.appearance(id),"base between front and back")
			if first.is_empty():first=trace.duplicate()
			verify(trace==first,"stable cached textures")
		for index in art._textures[id].size():
			release.append(weakref(art._textures[id][index]))
	trace.clear()
	art.paint(self,Rect2(),110)
	art.paint(self,area,16)
	art.paint(self,area,112)
	verify(trace.is_empty(),"skip invalid ids and invisible areas")
	art=null
	for ref in release:
		verify(not ref.get_ref(),"release texture with owning controller")
	print("guardian variants: ",checks," checks, ",errors," failures")
	quit(int(errors>0))
