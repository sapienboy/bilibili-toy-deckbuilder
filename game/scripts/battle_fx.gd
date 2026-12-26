extends RefCounted
## Telegraphs, handheld weapons, projectiles, and the actual contacts resolved
## by Fight. Every frame is a function of a compact event, not the frame rate.
## The grip, cast and impact points are evaluated on the same rigid body
## transforms that the actor brush renders. Timing comes from the sound score.
const Score=preload("res://scripts/score.gd")
const Rig=preload("res://scripts/combat_pose.gd")
const BLADE=Color("#fff3ca")
const BRASS=Color("#ffce62")
const BROWN=Color("#6a3924")
const BLUE_IRON=Color("#276575")
const WATER=Color("#7cfff2")
const VIOLET=Color("#e4b0ff")
const FLAME=Color("#ff5836")
const DARK=Color("#211938")
const MILK=Color("#fffbef")
const FROST=Color("#9be7ff")
const INK=Color("#40306f")
const HERO_TONES=[Color("#ff6c38"),Color("#41e4e5"),Color("#bc70ff"),Color("#ffb329")]
const SUITS=[Color("#ff7941"),Color("#65f4dc"),Color("#cb8aff")]
const KINDS={"slash":FLAME,"volley":BRASS,"pierce":Color("#8fefa7"),"pulse":Color("#ff88e7"),
	"smash":Color("#ff9969"),"bind":Color("#ff4b68"),"charge":BRASS,"parry":FLAME,
	"bell":BRASS,"wind":Color("#ffd479"),"mask":Color("#ff80ab"),"dial":Color("#ffbc50"),
	"swallow":Color("#b1a0ff"),"dragon":Color("#ff6a27")}
const HIT=Score.FIRST
const COMBO=Score.COMBO
const TECH=Score.ART_HIT
const MAIL=Score.RECEIPT
const ENEMY=Score.FOE_HIT
const FOLLOW=Score.FOLLOW
const COUNTER=Score.REFLECT
const IMPACT=.34
const Cases=preload("res://scripts/guild_skin.gd")
const Hardware=preload("res://scripts/impact_art.gd")
const Breath=preload("res://scripts/dragon_breath.gd")
var _halo:GradientTexture2D
var _props={}
var _grip={}
var _source={}

func prepare(e:Dictionary,old:Dictionary,new:Dictionary)->void:
	var finishing=e.action=="end"
	var report=new.get("last_attack",{}) if finishing else {}
	e.hero=int(old.get("hero",0))
	e.kind=str(report.get("kind",old.get("attack_kind","slash")))
	e.pattern=str(old.get("pattern",""))
	e.enemy=int(old.enemy)
	e.base=int(old.get("base_enemy",old.enemy))
	e.unleashed=int(old.get("phase",1))>1
	e.pierced=int(report.get("pierced",0))
	e.guard=int(old.block)+int(old.get("cut",0))
	e.cut=int(old.get("cut",0))
	e.counter_time=COUNTER
	e.art=e.action=="art"
	e.stance_out=int(new.get("stance",-1))
	e.luck=int(new.get("luck",0))
	e.won=bool(new.get("win_bet",false))
	e.deposit=int(new.get("cargo",0))-int(old.get("cargo",0))
	e.seed_change=int(new.get("dream",0))-int(old.get("dream",0))
	e.chain=e.action in ["play","reply","redirect"] and (int(new.get("combo_count",0))>int(old.get("combo_count",0)) or not str(e.combo).is_empty())
	e.attack=e.foe<0 or e.shell<0
	e.strikes=clampi(int(new.get("impacts",0))-int(old.get("impacts",0)),1,4)
	e.reply=int(report.get("reflected",0))
	e.ink=int(report.get("ink",0))
	e.loss=int(report.get("loss",maxi(0,-e.hp)))
	e.interrupted=report.get("interrupted",false)
	e.ink_kill=report.get("ink_kill",false)
	e.hits=clampi(int(report.get("hits",old.get("hits",1))),0,4)
	e.power=int(report.get("per_hit",old.get("per_hit",0)))
	e.hit_time=HIT
	if e.chain:e.hit_time=COMBO
	elif e.action=="redirect":e.hit_time=COMBO
	elif e.art:e.hit_time=TECH
	elif finishing:e.hit_time=ENEMY
	elif e.action=="mail":e.hit_time=MAIL
	e.foe_time=e.hit_time
	if finishing:
		e.hits=e.hits if e.power>0 and not e.interrupted else 0
		if e.reply>0:e.foe_time=COUNTER
		elif e.ink>0:e.foe_time=.07
		elif e.foe<0:e.foe_time=COUNTER
		if e.ink_kill and report.get("actions",[]).is_empty():e.hit_time=e.foe_time
	_target_cues(e,old,new,report)
	e.hero_impact=e.hit_time
	e.received=[]
	if finishing:
		# Accumulate only *reported* losses. Re-running damage arithmetic here
		# would misreport after-hit shields, healing and debt from relics.
		var total=0
		var touched=false
		for voice in e.voices if not e.voices.is_empty() else [e]:
			var offset=voice.time-e.time
			var when=offset+Rig.first_wound(voice)
			if voice.hits>0 and not touched:
				e.hero_impact=when
				touched=true
			if voice.loss>0:
				if not total:e.hero_impact=when
				total+=voice.loss
				e.received.append({"at":when,"loss":voice.loss})
		if total!=-e.hp:e.received.clear()
	elif e.action=="mail" and e.attack:
		e.foe_time=MAIL+.043
		for change in e.changes:change.beat=e.foe_time
	e.guard_cracked=false
	if e.action!="end" and e.shell<0:
		var guard_left=new.foe_block
		if e.target_idx<new.get("targets",[]).size():guard_left=new.targets[e.target_idx].block
		e.guard_cracked=guard_left==0
		if e.guard_cracked and e.foe<0:
			e.foe_time+=.036
			for change in e.changes:
				if change.i==e.target_idx:change.beat=e.foe_time

func _target_cues(e:Dictionary,old:Dictionary,new:Dictionary,report:Dictionary):
	# Slots never move, even when a kill changes the automatic selection.
	e.target_idx=int(old.get("target",0))
	e.ink_target=int(report.get("ink_target",e.target_idx))
	e.changes=[]
	var before=old.get("targets",[])
	var after=new.get("targets",[])
	for i in mini(before.size(),after.size()):
		var loss=int(after[i].hp)-int(before[i].hp)
		var guard=int(after[i].block)-int(before[i].block)
		if e.target_idx==i:
			e.foe=loss
			e.shell=guard
		if loss==0 and guard==0:continue
		var down=before[i].alive and not after[i].alive
		var impact=e.hit_time
		if e.action=="end":
			impact=.07 if i==e.ink_target and e.ink>0 else COUNTER
			if loss>0:
				for j in report.get("actions",[]).size():
					if report.actions[j].get("recipient",-1)==i:
						impact=ENEMY+j*Score.FORMATION
						break
		e.changes.append({"i":i,"hp":loss,"shield":guard,"down":down,
			"part":before[i].kind=="part","beat":impact})
	if not before.is_empty():
		e.attack=e.foe<0 or e.shell<0
		for change in e.changes:
			if change.hp<0:e.attack=true
	var voices=[]
	if e.action=="end" and before.size()>1:
		var guard=e.guard
		var cut=e.cut
		for order in report.get("actions",[]):
			var voice=e.duplicate(false)
			voice.target_idx=int(order.index)
			var offset=voices.size()*Score.FORMATION
			voice.time=e.time+offset
			voice.enemy=int(order.id)
			voice.formation=before[1].kind!="part"
			voice.kind=order.kind
			voice.interrupted=order.interrupted
			voice.power=int(order.per_hit)
			voice.hits=clampi(int(order.hits),0,4) if order.per_hit>0 and not order.interrupted else 0
			voice.loss=int(order.loss)
			voice.pierced=int(order.get("pierced",0))
			voice.guard=guard
			voice.cut=cut
			voice.counter_time=COUNTER-offset
			guard=maxi(0,guard-voice.hits*voice.power)
			cut=maxi(0,cut-voice.hits*voice.power)
			voice.reply=int(order.reflected)
			voice.foe=-voice.reply
			voice.ink=0
			voice.ink_kill=false
			voice.hit_time=ENEMY
			voice.foe_time=voice.counter_time if voice.reply>0 else ENEMY
			voice.healed=int(order.get("healed",0))
			voice.recipient=int(order.get("recipient",-1))
			if order.index!=0:
				voice.pattern=""
				voice.seed_change=0
				voice.unleashed=false
			voices.append(voice)
	e.voices=voices

func cue_for(e:Dictionary,index:int)->Dictionary:
	if e.action=="end":
		for voice in e.voices:
			if voice.target_idx==index:return voice
		return {}
	if e.target_idx==index:return e
	for change in e.changes:
		if change.i==index and (change.hp<0 or change.shield<0):return e
	return {}

func falling(e:Dictionary,age:float,index:int)->bool:
	for change in e.changes:
		if change.i==index and change.down and age<change.beat+.095:return true
	return false

func _shatter(p,point:Vector2,t:float,seed_value:int):
	var u=t/.4
	if u<0 or u>1:return
	var k=(1.0-u)*(1.0-u)
	_flash(p,point,u,BRASS,1.0)
	for i in 12:
		var axis=Vector2.from_angle(i*2.3999+seed_value)
		var direction=axis.rotated(3.3*u)
		var start=point+axis*(9+_fall(u)*(34+11*(i%5)))+Vector2(0,59*u*u)
		var length=(6.0+1.8*(i%4))*k
		_triangle(p,start+direction*length,start+direction.orthogonal()*.52*length,start-direction*length,_a(BRASS if i%3 else MILK,k))
	_ring(p,point,14+_fall(u)*59,BRASS,k,3)

func paint_targeted(p,e:Dictionary,t:float,player:Vector2,foe:Vector2,aim,poses:Dictionary={}):
	if t<0 or t>1.15:return
	_grip=poses.get("player",{})
	_source=poses.get("target",{})
	foe=_source.get("body",foe)
	player=_grip.get("heart",player)
	if not e.voices.is_empty():
		if e.ink>0:
			var target=aim.destination(e.ink_target,foe)
			_ink(p,target,(t-.048)/.42,VIOLET,157)
			_lotus(p,target,89*_pulse((t-.013)/.441),t*3.8,_u(1.0-t/.46))
		for voice in e.voices:
			var offset=t+e.time-voice.time
			var source=aim.destination(voice.target_idx,foe)
			if aim.group:
				var member=aim.slots[voice.target_idx]
				_source=member.get("pose",{}).get("target",{})
			paint(p,voice,offset,player,source)
			if voice.healed>0 and voice.recipient>=0:
				var to=aim.destination(voice.recipient,foe)
				var tip=_source.get("fire",source)
				_trail(p,tip,to,(offset-.09)/(ENEMY-.09),58,WATER,7,.92)
				_particles(p,to,(offset-ENEMY)/.36,WATER,10,.68,true)
	else:
		paint(p,e,t,player,aim.destination(e.target_idx,foe))
	for change in e.changes:
		var at=aim.destination(change.i,foe)
		if e.action!="end" and change.i!=e.target_idx and change.hp<0:
			_contact(p,at,(t-change.beat)/IMPACT,HERO_TONES[e.hero])
		if change.part and change.down:
			var at_time=change.beat if e.action=="end" else e.hit_time
			_shatter(p,at,t-at_time-.045,change.i)
	_source={}
	_grip={}

func _u(value:float)->float:
	return clampf(value,0,1)

func _fall(t:float)->float:
	return 1.0-pow(1.0-_u(t),3)

func _rise(t:float)->float:
	return _u(t)*_u(t)*(3.0-2.0*_u(t))

func _pulse(t:float)->float:
	return sin(_u(t)*PI)

func _parabola(a:Vector2,b:Vector2,u:float,height:float)->Vector2:
	return a.lerp(b,u)+Vector2(0,-4*height*u*(1-u))

func pose(e:Dictionary,t:float,tall:bool)->Array:
	# Also used by offscreen timing probes. UI poses are evaluated by the same
	# model, with residuals from the previous strike when rapid play overlaps.
	return [Rig.player_travel(e.hero,Rig.courier_beat(e,t),tall),
		Rig.enemy_travel(e.enemy,Rig.visitor_beat(e,t),tall)]

func _a(c:Color,k:float)->Color:
	return Color(c,_u(k)*c.a)

func _light(p,at:Vector2,r:float,c:Color,amount:float)->void:
	if r<.7 or amount<=.002:return
	if _halo==null:
		var ramp=Gradient.new()
		ramp.offsets=PackedFloat32Array([0,.17,.46,.77,1])
		ramp.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.89),Color(1,1,1,.42),Color(1,1,1,.097),Color(1,1,1,0)])
		_halo=GradientTexture2D.new()
		_halo.width=128
		_halo.height=128
		_halo.fill=GradientTexture2D.FILL_RADIAL
		_halo.fill_from=Vector2(.5,.5)
		_halo.fill_to=Vector2(.5,0)
		_halo.gradient=ramp
	p.draw_texture_rect(_halo,Rect2(at-Vector2.ONE*r,Vector2.ONE*r*2),false,_a(c,amount))

func _spark(p,at:Vector2,r:float,c:Color,angle:float=0.0)->void:
	if r<.9:return
	var axis=Vector2.from_angle(angle)
	var n=axis.orthogonal()
	p.line(at-axis*r,at+axis*r,c,maxf(1,r*.16))
	p.line(at-n*r*.72,at+n*r*.72,c,maxf(1,r*.16))
	p.dot(at,r*.21,c)

func _ray(p,a:Vector2,b:Vector2,c:Color,width:float,k:float)->void:
	if k<=0 or width<=.05 or a.distance_squared_to(b)<.45:return
	p.line(a,b,_a(c,k*.16),width*2.1)
	p.line(a,b,_a(c,k*.81),width)
	p.line(a,b,_a(MILK,k),maxf(width*.24,1.2))

func _triangle(p,a:Vector2,b:Vector2,c:Vector2,col:Color)->void:
	if absf((b-a).cross(c-a))>.42:p.poly(PackedVector2Array([a,b,c]),col)

func _ring(p,at:Vector2,r:float,col:Color,alpha:float,width:float=3.0)->void:
	if r<1 or alpha<.005:return
	p.draw_arc(at,r,0,TAU,42,_a(col,alpha),maxf(.9,width),true)

func _trail(p,a:Vector2,b:Vector2,u:float,arc:float,c:Color,thickness:float,opacity:float,length:float=.43)->void:
	if u<=0 or u>1.0+length:return
	var tip=_parabola(a,b,minf(u,1),arc)
	for i in 8:
		var k=1.0-i/8.0
		var v=_u(u-(i+1)*.125*length)
		var next=_parabola(a,b,v,arc)
		_ray(p,tip,next,c,thickness*k,opacity*k)
		tip=next

func _petal(p,at:Vector2,axis:Vector2,length:float,radius:float,base:Color,face:Color,k:float)->void:
	if radius<.4 or length<1.2 or k<.01:return
	var cross=axis.orthogonal()*radius
	var mid=at+axis*length*.55
	var tip=at+axis*length
	_triangle(p,at,mid+cross,tip,_a(base,k))
	_triangle(p,at,mid-cross,tip,_a(face,k))
	p.line(at,tip,_a(MILK,k*.77),1.1)

func _particles(p,at:Vector2,t:float,c:Color,amount:int,scale:float=1.0,water:bool=false)->void:
	if t<0 or t>1:return
	var fade=(1.0-t)*(1.0-t*.3)
	var u=_fall(t)
	for j in amount:
		var angle=j*2.39996+.7
		var dir=Vector2.from_angle(angle)
		if water:dir.y=-absf(dir.y)-.04
		var reach=scale*(43.0+fposmod(float(j)*79.31,117.0))
		var point=at+dir*reach*u+Vector2(0,118*t*t-64*t)
		var col=MILK if j%3==0 else c
		if j%4==1:_spark(p,point,(5+j%8)*fade,_a(col,fade),angle+t)
		elif j%4==2:p.dot(point,(3.3+j%5)*fade,_a(col,fade))
		else:p.line(point-dir*(.4+22*fade),point,_a(col,fade),maxf(1,fade*(2+j%6)))

func _flash(p,at:Vector2,t:float,c:Color,power:float=1.0)->void:
	if t<0 or t>1:return
	var k=1.0-t
	_light(p,at,139*power,c,k*k*.85)
	_ring(p,at,22+91*_fall(t)*power,c,k*k*.87,k*8)
	_spark(p,at,87*k*k*power,_a(MILK,k),-.19)

func _contact(p,at:Vector2,t:float,c:Color,large:bool=false)->void:
	if t<0 or t>1:return
	_flash(p,at,t,c,1.26 if large else 1.0)
	_particles(p,at,t,c,22 if large else 13,1.18 if large else .88)

func _edge(p,at:Vector2,t:float,c:Color,angle:float,size:float)->void:
	if t<0 or t>1:return
	var k=1-t
	var along=Vector2.from_angle(angle)
	var normal=along.orthogonal()
	var a=at-along*size*(.32+.68*_fall(t))
	var b=at+along*size*(1.2-.27*t)
	var tip=at+normal*29*k
	_triangle(p,a,b,tip,_a(c,k*.90))
	_triangle(p,a,b,at-normal*12*k,_a(c,k*.72))
	_ray(p,a,b,c,7*k,k)

func _sweep(p,at:Vector2,r:float,u:float,phase:float,arc:float,c:Color,power:float,alpha:float)->void:
	if u<0 or u>1.35 or r<2:return
	var q=clampf(u,0,1)
	for j in 13:
		var v=q-(j+1)/13.0*.60
		if v<0:break
		var a=at+Vector2.from_angle(phase+v*arc)*r
		var b=at+Vector2.from_angle(phase+(v+.60/13.0)*arc)*r
		var curve=sin((j+1)/14.0*PI)
		_ray(p,a,b,c,power*(.15+.85*curve),alpha*(1-j/14.0))

func _feather(p,at:Vector2,angle:float,r:float,c:Color,k:float)->void:
	if k<.02 or r<1:return
	var axis=Vector2.from_angle(angle)
	_light(p,at,r*.59,c,k*.36)
	_prop(p,"feather",at,angle,r*1.16,k)
	p.line(at-axis*r*.47,at+axis*r*.39,_a(MILK,k*.67),1.4)

func _sword(p,pivot:Vector2,angle:float,length:float,c:Color,k:float)->void:
	if k<.01:return
	var axis=Vector2.from_angle(angle)
	var cross=axis.orthogonal()
	var tip=pivot+axis*length
	var guard=pivot-axis*5
	var butt=pivot-axis*length*.39
	var spine=pivot+axis*length*.70
	_light(p,spine,length*.69,c,k*.67)
	_triangle(p,pivot,tip,pivot+cross*11,_a(BLADE,k))
	_triangle(p,pivot,tip,pivot-cross*11,_a(c,k))
	_triangle(p,pivot+cross*11,tip,spine+cross*7,_a(BRASS,k))
	p.line(pivot+cross*8,tip,_a(MILK,k),3)
	p.line(butt,pivot,_a(DARK,k),14)
	p.line(butt,pivot,_a(BROWN,k),10)
	for j in 5:
		var mid=butt.lerp(pivot,.12+j*.18)
		p.line(mid-cross*6-axis*2,mid+cross*6+axis*2,_a(BRASS,k),2.8)
	p.line(guard-cross*22,guard+cross*22,_a(BROWN,k),11)
	p.line(guard-cross*22,guard+cross*22,_a(BRASS,k),6)
	p.dot(guard,9,_a(BRASS,k))
	p.dot(guard,5,_a(FLAME,k))
	_spark(p,tip,17,_a(MILK,k),angle+.33)
	_feather(p,butt-axis*16,angle+.31,37,FLAME,k)

func _runner(p,e:Dictionary,t:float,a:Vector2,b:Vector2)->void:
	var beat=float(e.hit_time)
	var c=SUITS[e.stance_out] if e.art and e.stance_out in range(3) else HERO_TONES[0]
	var power=e.chain or e.art
	var u=(t-Rig.LOAD*beat)/(beat*(1.-Rig.LOAD))
	var fade=_u(1.0-(t-beat)/.30)
	var strength=_u(t/.046)*fade
	var swing=_rise(u*.81)
	var wrist=_grip.get("grip",a+Vector2(23,-7))
	var origin=_grip.get("tip",a+Vector2(96,-22))
	var angle=(origin-wrist).angle()
	# The sword itself is a rigid layer pivoted on its original grip. Only
	# paint the forward glint and its trail, never a second floating sword.
	var length=wrist.distance_to(origin)
	_ray(p,wrist.lerp(origin,.16),origin,c,5.7,strength)
	_spark(p,origin,19,_a(MILK,strength),angle)
	_sweep(p,wrist,length,u,-1.46*_u(u)+angle,1.46,c,11,strength*swing)
	if e.art:
		var branch=e.get("branch",0)
		var life=_u(t/beat)
		var tip=origin.lerp(wrist,1.-life if branch!=1 else life)
		if branch==1:
			for j in range(4):
				var v=_u(life-j*.14)
				var at=origin.lerp(wrist,v)
				_ring(p,at,9+12*v,WATER,strength,1.7)
		elif branch==2:
			var prev=tip
			for j in range(5):
				var at=tip+Vector2.from_angle(-1.4+j*2.513)*34.*life
				_ray(p,at,prev,VIOLET,2.,strength)
				_spark(p,at,9,_a(MILK,strength),angle)
				prev=at
		else:
			for j in [-1,1]:
				var axis=Vector2.from_angle(angle+j*.33*life)
				_feather(p,tip+axis*(16+19*life),angle+j*.33*life,52,c,strength)
		_light(p,tip,65,c,.81*strength)
		return
	if not e.attack or power:
		for j in (7 if power else 4):
			var arc=j*TAU/7.0+t*5.4
			var center=a+Vector2.from_angle(arc)*(69+56*fade)
			_feather(p,center,arc+1.7,48 if power else 38,c,strength)
	if not e.attack:return
	for j in (3 if e.chain else 1):
		var delay=j*.111
		var f=u-delay
		var v=_u(f)
		var height=[41,-54,85][j] if p.portrait else [6,-49,27][j]
		var target=b+Vector2(0,j*8)
		_trail(p,origin,target,f,height,c,16.0-j*2,strength,.73)
		if f>0 and f<1.055:
			var now=_parabola(origin,target,v,height)
			var heading=(target-origin+Vector2(0,-height*4*(1-2*v))).angle()
			_feather(p,now,heading,95-j*12,c,strength)
			_spark(p,now,18,_a(MILK,strength))
	var impact=(t-beat)/IMPACT
	_edge(p,b,impact,c,-.75,164)
	if e.chain:_edge(p,b,(t-beat-.055)/IMPACT,BRASS,.73,150)
	if impact>=0 and impact<1.15:
		for j in 5:
			var angle2=j*2.48+.2
			var spot=b+Vector2.from_angle(angle2)*(22+106*_fall(impact))+Vector2(0,27*impact)
			_feather(p,spot,angle2+impact*1.7,55-j*5,c,1-impact*.87)

func _chain(p,base:Vector2,head:Vector2,slack:float,k:float)->void:
	var distance=base.distance_to(head)
	if distance<9 or k<.01:return
	var count=clampi(roundi(distance/19),2,37)
	var start=base
	for j in count:
		var end=_parabola(base,head,(j+1.0)/count,-slack)
		var axis=(end-start).normalized()
		var cross=axis.orthogonal()
		var middle=(start+end)*.5
		var band=PackedVector2Array()
		var sheen=PackedVector2Array()
		var length=end.distance_to(start)*.5+4.4
		for n in 13:
			var angle=TAU*n/12.0
			var rim=cross*(7.5 if j%2==0 else 2.7)*sin(angle)
			var pos=middle+axis*length*cos(angle)+rim
			band.append(pos)
			if n<7:sheen.append(pos+cross)
		p.draw_polyline(band,_a(DARK,k),9.6,true)
		p.draw_polyline(band,_a(BRASS,k),5.3,true)
		p.draw_polyline(sheen,_a(BLADE,k),2.6,true)
		start=end

# These are separately moving weapon components. The source art is sampled
# once at double scale. Its screen position, depth and rotation stay dynamic.
func _prop(p,key:String,at:Vector2,angle:float,size:float,k:float,projection:float=1.0)->void:
	if size<1.2 or k<.015:return
	if not _props.has(key):
		var body=""
		match key:
			"anchor":
				body=Cases._anchor()+"""
				<path d="M64 65H80L78 108 72 124 66 110Z" fill="#216165" stroke="#623728" stroke-width="1.5"/>
				<path d="M68 70L70 109 72 114 75 70 72 76Z" fill="#89d8c0"/>
				<path d="M29 87Q44 123 64 117M83 120Q104 115 116 94" stroke="#fef7d5" fill="none" stroke-width="3"/>
				<path d="M56 40L84 48M52 46L88 57M53 55L85 64M59 64L79 69" fill="none" stroke="#5a3027" stroke-width="6"/>
				<path d="M56 39L84 47M52 45L88 56M53 54L85 63M59 63L79 68" fill="none" stroke="#f7d699" stroke-width="3.5"/>
				<circle cx="72" cy="120" r="8" fill="#542d26" stroke="#fdd47d" stroke-width="2"/>
				<path d="M72 112L78 119 72 128 66 119Z" fill="#89f5df"/>
				"""
			"lotus":
				body="""
				<defs><linearGradient id="blush" x2=".3" y2="1">
				<stop stop-color="#fff8ff"/><stop offset=".21" stop-color="#f8c7fa"/>
				<stop offset=".51" stop-color="#cc78ed"/><stop offset=".81" stop-color="#7151b0"/><stop offset="1" stop-color="#1b2346"/>
				</linearGradient></defs>
				<path d="M72 138C15 116 21 79 40 53Q61 31 72 5Q84 31 103 54C124 78 129 116 72 138Z" fill="url(#blush)" stroke="#512765" stroke-width="3.6"/>
				<path d="M72 133C69 107 38 71 72 12Q61 61 83 87T72 133Z" fill="#ffe4ff" opacity=".68"/>
				<path d="M72 137Q8 99 61 42M72 137Q129 92 90 50M72 137Q102 87 80 37" stroke="#fbe5ff" stroke-width="2.4" opacity=".69" fill="none"/>
				<path d="M72 131Q63 83 71 52M71 139Q88 87 113 76" fill="none" stroke="#94edf1" stroke-width="2.6"/>
				"""
			"coin":body=Cases._coin()
			"paw":body=Cases._paw()
			"fish":body=preload("res://scripts/couriers.gd")._fish()
			"cannon","hub","ballast","feather","dart","bead","letter","silk":body=Hardware.plate(key)
			"ticket":
				body="""
				<path d="M27 5L119 6 121 138 22 137Z" fill="url(#honey)" stroke="#4b2a1d" stroke-width="5"/>
				<path d="M32 12L112 13 113 130 29 129Z" fill="#9a311e" stroke="#ad5d21" stroke-width="2"/>
				<path d="M39 22H102M39 117H102" stroke="#f7d490" stroke-width="3" stroke-dasharray="6 3"/>
				"""+Cases._place(Cases._paw(),71,71,78,-12)
		var image=Image.new()
		var svg='<svg xmlns="http://www.w3.org/2000/svg" width="144" height="144" stroke-linecap="round" stroke-linejoin="round">'
		if image.load_svg_from_string(svg+Cases.COMMON+body+'</svg>',2.0)!=OK:return
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_props[key]=ImageTexture.create_from_image(image)
	var extent=Vector2(size*projection,size)
	p.draw_set_transform(p.offset+at*p.zoom,angle,Vector2.ONE*p.zoom)
	p.draw_texture_rect(_props[key],Rect2(-extent*.5,extent),false,_a(Color.WHITE,k))
	p.draw_set_transform(p.offset,0,Vector2.ONE*p.zoom)

func _anchor(p,at:Vector2,angle:float,r:float,k:float)->void:
	_light(p,at,r*1.44,WATER,k*.53)
	_prop(p,"anchor",at,angle-PI*.5,r*1.92,k)
	_spark(p,at+Vector2.from_angle(angle)*r*.65,14,_a(BLADE,k))

func _gun(p,at:Vector2,to:Vector2,k:float,energy:float)->Vector2:
	# The barrel slides through the pivot. Its exit is x=128 on the 144 proof.
	# Use the initial tangent of the shot so a close target is still in line.
	var rise=63 if p.portrait else 22
	var span=to-at
	var axis=(span-Vector2(0,rise*4.)).normalized()
	var z=minf(clampf(_grip.get("scale",1.),.65,1.),maxf(.43,span.length()*.006))
	var center=at+axis*(33.-16.*energy)*z
	_prop(p,"cannon",center,axis.angle(),144*z,k)
	_prop(p,"hub",at,-.16-.59*energy,59*z,k)
	return center+axis*56*z

func _helmsman(p,e:Dictionary,t:float,a:Vector2,b:Vector2)->void:
	var beat=float(e.hit_time)
	var release=Rig.LOAD*beat
	var u=(t-release)/(beat-release)
	var tail=_u((t-beat)/.28)
	var k=_u(t/.05)*(1.0-tail)
	var base=_grip.get("tip",a+Vector2(36,19))
	var punch=e.attack and (e.art or -e.foe>=16*e.strikes)
	if e.art and e.get("branch",1)!=1:
		var stow=e.branch==0
		var anchor=_grip.get("guard",base)+Vector2(13,28)
		var target=base if stow else a+Vector2(0,39)
		_prop(p,"hub",base,(1 if stow else -1)*_u(u)*PI,66,k)
		for n in 3:
			var origin=anchor+Vector2(0,46-n*41) if stow else base
			var at=target if stow else target+Vector2(21-n*21,-14*n)
			var pct=_u((t-n*.021)/(beat-n*.021))
			var where=_parabola(origin,at,pct,11+17*n)
			_trail(p,origin,at,pct,11+17*n,BRASS if stow else WATER,6,k,.54)
			_prop(p,"ballast" if stow else "bead",where,TAU*pct,27,k)
		_flash(p,target,(t-beat)/.35,BRASS if stow else WATER,.61)
		return
	if punch:
		var recoil=_pulse((t-release)/.156)
		var muzzle=_gun(p,base,b,k,recoil)
		_light(p,muzzle,91,BRASS,_pulse((t-release+.016)/.20))
		_particles(p,muzzle,(t-release)/.33,BRASS,11,.59)
		var rise=63 if p.portrait else 22
		_trail(p,muzzle,b,u,rise,BRASS,27,k,.63)
		if u>=0 and u<1:
			var shot=_parabola(muzzle,b,u,rise)
			_light(p,shot,68,BRASS,.91)
			_prop(p,"ballast",shot,4.62*u,52,k)
			_spark(p,shot-Vector2(5,6),9,BLADE)
	elif e.attack:
		var peak=_rise(u)*(1.0-_rise(tail))
		var head=_parabola(base,b,peak,64 if p.portrait else -17)
		var angle=lerpf(-.84,.74,peak)+tail*2.4
		_chain(p,base,head-Vector2.from_angle(angle)*54,46*sin(peak*PI),k)
		_anchor(p,head,angle,79,k)
	else:
		var spot=base+Vector2(26,59*_fall(u)-34)
		_chain(p,base,spot-Vector2(0,39),13,k)
		_anchor(p,spot,PI*.5,66,k)
		if e.hp>0:
			p.line(spot-Vector2(25,0),spot+Vector2(25,0),_a(WATER,k),14)
			p.line(spot-Vector2(0,25),spot+Vector2(0,25),_a(WATER,k),14)
	var at=b if e.attack else a
	var time=(t-beat)/.435
	if time<0 or time>=1:return
	var swell=1.0-time
	_particles(p,at+Vector2(0,46),time,WATER,23 if punch else 16,1.17,true)
	for side in [-1,1]:
		var wave=at+Vector2(side*(59+53*_fall(time)),57)
		var angle=PI*.35 if side==1 else PI*.65
		_sweep(p,wave,59+32*time,_fall(time),angle,side*(-3.91),WATER,14,swell)
		_sweep(p,wave,47+32*time,_fall(time),angle,side*(-3.85),MILK,5,swell)
	if punch:
		_ring(p,at,49+92*_fall(time),BRASS,swell,8*swell)
		_particles(p,at,time,BRASS,12)

func _lotus(p,at:Vector2,r:float,turn:float,k:float)->void:
	if k<.035 or r<2:return
	_light(p,at,r*1.62,VIOLET,k*.71)
	for ring in 2:
		for j in 8:
			var angle=turn+j*PI*.25+ring*PI*.125
			var axis=Vector2.from_angle(angle)
			var length=r*(1.02-ring*.36)
			_prop(p,"lotus",at+axis*length*.461,angle+PI*.5,length,k*(.86+ring*.13))
			var f=at+axis*length
			p.dot(f,r*.031,_a(MILK,k))
	_ring(p,at,r*.27,BRASS,k*.73,1.8)
	p.dot(at,r*.20,_a(INK,k))
	p.dot(at,r*.105,_a(WATER,k))
	_spark(p,at,r*.36,_a(MILK,k),turn)

func _ink(p,at:Vector2,u:float,c:Color,r:float)->void:
	if u<0 or u>1:return
	var k=1-u
	for j in 17:
		var axis=Vector2.from_angle(j*2.398-.71)
		var f=at+axis*(r*.74+sin(j*51.3)*r*.34)*_fall(u)
		f.y+=65*u*u
		var size=(6+j%4*3)*k
		p.dot(f,size*1.31,_a(DARK,k))
		p.dot(f,size,_a(c,k))
		p.dot(f-axis*size*.37,size*.38,_a(FROST,k*.72))
		if j%3==0:p.line(f-axis*size*2.71,f,_a(INK,k),maxf(1,size*.69))

func _dreamer(p,e:Dictionary,t:float,a:Vector2,b:Vector2)->void:
	var beat=float(e.hit_time)
	var u=(t-Rig.LOAD*beat)/(beat*(1.-Rig.LOAD))
	var k=1.0-_u((t-beat)/.40)
	var start=_grip.get("tip",a+Vector2(68,-55))
	var amplitude=e.chain or e.art
	var target=b if e.attack else _grip.get("grip",a+Vector2(59,6))
	if e.art and e.get("branch",1)!=1:
		var seal=e.branch==0
		var source=a+Vector2(4,38) if seal else start
		var end=start if seal else _grip.get("guard",target)
		var approach=_rise(t/beat)
		_lotus(p,start,48*(approach if seal else 1.-.72*approach),t*(2 if seal else -4),k)
		for lane in 5:
			var height=(lane-2)*34
			var here=_parabola(source,end,approach,height)
			_trail(p,source,end,approach,height,VIOLET if seal else WATER,4,k*.75)
			_prop(p,"bead",here,approach*PI,24,k)
		_flash(p,end,(t-beat)/.37,VIOLET if seal else WATER,.57)
		return
	_lotus(p,start,57*_rise(t/.115),1.73*t,k)
	if e.art:
		for n in 7:
			var axis=Vector2.from_angle(n*TAU/7.-2.*t)
			_prop(p,"lotus",start+axis*(31+60*_u(u)),axis.angle()+PI*.5,46,k*(1.-_u(u)))
	if e.attack:
		for lane in (3 if amplitude else 2):
			var q=u-lane*.18
			var h=[48,-42,91][lane] if p.portrait else [-49,-92,6][lane]
			var col=VIOLET if lane!=1 else WATER
			_trail(p,start,target,q,h,INK,27-lane*3,.81*k,.57)
			_trail(p,start,target,q,h,col,9-lane,k,.53)
			if q>0.0 and q<1.0:
				var pos=_parabola(start,target,q,h)
				_light(p,pos,58,col,k)
				_prop(p,"bead",pos,lane*.21+u*.84,43,k)
				_spark(p,pos-Vector2(5,7),13,MILK,t*10)
	var impact=(t-beat)/.444
	if impact<0:return
	_ink(p,target,impact,INK,174 if amplitude else 130)
	_lotus(p,target,(124 if amplitude else 90)*_fall(impact*2.6),-.38+impact*1.63,k)
	if e.seed_change>0 or not e.attack:
		for j in 6:
			var v=t*5.6+j*TAU/6
			var bead=target+Vector2.from_angle(v)*Vector2(126,73)*_fall(impact*3.2)
			p.dot(bead,10,_a(INK,k))
			p.dot(bead,6,_a(WATER,k))
			_spark(p,bead,13,_a(MILK,k))

func _coin(p,at:Vector2,r:float,turn:float,k:float)->void:
	if r<1 or k<.01:return
	var axis=Vector2.from_angle(turn*.23)
	var ratio=.13+.87*absf(cos(turn))
	var side=at+axis*(r*.17*sin(turn))
	_light(p,at,r*2.4,BRASS,k*.56)
	_prop(p,"coin",side,turn*.23,r*2,k*.75,ratio)
	_prop(p,"coin",at,turn*.23,r*2,k,ratio)
	if ratio>.45:
		_spark(p,at+axis*r*ratio*.59-axis.orthogonal()*r*.54,r*.46,_a(MILK,k))

func _paw(p,at:Vector2,r:float,k:float)->void:
	if k<=.01 or r<1:return
	_light(p,at,r*1.4,BRASS,k*.64)
	_prop(p,"paw",at,-.23,2*r,k)
	_spark(p,at,r*.4,_a(MILK,k))

func _merchant(p,e:Dictionary,t:float,a:Vector2,b:Vector2)->void:
	var beat=float(e.hit_time)
	var u=(t-Rig.LOAD*beat)/(beat*(1.-Rig.LOAD))
	var k=1-_u((t-beat)/.365)
	var start=_grip.get("tip",a+Vector2(53,-4))
	var cash=e.art and e.get("branch",-1)==2
	var count=5 if e.chain or cash else (3 if e.art else 1)
	if (e.art or not e.attack) and not cash:
		# A glimpse of the top card, with no hidden draw information exposed.
		var up=_pulse(t/.52)
		var flip=_rise((t-.108)/(beat-.108))
		var spin=.13+.87*absf(cos(flip*PI))
		for j in 3:
			var sign_x=j-1
			var spot=start+Vector2(42*sign_x*up,48-139*up+17*absf(sign_x))
			if e.art and j==1:
				spot.y+=(-22 if e.won else 97)*_rise((t-beat)/.24)
				spot.x+=(-24 if e.get("branch",0)==0 else 24)*flip
			_prop(p,"ticket",spot,sign_x*.32*up,87,up*.96,spin if j==1 else 1.0)
			if e.art and j==1 and e.won and t>=beat:
				_ring(p,spot,35+16*_fall((t-beat)/.2),BRASS,up)
		if e.art and not e.won:return
	for j in count:
		var q=u-j*.126
		if q<=0 or q>1.54:continue
		var target=b+Vector2(j*6,sin(j*3.7)*28) if e.attack else start+Vector2(37*j-18*count,51)
		var height=(86 if p.portrait or not e.attack else 31)+34*sin(j*2.75)
		var spot=_parabola(start,target,_u(q),height)
		_trail(p,start,target,q,height,BRASS,6,k,.56)
		_coin(p,spot,32 if j==0 else 21,q*TAU*1.54+j*.56,k*_u((1.54-q)*2))
	var impact=(t-beat)/.345
	if impact>=0 and impact<1:
		var spot=b if e.attack else a+Vector2(47,11)
		if e.attack:
			for j in 3:
				var center=spot+Vector2((j-1)*37,-8*absf(j-1))
				_edge(p,center,impact,BRASS if j==1 else FLAME,-1.02,122 if j==1 else 99)
		if not e.attack or e.chain:_paw(p,spot+Vector2(0,-18),98*_fall(impact*2.75),k)
		if e.art or e.chain:
			for j in 6:
				var tip=spot+Vector2.from_angle(j*TAU/6+.54)*(31+81*_fall(impact))
				tip.y+=79*impact*impact
				_coin(p,tip,16,impact*11+j,k)

func _ward(p,at:Vector2,t:float,c:Color,rupture:bool=false)->void:
	if t<0 or t>1:return
	var k=1-t
	var center=at+Vector2(83,0)
	var reach=58+43*_fall(t*2.2)
	var stroke=_a(c,k)
	_light(p,center,reach*1.45,c,k*.61)
	for j in 7:
		var phase=-1.34+j*.384
		var a=at+Vector2.from_angle(phase)*reach*1.37
		var b=at+Vector2.from_angle(phase+.356)*reach*1.37
		var tip=at+Vector2.from_angle(phase+.177)*reach*1.075
		var offset=Vector2.ZERO
		if rupture:
			offset=Vector2.from_angle(phase+PI)*(29+79*absf(sin(j*57.3)))*_fall(t)
			offset.y+=112*t*t
		_triangle(p,a+offset,b+offset,tip+offset,_a(c,k*.63))
		p.line(a+offset,b+offset,_a(MILK,k),3.7)
		p.line(a+offset,tip+offset,stroke,2.0)
	if not rupture:p.draw_arc(at,reach*1.18,-1.25,1.25,28,stroke,4*k+1,true)
	else:_particles(p,center,t,c,14,.92)

func _enemy_color(e:Dictionary)->Color:
	if e.kind=="dragon":return Breath.tint(e)
	if e.pattern in ["blizzard","rime"]:return FROST
	if e.pattern in ["venom","fang"]:return Color("#b1f564")
	if e.pattern in ["eclipse","lullaby"]:return VIOLET
	var base=KINDS.get(e.kind,FLAME)
	return base.lerp(FLAME,.11*(e.enemy%4))

func _clock(p,at:Vector2,r:float,angle:float,k:float)->void:
	_ring(p,at,r,BRASS,k,4)
	_ring(p,at,r*.95,BLADE,k*.74,1.7)
	for j in 12:
		var arm=Vector2.from_angle(j*TAU/12)
		p.line(at+arm*r*.81,at+arm*r*.94,_a(BRASS,k),4.2 if j%3==0 else 2.4)
	for v in [Vector2.from_angle(angle)*r*.84,Vector2.from_angle(-angle*.41)*r*.64]:
		p.line(at,at+v,_a(DARK,k),8)
		p.line(at,at+v,_a(BRASS,k),5)
	p.dot(at,8,_a(MILK,k))

func _signal(p,e:Dictionary,t:float,at:Vector2,col:Color)->void:
	var k=_pulse(t/(ENEMY*1.13))
	if k<.025:return
	var charge=_u(t/.205)
	var center=at
	var scale=clampf(_source.get("scale",1.),.46,1.08)
	if e.get("formation",false):scale*=.74
	if e.kind=="dragon":
		Breath.charge(self,p,e,center,t,ENEMY-Rig.FLIGHT,scale)
		return
	if e.kind=="mask":
		# Only a thin silk thread tightens around the painted mask. The
		# brass weight detaches on the release beat below.
		var grip=_u(t/(ENEMY-Rig.FLIGHT))
		for side in [-1,1]:
			var start=side*PI*.38+t*8.2
			p.draw_arc(center,(39.-15.*grip)*scale,start,start+2.48,23,_a(BRASS,k*.82),1.8*scale,true)
			p.draw_arc(center,(36.-15.*grip)*scale,start,start+2.1,19,_a(Color("cf4031"),k),2.8*scale,true)
		_light(p,center,38*scale,BRASS,.29*k)
		return
	_light(p,center,(55+47*charge)*scale,col,k*.77)
	_ring(p,center,(81-charge*49)*scale,col,k,1.9)
	for j in 6:
		var axis=Vector2.from_angle(j*PI/3+t*6.5)
		var origin=center+axis*(96-charge*61)*scale
		_petal(p,origin,-axis,(21+9*k)*scale,5.2*scale,col,MILK,k)
	if e.kind=="dial":_clock(p,center,82*scale,t*16,k)
	if e.kind=="parry":
		_sword(p,center+Vector2(25,49),-2.22,108,col,k)
		_sword(p,center+Vector2(-25,49),-.96,108,col,k)

func _projectile(p,e:Dictionary,source:Vector2,target:Vector2,t:float,hit:float,j:int,col:Color)->void:
	var u=(t-(hit-Rig.FLIGHT))/Rig.FLIGHT
	if e.kind=="dragon":
		Breath.cast(self,p,e,source,target,u)
		return
	if u<0 or u>1.08:return
	var k=_u((1.08-u)*4.8)*_u(u*8.7)
	var f=_u(u)
	var team=e.get("formation",false)
	var size=(.64 if p.portrait else .78) if team else (1.12 if e.unleashed else 1.)
	var arch=25+10*(e.enemy%4)-j*28
	if not p.portrait:arch=arch*.39-38
	if not p.portrait and e.kind in ["dial","swallow"]:arch-=27
	if e.kind=="smash":arch=(56 if team else 90) if p.portrait else -22
	if team:
		arch+=(-12 if e.target_idx==1 else 8 if e.target_idx==2 else 0)-j*11
	var start=source
	var end=target
	var spot=_parabola(start,end,f,arch)
	var angle=(end-start+Vector2(0,-4*arch*(1-2*f))).angle()
	var axis=Vector2.from_angle(angle)
	var thickness=(12.0 if e.unleashed else 8.4)*size
	match e.kind:
		"slash","parry":
			_trail(p,start,end,u,arch,col,thickness,k,.57)
			# Distance cuts travel edge-first. The two tips brush out, leaving
			# the painted wielder and the recipient's face visible throughout.
			var lead=spot-axis*52.*size
			var turn=angle-.59+1.2*f
			for n in range(13):
				var step=n/12.
				var ray=Vector2.from_angle(turn-.93+step*1.86)
				var next=Vector2.from_angle(turn-.93+(step+.083)*1.86)
				var width=sin(step*PI)*size*9.4
				_ray(p,lead+ray*(60+width)*size,lead+next*(60+width)*size,col,(width+1.5),k)
			_spark(p,spot,13*size,_a(BLADE,k),angle+.68)
		"volley","pierce":
			_trail(p,start,end,u,arch,col,thickness,k)
			var length=(114 if e.kind=="pierce" else 96)*size
			_prop(p,"dart",spot-axis*length*.38,angle,length,k)
			_spark(p,spot,13*size,_a(MILK,k),angle)
		"smash":
			_trail(p,start,end,u,arch,col,15*size,k,.48)
			_light(p,spot,65*size,col,k*.83)
			_prop(p,"ballast",spot,-3.42*f,67*size,k)
			_spark(p,spot-Vector2(3,8)*size,11*size,_a(MILK,k),f*.55)
		"mask":
			for side in [-1,1]:
				var arc=arch+side*(15+j*7)*size
				_trail(p,start,end,u,arc,Color("b93d32") if side>0 else BRASS,3.4*size,k*.74,.88)
			var length=91.*size
			_prop(p,"silk",spot-axis*length*.29,angle+.086*sin(3*PI*f),length,k)
			_spark(p,spot,8*size,_a(MILK,k),angle)
		"bind":
			for side in [-1,0,1]:
				var z=arch+side*69*size
				_trail(p,start,end,u,z,col,4.5,k,1.0)
				var caught=_parabola(start,end,f,z)
				_spark(p,caught,16,_a(MILK,k),angle+.88)
		"bell":
			for n in 4:
				var dest=spot-axis*n*41
				var r=62+70*f-n*8
				p.draw_arc(dest,r,2.20,4.08,24,_a(col,k*(1.0-.17*n)),8.0-n,true)
				p.draw_arc(dest,r+5,2.20,4.08,24,_a(MILK,k*.75),1.5,true)
			_ring(p,spot,24,col,k,5)
		"wind":
			for n in range(-1,2):
				var height=arch+n*87
				var q=_parabola(start,end,f,height)
				_trail(p,start,end,u,height,BRASS,6.5,k,.73)
				_feather(p,q,angle+f*.5,93,col,k)
			_sweep(p,spot,86,f,-1.14,-4.91,BLADE,9,k)
		"dial":
			_trail(p,start,end,u,arch,col,11,k)
			_clock(p,spot,64,2.4+u*7,k)
		"swallow":
			_trail(p,start,end,u,arch,INK,25,k,.92)
			_light(p,spot,101,VIOLET,k)
			p.dot(spot,52,_a(DARK,k))
			_ring(p,spot,57,col,k,5)
			for n in 10:
				var ray=Vector2.from_angle(n*TAU/10+f*3)
				_spark(p,spot+ray*(58+16*sin(n*2.4)),n%3*5+8,_a(MILK,k),n+f*7)
		_:
			_trail(p,start,end,u,arch,col,13*size,k,.57)
			_light(p,spot,79*size,col,k)
			_prop(p,"bead",spot,-.49+2.1*f,49*size,k)
			_ring(p,spot,(31+7*sin(f*12))*size,col,k,2.8*size)
			_spark(p,spot,27*size,_a(MILK,k),f*3.7)

func _foe(p,e:Dictionary,t:float,a:Vector2,b:Vector2)->void:
	var col=_enemy_color(e)
	if e.ink>0:
		_ink(p,b,(t-.048)/.42,VIOLET,157)
		_lotus(p,b,89*_pulse((t-.013)/.441),t*3.8,_u(1.0-t/.46))
		if e.ink_kill:return
	var origin=Rig.socket(_source,e.kind,0) if not _source.is_empty() else b
	_signal(p,e,t,origin,col)
	if e.interrupted:
		_particles(p,origin,(t-ENEMY)/.38,WATER,17)
		_edge(p,origin,(t-ENEMY)/.34,WATER,.73,93)
	elif e.hits<1:
		var u=(t-.067)/.44
		if u>=0 and u<1:
			_light(p,origin,93,col,_pulse(u)*.71)
			_ring(p,origin,72-40*_fall(u),col,_pulse(u),4)
			_particles(p,origin,u,col,11,.73,true)
	else:
		var shield=_grip.get("guard",a+Vector2(92,6))
		var grouped=e.get("formation",false)
		var power=.64 if grouped else 1.
		for j in e.hits:
			var hit=ENEMY+j*FOLLOW
			var impact=(t-hit)/IMPACT
			var stopped=Rig.stopped(e,j)
			var splits=Rig.cracked(e,j)
			var contact=(shield if stopped or splits else a)+Vector2(0,-11*float(j%2))
			var muzzle=Rig.socket(_source,e.kind,j) if not _source.is_empty() else b
			_projectile(p,e,muzzle,contact,t,hit,j,col)
			if impact>=0 and impact<=1:
				if stopped:
					_flash(p,contact,impact,WATER,.81*power)
					_particles(p,contact,impact,WATER,9,.74*power)
				elif splits:
					_break_guard(p,contact,impact,WATER)
					if e.kind=="dragon":Breath.strike(self,p,e,muzzle,a,(t-hit-.036)/IMPACT)
					else:_contact(p,a,(t-hit-.036)/IMPACT,col)
				elif e.kind=="dragon":
					Breath.strike(self,p,e,muzzle,contact,impact)
				elif grouped:
					_flash(p,contact,impact,col,power)
					_particles(p,contact,impact,col,8,power)
					if e.kind in ["slash","volley","pierce"]:_edge(p,contact,impact,col,.97+j*.64,61)
				else:
					_contact(p,contact,impact,col,e.unleashed and j==0)
					if e.kind in ["slash","volley","pierce"]:_edge(p,contact,impact,FLAME,.97+j*.64,96)
				if e.kind in ["mask","bind"]:
					for n in 3:
						var off=Vector2((n-1)*49,0)
						p.line(contact+off-Vector2(15,139),contact+off+Vector2(5,104),_a(col,(1-impact)*.78),3.6)
		if e.guard>0 or e.loss==0:
			_ward(p,shield-Vector2(112,0),(t-ENEMY+.035)/.38,WATER,e.loss>0 and e.guard>0)
	if e.reply>0 or (e.foe<0 and e.ink==0) or e.seed_change<0:
		var counter=e.get("counter_time",COUNTER)
		var back=_grip.get("guard",a+Vector2(84,0))
		var u=(t-counter+.155)/.155
		_trail(p,back,b,u,-44,WATER,12,.96,.79)
		if u>0 and u<1:
			var at=_parabola(back,b,u,-44)
			_spark(p,at,33,MILK)
			_ring(p,at,21,WATER,.96,3)
		_contact(p,b,(t-counter)/IMPACT,HERO_TONES[e.hero])
		if e.seed_change<0:_ink(p,b,(t-counter)/.4,VIOLET,147)

func _break_guard(p,at:Vector2,u:float,tone:Color):
	if u<0 or u>1:return
	var k=(1.-u)*(1.-u)
	for i in 7:
		var angle=i*2.399
		var center=at+Vector2.from_angle(angle)*(14+80*_fall(u))+Vector2(0,64*u*u)
		var axis=Vector2.from_angle(angle+3.*u)
		_petal(p,center-axis*13,axis,33*k,10*k,tone,MILK,k)
	_flash(p,at,u,tone,.78)

func _tide(p,e:Dictionary,t:float,a:Vector2,b:Vector2):
	var u=(t-e.hit_time+.085)/.775
	if u<0 or u>=1:return
	var k=_pulse(u)
	var col=HERO_TONES[e.hero]
	var span=b.x-a.x
	var center=a.lerp(b,.5)
	_light(p,a,184,col,k*.46)
	match e.hero:
		0:
			# A flock converges on the target, then peels away on the upstroke.
			for i in 11:
				var q=(u-i*.032)*1.83
				if q<=0 or q>1:continue
				var away=Vector2(26,46*sin(i*2.45))
				var at=_parabola(a,b,q,57*cos(i*2.31)-11)+away
				var opacity=_pulse(q)*.93
				var flap=sin(q*TAU*3.5+i*.76)
				var lead=at+Vector2(23,0)
				var tail=at-Vector2(19,3)
				_triangle(p,lead,tail,at+Vector2(-22,-16-17*flap),_a(BLADE,opacity))
				_triangle(p,lead,tail,at+Vector2(-19,8+18*flap),_a(BRASS,opacity))
				p.line(tail-Vector2(44,2),tail,_a(FLAME,opacity),2)
			_edge(p,b,(u-.52)*2.13,BRASS,-.84,162)
		1:
			for j in 3:
				var f=_u(u*1.9-j*.264)
				if f<=0 or f>=1:continue
				var wave=a+Vector2(span*(.08+f*.86),67+sin(f*PI)*17)
				_sweep(p,wave,63+j*13,f,PI*.24,-PI*1.46,WATER,18,_pulse(f))
				_sweep(p,wave,55+j*12,f,PI*.24,-PI*1.41,MILK,6,_pulse(f))
			for j in 9:
				var x=a.x+span*(j+1)/10.0
				var at=Vector2(x,center.y+74+13*sin(j+u*7))
				var tilt=Vector2.from_angle(.78+sin(u*TAU+j*.18)*.48)
				_petal(p,at-tilt*37,tilt,70,8,BRASS,MILK,k)
				_petal(p,at-tilt*33,tilt.rotated(.45),59,5,BRASS,MILK,k*.75)
			_ward(p,a,u,WATER)
		2:
			for j in 8:
				var spot=a.lerp(b,(j+1.0)/9)
				var q=_u(u*1.77-j*.078)
				spot.y+=86-q*115+37*cos(j*6.98)
				_lotus(p,spot,(30+j%3*9)*_pulse(q),q*PI,_pulse(q))
			_ring(p,a,134*_fall(u*2.6),FROST,k*.84,4.0)
			_sweep(p,a,135,u,PI*.18,PI*1.66,VIOLET,15,k)
		3:
			for j in 7:
				var q=(u-j*.052)*1.51
				if q<=0 or q>1:continue
				var high=80*cos(j*2.13)
				var fish=_parabola(a,b,q,high)
				fish.y+=25*sin(TAU*q+j*.87)
				var turn=PI+atan2(-4*high*(1-2*q),span)
				_prop(p,"fish",fish,turn,94 if j%2 else 132,_pulse(q))
				_coin(p,fish+Vector2(-44,31),15,t*7.4+j,_pulse(q))
			_particles(p,b,(u-.39)*1.67,BRASS,22,1.11)

func postage(p,e:Dictionary,t:float,wrist:Vector2,address:Vector2)->void:
	if t<0. or t>=.62:return
	var location=Vector2(e.from)
	if location==Vector2.ZERO:location=Vector2(p.w*.43,p.h*.76)
	var grip=wrist+Vector2(17,-28)
	var board=_rise(t/.157)
	var beats=_u((t-.19)/(MAIL-.19))
	var spot=_parabola(location,grip,board,38)
	if t>=.19:spot=_parabola(grip,address,_rise(beats),55)
	var turn=-.19*(1.-board)+.14*sin(beats*TAU)
	var opacity=_u(t/.04)*_u((.62-t)/.176)
	var wings=sin(TAU*2.1*beats)
	for side in [-1,1]:
		var joint=spot+Vector2(side*26,-4).rotated(turn)
		for n in 3:
			var angle=(0. if side>0 else PI)+side*(.27*n-.43-.59*wings+.12*sin(n*.64+beats*TAU))
			var span=(52.-n*9.)*_rise(t/.19)
			var tip=joint+Vector2.from_angle(angle)*span*.48
			_prop(p,"feather",tip,angle,span,opacity)
	_prop(p,"letter",spot,turn,78+10.*sin(PI*board),opacity)
	if t>=MAIL:
		_flash(p,spot,(t-MAIL)/.2,BRASS,.52)

func paint(p,e:Dictionary,t:float,player:Vector2,foe:Vector2)->void:
	if t<0 or t>.96:return
	if e.action=="redirect" and not e.chain:
		if e.attack:_contact(p,foe,(t-e.foe_time)/IMPACT,BRASS,false)
		if e.get("guard_cracked",false):_break_guard(p,foe,(t-e.hit_time)/IMPACT,WATER)
		return
	var a=player
	var b=foe
	if e.action=="end":
		_foe(p,e,t,a,b)
		return
	if e.action=="mail":
		_ward(p,_grip.get("guard",a+Vector2(112,0))-Vector2(112,0),(t-MAIL)/.34,WATER)
		if e.attack:
			var launch=_grip.get("tip",a)
			_trail(p,launch,b,(t-.26)/.203,48,BRASS,9,.91,.57)
			_contact(p,b,(t-MAIL-.043)/IMPACT,BRASS)
		return
	var beat=float(e.hit_time)
	var col=HERO_TONES[e.hero]
	if e.action=="reply":
		var hand=_grip.get("guard",a)
		if t<=beat:
			_trail(p,e.from,hand,t/beat,65.,col,7,.85,.50)
		else:
			_flash(p,hand,(t-beat)/.32,col,.63)
		if not e.attack:return
	if t<beat:
		_light(p,_grip.get("tip",a),76,col,_pulse(t/beat)*.69)
	match e.hero:
		0:_runner(p,e,t,a,b)
		1:_helmsman(p,e,t,a,b)
		2:_dreamer(p,e,t,a,b)
		3:_merchant(p,e,t,a,b)
	if e.attack:
		if e.get("guard_cracked",false):_break_guard(p,b,(t-beat)/IMPACT,WATER)
		if e.foe<0:_contact(p,b,(t-e.foe_time)/IMPACT,col,e.chain)
		elif e.shell<0 and not e.get("guard_cracked",false):_flash(p,b,(t-beat)/IMPACT,WATER,.71)
		for n in range(1,e.strikes):
			var strike=(t-e.foe_time-n*FOLLOW)/.225
			var pos=b+Vector2.from_angle(n*2.39)*56
			_flash(p,pos,strike,col,.81)
			if strike>=0 and strike<1:
				match e.hero:
					0,3:_edge(p,pos,strike,col,-.74*pow(-1,n),68)
					1:_particles(p,pos,strike,WATER,7,.61,true)
					2:_lotus(p,pos,54*_pulse(strike),strike,1-strike)
	if e.shield>0:
		var after=.036 if e.attack else (.069 if e.art else 0.)
		_ward(p,_grip.get("guard",a+Vector2(112,0))-Vector2(112,0),(t-beat-after+.017)/.44,WATER)
	if e.hp<0:
		_edge(p,a,(t-beat-.046)/.33,FLAME,.96,111)
		_particles(p,a,(t-beat-.046)/.36,FLAME,12)
	elif e.hp>0:
		_particles(p,a,(t-beat)/.40,WATER,13,.82,true)
	if e.chain:
		for j in 3:
			var c=SUITS[j]
			var u=(t-beat+j*.032)/.40
			if u<0 or u>=1:continue
			var at=b if e.attack else a
			_sweep(p,at,84+81*_fall(u),u*1.2,j*TAU/3,PI*1.31,c,7,1-u)
	if e.get("surge",false):_tide(p,e,t,a,b)
