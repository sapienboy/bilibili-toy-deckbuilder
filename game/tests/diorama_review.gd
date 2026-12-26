extends SceneTree
## 战斗空间校样。-- 后可传输出目录，--short 仅采钟庭、普通战和三敌的桌面与横握手机画面。
## 测试直接指定海域、参战者和站位，不代表实际航路。存档仅在内存中使用。
const Formation=preload("res://scripts/formation.gd")
const Fight=preload("res://scripts/fight.gd")
const SEED=8277
class Proof extends "res://scripts/main.gd":
	func _read(path):return {"muted":true} if path==SETTINGS else {}
	func _write(_path,_data):return true
	func _erase_backup():pass

var vp:SubViewport
var p:Proof
var output=""
var prefix=""
var touch=false
var spot=""
var frames=0
var saved=0
var checks=0
var errors=0

func _initialize():
	call_deferred("run")

func check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		errors+=1
		if errors<=12:printerr("FAIL ",spot," ",why)
	return ok

func frame(delta:float=.06):
	p.t+=delta
	p.queue_redraw()
	await RenderingServer.frame_post_draw
	frames+=1

func field()->Rect2:
	return Rect2(0,70,p.w,520)

func picture_ok(image:Image,area:Rect2)->bool:
	# 单独检查战场，不让下方明亮的手牌掩盖黑屏或未清除的纯色帧。
	var lit=0
	var dark=1.
	var bright=0.
	for y in 12:
		for x in 24:
			var point=area.position+area.size*Vector2((x+.5)/24.,(y+.5)/12.)
			var color=image.get_pixelv(Vector2i(point))
			var value=color.get_luminance()*color.a
			if value>.035:lit+=1
			dark=minf(dark,value)
			bright=maxf(bright,value)
	return lit>100 and bright-dark>.12

func capture(tag:String):
	spot=prefix+tag
	var state=p.fight.save_data()
	await frame()
	check(p.fight.s==state,"取帧影响结算")
	check(not p.portrait and p.w==1600 and p.h==900,"战斗空间未使用横屏坐标")
	var image=vp.get_texture().get_image()
	if not check(not image.is_empty() and image.get_size()==vp.size,"取帧尺寸不符"):return
	var area=field()
	check(picture_ok(image,Rect2(area.position*p.zoom+p.offset,area.size*p.zoom)),"战场全黑或纯色")
	check(p.hd!=null and p.hd.running and p.hd.vp.size.x>0 and p.hd.vp.size.y>0,"立体场景未就绪")
	if output!="":
		if check(image.save_png(output.path_join(spot+".png"))==OK,"校样写入失败"):saved+=1
	var bounds=Rect2(0,0,p.w,p.h)
	var hands={}
	for h in p.hits:
		if h[1]=="hand":hands[h[2]]=true
		var top=p.at(h[0].get_center()*p.zoom+p.offset)
		check(bounds.encloses(h[0]) and top and top[1]==h[1] and top[2]==h[2],"控件越界或遮挡 "+str(h))
	check(hands.size()==state.hand.size() and p.hits.any(func(h):return h[1]=="end"),"手牌或结束回合按钮缺失")
	var aim=p.board._aim
	check(aim.locked==p.fight.s.target and aim.slots.size()==1+p.fight.s.sides.size(),"锁定与目标不一致")
	var poses=p.board._actor_pose
	if not check(poses.has_all(["player","target"]),"登场未结束或角色缺失"):return
	check(area.has_point(poses.player.body) and area.has_point(poses.target.body),"角色受击点离开战场")
	check(poses.player.body.x<poses.target.body.x,"敌我位置倒置")
	check(aim.focus in range(aim.slots.size()) and aim.slots[aim.focus].live,"无有效焦点")
	for slot in aim.slots:
		check(area.has_point(slot.aim) and not slot.hits.is_empty(),"目标离开战场 "+str(slot.i))
		check(p.hits.any(func(h):return h[1]=="aim" and h[2]==slot.i),"目标点击区丢失 "+str(slot.i))
		if slot.i>0:check(p._aim_at(slot.aim*p.zoom+p.offset)==slot.i,"画中目标与判定偏移 "+str(slot.i))

func settle():
	await frame()
	p.board.skip_intro(p.t+.1)
	await frame(2.4)
	await frame()
	await frame()

func arena(zone:int,id:int,hero:int,tag:String,party:bool=false,motion:bool=true):
	spot=prefix+tag
	p.release_pointer()
	p._modal_stack.clear()
	p._battle_result={}
	p._flash_until=-1
	p._motion=motion
	p._touch_mode=touch
	p.screen="run"
	p.crew=hero
	p.modal=""
	p.t=10.
	p.v.start(hero,1,SEED)
	var d=p.v.d
	d.map_id=zone
	d.chapter=1+floori(zone/2.)
	d.stage="battle"
	var elite=id in range(30,48)
	d.page={"kind":"battle","enemy":id,"elite":elite,"battle_seed":SEED+zone*100+id}
	if party:d.page.formation=Formation.lineup(zone,id,elite)
	p.enter_stage()
	await settle()
	check(p.fight.s.enemy==id and p.fight.s.hero==hero and p.v.d.map_id==zone,"战斗定位错误")
	check(p.fight.s.phase==1 and p.board._aim.group==party,"阵型或首幕有误")
	await capture(tag)

func second(tag:String):
	# 将守门人放到半血，走正式回合交接。部位保持完好，用来检查两幕的落点。
	p.fight._damage(ceili(p.fight.s.foe_hp*.5),true,0)
	p.act("end")
	await frame(3.5)
	await frame()
	check(p.fight.s.phase==2 and p.fight.s.pturn==1,"未进入第二幕")
	await capture(tag)

func pointer(point:Vector2,drag:bool,down:bool=false):
	var e
	if touch:
		e=InputEventScreenDrag.new() if drag else InputEventScreenTouch.new()
		e.index=1
	else:
		e=InputEventMouseMotion.new() if drag else InputEventMouseButton.new()
		if drag:e.button_mask=MOUSE_BUTTON_MASK_LEFT
		else:e.button_index=MOUSE_BUTTON_LEFT
	e.position=point
	if not drag:e.pressed=down
	vp.push_input(e,true)

func target(index:int,tag:String):
	var aim=p.board._aim
	if not check(index in range(aim.slots.size()),"缺少瞄准目标"):return
	var point=aim.slots[index].aim*p.zoom+p.offset
	var hand=p.hits.filter(func(h):return h[1]=="hand" and h[2]==0)
	if not check(not hand.is_empty(),"首张手牌不可拖"):return
	var start=hand[0][0].get_center()*p.zoom+p.offset
	var before=p.fight.save_data()
	pointer(start,false,true)
	pointer(point,true)
	await capture(tag+"_drag")
	check(p.lifting and p.aim_hover==index and p.board._aim.focus==index,"瞄准边光与落点不符")
	pointer(start,true)
	pointer(start,false)
	await frame()
	check(not p.lifting and before==p.fight.save_data(),"拖回取消改变战斗")
	point=p.board._aim.slots[index].aim*p.zoom+p.offset
	pointer(point,false,true)
	pointer(point,false)
	await capture(tag+"_lock")
	check(p.fight.s.target==index and p.board._aim.locked==index,"选中目标未锁定")

func resume():
	var snapshot=p.fight.save_data()
	var copy=Fight.new()
	if not check(copy.load_data(JSON.parse_string(JSON.stringify(snapshot))),"战斗存档回读失败"):return
	p.screen="home"
	await frame()
	check(not p.hd.running,"离开战斗后场景仍在渲染")
	if not check(p._resume_world({"voyage":p.v,"fight":copy,"seconds":0}),"重进失败"):return
	await settle()
	await capture("clock_resume")
	check(p.fight.save_data()==snapshot,"重进改变手牌、部位或锁定")
	p._motion=false
	await settle()
	await capture("clock_quiet")
	var still=p.hd.cam.global_transform
	var actor=p.board._actor_pose.player.body
	await frame(.85)
	check(p.hd.cam.global_transform.is_equal_approx(still) and p.board._actor_pose.player.body.is_equal_approx(actor),"低动效下相机或主角仍在晃动")

func suite(brief:bool):
	await arena(3,14,1,"clock_1_a")
	if not brief:
		await second("clock_1_b")
		await target(1,"clock")
		await resume()
	await arena(0,0,1,"sea_0_normal")
	await arena(3,39,1,"clock_trio",true)
	if brief:return
	await target(2,"trio")
	await arena(2,5,2,"theatre_pair",true)
	await target(1,"pair")
	for zone in 6:
		if zone!=0:await arena(zone,[0,19,20,10,24,27][zone],zone%4,"sea_%d_normal"%zone)
		if zone==3:continue
		await arena(zone,11+zone,(zone+1)%4,"sea_%d_keeper"%zone)
		if zone==5:
			await target(1,"dragon_scale")
			await second("dragon_b")
			await target(2,"dragon_pearl")
	for hero in [0,2,3]:
		await arena(3,14,hero,"clock_%d_a"%hero)
		await second("clock_%d_b"%hero)

func run():
	if DisplayServer.get_name()=="headless":
		printerr("战斗校样需要真实渲染")
		quit(2)
		return
	var args=OS.get_cmdline_user_args()
	if args.size() and not args[0].begins_with("--"):output=args[0]
	if output!="":check(DirAccess.make_dir_recursive_absolute(output)==OK,"无法创建输出目录")
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.size=Vector2i(1600,900)
	root.add_child(vp)
	p=Proof.new()
	vp.add_child(p)
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for dim in [Vector2i(1600,900),Vector2i(844,390)]:
		vp.size=dim
		p.size=dim
		touch=dim==Vector2i(844,390)
		prefix="phone_" if touch else "wide_"
		await suite("--short" in args)
	vp.queue_free()
	await process_frame
	print("战斗空间 ",frames," 帧，校样 ",saved," 张，",checks," 项，",errors," 失败")
	quit(int(errors>0))
