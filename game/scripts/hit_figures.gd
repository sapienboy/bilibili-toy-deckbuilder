extends RefCounted
## Damage belongs to the target and beat on the receipt. This short-lived ink
## never reads an intent or modifies a fight, the input clock, or the HUD.
const LIFE=.91
const QUIET=.85
const TYPE=preload("res://assets/fonts/TideSerif.ttf")
const SLOTS=[0,1,-1,2,-2]
var marks=[]
var face:FontVariation

func clear():
	marks.clear()

func _queue(slot:int,due:float,loss:int,guard:bool,still:bool):
	if loss<=0:return
	# Charges with no separate strike animation arrive on one beat.
	for mark in marks:
		if mark.slot==slot and mark.guard==guard and absf(mark.due-due)<.00001 and mark.still==still:
			mark.loss+=loss
			return
	marks.append({"slot":slot,"due":due,"loss":loss,"guard":guard,"still":still,"lane":0,"fixed":false})
	if marks.size()>36:marks.pop_front()

func receive(event:Dictionary):
	var pair=event.get("pair",{})
	if pair.get("shield",0)>0 and pair.loss==0:
		_queue(pair.slot,event.time+preload("res://scripts/score.gd").INTERCEPT,pair.shield,true,false)
	for slot in event.gauges:
		if slot<0:continue
		var wounded=false
		var armor=0
		var first=-1.
		for step in event.gauges[slot]:
			if step.delta.x<0:
				_queue(slot,event.time+step.at,-step.delta.x,false,false)
				wounded=true
			if step.delta.y<0:
				armor-=step.delta.y
				if first<0:first=step.at
		# A new turn can discard old guard without an attack.
		if not wounded and armor>0 and event.action!="end":
			_queue(slot,event.time+first,armor,true,false)

func still(before:Dictionary,after:Dictionary,now:float,action:String):
	clear()
	if action=="end":
		for report in after.get("last_attack",{}).get("actions",[]):
			var pair=report.get("crossfire",report.get("backstitch",{}))
			if pair.get("shield",0)>0 and pair.hp==0:
				_queue(pair.source if pair.get("snapped",false) else pair.front,now,pair.shield,true,true)
	var old=before.get("targets",[])
	var new=after.get("targets",[])
	var count=mini(old.size(),new.size())
	for i in maxi(1,count):
		var hp=before.foe_hp-after.foe_hp if count==0 else old[i].hp-new[i].hp
		var shield=before.foe_block-after.foe_block if count==0 else old[i].block-new[i].block
		if hp>0:_queue(i,now,hp,false,true)
		elif action!="end" and shield>0:_queue(i,now,shield,true,true)

func active(now:float,motion:bool)->Array:
	var found=[]
	for i in range(marks.size()-1,-1,-1):
		var m=marks[i]
		if m.still==motion or now-m.due>(QUIET if m.still else LIFE):
			marks.remove_at(i)
	for m in marks.duplicate():
		if m.due-now>.00001:continue
		if not m.fixed:
			var used={}
			for prev in found:
				if prev.slot==m.slot:used[prev.lane]=prev
			for lane in SLOTS:
				if not used.has(lane):
					m.lane=lane
					break
			if used.size()==SLOTS.size():
				# A sixth rapid hit reclaims the oldest lane, never the newest.
				var oldest=used[0]
				for prev in used.values():
					if prev.due<oldest.due:oldest=prev
				m.lane=oldest.lane
				marks.erase(oldest)
				found.erase(oldest)
			m.fixed=true
		found.append(m)
	return found

func _flash(p,at:Vector2,size:float,age:float,alpha:float):
	var u=age/.22
	if u<0. or u>=1.:return
	for j in 6:
		var d=Vector2.from_angle([-2.85,-2.31,-1.04,-.39,.17,2.78][j])
		var a=at+d*size*(.25+.94*u)
		var b=a+d*size*(.73-.08*(j%3))*(1.-u)
		var n=d.orthogonal()*size*.057*(1.-u)
		p.poly(PackedVector2Array([a-n,a+n,b]),Color("a33119",alpha*.8*(1.-u)))
		p.line(a,b,Color("ffe595",alpha*(1.-u)),2.6)

func _digit(p,mark:Dictionary,origin:Vector2,floor_y:float,group:bool):
	if face==null:
		face=FontVariation.new()
		face.base_font=TYPE
		face.variation_embolden=1.04
		face.variation_transform=Transform2D(Vector2(.99,0.),Vector2(-.16,1.),Vector2.ZERO)
	var age=maxf(0.,p.t-mark.due)
	var quiet=mark.still
	var heavy=not mark.guard and mark.loss>=20
	var lane=mark.lane
	var size=48. if mark.guard else (86. if heavy else 65.)
	if group:size*=.92
	var scale=1. if quiet else .76+.24*smoothstep(.0,.048,age)+.22*(1.-smoothstep(.047,.18,age))
	var alpha=1. if quiet else 1.-smoothstep(.59,LIFE,age)
	var lift=1. if quiet else 1.-pow(1.-clampf(age/.29,0.,1.),3.)
	var line=("盾-" if mark.guard else "")+str(mark.loss)
	var metrics=face.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,96)
	var base=minf(size/96.,(157. if group else 201.)/metrics.x)
	var half=metrics.x*base*.52+10.
	var jump=80.+(14. if heavy else 0.)
	var gap=109. if not group else 97.
	var move=Vector2(12.,-jump*lift)
	if lane!=0:
		move.x+=signf(lane)*gap*(.91+.09*lift)
		if absi(lane)==1:move.y+=44. if lane>0 else 29.
		else:
			move.x-=signf(lane)*37.
			move.y+=115.
	if not quiet:move+=Vector2(age*13.,-age*21.)
	var at=origin+move
	at.y=clampf(at.y,floor_y+size*.48,530.)
	at.x=clampf(at.x,half+9.,p.w-half-9.)
	if heavy and not quiet:_flash(p,at,size,age,alpha)
	var ink=Color("062339" if mark.guard else "36101b",alpha)
	var rim=Color("22889e" if mark.guard else ("da501b" if heavy else "b7571f"),alpha)
	var gold=Color("adfbff" if mark.guard else ("ffcf53" if heavy else "fff0b5"),alpha)
	var color=gold.lerp(Color(Color.WHITE,alpha),0. if quiet else 1.-smoothstep(.054,.22,age))
	var corner=Vector2(-metrics.x*.5,(face.get_ascent(96)-face.get_descent(96))*.5-4.)
	var prior=p.ink_plane
	var tilt=0. if quiet else -.064*(1.-smoothstep(.04,.27,age))
	p.draw_set_transform_matrix(prior*Transform2D(tilt,Vector2.ONE*base*scale,0.,at))
	p.draw_string_outline(face,corner+Vector2(0,3.),line,HORIZONTAL_ALIGNMENT_LEFT,-1,96,11,ink)
	p.draw_string_outline(face,corner,line,HORIZONTAL_ALIGNMENT_LEFT,-1,96,8,ink)
	p.draw_string_outline(face,corner+Vector2(0,2.5),line,HORIZONTAL_ALIGNMENT_LEFT,-1,96,3,rim)
	p.draw_string_outline(face,corner,line,HORIZONTAL_ALIGNMENT_LEFT,-1,96,1,color)
	p.draw_string(face,corner,line,HORIZONTAL_ALIGNMENT_LEFT,-1,96,color)
	p.draw_set_transform_matrix(prior)

func paint(p,board,motion:bool):
	if marks.is_empty():return
	var aim=board._aim
	for m in active(p.t,motion):
		# Freeze at impact. A subsequent attack, new target or recoil cannot
		# drag an earlier number away with it.
		if not m.has("origin"):
			m.origin=board._change_point(p,m.slot,Vector2(1200,390))
			m.floor_y=184.
			if aim.group and m.slot<aim.slots.size():
				m.floor_y=aim.slots[m.slot].plate.end.y+7.
		_digit(p,m,m.origin,m.floor_y,aim.group)
