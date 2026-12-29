extends "res://scripts/canvas.gd"
## The editor shares the game's type, illustrations and 1600 x 900 canvas.
## All coordinates below are logical. LineEdit controls use the same transform.
const Model=preload("res://lab/sheets.gd")
const Tune=preload("res://scripts/tuning.gd")
const Practice=preload("res://lab/practice.gd")
const Runner=preload("res://lab/run.gd")
const NIGHT=Color("0f2229")
const DARK=Color("18333a")
const WATER=Color("255863")
const GOLDEN=Color("efc484")
const HONEY=Color("ffdaa3")
const BISQUE=Color("fdf2d7")
const SEA=Color("94b5b1")
const PALE=Color("bed2c9")
const CARMINE=Color("9f3725")
const OCHRE=Color("9a6333")
const WRITING=Color("352719")
const BROWN=Color("785232")
const LEAF=Color("135954")
const GRID=Color("81572e50")
const BOOK_LINE=Color("ffcf8042")
const SELECTED=Color("275051")
const LIST=Rect2(30,108,397,730)
const DETAILS=Rect2(450,108,692,730)
const HISTORY=Rect2(1165,594,405,244)
const SEARCH=Rect2(48,126,252,50)
const CHUNK=8
const ROWS=6
const LOG_ROWS=8
const Y_FIELD=405
const DELTA=59
const EDIT_W=88
const EMBLEM=preload("res://icon.png")

var model=Model.new()
var tab=0
var active="card/0_00"
var section_last=["card/0_00","relic/0","hero/0","enemy/0"]
var found=[]
var list_start=0
var field_start=0
var log_start=0
var chosen_filter=0
var modified_only=false
var query=""
var dialog=""
var pending={}
var editing=""
var message=""
var reading:LineEdit
var number:LineEdit
var picker:FileDialog
var scene
var preview={}
var preview_for=""
var last_change=""
var window_title="鲸落邮局 · 数值工坊"
var hover_note=""
var log_keys=[]
var _jump_keys=[]
var _over_button=false
var _desk_font:Font
var _forced_mouse=false

func _overlay():
	if dialog.is_empty():return
	hits.clear()
	_over_button=false
	_forced_mouse=false
	hover_note=""
	draw_rect(Rect2(0,0,w,h),Color("051215c9"))
	if dialog=="history":
		var r=Rect2(293,78,1014,744)
		_paper_panel(r)
		txt(Rect2(336,104,510,51),"全部改动  ·  %d 项"%log_keys.size(),30,WRITING,0,true)
		_button(Rect2(1119,107,145,42),"返回编辑","close",-1,"sea")
		for col in [["条目",336,214],["修改项",580,313],["原值",923,89],["当前",1044,80]]:
			txt(Rect2(col[1],163,col[2],35),col[0],19,BROWN,0,true)
		for i in LOG_ROWS:
			var n=log_start+i
			if n>=log_keys.size():break
			var key=log_keys[n]
			var field=Tune.fields[key]
			var item=model.index[field.group]
			var y=205+62*i
			var row=Rect2(327,y,947,58)
			_jump_keys.append(key)
			var hot=_action(row,"jump",_jump_keys.size()-1,"点这一行，回到对应的数值。")
			if hot or i%2==0:box(row,Color("ffd794" if hot else "fff3d08a"),Color.TRANSPARENT,4)
			txt(Rect2(339,y+4,213,51),item.name,21,WRITING,0,true)
			txt(Rect2(579,y+4,313,51),model.patch_label(key),19,WRITING,0)
			txt(Rect2(927,y+4,60,51),str(field.base),22,BROWN,0)
			txt(Rect2(1045,y+4,75,51),str(model.value(key)),23,CARMINE,0,true)
			_button(Rect2(1167,y+8,90,42),"还原","undo_single",n,"pale")
		line(Vector2(326,710),Vector2(1274,710),GRID,1)
		_button(Rect2(332,735,174,50),"全部恢复默认","wipe",-1,"paper")
		_pager(Rect2(856,737,405,46),log_start,LOG_ROWS,log_keys.size(),"log",true)
		return
	_paper_panel(Rect2(448,264,704,364))
	var title=""
	var body=""
	var action_label="确认"
	match dialog:
		"load":
			title="导入朋友的方案"
			body="原来改过 %d 项，导入后换成这份方案的 %d 项。误导入可以撤销。"%[model.changes.size(),pending.values.size()]
			var sample=[]
			for key in pending.values:
				var item=model.index[Tune.fields[key].group]
				if item.name not in sample:sample.append(item.name)
				if sample.size()==4:break
			if not sample.is_empty():body+="\n改动涉及"+"、".join(sample)+"等。"
			body+="\n试战用"+Foundation.HEROES[pending.bench.hero]+"，对手是"+model.index["enemy/%d"%pending.bench.enemy].name+"。"
			action_label="导入并替换"
		"wipe":
			title="全部恢复默认？"
			body="将 %d 项改动恢复为 %s 的数值。已经导出的文件和试航存档都会保留。"%[model.changes.size(),Model.VERSION]
			action_label="恢复默认"
		"close_failed":
			title="草稿没能保存"
			body="当前的改动还没有写入磁盘。可以点「取消」，导出方案到别的文件夹后再退出。"
			action_label="直接退出"
		"sealed":
			title="查看封存内容？"
			body="这场试战会直接展示还没遇见的对手和场景。如果你想先自己走完故事，可以稍后来试。"
			action_label="进入试战"
		"usage":
			title="两种试法"
			body="单场试战会让指定的牌出现在第一手，并带上所选信物。F7 用相同的牌序再来一次。\n整局试航只套用修改的数值，从邮局正常出发。相同数值共用一套试航存档，正式版进度独立。"
			action_label="知道了"
	txt(Rect2(486,293,615,56),title,31,WRITING,0,true)
	self.wrap(Rect2(487,356,625,157),body,22,WRITING)
	if dialog!="usage":_button(Rect2(688,537,178,53),"取消","close",-1,"pale")
	_button(Rect2(886,537,211,53),action_label,"confirm",-1,"seal")

func _runner_view():
	hits.clear()
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO,size),Color("061120"))
	var factor=size.x/w
	zoom=factor
	offset=Vector2.ZERO
	mouse=get_local_mouse_position()/factor
	set_print_transform(offset,0,Vector2.ONE*factor)
	draw_rect(Rect2(0,0,w,56),NIGHT)
	_button(Rect2(14,7,201,42),"F8   返回工坊","desk",-1,"gold")
	var status="整局试航   /   数值相同的方案共用试航存档"
	if scene.solo:
		_button(Rect2(229,7,184,42),"F7   重开试战","retry")
		status="单场试战   /   首牌已放进起手，不记入航程"
		if not scene.completed.is_empty():
			var state=scene.completed
			status="%s  ·  %d 回合  ·  打出 %d 张  ·  剩余生命 %d"%["胜利" if state.outcome=="win" else "败北",state.turn,state.plays,state.hp]
	txt(Rect2(447,5,714,45),status,22,BISQUE,0)
	txt(Rect2(1193,5,380,45),"改动 %d 项    ·    种子 %d"%[model.changes.size(),model.game.seed],19,SEA,2)

func _draw():
	if not is_node_ready() or model.index.is_empty():return
	_over_button=false
	hover_note=""
	_jump_keys.clear()
	if _in_scene():
		_runner_view()
		return
	begin_canvas()
	if zoom<=0:return
	_forced_mouse=not dialog.is_empty()
	picture(Rect2(0,0,w,h),"sea0")
	draw_rect(Rect2(0,0,w,h),Color("061b22ce"))
	shade(Rect2(0,85,w,815),Color("04262955"),Color("071719cc"))
	_title_band()
	_shelf()
	if not found.is_empty():_values()
	else:
		_paper_panel(DETAILS)
		icon_mail(Vector2(800,372),54,OCHRE)
		txt(Rect2(486,479,618,47),"这一页空着",30,WRITING,1,true)
		txt(Rect2(486,535,618,45),"清除筛选，或换个名字找找。",21,BROWN)
	_bench()
	_log_preview()
	var notice=message
	if notice=="":notice=hover_note
	if notice=="":notice=model.autosave_error
	if notice=="" and preview.get("warning","")!="":notice=preview.warning
	if notice=="":notice="草稿自动保存在本机。导出方案发给朋友，拖进窗口就能导入。"
	txt(Rect2(35,851,975,36),notice,19,BISQUE if message!="" else PALE,0)
	_button(Rect2(1047,847,180,43),"试战与试航的区别","usage",-1,"flat")
	var seed_box=Rect2(1242,847,325,43)
	if editing!="seed":_button(seed_box,"试战种子   %d    ·    更改"%model.game.seed,"seed",-1,"flat",true,"相同的种子和试战安排会给出相同的起手。")
	_overlay()
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if _over_button else Control.CURSOR_ARROW
func _filters()->Array:
	match tab:
		0:return ["全部","阿翎","钟伯","砚璃","橘九","能力"]
		1:return ["全部","普通","稀有","史诗","传说","镇海"]
		2:return ["全部"]
		_:return ["全部","普通","精英","守门人","封存"]

func _pages(items:int,amount:int)->int:
	return maxi(1,ceili(float(items)/amount))

func _field_area(i:int)->Rect2:
	return Rect2(918,Y_FIELD+i*DELTA+6,EDIT_W,44)

func _in_scene()->bool:
	return is_instance_valid(scene) and not scene.is_queued_for_deletion()

func _action(r:Rect2,id:String,n:int=-1,desc:String="")->bool:
	var hot=hover(r) and not _forced_mouse
	if hot:
		_over_button=true
		if desc!="":hover_note=desc
	hit(r,id,n)
	return hot

func _button(r:Rect2,label:String,op:String,n:int=-1,style:String="",enabled:bool=true,desc:String=""):
	var hot=enabled and _action(r,op,n,desc)
	var fill=Color("1b393e")
	var edge=Color("76999588")
	var ink=Color("fcf2d7")
	var fs=20
	match style:
		"seal":
			fill=Color("973b28")
			edge=Color("e0985f")
			ink=Color("fff0ca")
		"sea":
			fill=Color("15595a")
			edge=Color("3d9185")
		"pale":
			fill=Color("f8eac9")
			ink=WRITING
			edge=Color("be9563")
		"flat":
			fill=Color("1e3b3c00")
			edge=Color.TRANSPARENT
			ink=PALE
			fs=18
		"subtle":
			fill=Color("f8eac900")
			edge=Color.TRANSPARENT
			ink=BROWN
			fs=18
		"paper":
			fill=Color("cf9e6240")
			edge=Color("aa794999")
			ink=WRITING
		"gold":
			fill=Color("e9bc77")
			edge=Color("ffe1a6")
			ink=Color("362317")
	if not enabled:
		if style in ["subtle","paper","pale"]:
			fill=Color("72543109")
			ink=Color("8e704790")
			edge=Color("7d5d3628")
		else:
			fill=Color("c5d2d109")
			edge=Color("77979530")
			ink=Color("9bb5b285")
	elif hot:
		if style in ["paper","pale","subtle"]:
			fill=Color("ffe5a3")
			edge=OCHRE
		else:
			fill=fill.lightened(.12) if fill.a>0 else WATER
			edge=GOLDEN
	if label in ["+","-"]:fs=27
	box(r,fill,edge,5,1)
	txt(r.grow(-3),label,fs,ink,1,style in ["seal","gold","sea"])

func _dark_panel(r:Rect2):
	box(r.grow(2),Color("031218cc"),Color("0a151a"),9,1)
	box(r,NIGHT,Color("bb955981"),8,1)
	line(r.position+Vector2(22,1),Vector2(r.end.x-22,r.position.y+1),Color("ffdfaa70"),1.2)

func _title_band():
	draw_rect(Rect2(0,0,w,86),Color("091b21f2"))
	line(Vector2(0,84),Vector2(w,84),Color("ae8b54"),2)
	draw_texture_rect(EMBLEM,Rect2(30,10,68,67),false)
	brush(Rect2(108,8,174,40),"鲸落邮局",32,HONEY,0)
	txt(Rect2(111,46,190,28),"数 值 工 坊    "+Model.VERSION,17,SEA,0)
	for i in 4:
		var r=Rect2(318+i*153,0,151,83)
		var hot=_action(r,"tab",i)
		if tab==i or hot:
			shade(r,Color("5a8c9000"),Color("508c8455") if tab==i else Color("508c842b"))
			line(Vector2(r.position.x+6,82),Vector2(r.end.x-6,82),GOLDEN if tab==i else PALE,3)
		var title=Model.LABELS[i]
		txt(Rect2(r.position+Vector2(13,12),Vector2(76,59)),title,28,HONEY if tab==i else BISQUE,1,true)
		txt(Rect2(r.position+Vector2(89,21),Vector2(44,43)),str(model.sections[i].size()),18,GOLDEN if tab==i else SEA)
		if i<3:draw_rect(Rect2(r.end.x,30,1,23),BOOK_LINE)
	_button(Rect2(994,20,92,44),"撤销","undo",-1,"",not model.undo_list.is_empty(),"Ctrl+Z 撤销上一步，包括恢复默认值和导入。")
	_button(Rect2(1096,20,92,44),"重做","redo",-1,"",not model.redo_list.is_empty(),"Ctrl+Y 重做已撤销的改动。")
	_button(Rect2(1226,20,139,44),"导入方案","import",-1,"",true,"Ctrl+O 或把朋友发来的 JSON 文件拖进窗口。")
	_button(Rect2(1379,20,190,44),"导出方案","export",-1,"gold",true,"Ctrl+S 另存一份方案，包含改过的数值和试战安排。")

func _stamp(r:Rect2,info:Dictionary):
	var squ=minf(r.size.x,r.size.y)
	var tile=Rect2(r.get_center()-Vector2.ONE*squ*.5,Vector2.ONE*squ)
	match info.section:
		0:
			shade(r.grow(2),Color("bd9156"),Color("50321e"))
			card_art(r,info.hero,info.art)
		1:relic_art(tile,info.id)
		2:hero_art(tile,info.id)
		3:
			if info.id==112:icon_mail(r.get_center(),squ*.42,GOLDEN)
			else:enemy_art(tile,info.id)

func _sub(info:Dictionary)->String:
	match info.section:
		0:
			var c=model.book.card(info.id)
			return "%s  ·  %s  ·  %d费"%[Foundation.HEROES[c.hero],Foundation.SUITS[c.suit],c.cost]
		1:
			return info.kind+("  ·  "+Foundation.HEROES[info.hero] if info.hero>=0 else "")
		2:return info.kind
		3:return "未展开" if info.id==112 else info.kind+"  ·  第%d章"%Model.chapter(info.id)
	return ""

func _shelf():
	_dark_panel(LIST)
	_button(Rect2(309,126,101,50),"只看已改","only",-1,"gold" if modified_only else "",true,"只看有改动的"+Model.LABELS[tab] if not modified_only else "返回全部条目")
	var filters=_filters()
	if tab!=2:
		var unit=364./filters.size()
		for i in filters.size():
			var b=Rect2(46+i*unit,189,unit-2,38)
			_button(b,filters[i],"filter",i,"sea" if chosen_filter==i else "flat")
	else:txt(Rect2(50,189,345,40),"投递员的基础数值与天赋",19,SEA,0)
	for i in CHUNK:
		var row=list_start+i
		if row>=found.size():break
		var key=found[row]
		var info=model.index[key]
		var r=Rect2(44,239+i*66,369,64)
		var selected=active.trim_suffix("+")==key
		var hot=_action(r,"item",row)
		if selected or hot:
			box(r,SELECTED if selected else DARK,Color("74afa780") if selected else Color.TRANSPARENT,4,1)
			if selected:draw_rect(Rect2(r.position.x,r.position.y+7,4,50),GOLDEN)
		else:line(Vector2(58,r.end.y),Vector2(399,r.end.y),Color("97b3a522"),1)
		var shift=6 if tab==0 else 0
		_stamp(Rect2(59,r.position.y+11-shift*.33,59,42+shift),info)
		txt(Rect2(133,r.position.y+3,212,33),info.name,22,BISQUE,0,true)
		txt(Rect2(134,r.position.y+33,225,27),_sub(info),17,PALE if selected else SEA,0)
		if info.section==0:
			txt(Rect2(345,r.position.y+6,60,27),info.kind,16,Color("e7c792") if info.kind=="能力" else SEA)
		if model.changed(key) or model.changed(key+"+"):diamond(Vector2(374,r.position.y+47),6,GOLDEN)
	if found.is_empty():
		txt(Rect2(50,395,353,50),"没有符合条件的条目",21,PALE)
		_button(Rect2(133,467,179,43),"清除筛选","clear_filter")
	_pager(Rect2(48,779,362,43),list_start,CHUNK,found.size(),"shelf",false)

func _pager(r:Rect2,start:int,chunk:int,count:int,op:String,light:bool):
	var style="pale" if light else ""
	var p=1+floori(float(start)/chunk)
	var pages=_pages(count,chunk)
	var short=r.size.x<300
	var spread=52 if short else 85
	var caption="%d / %d"%[p,pages]
	if not short:caption+="    共 %d 项"%count
	_button(Rect2(r.position,Vector2(spread,r.size.y)),"<" if short else "上页",op,-1,style,start>0)
	txt(Rect2(r.position.x+spread+4,r.position.y,r.size.x-2*spread-8,r.size.y),caption,18,BROWN if light else PALE)
	_button(Rect2(r.end.x-spread,r.position.y,spread,r.size.y),">" if short else "下页",op,1,style,start+chunk<count)

func _paper_panel(r:Rect2):
	box(r.grow(3),Color("261d15cd"),Color("c28a4d"),9,2)
	paper(r,3)
	draw_rect(r,Color("fff1da74"))
	draw_rect(r.grow(-7),Color("ad793966"),false,1)
	for corner in [r.position+Vector2(7,7),r.end-Vector2(7,7),Vector2(r.end.x-7,r.position.y+7),Vector2(r.position.x+7,r.end.y-7)]:
		diamond(corner,5,OCHRE)

func _summary(info):
	var key=info.key
	var plus=key.ends_with("+")
	var r=Rect2(480,198,208,130)
	var title=info.name
	if info.section==0:title=title.trim_suffix("+")
	txt(Rect2(479,125,341,56),title,39,WRITING,0,true)
	if info.section==0:
		_button(Rect2(871,133,109,42),"原牌","level",0,"sea" if not plus else "pale")
		_button(Rect2(983,133,127,42),"升级牌","level",1,"sea" if plus else "pale")
		for j in 2:
			if model.changed(key.trim_suffix("+")+("+" if j==1 else "")):diamond(Vector2(966+j*130,140),5,CARMINE)
	else:
		txt(Rect2(822,132,281,43),info.kind,24,LEAF,2,true)
	line(Vector2(480,184),Vector2(1112,184),GRID,1.5)
	if info.section!=0:
		r=Rect2(484,193,178,143)
		draw_circle(r.get_center(),62,Color("ac855320"))
		draw_arc(r.get_center(),63,0,TAU,60,Color("a17a4e66"),2,true)
	_stamp(r,info)
	var desc=model.face(key)
	var caption=""
	var body_start=712 if info.section==0 else 674
	match info.section:
		0:
			var c=model.book.card(info.id)
			caption="%s   /   %s · %s   /   %d费   /   %s"%[Foundation.HEROES[c.hero],Foundation.SUITS[c.suit],info.kind,c.cost,Foundation.RARITIES[c.rank]]
		1:
			caption="信物效果"
			if info.hero>=0:caption+="   /   "+Foundation.HEROES[info.hero]+"专用"
			if info.id in range(78,186):caption+="   /   "+model.book.enemy(preload("res://scripts/keeper_gifts.gd").owner(info.id)).name
		2:caption="角色天赋"
		3:caption="招式特点"
	var right=1110-body_start
	txt(Rect2(body_start,195,right,37),caption,21,LEAF,0,true)
	self.wrap(Rect2(body_start,232,right,98),desc,21,WRITING,0)
	line(Vector2(480,344),Vector2(1112,344),GRID,1.5)

func _values():
	var key=active
	var info=model.index[key]
	var fields=Tune.groups[active]
	_paper_panel(DETAILS)
	_summary(info)
	txt(Rect2(480,354,281,38),"基础数值" if tab!=3 else "基础数值 · 海况加成前",21,LEAF,0,true)
	txt(Rect2(752,354,96,38),"原值",18,BROWN)
	txt(Rect2(876,354,171,38),"当前值",18,BROWN)
	_button(Rect2(1040,353,75,39),"还原本项","clear_group",-1,"subtle",model.changed(key),"还原当前条目的全部数值，其他条目保持原样。")
	for i in ROWS:
		var row=field_start+i
		if row>=fields.size():break
		var fk=fields[row]
		var val=model.value(fk)
		var st=Tune.fields[fk]
		var changed=val!=st.base
		var y=Y_FIELD+i*DELTA
		var r=Rect2(473,y,646,56)
		if changed:box(r,Color("ad4c2317"),Color.TRANSPARENT,3)
		elif i%2==0:box(r,Color("fefbee5e"),Color.TRANSPARENT,3)
		if changed:diamond(Vector2(481,y+28),4.8,CARMINE)
		var label=model.patch_label(fk)
		txt(Rect2(493,y+5,258,46),label,20,WRITING,0)
		txt(Rect2(757,y+4,86,48),str(st.base),22,BROWN)
		_button(Rect2(869,y+6,43,44),"-","dec",row,"paper",val>st.lo,"按住 Shift 点击，每次减 5。")
		var nr=_field_area(i)
		if editing!=fk:
			var hot=_action(nr,"number",row,"可填 %d 至 %d 的整数，回车确定，Esc 取消。"%[st.lo,st.hi])
			box(nr,Color("fff6e2"),CARMINE if changed else (LEAF if hot else Color("bd9766")),4,2 if hot else 1)
			txt(nr,str(val),24,CARMINE if changed else WRITING,1,true)
		_button(Rect2(1012,y+6,43,44),"+","inc",row,"paper",val<st.hi,"按住 Shift 点击，每次加 5。")
		_button(Rect2(1060,y+7,57,42),"还原","clear_value",row,"subtle",changed,"恢复为 %d。"%st.base)
	if fields.size()<5:
		var y=Y_FIELD+fields.size()*DELTA+14
		var tips=["原牌和升级牌分别保存。恰好要改两版时，点右上角切换。","触发时机不变。把这件信物带进试战，看看它在什么时候生效。","试航从这些基础数值出发。航程中的临时效果仍会生效。","招式会受海况和战斗状态影响。"]
		if tab==0:
			var mate=key.trim_suffix("+")+("" if key.ends_with("+") else "+")
			var partner=model.book.card(model.index[mate].id)
			txt(Rect2(486,y,300,33),("原牌" if key.ends_with("+") else "升级牌")+"  ·  %d费"%partner.cost,20,LEAF,0,true)
			self.wrap(Rect2(486,y+34,611,minf(92,733-y-26)),partner.text,19,BROWN)
		else:self.wrap(Rect2(484,y,616,70),tips[tab],18,BROWN)
	line(Vector2(480,765),Vector2(1112,765),GRID,1)
	if fields.size()>ROWS:
		_pager(Rect2(480,777,231,40),field_start,ROWS,fields.size(),"field",true)
	else:
		txt(Rect2(484,775,386,45),"点数字直接输入，按住 Shift 每次调 5。",18,BROWN,0)
	var in_slot=model.game[Model.CHANNEL[tab]]==info.id
	_button(Rect2(885,776,222,44),"已放入试战" if in_slot else "放入试战","pin",-1,"sea" if not in_slot else "pale",not in_slot)

func _readout():
	var code=str(model.revision)+":"+active
	if preview_for==code:return
	preview_for=code
	var v=preload("res://scripts/voyage.gd").new()
	Practice.stage(v,model.game)
	var f=preload("res://scripts/fight.gd").new()
	f.start(v.d,model.game.enemy,v.d.page.elite,model.game.seed)
	var state=f.view()
	var strike="%d×%d"%[state.per_hit,state.hits] if state.hits>1 else str(state.per_hit)
	if state.hits==0:strike="无"
	preview={"start":"我方   生命 %d    能量 %d    手牌 %d 张"%[state.hp,state.energy,state.hand.size()],
		"warning":"首牌需 %d 费，开场只有 %d 点能量。可换牌或调高开场能量。"%[model.book.card(model.game.card).cost,state.energy] if model.game.card!="" and model.book.card(model.game.card).cost>state.energy else "",
		"foe":"敌方   生命 %d    盾 %d    攻击 %s"%[state.foe_hp,state.foe_block,strike]}

func _slot(i:int,idx:int):
	var value=model.game[Model.CHANNEL[i]]
	var group=Model.CHANNEL[i]+"/"+str(value)
	var info=model.index.get(group,{})
	var r=Rect2(1184,178+idx*57,366,54)
	var hot=_action(r,"slot",i,"选择试战"+Model.LABELS[i]+"。选好后点「放入试战」。")
	if hot:box(r,DARK,Color("6994885e"),4,1)
	else:line(Vector2(r.position.x,r.end.y),r.end,Color("91bcaf28"),1)
	txt(Rect2(r.position+Vector2(4,4),Vector2(65,46)),["首牌","信物","角色","对手"][i],18,SEA,0)
	if not info.is_empty():_stamp(Rect2(r.position+Vector2(69,6),Vector2(49,42)),info)
	var label=info.get("name","未放入")
	txt(Rect2(r.position+Vector2(130,3),Vector2(180,48)),label,21,BISQUE if not info.is_empty() else SEA,0,true)
	if i in [0,1] and not info.is_empty():
		_button(Rect2(r.end.x-44,r.position.y+5,42,42),"×","unpin",i,"flat",true,"从试战中取出。")
	else:txt(Rect2(r.end.x-44,r.position.y+5,42,42),">",20,SEA)

func _bench():
	_dark_panel(Rect2(1165,108,405,467))
	txt(Rect2(1187,123,153,44),"试战安排",26,HONEY,0,true)
	_button(Rect2(1363,126,38,37),"<","rank",-1,"flat",model.game.rank>1 and model.game.enemy!=112)
	txt(Rect2(1402,125,105,38),Foundation.TRIAL_NAMES[model.game.rank],21,BISQUE)
	_button(Rect2(1509,126,38,37),">","rank",1,"flat",model.game.rank<5)
	line(Vector2(1184,172),Vector2(1550,172),BOOK_LINE,1)
	_slot(2,0)
	_slot(0,1)
	_slot(1,2)
	_slot(3,3)
	_readout()
	txt(Rect2(1189,416,359,30),preview.start,19,PALE,0)
	txt(Rect2(1189,448,359,30),preview.foe,19,PALE,0)
	_button(Rect2(1186,499,166,52),"整局试航","sail",-1,"",true,"从邮局开始一局。只套用数值，使用独立存档。")
	_button(Rect2(1365,499,183,52),"开始试战","play",-1,"seal",true,"F7 直接试战。首牌必在手，试战不写入存档。")

func _log_preview():
	_dark_panel(HISTORY)
	txt(Rect2(1186,609,215,40),"已改 %d 项"%model.changes.size(),24,HONEY,0,true)
	_button(Rect2(1422,606,135,45),"查看全部 >","history",-1,"flat",not model.changes.is_empty())
	line(Vector2(1185,656),Vector2(1550,656),BOOK_LINE,1)
	if model.changes.is_empty():
		self.wrap(Rect2(1190,671,341,83),"先选一张牌，点数字改动。放入试战后，它会出现在第一手。",20,PALE)
		txt(Rect2(1190,771,345,42),"分享给朋友时，发导出的 JSON 文件。",18,SEA,0)
	else:
		var keys=model.changes.keys()
		keys.reverse()
		if last_change in keys:
			keys.erase(last_change)
			keys.push_front(last_change)
		for i in mini(3,keys.size()):
			var k=keys[i]
			var st=Tune.fields[k]
			var r=Rect2(1182,661+55*i,370,54)
			_jump_keys.append(k)
			if _action(r,"jump",_jump_keys.size()-1):box(r,DARK)
			txt(Rect2(1189,r.position.y+3,222,26),model.index[st.group].name,18,BISQUE,0,true)
			txt(Rect2(1190,r.position.y+28,225,21),model.patch_label(k),16,SEA,0)
			txt(Rect2(1415,r.position.y+6,127,39),"%d → %d"%[st.base,model.value(k)],21,GOLDEN,2)
