extends SceneTree
## Fixed four-round patrols. Verify attack order after ink or thorns, including
## each hand mark before and after a save. No rewards or HP modifications.
const F=preload("res://scripts/fight.gd")
const V=preload("res://scripts/voyage.gd")
const P=preload("res://tests/voyage_pilot.gd")
var book=preload("res://scripts/book.gd").new()
var preloads=0
var scanned=0
var hands=0
var mismatched=[]
var notes=[]
var visible={}
var steps=""
var links={}
func problem(n:String,id:int,w,result):
	mismatched.append([n,id,w.turn,w.threat,w.intent,result])
func _inspect(f,w,key):
	var id=w.enemy
	if not w.threat.is_empty():visible[id]=1
	if w.threat.is_empty() and w.fragile+w.weakened==0 and w.sealed<0 and "wet" not in w.hand and w.kindled<0:return
	scanned+=1
	var before=f.save_data()
	if w.played==0:
		for i in w.hand.size():
			var hint=f.preview(i)
			var post=f.mail_preview(i)
			if i==w.sealed or w.hand[i]=="wet":
				if f.can_use(i) or f.can_mail(i) or "能量不足" in hint:problem("frozen action",id,w,hint)
			if w.foe_hp==0 and "12点" in post:problem("mail to dead leader",id,w,post)
			if hint.is_empty():problem("missing preview",id,w,i)
			hands+=1
		if before!=f.save_data() or w!=f.view():problem("hover side effect",id,w,key)
	var copy=F.new()
	if not copy.load_data(before) or copy.view()!=w:
		problem("view load",id,w,key)
		return
	preloads+=1
	copy.end_turn()
	var result=copy.view()
	var h=result.last_attack.get("hazard",{})
	if w.threat.get("pending",false)!=h.get("landed",false):problem("forecast",id,w,h)
	if w.incoming!=result.last_attack.get("loss",0):problem("internal loss",id,w,[w.incoming,result.last_attack])
	if w.threat:
		var g=w.threat
		var cause="landed" if g.pending else "blocked"
		if not g.met and not g.pending:
			if result.outcome=="lose":
				cause="dead"
				if g.answered:problem("false counter on defeat",id,w,g)
			elif result.foe_hp<=0:cause="foe dead"
			elif g.wound:cause="no wound"
			elif g.kind=="burn" and w.kindled<0:cause="spent"
			else:cause="other"
		links[cause]=links.get(cause,0)+1
		if cause=="other":notes.append([id,w.turn,g,w.intent])
	for act in result.last_attack.get("actions",[]):
		if act.get("index",0)>=w.targets.size() and w.targets.size()>0:continue
		var shown=w.targets[act.index] if w.targets.size()>0 else w
		if act.get("hits",0)>0 and shown.per_hit!=act.per_hit:
			mismatched.append([id,w.hero,w.turn,steps,w.resource,w.target,[w.foe_hp,w.foe_block],w.targets.map(func(a):return [a.id,a.hp,a.block]),act.index,shown.intent,act.intent, result.last_attack.ink,result.last_attack.ink_target,result.last_attack.ink_kill])
func _initialize():
	for z in 6:
		for id in book.foe_pool(z)+book.elite_pool(z)+book.boss_pool(z):
			for hero in [1,2]:
				var v=V.new()
				v.start(hero,1 if hero==1 else 5,380119+id)
				var d=v.d
				d.map_id=z
				d.floor=4
				d.chapter=1+floori(z/2.)
				d.page={"elite":id in book.elite_pool(z)}
				if hero==2:d.page.formation=F.Formation.lineup(z,id,d.page.elite)
				var f=F.new()
				f.start(d,id,d.page.elite,2703)
				var pilot=P.new(hero,"","plan")
				pilot.embark(d)
				steps=""
				for step in 85:
					var w=f.view()
					if w.turn>4 or w.outcome!="":break
					var key=pilot.move(f,w)
					_inspect(f,w,key)
					steps+=key
					if not pilot.apply(f,w,key):
						problem("not playable",id,w,key)
						break
	print("checked active cases=",scanned," recoveries=",preloads," hands=",hands," warnings=",visible.size()," flaws=",mismatched.size()," reasons=",links)
	for event in mismatched.slice(0,12):print(event)
	for event in notes.slice(0,2):print(event)
	quit(0 if mismatched.is_empty() and preloads==scanned and scanned>0 and visible.size()==60 else 1)
