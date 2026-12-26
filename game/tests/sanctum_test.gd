extends SceneTree
## Fixed-size and phase checks. No browser or renderer is required.
const Art=preload("res://scripts/sanctum.gd")
const Book=preload("res://scripts/book.gd")
const Fight=preload("res://scripts/fight.gd")
var book=Book.new()
var _motion=true
var t=0.0
var bounds=Rect2()
var current=-1
var passes=0
var failures=0
var packets=[]
var layers=0
var subjects=0
var sample:Texture2D
var keys=[]

func _tex(key:String):
	keys.append(key)
	return sample

func expect(ok:bool,label:String):
	passes+=1
	if not ok:
		failures+=1
		if failures<15:printerr("FAIL #",current," ",label)

func draw_texture_rect(tex,rect,_tile,color=Color.WHITE):
	layers+=1
	if not bounds.grow(.01).encloses(rect):expect(false,"rect escaped")
	packets.append([tex.get_instance_id(),rect,color])

func draw_texture_rect_region(tex,rect,source,color=Color.WHITE,_transpose=false,_clip=true):
	layers+=1
	if not bounds.grow(.01).encloses(rect):expect(false,"region escaped")
	if not Rect2(Vector2.ZERO,tex.get_size()).grow(.01).encloses(source):expect(false,"source escaped")
	packets.append([tex.get_instance_id(),rect,source,color])

func draw_polygon(points,colors,_uv,texture):
	subjects+=1
	for q in points:
		if not bounds.grow(.01).has_point(q):expect(false,"mechanism escaped")
	packets.append([points,colors,texture.get_instance_id()])

func draw_circle(x,r,col):
	if not bounds.grow(.01).encloses(Rect2(x-Vector2.ONE*r,Vector2.ONE*2*r)):expect(false,"glow escaped")
	packets.append([x,r,col])

func draw_line(a,b,c,width,_aa=true):
	if not bounds.has_point(a) or not bounds.has_point(b):expect(false,"streak escaped")
	packets.append([a,b,c,width])

func draw_colored_polygon(pts,color):
	for q in pts:
		if not bounds.has_point(q):expect(false,"ash escaped")
	packets.append([pts,color])

func grade(scene,state:Dictionary,when:float,motion:bool)->Array:
	t=when
	_motion=motion
	packets.clear()
	layers=0
	subjects=0
	scene.paint(self,bounds,state)
	expect(layers>=6 and subjects==1,"composition")
	expect(scene._art.size()==(1 if sample else 4),"one set of plates")
	return packets.duplicate(true)

func _init():
	var scene=Art.new()
	var active=[]
	var ids_seen=[]
	var refs=[]
	for region in 6:
		for id in book.boss_pool(region):
			current=id
			var live=Fight.new()
			live.start({"hero":0,"hp":68,"max_hp":68,"relics":[],"deck":book.starter(0),"difficulty":1,"chapter":1+region/2},id,false,2029)
			var state=live.view()
			var untouched=state.duplicate(true)
			for tall in [false,true]:
				var extent=Vector2(900,765) if tall else Vector2(1600,504)
				bounds=Rect2(Vector2(4,37),extent)
				var frozen=grade(scene,state,1.0,false)
				expect(frozen==grade(scene,state,15.0,false),"reduced motion")
				expect(state==untouched,"scene never mutates view")
				expect(scene._art.base.get_size()==extent,"screen format")
				expect(scene._art.far.get_size().x<extent.x,"distance blur")
				expect(scene._key==Vector2i(id,int(tall)),"cache key")
				var current_layer=scene._art.base.get_instance_id()
				var a=grade(scene,state,15.0,true)
				var b=grade(scene,state,17.75,true)
				expect(a!=b,"motion when enabled")
				var warning=state.duplicate(true)
				warning.phase_warning=true
				expect(grade(scene,warning,17.75,true)!=b,"phase prediction")
				var second=state.duplicate(true)
				second.phase=2
				grade(scene,second,18.0,true)
				var strike=grade(scene,second,19.0,true)
				expect(strike!=b and layers>=7,"second phase effects")
				expect(grade(scene,second,19.0,false)!=frozen,"second phase without motion")
				expect(current_layer==scene._art.base.get_instance_id(),"no baking on phase changes")
				var first=Art.lights(state,23.51,true)
				var next=Art.lights(second,23.51,true)
				expect(next.power>first.power and first.ambient!=next.ambient,"3D deck relit")
				expect(first.rim is Color and first.glow is Color and Rect2(0,0,1,1).has_point(first.source),"normalized light")
				expect(Art.lights(state,11.0,false)==Art.lights(state,17.0,false),"stationary lights")
				for prior in refs:expect(not prior.get_ref(),"release outgoing scene")
				refs.clear()
				for key in ["base","far","subject","rupture"]:refs.append(weakref(scene._art[key]))
			ids_seen.append(id)
	packets.clear()
	scene.paint(self,bounds,{"enemy":3})
	scene.paint(self,Rect2(),{"enemy":11})
	expect(packets.is_empty(),"ignore ordinary and zero-size stages")
	expect(ids_seen.size()==18,"every boss tested")
	scene=null
	for ref in refs:expect(not ref.get_ref(),"release last stage")
	# The optional painted branch uses one full panorama and a small light mask.
	sample=ImageTexture.create_from_image(Image.create(1300,470,false,Image.FORMAT_RGBA8))
	var painted=Art.new()
	for id in ids_seen:
		current=id
		var state={"enemy":id,"phase":1}
		for tall in [true,false]:
			bounds=Rect2(8,24,900,765) if tall else Rect2(8,24,1600,504)
			grade(painted,state,5.0,true)
			expect(keys.back()=="boss"+str(book.chapter_boss(id)-11),"panorama routes")
			expect(painted._painting==sample and painted._paper==null,"no flat layers over a panorama")
			expect(painted._art.subject.get_size()==Vector2(270,127),"reduced relief map")
			var a=grade(painted,state,5.0,false)
			expect(a==grade(painted,state,7.1,false),"stationary painted view")
			expect(a!=grade(painted,{"enemy":id,"phase":2},7.1,false),"painted phase response")
	print("sanctum: ",passes," checks, ",failures," failures")
	quit(int(failures>0))
