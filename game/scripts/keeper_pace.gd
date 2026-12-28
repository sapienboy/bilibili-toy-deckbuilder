extends RefCounted
const Tune=preload("res://scripts/tuning.gd")
## 守门人只在实战中亮出后手。旧档没有补摆记录时，照原来排好的招式打完这一轮。
const Form=preload("res://scripts/formation.gd")
const Reply=preload("res://scripts/keeper_reply.gd")

static func enabled(s:Dictionary)->bool:
	return s.get("rules",6)==7 and not s.get("old_course",false) and s.get("enemy",-1) in [12,14,101]

static func armed(s:Dictionary)->bool:
	return enabled(s) and (s.enemy==101 or (s.enemy==12 and Form.broken(s,1) and not Form.broken(s,2)))

static func sequence(s:Dictionary,phase:int,step:int,moves:Array)->Array:
	if phase!=2 or not enabled(s):return []
	# Pick the move before the next hand arrives. Late damage can break
	# the crest afterwards, reducing hits without changing the move on load.
	var active=armed(s)
	if s.get("phase")==phase and s.get("pturn")==step:active=s.get("last_attack",{}).get("second_order",false)
	if not active:return []
	if s.enemy==12:
		return Tune.move(12,-2,0,[11,3,0,"flap"],"第二幕 · 扫翼") if step%2==1 else moves[0]
	if s.enemy==101:return Tune.move(101,2,0,[12,3,0,"claw"],"钳击") if step%2==1 else moves[0]
	return []

static func owed(s:Dictionary)->bool:
	return enabled(s) and s.enemy==14 and s.get("last_attack",{}).get("rewind",false)

static func winds(s:Dictionary)->bool:
	# A return swing never books another. Breaking the pendulum still
	# removes overload. Breaking the hand cancels even a pending swing.
	return enabled(s) and s.enemy==14 and Form.broken(s,1) and not Form.broken(s,2) and not owed(s) and not Form.clock_met(s)

static func sweep(s:Dictionary)->bool:
	return s.enemy==12 and s.phase==2 and s.pturn%2==1 and s.plan[3]=="flap"

static func live(s:Dictionary)->Array:
	var move=s.plan
	if not enabled(s) and s.get("enemy",-1) not in [102,103]:return move
	var hits=move[1]
	if s.get("base_enemy",-1)==12 and Reply.active(s):hits+=1
	if sweep(s) and Form.broken(s,2):hits=1
	elif s.enemy==101 and s.phase==2 and move[3]=="claw" and s.hand.size()>=3:hits=1
	elif owed(s) and not Form.broken(s,2) and not Form.clock_met(s):hits=2
	return move if hits==move[1] else [move[0],hits,move[2],move[3]]

static func at_contact(s:Dictionary,book)->Dictionary:
	# Ink hits the chosen part before the keeper strikes. Work only on
	# that certain break, and never replace the actual HP display.
	if s.hero!=2 or s.enemy not in [12,14] or not enabled(s) or s.target not in [1,2]:return s
	var hp=Form.hp(s,s.target)
	if hp<=0 or s.resource<=0 or s.resource+(3 if s.get("awakening",-1)==1 else 0)<hp:return s
	var look=s.duplicate(true)
	look.sides[s.target-1].hp=0
	Form.defeat(look,book,s.target)
	return look

static func hint(s:Dictionary,normal:String)->String:
	if not enabled(s):return normal
	if sweep(s):
		if Form.broken(s,2):return "金翎冠已破，刃羽只扫一次。"
		return "刃羽连扫三次。击破金翎冠后只扫一次，少3伤。"
	if s.enemy==101 and s.phase==2 and s.plan[3]=="claw":
		return "收手时至少留3张牌，三击减为一击。手里有%d张。"%s.hand.size()
	if s.enemy==14 and not Form.broken(s,2):
		if owed(s):return "补摆两次。恰好出3张减10攻，免第二击。折断时针也免第二击。已出%d张。"%s.played
		if Form.broken(s,1):return normal+"错过刻度，下轮补摆。"
	if s.enemy==12 and s.phase==1 and Form.broken(s,1) and not Form.broken(s,2):
		return normal+"金翎冠还在，换幕后先扫三次。"
	return normal

static func forecast(s:Dictionary,phase:int,step:int,move:Array,normal:String)->String:
	if not enabled(s):return normal
	if winds(s):return "补摆，恰好出3张或折断时针可免第二击"
	if phase==2:
		if s.enemy==12 and step%2==1 and move[3]=="flap":return "连扫三次，破冠只扫一次"
		if s.enemy==101 and move[3]=="claw":return "留3张只受一击"
	return normal
