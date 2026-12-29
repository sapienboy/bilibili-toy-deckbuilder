extends RefCounted
## A short title sequence runs outside turn resolution. The battlefield and
## the cut-in use the same actor silhouette, palette and eye landmarks.
const Sanctum=preload("res://scripts/sanctum.gd")
const Ascension=preload("res://scripts/ascension.gd")
const Plates=preload("res://scripts/boss_plates.gd")
const INK=Color("#050d1c")
const DEEP=Color("#111121")
const PEARL=Color("#fff3d6")
const GOLD=Color("#ffd28b")
const VERMILION=Color("#ff754e")
const SEA_NAMES=["回信港","折帆集","倒悬戏台","无昼钟庭","鲸骨星海","归墟龙门"]
const CHAPTERS=["第一章","第二章","第三章"]
const ENTRANCE=1.46
const CHANGE=1.04
const DELAY=.49
# Eye landmarks measured against the 300 x 300 stamp proofs. A second
# landmark lights the other eye on symmetric masks only.
const FIGURES={
	11:["长堤守夜人","#76ede2",Vector2(66,164),Vector2(102,165)],
	12:["折帆的焚风","#ffd757",Vector2(94,123)],
	13:["无弦戏台之主","#ff82af",Vector2(119,76)],
	14:["不眠的报时人","#f3be67",Vector2(103,100)],
	15:["深海守星者","#7ceafe",Vector2(59,131)],
	16:["万潮尽处","#ffbd66",Vector2(82,80)],
	100:["收声的巨口","#8effeb",Vector2(64,163),Vector2(104,163)],
	101:["寂潮执铃人","#ff935a",Vector2(68,167),Vector2(103,169)],
	102:["逐日者","#ffce55",Vector2(105,132)],
	103:["霜刃裁云师","#cea0ff",Vector2(104,133)],
	104:["朝暮两副脸","#fd785e",Vector2(119,84)],
	105:["替亡人织梦","#a7d6fa",Vector2(118,86)],
	106:["沉砂大匠","#f4b45e",Vector2(108,125)],
	107:["昨日的审判者","#80e3f1",Vector2(107,123)],
	108:["沉船之母","#ff6647",Vector2(65,133)],
	109:["星眠引渡人","#9de8ff",Vector2(58,127)],
	110:["锁海冰君","#9bdfff",Vector2(83,85)],
	111:["千灯长明主","#ff8345",Vector2(81,84)],
	112:["替人押住明日的铜印","#ffbc78",Vector2(68,113)]
}
var _sanctum=Sanctum.new()
var _ascension=Ascension.new()
var _starts=-1.0
var _ends=-1.0
var _changing=false
var _who=-1
var _halo:GradientTexture2D

func enter(s:Dictionary,now:float,motion:bool):
	_who=int(s.enemy)
	_changing=false
	_starts=-1.0
	_ends=-1.0
	if not FIGURES.has(_who):return
	if not motion or s.outcome!="" or int(s.phase)>1:return
	# A resumed fight that already has a move on record opens on the board.
	if int(s.turn)>1 or int(s.get("plays",0))!=0 or s.get("art_used",false):return
	_starts=now
	_ends=now+ENTRANCE

func phase(s:Dictionary,now:float,counter_time:float=-1.,after_fall:float=-1.):
	if not FIGURES.has(int(s.enemy)) or s.outcome!="":return
	_who=int(s.enemy)
	_changing=true
	# Give a returning hit 45 ms on the old body. Borrow this interval
	# from the title, keeping the same endpoint for the next decision.
	_starts=maxf(after_fall,now+maxf(DELAY,counter_time+.045))
	_ends=maxf(now+DELAY,after_fall)+CHANGE

func active(now:float)->bool:
	return _starts>=0 and now>=_starts and now<_ends

func skip(now:float)->bool:
	if _starts<0 or now>=_ends:return false
	_starts=-1.0
	_ends=-1.0
	return true

func prior_form(now:float)->bool:
	return _changing and _starts>=0 and now<_starts

func backdrop(p,r:Rect2,s:Dictionary,map_id:int,lit_stage:bool=false)->bool:
	if int(s.enemy)==112:
		if not lit_stage:p.scene_art(r,6)
		return true
	if Sanctum.INKS.has(int(s.enemy)):
		_sanctum.paint(p,r,s,lit_stage)
		return true
	p.scene_art(r,map_id)
	return false

func _tone(id:int,second:bool)->Color:
	var color=Color(FIGURES[id][1])
	return color.lerp(VERMILION,.32) if second else color

func _shine(p,at:Vector2,r:float,ink:Color,k:float):
	if k<.015 or r<1:return
	if _halo==null:
		var gradient=Gradient.new()
		gradient.offsets=PackedFloat32Array([0,.17,.43,.65,1])
		gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.91),Color(1,1,1,.52),Color(1,1,1,.22),Color(1,1,1,0)])
		_halo=GradientTexture2D.new()
		_halo.width=168
		_halo.height=168
		_halo.fill=GradientTexture2D.FILL_RADIAL
		_halo.fill_from=Vector2(.5,.5)
		_halo.fill_to=Vector2(.5,0)
		_halo.gradient=gradient
	p.draw_texture_rect(_halo,Rect2(at-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(ink,k))

func _gleam(p,at:Vector2,r:float,ink:Color,light:float):
	if r<1.1 or light<.04:return
	_shine(p,at,r*.82,ink,light*.85)
	var axis=Vector2(r,-r*.057)
	var vertical=Vector2(0,r*.164)
	p.poly(PackedVector2Array([at-axis,at-vertical,at+axis,at+vertical]),Color(ink,light*.66))
	p.line(at-axis*.64,at+axis*.64,Color(PEARL,light),maxf(1.1,r*.046))
	p.dot(at,r*.074,Color(Color.WHITE,light))

func _eyes(p,r:Rect2,id:int,second:bool,pulse:float):
	var tone=_tone(id,second)
	var phase=2 if second else 1
	if id==112 or (id==14 and not second):return
	if Plates.available(id,phase):
		# The artist's features remain intact. Only existing highlights on
		# the creature's eye catch the lantern. No white dot over human masks.
		var model=Plates.marks(id,phase)
		if not p._motion or model.size()<4 or Plates.sea(id) in [2,3]:return
		var glow=.11*pow(maxf(0.,cos(1.68*p.t+id*.63)),8)+.23*pulse
		if glow<.018:return
		var at=r.position+r.size*model[3]/300.
		var width=r.size.x*(.013 if Plates.sea(id)==0 else .018)
		_shine(p,at,width,tone.lerp(PEARL,.58),glow)
		return
	var info=FIGURES[id]
	var time=float(p.t) if p._motion else 0.0
	var flash=pow(clampf(cos(1.72*time+id*.63),0,1),10)
	var strength=maxf(pulse,.15+flash*.49+(.23 if second else 0))
	if not p._motion:strength=.23 if second else .07
	var width=r.size.x*(.071 if second else .054)
	if second and Ascension.EYES.has(id):
		var at=r.position+r.size*_ascension.EYES[id]/720.0
		_gleam(p,at,width*(1+strength*.65),tone,strength)
		return
	for i in range(2,info.size()):
		var point=r.position+r.size*info[i]/300.0
		_gleam(p,point,width*(1+strength*.65),tone,strength)

func actor(p,r:Rect2,s:Dictionary,pulse:float=0.0,brush=null):
	var id=int(s.enemy)
	var second=int(s.phase)>1 and not prior_form(float(p.t))
	var painter=brush if brush!=null else p
	var frame=2 if second else 1
	if id==112:
		if not Plates.paint(painter,r,id,int(s.phase)):push_error("Missing brass seal "+str(s.phase))
		if brush!=null and brush.has_method("finish_ink"):brush.finish_ink()
		return
	if Plates.dragon(p,painter,r,id,frame,s,pulse) or Plates.damaged(p,painter,r,id,frame,s):
		if brush!=null and brush.has_method("finish_ink"):brush.finish_ink()
		if not s.get("bowed",false):_eyes(p,r,id,second,pulse)
		return
	if second and Ascension.EYES.has(id):
		_ascension.paint(brush if brush!=null else p,r,id)
	elif brush!=null:p.enemy_art(r,id,brush)
	else:p.enemy_art(r,id)
	if brush!=null and brush.has_method("finish_ink"):brush.finish_ink()
	if not s.get("bowed",false):_eyes(p,r,id,second,pulse)

func elite(p,r:Rect2,foe:int,compact:bool=false):
	# A silver-inlaid rank crest behind the illustraton's shoulder, with
	# orbiting sparks. The sill stays below the health and intent controls.
	var mid=r.get_center()
	var d=r.size.x
	var c=[Color("#ffca73"),Color("#7ce9e1"),Color("#e4a3ed")][posmod(foe,3)]
	var time=float(p.t) if p._motion else 0.0
	_shine(p,mid,d*.64,c,.29)
	if compact:
		# A narrow pair of embroidered epaulettes leaves room for the allies.
		for side in [-1,1]:
			var tip=mid+Vector2(side*d*.419,-d*.22)
			for i in 3:
				var root=tip+Vector2(side*d*.023*i,i*d*.106)
				var end=root+Vector2(side*d*(.118-.012*i),-d*.163)
				var tail=root+Vector2(-side*d*.052,d*.105)
				p.poly(PackedVector2Array([tail,end,root+Vector2(side*d*.031,d*.048)]),Color(c,.95-i*.13))
				p.line(tail,end,Color(PEARL,.9),2.4)
			p.diamond(tip-Vector2(0,d*.104),7.4,INK)
			p.diamond(tip-Vector2(0,d*.104),5.1,c)
		return
	for side in [-1,1]:
		var n=Vector2(side,1)
		var a=mid+Vector2(d*.49,-d*.34)*n
		var b=mid+Vector2(d*.29,-d*.31)*n
		var tip=mid+Vector2(d*.16,-d*.49)*n
		var center=mid+Vector2(0,-d*.41)
		var joint=mid+Vector2(d*.51,d*.12)*n
		var foot=mid+Vector2(d*.14,d*.42)*n
		var path=PackedVector2Array([center,tip,b,a,joint,foot])
		p.draw_polyline(path,Color(INK,.83),9,true)
		p.draw_polyline(path,Color(c,.83),4.1,true)
		for j in 3:
			var start=joint+Vector2(side*(-.005-j*.015)*d,-d*(.07+j*.13))
			var end=start+Vector2(side*.118,-.156)*d
			var stem=start+Vector2(-side*.023,-.096)*d
			p.poly(PackedVector2Array([start,end,stem]),Color(c,.89-j*.13))
			p.line(start,end,Color(PEARL,.76),1.9)
		p.diamond(a,10,Color(INK,.9))
		p.diamond(a,6,c)
	if not p._motion:return
	for j in 9:
		var u=fposmod(j*.136+time*.24,1)
		var x=(1 if j%2==0 else -1)*(.48+.073*sin(j+u*5.6))
		var at=mid+Vector2(x,.47-u*.84)*d
		p.diamond(at,2.8+j%3,Color(c,sin(PI*u)*.78))

func second_crown(p,r:Rect2,s:Dictionary):
	# Variants without a replacement portrait gain a distinct animated crest.
	if int(s.phase)<2 or prior_form(p.t) or not FIGURES.has(int(s.enemy)):return
	var t=float(p.t) if p._motion else 0.0
	var ink=_tone(s.enemy,true)
	var base=int(s.base_enemy)
	var center=r.get_center()
	var d=r.size.x
	_shine(p,center,d*.68,ink,.30)
	if Plates.available(int(s.enemy),2):
		# The revealed silhouette already carries its own crown or mantle.
		# Keep the secondary cast of light on the stage behind it.
		_shine(p,center+Vector2(-.14,-.25)*d,d*.34,ink,.18+.047*sin(t*1.69))
		return
	var count=6 if int(s.enemy) in range(11,17) else 11
	for j in count:
		var f=j/float(count-1)
		var angle=-PI*1.12+f*PI*1.24
		var axis=Vector2.from_angle(angle)
		var across=axis.orthogonal()
		var lift=sin(t*2.2+j*.79+s.enemy)
		var length=d*(.077+.026*lift+.067*(1-absf(f-.5)*2))
		var root=center+axis*d*.409
		var hit=root+axis*length+across*d*.05
		var hollow=root+axis*length*.46
		var flank=across*length*.24
		match base:
			11:
				p.draw_arc(root,length*.42,-1.03,PI*1.21,21,Color(ink,.77),2.4,true)
				p.diamond(hit,length*.12,PEARL)
			12,16:
				p.poly(PackedVector2Array([root,hit,hollow+flank]),Color(ink,.83))
				p.line(root,hit,Color(PEARL,.77),2.1)
			13:
				p.line(root,hit,Color(ink,.79),1.7)
				p.diamond(hit,6.6,ink)
				p.dot(hit,2,PEARL)
			14:
				p.draw_polyline(PackedVector2Array([root,hollow+flank,hit,hollow-flank,root]),Color(ink,.88),2.7,true)
				p.dot(hollow,3.1,PEARL)
			15:_gleam(p,hit,12+4*lift,ink,.87)

func _rule(p,at:Vector2,w:float,tone:Color):
	var half=w*.5
	for side in [-1,1]:
		var tip=at+Vector2(side*half,0)
		p.line(at+Vector2(side*17,0),tip,Color(tone,.65),1.7)
		p.diamond(tip,4.4,tone)
		p.diamond(at+Vector2(side*17,0),3.5,tone)
	p.diamond(at,8.5,tone)
	p.diamond(at,4.4,INK)

func _wash(p,rect:Rect2,tone:Color,alpha:float,track:float):
	var x=rect.position.x
	var y=rect.position.y
	var w=rect.size.x
	var h=rect.size.y
	for j in 17:
		var ink=INK if j%4 else DEEP
		var factor=(.51+j*.037)*alpha
		var progress=clampf(track*1.36-(j%6)*.063,.07,1)
		var spread=29*sin(j*133.91)
		var left=x+12+spread
		var right=x+w*progress+36*cos(j*32.79)
		var row=y+j*h/17
		p.line(Vector2(left,row+19),Vector2(right,row-15),Color(ink,factor),h*.113)
	for i in 4:
		var end=Vector2(x+w-56+17*i,y+h-35-i*4)
		p.line(end-Vector2(144,0),end,Color(tone,.41*alpha),1.45)

func _seal(p,at:Vector2,second:bool,r:float,stamp:String=""):
	var ink=Color("#993726") if not second else Color("#bc2d18")
	var bounds=Rect2(at-Vector2(r*.69,r*1.17),Vector2(r*1.38,r*2.34))
	p.draw_rect(bounds,ink)
	p.draw_rect(bounds.grow(-3.8),Color("#ffeaba"),false,1.8)
	for i in 2:
		var ch=stamp[i] if stamp.length()==2 else (["觉","醒"][i] if second else ["首","领"][i])
		p.brush(Rect2(bounds.position+Vector2(4,4+i*(r*1.05)),Vector2(bounds.size.x-8,r*1.07)),ch,r*.91,PEARL)

func _motif(p,box:Rect2,base:int,ink:Color,u:float,second:bool):
	# A different moving piece of theatre for each coast, behind the full pose.
	var center=box.get_center()
	var edge=box.size.x
	var speed=u*(1.6 if second else 1)
	var radius=edge*(.467+sin(u*PI)*.027)
	_shine(p,center,edge*.735,ink,.57 if second else .41)
	match base:
		11:
			for j in 4:
				var z=fposmod(speed*1.92+j*.25,1)
				var d=radius*(.61+.55*z)
				var c=Color(ink,.72-z*.59)
				p.draw_arc(center,d,-1.04,1.02,53,c,5-z*3,true)
				p.draw_arc(center,d,PI-1.04,PI+1.02,53,c,5-z*3,true)
			for j in 12:
				var v=Vector2.from_angle(j*TAU/12+speed*.047)
				var a=center+v*radius
				p.diamond(a,8,ink)
				p.dot(a,3.5,PEARL)
		12:
			for j in 20:
				var v=Vector2.from_angle(j*TAU/20+speed*.42)
				var a=center+v*radius*.86
				var b=center+v*radius*(1+.17*sin(j*34.1+u*4))+v.orthogonal()*45
				var bend=a.lerp(b,.48)+v.orthogonal()*15
				p.poly(PackedVector2Array([a,bend,b]),Color(ink,.54))
				p.line(a,b,Color(GOLD,.74),2.7)
		13:
			for j in 9:
				var x=center.x+edge*(j/8.0-.5)
				var high=Vector2(x,center.y-edge*.54)
				var low=high+Vector2(13*sin(speed*7+j),edge*(.56+.34*cos(j*7.111+u)))
				p.line(high,low,Color(ink,.61),2.1)
				p.diamond(low,12.2,ink)
				p.diamond(low,6.7,PEARL)
				p.line(low,low+Vector2(0,36),Color(VERMILION,.77),4)
		112:
			# Two impressions pulled apart like the damp pages of a ledger.
			for j in 2:
				var shade=Color(ink,.78 if j==0 else .46)
				var size=radius*(1.03+j*.064)
				var angle=-.11+.045*j+sin(speed*.4)*.018
				var a=Vector2.from_angle(angle)*size
				var b=a.orthogonal()
				for k in [-1,1]:
					var hinge=center+a*k-b
					var hinge2=center-a*k+b
					p.line(hinge,hinge-a*k*.38,shade,2.+j)
					p.line(hinge,hinge+b*.38,shade,2.+j)
					p.line(hinge2,hinge2+a*k*.38,shade,2.+j)
					p.line(hinge2,hinge2-b*.38,shade,2.+j)
		14:
			for j in 48:
				var dir=Vector2.from_angle(TAU*j/48+speed*.18)
				var a=center+dir*(radius-5)
				var b=a-dir*(30 if j%4==0 else 12)
				p.line(a,b,Color(ink,.79),4.2 if j%4==0 else 2)
			for j in 2:
				var angle=speed*(1 if j==1 else -.36)+j*2.18
				var dir=Vector2.from_angle(angle)
				var tip=center+dir*(radius-18)
				p.line(center,tip,Color(GOLD,.59),4.3)
				p.diamond(tip,12,PEARL)
		15:
			var prev=center
			for j in 14:
				var dir=Vector2.from_angle(TAU*j/14+speed*.193)
				var spot=center+dir*radius*(1+.103*sin(j*11.3+speed))
				if j>0:p.line(prev,spot,Color(ink,.6),1.87)
				_gleam(p,spot,20+8*cos(j+speed*4),ink,.88)
				prev=spot
		16:
			for j in 22:
				var a=(j+u)*TAU/22+speed*.23
				var eye=center+Vector2.from_angle(a)*radius*.88
				var tip=center+Vector2.from_angle(a-.32)*radius*1.07
				var joint=center+Vector2.from_angle(a-.14)*radius
				p.poly(PackedVector2Array([eye,joint,tip]),Color(ink,.53))
				p.line(eye,joint,Color(GOLD,.83),2.5)
	for i in 33:
		var f=fposmod(speed*.76+i*.34483,1)
		var x=center.x+sin(i*2.398+f*.57)*radius*1.12
		var y=center.y+radius*(.94-1.93*f)
		var at=Vector2(x,y)
		var c=Color(ink,sin(f*PI)*.77)
		if i%3:p.dot(at,2+i%4,c)
		else:p.line(at,at+Vector2(-8.0,17.0),c,2.35)

# The guide describes an intact boss. The cut-in knows what survived.
# Slot 0 still carries the leader's intent when a part has the aim lock.
func _awakening(s:Dictionary,normal:String)->String:
	var actors=s.get("targets",[])
	if actors.size()!=3 or s.enemy not in range(11,17):return normal
	var first=not actors[1].get("alive",true)
	var second=not actors[2].get("alive",true)
	if not first and not second:return normal
	match s.enemy:
		11,13:
			# Shield left on the bell, or the exact mask colours for this turn.
			return actors[0].trait
		12:
			return "打出%d种花色可打断俯冲。"%s.wind_goal+("刃羽每段少3伤。" if second else "")
		14:
			var dial="目标按3、2、4张轮换。"
			if first and second:dial+="\n"
			if second:dial+="差一张也减10攻。"
			if first:dial+="超出不加攻。"
			return dial
		15:
			var stars="至多蓄1星。" if first else "当前%d星。"%s.stars
			return stars+("下轮吞星，每星加2攻。" if second else "下轮吞星，清空即可打断。")
		16:
			if first:return "每轮首张禁色免罚，此后每张加%d攻。"%(3 if second else 7)
			return "龙珠已碎，每张禁色只加3攻。"
	return normal

func performance(p,s:Dictionary,map_id:int):
	var tall=p.portrait
	var now=float(p.t)
	var age=now-_starts
	var second=_changing
	var life=_ends-_starts
	var f=clampf(age/life,0,1)
	var reveal=1.0-pow(1.0-clampf(f*4.3,0,1),3)
	var closing=clampf((f-.899)/.101,0,1)
	var id=int(s.enemy)
	var base=int(s.get("base_enemy",p.book.chapter_boss(id)))
	var chapter=clampi(int(p.v.d.get("chapter",1))-1,0,2)
	var item=p.book.enemy(id)
	var ink=_tone(id,second)
	var all=Rect2(0,0,p.w,p.h)
	p.draw_rect(all,INK)
	var field=Rect2(0,114,p.w,765) if tall else Rect2(0,161,p.w,504)
	backdrop(p,field,s,map_id)
	p.shade(Rect2(field.position,Vector2(p.w,138)),INK,Color(INK,0))
	p.shade(Rect2(0,field.end.y-149,p.w,149),Color(INK,0),INK)
	p.draw_rect(all,Color(DEEP,.49 if second else .36))
	p.shade(all,Color(INK,.28 if tall else .94),Color(INK,.18),not tall)
	var size=652.0 if tall else 655.0
	var pos=Vector2(450,476) if tall else Vector2(1185,435)
	pos.x+=(1-reveal)*44
	pos.y+=(1-reveal)*21+5*sin(f*PI)
	# Only a small dolly on the whole, unwarped cutout.
	size*=.922+.068*reveal+.035*f
	var actor_box=Rect2(pos-Vector2.ONE*size*.5,Vector2.ONE*size)
	_motif(p,actor_box,112 if id==112 else base,ink,f,second)
	actor(p,actor_box,s,clampf(1.0-absf(f-.47)*3.4,.12,1.0))
	var tx=450.0 if tall else 421.0
	var copy_y=(887.0 if tall else 216.0)+(1.0-reveal)*20.0
	var w=716.0
	_wash(p,Rect2(tx-w*.5-13,copy_y+54,w+26,225),ink,.62,reveal)
	var heading="第四章    /    水下邮局" if id==112 else CHAPTERS[chapter]+"    /    "+SEA_NAMES[base-11]
	p.txt(Rect2(tx-w*.5,copy_y-83,w,53),heading,34 if tall else 29,ink,1,true)
	_rule(p,Rect2(tx-242,copy_y-17,484,7).get_center(),484,ink)
	var title=FIGURES[id][0]
	if id==112:title=["替人押住明日的铜印","被涂掉的第七条","还差一个手印"][int(s.phase)-1]
	p.brush(Rect2(tx-w*.5,copy_y+7,w,66),title,49 if tall else 45,GOLD)
	var name_w=568.0
	var name_box=Rect2(tx-name_w*.5-23,copy_y+76,name_w,142)
	p.brush(Rect2(name_box.position+Vector2(4,7),name_box.size),item.name,122,INK)
	p.brush(name_box,item.name,122,PEARL)
	var stamp=["一幕","二幕","三幕"][int(s.phase)-1] if id==112 else ""
	_seal(p,Vector2(name_box.end.x+49,copy_y+147),second,39,stamp)
	var skill=preload("res://scripts/day_seal.gd").STEPS[int(s.phase)-1] if id==112 else str(item.get("skill",""))
	var lore="觉醒   /   "+skill if second else "招式   /   "+skill
	if id==112:lore=["铜爪","旧墨","手印"][int(s.phase)-1]+"    /    "+skill
	p.txt(Rect2(tx-w*.5,copy_y+239,w,53),lore,34 if tall else 29,ink,1,true)
	var warning=_awakening(s,item.phase2) if second else str(item.get("counter",item.trait))
	if id==112:warning=str(s.get("mechanic",item.trait))
	p.wrap(Rect2(tx-w*.5+19,copy_y+302,w-38,125),warning,34 if tall else 29,PEARL,1)
	for y in [32,p.h-32]:
		p.line(Vector2(36,y),Vector2(p.w-36,y),Color(ink,.59),1.7)
		p.diamond(Vector2(36,y),5,ink)
		p.diamond(Vector2(p.w-36,y),5,ink)
	var hint="点按或按键跳过"
	p.txt(Rect2(0,p.h-121,p.w,61),hint,29 if tall else 23,Color(PEARL,.88))
	var start=Vector2(p.w*.5-145,p.h-56)
	p.line(start,start+Vector2(290,0),Color(ink,.37),1.9)
	p.line(start,start+Vector2(maxf(1,f*290.0),0),ink,3.3)
	var dim=maxf((1.0-reveal)*.96,closing*.82)
	if dim>0:p.draw_rect(all,Color(INK,dim))
