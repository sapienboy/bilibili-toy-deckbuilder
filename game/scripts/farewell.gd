extends RefCounted
## 战斗已经结算，离场只跟随最后一段真实伤害。保留每条站位的时间，
## 连续出牌和自动切换目标都不会让别处的倒地重播或提前消失。
var lanes={}
var until=0.

func clear():
	lanes.clear()
	until=0.

func _fall(event:Dictionary,lane:int,beat:float,large:bool):
	for step in event.gauges.get(lane,[]):
		if step.delta.x<0:beat=maxf(beat,step.at)
	var start=event.time+beat
	var span=.65 if large else .47
	lanes[lane]={"start":start,"span":span,"large":large}
	until=maxf(until,start+span)

func receive(event:Dictionary,old:Dictionary,current:Dictionary,boss:bool):
	if old.hp>0 and current.hp<=0:_fall(event,-1,event.hit_time,false)
	for change in event.changes:
		if change.down and not change.part:_fall(event,change.i,change.beat,boss and change.i==0)
	if old.foe_hp>0 and current.foe_hp<=0 and not lanes.has(0):
		_fall(event,0,event.hit_time,boss)

func visible(now:float,lane:int)->bool:
	return lanes.has(lane) and now<lanes[lane].start+lanes[lane].span

func dress(frame:Dictionary,lane:int,now:float):
	if not lanes.has(lane):return
	var fall=lanes[lane]
	var u=clampf((now-fall.start)/fall.span,0.,1.)
	if u<=0.:return
	var r=frame.box
	var pivot=Vector2(r.get_center().x,frame.ground)
	var side=-1. if lane<0 else 1.
	var push=1.-pow(1.-minf(1.,u*3.2),3.)
	var sink=smoothstep(.22,1.,u)
	var angle=side*(.077*push+.22*sink)*(.7 if fall.large else 1.)
	var move=r.size.y*Vector2(side*.042*push,.119*sink-.023*sin(PI*push))
	var turn=Transform2D(angle,pivot+move)*Transform2D(0.,-pivot)
	frame.exit_turn=turn
	frame.exit_alpha=1.-smoothstep(.19,.93,u)
	frame.exit_u=u
	frame.exit_large=fall.large

func motes(p,frame:Dictionary,lane:int):
	var u=frame.get("exit_u",0.)
	if u<=0. or u>=1.:return
	var r=frame.box
	var side=-1. if lane<0 else 1.
	var count=22 if frame.exit_large else 13
	for i in count:
		# 褪去的金粉沿受击方向飘散。角度来自站位，不触碰抽牌随机数。
		var v=(u-float(i%5)*.044)/.82
		if v<=0. or v>=1.:continue
		var phi=2.39996*i+lane
		var origin=Vector2(sin(phi)*.225,cos(phi*1.34)*.235)
		var flow=Vector2(side*(.32+.14*cos(phi))*v,-.32*v+.19*v*v+.024*sin(5.*v+phi))
		var at=r.get_center()+(origin+flow)*r.size.y
		var blade=Vector2.from_angle(phi+v*3.8)*r.size.y*(.009+.002*(i%4))*sin(PI*v)
		# A nearly invisible fleck can collapse to one point in canvas
		# coordinates. Do not ask the renderer to triangulate that point.
		if blade.length_squared()<.25:continue
		var ink=Color("ffe4ac") if i%3 else Color("e29f55")
		ink.a=.93*sin(PI*v)
		p.draw_colored_polygon(PackedVector2Array([at-blade,at+.52*blade.orthogonal(),at+blade,at-.34*blade.orthogonal()]),ink)
