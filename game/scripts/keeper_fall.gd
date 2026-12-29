extends RefCounted
## 首领换血时失去支撑，到下一轮才站起来。以实际扣血的最后一拍开始，
## 不参与伤害计算，不使用掉落、洗牌或敌方招式的随机数。
const SPAN=.71
const CONTACT=.48
const LANDING=["bronze","plume","mask","escapement","breaker","scales"]
var rig=preload("res://scripts/keeper_puppet.gd").new()
var start=-1.
var landed=false
var stage=-1
var foe=-1

func clear():
	start=-1.
	foe=-1
	stage=-1

func receive(e:Dictionary,old:Dictionary,current:Dictionary):
	if not old.has("life_bar") or old.life_bar.down:return
	if not e.phase and not current.get("life_bar",{}).get("down",false):return
	if current.outcome!="":return
	foe=old.enemy
	stage=old.phase
	var beat=-1.
	for step in e.gauges.get(0,[]):
		if step.delta.x<0:beat=maxf(beat,step.at)
	if e.phase and current.last_attack.get("fell",false):
		if e.reply>0:beat=e.counter_time
		elif e.ink>0:beat=.07
	start=e.time+(beat if beat>=0 else e.foe_time)
	landed=false

func ready_at(old:Dictionary)->float:
	if start<0 or old.enemy!=foe or old.phase!=stage:return -1.
	return start+SPAN+.04

func age(now:float,s:Dictionary,motion:bool)->float:
	if not s.get("life_bar",{}).get("down",false):return -1.
	# 读档和低动效直接停在触地的姿态，不再演一次。
	if not motion or start<0 or s.enemy!=foe or s.phase!=stage:return SPAN
	return now-start

func dress(p,s:Dictionary,frame:Dictionary,home:Rect2,elapsed:float):
	if elapsed<0.:return
	rig.bind(p,s)
	rig.dress(frame,home,elapsed)

func dust(p,frame:Dictionary,elapsed:float):
	# 静态倒地的 age 是 SPAN，仍落在碎屑的生命期内。只有亲历命中才画落地尘。
	if start<0. or not frame.has("impact_on_deck"):return
	if not landed and elapsed>=CONTACT:
		landed=true
		# 只响应第一次着地。停在倒地帧、静音、重读都不重放。
		if elapsed<CONTACT+.15 and p.has_method("sound"):
			var family=preload("res://scripts/menagerie.gd").base(foe)
			if family in range(11,17):
				var variant=0 if foe<100 else (foe-100)%2+1
				p.sound(LANDING[family-11],-6.8,[1.,.915,1.065][variant],.28)
	var u=(elapsed-CONTACT)/.46
	if u<=0. or u>=1.:return
	var at=frame.impact_on_deck
	var size=frame.box.size.x
	for side in [-1.,1.]:
		var front=size*(.10+.34*(1.-pow(1.-u,2.)))
		for i in 3:
			var tip=at+Vector2(side*front*(1.-i*.17),i*3.+1.)
			p.line(tip-Vector2(side*size*.13*(1.-u),0),tip,Color(1.,.8,.53,(1.-u)*.56),2.-i*.45)
		for i in 16:
			var v=u*(1.+.11*(i%5))
			if v>=1.:continue
			var phi=i*2.39996+side
			var warp=Vector2(side*size*(.04+.32*absf(cos(phi)))*v,-size*(.034+.103*absf(sin(phi)))*4.*v*(1.-v))
			var grain=Vector2.from_angle(phi+v*3.)*(1.-v)*size*.009
			var spot=at+warp+Vector2(0.,cos(i*2.4)*4.)
			var tint=Color("f4c58e") if i%4 else Color("fff1bd")
			tint.a=.88*(1.-v)
			# 末尾小于一个像素的薄片改按一笔绘制，避免画布远端的小三角舍入成直线。
			if grain.length_squared()<1.44:
				if tint.a>.055:p.line(spot-grain,spot+grain,tint,1.)
			else:p.poly(PackedVector2Array([spot+grain,spot+.56*grain.orthogonal(),spot-grain,spot-.43*grain.orthogonal()]),tint)
