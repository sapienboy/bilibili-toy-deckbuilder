extends SceneTree
## Deterministic playtesting harness. Run with an optional seed count and difficulty:
## godot --headless --path game --script res://tests/combat_sweep.gd -- 32 1 3
## Policies 0 / 1 / 2 / 3 = random / one-card / noisy one-card / one-card with arts.
const Book = preload("res://scripts/book.gd")
const Fight = preload("res://scripts/fight.gd")
const Voyage = preload("res://scripts/voyage.gd")
const Foes = preload("res://scripts/foes.gd")
var book = Book.new()
var rng = RandomNumberGenerator.new()
var summaries = {}
var boss_stats = {}
var samples = 24
var difficulty = 1
var style = 1
var end_states = []
var max_turns = 0
var activations = [0,0,0]

func _init():
	var args = OS.get_cmdline_user_args()
	if args.size()>0: samples = int(args[0])
	if args.size()>1: difficulty = int(args[1])
	if args.size()>2: style = int(args[2])
	var start = Time.get_ticks_msec()
	for h in 4:
		activations=[0,0,0]
		var wins = 0
		var battles = 0
		var heals = 0
		var chapters = [0,0,0]
		for i in samples:
			rng.seed = 321+i*227+h*5839
			var total = run_once(h,73129+i*7919)
			wins+=int(total.won)
			battles+=total.wins
			heals+=total.heals
			chapters[total.chapter-1]+=1
			if total.won and not end_states.has(total.ending_id):
				end_states.append(total.ending_id)
		print("hero=",h," wins=",wins,"/",samples," reached=",chapters," avgBattles=%.2f" % (float(battles)/samples)," campHeals=%.2f"%(float(heals)/samples)," arts=",activations)
		for c in [1,2,3]:
			var details = []
			for mode in ["fight","elite","boss"]:
				var info = summaries.get([h,c,mode],{})
				if info.is_empty():
					continue
				details.append("%s %d/%d HP%.1f T%.1f"%[mode,info.wins,info.n,info.loss/float(info.n),info.turns/float(info.n)])
			print("  ",c," ",", ".join(details))
	for i in book.enemy_ids():
		if not book.is_boss(i):continue
		var info = boss_stats.get(i,{})
		if info.is_empty(): continue
		print("boss %d wins %d/%d HP%.2f T%.2f phase2 %.1f%%"%[i,info.wins,info.n,info.loss/float(info.n),info.turns/float(info.n),info.phase2*100.0/info.n])
	print("time/ms ",Time.get_ticks_msec()-start," maxTurn ",max_turns," endings ",end_states)
	quit()

func choose_battle(f):
	var original = f.s
	var best = -1
	var high = -INF
	var seen = []
	for i in original.hand.size():
		if original.hand[i] in seen or not f._can_play(i): continue
		seen.append(original.hand[i])
		var card = book.card(original.hand[i])
		var score = rng.randf()*0.1
		if style!=0:
			f.s = original.duplicate(true)
			f._play(i)
			var s = f.s
			var incoming = maxi(0,Foes.attack(s)*s.plan[1]-s.cut-s.block)
			var next_hp = s.hp-incoming
			var points = (original.foe_hp-s.foe_hp) + (original.foe_block-s.foe_block)*0.50
			points += (next_hp-original.hp)*1.05
			points += (s.energy-original.energy)*4
			points += (s.hand.size()-original.hand.size()+1)*1.8
			points += (s.resource-original.resource)*[2.4,1.0,1.8,1.3][s.hero]
			points += (s.open-original.open)*2.1 + (s.weak-original.weak)*2.0
			points += float(s.stamps.size()-original.stamps.size())*0.3
			points += (s.future-original.future)*3 + (s.delay-original.delay)*0.6
			if s.hero==3: points += s.played*0.3
			if s.cut>original.cut: points+=4
			if s.foe_hp==0: points += 200
			if s.outcome=="lose": points-=400
			if card.suit not in s.stamps or s.stamps.size()==1: points+=0.7
			score += points
			if style==2: score+=rng.randf()*11
			f.s = original
		if score>high:
			high=score
			best=i
	return best

# A transparent fixed policy. It only looks at the current hand, telegraph and
# published costs. In particular the cat never reads the hidden card order.
func try_art(f,k:int) -> bool:
	var s=f.s
	if s.art_used or style!=3:return false
	var selected=-1
	var risk=maxi(0,Foes.attack(s)*s.plan[1]-s.cut)
	match s.hero:
		0:
			if k<0 or s.resource==0:return false
			var current=book.card(s.hand[k]).suit
			var desired=current
			if s.enemy==13 and s.need<s.order.size():desired=s.order[s.need]
			elif s.enemy==16 and current==Foes.forbidden(s):desired=(current+1)%3
			elif s.plan[3]=="wind":
				for c in [1,0,2]:
					if c not in s.seen:desired=c
			elif s.stamps.size()==2 and s.stamps[0]!=s.stamps[1] and risk>s.block+2:
				desired=3-s.stamps[0]-s.stamps[1]
			if desired!=current and (desired!=0 or s.resource>=2):
				selected=desired
			elif risk>s.block+3 and s.resource<3:selected=1
			elif s.resource>=2 and (s.talent==0 or s.foe_hp<=14):selected=0
			elif s.hand.size()<=2 and s.energy>=2:selected=2
		1:
			if s.cargo>0 and s.foe_hp+s.foe_block<=s.cargo+2*floori(s.cargo/4.0):selected=1
			elif s.cargo>=8 and s.repairs<2 and s.hp+4<=s.max_hp and risk>=s.block+4:selected=2
			elif s.cargo>=10 and k>=0:selected=1
			elif k<0 and s.block>0 and s.block-mini(10,24-s.cargo)>=risk:selected=0
			elif k<0 and s.cargo>0:selected=1
		2:
			if s.dream>0:
				if s.foe_hp<=s.dream+s.resource:selected=1
				elif s.resource<=2 and s.dream>=10 and risk>s.block+3 and k<0:selected=2
				elif s.dream_age>=2 and s.awakening!=1:selected=1
				elif s.dream_age==0 and s.resource>=4 and k<0:selected=0
			elif k<0 and s.resource>=2 and s.foe_hp>s.resource+5:
				if s.resource<=5 or s.talent==0:selected=0
		3:
			if s.luck>0 and s.foe_hp+s.foe_block<=s.luck*4:selected=2
			elif f._can_play(k) or k<0:
				var chance=f.Arts._guess(f)
				if s.luck>=2 and chance.paid<70 and chance.zero<70:selected=2
				elif chance.count>0 and s.hand.size()<Book.HAND_LIMIT and s.resource>=chance.price:
					selected=0 if chance.zero>=45 else 1
					if s.resource<chance.prices[selected]:
						selected=2 if s.luck>0 and k<0 else -1
				elif k<0 and s.luck>0:selected=2
	if selected<0 or not f.ability(selected):return false
	activations[selected]+=1
	return true

func choose_route(v):
	var page = v.d.page
	var best = null
	var high = -INF
	for opt in page.options:
		if not opt.enabled: continue
		if opt.action=="voy_cancel": continue
		var score = rng.randf()*5
		match opt.action:
			"voy_node":
				if opt.kind=="camp" and v.d.hp<v.d.max_hp-16: score+=5
				if opt.kind=="elite" and v.d.hp<30: score-=5
				if opt.kind=="chest": score+=1
			"voy_camp":
				if opt.arg==0 and v.d.hp<v.d.max_hp-14: score+=6
				if opt.arg==1: score+=3
			"voy_challenge":
				if opt.arg==1 and v.d.hp<v.d.max_hp-10: score+=6
			"voy_card":
				score+=book.card(opt.card).rank*3
			"voy_buy":
				if opt.kind=="relic": score+=5
			"voy_leave","voy_skip":
				score-=5
			"voy_deck":
				if v.d.previous.kind=="upgrade":
					score+=book.card(opt.card).rank
				else:
					score-=book.card(opt.card).rank*2
			_:
				pass
		if score>high:
			best=opt
			high=score
	return best

func tally(container, key, f, start_hp):
	var info = container.get(key, {"n":0,"loss":0,"turns":0,"wins":0,"phase2":0})
	info.n+=1
	info.wins+=int(f.s.outcome=="win")
	info.turns+=f.s.turn
	info.loss+=start_hp-f.s.hp
	info.phase2+=int(f.s.phase==2)
	container[key]=info
	max_turns=maxi(max_turns,f.s.turn)

func run_once(h:int,serial:int) -> Dictionary:
	var v = Voyage.new()
	var f = Fight.new()
	var heals = 0
	v.start(h,difficulty,serial)
	for i in 160:
		if v.d.stage=="ending":
			return {"won":v.d.page.won,"wins":v.d.wins,"heals":heals,"ending_id":v.d.page.ending_id,"chapter":v.d.chapter}
		if v.d.stage=="battle":
			var page = v.d.page
			f.start(v.d,page.enemy,page.elite,page.battle_seed)
			var mode = "boss" if book.is_boss(page.enemy) else ("elite" if page.elite else "fight")
			for j in 400:
				if f.s.outcome!="": break
				var k = choose_battle(f)
				if try_art(f,k):
					if f.s.hero==0:
						f.play(k)
					continue
				if k<0: f.end_turn()
				else: f.play(k)
			if f.s.outcome=="":
				printerr("battle stalled: ",v.d.seed_value)
				quit(1)
				return {}
			tally(summaries,[h,v.d.chapter,mode],f,v.d.hp)
			if book.is_boss(page.enemy): tally(boss_stats,page.enemy,f,v.d.hp)
			v.finish_battle(f.view())
			continue
		var selected = choose_route(v)
		if selected==null or not v.act(selected.action,selected.arg):
			printerr("invalid route at ",serial," ",v.d.stage," ",selected)
			quit(1)
			return {}
		if selected.action=="voy_camp" and selected.arg==0: heals+=1
	printerr("route stalled: ",serial)
	quit(1)
	return {}
