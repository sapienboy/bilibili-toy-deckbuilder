extends RefCounted
## Attack and count stay on the seal. A note opens on deliberate hover,
## tap or keyboard. The inspection lives outside combat and never advances it.
const IVORY=Color("ffe9bc")
const BRASS=Color("e4b86b")
const SLATE=Color("091624f6")
const GREEN=Color("8ce5cb")
const Post=preload("res://scripts/postmarks.gd")
const Brief=preload("res://scripts/move_brief.gd")
const Cloth=preload("res://scripts/guild_skin.gd")
const Signs=preload("res://scripts/condition_icons.gd")
static var _terms=preload("res://scripts/cards_terms.gd").new({
	"易伤":"","虚弱":"","锁牌":"","锁住":"","着火":"","湿信":"","打断":"","护盾":"","反伤":"","反击":"",
	"毒伤":"","援盾":"","力量":"","本战移除":"","刃牌":"","潮牌":"","星牌":"","同色":"","异色":"","末张":"",
	"击破":"","生命":"","钟甲":"","余戳":"","合印":"","收尾":"","少抽":"","追击":"","触鳞":"","逆鳞":""
})
var signs=Signs.new()
var pinned=""
var pin_slot=-1
var hover_key=""
var hover_at=0.
var _latest=0
var _since=0.
var _last_seed=-1
var _pin_mouse=Vector2(-10000,-10000)
var _pin_changed=false

func clear():
	_pin_changed=not pinned.is_empty()
	pinned=""
	pin_slot=-1
	hover_key=""

func toggle(key:String,slot:int):
	if key==pinned and pin_slot==slot:clear()
	else:
		pinned=key
		pin_slot=slot
		_pin_changed=true

func next_condition(p):
	var rows=Signs.collect(p.fight.view(),p.book)
	if rows.is_empty():
		toggle("postmark",-1)
		return
	var successor=0
	if pinned=="condition":
		for i in rows.size():
			if rows[i].id==pin_slot:successor=(i+1)%rows.size()
	toggle("condition",rows[successor].id)

func _strip(p,s):
	var n=s.powers.size()
	var cells=[]
	if n==0:return cells
	# Fit the whole active set under the courier. On a phone, two centred
	# rows keep a fifteenth power as easy to tap as the first one.
	var tall=p.portrait
	var rows=2 if tall and n>10 else 1
	var cols=ceili(float(n)/rows)
	var gap=13 if tall and rows>1 else (10 if tall else 6)
	var width=p.w-68 if tall else 672.0
	var size=mini(72 if tall else 50,floori((width+gap)/cols)-gap)
	var center=298.0 if s.has_squad else 399.0
	if tall:
		center=p.w*.5
		if n<=4:
			center=174.0 if p.book.is_boss(s.enemy) else (154.0 if s.has_squad else 204.0)
	var left=35.0 if tall else 30.0
	var right=p.w-35 if tall else 705.0
	var top=(702.0 if rows==2 else 720.0) if tall else roundf(553.0-size*.5)
	var color=p.ACCENTS[s.hero]
	for i in n:
		var row=floori(i/float(cols))
		var span=(size+gap)*mini(cols,n-row*cols)-gap
		var x=roundf(clampf(center-span*.5,left,right-span))
		var b=Rect2(x+(i%cols)*(size+gap),top+row*(size+8),size,size)
		var hit=b.grow(3 if tall else 2)
		var mark=s.powers[i]
		var card=p.book.card(mark.id)
		var cursor=not p._touch_mode and not _pin_changed and _pin_mouse.distance_squared_to(p.mouse)>=9
		var over=(cursor and p.hover(hit)) or (pinned=="power" and pin_slot==i)
		var pulse=1.-clampf((p.t-_since)*1.8,0.,1.) if p._motion and i==n-1 else 0.
		var a=b.grow(1 if over else 0)
		p.box(a.grow(1.5+pulse*1.5),Color("060d19e5"),BRASS if over else Color(color,.81),7,2)
		p.card_art(a.grow(-3),s.hero,card.art)
		p.draw_rect(a.grow(-2),Color(IVORY,.55 if over else .22),false,1.)
		if over:p.diamond(Vector2(a.get_center().x,a.position.y-1),4 if tall else 3,IVORY)
		if mark.stacks>1 or mark.upgraded>0:
			var radius=15.0 if tall else 10.0
			var at=b.end-Vector2.ONE*radius*.68
			p.dot(at,radius+1,BRASS)
			p.dot(at,radius,Color("37162b"))
			p.txt(Rect2(at-Vector2.ONE*radius,Vector2.ONE*radius*2),str(mark.stacks) if mark.stacks>1 else "+",radius*1.42,IVORY,1,true)
		p.hit(hit,"power",i)
		cells.append(b)
	return cells

func _peek(p)->Array:
	# A stationary mouse must not steal focus from P, I or an explicit tap.
	# Once the pointer moves, previewing another seal works as before.
	if _pin_changed:
		_pin_changed=false
		_pin_mouse=p.mouse
		hover_key=""
		return []
	if p._touch_mode or p.lifting or p.pointer_id!=-2 or _pin_mouse.distance_squared_to(p.mouse)<9:
		hover_key=""
		return []
	_pin_mouse=Vector2(-10000,-10000)
	for i in range(p.hits.size()-1,-1,-1):
		var h=p.hits[i]
		if not h[0].has_point(p.mouse):continue
		if h[1] not in ["power","aim","intent","condition","postmark"]:break
		var token=str(h[1])+str(h[2])
		if token!=hover_key:
			hover_key=token
			hover_at=p.t
		if p.t-hover_at<(.22 if h[1]=="aim" else .06):return []
		return ["intent" if h[1]=="aim" else h[1],h[2]]
	hover_key=""
	return []

func _area(p,s,cells:Array,index:int,ability:bool,rack:bool=false)->Rect2:
	var tall=p.portrait
	var choices=[]
	var has_party=s.has_squad
	if tall:
		if cells.size()<=4:
			var left=maxf(327.0,24.0+cells.back().end.x if cells else 0.0)
			choices.append(Rect2(left,703,p.w-left-22,143))
		var ceiling=cells[0].position.y if cells else 852.0
		var left=clampf(cells[index].get_center().x-266,22,p.w-558) if ability else 334.0
		# Anchor both rows to the upper edge. A note opened from the lower
		# row must never cover the first row or hide the player's next tap.
		if ability:choices.append(Rect2(left,ceiling-158,536,139))
		if has_party:choices.append(Rect2(457,99,423,136))
		if not p.book.is_boss(s.enemy):choices.append(Rect2(28,254,520,136))
		choices.append(Rect2(333,ceiling-158,543,139))
		# Parts move a little with the boss. Prefer a gap between their
		# anchors, not the place where a player needs to tap to target one.
		for y in range(222,533,26):
			choices.append(Rect2(350,y,528,129))
	else:
		if rack:
			# Under the clasp and the resource line, clear of faces even when
			# the boss reserves the top centre for breakable parts.
			choices.append(Rect2(24,157,460,120))
			# 锁牌或着火图标占住左边时，优先贴着状态栏展开，避免跳到角色脚边。
			var edge=24.
			for entry in p.hits:
				if entry[1]=="condition" and entry[0].position.x<495.:
					edge=maxf(edge,entry[0].end.x+10.)
			if edge<=246.:choices.append(Rect2(edge,155,420.,116.))
			choices.append(Rect2(24.,202.,381.,111.))
		if ability:
			var left=clampf(cells[index].get_center().x-204,24,230)
			choices.append(Rect2(left,392,422,120))
		choices.append(Rect2(485 if has_party else 565,76,470 if has_party else 498,123))
		choices.append(Rect2(24,390,426,122))
		choices.append(Rect2(495,256,457,123))
	var best=choices[0]
	var least=INF
	for r in choices:
		var covered=0.0
		for h in p.hits:
			if h[1]=="aim":continue
			covered+=r.grow(5).intersection(h[0]).get_area()
		for slot in p.board._aim.slots:
			if slot.live and slot.plate.has_area():
				covered+=r.grow(5).intersection(slot.plate).get_area()
			if slot.live and slot.role=="part":
				# Use the resting location, so the note does not jump as the
				# boss breathes or recovers from a blow.
				covered+=r.grow(6).intersection(Rect2(slot.rect.get_center()-Vector2(32,46),Vector2(64,75))).get_area()
		if covered<=0.0:return r
		if covered<least:
			best=r
			least=covered
	return best

func _bubble(p,r:Rect2,heading:String,line:String,copy:String,ink:Color,tall:bool,relic:bool=false):
	var corner=12 if tall else 9
	p.box(Rect2(r.position+Vector2(0,5),r.size),Color("060d179a"),Color.TRANSPARENT,corner)
	p.box(r,SLATE,Color(ink,.84),corner,1.6)
	if not p.portrait:
		preload("res://scripts/guild_skin.gd").cloth(p,r.grow(-3.),int(p.crew),Color(.75,.74,.78,.21))
	var dx=20 if tall else 18
	var x=r.position.x+dx
	var width=r.size.x-dx*2
	var top=r.position.y+(8 if tall else 6)
	p.line(Vector2(x,top+4),Vector2(x,top+33),ink,3.2)
	var title_width=width if line.is_empty() else width*.47
	p.txt(Rect2(x+12,top,title_width-12,37),heading,26 if tall else 23,IVORY,0,true)
	if not line.is_empty():
		p.txt(Rect2(x+width*.48,top,width*.52,37),line,26 if tall else 24,ink,2,true)
	p.line(Vector2(x,top+42),Vector2(x+width,top+42),Color(ink,.25),1.25)
	var body=Rect2(x,top+45,width,r.end.y-top-55)
	if relic:p.relic_terms.effect(p,body,copy,25 if tall else 22,Color("e4e6d9"),0,true)
	else:p.wrap(body,copy,25 if tall else 22,Color("e4e6d9"),0)

# Intent rules can gain an extra sentence after the fourth play. Measure the
# actual rule before choosing a gap instead of shrinking it into a fixed box.
func _intent_spaces(p,cells:Array)->Array:
	var tall=p.portrait
	# The ordinary phone layout has a clear strip between the enemy's feet
	# and the action rail. Only a compact group of powers occupies the left.
	if tall and cells.size()<=4:
		var left=20. if cells.is_empty() else cells.back().end.x+15.
		return [Rect2(left,707,p.w-20.-left,149)]
	var field=Rect2(18,99,p.w-36,756) if tall else Rect2(20,76,p.w-40,502)
	var gaps=[field]
	# Keep maximal strips in both directions. A gauge above and a target to
	# the right should still leave a single usable rectangle below the gauge.
	var link=p.board._aim.link_area
	var blocks=p.hits if not link.has_area() else p.hits+[[link]]
	for hit in blocks:
		var avoid=hit[0].grow(6.)
		if not field.intersects(avoid):continue
		var open=[]
		for r in gaps:
			if not r.intersects(avoid):
				open.append(r)
				continue
			var a=r.position
			var b=r.end
			for piece in [
				Rect2(a.x,a.y,avoid.position.x-a.x,r.size.y),
				Rect2(avoid.end.x,a.y,b.x-avoid.end.x,r.size.y),
				Rect2(a.x,a.y,r.size.x,avoid.position.y-a.y),
				Rect2(a.x,avoid.end.y,r.size.x,b.y-avoid.end.y)]:
				if piece.size.x<136 or piece.size.y<80:continue
				if not open.any(func(other):return other.encloses(piece)):open.append(piece)
		gaps=open
	# With a single row of cards only the strip *below* the seats is safe.
	# A card under inspection rises into the space immediately above them.
	if tall and p.fight.s.hand.size()<=3:
		gaps.append(Rect2(20,1340,p.w-40,116))
	# Some phones are much taller than the board. In an unusually crowded
	# fight the visible margin is safer than a target, a card or a power.
	var margin=floorf(p.offset.y/maxf(.001,p.zoom))
	if tall and margin>100.:
		gaps.append(Rect2(20,-margin+8,p.w-40,margin-16))
	return gaps

# 常驻显示出招面板数值，点开再说明每段次数和伤害。
static func strike_label(unit:Dictionary)->String:
	return Brief.strike(unit)

# 拆招和牌面使用同一份词表。点数独立着色，正文不拆出新的按钮。
static func ink_line(p,r:Rect2,row:String,fs:int,marks:Array,offset:int):
	var base=Color("251e28")
	var keyword=Color("a72b1b")
	var number=Color("88301f")
	var start=0
	var spot=0
	var tone=base
	for i in row.length()+1:
		var shade=base
		if i<row.length():
			while spot<marks.size() and marks[spot][1]<=offset+i:spot+=1
			if spot<marks.size() and marks[spot][0]<=offset+i:shade=keyword
			elif row[i] in "0123456789%":shade=number
		if shade!=tone or i==row.length():
			if i>start:
				var x=p._width(row.left(start),fs)
				p.txt(Rect2(r.position+Vector2(x,0),Vector2(r.size.x-x+1.,r.size.y)),row.substr(start,i-start),fs,tone,0)
			tone=shade
			start=i

func _intent_layout(p,cells:Array,heading:String,stamp:String,copy:String)->Dictionary:
	var gaps=_intent_spaces(p,cells)
	var size=30 if p.portrait else clampi(ceili(12./maxf(.001,p.zoom)),22,30)
	var anchor=Vector2(627,790) if p.portrait else Vector2(820,177)
	for fs in range(size,19,-1):
		var name_width=p._width(heading,fs+1)+20.
		var stamp_width=p._width(stamp,fs+1)+8.
		var leading=roundf(fs*1.30)
		var best={}
		var nearest=INF
		for gap in gaps:
			if gap.position.y<0 and fs>28:continue
			var longest=0.
			for line in copy.split("\n"):longest=maxf(longest,p._width(line,fs))
			var natural=maxf(398.,maxf(name_width+stamp_width+64.,longest+56.))
			var width=minf(gap.size.x,minf(864.,ceilf(natural)))
			var padding=12. if width<260 else 20.
			var inside=width-2*padding
			var split=name_width+stamp_width>inside
			if maxf(name_width,stamp_width)>inside:continue
			var rows=[] if copy=="" else p.lines_for(copy,inside-3.,fs,_terms)
			var title=(fs+6.)*(2. if split else 1.)+14.
			var height=title+(21. if rows else 2.)+leading*rows.size()
			if height>gap.size.y:continue
			var center=gap.get_center() if gap.position.y<0 else anchor
			var origin=(center-Vector2(width,height)*.5).clamp(gap.position,gap.end-Vector2(width,height))
			var note=Rect2(origin.round(),Vector2(width,height))
			var distance=note.get_center().distance_squared_to(anchor)
			if distance<nearest:
				nearest=distance
				best={"r":note,"fs":fs,"header":title,"split":split,"rows":rows,"leading":leading,"name":name_width,"padding":padding}
		if not best.is_empty():return best
	return {}

func _intent_note(p,s,cells:Array,index:int,heading:String,stamp:String,copy:String,ink:Color):
	var layout=_intent_layout(p,cells,heading,stamp,copy)
	if layout.is_empty():
		_bubble(p,_area(p,s,cells,index,false),heading,stamp,copy,ink,p.portrait)
		return
	var r=layout.r
	var h=int(s.hero)
	var rim=Color(Cloth.PALETTE[h][3])
	var cap=Rect2(r.position,Vector2(r.size.x,layout.header))
	p.box(Rect2(r.position+Vector2(0,4),r.size).grow(3),Color("100a12a9"),Color.TRANSPARENT,6)
	p.box(r.grow(2.),Color("291923"),rim,4,1.6)
	Cloth.cloth(p,cap,h,Color(.90,.87,.87,.90))
	p.shade(cap,Color("0e0b19aa"),Color("1c121ec9"))
	var x=r.position.x+layout.padding
	var width=r.size.x-2*layout.padding
	var head=layout.fs+6.
	var y=r.position.y+7.
	p.diamond(Vector2(x-8.,y+head*.5),3.8,rim)
	p.txt(Rect2(x,y,layout.name,head),heading,layout.fs+1,IVORY,0,true)
	var start=x if layout.split else x+layout.name
	p.txt(Rect2(start,cap.end.y-head-7.,x+width-start,head),stamp,layout.fs+1,ink,2,true)
	if layout.rows.is_empty():return
	y=cap.end.y
	var paper=Rect2(r.position.x,y,r.size.x,r.end.y-y)
	p.paper(paper,2)
	p.shade(paper,Color("fffbe299"),Color("faecd390"))
	p.line(Vector2(paper.position.x,y),Vector2(r.end.x,y),rim,1.6)
	y+=9.
	var marks=_terms.scan(copy)
	var offset=0
	for row in layout.rows:
		offset=maxi(offset,copy.find(row,offset))
		ink_line(p,Rect2(x,y,width,layout.leading),row,layout.fs,marks,offset)
		offset+=row.length()
		y+=layout.leading

func paint(p,s):
	if p.modal!="" or s.outcome!="" or p.board._curtain.active(p.t):return
	var battle=p.v.d.get("page",{}).get("battle_seed",p.fight.get_instance_id())
	if _last_seed!=battle:
		_last_seed=battle
		_latest=0
		clear()
	var total=0
	for mark in s.powers:total+=mark.stacks
	if total!=_latest:
		_latest=total
		_since=p.t
	var transition=not p.board._handoff.is_empty()
	if transition:s=p.board._handoff.prior
	var cells=_strip(p,s)
	var rows=Signs.collect(s,p.book)
	signs.paint(p,s,rows)
	if transition or p.lifting or p.relics.peek(p,s,cells):return
	var peek=_peek(p)
	if peek.is_empty() and not pinned.is_empty():peek=[pinned,pin_slot]
	if peek.is_empty():return
	var i=int(peek[1])
	var tall=p.portrait
	var area=Rect2()
	if peek[0]=="condition":
		for mark in rows:
			if mark.id!=i:continue
			var title=("敌方" if i>=Signs.OPEN else p.book.hero(s.hero).name)+" · "+mark.name
			_bubble(p,_area(p,s,cells,-1,false),title,mark.time,mark.text,mark.color,tall)
			return
		if pinned=="condition":clear()
		return
	if peek[0]=="postmark":
		var mark=s.get("postmark",[])
		var text=Post.explain(mark) if not mark.is_empty() else "三色齐，立即发动「%s」。两枚同色，增强下一张牌。三枚同色，加成翻倍。"%p.book.art(s.hero).name
		var title="集齐三枚邮戳" if mark.is_empty() else Post.NAME[mark[0]]
		if not mark.is_empty():text=text.get_slice(" · ",1)
		var area_post=_area(p,s,cells,-1,false)
		_bubble(p,area_post,title,"可跨轮",text,BRASS,tall)
		return
	if peek[0]=="power":
		if i not in range(s.powers.size()):return
		var mark=s.powers[i]
		area=_area(p,s,cells,i,true)
		var name=mark.name+("+" if mark.upgraded==mark.stacks else "")
		var amount="" if mark.stacks==1 else "× "+str(mark.stacks)
		_bubble(p,area,name,amount,mark.text,p.ACCENTS[s.hero],tall)
	else:
		var unit={"name":p.book.enemy(s.enemy).name,"intent":s.intent,"trait":s.mechanic,"kind":"main","alive":true,
			"hits":s.hits,"per_hit":s.per_hit}
		if s.targets:
			if i not in range(s.targets.size()) or not s.targets[i].alive:return
			unit=s.targets[i]
		elif i!=0:return
		var note=Brief.describe(p,s,unit,i)
		_intent_note(p,s,cells,i,note.name,note.stamp,note.body,note.ink)
