extends RefCounted
## Pressed over the illustration, inside the moving card transform. The
## left half is the only part guaranteed to show in a hand of ten.
var _plates={}

func _post(f,index:int)->bool:
	return f.s.foe_hp>0 and f.can_mail(index)

func fire_state(f,index:int)->int:
	if index<0 or f.s.get("kindled",-1)!=index:return 0
	if f.view().get("threat",{}).get("pending",false):return 2
	return int(_post(f,index))

func notes(f,index:int,id:String,terms)->Array:
	if id=="wet":
		terms.TERMS["湿信"]="占一次抽牌，不能打出或寄信。三色截击可洗去它，补抽1张。轮末自行散去。"
		return ["湿信"]
	var result=[]
	if f.s.get("sealed",-1)==index:
		terms.TERMS["上锁"]="集齐一组邮戳就开锁。锁着时不能打出或寄信，留到轮末也无效。"
		result.append("上锁")
	var fire=fire_state(f,index)
	if fire:
		var title="着火" if fire==2 else "余火"
		var detail="收手前打出或拆招，可免本战烧毁。" if fire==2 else ""
		if _post(f,index):detail+="花1能寄出，反烧主敌，穿盾12伤。"
		terms.TERMS[title]=detail
		result.append(title)
	return result

func wet(p,printer,r:Rect2,card:Dictionary,focus:bool):
	var u=r.size.x
	var inset=u*.038
	var edge=Color("b3bfab")
	var dye=Color("263944")
	var rust=Color("762d26")
	var top=r.position+Vector2.ONE*inset
	var art=Rect2(top,Vector2(u-2*inset,r.size.y*.405-inset))
	var title=Rect2(r.position.x+inset*.5,art.end.y-1,u-inset,r.size.y*.152)
	var paper=Rect2(top.x,title.end.y,art.size.x,r.end.y-title.end.y-r.size.y*.122)
	var foot=Rect2(title.position.x,paper.end.y,title.size.x,r.end.y-paper.end.y-inset*.52)
	if focus:p.box(r.grow(4),Color("e8cc8936"),Color("ffde99"),u*.08,3)
	p.box(r,dye,edge,u*.065,u*.016)
	p.box(r.grow(-u*.018),Color.TRANSPARENT,Color("7699a1"),u*.05,u*.006)
	letter(p,art)
	printer._stock.apply(p,paper,1,"field")
	p.draw_rect(paper,Color("60748843"))
	p.box(title,dye,edge,3,1.6)
	for end in [title.position.x+inset*2,title.end.x-inset*2]:
		p.diamond(Vector2(end,title.get_center().y),u*.028,edge)
	p.txt(title,card.name,u*.133,Color("fff3ca"),1,true)
	printer._print_text(p,card.text,paper.grow(-u*.03),u*.103)
	p.box(foot,rust,Color("e7bc89"),u*.029,1.4)
	p.txt(foot,"占一次抽牌",u*.096,Color("fff1d1"),1,true)
	var radius=u*.108
	var center=r.position+Vector2.ONE*(radius+u*.022)
	p.dot(center,radius+2,Color("291922"))
	p.dot(center,radius,rust)
	p.draw_arc(center,radius*.77,0,TAU,28,Color("ffe6b1"),u*.017,true)
	var slash=Vector2(1,-1)*radius*.53
	p.line(center-slash,center+slash,Color("ffe6b1"),u*.021)

# All metal and pigment are drawn in coordinates of a 186 × 96 card window.
# No extra CanvasItem, hit surface or timer outlives the sheet.
const WINDOW=Vector2(186.,96.)
const UV=[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]

func _print(key:String)->Texture2D:
	if _plates.has(key):return _plates[key]
	var strokes=""
	match key:
		"letter":strokes=LETTER
		"ring":strokes=RING
		"edge":strokes=EDGE
		"clip":strokes=CLIP
		"body":strokes=BODY
		"arch":strokes=ARCH
		"char":strokes=CHAR
		"light":strokes=LIGHT
		"flame":strokes=FLAME
	var image=Image.new()
	if image.load_svg_from_string(SHEET+strokes+"</svg>")!=OK:
		push_error("Unreadable hand mark "+key)
		return null
	image.fix_alpha_edges()
	image.generate_mipmaps()
	_plates[key]=ImageTexture.create_from_image(image)
	return _plates[key]

func letter(p,area:Rect2):
	p.draw_texture_rect(_print("letter"),area,false)

func _piece(p,key:String,area:Rect2,at:Vector2,size:Vector2,angle:float,alpha:float,mirror:bool=false):
	if alpha<=.002 or size.x<.1 or size.y<.1:return
	var dx=Vector2.from_angle(angle)*size.x*.5
	var dy=Vector2(-sin(angle),cos(angle))*size.y*.5
	var local=PackedVector2Array([at-dx-dy,at+dx-dy,at+dx+dy,at-dx+dy])
	var scale=area.size/WINDOW
	for i in 4:
		local[i]=area.position+local[i].clamp(Vector2.ZERO,WINDOW)*scale
	var uv=PackedVector2Array([UV[1],UV[0],UV[3],UV[2]]) if mirror else PackedVector2Array(UV)
	p.draw_primitive(local,PackedColorArray([Color(Color.WHITE,alpha)]),uv,_print(key))

# Links turn their narrow edge through the openings of the broad links.
# Both ends are fixed to crimped metal at the paper edge. The released end
# kicks toward its own corner, leaving the opposite half behind.
func _chain(p,area:Rect2,a:Vector2,b:Vector2,side:int,layer:int,slack:float,recoil:float,alpha:float):
	var distance=a.distance_to(b)
	if alpha<.005 or distance<8.:return
	var links=6 if side<0 else 11
	var height=(3.+slack*9.) if layer==0 else 1.+slack*6.
	var wave=(1. if layer==0 else -1.)*recoil*11.
	var points=PackedVector2Array()
	for i in links+1:
		var k=float(i)/links
		var pt=a.lerp(b,k)
		pt.y+=4.*k*(1.-k)*height+sin(k*PI*2.)*wave
		points.append(area.position+pt*area.size/WINDOW)
	p.draw_polyline(_offset_path(points,2.),Color("100d17",.59*alpha),8.,true)
	p.draw_polyline(points,Color("191622",.54*alpha),5.,true)
	for i in links:
		var k=(i+.5)/links
		var mid=(points[i]+points[i+1])*.5
		var narrow=i%2==layer
		var angle=(points[i+1]-points[i]).angle()
		var pos=(mid-area.position)*WINDOW/area.size
		var size=Vector2(14.8,6.4) if narrow else Vector2(16.6,9.8)
		var fade=alpha*(1.-recoil*k*.20)
		_piece(p,"edge" if narrow else "ring",area,pos,size,angle,fade)

func _offset_path(points:PackedVector2Array,height:float)->PackedVector2Array:
	var shifted=points.duplicate()
	for i in shifted.size():shifted[i].y+=height
	return shifted

func _clasp(p,area:Rect2,motion:Dictionary):
	var moving=not motion.is_empty() and p.get("_motion")==true
	var time=p.t-motion.at if moving else .4
	var release=moving and motion.opening
	var catch=smoothstep(-.055,.084,time)
	var opening=smoothstep(.047,.139,time) if release else 1.-smoothstep(.073,.165,time)
	var part=smoothstep(.114,.306,time) if release else 1.-catch
	var recoil=sin(part*PI)
	var opacity=1.-smoothstep(.196,.32,time) if release else smoothstep(-.064,-.002,time)
	if opacity<.001:return
	var snap=sin(clampf((time-.102)/.132,.0,1.)*PI)
	var scale=area.size/WINDOW
	var mid=Vector2(69.+(3. if release else -2.)*recoil,64.+snap*1.35)
	# The face darkens under the pressure of the binding. Keep both
	# printed seals and the curved outer corners out of the wash.
	p.draw_rect(Rect2(area.position+Vector2(6,1)*scale,Vector2(174,94)*scale),Color("092336",.33*opacity))
	for layer in 2:
		for side in [-1,1]:
			var sign_y=(1 if layer==0 else -1)*side
			var anchor=Vector2(8. if side<0 else 178.,62.+sign_y*16.)
			var joint=mid+Vector2(side*6.,sign_y*.9)
			var end=joint.lerp(anchor,part*.65)
			end.y+=sign_y*recoil*6.
			_chain(p,area,anchor,end,side,layer,1.-catch,recoil,opacity)
			_piece(p,"clip",area,Vector2(9. if side<0 else 177.,anchor.y),Vector2(18.,17.),0.,opacity,side>0)
	var arc=mid+Vector2(-2.2*opening,-7.-7.*opening)
	var body=mid+Vector2(4.*part,6.+part*6.)
	var alpha=opacity*(1.-smoothstep(.172,.279,time) if release else smoothstep(-.014,.057,time))
	_piece(p,"arch",area,arc,Vector2(24,23),-.11-opening*.22,alpha)
	_piece(p,"body",area,body,Vector2(36,27),-.077+recoil*.16,alpha)
	var spark=clampf((time-.114)/.12,0.,1.)
	if moving and spark>0. and spark<1.:
		var point=area.position+(mid+Vector2(7,-5))*scale
		for i in 4:
			var dir=Vector2.from_angle(i*1.72+.37)
			var tip=point+dir*(7.+spark*11.)*scale
			p.line(tip,tip+dir*(4.*sin(spark*PI)),Color("fdecab",1.-spark),1.6)

# A flame is a stack of small strips of the same translucent wash. Each
# strip follows the previous one with a progressively larger drift. The
# paper-side root stays fixed, including during the hand's rotation.
const TONGUES=[
	[7.,60.,14.,13.,.5],[13.,73.,18.,21.,1.8],[23.,69.,13.,13.,.8],
	[29.,78.,24.,31.,3.7],[41.,82.,19.,32.,2.3],[52.,87.,30.,40.,.9],
	[63.,87.,24.,57.,2.2],[71.,89.,20.,29.,3.8],[84.,90.,23.,34.,1.7],
	[95.,91.,13.,14.,2.7],[107.,94.,11.,9.,1.3]
]

func _tongue(p,area:Rect2,spec:Array,t:float,power:float):
	var root=Vector2(spec[0],spec[1])
	var phase=spec[4]
	var width=spec[2]*(.91+.12*cos(t*10.+phase))*power
	var h=spec[3]*(.92+.16*sin(t*8.+phase)+.08*sin(t*17.+phase*3.))*power
	var tint=PackedColorArray([Color(Color.WHITE,.91+.09*cos(phase+t*6.))])
	var previous=Vector2.ZERO
	var prev_span=Vector2.ZERO
	var uv=1.
	var scale=area.size/WINDOW
	var texture=_print("flame")
	for i in 9:
		var a=i*.125
		var drift=sin(phase+t*8.-a*7.)*a*.116+sin(phase*.8+t*3.1)*a*.061
		var pt=root+Vector2(drift*h+a*a*3.,-h*a)
		var half_span=minf(pt.x-.35,width*.5*(.92+.082*sin(a*6.+t*9.+phase)))
		pt=area.position+pt*scale
		var span=Vector2(half_span*scale.x,0)
		if i:
			var coords=PackedVector2Array([previous-prev_span,previous+prev_span,pt+span,pt-span])
			var sample=PackedVector2Array([Vector2(0,uv),Vector2(1,uv),Vector2(1,1.-a),Vector2(0,1.-a)])
			p.draw_primitive(coords,tint,sample,texture)
		previous=pt
		prev_span=span
		uv=1.-a

func _singe(p,area:Rect2,severe:bool):
	var animate=p.get("_motion")==true
	var t=p.t if animate else .7
	var shade=1. if severe else .59
	p.draw_texture_rect(_print("char"),area,false,Color(Color.WHITE,shade))
	if severe:
		for flame in TONGUES:_tongue(p,area,flame,t,1. if animate else .70)
	elif animate:
		for i in [5,8]:_tongue(p,area,TONGUES[i],t,.26)
	p.draw_texture_rect(_print("light"),area,false,Color(Color.WHITE,.82+.15*sin(t*8.) if severe else .48))
	if not animate or not severe:return
	# Embers are confined to the original picture even at full lift.
	for i in 6:
		var phase=fposmod(t*(.97+.08*i)+i*.352,1.)
		var at=Vector2(13.+i*14.+sin(t*6.+i*1.5+phase*4.)*3.,62.+i*4.-phase*(17.+i*6.))
		var pos=area.position+at*(area.size/WINDOW)
		p.dot(pos,2.45*sin(PI*phase),Color("ff7621",.49))
		p.dot(pos,1.03*sin(PI*phase),Color("fff5b7"))

func mark(p,area:Rect2,locked:bool,fire:int,motion:Dictionary={}):
	if locked or not motion.is_empty():_clasp(p,area,motion)
	if fire:_singe(p,area,fire==2)

# The printed card peels away in the same pose it had in the fan. The
# broken edge travels through the paper; the loose remnants outlive it.
func _edge(p,r:Rect2,progress:float,burn:bool):
	var front=PackedVector2Array()
	var tint=Color("ff8b22" if burn else "8ddfe6")
	for i in 49:
		var x=i/48.
		var ripple=sin(x*12.+progress*5.)*.036+sin(x*29.-progress*2.)*.019+cos(x*91.+progress*7.)*.004
		var y=clampf(1.1-progress*1.39+x*.18+ripple,0.,.999)
		front.append(r.position+Vector2(x,y)*r.size)
	if progress<.09:return
	var covered=front.duplicate()
	covered.append(r.end)
	covered.append(Vector2(r.position.x,r.end.y))
	if covered.size()>=3:
		p.poly(covered,Color("43202a" if burn else "bfeaed",.94))
		p.draw_polyline(front,Color(tint,.34),10.,true)
		p.draw_polyline(front,tint,3.,true)
		p.draw_polyline(front,Color("fff5ae" if burn else "efffff"),1.,true)

func depart(p,motion,job:Dictionary,size:Vector2)->bool:
	var burn=job.kind=="burn"
	var fade=job.kind=="fade"
	var seconds=.54 if burn else (.245 if fade else .42)
	var t=maxf(0.,p.t-job.at)/seconds
	if t>=1.:return true
	var origin=job.start
	var u=clampf(t/.61,0.,1.)
	var at=origin+Vector2(-14.*u,(-29. if burn else -12.)*u)
	if u<1.:
		var amount=1.-smoothstep(.095,.99,u)
		if amount>.03:
			var r=Rect2(at-size*.5,size)
			motion.paper(p,at,job.angle+u*(.09 if burn else -.14),amount)
			p.cards.paint(p,job.id,r)
			if burn:mark(p,p.cards._marked_art,false,2)
			_edge(p,r,u,burn)
			p.set_print_transform(p.offset,0,Vector2.ONE*p.zoom)
	if fade:return false
	var shade=Color("fa9133" if burn else "6cc6cb")
	var gold=Color("ffeb88" if burn else "d9fff8")
	for i in (17 if burn else 11):
		var a=(t-.08-fmod(i*.141,.4))/.52
		if a<=0. or a>=1.:continue
		var sign_x=1. if i%2==0 else -1.
		var base=origin+Vector2(sin(i*4.2)*size.x*.32,39.-fmod(i*31.,92.))
		var delta=Vector2(sign_x*(18.+fmod(i*17.,32.)),-69.-fmod(i*23.,79.))
		var pos=base+delta*a+Vector2(sin(a*7.+i)*9.,(16. if burn else 96.)*a*a)
		var length=sin(a*PI)*(2.4+i%4)
		if burn and i%3==0:
			var wing=Vector2.from_angle(a*11.+i)*length
			p.line(pos-wing,pos+wing,Color("36202d",1.-a),length*.9)
			p.line(pos,pos+wing,Color(shade,1.-a),length*.32)
		else:
			p.dot(pos,length*1.95,Color(shade,.15))
			p.dot(pos,length*.73,Color(shade,.95))
			p.dot(pos-Vector2(0.,length*.25),length*.37,gold)
	return false

func _arc(a:Vector2,b:Vector2,k:float,height:float)->Vector2:
	return a.lerp(b,k)-Vector2(0,4.*height*k*(1.-k))

func _fire_path(t:float,start:Vector2,grip:Vector2,addr:Vector2,target:Vector2,impact:float)->Vector2:
	if t<=.19:return _arc(start,grip,smoothstep(0.,.157,t),38.)
	# Follow the winged letter to its crest. Only the cinder breaks away.
	var leave=.321
	var crest=_arc(grip,addr,smoothstep(.19,.42,minf(t,leave)),55.)
	if t<leave:return crest
	var phase=clampf((t-leave)/maxf(.04,impact-leave),0.,1.)
	return _arc(crest,target,lerpf(phase*phase,phase,.72),72.)

func postage(p,event:Dictionary,t:float,wrist:Vector2,addr:Vector2,target:Vector2):
	var impact=event.foe_time
	var grip=wrist+Vector2(17,-28)
	var previous=Vector2.ZERO
	for i in range(12,-1,-1):
		var when=t-i*.0027
		if when<0 or when>impact:continue
		var at=_fire_path(when,event.from,grip,addr,target,impact)
		var weight=(1.-i*.075)*smoothstep(.0,.05,when)
		var wind=Vector2(sin(i*.63+t*25.),cos(i*.84+t*27.))
		at+=wind*i*.47
		if previous!=Vector2.ZERO and weight>.01:
			p.line(previous,at,Color("ff6320",.19*weight),26.*weight)
			p.line(previous,at,Color("f14e0d",.94*weight),12.*weight)
			p.line(previous,at,Color("ffeb84",weight),5.5*weight)
			if i%3==1:p.dot(at+wind*(i+7.),weight*2.8,Color("ffb452"))
		if i==0:
			p.dot(at,8.*weight,Color("ff8834"))
			p.dot(at,5.*weight,Color("fff4a8"))
		previous=at
	if t<impact:return
	var phase=clampf((t-impact)/.15,0.,1.)
	for i in 9:
		var direction=Vector2.from_angle(i*2.42)
		var at=target+direction*(13.+i*5.)*sqrt(phase)+Vector2(0,13.*phase*phase)
		p.line(at,at-direction*(10.-6.*phase),Color("ffb641",1.-phase),3.5)
		p.dot(at,2.8*(1.-phase),Color("fff2a8"))

const SHEET="""<svg xmlns="http://www.w3.org/2000/svg" width="340" height="192" viewBox="0 0 340 192" stroke-linecap="round" stroke-linejoin="round">
<defs>
<linearGradient id="brass" x2=".32" y2="1"><stop stop-color="#fff1aa"/><stop offset=".3" stop-color="#f4c367"/><stop offset=".53" stop-color="#b77134"/><stop offset=".76" stop-color="#edae54"/><stop offset="1" stop-color="#74361f"/></linearGradient>
<linearGradient id="iron" x2=".08" y2="1"><stop stop-color="#698d8b"/><stop offset=".38" stop-color="#244750"/><stop offset="1" stop-color="#0d202d"/></linearGradient>
<linearGradient id="cinder" x2=".5" y2=".85"><stop stop-color="#ffe982"/><stop offset=".42" stop-color="#ff8b19"/><stop offset=".77" stop-color="#e13c0d"/><stop offset="1" stop-color="#6b1610"/></linearGradient>
<linearGradient id="stock" x2=".27" y2="1"><stop stop-color="#ffe7ac"/><stop offset=".44" stop-color="#c39164"/><stop offset="1" stop-color="#77513f"/></linearGradient>
<linearGradient id="fog" x2=".4" y2="1"><stop stop-color="#201f2c"/><stop offset=".64" stop-color="#48585a"/><stop offset="1" stop-color="#15242b"/></linearGradient>
</defs>"""

# Solid links alternate with the narrow edge of the next one. The two
# rows of glint and the dark hollow are scaled with the paper, not the HUD.
const RING="""
<rect x="43" y="45" width="254" height="111" rx="56" fill="none" stroke="#160f17" stroke-width="72"/>
<rect x="43" y="38" width="254" height="110" rx="56" fill="none" stroke="#392724" stroke-width="68"/>
<rect x="43" y="35" width="254" height="108" rx="54" fill="none" stroke="url(#brass)" stroke-width="48"/>
<path d="M34 77Q40 31 88 31H237M102 132H202M276 121Q300 99 289 74" stroke="#fff1bb" stroke-width="14" fill="none"/>
<path d="M113 55H239Q280 54 270 88M78 164L188 164" fill="none" stroke="#754225" stroke-width="13"/>"""

const EDGE="""
<path d="M45 45Q121 1 276 42L325 82L297 138Q220 176 78 152L20 111Z" stroke="#1e181a" stroke-width="25" fill="url(#iron)"/>
<path d="M34 72Q146 30 278 72L307 95L263 133Q113 106 32 110Z" fill="#7e8580"/>
<path d="M49 58Q134 19 272 57" fill="none" stroke="#fff0ae" stroke-width="20"/>
<path d="M103 94L205 102" stroke="#596060" stroke-width="17"/>"""

# Folded cheeks, two peened rivets and a raised eye grip the very edge.
const CLIP="""
<path d="M1 10H187L282 44L326 84L299 144L170 188L0 183Z" fill="#100f1a"/>
<path d="M0 9H185L307 52L285 125L152 169H0Z" fill="#43281c" stroke="#140e13" stroke-width="11"/>
<path d="M0 8H158L286 43L264 118L143 150H0Z" fill="url(#brass)" stroke="#6d3b25" stroke-width="9"/>
<path d="M0 17H154L271 47M5 143H149L245 118" stroke="#ffdf8c" stroke-width="8" fill="none"/>
<path d="M0 26L124 30L154 56L136 129H0Z" fill="url(#iron)"/>
<path d="M0 30H38L61 49V107L37 127H0Z" fill="#271e22"/>
<path d="M0 36L20 43V110L1 126Z" fill="#7b5430"/>
<ellipse cx="102" cy="78" rx="30" ry="27" fill="url(#brass)" stroke="#372826" stroke-width="9"/>
<path d="M91 69L106 63M177 89Q195 26 256 56L319 84" fill="none" stroke="#ffe6a1" stroke-width="12"/>
<path d="M177 102Q188 43 244 62L313 91L286 130L205 132Z" fill="url(#iron)" stroke="#180f15" stroke-width="13"/>
<path d="M186 92Q199 48 247 68L301 88" stroke="#d5d3a4" stroke-width="11" fill="none"/>"""

const ARCH="""
<path d="M56 176V92Q55 18 166 23Q282 20 280 93V150" fill="none" stroke="#17131b" stroke-width="61"/>
<path d="M56 172V93Q55 14 166 20Q282 18 280 92V145" fill="none" stroke="url(#brass)" stroke-width="43"/>
<path d="M45 115V82Q59 15 159 14M272 71L272 113" stroke="#fff3b4" stroke-width="9" fill="none"/>
<path d="M75 115V81Q96 41 157 42M266 119H297" stroke="#8a572f" stroke-width="9" fill="none"/>"""

const BODY="""
<path d="M12 31L55 9L268 6L324 36L315 148L275 171L172 191L60 171L18 143Z" fill="#18101b" stroke="#100e18" stroke-width="13"/>
<path d="M10 33L48 7H269L317 34L308 142L268 164L167 182L54 164L16 139Z" fill="url(#brass)" stroke="#58331d" stroke-width="11"/>
<path d="M16 41L51 16H268L310 39M52 157L171 173L271 157" stroke="#ffeba4" stroke-width="8" fill="none"/>
<path d="M39 47L72 27H248L287 48V132L256 144L168 160L68 144L39 129Z" fill="url(#iron)" stroke="#6f3b1a" stroke-width="8"/>
<path d="M46 65L49 50L74 35H225M46 115L63 132L148 149" fill="none" stroke="#9fb797" stroke-width="5"/>
<path d="M129 59Q97 62 106 81Q93 98 70 89M128 116Q110 109 96 119L72 113M201 59Q233 62 225 80Q237 101 258 89M207 117Q224 110 237 119L257 111" stroke="#d0ab64" stroke-width="6" fill="none"/>
<circle cx="77" cy="61" r="10" fill="url(#brass)"/><circle cx="254" cy="61" r="10" fill="url(#brass)"/>
<path d="M164 41L208 53L215 112L178 138L150 138L116 114L123 56Z" fill="#95602f" stroke="#35221d" stroke-width="6"/>
<path d="M166 38Q218 48 208 97L181 128L145 128L123 94Q115 53 166 38" fill="url(#brass)" stroke="#eeb76b" stroke-width="6"/>
<path d="M155 87A19 17 0 1 1 177 87L188 112L144 112Z" fill="#181222" stroke="#fff1bd" stroke-width="4"/>"""

const CHAR="""
<defs>
<radialGradient id="smoke" cx=".19" cy=".91" r=".48">
<stop stop-color="#2f1112" stop-opacity=".88"/><stop offset=".46" stop-color="#8d3418" stop-opacity=".57"/><stop offset="1" stop-color="#562114" stop-opacity="0"/>
</radialGradient>
<linearGradient id="coal" x2=".65" y2="1"><stop stop-color="#170f1a"/><stop offset=".4" stop-color="#3e241c"/><stop offset=".81" stop-color="#140e17"/><stop offset="1" stop-color="#392320"/></linearGradient>
</defs>
<rect width="340" height="192" fill="url(#smoke)"/>
<path d="M0 79Q11 94 12 107C20 110 32 105 29 126L43 123Q43 130 57 130L68 143C84 141 97 149 101 145C121 132 122 159 136 154Q149 148 154 163L171 165Q173 173 181 174L192 173Q205 190 219 181L245 192H0Z" fill="#5f2718" opacity=".76"/>
<path d="M0 89Q7 96 9 108L18 114Q31 115 26 127L37 131Q51 124 60 141Q69 153 84 145L99 150Q107 146 112 152L120 163L134 158C141 156 146 164 150 169Q171 163 181 179Q195 176 203 188L219 186L230 192H0Z" fill="#bd3912"/>
<path d="M0 97Q6 117 17 120L26 135L38 132Q55 133 54 147L67 152Q80 148 87 150L103 154Q118 178 131 164Q149 163 148 173Q168 168 176 182L188 181Q207 193 219 192H0Z" fill="url(#coal)"/>
<path d="M0 120L8 126L9 142L22 153L30 151L42 166Q47 174 63 168L72 176L94 184L110 180L127 192H0Z" fill="#16101a"/>
<path d="M1 147L15 154L17 168L43 181L47 191H0ZM53 162L63 155L88 162L72 167ZM150 179L164 178L176 190L158 182Z" fill="#644033" opacity=".72"/>
<path d="M18 153L32 166L33 181M42 141L40 151L48 159L45 172M97 153L92 172L112 180L117 171M133 168L124 185L141 191" fill="none" stroke="#1d1313" stroke-width="3"/>
<path d="M8 151L16 161L17 178L39 192M27 142L37 147L44 161M61 151L71 166L79 163L94 175M111 171L110 180L100 190M136 172L153 180L159 192" fill="none" stroke="#b73a14" stroke-width="2"/>"""
const LIGHT="""
<defs>
<radialGradient id="heat" cx=".24" cy=".81" r=".42"><stop stop-color="#ff9e32" stop-opacity=".24"/><stop offset="1" stop-color="#ffaa37" stop-opacity="0"/></radialGradient>
</defs>
<rect width="340" height="192" fill="url(#heat)"/>
<path d="M0 96Q7 111 16 116L27 133Q43 124 51 139Q60 154 74 149L87 147L105 154C110 168 118 167 129 162Q143 157 149 171Q166 166 178 180L188 178L201 188L216 189" fill="none" stroke="#ff7420" stroke-width="6"/>
<path d="M1 99Q5 114 18 119L26 131Q44 127 51 138Q62 155 86 147M91 148L104 153Q111 169 122 165L133 161Q144 159 149 170L160 169M166 171L179 180L189 178L200 187" fill="none" stroke="#ffe37b" stroke-width="3"/>
<path d="M6 138L16 145L25 161L28 176M40 148L44 157L62 170M88 158L93 171L106 176M124 169L120 182L143 191M167 179L172 185" fill="none" stroke="#ff8221" stroke-width="2"/>
<path d="M26 134Q44 128 52 140M73 151L84 147M99 151Q108 151 111 162M127 164L134 162M153 172L161 171M13 150L20 152M35 169L43 179" fill="none" stroke="#fff8ca" stroke-width="2.4"/>"""

# An outer transparent tongue, a curled orange lobe and a very short hot
# core. The moving strips above displace them by height, not as a rigid icon.
const FLAME="""
<defs>
<linearGradient id="fire" x1=".5" y1="0" x2=".5" y2="1">
<stop stop-color="#a52108" stop-opacity="0"/><stop offset=".25" stop-color="#e83b05" stop-opacity=".65"/><stop offset=".63" stop-color="#ff7c04" stop-opacity=".94"/><stop offset="1" stop-color="#ffbd42" stop-opacity=".13"/>
</linearGradient>
<linearGradient id="core" x1=".5" y1="0" x2=".5" y2="1"><stop stop-color="#ff9c1a" stop-opacity=".08"/><stop offset=".6" stop-color="#ffdf47"/><stop offset=".9" stop-color="#ffed9d"/><stop offset="1" stop-color="#fffdf3" stop-opacity=".09"/></linearGradient>
</defs>
<path d="M20 188C-1 126 134 145 40 79C124 106 127 47 219 1C144 78 312 52 269 119C291 119 321 88 312 67Q339 175 249 188Z" fill="url(#fire)" opacity=".61"/>
<path d="M52 192C96 130 140 116 101 88Q83 67 199 6C101 82 292 76 240 126C221 156 310 134 318 103Q314 161 230 192Z" fill="url(#fire)"/>
<path d="M75 180Q35 152 109 125Q145 107 121 86Q209 107 171 135Q240 110 194 74Q271 97 252 132L283 117Q271 176 204 184Z" fill="url(#core)"/>
<path d="M106 180Q151 149 126 127Q166 131 168 155Q226 137 194 115Q263 148 193 181Z" fill="#fff5ad" opacity=".88"/>"""

# Salt-stained paper with an open seam and a broken seal. This is a temporary
# object, so there is no atlas lookup or art index borrowed from a real card.
const LETTER="""
<rect width="340" height="192" fill="url(#fog)"/>
<path d="M0 148Q68 135 148 138T340 146M0 162Q90 145 209 158T340 151M41 179L228 164" fill="none" stroke="#adc0ac" stroke-width="2" opacity=".4"/>
<g transform="rotate(-10 158 101)">
<path d="M42 67L260 42L284 137L210 151L125 166L49 160Z" fill="#171320" opacity=".65"/>
<path d="M46 47L103 43L112 48L172 44L178 53L188 44L270 48L267 72L275 77L271 105L261 110L266 118L262 159L219 155L213 151L206 157L108 160L102 152L91 158L47 156L42 126L49 120L42 109Z" fill="url(#stock)" stroke="#34242b" stroke-width="5"/>
<path d="M50 150L149 89L264 151M45 53L149 125L264 52" fill="none" stroke="#5a3a33" stroke-width="4"/>
<path d="M48 51L102 47L117 52L172 47L179 55L187 48L267 51L196 99L184 96L182 104L152 123Z" fill="url(#stock)" stroke="#765342" stroke-width="3"/>
<path d="M56 54L150 118L172 105M59 141L116 108M203 115L251 146" fill="none" stroke="#f4d79a" stroke-width="3"/>
<path d="M121 113Q121 84 157 88L147 106L156 112L140 138Q115 133 121 113M180 111Q181 142 148 141L164 111L156 104L166 90Q183 94 180 111" stroke="#562124" fill="#a23a29" stroke-width="4"/>
<path d="M128 117Q125 97 146 96M173 112Q175 127 160 132" fill="none" stroke="#f39251" stroke-width="4"/>
<path d="M163 49L150 66L170 71L151 91L143 106L150 111L134 136L103 156L122 151L157 136L173 112L166 105L177 87L196 72L182 63L190 46Z" fill="#25242b"/>
<path d="M158 56L151 65L169 71L151 91L146 101M169 105L178 113L161 134L141 147" fill="none" stroke="#ffedbb" stroke-width="3"/>
<path d="M77 64L105 69L115 89L85 80ZM194 130L227 136L223 144L208 143Z" fill="#72493e" opacity=".32"/>
<path d="M73 87L65 102L76 98M234 59L215 68M87 125L68 135" fill="none" stroke="#8e6349" stroke-width="2"/>
</g>"""
