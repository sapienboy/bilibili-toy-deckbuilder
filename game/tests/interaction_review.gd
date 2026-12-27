extends SceneTree
## Actual HUD input and composition on an offscreen window; never reads or
## writes a player profile. Use Godot --audio-driver Dummy with a renderer.
## Pass an optional absolute folder after -- for representative screenshots.
## Events are injected into the real scene's viewport, including touch input.
class Desk extends "res://scripts/main.gd":
	var words=[]
	var tiny={}
	var texts=[]
	var missing={}
	func _read(file):return {"muted":true} if file==SETTINGS else {}
	func _write(_file,_data):pass
	func _erase_backup():pass
	func _draw():
		words=[]
		texts=[]
		super._draw()
	func txt(r:Rect2,text:String,fs:float,color:Color,align:int=1,bold:bool=false):
		if text and font:
			words.append(text)
			var sz=maxi(1,roundi(fs))
			var extent=_width(text,sz)
			if extent>r.size.x:sz=maxi(1,floori(sz*r.size.x/extent))
			texts.append([text,r,sz])
			if sz<=11:tiny[text]=sz
			for c in text:
				if c.unicode_at(0)>127 and not font.has_char(c.unicode_at(0)):missing[c]=1
		super.txt(r,text,fs,color,align,bold)

var p
var vp:SubViewport
var serial=0
var errors=[]
var overlaps={}
var frames=0
var controls=0
var tests=0
var press_count=0
var out=""
var prefix=""
var spot=""
var permits=[]
# Delivery uses one landscape board. Pointer type is independent of aspect ratio.
const SCREENS={"wide":Vector2i(1600,900),"tablet":Vector2i(1280,800),"phone":Vector2i(844,390)}

func touch_input()->bool:
	return prefix!="wide"

func display_case(device:String):
	prefix=device
	vp.size=SCREENS[device]
	p.size=vp.size
	await process_frame
	await process_frame
	check(p.size==Vector2(vp.size) and not p.portrait,"landscape viewport "+device)
	check(p.w==1600 and p.h==900,"wrong logical canvas")
	var board_rect=Rect2(p.offset,Vector2(p.w,p.h)*p.zoom)
	check(Rect2(Vector2.ZERO,Vector2(vp.size)).grow(.01).encloses(board_rect),"cropped board after resize")

func _initialize():
	call_deferred("_run")

func check(valid:bool,why:String):
	tests+=1
	if not valid:
		var report=prefix+" "+spot+" "+why
		if errors.size()<20:printerr(report)
		errors.append(report)

func pos(cmd:String,arg:int=-1)->Vector2:
	for h in p.hits:
		if h[1]==cmd and (arg<0 or h[2]==arg):return h[0].get_center()*p.zoom+p.offset
	return Vector2(-10,-10)

func key(code:int):
	var k=InputEventKey.new()
	k.pressed=true
	k.keycode=code
	vp.push_input(k,true)
	k.pressed=false
	vp.push_input(k,true)

func move(point:Vector2,touch:bool=false):
	var e
	if touch:
		e=InputEventScreenDrag.new()
		e.index=2
	else:
		e=InputEventMouseMotion.new()
		e.button_mask=MOUSE_BUTTON_MASK_LEFT if p.pointer_id==-1 else 0
	e.position=point
	vp.push_input(e,true)

func button(point:Vector2,pressed:bool,touch:bool=false):
	var e
	if touch:
		e=InputEventScreenTouch.new()
		e.index=2
	else:
		e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
	e.position=point
	e.pressed=pressed
	vp.push_input(e,true)
	press_count+=1

func click(cmd:String,index:int=-1,touch:bool=false):
	var q=pos(cmd,index)
	check(q.x>=0,"Missing "+cmd+"/"+str(index))
	if q.x<0:return
	if not touch:move(q)
	button(q,true,touch)
	button(q,false,touch)

func frame(label:String="",delta:float=.47):
	p.t+=delta
	p.queue_redraw()
	await RenderingServer.frame_post_draw
	frames+=1
	var areas=p.hits
	var bounds=Rect2(0,0,p.w,p.h)
	for i in areas.size():
		var h=areas[i]
		controls+=1
		check(bounds.encloses(h[0]),"off-screen "+str(h))
		var top=p.at(h[0].get_center()*p.zoom+p.offset)
		check(top and top[1]==h[1] and top[2]==h[2],"obstructed "+str([h,top]))
		for j in range(i):
			var other=areas[j]
			if other[0].intersects(h[0]):
				var k=str([other[1],h[1]])
				if not overlaps.has(k):
					overlaps[k]=str([prefix,spot,label,other,h,other[0].intersection(h[0])])
	for text in p.texts:
		if not bounds.grow(3).encloses(text[1]):check(false,"text overflow "+str(text))
	if out!="" and label!="":
		var shot=vp.get_texture().get_image()
		check(shot.save_png(out.path_join(prefix+"_"+label+".png"))==OK,"cannot save "+label)

func setup(hero:int,enemy:int,loaded:bool=false):
	spot=str(hero)+"-"+str(enemy)
	serial+=1
	p.release_pointer()
	p._modal_stack.clear()
	p._battle_result={}
	p._transition=-1
	p._flash_until=-1
	p._until=0
	p.selected=-1
	p._touch_mode=false
	p.modal=""
	p.screen="run"
	p.crew=hero
	p.v.start(hero,1,5507+serial)
	var d=p.v.d
	d.stage="battle"
	d.map_id=0
	d.chapter=1
	d.relics=[]
	d.page={"battle_seed":8811+serial}
	if enemy==30:d.page.formation=[30,0,1]
	p.fight.start(d,enemy,enemy==30,8811+serial)
	p.board=preload("res://scripts/battle_view.gd").new()
	var s=p.fight.s
	s.hand=[]
	for i in [2,64,65,66,67,68,69,70,71,2]:
		s.hand.append("%d_%02d"%[hero,i])
	s.hand[9]+="+"
	s.energy=3
	# Force only the late-run arrangement here. install() separately plays
	# each available power through the keyboard, with normal rule resolution.
	if loaded:
		for id in permits[hero]:s.gone.append(id)
		s.gone.append(permits[hero][0]+"+")
		s.gone.append(permits[hero][-1]+"+")
	p.fight._previews.clear()
	p.intel.clear()
	p._motion=false
	move(Vector2(1,1))
	await frame("",.04)
	p._motion=true
	await frame()

func details(hero,enemy):
	await setup(hero,enemy,true)
	var s=p.fight.view()
	var n=s.powers.size()
	var first_state=p.fight.save_data().duplicate(true)
	check(s.hand.size()==10 and not p.words.has(s.intent) and not p.words.has(p.intel.strike_label(s)),"intent visible before inspection")
	if enemy==11:
		check(p.words.has("挥钳") and not p.words.has("意图"),"keeper action missing on seal")
	for i in n:
		var where=pos("power",i)
		check(where.x>=0,"missing power "+str(i))
		if touch_input():
			click("power",i,true)
			await frame(("power_"+str(n)+"_"+str(i)) if hero==1 and i==n-1 else "")
		else:
			move(where)
			await frame("",.02)
			await frame(("hover_"+str(n)+"_"+str(i)) if hero==1 and i==n-1 else "",.28)
		var mark=s.powers[i]
		var title=mark.name+("+" if mark.upgraded==mark.stacks else "")
		check(p.words.has(title),"unreadable "+str([i,title,p.mouse,where,p.words.slice(-4)]))
		if touch_input():
			check(p.intel.pin_slot==i and p.intel.pinned=="power","wrong touch pin "+str(i))
	check(p.fight.save_data()==first_state,"inspection changed battle")
	if not touch_input():
		key(KEY_P)
		await frame()
		check(p.intel.pinned=="power" and p.intel.pin_slot==0,"P opens first")
		check(p.words.has(s.powers[0].name),"stationary mouse overrode P")
		for i in range(1,n):
			key(KEY_P)
			await frame()
			check(p.intel.pin_slot==i and p.words.has(s.powers[i].name),"P did not cycle "+str(i))
		key(KEY_I)
		await frame("intent_key")
		check(p.words.has(p.intel.strike_label(s)),"stationary cursor overrode I")
		check(p.words.has("挥钳"),"opening the details replaced the keeper's action")
		key(KEY_ESCAPE)
		await frame()
		check(not p.words.has(s.intent) and not p.words.has(p.intel.strike_label(s)) and p.intel.pinned=="","Esc did not dismiss")
		move(pos("intent",0))
		await frame("",.02)
		await frame("",.32)
		check(p.words.has(p.intel.strike_label(s)),"mouse hover did not open intent")
	move(Vector2(1,1))
	p.intel.clear()
	await frame()
	check(not p.words.has(s.intent) and not p.words.has(p.intel.strike_label(s)),"intent remained visible")
	print(prefix," inspected ",n," powers on hero ",hero)

func printed_face(hero,enemy,route):
	await setup(hero,enemy,true)
	spot+="-"+route
	var initial=p.fight.view()
	var state=p.fight.save_data().duplicate(true)
	var touch=touch_input()
	var idx=9 if hero%2==1 else 0
	var code=KEY_0 if idx==9 else KEY_1
	if route=="key":key(code)
	else:click("hand",idx,touch)
	var save=hero==1 and enemy==11 and route=="drag"
	await frame("pick_ten" if save else "")
	check(p.selected==idx and pos("reply").x<0,"alternate face still active")
	check(p.fight.save_data()==state,"select spent a card")
	var hand=pos("hand",idx)
	var release=p.board._actor_pose.player.body*p.zoom+p.offset
	var expected=preload("res://scripts/fight.gd").new()
	expected.s=state.duplicate(true)
	check(expected.play(idx),"printed play rejected")
	check(not p.words.has(initial.intent) and not p.words.has(p.intel.strike_label(initial)),"standing order not hidden")
	if route=="key":
		key(KEY_R)
		check(p.fight.save_data()==state,"R altered the selected card")
		key(KEY_ENTER)
	elif route=="tap":
		click("hand",idx,touch)
	else:
		button(hand,true,touch)
		move(release,touch)
		await frame("hold_self" if save else "",.11)
		check(p.lifting and p.scrub_index==idx,"drag diverged")
		check(not p.words.any(func(x):return x.contains("回函")),"retired instructions visible")
		if route=="cancel":
			move(hand,touch)
			button(hand,false,touch)
			await frame()
			check(p.selected==idx and p.fight.save_data()==state,"cancel committed a card")
			return
		if route=="front":
			release=Vector2(473,605)*p.zoom+p.offset
			move(release,touch)
		button(release,false,touch)
	await frame("after_play" if save else "")
	check(p.fight.save_data()==expected.save_data(),"played a different face or charged life")
	check(p.selected<0 and p.scrub_index<0 and not p.lifting,"pointer retained")
	check(p.fight.s.total_played==1 and p.fight.s.spent.has(initial.hand[idx]),"played card missing")

func mail_drag():
	# A real opening hand. The first move in the route is to send card 0.
	# These two historical bookmarks own a 0.6 book. Keep them local to
	# this case so later hand gestures resolve the faces actually printed.
	var current_voyage=p.v
	var current_fight=p.fight
	spot="G3.7-post"
	var world=preload("res://tests/route_bookmark.gd").open("G3.7")
	world.seconds=42.
	check(p._resume_world(world),"could not open mail route")
	var touch=touch_input()
	var original=p.fight.save_data()
	var expected=p.fight.view()
	move(Vector2(2,3))
	await frame("mail_ready")
	check(expected.can_mail and expected.hand.size()==5,"mail route changed")
	var start=pos("hand",0)
	var seal=pos("mail")
	check(seal.x>0 and start.x>0,"cannot find envelope")
	click("mail",-1,touch)
	await frame()
	check(p.modal=="" and p._flash.contains("手牌") and p.fight.save_data()==original,"mail before picking")
	p._flash_until=-1
	for route in ["return","cancel","send"]:
		start=pos("hand",0)
		button(start,true,touch)
		# Cross another card on the way to the envelope.
		for step in range(1,7):move(start.lerp(seal,step/6.),touch)
		await frame("mail_held" if route=="return" else "")
		check(p.lifting and p.scrub_index==0 and p.words.has("松手预览寄信"),"lost mailed card on drag")
		if route=="return":
			move(start,touch)
			button(start,false,touch)
			await frame()
			check(p.modal=="" and p.fight.save_data()==original,"card spent after pulling back")
			continue
		button(seal,false,touch)
		await frame("mail_preview" if route=="cancel" else "")
		check(p.modal=="send" and p.selected==0 and p.fight.save_data()==original,"mail spent before confirmation")
		if route=="cancel":
			key(KEY_ESCAPE)
			await frame()
			check(p.modal=="" and p.fight.save_data()==original,"mail spent on cancel")
		else:
			click("confirm_mail",-1,touch)
			await frame("mail_sent")
			var now=p.fight.view()
			check(p.modal=="" and now.sent==expected.hand[0] and now.energy==expected.energy-1,"mail confirmation cost or target")
			check(not now.can_mail and pos("mail").x<0 and now.hand.size()==4,"can mail twice")
	var closed=preload("res://tests/route_bookmark.gd").open("K3.8")
	closed.seconds=43.
	check(p._resume_world(closed),"could not open last battle")
	await frame("",2.4)
	check(pos("mail").x<0 and not p.fight.view().can_mail,"mail allowed at final station")
	p.v=current_voyage
	p.fight=current_fight

func scrub():
	await setup(1,30,true)
	var stable=[]
	for i in 10:stable.append(pos("hand",i))
	var touch=touch_input()
	for i in 10:
		check(is_equal_approx(stable[i].y,stable[0].y) and (i==0 or stable[i].x>stable[i-1].x),"ten seats must share a row")
	# Both ways cross the middle seam and reach the opposite outer card.
	for path in [range(10),range(9,-1,-1)]:
		button(stable[path.front()],true,touch)
		for i in path:
			move(stable[i],touch)
			await frame("",.07)
			check(not p.lifting and p.scrub_index==i,"slide selected wrong card")
			for j in 10:check(pos("hand",j)==stable[j],"unstable hand seat")
		button(stable[path.back()],false,touch)
		await frame()
		check(p.selected==path.back() and p.fight.s.total_played==0,"slide committed card")
		key(KEY_ESCAPE)
		await frame()

func disabled_and_mixed_input():
	await setup(1,11)
	p._motion=false
	move(pos("hand",0))
	await frame()
	key(KEY_0)
	await frame()
	check(p.selected==9 and p.board._poses[9].y<0,"stationary pointer hid selected card")
	click("hand",2,true)
	await frame()
	check(p.selected==2 and p.board._poses[2].y<0,"mouse stole touch focus")
	click("hand",9,true)
	await frame()
	check(p.selected==9,"touch selection")
	# This fixture isolates the disabled control while energy is sufficient.
	# hazard_hand_review separately obtains and opens the lock in combat.
	p.fight.s.sealed=9
	p.fight._previews.clear()
	await frame()
	var locked=p.fight.save_data()
	check(pos("play").x<0 and not p.fight.can_mail(9),"locked card offered an action")
	key(KEY_ENTER)
	await frame()
	check(p.fight.save_data()==locked and p.modal=="","locked key spent the card")
	p.fight.s.erase("sealed")
	p.fight.s.hp=2
	p.fight.s.energy=0
	p.fight._previews.clear()
	await frame()
	var before=p.fight.save_data()
	key(KEY_R)
	key(KEY_ENTER)
	await frame()
	check(p.fight.save_data()==before,"short energy or low life caused a charge")
	p._motion=true

func stamp_controls():
	# Use a normal first hand with a leader and two escorts. This leaves
	# the second round free to check the stamp rail before any card is used.
	await setup(0,30)
	spot="round-two rail"
	p.fight.start(p.v.d,30,true,8833)
	await frame()
	key(KEY_E)
	await frame("stamp_rail",1.32)
	var state=p.fight.save_data()
	check(state.turn==2 and p.words.has("邮戳"),"second round lost its stamp label")
	check(pos("hand",0).x>0 and pos("mail").x>0 and p.board._aim.slots.size()==3,"controls unavailable")
	var label=p.texts.filter(func(row):return row[0]=="邮戳")
	check(label.size()==1,"unexpected stamp heading")
	if label.size()==1:
		var point=label[0][1].get_center()*p.zoom+p.offset
		check(p.at(point).is_empty(),"stamp label stole pointer focus")
		button(point,true,touch_input())
		button(point,false,touch_input())
	key(KEY_F)
	key(KEY_R)
	await frame()
	check(p.fight.save_data()==state and p.modal=="" and pos("hand",0).x>0,"idle keys changed the battle")
	key(KEY_TAB)
	await frame()
	check(p.fight.s.target==1,"Tab did not target the first escort")
	click("aim",2,touch_input())
	await frame()
	check(p.fight.s.target==2,"second escort is not selectable")
	key(KEY_1)
	await frame()
	check(p.selected==0 and p.fight.s.total_played==0,"selecting a card spent it")
	key(KEY_ENTER)
	await frame()
	# 拍浪让湿信占去首抽。先按原位确认它不能打出，再选同费的正常牌。
	check(state.hand[0]=="wet" and not p.fight.can_use(0) and not p.fight.can_mail(0),"wet letter was actionable")
	check(p.fight.s.total_played==0 and p.fight.s.hand==state.hand and p.fight.s.stamps==state.stamps and p.fight.s.energy==state.energy,"wet letter consumed a turn resource")
	var chosen=-1
	for i in range(1,state.hand.size()):
		if p.fight.can_use(i) and p.book.card(state.hand[i]).cost==1:
			chosen=i
			break
	check(chosen>=0,"missing one-energy face behind wet letter")
	if chosen<0:return
	key(KEY_1+chosen)
	await frame()
	check(p.selected==chosen and p.fight.s.total_played==0,"selecting the next slot played a card")
	key(KEY_ENTER)
	await frame()
	check(p.fight.s.total_played==1 and p.fight.s.stamps==[p.book.card(state.hand[chosen]).suit] and p.fight.s.energy==state.energy-1,"normal card did not stamp")

func install(hero):
	await setup(hero,11)
	var list=permits[hero]
	# Stress late-run collections through actual play. Force the next draw
	# and refill energy between actions, leaving all rule resolution intact.
	for i in list.size():
		var code=list[i]
		p.fight.s.hand=[code]
		p.fight.s.energy=4
		p.fight._previews.clear()
		await frame()
		key(KEY_1)
		await frame()
		check(p.selected==0 and p.words.has("能力"),"missing foil stamp "+code)
		key(KEY_ENTER)
		await frame()
		var s=p.fight.view()
		check(s.powers.size()==i+1 and pos("power",i).x>0,"new power not active "+code)
		check(s.outcome=="","encounter ended during installation")
	print(prefix," installed ",list.size()," powers using 1 and Enter")

func _cases():
	for device in SCREENS:
		await display_case(device)
		await mail_drag()
		await stamp_controls()
		await details(1,11)
		await scrub()
		await disabled_and_mixed_input()
		for hero in 4:
			for enemy in [0,30,11]:
				await printed_face(hero,enemy,"drag")
		for route in ["tap","cancel","front","key"]:
			await printed_face(1,11,route)
		if not touch_input():
			for hero in 4:await install(hero)
		print(prefix," modes complete, errors ",errors.size())

func _run():
	if DisplayServer.get_name()=="headless":
		printerr("Use a graphical Godot renderer for the input review.")
		quit(1)
		return
	var args=OS.get_cmdline_user_args()
	if args.size()>=1:out=args[0]
	if out!="":DirAccess.make_dir_recursive_absolute(out)
	vp=SubViewport.new()
	vp.size=Vector2i(1600,900)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	p=Desk.new()
	vp.add_child(p)
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.size=vp.size
	p.t=13
	for h in 4:
		var pool=[]
		for id in p.book.collection_ids(h):
			if p.book.card(id).kind=="power":pool.append(id)
		permits.append(pool)
	await process_frame
	await _cases()
	check(overlaps.is_empty(),"overlapping actions "+str(overlaps))
	check(p.missing.is_empty(),"missing font glyphs "+str(p.missing))
	if p.tiny:print("Small type in source units ",p.tiny.keys().slice(0,8))
	print("Battle HUD | ",frames," frames, ",tests," checks, ",controls," controls, ",press_count," button events; errors ",errors.size())
	p.queue_free()
	vp.queue_free()
	await process_frame
	quit(int(not errors.is_empty()))
