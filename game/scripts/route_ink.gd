extends RefCounted
## Marks use the same 1600 x 900 paper as the pins. They never reserve a node
## or advance the voyage RNG. A chapter's ink is part of its own save slot.
const Mist=preload("res://scripts/mist_chart.gd")
const PAPER=Rect2(58,187,1484,470)
const MAX_STROKES=48
const MAX_POINTS=320
const RED=Color("ae3023")
var pen=false
var drawing=false
var pointer=-3
var stroke=[]
var preview={}
var _button=0

static func valid(data)->bool:
	if not data is Array or data.size()>MAX_STROKES:return false
	for line in data:
		if not line is Array or line.size()<1 or line.size()>MAX_POINTS:return false
		for point in line:
			if not point is int or point<0 or point>1400000 or not PAPER.has_point(_pos(point)):return false
	return true

static func _pos(code:int)->Vector2:
	return Vector2(code%2048,code>>11)

func reset():
	pen=false
	cancel()
	preview={}

func cancel():
	drawing=false
	pointer=-3
	stroke=[]

func available(p)->bool:
	return p.screen=="run" and not p.v.d.is_empty() and p.v.d.stage!="ending" and p._battle_result.is_empty()

func visible(p)->bool:
	return available(p) and (p.modal=="chart" or (p.modal=="" and p.v.d.stage=="map"))

func _offset(p)->Vector2:
	return Vector2(0,-14) if p.modal=="" and not p.v.d.page.get("shore_line","").is_empty() else Vector2.ZERO

func open(p):
	reset()
	var d=p.v.d
	var rows=[]
	var name=""
	if d.chapter==4:
		# Keep later stops anonymous on the short submerged itinerary.
		name=p.v.region(d.map_id).name
		for i in 3:
			var row=[]
			for j in (3 if i<2 else 1):
				row.append({"kind":["event","camp","fight"][i],"next":[j] if i==0 else ([0] if i==1 else [])})
			rows.append(row)
	elif d.rows.is_empty():
		# Before departure generate the real prospective chart on a copy.
		var copy=p.make_voyage()
		copy.d=d.duplicate(true)
		var pick=Mist.sea(d.seed_value,d.chapter)
		if d.stage=="region" and not d.page.get("options",[]).any(func(o):return o.get("map_id",-1)==pick):
			if d.page.get("options",[]).is_empty():return
			pick=d.page.options.front().get("map_id",pick)
		elif d.stage!="region" and d.map_id in range(6):pick=d.map_id
		copy._depart(pick)
		name=copy.region(pick).name
		rows=copy.d.rows
	else:
		name=p.v.region(d.map_id).name
		rows=d.rows
	preview=Mist.mask({"kind":"map","title":name,"rows":rows.duplicate(true),"path":d.path.duplicate(),"options":[],"text":""})
	p._modal("chart")

func _changed(p,lines:Array):
	if lines.is_empty():p.v.d.erase("route_ink")
	else:p.v.d.route_ink=lines
	p.save_run()
	p.queue_redraw()

func tool(p,action:String):
	if not visible(p):return
	cancel()
	var lines=p.v.d.get("route_ink",[]).duplicate()
	match action:
		"pen":pen=not pen
		"undo_ink":
			if lines:
				lines.pop_back()
				_changed(p,lines)
		"clear_ink":
			if lines:_changed(p,[])

func _sample(point:Vector2):
	var p=point.clamp(PAPER.position,PAPER.end-Vector2.ONE).round()
	var code=int(p.x)+(int(p.y)<<11)
	if stroke and _pos(stroke.back()).distance_squared_to(p)<16.:return
	if stroke.size()>=MAX_POINTS:
		var shorter=[]
		for i in range(0,stroke.size(),2):shorter.append(stroke[i])
		stroke=shorter
	stroke.append(code)

func input(p,event)->bool:
	if not visible(p):
		if drawing:cancel()
		return false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE and (drawing or pen):
			cancel()
			pen=false
			return true
		if event.keycode==KEY_Z and (event.ctrl_pressed or event.meta_pressed):
			tool(p,"undo_ink")
			return true
	if not (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag):return false
	var pos=(event.position-p.offset)/maxf(.001,p.zoom)-_offset(p)
	var touch=event is InputEventScreenTouch or event is InputEventScreenDrag
	var id=event.index if touch else -1
	if drawing:
		if id!=pointer:return true
		if event is InputEventScreenTouch and event.canceled:
			cancel()
			return true
		if event is InputEventMouseButton and event.button_index!=_button:return true
		_sample(pos)
		if (event is InputEventMouseButton or event is InputEventScreenTouch) and not event.pressed:
			var lines=p.v.d.get("route_ink",[]).duplicate()
			if lines.size()>=MAX_STROKES:lines.pop_front()
			lines.append(stroke)
			cancel()
			_changed(p,lines)
		return true
	var right=event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT
	var paint=pen and (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT))
	if not (right or paint) or not PAPER.has_point(pos):return false
	if event.pressed and p.pointer_id==-2:
		p._touch_mode=touch
		pointer=id
		_button=0 if touch else event.button_index
		drawing=true
		_sample(pos)
	return true

func render(p):
	var delta=_offset(p)
	var lines=p.v.d.get("route_ink",[]).duplicate()
	if drawing:lines.append(stroke)
	for codes in lines:
		var path=PackedVector2Array()
		for packed in codes:path.append(_pos(packed)+delta)
		if path.is_empty():continue
		if path.size()==1:
			p.draw_arc(path[0],16,0,TAU,28,RED,4.,true)
			continue
		p.draw_polyline(path,Color("fceed2bb"),8.,true)
		p.draw_polyline(path,Color("ac3026dc"),4.8,true)
		p.dot(path[0],3,RED)
		p.dot(path[-1],4,RED)

func tools(p,atlas,overlay:bool):
	var y=749 if overlay else 100
	var left=898 if overlay else 1084
	if overlay:
		p.txt(Rect2(65,y,775,54),"仅供查看，标记不会改变航线。按 G 或 Esc 返回。",24,Color("ffe4aa"),0)
	elif p.v.d.mail_id.is_empty():
		p.txt(Rect2(694,104,375,50),"右键拖动画线 · Ctrl+Z 撤销",22,Color("724931"),2)
	var labels=["停笔" if pen else "画线","撤销","清空"]
	for i in 3:
		var active=pen and i==0
		var r=Rect2(left+122*i,y,113,55)
		atlas._small_button(p,r,labels[i],["pen","undo_ink","clear_ink"][i])
		if active:p.draw_rect(r.grow(-3),Color("ffdc82"),false,2.,true)
	if overlay:p.txt(Rect2(1294,y,255,56),"触屏可点画线",24,Color("ffe4aa"))
