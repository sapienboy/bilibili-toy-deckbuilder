extends RefCounted
## Two strands of an order crossing the scene. Board-space rig sockets feed
## the same illuminated ribbon mesh as a courier's weapon. No HUD compositing.
const IVORY=Color("fff1cf")
const COPPER=Color("ffab46")
const JADE=Color("73ffde")
const THREAD=Color("ff775a")
const DEEP=Color("361533")

static func paint(f,a:Dictionary):
	if a.style=="crossfire":_volley(f,a)
	else:_sew(f,a)

static func _volley(f,a:Dictionary):
	var cool=a.enemy==6
	var light=Color("84ebff") if cool else COPPER
	if a.impact>=0.:f._contact(a,light)
	if a.impact>.126:return
	var alpha=(1.-smoothstep(.0,.126,a.impact))*a.weight
	var origin=a.tip
	var end=a.target
	var direction=origin.direction_to(end)
	var normal=direction.orthogonal()
	var run=origin.distance_to(end)
	var u=a.u
	var width=clampf(run/410.,.57,1.)
	# Gilded ridge and a darker tapered wake. Keep the shaft behind the
	# point of impact, even when the front member is only a few steps away.
	var tail=maxf(0.,u-.69+.28*smoothstep(.0,.1,a.impact))
	var span=PackedVector2Array()
	for j in 14:
		var here=lerpf(tail,u,j/13.)
		span.append(origin.lerp(end,here))
	if u>.03:f._hot(span,6.8*width,light,alpha,.1,u,DEEP)
	for signum in [-1.,1.]:
		var path=PackedVector2Array()
		for j in 16:
			var t=j/15.
			var sag=sin(PI*t)*sin(4.1*t+u*.84)*signum
			path.append(origin.lerp(end,lerpf(tail,u,t))+normal*sag*(16. if cool else 10.)*width)
		if u>.03:f.strip(path,2.6,Color(light,alpha*.84),2.,signum*.12,u)
	var nose=origin.lerp(end,u)
	var length=clampf(run*u*.43,0.,38.*width)
	if length>1.:
		f.fleck(nose-direction*length*.46,direction*length*.52,4.6*width,Color(IVORY,alpha),2.,.17,u)
		f._gleam(nose,direction.angle(),42.*width,light,alpha)
	if not a.get("remainder",false):
		var flash=1.-smoothstep(.08,.86,u)
		f.glow(origin,Vector2(98.,64.),light,alpha*flash,.15)
	elif u<.65:
		f.glow(origin,Vector2(62.,39.),IVORY,alpha*(1.-u))

static func _sew(f,a:Dictionary):
	var dt=a.impact
	var u=a.u
	var light=THREAD if a.snapped else JADE
	var cast=a.tip
	var target=a.target
	var life=1.-smoothstep(.04,.29,dt)
	var alpha=a.weight*life
	if a.snapped:
		# A short loose loop goes taut and recoils into the caster, without
		# ever drawing a new path to the dead companion or to the player.
		var release=cast+Vector2(-123.,-59.)
		cast=cast.lerp(release,smoothstep(0.,.45,u))
		if dt>=0.:f._contact(a,light)
	elif dt>=0. and a.recovered>0:
		f.glow(target,Vector2(111.,148.),light,.58*life)
		for i in 6:
			var rise=clampf(dt/.32,0.,1.)
			var point=target+Vector2((i-2.5)*19.+6.*sin(i+rise*6.),-rise*93.+22.*cos(i*11.))
			f.fleck(point,Vector2(.7,-6.),2.2,Color(IVORY,life*.85),2.,.12,rise)
	if alpha<.013:return
	var phase=smoothstep(.45,.97,u) if a.snapped else smoothstep(.02,1.,u)
	var start=cast.lerp(target,smoothstep(.02,.23,dt))
	var tip=start.lerp(target,phase)
	var normal=start.direction_to(target).orthogonal()
	for signum in [-1.,1.]:
		var path=PackedVector2Array()
		for k in 27:
			var t=k/26.
			var knot=signum*9.*sin(t*TAU*2.)*sin(t*PI)
			var slack=(22.+(1.-u)*42.)*sin(t*PI)
			path.append(start.lerp(tip,t)+normal*(knot+slack))
		if phase>.015 and start.distance_to(tip)>1.:
			f._hot(path,2.1,light,alpha,.13*signum,u,DEEP)
	f._gleam(tip,.78,31.,light,alpha)
