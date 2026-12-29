extends SceneTree
## 回合边界校样。直接指定手牌、护盾与本管余量，独立于自然航程的战损统计。
const Fight=preload("res://scripts/stage_fight.gd")
const Book=preload("res://scripts/book.gd")
const Life=preload("res://scripts/boss_life.gd")
const Board=preload("res://scripts/battle_view.gd")
const Seal=preload("res://scripts/day_seal.gd")
var book=Book.new()
var errors=0
var count=0

func check(ok:bool,reason:String):
	count+=1
	if ok:return
	errors+=1
	if errors<18:printerr("FAIL ",reason)

func opening(id:int,who:int=0):
	var f=Fight.new()
	var hp=book.hero(who).hp
	var run={"hero":who,"chapter":1,"rules":7,"difficulty":1,"relics":[14],"hp":hp,"max_hp":hp,
		"deck":book.starter(who),"wins":3,"map_id":0,"tactics":true}
	if id==Seal.ID:
		run.merge({"chapter":4,"difficulty":5,"map_id":6,"path":[2,1,0]},true)
	f.start(run,id,false,87034+id)
	return f

func twin(f):
	var copy=Fight.new()
	var ok=copy.load_data(JSON.parse_string(JSON.stringify(f.save_data())))
	check(ok and copy.s==f.s and copy.view()==f.view(),"reload "+str(f.s.enemy)+" phase "+str(f.s.phase))
	return copy if ok else f

func split(id:int):
	var f=opening(id)
	var promised=f.s.foe_max
	var used=0
	var label="keeper "+str(id)
	for step in range(1,Life.count(f.s)):
		var s=f.s
		var bar=f.view().life_bar
		used+=bar.cap
		check(bar.cap==bar.health and bar.cap>0 and not bar.down and s.phase==step,label+" fresh")
		s.hand=["0_03","0_02","0_01","0_00"]
		s.foe_hp=bar.reserve+4
		s.foe_block=2
		s.ward=0
		s.stamps=[1,2]
		s.resource=3
		s.energy=4
		s.energy_capacity=4
		s.repeat=3
		if id==Seal.ID:s.kept_suits=Seal.remaining(s.hand,book)
		f._previews.clear()
		var old=f.save_data()
		var w=f.outlook(0,0)
		check(w.get("knockdown",false) and w.loss==4 and w.armor==2 and w.damage==6,label+" overkill capped")
		check("击倒" not in w.text and "倒地" in w.text and old==f.s,label+" inspect without cost")
		var before=f.view()
		f.start_contacts(false)
		check(f.play(0),label+" play")
		var contacts=f.take_contacts()
		var down=f.view()
		check(down.life_bar.health==0 and down.life_bar.down and down.foe_hp==bar.reserve and down.phase==step,label+" sealed")
		check(s.bonus_gold==0 and s.outcome=="" and s.impacts==2 and down.incoming==0,label+" no on-kill")
		check(down.hits==0 and down.per_hit==0 and down.intent=="倒地" and down.threat.is_empty(),label+" no attack")
		var board=Board.new()
		board.feedback(before,down,"play",2.,0,contacts)
		check(board.departures.lanes.is_empty() and board.collapse.start>2.,label+" fall, not final exit")
		f=twin(f)
		var prior=f.view()
		var hp=f.s.hp
		var parts=f.s.sides.duplicate(true)
		var result=f.outlook(0)
		check(result.locked and result.damage==0 and result.loss==0,label+" zero followup")
		check(f.play(0) and f.s.foe_hp==bar.reserve and f.s.bonus_gold==0,label+" cannot damage reserve")
		if not parts.is_empty():
			f._damage(1000,true,1)
			check(parts==f.s.sides,label+" sleeping parts cannot be hit")
		check(f.play(0) and f.s.block>0,label+" can prepare")
		var copy=twin(f)
		var pending=f.view()
		check(f.end_turn() and copy.end_turn() and copy.save_data()==f.save_data(),label+" deterministic end")
		check(f.s.phase==step+1 and f.s.pturn==1 and f.s.hp==hp and f.s.turn==prior.turn+1,label+" next round only")
		check(f.s.last_attack.hits==0 and f.s.last_attack.loss==0 and f.s.last_attack.actions.is_empty(),label+" cancelled strike")
		var ready=f.view()
		check(ready.life_bar.health==ready.life_bar.cap and not ready.life_bar.down and ready.foe_hp==bar.reserve,label+" new bar at full")
		board.feedback(pending,ready,"end",2.08)
		check(board._curtain._starts>=board.collapse.start+board.collapse.SPAN,label+" quick end still lets fall land")
		f=twin(f)
	used+=f.view().life_bar.cap
	check(used==promised,label+" total unchanged")
	var last=f.view()
	f._damage(9000,true,0)
	check(f.s.outcome=="win" and f.s.foe_hp==0 and f.s.bonus_gold==5,label+" rewards after last bar")
	var board=Board.new()
	board.feedback(last,f.view(),"play",9.,0)
	check(board.departures.lanes.has(0) and board.collapse.start<0,label+" final exit")
	f._damage(40,true,0)
	check(f.s.bonus_gold==5,label+" once")

func indirect():
	var f=opening(11,2)
	f.s.foe_hp=Life.reserve(f.s)+2
	f.s.resource=30
	f.s.hand=["2_03"]
	var prior=f.view()
	check(prior.incoming==0 and f.end_turn(),"ink cancels a move")
	check(f.s.last_attack.ink==2 and f.s.last_attack.hits==0 and not f.s.last_attack.ink_kill and f.s.phase==2,"ink lands at gate")
	var board=Board.new()
	board.feedback(prior,f.view(),"end",3.)
	check(board.collapse.start>=3. and board._curtain._starts>board.collapse.start+.65,"ink lands first")
	var g=opening(12,1)
	g.s.resource=20
	g.s.foe_block=0
	g.s.foe_hp=Life.reserve(g.s)+1
	g.s.block=80
	var hits=g._receive_hits(6,4,0)
	check(hits.count==1 and hits.counter==1 and Life.down(g.s) and g.s.block==74,"thorns stop remaining strikes")
	var h=opening(15,0)
	h._damage(999,true,0)
	h.end_turn()
	h.s.stars=2
	h.s.hand=[]
	check(h.Reply.recover(h.s)==0,"siphon cannot fill an earlier bar")
	h.s.foe_hp-=3
	check(h.Reply.recover(h.s)==3,"siphon stops at new cap")
	var v=opening(0)
	check(not v.view().has("life_bar"),"no change to a patrol")
	v._damage(999,true)
	check(v.s.outcome=="win","direct kill still works")
	var old=opening(14)
	var d=old.save_data()
	d.foe_hp=1
	check(old.load_data(d) and old.view().life_bar.down and old.end_turn() and old.s.phase==2 and old.s.foe_hp==Life.ceiling_hp(old.s),"old pending switch becomes a whole bar")

class InkProbe:
	var marks=0
	var sounds=0
	func line(_a,_b,_tint,_size):marks+=1
	func poly(_points,_color):marks+=1
	func sound(_id,_db,_speed,_pan):sounds+=1

func landing_once():
	var fall=preload("res://scripts/keeper_fall.gd").new()
	var brush=InkProbe.new()
	var frame={"impact_on_deck":Vector2(1200,560),"box":Rect2(1000,160,400,400)}
	fall.foe=14
	fall.start=1.
	fall.dust(brush,frame,fall.CONTACT+.01)
	fall.dust(brush,frame,fall.CONTACT+.05)
	check(brush.marks>0 and brush.sounds==1,"one impact per landing")
	brush.marks=0
	fall.dust(brush,frame,1.)
	fall.clear()
	fall.dust(brush,frame,fall.SPAN)
	check(brush.marks==0 and brush.sounds==1,"no frozen dust or sound on restore")

func _initialize():
	landing_once()
	for id in range(11,17)+range(100,113):split(id)
	indirect()
	print("Keeper health | ",count," checks, ",errors," failures")
	quit(int(errors>0))
