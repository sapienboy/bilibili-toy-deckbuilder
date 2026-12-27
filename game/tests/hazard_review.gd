extends "res://tests/difficulty_panel.gd"
## 只沿规划组真实航程前进。每场开打前存一份，其他打法只重打这一战。
## godot --headless --path game --script res://tests/hazard_review.gd -- seed=354013,354015 report=out.json
## 每场同态独立重打。prior_hazards 也遵守新规则，只暂时不为新招调整出牌。
## 不读后续意图、抽牌顺序或未结算的数值。观察器在做完决定后才记录。
const CONTROLS=["plan","prior_hazards","basic","rush"]
class Recorder extends Pilot:
	var rounds=[]
	var audit=0
	var failed=""
	func apply(f,w:Dictionary,key:String)->bool:
		if rounds.is_empty() or rounds.back().turn!=w.turn:
			rounds.append({"turn":w.turn,"hp":w.hp,"foe":w.foe_hp,"energy":w.energy,"block":w.block,
				"threat":w.get("threat",{}),"stamps":w.stamps.duplicate(),"hand":w.hand.duplicate(),
				"sealed":w.get("sealed",-1),"burn":w.get("kindled",-1),"weak":w.get("weakened",0),
				"open":w.get("fragile",0),"act":"","intent":w.intent})
		var r=rounds.back()
		r.act+=key
		if key in HAND or key in HAND.to_upper():
			var slot=HAND.find(key.to_lower())
			if slot==w.get("sealed",-1) or w.hand[slot]=="wet":
				failed="used blocked slot"
				return false
			if slot==w.get("kindled",-1):r.saved="mail" if key in HAND.to_upper() else "play"
		if key==".":
			r.end=w.get("threat",{})
			r.guard=w.block
			r.left=w.hand.size()
			r.cut=w.cut
		if not super.apply(f,w,key):return false
		var now=f.view()
		if key==".":
			r.loss=now.last_attack.get("loss",0)
			r.hazard=now.last_attack.get("hazard",{})
			if r.end.get("pending",false)!=r.hazard.get("landed",false):failed="threat forecast changed"
			if now.outcome.is_empty():
				r.after={"lock":now.get("sealed",-1)>=0,"clog":"wet" in now.hand,
					"weak":now.get("weakened",0)>0,"open":now.get("fragile",0)>0}
		elif now.turn==w.turn:
			if w.get("sealed",-1)>=0 and now.get("sealed",-1)<0:r.released=true
			if "wet" in w.hand and "wet" not in now.hand:r.rinsed=true
		var active=now.get("sealed",-1)>=0 or now.get("kindled",-1)>=0 or "wet" in now.hand
		if now.outcome.is_empty() and (active or now.get("weakened",0)+now.get("fragile",0)>0):
			var copy=preload("res://scripts/fight.gd").new()
			if not copy.load_data(JSON.parse_string(JSON.stringify(f.save_data()))) or copy.view()!=now:
				failed="state roundtrip "+str(now.turn)+" "+key
			audit+=1
		return failed==""

var paired=0
var loaded=0
var tally={}

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if arg.get_slice("=",0) not in ["seed","hero","rank","report"]:
			_fail("use seed=, hero=, rank= or report=")
			quit(1)
			return
	super._initialize()

func _fight(pilot,f,d,keys:String)->Dictionary:
	var before=f.save_data()
	var live=f.view()
	var result=super._fight(pilot,f,d,keys)
	if result.is_empty():return {}
	var branches={}
	for style in CONTROLS:
		var replay=Fight.new()
		if not replay.load_data(before) or replay.view()!=live:return _fail("opening reload")
		var who=Recorder.new(d.hero,"","plan" if style=="prior_hazards" else style)
		who.embark(d)
		if style=="prior_hazards":who.comparison=style
		var action=super._fight(who,replay,d,"")
		if who.failed!="":return _fail(who.failed+" "+str(d.page.enemy)+" "+str(who.rounds.back()))
		if action.is_empty():return {}
		if style=="plan" and (action!=result or f.save_data()!=replay.save_data()):
			return _fail("nonreproducible opening "+str(result.actions)+" / "+str(action.actions))
		branches[style]={"won":action.won,"hp":action.after,"loss":action.attack_loss,"act":action.actions,"turns":who.rounds}
		loaded+=who.audit
		var stats=tally[style]
		stats.won+=int(action.won)
		stats.loss+=action.attack_loss
		for turn in who.rounds:
			if turn.get("end",{}).is_empty():continue
			stats.threats+=1
			stats.landed+=int(turn.get("hazard",{}).get("landed",false))
	result.branches=branches
	paired+=1
	return result

func _panel():
	for style in CONTROLS:
		tally[style]={"won":0,"loss":0,"landed":0,"threats":0}
	var standard=args.is_empty() or args.keys()==["report"]
	if not args.has("seed"):args.seed="354013,354015"
	if not args.has("rank"):args.rank="1"
	args.style="plan"
	args.pool="empty"
	super._panel()
	for style in CONTROLS:
		var a=tally[style]
		print(style," wins ",a.won,"/",paired," attack losses ",a.loss," applied ",a.landed,"/",a.threats)
	if standard and (loaded<1 or tally.plan.threats<1):_fail("missing marked encounters")
	print("restored status states ",loaded)
