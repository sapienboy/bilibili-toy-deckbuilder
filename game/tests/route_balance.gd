extends SceneTree
## 0.6 存档兼容回归。仅在这里手选八条旧航线，复核旧牌、托运和跨章读档。
## -- 2 1 1 表示每条路线跑 2 次、旧难度 1、主动投递。旧难度编号为 0 / 1 / 2。
## 此处结果不纳入现行难度统计。新海图用 difficulty_panel.gd，逐档晋级用 trial_campaign.gd。
const Voyage = preload("res://tests/archived_voyage.gd")
const Battle = preload("res://tests/archived_fight.gd")
const Trial = preload("res://scripts/sea_trials.gd")
var book = preload("res://tests/archived_book.gd").new()
var chooser = RandomNumberGenerator.new()
var difficulty = 1
var cycles = 1
var mailing = true
var outcomes = {}
var saves = 0
var errors = 0
var flights = 0
var wins = 0
var battles = 0
var dispatches = 0
var arrivals = 0
var uses = [0,0,0,0]
var branches = [0,0,0,0]
var cargo = [0,0,0]
var attempts = [0,0,0]
var by_hero = [0,0,0,0]
var contracts = [0,0,0,0,0,0]
var fulfilled = [0,0,0,0,0,0]

func _fail(reason):
	if errors < 8:
		printerr(reason)
	errors+=1

func _select_route(v, route:int):
	var high = -10000.0
	var selection
	for o in v.d.page.options:
		if not o.enabled or o.action=="voy_cancel":
			continue
		var value = chooser.randf()*6.0
		match o.action:
			"voy_region":
				if o.arg % 2 == ((route >> (v.d.chapter-1)) & 1):
					return o
			"voy_node":
				if o.kind=="elite":
					value += 1 if v.d.hp*2>v.d.max_hp else -5
				if o.kind=="camp" and v.d.max_hp-v.d.hp>15:
					value+=4
				if o.kind=="shop" and v.d.gold<26:
					value-=5
				if o.kind=="chest":
					value+=2
			"voy_camp","voy_challenge":
				if o.arg==int(o.action=="voy_challenge") and v.d.max_hp-v.d.hp>14:
					value+=7
				if o.action=="voy_camp" and o.arg==1:
					value+=1.5
			"voy_card","voy_deck":
				var rank = int(book.card(o.card).rank)
				value += rank * (-3 if v.d.page.kind=="erase" else 3)
			"voy_relic":
				if o.relic in [0,1,3,5,10,12,16,19]:
					value+=2
			"voy_talent":
				var branch = floori(v.d.seed_value/12661.0) if v.d.chapter==1 else int(route/2.0)
				if o.arg==branch%2:
					value+=7
			"voy_receive":
				if o.arg==0:
					value+=3
			"voy_buy":
				if o.kind=="relic":
					value+=3
			"voy_leave","voy_skip":
				value-=6
		if value>high:
			high=value
			selection=o
	return selection

func _select_card(f, state):
	var high = -1000.0
	var selection = -1
	for i in state.hand.size():
		var card = book.card(state.hand[i])
		if card.cost > state.energy:
			continue
		var hint = f.preview(i)
		if hint.begins_with("击败"):
			return i
		if "倒下" in hint:
			continue
		var value = chooser.randf()*4.0+card.rank
		if card.cost==0:
			value+=2.5
		if not card.suit in state.stamps:
			value+=3.0
		if "伤" in card.text:
			value+=1
		if state.incoming>0 and "盾" in card.text:
			value+=1
		if state.incoming>0 and "全挡" in hint:
			value+=4
		if state.incoming>=state.hp and "全挡" in hint:
			value+=10
		if value>high:
			high=value
			selection=i
	return selection

func _use_art(f, state, preferred:int) -> bool:
	if f.s.art_used:
		return false
	var opts = f.ability_info().options
	var id=-1
	match state.hero:
		0:
			if preferred>=0:
				var suit=book.card(state.hand[preferred]).suit
				if state.stamps.size()==2 and state.stamps[0]!=state.stamps[1] and suit in state.stamps:
					id=3-state.stamps[0]-state.stamps[1]
				elif state.incoming>7 and suit!=1 and opts[1].enabled:
					id=1
				elif opts[0].enabled and suit!=0:
					id=0
		1:
			if opts[2].enabled and state.hp<state.max_hp-8:
				id=2
			elif opts[1].enabled and f.s.cargo>=6:
				id=1
			elif opts[0].enabled and state.incoming==0 and preferred<0 and state.block>=7:
				id=0
		2:
			if opts[1].enabled and (f.s.dream>=state.foe_hp or f.s.dream_age==2):
				id=1
			elif opts[2].enabled and state.incoming>=state.hp and preferred<0:
				id=2
			elif opts[0].enabled and f.s.resource>=2 and f.s.resource<=5 and state.foe_hp>f.s.resource:
				id=0
		3:
			if opts[2].enabled and (state.foe_hp<=5*f.s.luck or f.s.luck>=2):
				id=2
			elif opts[0].enabled and (state.incoming==0 or not opts[1].enabled):
				id=0
			elif opts[1].enabled:
				id=1
	if id>=0 and opts[id].enabled:
		if not f.ability(id):
			_fail("rejected active ability")
			return false
		uses[state.hero]+=1
		return true
	return false

func _fight(v):
	var f = Battle.new()
	var p = v.info()
	f.start(v.d,p.enemy,p.elite,p.battle_seed)
	var accepted=not v.d.contract.is_empty()
	var delivery = v.d.delivery if p.get("crossing",false) else {}
	if not delivery.is_empty():
		attempts[delivery.index]+=1
	if accepted:
		contracts[v.d.map_id]+=1
	if not v.d.mail_id.is_empty():
		if not f.s.receipt:
			_fail("missed delivery")
		arrivals+=1
	battles+=1
	for j in 320:
		var current=f.view()
		if not current.outcome.is_empty():
			if not delivery.is_empty() and current.outcome=="win" and Voyage.FREIGHT.fulfilled(delivery,current):
				cargo[delivery.index]+=1
			if current.outcome=="win" and current.sent!="":
				dispatches+=1
			if not v.finish_battle(current):
				_fail("rejected a valid battle")
			if accepted and v.d.map_id in v.d.medals:
				fulfilled[v.d.map_id]+=1
			return
		if j==2:
			# 在有手牌变化和未结算邮戳时恢复两个彼此独立的存档。
			var vcopy = JSON.parse_string(JSON.stringify(v.save_data()))
			var fcopy = JSON.parse_string(JSON.stringify(f.save_data()))
			if not v.load_data(vcopy) or not f.load_data(fcopy) or f.view()!=current:
				_fail("battle save round-trip")
			saves+=1
		var index = _select_card(f,current)
		if mailing and current.can_mail and delivery.get("index",-1)==0 and current.turn==1:
			f.mail(0)
			continue
		if _use_art(f,current,index):
			continue
		if index<0:
			f.end_turn()
		elif mailing and current.can_mail and current.turn>=2 and current.foe_hp>10 and current.energy>1 and chooser.randf()<0.32:
			if not f.mail(index):
				_fail("mail rejected")
		else:
			if not f.play(index):
				_fail("play rejected")
	_fail("battle never finished")

func _run(hero:int, route:int, k:int):
	var serial = 90804 + hero*287 + k*12661
	chooser.seed=serial
	var v=Voyage.new()
	v._start_chart(hero,Trial.legacy_rank(difficulty),serial,difficulty==2)
	if v.d.rules!=6 or v.d.stations!=8 or v.info().options.size()!=2:
		_fail("expected the archived chart")
		return
	for _decision in 180:
		if v.d.stage=="ending":
			var tally=outcomes[route]
			tally.runs+=1
			tally.wins+=int(v.d.page.won)
			tally.reached[v.d.chapter-1]+=1
			tally.turns+=v.d.turns
			tally.plays+=v.d.plays
			tally.stamps+=v.d.postmarks.size()
			tally.relics+=v.d.relics.size()
			tally.recorded+=v.d.mail_count
			if v.d.awakening>=0:
				branches[v.d.talent*2+v.d.awakening]+=1
			by_hero[hero]+=int(v.d.page.won)
			wins+=int(v.d.page.won)
			flights+=1
			return
		if v.d.stage=="battle":
			_fight(v)
			continue
		var option=_select_route(v,route)
		if option==null or not v.act(option.action,option.arg):
			_fail("route stuck, seed "+str(serial))
			return
		if v.d.map_id>=0 and v.d.map_id%2!=((route>>(v.d.chapter-1))&1):
			_fail("route not honoured")
	_fail("over 180 choices in one voyage")

func _init():
	print("0.6 存档兼容回归，勿与现行海况数据合并。")
	var args=OS.get_cmdline_user_args()
	if args.size()>=1:
		cycles=maxi(1,int(args[0]))
	if args.size()>=2:
		difficulty=clampi(int(args[1]),0,2)
	if args.size()>=3:
		mailing=int(args[2])>0
	for route in 8:
		outcomes[route]={"runs":0,"wins":0,"reached":[0,0,0],"turns":0,"plays":0,"stamps":0,"relics":0,"recorded":0}
		for h in 4:
			for k in cycles:
				_run(h,route,k)
		var result=outcomes[route]
		var n=maxf(float(result.runs),1)
		print("path %d%d%d  %d/%d wins  last chapter %s  turns %.1f  plays %.1f  relics %.1f  marks %.1f  mail %.1f"%[
			1+route%2,3+((route>>1)&1),5+((route>>2)&1),result.wins,result.runs,str(result.reached),
			result.turns/n,result.plays/n,result.relics/n,result.stamps/n,result.recorded/n])
	if dispatches!=arrivals:
		printerr("Undelivered mail in ending fights ",dispatches-arrivals)
		# A final-boss loss can consume an earlier dispatch, but no final-boss card can be mailed.
		errors+=1
	print("Boss contracts by map: %s fulfilled of %s accepted."%[str(fulfilled),str(contracts)])
	print("Abilities %s / Talent paths %s / Cargo %s of %s"%[str(uses),str(branches),str(cargo),str(attempts)])
	print("Mode %d, %d/%d won by hero %s, %d battles, %d JSON round-trips, %d deliveries, %d errors."%[
		difficulty,wins,flights,str(by_hero),battles,saves,arrivals,errors])
	quit(int(errors>0))
