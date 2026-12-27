extends RefCounted
## 覆海的领队招式。只记实打的牌，不消耗邮戳，也不改手牌或能量。
const Roster=preload("res://scripts/menagerie.gd")
const SIGNATURES={3:"drain",5:"bind",4:"buff",29:"flame",6:"wipe",25:"crumb"}

# 这些招式轮优先看敌人自己的本事。其他轮次仍走本海域的规则。
static func _special(s:Dictionary)->bool:
	return SIGNATURES.get(s.enemy,"")==s.plan[3]

static func douse(s:Dictionary)->bool:
	if s.get("difficulty",0)==5 and s.enemy==29:return s.art_used or s.combos>0
	return s.heavy_count>0

static func keep_stamps(s:Dictionary)->bool:
	if s.get("difficulty",0)!=5 or s.enemy!=6:return false
	if s.stamps.size()==2 and s.stamps[0]==s.stamps[1]:return true
	return s.team_zone>=0 and s.sides.any(func(ally):return ally.hp==0)

static func signature(s:Dictionary)->String:
	if s.get("difficulty",0)!=5 or s.foe_hp<=0:return ""
	if not _special(s):
		if s.enemy==29:return "下轮吹焰，战技或集戳可减6攻。"
		return ""
	match s.enemy:
		3:
			var shield="首张牌打完有盾，得4截击。" if s.played==0 else ("已得4截击。" if s.master.reward else "")
			return shield+"麻痹若使你失血，下轮少1能。"
		5:
			if s.impacts>=2:return "线已剪断，封线失效。"
			return "再命中%d次可打断封线。封线若使你失血，下轮少抽2张。"%(2-s.impacts)
		4:
			if s.get("patrol",false):return "" # 后段磨刃和破绽一并由 EnemyOrders 说明。
			if s.heavy_count>0:return "磨刃已断，剑鱼本轮露出破绽。"
			return "单张牌达到2费，剑鱼露出破绽，否则它永久加1攻。"
		29:return "火已扇回，吹焰减6攻。" if douse(s) else "用战技或集齐三戳，吹焰减6攻。"
		6:
			var other="或击倒搭档" if s.team_zone>=0 else ""
			return ("当前可保留残戳。" if keep_stamps(s) and not s.stamps.is_empty() else "")+"留两枚同色戳"+other+"，可免抹印。"
		25:
			if s.stamps.size()==1:return "只留1戳，幼鳐吞戳后不攻击。"
			return "留1戳只吞戳不攻击。留2戳则加6攻并吞戳。"
	return ""

static func begin(s:Dictionary):
	if s.get("difficulty",0)!=5:return
	s.master={"previous":s.get("played",0),"names":[],"hit":[],"guarded":0,"special":false,"reward":false}

static func _sea(id:int)->int:
	if Roster.boss(id):return Roster.base(id)-11
	if id>=30:return floori((id-30)/3.)
	for i in 6:
		if id in Roster.PATROLS[i]:return i
	return -1

static func _grade(s:Dictionary)->int:
	return s.phase+1 if Roster.boss(s.enemy) else int(s.elite)

static func stars(s:Dictionary,base:int)->int:
	if s.get("difficulty",0)!=5 or s.enemy not in [15,108,109]:return base
	if s.enemy==15 and not s.sides.is_empty() and s.sides[0].hp<=0:return base
	return mini(5,base+1)

static func arrive(s:Dictionary):
	if s.get("difficulty",0)!=5 or s.foe_hp<=0 or _special(s):return
	match _sea(s.enemy):
		0:s.foe_block+=3+_grade(s)
		4:
			if Roster.boss(s.enemy):s.stars=stars(s,s.stars)
			else:s.foe_block+=4+_grade(s)

static func valid(s:Dictionary)->bool:
	if s.get("difficulty",0)!=5:return true
	var m=s.get("master")
	if not m is Dictionary or not m.get("previous") is int or m.previous<0:return false
	if not m.get("names") is Array or not m.get("hit") is Array:return false
	if m.names.size()!=s.played or m.hit.size()!=s.played or s.played_colors.size()!=s.played:return false
	if not m.get("guarded") is int or m.guarded<0 or m.guarded>m.hit.count(true):return false
	if not m.get("special") is bool or not m.get("reward") is bool:return false
	for i in s.played:
		if not m.names[i] is String or m.names[i].is_empty() or not m.hit[i] is bool:return false
	return true

static func played(s:Dictionary,id:String,hit:bool):
	if s.get("difficulty",0)!=5:return
	s.master.names.append(id.trim_suffix("+"))
	s.master.hit.append(hit)
	if hit and s.block>0:s.master.guarded+=1
	_reward(s)

static func stamped(s:Dictionary,pure:bool,mixed:bool):
	if s.get("difficulty",0)!=5:return
	if pure or mixed:s.master.special=true
	if _sea(s.enemy)==4:_reward(s)

# 只在出牌、集戳的结算点兑现一次。多段、追斩和连招伤害计入同一张牌。
static func _reward(s:Dictionary):
	if s.foe_hp<=0 or s.outcome!="" or s.master.reward:return
	if _special(s):
		if s.enemy==3 and s.played==1 and s.block>0:
			s.cut+=4
			s.master.reward=true
		elif s.enemy==4 and s.heavy_count>0:
			s.open=maxi(1,s.open)
			s.master.reward=true
		return
	var sea=_sea(s.enemy)
	if sea not in [0,4,5] or not _safe(s,sea):return
	if sea==4 and Roster.boss(s.enemy) and s.stars==0:return
	s.master.reward=true
	if sea==5:
		s.open=maxi(1,s.open)
	elif sea==4 and Roster.boss(s.enemy):
		s.stars-=1
	else:
		s.cut+=2+_grade(s)

# 倒悬戏台认牌名，升级前后是同一张。钟庭只认张数，寄信和战技不算。
static func _makeup(s:Dictionary)->bool:
	# The makeup swing has one dial. Asking for a different count on the
	# same swing would make the two counters mutually exclusive.
	return s.enemy==14 and s.get("rules",6)==7 and not s.get("old_course",false) and s.get("last_attack",{}).get("rewind",false)

static func _safe(s:Dictionary,sea:int)->bool:
	var m=s.master
	var rank=_grade(s)
	var n=m.names.size()
	var hits=m.hit.count(true)
	match sea:
		0:return m.guarded>=(2 if rank==3 else 1) or hits>=(2 if rank==0 else 3)
		1:
			if n<2:return false
			if rank==0:return hits>0 and hits<n
			if rank==1:return hits>0 and not m.hit.back()
			return m.hit[-2]!=m.hit[-1] and m.hit[-2]==(rank==2)
		2:
			if n<2:return true
			if rank==0:return m.names[-2]!=m.names[-1]
			if rank==2:return m.names[0]!=m.names[-1]
			return m.names.count(m.names[-1])==1
		3:
			if _makeup(s):return true
			var last=m.previous
			if last==0:return true
			if n==0:return false
			if rank==0:return n!=last
			if rank==1:return n%2!=last%2
			if rank==2:return n>last if last<=2 else n<last
			return absi(n-last)==1
		4:return m.special or s.combos>=(1 if rank==0 else 2)
		5:
			if rank==0:return hits>=2 or s.impacts>=3
			if rank==1:return (n>=2 and m.hit[-1] and m.hit[-2]) or s.impacts>=4
			return hits>=rank or s.impacts>=rank+2
	return false

static func _extra(s:Dictionary)->int:
	# 追加伤害按原招段数平分。
	return floori((3+_grade(s))/float(maxi(1,s.plan[1])))

static func attack(s:Dictionary,damage:int)->int:
	if s.get("difficulty",0)!=5 or damage<=0 or s.foe_hp<=0:return damage
	if _special(s):
		if s.enemy==5 and s.impacts>=2:return 0
		if s.enemy==25 and s.stamps.size()==1:return 0
		return damage
	var sea=_sea(s.enemy)
	if sea in [0,4] or s.master.reward or _safe(s,sea):return damage
	return damage+_extra(s)

static func hint(s:Dictionary)->String:
	if s.get("difficulty",0)!=5 or s.foe_hp<=0 or _special(s):return ""
	var sea=_sea(s.enemy)
	var rank=_grade(s)
	var m=s.master
	var rule=""
	var name=""
	if s.plan[0]==0 and sea in [1,2,3]:return ""
	match sea:
		0:
			if m.reward:return "护箱已解，本轮已得%d截击。"%(2+rank)
			return "%d张牌带盾命中，或共%d张命中，得%d截击。"%[2 if rank==3 else 1,2 if rank==0 else 3,2+rank]
		1:
			name="收帆"
			rule=["命中与未命中牌各一张","先命中，末张不命中","末两张仅前一张命中","末两张仅后一张命中"][rank]
		2:
			if rank in [1,3]:return "借脸·末张若与本轮已出牌同名，每段+%d攻。换新牌名可解。"%_extra(s)
			rule="末两张同名" if rank==0 else "首尾两张同名"
			return "借脸·%s每段+%d攻，换名可解。"%[rule,_extra(s)]
		3:
			if _makeup(s):return ""
			name="回摆"
			if m.previous==0:return "回摆记下本轮张数。"
			var parity="打奇数张" if m.previous%2==0 else "打偶数张且不少于2张"
			var gap="多打或少打1张" if m.previous>1 else "打2张"
			var goal=["至少打1张且张数不同",parity,"多打" if m.previous<=2 else "打1至%d张"%(m.previous-1),gap][rank]
			rule="上轮%d张，本轮%s"%[m.previous,goal]
		4:
			var prize="多放一星" if rank>=2 else "得%d截击"%(2+rank)
			if m.reward:return "捞灯已成，"+prize+"。"
			if rank>=2 and not s.stars:return "胃中星已放完。"
			return ("集戳一次" if rank==0 else "三戳同色、三色各一或集满两组")+"，"+prize+"。"
		5:
			if m.reward:return "叩关已解，本轮后续牌击伤害增加一半。"
			name="叩关"
			rule=["2张牌命中或命中3次","连续2张命中或共命中4次","2张牌命中或命中4次","3张牌命中或命中5次"][rank]
			return "叩关每段+%d攻。%s可解，敌人露出破绽。"%[_extra(s),rule]
	if _safe(s,sea):return name+"已解。"+rule+"。"
	return name+"每段+%d攻。%s可解。"%[_extra(s),rule]
