extends RefCounted
const Life=preload("res://scripts/boss_life.gd")
## Phase two changes one decision. No hidden roll and no check of the deck's
## origin. The table, prediction, actual contact and handoff use the same test.
const Form=preload("res://scripts/formation.gd")
const WAX=7
const RETURN_FIRE=5
const TITLES=["护盾","追击","锁牌","少抽","治疗","反击"]
const HELP=[
	"首张若打出潮牌或星牌，敌人立即获得%d点护盾。"%WAX,
	"最后两张牌花色不同，少受1次攻击。",
	"本轮连出同色牌且没集戳，下轮锁住费用最高的1张牌。",
	"出牌张数和上轮相同，下轮少抽1张。上轮出了%d张。",
	"手牌少于2张（湿信不算），敌人每留1星恢复6点生命，最多12点。",
	"本轮首次触鳞后，敌人立即反击，造成%d点伤害。"%RETURN_FIRE]
const PART=["护门钳","金翎冠","青面具","时针","胃骨","龙珠"]

static func family(s:Dictionary)->int:
	if s.get("rules",6)!=7 or s.get("old_course",false) or s.get("phase",1)!=2 or s.get("foe_hp",0)<=0:return -1
	var base=int(s.get("base_enemy",-1))
	if base not in range(11,17) or s.enemy==112 or Form.broken(s,2):return -1
	if base==12 and s.plan[3]!="flap":return -1
	if base==14 and not s.get("last_attack",{}).has("rhythm"):return -1
	return base-11

static func active(s:Dictionary)->bool:
	match family(s):
		0:return s.played==0
		1:return s.played_colors.size()<2 or s.played_colors[-1]==s.played_colors[-2]
		2:
			if s.combos>0:return false
			for i in range(1,s.played_colors.size()):
				if s.played_colors[i]==s.played_colors[i-1]:return true
		3:return s.played==s.last_attack.rhythm
		4:return s.stars>0 and s.hand.size()-s.hand.count("wet")<2 and s.foe_hp<Life.ceiling_hp(s)
		5:return not s.get("scorched",false)
	return false

static func notice(s:Dictionary)->Dictionary:
	var i=family(s)
	if i<0:return {}
	var body=HELP[i]%s.last_attack.rhythm if i==3 else HELP[i]
	if s.enemy in range(11,17) and not (i==1 and Form.broken(s,1)):body+="击破"+PART[i]+"可免。"
	var trigger=active(s)
	if not trigger and i in [0,5]:return {}
	var tag=["首张用刃","末两张异色","集戳解锁","别再出%d张"%s.last_attack.get("rhythm",0),"留两张牌","首次触鳞反击"][i]
	if i==2 and not trigger:tag="连出同色会锁牌" if s.combos==0 else "不会锁牌"
	if i==4 and s.stars==0:tag="胃星已清"
	return {"title":TITLES[i],"short":tag,"rule":body,"pending":trigger}

static func after_card(f,color:int,was:int)->String:
	var s=f.s
	if s.outcome!="":return ""
	match family(s):
		0:
			if s.played==1 and color!=0:
				s.foe_block+=WAX
				return "护盾+%d"%WAX
		5:
			if s.scales>was and not s.get("scorched",false):
				s.scorched=true
				f._injury(RETURN_FIRE)
				return "反击%d伤"%RETURN_FIRE
	return ""

static func recover(s:Dictionary)->int:
	if family(s)!=4 or not active(s):return 0
	return mini(mini(s.stars,2)*6,Life.ceiling_hp(s)-s.foe_hp)

static func valid(s:Dictionary)->bool:
	var prior=s.last_attack
	if s.has("scorched") and (s.scorched!=true or s.base_enemy!=16 or s.phase!=2 or s.played<1):return false
	if prior.has("rhythm") and (s.base_enemy!=14 or not prior.rhythm is int or prior.rhythm<0 or prior.rhythm>s.total_played):return false
	if prior.has("silk") and (s.base_enemy!=13 or s.phase!=2 or prior.silk!=true):return false
	return true
