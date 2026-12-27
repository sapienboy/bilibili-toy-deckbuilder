extends RefCounted
## The submerged counter is only reached through the last letter. It is
## deliberately separate from the chart, the six ports and the logbook.
const INK=Color("36291e")
const BROWN=Color("805034")
const BRASS=Color("edc383")
const IVORY=Color("fff1ce")
const RED=Color("992c20")
const JADE=Color("12443f")
const STAMPS=["到","歇","叩","取"]
const SUBJECTS=["huaihua","belowstairs","knock","stillmorning"]
const LETTER=Rect2(61,552,943,303)
const SIGN=Rect2(1040,552,498,95)

static func key(p,info:Dictionary,code:int)->bool:
	if info.get("kind","")!="fourth":return false
	var opts=info.options
	var n=opts.size()
	var at=p.overlay_index
	var chosen=at in range(n) and opts[at].get("enabled",true)
	match code:
		KEY_ESCAPE:
			if not chosen:return false
			p.act("inspect",at)
		KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_TAB:
			var direction=-1 if code in [KEY_UP,KEY_LEFT] else 1
			var start=at if chosen else (-1 if direction==1 else 0)
			for step in range(1,n+1):
				var i=posmod(start+step*direction,n)
				if opts[i].get("enabled",true):
					if at!=i:p.act("inspect",i)
					break
		KEY_1,KEY_2,KEY_3,KEY_4:
			var i=code-KEY_1
			if i<n and i!=at and opts[i].get("enabled",true):p.act("inspect",i)
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:
			if chosen:p.act("choose",at)
			elif n==1 and opts[0].get("enabled",true):p.act("choose",0)
		_:return false
	return true

static func _motes(p,view:Rect2,step:int,route:int):
	if not p._motion or not p.get("hd") or not p.hd.fx:return
	var t=p.t
	var light=Color("ffb758")
	var submerged=step==1 and route!=1
	if step==2:
		# 守夜的灯摇一下，才看得出这只眼睛一直在看人。
		var iris=view.position+view.size*Vector2(.70,.436)
		var pulse=pow(maxf(0.,sin(t*.94+.45)),8.)
		p.hd.halo(p,iris,Vector2(141,87),light,.15+.28*pulse)
		p.hd.halo(p,iris,Vector2(48,21),Color("fff0b3"),.08+.44*pulse)
		p.hd.halo(p,view.position+view.size*Vector2(.085,.75),Vector2(173,192),light,.19+.055*cos(t*6.3))
	elif step==0:
		var surface=view.position.y+.553*view.size.y
		for i in 9:
			var salt=i*.492
			var spark=Vector2((.43+.074*sin(salt*14.+t*.39))*view.size.x,surface+8.*sin(salt+t))
			p.hd.halo(p,spark,Vector2(46.+i*7.,2.+i%4),light,.10+.28*absf(cos(t*1.13+salt)))
	elif step==1 and route==1:
		p.hd.halo(p,view.position+view.size*Vector2(.412,.615),Vector2(410,280),Color("ff7e1c"),.17+.052*sin(t*4.61)+.021*sin(t*8.11))
	elif step==3:
		p.hd.halo(p,view.position+view.size*Vector2(.47,.45),Vector2(391,307),Color("ffdb83"),.16+.035*sin(t*.92))
	for i in 24:
		var h=fposmod(float(i)*.829-t*(.038+.011*(i%5)),1.)
		var at=Vector2(.05+fposmod(i*.618,.90)+sin(t*.63+i*1.31)*.011,.09+h*.73)
		if step==2 and at.x>.514:continue
		if step==0 and at.y<.56:continue
		var color=Color("92eaed") if submerged or step==0 else Color("ffcd70")
		var pos=view.position+view.size*at
		var opacity=sin(PI*h)
		if step==0:opacity*=smoothstep(.56,.68,at.y)
		if i%4==0 and (submerged or step==0):
			p.draw_arc(pos,1.5+i*.093,.1,4.4,12,Color(color,.28*opacity),1.,true)
		else:
			p.hd.halo(p,pos,Vector2.ONE*(6+i%8),color,opacity*.36)
			p.dot(pos,.69+i%5*.27,Color(IVORY,opacity*.65))

static func _morning(p,step:int):
	var route=int(p.v.d.path[0]) if step==1 else 0
	var sea=Rect2(0,77,p.w,p.h-77)
	p.draw_rect(sea,Color("0a1c25"))
	# 分水线、三处门径、灯下铜爪与日出各自占一幅。无内容取自前三章。
	var view=Rect2(0,78,p.w,p.w*(.329 if step==1 else 761./2066.))
	var key=SUBJECTS[step]
	p.picture(view,key,route,1,3 if step==1 else 1,false,3 if step==1 else 0)
	_motes(p,view,step,route)
	p.shade(Rect2(0,78,p.w,47),Color("0f1f2c52"),Color("0f1f2c00"))
	var start=533. if step==2 else (453. if step==1 else 480.)
	p.shade(Rect2(0,start,p.w,view.end.y-start+1),Color("0a1c2500"),Color("0a1c25"))

static func _note(p,info:Dictionary,single:bool):
	var r=LETTER
	if single:r=r.grow_individual(0,-45,0,0)
	p.panels._letter(p,r)
	var left=r.position.x+56
	var top=r.position.y+19
	var w=r.size.x-112
	p.brush(Rect2(left,top,w-89,61),info.title,43,INK,0)
	p.panels._seal(p,Vector2(left+w-35,top+35),35,STAMPS[info.step])
	p.line(Vector2(left,top+68),Vector2(left+w-93,top+68),Color("9c54299a"),1.5)
	p.diamond(Vector2(left+w-93,top+68),4.,RED)
	p.wrap(Rect2(left,top+80,w,r.size.y-129),info.text,28,INK)

static func _sign(p,opt:Dictionary,index:int,count:int):
	var r=SIGN
	if count==1:
		r.position.y=646
		r.size.y=112
	else:
		r.size.y=(LETTER.size.y-14*(count-1))/count
		r.position.y+=index*(r.size.y+14)
	var enabled=opt.get("enabled",true)
	var focus=enabled and p.overlay_index==index
	var paint=(RED if focus else JADE) if enabled else Color("4c4441")
	if enabled and p.hover(r):paint=paint.lightened(.10)
	var edge=BRASS if enabled else Color("b1a595")
	var text=IVORY if enabled else Color("d7c9b6")
	var y=r.get_center().y
	var x=r.position.x
	var points=PackedVector2Array([Vector2(x+16,r.position.y),Vector2(r.end.x,r.position.y),
		Vector2(r.end.x-10,y),r.end,Vector2(x+16,r.end.y),Vector2(x,y)])
	p.poly(Transform2D(0,Vector2(1,6))*points,Color("0f0b109c"))
	p.poly(points,paint)
	for sign_y in [-1,1]:
		var h=y+sign_y*(r.size.y*.5-6)
		p.line(Vector2(x+22,h),Vector2(r.end.x-14,h),edge,2. if focus else 1.3)
	var badge=Vector2(x+47,y)
	p.dot(badge,20,Color("160f1a61"))
	p.draw_arc(badge,20,0,TAU,32,edge,1.7,true)
	p.txt(Rect2(badge-Vector2(16,17),Vector2(32,34)),str(index+1),24,text,1,true)
	var has_desc=not opt.desc.is_empty()
	var column=x+86
	var width=r.size.x-134
	p.brush(Rect2(column,y-(39 if has_desc else 25),width,44 if has_desc else 50),opt.label,32 if has_desc else 36,text,0)
	if has_desc:p.txt(Rect2(column,y+4,width,33),opt.desc,23,edge,0)
	if enabled:p.panels.atlas._chevron(p,Vector2(r.end.x-34,y),10.,edge)
	p.hit(r,"choose",index,enabled)

static func choice(p,info:Dictionary):
	var n=info.options.size()
	_morning(p,info.step)
	p.panels.atlas._header(p,"鲸落邮局",info.subtitle)
	_note(p,info,n==1)
	for i in n:_sign(p,info.options[i],i,n)
	var hint="按回车继续" if n==1 else "数字键选择   回车确认"
	p.txt(Rect2(SIGN.position.x,781 if n==1 else 858,SIGN.size.x,39),hint,22,IVORY)
