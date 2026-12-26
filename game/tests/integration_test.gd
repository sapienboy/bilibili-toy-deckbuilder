extends SceneTree
## Main-scene test. Exercise real application actions with JSON snapshots isolated from user://.
class TestPost extends "res://scripts/main.gd":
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
		for k in 2:
			one_run(hero,k)
	check(wins>=4 and mails>=16,"complete voyages with deliveries")
	check(app._record.get("stamps",[]).size()>18,"persistent collection")
	check(total_fights>=50,"many fights")
	print("Integration: ",checks," checks, ",failures," failures, ",wins,"/",routes," wins. Turns ",total_turns,", cards ",total_plays,", fights ",total_fights,", letters ",mails,". Scenes ",seen.keys())
	app.queue_free()
	await process_frame
	quit(1 if failures else 0)

func one_run(hero,k):
	seed(9713+hero*17+k)
	go("new")
	go("crew",hero)
	go("difficulty",0)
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
			battle()
			continue
		var pick=-1
		var best=-200.0
		for i in info.options.size():
			var o=info.options[i]
			if not o.enabled or o.action=="voy_cancel":continue
			# Two deliberate paths per courier, ties go to the first offer.
			var score=0.0
			match o.action:
				"voy_region":score=100 if o.map_id%2==k else -1
				"voy_card","voy_deck":score+=app.book.card(o.card).rank*(4 if kind!="erase" else -4)
				"voy_node":
					if o.kind=="camp" and d.hp<d.max_hp-10:score+=10
					if o.kind=="elite" and d.hp>d.max_hp*.75:score+=1
					if o.kind=="shop" and d.gold>60:score+=2
				"voy_challenge":score+=8 if o.arg==2 else 0
				"voy_stamp":score=10 if i==(d.chapter+k-1)%3 else 0
				"voy_talent":score=9 if i==k else 0
				"voy_camp":
					if d.hp<d.max_hp*.7 and o.arg==0:score+=12
				"voy_skip","voy_leave": score-=8
				"voy_buy":score+=4 if o.kind=="relic" else 0
			if score>best:
				best=score
				pick=i
		if pick<0:
			check(false,"stuck in "+kind)
			return
		if d.stage=="deckpick":
			go("inspect",pick)
			check(app.overlay_index==pick,"inspect")
		go("choose",pick)
	check(false,"maximum number of choices")

func battle():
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
		var idx=-1
		var best=-20.0
		for i in s.hand.size():
			var c=app.book.card(s.hand[i])
			if c.cost>s.energy:continue
			var value=c.rank*.55
			if c.cost==0:value+=1.2
			if c.suit not in s.stamps:value+=2
			if "伤" in c.text:value+=2.0
			if s.incoming>=5 and "盾" in c.text:value+=1.9
			if "击败" in app.fight.preview(i):value+=15
			if value>best:
				best=value
				idx=i
		if idx<0:
			go("end")
			continue
		go("hand",idx)
		if s.turn==1 and s.can_mail and not app.book.is_boss(s.enemy) and s.energy==3 and step==0:
			go("mail")
			check(app.modal=="send","mail confirm")
			go("confirm_mail")
			mails+=1
			if app.v.d.stage=="battle":check(app.fight.view().sent!="","mail sent")
		else:
			go("play")
	check(false,"battle timed out")
