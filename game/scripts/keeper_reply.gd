extends RefCounted
## Phase two changes one decision. No hidden roll and no check of the deck's
## origin. The table, prediction, actual contact and handoff use the same test.
const Form=preload("res://scripts/formation.gd")
const WAX=7
const RETURN_FIRE=5
const TITLES=["合钳","追风","牵线","回拨","汲潮","烫鳞"]
const HELP=[
	"首张牌不是刃，出完主敌补%d盾。"%WAX,
	"刃羽多扫一次。收手前最后两张异色，免去这次追击。",
	"连出同色牌后，收手前若没集戳，下轮锁住最贵的一张牌。",
	"出牌张数和上轮相同，下轮少抽1张。上轮出了%d张。",
	"收手时少于2张实牌，主敌每留1星回6生命，最多回12。",
	"每轮首次触鳞，出完这张牌立刻反击%d伤，护盾可挡。"%RETURN_FIRE]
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
		4:return s.stars>0 and s.hand.size()-s.hand.count("wet")<2 and s.foe_hp<s.foe_max
		5:return not s.get("scorched",false)
	return false

static func notice(s:Dictionary)->Dictionary:
	var i=family(s)
	if i<0:return {}
	var body=HELP[i]%s.last_attack.rhythm if i==3 else HELP[i]
	if s.enemy in range(11,17):body+="破"+PART[i]+"可免。"
	var trigger=active(s)
	if not trigger and i in [0,5]:return {}
	var tag=["首张用刃","末两张异色","集戳解线","别再出%d张"%s.last_attack.get("rhythm",0),"留两张牌","首次触鳞反击"][i]
	if i==2 and not trigger:tag="连出同色牵线" if s.combos==0 else "丝线已解"
	if i==4 and s.stars==0:tag="胃星已清"
	return {"title":TITLES[i],"short":tag,"rule":body,"pending":trigger}

static func after_card(f,color:int,was:int)->String:
	var s=f.s
	if s.outcome!="":return ""
	match family(s):
		0:
			if s.played==1 and color!=0:
				s.foe_block+=WAX
				return "合钳补%d盾"%WAX
		5:
			if s.scales>was and not s.get("scorched",false):
				s.scorched=true
				f._injury(RETURN_FIRE)
				return "烫鳞反击%d"%RETURN_FIRE
	return ""

static func recover(s:Dictionary)->int:
	if family(s)!=4 or not active(s):return 0
	return mini(mini(s.stars,2)*6,s.foe_max-s.foe_hp)

static func valid(s:Dictionary)->bool:
	var prior=s.last_attack
	if s.has("scorched") and (s.scorched!=true or s.base_enemy!=16 or s.phase!=2 or s.played<1):return false
	if prior.has("rhythm") and (s.base_enemy!=14 or not prior.rhythm is int or prior.rhythm<0 or prior.rhythm>s.total_played):return false
	if prior.has("silk") and (s.base_enemy!=13 or s.phase!=2 or prior.silk!=true):return false
	return true
