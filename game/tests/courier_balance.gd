extends SceneTree
## godot --headless --path game --script res://tests/courier_balance.gd -- report=... [seed=10082] [hero=3] [paired|reader|reader_starter|draft|controls=126]
## 平潮空档，按同一套规则选路和补给。逐站读图，不能把不同路线的结案数当胜率。
## plan 按明牌规划，left 保留同一选敌规则、每次从左找能打的牌，starter 规划但拒收新牌。
## paired 逐战同入口对照，reader 只跑读牌，controls=126 仅对指定种子另做左起和拒收组。
## reader_starter 使用同一套读牌规则，拒收所有新牌，信物和升级照常。
## draft 复用 reader 的战斗，只改变战利品和商店中可见新牌的估值，保留原升级、移除和跳过规则。
const Voyage=preload("res://scripts/voyage.gd")
const Pilot=preload("res://tests/voyage_pilot.gd")
const SEEDS=[10082,126,2029]
const MODES=["plan","left","starter"]
var errors=0
var paired=false
var reader=null
var draft=false

class Draft extends "res://tests/voyage_pilot.gd":
	# 分数只用于和当前选项比较。每个配合都要求手头已有供给或用处。
	const ATTACK=["a","hit","multi","rain","pierce","wait","flash","thorn","slam","bash","batter","lit","burn","market_hit"]
	const GUARD=["b","slow","unload","pump","peel","pages","change","market_guard","shell"]
	const PAIRS=[
		[["suit0"],["recall","reel","borrow"]],
		[["recall","reel"],["returned"]],
		[["feather","alt","bird","swallow_pin"],["fletch","wing","winged","flock","stitch"]],
		[["ballast","bank","store","stow","mooring"],["unload","skewer","pump","loaded","at_anchor","surge"]],
		[["b","unload","pages","peel"],["batter","slam","bash","safe","full_guard"]],
		[["left"],["echo_left","echo_right","two_pages","reading","pages","page_ink"]],
		[["future","fresh","wait","slow","returnhand"],["on_credit"]],
		[["stash","sink","show_top","plan","fare","swap"],["price","market_guard","market_hit","top_paid","top_free","shown"]],
		[["price","coinbag","pocket","cat_scale"],["ante","change","raise","stake","deal","gold_thread"]],
		[["free_card"],["free","held_free","freeplay","on_tail","zero","cat_scale"]]
	]
	const SEARCH={"blade_draw":"suit0","page_draw":"left","cheap_draw":"free_card"}

	func _grade(c:Dictionary,deck:Array)->float:
		var pool={}
		var attack=0
		var guard=0
		for key in deck:
			var owned=_profile(book.card(key))
			attack+=int(_has_any(owned,ATTACK))
			guard+=int(_has_any(owned,GUARD))
			for tag in owned:pool[tag]=pool.get(tag,0)+1
		var size=maxf(1.,deck.size())
		var tags=_profile(c)
		var fit=0.
		for pair in PAIRS:
			if _has_any(tags,pair[0]) and _has_any(pool,pair[1]):fit+=1.
			if _has_any(tags,pair[1]):fit+=1. if _has_any(pool,pair[0]) else -.7
		# 面值按每段计一次。条件效果保守折算，留手另计，不能假设同时出手。
		var value=0.
		var kept=0.
		for fx in c.fx:
			var op=fx[0]
			var n=fx[1]
			var part=0.
			match op:
				"a","b","pierce":part=n*.62
				"hit","multi","rain":part=n*{"hit":2,"multi":3,"rain":5}[op]*.62
				"slow","wait","peel","next":part=n*.47
				"heal":part=n*.9
				"pay":part=-n
				"weak","open":part=mini(n,2)*2.7
				"draw","fresh":part=mini(n,3)*2.35
				"e","future","bell","swing":part=mini(n,2)*3.6
				"blade_draw","page_draw","cheap_draw":
					var matches=pool.get(SEARCH[op],0)
					# 只有牌组构成可见，不假设某张一定留在抽牌堆。
					part=mini(matches,n)*minf(3.,matches*7./size)
				"returnhand","recall","reel","borrow":part=2.6
				"fuel","feather","alt","coinbag","ballast","bank":part=mini(n,4)*.9
				"flash","fletch":part=4.5*n
				"thorn","lit","burn","batter","unload","skewer","change","ante":part=1.4*n
				"slam","bash","ram":part=5. if guard>=3 else 1.
				"pages","page_ink":part=n*minf(2.5,4.*pool.get("left",0)/size)
				"echo_left","echo_right":part=n*minf(3.5,pool.get("left",0))
				"market_guard","market_hit","price":part=n*(1. if pool.has("stash") else .55)
				"free","held_free":part=n*minf(1.75,5.*pool.get("free_card",0)/size)
				"full","run","bag":part=1.6*n
				"stash","sink","show_top","fare","plan","roll","swap":part=1.
				"ex":pass
				_:part=4.5 if c.kind=="power" else 1.2
			if fx[2]=="left":kept+=part
			else:value+=part*(1. if fx[2]=="" else .55)
		var score=2.4+c.rank*.8+minf(value,16.)+.6*kept+clampf(fit,-1.5,2.5)-2.25*c.cost
		if _has_any(tags,ATTACK) and attack/size<.4:score+=1.4
		if _has_any(tags,GUARD) and guard/size<.35:score+=1.4
		var share=pool.get("suit"+str(c.suit),0)/size
		if share<.25:score+=1.
		if share>.45:score-=1.
		if c.cost>=2 and pool.get("expensive",0)/size>=.25:score-=1.5
		if c.cost==0 and pool.get("free_card",0)/size>=.4:score-=1.
		return score-.24*maxf(0.,size-11.)

	func _port(d,p,o)->float:
		if o.action=="voy_card":return _grade(book.card(o.card),d.deck)
		if o.action=="voy_buy" and o.kind=="card":return _grade(book.card(o.card),d.deck)-7.
		return super._port(d,p,o)

class RecordedFight extends "res://tests/measured_fight.gd":
	var healing=0

	func _heal(n:int):
		var before=s.hp
		super._heal(n)
		# _live 只在正式开战或已提交的操作中开启，跳过只读试算。
		if _live:healing+=s.hp-before

	func record_card(w:Dictionary,slot:int,actual:bool):
		begin_action(w,"card",w.hand[slot])
		# 旧版观察器按牌册计费。reader 改按这张副本计费，保留旧组原始口径。
		if actual and _cost>0 and hand_card(slot).cost==0:
			_cost=0
			_count("zero_cost")
			_count("gratis_used")

func _fail(reason:String)->Dictionary:
	errors+=1
	printerr("FAIL ",reason)
	return {}

func _pick(v,pilot,page:Dictionary,starter:bool)->Dictionary:
	if starter:
		var allowed=[]
		for o in page.options:
			if o.action=="voy_card" or o.action=="voy_buy" and o.kind=="card":continue
			# 奇遇有直接入组的回礼。只查当前选项可展开的实物。
			if o.action=="voy_event" and v.event_offer(o.arg).any(func(item):return item.kind=="card"):continue
			allowed.append(o)
		page.options=allowed
	return pilot.pick(v.d,page)

func _move(pilot,f,w:Dictionary,left:bool)->String:
	# 倒地时旧招已取消，四人都把剩下的手牌交给轮末结算。
	if w.get("life_bar",{}).get("down",false):return "."
	if not left:return pilot.move(f,w)
	pilot._inspect(w)
	var target=pilot._target(w)
	if target!=w.target:return Pilot.TARGETS[target]
	for i in w.hand.size():
		if f.can_use(i):return Pilot.HAND[i]
	return "."

func _fight(v,pilot,page:Dictionary,left:bool)->Dictionary:
	var d=v.d
	var f=RecordedFight.new()
	f.start(d,page.enemy,page.elite,page.battle_seed)
	pilot.embark(d)
	var boss=v.book.is_boss(page.enemy)
	var battle={"station":d.floor+1,"id":page.enemy,"name":v.book.enemy(page.enemy).name,
		"kind":"boss" if boss else ("elite" if page.elite else "fight"),"before":d.hp,"max_hp":d.max_hp,
		"deck":d.deck.duplicate(),"relics":d.relics.duplicate(),"actions":"","hands":[],"played":[]}
	var w=f.view()
	if w.has("life_bar"):
		battle.shifts=[]
		battle.checked=0
		battle.stops=0
	for step in 420:
		if not w.outcome.is_empty():
			var won=w.outcome=="win"
			if won and battle.has("shifts") and battle.shifts.size()!=w.life_bar.count-1:
				return _fail("胜利前未完成换幕 "+battle.name)
			if not v.finish_battle(w):return _fail("结算失败")
			if won and boss and d.hp!=d.max_hp:return _fail("守门战后没有回满")
			battle.merge({"won":won,"after":w.hp,"settled":d.hp,"remaining":w.foe_hp,
				"loss":battle.before+f.healing-w.hp,"healing":f.healing,"rounds":w.turn,"phase":w.phase,
				"plays":w.plays,"mixed":w.total_3colors,"sets":w.combo_count,"totals":f.totals,"cards":f.cards})
			if battle.played.size()!=w.plays or battle.loss<0:return _fail("出牌或生命计数不符")
			return battle
		if battle.hands.size()<w.turn:battle.hands.append(w.hand)
		var prior=w
		var down=w.get("life_bar",{}).get("down",false)
		if down:
			if w.hits!=0 or w.per_hit!=0 or w.incoming!=0 or w.life_bar.health!=0:return _fail("倒地仍在出招 "+battle.name)
			battle.stops+=1
		var key=_move(pilot,f,w,left)
		var preview={}
		if key in Pilot.HAND:
			var slot=Pilot.HAND.find(key)
			if slot>=w.hand.size():return _fail("手牌位置已变 "+battle.name+" "+battle.actions+" "+key)
			if reader!=null and w.has("life_bar"):
				var face=f.hand_card(slot)
				var mixed=w.stamps.size()==2 and w.stamps[0]!=w.stamps[1] and face.suit not in w.stamps
				preview=pilot._public_preview(f,w,face,slot,mixed)
			battle.played.append(w.hand[slot])
			f.record_card(w,slot,reader!=null)
		else:f.begin_action(w,"end" if key=="." else "aim")
		if not pilot.apply(f,w,key):return _fail("无法执行 "+battle.name+" "+battle.actions+" "+key)
		f.finish_action()
		battle.actions+=key
		w=f.view()
		if not w.has("life_bar"):continue
		if w.foe_hp<w.life_bar.reserve:return _fail("越过当幕生命 "+battle.name)
		if not preview.is_empty():
			battle.checked+=1
			var at=prior.target
			var actual=prior.foe_hp-w.foe_hp if at==0 else prior.targets[at].hp-w.targets[at].hp
			if preview.loss!=actual:return _fail("试瞄扣血不符 "+battle.name+" "+battle.actions)
			if at==0 and prior.life_bar.reserve>0 and preview.damage!=preview.armor+actual:
				return _fail("试瞄伤害超过当前一管 "+battle.name+" "+battle.actions)
			if preview.knockdown!=(w.life_bar.down and not down) or (prior.target==0 and preview.loss>prior.life_bar.health):
				return _fail("倒地预览不符 "+battle.name+" "+battle.actions)
		if down and key==".":
			if w.last_attack.get("hits",0)!=0 or w.last_attack.get("loss",0)!=0 or w.phase!=prior.phase+1:
				return _fail("锁血后余招未取消 "+battle.name)
		elif down and (not w.life_bar.down or w.foe_hp!=prior.foe_hp or w.phase!=prior.phase):
			return _fail("准备下一轮时误伤后续血条 "+battle.name)
		if w.phase!=prior.phase:
			if key!="." or w.turn!=prior.turn+1 or w.life_bar.cap!=prior.life_bar.reserve:
				return _fail("换幕时机或新血量不符 "+battle.name)
			battle.shifts.append({"turn":w.turn,"hp":w.hp,"cap":w.life_bar.cap,"start":w.life_bar.health,
				"down":down,"ink":w.last_attack.get("ink",0),"reflected":w.last_attack.get("reflected",0)})
	return _fail("超出战斗操作上限")

func _sail(hero:int,serial:int,mode:String,first_only:bool=false)->Dictionary:
	var pilot=Draft.new(hero,"","plan") if mode=="draft" else Pilot.new(hero,"","plan")
	# reader 只更换战斗读牌方式，补给与战后选牌仍由同一个领航员负责。
	var player=reader.new(hero,"","plan") if reader!=null else pilot
	var v=Voyage.new()
	v.start(hero,1,serial)
	var d=v.d
	var row={"hero":hero,"seed":serial,"mode":mode,"chapters":[],"route":[],"start":d.deck.duplicate()}
	if mode=="draft":row.offers=[]
	var chapter={}
	for step in 300:
		var p=v.info()
		if first_only and (d.chapter>1 or d.stage=="ending"):
			row["first_clear"]=d.chapter>1
			row["deck"]=d.deck.duplicate()
			row["relics"]=d.relics.duplicate()
			return row
		if d.stage=="ending":
			row.merge({"won":p.won,"deck":d.deck,"relics":d.relics,"rounds":d.turns,"plays":d.plays,
				"talent":d.talent,"awakening":d.awakening,"upgrades":d.upgrades,"erasures":d.erasures})
			if p.won and (d.chapter!=3 or row.route.size()!=30 or d.letters.size()!=3):return _fail("结案缺站")
			return row
		if d.stage=="region":
			chapter={"chapter":d.chapter,"sea":p.options[0].arg,"before":d.hp,"battles":[],"ports":[],
				"loss":0,"healing":0,"shore_gain":0,"shore_loss":0,"recovery":0}
			row.chapters.append(chapter)
		if d.stage=="battle":
			# 主航程选路之后保存入战档。旁支仅换出牌顺序，结果不传给下一站。
			var snapshot=v.save_data() if paired else {}
			var b=_fight(v,player,p,mode=="left")
			if b.is_empty():return {}
			if paired:
				var fork=Voyage.new()
				if not fork.load_data(snapshot) or fork.d!=snapshot:return _fail("旁支读档不一致")
				var side=_fight(fork,Pilot.new(hero,"","plan"),fork.info(),true)
				if side.is_empty():return {}
				if b.hands.front()!=side.hands.front():return _fail("旁支开手不同")
				b.left=side
			chapter.battles.append(b)
			chapter.loss+=b.loss
			chapter.healing+=b.healing
			chapter.recovery+=b.settled-b.after
		else:
			var o=_pick(v,pilot,p,mode in ["starter","reader_starter"])
			if o.is_empty():return _fail("没有可选项 "+p.title)
			var old_hp=d.hp
			var size=d.deck.size()
			var station=d.floor+1
			if mode=="draft" and p.kind in ["card","shop"]:
				var scores=[]
				for candidate in p.options:
					if candidate.enabled:scores.append([candidate.label,candidate.get("card",""),snappedf(pilot._port(d,p,candidate),.01)])
				row.offers.append({"chapter":d.chapter,"station":station,"source":p.kind,
					"deck":d.deck.duplicate(),"options":scores,"choice":o.label})
			if o.action=="voy_node":row.route.append([chapter.sea,o.arg,o.get("service",o.kind)])
			if not v.act(o.action,o.arg):return _fail("靠岸失败 "+o.label)
			if mode in ["starter","reader_starter"] and d.deck.size()>size:return _fail("误收新牌 "+o.label)
			chapter.shore_gain+=maxi(0,d.hp-old_hp)
			chapter.shore_loss+=maxi(0,old_hp-d.hp)
			chapter.ports.append([station,o.action,o.arg,o.label,o.get("card",""),d.hp-old_hp,d.gold])
		chapter.after=d.hp
		if chapter.before-chapter.loss+chapter.healing+chapter.shore_gain-chapter.shore_loss+chapter.recovery!=d.hp:
			return _fail("生命收支不符")
	return _fail("航程超出操作上限")

func _initialize():
	var path=""
	var seeds=SEEDS
	var heroes=range(4)
	var control=-1
	var refuse=false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("report="):path=arg.trim_prefix("report=")
		elif arg=="paired":paired=true
		elif arg in ["reader","reader_starter","draft"]:
			if reader!=null:_fail("三种读牌对照请分开运行")
			refuse=arg=="reader_starter"
			draft=arg=="draft"
			# 从同目录加载，允许用工程外同一份读牌脚本复跑旧版快照。
			reader=load(get_script().resource_path.get_base_dir().path_join("courier_reader.gd"))
			if reader==null or not reader.can_instantiate():_fail("找不到读牌脚本")
		elif arg.begins_with("seed=") and arg.trim_prefix("seed=") in ["10082","126","2029"]:seeds=[int(arg.trim_prefix("seed="))]
		elif arg.begins_with("hero=") and arg.trim_prefix("hero=") in ["0","1","2","3"]:heroes=[int(arg.trim_prefix("hero="))]
		elif arg.begins_with("controls=") and arg.trim_prefix("controls=") in ["10082","126","2029"]:control=int(arg.trim_prefix("controls="))
		else:_fail("不支持的参数 "+arg)
	var rows=[]
	if paired and reader!=null:_fail("paired 与读牌测试请分开运行")
	if control>0 and (paired or reader!=null or control not in seeds):_fail("controls 只用于本次规划中的一个起点")
	var expected=0
	for serial in seeds:
		var modes=["reader"] if reader!=null else (["plan"] if paired or (control>0 and control!=serial) else MODES)
		if draft:modes=["draft"]
		elif refuse:modes=["reader_starter"]
		expected+=modes.size()*heroes.size()
		for hero in heroes:
			var reference=[]
			for mode in modes:
				if errors:break
				var row=_sail(hero,serial,mode)
				if row.is_empty():break
				if mode in ["plan","reader","draft"]:reference=row.route
				var same=0
				while same<mini(reference.size(),row.route.size()) and row.route[same]==reference[same]:same+=1
				row.same_prefix=same
				rows.append(row)
				var b=row.chapters.back().battles.back()
				print(serial," ",hero," ",mode," ",row.route.size(),"站 同路",same," ",row.rounds,"轮 ",row.plays,"张 ",b.name," ",b.before,"→",b.after,"→",b.settled)
	if rows.size()!=expected:_fail("样本不全")
	if errors==0 and path!="":
		var file=FileAccess.open(path,FileAccess.WRITE)
		if file:file.store_string(JSON.stringify(rows))
		else:_fail("写入失败 "+path)
	print("平潮固定航程 ",rows.size()," 份，",errors," 处错误")
	quit(int(errors!=0))
