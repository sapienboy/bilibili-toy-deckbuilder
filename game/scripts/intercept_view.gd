extends RefCounted
## The incoming seal shares the stamp rail. Normal turns keep the hand and
## keyboard unchanged. Choosing a recipient never consumes a card action.
const PAPER=Color("ffedc4")
const GOLD=Color("f4c57c")
const NIGHT=Color("081623")
const RUBY=Color("9b3528")
const TIDE=Color("87dac9")
const SMOKE=Color("9faeae")
var armed=false
var dragging=false
var proposal=-1
var sent_at=-8.
var sent_to=-1
var sent_mouse=Vector2(-9999.,-9999.)
var from=Vector2.ZERO
var to=Vector2.ZERO
var imprint=-1
const SEAL_COLOR=[Color("a5392c"),Color("1b6b64"),Color("634487")]

func cancel():
	armed=false
	dragging=false
	proposal=-1

func recipient(s:Dictionary)->int:
	if proposal>=0 and proposal<s.targets.size() and s.targets[proposal].alive:
		return proposal
	return s.target

func active()->bool:
	return armed or dragging

func reset():
	cancel()
	sent_at=-8.
	imprint=-1

func available(s:Dictionary)->bool:
	var mail=s.get("intercept",{})
	return not mail.is_empty() and not mail.used and s.outcome==""

func badge(p,s:Dictionary,tall:bool,top:float)->bool:
	if not available(s):return false
	var r=Rect2(186,top+9,136,76) if tall else Rect2(7,top+4,86,42)
	var center=r.get_center()
	var focus=active() or p.hover(r)
	var ink=Color("ffeaad") if focus or s.intercept.can_send else Color("d6ad73")
	var pos=center-Vector2(40 if tall else 29,0)
	var beat=sin(p.t*3.) if p._motion and not active() else 0.
	p.box(r,SEAL_COLOR[s.intercept.suit].lightened(.12 if focus else 0.),ink,5,1.6)
	p.box(r.grow(-4.),Color.TRANSPARENT,Color(GOLD,.42),3,1.)
	p.cards.stamp(p,pos+Vector2(3,-beat*1.2),27 if tall else 13,s.intercept.suit)
	p.txt(Rect2(center.x-(19 if tall else 11),r.position.y,74 if tall else 49,r.size.y),"收起" if armed else "截信",28 if tall else 20,PAPER,1,true)
	if s.intercept.can_send and not focus:
		p.diamond(Vector2(r.end.x-6.,r.position.y+6.),4.8+beat,GOLD)
	p.hit(r,"intercept")
	return true

func home(p,state:Dictionary)->Rect2:
	return p._reply_zones(state)[0]

func point(p,state:Dictionary,slot:int)->Vector2:
	if slot<0:return home(p,state).get_center()
	var units=p.board._aim.slots
	if slot>=units.size():return Vector2(p.w*.77,468 if p.portrait else 354)
	return p.board._aim.destination(slot,units[slot].rect.get_center())

func drop(p,at:Vector2,hit:Array)->int:
	if not hit.is_empty():
		match hit[1]:
			"aim","intent","intercept_to":return int(hit[2])
			"intercept_keep":return -1
	if home(p,p.fight.view()).has_point(at):return -1
	return -2

func fired(p,old:Dictionary,destination:int):
	sent_at=p.t
	sent_to=destination
	sent_mouse=p.mouse
	from=point(p,old,old.intercept.source)
	to=point(p,old,destination)
	imprint=old.intercept.suit
	cancel()

func impact_focus(p)->int:
	if not p._motion or sent_to<0 or p.t-sent_at>.44:return -1
	if not p._touch_mode and sent_mouse.distance_squared_to(p.mouse)>16.:
		sent_to=-2
		return -1
	return sent_to

func _packet(p,at:Vector2,width:float,dye:Color,alpha:float=1.):
	var half=Vector2(width*.50,width*.326)
	var r=Rect2(at-half,2.*half)
	p.box(r,Color(PAPER,alpha),Color(NIGHT,alpha),4,2)
	p.line(r.position+Vector2(1,2),at+Vector2(0,4),Color("816047",alpha),2)
	p.line(Vector2(r.end.x-1,r.position.y+2),at+Vector2(0,4),Color("816047",alpha),2)
	p.dot(at+Vector2(0,4),width*.134,Color(dye,alpha))
	p.draw_arc(at+Vector2(0,4),width*.092,0,TAU,16,Color(GOLD,alpha),1.4,true)

func flight(p):
	var age=p.t-sent_at
	if not p._motion or age<0. or age>.66:return
	var ink=TIDE if sent_to==-1 else GOLD
	var f=clampf(age/.24,0.,1.)
	var a=from
	var b=to
	var offset=Vector2(100 if a.distance_to(b)<100 else 0,-106 if p.portrait else -82)
	for j in 12:
		var u=maxf(0.,f-.019*j)
		var q=a.lerp(b,u)+offset*sin(PI*u)
		p.dot(q,(12.-j)*.64,Color(ink,(1.-age/.66)*.75))
	if f<1.:
		_packet(p,a.lerp(b,f)+offset*sin(PI*f),64.,SEAL_COLOR[imprint])
		return
	var k=(age-.24)/.42
	for i in range(8):
		var dir=Vector2.from_angle(i*TAU/8)
		p.line(b+dir*(16.+k*56.),b+dir*(28.+k*67.),Color(ink,1.-k),3.)
	p.draw_arc(b,18.+k*86.,0,TAU,56,Color(ink,1.-k),3.,true)
	if sent_to==-1:
		var pos=b-Vector2(0,56+24*k)
		p.cards.stamp(p,pos,(24. if p.portrait else 19.)*(1.-k*.75),imprint)

func _choice(p,r:Rect2,head:String,text:String,flag:bool,hot:bool,ink:Color,key:String,arg:int):
	var tall=p.portrait
	var front=ink if flag else SMOKE
	var focus=flag and (hot or (not p._touch_mode and not dragging and p.hover(r)))
	var face=r.grow(-2.)
	var tint=Color("16363d") if key=="intercept_keep" else Color("3b2c29")
	p.box(face,tint.lightened(.10 if focus else 0.) if flag else Color("152632"),Color(front,1. if focus else .56),6,2.)
	var line_y=face.position.y+face.size.y*.47
	for edge in [face.position.x+8,face.end.x-8]:
		var center=Vector2(edge,line_y)
		p.diamond(center,4.5,front)
		p.line(center,Vector2(lerpf(edge,face.get_center().x,.92),line_y),Color(front,.36),1.2)
	p.txt(Rect2(r.position+Vector2(10,5),Vector2(r.size.x-20,r.size.y*.39)),head,29 if tall else 25,front,1,true)
	p.wrap(Rect2(r.position+Vector2(14,r.size.y*.47),Vector2(r.size.x-28,r.size.y*.49)),text,26 if tall else 21,PAPER if flag else SMOKE,1)
	p.hit(r,key,arg,flag)

func _set_name(stamps:Array,suit:int)->String:
	if stamps.size()!=2:return ""
	if stamps[0]!=stamps[1] and suit not in stamps:return "截击"
	var major=stamps[0] if stamps[0]==stamps[1] else suit
	return ("纯" if stamps[0]==suit and stamps[1]==suit else "")+["刃邮","潮邮","星邮"][major]

func paint(p,s:Dictionary):
	if not available(s):
		cancel()
		return
	if not active():return
	# Keep the current target and both anatomical weak points accessible.
	var front=[]
	for h in p.hits:
		if h[1] in ["aim","intent","intercept"]:front.append(h)
	p.hits=front
	var tall=p.portrait
	var letter=s.intercept
	var area=home(p,s)
	p.hit(area,"intercept_keep",-1,letter.can_keep)
	var pos=p.finger_pos if dragging else p.mouse
	var self_focus=(dragging or not p._touch_mode) and area.has_point(pos)
	var target=recipient(s)
	var over_enemy=p.aim_hover==target and not self_focus
	var name=s.targets[target].name if not s.targets.is_empty() else p.book.enemy(s.enemy).name
	var at=area.get_center()
	var radius=area.size.x*.40
	for j in 4:
		var start=j*PI*.5+.34
		p.draw_arc(at,radius,start,start+.89,18,Color(TIDE if letter.can_keep else SMOKE,1. if self_focus else .59),4.,true)
	var field=Rect2(0,957,p.w,643) if tall else Rect2(0,634,p.w,266)
	p.draw_rect(field,Color("04101ce9"))
	var paper=Rect2(44,1010,812,422) if tall else Rect2(357,647,886,229)
	p.box(paper,Color("102639fd"),GOLD,12,2.)
	p.box(paper.grow(-6),Color.TRANSPARENT,Color(GOLD,.37),8,1.)
	var x=paper.position.x+22.
	var y=paper.position.y+12.
	var width=paper.size.x-44.
	var seal=p.SUITS[letter.suit]
	var amount=str(letter.amount)
	var theft={"armor":"卸"+amount+"盾","flurry":"截末击"+amount+"伤","strike":"减"+amount+"伤"}.get(letter.kind,"")
	var caption=letter.source_name+"  ·  "+{"armor":"护甲","flurry":"连击","strike":"重击"}.get(letter.kind,"")
	var header=Rect2(x,y,width,75 if tall else 48)
	p.brush(header,caption,39 if tall else 34,PAPER)
	var dx=minf(width*.39,p._width(caption,36)*.54+45)
	for sign_x in [-1.,1.]:
		var head_at=header.get_center()+Vector2(dx*sign_x,0)
		p.diamond(head_at,5.,GOLD)
		p.line(head_at,header.get_center()+Vector2(width*.47*sign_x,0),Color(GOLD,.45),1.2)
	var start=y+(91 if tall else 53)
	var step=(width+16.)*.5
	var hr=180 if tall else 109
	var own="自拆  ·  付%d血盖%s戳"%[letter.price,seal] if letter.can_keep else "自拆  ·  血量不足"
	var alternate=letter.benefit if letter.can_keep else "至少要留下1点生命"
	var combo=_set_name(s.stamps,letter.suit)
	if letter.can_keep and combo!="":
		alternate+=("\n" if tall else "  ·  ")+combo
		if s.tide+1>=s.tide_max:alternate+="＋满潮"
	_choice(p,Rect2(x,start,step-16,hr),own,alternate,letter.can_keep,self_focus,TIDE,"intercept_keep",-1)
	var price="转投  ·  弃"+seal+"戳" if letter.can_send else "转投  ·  末戳需为"+seal
	var payoff=theft+("\n" if tall else "  →  ")+"对"+name+"穿盾"+amount+"伤"
	_choice(p,Rect2(x+step,start,step-16,hr),price,payoff,letter.can_send,over_enemy,GOLD,"intercept_to",target)
	var line=Rect2(x,start+hr+6,width,97 if tall else 40)
	var hint="轻点收起  ·  本轮首次集戳前可用"
	if not p._touch_mode and not tall:hint="首次集戳前   ·   R 自拆     Tab 换目标     回车转投     Esc 收起"
	p.txt(line,hint,27 if tall else 19,Color("c4dae2"))
	p.hit(line,"intercept_cancel")
	if dragging:
		var begin=point(p,s,letter.source)
		var direction=pos-begin
		if direction.length()>42:
			p.draw_dashed_line(begin,pos,Color(GOLD,.74),2.5,11.)
		_packet(p,pos-Vector2(0,29),61,SEAL_COLOR[letter.suit])
