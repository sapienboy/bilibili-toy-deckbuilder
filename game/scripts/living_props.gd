extends RefCounted
## Secondary motion around the rigid cutouts. Anchors are measured in the
## same 300-unit coordinates as the pose model. The actor brush supplies
## the body transform, so tassels, spray, clockwork and joints travel together.
const Rig=preload("res://scripts/combat_pose.gd")
const Plates=preload("res://scripts/boss_plates.gd")
const Shape=Rig.Shape
const GOLD=Color("ecb469")
const MILK=Color("fff0c8")
const INK=Color("361e2c")
const RUST=Color("a42e2c")
const SEA=Color("7ec8cb")
const BLUE=Color("1d485c")
const SKY=Color("c9e7ee")
const ROSE=Color("c692df")
const MINT=Color("a0ead9")
const EMBER=Color("ff9e44")
const PINS={
	0:Vector2(152,78),2:Vector2(266,230),17:Vector2(222,183),
	30:Vector2(70,83),31:Vector2(175,193),41:Vector2(242,199),
	9:Vector2(85,187),18:Vector2(56,147),23:Vector2(48,104),33:Vector2(81,181),
	1:Vector2(152,194),19:Vector2(188,138),32:Vector2(185,133),35:Vector2(214,94),
	12:Vector2(119,172),102:Vector2(118,166),103:Vector2(127,171)
}
const DRIFT={
	3:Vector2(136,130),24:Vector2(147,84),29:Vector2(156,90),
	37:Vector2(148,188),43:Vector2(107,116),47:Vector2(119,190)
}
const BARBS={
	4:[Vector2(106,165),Vector2(15,197)],21:[Vector2(62,150),Vector2(9,145)],
	26:[Vector2(81,170),Vector2(17,187)],34:[Vector2(158,140),Vector2(12,212)],
	40:[Vector2(78,121),Vector2(17,119)],44:[Vector2(23,46),Vector2(25,116)],
	8:[Vector2(72,168),Vector2(14,261)],38:[Vector2(117,43),Vector2(22,87)],
	46:[Vector2(115,173),Vector2(282,241)]
}

static func _trace(p,at:Vector2,end:Vector2,w:float,col:Color):
	p.line(at,end,Color(INK,.78),w+1.6)
	p.line(at,end,col,w)
	p.line(at,end,Color(MILK,.82),maxf(.76,w*.26))

# Beads swing as one pendulum, with the shorter thread behind the heavy knot.
static func bob(p,at:Vector2,length:float,angle:float,scale:float,c:Color,trim:Color=GOLD):
	var axis=Vector2(sin(angle),cos(angle))
	var cross=axis.orthogonal()
	var eye=at+axis*length
	var flare=scale*3.3
	_trace(p,at,eye,1.8*scale,c)
	p.dot(eye,4.7*scale,INK)
	p.dot(eye,3.8*scale,trim)
	p.dot(eye-cross*scale,1.7*scale,MILK)
	var tip=eye+axis*length*.65
	p.poly(PackedVector2Array([eye+axis*scale*3.,tip+cross*flare*1.35,tip+axis*2.,tip-cross*flare*1.15]),c)
	p.line(eye+axis*6.*scale,tip,Color(trim,.87),maxf(.94,1.16*scale))

static func _pulse(p,at:Vector2,axis:Vector2,z:float,u:float,ink:Color):
	var tail=at+axis*z*(4.+u*6.)
	var cross=axis.orthogonal()
	p.line(tail-cross*z,tail+cross*z,ink,maxf(1.,z*1.9))
	p.line(at,tail,Color(ink,.60),maxf(.76,z))

static func _crank(p,at:Vector2,angle:float,r:float,alpha:float):
	p.draw_arc(at,r,0,TAU,24,Color(INK,alpha*.86),maxf(.9,r*.12),true)
	p.draw_arc(at,r*.88,0,TAU,24,Color(GOLD,alpha),maxf(.86,r*.19),true)
	for i in 6:
		var line=Vector2.from_angle(angle+i*PI/3.)*r
		p.line(at+line*.58,at+line*1.15,Color(GOLD,alpha),maxf(1.,r*.21))
		p.dot(at+line*.84,maxf(.76,r*.081),Color(MILK,alpha))

static func _wake(p,points:Array,delay:float,scale:float,c:Color):
	for i in 3:
		var u=fposmod(delay*.235+.33*i,1.)
		var start=points[i]+scale*Vector2(35*u,7.*sin(i+u*5))
		p.line(start,start+Vector2((8+21*u)*scale,-4.*scale),Color(c,sin(u*PI)*.57),maxf(.8,1.74*scale))

static func behind(p,frame:Dictionary,id:int):
	if Plates.available(id,frame.get("phase",1)):return
	var r=frame.box
	var z=frame.scale
	var drive=frame.beat.y
	var wind=frame.wave
	var lag=sin(wind-.70)
	var accent=drive*.55+frame.beat.x*.21
	match frame.family:
		Shape.WING:
			# Loose quills flex from their root rather than scaling an atlas wing.
			var at=Rig.mark(r,Vector2(181,114) if id not in [1,19] else Vector2(136,170))
			for j in 3:
				var span=(97.-15.*j)*z
				var angle=-.91+.31*j+.14*sin(wind*1.59-.46*j)-accent*.66
				var axis=Vector2.from_angle(angle)
				var c=axis.orthogonal()*z*(5.9-j*.83)
				var end=at+axis*span
				var base=at+axis*.46*span
				var hue=ROSE if id in [35,103] else (SEA if id==19 else GOLD)
				p.poly(PackedVector2Array([at,end-axis*span*.24-c,end,base+c]),Color(hue,.88))
				p.line(base,end,Color(MILK,.87),z*1.5)
		Shape.FISH,Shape.RAY:
			var points=[]
			for i in 3:points.append(Rig.mark(r,Vector2(228+i*10,112+i*38)))
			_wake(p,points,wind,z,ROSE if id in [42,109] else SKY)
		Shape.FOX:
			for i in 3:
				var at=Rig.mark(r,Vector2(161+i*24,132-i*16))
				var tip=at+Vector2(58.+7.*i+lag*7.,-37.+18.*sin(1.55*wind+i))*z
				p.poly(PackedVector2Array([at,at.lerp(tip,.53)+Vector2(0,21)*z,tip,at.lerp(tip,.46)-Vector2(12,10)*z]),Color(EMBER,.55))
				p.line(at,tip,Color(MILK,.39),z*2.1)
		Shape.SERPENT:
			for i in 2:
				var u=fposmod(wind*.18+i*.49,1.)
				var at=Rig.mark(r,Vector2(221+24*u,93+57*i-29*u))
				p.draw_arc(at,(19+30*u)*z,-.61,1.35,21,Color(SKY,.41*sin(PI*u)),z*2.5,true)
		Shape.DANCER:
			var at=Rig.mark(r,Vector2(156,133))
			for i in 3:
				var tail=Rig.mark(r,Vector2(252+12*i,128+31*i+lag*15))
				var ctrl=at.lerp(tail,.45)+Vector2(11,-63+49*sin(wind-i))*z
				var prev=at
				for k in 10:
					var pt=at.bezier_interpolate(ctrl,ctrl+Vector2(64,18)*z,tail,(k+1.)/10.)
					p.line(prev,pt,Color(GOLD if i==0 else ROSE,.71),z*(1.+.9*i))
					prev=pt

static func _keeper(brush,p,frame:Dictionary,id:int,phase:int):
	var model=Plates.marks(id,phase)
	if model.is_empty():return
	var r=frame.box
	var z=frame.scale
	var time=frame.wave
	var surge=frame.beat.y
	var u=sin(time-.27)*.5+.5
	var hand=Rig.mark(r,model[0])
	var focus=Rig.mark(r,model[2])
	var bits=frame.get("broken",0)
	match Plates.sea(id):
		0:
			# Reflected lantern light sweeps along the real bronze hammer
			# and upper pincer. Both move with the carapace.
			if Plates.Wear.attached(bits,1):brush._glow(p,focus,21*z,GOLD,.11+.15*u+.24*surge)
			if Plates.Wear.attached(bits,2):
				var moving=hand+Vector2(18*u,-8*u)*z
				brush._glow(p,moving,16*z,MILK,.075+surge*.31)
			if phase>1 and id==11:
				var ember=Rig.mark(r,Vector2(185,113))
				brush._glow(p,ember,(32+u*8)*z,EMBER,.12+.22*u+.33*surge)
		1:
			# A passing streak follows the vane, not the face of the bird.
			if not Plates.Wear.attached(bits,1):return
			var axis=Vector2(.84,-.54)
			var here=focus+axis*(u-.5)*80.*z
			var pulse=pow(sin(u*PI),4.)
			p.line(here-axis*13.*z,here,Color(MILK,pulse*.29),1.4*z)
			brush._glow(p,here,16*z,ROSE if id==103 else GOLD,pulse*.18+surge*.21)
		2:
			if Plates.Wear.attached(bits,1):brush._glow(p,hand,18*z,RUST,.10+.26*u+.24*surge)
			if Plates.Wear.attached(bits,2):brush._glow(p,focus,21*z,SKY,.06+.13*(1.-u)+.23*surge)
		3:
			if Plates.Wear.attached(bits,2):brush._glow(p,focus,20*z,GOLD,.11+.22*u+.3*surge)
		4:
			if not Plates.Wear.attached(bits,1):return
			var tint=EMBER if id==108 else MILK
			brush._glow(p,focus,(23+9*u)*z,tint,.13+.23*u+.31*surge)
			for i in 3:
				var v=fposmod(.36*time+i*.33,1.)
				var where=focus+Vector2(-3+sin(v*4.+i)*11.,-27*v)*z
				brush._glow(p,where,5.5*z,tint,.33*sin(PI*v))
		5:
			var tint=SKY if id==110 else GOLD
			if id!=16 or not Plates.single(id,phase):
				brush._glow(p,focus,(22+13*u)*z,tint,.09+.23*u+.34*surge)
			if id==110 and Plates.single(id,phase):
				# A glancing reflection along four links of the broken chain.
				var links=[Vector2(159,149),Vector2(206,150),Vector2(240,138),Vector2(267,128)]
				for i in links.size():
					var polished=pow(maxf(0.,sin(time*1.28-i*.82)),9.)
					var spot=Rig.mark(r,links[i])
					brush._glow(p,spot,(9.+3.*surge)*z,SKY,polished*.39)
					var axis=Vector2(3,-1-i*.28)*z
					p.line(spot-axis,spot+axis,Color(MILK,polished*.55),maxf(.75,z*1.26))
			var fog=hand+Vector2(-27*u,4.*sin(u*PI)-20.*u*u)*z
			brush._glow(p,fog,(9.+15.*u)*z,tint,sin(u*PI)*(.09+.18*surge))

static func front(brush,p,frame:Dictionary,id:int,phase:int):
	if Plates.available(id,phase):
		_keeper(brush,p,frame,id,phase)
		return
	var r=frame.box
	var z=frame.scale
	var swing=frame.wave
	var lag=sin(swing-.93)
	var t=sin(swing*1.4-.57)
	var lean=frame.beat.x*.32-frame.beat.y*.52+frame.beat.z*.16+frame.beat.w*.30
	var hot=frame.beat.y
	var at=Rig.mark(r,frame.local)
	if id in PINS and not (phase>1 and id==12):
		bob(p,Rig.mark(r,PINS[id]),(18+id%7)*z,.27*lag+lean,z,RUST)
	match frame.family:
		Shape.CRAB:
			# Two flexible antennae sweeping ahead of the mouth.
			if id not in [11,100,101]:
				var eye=Rig.mark(r,brush.EYES[id])
				for j in 2:
					var dir=Vector2.from_angle(-2.91+.32*j+lag*.11+lean*.21)*z
					var left=eye+dir*(19+7*j)
					var end=eye+dir*(46+11*j+5*hot)
					var bend=left+Vector2(-7,9*sin(swing+j)-11)*z
					p.line(left,bend,Color(GOLD,.80),1.25*z)
					p.line(bend,end,Color(MILK,.79),1.5*z)
					p.dot(end,z*1.8,GOLD)
			else:
				var pin=Vector2(211,203) if phase==1 or id!=11 else Vector2(150,247)
				bob(p,Rig.mark(r,pin),20*z,.17*lag+lean,z*.83,RUST)
		Shape.LANTERN:
			var point=DRIFT[id]
			var tint=EMBER if id in [29,47] else (GOLD if id==37 else MINT)
			for i in [-1,0,1]:
				var root=Rig.mark(r,point+Vector2(i*22,0))
				var tail=root+Vector2((6+13*i)*sin(swing*.84-i*.39)+lean*16,61+abs(i)*15)*z
				if id in [37,47]:tail=root+(tail-root)*.58
				brush._ribbon(p,root,tail,Vector2.RIGHT,swing*1.44-i*.5,13*z,3.3*z,Color(tint,.73),Color(MILK,.66))
				brush._glow(p,root,31*z,tint,.17+hot*.28+.08*t)
		Shape.FISH,Shape.SWORD:
			if id in BARBS:
				var from=Rig.mark(r,BARBS[id][0])
				var to=Rig.mark(r,BARBS[id][1])
				var u=fposmod(swing*.288,1.)
				var on=from.lerp(to,u)
				var amount=pow(sin(u*PI),4.)
				p.line(on.lerp(from,.17),on,Color(MILK,.60*amount),2.*z)
				brush._twinkle(p,on,z*(8+hot*8),SKY,.84*amount,.65)
				if id==4:_crank(p,Rig.mark(r,Vector2(167,158)),swing*.62,23*z,.54)
		Shape.COG:
			var center=Vector2(187,207) if id==22 else Vector2(134,133)
			if id==39:center=Vector2(194,58)
			_crank(p,Rig.mark(r,center),swing*.72,15*z,.87)
			if id==10:
				for x in [37,260]:_crank(p,Rig.mark(r,Vector2(x,195)),swing*2.,24*z,.78)
		Shape.SERPENT:
			# Vapor moves with the jaw. Two breaths, then a heavier exhale.
			var breath=maxf(0.,sin(swing-.27))*.8+hot*.43
			for j in 3:
				var u=fposmod(swing*.65+.30*j,1.)
				var plume=at+Vector2(-42*u,4.*sin(u*PI)-17.*u*u)*z
				brush._glow(p,plume,(8.+24.*u)*z,EMBER if id==111 else SKY,sin(u*PI)*breath*.62)
		Shape.DANCER:
			var end=at+Vector2(12*lag+lean*24,48+7*t)*z
			brush._ribbon(p,at,end,Vector2.RIGHT,swing*1.27,7*z,2.*z,Color(GOLD,.80),Color(SKY,.63))
			p.diamond(end,3.1*z,GOLD)
		Shape.RAY:
			var star=Rig.mark(r,Vector2(156,146))
			if id==15:star=Rig.mark(r,Vector2(120,163) if phase>1 else Vector2(141,131))
			for j in 3:
				var prob=swing*.91+TAU*j/3.
				var point=star+Vector2(cos(prob)*39,sin(prob)*23)*z
				brush._twinkle(p,point,5*z+2*hot,GOLD,(.52+.33*t)*(.52+.46*sin(prob)),prob*.41)
		Shape.GIANT:
			if id==14 and not Plates.Wear.attached(frame.get("broken",0),2):return
			var dial=Vector2(149,158) if id==14 and phase>1 else Rig.SECOND_TIP[14] if id==14 else Vector2(153,84)
			var hub=Rig.mark(r,dial)
			var color=MINT if id==107 else GOLD
			var axis=Vector2.from_angle(swing*1.4)*z
			_trace(p,hub,hub+axis*29,2*z,color)
			_trace(p,hub,hub+Vector2.from_angle(-swing*.117)*24*z,2.8*z,color)
			p.dot(hub,3.8*z,MILK)
		Shape.FOX,Shape.WING,Shape.SPEAR:
			for i in 3:
				var u=fposmod(.41*swing+.31*i,1.)
				var dir=Vector2.from_angle(-1.8+.52*t+.58*i)
				var source=at+dir*(12.+25.*u)*z
				_pulse(p,source,dir,z,u,Color(EMBER if id==28 else MILK,sin(u*PI)*(.31+hot*.69)))
