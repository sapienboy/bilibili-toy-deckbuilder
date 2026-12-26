extends "res://tests/intercept_review.gd"
## Read the same encounter in both modes. Profile writes are in memory only.
func _cases():
	for size in [Vector2i(1600,900),Vector2i(900,1600),Vector2i(390,844)]:
		prefix="wide" if size.x==1600 else ("tall" if size.x==900 else "phone")
		vp.size=size
		p.size=size
		p.screen="home"
		p.modal=""
		p._motion=true
		p.set_typeface(false)
		p._until=0
		await process_frame
		await process_frame
		await frame("home")
		p.act("options")
		await frame("settings")
		click("typeface",-1,size.y>size.x)
		await frame("print")
		check(p.print_type and p._record.print_type,"record print type")
		check(p.font.resource_path.ends_with("TideSerif.ttf"),"print font")
		click("typeface",-1,size.y>size.x)
		await frame()
		check(not p.print_type and not p._record.print_type,"restore handwriting")
		check(p.font.resource_path.ends_with("TideKai.ttf"),"written body")
		var advance=p._width("0",42)
		for digit in "123456789":check(p._width(digit,42)==advance,"numbers must not shift "+digit)
		var voyage="三封退信，各封着一道海印。赶在天亮前，找到各海的守门人开印。先拆家书。"
		var split=p.lines_for(voyage,806,25)
		check(split.size()==2 and split.back().length()>5 and "".join(split)==voyage,"avoid an orphan at the harbour")
		for sample in ["获得14点护盾，触发一次「潮汐」。","橘九寄出2张信笺，余13血。","谁来接班？\n“我来。”"]:
			var rows=p.lines_for(sample,186.,22)
			check("".join(rows)==sample.replace("\n",""),"line wrapping changed a character")
			for line in rows:
				check(not line.is_empty() and line[0] not in p.NO_LEAD and line[-1] not in p.NO_TAIL,"dangling punctuation")
				check(line[-1] not in "0123456789","split number and unit")
		p.act("back")
		await frame()
		p.act("new")
		await frame()
		p.act("crew",3)
		await frame("courier")
		check(p.screen=="crew" and p.crew==3,"character signature visible")
		await load_scene("K3.8",0)
		p.board.skip_intro(p.t)
		await frame("script")
		var save=p.fight.save_data()
		p.act("pause")
		await frame("pause")
		click("typeface",-1,size.y>size.x)
		await frame()
		p.act("back")
		await frame("printed")
		check(p.print_type and save==p.fight.s,"pause toggle does not change encounter")
		p.set_typeface(false)
		await load_scene("G3.7",4)
		check(p.fight.view().hand.size()==10,"ten cards fixture")
		await frame("ten")
		click("hand",9,size.y>size.x)
		await frame("tenth")
		check(p.selected==9,"ten cards remain selectable")
		p.set_typeface(true)
		await frame("ten_print")
		p.set_typeface(false)
