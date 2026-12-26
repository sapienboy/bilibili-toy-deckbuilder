extends SceneTree
const DISPLAY_SIZES={"wide":Vector2i(1920,1080),"qhd":Vector2i(2560,1440)}
## Headless checks read the actual atlas alpha and compare every mechanism,
## detached weapon and eye with its drawing. Native runs also take pictures:
## godot --path game --audio-driver Dummy --script res://tests/keeper_review.gd -- D:/proof [0,1,2,3,4,5]
## To test just one candidate without installing it: -- D:/proof 3 D:/candidate.webp
## For individual portraits: -- D:/proof drake16 D:/candidate.webp
## The battles below are test fixtures. They do not read or write a save file.
const Plates=preload("res://scripts/boss_plates.gd")
const Rig=preload("res://scripts/combat_pose.gd")
const Targeting=preload("res://scripts/targeting.gd")
const Order=preload("res://scripts/foundation.gd").KEEPER_ORDER
const Book=preload("res://scripts/book.gd")
const Timecode=preload("res://scripts/score.gd")
const Curtain=preload("res://scripts/stagecraft.gd")
const MARK_LABELS=["weapon","torso","alternate","eye","mechanism 1","mechanism 2"]
const PROOF_TONES=[Color("ff8050"),Color("ff80ae"),Color("a484ff"),Color("ffe888"),Color("55debe"),Color("8cd8ff")]
const DETAIL_BOX=Rect2(56,56,300,300)
const DETAIL_SIZE=412
const RAW_BODY=-1
const CATALOGUE=-2
const PORTRAIT=-3

class Booth extends "res://scripts/main.gd":
	var survey=-1
	var survey_phase=1
	var proof_mode=-4
	var candidate:Texture2D
	var candidate_key=""
	var requested=[]
	var projected=[]
	func _read(path):return {"muted":true} if path==SETTINGS else {}
	func _write(_path,_data):pass
	func _erase_backup():pass
	func _tex(key:String):
		if key.begins_with("head") or key.begins_with("drake") or key=="rivals":
			# The shadow brush may read the same sheet once to project its silhouette.
			if board!=null and board._cast._landing.canvas==self:projected.append(key)
			else:requested.append(key)
		if candidate and key==candidate_key:return candidate
		return super._tex(key)
	func _draw():
		requested.clear()
		projected.clear()
		if survey<0:
			super._draw()
			return
		begin_canvas()
		var chart=Rect2(0,0,300,300)
		var s={"enemy":survey,"base_enemy":book.chapter_boss(survey),"phase":survey_phase}
		if proof_mode>=PORTRAIT:
			# Isolate the drawing. Do not infer whether a part was removed
			# from a UI label: compare the actual pixels and the raw body.
			draw_rect(DETAIL_BOX.grow(56),Color("172132"))
			if proof_mode==RAW_BODY:Plates.paint(self,DETAIL_BOX,survey,survey_phase)
			elif proof_mode==CATALOGUE:enemy_art(DETAIL_BOX,survey)
			else:
				if proof_mode>=0:
					s.targets=[{},{"alive":bool(proof_mode&1)},{"alive":bool(proof_mode&2)}]
				board._curtain.actor(self,DETAIL_BOX,s,0.)
			return
		draw_rect(chart,Color("253849"))
		board._curtain.actor(self,chart,s,0.)
		for i in range(30,300,30):
			line(Vector2(i,0),Vector2(i,300),Color(1,1,1,.13),.7)
			line(Vector2(0,i),Vector2(300,i),Color(1,1,1,.13),.7)
		var positions=Plates.marks(survey,survey_phase)
		for i in positions.size():
			var at=positions[i]
			var radius=4.2 if i==3 else (10. if i>=4 else 6.)
			draw_arc(at,radius,0,TAU,20,Color("181a24"),2.35,true)
			draw_arc(at,radius,0,TAU,20,PROOF_TONES[i],1.55,true)
			dot(at,1.1,PROOF_TONES[i])

var book=Book.new()
var app
var vp
var checks=0
var failures=0
var captures=0
var frames=0
var skipped=[]
var folder=""
var tracking=""
var selected=[]
var timer=10.
var tag="wide"
var atlas:Image
var current_sea=-1
var reviewed={}
var candidate_mode=false
var current_key=""
var only_key=""

func _initialize():call_deferred("_start")

func expect(condition:bool,why:String):
	checks+=1
	if condition:return
	failures+=1
	if failures<=32:printerr("FAIL ",tracking," ",why)

func _matte(art:Image,source:Rect2,anchor:Vector2)->float:
	var scale=maxf(source.size.x,source.size.y)/300.
	var at=source.get_center()+(anchor-Vector2(150,150))*scale
	var radius=maxi(1,ceili(1.85*scale))
	var opacity=0.
	for dx in range(-radius,radius+1):
		for dy in range(-radius,radius+1):
			var q=Vector2i(at.round())+Vector2i(dx,dy)
			if source.has_point(Vector2(q)):opacity=maxf(opacity,art.get_pixelv(q).a)
	return opacity

func _pearl_contact(art:Image,source:Rect2,center:Vector2,phase:int):
	# 以原画的透明通道核对前后关系。珠心前方应留空，珠缘要压在爪尖下。
	var unit=maxf(source.size.x,source.size.y)/300.
	var radius=Plates.DragonParts.radius(phase)
	expect(radius>0 and radius<20,"unexpected pearl radius")
	expect(Plates.pearl_offset(.7,false)==Vector2.ZERO,"still pearl off centre")
	for sample in 25:
		var sway=Plates.pearl_offset(sample*.31,sample>0)
		expect(sway.length()<.8,"pearl motion left the grip")
		var origin=source.get_center()+(center+sway-Vector2(150,150))*unit
		var covered=0
		var core=0
		for i in 120:
			var spoke=Vector2.from_angle(i*TAU/120.)*unit*radius
			for fraction in [.08,.18,.68,.80,.92]:
				var at=origin+spoke*fraction
				if not source.has_point(at):continue
				var alpha=art.get_pixelv(Vector2i(at)).a
				if fraction<.4:core+=int(alpha>.2)
				else:covered+=int(alpha>.75)
		expect(core<6,"printed claw hides pearl core")
		expect(covered>=2 and covered<90,"claw must overlap part of the pearl rim")

func _review_transparency():
	# Inspect every source pixel, excluding mipmaps. A cutout can have an
	# alpha channel and still contain a large white wash. The original pale
	# whale has ~1.55% across its sheet and ~6.2% on its own tile. Leave
	# room for deliberate pearl and spray while catching one bad quadrant.
	if reviewed.has(current_key):return
	reviewed[current_key]=true
	if atlas.get_format()!=Image.FORMAT_RGBA8:atlas.convert(Image.FORMAT_RGBA8)
	var raw=atlas.get_data()
	var width=atlas.get_width()
	var height=atlas.get_height()
	var total=width*height
	var split_x=width>>1
	var split_y=height>>1
	var counts=[0,0,0,0]
	var minimum=255
	var near_white=0
	for y in height:
		var offset=y*width*4
		var bottom=2 if y>=split_y else 0
		for x in width:
			var i=offset+4*x
			var alpha=raw[i+3]
			minimum=mini(minimum,alpha)
			if alpha<17 or alpha>229:continue
			var low=mini(raw[i],mini(raw[i+1],raw[i+2]))
			if low<202:continue
			var high=maxi(raw[i],maxi(raw[i+1],raw[i+2]))
			if (high-low)*20>=high*3:continue
			counts[bottom+int(x>=split_x)]+=1
			near_white+=1
	var worst=0.
	for i in 4:
		var pixels=(split_x if i%2==0 else width-split_x)*(split_y if i<2 else height-split_y)
		worst=maxf(worst,float(counts[i])/maxi(1,pixels))
	var ratio=float(near_white)/maxi(1,total)
	var msg="%s pale semi-transparent pixels: %.3f%% of sheet, %.3f%% on brightest tile"%[current_key,100.*ratio,100.*worst]
	print(msg)
	var accepted=ratio<=.0625 and worst<=.125 and minimum<=16
	if candidate_mode:
		if not accepted:push_warning("Candidate has a pale or opaque backdrop. "+msg)
	else:
		expect(accepted,"Reject opaque or pale backdrop. Limits: 6.25% sheet, 12.50% per tile. "+msg)

func _marks(id:int,phase:int):
	tracking="%d.%d"%[id,phase]
	var part=Plates.slot(id,phase)
	var sector=Plates.sea(id)
	expect(sector==book.chapter_boss(id)-11,"wrong sector")
	if id==14 and phase==1:
		expect(part==-1 and not Plates.available(id,1),"classic copper clock replaced")
		return
	expect(part==(1+(id-100)%2 if id>=100 else (0 if phase==1 else 3)),"wrong plate")
	if not Plates.available(id,phase):
		skipped.append(tracking)
		expect(candidate_mode,"missing installed keeper image "+Plates.key(id,phase))
		return
	var key=Plates.key(id,phase)
	if current_key!=key:
		var texture=load("res://assets/art/"+key+".webp")
		expect(texture!=null,"cannot load keeper sheet")
		if texture==null:return
		atlas=texture.get_image()
		expect(atlas!=null and not atlas.is_empty(),"empty keeper sheet")
		if not atlas or atlas.is_empty():return
		if atlas.is_compressed():atlas.decompress()
		current_sea=sector
		current_key=key
	_review_transparency()
	var span=Vector2(atlas.get_size())
	var single=Plates.single(id,phase)
	if sector==5:expect(single and key==Plates.DRAGON_KEYS[part],"wrong individual dragon portrait")
	var source=Plates.crop(span,part,sector)
	expect(Rect2(Vector2.ZERO,span).grow(.01).encloses(source),"atlas crop out of bounds")
	var outline=PackedVector2Array(Plates.CONTOURS.get(sector,{}).get(part,[]))
	if not outline.is_empty():
		var indices=Geometry2D.triangulate_polygon(outline)
		expect(indices.size()==(outline.size()-2)*3,"self-intersecting seam")
		for pt in outline:expect(source.grow(.02).has_point(pt*span/600.),"seam exceeds bounds")
	var points=Plates.marks(id,phase)
	expect(points.size()==(4 if id>=100 else 6),"incomplete proof")
	if points.size()<4:return
	for i in points.size():
		var at=points[i]
		if i==5 and single:
			expect(at.is_finite(),"invalid pearl centre")
			_pearl_contact(atlas,source,at,phase)
			continue
		expect(Rect2(0,0,300,300).has_point(at),"overhanging "+MARK_LABELS[i])
		expect(_matte(atlas,source,at)>.25,"on transparent pixels: "+MARK_LABELS[i]+" "+str(at))
		if not outline.is_empty():
			var sheet=source.get_center()+(at-Vector2(150,150))*maxf(source.size.x,source.size.y)/300.
			expect(Geometry2D.is_point_in_polygon(sheet*600./span,outline),"cropped anchor "+MARK_LABELS[i])
	if id<100:
		expect(points[4].distance_to(points[5])>38.,"controls too close")
		expect(Plates.mechanisms(id,phase)==[points[4]/300.,points[5]/300.],"incorrect target order")
	var aim=Targeting.new()
	for display in DISPLAY_SIZES:
		var size=Vector2(DISPLAY_SIZES[display])
		var scale_factor=minf(size.x/1600.,size.y/900.)
		var margin=(size-Vector2(1600,900)*scale_factor)*.5
		var bounds=aim.body(id,1239.,554.,420,true,false,false)
		for i in 26:
			var when=i/36.
			var beat=Rig._effort(when,Timecode.FOE_HIT)
			var pose=Rig.foe(bounds,id,phase,9.8+when,true,beat,false)
			expect(is_equal_approx(pose.root.determinant(),1.),"stretched art")
			if id==16 and single:
				var field=Rect2(margin+Vector2(0,146)*scale_factor,Vector2(1600,433)*scale_factor)
				var edge=field.grow(-(Plates.DragonParts.radius(phase)+1.)*pose.scale*scale_factor)
				for ox in [-.8,.8]:
					for oy in [-.8,.8]:
						var point=pose.root*Rig.mark(pose.box,points[5]+Vector2(ox,oy))
						expect(edge.has_point(margin+point*scale_factor),"floating pearl outside usable field "+display)
			for n in 3:
				var at=pose.root*Rig.mark(pose.box,points[n])
				expect(at.distance_to([pose.fire,pose.body,pose.alt][n])<.01,"detached "+MARK_LABELS[n])
				var projected=margin+at*scale_factor
				expect(at.x>0 and at.x<1600 and Rect2(Vector2.ZERO,size).has_point(projected),"offscreen anchor "+display)
		var idle=Rig.foe(bounds,id,phase,0.,false,Vector4.ZERO,false)
		expect(idle==Rig.foe(bounds,id,phase,77.,false,Vector4.ONE,false),"low motion drift")

func _frame(capture:bool=false):
	app.queue_redraw()
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	frames+=1
	if capture:return vp.get_texture().get_image()
	return null

func _save(img:Image,key:String):
	expect(img.save_png(folder+"/"+key+".png")==OK,"write "+key)
	captures+=1

func _actual_sheet(id:int,phase:int):
	if id==14 and phase==1:
		expect(app.requested.count("rivals")==1 and "head3" not in app.requested,"classic clock draw")
		expect(app.projected.is_empty() or app.projected==["rivals"],"wrong classic clock shadow")
	elif Plates.available(id,phase):
		var key=Plates.key(id,phase)
		expect(app.requested.count(key)==1,"wrong or duplicate plate "+str(app.requested))
		expect(app.projected.is_empty() or app.projected==[key],"wrong or duplicate shadow "+str(app.projected))

func _inspect_labels(id:int,phase:int):
	var model=Plates.marks(id,phase)
	var aim=app.board._aim
	if id not in range(11,17):return
	expect(aim.parts and aim.slots.size()==3,"missing part targets")
	if not aim.parts or aim.slots.size()!=3:return
	var actor=app.board._actor_pose.target
	var badges=Rect2(480,65,640,81)
	var first=aim.slots[1].plate
	var second=aim.slots[2].plate
	expect(first.end.x<second.position.x and is_equal_approx(first.position.y,second.position.y),"nameplates overlap or swap places")
	var anchors=Plates.mechanisms(id,phase)
	if anchors.is_empty():anchors=(Targeting.FIRST if phase==1 else Targeting.SECOND)[id]
	for index in [1,2]:
		var slot=aim.slots[index]
		var plate=slot.plate
		expect(plate.has_area() and badges.encloses(plate),"nameplate outside gap between health bars")
		expect(not plate.grow(9.*actor.scale).has_point(actor.body),"nameplate covers torso")
		expect(not plate.grow(24.*actor.scale).has_point(actor.fire),"nameplate covers attack origin")
		if model.size()>=4:
			var eye=actor.root*Rig.mark(actor.box,model[3])
			expect(not plate.grow(9.*actor.scale).has_point(eye),"nameplate covers eye")
		var picked=app.at(plate.get_center()*app.zoom+app.offset)
		var active=picked and picked[1]=="aim" and picked[2]==index
		expect(bool(active)==slot.live,"nameplate selects wrong part")
		var anchor=anchors[index-1]*300.
		if index==2 and slot.has("detached"):anchor+=Plates.pearl_offset(app.t,app._motion)
		var placed=actor.root*Rig.mark(actor.box,anchor)
		expect(slot.aim.distance_to(placed)<.01,"marker moved off mechanism "+str(index))
		if slot.live and id==13:
			# The bronze pins, actual faces and cheeks are distinct. Use
			# measured points on the drawing, independent of the hit extents.
			var center=[Vector2(76,188),Vector2(174,188)][index-1] if phase==1 else [Vector2(35,193),Vector2(174,185)][index-1]
			for offset in [Vector2.ZERO,Vector2(-20,0),Vector2(18,0),Vector2(0,-19),Vector2(0,20)]:
				var projected=actor.root*Rig.mark(actor.box,center+offset)
				var touch=app.at(projected*app.zoom+app.offset)
				expect(touch and touch[1]=="aim" and touch[2]==index,"face hit the body "+str(index)+" "+str(offset))
		if slot.live and slot.has("detached"):
			var contact=app.at(placed*app.zoom+app.offset)
			expect(contact and contact[1]=="aim" and contact[2]==index,"moving mechanism became untouchable")
	for i in aim.slots.size():
		for j in range(i+1,aim.slots.size()):
			for a in aim.slots[i].hits:
				for b in aim.slots[j].hits:
					expect(not a.intersects(b),"overlapping mechanism hit boxes")

func _picture(mode:int)->Image:
	app.proof_mode=mode
	var shot=await _frame(true)
	_actual_sheet(app.survey,app.survey_phase)
	return shot.get_region(Rect2i(0,0,DETAIL_SIZE,DETAIL_SIZE))

func _patch(img:Image,at:Vector2)->PackedByteArray:
	var position=Vector2i((DETAIL_BOX.position+at).round())-Vector2i(4,4)
	return img.get_region(Rect2i(position,Vector2i(9,9))).get_data()

func _detached_images():
	# Four controlled appearances isolate presentation from game rules.
	# 3 = intact, 2 = pearl only, 1 = scale only, 0 = neither.
	var model=Plates.marks(app.survey,app.survey_phase)
	if model.size()<6:return
	var key=Plates.key(app.survey,app.survey_phase)
	var images=[]
	var sheet=Image.create(4*DETAIL_SIZE,DETAIL_SIZE,false,Image.FORMAT_RGBA8)
	for mode in 4:
		var plate=await _picture(mode)
		images.append(plate)
		sheet.blit_rect(plate,Rect2i(0,0,DETAIL_SIZE,DETAIL_SIZE),Vector2i((3-mode)*DETAIL_SIZE,0))
	_save(sheet,key+"_components")
	var bare=await _picture(RAW_BODY)
	expect(bare.get_data()==images[0].get_data(),"detached parts still visible")
	var portrait=await _picture(PORTRAIT)
	expect(portrait.get_data()==images[3].get_data(),"portrait different from full encounter")
	if app.survey_phase==1:
		var catalogue=await _picture(CATALOGUE)
		expect(catalogue.get_data()==images[3].get_data(),"gallery missing or doubling the pearl")
	for part in 2:
		var center=model[part+4]
		var present=_patch(images[3],center)
		var absent=_patch(bare,center)
		expect(present!=absent,"part did not touch its anchor")
		for mode in 4:
			var active=bool(mode&(1<<part))
			expect(_patch(images[mode],center)==(present if active else absent),"incorrect part state")
	app.proof_mode=-4

func _survey():
	app._motion=false
	vp.size=Vector2i(1600,900)
	app.size=vp.size
	var sheet=Image.create(1200 if only_key.is_empty() else 300,300*selected.size(),false,Image.FORMAT_RGBA8)
	for row in selected.size():
		var region=selected[row]
		for index in 4:
			app.survey=[11+region,100+2*region,101+2*region,11+region][index]
			app.survey_phase=2 if index==3 else 1
			if not only_key.is_empty() and Plates.key(app.survey,app.survey_phase)!=only_key:continue
			tracking="guide %d.%d"%[app.survey,app.survey_phase]
			var img=await _frame(true)
			_actual_sheet(app.survey,app.survey_phase)
			sheet.blit_rect(img,Rect2i(0,0,300,300),Vector2i(index if only_key.is_empty() else 0,row)*300)
			if app.survey==16 and Plates.single(16,app.survey_phase):await _detached_images()
	_save(sheet,"guides")
	app.survey=-1
	app._motion=true

func _check_drake(id:int,phase:int):
	if id not in [110,111] or not Plates.single(id,phase):return
	var model=Plates.marks(id,phase)
	if model.size()!=4:return
	var actor=app.board._actor_pose.target
	var viewport=Rect2(0,145,app.w,435)
	for i in 4:
		var point=actor.root*Rig.mark(actor.box,model[i])
		expect(viewport.has_point(point),"landmark clipped "+str(i))
		if i in [1,2]:
			var hover=app.at(point*app.zoom+app.offset)
			expect(hover and hover[1]=="aim" and hover[2]==0,"missed keeper body "+str(i))
		if i==0:expect(point.is_equal_approx(Rig.socket(actor,"dragon",0)),"breath outside jaws")
		if i==1:expect(point.is_equal_approx(app.board._aim.destination(0,actor.body)),"impact away from torso")
		if i==2:expect(point.is_equal_approx(actor.alt),"weapon effect adrift")

func _arena(id:int,phase:int,courier:int=-1):
	tracking="%s_%d_%d"%[tag,id,phase]
	if courier>=0:tracking+="_hero"+str(courier)
	var sector=Plates.sea(id)
	app.screen="run"
	app.modal=""
	app.crew=courier if courier>=0 else (sector+1)%4
	app.v.start(app.crew,1,8277)
	app.v.d.chapter=1+floori(sector*.5)
	app.v._depart(sector)
	app.v._battle(id,false)
	app.enter_stage()
	app._transition=0.
	app.selected=-1
	var f=app.fight
	await _frame()
	if phase==2:
		f.s.phase=2
		f.s.plan=f.Foes.sequence(f.s,2,1)
		f.s.foe_hp=floori(f.s.foe_max*.45)
		f._previews.clear()
		app.board._curtain.phase(f.view(),app.t)
		app.t+=Curtain.DELAY
	app.t+=.48
	var intro=await _frame(true)
	expect(app.board._curtain.active(app.t),"intro not active")
	_actual_sheet(id,phase)
	if id<100 or courier==0:_save(intro,tracking+"_enter")
	app.board.skip_intro(app.t)
	app.t+=2.4
	await _frame()
	await _frame()
	var field=await _frame(true)
	_actual_sheet(id,phase)
	_save(field,tracking+"_field")
	_inspect_labels(id,phase)
	_check_drake(id,phase)
	for h in app.hits:
		var active=app.at(h[0].get_center()*app.zoom+app.offset)
		expect(active and active[1]==h[1] and active[2]==h[2],"blocked "+str(h))
	var marks=Plates.marks(id,phase)
	if marks.size()==6:
		for index in [1,2]:
			var point=app.board._aim.slots[index].aim
			var aim=app.at(point*app.zoom+app.offset)
			expect(aim and aim[1]=="aim" and aim[2]==index,"missed mechanism "+str(index))
	if id==13 or (id==16 and Plates.single(id,phase)):
		# Include a long idle and both halves of the oscillation before the
		# first strike. Each screenshot uses the real pointer hit rectangles.
		for i in 24:
			app.t+=.29
			await _frame()
			_inspect_labels(id,phase)
	var old=f.view().duplicate(true)
	expect(f.end_turn(),"no real foe order")
	app.board.feedback(old,f.view(),"end",app.t,-1)
	var at=app.t
	var checkpoint=f.save_data().duplicate(true)
	var proof=sector==5 and (selected.size()==1 and courier<=0)
	var moments=[.057,.104,.129,.151,.177,.202,.228,.247,.26,.275,.306,.34] if proof else [.07,.108,.177,.26,.316,.51]
	# 两种屏幕在同一片逻辑战场取景。
	var view=Rect2i((app.offset+Vector2(150,171)*app.zoom).round(),(Vector2(1160,311)*app.zoom).round())
	var cell=Vector2i(790,212)
	expect(not app.portrait and Rect2i(Vector2i.ZERO,vp.size).encloses(view),"invalid landscape action crop")
	var grid:Image
	if proof:grid=Image.create(cell.x*2,cell.y*6,false,Image.FORMAT_RGBA8)
	for frame in moments.size():
		var elapsed=moments[frame]
		app.t=at+elapsed
		var combat=await _frame(proof or elapsed==.177)
		_inspect_labels(id,phase)
		_check_drake(id,phase)
		if elapsed==.177:_save(combat,tracking+"_act")
		if proof:
			var shot=combat.get_region(view)
			if shot.get_size()!=cell:shot.resize(cell.x,cell.y,Image.INTERPOLATE_BILINEAR)
			grid.blit_rect(shot,Rect2i(Vector2i.ZERO,cell),Vector2i(frame%2,frame>>1)*cell)
		expect(f.save_data()==checkpoint,"presentation mutated a turn")
	if proof:_save(grid,tracking+"_breath")

func _opera_response():
	# Use the exact C2.8 response bookmark. This ensures the response panel,
	# actor and hit boxes are all present when the original clicks are tested.
	tracking=tag+"_mask_response"
	var bookmark=load("res://tests/route_bookmark.gd")
	var scene=bookmark.open("C2.8")
	expect(not scene.is_empty(),"missing checkpoint")
	if scene.is_empty():return
	for i in 22:expect(bookmark.move(scene.fight,scene.keys[i]),"checkpoint diverged")
	app.release_pointer()
	app.intercepts.reset()
	app.intel.clear()
	app._battle_result={}
	app._transition=-1.
	app._until=0.
	app.selected=-1
	app.modal=""
	app.screen="run"
	app.v=scene.voyage
	app.fight=scene.fight
	app.crew=app.v.d.hero
	app.board=preload("res://scripts/battle_view.gd").new()
	var before=app.fight.view()
	expect(before.enemy==13 and before.phase==2 and before.intercept.can_send,"wrong position")
	await _frame()
	await _frame()
	app.act("intercept")
	var display=await _frame(true)
	expect(app.intercepts.armed,"response did not open")
	_save(display,tracking)
	var points=[Vector2(1080,413)*app.zoom+app.offset,Vector2(1269,398)*app.zoom+app.offset]
	for i in 2:
		app.intercepts.proposal=2-i
		app.aim_hover=i+1
		for j in 6:
			app.t+=.29
			await _frame()
			var coord=points[i]
			expect(app._aim_at(coord)==i+1,"mask regression "+str(coord))
			expect(app.board._aim.focus==app.intercepts.recipient(before),"response lost its selected recipient")
			_inspect_labels(13,2)
			if j==0:_save(await _frame(true),tracking+"_focus_"+str(2-i))
	app.aim_hover=-1
	app.intercepts.reset()
	expect(app.fight.view()==before,"hover changed a battle result")

func _start():
	var args=OS.get_cmdline_user_args()
	var candidate:Texture2D
	if args.size()>1:
		if args[1] in Plates.DRAGON_KEYS:
			selected=[5]
			only_key=args[1]
		for field in args[1].split(","):
			if field.is_valid_int() and int(field) in range(6) and int(field) not in selected:selected.append(int(field))
	if selected.is_empty():selected=range(6)
	if not only_key.is_empty() and args.size()<=2 and not ResourceLoader.exists("res://assets/art/"+only_key+".webp"):
		printerr("Missing portrait: ",only_key)
		quit(2)
		return
	if args.size()>2:
		if selected.size()!=1:
			printerr("Specify one sector with the candidate sheet")
			quit(2)
			return
		if 5 in selected and only_key.is_empty():
			printerr("Select the individual dragon by name: ",Plates.DRAGON_KEYS)
			quit(2)
			return
		atlas=Image.load_from_file(args[2])
		if not atlas or atlas.is_empty():
			printerr("Candidate not readable")
			quit(2)
			return
		print("Previewing a local candidate, not the installed sheet")
		candidate_mode=true
		current_sea=selected[0]
		current_key=only_key if not only_key.is_empty() else "head%d"%current_sea
		Plates._ready_sheets[current_key]=true
		if DisplayServer.get_name()!="headless":
			atlas.generate_mipmaps()
			candidate=ImageTexture.create_from_image(atlas)
	for id in Order:
		if Plates.sea(id) not in selected:continue
		for phase in [1,2]:
			if not only_key.is_empty() and Plates.key(id,phase)!=only_key:continue
			_marks(id,phase)
	atlas=null
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		folder=args[0]
		DirAccess.make_dir_recursive_absolute(folder)
		vp=SubViewport.new()
		vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		vp.size=Vector2i(1600,900)
		root.add_child(vp)
		app=Booth.new()
		app.candidate_key=current_key
		app.candidate=candidate
		vp.add_child(app)
		app.t=timer
		app.set_process(false)
		app.set_process_input(false)
		await _survey()
		for display in DISPLAY_SIZES:
			tag=display
			vp.size=DISPLAY_SIZES[display]
			app.size=vp.size
			app._touch_mode=false
			for id in Order:
				if Plates.sea(id) not in selected:continue
				for phase in [1,2]:
					if not only_key.is_empty() and Plates.key(id,phase)!=only_key:continue
					if not only_key.is_empty() and id in [110,111]:
						for h in 4:await _arena(id,phase,h)
					else:await _arena(id,phase)
			if 2 in selected and not candidate_mode:await _opera_response()
		vp.queue_free()
		await process_frame
	print("Keeper review: %d checks, %d frames, %d captures, %d failures. Missing atlas fallback %s"%[checks,frames,captures,failures,skipped])
	quit(int(failures>0))
