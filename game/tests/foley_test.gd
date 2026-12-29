extends SceneTree
## 听点验收。固定牌序、护盾和能量只为触发指定的声音，不计入战斗平衡。
## 经 StageFight → BattleView → Score 走正式结算，不能改变快照、随机数或存档。
const Maps=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/stage_fight.gd")
const Board=preload("res://scripts/battle_view.gd")
const Score=preload("res://scripts/score.gd")
const Drop=preload("res://scripts/keeper_fall.gd")
const Main=preload("res://scripts/main.gd")
var book=preload("res://scripts/book.gd").new()
var score=Score.new()
var seen={}
var checks=0
var errors=0
var stamp=0.

func check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",why)
	return ok

func hand(h:int,cards:Array,id:int=0,guard:int=0):
	var v=Maps.new()
	v.start(h,1,72020+id*15+h)
	v.d.wins=1
	v.d.map_id=0
	v.d.relics=[]
	v._battle(id,false)
	var f=Fight.new()
	f.start(v.d,id,false,v.d.page.battle_seed)
	f.s.hand=[]
	for idx in cards:f.s.hand.append("%d_%02d"%[h,idx])
	f.s.energy=5
	f.s.energy_capacity=5
	f.s.foe_block=guard
	f._previews.clear()
	return f

func move(f,index:int=0)->Dictionary:
	var before=f.view().duplicate(true)
	var ending=index<0
	var action="end" if ending else "play"
	f.start_contacts(ending)
	var ok=f.end_turn() if ending else f.play(index)
	var contacts=f.take_contacts()
	if not check(ok,"test hand rejected "+str(before.hand)):return {}
	var after=f.view()
	if not f.seal_cue.is_empty():after.seal_cue=f.seal_cue.duplicate(true)
	var saved=f.save_data().duplicate(true)
	var board=Board.new()
	stamp+=1.7
	var cues=board.feedback(before,after,action,stamp,index,contacts)
	check(not board._events.back().has("audio_cues"),"mixer retained by visual queue")
	var notes=score._notes(self,before,after,action,index,cues)
	check(saved==f.save_data(),"audio changed a battle save")
	var times={}
	for n in notes:
		if not times.has(n.key):times[n.key]=[]
		times[n.key].append(n.at)
		seen[n.key]=true
		check(n.key in Score.ATTACK_MS and score._resolve(n.key)==n.key,"fallback "+n.key)
	return {"old":before,"now":after,"cues":cues,"notes":notes,"times":times}

func at(r:Dictionary,k:String,expected:float):
	var t=r.times.get(k,[])
	check(t.size()==1 and absf(t[0]-expected)<.0003,k+" at "+str(expected)+" got "+str(t))

func impacts():
	var hit=move(hand(0,[3,1,2,3,1],11,7))
	at(hit,"parry",.16)
	at(hit,"guardbreak",.225)
	at(hit,"slash",.261)
	check(hit.cues.strikes.size()==2 and hit.cues.strikes[1].cracked,"missing broken shield")
	var soft=move(hand(0,[0,1,2,3,1],11,60))
	at(soft,"parry",.16)
	check(not soft.times.has("blade") and not soft.times.has("guardbreak"),"covered hit sounded fatal")
	var unguarded=move(hand(0,[0,1,2,3,1]))
	at(unguarded,"blade",.16)
	check(not unguarded.times.has("parry"),"deflect without shield")
	var crane=hand(0,[0,1,2,3,1],1)
	crane.s.block=1
	var returned=move(crane,-1)
	var hits=returned.cues.received
	if not check(hits.size()==2,"two crane hits required"):return
	var gap=hits[Vector2i(0,0)]
	at(returned,"guardbreak",gap.guard)
	at(returned,"impact",gap.wound)
	check(absf(gap.wound-gap.guard-.036)<.0001,"player wound timing")
	at(returned,"impact2",hits[Vector2i(0,1)].wound)
	at(returned,"draw",returned.cues.reveal+.032)
	check(returned.cues.reveal>=hits[Vector2i(0,1)].wound-.0001,"hand before enemy attack")
	var steel=hand(0,[0,1,2,3,1],1)
	steel.s.block=90
	var safe=move(steel,-1)
	check(safe.times.get("shield",[]).size()==2 and not safe.times.has("impact"),"blocked enemy sounded like injury")

func seals():
	for h in 4:
		var f=hand(h,[[0,1,2,3,1],[0,1,2,3,1],[1,2,0,3,1],[2,0,1,3,1]][h])
		var one=move(f)
		var two=move(f)
		var three=move(f)
		var name=Score.IMPRINTS[h]
		check(not one.times.has(name) and not two.times.has(name),"early signature "+name)
		at(three,name,Score.IMPRINT)
		check(three.now.art_count==1 and three.now.seal_cue.colors.size()==3,"wrong seal")
		check(three.notes.filter(func(n):return n.key in Score.IMPRINTS).size()==1,"doubled seal")
		match h:
			0:
				at(two,"recall",Score.FIRST+.058)
				check(not move(f).times.has("recall"),"stale blade recall")
			1:
				check(one.times.has("clapper"),"no cargo sound")
				check(three.cues.strikes.size()>0 and three.cues.strikes.all(func(s):return s.seal),"seal should deal this hit")
				check(not three.times.has("anchor"),"cannon hit sounded as a second anchor")
			2:
				var end=move(f,-1)
				at(end,"silt",.07)
				check(not end.times.has("ink"),"ink damage sounded like another card")
			3:check(not three.times.has("draw"),"lucky already contains the returning coin")

func hazards():
	# 即将施加和真正生效要分清。着火用轻的引火声，烧掉才给整声。
	var base={"last_attack":{},"hand":["0_01","0_00","0_02","0_03"]}
	for job in [[{"sealed":2},"lock",.53],[{"fragile":1},"fracture",.469],
			[{"weakened":1},"wane",.456],[{"hand":["wet"]},"snag",.467],
			[{"kindled":1,"threat":{"pending":true}},"burn",.491],
			[{"last_attack":{"burned":1}},"burn",.24],[{"kindled":1,"threat":{"pending":false}},"",0.]]:
		var now=base.duplicate(true)
		now.merge(job[0],true)
		var notes=[]
		score._hand_status(notes,now,.4,.58)
		if job[1]=="":check(notes.is_empty(),"cancelled ignition played")
		else:
			check(notes.size()==1 and notes[0].key==job[1] and absf(notes[0].at-job[2])<.0001,"wrong status "+str(job[1]))
			if not notes.is_empty() and job[1]=="burn":check((notes[0].db < -10.)==now.has("kindled"),"ignition and destruction confused")
	var latched=hand(0,[0,1,2,3,1])
	latched.s.sealed=4
	check(not move(latched).times.has("unlock"),"opened without stamp")
	move(latched)
	check(move(latched).times.has("unlock"),"full stamp did not open lock")

class LandingProbe:
	var sounds=[]
	func line(_a,_b,_c,_width):pass
	func poly(_coords,_color):pass
	func sound(k,_db,_rate,_pan):sounds.append(k)

func landings():
	var frame={"impact_on_deck":Vector2(1190,525),"box":Rect2(950,120,478,420)}
	var all={}
	for zone in 6:
		for id in book.boss_pool(zone):
			var brush=LandingProbe.new()
			var fall=Drop.new()
			fall.foe=id
			fall.start=0.
			fall.dust(brush,frame,fall.CONTACT-.008)
			check(brush.sounds.is_empty(),"early landing")
			fall.dust(brush,frame,fall.CONTACT+.008)
			fall.dust(brush,frame,fall.CONTACT+.047)
			check(brush.sounds==[Drop.LANDING[zone]],"landing count or material "+str(id))
			all[Drop.LANDING[zone]]=true
			fall.clear()
			fall.dust(brush,frame,fall.CONTACT+.011)
			check(brush.sounds.size()==1,"landing after restore")
	check(all.size()==6,"one fall material per region")

func _initialize():
	for key in Score.ATTACK_MS:
		var clip=load("res://assets/audio/"+key+".ogg")
		check(clip is AudioStreamOggVorbis and not clip.loop,"one shot missing or looping "+key)
	for key in Main.ALTERNATES:
		var variations={}
		for k in Main.ALTERNATES[key]:variations[k]=true
		check(variations.size()==3 and variations.keys().all(func(k):return k in Score.ATTACK_MS),"missing alternatives "+key)
	impacts()
	seals()
	hazards()
	landings()
	print("Foley | ",checks," checks | ",errors," errors | ",Score.ATTACK_MS.size()-1," calibrated effects")
	quit(int(errors>0))
