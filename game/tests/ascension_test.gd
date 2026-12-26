extends SceneTree
## No graphics driver is needed for the drawing and browser cache contract.
const Form=preload("res://scripts/ascension.gd")
var checks=0
var errors=0
var id=11
var area=Rect2()
var textures=[]

func check(ok:bool,why:String):
	checks+=1
	if not ok:
		printerr("FAIL ",id," ",why)
		errors+=1

func draw_texture_rect(texture,box,tile,tint):
	check(texture!=null and not tile and tint==Color.WHITE,"standard texture blit")
	check(box.get_center().distance_to(area.get_center())<.01,"centered")
	check(area.grow(.01).encloses(box) and is_equal_approx(box.size.x,box.size.y),"undistorted bounds")
	check(texture.get_size()==Vector2(720,720),"native texture dimensions")
	textures.append(texture.get_instance_id())

func _init():
	var art=Form.new()
	var prior
	var signatures=[]
	for who in range(11,17):
		id=who
		var begin=Time.get_ticks_usec()
		var img=art.render(id)
		var elapsed=(Time.get_ticks_usec()-begin)*.001
		check(img.get_size()==Vector2i(720,720),"720 source")
		var used=img.get_used_rect()
		check(Rect2i(8,8,704,704).encloses(used),"breathing room "+str(used))
		check(used.size.x>=620 and used.size.y>=615,"recognizable silhouette")
		check(img.get_pixelv(Vector2i(Form.EYES[id])).a>.90,"eye marker projects to opaque face")
		var solid=0
		var warm=0
		var shadow=0
		var edge=[]
		for y in range(4,720,8):
			var row=""
			for x in range(4,720,8):
				var color=img.get_pixel(x,y)
				if color.a>.88:
					solid+=1
					if color.r>color.b and color.r>.68:warm+=1
					if color.get_luminance()<.22:shadow+=1
					row+="X"
				else: row+="."
			edge.append(row)
		check(solid>=2300 and solid<6700,"opaque silhouette")
		check(warm>=240 and shadow>=270,"warm highlights and dark contours")
		check(edge not in signatures,"distinct silhouette")
		signatures.append(edge)
		print("form ",id," bounds ",used," coverage ",solid,"/8100 warm ",warm," shadow ",shadow," render %.1f ms"%elapsed)
		textures=[]
		for dims in [Vector2(88,100),Vector2(360,360),Vector2(405,405),Vector2(600,600),Vector2(404,663)]:
			area=Rect2(Vector2(33.2,10.1),dims)
			art.paint(self,area,id)
		check(textures.size()==5 and textures.count(textures[0])==5,"reuse GPU image")
		check(art._cache.size()==1 and art._cache.has(id) and art._paper==null,"only current form stays resident")
		if prior:check(prior.get_ref()==null,"last form evicted")
		prior=weakref(art._cache[id])
	textures=[]
	art.paint(self,area,10)
	art.paint(self,area,110)
	art.paint(self,Rect2(),11)
	check(textures.is_empty(),"no invalid submission")
	art=null
	check(prior.get_ref()==null,"no retained texture")
	print("Awakened guardians: ",checks," checks, ",errors," failures.")
	quit(int(errors>0))
