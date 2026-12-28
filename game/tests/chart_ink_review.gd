extends "res://tests/interaction_review.gd"

func right(point,down):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_RIGHT
	e.position=point
	e.pressed=down
	vp.push_input(e,true)

func _cases():
	for size in [Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(844,390)]:
		vp.size=size
		p.size=size
		prefix=str(size.y)
		p.screen="run"
		p.modal=""
		p.crew=0
		p.difficulty=1
		p.v.start(0,1,1)
		p._until=0.
		await frame("region")
		var before=p.v.save_data()
		click("chart")
		await frame("before")
		check(p.modal=="chart" and p.v.d==before,"region preview changed the run")
		var plan=p.itinerary.preview.rows
		key(KEY_G)
		await frame()
		click("choose",0)
		await frame()
		click("choose",0)
		await frame("map")
		check(p.v.info().rows==plan,"preview rerolled the route")
		var row=p.v.d.rows
		var track=[]
		for i in 6:
			var loc=p.panels.atlas._pt(i,0,row[i].size(),row.size(),false)
			track.append(loc*p.zoom+p.offset)
		var raw=p.v.save_data()
		right(track[0],true)
		for i in range(1,6):
			for j in 12:move(track[i-1].lerp(track[i],(j+1.)/12.))
		right(track.back(),false)
		await frame("marked")
		check(p.v.d.get("route_ink",[]).size()==1 and p.v.d.floor==0 and p.v.d.path.is_empty(),"right drag triggered a choice")
		var restored=p.make_voyage()
		check(restored.load_data(JSON.parse_string(JSON.stringify(p.v.d))) and restored.d==p.v.d,"ink roundtrip")
		click("undo_ink")
		await frame()
		check(p.v.d==raw,"undo changed run")
		click("pen",-1,true)
		await frame()
		button(track[0],true,true)
		move(track[1],true)
		button(track[2],false,true)
		await frame("touch")
		check(p.v.d.get("route_ink",[]).size()==1 and p.v.d.stage=="map","touch triggered route")
		click("pen",-1,true)
		await frame()
		var choices=p.v.info().options
		for i in choices.size():
			if choices[i].kind=="fight":
				click("choose",i)
				break
		await frame()
		if p.v.d.stage!="battle":
			check(false,"seed must have fight at first stop")
			continue
		p.board.skip_intro(p.t)
		await frame()
		key(KEY_1)
		await frame()
		var battle=p.fight.save_data().duplicate(true)
		var state=p.v.save_data()
		var selected=p.selected
		click("chart")
		await frame("battle_map")
		check(p.modal=="chart" and pos("end").x<0 and pos("choose").x<0 and pos("port").x<0,"map blocks travel or cards")
		move(track[4])
		button(track[4],true)
		button(track[4],false)
		key(KEY_E)
		key(KEY_3)
		key(KEY_TAB)
		await frame()
		key(KEY_ESCAPE)
		await frame("back")
		check(p.modal=="" and selected==p.selected and battle==p.fight.s and state==p.v.d,"battle changed under map")
		key(KEY_G)
		await frame()
		click("clear_ink")
		await frame()
		check(not p.v.d.has("route_ink") and p.fight.s==battle,"clear marks")
		key(KEY_G)
		await frame()
