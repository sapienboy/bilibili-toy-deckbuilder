extends "res://tests/difficulty_panel.gd"
## godot --headless --path game --script res://tests/three_sea_review.gd -- rank=4 pool=empty report=<path>
## A branch always returns to the actual chapter opening or decision, never
## the next fight. Only single-combat comparisons reset to a dealt hand.
## The planner still picks every port, reward and keeper action. In a chain
## it can respond to its current HP by paying for a lamp or giving up a forge.
## Add "seal rank=5 pool=campaign" for five play styles on the same final deal.
const INITIAL=[7251625,7251614]
const CHAINS=["ordinary","elite","both"]
var common_fork={}
var common_shop={}
var singles=0
var pairs=0
var chains=0
var shops=0
var seals=0

class HealingFight extends "res://tests/measured_fight.gd":
	var restored=0
	var gross=0
	var reshuffles=[]
	func _shuffle():
		if _live and s.turn>0:reshuffles.append(s.turn)
		super._shuffle()
	func _heal(n:int):
		var hp=s.hp
		super._heal(n)
		# The public view projects on a copy. Only count committed actions.
		if _live:restored+=s.hp-hp
	func _injury(n:int,piercing:bool=false,through:int=0):
		var taken=s.taken
		super._injury(n,piercing,through)
		if _live:gross+=s.taken-taken

func _restore(state:Dictionary):
	var v=Voyage.new()
	if not v.load_data(state) or v.save_data()!=state:
		_fail("reload changed the common save")
		return null
	return v

func _deal(v,style:String,opening:Dictionary={})->Dictionary:
	var d=v.d
	var p=v.info()
	var f=HealingFight.new()
	f.start(d,p.enemy,p.elite,p.battle_seed)
	var start=f.save_data()
	if not opening.is_empty() and start!=opening:return _fail("opening hand or target changed")
	var player=Pilot.new(d.hero,"","plan" if style=="last_unread" else style)
	if style=="last_unread":player.comparison=style
	if args.has("prior"):player.comparison="prior_elites"
	player.embark(d)
	var b=_fight(player,f,d,"")
	if b.is_empty():return {}
	b.healed=f.restored
	b.injuries=f.gross
	if d.hp+f.restored-f.gross!=b.after:return _fail("health ledger mismatch")
	b.squad=p.get("formation",[]).size()
	b.deal=p.battle_seed
	b.orders=[]
	for t in f.turns:
		if t.has("loss"):
			b.orders.append([t.pattern,t.phase,t.elite_force,t.exposure,t.loss,t.shield,t.cut])
	b.mixed=b.measure.totals.get("mixed_sets",0)
	b.free=b.measure.totals.get("zero_cost",0)
	b.hand=start.hand
	b.reshuffles=f.reshuffles
	b.used={}
	for key in f.cards:
		if f.cards[key].get("plays",0)>0:b.used[key]=f.cards[key].plays
	b.erase("measure")
	return {"battle":b,"result":f.view(),"start":start}

func _bench(v,policy:String,observe:bool)->Dictionary:
	var p=v.info()
	var boss=book.is_boss(p.enemy)
	var kind="elite" if p.elite else "ordinary"
	var style="rush" if not boss and policy in [kind,"both"] else "plan"
	var outcome=_deal(v,style)
	if outcome.is_empty():return {}
	var b=outcome.battle
	var last=p.enemy==Fourth.ENEMY and args.has("seal")
	if last or (observe and args.has("single")):
		b.mail_in=v.d.mail_id
		b.alternative={}
		var state=v.save_data()
		var controls=["basic","rush","last_unread","random"] if last else ["basic","rush"]
		for other in controls:
			var alt=_deal(v,other,outcome.start)
			if alt.is_empty():return {}
			if v.save_data()!=state:return _fail("single-combat branch overwrote the route")
			b.alternative[other]=alt.battle
		if last:seals+=1
		else:singles+=1
	if not v.finish_battle(outcome.result):return _fail("battle did not settle")
	return b

func _forks(p)->Dictionary:
	var result={}
	for o in p.options:
		if not o.enabled or o.kind not in ["fight","elite"]:continue
		if not result.has(o.kind) or result[o.kind].detour and not o.detour:result[o.kind]=o
	return result

func _resources(d:Dictionary)->Dictionary:
	return {"hp":d.hp,"max":d.max_hp,"gold":d.gold,"upgrades":d.upgrades,"erasures":d.erasures,
		"cards":d.deck.size(),"items":d.relics.size(),"mailed":d.mail_count}

func _equal_price(p:Dictionary)->Dictionary:
	var items={}
	for o in p.options:
		if not o.enabled:continue
		if o.action=="voy_leave":items.keep=o
		elif o.action=="voy_buy" and o.kind=="erase":items.erase_card=o
	if not items.has_all(["keep","erase_card"]):return {}
	for o in p.options:
		if o.action=="voy_buy" and o.enabled and o.kind=="card" and o.price==items.erase_card.price:
			items.buy_card=o
			return items
	return {}

# Choose exactly one of the equally priced transactions or keep the coins.
# Both paid branches must exit with the same HP, gold and route RNG.
func _shop_trial()->Dictionary:
	var result={"station":common_shop.floor+1,"gold":common_shop.gold}
	for kind in ["keep","buy_card","erase_card"]:
		var v=_restore(common_shop)
		if v==null:return {}
		var goods=_equal_price(v.info())
		var id=goods.buy_card.card
		if kind!="keep":
			if not v.act(goods[kind].action,goods[kind].arg):return _fail("rejected purchase")
			if kind=="erase_card":
				var pick=Pilot.new(v.d.hero,"","plan").pick(v.d,v.info())
				if pick.action!="voy_deck" or not v.act(pick.action,pick.arg):return _fail("rejected erasure")
				id=pick.card
		if not v.act(goods.keep.action,goods.keep.arg):return _fail("rejected shop exit")
		if v.d.rng!=common_shop.rng or v.d.hp!=common_shop.hp:return _fail("sale changed the route or health")
		var expected=common_shop.deck.size()+{"keep":0,"buy_card":1,"erase_card":-1}[kind]
		var cost=0 if kind=="keep" else goods[kind].price
		if v.d.gold!=common_shop.gold-cost or v.d.deck.size()!=expected:return _fail("wrong sale")
		var branch=_chapter(v,"plan")
		if branch.is_empty():return {}
		branch.choice="" if kind=="keep" else id
		result[kind]=branch
	result.price=common_shop.gold-result.buy_card.start.gold
	shops+=1
	return result

func _chapter(v,policy:String,observe:bool=false,force:String="")->Dictionary:
	var first=v.d.chapter
	var pilot=Pilot.new(v.d.hero,"","plan")
	var row={"start":_resources(v.d),"chapter":first,"policy":policy,"ports":[],"battles":[],"won":false,
		"gate":{},"rest":0,"lamp":0,"lamp_paid":0,"forge":0,"recovered":0,"injuries":0,"dock_heal":0}
	for step in 120:
		var d=v.d
		if d.stage=="ending" or d.chapter!=first:
			row.end=_resources(d)
			return row
		var p=v.info()
		if p.kind=="region" and (p.options.size()!=1 or p.options[0].arg!=Mist.sea(d.seed_value,first)):
			return _fail("not the assigned chart")
		if d.stage=="battle":
			var before=_resources(d)
			var b=_bench(v,policy,observe)
			if b.is_empty():return {}
			if b.elite and b.station==1:return _fail("first stop elite")
			row.battles.append(b)
			if b.boss:
				row.gate=before
				row.won=b.won
			else:
				row.recovered+=b.healed
				row.injuries+=b.injuries
				row.dock_heal+=maxi(0,d.hp-b.after)
			continue
		var o=pilot.pick(d,p)
		if observe and args.has("shop") and p.kind=="shop" and common_shop.is_empty() and not _equal_price(p).is_empty():
			common_shop=v.save_data()
		if p.kind=="map":
			if step==0 and force!="":o=_forks(p).get(force,{})
			if observe and args.has("fork") and common_fork.is_empty() and _forks(p).has_all(["fight","elite"]):
				common_fork=v.save_data()
				row.preferred=o.kind
		if o.is_empty():return _fail("no available move")
		if o.action=="voy_camp":
			row.rest+=int(o.arg==0)
			row.forge+=int(o.arg==1)
		if o.action=="voy_challenge" and o.arg==1:
			row.lamp+=1
			row.lamp_paid+=o.price
		var place=d.floor+1
		var hp=d.hp
		var gold=d.gold
		if not v.act(o.action,o.arg):return _fail("rejected "+o.action)
		row.ports.append([place,o.action,o.arg,o.label,hp,d.hp-hp,gold,d.gold-gold])
	return _fail("chapter did not end")

func _trip(hero:int,rank:int,serial:int,pool:String,snapshot:Dictionary)->Dictionary:
	cursor="%d/%d/%d/%s"%[hero,rank,serial,pool]
	var v=Voyage.new()
	v.start(hero,rank,serial)
	if pool!="empty":v.d.unlocks=snapshot.duplicate(true)
	var logbook={"hero":hero,"rank":rank,"seed":serial,"pool":pool,"sea":assigned(serial),
		"unlocks":snapshot,"chapters":[]}
	for chapter in range(1,5):
		if v.d.stage=="ending":break
		if v.d.chapter!=chapter:return _fail("chapter out of order")
		var initial=v.save_data()
		common_fork={}
		common_shop={}
		var main=_chapter(v,"plan",chapter<=3)
		if main.is_empty():return {}
		logbook.chapters.append(main)
		if chapter==4:break
		var saved=v.save_data()
		if not common_shop.is_empty():
			main.shop=_shop_trial()
			if main.shop.is_empty():return {}
		if args.has("chain"):
			main.chains={}
			for policy in CHAINS:
				# When a route contains no encounters of the selected type,
				# the unchanged chapter is the control. Store it just once.
				if not main.battles.any(func(b):return not b.boss and policy in ["both","elite" if b.elite else "ordinary"]):continue
				var alt=_restore(initial)
				if alt==null:return {}
				var result=_chapter(alt,policy)
				if result.is_empty():return {}
				main.chains[policy]=result
				chains+=1
		if not common_fork.is_empty():
			main.fork={}
			for kind in ["fight","elite"]:
				var alt=_restore(common_fork)
				if alt==null:return {}
				var branch=_chapter(alt,"plan",false,kind)
				if branch.is_empty():return {}
				main.fork[kind]=branch
			var normal=main.fork.fight.battles
			var elite=main.fork.elite.battles
			if normal[0].elite or not elite[0].elite or normal[0].deal!=elite[0].deal:return _fail("fork encounter mismatch")
			if normal.back().boss and elite.back().boss and normal.back().id!=elite.back().id:return _fail("different keepers")
			pairs+=1
		if saved!=v.save_data():return _fail("branch overwrote the main route")
	if v.d.stage!="ending":return _fail("incomplete voyage")
	logbook.won=v.info().won
	if logbook.won and rank==Trial.LAST and not v.d.get("seal_lifted",false):return _fail("missing fourth chapter")
	logbook.deck=v.d.deck
	logbook.relics=v.d.relics
	return logbook

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if arg in ["single","chain","fork","shop","prior","seal"]:args[arg]=true
		elif "=" in arg and arg.get_slice("=",0) in ["hero","rank","pool","seed","report"]:
			args[arg.get_slice("=",0)]=arg.substr(arg.find("=")+1)
		else:_fail("unknown option "+arg)
	if not (args.has("single") or args.has("chain") or args.has("fork") or args.has("shop") or args.has("seal")):
		args.merge({"single":true,"chain":true,"fork":true,"shop":true})
	var heroes=_list("hero",range(4),range(4),true)
	var ranks=_list("rank",[5] if args.has("seal") else [4],range(1,6),true)
	if args.has("seal") and (ranks!=[5] or args.has("prior")):_fail("use seal only on current rank-five routes")
	var pools=_list("pool",["empty"],["empty","earned","campaign"])
	var seeds=_list("seed",INITIAL,[],true)
	args.effects=true
	for pool in pools:
		for rank in ranks:
			var wins=0
			for serial in seeds:
				for hero in heroes:
					if errors:break
					var snapshot=_pool(pool,hero)
					if errors:break
					var row=_trip(hero,rank,serial,pool,snapshot)
					if row.is_empty():break
					records.append(row)
					wins+=int(row.won)
			print(pool," ",Trial.NAMES[rank]," ",wins," / ",seeds.size()*heroes.size())
	if args.has("report") and not errors:
		var file=FileAccess.open(args.report,FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(records))
			file.close()
		else:_fail("could not write report")
	print("Chapter audit ",records.size()," voyages, ",singles," single-hand controls, ",chains," route controls, ",pairs," forks, ",shops," shops, ",seals," final deals, ",errors," errors")
	quit(int(errors>0))
