extends SceneTree
## 从根目录执行 godot --headless --path game --script res://tests/voyage_test.gd
## 验证航程、奖品与存读。_fight 代交战报，不用于难度统计。
const Voyage = preload("res://scripts/voyage.gd")
const Foundation = preload("res://scripts/foundation.gd")
var checks = 0
var failures = 0
var actions = {}
var maps = {}
var events = {}
var endings = {}
var bosses = {}
var samples = 0
var choices = 0
var seen_cards = []
var collected = {}
var fulfilled = {}
var foiled = {}
var missing = {}
var orderings = {}
var attempts = {}
var learned = {}
var shipments = {}
var deliveries = {}
var contract_misses = {}
var chapter_coverage = {}
var complete_boats = 0
var sum_relics = 0
var sum_upgrades = 0
var sum_elite = 0
var sum_rare = 0
var sum_fights = 0
var chooser = RandomNumberGenerator.new()

func _check(ok:bool, label:String):
	checks+=1
	if not ok:
		if failures<16:
			printerr("Failed: "+label)
		failures+=1

func _pick(items:Array):
	return items[chooser.randi_range(0,items.size()-1)]

func _act(v, option):
	actions[option.action] = 1
	_check(v.act(option.action,option.arg),"rejected enabled option "+option.action)

func _fight(v, victory:bool):
	var page = v.info()
	var before = v.save_data()
	_check(not v.finish_battle({"outcome":"","hp":22}),"accepted mid-battle transition")
	_check(not v.finish_battle({"outcome":"win","hp":22,"enemy":99}),"accepted stale encounter")
	_check(v.save_data()==before, "rejected combat changed data")
	if v.book.is_boss(page.enemy):
		bosses[page.enemy] = 1
	var view = {"outcome":"win" if victory else "lose", "hp":maxi(1,v.d.hp-6) if victory else 0,
		"bonus_gold":0,"enemy":page.enemy,"turn":3}
	if v.book.chapter_boss(page.enemy)<15:
		view.sent = v.d.deck[0]
	var order = v.d.delivery
	var expected = false
	if page.get("crossing",false):
		if not order.is_empty():
			shipments[order.index] = shipments.get(order.index,0)+1
			expected = shipments[order.index]%3!=0
			if order.index==0 and not expected: view.sent=""
			if order.index==1: view.total_3colors=int(expected)
			if order.index==2: view.turn=order.goal+int(not expected)
	var goal = v.d.contract
	var accepted = not goal.is_empty()
	var map_id = v.d.map_id
	var accomplished = false
	if accepted:
		var loss=Voyage.new()
		_check(loss.load_data(JSON.parse_string(JSON.stringify(v.save_data()))),"accepted contract save")
		var defeat = {"outcome":"lose","hp":0,"enemy":page.enemy}
		defeat[goal.field] = goal.goal
		_check(loss.finish_battle(defeat),"quest defeat")
		_check(loss.d.contract.is_empty() and map_id not in loss.d.medals,"defeat gave quest reward")
		missing[map_id]=1
		attempts[map_id]=attempts.get(map_id,0)+1
		accomplished = attempts[map_id]%2==1
		view[goal.field] = goal.goal if accomplished else goal.goal-1
	_check(v.finish_battle(view),"result rejected")
	_check(not v.finish_battle(view),"duplicate battle result")
	if accepted:
		_check(v.d.contract.is_empty(),"contract not settled")
		_check((map_id in v.d.medals)==accomplished,"quest awarded incorrectly")
		if accomplished:
			fulfilled[map_id] = 1
		else:
			foiled[map_id] = 1
	if victory:
		_check(v.d.mail_id==view.get("sent",""),"outgoing mail")
		if not order.is_empty() and page.get("crossing",false):
			_check(v.d.delivery.is_empty(),"cargo not cleared")
			_check(v.info().settled==expected,"mistaken delivery trigger")
			_check(v.d.cargo_log.back()==("sent" if expected else "lost"),"delivery not recorded")
			if expected:
				deliveries[order.index]=true
			else:
				contract_misses[order.index]=true
				var hp_after_victory=mini(view.hp+(3 if map_id==0 else 0),v.d.max_hp)
				_check(v.d.hp==maxi(1,hp_after_victory-6),"lost courier fee")
		elif not order.is_empty():
			_check(v.d.delivery==order,"early cargo settlement")

func _persistence(v):
	var snap = v.save_data()
	var first = v.info()
	v.info()
	_check(snap==v.save_data(),"read mutated run")
	var again = Voyage.new()
	_check(again.load_data(JSON.parse_string(JSON.stringify(snap))),"save refused "+v.d.stage)
	_check(first==again.info(),"save changed UI")
	_check(again.d==v.d,"save changed deterministic state")
	_check(not v.act("voy_invalid",0),"invalid option accepted")
	_check(snap==v.save_data(),"invalid option rewrote state")
	snap.deck.clear()
	_check(not v.d.deck.is_empty(),"shared state with save")

func _assigned(v,options:Array):
	var expected=Voyage.Mist.sea(v.d.seed_value,v.d.chapter)
	_check(options.size()==1 and options[0].arg==expected,"assigned sea")
	_check(not options[0].has("enemy") and not options[0].has("risk"),"guardian exposed before embarkation")
	var old=v.save_data()
	_check(not v.act("voy_region",expected^1) and old==v.d,"changed the assigned sea")

func _run(index:int):
	var v = Voyage.new()
	var route_seed = 6701 + 19493*index
	# 三章结案的四档轮换。覆海完整的第四章另由 trial_campaign 真打。
	v.start(index%4,1+int(index/4.0)%4,route_seed)
	var target = index%8
	var rescue = target==7
	for i in 180:
		if failures>=16:
			break
		var p = v.info()
		var state = v.d
		if index<12:
			_persistence(v)
		_check(state.hp>0 and state.hp<=state.max_hp and state.gold>=0,"invalid resources")
		_check(state.deck.size()>=6,"deck too small")
		var seen_relics = []
		for relic in state.relics:
			_check(relic not in seen_relics,"duplicate relic")
			seen_relics.append(relic)
		if state.stage=="ending":
			_check(p.won,"unexpected loss")
			_check(state.history.size()==3 and state.letters.size()==3,"incomplete run")
			_check(state.floor==Voyage.STATIONS and state.cargo_log.size()<=3,"old length or excess cargo")
			_check(state.talent in [0,1] and state.awakening in [0,1],"missing talent")
			if state.ship.size()==3:
				complete_boats+=1
			chapter_coverage[str(state.history)]=true
			var expected=target if target<6 else (7 if state.light else 6)
			_check(p.ending_id==expected,"wrong ending %d, expected %d"%[p.ending_id,expected])
			endings[p.ending_id] = 1
			if p.ending_id>=6:
				orderings["".join(state.letters)] = 1
			var here=[]
			for seal in state.postmarks:
				var key = "%s/%s"%[seal.map_id,seal.kind]
				_check(key not in here,"duplicate seal "+key)
				here.append(key)
				collected[key]=1
			samples+=1
			sum_relics += state.relics.size()
			sum_upgrades += state.upgrades
			sum_elite += state.elites
			sum_fights += state.wins
			for card in state.deck:
				sum_rare += int(v.book.card(card).rank>=3)
			return
		if state.stage=="battle":
			_fight(v,true)
			continue
		var enabled = p.options.filter(func(item):return item.enabled)
		if enabled.is_empty():
			_check(false,"no enabled options at "+state.stage)
			return
		var option = _pick(enabled)
		for item in p.options:
			if not item.enabled:
				var before = v.save_data()
				_check(not v.act(item.action,item.arg),"accepted disabled "+item.action)
				_check(v.save_data()==before,"disabled option consumed resources")
		if state.stage=="region":
			_assigned(v,enabled)
			maps[option.arg]=1
		if state.stage=="map":
			_check(p.rows.size()==Voyage.STATIONS and state.floor==p.path.size(),"bad map shape")
			var width=p.rows[state.floor].size()
			_check(width in [1,2,3],"bad row width")
			for col in width:
				var legal = state.floor==0 or col in p.rows[state.floor-1][p.path.back()].next or state.ticket>0
				if not legal:
					_check(not v.act("voy_node",col),"illegal path accepted")
			for o in enabled:
				_check(o==Voyage.Mist.visible(o),"visible option leaks encounter details")
				if rescue and o.kind=="event" and not o.has("service"):option=o
				if index%6==0 and o.get("service","")=="freight":option=o
			if state.floor==Voyage.STATIONS-1:
				_check(option.emblem==state.keepers[state.map_id],"incorrect boss emblem")
			if state.floor==state.crossing_at:
				# 渡口若是第一场必经战，两边均为普通编队。打过必经战才有闯关。
				var fought=state.rows.slice(0,state.floor).any(func(row):return row.all(func(n):return n.has("enemy")))
				var elite_count=enabled.filter(func(o):return o.kind=="elite").size()
				_check(enabled.size()==2 and elite_count==int(fought),"escort before/after first forced battle")
				_check(state.rows[state.floor].all(func(n):return n.get("crossing",false) and n.formation.size()>=2),"escort fork")
		if p.kind=="card" and state.scouted_chapter!=state.chapter and index%2==0:
			var old=enabled[1].card
			var original=v.book.card(old)
			_check(v.scout_cards(1),"valid replacement refused")
			var new=v.info().options[1].card
			_check(new!=old and v.book.card(new).rank==original.rank and new.ends_with("+")==old.ends_with("+"),"wrong replacement")
			_check(not v.scout_cards(0),"second replacement allowed")
			if index<8:_persistence(v)
		if p.kind=="talent":
			_check(enabled.size()==2,"talent has two options")
			_check(state.letters.size()==state.chapter,"talent timing after letter")
			_check(state.talent==-1 if state.chapter==1 else state.awakening==-1,"talent already unlocked")
			for branch in enabled:
				var expected=v.book.talent(state.hero,state.chapter,branch.arg)
				_check(expected.name==branch.label and expected.text==branch.desc,"talent mismatch")
				learned["%s:%s:%s"%[state.hero,state.chapter,branch.arg]]=true
		if p.kind=="event":
			_check(p.event_id in range(Voyage.Return.LAST),"unknown story")
			if not events.has(p.event_id):_persistence(v)
			events[p.event_id]=1
			if p.event_id==16:
				option = enabled[0] if rescue else enabled.back()
			elif rescue and Voyage.Return.is_page(p.event_id):
				option=enabled[0]
		if p.kind=="letter":
			var key = target%3
			if target>=6:
				var offset = floori(index/8.0)
				key = posmod(offset+(state.chapter-1)*(1 if offset%2==0 else -1),3)
			elif target>=3 and state.chapter==3:
				key = (key+1)%3
			option = p.options[key]
		if p.kind=="relic":
			_check(enabled.size()==3,"missing relic choices")
			var ids = []
			for r in enabled:
				_check(r.relic not in ids and r.relic not in state.relics,"invalid relic reward")
				ids.append(r.relic)
		if p.kind=="card":
			_check(enabled.size()==4 and enabled.back().foot,"bad card reward")
			choices += 1
			var card_ids = []
			for c in enabled:
				if c.has("card"):
					var data = v.book.card(c.card)
					_check(data.hero==state.hero and data.rank!=0,"invalid hero reward")
					_check(c.card not in card_ids,"duplicate card reward")
					card_ids.append(c.card)
					var original = c.card.trim_suffix("+")
					if original not in seen_cards:
						seen_cards.append(original)
		if state.stage=="deckpick":
			# 验证从升级/删牌页返回不扣费、不换货，再重新进入。
			var old = v.save_data()
			var back = old.previous
			_act(v,enabled.back())
			_check(v.d.gold==old.gold and v.d.hp==old.hp and v.d.stock==old.stock,"cancel consumed fee")
			_check(v.info()==back.page,"return rerolled options")
			var idx = back.index
			if back.source=="camp":
				idx = 1 if back.kind=="upgrade" else 2
			_act(v,back.page.options[idx])
			_check(old==v.save_data(),"return changed RNG")
			option = enabled[chooser.randi_range(0,enabled.size()-2)]
		_act(v,option)
		if p.kind=="talent":
			_check(v.d.stage=="region" and v.d.chapter==p.tier+1,"talent advanced incorrectly")
			_check((v.d.talent if p.tier==1 else v.d.awakening)==option.arg,"chosen talent missing")
	_check(false,"did not finish after 180 actions, seed "+str(route_seed))

func _loss_and_seed():
	var v=Voyage.new()
	var b=Voyage.new()
	v.start(0,1,985)
	b.start(0,1,985)
	for i in 60:
		if v.d.stage=="battle":break
		var opts=v.info().options.filter(func(o):return o.enabled and o.action!="voy_cancel" and o.action!="voy_buy")
		var item=opts[0]
		for o in opts:
			if o.get("kind","")=="fight":item=o
		_act(v,item)
		_act(b,item)
		_check(v.d==b.d,"same seed diverged")
	_check(v.d.stage=="battle","seed did not lead to fight")
	_fight(v,false)
	_check(v.d.stage=="ending" and not v.info().won and v.d.hp==0,"loss")
	_persistence(v)
	var broken = v.save_data()
	broken.deck[0]="bogus"
	_check(not b.load_data(broken),"corrupt deck accepted")
	_check(not b.load_data({}),"empty save accepted")
	var prior = b.save_data()
	for key in ["mail_id","mail_count","mail_stars","plays","combo_count","contract","medals","postmarks","report","shop_relic_chapter"]:
		prior.erase(key)
	_check(b.load_data(prior),"older version 2 save rejected")
	_check(b.d.mail_id.is_empty() and b.d.contract.is_empty(),"old save defaults")
	v.start(0,1,985)
	_check(v.d.wins==0 and v.d.relics==[] and v.d.hp==v.d.max_hp,"reset retained data")

func _legacy(count:int):
	# Reproduce the v2 chart fields independently of the random chart generator.
	var v=Voyage.new()
	v._start_chart(0,0,90192)
	v.d.keepers[0]=11
	v.d.keepers[1]=12
	v._region_page()
	var opening=v.save_data()
	for key in ["keepers","dock_at","crossing_at","topology"]:
		opening.erase(key)
	_check(v.load_data(opening) and v.region(0).boss==11,"old region pair changed")
	_act(v,v.info().options[0])
	_act(v,v.info().options[0])
	var widths=Voyage.LEGACY_WIDTHS if count==6 else [2,3,3,2,3,2,2,1,0]
	var rows=[]
	for i in count:
		var row=[]
		for j in widths[i]:
			var node={"kind":"fight","label":"遭遇","enemy":j,"desc":"旧航图","next":range(widths[i+1])}
			if i==count-1:
				node.merge({"kind":"boss","label":"首领","enemy":11},true)
			elif count==8 and i==3:
				node={"kind":"event","label":"船坞" if j==0 else "托运","dock":j,"desc":"旧航图","next":range(widths[i+1])}
			elif count==8 and i==5:
				node.crossing=true
				if j==1:node.kind="elite"
			elif i==count-2:
				node={"kind":"camp","label":"休整","desc":"旧航图","next":[0]}
			row.append(node)
		rows.append(row)
	v.d.rows=rows
	v.d.stations=count
	v._map_page()
	var old=v.save_data()
	for key in ["keepers","dock_at","crossing_at","topology"]:
		old.erase(key)
	if count==6:
		for key in ["stations","talent","awakening","delivery","ship","cargo_log"]:old.erase(key)
	_check(v.load_data(JSON.parse_string(JSON.stringify(old))),"old map refused")
	_check(v.d.stations==count and v.d.talent==-1,"map migrated incorrectly")
	for i in 60:
		var p=v.info()
		if v.d.stage=="region":break
		if count==8 and not v.d.delivery.is_empty():
			var legacy=v.save_data()
			for key in ["keepers","dock_at","crossing_at","topology"]:legacy.erase(key)
			_check(v.load_data(legacy) and v.d.crossing_at==5,"old in-flight cargo")
		if v.d.stage=="battle":
			_fight(v,true)
		else:
			var opts=p.options.filter(func(o):return o.enabled and o.action!="voy_cancel")
			_act(v,opts[1] if p.kind=="map" and count==8 and v.d.floor==3 else opts[0])
	_check(v.d.stage=="region" and v.d.chapter==2 and v.d.talent in [0,1],"legacy chapter did not finish")
	_act(v,v.info().options[0])
	_check(v.d.rules==6 and v.d.stations==8 and v.d.rows.size()==8 and v.d.topology>=0,"legacy voyage switched rules between chapters")

func _charts():
	var enemies={}
	var lore={}
	var prizes={}
	var illustrated={}
	var total=0
	var own=0
	for zone in 6:
		var shapes={}
		var kinds=[]
		for i in Voyage.STATIONS-1:kinds.append({})
		var bosses_seen={}
		var freight=[0,0]
		for test_id in 128:
			var v=Voyage.new()
			# 分层检查每张海图的结构。先定海域再取相应种子，始终走唯一入口。
			var chapter=1+floori(zone/2.0)
			var serial=829+2677*test_id+73*zone
			while Voyage.Mist.sea(serial,chapter)!=zone:serial+=10007
			v.start(test_id%4,1,serial)
			v.d.chapter=chapter
			var opening=Voyage.Return.start_id(serial)
			if chapter>1 and test_id%2==1:
				if opening==16:
					v.d.light=true
					v.d.seen_events=range(16,15+chapter)
				else:
					v.d.errand={"start":opening,"picks":[0] if chapter==2 else [0,0]}
					v.d.seen_events=range(opening,opening+chapter-1)
			v._region_page()
			var options=v.info().options
			_assigned(v,options)
			_act(v,options[0])
			if v.d.stage!="map":_act(v,v.info().options[0])
			var rows=v.d.rows
			var visible=v.info().rows
			var preview=visible.back()[0].emblem
			bosses_seen[preview]=true
			_check(rows.back()[0].enemy==preview and v.region(zone).boss==preview,"preview != final guardian")
			_check(preview in v.book.boss_pool(zone),"wrong guardian pool")
			var rows_key=[]
			var offered=false
			var has_camp=false
			var has_opening=false
			var free_boxes=0
			var fights=0
			var quiet=0
			var reachable=range(rows[0].size())
			for i in Voyage.STATIONS:
				var row=rows[i]
				var can_rest=true
				var can_battle=true
				rows_key.append(row.size())
				_check(row.size()==reachable.size(),"orphaned waypoint")
				var following=[]
				for j in row.size():
					var node=row[j]
					_check(visible[i][j]==Voyage.Mist.visible(node),"unmasked map node")
					if node.kind=="chest" and not node.has("bounty"):free_boxes+=1
					if i<Voyage.STATIONS-1:kinds[i][node.kind]=true
					if node.has("bounty"):prizes[node.bounty]=true
					if node.has("enemy"):
						can_rest=false
						enemies[node.enemy]=true
						if node.kind=="fight":_check(node.enemy in v.book.foe_pool(zone),"patrol pool")
						if node.kind=="elite":_check(node.enemy in v.book.elite_pool(zone),"elite pool")
					else:can_battle=false
					if node.has("event"):
						_check(Voyage.Return.scheduled(v.d,node.event),"event outside its chapter")
						lore[node.event]=true
						if node.event in range(24,48):
							_check(floori((node.event-24)/4.)==zone,"wrong event region")
					if node.get("dock",-1)==1:
						offered=true
						_check(i==v.d.dock_at and i<v.d.crossing_at,"contract ordered after settlement")
					var all_branches=true
					if i>0:
						for before in rows[i-1]:all_branches=all_branches and j in before.next
					if node.get("event",-1)==opening and all_branches:has_opening=true
					if node.kind=="camp" and i>=3 and all_branches:has_camp=true
					if i<Voyage.STATIONS-1:_check(node.next.size()>0,"no exit")
					for edge in node.next:
						if edge not in following:following.append(edge)
				if i<Voyage.STATIONS-1:
					fights+=int(can_battle)
					quiet+=int(can_rest)
				reachable=following
			freight[int(offered)]+=1
			_check(has_camp and fights>=2 and quiet>=2,"missing rest/combat opportunity")
			_check(free_boxes<=1,"second free chest")
			_check(chapter>1 or has_opening,"unreachable first-chapter story")
			shapes[str(rows_key)]=true
			var special=false
			for id in v._relic_pool().slice(0,3):
				_check(id in Voyage.Reliquary.pool(v.d.hero),"wrong hero relic")
				illustrated[id]=true
				special=special or id>=36
			own+=int(special)
			total+=1
		_check(shapes.size()>20 and bosses_seen.size()==3 and 0 not in freight,"little variation or missing guardian")
		for k in kinds:_check(k.size()>=3,"fixed station type")
	_check(enemies.size()==60 and prizes.size()==5 and illustrated.size()==60,"reward/enemy coverage")
	_check(lore.size()==Voyage.Return.LAST,"story pool not covered")
	_check(own*2>total,"too few hero relic offers")
	print("Charts %d, all %d enemies, %d events, %d reward forks, %d relics, %d offers with hero item."%[total,enemies.size(),lore.size(),prizes.size(),illustrated.size(),own])

func _transactions():
	var branches=0
	for id in Voyage.Shore.ENTRIES.size():
		var data=Voyage.Shore.ENTRIES[id]
		_check(data.size()==3 and data[2].size() in [2,3],"invalid story "+str(id))
		var v=Voyage.new()
		# 老价目表逐项注入 60 个旧事件。新版还会核对实际落脚点，由 _run 从图上进入。
		v._start_chart(id%4,1,92145+id*113)
		v._depart(0)
		v.d.gold=120
		v.d.hp=26
		v._event_page(id)
		var base=v.save_data()
		for slot in data[2].size():
			var choice=data[2][slot]
			var effect=choice[1]
			var amount=choice[2]
			var cost=choice[3]
			_check(v.load_data(base),"event round-trip")
			_check(v.d.page.options[slot].enabled and not v._event_desc(effect,amount).is_empty(),"missing reward action")
			_check(v.act("voy_event",slot),"event "+str(id)+"/"+str(slot))
			branches+=1
			var hp=base.hp+mini(cost,0)
			var money=base.gold-maxi(cost,0)
			match effect:
				"heal":hp=mini(base.max_hp,hp+amount)
				"gold":money+=amount
				"max":
					hp+=amount
					_check(v.d.max_hp==base.max_hp+amount,"max hp reward")
				"detour":
					money+=18
					_check(v.d.ticket==1,"ticket not issued")
				"rescue":_check(v.d.light,"lamp not rescued")
				"relic":_check(v.info().kind=="relic" and v.info().options.size()==3,"relic fork")
				"card":
					var high=0
					for o in v.d.page.options:
						if o.has("card"):high=maxi(high,v.book.card(o.card).rank)
					_check(v.info().kind=="card" and high>=amount,"event rank guarantee")
				"upgrade","erase":
					_check(v.d.stage=="deckpick","missing deck preview")
					_act(v,v.d.page.options[0])
					_check(v.d.upgrades+v.d.erasures==1,"craft reward")
				_:_check(false,"unknown effect")
			_check(v.d.hp==hp and v.d.gold==money,"incorrect event price or reward")
			if cost!=0:
				_check(v.load_data(base),"event reset")
				if cost<0:v.d.hp=-cost
				if cost>0:v.d.gold=cost-1
				v._event_page(id)
				_check(not v.d.page.options[slot].enabled and not v.act("voy_event",slot),"deadly or unaffordable payment")
		for first in [0,1,2]:
			var receipt=Voyage.new()
			receipt.start(id%4,1,41000+id)
			_act(receipt,receipt.info().options[0])
			receipt.d.hp=27
			receipt._bounty(id%5)
			_check(receipt.load_data(receipt.save_data()),"bounty restoration")
			var balance=receipt.d.gold
			_check(receipt.act("voy_bounty",first),"bounty rejected")
			if id%5==3 and first==0:
				_check(receipt.d.gold==balance-36 and receipt.d.page.kind=="relic","pay the locksmith just once")
				_check(not receipt.act("voy_bounty",0) and receipt.d.gold==balance-36,"opening does not charge twice")
			if id%5==3 and first==1:_check(receipt.d.gold==balance,"scrolls stay free")
			if first==2:_check(receipt.d.gold==balance+Voyage.BOUNTIES[id%5][3],"incorrect payout")
			if first==1 and id%5==1:_check(receipt.d.hp==36,"medicine payout")
	for money in [0,35,36,37]:
		var locksmith=Voyage.new()
		locksmith.start(1,1,4811)
		_act(locksmith,locksmith.info().options[0])
		locksmith.d.gold=money
		locksmith._bounty(3)
		var original=locksmith.save_data()
		_check(locksmith.load_data(original),"chest reload at price boundary")
		_check(locksmith.act("voy_bounty",0)==(money>=36),"locksmith amount check")
		if money<36:
			_check(locksmith.d==original,"unaffordable chest changed the draw")
			original.page.options[0].enabled=true
			_check(not locksmith.load_data(original),"forged purchase button")
		else:_check(locksmith.d.gold==money-36,"wrong locksmith fee")
	print("Shore actions ",branches," validated with old and new fare tables.")

func _unlocks():
	var old_items={}
	var new_items={}
	var new_cards={}
	for hero in 4:
		for zone in 6:
			var v=Voyage.new()
			v.start(hero,1,59015+hero*9192+zone*217)
			var legacy=v.save_data()
			legacy.erase("unlocks")
			_check(v.load_data(legacy),"missing unlock field not migrated")
			_check(v.d.unlocks=={"seas":[],"bosses":[]},"unearned progress in old run")
			for item in v._relic_pool():
				old_items[item]=1
				_check(item<60,"unearned keeper item")
			var old=v.save_data()
			old.relics=[60+zone]
			_check(not v.load_data(old),"item recovered before unlock")
			var snapshot={"seas":[zone],"bosses":v.book.boss_pool(zone)}
			v.d.unlocks=snapshot.duplicate(true)
			_act(v,v.info().options[0])
			var allowed=v.book.reward_ids(hero,v.d.unlocks)
			_check(allowed.size()==62,"wrong sea reward cardinality")
			var gifts=[]
			for item in v._relic_pool():
				new_items[item]=1
				if item>=60:gifts.append(item)
			_check(gifts.size()==3,"incorrect items for unlocked bosses")
			v.d.relics=gifts.duplicate()
			for slot in 2:
				var secret="%d_%02d"%[hero,52+2*zone+slot]
				var grade=v.book.card(secret).rank
				v.d.seen=allowed.duplicate()
				v.d.seen.erase(secret)
				_check(v._draw_card(grade,[])==secret,"unlocked card not in reward bag")
				v.d.deck.append(secret+"+")
				new_cards[secret]=true
			v._card_page(2)
			for i in 3:
				for id in v.scout_pool(i):_check(id in allowed,"repost escaped progress")
			v._make_shop()
			for lot in v.d.stock:
				if lot.kind=="card":_check(lot.card in allowed,"shop escaped progress")
			var snap=v.save_data()
			snapshot.seas.append((zone+1)%6)
			_check(v.load_data(JSON.parse_string(JSON.stringify(snap))),"progress save round-trip")
			_check(v.d.unlocks.seas==[zone] and v.d.relics==gifts,"reward state was not frozen")
			for malformed in [{"seas":[-1],"bosses":[]},{"seas":[],"bosses":[0]},{"seas":"2","bosses":[]},null]:
				snap.unlocks=malformed
				_check(not v.load_data(snap),"invalid unlock metadata")
	_check(old_items.size()==60 and new_items.size()==78 and new_cards.size()==48,"unlock coverage")
	print("Unlocked rewards: 48 card variants and 18 keeper items across four heroes.")

func _archive():
	var v=Voyage.new()
	var titles = []
	for seal in v.postmarks():
		_check(not seal.text.is_empty() and seal.title not in titles,"missing or repeated postmark title")
		titles.append(seal.title)
		_check(collected.has("%s/%s"%[seal.map_id,seal.kind]),"unseen postmark %s"%seal.title)
	_check(titles.size()==48 and collected.size()==48,"postmark coverage")
	var fragments = []
	for i in Foundation.RELICS:
		var text=v.fragment(i)
		_check(not text.is_empty() and text not in fragments,"relic story missing")
		fragments.append(text)
	_check(v.archives().size()==10,"world dossier size")
	_check(fulfilled.size()==6 and foiled.size()==6 and missing.size()==6,"boss commission branches")
	_check(orderings.size()==6,"all six three-stamp permutations")
	_check(chapter_coverage.size()==8 and learned.size()==16,"missing campaign or talent branches")
	_check(deliveries.size()==3 and contract_misses.size()==3,"missing freight branches")
	_check(complete_boats>0,"three-stage cargo route missing")
	print("Campaigns %d, talent options %d, all three parts delivered %d times."%[chapter_coverage.size(),learned.size(),complete_boats])
	print("Folio: %d seals, %d relic fragments. Quests completed/missed/lost by map %d/%d/%d."%[collected.size(),fragments.size(),fulfilled.size(),foiled.size(),missing.size()])

func _init():
	chooser.seed = 880623
	_loss_and_seed()
	_legacy(6)
	_legacy(8)
	_charts()
	_transactions()
	_unlocks()
	if "--focused" in OS.get_cmdline_user_args():
		print("Voyage fixtures: %d checks, %d failures."%[checks,failures])
		quit(int(failures>0))
		return
	for i in 128:
		_run(i)
		if failures>=16:
			break
	_check(maps.size()==6 and bosses.size()==18,"region or boss coverage")
	_check(endings.size()==8,"ending coverage")
	_check(events.size()==Voyage.Return.LAST,"live story coverage")
	_check(seen_cards.size()==224,"reward pool coverage")
	_archive()
	print("Voyage: %d checks, %d failures. %d runs, %d regions, %d boss types, %d events, %d endings."%[checks,failures,samples,maps.size(),bosses.size(),events.size(),endings.size()])
	print("Collectibles: %d choices, %d different non-starter cards."%[choices,seen_cards.size()])
	if samples>0:
		print("Mean fights %.1f including %.1f elites, relics %.1f, upgraded %.1f, epic+ %.1f."%[float(sum_fights)/samples,float(sum_elite)/samples,float(sum_relics)/samples,float(sum_upgrades)/samples,float(sum_rare)/samples])
	quit(1 if failures>0 else 0)
