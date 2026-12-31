extends RefCounted
## Runtime data shared by the editor, the comparison page and a test game.
## No production save data enters a share file. Every editable key is obtained
## by enumerating the target version's actual cards, equipment and encounters.
const Tune=preload("res://scripts/tuning.gd")
const Book=preload("res://scripts/book.gd")
const Foes=preload("res://scripts/foes.gd")
const Seal=preload("res://scripts/day_seal.gd")
const Menagerie=preload("res://scripts/menagerie.gd")
const Gifts=preload("res://lab/gift_fields.gd")
const VERSION="0.9.0"
# Keep both 0.8 drafts readable, including the automatic local backup.
const READABLE=[VERSION,"0.8.1","0.8.0"]
# In the six moved effects below the same edited value still controls
# the same part of the card. Never guess a field from its slot alone.
const LEGACY_08={
	"card/0_03+/fx1_flash":"card/0_03+/fx1_glide",
	"card/1_09+/fx0_hit":"card/1_09+/fx0_breach",
	"card/1_20+/fx1_b":"card/1_20+/fx1_refit",
	"card/2_26+/fx0_draw":"card/2_26+/fx0_page_draw",
	"card/3_35/fx0_cheap_draw":"card/3_35/fx1_cheap_draw",
	"card/3_35/fx1_b":"card/3_35/fx0_b"
}
const FORMAT="whalefall.numeric.v2"
const DIRECTORY="user://tuning"
const DRAFT=DIRECTORY+"/draft-080-couriers.json"
const CHANNEL=["card","relic","hero","enemy"]
const LABELS=["卡牌","信物","角色","敌人"]
const HISTORY=80
const MAX_BYTES=512*1024
const DEFAULT_GAME={"hero":0,"card":"0_00","relic":-1,"enemy":0,"rank":1,"seed":6193}
var book
var index={}
var sections=[[],[],[],[]]
var base={}
var changes={}
var game=DEFAULT_GAME.duplicate()
var undo_list=[]
var redo_list=[]
var last_error=""
var save_enabled=true
var local_file=DRAFT
var found_backup=false
var autosave_error=""
var revision=0

func _catalog():
	Book._catalog={}
	book=Book.new()

func _enemy(id:int):
	var base_id=Menagerie.base(id)
	var boss=Menagerie.boss(id)
	var who=book.enemy(id)
	var group="enemy/"+str(id)
	var plain=id==Seal.ID
	var elite=id in range(30,48)
	var title="封存的对手" if plain else who.name
	var kind="封存" if plain else ("守门人" if boss else ("精英" if elite else "普通"))
	var state={"enemy":id,"base_enemy":base_id,"chapter":1,"elite":elite,"difficulty":1,
		"rules":7,"sides":[],"last_attack":{},"phase":1,"pturn":1,"floor":0,"turn":1}
	if not plain:
		state.chapter=chapter(id)
	Foes.fresh_orders(state)
	Foes.max_health(state)
	if id in range(11,17):
		for i in 2:Tune.part(id,i,0,Foes.Formation.PARTS[id-11][i][0])
	if plain:
		for phase in range(1,4):
			for j in 2:Seal.plan(phase,j+1)
	else:
		for phase in ([1,2] if boss else [1]):
			if id==101 and phase==2:Foes.Pace.sequence(state,2,1,[])
			Foes.sequence(state,phase,1)
		if id in [0,1]:
			state.patrol=true
			Foes.sequence(state,1,1)
		if id==12:Foes.Pace.sequence({"enemy":12,"rules":7,"sides":[{"hp":0},{"hp":1}],"phase":1},2,1,[])
	var desc="暂时收起名字和画像。这里只列出招式的基础数值。" if plain else who.trait
	_insert(group,3,id,title,kind,desc,-1,0)
	base[group].moves=Tune.groups[group].size()

static func zone(id:int)->int:
	for z in 6:
		if id in Menagerie.patrols(z) or id in Menagerie.elites(z) or id in Menagerie.guardians(z):return z
	return 0

static func chapter(id:int)->int:
	return 4 if id==Seal.ID else 1+floori(zone(id)/2.)

func _insert(group:String,tab:int,id,label_text:String,kind:String,desc:String,h:int,rank:int):
	index[group]={"key":group,"section":tab,"id":id,"name":label_text,"kind":kind,"text":desc,"hero":h,"rank":rank}
	base[group]=index[group].duplicate(true)
	if tab!=0 or not str(id).ends_with("+"):sections[tab].append(group)

func open(remember:bool=true,storage:String=DRAFT):
	save_enabled=remember
	local_file=storage
	Tune.begin()
	index={}
	base={}
	sections=[[],[],[],[]]
	changes={}
	game=DEFAULT_GAME.duplicate()
	undo_list.clear()
	redo_list.clear()
	last_error=""
	autosave_error=""
	found_backup=false
	_catalog()
	Gifts.collect(book)
	for h in 4:
		var hero=book.hero(h)
		_insert("hero/%d"%h,2,h,hero.name,hero.title,hero.passive,h,0)
		for slot in 76:
			for suffix in ["","+"]:
				var id="%d_%02d"%[h,slot]+suffix
				var c=book.card(id)
				var key="card/"+id
				var fields=Tune.groups[key]
				fields.erase(key+"/cost")
				fields.push_front(key+"/cost")
				var type_name="能力" if c.kind=="power" else "行动"
				_insert(key,0,id,c.name,type_name,c.text,h,c.rank)
				index[key].art=c.art
				index[key].suit=c.suit
				index[key].cost=c.cost
	for id in preload("res://scripts/reliquary.gd").catalogue():
		var item=book.relic(id)
		_insert("relic/%d"%id,1,id,item.name,item.rarity,item.text,
			floori(float(id-36)/6) if id in range(36,60) else -1,item.rank)
	for id in book.enemy_ids()+[Seal.ID]:_enemy(id)
	Tune.apply({})
	for key in index:
		assert(Tune.groups.has(key) and not Tune.groups[key].is_empty(),key)
		var info=index[key]
		var terms=[info.name,info.text,info.kind,str(info.id),info.key]
		if info.hero>=0:terms.append(book.hero(info.hero).name)
		if info.section==0:
			terms.append(Book.Foundation.SUITS[info.suit])
			terms.append(Book.Foundation.RARITIES[info.rank])
			if not key.ends_with("+"):
				var up=book.card(info.id+"+")
				terms.append_array([up.name,up.id,up.text])
		for field in Tune.groups[key]:terms.append(Tune.fields[field].label)
		info.search=" ".join(terms).to_lower()
	if remember:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(storage.get_base_dir()))
		if FileAccess.file_exists(storage) or FileAccess.file_exists(storage+".bak"):
			var value=read_file(storage)
			if value.is_empty():
				value=read_file(storage+".bak")
				found_backup=true
			if not value.is_empty():_restore(value)
			else:autosave_error="上次草稿无法读取，原文件已保留。"
	undo_list=[]
	redo_list=[]

func _refresh():
	Tune.apply(changes)
	_catalog()
	revision+=1

func face(key:String)->String:
	var item=index[key]
	match item.section:
		0:return book.card(item.id).text
		1:return book.relic(item.id).text
		2:return book.hero(item.id).passive
	return item.text

func value(key:String)->int:
	return changes.get(key,Tune.fields[key].base)

func changed(key:String)->bool:
	return Tune.dirty.has(key)

func patch_label(key:String)->String:
	var field=Tune.fields[key]
	var label=field.label
	if "…" in label:return label.replace("…",str(value(key)))
	return label

func _state():
	return {"values":changes.duplicate(),"bench":game.duplicate()}

func document()->Dictionary:
	var data=_state()
	data["format"]=FORMAT
	data["base"]=VERSION
	return data

func sorted_changes()->Array:
	var keys=changes.keys()
	keys.sort()
	return keys

func signature()->String:
	return JSON.stringify(changes,"",true).sha256_text().left(24)

func _restore(data:Dictionary):
	changes=data.values.duplicate()
	game=data.bench.duplicate()
	_refresh()

func _finish(before:Dictionary)->bool:
	if before.values==changes and before.bench==game:return false
	undo_list.append(before)
	if undo_list.size()>HISTORY:undo_list.pop_front()
	redo_list.clear()
	if before.values!=changes:_refresh()
	else:revision+=1
	_remember()
	return true

func undo(forward:bool=false)->bool:
	var past=redo_list if forward else undo_list
	var future=undo_list if forward else redo_list
	if past.is_empty():return false
	future.append(_state())
	_restore(past.pop_back())
	_remember()
	return true

func set_value(key:String,n:int)->bool:
	last_error=""
	if not Tune.fields.has(key):
		last_error="没有这项数值。"
		return false
	var field=Tune.fields[key]
	if n<field.lo or n>field.hi:
		last_error="请填 %d 至 %d 的整数。"%[field.lo,field.hi]
		return false
	var before=_state()
	if n==field.base:changes.erase(key)
	else:changes[key]=n
	return _finish(before)

func reset(group:String="")->bool:
	var before=_state()
	if group.is_empty():changes.clear()
	elif Tune.groups.has(group):
		for key in Tune.groups[group]:changes.erase(key)
	return _finish(before)

func equip(group:String)->bool:
	if group not in index:return false
	var before=_state()
	var item=index[group]
	if item.hero>=0 and item.hero!=game.hero:
		game.hero=item.hero
		game.card=""
		if game.relic!=-1 and index["relic/%d"%game.relic].hero not in [-1,game.hero]:game.relic=-1
	game[CHANNEL[item.section]]=item.id
	if item.section==3 and item.id==Seal.ID:game.rank=5
	return _finish(before)

func pick(part:String,n:int)->bool:
	var before=_state()
	var test=game.duplicate()
	test[part]=n
	if not _bench_valid(test):return false
	game=test
	return _finish(before)

func remove_pin(part:String)->bool:
	var before=_state()
	if part=="card":game.card=""
	elif part=="relic":game.relic=-1
	return _finish(before)

static func _integer(v)->bool:
	return v is int or (v is float and is_finite(v) and v==floor(v) and absf(v)<=2147483647.0)

func _bench_valid(candidate)->bool:
	if not candidate is Dictionary or candidate.size()!=DEFAULT_GAME.size():return false
	for key in DEFAULT_GAME:
		if key=="card":continue
		if not _integer(candidate.get(key)):return false
		candidate[key]=int(candidate[key])
	if candidate.hero not in range(4) or candidate.rank not in range(1,6):return false
	if not candidate.get("card") is String:return false
	if candidate.card!="" and not book.is_card(candidate.card,candidate.hero):return false
	if candidate.seed<1 or candidate.seed>999999999:return false
	if candidate.relic!=-1 and (not index.has("relic/%d"%candidate.relic) or index["relic/%d"%candidate.relic].hero not in [-1,candidate.hero]):return false
	return ("enemy/%d"%candidate.enemy) in index and (candidate.enemy!=Seal.ID or candidate.rank==5)

func _reject(msg:String)->Dictionary:
	last_error=msg
	return {}

func decode(raw:String)->Dictionary:
	last_error=""
	if raw.to_utf8_buffer().size()>MAX_BYTES:return _reject("方案超过了 512 KB。")
	var parsed=JSON.new()
	if parsed.parse(raw.trim_prefix("\ufeff"))!=OK:return _reject("文件内容有误，未导入。")
	var data=parsed.data
	if not data is Dictionary or data.get("format")!=FORMAT or data.get("base") not in READABLE:
		return _reject("请选择鲸落邮局 0.8.0、0.8.1 或 "+VERSION+" 工坊导出的方案。")
	if data.size()!=4 or not data.get("values") is Dictionary or not _bench_valid(data.get("bench")):
		return _reject("方案格式或试战安排无效。")
	var result={}
	var seen={}
	for old_key in data.values:
		var key=LEGACY_08.get(old_key,old_key) if data.base!=VERSION else old_key
		if seen.has(key):return _reject("一项数值出现两次，原方案未改动。")
		seen[key]=true
		if key not in Tune.fields:return _reject("方案内有未识别的数值，原方案未改动。")
		var f=Tune.fields[key]
		var number=data.values[old_key]
		if not _integer(number) or number<f.lo or number>f.hi:return _reject(index[f.group].name+"的数值超出范围，未导入。")
		if int(number)!=f.base:result[key]=int(number)
	data.values=result
	data.base=VERSION
	return data

func read_file(path:String)->Dictionary:
	var file=FileAccess.open(path,FileAccess.READ)
	if not file:return _reject("无法打开这份方案。")
	if file.get_length()>MAX_BYTES:return _reject("方案超过了 512 KB。")
	var raw=file.get_as_text()
	file.close()
	return decode(raw)

func load_text(raw:String)->bool:
	var data=decode(raw)
	if data.is_empty():return false
	accept(data)
	return true

func accept(data:Dictionary):
	var before=_state()
	changes=data.values.duplicate()
	game=data.bench.duplicate()
	_finish(before)

func store_file(path:String,local:bool=false)->bool:
	var encoded=JSON.stringify(document(),"\t",true)
	var temporary=path+".new"
	var file=FileAccess.open(temporary,FileAccess.WRITE)
	if not file:return false
	file.store_string(encoded)
	file.flush()
	var valid=file.get_error()==OK
	file.close()
	if not valid or FileAccess.get_file_as_string(temporary)!=encoded:return false
	var abs_path=ProjectSettings.globalize_path(path)
	var backup=abs_path+(".rejected" if found_backup and local else ".bak")
	var prior=FileAccess.file_exists(path)
	if prior and DirAccess.rename_absolute(abs_path,backup)!=OK:return false
	if DirAccess.rename_absolute(abs_path+".new",abs_path)!=OK:
		if prior:DirAccess.rename_absolute(backup,abs_path)
		return false
	if local:found_backup=false
	return true

func _remember():
	if save_enabled:
		autosave_error="" if store_file(local_file,true) else "草稿保存失败，请另存方案。"
