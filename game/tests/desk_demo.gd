extends SceneTree
## Offline 30 fps gameplay reel. The filmed choices come from the same seeds
## as level_review. Each cut resumes a real reachable game state. Never touches
## the device profile. Capture using --write-movie OUTPUT.avi --fixed-fps 30.
const Mark=preload("res://tests/route_bookmark.gd")
const FPS=30
class RecordingScore extends "res://scripts/score.gd":
	func _now_ms()->int:return roundi(Engine.get_process_frames()*1000./30.)
class Recording extends "res://scripts/main.gd":
	var cursor=Vector2(-999,-999)
	var cover=.0
	func _read(path):return {"volume":3,"music_level":2,"fx_level":2,"motion":true} if path==SETTINGS else {}
	func _write(_path,_data):pass
	func _erase_backup():pass
	func begin_canvas():
		super.begin_canvas()
		mouse=cursor
	func _draw():
		super._draw()
		if cursor.x>0:
			var actor=crew if screen in ["run","crew"] else 0
			var texture=needle.icon(actor,lifting or aim_hover>=0 or intercepts.dragging)
			draw_texture_rect(texture,Rect2(cursor-Vector2(2.,2.),Vector2(40.,40.)),false)
		if cover>0:draw_rect(Rect2(0,0,w,h),Color("06101d",cover))

var app
var ticks=0
var fast=false
var invalid=0

func _initialize():call_deferred("run")
func expect(ok:bool,why:String):
	if ok:return
	invalid+=1
	printerr("FAIL frame ",ticks," ",why)

func one():
	app._process(1./FPS)
	app.queue_redraw()
	await RenderingServer.frame_post_draw
	ticks+=1

func pause(seconds:float):
	for frame in roundi(seconds*FPS):await one()

func screen_pos(point:Vector2)->Vector2:
	return point*app.zoom+app.offset

func pos(action:String,index:int=-2)->Vector2:
	for h in app.hits:
		if h[1]==action and (h[2]==index or index==-2):
			return h[0].get_center()
	expect(false,"no "+action+" "+str(index))
	return Vector2(-1000.,-1000.)

func point(where:Vector2):
	app.cursor=where
	app._pointer_move(-1,screen_pos(where))

func go(where:Vector2,duration:float):
	var start=app.cursor if app.cursor.x>0 else where+Vector2(68.,60.)
	var frames=maxi(1,roundi(duration*FPS))
	for n in frames:
		var u=smoothstep(.0,1.,(n+1.)/frames)
		point(start.lerp(where,u)+Vector2(0.,-sin(u*PI)*21.))
		await one()

func click(action:String,index:int=-2,travel:float=.28):
	await go(pos(action,index),travel)
	app._pointer_down(-1,screen_pos(app.cursor))
	await pause(.067)
	app._pointer_up(-1,screen_pos(app.cursor))
	await one()

func take(tag:String,index:int=0):
	app.release_pointer()
	app.selected=-1
	app._modal_stack.clear()
	app._battle_result={}
	app.modal=""
	app.intercepts.reset()
	app.intel.clear()
	app.cursor=Vector2(-999,-999)
	app._solo.stop()
	var state=Mark.open(tag)
	expect(not state.is_empty(),tag)
	app.screen="run"
	app.v=state.voyage
	app.crew=app.v.d.hero
	app.difficulty=app.v.d.difficulty
	app.fight=state.fight
	for i in index:expect(Mark.move(app.fight,state.keys[i]),tag+str(i))
	app.board=preload("res://scripts/battle_view.gd").new()
	app._transition=app.t+.22
	app._until=app.t+.17
	app.update_music()
	if index==0:app.score.begin(app,app.fight.view())
	print("Scene ",tag," ",index," @ ",ticks," ",app._music_name," ",app.v.info().title)
	await pause(.35)

func drag(subject:String,index:int,where:Vector2):
	await go(pos(subject,index),.36)
	app._pointer_down(-1,screen_pos(app.cursor))
	await pause(.11)
	await go(app.cursor+Vector2(0,-112),.17)
	await go(where,.36)
	await pause(.48)
	app._pointer_up(-1,screen_pos(app.cursor))
	point(Vector2(-999.,-999.))
	await one()

# Enter an event through the route's public actions. The camera cuts time
# between chapters, never invents a card, a name, a reward or an opponent.
func visit(tag:String,path:String,id:int):
	var record=Mark.open(tag)
	for code in record.keys:
		expect(Mark.move(record.fight,code),"bad action "+tag+code)
	var voyage=record.voyage
	expect(voyage.finish_battle(record.fight.view()),"missing letter")
	for token in path.split(" "):
		var name=preload("res://tests/level_review.gd").COMMANDS[token[0]]
		expect(voyage.act("voy_"+name,int(token.substr(1))),"bad landing "+tag+token)
	expect(voyage.info().get("event_id")==id,"missing fish")
	point(Vector2(-999.,-999.))
	app._resume_world({"voyage":voyage,"fight":record.fight,"seconds":ticks/30.})
	print("Post ",tag," ",id," @ ",ticks," ",app.v.info().title)
	await pause(.5)

func lampfish():
	print("Letter begins @ ",ticks)
	await take("C1.2",2)
	await pause(.76)
	await drag("hand",1,pos("mail"))
	expect(app.modal=="send" and app.selected==1,"mail preview")
	await pause(1.16)
	await click("confirm_mail")
	expect(app.fight.s.sent=="1_02","sent the wrong letter")
	await pause(1.)
	await visit("C1.2","v0 k3 n1",16)
	await pause(4.2)
	await click("choose",1)
	await pause(.64)
	await visit("C1.8","c2 l15 t1 k3 a1 r2 n1",17)
	await pause(5.35)
	await click("choose",0)
	await pause(.63)
	await visit("C3.2","v1 n1",18)
	await pause(5.45)
	await click("choose",1)
	await pause(.6)
	await click("deck")
	await pause(.72)
	await click("my_card",app.v.d.deck.find("1_02"))
	point(Vector2(-999.,-999.))
	await pause(2.34)
	expect(app.modal=="card" and app.v.d.fish_carried==1,"letter returned")
	print("Letter ends @ ",ticks)

func run():
	if DisplayServer.get_name()=="headless":
		printerr("Use a real renderer.")
		quit(1)
		return
	fast="--short" in OS.get_cmdline_user_args()
	app=Recording.new()
	app.score=RecordingScore.new()
	root.add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.set_process(false)
	app.set_process_input(false)
	await one()
	if not fast:
		await pause(2.1)
		await click("new")
		app.cursor=Vector2(-900,-900)
		await pause(1.24)
		for h in [1,2,3]:
			await click("crew",h,.26)
			await pause(1.05)
		await take("G3.7",4)
		expect(app.fight.view().hand.size()==10,"the hand is not full")
		await pause(.56)
		await go(pos("hand",1),.41)
		await pause(.9)
		await go(pos("hand",6),.58)
		await pause(1.)
		await go(pos("relic_detail"),.5)
		await pause(1.55)
		app.relics.dismiss(app)
		await lampfish()
		await take("G1.7",7)
		await pause(.81)
		await drag("intercept",-1,pos("aim",1))
		expect(app.fight.s.has("intercepted"),"armor letter")
		await pause(.62)
		await drag("hand",3,Vector2(736,429))
		expect(not app.fight.view().powers.is_empty(),"market power")
		await pause(.55)
		await go(pos("power",0),.34)
		await pause(1.25)
		await take("A2.8",7)
		await pause(.64)
		await drag("hand",1,Vector2(1170,388))
		await pause(.65)
		expect(app.fight.intercept_info().can_send,"red stamp")
		await click("intercept")
		await pause(1.35)
		await click("intercept_keep")
		point(Vector2(-999.,-999.))
		await pause(1.55)
		await take("F1.8")
		await pause(1.88)
		await drag("hand",0,Vector2(1190,365))
		await pause(.53)
		await drag("hand",0,Vector2(1190,365))
		await pause(.76)
		await take("K3.8")
		await pause(2.4)
		await click("aim",2)
		await pause(.73)
		await drag("hand",2,pos("aim",2))
		await pause(.85)
		await take("C2.8")
		await pause(1.60)
		await take("C2.8",9)
		await click("hand",0)
		await pause(.35)
		await click("play")
		await pause(.46)
		await click("ability")
		await pause(.70)
		await click("art",1)
		await pause(.82)
		await click("end")
		point(Vector2(-999.,-999.))
		await pause(1.53)
		expect(app.fight.s.phase==2,"missing transition")
	await take("C2.8",22)
	expect(app.fight.s.foe_hp==37 and app.fight.s.energy==0 and app.fight.s.hp==66,"decision point")
	await pause(.83)
	await go(pos("intent",0),.35)
	await pause(1.42)
	await click("intercept",-1,.57)
	await pause(2.25)
	await go(pos("intercept_keep"),.38)
	await pause(.34)
	await click("intercept_keep",-2,.04)
	point(Vector2(-999.,-999.))
	await pause(1.39)
	expect(app.fight.s.hp==59 and app.fight.s.energy==2,"pure star exchange")
	var slot=-1
	for i in app.fight.s.hand.size():
		if app.book.card(app.fight.s.hand[i]).name=="断龙骨+":slot=i
	expect(slot>=0,"missing finisher")
	await click("hand",slot)
	await pause(1.23)
	await drag("hand",slot,pos("aim",0))
	expect(app.fight.s.outcome=="win","missing final hit")
	await pause(2.11)
	for k in 22:
		app.cover=k/21.
		for voice in app._voices:
			if voice.playing:voice.volume_db-=1.65
		app.music_level=0 if k>=20 else (1 if k>=13 else 2)
		await one()
	print("Captured ",ticks," frames; errors ",invalid)
	app._stop_audio()
	app.queue_free()
	await process_frame
	quit(int(invalid>0))
