extends SceneTree
## Headless acceptance. Uses real Fight → Board feedback and Score scheduling,
## with no output device or persistent save data. Run:
## godot --headless --path game --script res://tests/motion_review.gd
## Use motion_preview.gd with a renderer for the corresponding pixel tests.
const Book=preload("res://scripts/book.gd")
const Fight=preload("res://scripts/fight.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Form=preload("res://scripts/formation.gd")
const Board=preload("res://scripts/battle_view.gd")
const Rig=preload("res://scripts/combat_pose.gd")
const Score=preload("res://scripts/score.gd")
const Stamp=preload("res://scripts/actor_light.gd")
const START=11.
var book=Book.new()
var v=Voyage.new()
var board=Board.new()
var score=Score.new()
var portrait=false
var _motion=true
var t=START
var w=1600.
var aim_hover=-1
var failures=0
var checks=0
var focus=""
var notes=[]
var plays=0

func hover(_r:Rect2)->bool:return false

func check(ok:bool,why:String):
	checks+=1
	if ok:return
	failures+=1
	if failures<=24:printerr("FAIL ",focus,": ",why)

func _rigid(joint:Transform2D):
	check(joint.is_finite() and is_equal_approx(joint.determinant(),1.),"joint changed area or flipped")
	check(is_equal_approx(joint.x.length(),1.) and is_equal_approx(joint.y.length(),1.),"joint stretched")
	check(absf(joint.x.dot(joint.y))<.00001,"joint sheared")

func _start(who:int,enemy:int,team:bool=false):
	focus="hero %d / foe %d"%[who,enemy]
	v.start(who,1,12181+enemy)
	var zone=0
	for sea in 6:
		if enemy in book.foe_pool(sea)+book.elite_pool(sea)+book.boss_pool(sea):
			zone=sea
			break
	v.d.map_id=zone
	v.d.stage="battle"
	v.d.chapter=1+floori(zone*.5)
	if team:v.d.formation=Form.lineup(zone,enemy,enemy in range(30,48))
	var f=Fight.new()
	f.start(v.d,enemy,enemy in range(30,48),9021+enemy)
	board._events.clear()
	return f

func _has(at:float,key:String="")->bool:
	for note in notes:
		if absf(note.at-at)<.00001 and (key.is_empty() or note.key==key):return true
	return false

func _act(f,action:String,index:int):
	f._previews.clear()
	var old=f.view().duplicate(true)
	var before=old.duplicate(true)
	var done=false
	match action:
		"play":done=f.play(index)
		"art":done=f.ability(index)
		"mail":done=f.mail(index)
		"end":done=f.end_turn()
	check(done,"legal fixture "+action)
	var now=f.view()
	var checkpoint=f.save_data().duplicate(true)
	var snapshot=now.duplicate(true)
	board.feedback(old,now,action,START,index)
	notes=score._notes(self,old,now,action,index)
	var e=board._events.back()
	var original=e.duplicate(true)
	for i in range(0,71):
		var dt=i/60.
		var player=Rig.beats([e],START+dt,true)
		var enemy=Rig.beats([e],START+dt,false)
		check(player.is_finite() and enemy.is_finite(),"invalid pose")
		if i in [0,70]:check(player==Vector4.ZERO and enemy==Vector4.ZERO,"nonzero rest pose")
		if e.action!="end" and dt<e.foe_time-.006:check(enemy.w==0.,"premature hit reaction")
		if dt<Score.FOE_HIT-.006 and action=="end":check(player.w==0.,"premature injury")
	check(e==original and old==before and now==snapshot,"motion changed an event")
	check(f.save_data()==checkpoint,"visual/sound schedule changed combat state")
	plays+=1
	return e

func _heroes():
	var phases={}
	for h in 4:
		var f=_start(h,8)
		var s=f.view()
		var a=board._character_positions(self,0,false,false,s)[0]
		var y=board._cast.hero_floor(portrait)
		check(y==(673. if portrait else 516.),"deck level")
		var masks=Stamp.CUTS[h]
		for cut in masks:
			var polygon=PackedVector2Array()
			for j in range(0,cut.size(),2):polygon.append(Vector2(cut[j],cut[j+1]))
			var indices=Geometry2D.triangulate_polygon(polygon)
			check(indices.size()==(polygon.size()-2)*3,"invalid plate seam")
		var frozen=Rig.hero(a,h,0.,false,Vector4.ZERO,portrait)
		var still=Rig.hero(a,h,323.6,false,Vector4.ONE,portrait)
		check(still==frozen and still.box==a,"motion disabled")
		var low=Rig.hero(a,h,.1,true,Vector4.ZERO,portrait)
		var high=Rig.hero(a,h,.1+PI/Rig.BREATH[h],true,Vector4.ZERO,portrait)
		phases[Rig.BREATH[h]]=1
		check(low.tip.distance_to(high.tip)>.25,"no idle motion")
		if h==1:check(low.lantern!=high.lantern,"lamp does not swing")
		for step in 96:
			var dt=step/60.
			var beat=Rig._effort(dt,Score.COMBO)
			if step>35:beat.w=Rig._hit(dt,.84)
			var pose=Rig.hero(a,h,START+dt,true,beat,portrait)
			for j in [pose.root,pose.upper,pose.tool,pose.lantern]:_rigid(j)
			var grip=Rig.mark(pose.box,Rig.HAND[h])
			var tip=Rig.mark(pose.box,Rig.TIP[h])
			check((pose.tool*tip).distance_to(pose.tip)<.001,"detached launch")
			var gap=pose.grip.distance_to(pose.tool*grip)
			check(gap<(.002 if h!=2 else 14.*pose.scale),"grip slipped")
			if h==1:
				var pin=Rig.mark(pose.box,Vector2(54,146))
				check((pose.lantern*pin).distance_to(pose.upper*pin)<.002,"loose chain")
			if h!=2:
				for foot in [Rig.BOOT[h],Rig.HIND[h]]:
					var contact=pose.root*Rig.mark(pose.box,foot)
					check(contact.y<=y+.01,"boot through deck")
			check(pose.tip.x>pose.heart.x and pose.tip.x<w,"blade reversed")
			check(pose.box.grow(30).has_point(pose.tip),"launch outside illustration")
	check(phases.size()==4,"duplicated idle rhythms")

func _visitors():
	var ids=book.enemy_ids()
	var families={}
	check(ids.size()==60 and ids.size()==Rig.ROSTER.size(),"roster incomplete")
	for id in ids:
		var f=_start(id%4,id)
		var s=f.view()
		var master=board._character_positions(self,0,book.is_boss(id),id in range(30,48),s)[1]
		check(id in Rig.ROSTER,"missing measured anchor")
		var sample=Rig.foe(master,id,1,.52,true,Vector4.ZERO,portrait)
		var still=Rig.foe(master,id,1,4.7,false,Vector4.ONE,portrait)
		check(still==Rig.foe(master,id,1,0.,false,Vector4.ZERO,portrait),"reduced motion drift")
		var follows=Rig.foe(master,id,1,1.447,true,Vector4.ZERO,portrait)
		check((sample.body-follows.body).length()>.005,"no breathing or weight transfer")
		families[sample.family]=1
		var e=_act(f,"end",-1)
		check(e.hit_time==Score.FOE_HIT and _has(e.hit_time),"foe cue drift")
		if e.hits>0:
			check(_has(Score.FOE_HIT-Rig.FLIGHT),"enemy launch mismatch")
			for j in e.hits:check(_has(Score.FOE_HIT+j*Score.FOLLOW),"enemy contact mismatch")
		for phase in ([1,2] if id in Rig.HIGH else [1]):
			for i in 25:
				var at=i/30.
				var beat=Rig.visitor_beat(e,at)
				var frame=Rig.foe(master,id,phase,at+START,true,beat,portrait)
				_rigid(frame.root)
				for pin in [frame.body,frame.fire,frame.alt]:
					check(pin.is_finite() and frame.box.grow(28).has_point(pin),"unattached enemy effect")
				check(frame.fire.is_equal_approx(frame.root*Rig.mark(frame.box,frame.local)),"wrong weapon position")
				if phase==2:check(frame.local==Rig.HIGH[id][0],"first form weapon reused")
				var tip=Rig.socket(frame,e.kind,i%3)
				check(tip==frame.fire or tip==frame.alt,"missing socket")
				check(frame.body.x< w and frame.body.y<(716 if portrait else 599),"off-screen impact")
	check(families.size()==Rig.TRAITS.size(),"unused body family")

func _cards():
	for h in 4:
		for combo in [false,true]:
			var f=_start(h,8)
			f.s.hand[0]="%d_00"%h
			if combo:f.s.stamps=[0,0]
			var e=_act(f,"play",0)
			var beat=Score.COMBO if combo else Score.FIRST
			check(e.hit_time==beat and _has(beat),"hero contact drift")
			var wind=Rig.courier_beat(e,beat*Rig.LOAD)
			var surge=Rig.courier_beat(e,beat)
			var settle=Rig.courier_beat(e,beat+.19)
			check(wind.x>wind.y and surge.y>surge.x and settle.z>.1,"missing load, strike or settle")
			if e.attack:check(Rig.visitor_beat(e,e.foe_time+.041).w>.99,"late impact")
			var next=e.duplicate(true)
			next.time=START+.12
			var old=Rig.beats([e],next.time,true)
			check(old.is_equal_approx(Rig.beats([e,next],next.time,true)),"rapid play snapped pose")
		for branch in 3:
			var f=_start(h,8)
			f.s.resource=[2,3,4,1][h]
			if h==1:
				f.s.cargo=17
				f.s.hp-=7
				f.s.block=10
			if h==2:f.s.dream=18
			if h==3:
				f.s.luck=3
				if branch<2:
					for card in book.ids(h):
						if int(book.card(card).cost>0)==branch:
							f.s.draw=[card]
							break
			var e=_act(f,"art",branch)
			check(e.art and not e.chain and e.branch==branch,"lost technique choice")
			check(e.hit_time==Score.ART_HIT and _has(e.hit_time),"skill beat drift")
			check(Rig.courier_beat(e,e.hit_time).length()>.12,"missing skill pose")
			if h==0:check(not e.attack and Rig.visitor_beat(e,e.hit_time+.041).w==0,"stance caused a false hit")
			if h==3 and branch!=2:check(e.won,"known draw not recognized")
		var mail=_act(_start(h,8),"mail",0)
		check(mail.hit_time==Score.RECEIPT and _has(.19,"wing") and _has(mail.hit_time,"stamp"),"mail out of sync")

func _formation():
	for guard in [0,3,90]:
		var f=_start(1,30,true)
		f.s.block=guard
		f.s.resource=1
		var e=_act(f,"end",-1)
		check(e.voices.size()==3,"missing member")
		var left=guard
		var loss=0
		var active=0
		for i in e.voices.size():
			var voice=e.voices[i]
			var offset=i*Score.FORMATION
			check(voice.formation and is_equal_approx(voice.time,START+offset),"member timing")
			check(_has(Score.FOE_HIT+offset),"missing actor's contact")
			check(board._fx.cue_for(e,voice.target_idx)==voice,"misassigned member")
			check(voice.guard==left,"double-counted cover")
			left=maxi(0,left-voice.hits*voice.power)
			loss+=voice.loss
			if voice.hits>0:
				active+=1
				check(_has(Score.FOE_HIT+offset-Rig.FLIGHT),"unvoiced launch")
				if voice.reply>0:
					check(is_equal_approx(voice.counter_time+offset,Score.REFLECT),"counter staggered incorrectly")
					check(_has(Score.REFLECT),"missing counter")
				if guard==90:check(voice.loss==0,"failed guard")
				if i==0 and guard==3:
					check(Rig.cracked(voice,0) and _has(Score.FOE_HIT,"guardbreak"),"split did not crack")
					check(is_equal_approx(e.hero_impact,Score.FOE_HIT+.036),"wound before broken armor")
		check(active>=2,"not a mixed formation")
		check(loss==-e.hp,"inconsistent damage")
		if guard==0:
			var total=0
			for pulse in e.received:total+=pulse.loss
			check(total==loss and e.received.size()>=2,"lost group damage")
	var party=_start(0,30,true)
	check(party.aim(2),"third slot not selectable")
	party.s.hand[0]="0_00"
	party.s.stamps=[0,0]
	var strike=_act(party,"play",0)
	check(strike.target_idx==2 and board._fx.cue_for(strike,2)==strike,"lost selected slot")
	var f=_start(0,11)
	check(f.aim(1),"bell unavailable")
	f.s.hand[0]="0_49+"
	var part=_act(f,"play",0)
	check(part.changes.any(func(change):return change.i==1 and change.down and change.part),"bell did not break")
	check(_has(part.hit_time+.045,"guardbreak"),"part shards off cue")
	check(board._fx.falling(part,part.hit_time+.045,1) and not board._fx.falling(part,.75,1),"part removed before break")

func _initialize():
	for tall in [false,true]:
		portrait=tall
		w=900 if tall else 1600
		_heroes()
		_visitors()
		_cards()
		_formation()
	print("Motion review: %d real actions, %d checks, %d failures."%[plays,checks,failures])
	quit(int(failures>0))
