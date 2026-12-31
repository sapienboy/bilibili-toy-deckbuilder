extends SceneTree
## Headless acceptance. Uses real Fight → Board feedback and Score scheduling,
## with no output device or persistent save data. Run:
## godot --headless --path game --script res://tests/motion_review.gd
## Use motion_preview.gd with a renderer for the corresponding pixel tests.
const Book=preload("res://scripts/book.gd")
const Fight=preload("res://scripts/stage_fight.gd")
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

func _start(who:int,enemy:int,team:bool=false,legacy:bool=false):
	focus="hero %d / foe %d"%[who,enemy]
	v.start(who,1,12181+enemy)
	if legacy:v.d.erase("rules")
	var zone=0
	for sea in 6:
		if enemy in book.foe_pool(sea)+book.elite_pool(sea)+book.boss_pool(sea):
			zone=sea
			break
	v.d.map_id=zone
	v.d.stage="battle"
	v.d.chapter=1+floori(zone*.5)
	if enemy==112:
		v.d.merge({"chapter":4,"map_id":6,"path":[0,0,0],"difficulty":5},true)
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
	f.start_contacts(action=="end")
	match action:
		"play":done=f.play(index)
		"end":done=f.end_turn()
	check(done,"legal fixture "+action)
	var contacts=f.take_contacts()
	var now=f.view()
	if not f.seal_cue.is_empty():now.seal_cue=f.seal_cue.duplicate(true)
	var checkpoint=f.save_data().duplicate(true)
	var snapshot=now.duplicate(true)
	var cues=board.feedback(old,now,action,START,index,contacts)
	notes=score._notes(self,old,now,action,index,cues)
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
	check(ids.size()==60 and not 112 in ids,"private chapter listed in archive")
	ids.append(112)
	check(ids.size()==Rig.ROSTER.size(),"roster incomplete")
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
		t=START+Score.FOE_HIT-.036
		var stage=board._character_positions(self,0,book.is_boss(id),id in range(30,48),s)
		var poses=board._cast.placement(self,s,stage[0],stage[1],[e])
		var tracks=board._fx.tracks(self,[e],board._aim,poses)
		var hostile=tracks.filter(func(line):return line.enemy_side)
		check(hostile.size()==maxi(1,e.hits),"wrong number of enemy strokes")
		for line in hostile:
			var tip=Rig.socket(poses.target,e.kind,line.hit)
			check(line.tip==tip and line.points[-1]==tip and line.points.size()==9,"launch point outside pose")
			check(line.enemy==id and line.pattern==s.pattern and line.impact<0.,"wrong source or beat")
			if e.hits==0:check(line.style in ["charge","ward"],"support looked like a strike")
		t=START
		if e.hits>0:
			check(_has(Score.FOE_HIT-Rig.FLIGHT),"enemy launch mismatch")
			for j in e.hits:check(_has(Score.FOE_HIT+j*Score.FOLLOW),"enemy contact mismatch")
		for phase in ([1,2,3] if id==112 else ([1,2] if id in Rig.HIGH else [1])):
			for i in 25:
				var at=i/30.
				var beat=Rig.visitor_beat(e,at)
				var frame=Rig.foe(master,id,phase,at+START,true,beat,portrait)
				_rigid(frame.root)
				for pin in [frame.body,frame.fire,frame.alt]:
					check(pin.is_finite() and frame.box.grow(28).has_point(pin),"unattached enemy effect")
				check(frame.fire.is_equal_approx(frame.root*Rig.mark(frame.box,frame.local)),"wrong weapon position")
				if id==112:
					check(frame.local==Rig.Plates.SEAL_MARKS[phase-1][0],"seal attack anchor")
				elif phase==2:check(frame.local==Rig.HIGH[id][0],"first form weapon reused")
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
		var f=_start(h,8)
		f.s.resource=[2,3,4,1][h]
		f.s.hand=["%d_01"%h]
		f.s.stamps=[0,2]
		if h==1:f.s.cargo=17
		if h==3:f.s.draw=["3_05"]
		var e=_act(f,"play",0)
		check(not e.art and e.chain and e.seal_cue.hero==h,"imprint is part of playing the third card")
		check(e.hit_time==Score.COMBO and _has(Score.IMPRINT,["returning","cannon","mirror","lucky"][h]),"seal beat drift")
		check(Rig.courier_beat(e,e.hit_time).length()>.12,"missing card pose")
		if h==0:check(e.attack and f.s.echo_suit==2,"sword follow-up missing")
		if h==3:check(e.won,"free card not recognized")

func _instruments():
	# Display deck. Exercise actual play, tool joints, the selected endpoint,
	# contact sound, quiet mode and the full afterglow for every stroke family.
	for row in [
		["0_00","blade","blade",0],["0_02","blade","point",2],["0_03+","blade","slash",1],
		["0_38","blade","point",2],["1_03","wave","bowwave",2],["1_16+","wave","bowwave",2],
		["2_00","ink","ink",2],["2_03+","ink","ink",1],
		["3_00","brush","fin",2],["3_02+","brush","bellstrike",1],["3_03","brush","paw",0]]:
		var h=int(row[0][0])
		var f=_start(h,8)
		f.s.hand[0]=row[0]
		var e=_act(f,"play",0)
		check(e.attack and e.form==row[3],"wrong form "+row[0])
		check(_has(e.foe_time,row[2]),"wrong weapon on contact "+row[0]+" "+str(notes.map(func(n):return n.key)))
		var current=f.view()
		var stage=board._character_positions(self,0,false,false,current)
		t=START+e.hit_time*.68
		var pose=board._cast.placement(self,current,stage[0],stage[1],[e])
		var actor=pose.player
		var tracks=board._fx.tracks(self,[e],board._aim,pose)
		check(not tracks.is_empty(),"missing wrist trace "+row[0])
		if tracks:
			var lead=tracks[0]
			check(lead.style==row[1] and lead.form==row[3],"wrong track "+row[0])
			check(lead.points[-1]==actor.tip and lead.tip==actor.tip and lead.grip==actor.grip,"detached trace")
			check(lead.points[0].distance_to(actor.tip)>3.,"stationary trace")
			check(lead.target==pose.target.body and not lead.enemy_side and lead.impact<0.,"wrong endpoint")
			var oldest=Rig.hero(stage[0],h,t-.096,true,Rig.beats([e],t-.096,true),portrait,e.form,Rig.accent([e],t-.096))
			check(lead.points.size()==9 and lead.points[0].is_equal_approx(oldest.tip),"history endpoints")
			t=START+e.foe_time+.45
			check(not board._fx.tracks(self,[e],board._aim,pose).is_empty(),"early disappearance")
			t=START+e.foe_time+e.strikes*Score.FOLLOW+.56
			check(board._fx.tracks(self,[e],board._aim,pose).is_empty(),"stale track")
		_motion=false
		check(not board._cast.placement(self,current,stage[0],stage[1],[e]).player.has("points"),"trace in reduced motion")
		check(board._fx.tracks(self,[e],board._aim,pose).is_empty(),"rendering with motion off")
		_motion=true
		t=START

func _sword_page():
	# First use of each card. No quill, stamp or stagger has been prepared.
	var words=["cut","parry","step","cut","lift","parry","thrust","parry",
		"cut","lift","lift","cut","step","step","lift","parry"]
	var hits=[1,0,0,1, 0,0,1,0, 5,1,0,2, 0,0,1,0]
	for i in 16:
		for plus in ["","+"]:
			var id="0_%02d"%[i+32]+plus
			var f=_start(0,8)
			f.s.hand[0]=id
			var e=_act(f,"play",0)
			check(e.posture==words[i],"wrong sword posture "+id)
			var expected=hits[i]+int(plus=="+" and i==9)
			check(f.s.impacts==expected and e.attack==(expected>0),"weapon disagrees with card "+id+" "+str(f.s.impacts))
			var current=f.view()
			var slots=board._character_positions(self,0,false,false,current)
			t=START+e.foe_time+.305
			var pose=board._cast.placement(self,current,slots[0],slots[1],[e])
			var cast=board._fx.tracks(self,[e],board._aim,pose)
			var strikes=cast.filter(func(line):return line.style=="blade")
			check(strikes.size()==expected,"wrong number of sword contacts "+id)
			for j in strikes.size():
				var at=e.foe_time+Score.FOLLOW*j
				check(_has(at) and absf(strikes[j].impact-(t-START-at))<.00001,"missing contact sound "+id)
			if i==8:check(strikes.all(func(line):return line.form==line.hit%2),"陨星急雨 lost an alternating sweep")
			if i==11:check(strikes.size()==expected and strikes[0].form==0 and strikes[1].form==1,"分海 lost the return stroke")
			if i==14:check(f.s.flashes==0 and f.s.weak==0 and f.s.feather==0 and e.strikes==1,"破笼 invented an opening chase")
			for step in 28:
				t=START+.018*step
				var body=board._cast.placement(self,current,slots[0],slots[1],[e]).player
				var palm=Rig.mark(body.box,Rig.HAND[0])
				check(body.grip.distance_to(body.tool*palm)<.01 and body.tip.x>body.heart.x,"detached grip "+id)
				var foot=body.knee*Rig.mark(body.box,Rig.BOOT[0])
				check(foot.y<=board._cast.hero_floor(portrait)+1.,"sword step below deck "+id)
			t=START
	for plus in ["","+"]:
		var cage=_start(0,11)
		cage.s.feather=2
		cage.s.hand[0]="0_46"+plus
		var energy=cage.s.energy
		var release=_act(cage,"play",0)
		check(release.posture=="lift" and release.strikes==1 and cage.s.flashes==0,"破笼 is a single strike")
		check(cage.s.energy==energy+1-book.card("0_46"+plus).cost and cage.s.feather==0,"破笼 earned energy")
		var finish=_start(0,8)
		finish.s.hand[0]="0_46"+plus
		finish.s.foe_hp=7
		var final_cut=_act(finish,"play",0)
		check(finish.s.outcome=="win" and final_cut.strikes==1,"破笼 continued after knockout")
		var bridge=_start(0,11)
		bridge.s.hand[0]="0_00"
		bridge.s.hand[1]="0_01"
		bridge.s.hand[2]="0_34"+plus
		_act(bridge,"play",0)
		_act(bridge,"play",0)
		var health=bridge.s.hp
		var leap=_act(bridge,"play",0)
		check(leap.posture=="step" and leap.attack and bridge.s.hp==health and bridge.s.echo_suit==1 and bridge.s.flashes==1,"断桥诀 cost and stamp")
	var short=_start(0,8)
	short.s.hand[0]="0_40"
	short.s.foe_hp=7
	var last=_act(short,"play",0)
	check(last.strikes==2 and short.s.outcome=="win","陨星急雨 continued after knockout")
	check(not _has(last.foe_time+Score.FOLLOW*4),"phantom fifth note")
	# Yesterday's Express needs blade / another suit / blade. Use both
	# zero-cost openers to test the real six contacts with three energy.
	var alone=_start(0,8)
	alone.s.hand[0]="0_59"
	_act(alone,"play",0)
	check(alone.s.repeat==0,"昨日急递在起手凭空追击")
	var extra=_start(0,8)
	extra.s.hand=["0_22","0_06","0_59","0_40"]
	for i in 3:_act(extra,"play",0)
	check(extra.s.repeat==1 and extra.s.energy==2,"昨日急递折返后没有留下多段攻击")
	var extended=_act(extra,"play",0)
	check(extended.strikes==6 and _has(extended.foe_time+Score.FOLLOW*5,"impact3"),"lost repeated fifth sweep")
	for feather in [0,1]:
		for hurt in [false,true]:
			for plus in ["","+"]:
				var line=_start(0,8)
				line.s.hand[0]="0_37"+plus
				line.s.hurt=hurt
				line.s.feather=feather
				var defense=_act(line,"play",0)
				check(defense.posture=="parry" and defense.shield>0,"牵红线 lost the guard")
				check(line.s.impacts==feather and defense.attack==bool(feather),"wrong number of counters")
				check(line.s.feather==(feather if plus!="" else 0),"牵红线升级后只查羽、不消耗")

func _reach():
	# Compare a genuine close-range attack with a ranged one in the same
	# framing, without advancing a keeper or moving any input rectangle.
	for id in [0,1,7,9,11,16,34]:
		var f=_start(0,id)
		var before=f.view()
		var boxes=board._character_positions(self,0,book.is_boss(id),id==34,before)
		var home=board._cast.placement(self,before,boxes[0],boxes[1],[]).target
		var e=_act(f,"end",-1)
		t=START+Score.FOE_HIT
		var poses=board._cast.placement(self,before,boxes[0],boxes[1],[e])
		var tip=poses.target.fire
		if id in [0,7,9,34]:
			check(poses.target.get("melee",false) and tip.x>poses.player.tip.x,"stepped into the courier")
			check(tip.x-poses.player.tip.x<128.,"failed to reach courier")
			check(tip.is_equal_approx(poses.target.root*Rig.mark(poses.target.box,poses.target.local)),"detached jaw or pincer")
		else:
			check(not poses.target.get("melee",false) and home.body.distance_to(poses.target.body)<130.,"ranged attack charged")
		t=START+.84
		var returned=board._cast.placement(self,before,boxes[0],boxes[1],[e]).target
		check(home.body.distance_to(returned.body)<30.,"charge did not return")
		t=START
	var watch=_start(1,0)
	watch.s.hand[0]="1_02"
	watch.s.cargo=2
	var lamp=_act(watch,"play",0)
	t=START+Score.FIRST*.72
	var scene=watch.view()
	var field=board._character_positions(self,0,false,false,scene)
	var frame=board._cast.placement(self,scene,field[0],field[1],[lamp])
	var order=board._fx.tracks(self,[lamp],board._aim,frame)
	var point=frame.player.lantern*Rig.mark(frame.player.box,Vector2(42,177))
	check(order.any(func(line):return line.style=="charge" and line.grip==frame.player.hook and line.points[-1]==point and line.tip==point),"值夜 light left the lantern")
	check(order.any(func(line):return line.style=="ward" and line.tip==frame.player.tip),"值夜 lost wheel guard")
	t=START

func _guards(legacy:bool):
	# Each source spends the same shared shield in contact order.
	for guard in [0,3,90]:
		var f=_start(1,30,true,legacy)
		check(f.s.rules==(6 if legacy else 7),"wrong rules for cover check")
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
			var through=0
			check(voice.pierced==through,"piercing applied to the wrong actor")
			left=maxi(0,left-voice.hits*voice.power+through)
			loss+=voice.loss
			if voice.hits>0:
				active+=1
				check(_has(Score.FOE_HIT+offset-Rig.FLIGHT),"unvoiced launch")
				if voice.reply>0:
					check(is_equal_approx(voice.counter_time+offset,Score.REFLECT),"counter staggered incorrectly")
					check(_has(Score.REFLECT),"missing counter")
				if guard==90:check(voice.loss==through,"failed guard")
				if i==0 and guard==0:
					check(not Rig.stopped(voice,0) and not Rig.cracked(voice,0),"zero shield reported as shield impact")
					check(not _has(Score.FOE_HIT,"shield") and not _has(Score.FOE_HIT,"guardbreak"),"uncovered hit played a block")
					check(_has(Score.FOE_HIT,"impact") or _has(Score.FOE_HIT,"heavy"),"missing direct hit cue")
					check(is_equal_approx(e.hero_impact,Score.FOE_HIT),"injury delayed")
				if i==0 and guard==90:
					check(Rig.stopped(voice,0) and _has(Score.FOE_HIT,"shield"),"fully shielded hit not heard")
				if i==0 and guard==3:
					check(Rig.cracked(voice,0) and _has(Score.FOE_HIT,"guardbreak"),"split did not crack")
					check(is_equal_approx(e.hero_impact,Score.FOE_HIT+.036),"wound before broken armor")
		check(active>=2,"not a mixed formation")
		check(loss==-e.hp,"inconsistent damage")
		if guard==0:
			var total=0
			for pulse in e.received:total+=pulse.loss
			check(total==loss and e.received.size()>=2,"lost group damage")
func _formation():
	for old in [true,false]:_guards(old)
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
	var final_hit=part.hit_time+Score.FOLLOW
	check(part.gauges[1].size()==2 and is_equal_approx(part.gauges[1].back().at,final_hit),"two 7-point hits")
	check(is_equal_approx(part.changes[0].beat,final_hit),"shatter on wrong strike")
	check(not _has(part.hit_time+.045,"shards") and _has(final_hit+.045,"shards"),"part shards off cue")
	check(not _has(final_hit+.045,"guardbreak"),"part sounded like a shield")
	check(board._fx.falling(part,final_hit+.045,1) and not board._fx.falling(part,.75,1),"part removed before break")

func _initialize():
	for tall in [false,true]:
		portrait=tall
		w=900 if tall else 1600
		_heroes()
		_visitors()
		_cards()
		_instruments()
		_sword_page()
		_reach()
		_formation()
	print("Motion review: %d real actions, %d checks, %d failures."%[plays,checks,failures])
	quit(int(failures>0))
