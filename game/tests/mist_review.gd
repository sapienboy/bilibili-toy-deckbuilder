extends "res://tests/order_motion_review.gd"
## 真正出发和海图预览从一张空白档案开始。抽查候选未揭露的身份和动作。
const Mist=preload("res://scripts/mist_chart.gd")

func run():
	out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	vp=SubViewport.new()
	vp.size=Vector2i(1920,1080)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	p=Post.new()
	vp.add_child(p)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.set_process(false)
	p.screen="run"
	p.crew=0
	p.difficulty=1
	var seed_value=137
	for extent in [Vector2i(1920,1080),Vector2i(2560,1440)]:
		vp.size=extent
		p.size=extent
		p.modal=""
		p.v.start(0,1,seed_value)
		p._until=0.
		p._transition=-1.
		await frame(2.3,"assigned")
		for item in p.lines:check(not "\\n" in item[0],"换行符直印")
		var sea=Mist.sea(seed_value,1)
		check(p.v.info().options.size()==1 and p.v.info().options[0].arg==sea,"未唯一确定海域")
		check(not p.v.act("voy_region",1-sea),"可绕开航令改海")
		check(p.hits.filter(func(hit):return hit[1]=="choose").size()==1,"出海按钮多余")
		p.act("choose",0)
		await frame(3.1)
		check(p.v.d.map_id==sea,"海图不符")
		if p.v.d.page.kind!="relic":
			printerr("开局没有行装 ",p.v.d.stage)
			quit(1)
			return
		p.act("choose",0)
		await frame(3.96,"chart")
		var s=p.v.d
		var face=p.v.info()
		var token=s.keepers[sea]
		var boss=p.book.enemy(token)
		check(face.kind=="map" and face.rows.back()[0].get("emblem")==token,"首领印与真实守门人不符")
		var raw=JSON.stringify(face)
		check(not boss.name in raw and not boss.trait in raw,"海图披露守门人")
		for row in face.rows:
			for link in row:
				for name in ["event","enemy","bounty","formation","dock"]:check(not link.has(name),"暴露 "+name)
		var start=p.v.save_data()
		p.act("port",(s.rows.size()-1)*10)
		await frame(4.31,"far")
		check(p.modal=="port" and p.v.d==start,"远眺改变海图")
		for text in p.lines:check(not boss.trait in text[0] and not boss.name in text[0],"预览泄露首领 "+text[0])
		p.close_overlay()
		check(p.v.load_data(start) and p.v.info()==face,"续读重抽")
	print("海图开航实机 ",checks," 项，",failures," 失败")
	vp.queue_free()
	await process_frame
	quit(int(failures>0))
