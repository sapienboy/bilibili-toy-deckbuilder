extends RefCounted
## 甲板柜台与装订簿。薄纸、铜件及导航沿用海图的绘制规范。
const Fight=preload("res://scripts/fight.gd")
const Stationery=preload("res://scripts/atlas.gd")
const KeeperStage=preload("res://scripts/keeper_stage.gd")
const DARK=Color("142b30")
const VERDIGRIS=Color("164944")
const BROWN=Color("583827")
const CLOUD=Color("fae6bc")
const INK=Color("352c23")
const STAMP=Color("a63a25")
const CREAM=Color("fff2cf")
const GOLD=Color("f4cb7a")
const LOAN=Color("c58842")
const RED=Color("cf4f32")
const MUTED=Color("c9dbca")
const DYES=[Color("953727"),Color("1c5a58"),Color("523c70"),Color("924013")]
const DeskSkin=preload("res://scripts/guild_skin.gd")
var kit=Stationery.new()
const Route=preload("res://scripts/passage_hud.gd")
var _rings={}
const LEAF=10

func _keepsake_page(info:Dictionary)->bool:
	return info.get("kind","")=="relic" and info.get("source","")=="boss" and info.has("enemy")

func keeper_key(p,code:int)->bool:
	var info=p.v.d.get("page",{})
	if not _keepsake_page(info):return false
	var n=info.options.size()
	var at=p.overlay_index
	var chosen=at in range(n)
	if n==0:return false
	match code:
		KEY_ESCAPE:
			if not chosen:return false
			p.act("inspect",at)
		KEY_I:
			if chosen:p.act("relic_detail",info.options[at].relic)
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
			if chosen and info.options[at].get("enabled",true):p.act("choose",at)
		KEY_DOWN,KEY_RIGHT,KEY_UP,KEY_LEFT,KEY_TAB:
			var dir=-1 if code in [KEY_UP,KEY_LEFT] else 1
			var start=at if chosen else (-1 if dir>0 else 0)
			var slot=posmod(start+dir,n)
			if slot!=at:p.act("inspect",slot)
		KEY_1,KEY_2,KEY_3:
			var slot=code-KEY_1
			if slot<n and slot!=at:p.act("inspect",slot)
		_:return false
	return true

func deck_step(p,step:int):
	var count=p.v.info().options.filter(func(opt):return opt.has("card")).size()
	var page=p.overlay_page+step
	if page>=0 and page*LEAF<count:p.act("overlay_page",page)

func deck_key(p,code:int)->bool:
	var opts=p.v.info().options
	var slot=p.overlay_index
	var first=p.overlay_page*LEAF
	var chosen=slot>=first and slot<mini(first+LEAF,opts.size()) and opts[slot].has("card")
	match code:
		KEY_LEFT,KEY_PAGEUP:deck_step(p,-1)
		KEY_RIGHT,KEY_PAGEDOWN:deck_step(p,1)
		KEY_ESCAPE:
			if chosen:p.act("inspect",slot)
			else:
				for n in opts.size():
					if opts[n].get("foot",false):p.act("choose",n); break
		KEY_I:
			if chosen:p.act("card_detail",slot)
		KEY_ENTER,KEY_KP_ENTER:
			if chosen and opts[slot].enabled:p.act("choose",slot)
		_:
			if code<KEY_0 or code>KEY_9:return false
			var index=first+posmod(code-KEY_1,LEAF)
			if index<opts.size() and opts[index].has("card"):p.act("inspect",index)
	return true

func _back(p,kind:String):
	var area=Rect2(0,0,p.w,p.h)
	var hero=int(p.v.d.hero)
	p.scene_art(area,p.v.d.map_id)
	p.shade(area,Color("120d1c7c"),Color(Route.dye(hero,0),.92))
	p.shade(Rect2(0.,74.,p.w,206.),Color("130c1cb3"),Color("100f1a00"))
	if p._motion:p.sparks(area,.35)
	if kind=="deck":
		p.draw_rect(area,Color("090e1d5c"))
		Route.rail(p,hero,761.)
	elif kind=="card":Route.rail(p,hero,644.)
	elif kind=="shop":Route.rail(p,hero,604.)
	else:Route.rail(p,hero,690.)

func _top(p,info,merchant:bool=false):
	var title=info.title.replace(" · ","·")
	var sub=info.subtitle
	if merchant:sub=p.v.region(p.v.d.map_id).name
	elif info.kind=="relic":sub=""
	kit._header(p,title,sub)
	var note=info.text
	if merchant:
		note=("本区八折    " if p.v.legacy_perk(1) else "")+"点卡面或信物查看详情，再决定是否买下。"
	return [Rect2(146.,89.,p.w-292.,76.),note]

func _firm(p,r:Rect2,label:String,action:String,arg:int=-1,enabled:bool=true,accent:Color=VERDIGRIS):
	var primary=accent in [VERDIGRIS,STAMP] or label.begins_with("收下")
	Route.button(p,r,p.v.d.hero,label,action,arg,enabled,primary,25)

func _accept(p,r:Rect2,opt:Dictionary,index:int):
	var title = "带上信物" if opt.has("relic") else "加入牌组"
	var sold=opt.get("sold",false)
	if opt.has("price"):
		var cost=opt.price
		if sold:
			title="已售出"
		elif not opt.enabled:
			title="差 %d 邮贝"%(cost-p.v.d.gold) if cost>p.v.d.gold else "没有合适的牌"
		else:
			var purchase="选牌" if opt.kind in ["upgrade","erase"] else "买下"
			title=purchase+" · %d 邮贝"%cost
	_firm(p,r,title,"choose",index,opt.enabled)

func _pendant(p,c:Vector2,r:float,id:int,relic:bool=true,bright:bool=false):
	var h=p.v.d.hero
	var edge=Route.dye(h)
	p.dot(c+Vector2(1.,5.),r+2.,Color("10091785"))
	p.dot(c,r+1.,Route.dye(h,0))
	if relic:
		if not p.relic_plates.round_plate(p,c,r*.882,id):
			var extent=r*1.25
			p.relic_art(Rect2(c-Vector2.ONE*extent*.5,Vector2.ONE*extent),id)
	else:
		var tex=p._tex("objects")
		if not tex:return
		if not _rings.has(id):
			var area=p.relic_plates.crop("objects",id,4)
			var circle=PackedVector2Array()
			var uv=PackedVector2Array()
			for i in 76:
				var d=Vector2.from_angle(TAU*i/76)
				circle.append(d)
				uv.append(area.get_center()+d*area.size*.496)
			_rings[id]=[circle,uv]
		var points=Transform2D(0,Vector2.ONE*r*.882,0,c)*_rings[id][0]
		p.draw_polygon(points,PackedColorArray([Color.WHITE]),_rings[id][1],tex)
	p.draw_arc(c,r*.888,0,TAU,88,Color(edge,.78),1.6,true)
	p.draw_arc(c,r,0,TAU,88,CREAM if bright else edge,2.4 if bright else 1.7,true)
	for signum in [-1.,1.]:
		var node=c+Vector2(signum*r,0)
		p.diamond(node,r*.064,edge)
		p.diamond(node,r*.031,Route.dye(h,1))
	if bright:p.draw_arc(c,r+4.,0,TAU,88,Color(edge,.64),2.,true)

func _copies(p,r:Rect2,id:String,ink:Color=INK):
	var basic=id.trim_suffix("+")
	var deck=p.v.d.deck
	var count=deck.count(basic)+deck.count(basic+"+")
	var text="已有同名牌 %d 张"%count if count else ""
	p.txt(r,text,23 if p.portrait else 21,ink,1,true)

func _face(p,id:String,r:Rect2,i:int,angle:float=0,dim:bool=false):
	var hovering=p.hover(r)
	var view=Rect2(r.position-Vector2(0,6 if hovering and p._motion else 0),r.size)
	kit._tilt(p,r.get_center(),angle*.4 if hovering else angle)
	p.cards.paint(p,id,view,false,dim,hovering)
	kit._reset(p)
	p.hit(r,"card_detail",i)

func _footer(p,info,secondary:Array):
	var tall=p.portrait
	var y=p.h-(122 if tall else 96)
	var center=p.w*.5
	var is_card=info.kind=="card"
	if info.kind=="relic":
		p.txt(Rect2(60,y,p.w-120,75),"点图标看详情，点下方按钮收下信物。",24,MUTED)
		return
	var scout=is_card and p.v.d.get("scouted_chapter",0)!=p.v.d.chapter
	var width=344 if tall else 342
	var n=secondary.size()+int(scout)
	var start=center-(n*width+(n-1)*39)*.5
	var step=width+39
	if scout:
		_firm(p,Rect2(start,y,width,78 if tall else 64),"换一张","scout",-1,true,Color("953a29"))
		start+=step
	for i in secondary.size():
		var opt=info.options[secondary[i]]
		_firm(p,Rect2(start+i*step,y,width,78 if tall else 64),opt.label,"choose",secondary[i],opt.enabled,Color("373b3d"))
	if is_card and not tall:
		p.txt(Rect2(42,y,355,63),"点卡面看详情和升级效果",21,CREAM)
		p.txt(Rect2(p.w-395,y,354,63),"每章可换一次牌" if scout else "本章已换过牌",21,CREAM)

func _cards(p,info,ids:Array):
	var tall=p.portrait
	if tall:
		_manifest(p,info,ids)
		return
	for j in ids.size():
		var i=ids[j]
		var opt=info.options[i]
		var cx=p.w*.5+(j-(ids.size()-1)*.5)*439.
		var r=Rect2(cx-161.,169.,322.,455.)
		p.box(r.grow(4.).grow_individual(0,0,0,5),Color("0f0c19a2"),Color.TRANSPARENT,15.)
		_face(p,opt.card,r,i)
		var line=Rect2(cx-190.,651.,380.,43.)
		_copies(p,line,opt.card,CREAM)
		_accept(p,Rect2(cx-162,700,324,67),opt,i)
	Route.rule(p,Vector2(68.,788.),Vector2(p.w-68.,788.),Color(Route.dye(p.v.d.hero),.65))

func _rank_tag(p,item:Dictionary,x:float,y:float):
	var band=Rect2(x-60,y,120,38)
	p.box(band,Color("26212a"),item.color,8,1.6)
	p.txt(band,item.rarity,22,item.color,1,true)

func _relics(p,info,ids:Array):
	if p.portrait:
		_manifest(p,info,ids)
		return
	var h=p.v.d.hero
	for j in ids.size():
		var i=ids[j]
		var opt=info.options[i]
		var x=p.w*.5+(j-(ids.size()-1)*.5)*480.
		var hit=Rect2(x-162.,174.,324.,340.)
		var hover=p.hover(hit)
		var r=Rect2(x-222.,380.,444.,301.)
		var item=p.book.relic(opt.relic)
		Route.sheet(p,r,h)
		_pendant(p,Vector2(x,294.),133. if hover else 129.,opt.relic,true,hover)
		kit._brush(p,Rect2(x-195.,465.,390.,59.),opt.label,41,Route.ACCENT[h])
		_rank_tag(p,item,x,428.)
		p.hit(hit,"relic_detail",opt.relic)
		Route.rule(p,Vector2(x-153.,532.),Vector2(x+153.,532.),Route.ACCENT[h])
		p.relic_terms.effect(p,Rect2(x-194.,542.,388.,106.),opt.desc,25,INK,1)
		_accept(p,Rect2(x-169.,709.,338.,69.),opt,i)

func _shop_name(p,opt:Dictionary)->String:
	if opt.has("card"):
		return p.book.card(opt.card).name
	if opt.has("relic"):
		return p.book.relic(opt.relic).name
	return "升级卡牌" if opt.kind=="upgrade" else "移除卡牌"

func _sold(p,c:Vector2):
	kit._tilt(p,c,-.17)
	var r=Rect2(c-Vector2(90,38),Vector2(180,76))
	p.draw_rect(r,Color("a83424ee"))
	p.draw_rect(r.grow(-4),CREAM,false,2.1)
	kit._brush(p,r.grow(-8),"已售出",42,CREAM)
	kit._reset(p)

func _stock_name(p,r:Rect2,opt:Dictionary):
	var label=_shop_name(p,opt)
	var ink=DYES[p.v.d.hero] if opt.has("card") else INK
	kit._brush(p,r,label.trim_suffix("+"),42,ink)
	if label.ends_with("+"):
		p.txt(Rect2(r.end.x-95,r.position.y,95,r.size.y),"已升级",20,VERDIGRIS,2,true)

func _shop(p,info,ids:Array):
	if p.portrait:
		_manifest(p,info,ids)
		return
	var h=p.v.d.hero
	for j in ids.size():
		var idx=ids[j]
		var opt=info.options[idx]
		var x=p.w*.5+(j-(ids.size()-1)*.5)*469.
		var sold=opt.get("sold",false)
		if opt.has("card"):
			var card_rect=Rect2(x-146.,171.,292.,413.)
			_face(p,opt.card,card_rect,idx,0.,sold)
			_copies(p,Rect2(x-185.,614.,370.,52.),opt.card,CREAM)
		else:
			var note=Rect2(x-205.,357.,410.,309.)
			Route.sheet(p,note,h)
			var c=Vector2(x,279.)
			var itemhit=Rect2(x-146,157,292,358)
			if opt.has("relic"):
				_pendant(p,c,126. if p.hover(itemhit) else 122.,opt.relic,true,p.hover(itemhit))
				_rank_tag(p,p.book.relic(opt.relic),x,410.)
				p.hit(itemhit,"relic_detail",opt.relic)
			else:
				_pendant(p,c,120.,8 if opt.kind=="upgrade" else 6,false)
			_stock_name(p,Rect2(x-182.,450.,364.,55.),opt)
			Route.rule(p,Vector2(x-146.,510.),Vector2(x+146.,510.),Route.ACCENT[h])
			var copy=Rect2(x-175.,524.,350.,105.)
			if opt.has("relic"):p.relic_terms.effect(p,copy,opt.desc,24,INK,1)
			else:p.wrap(copy,opt.desc,24,INK,1)
		if sold:_sold(p,Vector2(x,355))
		_accept(p,Rect2(x-171,681,342,72),opt,idx)
		if not sold and not opt.enabled and opt.price>p.v.d.gold:
			p.txt(Rect2(x-180,755,360,39),"售价 %d 邮贝"%opt.price,22,CREAM)
	Route.rule(p,Vector2(68.,795.),Vector2(p.w-68.,795.),Color(Route.dye(h),.65))

func _manifest(p,info,ids:Array):
	var shop=info.kind=="shop"
	var relics=info.kind=="relic"
	var leaf=Rect2(51,303,798,1126)
	kit._torn(p,leaf,130 if shop else 95,kit.LETTERHEAD[p.v.d.hero])
	kit._border(p,leaf,true)
	p.draw_rect(leaf.grow(-15),Color("9a623780"),false,1.8)
	for j in ids.size():
		var idx=ids[j]
		var opt=info.options[idx]
		var y=323+j*362
		var x=216
		var c=Vector2(x,y+174)
		var sold=opt.get("sold",false)
		if j!=0:
			p.draw_dashed_line(Vector2(84,y-4),Vector2(815,y-4),Color("7849299e"),2.1,9,true)
			p.dot(Vector2(51,y-4),12,Color("653825"))
			p.dot(Vector2(849,y-4),12,Color("653825"))
		var column=369 if opt.has("card") else 375
		var col_width=790-column
		var imagearea=Rect2(x-143,y+26,286,290)
		if opt.has("card"):
			_face(p,opt.card,Rect2(x-112,y+15,224,318),idx,[-.045,.033,-.032][j],sold)
		elif opt.has("relic"):
			_pendant(p,c,123,opt.relic,true,p.hover(imagearea))
			p.hit(imagearea,"relic_detail",opt.relic)
		else:
			_pendant(p,c,119,8 if opt.kind=="upgrade" else 6,false)
		if sold:
			_sold(p,c)
		if opt.has("relic"):
			kit._brush(p,Rect2(column,y+34,col_width,62),_shop_name(p,opt),48,INK,0)
		else:
			_stock_name(p,Rect2(column,y+16,col_width,62),opt)
		if opt.has("card"):
			_copies(p,Rect2(column-5,y+78,col_width+10,42),opt.card,VERDIGRIS)
		elif relics:
			p.line(Vector2(column,y+109),Vector2(784,y+109),Color("87512b80"),2)
		var note=opt.desc
		if shop and not opt.enabled and not sold and opt.price>p.v.d.gold:
			note+=" 售价%d邮贝。"%opt.price
		var copy=Rect2(column,y+(118 if opt.has("card") else 98),col_width,125)
		if opt.has("relic"):p.relic_terms.effect(p,copy,note,27,BROWN)
		else:p.wrap(copy,note,27,BROWN)
		_accept(p,Rect2(column-4,y+260,col_width+5,74),opt,idx)

func choice(p,info):
	if _keepsake_page(info):
		_back(p,"relic")
		KeeperStage.paint(self,p,info)
		return
	var ids=[]
	var footer=[]
	for i in info.options.size():
		if info.options[i].get("foot",false):
			footer.append(i)
		else:
			ids.append(i)
	_back(p,info.kind)
	var header=_top(p,info,info.kind=="shop")
	match info.kind:
		"card":_cards(p,info,ids)
		"relic":_relics(p,info,ids)
		"shop":_shop(p,info,ids)
	_footer(p,info,footer)
	var center=127
	if info.kind in ["relic","shop"] and p.relic_terms.peek(p,center):return
	if info.kind in ["card","shop"] and p.cards.terms.peek(p,center):return
	p.wrap(header[0],header[1],25,CREAM,1,true)

func _gallery(p,info,ids:Array,start:int,chosen:int)->int:
	var preview=-1
	for n in mini(LEAF,ids.size()-start):
		var index=ids[start+n]
		if preview<0:preview=index
		var col=n%5
		var row=floori(n/5.)
		var x=44.+col*186.
		var y=164.+row*302.
		var card=Rect2(x,y,171,240)
		var title=Rect2(x,y+244,171,40)
		var hit=Rect2(x-4,y-5,179,291)
		var active=chosen==index
		var over=p.hover(hit) and not p._touch_mode
		if over:preview=index
		if active:
			p.box(card.grow(7),Color("f3c47445"),GOLD,13,3.)
		p.cards.paint(p,info.options[index].card,card,active,false,over)
		if active or over:
			Route.frame(p,title,p.v.d.hero,active,true)
			p.txt(title,"已选定" if active else "点选",22,CREAM,1,true)
		else:
			var center=title.get_center()
			for sign_x in [-1,1]:
				p.line(center+Vector2(sign_x*21,0),center+Vector2(sign_x*52,0),Color(GOLD,.51),1.5)
			p.txt(title,str((n+1)%LEAF),22,GOLD)
		p.hit(hit,"inspect",index)
	return chosen if chosen>=0 else preview

# Compare the lines the player actually reads. A stronger hit is still one
# hit entry, even when the resolver switches from normal to piercing damage.
static func _printed(card:Dictionary)->Array:
	var lines=[]
	var clauses=card.get("clauses",[card.text])
	var tags=card.get("tags",["text"])
	for i in clauses.size():
		var label:String=clauses[i]
		lines.append({"tag":tags[i],"label":label,"pos":("。"+card.text).find("。"+label+"。")})
	lines.sort_custom(func(a,b):return a.pos<b.pos)
	return lines

# Only changes in resolution that affect the result need a timing row.
# Swapping a conditional second strike for a conditional single hit does
# not change the order in which the guaranteed hit and the bonus resolve.
static func _timing(before:Array,after:Array)->Array:
	if before.size()!=2 or after.size()!=2:return []
	var a=before[0].tag
	var b=before[1].tag
	if a!=after[1].tag:return []
	if a=="unload" and b=="draw" and after[0].tag=="haul":
		return ["先消耗舱，再抽牌","先抽牌，再消耗舱"]
	if b!=after[0].tag:return []
	if a=="a" and b=="open":return ["先攻击，再施加破绽","先施加破绽，再攻击"]
	if a=="page_ink" and b=="page_draw":return ["抽牌前按留手牌获得墨","抽牌后按留手牌获得墨"]
	if a=="b" and b=="cheap_draw":return ["先数手牌，再抽牌","先抽牌，再数手牌"]
	return []

static func _compare(first:String,second:String)->Array:
	if first==second:return []
	# Keep the same effect in place when only its trigger has changed.
	var start=first.get_slice("，",0)
	if start.ends_with("时") and first.contains("，"):
		var rest=first.trim_prefix(start+"，")
		var next=second.get_slice("，",0)
		if rest==second:return [start,"取消此条件"]
		if next.ends_with("时") and rest==second.trim_prefix(next+"，"):return [start,next]
	if first.contains("。") and first.get_slice("。",1)==second.get_slice("。",1):
		first=first.get_slice("。",0)
		second=second.get_slice("。",0)
	# A condition retained on both cards need not crowd out the changed value.
	for split in ["。","，"]:
		if not first.contains(split) or not second.contains(split):continue
		var shared=first.get_slice(split,0)+split
		if second.begins_with(shared) and not second.trim_prefix(shared).begins_with("否则"):
			first=first.trim_prefix(shared)
			second=second.trim_prefix(shared)
	# The upgrade keeps the old action and adds an exception or a fallback.
	for split in ["。","，"]:
		if second.begins_with(first+split):return ["新增",second.trim_prefix(first+split)]
	return [first,second]

static func changes(old:Dictionary,updated:Dictionary)->Array:
	var rows=[]
	if old.cost!=updated.cost:rows.append(["费用 %d"%old.cost,"费用 %d"%updated.cost])
	var before=_printed(old)
	var after=_printed(updated)
	var timing=_timing(before,after)
	if not timing.is_empty():
		rows.append(timing)
		before.reverse()
	# Compare life payment and exhaustion separately. Removing a payment
	# never means it was replaced by a new attack.
	for i in range(before.size()-1,-1,-1):
		var tag=before[i].tag
		if tag not in ["pay","ex"] or after.any(func(it):return it.tag==tag):continue
		rows.append([before[i].label,"不再失去生命" if tag=="pay" else "可再次抽到"])
		before.remove_at(i)
	for i in range(before.size()-1,-1,-1):
		var line=before[i]
		var j=after.find_custom(func(it):return it.label==line.label)
		if j<0:continue
		before.remove_at(i)
		after.remove_at(j)
	for line in after:
		if before.is_empty():
			rows.append(["新增",line.label])
			continue
		var match_at=0
		if before.size()!=after.size():
			var same=before.find_custom(func(it):return it.tag==line.tag)
			if same>=0:match_at=same
		var diff=_compare(before[match_at].label,line.label)
		if not diff.is_empty():rows.append(diff)
		before.remove_at(match_at)
	for line in before:rows.append([line.label,"取消"])
	return rows

func _diff(p,old:Dictionary,updated:Dictionary):
	var rows=changes(old,updated)
	var stride=minf(52.,122./maxi(1,rows.size()))
	var y=620.-rows.size()*stride*.5
	for row in rows:
		if row[0]=="新增":
			p.txt(Rect2(1000,y,100,stride),"新增",21,GOLD,1,true)
			p.txt(Rect2(1103,y,439,stride),row[1],22,Color("93f5d5"),1,true)
		else:
			for side in 2:
				var r=Rect2(997+294*side,y,258,stride)
				var copy=str(row[side])
				var ink=CREAM if side==0 else Color("93f5d5")
				if stride>=39 and p._width(copy,18)>r.size.x:
					p.wrap(r,copy,17,ink,1)
				else:p.txt(r,copy,22,ink,1,side==1)
			kit._chevron(p,Vector2(1274,y+stride*.5),9,GOLD)
		y+=stride

func _upgrade(p,opt,index:int):
	var changed=p.book.card(opt.upgraded)
	for n in 2:
		var left=1006+n*293
		var face=Rect2(left,210,244,342)
		var ink=Color("9ff7db") if n else CREAM
		p.txt(Rect2(left,161,244,44),"升级后" if n else "原牌",26,ink,1,true)
		p.cards.paint_edition(p,opt.upgraded if n else opt.card,face,p.hover(face))
		p.hit(face,"card_detail",index)
	kit._chevron(p,Vector2(1274,382),16,GOLD)
	_diff(p,p.book.card(opt.card),changed)

func _erase(p,opt,index:int,remaining:Array):
	var item=p.book.card(opt.card)
	var face=Rect2(1004,211,254,359)
	p.txt(Rect2(face.position.x,161,face.size.x,44),"要移除的牌",25,Color("ffb69a"),1,true)
	_face(p,opt.card,face,index)
	var bare=opt.card.trim_suffix("+")
	var copies=remaining.count(bare)+remaining.count(bare+"+")
	var suit=0
	for code in remaining:
		if p.book.card(code).suit==item.suit:suit+=1
	var slip=Rect2(1283,213,251,357)
	Route.sheet(p,slip,p.v.d.hero)
	p.txt(Rect2(1298,239,221,43),"移除以后",28,STAMP,1,true)
	for j in 3:
		var y=305+j*77
		var rows=["牌组","同名",p.SUITS[item.suit]+"牌"]
		var number=[remaining.size(),copies,suit][j]
		p.txt(Rect2(1305,y,83,62),rows[j],23,BROWN,0)
		p.txt(Rect2(1386,y,42,62),str(number+1),24,INK)
		kit._chevron(p,Vector2(1446,y+31),8,STAMP)
		p.txt(Rect2(1461,y,52,62),str(number),29,STAMP if number==0 else VERDIGRIS,1,true)
		if j<2:p.line(Vector2(1311,y+71),Vector2(1505,y+71),Color("92613e70"),1.)
	var note="同名还剩 %d 张"%copies
	if copies==0:note="这是最后一张「"+p.book.card(bare).name+"」"
	if suit==0:note="这是最后一张"+p.SUITS[item.suit]+"牌"
	p.txt(Rect2(993,586,564,72),note,26,GOLD,1,true)

func _proof(p,info,index:int,chosen:int):
	if index<0:return
	var upgrade=info.kind=="upgrade"
	var opt=info.options[index]
	var d=p.v.d
	var after=d.deck.duplicate()
	if upgrade:after[opt.arg]=opt.upgraded
	else:after.remove_at(opt.arg)
	var tray=Rect2(981,149,585,608)
	Route.frame(p,tray,d.hero)
	if upgrade:_upgrade(p,opt,index)
	else:_erase(p,opt,index,after)
	var note="先选一张牌，确认后生效" if chosen<0 else "点右侧卡面或按 I 看详情"
	p.line(Vector2(1015,680),Vector2(1532,680),Color("d19d675e"),1.4)
	p.txt(Rect2(1001,686,544,56),note,22,GOLD)
	if chosen<0 or chosen!=index:
		_firm(p,Rect2(1007,782,533,75),"确认升级" if upgrade else "确认移除","choose",-1,false)
		return
	var label=("确认升级" if upgrade else "确认移除")+"「"+p.book.card(opt.card).name+"」"
	var fee=int(d.previous.get("fee",0))
	if fee>0:label+=" · %d邮贝"%fee
	elif fee<0:label+=" · %d血"%(-fee)
	_firm(p,Rect2(1007,782,533,75),label,"choose",chosen,opt.enabled,VERDIGRIS if upgrade else STAMP)

func deckpick(p,info):
	var ids=[]
	var back=-1
	for i in info.options.size():
		if info.options[i].has("card"):ids.append(i)
		elif info.options[i].get("foot",false):back=i
	var pages=maxi(1,ceili(ids.size()/float(LEAF)))
	var page=clampi(p.overlay_page,0,pages-1)
	var start=page*LEAF
	var chosen=p.overlay_index if p.overlay_index in ids.slice(start,start+LEAF) else -1
	_back(p,"deck")
	kit._header(p,info.title,"可选 %d 张"%ids.size())
	var index=_gallery(p,info,ids,start,chosen)
	_proof(p,info,index,chosen)
	if back>=0:_firm(p,Rect2(43,784,180,70),"返回","choose",back,true,Color("443527"))
	_firm(p,Rect2(272,784,154,70),"上页","overlay_page",page-1,page>0,Color("3c3127"))
	p.txt(Rect2(437,784,129,70),"%d / %d"%[page+1,pages],25,GOLD)
	_firm(p,Rect2(577,784,154,70),"下页","overlay_page",page+1,page+1<pages,Color("3c3127"))
	p.txt(Rect2(750,785,210,69),"滚轮或左右键翻页",21,CREAM)
	if not p.cards.terms.peek(p,118):
		p.txt(Rect2(110,84,1380,61),info.subtitle,26,CREAM,1,true)
