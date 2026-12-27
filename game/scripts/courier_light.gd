extends RefCounted
## All measurements use the actor plane, before projection by DuelPlane.
## An echo may have many tracks (blade, shield, healing and follow-ups).
## The ink on the paper identifies the flourish, never whether it fired.
const SNOW=Color("fff6d2")
const BRASS=Color("ffbe51")
const EMBER=Color("fb5c24")
const LACQUER=Color("581328")
const SEA=Color("13395b")
const FOAM=Color("affff4")
const CELADON=Color("2acac6")
const PLUM=Color("362155")
const ORCHID=Color("b58cff")
const Flow=preload("res://scripts/courier_flow.gd")

static func _key(a:Dictionary)->String:
	return str(a.get("card_id","")).trim_suffix("+")

static func _fine(a:Dictionary)->bool:
	return str(a.get("card_id","")).ends_with("+")

static func _lead(f,a:Dictionary)->bool:
	if a.hit!=0:return false
	for other in f.hits:
		if not other.enemy_side and other.hit==0 and other.hero==a.hero and other.get("card_id","")==a.get("card_id","") and is_equal_approx(other.age,a.age):
			return false
	return true

# Split the two edges of a single bent, tapering stroke. One face picks up
# the warm key light, the other the cool colour of the paper beneath it.
static func _leaf(f,start:Vector2,control:Vector2,point:Vector2,r:float,shade:Color,lit:Color,power:float,phase:float):
	if power<.04 or r<.2:return
	var path=f._curve(start,control,point,10)
	f.strip(path,r*1.14,Color(shade,.95*power),3.,.0,phase,.018,.7)
	f.strip(path,r,Color(lit,.83*power),0.,.0,phase,.017,.86)
	var edge=PackedVector2Array()
	for i in path.size():
		var tangent=path[mini(i+1,10)]-path[maxi(i-1,0)]
		edge.append(path[i]+tangent.orthogonal().normalized()*sin(PI*i/10.)*r*.71)
	f.strip(edge,maxf(1.05,r*.12),Color(SNOW,.88*power),5.,.0,phase,.04)

static func _star(f,at:Vector2,r:float,lit:Color,power:float,turn:float=.0):
	var d=Vector2.from_angle(turn)
	f.glow(at,Vector2(r*2.,r*1.7),lit,.79*power,turn)
	f.fleck(at,d*r,1.18,Color(SNOW,power),1.)
	f.fleck(at,d.orthogonal()*r*.77,1.45,Color(SNOW,power),1.)
	f.fleck(at,d*r*.138,r*.138,Color(SNOW,power),4.)

static func _quill(f,root:Vector2,dir:Vector2,r:float,power:float,bend:float):
	var wing=dir.orthogonal()*bend
	var end=root+dir*r
	var mid=root.lerp(end,.51)+wing*r*.23
	_leaf(f,root,mid,end,r*.116,LACQUER,EMBER,power,bend)
	f.strip(f._curve(root-dir*r*.095,mid,end,9),r*.018,Color(SNOW,power),5.,0.,.0,.1)
	for j in 3:
		var k=.26+j*.16
		var at=root.lerp(mid,k).lerp(mid.lerp(end,k),k)
		f.fleck(at+wing*r*.045+dir*r*.062,dir*r*.072+wing*r*.035,r*.023,Color(BRASS,power),2.)

static func sword(f,a:Dictionary,axis:Vector2,n:Vector2,reach:float,alpha:float,travel:Dictionary)->bool:
	var id=_key(a)
	var finish=travel.end
	var side=1. if a.form==1 else -1.
	var fine=_fine(a)
	var pulse=smoothstep(.012,.34,reach)*alpha
	var w=reach*(1.12 if fine else 1.)
	if id=="0_50" and a.hit==0:
		# The thrust parts the clouds at the leading edge. The fissure
		# propagates up the sky and opens only after the blade has left.
		var tear=smoothstep(.24,.91,travel.travel)*(1.-smoothstep(.03,.17,a.impact))
		var point=finish-axis*(18.*w)
		var steel=f._curve(travel.tip,travel.tip.lerp(finish,.45)-n*5.,finish,14)
		f.stream(steel,31.*w,Color(BRASS,alpha),12.,a.age,.08)
		f.strip(steel,10.*w,Color(BRASS,alpha),0.,.0,.0,.035)
		f.strip(steel,3.7*w,Color(SNOW,alpha),5.,.0,.0,.026)
		if tear>.025:
			var cut=PackedVector2Array()
			var scale=travel.scale*tear
			var tangent=axis.rotated(-1.24+.48*smoothstep(.0,.13,a.impact))
			var across=tangent.orthogonal()
			for j in 22:
				var t=j/21.
				var wind=sin(t*3.4+a.age*8.)*22.+sin(t*13.)*10.+sin(t*27.)*3.
				var center=point+tangent*(183.*t-45.)*scale
				cut.append(center+across*(wind+42.*t*t)*scale)
			for side_j in [-1.,1.]:
				var drift=PackedVector2Array()
				for j in cut.size():
					var t=j/21.
					var offset=sin(t*PI)*side_j*scale*(22.+28.*t)
					drift.append(cut[j]+across*offset)
				f.stream(drift,(49.+11.*side_j)*scale,Color(EMBER,alpha*.86),7.,a.age*1.16+.31*side_j,.13,.09*side_j)
			f._hot(cut,10.*scale,BRASS,alpha,.05,a.age*5.)
			var fork=f._curve(cut[12],cut[14]+axis*(48.*scale),cut[18]+axis*74.*scale)
			f.strip(fork,3.*scale,Color(SNOW,alpha),0.)
		f._gleam(finish,axis.angle(),72.*w,BRASS,alpha)
		return true
	# Feathered edges ride the actual wrist sweep. Never add another cut
	# to the repeated slashes of 陨星急雨.
	var phoenix=id=="0_49"
	var follows=a.get("follows",0)>0 and a.hit==0
	if phoenix or follows or id in ["0_08","0_35","0_43","0_14"] or fine or a.get("chain",false):
		var lift=n*side
		var scale=1. if a.hit==0 else .63
		var apex=finish-axis*(33.*w)
		var height=(148. if phoenix else 89.)*w*scale*travel.scale
		var heel=travel.tip.lerp(apex,.21)
		var line=f._curve(heel,heel.lerp(apex,.58)+lift*height*1.32,apex,20)
		f.strip(line,21.*w,Color(EMBER,pulse*.26),6.,.13)
		f.strip(line,2.7,Color(BRASS,pulse*.79),5.,.13,.0,.06)
		if id=="0_14":
			f.stream(line,54.*w,Color(EMBER,.83*pulse),7.,a.age,.08,.15)
		if id=="0_63":
			f.stream(line,47.*w,Color(BRASS,.9*pulse),12.,a.age,.04,.2)
		var count=5 if phoenix else (4 if follows or fine else 2)
		for j in count:
			var u=float(j)/count
			var pt=line[roundi(19.-u*15.)]
			var v=(-axis*(.59+u)+lift*(.89-u*.76)).normalized()
			var span=height*(1.-.47*u)*(.88 if phoenix else .53)
			if id=="0_08" or follows or phoenix:
				_quill(f,pt,v,span,pulse*(1.-u*.48),side)
			else:_star(f,pt,16.*scale,BRASS,pulse,.36+j)
	return false


static func _chain(f,a:Dictionary,axis:Vector2,start:Vector2,end:Vector2,power:float):
	var span=start.distance_to(end)
	if span<30.:return
	# Link pitch stays constant as the chain pays out. Pull it taut when
	# the blow lands, then recover from the far end, not the actor's wrist.
	var length=span*(1.-smoothstep(.044,.21,a.impact))
	var anchor=_key(a)=="1_00"
	var scale=clampf(length/116.,0.,1.)
	var shank=67.*scale if anchor else 0.
	var cable=length-shank
	var sag=minf(68.,.24*cable)*(1.-.73*smoothstep(.54,1.,a.u))
	var up=axis.orthogonal()
	var count=mini(34,ceili(cable/24.))
	var gleam=FOAM if not _fine(a) else SNOW
	for i in count:
		var t=clampf(1.-(i+.5)*24./cable,0.,1.)
		var pin=start+axis*(cable*t)-up*sag*sin(t*PI)
		var d=(axis-up*(PI*sag/cable)*cos(t*PI)).normalized()
		if i%2==0:
			var arc=f._ellipse(pin,Vector2(16.,8.),d.angle(),-.48,TAU+.58,11)
			f.strip(arc,5.,Color(SEA,power),3.,.0,.21,.98)
			f.strip(arc,2.45,Color(BRASS,.96*power),5.,.0,.0,.94)
			f.strip(arc.slice(6,11),1.6,Color(gleam,power),5.)
		else:
			f.fleck(pin,d*19.,5.,Color(SEA,power),4.)
			f.fleck(pin+up,d*18.,1.85,Color(gleam,power),5.)
	if anchor and scale>.08:
		var q=start+axis*length
		var eye=q-axis*shank
		var loop=f._ellipse(eye,Vector2(10.,10.)*scale,axis.angle(),.0,TAU+.48,10)
		f.strip(loop,3.*scale,Color(BRASS,power),5.,0.,0.,1.)
		_leaf(f,eye,eye.lerp(q,.52),q,10.*scale,SEA,BRASS,power,.0)
		for k in [-1.,1.]:
			var horn=q+(-axis*38.+up*(47.*k))*scale
			_leaf(f,q-axis*6.*scale,q+(-axis*7.+up*(47.*k))*scale,horn,9.*scale,SEA,BRASS,power,.0)
			f.fleck(horn,(-axis*13.+up*7.*k)*scale,6.*scale,Color(SNOW,power),2.)

static func wake(f,a:Dictionary,current:PackedVector2Array,axis:Vector2,reach:float,alpha:float,travel:Dictionary):
	var id=_key(a)
	if id=="" or a.hit>0:return
	var power=alpha*smoothstep(.025,.34,reach)
	var u=axis.orthogonal()
	var end=current[-1]
	if id in ["1_08","1_00","1_18"]:_chain(f,a,axis,travel.tip,end,power)
	if id=="1_18":
		var r=45.*reach
		var q=end-axis*r*.73
		f.fleck(q,axis*r,r,Color(SEA,power),4.)
		var rim=f._ellipse(q,Vector2.ONE*r*.81,a.age*10.,2.1,4.47,19)
		f.strip(rim,2.7,Color(FOAM,power),5.)
		f.strip(f._ellipse(q,Vector2(r*.26,r*.81),a.age*10.,PI,PI),4.3,Color(BRASS,power),0.)
		_star(f,q+u*r*.41,r*.54,FOAM,power)
	var prow=id=="1_63"
	var whale=id=="1_49"
	if prow:
		# Light caught on the riveted bow of 破晓铁舟.
		var q=end-axis*35.+u*reach*95.
		for j in 4:
			var y=u*j*25.*reach
			var start=current[8+j]+u*reach*61.-y*.46
			var rail=q-y-axis*j*16.
			var path=f._curve(start,current[19]-y,rail,16)
			f.strip(path,10.,Color(SEA,.76*power),3.,.0,a.age,.2)
			f.strip(path,3.,Color(BRASS,.87*power),0.,.0,a.age,.28)
			for k in [8,11,14]:f.fleck(path[k],axis*2.6,2.8,Color(SNOW,power),4.)
		_leaf(f,q+u*29.,q-axis*21.-u*74.,q-axis*142.-u*123.,12.,SEA,BRASS,power,.3)
	if not (prow or whale or a.get("deposit",0)<0 or _fine(a) or a.get("chain",false)):return
	# Lifting sheets of foam curl backwards along the wake. The heavy gear
	# throws a higher, more aerated crown than the light attacks do.
	var size=(1. if prow or whale else .58)*reach
	for j in 6:
		var k=f._roll(j,9)
		var point=end-axis*(34.+123.*k)*size
		var drift=31.+f._roll(j,4)*96.+a.age*108.
		var top=point+u*(45.+f._roll(j,1)*111.+a.age*151.)*size
		var spray=f._curve(point,top+u*37.*size,top-axis*drift*size-u*58.*size,13)
		f.stream(spray,(26.+k*27.)*size,Color(FOAM,power*.83),11.,a.age+k,.11)
		for m in range(3,14,2):
			var pt=spray[m]+u*18.*(f._roll(m,j)-.5)
			var d=spray[m]-spray[m-1]
			f.fleck(pt,d*.58,3.+2.*k,Color(FOAM,power*.81),4.)
	if whale:Flow.shoal(f,a,travel,alpha)

static func _pearl(f,q:Vector2,r:float,ink:Color,power:float,t:float):
	if r<1. or power<.025:return
	f.glow(q,Vector2.ONE*r*1.82,FOAM,.72*power)
	f.fleck(q,Vector2.RIGHT*r,r,Color(ink,power*.81),4.,0.,t)
	var rim=f._ellipse(q,Vector2.ONE*r*.79,t,-2.31,4.17,17)
	f.strip(rim,maxf(1.3,.068*r),Color(FOAM,power),5.)
	f.glow(q+Vector2(.24,.13)*r,Vector2.ONE*r*.88,ORCHID,.74*power)
	_star(f,q-Vector2(.39,.48)*r,r*.5,FOAM,power,.24)

static func _lotus(f,q:Vector2,r:float,power:float,age:float,white:bool):
	var lift=Vector2.UP.rotated(.35-.24*sin(age*16.))
	var petals=9 if white else 6
	for i in petals:
		var x=(i+.5)/petals*2.-1.
		var v=lift.rotated(x*1.95)
		var size=r*(1.-.25*absf(x))*(1. if i%2==0 else .69)
		var tip=q+v*size
		var bend=q.lerp(tip,.46)+v.orthogonal()*x*size*.24
		_leaf(f,q,bend,tip,size*.208,PLUM,FOAM if white else ORCHID,power,age)
		f.glow(tip,Vector2.ONE*r*.21,FOAM,.39*power)
	f.glow(q,Vector2.ONE*r*.97,FOAM,.76*power)
	_star(f,q,r*.37,SNOW,power)

static func tide(f,a:Dictionary,path:PackedVector2Array,axis:Vector2,reach:float,alpha:float,travel:Dictionary):
	if a.hit!=0 or reach<.023:return
	var id=_key(a)
	var up=axis.orthogonal()
	var glow=alpha*smoothstep(.019,.36,reach)
	var end=path[-1]
	var rupture=a.get("seed_change",0)<0
	if id=="2_50":Flow.shoal(f,a,travel,alpha)
	if id=="2_63":
		# Detached lights float upwards from the painted wake. None of
		# them marks a second target or a hit ahead of the leading stroke.
		for i in 12:
			var k=(i+.8)/13.
			var lift=sin(k*PI)*(26.+67.*f._roll(i,6))+a.age*147.
			var spark=path[roundi(k*(path.size()-1))]+up*(lift+45.*sin(i*5.7))*reach
			var r=4.+7.*f._roll(i,7)
			f.glow(spark,Vector2.ONE*r*4.,BRASS,.93*glow)
			f.fleck(spark,Vector2.UP*r*1.54,r,Color(BRASS,glow),4.)
			f.fleck(spark,Vector2.UP*r,r*.61,Color(SNOW,glow),1.)
			f.fleck(spark+Vector2.DOWN*r*1.56,Vector2.DOWN*r*.63,1.26,Color(BRASS,glow),2.)
	elif id in ["2_08","2_51"]:
		_lotus(f,end-axis*14.,reach*(118. if _fine(a) else 80.),glow,a.age,_fine(a))
	if rupture or id in ["2_48","2_02"] or _fine(a):
		var radius=(58. if rupture else (33. if _fine(a) else 21.))*reach
		var shell=1.-smoothstep(.0,.075,a.impact)
		_pearl(f,end,radius*shell,PLUM,glow*shell,a.age*7.)
		for i in 8:
			var q=path[mini(2+2*i,path.size()-1)]
			q+=up*sin(2.72*i-a.age*19.)*reach*(34.+47.*f._roll(i,2))
			_pearl(f,q,(4.+9.*f._roll(i))*reach,PLUM,.84*glow,i*.17)

static func _bell(f,tip:Vector2,root:Vector2,age:float,power:float,count:int):
	# A ring and its swinging clapper share a pivot. Repeated bells have
	# separate wavefronts. Their timing follows the one resolved ring count.
	var swing=sin(age*43.)*(1.-smoothstep(.14,.46,age))*.64
	var down=Vector2.DOWN.rotated(swing)
	var side=down.orthogonal()
	var center=root+down*42.
	var cord=f._curve(tip,tip.lerp(root,.52)+Vector2(9.,15.),root,13)
	f.strip(cord,3.,Color(LACQUER,power),3.,.0,.0,.81)
	f.strip(cord,1.35,Color(BRASS,power),5.,.0,.0,.79)
	var t=age*7.
	for i in mini(3,count):
		var k=clampf((age-.075*i)/.386,0.,1.)
		var sound=smoothstep(0.,.15,k)*(1.-smoothstep(.44,1.,k))*power
		for sign_i in [-1.,1.]:
			var wave=f._ellipse(root,Vector2(1.,.68)*(46.+126.*k),-.12,(-.97 if sign_i>0 else PI-.97),1.94,22)
			f.strip(wave,11.,Color(BRASS,.38*sound),6.,.12)
			f.strip(wave,2.6,Color(BRASS,.91*sound),5.,.12)
			f.strip(wave.slice(3,13),1.7,Color(SNOW,sound),5.,.12)
	var loop=f._ellipse(root,Vector2(8.,10.),swing,0.,TAU+.33,11)
	f.strip(loop,2.4,Color(SNOW,power),5.,.0,.0,.99)
	f.fleck(center,down*44.,44.,Color(LACQUER,power),4.,.0,t)
	f.fleck(center-down*4.,down*39.,39.,Color("d68728",power),4.,.0,t)
	var body=f._ellipse(center,Vector2(34.,35.),swing,.51,TAU+.26,21)
	f.strip(body,4.8,Color(LACQUER,power),5.,.0,t,.97)
	f.strip(body,2.1,Color(BRASS,power),5.,.0,t,.96)
	var glint=f._ellipse(center,Vector2(25.,26.),swing,PI*.99,PI*.76,14)
	f.strip(glint,6.8,Color(BRASS,power),0.,.0,t,.48)
	var lip=center+down*2.
	var rim=f._curve(lip-side*36.,lip+down*10.,lip+side*36.,15)
	f.strip(rim,6.1,Color(LACQUER,power),3.,.0,.0,.83)
	f.strip(rim,2.5,Color(SNOW,power),5.,.0,.0,.86)
	f.fleck(lip+down*16.,down*15.,2.6,Color(LACQUER,power),5.)
	f.fleck(lip+down*13.,side*5.,5.,Color(LACQUER,power),4.)
	var tongue=center+Vector2.DOWN.rotated(-swing*.98)*39.
	f.fleck(tongue,side*7.,8.,Color(BRASS,power),4.)
	_star(f,center-side*14.-down*17.,17.,SNOW,power,.26)


static func brush(f,a:Dictionary,path:PackedVector2Array,axis:Vector2,reach:float,alpha:float,travel:Dictionary):
	if a.hit!=0 or reach<.014:return
	var id=_key(a)
	var end=path[-1]
	var up=axis.orthogonal()
	var power=alpha*smoothstep(.01,.29,reach)
	if id in ["3_49","3_63"]:
		Flow.shoal(f,a,travel,alpha)
		if id=="3_63":
			var crest=f._curve(path[5],path[16]+up*232.*reach,path[-1],22)
			f.stream(crest,62.*reach,Color(BRASS,power),7.,a.age,.02)
			for j in range(3,19,2):
				_leaf(f,crest[j],crest[j]+up*35.*reach,crest[j]-axis*58.*reach+up*42.*reach,7.*reach,LACQUER,BRASS,power,a.age)
	elif id=="3_61":
		var center=path[18]+up*reach*(37.+41.*sin(a.age*18.))
		var prior=center
		var dots=[Vector2(-86,0),Vector2(-163,63),Vector2(-156,-55),Vector2(-86,0),Vector2(-17,69),Vector2(94,64),Vector2(173,17),Vector2(64,-36),Vector2(-18,-42),Vector2(-86,0)]
		for i in dots.size():
			var sample=center+(axis*dots[i].x*.76+up*(dots[i].y*.81+22.*sin(.02*dots[i].x+a.age*29.)))*reach
			if i:
				var link=PackedVector2Array([prior,(prior+sample)*.5,sample])
				f.strip(link,4.4,Color(LACQUER,.42*power),5.,.0,.0,.97)
				f.strip(link,1.46,Color(SNOW,power*.74),5.,.0,.0,.98)
			_star(f,sample,22.+24.*f._roll(i,8),BRASS,power,i*.32)
			prior=sample
	elif id in ["3_08","3_03","3_32"] or _fine(a):
		var span=(132. if _fine(a) else 103.)*reach
		for i in 3:
			var q=end-axis*(34.+38.*i)*reach
			var diagonal=(up-axis*.56).normalized()
			_leaf(f,q+diagonal*span,q+axis*34.,q-diagonal*span*.73,span*.081,LACQUER,BRASS,power,a.age)
	if a.get("rings",0)>0:
		_bell(f,a.tip,a.tip+axis*64.-up*22.,a.age,power,a.rings)

static func release(f,a:Dictionary,axis:Vector2):
	if a.hit!=0 or a.impact<0. or a.impact>.342:return
	var id=_key(a)
	if id=="" and not a.critical:return
	var t=clampf(a.impact/.342,0.,1.)
	var spread=1.-pow(1.-t,2.8)
	var power=(1.-smoothstep(.22,.99,t))*(.76 if a.guarded else 1.)
	var special=a.critical or a.get("chain",false)
	var origin=a.target
	var up=axis.orthogonal()
	if a.hero==0 and (a.get("follows",0)>0 or id=="0_50"):
		for i in 7:
			var spur=axis.rotated((i-3.)*.44+sin(i*62.)*.17)
			var radius=(47.+140.*f._roll(i,3))*spread
			var point=origin+spur*radius+Vector2.DOWN*t*t*134.
			_quill(f,point,spur.rotated(.78*t),power*(36.+40.*f._roll(i)),power,1.)
	elif a.hero==1 and (a.get("deposit",0)<0 or id in ["1_00","1_49","1_63","1_08"]):
		for i in 21:
			var v=Vector2((f._roll(i)-.5)*371.,-88.-f._roll(i,5)*149.)
			var q=origin+v*spread+Vector2.DOWN*(272.*t*t)
			var tangent=(v+Vector2.DOWN*537.*t).normalized()
			f.fleck(q,tangent*(7.+5.*f._roll(i)),1.5+3.1*power,Color(FOAM,power),4.,.21)
			if i%5==0:_star(f,q,19.,CELADON,power*.8)
	elif a.hero==2 and a.get("seed_change",0)<0:
		for i in 11:
			var d=Vector2.from_angle(i*2.4+.36*t)
			var q=origin+d*(52.+112.*f._roll(i,3))*spread
			q.y-=80.*t*t
			_pearl(f,q,7.+12.*f._roll(i),PLUM,power,t*2.+i)
			f.strip(f._curve(q-d*(37.*power),q-d*16.+d.orthogonal()*11.,q,8),1.4,Color(FOAM,power*.81),5.)
	elif a.hero==3 and (id in ["3_49","3_61","3_63"] or a.get("rings",0)>0):
		for i in 12:
			var d=Vector2.from_angle(i*2.4-.22)
			var q=origin+d*(72.+107.*f._roll(i))*spread+Vector2.DOWN*(93.*t*t)
			_star(f,q,(9.+22.*f._roll(i,2))*power,BRASS,power,a.age*9.+i)
	elif not special and not _fine(a):return
	# Scatter the last few drops along the resolved angle, even after the
	# connecting trail has already gone. No light appears before contact.
	for i in (17 if special else 9):
		var dir=(axis*(.31+f._roll(i))+up*(f._roll(i,2)-.5)*2.8).normalized()
		var q=origin+dir*(34.+128.*f._roll(i,4))*spread
		f.fleck(q,dir*15.*power,2.2,Color(f.BASE[a.hero].lerp(SNOW,.5),power),2.)

static func charm(f,a:Dictionary,alpha:float):
	var id=_key(a)
	if id=="" and not a.critical:return
	var center=a.target
	var lift=smoothstep(.05,.95,a.u)
	if id=="0_61" and a.style=="charge":
		var last=center
		var count=6 if _fine(a) else 4
		for i in count:
			var v=Vector2.RIGHT.rotated(lerpf(-1.02,1.02,float(i)/(count-1)))
			var star=center+v*(103.+f._roll(i)*39.)*lift
			f.strip(f._curve(last,last.lerp(star,.53),star,4),1.8,Color(SNOW,alpha),5.,0.,.0,.97)
			_quill(f,star,v,61.*lift,alpha,.76)
			_star(f,star,29.,BRASS,alpha,i)
			last=star
	elif id=="1_50" and a.style=="ward":
		for j in 8:
			var d=Vector2.RIGHT.rotated((j-3.5)*.36)
			var pin=center+Vector2(69.,109.)*d*lift
			var bone=pin+d*lift*(45.+32.*sin(j*.45))
			_leaf(f,pin,pin.lerp(bone,.56)+Vector2.DOWN*19.*lift,bone,11.*lift,SEA,FOAM,alpha,a.age)
			f.fleck(pin,d*6.,6.,Color(BRASS,alpha),4.)
	elif id=="1_61" and a.style=="charge":
		# Eighteen lamplights answer in a short roll along the wheel.
		var roll=f._ellipse(center,Vector2(143.,158.),.0,-1.35,2.72,17)
		f.strip(roll,1.4,Color(BRASS,.67*alpha),5.,.0,.0,.73)
		for i in 18:
			var at=roll[i]
			var strength=alpha*smoothstep(i*.016,.12+i*.016,a.age*2.)
			f.glow(at,Vector2(20.,30.),BRASS,strength)
			f.fleck(at,Vector2(0.,-6.),4.8,Color(SNOW,strength),4.)
	elif a.hero==1 and id in ["1_02","1_23","1_31","1_51"] and a.style=="charge":
		# This target is the lantern hook measured from the actual actor.
		var h=1. if id=="1_51" else .57
		f.glow(center,Vector2(112.,128.)*h,EMBER,alpha*.75)
		_star(f,center,43.*h,BRASS,alpha,.31)
		for i in 16:
			var k=fposmod(a.age*1.7+f._roll(i),1.)
			var pos=center+Vector2(sin(k*4.+i)*k*74.,-139.*k)*h
			f.fleck(pos,Vector2(-1.,-6.),1.62,Color(BRASS,alpha*sin(k*PI)),2.)
	elif a.hero==2 and id=="2_51" and a.style=="ward":
		_lotus(f,center+Vector2(28.,69.),121.*lift,alpha,a.age,true)
	elif a.hero==2 and a.style=="charge" and id in ["2_49","2_61"]:
		for i in 5:
			var head=center+Vector2(82.+82.*i,-56.*sin(a.age*9.+i*.81))*lift
			var curl=f._curve(center,center.lerp(head,.5)+Vector2.UP*(97.*sin(i*2.5+a.age*14.)*lift),head,15)
			f.stream(curl,24.*lift,Color(PLUM,alpha*.71),10.,a.age+i,.08,.01*i)
			f.strip(curl,2.,Color(FOAM,alpha*.81),5.)
			if id=="2_49":_pearl(f,head,(23.+16.*f._roll(i))*lift,PLUM,alpha,a.age)
			else:
				var foam=f._ellipse(head,Vector2(38.,49.)*lift,a.age*12.+i,-PI,4.83,13)
				f.strip(foam,5.,Color(CELADON,.86*alpha),0.)
				_star(f,foam[9],19.,FOAM,alpha)
	elif a.hero==2 and a.get("seed_change",0)>0 and a.style=="charge":
		_pearl(f,center+Vector2(47.,-21.)*lift,32.*lift,PLUM,alpha,a.age)
	elif a.hero==3 and id=="3_51" and a.style=="ward":
		var paw=center+Vector2(95.,6.)*lift
		for i in 4:
			var d=Vector2.UP.rotated((i-1.5)*.57)
			f.fleck(paw+d*49.*lift,d*19.,12.,Color(BRASS,alpha),4.)
		_leaf(f,paw-Vector2(39.,15.),paw+Vector2(3.,39.),paw+Vector2(39.,-16.),29.,LACQUER,BRASS,alpha,.0)
	if not _lead(f,a):return
	if a.hero==3 and a.get("rings",0)>0:
		_bell(f,a.tip,a.tip+Vector2(62.,-48.),a.age,alpha,a.rings)
	elif a.hero==1 and a.get("deposit",0)>0:
		for i in 8:
			var rise=f._roll(i,3)
			var q=center+Vector2((rise-.5)*87.,-91.+a.u*91.)
			f.fleck(q,Vector2(0.,8.+i),2.1,Color(FOAM,alpha),4.)
