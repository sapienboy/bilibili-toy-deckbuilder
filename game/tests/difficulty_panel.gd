extends SceneTree
## godot --headless --path game --script res://tests/difficulty_panel.gd -- rank=1,5 hero=0,1 seed=111,157 sea=024,135 style=basic,plan pool=empty report=...
## The sea argument filters the assigned chart. It cannot override a seed.
## "wide" uses 32 distinct starts, four naturally landing on each chart.
## pool=campaign replays all four couriers through rank four before measuring.
## Replay an individual row with replay=... row=0 trace. A lost voyage is data, an illegal input is an error.
## goal=letter is a separate final-delivery itinerary, never mixed into default runs.
## This pilot measures encounters, not a human win rate or real play time.
## rush plays the first affordable card. style=strike selects the earlier damage-seeking control.
## style=random is an extra control with its own fixed RNG. It never advances the voyage RNG.
## effects adds per-turn, per-card and per-source observations; omit it for the default timing panel.
## tempo uses the planning policy's build but assigns zero value to next-turn promises.
## compare selects a single documented intervention for one style and hero.
const Pilot=preload("res://tests/voyage_pilot.gd")
const Review=preload("res://tests/level_review.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/fight.gd")
const MeasuredFight=preload("res://tests/measured_fight.gd")
const Ledger=preload("res://scripts/registry.gd")
const Book=preload("res://scripts/book.gd")
const Trial=preload("res://scripts/sea_trials.gd")
const Fourth=preload("res://scripts/fourth.gd")
const Mist=preload("res://scripts/mist_chart.gd")
# Only the current charts have a fourth chapter. Old chart symbols stay intact.
const LAST_ACTIONS={"P":"last_path","R":"last_rest","K":"last_knock","O":"last_open"}
const LAST_PILOTS={"last_left":"rush","last_random":"random","last_basic":"basic"}
const SEAS=["024","025","034","035","124","125","134","135"]
const STYLES=["rush","basic","plan"]
var book=Book.new()
var errors=0
var trace=false
var records=[]
var args={}
var earned={}
var campaign={}
var cursor=""
var last_world={}

func _travel_action(code:String)->String:
	var action=LAST_ACTIONS.get(code,Review.COMMANDS.get(code,""))
	return "voy_"+action if not action.is_empty() else ""

func _chapter_counts(rank:int)->Array:
	return [0,0,0,0] if rank==Trial.LAST else [0,0,0]

func _fail(message:String)->Dictionary:
	errors+=1
	if errors<9:printerr("FAIL ",cursor," ",message)
	return {}

func _list(key:String,defaults:Array,allowed:Array,numbers:bool=false)->Array:
	if not args.has(key):return defaults
	var out=[]
	for part in args[key].split(","):
		if numbers and not part.is_valid_int():
			_fail("invalid integer "+part)
			return []
		var value=int(part) if numbers else part
		if not allowed.is_empty() and value not in allowed or key=="seed" and (value<1 or value>=2147483647):
			_fail("invalid "+key+"="+part)
			return []
		if value not in out:out.append(value)
	return out

func _initialize():
	var start=Time.get_ticks_msec()
	for script in [Fight,Voyage,Pilot]:
		if not script.can_instantiate():_fail("an encounter dependency did not compile")
	for arg in OS.get_cmdline_user_args():
		if arg in ["wide","trace","effects","starter_only"]:args[arg]=true
		elif "=" in arg and arg.get_slice("=",0) in ["hero","rank","sea","seed","style","pool","report","replay","row","goal","compare"]:
			args[arg.get_slice("=",0)]=arg.substr(arg.find("=")+1)
		else:_fail("unknown parameter "+arg)
	trace=args.has("trace")
	if args.get("goal","") not in ["","letter"]:_fail("unknown goal")
	if args.has("replay") and errors==0:_replay()
	elif errors==0:_panel()
	if records.is_empty() and errors==0:_fail("empty panel")
	if args.has("report") and errors==0:
		if args.report==args.get("replay",""):_fail("report and replay must differ")
		else:
			var file=FileAccess.open(args.report,FileAccess.WRITE)
			if file:file.store_string(JSON.stringify(records,"\t"))
			else:_fail("cannot write "+args.report)
	print("panel ",records.size()," voyages / ",errors," errors / ",Time.get_ticks_msec()-start," ms headless")
	quit(int(errors!=0))

# Only the sampler knows this key. Never pass the future itinerary to the
# pilot. The fixed arithmetic progression is independent of wins and rewards.
static func assigned(serial:int)->String:
	var route=""
	for chapter in range(1,4):route+=str(Mist.sea(serial,chapter))
	return route

static func stratified()->Array:
	var counts={}
	var sample=[]
	for i in 1024:
		var serial=8100001+19031*i
		var route=assigned(serial)
		if counts.get(route,0)>=4:continue
		counts[route]=counts.get(route,0)+1
		sample.append(serial)
		if sample.size()==SEAS.size()*4:break
	return sample

func _panel():
	var wide=args.has("wide")
	var heroes=_list("hero",range(4),range(4),true)
	var ranks=_list("rank",range(1,Trial.LAST+1),range(1,Trial.LAST+1),true)
	var seeds=_list("seed",stratified() if wide else [111,126,141,157],[],true)
	var seas=_list("sea",SEAS,SEAS)
	seeds=seeds.filter(func(serial):return assigned(serial) in seas)
	if seeds.is_empty():_fail("no assigned chart matched the sea filter")
	var styles=_list("style",STYLES,STYLES+["strike","random","tempo"])
	if args.has("compare"):
		var variant=args.compare
		if variant in LAST_PILOTS or variant=="last_unread":
			if ranks!=[Trial.LAST] or styles.any(func(s):return s not in ["basic","plan"]):_fail("use rank=5 style=basic,plan for the final encounter")
		elif variant=="shear":
			if heroes!=[3] or styles!=["plan"]:_fail("use hero=3 style=plan for shear")
		elif variant in ["first","second","talents","cards","relics","judge"]:
			if heroes!=[0] or styles!=["basic"]:_fail("use hero=0 style=basic for this comparison")
		else:_fail("unknown comparison")
	var pools=_list("pool",["empty"],["empty","earned","campaign","full"])
	if errors:return
	for pool in pools:
		for rank in ranks:
			for style in styles:
				var visits=_chapter_counts(rank)
				var passes=_chapter_counts(rank)
				var total=0
				var turns=0
				var losses=0
				var by_hero=[0,0,0,0]
				for hero in heroes:
					var snapshot=_pool(pool,hero)
					if errors:return
					for serial in seeds:
						var line=_sail(hero,rank,serial,assigned(serial),style,pool,snapshot,[],args.get("goal",""),args.get("compare",""))
						if line.is_empty():return
						records.append(line)
						total+=1
						turns+=line.rounds
						losses+=line.attack_loss
						by_hero[hero]+=int(line.won)
						for i in visits.size():
							visits[i]+=line.boss_seen[i]
							passes[i]+=line.boss_won[i]
				print("%s %s %s n=%d boss=%s pass=%s wins_by_hero=%s rounds=%.1f attack_loss=%.1f"%[
					pool,Trial.NAMES[rank],style,total,visits,passes,by_hero,float(turns)/total,float(losses)/total])

# The frozen pool is installed at the same point as Main.start_run. No award is inserted mid-run.
# earned = one real earlier trip per hero, frozen for all styles. full = boundary fixture of all legal first clears.
func _pool(pool:String,hero:int)->Dictionary:
	var ledger={}
	if pool=="campaign":
		if campaign.is_empty():_train()
		return Ledger.snapshot(campaign,hero)
	if pool=="earned":
		if not earned.has(hero):
			var prior=_sail(hero,1,111,assigned(111),"plan","empty",Ledger.snapshot({},hero))
			if prior.is_empty():return {}
			for fight in prior.battles:
				if fight.boss and fight.won:Ledger.award(ledger,hero,fight.zone,fight.id)
			earned[hero]=Ledger.snapshot(ledger,hero)
		return earned[hero]
	if pool=="full":
		for zone in 6:
			for id in book.boss_pool(zone):Ledger.award(ledger,hero,zone,id)
	return Ledger.snapshot(ledger,hero)

# Build this reference pool from real commands, including every earlier
# choice and unlock check. Exclude the final four rank-five journeys.
func _train():
	var pack=JSON.parse_string(FileAccess.get_file_as_string("res://tests/trial_charts.json"))
	if not pack is Dictionary or not pack.get("campaign") is Array or pack.campaign.size()!=20:
		_fail("missing campaign")
		return
	var ledger={}
	for i in 16:
		var row=pack.campaign[i]
		var h=int(row.hero)
		var level=int(row.rank)
		if level!=floori(i/4.)+1 or Trial.wins(ledger,h)+1!=level:
			_fail("campaign rank out of order")
			return
		var run=_sail(h,level,int(row.seed),row.sea,"plan","ladder",Ledger.snapshot(ledger,h),row.chart)
		if run.is_empty():return
		if not run.won or run.deck!=row.deck or run.relics!=row.relics.map(func(n):return int(n)):
			_fail("first-clear replay diverged")
			return
		for b in run.battles:
			if b.boss:Ledger.award(ledger,h,b.zone,b.id)
		if not Trial.clear(ledger,last_world):
			_fail("campaign first clear rejected")
			return
	campaign=ledger

func _sail(hero:int,rank:int,serial:int,route:String,style:String,pool:String,snapshot:Dictionary,replay:Array=[],goal:String="",comparison:String="")->Dictionary:
	if not replay.is_empty() and route!=assigned(serial):return _fail("recording predates assigned seas or has an inconsistent chart")
	route=assigned(serial)
	cursor="%d/%d/%d/%s/%s/%s"%[hero,rank,serial,route,style,pool]
	var v=Voyage.new()
	v.start(hero,rank,serial)
	if v.d.difficulty!=rank:return _fail("rank rejected")
	if pool!="empty":v.d.unlocks=snapshot.duplicate(true)
	var pilot=Pilot.new(hero,"",style)
	pilot.comparison=comparison
	pilot.letter=goal=="letter"
	var row={"hero":hero,"rank":rank,"seed":serial,"sea":route,"style":style,"pool":pool,"unlocks":snapshot,"rules":v.d.rules,
		"boss_seen":_chapter_counts(rank),"boss_won":_chapter_counts(rank),"battles":[],"ports":[],"chart":[],"attack_loss":0,"low_hp":v.d.hp}
	if args.has("effects"):row.offers=[]
	if args.has("starter_only"):row.starter_only=true
	if style=="random" or comparison=="last_random":row["choice_seed"]=Pilot.RANDOM_SEED
	if not pilot.comparison.is_empty():row["compare"]=pilot.comparison
	var tape=[]
	for chapter in replay:
		tape.append_array(chapter.replace("/"," ").split(" ",false))
	var chart=[]
	for step in 300:
		var d=v.d
		var p=v.info()
		if p.kind=="region" and (p.options.size()!=1 or p.options[0].arg!=Mist.sea(serial,d.chapter)):
			return _fail("choice did not match assigned sea")
		row.low_hp=mini(row.low_hp,d.hp)
		if d.stage=="ending":
			last_world=d
			if tape:return _fail("unused replay commands")
			if p.won and row.boss_won!=_chapter_counts(rank).map(func(_unused):return 1):
				return _fail("missing keeper victory")
			for chapter in chart:row.chart.append(" / ".join(chapter))
			var last=row.battles.back()
			row.merge({"won":p.won,"chapter":d.chapter,"station":last.station,"location":"%d.%d"%[d.chapter,last.station],
				"stop":"送达" if p.won else last.name,"rounds":d.turns,"plays":d.plays,"hp":d.hp,"max_hp":d.max_hp,
				"deck":d.deck,"relics":d.relics,"gold":d.gold,"talent":d.talent,"awakening":d.awakening,"mail":d.mail_count})
			if goal=="letter":
				row.merge({"goal":goal,"letters":d.letters,"fish":d.light,"shipment":d.ship,
					"criteria":Ledger.criteria(d),"qualified":Ledger.completed(d)})
				print("letter ",cursor," ",row.criteria," eligible=",row.qualified)
			if trace:print(cursor," ",row.stop," ",row.chart)
			return row
		if not replay.is_empty() and tape.is_empty():return _fail("incomplete script")
		var cmd="" if tape.is_empty() else tape.pop_front()
		if d.stage=="battle":
			if cmd!="" and not cmd.begins_with("!"):return _fail("expected a fight")
			var f=MeasuredFight.new() if args.has("effects") else Fight.new()
			f.start(d,p.enemy,p.elite,p.battle_seed)
			# Keep the whole journey and preparation identical. Switch the
			# play policy only after the last encounter's hand has been dealt.
			if p.enemy==Fourth.ENEMY and comparison in LAST_PILOTS:pilot=Pilot.new(hero,"",LAST_PILOTS[comparison])
			pilot.embark(d)
			var result=_fight(pilot,f,d,cmd.substr(1) if cmd!="" else "")
			if result.is_empty():return {}
			if args.has("effects"):
				result.measure.relics=d.relics.duplicate()
				result.measure.deck=d.deck.duplicate()
			if result.elite and result.station==1:return _fail("elite at first station")
			if result.boss and result.station!=d.stations:return _fail("keeper outside final station")
			if (d.chapter==4)!=(result.id==Fourth.ENEMY):return _fail("wrong last encounter")
			if result.boss:
				row.boss_seen[d.chapter-1]+=1
				row.boss_won[d.chapter-1]+=int(result.won)
			row.attack_loss+=result.attack_loss
			row.low_hp=mini(row.low_hp,result.low_hp)
			row.battles.append(result)
			chart.back()[-1]+=" !"+result.actions
			if not v.finish_battle(f.view()):return _fail("battle settlement rejected")
			continue
		var pick={}
		if cmd=="":
			var available=p
			if args.has("starter_only") and p.kind=="shop":
				available=p.duplicate(true)
				available.options=available.options.filter(func(opt):return opt.action!="voy_buy" or opt.kind!="card")
			pick=pilot.pick(d,available)
			if args.has("starter_only") and p.kind=="card":
				for opt in p.options:
					if opt.enabled and opt.action=="voy_skip":pick=opt
			if args.has("starter_only") and pick.get("action")=="voy_event" and pick.label in ["迎风放起这对燕子","把两只碗的豁口挨在一起","和他一道敲响头一锣","贴着根，替他割下头一把"]:
				pick=p.options[1]
			if pick.is_empty():return _fail("nothing selectable "+p.title)
			var code=Review.COMMANDS.find_key(pick.action.trim_prefix("voy_"))
			if code==null:code=LAST_ACTIONS.find_key(pick.action.trim_prefix("voy_"))
			if code==null:return _fail("unsupported "+pick.action)
			cmd=code+(str(pick.arg) if pick.arg>=0 else "")
		else:
			var operation=_travel_action(cmd[0])
			if operation.is_empty():return _fail("invalid command "+cmd)
			var arg=-1 if cmd.length()==1 else int(cmd.substr(1))
			for o in p.options:
				if o.action==operation and o.arg==arg and o.enabled:pick=o
			if pick.is_empty():return _fail("cannot replay "+cmd)
		if pick.action in ["voy_region","voy_last_path"]:chart.append([cmd])
		elif pick.action in ["voy_node","voy_last_rest","voy_last_knock"]:chart.back().append(cmd)
		else:chart.back()[-1]+=" "+cmd
		if args.has("effects") and p.kind=="card":
			# Retain actual alternatives, including declined offers. A final
			# deck alone cannot tell how often a particular card was offered.
			var choices=[]
			for item in p.options:
				if item.has("card"):choices.append(item.card)
			row.offers.append([d.chapter,d.floor+1,choices,pick.get("card","")])
		row.ports.append([d.chapter,d.floor+1,p.title,cmd,pick.label,d.hp,d.gold])
		if trace:print(d.chapter,".",d.floor+1," ",cmd," ",pick.label," ",d.hp," / ",d.gold)
		if not v.act(pick.action,pick.arg):return _fail("rejected "+cmd+" "+pick.label)
	return _fail("voyage action limit")

func _fight(pilot,f,d,keys:String)->Dictionary:
	var w=f.view()
	var b={"id":w.enemy,"name":book.enemy(w.enemy).name,"zone":d.map_id,"chapter":d.chapter,"station":d.floor+1,
		"elite":d.page.elite,"boss":book.is_boss(w.enemy),"before":w.hp,"low_hp":w.hp,"attack_loss":0,"actions":"",
		"arts":0,"mail":0,"phase":1}
	if w.enemy==Fourth.ENEMY:b.seal=[]
	for step in 420:
		b.low_hp=mini(b.low_hp,w.hp)
		b.phase=w.phase
		if not w.outcome.is_empty():
			if keys!="" and b.actions!=keys:return _fail("unconsumed battle commands")
			if args.has("effects"):
				b.measure=f.report()
				var stats=b.measure.totals
				if stats.get("cards_played",0)!=w.plays or stats.get("sets",0)!=w.combo_count:
					return _fail("unattributed card or postmark")
				if stats.get("mailed",0)!=b.mail or b.mail!=int(not w.sent.is_empty()):
					return _fail("unattributed delivery")
				if stats.get("mixed_sets",0)!=f.s.total_3colors:
					return _fail("unattributed mixed set")
			b.merge({"won":w.outcome=="win","after":w.hp,"rounds":w.turn,"plays":w.plays,"remaining":w.foe_hp})
			return b
		if keys!="" and step>=keys.length():return _fail("incomplete fight")
		var key=pilot.move(f,w) if keys=="" else keys[step]
		if not Pilot.valid_key(w,key):return _fail("invalid battle command "+key)
		if w.enemy==Fourth.ENEMY and key==".":
			b.seal.append({"turn":w.turn,"phase":w.phase,"progress":w.mechanic_progress,
				"hp":w.hp,"foe_hp":w.foe_hp,"per_hit":w.per_hit,"hits":w.hits,"block":w.block,"cut":w.cut,
				"ink_colors":w.get("ink_colors",[]),"kept_suits":w.get("kept_suits",[])})
		if trace:
			var label=book.card(w.hand[Pilot.HAND.find(key)]).name if key in Pilot.HAND else ""
			print("  ",b.name," T",w.turn," ",w.hp,"/",w.foe_hp," ",key," ",label," ",w.energy,"能 ",w.resource)
			if key==".":
				print("  round ",b.name," ",w.turn," ",w.pattern," ",w.per_hit,"x",w.hits,
					" shield=",w.block," cut=",w.cut," hp=",w.hp," foe=",w.foe_hp,
					" stars=",w.stars," scales=",w.scales," sets=",w.combo_count," arts=",w.art_count)
		if args.has("effects"):
			if key in Pilot.HAND:f.begin_action(w,"card",w.hand[Pilot.HAND.find(key)])
			elif key in Pilot.HAND.to_upper():f.begin_action(w,"mail",w.hand[Pilot.HAND.find(key.to_lower())])
			elif key==".":f.begin_action(w,"end")
			elif key in "123":f.begin_action(w,"art")
			else:f.begin_action(w,"aim")
		if not pilot.apply(f,w,key):return _fail("illegal "+b.name+" "+b.actions+" "+key)
		if args.has("effects"):f.finish_action()
		b.actions+=key
		w=f.view()
		if key==".":
			b.attack_loss+=w.last_attack.get("loss",0)
			if b.has("seal"):b.seal.back()["loss"]=w.last_attack.get("loss",0)
		elif key in "123":b.arts+=1
		elif key in Pilot.HAND.to_upper():b.mail+=1
	return _fail("battle action limit "+b.name+" "+b.actions)

func _replay():
	var rows=JSON.parse_string(FileAccess.get_file_as_string(args.replay))
	var i=int(args.get("row","0"))
	if not rows is Array or i not in range(rows.size()):
		_fail("invalid replay row")
		return
	var src=rows[i]
	if not src is Dictionary or not src.get("battles",[]) is Array or src.get("battles",[]).is_empty():
		_fail("no encounters in replay")
		return
	var recorded=src.battles[0].has("measure")
	if recorded:args.effects=true
	var snapshot=_pool(src.pool,int(src.hero))
	if errors:return
	if src.pool=="ladder":
		# A recorded awarded pool belongs to that particular departure.
		# It is replay-only. A fresh ladder must earn every entry again.
		if not src.get("unlocks") is Dictionary:
			_fail("missing departure record")
			return
		var prior={"seas_by_hero":{str(int(src.hero)):src.unlocks.get("seas",[])},"bosses":src.unlocks.get("bosses",[])}
		snapshot=Ledger.snapshot(prior,int(src.hero))
		if JSON.parse_string(JSON.stringify(snapshot))!=src.unlocks:
			_fail("inconsistent departure record")
			return
	var row=_sail(int(src.hero),int(src.rank),int(src.seed),src.sea,src.style,src.pool,snapshot,src.chart,src.get("goal",""),src.get("compare",""))
	if row.is_empty():return
	var check_row=row
	# A compact report can be replayed with instrumentation. Compare every
	# original field and preserve the added measurements in the output.
	if not recorded and args.has("effects"):
		check_row=row.duplicate(true)
		check_row.erase("offers")
		for encounter in check_row.battles:encounter.erase("measure")
	if JSON.parse_string(JSON.stringify(check_row))!=src:
		_fail("replay mismatch")
		return
	records.append(row)
	print("Replay OK ",cursor," ",row.stop," ",row.rounds," rounds ",row.plays," plays")
