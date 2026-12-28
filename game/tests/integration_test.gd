extends SceneTree
## Main-scene test. Exercise real application actions with JSON snapshots isolated from user://.
class TestPost extends "res://scripts/main.gd":
	var serial=1
	func _voyage_seed()->int:return serial
	var sandbox={}
	func _read(path):
		return JSON.parse_string(sandbox[path]) if path in sandbox else {}
	func _write(path,data):
		sandbox[path]=JSON.stringify(data,"",false,true)
	func _erase_backup():
		pass

var app
var checks=0
var failures=0
var routes=0
var total_fights=0
var total_turns=0
var total_plays=0
var mails=0
var wins=0
var seen={}

func _initialize():
	call_deferred("_run")

func check(ok:bool,why:String):
	checks+=1
	if not ok:
		failures+=1
		if failures<6: printerr("FAIL ",why)

func go(action,arg=-1):
	app.t+=1.0
	app._until=0
	app.act(action,arg)
	if not app._battle_result.is_empty():
		app.t+=2.0
		app._process(.02)

func persist():
	var raw=app._read(app.SLOT)
	var snap=app.v.save_data()
	var before=app.fight.view() if app.v.d.stage=="battle" else {}
	go("pause")
	go("home")
	app._checkpoint=raw
	app._can_continue=app._valid_save(raw)
	go("resume")
	check(app.screen=="run" and app.v.save_data()==snap,"restored voyage")
	if before:
		check(app.fight.view()==before,"restored battle")

func _run():
	app=TestPost.new()
	app.sandbox[app.SETTINGS]=JSON.stringify({"muted":true})
	root.add_child(app)
	app._motion=false
	app.set_process(false)
	await process_frame
	check(app.screen=="home","home")
	go("help")
	go("overlay_page",3)
	go("back")
	go("archive")
	go("tab",0)
	go("rank",4)
	go("catalog_card",49)
	check(app.modal=="card","codex card")
	go("back")
	go("back")
	check(app.screen=="home" and app.modal=="","codex back")
	for hero in 4:
		for k in 3:
			one_run(hero,k)
	check(wins>=6 and mails>=24,"complete voyages with deliveries")
	check(app._record.get("stamps",[]).size()>18,"persistent collection")
	check(total_fights>=50,"many fights")
	print("Integration: ",checks," checks, ",failures," failures, ",wins,"/",routes," wins. Turns ",total_turns,", cards ",total_plays,", fights ",total_fights,", letters ",mails,". Scenes ",seen.keys())
	app.queue_free()
	await process_frame
	quit(1 if failures else 0)

func one_run(hero,k):
	seed(9713+hero*17+k)
	# Three published progression routes per courier. The growing collection still changes the draws.
	var planned=preload("res://tests/trial_campaign.gd").SEEDS
	app.serial=planned[hero][k]
	var pilot=preload("res://tests/voyage_pilot.gd").new(hero,"","plan")
	go("new")
	go("crew",hero)
	go("difficulty",1)
	go("start")
	if app.modal=="replace":go("confirm_start")
	check(app.screen=="run" and app.v.d.hero==hero,"chosen courier")
	routes+=1
	for _j in 220:
		if app.modal in ["reel","receipt"]:go("back")
		var d=app.v.d
		var info=app.v.info()
		var kind=info.kind
		if not seen.has(kind):
			seen[kind]=true
			if d.stage!="ending":persist()
		if d.stage=="ending":
			wins+=int(info.won)
			total_turns+=d.turns
			total_plays+=d.plays
			check(not app._can_continue and app._read(app.SLOT).is_empty(),"closed voyage")
			go("journal")
			go("back")
			go("finish")
			return
		if d.stage=="battle":
			battle(pilot)
			continue
		# Pick a visible icon, then read choices and prices after landing.
		var chosen=pilot.pick(d,info)
		var pick=info.options.find(chosen)
		if pick<0:
			check(false,"stuck in "+kind)
			return
		if d.stage=="deckpick":
			go("inspect",pick)
			check(app.overlay_index==pick,"inspect")
		go("choose",pick)
	check(false,"maximum number of choices")

func battle(pilot):
	pilot.embark(app.v.d)
	total_fights+=1
	go("deck")
	go("buffs")
	go("back")
	check(app.modal=="deck","nested deck navigation")
	go("back")
	for step in 260:
		if app.v.d.stage!="battle":return
		var s=app.fight.view()
		if step==1:persist()
		# Play every action through the same hit handlers as a person. Reuse the
		# public-information pilot so tougher keepers still test long sessions,
		# without peeking at the projected post-turn life total.
		var key=pilot.move(app.fight,s)
		if key in pilot.TARGETS:
			go("aim",pilot.TARGETS.find(key))
		elif key==".":
			go("end")
		elif key in "123":
			go("ability")
			go("art",int(key)-1)
		else:
			var idx=pilot.HAND.find(key.to_lower())
			if idx not in range(s.hand.size()):
				check(false,"invalid slot "+key)
				return
			go("hand",idx)
			if key==key.to_upper():
				go("mail")
				check(app.modal=="send","mail confirm")
				go("confirm_mail")
				mails+=1
				if app.v.d.stage=="battle":check(app.fight.view().sent!="","mail sent")
			else:
				pilot.observe(s,idx)
				go("play")
	check(false,"battle timed out")
