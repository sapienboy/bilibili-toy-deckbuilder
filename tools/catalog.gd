extends SceneTree
## Run with godot --headless --path game --script ../tools/catalog.gd
func _initialize():
	var book=load("res://scripts/book.gd").new()
	var out=FileAccess.open("res://../docs/cards.md",FileAccess.WRITE)
	if not out:
		printerr("Cannot create card reference")
		quit(1)
		return
	out.store_line("# 鲸落邮局 · 全卡查询\n")
	out.store_line("四位投递员各 72 张，共 288 张。每人有 60 张常驻牌，另有 12 张由该角色首次通过六片海域后分批解锁。原牌和升级版占用同一个卡位。\n")
	out.store_line("每人各有 4 张初始、23 张普通、23 张稀有、17 张史诗和 5 张传说。四人的能力牌合计 52 张。回函牌拖向自己时仍付原费和盖戳，另付 2 血改用回函，每轮一次。\n")
	var reply=load("res://scripts/reply.gd")
	for i in 4:
		var h=book.hero(i)
		out.store_line("## "+h.name+" · "+h.title+"\n")
		out.store_line(h.passive+"\n")
		out.store_line("| 编号 | 名称 | 类别 | 取得 | 品质 | 邮戳 | 能量 | 基础效果 | 升级能量 | 升级效果 |")
		out.store_line("| --- | --- | --- | --- | --- | --- | ---: | --- | ---: | --- |")
		for id in book.collection_ids(i):
			var c=book.card(id)
			var plus=book.card(id+"+")
			var type="能力" if c.kind=="power" else ("回函" if reply.marked(c) else "行动")
			var source="常驻"
			if c.art in range(52,64):
				source=load("res://scripts/tide_archive.gd").ZONES[floori((c.art-52)*.5)].name+"首胜"
			var text=c.text
			var upgrade=plus.text
			if reply.marked(c):
				text+="回函"+reply.label(c)+"。"
				upgrade+="回函"+reply.label(plus)+"。"
			out.store_line("| %s | %s | %s | %s | %s | %s | %d | %s | %d | %s |" % [id,c.name,type,source,["初始","普通","稀有","史诗","传说"][c.rank],["刃","潮","星"][c.suit],c.cost,text,plus.cost,upgrade])
		out.store_line("")
	out.store_line("## 可拾取信物\n")
	out.store_line("| 信物 | 生效条件与效果 |")
	out.store_line("| --- | --- |")
	for i in 78:
		var item=book.relic(i)
		out.store_line("| "+item.name+" | "+item.text+" |")
	out.close()
	quit()
