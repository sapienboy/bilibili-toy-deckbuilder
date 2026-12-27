extends "res://tests/difficulty_panel.gd"
## godot --headless --path game --script res://tests/trial_campaign.gd
## Add -- regenerate to plan from the fixed starts and replace the fixture only
## after Main.act, disk saves, the campaign and the final letter have all passed.
## A separate empty profile first meets the story conditions below rank five.
## No action script supplies cards, outcomes, unlocks, currency or health.
const FIXTURE="res://tests/trial_charts.json"
const ORDER=[0,1,3,2]
# Coverage starts only. Mist assigns each sea and the regular game draws
# keepers and rewards. No profile is carried over from the control.
const CONTROL=6190867
const SEEDS=[
	[6190866,5813365,5814399,5817110,5820251],
	[5809504,5812215,5815012,5817852,5820520],
	[5811278,5812914,5815582,5818465,5822638],
	[5810988,5815935,5816281,5819164,5822821]
]

class Post extends "res://scripts/main.gd":
	var folder:String
	var serial:int
	func _profile_path(path:String)->String:
		return folder.path_join(path.get_file())
	func _voyage_seed()->int:
		return serial

var app
var sandbox:String
var spot=""
var checks=0
var played=0
var letters=0
var battles=0
var bosses=0
var landings=0
var receipts=0
var resumes=[0,0,0]
var final_resumes=[0,0,0]
var final_saved=false
var last_wins=0
var epochs=0
var settled={}
var frozen={}
var saved=false
var current=0

func _initialize():
	call_deferred("_run")

func _check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		cursor=spot
		_fail(why)
	return ok

func _read_script(path:String):
	var file=FileAccess.open(path,FileAccess.READ)
	if not file:
		_fail("could not open "+path)
		return null
	var source=JSON.parse_string(file.get_as_text())
	if source==null:_fail("invalid chart JSON")
	return _typed(source)

# All numeric fields in the fixture are integers. Godot reads JSON as floats,
# including the nested arrays used for a whole battle or the final relic list.
func _typed(value):
	if value is float:return int(value) if value==int(value) else value
	if value is Array:return value.map(_typed)
	if value is Dictionary:
		for key in value:value[key]=_typed(value[key])
	return value

func _compact(run:Dictionary)->Dictionary:
	var list=[]
	for f in run.battles:
		list.append([f.chapter,f.station,f.id,f.before,f.after,f.rounds,f.plays])
	var end=[run.hp,run.max_hp,run.rounds,run.plays,run.mail,run.gold,run.talent,run.awakening]
	return {"rules":run.get("rules",6),"hero":run.hero,"rank":run.rank,"seed":run.seed,"sea":run.sea,"chart":run.chart,
		"encounters":list,"summary":end,"deck":run.deck,"relics":run.relics}

func _generate(source:String)->Dictionary:
	var low=_sail(2,1,CONTROL,assigned(CONTROL),"plan","empty",Ledger.snapshot({},2),[],"letter")
	if not _check(not low.is_empty() and Ledger.story_complete(last_world) and not Ledger.completed(last_world),"need an eligible story below rank five"):return {}
	var pack={"control":_compact(low),"campaign":[]}
	if source!="":
		var rows=_read_script(source)
		if not _check(rows is Array and rows.size()==20,"need 20 source rows"):return {}
		for row in rows:pack.campaign.append(_compact(row))
		return pack
	var ledger={}
	for rank in range(1,Trial.LAST+1):
		for hero in ORDER:
			spot="plan %d/%d"%[hero,rank]
			if not _check(Trial.allowed(ledger,hero,rank),"locked campaign start"):return {}
			var goal="letter" if rank==5 and hero==2 else ""
			var serial=SEEDS[hero][rank-1]
			var run=_sail(hero,rank,serial,assigned(serial),"plan","ladder",Ledger.snapshot(ledger,hero),[],goal)
			if run.is_empty():return {}
			if not _check(run.won,"planner stopped at "+run.location+" "+run.stop):return {}
			for b in run.battles:
				if b.boss and b.won and b.zone!=Fourth.MAP:Ledger.award(ledger,hero,b.zone,b.id)
			if not _check(Trial.clear(ledger,last_world),"rank rejected"):return {}
			if goal!="" and not _check(run.qualified,"last trip missed a delivery condition"):return {}
			pack.campaign.append(_compact(run))
	return pack

func _publish(pack:Dictionary):
	var rows=[]
	for entry in pack.campaign:rows.append(JSON.stringify(entry))
	var text="{\n\"control\":"+JSON.stringify(pack.control)+",\n\"campaign\":[\n"+",\n".join(rows)+"\n]}\n"
	var temp=sandbox.path_join("verified.json")
	var file=FileAccess.open(temp,FileAccess.WRITE)
	if not _check(file!=null,"could not create candidate"):return
	file.store_string(text)
	file.close()
	if not _check(FileAccess.get_file_as_string(temp)==text,"candidate did not flush"):return
	if _check(DirAccess.rename_absolute(temp,ProjectSettings.globalize_path(FIXTURE))==OK,"could not replace charts"):
		print("Updated ",FIXTURE)

func _run():
	var source=""
	var regenerate=false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("source="):source=arg.trim_prefix("source=")
		elif arg=="regenerate":regenerate=true
		else:_fail("unknown option "+arg)
	var pack=_generate(source) if regenerate or source!="" else _read_script(FIXTURE)
	if errors or not _check(pack is Dictionary and pack.has_all(["control","campaign"]) and pack.campaign.size()==20,"campaign shape"):
		quit(1)
		return
	sandbox=ProjectSettings.globalize_path("res://../.work/levels_balance/run_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]).simplify_path()
	if not _check(not DirAccess.dir_exists_absolute(sandbox),"profile already exists"):
		quit(1)
		return
	for group in ["control","campaign"]:
		var path=sandbox.path_join(group)
		if not _check(DirAccess.make_dir_recursive_absolute(path)==OK,"profile folder"):break
		_restart(path)
		if not _check(app._record.get("runs",0)==0 and not app._can_continue and not Ledger.has_final(app._record),"not a fresh profile"):break
		var script=[pack.control] if group=="control" else pack.campaign
		for index in script.size():
			current=index
			spot="%s row %d"%[group,index]
			if not _trip(script[index],group=="control"):
				if not errors:_fail("trip incomplete")
				break
		if errors:break
		if group=="control":
			print("Below rank five: story complete, final letter locked. ",battles," battles, ",landings," stations.")
			landings=0
			battles=0
			bosses=0
			receipts=0
			letters=0
			resumes=[0,0,0]
			epochs=0
		if group=="campaign":
			_check(_levels()==[5,5,5,5] and app._record.wins==20 and app._record.runs==20,"campaign totals")
			var sailed=pack.campaign.map(func(x):return x.sea)
			for route in SEAS:_check(route in sailed,"unvisited chart "+route)
			for h in ORDER:_check(Ledger.snapshot(app._record,h).seas.size()==6,"courier missed a sea")
			_check(landings==612 and battles>=64 and bosses==64 and last_wins==4,"incomplete route coverage")
			_check(resumes==[7,7,6] and final_resumes==[1,2,1],"missing cold restart")
			_check(Ledger.has_final(app._record) and app._record.true_ending,"epilogue lost after restart")
			_go("office",2)
			_go("reel",2)
			_check(app.modal=="reel" and app.reel_id==2,"final screening unavailable")
			_dismiss()
	if app!=null:app.free()
	if errors==0 and regenerate:_publish(pack)
	print("Trial campaign ",checks," checks, ",errors," failures | ",played," wins, ",landings," stations, ",battles," battles, ",bosses," keepers, ",receipts," receipts, ",letters," mailed, restores ",resumes," + ",final_resumes,", scenes ",epochs)
	await process_frame
	quit(int(errors!=0))

func _restart(path:String):
	if is_instance_valid(app):app.free()
	app=Post.new()
	app.folder=path
	root.add_child(app)
	app.set_process(false)
	epochs+=1
	if not app.muted:
		_go("options")
		_go("sound")
		if app._motion:_go("motion")
		_go("back")

func _go(action:String,arg:int=-1):
	# Advance the animation clock, leaving the same input guards as the game.
	app.t=maxf(app.t+1.,app._until+.02)
	app.act(action,arg)
	if not app._battle_result.is_empty():
		settled=app._battle_result
		app.t=app._until+.02
		app._process(.01)

func _dismiss():
	for _step in 12:
		if app.modal=="reel":_go("next_frame")
		elif app.modal=="receipt":
			receipts+=1
			_go("back")
		else:break

func _levels()->Array:
	var out=[]
	for hero in 4:out.append(app.level_wins(hero))
	return out

func _persist()->bool:
	var before=app.v.save_data()
	var fight=app.fight.save_data()
	var ranks=_levels()
	var mode=current%3
	var slot=2+floori(current/3.)%3
	if mode==1:_go("quick_save")
	_go("pause")
	if mode==2:
		_go("save")
		_go("slot_pick",slot)
		if app.modal=="overwrite":_go("slot_confirm")
		if not _check(app.modal=="save","manual save failed"):return false
		_go("back")
	_go("home")
	if not _check(app.screen=="home" and not app._progress_error,"save before restart"):return false
	_restart(app.folder)
	if not _check(app._can_continue and _levels()==ranks,"restart lost progress"):return false
	match mode:
		0:_go("resume")
		1:_go("quick_load")
		2:
			_go("load")
			_go("slot_pick",slot)
	if mode>0:
		if not _check(app.modal=="restore_slot","slot confirmation missing"):return false
		_go("slot_confirm")
	if not _check(app.screen=="run" and app.modal=="" and app.v.save_data()==before and app.fight.save_data()==fight,"restored state differs"):return false
	if before.chapter==4:
		final_resumes[mode]+=1
		final_saved=true
	else:
		resumes[mode]+=1
		saved=true
	return true

func _trip(row:Dictionary,control:bool)->bool:
	var hero=int(row.hero)
	var rank=int(row.rank)
	var before=_levels()
	if not control and not _check(hero==ORDER[current%4] and rank==floori(current/4.)+1,"order mismatch"):return false
	if not _check(before[hero]+1==rank and app.level_cap(hero)==rank,"rank gate before start"):return false
	frozen=Ledger.snapshot(app._record,hero)
	app.serial=int(row.seed)
	if not _check(row.sea==assigned(app.serial),"fixture requests a different sea than the game"):return false
	_go("new")
	_go("crew",hero)
	if rank<Trial.LAST:
		_go("difficulty",rank+1)
		if not _check(app.difficulty<=rank,"selected a locked rank"):return false
		_go("preview_level",rank+1)
		_go("start")
		if not _check(app.screen=="crew" and app.preview_level==rank+1,"departed during preview"):return false
		_go("back")
	_go("difficulty",rank)
	_go("start")
	_dismiss()
	if not _check(app.screen=="run" and app.crew==hero and app.difficulty==rank and app.v.d.seed_value==app.serial and app.v.d.unlocks==frozen,"incorrect departure"):return false
	if not _check(row.get("rules",6)==7 and app.v.d.get("rules",6)==7,"wrong voyage rules"):return false
	saved=false
	final_saved=false
	var next=0
	var length=4 if rank==Trial.LAST else 3
	if not _check(row.chart.size()==length,"missing chapter"):return false
	for chapter in length:
		var stops=row.chart[chapter].split("/")
		if not _check(stops.size()==(Fourth.STOPS if chapter==3 else Voyage.STATIONS+1),"bad chapter chart"):return false
		for station in stops.size():
			for token in stops[station].split(" ",false):
				spot="%s #%d H%d R%d %d.%d %s"%["control" if control else "campaign",current,hero,rank,chapter+1,station,token]
				_dismiss()
				if not _check(app.modal=="" and app.screen=="run","unexpected screen "+app.modal):return false
				if token.begins_with("!"):
					if not _check(next<row.encounters.size(),"extra battle"):return false
					if not _battle(token.substr(1),row.encounters[next]):return false
					next+=1
				elif not _choose(token):return false
				if not _check(app.v.d.unlocks==frozen and not app._progress_error,"in-voyage unlock change or storage error"):return false
	var d=app.v.d
	for i in 3:
		if not _check(d.history.size()>=3 and d.history[i]==int(row.sea[i]),"departed on an unassigned chart"):return false
	if not _check(d.stage=="ending" and app.v.info().won and saved and next==row.encounters.size(),"missing win"):return false
	if not _check(d.chapter==length and final_saved==(length==4) and d.get("seal_lifted",false)==(length==4),"wrong finish or fourth chapter restart"):return false
	if not _check([d.hp,d.max_hp,d.turns,d.plays,d.mail_count,d.gold,d.talent,d.awakening]==row.summary and d.deck==row.deck and d.relics==row.relics,"arrival mismatch"):return false
	before[hero]+=1
	if not _check(before==_levels() and app.new_rank==(rank+1 if rank<Trial.LAST else 0),"wrong courier advanced"):return false
	if control and not _check(Ledger.story_complete(d),"control did not meet the story conditions"):return false
	if not control and current==19:
		if not _final_letter():return false
	else:
		_go("puzzle")
		_go("reel",2)
		if not _check(not Ledger.has_final(app._record) and not app._record.get("true_ready",false) and app.modal=="" and not Ledger.completed(d),"premature final delivery"):return false
	if not control:played+=1
	_go("finish")
	_restart(app.folder)
	return _check(not app._can_continue and _levels()==before and app._read(app.SLOT).is_empty(),"cold start revived a trip or lost rank")

func _choose(token:String)->bool:
	var action=_travel_action(token[0])
	if not _check(not action.is_empty(),"unknown travel action"):return false
	var arg=int(token.substr(1)) if token.length()>1 else -1
	var options=app.v.info().options
	if action=="voy_region" and not _check(options.size()==1 and options[0].arg==Mist.sea(app.v.d.seed_value,app.v.d.chapter),"chapter is not sealed to its assigned sea"):return false
	for index in options.size():
		var o=options[index]
		if o.action!=action or o.arg!=arg or not o.enabled:continue
		if action in ["voy_node","voy_last_path","voy_last_rest","voy_last_knock"]:landings+=1
		if action=="voy_deck":_go("inspect",index)
		_go("choose",index)
		return true
	return _check(false,"no enabled match "+app.v.info().title)

func _battle(keys:String,expected:Array)->bool:
	if not _check(app.v.d.stage=="battle","missing battle"):return false
	if not _check(app.fight.s.get("rules",6)==7,"wrong combat rules"):return false
	var d=app.v.d
	var first=app.fight.view()
	var zone=d.map_id
	if not _check((d.chapter==4)==(first.enemy==Fourth.ENEMY),"fourth chapter encounter"):return false
	if not _check(d.floor>0 or not d.page.elite,"first station is an elite"):return false
	var hero=d.hero
	var old=Ledger.snapshot(app._record,hero)
	var earlier=[]
	if book.is_boss(first.enemy):
		for h in 4:earlier.append(Ledger.snapshot(app._record,h).seas)
	var actual=[d.chapter,d.floor+1,first.enemy,first.hp]
	if not _check(actual==expected.slice(0,4),"departure expected %s got %s"%[expected.slice(0,4),actual]):return false
	settled={}
	for i in keys.length():
		var key=keys[i]
		if not _check(app._on_board(),"battle ended before input "+str(i)):return false
		var w=app.fight.view()
		if not _check(Pilot.valid_key(w,key),"unknown battle action "+key):return false
		if key in Pilot.TARGETS:_go("aim",Pilot.TARGETS.find(key))
		elif key==".":_go("end")
		elif key in "123":
			_go("ability")
			_go("art",int(key)-1)
		else:
			var slot=Pilot.HAND.find(key.to_lower())
			if not _check(slot in range(w.hand.size()),"illegal card slot"):return false
			_go("hand",slot)
			if not _check(app.selected==slot,"selection failed"):return false
			if key==key.to_upper():
				_go("mail")
				if not _check(app.modal=="send","mail confirmation missing"):return false
				_go("confirm_mail")
				letters+=1
			else:_go("play")
		var after=settled if not settled.is_empty() else app.fight.view()
		var accepted=after.plays==w.plays+1
		if key in Pilot.TARGETS:accepted=after.target==Pilot.TARGETS.find(key)
		elif key==".":accepted=after.turn==w.turn+1 or not settled.is_empty()
		elif key in "123":accepted=after.art_count==w.art_count+1
		elif key in Pilot.HAND.to_upper():accepted=after.sent==w.hand[Pilot.HAND.find(key.to_lower())]
		if not _check(accepted,"unresolved battle action "+str(i)+" "+key):return false
		if not (final_saved if zone==Fourth.MAP else saved) and app._on_board() and app.fight.view().plays>0:
			if not _persist():return false
	if not _check(settled.get("outcome")=="win","combat not won"):return false
	actual=[settled.hp,settled.turn,settled.plays]
	if not _check(actual==expected.slice(4),"settlement expected %s got %s"%[expected.slice(4),actual]):return false
	battles+=1
	if book.is_boss(first.enemy):
		bosses+=1
		var earned=Ledger.snapshot(app._record,hero)
		if zone==Fourth.MAP:
			last_wins+=1
			if not _check(first.enemy==Fourth.ENEMY and old==earned and app.modal!="receipt","a fourth chapter win unlocked ordinary loot"):return false
			return _check(app.v.d.get("seal_lifted",false) and app.v.d.page.kind=="fourth" and app.v.d.page.step==3,"missing last decision")
		var is_new=zone not in old.seas or first.enemy not in old.bosses
		if not _check(zone in earned.seas and first.enemy in earned.bosses and is_new==(app.modal=="receipt"),"first clear receipt mismatch"):return false
		for h in 4:
			var zones=earlier[h]
			if h==hero and zone not in zones:zones.append(zone)
			if not _check(Ledger.snapshot(app._record,h).seas==zones,"wrong courier got first-clear cards"):return false
	return true

func _final_letter()->bool:
	var record=app._record
	if not _check(Ledger.has_final(record) and Ledger.completed(app.v.d) and not record.get("true_ending",false),"last letter not available"):return false
	if not _check(record.get("messenger",-1)==app.crew and record.get("dawn_seal",-1)==app.crew,"wrong messenger"):return false
	_go("puzzle")
	if not _check(app.modal=="puzzle","missing puzzle"):return false
	for slot in [0,3,6]:_go("move_seal",slot)
	_go("deliver")
	if not _check(app.modal=="puzzle" and app.puzzle_sent and not record.get("true_ending",false),"invalid seal transfer delivered"):return false
	_go("move_seal",4)
	_go("deliver")
	if not _check(app.modal=="reel" and app.reel_id==2 and record.get("true_ending",false),"missing true ending"):return false
	_dismiss()
	return true
