extends SceneTree
## Run from the repository root. Append -- --check to compare without writing.
const Foundation=preload("res://scripts/foundation.gd")
const Tide=preload("res://scripts/tide_archive.gd")
const Relics=preload("res://scripts/reliquary.gd")
const Gifts=preload("res://scripts/keeper_gifts.gd")
const Shore=preload("res://scripts/shore_return.gd")
const Threads=preload("res://scripts/thread_cards.gd")
const FILE="res://../docs/cards.md"
const CARDS="| 编号 | 名称 | 类别 | 来源 | 品质 | 邮戳 | 能量 | 基础效果 | 升级能量 | 升级效果 |\n| --- | --- | --- | --- | --- | --- | ---: | --- | ---: | --- |"
const ITEMS="| 编号 | 信物 | 来源 | 品质 | 生效条件与效果 |\n| ---: | --- | --- | --- | --- |"
var book=preload("res://scripts/book.gd").new()
var lines=PackedStringArray()
var errors=PackedStringArray()
var cards={}
var items={}
var powers=0

func _check(ok:bool,where:String):
	if not ok:errors.append(where)

func _fold(summary:String):
	lines.append("\n<details>\n<summary>"+summary+"</summary>\n")

func _close():
	lines.append("\n</details>")

func _row(fields:Array):
	var cells=PackedStringArray()
	for value in fields:cells.append(str(value).replace("|","\\|").replace("\n","<br>"))
	lines.append("| "+" | ".join(cells)+" |")

func _card(h:int,id:String,source:String,story:bool=false):
	if not book.is_card(id,h) or not book.is_card(id+"+",h):
		errors.append("缺牌或升级版 "+id)
		return
	var c=book.card(id)
	var plus=book.card(id+"+")
	_check(not cards.has(id) and id=="%d_%02d"%[h,c.art],"卡号 "+id)
	_check(book.is_thread_card(id)==story and book.is_thread_card(id+"+")==story,"奇遇归属 "+id)
	_check(plus.hero==h and plus.art==c.art and plus.rank==c.rank and plus.suit==c.suit and plus.kind==c.kind,"升级对应 "+id)
	_check(not c.text.is_empty() and not plus.text.is_empty(),"空牌文 "+id)
	if story:_check(c.kind=="card" and c.rank==3,"奇遇牌类型 "+id)
	cards[id]=true
	powers+=int(c.kind=="power")
	_row([id,c.name,"能力" if c.kind=="power" else "行动",source,Foundation.RARITIES[c.rank],Foundation.SUITS[c.suit],c.cost,c.text,plus.cost,plus.text])

func _hero(h:int):
	var hero=book.hero(h)
	var starter=book.starter(h)
	var collection=book.collection_ids(h)
	var normal=book.reward_ids(h)
	var all_ids=book.reward_ids(h,{"seas":range(Foundation.FIRST_CLEAR_PAIRS)})
	_check(collection.size()==72 and normal.size()==60 and all_ids.size()==72 and starter.size()==10,hero.name+" 牌数")
	var ranks=[0,0,0,0,0]
	var held=0
	var back=0
	var power_count=powers
	lines.append("\n## "+hero.name+" · "+hero.title+"\n\n"+hero.passive+"\n")
	lines.append(CARDS)
	for unlocked in [false,true]:
		if unlocked:
			_fold(hero.name+"的 12 张海域首胜牌，含取得地点")
			lines.append(CARDS)
		for id in collection:
			var card=book.card(id)
			var sea=Foundation.award_sea(card.art)
			if (sea>=0)!=unlocked:continue
			_check(id in all_ids and (id in normal)==(sea<0) and (id in starter)==(card.rank==0),"牌池 "+id)
			ranks[card.rank]+=1
			held+=int(card.fx.any(func(op):return op.size()>2 and op[2]=="left"))
			back+=int(card.fx.any(func(op):return op[0]=="returnhand"))
			var source="初始牌组" if id in starter else "常驻"
			if sea>=0:
				source=Tide.ZONES[sea].name+"首胜"
				_check(id in book.reward_ids(h,{"seas":[sea]}),"海域归属 "+id)
			_card(h,id,source)
	_close()
	_check(ranks==[4,23,23,17,5],hero.name+" 品质分布")
	print(hero.name," 能力 / 留到轮末 / 下轮收回 ",[powers-power_count,held,back])

func _item(id:int,source:String):
	var item=book.relic(id)
	_check(not items.has(id) and id in range(Foundation.RELICS) and not item.text.is_empty(),"信物 "+str(id))
	_check((item.rarity=="镇海")==Gifts.valid(id) and (id>=Shore.GIFT)==Shore.is_gift(id),"信物分类 "+str(id))
	items[id]=true
	_row([id,item.name,source,item.rarity,item.text])

func _relics():
	lines.append("\n## 信物\n\n全册 154 件。普通候选 78 件，另有镇海 72 件、奇遇 4 件。镇海只用于信物。\n")
	lines.append(ITEMS)
	var users={}
	for h in Foundation.HEROES.size():
		var pool=Relics.pool(h)
		var full=Relics.pool(h,{"bosses":Gifts.KEEPERS})
		_check(pool.size()==42 and full.size()==60,"信物池 "+Foundation.HEROES[h])
		for id in pool:
			if not users.has(id):users[id]=[]
			users[id].append(Foundation.HEROES[h])
		for id in full:_check(id in pool or id in range(Foundation.COMMON_RELICS,Foundation.ORDINARY_POOL_END),"信物混池 "+str(id))
		for id in range(Foundation.COMMON_RELICS,Foundation.ORDINARY_POOL_END):
			_check(id in full and id in Relics.pool(h,{"bosses":[Relics.keeper(id)]}),"首胜归属 "+str(id))
	for id in Foundation.COMMON_RELICS:
		var owners=users.get(id,[])
		_check(owners.size()==(4 if id<36 else 1),"常驻信物 "+str(id))
		_item(id,"四人共用" if owners.size()==4 else "、".join(owners))
	_fold("18 件首胜信物，含对应守门人")
	lines.append("头一次胜过这位守门人后，从下趟航程起，四人都有机会在普通候选里见到它。\n")
	lines.append(ITEMS)
	for id in range(Foundation.COMMON_RELICS,Foundation.ORDINARY_POOL_END):
		var enemy=Relics.keeper(id)
		_item(id,book.enemy(enemy).name+"首胜")
	_close()
	_fold("72 件镇海信物，按守门人查找")
	lines.append("有赠礼的那场战斗打完，先挑牌，再从这位守门人的四件旧物里看三件，选一件随船。铺子和普通宝箱里都找不到它们。")
	for enemy in Gifts.KEEPERS:
		var owner=book.enemy(enemy).name
		var ids=Gifts.pool(enemy)
		_check(ids.size()==4,"镇海件数 "+owner)
		# Headings inside details can leak names through the Markdown outline.
		lines.append("\n**"+owner+"**\n")
		lines.append(ITEMS)
		for id in ids:
			_check(Gifts.owner(id)==enemy and Relics.keeper(id)==enemy,"镇海归属 "+str(id))
			_item(id,owner)
	_close()

func _stories():
	lines.append("\n## 奇遇牌与信物")
	_fold("四段奇遇中的 16 张行动牌和 4 件信物，含取得方式")
	lines.append("同一段奇遇，随船的人不同，带回的牌也不同。牌与信物只能选其一，都不进商店和普通奖励。拿到的牌可以在本趟牌组里查看和升级。")
	for story in Shore.THREADS:
		var page=Shore.Threads.PAGES[story*3+2]
		var sources={}
		for option in page[2]:
			if option[1] in ["thread_card","thread_relic"] and option[2]==story:sources[option[1]]=option[0]
		_check(sources.size()==2,"奇遇选项 "+page[0])
		lines.append("\n**"+page[0]+"**\n\n"+sources.get("thread_card","")+"\n")
		lines.append(CARDS)
		for h in Foundation.HEROES.size():
			var id=book.thread_card(h,story)
			_check(id=="%d_%02d"%[h,Threads.START+story],"故事编号 "+id)
			_card(h,id,Foundation.HEROES[h],true)
		lines.append("\n"+sources.get("thread_relic","")+"\n")
		lines.append(ITEMS)
		_item(Shore.GIFT+story,page[0])
	_close()

func _power_list()->String:
	var entries=PackedStringArray(["# 能力牌 · "+str(ProjectSettings.get_setting("application/config/version")),"",
		"打出能力牌后，持续效果保留到这场战斗结束，同名效果可以叠加。写着「打出时」的那一项只结算一次。点角色脚下的图标查看当前层数，或按 B 一起看成长、状态和能力。"])
	var total=0
	for h in Foundation.HEROES.size():
		var rows=PackedStringArray()
		for id in book.collection_ids(h):
			var first=book.card(id)
			if first.kind!="power":continue
			var second=book.card(id+"+")
			rows.append("| %s | %d 费　%s | %d 费　%s |"%[first.name,first.cost,first.text,second.cost,second.text])
		entries.append_array(PackedStringArray(["","## %s · %d 张"%[book.hero(h).name,rows.size()],"","| 牌名 | 原牌 | 升级后 |","| --- | --- | --- |"]))
		entries.append_array(rows)
		total+=rows.size()
	_check(total==powers,"能力牌核对表数量")
	return "\n".join(entries)+"\n"

func _initialize():
	lines.append("# 鲸落邮局 · 全卡查询\n")
	lines.append("四人各有 72 张收藏牌，合计 288 张。每人另有 4 张奇遇牌，全册共 304 张。原牌和升级版共用一个编号。\n")
	lines.append("每人的 60 张常驻牌里，有 4 种组成开局的十张牌，另 56 种从第一战起就能遇见。余下 12 张按投递员分别解锁，下趟出海才加入候选。\n")
	lines.append("每人的收藏牌有初始 4 张、普通 23 张、稀有 23 张、史诗 17 张、传说 5 张。四人共有 52 张能力牌。表中能量是出牌费用。\n")
	lines.append("首胜牌、赠礼和奇遇的取得方式都已折起。\n\n[信物](#信物) · [奇遇牌与信物](#奇遇牌与信物) · [能力牌核对表](powers.md) · [插画复核](card-continuity.md)")
	for h in Foundation.HEROES.size():_hero(h)
	_check(cards.size()==288 and powers==52,"收藏牌数或能力牌数")
	_relics()
	_stories()
	_check(cards.size()==304 and items.size()==Foundation.VISIBLE_RELICS and powers==52,"总数")
	var power_list=_power_list()
	if not errors.is_empty():
		printerr("\n".join(errors))
		quit(1)
		return
	var documents={FILE:"\n".join(lines)+"\n","res://../docs/powers.md":power_list}
	for path in documents:
		var content=documents[path]
		if "--check" in OS.get_cmdline_user_args():
			if not FileAccess.file_exists(path) or FileAccess.get_file_as_string(path).replace("\r\n","\n")!=content:
				printerr(path.get_file()+" 与现行牌表有差异，请重新生成。")
				quit(1)
				return
		else:
			var out=FileAccess.open(path,FileAccess.WRITE)
			if not out:
				printerr("无法写入 "+path.get_file())
				quit(1)
				return
			out.store_string(content)
			out.close()
	print("docs/cards.md · ",cards.size()," 张牌，",cards.size()*2," 个牌面，",items.size()," 件信物 · docs/powers.md ",powers," 张能力牌")
	quit()
