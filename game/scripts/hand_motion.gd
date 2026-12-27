extends RefCounted
## Movements belong to physical sheets, never to a card ID. Two identical
## strikes adjacent in the hand must not exchange places when one is played.
## The only clock is the table clock. No tween can outlive a restored battle.
const Links=preload("res://scripts/card_links.gd")
const Guild=preload("res://scripts/guild_skin.gd")
const SETTLE=.205
const DEAL=.226
# Only a renewed hand shares the end-of-turn input interval. Regular draws,
# card exchanges and the opening deal retain their own speed and path.
const TURN_MIN=.076
const TURN_MAX=.15
var _layout=[]
var _starts={}
var _out=[]
var _pending={}
var _known=false
var _width=0.
var _height=0.
var _centres={}
var _angles={}
var _release={}
var clasp={}
var draw_beat=-10.
var discard_beat=-10.

static func pile(p,draw:bool)->Vector2:
	if p.portrait:return Vector2(56 if draw else p.w-56,934)
	return Vector2(282 if draw else p.w-282,615)

func reset():
	_starts.clear()
	_out.clear()
	_centres.clear()
	_angles.clear()
	_layout.clear()
	_pending.clear()
	_release.clear()
	clasp.clear()
	_known=false
	draw_beat=-10.
	discard_beat=-10.

func settle_deal():
	# A click may both dismiss the entrance and play a card in the same frame.
	# Settle only the old fan. Never discard the action queued by that click.
	if _starts.is_empty():return
	for slot in _starts:
		_centres.erase(slot)
		_angles.erase(slot)
	_starts.clear()
	draw_beat=-10.

func release_at(index:int,point:Vector2,time:float):
	_release={"index":index,"point":point,"time":time}

func changed(old:Dictionary,current:Dictionary,action:String,t:float,index:int,reveal:float=-1.,ready:float=-1.):
	var slot=index if action in ["play","mail"] else -1
	var renew=action=="end" and old.turn!=current.turn
	var unlock=not renew and old.get("sealed",-1)>=0 and current.get("sealed",-1)<0 and current.get("combo_count",0)>old.get("combo_count",0)
	if slot<0 and not renew and old.hand==current.hand and not unlock:return
	clasp.clear()
	_pending={"prev":old.hand.duplicate(),"next":current.hand.duplicate(),"renew":renew,"slot":slot,
		"reveal":reveal,"ready":ready,
		"burn":current.get("last_attack",{}).get("burned",-1) if action=="end" else -1,
		"sealed":old.get("sealed",-1),
		"wash":old.hand.find("wet") if not renew and not current.hand.has("wet") else -1,
		"open":old.sealed if unlock else -1,"close":current.get("sealed",-1) if renew else -1,
		"backs":old.get("returning",[]).duplicate() if renew else [],
		"top_present":old.get("draw",0)>0,"previous_blade":old.get("recent_blade",""),
		"action":action,"when":t,"release":_release.get("point") if slot==_release.get("index",-2) and _release.time==t else null}
	_release.clear()

func _take(index:int,source:Vector2,tilt:float,t:float):
	_starts[index]={"start":source,"at":t,"angle":tilt,"deal":false}

func _deal(p,index:int,order:int,count:int,t:float):
	var delay=order*minf(.024,.133/maxi(1,count-1))
	_starts[index]={"start":pile(p,true),"at":t+delay,"angle":-.36,"deal":true}
	draw_beat=t+delay

func _send(card:String,source:Vector2,angle:float,kind:String,t:float):
	_out.append({"id":card,"start":source,"angle":angle,"kind":kind,"at":t})
	if kind=="discard":discard_beat=t+.206

func _remap(p,board,hand:Array):
	var job=_pending
	var prev=job.prev
	var sources=board._seats(p,{"hand":prev}) if not prev.is_empty() else []
	var next=0
	var count=prev.size()
	var t=job.when
	var removed=-1
	var motion="top"
	var recall=""
	if job.close in range(hand.size()):
		clasp={"slot":job.close,"at":maxf(t,job.ready-.05),"opening":false}
	# Match the exact source chosen by the card, even if two names coincide.
	if job.action=="play" and job.slot in range(count):
		var face=p.book.card(prev[job.slot])
		for data in face.fx:
			if data[0]=="borrow":recall=job.previous_blade
			if data[0]=="roll" or data[0]=="swap" and job.top_present:
				removed=Links.heaviest(p.book,prev,job.slot,job.sealed)
			if data[0]=="stow":
				var target=Links.heaviest(p.book,prev,job.slot,job.sealed)
				if target>=0 and p.book.card(prev[target]).cost>0:
					motion="stow"
					removed=target
	for i in count:
		var src=_centres.get(i,sources[i].home.get_center())
		var angle=_angles.get(i,sources[i].tilt)
		if i==job.burn:
			# Keep the marked sheet on the desk until the strike approaches.
			_send(prev[i],src,angle,"burn",maxf(t,job.reveal-.16))
		elif i==job.wash or (job.renew and prev[i]=="wet"):
			_send(prev[i],src,angle,"wash" if i==job.wash else "fade",t)
		elif job.slot==i:
			if job.release!=null:src=job.release
			var kind=job.action
			var card=p.book.card(prev[i])
			if kind=="play" and card.kind=="power":kind="power"
			elif kind=="play" and card.fx.any(func(data):return data[0]=="ex"):kind="exhaust"
			_send(prev[i],src,angle,kind,t)
		elif not job.renew and i!=removed and next<hand.size() and prev[i]==hand[next]:
			if i==job.open:clasp={"slot":next,"at":t,"opening":true}
			_take(next,src,angle,t)
			next+=1
		else:
			var order=count-1-i
			_send(prev[i],src,angle,motion if i==removed else "discard",t+order*.009)
	var first=t+(.124 if job.renew else .036)
	if job.wash>=0:first=t+.135
	if job.renew and job.reveal>=0.:
		# Discards leave immediately. Deal only after the last attack connects.
		# A phase curtain owns the entire interval and uncovers an already
		# seated hand. Returning cards lead the others face up from our side.
		if job.ready<=job.reveal:return
		var span=minf(TURN_MAX,job.ready-job.reveal)
		var step=minf(.008,minf(.035,span*.25)/maxi(1,hand.size()-1))
		var duration=span-step*maxi(0,hand.size()-1)
		for i in hand.size():
			var back_in_hand=i<job.backs.size() and job.backs[i]==hand[i]
			var source=pile(p,true)
			if back_in_hand:source.x=p.w*.31+i*8.
			var at=job.reveal+step*i
			_starts[i]={"start":source,"at":at,"angle":-.14 if back_in_hand else -.36,
				"deal":true,"return":back_in_hand,"duration":duration}
			if not back_in_hand:draw_beat=at
		return
	for i in range(next,hand.size()):
		if (i<job.backs.size() and job.backs[i]==hand[i]) or (i==next and hand[i]==recall):
			# These are the same sheets already played. Slide back face up
			# from the courier's side before ordinary draws turn over.
			var source=Vector2(p.w*.31+i*8.,p.h*.545)
			_starts[i]={"start":source,"at":first-.055+i*.012,"angle":-.14,"deal":true,"return":true}
		else:_deal(p,i,i-next,hand.size()-next,first)

func sync(p,board,s:Dictionary,animate:bool):
	var hand=s.hand
	if not clasp.is_empty() and p.t-clasp.at>=.34:clasp.clear()
	if not animate or p._help_layer or p.w!=_width or p.h!=_height:
		var first=_width==0 and _height==0
		_width=p.w
		_height=p.h
		reset()
		if not first or not animate or p._help_layer:
			_layout=hand.duplicate()
			_known=true
			return
	if not _pending.is_empty():
		_starts.clear()
		if _pending.next==hand and (_layout==_pending.prev or not _known):
			_remap(p,board,hand)
		_pending={}
	elif not _known or _layout!=hand:
		_starts.clear()
		if not _known and s.turn==1 and s.plays==0:
			for i in hand.size():_deal(p,i,i,hand.size(),p.t)
	else:return
	_known=true
	_layout=hand.duplicate()

# Keep both piles below the actors' feet even when the paper turns sideways.
static func _inside_tray(center:Vector2,size:Vector2,angle:float,factor:float)->Vector2:
	var extent=absf(sin(angle))*size.x+absf(cos(angle))*size.y
	center.y=maxf(center.y,590.+extent*factor*.5)
	return center

func apply(p,slot:Dictionary,held:bool):
	var i=slot.index
	slot.zoom=1.
	slot.reverse=false
	if _starts.has(i):
		var start=_starts[i]
		var k=clampf((p.t-start.at)/start.get("duration",DEAL if start.deal else SETTLE),0.,1.)
		if k>=1. or held:_starts.erase(i)
		else:
			var arc=sin(k*PI)
			var progress=k*k*(3.-2.*k) if start.deal else 1.-pow(1.-k,3)
			var home=slot.face.get_center()
			var at=start.start.lerp(home,progress)
			var renewed=start.has("duration")
			at.y-=arc*(12. if renewed else (65. if start.deal else 9.))
			slot.angle=lerpf(start.angle,slot.angle,progress)+arc*(.12 if start.deal else -.009)
			if start.deal:
				slot.zoom=0. if k<=0. else lerpf(.12,1.,progress)+.055*arc
				slot.reverse=k<.45 and not start.get("return",false)
				if renewed and not p.portrait:at=_inside_tray(at,slot.face.size,slot.angle,slot.zoom)
			slot.face.position=at-slot.face.size*.5
	_centres[i]=slot.face.get_center()
	_angles[i]=slot.angle

func back(p,r:Rect2,hero:int):
	var color=Color(Guild.PALETTE[hero][3])
	p.box(r,Color(Guild.PALETTE[hero][0]),color,13.,3.)
	p.box(r.grow(-9),Color(Guild.PALETTE[hero][1]),Color(color,.72),7.,2.)
	p.box(r.grow(-16),Color.TRANSPARENT,Color(color,.55),5.,1.6)
	var mid=r.get_center()
	for side in [-1,1]:
		var x=mid.x+side*r.size.x*.33
		for sign_y in [-1,1]:
			var pt=Vector2(x,mid.y+sign_y*r.size.y*.385)
			p.diamond(pt,7.,color)
			p.line(pt,pt-Vector2(side*29,0),color,2.)
			p.line(pt,pt-Vector2(0,sign_y*29),color,2.)
	var span=r.size.x*.59
	Guild.print_plate(p,"mark",hero,Rect2(mid-Vector2.ONE*span*.5,Vector2.ONE*span))

# Use a single transform for the whole printed sheet, including the lettering.
# Finished cards are never typeset at a smaller size, even in a ten-card hand.
func paper(p,center:Vector2,angle:float,factor:float):
	p.set_print_transform(p.offset+(center-center.rotated(angle)*factor)*p.zoom,angle,Vector2.ONE*p.zoom*factor)

func outgoing(p,board,s:Dictionary):
	if _out.is_empty():return
	var size=board.hand_size(p)
	for i in range(_out.size()-1,-1,-1):
		var a=_out[i]
		var kind=a.kind
		if kind in ["burn","wash","fade"]:
			if p.cards.hazards.depart(p,self,a,size):_out.remove_at(i)
			continue
		var sent=kind=="mail"
		var discard=kind=="discard" or kind=="top"
		var k=(p.t-a.at)/(.235 if discard else .276)
		if k<0:continue
		if k>=1.:
			_out.remove_at(i)
			continue
		var origin=a.start
		var wave=sin(k*PI)
		var progress=k*k*(3.-2.*k)
		var end=pile(p,kind=="top")
		if sent:end=board.mail_zone(p).get_center()
		elif kind=="stow":end=Vector2(p.w*.31,p.h*.545)
		elif not discard:
			end=Vector2(lerpf(origin.x,p.w*.5,.26),minf(origin.y-108.,p.h*.555))
			if kind=="power":
				var player=board._actor_pose.get("player",{})
				end=player.get("body",Vector2(p.w*.24,p.h*.37))+Vector2(0,70.)
		var center=origin.lerp(end,progress)
		center.y-=wave*(71. if discard else 43.)
		var tilt=a.angle+(fmod(origin.x,2.)-.45)*wave*.082+(.32 if discard or sent else -.064)*wave
		var factor=1.-pow(k,1.37) if discard or sent else 1.-smoothstep(.17,1.,k)
		if factor<.035:continue
		if kind=="discard" and not p.portrait:center=_inside_tray(center,size,tilt,factor)
		var r=Rect2(center-size*.5,size)
		paper(p,center,tilt,factor)
		if discard and k>.35 or sent and k>.54:back(p,r,s.hero)
		else:
			p.cards.paint(p,a.id,r,false,false,false)
			if not discard:
				var glow=Color(Guild.PALETTE[s.hero][3])
				p.box(r.grow(3),Color(glow,.10*wave),Color(glow,.84*wave),14.,3.)
		p.set_print_transform(p.offset,0,Vector2.ONE*p.zoom)
