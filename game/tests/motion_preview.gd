extends SceneTree
## Native visual acceptance. Use a real renderer and pass a local output
## directory after --. "quick" skips the full enemy pass, "heroes" renders
## just the wide contact sheets while tuning seams and timing. For example:
## godot --path game --audio-driver Dummy --script res://tests/motion_preview.gd -- D:/motion quick
const Board=preload("res://scripts/battle_view.gd")
const Form=preload("res://scripts/formation.gd")
const Rig=preload("res://scripts/combat_pose.gd")
const HD=preload("res://scripts/hd_stage.gd")
const Score=preload("res://scripts/score.gd")
class Stage extends "res://scripts/main.gd":
	func _ready():
		init_canvas()
		v=preload("res://scripts/voyage.gd").new()
		fight=preload("res://scripts/fight.gd").new()
		cards=preload("res://scripts/cards_view.gd").new()
		hd=HD.new()
		set_process(false)
		set_process_input(false)
	func _draw():
		begin_canvas()
		board.paint(self,fight,-1)
	func _exit_tree():pass

var stage
var vp
var path=""
var mode=""
var frames=0
var checks=0
var errors=0
var base=10.
var prefix="w_"
var focus=""
var portrait=false

func _initialize():call_deferred("_run")
func check(ok:bool,why:String):
	checks+=1
	if not ok:
		errors+=1
		if errors<16:printerr("FAIL ",prefix,focus," ",why)

func _frame(age:float,snap:bool=false):
	stage.t=base+age
	stage.queue_redraw()
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	frames+=1
	var bounds=Rect2(0,0,stage.w,stage.h)
	check(not stage.hits.is_empty(),"playfield controls missing")
	for control in stage.hits:check(bounds.encloses(control[0]),"offscreen control")
	if snap:return vp.get_texture().get_image()
	return null

func _setup(hero:int,id:int,team:bool=false,phase:int=1):
	stage._motion=true
	stage.crew=hero
	stage.screen="run"
	stage.v.start(hero,1,12181+id)
	var z=0
	for sea in 6:
		if id in stage.book.foe_pool(sea)+stage.book.elite_pool(sea)+stage.book.boss_pool(sea):
			z=sea
			break
	var d=stage.v.d
	d.map_id=z
	d.stage="battle"
	d.chapter=1+floori(z*.5)
	if team:d.formation=Form.lineup(z,id,id in range(30,48))
	stage.fight.start(d,id,id in range(30,48),9021+id)
	var f=stage.fight
	if phase>1:
		f.s.phase=phase
		f.s.plan=f.Foes.sequence(f.s,phase,1)
		f.s.foe_hp=floori(f.s.foe_max*.45)
	if frames==0:stage.board=Board.new()
	stage.board._events.clear()
	stage.board._origins.clear()
	stage.board._cached_index=-1
	stage.board._cached_hand_rect=Rect2()
	stage.board._last_fight=f.get_instance_id()
	stage.board._enter_time=base-3.
	stage.board._curtain.enter(f.view(),base-3.,false)
	stage.t=base

func _action(name:String,slot:int=-1):
	# A small fixture for visual states only. Every resulting animation consumes
	# an actual Fight action, with a real animation event and normalized score.
	var f=stage.fight
	var who=f.s.hero
	var index=0
	var tag="play"
	match name:
		"guard","end","break":
			if name=="guard":f.s.block=50
			if name=="break":f.s.block=3
			tag="end"
			index=-1
		"ink":
			f.s.resource=50
			tag="end"
			index=-1
		"part":
			check(f.aim(1),"aim at part")
			f.s.hand[0]="0_49+"
		"mail":tag="mail"
		"branch":
			f.s.resource=[2,3,4,1][who]
			f.s.cargo=17 if who==1 else 0
			f.s.dream=18 if who==2 else 0
			f.s.luck=3 if who==3 else 0
			index=slot if slot>=0 else [0,1,1,2][who]
			if who==1:
				f.s.hp-=7
				f.s.block=10
			if who==3 and index<2:
				for card in stage.book.ids(3):
					if int(stage.book.card(card).cost>0)==index:
						f.s.draw=[card]
						break
			tag="art"
		"play","combo":
			f.s.hand[0]="%d_00"%who
			if slot>=0:check(f.aim(slot),"chosen target")
			if name=="combo":f.s.stamps=[0,0]
		"tide":
			f.s.hand[0]="%d_00"%who
			f.s.tide=2
			f.s.stamps=[0,0]
	f._previews.clear()
	var old=f.view().duplicate(true)
	var ok=false
	match tag:
		"play":ok=f.play(index)
		"art":ok=f.ability(index)
		"end":ok=f.end_turn()
		"mail":ok=f.mail(index)
	check(ok,"legal "+name)
	stage.board.feedback(old,f.view(),tag,base,index)
	return stage.board._events.back()

func _save(image:Image,name:String):
	check(image.save_png(path+"/"+prefix+name+".png")==OK,"write "+name)

func _paste(sheet:Image,img:Image,box:Rect2,cell:Vector2i,col:int,row:int):
	var src=Rect2i((stage.offset+box.position*stage.zoom).round(),(box.size*stage.zoom).round())
	var clip=img.get_region(src)
	clip.resize(cell.x,cell.y,Image.INTERPOLATE_BILINEAR)
	sheet.blit_rect(clip,Rect2i(Vector2i.ZERO,cell),Vector2i(col*cell.x,row*cell.y))

func _heroes():
	var cell=Vector2i(330,294)
	var idle=Image.create(5*cell.x,4*cell.y,false,Image.FORMAT_RGB8)
	var swing=Image.create(5*cell.x,4*cell.y,false,Image.FORMAT_RGB8)
	var cantrip=Image.create(5*cell.x,4*cell.y,false,Image.FORMAT_RGB8)
	idle.convert(Image.FORMAT_RGBA8)
	swing.convert(Image.FORMAT_RGBA8)
	cantrip.convert(Image.FORMAT_RGBA8)
	for h in 4:
		focus="courier "+str(h)
		var box=Rect2(2,379,356,317) if portrait else Rect2(217,194,398,355)
		for a in 3:
			_setup(h,8)
			if a>0:_action("combo" if a==1 else "branch")
			var ticks=[[0.,.45,.94,1.5,2.07],[0.,.081,.156,.24,.441],[0.,.079,.154,.22,.37]][a]
			var sheet=[idle,swing,cantrip][a]
			var original=stage.fight.save_data()
			for i in ticks.size():
				var im=await _frame(ticks[i],true)
				_paste(sheet,im,box,cell,i,h)
				if i==2 and a>0:_save(im,"strike"+str(h)+"_"+str(a))
			check(stage.fight.save_data()==original,"no visual side effects")
	_save(idle,"breath")
	_save(swing,"contact")
	_save(cantrip,"ability")

func _branches():
	var cell=Vector2i(344,288)
	var sheet=Image.create(cell.x*3,cell.y*4,false,Image.FORMAT_RGBA8)
	var box=Rect2(3,365,399,334) if portrait else Rect2(218,188,442,370)
	for h in 4:
		for option in 3:
			focus="branch %d/%d"%[h,option]
			_setup(h,8)
			var evt=_action("branch",option)
			check(evt.branch==option and evt.hit_time==Score.ART_HIT,"technique timing")
			for t in [.078,.137,.193,.22,.287,.425]:
				var capture=([.193,.22,.193] if h!=3 else [.287,.287,.137])[option]
				var im=await _frame(t,t==capture)
				if t==capture:_paste(sheet,im,box,cell,option,h)
	_save(sheet,"branches")

func _still():
	# Inspect exactly the field, without deck counters or overlaid notices.
	var scene=Rect2i(8,314,884,378) if portrait else Rect2i(26,202,1548,318)
	for h in 4:
		focus="motion reduced "+str(h)
		_setup(h,[8,30,12,105][h],h==1,2 if h>1 else 1)
		stage._motion=false
		await _frame(0.)
		await _frame(.17)
		var a=await _frame(.42,true)
		var b=await _frame(2.74,true)
		var same=a.get_region(scene).get_data()==b.get_region(scene).get_data()
		check(same,"field shifted while motion disabled")
		if not same:
			_save(a,"still_a_"+str(h))
			_save(b,"still_b_"+str(h))

func _reel(name:String,h:int,id:int,tag:String,ages:Array,team:bool=false,slot:int=-1):
	focus=name
	_setup(h,id,team)
	var evt=_action(tag,slot)
	var scene=Rect2(0,220,900,493) if portrait else Rect2(72,181,1456,408)
	var cell=Vector2i(685,375) if portrait else Vector2i(795,223)
	var sheet=Image.create(cell.x*2,cell.y*ceili(ages.size()*.5),false,Image.FORMAT_RGBA8)
	for i in ages.size():
		var im=await _frame(ages[i],true)
		_paste(sheet,im,scene,cell,i%2,floori(i*.5))
		if i==2:_save(im,"scene_"+name)
	_save(sheet,name)
	if tag=="part":check(evt.changes.any(func(c):return c.part and c.down),"component destroyed")
	if team and tag=="end":check(evt.voices.size()==3,"three timed actors")

func _matrix():
	var atlas=Image.create(6*266,10*250,false,Image.FORMAT_RGBA8)
	var idle=Image.create(6*266,10*250,false,Image.FORMAT_RGBA8)
	var ix=0
	for id in stage.book.enemy_ids():
		focus="actor "+str(id)
		_setup(id%4,id)
		var boss=stage.book.is_boss(id)
		var elite=id in range(30,48)
		var box=stage.board._character_positions(stage,862 if portrait else 590,boss,elite,stage.fight.view())[1].grow(13.)
		var base_frame=await _frame(-.72,true)
		_paste(idle,base_frame,box,Vector2i(266,250),ix%6,floori(ix/6.))
		var evt=_action("end")
		var checkpoint=stage.fight.save_data()
		for t in [.032,.090,.155,.196,.255,.296,.418,.61]:
			var im=await _frame(t,t==.196)
			if t==.196:_paste(atlas,im,box,Vector2i(266,250),ix%6,floori(ix/6.))
		check(stage.fight.save_data()==checkpoint,"unchanged state")
		check(evt.hit_time==Score.FOE_HIT,"strike timing")
		ix+=1
	_save(idle,"visitors")
	_save(atlas,"attacking")

func _second_forms():
	var sheet=Image.create(6*263,6*249,false,Image.FORMAT_RGBA8)
	for id in range(11,17):
		focus="boss %d"%id
		_setup(id%4,id,false,2)
		var box=stage.board._character_positions(stage,862 if portrait else 590,true,false,stage.fight.view())[1].grow(15.)
		_action("end")
		var ages=[.001,.085,.140,.196,.26,.517]
		for i in ages.size():
			var im=await _frame(ages[i],true)
			_paste(sheet,im,box,Vector2i(263,249),i,id-11)
	_save(sheet,"forms")

func _run():
	var argv=OS.get_cmdline_user_args()
	if argv.is_empty():
		printerr("Choose an output directory after --")
		quit(1)
		return
	path=argv[0]
	mode=argv[1] if argv.size()>1 else ""
	DirAccess.make_dir_recursive_absolute(path)
	vp=SubViewport.new()
	vp.size=Vector2i(1600,900)
	vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	stage=Stage.new()
	vp.add_child(stage)
	for size in [Vector2i(1600,900),Vector2i(900,1600)]:
		portrait=size.x<size.y
		prefix="p_" if portrait else "w_"
		vp.size=size
		stage.size=size
		await _still()
		await _heroes()
		await _branches()
		if mode=="heroes":break
		await _reel("team",2,30,"end",[.005,.091,.178,.260,.321,.35,.408,.441,.518,.735],true)
		await _reel("cover",1,30,"guard",[.09,.20,.26,.35,.44,.52],true)
		await _reel("switch",0,30,"combo",[.01,.085,.151,.24,.30,.42],true,2)
		await _reel("shatter",0,11,"part",[.009,.07,.13,.16,.219,.301,.40,.55])
		await _reel("deflect",1,12,"break",[.09,.159,.26,.303,.374,.44,.50,.62])
		await _reel("envelope",3,8,"mail",[.04,.13,.19,.23,.32,.42])
		if mode!="quick":
			await _matrix()
			await _second_forms()
		print(prefix," reviewed ",frames," cumulative frames")
	print("Motion preview: ",frames," frames, ",checks," checks, ",errors," failures.")
	vp.queue_free()
	await process_frame
	quit(int(errors>0))
