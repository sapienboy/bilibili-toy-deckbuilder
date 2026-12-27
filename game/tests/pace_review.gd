extends SceneTree
## Fixed start comparisons. Only the archival courier and seed are reused.
## Each current voyage receives its own chart. A baseline spends on attacks, a second pilot
## actually reads the public intent, suit order, card preview and ability menu.
## Neither peeks at a shuffle, scores saves by simulating branches or retries.
## -- [A-H] [1-5] [rush|read] [trace] to isolate one voyage.
const Replay=preload("res://tests/route_bookmark.gd")
const Book=preload("res://scripts/book.gd")
const RULES=preload("res://scripts/foundation.gd")
const SUITS=["刃","潮","星"]
var book=Book.new()
var trace=false
var failed=0
var capture=""
var runs=[]

func _init():
	var args=OS.get_cmdline_user_args()
	trace="trace" in args
	for key in args:
		if key.begins_with("report="):capture=key.substr(7)
	for diff in range(1,6):
		if args.size()>1 and args[1].is_valid_int() and diff!=int(args[1]):continue
		for style in ["rush","read"]:
			if args.size()>2 and args[2] in ["rush","read"] and style!=args[2]:continue
			var clears=0
			var arrivals=[0,0,0,0] if diff==5 else [0,0,0]
			var defeats=[]
			for letter in "ABCDEFGH":
				if args.size()>0 and args[0] in ["A","B","C","D","E","F","G","H"] and args[0]!=letter:continue
				var run=_voyage(letter,diff,style=="read")
				if run.is_empty():continue
				runs.append(run)
				if run.won:clears+=1
				else:defeats.append(letter+" "+run.stop)
				for i in run.chapter:arrivals[i]+=1
				print("%s %s %d %s ch%d %s %d fights %d rounds %d plays HP %d/%d"%[
					letter,style,diff,"clear" if run.won else "lost",run.chapter,run.stop,
					run.battles.size(),run.rounds,run.plays,run.hp,run.max_hp])
			print("Band ",diff," ",style,"  reached chapters ",arrivals,"  clear ",clears,"  losses ",defeats)
	if not capture.is_empty():
		var file=FileAccess.open(capture,FileAccess.WRITE)
		if file:file.store_string(JSON.stringify(runs,"\t"))
		else:_fail("Cannot write report")
	print("Pace panel ",runs.size()," voyages, ",failed," errors")
	quit(int(failed>0))

func _fail(why:String)->Dictionary:
	failed+=1
	printerr("FAIL ",why)
	return {}

func _voyage(letter:String,diff:int,careful:bool)->Dictionary:
	var route=Replay.Review.ROUTES[letter]
	var v=preload("res://scripts/voyage.gd").new()
	v.start(route.start[0],diff,route.start[2])
	var logbook={"route":letter,"difficulty":diff,"style":"read" if careful else "rush",
		"hero":v.d.hero,"seed":route.start[2],"ports":[],"battles":[]}
	for n in 260:
		var p=v.info()
		var d=v.d
		if d.stage=="ending":
			logbook.merge({"won":p.won,"chapter":d.chapter,"stop":p.title if p.won else book.enemy(logbook.battles.back().id).name,
				"rounds":d.turns,"plays":d.plays,"hp":d.hp,"max_hp":d.max_hp,"deck":d.deck.duplicate()})
			return logbook
		if d.stage=="battle":
			var f=preload("res://scripts/fight.gd").new()
			f.start(d,p.enemy,p.elite,p.battle_seed)
			var battle=_fight(f,careful,p.elite,d.chapter,d.floor+1)
			if battle.is_empty():return {}
			if not v.finish_battle(f.view()):return _fail("result rejected "+letter)
			logbook.battles.append(battle)
			continue
		var best=-INF
		var picked={}
		for o in p.options:
			if not o.enabled or o.action=="voy_cancel":continue
			var score=_port(d,p,o)
			if score>best:
				best=score
				picked=o
		if picked.is_empty():return _fail("No choice "+p.title)
		if trace:print(p.title," -> ",picked.label)
		logbook.ports.append([picked.action,picked.arg,picked.label])
		if not v.act(picked.action,picked.arg):return _fail("choice rejected "+picked.label)
	return _fail("itinerary did not end")

# Both pilots depart on the same route with the same shop and deck priorities.
# A different outcome can change the next choice to heal or take a safer path.
func _port(d,p,o)->float:
	var life=d.hp/float(d.max_hp)
	match o.action:
		"voy_last_path":return float(o.arg==(1 if d.max_hp-d.hp>=17 else 0))
		"voy_last_rest":
			if o.arg==0:return 10 if d.max_hp-d.hp>=8 else 0
			return 6 if o.arg==1 else 4
		"voy_last_knock","voy_last_open":return 1.
		"voy_region":return 1
		"voy_node":
			match o.kind:
				"camp":return 13 if life<.74 else 6
				"chest":return 11
				"shop":return 9 if d.gold>=60 else 2
				"event":return 6
				"elite":return 8 if life>.79 and d.wins>=1 else 1
			return 5
		"voy_challenge":
			if o.arg==1 and life<.80:return 10
			return 4 if o.arg==2 else 1
		"voy_camp":
			if o.arg==0:return 10 if life<.77 else 0
			return 6 if o.arg==1 else 4
		"voy_relic":
			if o.arg in [0,12,15,19,23,61]:return 5
			if o.arg in range(36+6*d.hero,42+6*d.hero):return 4
			return 2
		"voy_card","voy_deck":
			var card=book.card(o.card)
			var weight=card.rank*2.+float("抽" in card.text)+float("能" in card.text)+float(card.cost==0)
			if p.kind=="erase":return -weight
			return weight
		"voy_skip":return 5.1 if d.deck.size()>16 else -1
		"voy_buy":return {"relic":8.,"upgrade":5.,"erase":3.}.get(o.kind,2.)
		"voy_stamp":return float(o.arg==(d.chapter-1)%3)
		"voy_talent":return float(o.arg==int(d.hero in [0,1]))
		"voy_event":
			# Only the price is visible at an unscheduled landing.
			if "失去" in o.desc:return 1 if life<.8 else 3
			return 3 if "邮贝" in o.desc and d.gold<45 else 4
		"voy_bounty","voy_freight":
			if life<.81 and ("回复" in o.desc or "包扎" in o.label):return 9
			if "信物" in o.desc:return 7
			if "失去" in o.desc and "生命" in o.desc:return 1
			return 4
		"voy_leave":return -1
	return 0

func _attack(t:Dictionary)->int:
	if t.has("hit_values"):
		var value=0
		for x in t.hit_values:value+=x
		return value
	return int(t.per_hit)*int(t.hits)

func _threat(w)->int:
	var total=0
	if w.targets.is_empty():total=_attack(w)
	else:
		for actor in w.targets:
			if actor.alive:total+=_attack(actor)
	return maxi(0,total-w.block)

func _priority(w)->int:
	if w.targets.is_empty():return 0
	if w.has_squad:
		var target=w.target
		var value=-INF
		for i in w.targets.size():
			var t=w.targets[i]
			if not t.alive:continue
			var density=(_attack(t)+4.)/(t.hp+t.block+3.)
			if density>value:
				target=i
				value=density
		return target
	# Pick off dangerous equipment when it still has time to matter.
	var slot=[1,1,2,2,1,2][w.enemy-11]
	if w.foe_hp*2>w.foe_max and w.targets[slot].alive:return slot
	return 0

func _art(f,w,threat:int,hand:int)->int:
	if w.art_used:return -1
	var options=f.ability_info().options
	match w.hero:
		0:
			if hand<0:return -1
			if options[1].enabled and threat>3:return 1
			if options[0].enabled and w.foe_hp<=10:return 0
			if options[2].enabled and w.stamps==[2,2]:return 2
		1:
			if options[2].enabled and w.hp<=w.max_hp-5 and threat>3:return 2
			if options[1].enabled and (w.cargo>=12 or w.foe_hp<=9):return 1
			if options[0].enabled and hand<0 and threat==0:return 0
		2:
			if options[1].enabled and (w.dream>=19 or w.foe_hp<=w.dream):return 1
			if options[0].enabled and hand<0 and w.dream_age<2:return 0
		3:
			# Commit only on a known top card or a guaranteed wager.
			for i in 2:
				if options[i].enabled and "100%" in options[i].desc:return i
			if options[2].enabled and hand<0:return 2
	return -1

func _card(f,w,read:bool,threat:int)->int:
	var best=-INF
	var pick=-1
	for i in w.hand.size():
		var c=book.card(w.hand[i])
		if not f.can_use(i):continue
		var damage="伤" in c.text
		var shield="盾" in c.text
		var val=c.rank*.32+float(damage)*3.2+float(c.cost==0)*1.7+float("抽" in c.text)
		if read:
			var preview=f.preview(i)
			if "击败" in preview or "全队击破" in preview:return i
			if "倒下" in preview:continue
			var color=w.stance if w.stance>=0 else c.suit
			if threat>=4 and shield:val+=4.8
			if "虚弱" in c.text and threat>8:val+=3.4
			if c.kind=="power" and w.turn<=2:val+=2.
			if w.stamps.size()==2:
				if color in w.stamps and color==2:val+=2.4
				if w.stamps[0]!=w.stamps[1] and color not in w.stamps and threat>2:val+=7
			elif color not in w.stamps:val+=1.35
			if w.pattern=="wind" and color not in w.marks:val+=6
			if w.pattern=="mask" and not w.order.is_empty() and color==w.order.front():val+=7
			if w.pattern=="dragon" and color==w.ban:val-=5
			if w.pattern=="dial" and w.played>=w.ticks and w.dial_ok:val-=8
			if w.pattern=="bell" and w.foe_block>0 and damage:val+=5
			if w.hero==2 and color==2 and 2 not in w.marks:val+=2.
			if w.hero==1 and "棘" in c.text and w.hits>=2:val+=3.
			if w.hero==3 and c.cost==0:val+=1.8
		if val>best:
			best=val
			pick=i
	return -1 if best<0 else pick

func _fight(f,read:bool,elite:bool,chapter:int,station:int)->Dictionary:
	var initial=f.view()
	var battle={"id":initial.enemy,"before":initial.hp,"chapter":chapter,"station":station,
		"elite":elite,"boss":book.is_boss(initial.enemy),"attacks":0,"hurt":0,
		"phase":1,"art":0,"mail":0,"actions":[]}
	for step in 360:
		var w=f.view()
		if w.outcome!="":
			battle.merge({"won":w.outcome=="win","after":w.hp,"rounds":w.turn,"plays":w.plays})
			return battle
		battle.phase=w.phase
		var ok=false
		var action=""
		var threat=_threat(w) if read else 0
		var target=_priority(w) if read else w.target
		if target!=w.target:
			ok=f.aim(target)
			action="aim"+str(target)
		else:
			var card=_card(f,w,read,threat)
			var art=_art(f,w,threat,card) if read else -1
			if art>=0:
				ok=f.ability(art)
				action="ability"+str(art)
				battle.art+=1
			elif card>=0:
				if read and f.can_mail(card) and w.energy==1 and w.hand.size()>=2 and threat==0 and w.foe_hp>12 and not "伤" in book.card(w.hand[card]).text:
					ok=f.mail(card)
					action="mail"+str(card)
					battle.mail+=1
				else:
					ok=f.play(card)
					action="hand"+str(card)
			else:
				ok=f.end_turn()
				action="end"
				battle.attacks+=1
				battle.hurt+=f.view().last_attack.get("loss",0)
		if trace:print(w.turn," ",book.enemy(w.enemy).name," ",w.hp," / ",w.foe_hp," ",action)
		if not ok:return _fail("illegal action "+action+" in "+book.enemy(w.enemy).name)
		battle.actions.append(action)
	return _fail("turn action safety limit")
