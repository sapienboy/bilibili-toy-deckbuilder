extends RefCounted
## Small 3D fittings at the back of the playing surface. One mesh per set,
## including both rails. Pigment, soot and gilded bevels are vertex colours.
const INK=Color("171726")
const VERDIGRIS=Color("245456")
const GOLD=Color("d19242")
const HONEY=Color("ffce75")
const RED=Color("812323")
# The plinth and cap take their stain from the local timber.
const PIERS=["482e22","62361d","692022","294148","164052","743725"]
const BULBS=["ffd58a","ffcf77","ff602c","9dfff7","78edff","ffbf57"]
var pen:SurfaceTool
var side:float
var dye:Color
var glass:Color

func vertex(v:Vector3,c:Color):
	pen.set_color(c)
	pen.add_vertex(v)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,shade:Color):
	vertex(a,shade)
	vertex(b,shade)
	vertex(c,tint)
	vertex(c,tint)
	vertex(d,tint)
	vertex(a,shade)

func tone(c:Color,k=.0)->Color:
	return Color(c,k)

func bevel(o:Vector3,y:float,rb:float,rt:float,h:float,ink:Color,steps:int=8,brightness:float=0.):
	var low=o+Vector3.UP*y
	var high=low+Vector3.UP*h
	for i in steps:
		var a=TAU*(float(i)-.5)/steps
		var b=TAU*(float(i)+.5)/steps
		var u=Vector3(sin(a),0,cos(a))
		var v=Vector3(sin(b),0,cos(b))
		var key=.83+.23*cos(a+side*.93)+.08*sin(b*3.)
		var tint=ink*key
		var edge=ink.lerp(HONEY,.26 if rt<rb else .06)*key
		quad(low+u*rb,low+v*rb,high+v*rt,high+u*rt,tone(edge,brightness),tone(tint*.68,brightness))

func rod(a:Vector3,b:Vector3,r:float,ink:Color,glow:float=.0):
	var forward=(b-a).normalized()
	var right=forward.cross(Vector3.UP if absf(forward.y)<.94 else Vector3.FORWARD).normalized()*r
	var top=forward.cross(right)
	var n=right
	for i in 5:
		var m=right*cos(TAU*(i+1.)/5.)+top*sin(TAU*(i+1.)/5.)
		var tint=ink*(.82+(.35/r)*m.y)
		quad(a+n,a+m,b+m,b+n,tone(tint,glow),tone(tint*.78,glow))
		n=m

func stud(o:Vector3,size:float,col:Color,shine=.0):
	bevel(o,-size,.0,size,size,col,8,shine)
	bevel(o,0.,size,.0,size,col,8,shine)

func pendulum(o:Vector3,length:float):
	rod(o,o-Vector3.UP*length,.007,GOLD)
	stud(o-Vector3.UP*length,.036,HONEY,.15)
	for i in 4:
		rod(o-Vector3.UP*(length+.03),o+Vector3((i-1.5)*.014*side,-length-.134,.003*i),.007,RED)

func mooring(o:Vector3,size:float,style:int):
	var number=4 if style in [2,5] else 8
	bevel(o,0.,.117,.108,.07,dye,number)
	bevel(o,.07,.109,.079,.043,GOLD,number)
	bevel(o,.113,.073,.069,size-.145,dye,number)
	bevel(o,size-.04,.086,.087,.037,GOLD,number)
	bevel(o,size,.112,.081,.043,dye,number)
	bevel(o,size+.043,.082,.01,.056,GOLD,number)
	if style==4:stud(o+Vector3.UP*(size+.12),.053,glass,.85)

func rail(o:Vector3,span:float,zone:int,tall:bool):
	var start=o-Vector3(0,0,.48)
	var end=start-Vector3(span*side,0,.42)
	var h=.255 if tall else .337
	var solid=zone in [2,3,5]
	var bays=2 if solid and not tall else 1
	for i in range(bays+1):
		mooring(start.lerp(end,float(i)/bays),h,zone)
	for i in bays:
		var a=start.lerp(end,float(i)/bays)
		var b=start.lerp(end,float(i+1)/bays)
		if solid:
			rod(a+Vector3.UP*(h-.059),b+Vector3.UP*(h-.059),.046,dye)
			rod(a+Vector3.UP*(h-.024),b+Vector3.UP*(h-.024),.012,GOLD)
			rod(a+Vector3.UP*.070,b+Vector3.UP*.070,.027,dye)
			for j in 4:
				var foot=a.lerp(b,(.5+j)/4.)
				rod(foot+Vector3.UP*.074,foot+Vector3.UP*(h-.05),.013,GOLD if j%3==0 else dye)
		else:
			var last=a+Vector3.UP*(h-.035)
			for j in range(1,13):
				var f=j/12.
				var point=a.lerp(b,f)+Vector3.UP*(h-.035-.114*sin(f*PI))
				rod(last,point,.016,Color("956234") if j%2 else Color("c69853"))
				if zone==1 and j%3==0:pendulum(point,.028)
				last=point

func lamp(o:Vector3,zone:int):
	var square=zone in [0,5]
	var count=4 if square else 10
	var wide=1.20 if square else 1.
	var r=wide*(.195 if zone==2 else .155)
	var inner=Color("fff0ba") if zone not in [3,4] else Color("c6ffff")
	if zone==3:
		# Two open bronze meridians hold the clock's escapement.
		stud(o,.124,glass,1.)
		for arc in 2:
			var r1=.215+.044*arc
			var axis=Vector3(1,.47 if arc==1 else -.47,.28).normalized()
			var prev=o+Vector3.UP*r1
			for i in range(1,25):
				var a=TAU*i/24.
				var q=o+(Vector3.UP*cos(a)+axis*sin(a))*r1
				rod(prev,q,.018,GOLD,.07)
				if i%4==0 and arc:stud(q,.028,HONEY,.5)
				prev=q
		bevel(o,.26,.052,0.,.115,HONEY)
	elif zone==4:
		# A glass fishing float. Its ribs run up from a shell cradle.
		bevel(o,-.19,.063,.138,.16,glass,8,.72)
		bevel(o,-.03,.138,.015,.27,inner,8,.87)
		for i in 5:
			var a=i*TAU/5.
			var tip=o+Vector3(cos(a)*.193,.04+.08*cos(4.*a),sin(a)*.176)
			rod(o-Vector3.UP*.18,tip,.015,VERDIGRIS)
			rod(tip,o+Vector3.UP*.145,.011,GOLD)
			stud(tip,.023,glass,.6)
	else:
		var body=Color("ea2d18") if zone==2 else glass
		var centre=Color("ff8844") if zone==2 else inner
		bevel(o,-.183,r*.67,r,.107,body,count,.54)
		bevel(o,-.076,r,r,.154,centre,count,.86)
		bevel(o,.078,r,r*.68,.108,body,count,.61)
		for i in count:
			var a=TAU*(i-.5)/count
			var axis=Vector3(sin(a),0,cos(a))
			var near=o+axis*r
			var far=o+axis*(r*.68)
			rod(near-Vector3.UP*.076,near+Vector3.UP*.078,.007,dye)
			rod(far-Vector3.UP*.183,near-Vector3.UP*.076,.006,INK)
			rod(near+Vector3.UP*.078,far+Vector3.UP*.186,.006,INK)
		for j in [-1.,1.]:
			bevel(o,.18*j-.014,r*.77,r*.77,.030,GOLD,count)
			bevel(o,.156*j-.01,r*.82,r*.82,.021,dye,count)
		if zone==2:
			rod(o+Vector3.UP*.16,o+Vector3.UP*5.,.012,GOLD)
			pendulum(o-Vector3.UP*.20,.20)
			for j in [-1.,1.]:pendulum(o+Vector3(j*.084,-.20,.021),.096)
		else:
			var roof=r*1.56
			bevel(o,.183,roof,roof*.97,.033,INK,count)
			bevel(o,.216,roof,roof*.80,.022,GOLD,count)
			bevel(o,.238,roof*.8,roof*.20,.115,dye,count)
			stud(o+Vector3.UP*.373,.049,GOLD,.13)
			if square:
				for j in [-1.,1.]:
					var eave=o+Vector3(roof*.84*j,.255,roof*.76)
					rod(o+Vector3(.04*j,.25,.083),eave,.02,GOLD)
					stud(eave,.024,HONEY,.27)
					if zone==5:pendulum(eave,.086)

# The two nearest mooring bollards frame the performers, deliberately
# outside their plane of focus. The cable continues out of shot.
func foreground(zone:int,x:float,scale:float):
	var corner=Vector3(x*.751*side,0.,1.55/scale)
	var height=.57 if side>0 else .66
	var sea=zone==4
	var lacquer=dye*.52
	bevel(corner,.18,.162,.125,height-.18,lacquer,7)
	bevel(corner,height-.083,.155,.151,.032,GOLD,7)
	bevel(corner,height,.185,.135,.058,lacquer,7)
	bevel(corner,height+.058,.123,.013,.07,GOLD,7)
	stud(corner+Vector3.UP*(height+.142),.051,glass,.82)
	var start=corner+Vector3.UP*(height-.124)
	for dir in [-1.,1.]:
		var last=start
		for j in range(1,9):
			var f=float(j)/8.
			var point=start+Vector3(side*dir*f*1.24,-.14*sin(f*PI)-(.30 if dir<0 else -.08)*f,.36*f)
			rod(last,point,.028,lacquer if j%2 else Color("573420"))
			if j%4==0:stud(point,.04,HONEY if not sea else glass,.3)
			last=point

func build(zone:int,x:float,scale:float,tall:bool)->ArrayMesh:
	pen=SurfaceTool.new()
	pen.begin(Mesh.PRIMITIVE_TRIANGLES)
	dye=Color(PIERS[zone])
	glass=Color(BULBS[zone])
	for sign_ in [-1.,1.]:
		side=sign_
		var origin=Vector3(x*side/scale,0.,-1.45/scale)
		rail(origin,clampf(x*(.26 if not tall else .20)/scale,.65,2.3),zone,tall)
		if zone!=2:
			var m=6 if zone in [0,3,4] else 4
			bevel(origin,0.,.167,.14,.103,dye,m)
			bevel(origin,.103,.159,.115,.041,GOLD,m)
			bevel(origin,.144,.106,.072,.782,dye,m)
			for j in [.212,.265,.803,.901]:
				bevel(origin,j,.112,.115,.018 if j==.265 else .036,GOLD,m)
			bevel(origin,.938,.114,.166,.046,dye,m)
			bevel(origin,.984,.18,.121,.034,GOLD,m)
		lamp(origin+Vector3.UP*1.18,zone)
		foreground(zone,x,scale)
	pen.generate_normals()
	var mesh=pen.commit()
	pen=null
	return mesh
