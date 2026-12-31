extends RefCounted
const Tune=preload("res://scripts/tuning.gd")
## Stable target slots. Slot zero deliberately reads the original leader
## fields, so saves, commissions and every single-enemy rule have one owner.
const Menagerie=preload("res://scripts/menagerie.gd")
const Orders=preload("res://scripts/enemy_orders.gd")
const Trial=preload("res://scripts/sea_trials.gd")
const PARTS=[
	[["撞钟槌","禁钟鸣","破坏后所有钟鸣都会被打断。"],["护门钳","削钳击","每次钳击少造成3点伤害，钟甲减少4点。"]],
	[["疾风翼","削俯冲","打断俯冲所需的花色减少1种。"],["金翎冠","削刃羽","刃羽每次少造成3点伤害，突刺少造成4点。"]],
	[["红面具","免追击","即使没按顺序出牌，操丝也不再增加伤害。"],["青面具","免锁能","操丝不再扣除下轮能量，第二管只需对上1种花色。"]],
	[["钟摆","免过载","击断后，多出牌也不会让摆锤加攻。"],["时针","放宽刻度","比刻度多出或少出1张牌也算对准。"]],
	[["星核","止蓄星","破坏时清空胃中星，之后至多留一颗。"],["胃骨","削鲸歌","破坏后鲸歌每段少3伤，胃中星只在吞星时每颗加2攻。"]],
	[["逆鳞","宽免一张","破坏后每轮首次出禁色不触鳞，本轮立即生效。"],["龙珠","免潮甲","清空敌人的护盾，阻止它再起盾。每次触鳞只加3点伤害。"]]
]
const TEAMS=[
	["抱甲","击败护卫，领队失去剩余的援盾。","复仇","每少1名同伴，伤害提高3点。"],
	["双翼","领队在场时攻击两次。打出两色可少一次。","追风","双翼在场时多造成2点伤害。首张打出星牌可打断。"],
	["续线","为受伤最多的同伴恢复至多6点生命。连出2张同色牌可打断。","伴舞","续线者在场时，伤害翻倍。打出潮牌可打断。"],
	["换防","单轮守位，双轮攻位。守位撑盾，攻位出击。","换防","双轮守位，单轮攻位。守位撑盾，攻位出击。"],
	["哀歌","每少1名同伴多造成3点伤害。打出星牌可免去加伤。","夺光","敌人行动时若还有邮戳，领队获得1点力量。"],
	["引焰","与同伴在场时蓄焰，打出指定花色可打断。","接焰","引焰者在场且未被打断时，额外攻击1次。"]
]

static func lineup(zone:int,leader:int,elite:bool)->Array:
	var pool=Menagerie.patrols(zone)
	if pool.is_empty():return []
	if leader not in (Menagerie.elites(zone) if elite else pool):return []
	var start=(leader-30)%3 if elite else pool.find(leader)+1
	var group=[leader,pool[start%4]]
	if elite:group.append(pool[(start+1)%4])
	return group

# 两人编队沿用海图抽好的成员与站位。只有新开的战斗才会记下配合；
# 同伴在本轮倒下，后手仍要把已经瞄准的这一发打完。
static func _pair_order(s:Dictionary)->String:
	if not Orders.current(s) or not squad(s) or s.sides.size()!=1:return ""
	match s.enemy:
		9,22,26:return "crossfire"
		8,20:return "backstitch"
	return ""

static func _firing(s:Dictionary)->bool:
	return s.get("pair_order","")=="crossfire" and s.turn%2==0

static func _unit(id:int,n:int)->Dictionary:
	return {"id":id,"hp":n,"max_hp":n,"block":0}

static func _parts(s:Dictionary):
	if s.enemy not in range(11,17):return
	for i in 2:
		var size=maxi(8,roundi(s.foe_max*(.09 if i==0 else .078)))
		s.sides.append(_unit(200+2*(s.enemy-11)+i,Tune.part(s.enemy,i,size,PARTS[s.enemy-11][i][0])))

static func start(s:Dictionary,run:Dictionary):
	s.target=0
	s.sides=[]
	s.team_zone=-1
	s.ward=0
	s.grace=false
	s.last_break=""
	_parts(s)
	if Menagerie.boss(s.enemy):return
	var zone=int(run.get("map_id",-1))
	var band=run.get("page",{}).get("formation",run.get("formation",[]))
	if not band is Array or band.size()<2 or band!=lineup(zone,s.enemy,s.elite):return
	s.team_zone=zone
	# Preserve the encounter's health budget and split its threat among bodies.
	var weight=[.68,.36] if band.size()==2 else [.56,.26,.24]
	var health=s.foe_max
	s.foe_max=roundi(health*weight[0])
	s.foe_hp=s.foe_max
	for i in range(1,band.size()):
		s.sides.append(_unit(band[i],maxi(4,roundi(health*weight[i]))))
	var pair=_pair_order(s)
	if pair!="":s.pair_order=pair

static func restore(s:Dictionary)->bool:
	if not s.has("sides"):
		if s.has("team_zone") or s.has("target"):return false
		start(s,{})
	if not s.sides is Array or s.sides.size()>2:return false
	if not s.get("team_zone") is int or s.team_zone not in range(-1,6):return false
	if not s.get("target") is int or s.target not in range(s.sides.size()+1):return false
	if not s.get("ward") is int or s.ward<0 or s.ward>s.foe_block:return false
	if not s.get("grace") is bool or not s.get("last_break") is String:return false
	var expected=[]
	if squad(s):
		expected=lineup(s.team_zone,s.enemy,s.elite)
		if expected.is_empty():return false
		expected.pop_front()
	elif s.enemy in range(11,17):
		var first=200+2*(s.enemy-11)
		expected=[first,first+1]
	if expected.size()!=s.sides.size():return false
	if s.has("pair_order") and (not s.pair_order is String or s.pair_order=="" or s.pair_order!=_pair_order(s)):return false
	for i in s.sides.size():
		var slot=s.sides[i]
		if not slot is Dictionary or slot.get("id")!=expected[i]:return false
		for key in ["hp","max_hp","block"]:
			if not slot.get(key) is int or slot[key]<0:return false
		if slot.max_hp<1 or slot.hp>slot.max_hp or slot.hp==0 and slot.block>0:return false
	if s.outcome=="" and hp(s,s.target)<=0:return false
	if s.ward and (not squad(s) or not defender(s)):return false
	return (s.outcome=="win")==won(s)

static func squad(s:Dictionary)->bool:
	return s.get("team_zone",-1)>=0

static func broken(s:Dictionary,slot:int)->bool:
	return s.enemy in range(11,17) and s.get("sides",[]).size()>=slot and s.sides[slot-1].hp==0

static func hp(s:Dictionary,index:int)->int:
	return s.foe_hp if index==0 else s.sides[index-1].hp

static func cap(s:Dictionary,index:int)->int:
	return s.foe_max if index==0 else s.sides[index-1].max_hp

static func armor(s:Dictionary,index:int)->int:
	return s.foe_block if index==0 else s.sides[index-1].block

static func health_total(s:Dictionary)->int:
	var total=s.foe_hp
	for slot in s.sides:total+=slot.hp
	return total

static func active(s:Dictionary)->int:
	var count=int(s.foe_hp>0)
	for slot in s.sides:count+=int(slot.hp>0)
	return count

static func won(s:Dictionary)->bool:
	return s.foe_hp<=0 and (not squad(s) or active(s)==0)

static func title(s:Dictionary,book,index:int)->String:
	if index==0:return book.enemy(s.enemy).name
	if squad(s):return book.enemy(s.sides[index-1].id).name
	return PARTS[s.enemy-11][index-1][0]

static func wind_goal(s:Dictionary)->int:
	return s.phase+1-int(s.enemy==12 and broken(s,1))

static func clock_met(s:Dictionary)->bool:
	return absi(s.played-s.ticks)<=int(s.enemy==14 and broken(s,2)) and s.played>0

static func defender(s:Dictionary)->int:
	if not squad(s) or s.foe_hp==0:return 0
	var slot=1
	match s.team_zone:
		0:pass
		3:slot=1 if s.turn%2 else 2
		_:return 0
	return slot if s.sides.size()>=slot and hp(s,slot)>0 else 0

static func begin(s:Dictionary):
	if not s.has("sides"):return
	if s.has("pair_order") and active(s)<2:s.erase("pair_order")
	s.ward=0
	s.grace=false
	for slot in s.sides:slot.block=0
	match s.enemy:
		11:
			if broken(s,2):s.foe_block=maxi(0,s.foe_block-4)
		13:
			if broken(s,2) and s.order.size()>1:s.order.resize(1)
		15:
			if broken(s,1):s.stars=mini(1,s.stars)
		16:
			if broken(s,2):s.foe_block=0
	if squad(s):
		if s.foe_hp==0:s.foe_block=0
		elif defender(s)>0:
			s.ward=3+s.chapter
			s.foe_block+=s.ward

static func defeat(s:Dictionary,book,index:int):
	if index==0:
		s.foe_block=0
		s.ward=0
	elif squad(s):
		if s.ward>0 and not defender(s):
			s.foe_block=maxi(0,s.foe_block-s.ward)
			s.ward=0
	else:
		match s.enemy:
			11:
				if index==2:s.foe_block=maxi(0,s.foe_block-4)
			13:
				if index==2 and s.order.size()>1:
					s.order.resize(1)
					s.need=mini(s.need,1)
			15:
				if index==1:s.stars=0
			16:
				if index==2:s.foe_block=0
				elif s.scales>0:
					s.scales-=1
					s.grace=true
	if not s.sides.is_empty():
		var is_part=index>0 and not squad(s)
		s.last_break+=("、" if not s.last_break.is_empty() else "")+("拆毁" if is_part else "击倒")+title(s,book,index)
	if s.target==index:
		s.target=0
		if not won(s):
			for i in s.sides.size()+1:
				if hp(s,i)>0:
					s.target=i
					break

static func main_attack(s:Dictionary,dmg:int,tag:String)->int:
	if squad(s):
		if s.foe_hp==0:return 0
		var alive=active(s)
		# 双轮领队先用短招。留它挡穿舷，还是趁残血收掉它，取决于这招和剩余血盾。
		if _firing(s) and dmg>0:return maxi(1,roundi(dmg*.40))
		return maxi(1,roundi(dmg*(.70 if alive>=3 else .81))) if alive>1 and dmg>0 else dmg
	if not broken(s,2):return dmg
	match s.enemy:
		11:
			if tag=="claw":dmg-=3
		12:
			if tag=="flap":dmg-=3
			elif tag=="dive":dmg-=4
		15:
			if tag=="star":dmg-=3
	return maxi(0,dmg)

static func _healee(s:Dictionary,index:int)->int:
	var chosen=-1
	var most=0
	for i in s.sides.size()+1:
		if i==index or hp(s,i)==0:continue
		var lost=cap(s,i)-hp(s,i)
		if lost>most:
			chosen=i
			most=lost
	return chosen

static func _power(s:Dictionary,n:int)->int:
	n+=maxi(0,s.turn-6)
	n=maxi(1,roundi(n*Trial.partner(s)))
	if s.weak>0:n=maxi(1,floori(n*.75))
	if s.get("fragile",0)>0:n=ceili(n*1.25)
	return n

# 直接取出手当刻的血盾。此时前排已经行动，墨与反击也已结算。
# shield、hp 只记这次同伴伤害实际扣除的数值，spill 仍要过玩家的截击和护盾。
static func _impact(s:Dictionary,index:int,power:int)->Dictionary:
	var blocked=mini(power,armor(s,index))
	var lost=mini(power-blocked,hp(s,index))
	return {"front":0,"source":1,"power":power,"shield":blocked,"hp":lost,
		"down":lost>0 and hp(s,index)==lost}

static func _crossfire(s:Dictionary)->Dictionary:
	var shot=_impact(s,0,_power(s,10+6*s.chapter))
	shot.spill=shot.power-shot.shield-shot.hp
	var phrase="穿舷 · 前排挡下%d"%shot.power
	if shot.spill==shot.power:phrase="穿舷 %d"%shot.power
	elif shot.spill>0:phrase="穿舷 · 前排挡%d · 余%d"%[shot.shield+shot.hp,shot.spill]
	return {"move_name":"穿舷","attack_kind":"volley","per_hit":shot.spill,"hits":int(shot.spill>0),
		"intent":phrase,
		"trait":"前排先出手。穿舷先打前排，剩下的伤害才打向你。",
		"heal":0,"recipient":-1,"restored":0,"crossfire":shot}

static func _backstitch(s:Dictionary)->Dictionary:
	var snapped=s.foe_hp==0
	var needle=_impact(s,1,6 if snapped else 0)
	needle.snapped=snapped
	var restored=0 if snapped else mini(6,s.foe_max-s.foe_hp)
	var phrase="反缝 · 恢复%d"%restored if restored else "反缝 · 前排满血"
	if snapped:phrase="反缝 · 自伤%d"%(needle.shield+needle.hp)
	return {"move_name":"反缝","attack_kind":"charge","per_hit":0,"hits":0,
		"intent":phrase,"trait":"为前排恢复6点生命。若前排先倒下，自己受到6点伤害。",
		"heal":0 if snapped else 6,"recipient":-1 if snapped else 0,"restored":restored,"backstitch":needle}

static func support(s:Dictionary,i:int)->Dictionary:
	var slot=s.sides[i-1]
	var z=s.team_zone
	var name=TEAMS[z][(i-1)*2]
	var hint=TEAMS[z][(i-1)*2+1]
	var n=s.chapter+1
	var hits=1
	var kind="slash"
	var heal=0
	var who=-1
	var phrase=""
	var alive=active(s)
	var alone=alive==1
	var misses=s.sides.size()+1-alive
	var guarded=defender(s)==i
	if slot.hp==0:
		return {"per_hit":0,"hits":0,"attack_kind":"charge","intent":"已击倒","trait":hint,"heal":0,"recipient":-1}
	if _firing(s):return _crossfire(s)
	if s.get("pair_order","")=="backstitch" and s.turn%2:return _backstitch(s)
	match z:
		0:
			if i==1 and guarded:
				kind="smash"
				phrase="援盾%d"%s.ward
			elif i==2:
				n+=3*misses
				kind="pierce"
		1:
			kind="volley"
			if i==1:
				if slot.id==4:name="突刺"
				if s.foe_hp>0 and s.seen.size()<2:hits=2
			elif Orders.prior(s)==2:n=0
			elif hp(s,1)>0:n+=2
		2:
			if i==1 and not alone and s.turn%2:
				who=_healee(s,i)
				heal=0 if Orders.repeats(s)>0 else 6
				n=0
				hits=0
				kind="charge"
				phrase="线断" if heal==0 else ("待续线" if who<0 else "续线 +%d"%mini(heal,cap(s,who)-hp(s,who)))
			elif i==2:
				kind="bind"
				if 1 in s.seen:n=0
				elif hp(s,1)>0:n*=2
			else:name="提线"
		3:
			if guarded:
				n=0
				hits=0
				kind="charge"
				phrase="守位 · 盾%d"%s.ward
			else:
				name="攻位"
				if defender(s)>0:n+=2
				kind="smash"
		4:
			if i==1:
				n+=3*misses if 2 not in s.seen else 0
				kind="pulse"
			else:
				kind="bind"
				if s.foe_hp>0 and not s.stamps.is_empty():phrase="励+1"
		5:
			var target_color=(s.turn+1)%3
			var lit=hp(s,1)>0 and target_color not in s.seen
			if i==1 and not alone:
				kind="pulse"
				hint="打出%s牌，打断引焰。接焰者也少攻击1次。"%Orders.SUITS[target_color]
				if not lit:n=0
			elif i==2:
				if lit:hits=2
				kind="volley"
	if s.get("pair_order","")=="crossfire" and not alone:
		if z==1:hint="前排在场时攻击2次。打出2种花色可少1次。"
		if z==3:hint="击倒后排，移除前排的援盾。"
		hint+="下轮穿舷先打前排，余伤打向你。"
	elif s.get("pair_order","")=="backstitch":
		hint="本轮攻击。" if alone else "本轮攻击。下轮反缝，为前排恢复6点生命。"
	if n>0:
		if s.get("rules",6)==7:n+=s.chapter
		n=_power(s,n)
	if hits>0:
		var strike=str(n)+("×%d"%hits if hits>1 else "")
		if n==0:phrase="已打断"
		elif phrase.is_empty():phrase=name+" "+strike
		else:phrase+=" · "+strike
	return {"per_hit":n,"hits":hits,"attack_kind":kind,"intent":phrase,"trait":hint,"heal":heal,"recipient":who,
		"move_name":name,"cover":s.ward if guarded else 0,
		"restored":mini(heal,cap(s,who)-hp(s,who)) if who>=0 else 0,
		"rally":z==4 and i==2 and s.foe_hp>0 and not s.stamps.is_empty(),
		"spent_marks":z==4 and i==2 and s.foe_hp>0 and s.stamps.is_empty()}

static func resolve(f,i:int,shown:Dictionary={})->Dictionary:
	var s=f.s
	var order=support(s,i)
	shown[i]=order
	var actor=s.sides[i-1]
	var before=s.hp
	if order.has("crossfire"):f._apply_enemy_loss(0,order.crossfire.shield,order.crossfire.hp,false)
	elif order.has("backstitch") and order.backstitch.snapped:
		f._apply_enemy_loss(i,order.backstitch.shield,order.backstitch.hp,false)
	var stats=f._receive_hits(order.per_hit,order.hits,i)
	var healed=0
	if s.outcome=="" and actor.hp>0:
		var j=order.recipient
		if j>=0 and order.heal>0:
			healed=mini(order.heal,cap(s,j)-hp(s,j))
			if j==0:s.foe_hp+=healed
			else:s.sides[j-1].hp+=healed
		if s.team_zone==4 and i==2 and s.foe_hp>0 and not s.stamps.is_empty():
			s.rage+=1
	var entry={"index":i,"id":actor.id,"kind":order.attack_kind,"hits":stats.count,
		"per_hit":order.per_hit,"loss":maxi(0,before-s.hp),"reflected":stats.counter,
		"interrupted":order.per_hit==0 and order.hits>0,"healed":healed,"recipient":order.recipient,
		"intent":order.intent}
	if order.has("crossfire") or order.has("backstitch"):
		var key="crossfire" if order.has("crossfire") else "backstitch"
		entry[key]=order[key]
		entry.power=order.per_hit
		entry.move_name=order.move_name
	return entry

static func describe(s:Dictionary,book,main:Dictionary,shown:Dictionary={})->Array:
	if s.sides.is_empty():return []
	var first=book.enemy(s.enemy)
	var result=[{"id":s.enemy,"name":first.name,"kind":"main","hp":s.foe_hp,
		"max_hp":s.foe_max,"block":s.foe_block,"trait":main.mechanic,"alive":s.foe_hp>0,
		"intent":main.intent if s.foe_hp>0 else "已击倒","attack_kind":main.attack_kind,
		"hits":main.hits if s.foe_hp>0 else 0,"per_hit":main.per_hit,"move_name":main.get("move_name","")}]
	for i in range(1,s.sides.size()+1):
		var slot=s.sides[i-1]
		var item={"id":slot.id,"name":title(s,book,i),"hp":slot.hp,"max_hp":slot.max_hp,
			"block":slot.block,"kind":"ally" if squad(s) else "part","alive":slot.hp>0}
		if squad(s):
			item.merge(shown[i].duplicate(true) if shown.has(i) else support(s,i))
			if main.get("ink_stop",-1)==i and s.has("pair_order"):
				item.erase("crossfire")
				item.erase("backstitch")
				item.merge({"hits":0,"per_hit":0,"heal":0,"restored":0,"recipient":-1,"intent":"墨先结算"},true)
			if item.get("recipient",-1)>=0:item.patient=title(s,book,item.recipient)
			if item.get("cover",0)>0 or item.get("rally",false):item.leader=first.name
		else:
			var details=PARTS[s.enemy-11][i-1]
			var line=details[2]
			if Orders.current(s):
				if s.enemy==12 and i==1:line+="断翼后若金翎冠还在，下一管先用刃羽。"
				if s.enemy==12 and i==2:line+="断翼后的扫击只剩1次。"
				if s.enemy==14 and i==1:line+="时针还在时，错过刻度下轮会补摆。"
				if s.enemy==14 and i==2:line+="折断即免补摆的第二击。"
			item.merge({"trait":line,"intent":details[1] if slot.hp>0 else "已破坏",
				"attack_kind":"charge","hits":0,"per_hit":0})
		result.append(item)
	return result
