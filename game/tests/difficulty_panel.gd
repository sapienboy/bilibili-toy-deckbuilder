extends SceneTree
## godot --headless --path game --script res://tests/difficulty_panel.gd -- rank=1,5 hero=0,1 seed=111,157 sea=024,135 style=basic,plan pool=empty report=...
## Defaults are the short panel. "wide" crosses four seeds, eight sea combinations and every hero.
## Replay an individual row with replay=... row=0 trace. A lost voyage is data, an illegal input is an error.
## goal=letter is a separate final-delivery itinerary, never mixed into default runs.
## This pilot measures encounters, not a human win rate or real play time.
const Pilot=preload("res://tests/voyage_pilot.gd")
const Review=preload("res://tests/level_review.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/fight.gd")
const Ledger=preload("res://scripts/registry.gd")
const Book=preload("res://scripts/book.gd")
const Trial=preload("res://scripts/sea_trials.gd")
const SEAS=["024","025","034","035","124","125","134","135"]
const STYLES=["rush","basic","plan"]
var book=Book.new()
var errors=0
var trace=false
var records=[]
var args={}
var earned={}
var cursor=""
var last_world={}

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
		if arg in ["wide","trace"]:args[arg]=true
		elif "=" in arg and arg.get_slice("=",0) in ["hero","rank","sea","seed","style","pool","report","replay","row","goal"]:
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

func _panel():
	var wide=args.has("wide")
	var heroes=_list("hero",range(4),range(4),true)
	var ranks=_list("rank",range(1,Trial.LAST+1),range(1,Trial.LAST+1),true)
	var seeds=_list("seed",[111,126,141,157] if wide else [111,157],[],true)
	var seas=_list("sea",SEAS if wide else ["024","135"],SEAS)
	var styles=_list("style",STYLES,STYLES)
	var pools=_list("pool",["empty"],["empty","earned","full"])
	if errors:return
	for pool in pools:
		for rank in ranks:
			for style in styles:
				var visits=[0,0,0]
				var passes=[0,0,0]
				var total=0
				var turns=0
				var losses=0
				var by_hero=[0,0,0,0]
				for hero in heroes:
					var snapshot=_pool(pool,hero)
					for serial in seeds:
						for route in seas:
							var line=_sail(hero,rank,serial,route,style,pool,snapshot,[],args.get("goal",""))
							if line.is_empty():return
							records.append(line)
							total+=1
							turns+=line.rounds
							losses+=line.attack_loss
							by_hero[hero]+=int(line.won)
							for i in 3:
								visits[i]+=line.boss_seen[i]
								passes[i]+=line.boss_won[i]
				print("%s %s %s n=%d boss=%s pass=%s wins_by_hero=%s rounds=%.1f attack_loss=%.1f"%[
					pool,Trial.NAMES[rank],style,total,visits,passes,by_hero,float(turns)/total,float(losses)/total])

# The frozen pool is installed at the same point as Main.start_run. No award is inserted mid-run.
# earned = one real earlier trip per hero, frozen for all styles. full = boundary fixture of all legal first clears.
func _pool(pool:String,hero:int)->Dictionary:
	var ledger={}
	if pool=="earned":
		if not earned.has(hero):
			var prior=_sail(hero,1,111,"024","plan","empty",Ledger.snapshot({},hero))
			if prior.is_empty():return {}
			for fight in prior.battles:
				if fight.boss and fight.won:Ledger.award(ledger,hero,fight.zone,fight.id)
			earned[hero]=Ledger.snapshot(ledger,hero)
		return earned[hero]
	if pool=="full":
		for zone in 6:
			for id in book.boss_pool(zone):Ledger.award(ledger,hero,zone,id)
	return Ledger.snapshot(ledger,hero)

func _sail(hero:int,rank:int,serial:int,route:String,style:String,pool:String,snapshot:Dictionary,replay:Array=[],goal:String="")->Dictionary:
	cursor="%d/%d/%d/%s/%s/%s"%[hero,rank,serial,route,style,pool]
	var v=Voyage.new()
	v.start(hero,rank,serial)
	if v.d.difficulty!=rank:return _fail("rank rejected")
	if pool!="empty":v.d.unlocks=snapshot.duplicate(true)
	var pilot=Pilot.new(hero,route,style)
	pilot.letter=goal=="letter"
	var row={"hero":hero,"rank":rank,"seed":serial,"sea":route,"style":style,"pool":pool,"unlocks":snapshot,
		"boss_seen":[0,0,0],"boss_won":[0,0,0],"battles":[],"ports":[],"chart":[],"attack_loss":0,"low_hp":v.d.hp}
	var tape=[]
	for chapter in replay:
		tape.append_array(chapter.replace("/"," ").split(" ",false))
	var chart=[]
	for step in 300:
		var d=v.d
		var p=v.info()
		row.low_hp=mini(row.low_hp,d.hp)
		if d.stage=="ending":
			last_world=d
			if tape:return _fail("unused replay commands")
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
			var f=Fight.new()
			f.start(d,p.enemy,p.elite,p.battle_seed)
			pilot.embark(d)
			var result=_fight(pilot,f,d,cmd.substr(1) if cmd!="" else "")
			if result.is_empty():return {}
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
			pick=pilot.pick(d,p)
			if pick.is_empty():return _fail("nothing selectable "+p.title)
			var code=Review.COMMANDS.find_key(pick.action.trim_prefix("voy_"))
			if code==null:return _fail("unsupported "+pick.action)
			cmd=code+(str(pick.arg) if pick.arg>=0 else "")
		else:
			if cmd[0] not in Review.COMMANDS:return _fail("invalid command "+cmd)
			var arg=-1 if cmd.length()==1 else int(cmd.substr(1))
			for o in p.options:
				if o.action=="voy_"+Review.COMMANDS[cmd[0]] and o.arg==arg and o.enabled:pick=o
			if pick.is_empty():return _fail("cannot replay "+cmd)
		if pick.action=="voy_region":chart.append([cmd])
		elif pick.action=="voy_node":chart.back().append(cmd)
		else:chart.back()[-1]+=" "+cmd
		row.ports.append([d.chapter,d.floor+1,p.title,cmd,pick.label,d.hp,d.gold])
		if trace:print(d.chapter,".",d.floor+1," ",cmd," ",pick.label," ",d.hp," / ",d.gold)
		if not v.act(pick.action,pick.arg):return _fail("rejected "+cmd+" "+pick.label)
	return _fail("voyage action limit")

func _fight(pilot,f,d,keys:String)->Dictionary:
	var w=f.view()
	var b={"id":w.enemy,"name":book.enemy(w.enemy).name,"zone":d.map_id,"chapter":d.chapter,"station":d.floor+1,
		"elite":d.page.elite,"boss":book.is_boss(w.enemy),"before":w.hp,"low_hp":w.hp,"attack_loss":0,"actions":"",
		"arts":0,"mail":0,"intercepts":0,"replies":0,"phase":1}
	for step in 420:
		b.low_hp=mini(b.low_hp,w.hp)
		b.phase=w.phase
		if not w.outcome.is_empty():
			if keys!="" and b.actions!=keys:return _fail("unconsumed battle commands")
			b.merge({"won":w.outcome=="win","after":w.hp,"rounds":w.turn,"plays":w.plays,"remaining":w.foe_hp})
			return b
		if keys!="" and step>=keys.length():return _fail("incomplete fight")
		var key=pilot.move(f,w) if keys=="" else keys[step]
		if trace:print("  ",b.name," T",w.turn," ",w.hp,"/",w.foe_hp," ",key)
		if not pilot.apply(f,w,key):return _fail("illegal "+b.name+" "+b.actions+" "+key)
		b.actions+=key
		w=f.view()
		if key==".":b.attack_loss+=w.last_attack.get("loss",0)
		elif key in "123":b.arts+=1
		elif key in "~@":b.intercepts+=1
		elif key in Pilot.REPLY:b.replies+=1
		elif key in Pilot.HAND.to_upper():b.mail+=1
	return _fail("battle action limit "+b.name+" "+b.actions)

func _replay():
	var rows=JSON.parse_string(FileAccess.get_file_as_string(args.replay))
	var i=int(args.get("row","0"))
	if not rows is Array or i not in range(rows.size()):
		_fail("invalid replay row")
		return
	var src=rows[i]
	var snapshot=_pool(src.pool,int(src.hero))
	var row=_sail(int(src.hero),int(src.rank),int(src.seed),src.sea,src.style,src.pool,snapshot,src.chart,src.get("goal",""))
	if row.is_empty():return
	if JSON.parse_string(JSON.stringify(row))!=src:
		_fail("replay mismatch")
		return
	records.append(row)
	print("Replay OK ",cursor," ",row.stop," ",row.rounds," rounds ",row.plays," plays")
