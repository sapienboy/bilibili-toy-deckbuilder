extends RefCounted
## A bookmark contains a particular voyage, not the player's collection.
## Decoding always uses disposable objects. Rejecting a slot is side-effect free.
const Desk=preload("res://scripts/save_desk.gd")
const FILES=["user://voyage.json","user://quick.json","user://manual1.json","user://manual2.json","user://manual3.json"]
const PAGES=["save","load","overwrite","restore_slot"]
var entries=[]
var chosen=-1
var desk=Desk.new()

static func snapshot(p)->Dictionary:
	var d=p.v.d
	if p.screen!="run" or d.is_empty() or d.stage=="ending":return {}
	var result={"version":p.VERSION,"voyage":p.v.save_data(),"hero":d.hero,
		"chapter":d.chapter,"floor":d.floor,"map":d.map_id,"duration":p.sailing_seconds,
		"stations":d.stations,"created":Time.get_datetime_string_from_system(false,true)}
	if d.stage=="battle":result.fight=p.fight.save_data()
	return result

static func decode(p,raw)->Dictionary:
	if not (raw is Dictionary) or not p._valid_save(raw):return {}
	var seconds=raw.get("duration",0)
	if not (seconds is int or seconds is float) or not is_finite(float(seconds)) or seconds<0:return {}
	var v=p.make_voyage()
	if not v.load_data(raw.voyage) or v.d.stage=="ending":return {}
	var d=v.d
	if not d.get("old_course",false) and not preload("res://scripts/sea_trials.gd").allowed(p._record,d.hero,d.difficulty):return {}
	if d.hero!=raw.hero or d.chapter!=raw.get("chapter") or d.floor!=raw.get("floor"):return {}
	if d.map_id!=raw.get("map",d.map_id):return {}
	var f=p.make_fight()
	if d.stage=="battle":
		if not raw.has("fight"):return {}
		var battle=raw.fight
		if battle.get("difficulty")!=raw.voyage.difficulty:return {}
		if raw.voyage.version==2:
			# Migrate the rank of an in-flight encounter with its chart.
			battle=battle.duplicate(true)
			battle.difficulty=d.difficulty
			battle.old_course=true
		if battle.get("old_course",false)!=d.get("old_course",false):return {}
		if not f.load_data(battle):return {}
		if f.s.outcome!="" or f.s.hero!=d.hero or f.s.enemy!=d.page.enemy or f.s.chapter!=d.chapter:return {}
		if f.s.get("rules",6)!=d.get("rules",6):return {}
		if f.s.difficulty!=d.difficulty or f.s.max_hp!=d.max_hp or f.s.relics!=d.relics:return {}
		if d.chapter==4 and f.s.get("street")!=d.path[0]:return {}
	elif raw.has("fight"):return {}
	return {"voyage":v,"fight":f,"seconds":float(seconds)}

static func _entry(p,raw:Dictionary,world:Dictionary,prior:bool)->Dictionary:
	var v=world.voyage
	var d=v.d
	var battle=d.stage=="battle"
	var clock=int(world.seconds)
	var date=raw.get("created","")
	var stamp="先前存档"
	if date is String and date.length()>=16:
		stamp=date.substr(5,2)+"月"+date.substr(8,2)+"日 "+date.substr(11,5)
	var title=str(d.page.get("title","航行中"))
	var region=v.region(d.map_id).name if d.map_id>=0 else ""
	if d.stage=="region":
		title="准备启航"
		region=""
		var routes=d.page.get("options",[])
		if routes.size()==1 and routes[0].get("map_id",-1) in range(6):
			region=v.region(routes[0].map_id).name
	elif d.stage=="map":title="航海图"
	elif d.page.get("kind")=="story" and d.page.has("enemy"):title="准备应战"
	elif battle:title=p.book.enemy(world.fight.s.enemy).name
	return {"empty":false,"broken":false,"previous":prior,"hero":d.hero,"chapter":d.chapter,
		"station":mini(d.floor+1,d.stations),"region":region,
		"clock":"%02d:%02d"%[floori(clock/60.),clock%60],"level":p.LEVELS[0] if d.get("old_course",false) else p.LEVELS[d.difficulty],"seed":d.seed_value,
		"hp":world.fight.s.hp if battle else d.hp,"max_hp":d.max_hp,"turn":world.fight.s.turn if battle else 0,
		"stamp":stamp,"title":title}

func read(p,index:int)->Dictionary:
	var file=FILES[index]
	var bad=false
	for suffix in ["",".bak"]:
		var raw=p._read(file+suffix)
		if raw.is_empty():continue
		var world=decode(p,raw)
		if world.is_empty():
			bad=true
			continue
		if suffix!="":p._preserve_backup[file]=true
		return {"snapshot":raw,"entry":_entry(p,raw,world,suffix!=""),"world":world}
	if bad:p._preserve_backup[file]=true
	return {"snapshot":{},"entry":{"empty":true,"broken":bad},"world":{}}

func refresh(p):
	entries.clear()
	for i in FILES.size():entries.append(read(p,i).entry)

func open(p,mode:String):
	if mode=="save" and not can_save(p):return
	refresh(p)
	chosen=-1
	if p.modal in ["save","load"]:
		p.modal=mode
	else:p._modal(mode)

static func can_save(p)->bool:
	return p.screen=="run" and not p.v.d.is_empty() and p.v.d.stage!="ending" and p._battle_result.is_empty()

func store(p,index:int)->bool:
	if index not in range(1,FILES.size()) or not can_save(p):return false
	# F5 may be the first interaction with this slot after a cold start.
	# Inspect the live file again before rotating it over the good backup.
	read(p,index)
	var snap=snapshot(p)
	var result=p._write(FILES[index],snap)
	if result is bool and not result:
		p.note("存档失败，原进度已保留")
		return false
	p.note("已保存 · "+Desk.NAMES[index])
	return true

func pick(p,index:int):
	if index not in range(FILES.size()) or entries.size()!=FILES.size():return
	var item=entries[index]
	if p.modal=="save":
		if index==0 or not can_save(p):return
		if item.empty and not item.broken:
			if store(p,index):refresh(p)
			return
		chosen=index
		p._modal("overwrite")
	elif p.modal=="load" and not item.empty:
		chosen=index
		p._modal("restore_slot")

func quick_load(p):
	refresh(p)
	if entries[1].empty:
		p._modal("load")
		p.note("快速档暂不可用，请选择其他存档")
		return
	chosen=1
	p._modal("restore_slot")

func confirm(p):
	if chosen not in range(FILES.size()):return
	if p.modal=="overwrite":
		if store(p,chosen):
			refresh(p)
			p.close_overlay()
		return
	if p.modal!="restore_slot":return
	var saved=read(p,chosen)
	if saved.world.is_empty():
		refresh(p)
		p.close_overlay()
		p.note("未能读取，当前航程已保留")
		return
	if p._resume_world(saved.world):
		p.save_run()
		p.note("已读档 · "+Desk.NAMES[chosen]+("（备份）" if saved.entry.previous else ""))

func paint(p):
	desk.paint(p,p.modal,entries,chosen)
