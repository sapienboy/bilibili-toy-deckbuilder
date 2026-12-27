extends "res://tests/order_motion_review.gd"
## 危招的可见距离。指定第五站、对手和种子，使用原始牌组与真正的结束回合指令。
## 除了明示的拆招分支不出牌。脚下痕迹不能碰到手牌，打断后不得飞到角色脚下。
## godot --path game --audio-driver Dummy --script res://tests/hazard_motion_review.gd -- <目录>
const Light=preload("res://scripts/weapon_light.gd")
const Stroke=preload("res://scripts/hazard_motion.gd")
const CASES=[
	["open",2,0,"open",true],["weak",7,5,"weak",true],["lock",5,2,"lock",true],
	["clog",0,0,"clog",true],["burn",47,5,"burn",true],
	["squad",30,0,"clog",true],["stop",1,0,"weak",false],["guard",2,0,"open",false],
	["snipped",5,2,"lock",false],["rescued",47,5,"burn",false]
]
var peak=0

func _enter(row:Array):
	p.release_pointer()
	p._modal_stack.clear()
	p._battle_result.clear()
	p.screen="run"
	p.modal=""
	p._motion=true
	p._touch_mode=true
	p.crew=0
	p.difficulty=1
	p.v.start(0,1,SEED)
	var d=p.v.d
	d.floor=4
	d.map_id=row[2]
	d.chapter=1+floori(row[2]/2.)
	d.stage="battle"
	d.page={"kind":"battle","battle_seed":SEED,"enemy":row[1],"elite":row[1]>=30}
	if row[0]=="squad":d.page.formation=Form.lineup(row[2],row[1],true)
	p.enter_stage()
	p.intel.clear()
	await frame(p.t+.21)
	await frame(p.t+1.42)
	if row[4]:return
	var ids=["0_02"] if row[0]=="stop" else ["0_00"]
	if row[0]=="snipped":ids=["0_00","0_02"]
	for id in ids:
		var i=p.fight.s.kindled if row[0]=="rescued" else p.fight.s.hand.find(id)
		if not check(i>=0,"拆招牌缺失"):return
		p.act("hand",i)
		await frame(p.t+.17)
		p.act("play")
		await frame(p.t+1.32)

func _stroke(row:Array,time:float):
	var board=p.board
	var light=p.hd.duel
	var lines=board._fx.tracks(p,board._events,board._aim,board._actor_pose)
	var marked=lines.filter(func(line):return line.has("hazard"))
	if not check(marked.size()==1,"只有领队首段承载危招"):return
	var a=marked.front()
	check(a.index==0 and a.enemy_side and a.hit==0 and a.hazard.kind==row[3],"额外出手或来源错误")
	var card_only=row[3] in ["lock","burn"]
	check(a.hazard.landed==row[4],"危招与战报不符")
	if card_only:check(not a.has("home") and not a.has("sole"),"牌上效果不得取人物落点")
	else:
		check(a.home.is_equal_approx(board._actor_pose.player.heart),"实际受击位置不符")
		check(is_equal_approx(a.sole.y,board._actor_pose.player.ground),"落脚高度错误")
	# Isolate this paint against the same camera, without submitting a
	# second draw. Ignore the existing enemy strike when testing extents.
	var audit=Light.new()
	audit.lens=light.lens
	audit.begin(p.hd.cam,Rect2(0,0,p.w,590))
	Stroke.paint(audit,a)
	var n=audit._points.size()
	peak=maxi(peak,n)
	if card_only and time>=.2:
		check(n==0,"牌上效果从敌人飞到了战场")
		if row[3]=="burn" and time>.3 and time<.32 and not a.interrupted:
			check(light.hits.any(func(t):return t.enemy_side and t.index==0),"收回火星影响了实际攻击")
		return
	if not row[4] and time>.33:
		check(n==0,"招式已拆开却有残留")
		return
	if not check(n>0 and light.active and light.vertices>=n,"没有绘制本次效果 "+str(time)):return
	var local=light.lens.global_transform.affine_inverse()
	var top=1000.
	var bottom=0.
	var nearest=1000.
	var farthest=0.
	for pos in audit._points:
		var v=local*pos
		var point=Vector2(audit._cx-v.x/(v.z*audit._tan),audit._cy+v.y/(v.z*audit._tan))
		top=minf(top,point.y)
		bottom=maxf(bottom,point.y)
		if card_only:
			var pivot=a.tip.lerp(a.grip,.23 if a.style=="charge" else .61)
			farthest=maxf(farthest,point.distance_to(pivot))
		else:nearest=minf(nearest,minf(point.distance_to(a.sole),point.distance_to(a.home)))
	check(top>137 and bottom<586,"越过血条或手牌 "+str([time,top,bottom]))
	if card_only:
		check(farthest<63,"施招越过手边 "+str(farthest))
		return
	if time>.27 and time<.41 and row[4]:check(nearest<118,"效果没有落到人物或脚下 "+str([time,nearest]))
	if not row[4]:check(nearest>173,"拆招后飞到人物身边")

func _case(row:Array,sequence:bool):
	spot=str(vp.size.y)+"/"+row[0]
	await _enter(row)
	var call=p.fight.view().threat
	if not check(call.get("kind")==row[3] and call.pending==row[4],"实战预告错误 "+str(call)):return
	var tick=p.t
	p.act("end")
	var receipt=p.fight.s.last_attack.get("hazard",{})
	if not check(receipt.get("landed")==row[4] and receipt.kind==row[3],"实战结算错误 "+str(receipt)):return
	for ms in [78,149,209,302,388,504]:
		var capture=sequence or ms in [209,388] or ((not row[4] or row[3] in ["lock","burn"]) and ms==149)
		await frame(tick+ms*.001,row[0]+"_"+str(ms) if capture else "")
		_stroke(row,ms*.001)
	await frame(tick+1.3)
	check(not p.hd.duel.active and p.hd.duel.hits.is_empty(),"跨轮残留")
	p._motion=false
	await frame(p.t+.01)
	p.act("end")
	await frame(p.t+.18)
	check(p.board._events.is_empty() and not p.hd.duel.active,"低动效仍在施放")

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
	p.t=2.
	for size in [Vector2i(1920,1080),Vector2i(2560,1440)]:
		vp.size=size
		p.size=size
		await process_frame
		for row in CASES:await _case(row,"--sequence" in args)
		if "--quick" in args:break
	print("Hazard motion ",checks," checks, ",failures," failures, peak ",peak)
	await finish_review()
