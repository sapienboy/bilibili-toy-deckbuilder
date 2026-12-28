extends RefCounted
## 每片海九处岔路加一位守门人。换海只换遭遇池，不重置角色的选择。
const Bestiary=preload("res://scripts/menagerie.gd")
const Formation=preload("res://scripts/formation.gd")
const Mist=preload("res://scripts/mist_chart.gd")

static func chart(v)->Array:
	var d=v.d
	d.topology=v._roll(v.LONG_SPANS.size())
	var widths=v.LONG_SPANS[d.topology]
	# 第一个岔口可去奇遇。两处必经巡逻放在前半，后段才会碰到精英和结阵。
	var early=v._mixed([1,2,3,4])
	d.dock_at=v._choose([2,3,4])
	early.erase(d.dock_at)
	var market=early.pop_back()
	d.crossing_at=v._choose(range(5,mini(9,d.dock_at+5)))
	var later=[5,6,7,8]
	later.erase(d.crossing_at)
	var rest=v._choose(later)
	later.erase(rest)
	var convoy=v._choose(later)
	var stories=v._shore_pool()
	var elite=v._mixed(v.book.elite_pool(d.map_id))
	var rows=[]
	for i in 9:
		var band=[]
		var middle=""
		if i==0:
			band=["fight","event"]
			if widths[4]==3:band.append(v._choose(["fight","shop"]))
			middle="event"
		elif i in early:
			band=["fight","fight"]
		elif i==market:
			band=["event","chest"]
			if widths[8]==3:band.append("shop")
			middle="event"
		elif i==d.dock_at:
			band=["dock","freight"]
			if widths[2]==3:band.append("shop")
			middle="freight"
		elif i==d.crossing_at:
			band=["fight","elite"]
		elif i==convoy:
			band=["company","elite"]
			if widths[7]==3:band.append("fight")
			middle="company"
		elif i==rest:
			band=["camp","shop"]
			if widths[3]==3:band.append("event")
			middle="camp"
		else:
			band=["fight","event"]
			if widths[6]==3:band.append(v._choose(["elite","shop"]))
			middle="event"
		band=v._mixed(band)
		if band.size()==3 and middle!="":
			band.erase(middle)
			band.insert(1,middle)
		var row=[]
		# 先预置不跳战时的海图。走过岔路后，仅在抵达该排时校准实际战序。
		var shallow=i==0 or i==mini(early[0],early[1])
		var leaders=v._mixed(Bestiary.INSHORE[d.map_id] if shallow else Bestiary.OFFSHORE[d.map_id])
		for col in band.size():
			var route=band[col]
			var kind=route
			var who=-1
			match route:
				"company","fight":
					kind="fight"
					who=leaders.pop_back()
				"elite":who=elite.pop_back()
				"dock","freight":
					kind="event"
					who=-1 if route=="dock" else -2
				"event":who=stories.pop_front()
			var stop=v._port(kind,i,col,who)
			if kind=="fight":stop.patrol=true
			if route=="company":
				stop.company=true
				stop.formation=Formation.lineup(d.map_id,who,false)
				stop.label="结阵"
				stop.desc=v.book.enemy(who).name+"等%d敌 · "%stop.formation.size()+stop.desc.get_slice(" · ",1)
			row.append(stop)
		rows.append(row)
	rows.append([v._port("boss",9,0,v.region(d.map_id).boss)])
	for i in 9:
		for j in rows[i].size():
			var next_size=rows[i+1].size()
			var links=v._next_ports(rows[i].size(),j,next_size)
			# 两个同类交锋点之后各接一岸。三列保留中间共用的岔道。
			if rows[i].size()==2 and next_size==2 and rows[i].all(func(n):return n.kind=="fight"):
				links=[j]
			rows[i][j].next=links
	return rows

# 战序只取决于本章已走过的普通战，不看血量、拿过的牌或构筑。
# 带巡逻标记的新航程才会调整。已打的遭遇、存档中的旧海图和奖励随机流都不动。
static func prepare(v):
	var d=v.d
	if d.chapter>3 or d.floor not in range(d.rows.size()) or d.path.size()!=d.floor:return
	var row=d.rows[d.floor]
	if not row.any(func(n):return n.get("patrol",false)):return
	var previous=-1
	var battles=0
	for i in d.path.size():
		var port=d.rows[i][d.path[i]]
		if port.kind=="fight":
			battles+=1
			previous=port.enemy
		elif port.kind=="elite":previous=-1
	var group=Bestiary.INSHORE[d.map_id] if battles<2 else Bestiary.OFFSHORE[d.map_id]
	var first=Mist.roll(d.seed_value,d.chapter,group.size(),611+d.floor)
	if previous in group:first=1-group.find(previous)
	for node in row:
		if not node.get("patrol",false):continue
		var leader=group[first]
		if leader!=node.enemy:
			node.desc=node.desc.replace(v.book.enemy(node.enemy).name,v.book.enemy(leader).name)
			node.enemy=leader
			if node.has("formation"):node.formation=Formation.lineup(d.map_id,leader,false)
		if previous not in group:first=1-first
