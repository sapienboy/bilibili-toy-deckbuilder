extends SceneTree
## K 线天海龙实战。用正常渲染器运行，-- 后可选一处绝对截图目录。
## 所有行动都来自同一航程，临时存档仅经过内存 JSON，不读取或覆盖玩家进度。
const Route=preload("res://tests/route_bookmark.gd")
const Plates=preload("res://scripts/boss_plates.gd")
const Stage=preload("res://scripts/stagecraft.gd")
const Fight=preload("res://tests/archived_fight.gd")
const Voyage=preload("res://tests/archived_voyage.gd")
const Board=preload("res://scripts/battle_view.gd")
const HAND=Route.Review.HAND
# The archived itinerary took a retired action late in phase two. Exercise
# the printed-face route and a reproducible body-only line in the live client.
const CONTROL="cdcbcaca2ddabaab.eb3ee.dbaee.ba.bba2abb.baa3cac.daacca.a"
const SIZES={"wide":Vector2i(1920,1080),"qhd":Vector2i(2560,1440)}
# 轮次、阶段、锁定槽、天海龙 / 逆鳞 / 龙珠的生命。数字包含选目标、战技与停手。
const STOPS={
	0:[1,1,0,372,33,29],
	4:[1,1,2,372,33,22],
	5:[1,1,0,356,33,0],
	19:[2,1,1,351,3,0],
	20:[2,1,0,345,0,0],
	35:[4,1,0,112,0,0],
	36:[5,2,0,112,0,0]
}
const SAVES=[0,5,20,36]
const KEYS={1:"drake16",2:"drake16b"}
# 同档只破其一时保留主线出牌顺序，略过另一处选择，到真实击败为止。
# [觉醒步数，觉醒时三处生命，结算]。control 是原先只攻本体的分支。
const ALTERNATIVES={
	"control":[29,[146,33,29],[37,8,45,2,2,[0,33,29]]],
	"scale":[28,[170,0,29],[58,6,35,4,2,[0,0,29]]],
	"pearl":[28,[161,33,0],[62,5,30,2,2,[0,33,0]]]
}
# 其余五海同档走到换幕。依次不破、只破第一处、只破第二处、两处均破。
# 前面步骤用公开战斗指令，最后一次停手交给战场，检查真正绘出的说明。
const COASTS={
	"A1.8":["Baa3b.b2a.ab2b.","<Baa3b.b2a.ab2b>.",">Baa3b.b2a.ab2b<.",">Baa<3b.b2a.ab2b."],
	"C1.8":["daB1a.ada1.b3eac.","<daB1a.ada1.b3eac.",">daB1a.ada1.b3eac.",">daB1a<.ada1.b3eac."],
	"C2.8":["eAc2bc.bba2.","<eAc2bc.bba2.cd2beb>.",">eAc2bc.bba2.cd2beb<.",">eAc2<bc.bba2.cd2beb."],
	"F2.8":["aac1.aa2a.ccd2.1db.","<aac1.aa2a.ccd2.1db.ab3c.",">aac1.aa2a.ccd2.1db.ab3c.",">aac1.aa<2a.ccd2.1db.ab3c."],
	"A3.8":["cb2ab.fbc.","<cb2ab.fbc.",">cb2ab.fbc.",">c<b2ab.fbc.c2eb."]
}

class Battlefield extends "res://tests/archived_post.gd":
	var checkpoint={}
	var requested=[]
	var drawn_parts={}
	var caption_text=[]

	func _read(path):
		if path==SETTINGS:return {"muted":true}
		return checkpoint.duplicate(true) if path==SLOT else {}

	func _write(path,data):
		if path==SLOT:checkpoint=JSON.parse_string(JSON.stringify(data,"",false,true))

	func _erase_backup():pass

	func begin_canvas():
		super.begin_canvas()
		mouse=Vector2(-999,-999)

	func _draw():
		requested.clear()
		caption_text.clear()
		drawn_parts.clear()
		super._draw()

	func wrap(r:Rect2,text:String,fs:float,color:Color,align:int=0,bold:bool=false):
		caption_text.append(text)
		super.wrap(r,text,fs,color,align,bold)

	func _tex(key:String):
		if key.begins_with("drake") or key=="head5":requested.append(key)
		return super._tex(key)

	# 记录实际发给画布的部件纹理和中心。两幕独立核对，同一部件每帧只画一次。
	@warning_ignore("native_method_override")
	func draw_texture_rect(texture:Texture2D,rect:Rect2,tile:bool,tint:Color=Color.WHITE,transpose:bool=false):
		for key in ["@tide_pearl_1","@tide_pearl_2","@tide_scale_1","@tide_scale_2"]:
			if texture!=null and textures.get(key)==texture:
				if not drawn_parts.has(key):drawn_parts[key]=[]
				drawn_parts[key].append(rect.get_center())
				break
		super.draw_texture_rect(texture,rect,tile,tint,transpose)

# 同一帧同一底色。左边走正常首领分派，右边直接画同一个体图，跳过所有挂件。
# 两幅画均不改战斗数据。用像素对照确认光晕、轨道、鳞片没有留在击碎位置。
class Pair extends "res://scripts/canvas.gd":
	const BOX=Rect2(100,100,600,600)
	const SHIFT=Vector2(800,0)
	const BG=Color("132239")
	var scene=Stage.new()
	var state={}
	var bare_ok=false
	func _draw():
		if state.is_empty():return
		draw_rect(Rect2(Vector2.ZERO,size),BG)
		scene.actor(self,BOX,state,.53 if _motion else 0.)
		bare_ok=Plates.paint(self,Rect2(BOX.position+SHIFT,BOX.size),16,state.phase)

var app:Battlefield
var field:SubViewport
var pair:Pair
var proof:SubViewport
var out=""
var mode=""
var step=0
var failures=0
var checks=0
var saves=0
var photos=0
var ready={}
var photos_seen={}
var alternatives_seen={}
var warnings_seen={}
var cycle_checks=0

func _initialize():
	call_deferred("_run")

func check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		if failures<=25:printerr("FAIL ",mode," #",step," ",why)
	return ok

func _run():
	if DisplayServer.get_name()=="headless":
		printerr("需要真实渲染器，不能使用 --headless。")
		quit(2)
		return
	var args=OS.get_cmdline_user_args()
	if not args.is_empty():
		out=args[0]
		if not out.is_absolute_path() or out.begins_with("user://") or out.begins_with("res://") or DirAccess.make_dir_recursive_absolute(out)!=OK:
			printerr("无法创建截图目录 ",out)
			quit(2)
			return
	for phase in KEYS:
		var key=KEYS[phase]
		ready[phase]=Plates.single(16,phase) and Plates.key(16,phase)==key and Plates.marks(16,phase).size()>=6
		check(ready[phase],"第%d阶段独立图或部位锚点尚不可用，跳过该阶段截图，禁止用旧图替代 %s.webp"%[phase,key])
	field=SubViewport.new()
	field.size=SIZES.wide
	field.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(field)
	app=Battlefield.new()
	field.add_child(app)
	app.set_process(false)
	app.set_process_input(false)
	app.size=field.size
	app.t=3.
	proof=SubViewport.new()
	proof.size=Vector2i(1600,800)
	proof.render_target_update_mode=SubViewport.UPDATE_DISABLED
	root.add_child(proof)
	pair=Pair.new()
	proof.add_child(pair)
	pair.size=proof.size
	pair.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for style in SIZES:
		mode=style
		field.size=SIZES[style]
		app.size=field.size
		await process_frame
		await _journey()
	field.size=SIZES.wide
	app.size=field.size
	await process_frame
	if ready[1] and ready[2]:
		for key in ALTERNATIVES:
			mode=key
			await _journey(true)
		check(alternatives_seen.size()==ALTERNATIVES.size(),"未走全对照路线")
	await _coasts()
	check(warnings_seen.size()==24,"未覆盖六首领各四种部位状态")
	check(saves==SIZES.size()*SAVES.size()+alternatives_seen.size(),"缺少存读档复测")
	check(photos_seen.size()==SAVES.size(),"未完成两幕的挂件像素比对")
	print("Dragon K3.8  ",warnings_seen.size()," boss notices  ",checks," checks  ",saves," restores  ",cycle_checks," target changes  ",photos," captures  ",failures," failures")
	field.queue_free()
	proof.queue_free()
	await process_frame
	quit(int(failures>0))

func _install(voyage,oracle)->bool:
	app.release_pointer()
	app.intel.clear()
	app._modal_stack.clear()
	app._battle_result={}
	app._transition=-1
	app._until=0.
	app._flash_until=-1
	app.modal=""
	app.selected=-1
	app.screen="run"
	app.v=voyage
	app.crew=app.v.d.hero
	app.difficulty=app.v.d.difficulty
	app._motion=mode!="qhd"
	app._touch_mode=false
	app.board=Board.new()
	app.fight=Fight.new()
	if not check(app.fight.load_data(JSON.parse_string(JSON.stringify(oracle.save_data(),"",false,true))),"初始战斗读档失败"):return false
	app.t+=3.
	return true

func _journey(control:bool=false):
	step=0
	var trip=Route.open("K3.8")
	if not check(not trip.is_empty(),"K 航线无法重放"):return
	if not check(trip.voyage.info().battle_seed==474277020 and trip.keys.length()==49,"战斗种子或操作序列已变"):return
	var commands=Route.Review.STANDARD["K 3.8"][0]
	match mode:
		"control":commands=CONTROL
		"scale":commands=commands.replace(">","").left(46)
		"pearl":commands=commands.replace("<","").left(40)
	var oracle=trip.fight
	if not _install(trip.voyage,oracle):return
	if ready[1]:
		await _frame()
		app.board.skip_intro(app.t)
		await _settle()
	if not control:await _checkpoint(oracle.view())
	for i in commands.length():
		step=i+1
		var code=commands[i]
		var previous_phase=oracle.view().phase
		if not check(Route.move(oracle,code),"原序列失效 "+code):return
		app.t+=1.4
		_action(code)
		var w=app.fight.view()
		if not check(w==oracle.view(),"实战与固定序列分歧 "+code+"  "+str(w.log)):return
		if w.outcome=="":
			check(w.targets[w.target].alive,"锁定到已毁部位")
			for part in [1,2]:
				if not w.targets[part].alive:
					check(not app._aim(part,false) and app.fight.view()==w,"仍能改选已毁部位")
		var change=previous_phase!=w.phase
		if control:
			for i_part in [1,2]:
				var untouched=ALTERNATIVES[mode][1][i_part]
				if untouched:check(w.targets[i_part].hp==untouched,"对照路线误伤了另一处部件")
		if ready[w.phase]:
			if change and app._motion:
				await _cutin(w)
			if change or (not control and step in STOPS):
				await _settle()
			elif w.outcome=="":await _frame()
		if control and change:
			check(w.phase==2 and w.target==0 and step==ALTERNATIVES[mode][0],"对照路线未按预期换幕")
			await _checkpoint(w,true)
			alternatives_seen[mode]=true
		elif not control and step in STOPS:await _checkpoint(w)
	var result=app.fight.view()
	var final=[result.hp,result.turn,result.plays,result.clear_scales,result.phase,result.targets.map(func(part):return part.hp)]
	var expected=ALTERNATIVES[mode][2] if control else [60,6,35,3,2,[0,0,0]]
	check(result.outcome=="win" and final==expected,"最终击败或委托次数不符 "+str(final))
	print(mode,"  结算 ",final)

func _action(code:String):
	if code in "0<>":
		app.act("aim","0<>".find(code))
	elif code==".":
		app.act("end")
	elif code in "123":
		var index=int(code)-1
		if index<2:check("100%" in app.fight.ability_info().options[index].desc,"录像不应押不确定的牌")
		app.act("ability")
		app.t+=.21
		app.act("art",index)
	else:
		check(code in HAND,"不认识的牌位 "+code)
		app.act("hand",HAND.find(code))
		app.act("play")

func _frame():
	app.queue_redraw()
	await RenderingServer.frame_post_draw

func _settle():
	app.t+=2.1
	await _frame()
	await _frame()

func _capture(vp:SubViewport,name:String):
	if out=="":return
	var picture=vp.get_texture().get_image()
	if not check(picture!=null and not picture.is_empty(),"无画面 "+name):return
	if check(picture.save_png(out.path_join(mode+"_"+name+".png"))==OK,"保存截图失败 "+name):photos+=1

func _checkpoint(w:Dictionary,control:bool=false):
	var stats=[w.turn,w.phase,w.target]+w.targets.map(func(p):return p.hp)
	if control:check(stats.slice(3)==ALTERNATIVES[mode][1],"对照路线生命不符 "+str(stats))
	else:check(stats==STOPS[step],"轮次、阶段、目标或生命不符 "+str(stats))
	check(w.targets.map(func(p):return p.id)==[16,210,211],"目标槽位漂移")
	check(w.targets.map(func(p):return p.alive)==stats.slice(3).map(func(hp):return hp>0),"部件生死不符")
	if ready[w.phase]:
		_field_check(w)
		_capture(field,"%02d_field"%step)
		if control or (mode=="wide" and step in SAVES):
			await _pixels(w,false)
			await _pixels(w,true)
			if not control:photos_seen[step]=true
	if not control and step not in SAVES:return
	var page=app.v.info()
	app.save_run()
	var before=app._read(app.SLOT)
	# 实际左右切换目标，保证循环时跳过已毁对象，再恢复截取的原始状态。
	var live=[]
	for i in w.targets.size():
		if w.targets[i].alive:live.append(i)
	var at=live.find(w.target)
	for direction in [1,-1]:
		for n in live.size():
			at=posmod(at+direction,live.size())
			app._cycle_target(direction)
			check(app.fight.view().target==live[at],"循环瞄准进入了已毁部位或漏掉存活目标")
			cycle_checks+=1
	app._write(app.SLOT,before)
	app._checkpoint=app._read(app.SLOT)
	app._can_continue=app._valid_save(app._checkpoint)
	app.v=Voyage.new()
	app.fight=Fight.new()
	app.restore()
	if not check(app.v.info()==page and app.fight.view()==w,"读档恢复了挂件、改变目标或战斗进度"):return
	saves+=1
	if ready[w.phase]:
		await _frame()
		app.board.skip_intro(app.t)
		await _settle()
		_field_check(w)
		if step in [5,20,36] and mode=="wide":_capture(field,"%02d_restored"%step)
	print(mode," #",step,"  ",stats,"  ",w.log)

func _coasts():
	for tag in COASTS:
		var trip=Route.open(tag)
		if not check(not trip.is_empty(),"无法定位其他首领 "+tag):return
		for mask in 4:
			mode=tag+"_"+str(mask)
			var oracle=Fight.new()
			if not check(oracle.load_data(trip.fight.save_data().duplicate(true)),"其他首领开场恢复失败"):return
			var path=COASTS[tag][mask]
			for i in path.length()-1:
				step=i+1
				if not check(Route.move(oracle,path[i]),"其他首领序列无法重放 "+path):return
			var before=oracle.view()
			# 铜钟蟹神和戏偶女王单破时故意瞄准另一部位，换幕应仍说明本体。
			if before.enemy in [11,13] and mask in [1,2]:check(before.target==3-mask,"未锁定剩余部位")
			# 反伤也能让首领在停手后才跌到半血，需以实际结算为准。
			if not check(before.phase==1 and path.ends_with("."),"未到转阶段前的停手点"):return
			var v=Voyage.new()
			if not check(v.load_data(trip.voyage.save_data().duplicate(true)),"航程恢复失败"):return
			if not _install(v,oracle):return
			await _settle()
			step+=1
			_action(".")
			var w=app.fight.view()
			if not check(oracle.end_turn() and w==oracle.view() and w.phase==2,"战场未按序列换幕"):return
			check([w.targets[1].alive,w.targets[2].alive]==[(mask&1)==0,(mask&2)==0],"部位存活情况不符")
			await _cutin(w)

func _cutin(w:Dictionary):
	app.t+=Stage.DELAY+Stage.CHANGE*.49
	await _frame()
	check(app.board._curtain.active(app.t),"未捕获换幕")
	if w.enemy==16:_dispatch(w)
	_notice(w)
	_capture(field,"%02d_change"%step)

# 检查实际送进过场的文字，和当时的可打断条件、剩余护甲与部位状态对照。
func _notice(w:Dictionary):
	var first=not w.targets[1].alive
	var second=not w.targets[2].alive
	var caption=" ".join(app.caption_text)
	for font_size in [29,34]:
		var lines=app.lines_for(caption,678, font_size)
		check(not lines.is_empty() and lines.size()<=2 and lines[-1].length()>=4,"横屏换幕提示出现残行 "+str(lines))
	var normal=app.book.enemy(w.enemy).phase2
	var current=w.targets[0].trait
	var label="%d-%d%d"%[w.enemy,int(first),int(second)]
	warnings_seen[label]=true
	print(mode,"  ",label,"  觉醒说明 ",caption,"  实际意图 ",current)
	if not first and not second:
		check(caption==normal,"完整首领丢失常规觉醒提示")
		if w.enemy==16:check("7" in caption and "每次加7攻" in current,"两处完整时禁色惩罚错误")
		return
	check(not caption.is_empty() and caption!=normal,"拆除部位后仍照搬完整首领提示")
	match w.enemy:
		11:
			if first:check("钟鸣永久打断" in caption and w.per_hit==0,"钟槌已毁仍提示敲钟")
			else:check(w.foe_block==14 and "14" in caption,"护门钳已毁仍提示18钟甲")
		12:
			var goal=2 if first else 3
			check(w.wind_goal==goal and str(goal)+"种" in caption,"俯冲花色要求错误")
			check(("刃羽" in caption)==second,"金翎冠破坏说明错误")
		13:
			check(w.order.size()==(1 if second else 2) and caption==current,"面具数量或本轮对色说明错误")
		14:
			check("3、2、4" in caption and ("差一张" in caption)==second and ("不加攻" in caption)==first,"摆锤宽限或超出惩罚错误")
		15:
			check(w.stars==(1 if first else 2) and str(w.stars)+"星" in caption and "下轮吞星" in caption,"蓄星数量或吞星轮错误")
			check(("加2攻" in caption)==second,"胃骨破坏说明错误")
		16:
			var amount="3" if second else "7"
			check("每次加"+amount+"攻" in current and "加"+amount+"攻" in caption,"触鳞加攻与战场不符")
			check(("首张" in caption)==first and ("首张" in current)==first,"首张禁色宽免说明错误")

func _dispatch(w:Dictionary):
	check(KEYS[w.phase] in app.requested and "head5" not in app.requested,"没有使用指定的独立龙身 "+str(app.requested))
	for i in [1,2]:
		for phase in [1,2]:
			var key=("@tide_scale_" if i==1 else "@tide_pearl_")+str(phase)
			var expected=int(phase==w.phase and w.targets[i].alive)
			check(app.drawn_parts.get(key,[]).size()==expected,"部件漏画、残留或重复 "+key+" "+str(app.drawn_parts))

func _field_check(w:Dictionary):
	_dispatch(w)
	check(not app.portrait and app.w==1600 and app.h==900,"战场未使用横屏坐标")
	var aim=app.board._aim
	if not check(aim.parts and aim.slots.size()==3,"战场没有生成三处目标"):return
	check(aim.locked==w.target,"战场锁定与战斗规则不符")
	for i in 3:
		var slot=aim.slots[i]
		var live=w.targets[i].alive
		var has_area=app.hits.any(func(h):return h[1]=="aim" and h[2]==i)
		check(slot.live==live and has_area==live,"已碎目标还有可点击区域或存活目标漏注册 "+str(i))
		if i>0:
			var actual=app._aim_at(slot.aim*app.zoom+app.offset)
			if live:check(actual==i,"挂件中心没有指向自身 "+str([i,actual,slot.aim]))
			else:check(actual!=i,"挂件原位置还可点回已毁部位")
	for i in [1,2]:
		var key=("@tide_scale_" if i==1 else "@tide_pearl_")+str(w.phase)
		if w.targets[i].alive and app.drawn_parts.has(key):
			var center=app.board._actor_pose.target.root*app.drawn_parts[key][0]
			check(center.distance_to(aim.slots[i].aim)<1.2,"部件纹理中心与可选点分离 "+key)

func _pixels(w:Dictionary,motion:bool):
	pair.state=w
	pair.t=1.21
	pair._motion=motion
	pair.bare_ok=false
	pair.queue_redraw()
	proof.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not check(pair.bare_ok,"对照未画出龙身"):return
	var picture=proof.get_texture().get_image()
	if not check(picture!=null and not picture.is_empty(),"挂件比对缺失像素"):return
	var marks=Plates.marks(16,w.phase)
	var unit=Pair.BOX.size.x/300.
	var claw=Pair.BOX.position+marks[2]*unit
	var point=Pair.BOX.position+marks[4]*unit
	var pearl=Pair.BOX.position+(marks[5]+Plates.pearl_offset(pair.t,motion))*unit
	var radius=Plates.DragonParts.radius(w.phase)*unit
	var talons=_diff(picture,claw,0.,unit*16.)
	var skin=_diff(picture,point,0.,unit*10.)
	var border=_diff(picture,point,unit*10.,unit*18.)
	var core=_diff(picture,pearl,0.,radius*.40)
	var rim=_diff(picture,pearl,radius*.70,radius*.94)
	var aura=_diff(picture,pearl,radius*1.45,radius*2.40)
	check(skin.ink>skin.total*.72,"逆鳞未嵌入颈甲 "+str(skin))
	check(skin.red<skin.total*.04,"原画自带不可拆下的红色逆鳞")
	check(talons.ink>talons.total*.16,"爪尖出招点脱离龙爪")
	# 珠心清楚，珠缘既要有可见的珠面，又要有被前景龙爪真实遮住的部分。
	check(core.ink<core.total*.12,"龙珠中心被爪尖遮住")
	if w.targets[2].alive:
		var center=picture.get_pixelv(Vector2i(pearl))
		var tex=pair.textures["@tide_pearl_"+str(w.phase)].get_image()
		var sample=tex.get_pixelv(tex.get_size()/2)
		check(_distance(center,sample)<.20,"龙珠核心与本幕贴图不符")
		check(rim.covered>rim.total*.02 and rim.changed>rim.total*.45,"珠沿与爪尖未形成遮挡 "+str(rim))
		check(aura.mean<.085 and aura.strong<aura.total*.05,"龙珠晕光太重 "+str(aura))
	else:
		check(talons.changed==0,"击碎龙珠后龙爪消失或残留挂件 "+str(talons))
		var envelope=_diff(picture,pearl,radius*.40,radius*3.25)
		check(envelope.changed==0,"击碎后珠边或余光残留 "+str(envelope))
	check(_visible(core,w.targets[2].alive,.82),"龙珠核心未正确消失 "+str(core))
	check(_visible(skin,w.targets[1].alive,.18),"逆鳞未正确消失 "+str(skin))
	if w.targets[1].alive:
		check(skin.attached>skin.changed*.8 and border.strong<border.total*.08,"逆鳞越出原有颈甲或外圈过重 "+str([skin,border]))
	else:check(border.changed==0,"逆鳞外沿残留")
	if not motion:_capture(proof,"%02d_actor_and_body"%step)

func _visible(stats:Dictionary,live:bool,threshold:float)->bool:
	if stats.total<200:return false
	return stats.changed>=stats.total*threshold if live else stats.changed==0

func _distance(a:Color,b:Color)->float:
	return maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b)))

func _diff(picture:Image,center:Vector2,inner:float,outer:float)->Dictionary:
	var counts={"changed":0,"ink":0,"total":0,"red":0,"covered":0,"attached":0,"mean":0.,"strong":0}
	var edge=floori(Pair.SHIFT.x)
	for y in range(maxi(0,floori(center.y-outer)),mini(picture.get_height(),ceili(center.y+outer))):
		for x in range(maxi(0,floori(center.x-outer)),mini(edge,ceili(center.x+outer))):
			var d=Vector2(x+.5,y+.5).distance_squared_to(center)
			if d<inner*inner or d>outer*outer:continue
			var actor=picture.get_pixel(x,y)
			var base=picture.get_pixel(x+edge,y)
			counts.total+=1
			var delta=_distance(actor,base)
			var ink=_distance(base,Pair.BG)
			counts.mean+=delta
			if delta>.18:counts.strong+=1
			if delta>3.5/255.:
				counts.changed+=1
				if ink>5.5/255.:counts.attached+=1
			elif ink>.12:counts.covered+=1
			if ink>5.5/255.:counts.ink+=1
			if base.r>.45 and base.r>base.g*1.55 and base.r>base.b*1.6:counts.red+=1
	counts.mean/=maxi(1,counts.total)
	return counts
