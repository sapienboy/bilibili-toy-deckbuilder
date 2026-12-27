extends "res://tests/interaction_review.gd"
## Actual map generation in each sea, followed by explicitly laid-out older
## charts and a stress fixture with three berths in all nine columns.
## Desk isolates the profile. Input goes through Main's ordinary handlers.
const Atlas=preload("res://scripts/atlas.gd")
const Mist=preload("res://scripts/mist_chart.gd")
var minimum=100
var nodes=0
var columns=0
var crowded=[]

func reset(sea:int,total:int):
	p.release_pointer()
	p._modal_stack.clear()
	p._battle_result.clear()
	p._transition=-1
	p._until=0
	p.modal=""
	p.overlay_index=-1
	p._motion=false
	p.screen="run"
	p.crew=sea%4
	var chapter=1+floori(sea*.5)
	var seed_id=6438+sea
	while Mist.sea(seed_id,chapter)!=sea and seed_id<6570:seed_id+=1
	if total<10:p.v._start_chart(p.crew,1,seed_id,true)
	else:p.v.start(p.crew,1,seed_id)
	var d=p.v.d
	d.map_id=sea
	d.chapter=chapter
	d.stations=total
	d.floor=0
	d.path=[]
	d.rows=[]
	d.ticket=0
	d.history=[]
	for i in chapter:d.history.append(Mist.sea(seed_id,i+1))
	if total==10:
		p.v._region_page()
		var routes=p.v.info().options
		check(routes.size()==1 and routes[0].map_id==sea and not routes[0].has("risk") and not routes[0].has("enemy"),"assigned sea or hidden foe")
	else:check(d.get("old_course",false) and d.rules==6,"legacy chart did not retain its route rules")
	move(Vector2(7,7))

func visit(row:int,slip:bool=false):
	var d=p.v.d
	d.floor=row
	d.path=[]
	for i in row:d.path.append(d.rows[i].size()-1)
	p.v._map_page()
	if slip:
		d.page.shore_line="他把碗沿的绳重新打了个结。"
		d.page.shore_effect="获得12邮贝"
	spot="%d stops / sea %d / row %d"%[d.stations,d.map_id,row]

func chart_fixture(total:int):
	# Include the single berth of older charts. Simulate only chart
	# construction, not legality, decoration, preview or embarkation.
	reset(0,total)
	var d=p.v.d
	d.dock_at=-1
	d.crossing_at=-1
	for i in total-1:
		var count=3 if total==10 else [1,2,3][i%3]
		var row=[]
		for j in count:
			var kind=["fight","shop","camp"][j]
			if i%2==1:kind=["event","elite","chest"][j]
			var who=0 if kind!="elite" else p.book.elite_pool(0)[0]
			row.append(p.v._port(kind,i,j,who))
		d.rows.append(row)
	d.rows.append([p.v._port("boss",total-1,0,p.v.region(0).boss)])
	for i in total-1:
		var row=d.rows[i]
		for j in row.size():row[j].next=p.v._next_ports(row.size(),j,d.rows[i+1].size())

func geometry():
	var d=p.v.d
	var info=p.v.info()
	var future=0
	var present=0
	var numbers=[]
	var limit=660. if info.has("shore_line") else 716.
	var expected=0
	var spoken="".join(p.words)
	check(p.textures.get("waymarks")!=null and p.textures.get("seaemblems")!=null,"missing port illustrations")
	for i in info.rows.size():
		for j in info.rows[i].size():
			var raw=d.rows[i][j]
			var visible=Mist.visible(raw)
			var slot=Mist.index(visible)
			if not d.get("old_course",false):check(info.rows[i][j]==visible,"unmasked route node")
			if raw.kind=="boss":
				check(slot>=8 and slot<26 and Mist.PORTS[slot-8]==raw.enemy,"wrong keeper emblem")
			else:check(slot in range(8),"unknown berth emblem")
			if raw.has("enemy"):
				var foe=p.book.enemy(raw.enemy)
				check(not foe.name in spoken and not foe.trait in spoken,"encounter revealed before landing")
	for i in range(d.floor+1,d.rows.size()):expected+=d.rows[i].size()
	for hit in p.hits:
		if hit[1] not in ["choose","port"]:continue
		var rect=hit[0]
		if rect.position.y>=716:continue
		nodes+=1
		check(rect.position.y>=166 and rect.end.y<limit,"route overlaps title, event or footer")
		# The hit square must enclose the painted disc and its 14-unit
		# surround, including the number badge on an active berth.
		var column=floori(hit[2]/10.) if hit[1]=="port" else d.floor
		var radius=64. if column==d.rows.size()-1 else 38.
		check(rect.size.x>=2*(radius+14.) and rect.size.y>=2*(radius+14.),"berth target too small")
		if hit[1]=="port":
			future+=1
			var row=floori(hit[2]/10.)
			check(row>d.floor and row<d.rows.size() and hit[2]%10<d.rows[row].size(),"wrong preview id")
		else:
			present+=1
			check(info.options[hit[2]].enabled,"disabled item received a departure")
			var digit=info.options[hit[2]].arg+1
			var badge=p.texts.filter(func(t):return t[0]==str(digit) and rect.encloses(t[1]))
			check(badge.size()==1,"missing or mismatched chart number "+str(digit))
			numbers.append(digit)
		for at in [rect.position+Vector2(2,2),rect.end-Vector2(2,2)]:
			var target=p.at(at*p.zoom+p.offset)
			check(target and target[1]==hit[1] and target[2]==hit[2],"neighbour stole a corner")
	check(future==expected and present==info.options.size(),"missing berths or previews")
	for i in info.options.size():
		var picks=p.hits.filter(func(hit):return hit[1]=="choose" and hit[2]==i)
		check(picks.size()==2,"matching pin and footer action")
	for text in p.texts:
		var r=text[1]
		if r.position.y<166. or r.end.y>limit or r.size!=Vector2(26,30) or not text[0].is_valid_int():continue
		minimum=mini(minimum,text[2])
		check(int(text[0]) in numbers,"number on an unreachable stop")
		if text[2]<20:crowded.append(text[0])
	columns+=d.rows.size()

func generated(sea:int):
	reset(sea,10)
	var d=p.v.d
	d.rows=p.v._chart()
	check(d.rows.size()==10 and d.rows[-1].size()==1 and d.rows[-1][0].kind=="boss","ten-station route with a single keeper")
	var company=-1
	for i in 9:
		check(d.rows[i].size() in [2,3],"unavailable width in current chart")
		if d.rows[i].any(func(port):return port.get("company",false)):company=i
	check(company>=0,"missing two-opponent patrol")
	visit(0)
	await frame("chapter_"+str(d.chapter) if sea%2==0 else "")
	geometry()
	if company>=0:
		d.ticket=1
		visit(company,true)
		await frame("company" if sea==0 else "")
		geometry()
		check("不选牌" not in "".join(p.words),"regular patrol advertised escort payout")
	visit(d.crossing_at)
	await frame("crossing" if sea==0 else "")
	geometry()
	check(d.rows[d.crossing_at].all(func(o):return o.has("formation") and o.crossing),"not a real crossing")
	check(p.v.info().options.all(func(o):return o.desc=="" and not o.has("formation") and not o.has("crossing") and not o.has("bounty")),"crossing spoilers in visible options")
	check(not "不选牌" in "".join(p.words) and not "闯关" in "".join(p.words),"premature escort payout")
	visit(9)
	await frame("keeper" if sea==4 else "")
	geometry()
	key(KEY_1)
	await frame()
	check(p.modal=="port" and p.overlay_index==0 and p.port_tip.kind=="boss","keyboard preview of the keeper")
	key(KEY_ESCAPE)
	await frame()
	check(p.modal=="" and d.stage=="map","cancel keeper preview")

func controls_review():
	chart_fixture(10)
	visit(0,true)
	await frame("all_forks")
	geometry()
	var d=p.v.d
	var before=p.v.save_data()
	click("port",90)
	await frame()
	check(p.modal=="port" and p.overlay_index==-1 and p.port_tip.kind=="boss","future mouse preview")
	key(KEY_ENTER)
	await frame()
	check(p.v.d==before and p.modal=="port","Enter boarded a future stop")
	key(KEY_ESCAPE)
	await frame()
	visit(4,true)
	await frame("gap")
	geometry()
	before=p.v.save_data()
	check(d.page.options.size()==2 and d.page.options[0].arg==1,"fixture leaves top position inaccessible")
	key(KEY_1)
	await frame()
	check(p.modal=="" and d==before,"the top number must not become the first enabled option")
	key(KEY_2)
	await frame("preview")
	check(p.modal=="port" and p.overlay_index==1 and is_same(p.port_tip,d.rows[4][1]),"wrong middle preview")
	key(KEY_3)
	await frame()
	check(p.modal=="port" and p.overlay_index==2 and p._modal_stack.size()==1 and d==before,"preview change must not stack or leave")
	key(KEY_ENTER)
	await frame()
	check(p.modal=="" and d.path.back()==2 and d.stage=="choice" and d.page.kind=="camp","Enter did not select the bottom berth")
	for total in [6,8]:
		chart_fixture(total)
		visit(0,true)
		await frame("legacy_"+str(total))
		geometry()
		visit(2)
		await frame()
		geometry()
		var pin=pos("choose",0)
		check(pin.y<p.offset.y+716*p.zoom,"expected chart pin before footer")
		move(pin)
		await frame()
		click("choose",0)
		await frame()
		check(p.v.d.path.size()==3 and p.v.d.path.back()==1 and p.v.d.page.kind=="shop","mouse left via wrong old-chart berth")

func _cases():
	for size in [Vector2i(1920,1080),Vector2i(2560,1440)]:
		prefix=str(size.y)
		vp.size=size
		p.size=size
		await process_frame
		for sea in 6:await generated(sea)
		await controls_review()
	check(minimum<100 and crowded.is_empty(),"missing or tiny stop labels "+str(crowded.slice(0,8)))
	print("Charts ",columns," columns, ",nodes," active and preview targets, minimum berth label ",minimum)
