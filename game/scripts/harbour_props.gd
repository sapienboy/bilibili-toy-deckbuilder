extends RefCounted
## 舞台外缘，在岸灯、石台与远景之间分层。只在换海或改变画幅时重建网格。
var bank:MeshInstance3D
var water:MeshInstance3D
var bow=Vector3.ZERO
var zone=-1
var pen:SurfaceTool
var lamp:OmniLight3D
var moored:OmniLight3D
var pigment:ShaderMaterial
var panels=0
var motion=""
var yaw=0.
var built_for=[]
const A=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const INK=Color("1f1927")
const TAR=Color("291e25")
const BOARD=Color("693a28")
const OAK=Color("9d6341")
const SEA=Color("27555b")
const OXIDE=Color("296962")
const BRONZE=Color("9a6129")
const HONEY=Color("e5aa55")
const FLAX=Color("c79455")
const BIND=Color("7d2325")
const GLOW=Color("ffc067")

# 与背景共用场内太阳和岸灯。旧漆不靠镜面高光，刻痕顺着材质局部坐标。
const WASH="""
shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_disabled;
uniform vec3 rim : source_color = vec3(.93,.76,.6);
uniform float glow = 1.;
uniform float clock = 0.;
varying vec3 paint;
varying float haze;
void vertex(){
	paint=VERTEX;
	haze=smoothstep(2.5,5.4,-(MODEL_MATRIX*vec4(VERTEX,1.)).z);
	if(UV2.x>0.){
		float t=clock*1.95+paint.x*7.5+paint.y*2.;
		VERTEX.z+=UV2.x*(.047*sin(t)+.015*cos(t*1.82));
		VERTEX.y+=UV2.x*(.018*sin(t*1.36));
	}
}
void fragment(){
	vec2 p=vec2(paint.x+paint.z*.33,paint.y+paint.z*.57);
	vec2 q=floor(p*vec2(93.,173.));
	float grit=fract(52.982*fract(dot(q,vec2(.06711,.00584))));
	float dry=smoothstep(.84,.99,grit)*.1;
	vec3 wash=COLOR.rgb*(.82+grit*.18)+dry*COLOR.rgb;
	ALBEDO=wash*(1.-.14*haze);
	ROUGHNESS=.82;
	EMISSION=(wash*.17+COLOR.a*(wash*.48+rim*.23))*glow+mix(vec3(.115,.115,.16),rim*.115,.32)*haze;
}
"""

func setup(vp:SubViewport):
	pigment=ShaderMaterial.new()
	var shader=Shader.new()
	shader.code=WASH
	pigment.shader=shader
	bank=MeshInstance3D.new()
	water=MeshInstance3D.new()
	bank.name="绞盘与缆桩"
	water.name="埠外"
	for piece in [bank,water]:
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.material_override=pigment
		vp.add_child(piece)
	lamp=OmniLight3D.new()
	lamp.name="埠外灯火"
	lamp.light_color=GLOW
	lamp.omni_range=1.31
	lamp.omni_attenuation=1.57
	lamp.light_specular=.11
	water.add_child(lamp)
	moored=OmniLight3D.new()
	moored.name="骨灯"
	moored.light_color=Color("65bed8")
	moored.omni_range=1.27
	moored.omni_attenuation=1.54
	moored.light_energy=.58
	bank.add_child(moored)

func _begin():
	pen=SurfaceTool.new()
	pen.begin(Mesh.PRIMITIVE_TRIANGLES)

func _finish(piece:MeshInstance3D):
	pen.generate_normals()
	piece.mesh=pen.commit()
	pen=null

func _v(p:Vector3,c:Color,w:float=0.):
	pen.set_color(c)
	pen.set_uv2(Vector2(w,0.))
	pen.add_vertex(p)

func _q(a:Vector3,b:Vector3,c:Vector3,d:Vector3,dye:Color,fade=.76,light=.0,left=.0,right=.0):
	panels+=1
	var bottom=Color(dye*fade,light)
	var top=Color(dye,light)
	_v(a,bottom,left)
	_v(b,bottom,right)
	_v(c,top,right)
	_v(c,top,right)
	_v(d,top,left)
	_v(a,bottom,left)

func _box(p:Vector3,size:Vector3,dye:Color):
	var a=p-size*.5
	var b=a+A*size.x
	var c=b+Z*size.z
	var d=c-A*size.x
	var h=U*size.y
	_q(a,b,b+h,a+h,dye*.83)
	_q(c,d,d+h,c+h,dye)
	_q(d,a,a+h,d+h,dye*.74)
	_q(b,c,c+h,b+h,dye*.91)
	_q(a+h,b+h,c+h,d+h,dye*1.14,.83)
	_q(d,c,b,a,dye*.57)

func _tube(a:Vector3,b:Vector3,r:float,t:float,dye:Color,n:int=8,fire:float=.0):
	var axis=(b-a).normalized()
	var u=axis.cross(U if absf(axis.y)<.91 else Z).normalized()
	var v=axis.cross(u)
	var start=u
	for i in n:
		var theta=(i+1)*TAU/n
		var end=u*cos(theta)+v*sin(theta)
		var k=.92+.15*end.y+.09*end.x+.038*sin(i*7.)
		_q(a+start*r,a+end*r,b+end*t,b+start*t,dye*k,.84,fire)
		start=end

func _rod(a:Vector3,b:Vector3,r:float,dye:Color,n=5):
	_tube(a,b,r,r,dye,n)

func _rope(a:Vector3,b:Vector3,drop:float,r:float,dye:Color,links:int=10):
	var start=a
	for i in links:
		var ratio=(i+1.)/links
		var end=a.lerp(b,ratio)-U*(4.*ratio*(1.-ratio)*drop)
		_rod(start,end,r,dye*(.90 if i%2 else 1.0),4)
		start=end

func _rim(hub:Vector3,along:Vector3,r:float,h:float,dye:Color,n=16):
	var a=along.normalized()
	var u=a.cross(U if absf(a.y)<.91 else Z).normalized()
	var v=a.cross(u)
	var start=hub+u*r
	for i in n:
		var t=(i+1)*TAU/n
		var end=hub+(u*cos(t)+v*sin(t))*r
		_rod(start,end,h,dye,5)
		start=end

func _lantern(anchor:Vector3,r:float,lit:Color,fixed=false):
	_rod(anchor,anchor-U*.11,.008,INK)
	var at=anchor-U*(.11+r*1.12)
	var low=at-U*r*.79
	var high=at+U*r*.79
	_tube(low-U*.018,low,r*.71,r*.64,BRONZE)
	_tube(low,at,r*.63,r,lit,8,.61)
	_tube(at,high,r,r*.63,lit,8,.68)
	_tube(high,high+U*.022,r*.86,r*.66,BRONZE)
	_rod(low,low-U*.088,.015,BIND)
	for k in [-.55,0.,.55]:
		var face=Z*sqrt(1.-k*k)+A*k
		_rod(low+face*r*.65,at+face*r,.0038,BRONZE,3)
		_rod(at+face*r,high+face*r*.65,.0038,BRONZE,3)
	var source=moored if fixed else lamp
	source.position=at+Z*.14
	source.light_color=lit
	source.visible=true

func _banner(mast:Vector3,w:float,h:float,cloth:Color):
	var n=10
	for i in n:
		var a=i/float(n)
		var b=(i+1.)/n
		var p=mast+Vector3(w*a,-.05*sin(a*2.),.044*sin(a*7.))
		var q=mast+Vector3(w*b,-.05*sin(b*2.),.044*sin(b*7.))
		var lower=p-U*(h*(1.-.15*a))
		var edge=q-U*(h*(1.-.15*b))
		var warm=cloth*(.91+.18*cos(a*TAU))
		if i>=7:
			var t=(i-7.)*.13
			_q(lower.lerp(p,.5-t),edge.lerp(q,.37-t),q,p,warm,.72,0.,a,b)
			_q(lower,edge,edge.lerp(q,.63+t),lower.lerp(p,.5+t),warm,.72,0.,a,b)
		else:_q(lower,edge,q,p,warm,.72,0.,a,b)
		_q(p-U*.016,q-U*.016,q,p,HONEY,.87,0.,a,b)
		_q(lower,edge,edge+U*.011,lower+U*.011,FLAX,.74,0.,a,b)
		if i in [1,2,3,4,5]:
			var m=p-U*(h*.35+sin((i-1.)*PI/4.)*.043)+Z*.006
			var o=q-U*(h*.35+sin(i*PI/4.)*.043)+Z*.006
			_q(m-U*.012,o-U*.012,o+U*.01,m+U*.01,HONEY,.84,.04,a,b)

func _windlass():
	# The axle is set obliquely to reveal the drum behind its brake wheel.
	var e=Vector3(.919,0,.394)
	var across=e.cross(U)
	var hub=U*.688
	_box(U*.116,Vector3(.86,.232,.43),TAR)
	_box(U*.246,Vector3(.89,.048,.46),BOARD)
	for offset in [-.286,.286]:
		_box(U*.256+A*offset+Z*(offset*.45),Vector3(.134,.083,.54),OAK)
		_rod(U*.272+A*offset-Z*.01,U*.272+A*offset+Z*.30,.019,BRONZE)
	for k in [-1.,1.]:
		var foot=hub+e*.291*k
		_box(foot-U*.225,Vector3(.151,.46,.204),BOARD)
		_box(foot-U*.04,Vector3(.185,.073,.231),BRONZE)
		_rod(foot-U*.07,foot+across*.32-U*.42,.066,OAK,4)
	_rod(hub-e*.48,hub+e*.57,.056,INK,8)
	_rod(hub-e*.25,hub+e*.25,.139,TAR,14)
	for k in 11:
		_rim(hub+e*(k-5.)*.041,e,.158,.025,FLAX*(.56+.06*(k%3)),12)
	_rope(hub+U*.16-e*.18,Vector3(-1.25,.99,-.19),.021,.024,OAK)
	var cleat=Vector3(.03,.232,-.78)
	_rope(hub+U*.15+e*.20,cleat,.085,.018,FLAX)
	_tube(cleat-U*.228,cleat+U*.048,.089,.059,BOARD)
	_tube(cleat+U*.048,cleat+U*.093,.086,.033,BRONZE)
	_rim(cleat,U,.066,.015,FLAX,10)
	var face=hub+e*.39
	_rim(face,e,.268,.039,INK,20)
	_rim(face+e*.029,e,.267,.024,BRONZE,20)
	_rim(face+e*.053,e,.266,.006,HONEY,20)
	for k in 8:
		var q=TAU*(k+.5)/8.
		var direction=across*cos(q)+U*sin(q)
		_rod(face,face+direction*.25,.023,BOARD if k%2 else OAK)
		_rod(face+direction*.26,face+direction*.348,.022,BRONZE)
		_rod(face+direction*.325,face+direction*.367,.025,OAK)
	_tube(face-e*.04,face+e*.085,.088,.087,BRONZE)
	_tube(face+e*.085,face+e*.112,.08,.046,HONEY)
	_tube(face+e*.112,face+e*.12,.046,.0,INK)

func _stave(at:Vector3,h:float,body:Color,crown:Color):
	# Turned timber, two copper bands and a narrow gleam on the upper lip.
	for seg in [[0.,.14,.16,.15,TAR],[.14,.22,.145,.11,BRONZE],[.22,.78,.106,.089,body],
		[.78,.84,.103,.115,crown],[.84,.94,.126,.152,body],[.94,1.,.16,.112,crown],
		[1.,1.04,.112,.0,body]]:
		_tube(at+U*(h*seg[0]),at+U*(h*seg[1]),seg[2],seg[3],seg[4],10)
	_tube(at+U*(h*.93),at+U*(h*.948),.158,.159,HONEY,10)

func _wharf(s:float,dye:Color):
	var fast=Vector3(0,.815,.0)
	_stave(Vector3.ZERO,1.01,dye,BRONZE)
	for i in 4:_rim(fast-U*(.067+i*.047),U,.105,.026,FLAX*(.79+.069*(i%2)),13)
	var direction=Vector3(-s*.89,-.311,.043)
	var other=fast+direction
	_rope(fast-U*.074,other,.094,.028,OAK)
	_rope(fast-U*.105,other-U*.013,.104,.017,FLAX)
	_stave(other-U*.536,.646,dye,BRONZE)
	_rope(fast+U*.04,Vector3(s*.658,2.23,-.16),.09,.025,TAR)
	_rope(other-U*.035,other+Vector3(-s*.93,-.33,.283),.125,.021,FLAX)
	_rod(other-U*.087,other+Vector3(.951,.316,-.134),.041,dye)
	if zone==1:
		# The tack is cleated to the quay. A double stitched edge holds
		# the linen panel and the loose hems flutter independently.
		var tack=fast+Vector3(.074,.202,-.15)
		_rope(fast,tack,.012,.017,BRONZE)
		for k in 10:
			var t=k*.1
			var u=t+.1
			var x=tack+Vector3(.51*t,1.769*t,.08*sin(4.*t))
			var y=tack+Vector3(.51*u,1.769*u,.08*sin(4.*u))
			var lo=tack+Vector3(.86*t,1.31*t,.162*sin(4.*t))
			var hi=tack+Vector3(.86*u,1.31*u,.162*sin(4.*u))
			_q(x,lo,hi,y,Color("c68436"),.79,.0,.0,.32)
			_rod(x,y,.014,OAK)
			_rod(x.lerp(lo,.13),y.lerp(hi,.13),.008,BRONZE,4)
			if k in [3,6,8]:_rod(x,lo,.017,BIND)
		_rod(fast+U*.069,tack-A*.038,.013,OAK)

func _tassel(at:Vector3,size:float,thread:Color):
	_tube(at-U*.031,at,.038,.015,BRONZE)
	_tube(at-U*.075,at-U*.031,.012,.036,HONEY)
	for i in 5:
		var end=Vector3((i-2)*.024,-size,.013*sin(i))
		_tube(at-U*.064,at+end,.008,.017,thread*(.84+.137*cos(i*4.)),5)
		_rod(at+end,at+end-U*.034,.008,FLAX,4)

func _curtain():
	# Folds gather at the knot. The outer valance and two lines of gold
	# thread continue out of view at the top of the miniature.
	var red=Color("92242a")
	var rows=[]
	for j in 13:
		var h=j/12.
		var y=.064+3.62*h+maxf(0.,h-.9)*7.
		var pleats=[]
		var cinch=absf(h-.344)
		var width=.198+1.53*pow(cinch,1.62)
		for i in 27:
			var t=i/26.
			var x=-.432+width*t+.047*sin(5.*h)
			var z=(.047+.064*cinch)*sin(t*PI*9.)-.036*t-.11*h
			pleats.append(Vector3(x,y,z))
		if j>0:
			var last=rows.back()
			for i in 26:
				var tone=red*(.73+.26*cos(i*PI*9./26.))
				var dye=BRONZE if i in [23,25] else tone
				_q(last[i],last[i+1],pleats[i+1],pleats[i],dye,.92)
		rows.append(pleats)
	var knot=Vector3(-.171,1.298,.068)
	for i in 3:_rope(knot+Vector3(-.408,.083+i*.036,.031),knot-U*(i*.023),.032,.019,FLAX)
	_rope(knot,knot+Vector3(.11,-.31,.112),.017,.018,OAK)
	_tassel(knot+Vector3(.11,-.31,.112),.336,BIND*1.28)
	# A drum set down on a cross-legged stand.
	var axle=Vector3(.264,.641,.069)
	var normal=Vector3(.54,.082,.837).normalized()
	for s in [-1.,1.]:
		var end=axle+normal*s*.185
		_tube(axle,end,.267,.224,BIND,18)
		_rim(end,normal,.225,.019,BRONZE,18)
		_rod(end-U*.14,axle+Vector3(-s*.255,-.56,.03),.036,OAK)
		_rod(end-U*.143,end+Vector3(.0,-.15,.18),.013,HONEY)
	var face=axle+normal*.188
	_tube(face,face+normal*.024,.216,.0,Color("cd9151"),18)
	_rim(face+normal*.034,normal,.091,.013,BIND,16)
	for i in 16:
		var angle=i*TAU/16.
		var pin=face+normal*.02+(normal.cross(U)*cos(angle)+U*sin(angle))*.188
		_tube(pin,pin+normal*.018,.012,.003,HONEY,5)
	_rod(face+Vector3(-.30,.015,.153),face+Vector3(.259,-.32,.102),.014,BOARD)

func _lotus(center:Vector3,scale:float,dye:Color):
	var w=.168*scale
	for k in 9:
		var phi=TAU*k/9.
		var r=Vector3(cos(phi),0,sin(phi))*w
		var a=r.cross(U)*.453
		var petal=center+r*1.29+U*w*(.95+.193*cos(k*4.))
		var ridge=center+r*.92+U*w*.35
		_q(center,ridge+a,petal,ridge-a,dye*(.88+.115*cos(k*5.)),.47,.33)
	_tube(center+U*w*.42,center+U*w*1.52,w*.38,.006,GLOW,6,.93)
	_rim(center,U,w*1.55,.007,BRONZE,14)
	for i in 3:
		var p=center+Z*(.179+i*.077)-A*(w*(.64-i*.12))
		_tube(p,p+A*(w*(1.3-i*.28)),.011,.003,dye,3,.34)

func _festival():
	for entry in [[-.62,.126,.74],[-.382,-.282,.49],[.0,.03,1.07],[.56,-.005,.48],[.91,.267,.83]]:
		_lotus(Vector3(entry[0],0.,entry[1]),entry[2],Color("dc4736"))
	lamp.position=Vector3(0,.266,.0)
	lamp.light_color=Color("ff7733")
	lamp.visible=true

func _cog(hub:Vector3,rad:float,count:int):
	# A hollow, keyed brass cog with separate teeth and spoke flanges.
	var normal=Vector3(-.47,.073,.879).normalized()
	var u=U.cross(normal).normalized()
	var v=normal.cross(u)
	var foot=hub-normal*.063
	_rim(foot,normal,rad*.82,rad*.117,TAR,count)
	_rim(hub,normal,rad*.839,rad*.095,BRONZE*.87,count)
	_rim(hub+normal*.028,normal,rad*.813,rad*.021,HONEY,count)
	_rim(hub-normal*.025,normal,rad*.428,rad*.041,OXIDE,count)
	for k in count:
		var step=TAU*k/count
		var r=u*cos(step)+v*sin(step)
		var edge=normal.cross(r)
		var q=hub+r*rad*.882
		var spread=edge*(rad*.997/count)
		var a=q-spread*1.32
		var b=q+spread*1.32
		var c=q+r*rad*.149+spread*.89
		var d=q+r*rad*.149-spread*.89
		var back=normal*.081
		_q(a,b,c,d,BRONZE)
		_q(d,c,c-back,d-back,HONEY)
		_q(a,d,d-back,a-back,OAK)
		_q(c,b,b-back,c-back,OAK)
		if k%3==0:
			_rod(foot,foot+r*rad*.825,rad*.086,BRONZE)
			_rod(hub,hub+r*rad*.826,rad*.021,HONEY)
			var pin=hub+r*rad*.63
			_tube(pin,pin+normal*.018,rad*.044,rad*.032,OXIDE,6)
			_tube(pin+normal*.018,pin+normal*.025,rad*.032,.0,HONEY,6)
	_tube(foot-normal*.121,hub+normal*.043,rad*.194,rad*.154,OXIDE)
	_tube(hub+normal*.043,hub+normal*.081,rad*.154,rad*.119,BRONZE)
	_tube(hub+normal*.081,hub+normal*.086,rad*.117,.0,Color("467b74"))
	_rim(hub+normal*.08,normal,rad*.126,rad*.02,HONEY,10)

func _works():
	_box(Vector3(.0,.184,-.064),Vector3(.978,.35,.423),SEA*.71)
	for j in [-.19,.21]:
		var post=Vector3(j,.0,-.11)
		_stave(post,.672,SEA,BRONZE)
		_rod(post+U*.608,post+Vector3(-.095,.608,.171),.056,BRONZE,8)
	_cog(Vector3(.01,.581,.025),.402,18)
	_cog(Vector3(-.621,.445,.169),.248,12)
	_rod(Vector3(-.61,.445,.141),Vector3(-.443,.064,.059),.048,BRONZE)
	_rod(Vector3(-.7,.145,.25),Vector3(.75,.545,.27),.081,SEA)

func _pendulum():
	# The suspension is masked behind the upper eave, not attached to the sky.
	var at=-U*3.426
	for x in [-.041,.041]:
		_rod(A*x,at+A*x,.012,BOARD,4)
	for y in [.278,.658,1.62,2.32]:
		_tube(at+U*y,at+U*(y+.046),.071,.071,BRONZE)
	var n=16
	for j in 8:
		var phi=-PI*.5+j*PI/8.
		var next=phi+PI/8.
		var tint=Color("9b5923") if j in [1,2,5,6] else Color("734129")
		_tube(at+U*(.282*sin(phi)),at+U*(.282*sin(next)),.257*cos(phi),.257*cos(next),tint,n)
	_rim(at,U,.264,.015,HONEY,18)
	for side in [-1.,1.]:
		_tube(at+U*(side*.226),at+U*(side*.302),.166,.084,BRONZE)
		_rim(at+U*(side*.223),U,.164,.014,OXIDE)
	_rim(at+Z*.222,Z,.136,.018,HONEY)
	for i in 8:
		var p=at+Z*.24+(A*cos(i*PI/4.)+U*sin(i*PI/4.))*.164
		_rod(p,p.lerp(at+Z*.238,.18),.008,HONEY,4)
	_tube(at+Z*.233,at+Z*.274,.096,.064,SEA)
	_tube(at+Z*.274,at+Z*.287,.064,.0,Color("7cd5c8"),8,.71)
	_tube(at-U*.302,at-U*.486,.079,.0,HONEY)

func _rib(root:Vector3,s:float,height:float,dye:Color):
	var base=root
	for j in 12:
		var k=(j+1.)/12.
		var pt=root+Vector3(s*(1.26*k*k-.24*k),height*(k-.27*k*k),-.145*k)
		var r=.186*(1.-j/12.)+.012
		_tube(base,pt,r,r-.014,dye*(.72+.235*k),10)
		var a=base+Z*(r*.957)
		var b=pt+Z*((r-.014)*.957)
		_rod(a,b,.006,dye*1.25,3)
		if j in [1,2,7]:
			_tube(base,base.lerp(pt,.217),r+.012,r+.008,BRONZE,10)
		base=pt
	return base

func _fan(root:Vector3,s:float,dye:Color):
	for i in 7:
		var theta=(i-3.)*.269
		var tip=root+Vector3(s*(.31+.36*sin(theta)),.48*cos(theta)+.083*sin(i*4.),.15*sin(theta))
		var elbow=root.lerp(tip,.61)-A*s*.079
		_tube(root,elbow,.038,.017,dye,5)
		_tube(elbow,tip,.018,.012,dye,5,.06)
		var bud=elbow.lerp(tip,.63)+Vector3(.08*s,.056,-.048)
		_rod(elbow,bud,.013,dye)
		_tube(tip,tip+U*.058,.021,.002,Color("9dd8dc"),5,.52)
		_tube(bud,bud+U*.029,.018,.0,Color("69e4dd"),5,.42)

func _rock(at:Vector3,w:float,h:float,dye:Color):
	var levels=[Vector2(-.34,.81),Vector2(.24,1.),Vector2(.76,.733),Vector2(1.,.086)]
	for j in range(3):
		var a=levels[j]
		var b=levels[j+1]
		for k in 11:
			var p=(k+j*.142)*TAU/11.
			var q=(k+1.+j*.142)*TAU/11.
			var start=Vector3(cos(p),.108*sin(3.*p),.68*sin(p))*w*(.92+.11*sin(2.*p))
			var end=Vector3(cos(q),.108*sin(3.*q),.68*sin(q))*w*(.92+.11*sin(2.*q))
			var low=at+U*a.x*h
			var high=at+U*b.x*h
			_q(low+start*a.y,low+end*a.y,high+end*b.y,high+start*b.y,dye*(.87+.19*sin(k*5.)),.64)

func _reef():
	var tip=_rib(Vector3(-.296,0.,0.),1.,1.847,Color("a4b9a9"))
	_rock(Vector3(.012,.137,.031),.326,.411,Color("16364c"))
	_rock(Vector3(.152,.171,.076),.198,.241,Color("235755"))
	_rock(Vector3(-.316,.238,.069),.275,.231,Color("253348"))
	_fan(Vector3(.049,.406,.011),1.,Color("913958"))
	_fan(Vector3(-.2,.578,.132),1.,Color("285876"))
	_rope(tip,Vector3(-.309,.635,.12),.343,.016,SEA)
	for j in 4:_rim(Vector3(-.286,.594+.037*j,.0),U,.158,.021,SEA)
	_lantern(tip-A*.09-U*.029,.095,Color("83e2fb"),true)

func _leaf(at:Vector3,n:float,r:float,dye:Color):
	var stem=Vector3(cos(n),sin(n),.14*sin(n*7.))
	var turn=stem.cross(Z).normalized()
	_rod(at,at+stem*r*.36,.005,BOARD,3)
	var base=at+stem*r*.30
	for k in 5:
		var a=(k-2.)*.61
		var p=base+(stem*cos(a)+turn*sin(a))*r*(.835+.177*cos(a*2.))
		var w=turn*cos(a)-stem*sin(a)
		var center=base.lerp(p,.57)+Z*.01
		_q(base,center+w*r*.188,p,center-w*r*.16,dye*(.897+.16*cos(n+k*4.)),.55)

func _maple():
	# Branches turn back towards the gate; every leaf belongs to a twig.
	var joints=[Vector3(.86,2.65,-.43),Vector3(.28,2.293,-.382),
		Vector3(-.056,2.22,-.41),Vector3(-.47,1.903,-.346),Vector3(-1.13,1.808,-.263)]
	for i in range(4):
		var r=.084-i*.017
		var mid=joints[i].lerp(joints[i+1],.535)-U*(.047 if i%2 else -.029)+Z*.021
		_tube(joints[i],mid,r,r-.004,TAR,7)
		_tube(mid,joints[i+1],r-.005,r-.014,TAR,7)
		_tube(joints[i]+Z*r*.88+U*r*.35,mid+Z*r*.88+U*r*.35,.009,.004,BOARD,4)
		_tube(mid+Z*r*.84+U*r*.35,joints[i+1]+Z*r*.8+U*r*.33,.005,.002,OAK,4)
	for j in 9:
		var i=1+j%3
		var start=joints[i].lerp(joints[i+1],.19+floori(j/3.)*.32)
		var branch=start+Vector3(-.18-.074*sin(j*4.),.326*cos(j*3.16),.136*sin(j*5.))
		var bend=start.lerp(branch,.56)+A*.041
		_tube(start,bend,.022,.012,BOARD,5)
		_tube(bend,branch,.013,.005,BOARD,5)
		for k in 6:
			var tone=[Color("86251c"),Color("b04121"),Color("d96f28")][(j+k)%3]
			var sprout=branch.lerp(bend,k*.25) if k<=4 else bend.lerp(start,.53)
			_leaf(sprout,PI+1.343*cos(j*8.+k*5.),.119+.048*sin(k*5.+.2),tone*1.12)
	var bud=joints[-1]-A*.144+U*.036
	_tube(joints[-1],bud,.027,.004,BOARD)
	_leaf(bud,PI*.88,.113,Color("db5c21"))
	_leaf(bud,PI*1.267,.096,Color("9f2a1c"))
	_tassel(joints[3],.31,BIND)
	_wharf(1.,Color("652521"))

func _tribute():
	for j in range(2):
		var origin=Vector3(j*.48,-.24,-j*.361)
		var top=origin+U*(1.656-j*.36)
		_stave(origin,.573,Color("58332d"),BRONZE)
		_tube(origin,top,.042,.028,Color("762621"))
		_rod(top-A*.184,top+A*.403,.023,HONEY)
		_tube(top,top+U*.165,.074,.0,BRONZE)
		_banner(top-U*.10,.67-j*.22,.32-j*.071,Color("b43a25"))
		for i in range(3):
			_tube(origin+U*(.591+.048*i),origin+U*(.621+.048*i),.059,.059,BRONZE)
		_tassel(top-A*.157,.333,BIND)
	_rope(Vector3(.0,.668,.0),Vector3(.48,.814,-.361),.13,.018,BRONZE)
	_rod(Vector3(.0,.179,.0),Vector3(.48,.179,-.361),.075,BOARD,6)
	_rod(Vector3(.0,.247,.0),Vector3(.48,.247,-.361),.011,HONEY)

func _bell_chain():
	for n in 28:
		var root=Vector3(.021*n,.122*n,0.)
		var along=Z if n%2 else A
		var lean=A*.013
		var top=root+U*.082
		var last=top+lean
		for j in range(1,9):
			var angle=j*TAU/8.
			var end=root+(U*.093+lean)*cos(angle)+along*.063*sin(angle)
			_rod(last,end,.019,BRONZE if n%4==0 else OXIDE,4)
			last=end
	var hub=-U*.126
	for spec in [[.0,.082,.081,.147],[-.081,.147,.336,.184],[-.417,.184,.063,.23],[-.48,.23,.046,.246]]:
		var a=hub+U*spec[0]
		_tube(a,a-U*spec[2],spec[1],spec[3],BRONZE,16)
	for h in [.144,.177,.417,.48]:_rim(hub-U*h,U,.167 if h<.2 else .226,.014,HONEY,12)
	_tassel(hub-U*.476,.422,BIND)

func _wing_lights():
	for k in 3:
		var top=Vector3(.37*k,.0,-.03*k)
		var end=top-U*(1.31+.19*cos(k*4.))
		_rod(top,end,.016,BIND)
		_lantern(end,.092,Color("ee7e3d"))
		_tassel(end-U*.367,.253,BIND*1.17)

func prepare(map_id:int,boss:bool,pivot:float,prop_scale:float,tall:bool):
	var key=[map_id,boss,pivot,prop_scale,tall]
	if built_for==key:
		water.visible=water.mesh!=null
		return
	built_for=key
	zone=map_id
	panels=0
	lamp.visible=false
	moored.visible=false
	lamp.light_color=GLOW
	var side=1. if map_id%2 else -1.
	bank.position=Vector3(pivot*side*.757,0.,1.10)
	bank.scale=Vector3.ONE*prop_scale
	_begin()
	match zone:
		0:_windlass()
		1:_wharf(side,BOARD)
		2:_curtain()
		3:_works()
		4:_reef()
		5:_maple()
	_finish(bank)
	# The original painting supplies the boats and the far shoreline.
	# Do not reuse a previous room's model or leave its lamp suspended.
	water.visible=boss or zone in [2,3]
	bow=Vector3.ZERO
	yaw=0.
	motion="still"
	if not water.visible:
		water.mesh=null
		water.transform=Transform3D.IDENTITY
		return
	var scale=1.
	_begin()
	if zone==3:
		motion="swing"
		bow=Vector3(-pivot*(.791 if boss else .238),4.68,-4.6)
		_pendulum()
	elif boss:
		scale=.824
		bow=Vector3(pivot*.978,-.261,-3.43)
		match zone:
			0:
				bow.y=1.639
				_bell_chain()
			1,5:
				bow.x=-pivot*.981
				_tribute()
			2:
				bow.y=4.402
				_wing_lights()
			4:
				_rib(Vector3.ZERO,-1.,2.395,Color("77939c"))
				_fan(U*.184,-1.,Color("326461"))
	else:
		# The theatre's floating votive lamps rest on the waterline.
		bow=Vector3(-pivot*.37,-.20,-4.83)
		scale=1.05
		yaw=-.12
		motion="float"
		_festival()
	water.scale=Vector3.ONE*scale*(.86 if tall else 1.)
	_finish(water)

func update(clock:float,lit:Dictionary,_follow:float):
	if zone<0:return
	pigment.set_shader_parameter("rim",lit.rim)
	pigment.set_shader_parameter("clock",clock)
	pigment.set_shader_parameter("glow",.81+lit.power*.18)
	var shift=Vector3.ZERO
	var angle=Vector3(0.,yaw,0.)
	match motion:
		"float":
			shift.y=.018*sin(clock*1.55)
			angle+=Vector3(.012*cos(clock*1.37),0.,.011*sin(clock*1.23))
		"swing":angle.z=.066*sin(clock*1.692)
	water.position=bow+shift
	water.rotation=angle
	lamp.light_energy=.63+.046*sin(clock*3.2)
