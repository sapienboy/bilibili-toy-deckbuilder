extends SceneTree
## 桌面战斗实机校样。仅指定战场和种子，不改手牌、资源、敌情或结算。
## godot --path game --audio-driver Dummy --script res://tests/order_motion_review.gd -- <输出目录>
## 另加 --forms 只生成阿翎第三页剑势接触表。该展示专用模式会指定第1张手牌。
const Form=preload("res://scripts/formation.gd")
const Rig=preload("res://scripts/combat_pose.gd")
const Score=preload("res://scripts/score.gd")
const SEED=5
class Post extends "res://scripts/main.gd":
	var lines=[]
	var pins=[]
	func _read(path):return {"muted":true} if path==SETTINGS else {}
	func _write(_path,_data):return true
	func _erase_backup():pass
	func _draw():
		lines.clear()
		pins.clear()
		super._draw()
	func dot(at_point:Vector2,radius:float,col:Color):
		if col in [Color("81ebbd"),Color("ffcb7c")]:pins.append([at_point,col])
		super.dot(at_point,radius,col)
	func txt(r:Rect2,text:String,fs:float,color:Color,align:int=1,bold:bool=false):
		lines.append([text,r,fs])
		super.txt(r,text,fs,color,align,bold)

var vp:SubViewport
var p:Post
var out=""
var spot=""
var failures=0
var checks=0
var saved=0

func _initialize():call_deferred("run")

func check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		if failures<24:printerr("FAIL ",spot," ",why)
	return ok

func frame(at:float,name:String=""):
	var before=p.fight.save_data()
	p.t=at
	p.queue_redraw()
	await RenderingServer.frame_post_draw
	check(p.fight.s==before,"演出改变了战斗")
	if out.is_empty() or name.is_empty():return
	var image=vp.get_texture().get_image()
	if not check(image!=null and image.get_size()==vp.size,"实际取帧失败"):return
	var file=out.path_join(str(vp.size.y)+"_"+name+".png")
	if check(image.save_png(file)==OK,"写入失败 "+file):saved+=1

func scene(hero:int,enemy:int,zone:int=0,party:bool=false):
	spot="%d/%d/%d"%[vp.size.y,hero,enemy]
	p.release_pointer()
	p._modal_stack.clear()
	p._battle_result.clear()
	p.screen="run"
	p.modal=""
	p._motion=true
	p._touch_mode=true
	p.crew=hero
	p.difficulty=1
	p.v.start(hero,1,SEED)
	var d=p.v.d
	d.map_id=zone
	d.chapter=1+floori(zone/2.)
	d.stage="battle"
	var elite=enemy in range(30,48)
	d.page={"kind":"battle","battle_seed":SEED,"enemy":enemy,"elite":elite}
	if party:d.page.formation=Form.lineup(zone,enemy,elite)
	p.enter_stage()
	p.intel.clear()
	await frame(p.t+.5)
	if p.book.is_boss(enemy):p.board.skip_intro(p.t)
	await frame(p.t+1.1)
	await frame(p.t+.1)
	check(p.hd.running and p.board._aim.group==party,"战场未就绪")

func visible(word:String)->bool:
	return p.lines.any(func(a):return a[0]==word)

func seals(words:Array):
	var slots=p.board._aim.slots
	if not check(slots.size()==words.size(),"站位数"):return
	check(not visible("意图"),"仍使用通称")
	for i in words.size():
		var node=slots[i]
		var r=node.intent_rect
		var word=words[i]
		# 只有主敌显示危招，僚机仍应各自显示支援或打断状态。
		if i==0 and not p.fight.view().get("threat",{}).is_empty():
			check(word==p.fight.view().threat.label,"本轮危招未优先显示")
		check(node.get("order_word","")==word,"第%d个印章应为%s，实为%s"%[i,word,node.get("order_word","")])
		check(p.lines.any(func(a):return a[0]==word and r.encloses(a[1]) and a[2]>=18.),"印章过小或未绘制 "+word)
		check(not visible(node.record.intent) and not visible(p.intel.strike_label(node.record)),"直接泄露招式详值 "+word)
		check(p.hits.any(func(a):return a[1]=="intent" and a[2]==i and a[0]==r),"印章热区不符")
		for row in p.lines:
			if "/" in row[0] and row[1].intersects(r):check(false,"血量被印章遮挡 "+row[0])
		for j in i:check(not r.intersects(slots[j].intent_rect),"印章重叠")

func inspect(i:int,name:String):
	var before=p.fight.save_data()
	var unit=p.board._aim.slots[i].record
	var order=unit.intent
	if unit.hits>0 and unit.per_hit>0:
		var raw=str(unit.per_hit)+("×"+str(unit.hits) if unit.hits>1 else "")
		var at=order.find(" "+raw)
		if not check(at>=0,"原始招式缺少实战伤害 "+order):return
		var detail="%d点伤害"%unit.per_hit
		if unit.hits>1:detail="攻击%d次，每次"%unit.hits+detail
		order=order.left(at+1)+detail+order.substr(at+1+raw.length())
		if " · 首击穿盾" in order:
			var through=order.get_slice(" · 首击穿盾",1)
			order=order.get_slice(" · 首击穿盾",0)+(" · 首击有" if unit.hits>1 else " · 其中")+through+"点无视护盾"
	p.act("intent",i)
	await frame(p.t+.09,name)
	check(visible(order),"没有当前招式详值 "+order)
	# 以点按前真实战况复核标题、规则和附效。附效加进来后正文会重新折行。
	var state=p.fight.view()
	var title=unit.name
	var copy=unit.trait
	var danger=state.get("threat",{}) if i==0 else {}
	if not danger.is_empty():
		title+=" · "+danger.label
		var extra=danger.effect
		if danger.answered:
			extra="标记牌已离手，本轮不会烧牌。" if danger.kind=="burn" and state.kindled<0 else "本轮已避开「"+danger.label+"」的附加效果。"
			check(danger.effect not in "".join(p.lines.map(func(line):return line[0])),"已解除仍显示中招后果")
		elif not danger.counter.is_empty() and danger.counter not in copy:
			extra+=danger.counter+"可避免。"
		copy+="\n"+extra
	if state.get("fragile",0)>0 and unit.hits>0 and unit.per_hit>0:copy+="\n上方伤害已计入易伤。"
	check(visible(title),"招式说明标题不全 "+title)
	var layout=p.intel._intent_layout(p,[],title,order,copy)
	if check(not layout.is_empty(),"招式说明缺少空间"):
		check(layout.fs>=20 and Rect2(0,0,p.w,p.h).encloses(layout.r),"招式说明过小或溢出")
		for slot in p.board._aim.slots:
			check(not layout.r.intersects(slot.intent_rect),"招式说明遮挡印章")
			if slot.plate.has_area():check(not layout.r.intersects(slot.plate),"招式说明遮挡血量")
		var printed=[]
		for text in layout.rows:
			var rows=p.lines.filter(func(line):return line[0]==text and layout.r.encloses(line[1]) and line[2]>=20.)
			if check(rows.size()==1,"招式说明缺行、重复或出框 "+text):
				check(p._width(text,rows[0][2])<=rows[0][1].size.x+.5,"招式说明越过右沿 "+text)
				printed.append(rows[0][0])
		check("".join(printed)==copy.replace("\n",""),"招式说明未完整呈现 "+title)
	p.act("intent",i)
	await frame(p.t+.09)
	check(not visible(order) and before==p.fight.s,"查看后未复原")

func play(number:int,style:String,name:String=""):
	var id="%d_%02d"%[p.crew,number]
	var slot=p.fight.s.hand.find(id)
	if not check(slot>=0,"固定起手缺少 "+id+str(p.fight.s.hand)):return
	p.act("hand",slot)
	await frame(p.t+.17)
	check(p.selected==slot and kick().is_zero_approx(),"选牌时已震动")
	p.act("play")
	if not check(not p.board._events.is_empty(),"未正常出牌"):return
	var e=p.board._events.back()
	check(e.get("played","")==id,"出牌身份不符 "+id)
	var start=e.time
	var beat=e.hit_time
	await frame(start+beat*.30)
	var load_position=p.board._actor_pose.player.tip
	await frame(start+beat*.73,name)
	check(not load_position.is_equal_approx(p.board._actor_pose.player.tip),"没有蓄势和发力")
	var actor=p.board._actor_pose.player
	var tracks=p.board._fx.tracks(p,p.board._events,p.board._aim,p.board._actor_pose)
	check(tracks.any(func(line):return line.style==style and line.grip==actor.grip and line.tip==actor.tip and line.points[-1]==actor.tip),"动作未跟随实际武器 "+id)
	check(p.hd.duel.active and p.hd.duel.vertices>3 and p.hd.duel.hits.any(func(line):return line.style==style),"没有对应的三维轨迹 "+id)
	if e.hero==0 and number in [2,38]:
		check(e.form==2 and tracks[0].style=="blade","应当以剑锋刺出")
	check(kick().is_zero_approx(),"出手早于命中震动")
	await frame(start+beat+.012)
	check((not kick().is_zero_approx())==e.attack and kick().length()<=3.251,"攻击或防御震动错误")
	if e.attack:
		p.act("motion")
		await frame(start+beat+.028)
		check(not p._motion and kick().is_zero_approx() and not p.hd.duel.active,"弱动效仍震动或有光轨")
		p.act("motion")
	await frame(start+1.28)
	check(kick().is_zero_approx() and Rig.courier_beat(e,1.1)==Vector4.ZERO,"没有收招")

func kick()->Vector2:return p.board._fx.kick(p,p.board._events)

func check_warning(r:Rect2,danger:Dictionary):
	var pins=p.pins.filter(func(pin):return r.has_point(pin[0]))
	if danger.is_empty():
		check(pins.is_empty(),"印章提前出现下一招的附效标记")
	else:
		var rim=Color("81ebbd") if danger.answered else Color("ffcb7c")
		check(pins.size()==1 and pins[0][1]==rim,"印章上的拆招状态不符 "+danger.label)

func finish(pattern:String,name:String):
	var danger=p.fight.view().get("threat",{}).duplicate(true)
	var turn=p.fight.s.turn
	var original=p.board._aim.slots[0].order_word
	var plate=p.board._aim.slots[0].intent_rect
	var home=p.board._actor_pose.target.body
	p.act("end")
	if not check(p.fight.s.turn==turn+1 and not p.board._events.is_empty(),"结束回合未生效"):return
	var e=p.board._events.back()
	check(e.pattern==pattern,"演出的不是行动前预告的招式")
	await frame(e.time+.051)
	check(kick().is_zero_approx(),"蓄势时震动")
	if e.ink>0:
		await frame(e.time+.084)
		check(not kick().is_zero_approx(),"行动前墨伤未震动")
	await frame(e.time+.196,name)
	check(visible(original),"出招尚未命中就换了招式印章")
	check(e.in_flight[0].get("threat",{})==danger,"当前危招未保留至命中")
	check_warning(plate,danger)
	if e.hits>0:
		check(p.hd.duel.hits.any(func(line):return line.enemy_side and line.pattern==pattern),"敌人动作与实际光轨不符")
	var near=e.enemy==0 and pattern=="claw"
	await frame(e.time+Score.FOE_HIT+.012,"claw_contact" if near and name!="" else "")
	if near:
		var actor=p.board._actor_pose.target
		var hand=p.board._actor_pose.player
		var meet=hand.guard if e.loss==0 else hand.heart
		check(p.board._aim.slots[0].intent_rect==plate,"近战改变血条位置")
		check(actor.fire.distance_to(meet)<204. and actor.fire.x>hand.tip.x and actor.body.x<home.x-380.,"钳击没有留出武器长度")
		check(actor.fire.is_equal_approx(actor.root*Rig.mark(actor.box,actor.local)),"出列后钳尖脱离")
		var tracks=p.board._fx.tracks(p,p.board._events,p.board._aim,p.board._actor_pose)
		check(tracks.any(func(line):return line.melee and line.contact_kind=="pincer" and line.points[-1]==actor.fire),"钳击未绑定活动爪")
	check((not kick().is_zero_approx())==(e.hits>0),"敌招命中时刻不符")
	await frame(e.time+1.31)
	check_warning(plate,p.fight.view().get("threat",{}))
	if near:check(p.board._actor_pose.target.body.distance_to(home)<15.,"近战未回位")
	check(visible(p.board._aim.slots[0].order_word),"收招后没有换回当前招式")

func art(branch:int,name:String):
	p.act("ability")
	await frame(p.t+.16)
	p.act("art",branch)
	if not check(not p.board._events.is_empty(),"未施展技能"):return
	var e=p.board._events.back()
	check(e.art and e.branch==branch and e.hit_time==Score.ART_HIT,"技能分支不符")
	await frame(e.time+.17,name)
	check(kick().is_zero_approx(),"技能提前震动")
	check(p.hd.duel.hits.any(func(line):return not line.enemy_side and line.critical),"战技未着色")
	await frame(e.time+1.27)

func check_atlas():
	# Godot's imported texture can lag behind a repainted source. Compare
	# each slot independently, allowing for the configured lossy compressor.
	var file="res://assets/art/tale02.webp"
	var source=Image.new()
	if not check(source.load_webp_from_buffer(FileAccess.get_file_as_bytes(file))==OK,"剑势源图读取失败"):return
	var texture=p._tex("tale02")
	if not check(texture!=null,"剑势图集未导入"):return
	var actual=texture.get_image()
	# The desktop import profile limits the long edge to 1280 px.
	var ratio=float(source.get_width())/source.get_height()
	if not check(absf(actual.get_width()-ratio*actual.get_height())<2.,"剑势图集比例异常"):return
	if actual.get_size()!=source.get_size():source.resize(actual.get_width(),actual.get_height(),Image.INTERPOLATE_LANCZOS)
	var cell=Vector2(actual.get_size())*.25
	for index in 16:
		var start=Vector2(index%4,floori(index/4.))*cell
		var error=0.
		for y in 12:
			for x in 12:
				var pixel=Vector2i(start+cell*Vector2(x+.5,y+.5)/12.)
				var d=actual.get_pixelv(pixel)-source.get_pixelv(pixel)
				error+=absf(d.r)+absf(d.g)+absf(d.b)
		check(error/(3.*144.)<.085,"0_%d 运行图像与源图不符，请重新导入"%(32+index))

func forms():
	check_atlas()
	var size=Vector2i(540,396)
	var sheets=[]
	for i in 2:sheets.append(Image.create(size.x*4,size.y*4,false,Image.FORMAT_RGBA8))
	for index in 16:
		await scene(0,8,2)
		var id="0_%02d"%(index+32)
		spot=id
		p.fight.s.hand[0]=id
		p.fight._previews.clear()
		p.act("hand",0)
		await frame(p.t+.17)
		p.act("play")
		if not check(not p.board._events.is_empty(),"出牌失败"):continue
		var e=p.board._events.back()
		if not check(e.get("played","")==id and e.has("posture"),"受控首张身份错误"):continue
		var moving=Vector2.ZERO
		for phase in 2:
			var moment=e.time+e.hit_time*(e.load_time if phase==0 else .84)
			if phase==1 and id=="0_43":moment=e.time+e.hit_time+Score.FOLLOW
			await frame(moment)
			var tool=p.board._actor_pose.player
			if phase==0:moving=tool.tip
			else:
				check(moving.distance_to(tool.tip)>5.,"发力不明显")
				check(p.hd.duel.active and p.hd.duel.vertices>3,"没有实际三维笔触")
				check(p.hd.duel.hits.any(func(line):return line.style=="blade")==e.attack,"非伤害动作有伤害演出")
			var source=Rect2i(Vector2i(p.offset+Vector2(146,156)*p.zoom),Vector2i(Vector2(size)*p.zoom))
			var image=vp.get_texture().get_image().get_region(source)
			image.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
			sheets[phase].blit_rect(image,Rect2i(Vector2i.ZERO,size),Vector2i(index%4,floori(index/4.))*size)
		if id=="0_40":
			await frame(e.time+e.foe_time+4*Score.FOLLOW+.007,"five_sweeps")
			check(p.hd.duel.hits.any(func(line):return line.hit==4 and line.style=="blade"),"第五段未实际绘制")
		await frame(e.time+1.26)
		check(not p.hd.duel.active,"回位后残影")
	for i in 2:
		var name=["forms_load","forms_release"][i]+".png"
		if not out.is_empty() and check(sheets[i].save_png(out.path_join(name))==OK,"写入失败 "+name):saved+=1

func finish_review():
	print("Orders: ",checks," checks, ",saved," images, ",failures," failures")
	p.queue_free()
	vp.queue_free()
	await process_frame
	quit(1 if failures else 0)

func run():
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var args=OS.get_cmdline_user_args()
	if args:
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.size=Vector2i(1920,1080)
	root.add_child(vp)
	p=Post.new()
	vp.add_child(p)
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.size=vp.size
	p.t=2.
	if "--forms" in args:
		await forms()
		await finish_review()
		return
	await scene(0,0)
	seals(["挥钳"])
	await inspect(0,"claw_detail")
	await play(2,"blade","thrust")
	await play(0,"blade","swallow")
	await art(2,"stars")
	await finish("claw","claw")
	seals(["盾撞"])
	await finish("guard","guard")
	await scene(1,0)
	await play(2,"ward","watch")
	await play(1,"ward","helm")
	await art(0,"store")
	await finish("claw","")
	await art(1,"cannon")
	await scene(2,3,2)
	await play(0,"ink","ink")
	await finish("drain","spark")
	vp.size=Vector2i(2560,1440)
	p.size=vp.size
	await scene(3,30,0,true)
	seals(["拍浪","援盾","复仇"])
	await inspect(1,"squad")
	await play(0,"brush","brush")
	await play(2,"brush","brush_return")
	await finish("reef","squad_attack")
	await scene(0,5,2,true)
	seals(["缠线","待命"])
	# 领队起手有8盾，先追星剑再燕尾斩才会失血。第二张燕尾斩断线。
	await play(2,"blade")
	await play(0,"blade")
	seals(["缠线","治愈"])
	await inspect(1,"stitch")
	await play(0,"blade")
	seals(["缠线","断线"])
	check(p.fight.view().threat.answered,"破盾后缠线未解除")
	await inspect(0,"untied")
	await frame(p.t+.1,"cut_thread")
	await scene(0,19,1,true)
	await play(2,"blade")
	seals(["打断","双翼"])
	await frame(p.t+.1,"stopped")
	await scene(1,30)
	seals(["拍浪"])
	await inspect(0,"elite_detail")
	await play(3,"wave","ram")
	await scene(0,0)
	await play(1,"ward","seal")
	await scene(2,0)
	await play(1,"ward","moon")
	await scene(3,0)
	await play(1,"ward","ward")
	await scene(1,31)
	seals(["夺气"])
	await inspect(0,"elite_tax")
	await scene(1,110,5)
	seals(["封雪"])
	await inspect(0,"keeper_frost")
	await finish_review()
