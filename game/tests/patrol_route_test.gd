extends SceneTree
## Fixed route choices only. Advance the chart cursor without rolling drops or simulating combats.
const Shore=preload("res://tests/shore_fixture.gd")
const V=preload("res://scripts/voyage.gd")
const M=preload("res://scripts/menagerie.gd")
const Formation=preload("res://scripts/formation.gd")
const Marks=preload("res://scripts/mist_chart.gd")
var checks=0
var faults=0
var regions={}
var elites={}
var tours=0
func ok(value:bool,label:String):
	checks+=1
	if value:return
	faults+=1
	if faults<15:printerr("FAIL ",label)

func course(chapter:int,serial:int,skip:bool):
	var v=Shore.setup((serial+chapter)%4,chapter,serial)
	Shore.enter(v)
	var d=v.d
	var coast=d.map_id
	var trace="%d / %d / %s"%[chapter,serial,skip]
	regions[coast]=true
	tours+=1
	ok(coast==Marks.sea(serial,chapter) and d.rows.size()==10 and d.rows.back()[0].kind=="boss",trace+" sea")
	var fights=0
	var camps=0
	var previous=-1
	var first_rng=d.rng
	for i in 10:
		d.floor=i
		v._map_page()
		var checkpoint=v.save_data().duplicate(true)
		var display=v.info()
		ok(display.kind=="map" and d.rng==first_rng,trace+" map changed stream")
		for node in display.options:
			for k in ["enemy","formation","event","bounty","patrol"]:ok(not node.has(k),trace+" leaked "+k)
			ok(node.desc=="",trace+" text")
		for node in d.rows[i]:
			if node.kind=="camp":
				ok(i>=5 and fights>=2,trace+" camp before two fights")
				camps+=1
			if node.kind=="elite":
				ok(i>=5 and fights>=2,trace+" elite without preparation")
				elites[node.enemy]=true
			if node.kind!="fight":continue
			var pool=M.INSHORE[coast] if fights<2 else M.OFFSHORE[coast]
			ok(node.enemy in pool,trace+" wrong group at "+str(i))
			ok(node.enemy!=previous,trace+" repeated enemy")
			if node.has("formation"):ok(node.formation==Formation.lineup(coast,node.enemy,false),trace+" companions")
		if d.rows[i].size()==2 and d.rows[i].all(func(n):return n.kind=="fight"):
			ok(d.rows[i][0].next!=d.rows[i][1].next,trace+" duplicate exits")
		v._map_page()
		ok(v.save_data()==checkpoint,trace+" viewing twice")
		if i==0 or i==3 or i==7:
			var restore=V.new()
			var loaded=restore.load_data(checkpoint)
			ok(loaded,trace+" save "+str(i))
			if loaded:
				restore._map_page()
				ok(restore.info()==display,trace+" restore changed choices")
		if i==9:break
		var options=display.options.filter(func(n):return not n.detour)
		var prefer=options.filter(func(n):return n.kind==("event" if skip else "fight"))
		var chosen=(prefer if not prefer.is_empty() else options).back()
		if chosen.kind=="event" and d.rows[i][chosen.arg].has("event"):
			var event=d.rows[i][chosen.arg].event
			if event not in d.seen_events:d.seen_events.append(event)
		if chosen.kind=="fight":
			fights+=1
			previous=d.rows[i][chosen.arg].enemy
		elif chosen.kind=="elite":previous=-1
		d.path.append(chosen.arg)
	ok(fights>=2 and camps==1,trace+" missing encounters")

func _initialize():
	for chapter in [1,2,3]:
		for serial in [9,10,13,22,66,10082,971,1482,1202,151,889,1912,7843,6000,1047]:
			for skip in [false,true]:course(chapter,serial,skip)
	ok(regions.size()==6 and elites.size()==18,"pool coverage "+str([regions.size(),elites.size()]))
	print("Patrol routes | ",tours," courses, ",regions.size()," regions, ",elites.size()," elites, ",checks," checks, ",faults," failures")
	quit(int(faults!=0))
