extends RefCounted
## 招名留给敌人，效果沿用牌面用语。读取这一轮的公开快照，不尝试出牌，也不读下一招。
const BLOCKED="已打断"
const PLAIN="护盾可抵挡伤害。"

static func strike(u:Dictionary)->String:
	var n=int(u.get("per_hit",0))
	var count=int(u.get("hits",0))
	if u.get("kind","")=="part":return "击破效果"
	if u.get("intent","")=="倒地":return "下轮起身"
	if u.has("crossfire"):
		return "对你造成%d点伤害"%n if n>0 else "前排挡下全部伤害"
	if u.has("backstitch"):
		if u.backstitch.snapped:return "自己受到%d点伤害"%u.backstitch.power
		return "为前排恢复%d点生命"%u.restored if u.restored>0 else "前排生命已满"
	if n>0 and count>0:
		if count>1:return "攻击%d次，每次造成%d点伤害"%[count,n]
		return "造成%d点伤害"%n
	if u.get("restored",0)>0:return "恢复%d点生命"%u.restored
	if u.get("cover",0)>0:return "援护%d点护盾"%u.cover
	if u.get("heal",0)>0:return "暂无人受伤"
	if count>0 or u.get("intent","") in ["已打断","线断"]:return BLOCKED
	return "本轮不攻击"

static func _help(u:Dictionary)->Array:
	var lines=[]
	if u.get("prior_ink",0)>0:lines.append("墨先使前排失去%d点生命。"%u.prior_ink)
	if u.get("prior_thorns",0)>0:lines.append("前排出手时受到%d点反伤。"%u.prior_thorns)
	if u.has("crossfire"):
		var shot=u.crossfire
		var caught=shot.shield+shot.hp
		if caught==0:
			lines.append("前排倒下后，这一击全部打向你。")
		else:
			if lines.is_empty():lines.append("前排先攻击，随后穿舷打中前排。")
			if shot.spill>0:lines.append("共%d点伤害，前排挡下%d点，余下的打向你。"%[shot.power,caught])
			else:lines.append("这%d点伤害都由前排承受。"%caught)
	elif u.has("backstitch"):
		if u.backstitch.snapped:lines.append("失去前排后，缝线会弹回%s身上。"%u.name)
		else:
			if u.restored<u.heal:lines.append("这一针最多恢复%d点生命。"%u.heal)
			lines.append("若前排先倒下，%s会被缝线反伤%d点。"%[u.name,u.heal])
	elif u.get("cover",0)>0:
		lines.append("正为%s提供%d点护盾。击败它可移除剩余援盾。"%[u.leader,u.cover])
	elif u.get("rally",false):
		lines.append("若留下邮戳，%s本战获得1点力量。"%u.leader)
	elif u.get("restored",0)>0:
		lines.append("为%s治疗。连续打出2张同色牌可打断。"%u.patient)
	elif u.get("move_name","")=="续线" and u.get("heal",0)>0:
		lines.append("若有同伴受伤，为伤得最重的1名恢复至多6点生命。连续打出2张同色牌可打断。")
	elif u.get("spent_marks",false):
		lines.append("轮到它行动时没有剩余邮戳，领队不加力量。")
	elif u.get("move_name","")=="抱甲":
		lines.append("本轮没有剩余援盾。")
	elif u.get("move_name","")!="提线" and not u.get("trait","").is_empty():lines.append(u.trait)
	return lines

static func _status(p,s:Dictionary,h:Dictionary,stopped:bool)->String:
	if h.is_empty():return ""
	if h.answered or stopped:
		if h.kind=="burn" and s.kindled<0:return "着火牌已离手，本轮不烧牌。"
		if stopped or s.per_hit<=0:return "已避开"+h.label+"。"
		if not s.get("tactic",{}).is_empty() and s.tactic.met:return ""
		return "现在结束回合可避开"+h.label+"，仍会受到攻击。"
	if h.kind=="burn" and s.kindled>=0 and s.kindled<s.hand.size():
		var name=p.book.card(s.hand[s.kindled]).name
		return "若「%s」留在手中，回合结束时烧毁它。" % name
	if h.wound:return "若这招使你失血，"+h.effect
	return h.effect

static func _condition(s:Dictionary,u:Dictionary,h:Dictionary)->Array:
	var a=s.tactic
	var result=[]
	var rule=a.rule
	var progress=a.progress
	var tail=a.get("tail","")
	var status="" if h.is_empty() else h.label
	if s.pattern=="reef":
		rule="你的护盾至少5点，且不低于敌方护盾"
		progress="还差%d点护盾"%maxi(0,maxi(5,s.foe_block)-s.block)
	elif s.pattern=="horn":
		var color="刃潮星"[s.ban]
		tail="若最后打出%s牌，额外受到4点毒伤"%color
	if not a.met and tail!="" and not (s.pattern=="siphon" and s.stamps.is_empty()):result.append(tail+"。")
	if a.interrupt:
		if not a.met:result.append(rule+"，可打断整招。")
		else:result.append(rule+"，已打断。")
	elif a.met:
		result.append(rule+"，已免去加伤"+("和"+status if status!="" else "")+"。")
	else:
		var effect="每次伤害降至" if u.hits>1 else "伤害降至"
		if a.reduced>=u.per_hit:effect="避免加伤"
		else:effect+=str(a.reduced)+"点"
		if tail!="":
			match s.pattern:
				"frost":effect+="，下轮不扣能量"
				"tax":effect+="，敌人不加力量，下轮不扣能量"
				"redthread","veil":effect+="，下轮照常抽牌"
				"stage":effect+="，停止反伤"
				"dirge":effect+="，敌人不加力量"
				"horn":effect+="，免受毒伤"
		if status!="" and not h.answered:effect+="，避免"+status
		result.append(rule+"，"+effect+"。")
	if not a.met and progress!="" and progress not in rule and (s.played>0 or s.pattern=="reef"):
		result.append(progress+"。")
	return result

# 避免将守门人的距离、加伤和实际伤害拼成一串。只显示手上还能改变的条件。
static func _rule(s:Dictionary,unit:Dictionary,h:Dictionary)->String:
	var a=s.get("counter",{})
	var ordinary=str(unit.trait).trim_suffix(s.get("late_rule","")).strip_edges()
	var tag=s.pattern
	var threat="" if h.is_empty() or h.answered else "，避免"+h.label
	if not a.is_empty():
		match tag:
			"mask":
				if a.aligned:return "花色已对齐，本轮不加伤，下轮不扣能量。"
				if not a.red and not a.blue:return "两副面具都已击破。"
				var suits=PackedStringArray()
				for i in s.order:suits.append("刃潮星"[i])
				var steps=("依次打出" if suits.size()>1 else "打出")+"、".join(suits)+"牌"
				var effect=[]
				if a.red:effect.append(("每次伤害" if s.hits>1 else "伤害")+"降至%d点"%a.reduced)
				if a.blue and not a.red:effect.append("可保住下轮的1点能量")
				return steps+"，"+"，".join(effect)+threat+"。"+("否则下轮少1点能量。" if a.blue else "")
			"dial":
				var goal="打出%d至%d张牌"%[s.ticks-1,s.ticks+1] if a.hand else "恰好打出%d张牌"%s.ticks
				var out=goal+"，伤害降至%d点"%a.reduced+threat+"。"
				if a.safe:out=goal+"，已对准刻度。"
				elif s.played>s.ticks+int(a.hand):out="已超过刻度，本轮无法再对准。"
				if a.owed and not a.hand:
					if a.safe:out+="已避开第二击。"
					else:out+="击破时针可免第二击。" if s.played>s.ticks else "对准刻度或击破时针可免第二击。"
				elif not a.pendulum:out+="每多出1张，伤害增加5点。"
				elif not a.hand and not a.safe:out+="未对准则下轮补摆。"
				return out+"已出%d张。"%s.played
			"buff":
				var condition=h.get("counter","")
				if not a.gain:return "已阻止敌人获得力量。"
				if s.enemy==4:
					var extra="打出至少2费的牌，敌人还会获得破绽。" if a.master and a.later else ""
					return "敌人出手后获得1点力量。"+("打出至少2费的牌或连出2张同色牌" if a.later else "打出至少2费的牌")+"，可阻止强化"+threat+"。"+extra
				if s.enemy==5:condition="击破敌方护盾"
				if s.enemy==1:condition="打出星牌"
				if condition!="":
					return "敌人行动后获得1点力量。"+condition+("可打断整招。" if s.enemy==1 and a.later else "可阻止强化"+threat+"。")
			"guard":
				if not a.intact:return "已破盾，盾撞不再加伤。" if s.enemy==0 else "已破盾，敌人不再获得力量。"
				if s.enemy==10:return "敌人行动后获得1点力量。击破敌方护盾可阻止强化"+threat+"。"
				var prefix="敌人每剩1点护盾，盾撞多造成1点伤害。" if a.metered else ""
				return prefix+"击破敌方护盾，伤害降至%d点"%a.reduced+threat+"。"
			"steal":
				if s.energy<=0:return "能量已用完，下轮不再扣能量。"
				return "用完能量，伤害降至%d点"%a.reduced+threat+"。否则下轮少1点能量。"
			"twins","stitch":
				var cancel="下轮照常抽牌" if tag=="twins" else "下轮不扣能量"
				if s.order_complete:return "花色已对齐，"+cancel+"。"
				var goal=""
				if tag=="twins":
					goal="至少出%d张，首尾%s色"%[s.phase+1,"同" if s.turn%2 else "异"]
				elif s.phase==2:goal="先出%s牌，再集戳（可用同一张）"%a.suit
				else:goal="打出%s牌"%a.suit
				return goal+"，伤害降至%d点"%a.reduced+threat+"。"+("否则下轮少抽1张。" if tag=="twins" else "否则下轮少1点能量。")
			"sand","trial":
				var spend=tag=="sand"
				var target="恰好花%d点能量"%s.ticks if spend else "出牌后恰好留%d点能量"%s.ticks
				var progress="已花%d点。"%a.energy if spend else "剩余%d点。"%s.energy
				if s.order_complete:return target+"，已免去加伤。"
				if spend and a.energy>s.ticks:return "已花%d点能量，超过%d点。继续花费还会增加伤害，最多加10点。"%[a.energy,s.ticks] if a.energy-s.ticks<4 else "已花%d点能量，超过%d点。额外伤害已达上限。"%[a.energy,s.ticks]
				return target+"，伤害降至%d点"%a.reduced+threat+"。未对准时，每差1点能量再加3点伤害，最多加%d点。"%(10 if spend else 9)+progress
			"dragon":
				var cost=3 if a.sheltered else (5 if s.phase==1 else 7)
				var prefix="打出%s牌会触鳞，每次让敌人多造成%d点伤害。" % ["刃潮星"[s.ban],cost]
				if a.free:prefix+="本轮首次触鳞可免。"
				if a.sheltered:return prefix
				var goal="本轮触鳞" if s.phase==1 else "本轮触鳞或打出的花色少于2种"
				var extra="，额外加%d点伤害。"%a.penalty
				if s.scales>0:return prefix+"已触鳞%d次，额外的%d点伤害已计入。"%[s.scales,a.penalty]
				if s.phase==2 and s.marks.size()>=2:return prefix+"已打出至少2种花色。若触鳞，额外加%d点伤害。"%a.penalty
				return prefix+goal+extra
			"blizzard":
				if s.scales>0:return "已触鳞%d次。再连出同色牌，敌人的伤害还会增加。"%s.scales
				return "连出同色牌会触鳞。至少出%d张，不触鳞且本轮合印或以%s牌收尾，可免加伤"%[s.phase,a.suit]+threat+"。"
			"ember":
				var goal="打出至少2种花色" if s.phase==2 else "至少出1张"
				var next="下一张避开%s牌，禁色逐张轮换。"%a.suit
				if s.scales>0:return next+"已触鳞%d次。再触鳞，敌人的伤害还会增加。"%s.scales
				return next+goal+"且不触鳞，免去加伤"+threat+"。"
	if ordinary in [PLAIN,"本轮不攻击。"]:return ""
	return ordinary

static func describe(p,s:Dictionary,u:Dictionary,index:int)->Dictionary:
	var main=index==0
	var part=u.get("kind","")=="part"
	var action=s.get("move_name","") if main else u.get("move_name","")
	var subject=u.name
	if not part and action!="" and action!=subject:subject+=" · "+action
	var stamp=strike(u)
	var lines=[]
	var tint=Color("ffe3a2")
	var h=s.get("threat",{}) if main else {}
	var tactic=s.get("tactic",{}) if main else {}
	var reply=s.get("response",{}) if main else {}
	var stopped=stamp==BLOCKED
	if stopped:tint=Color("98edc6")
	elif u.get("per_hit",0)>0:tint=Color("ffdb9e")
	if s.get("ink_stop",-1)==index:
		stamp="墨先结算"
		tint=Color("d5c0ff")
		lines.append("现在结束回合，墨会先击破这个部位。" if part else "现在结束回合，墨会先打空这管生命，敌人无法出招。")
	elif part or u.intent=="倒地":
		lines.append(u.trait)
	elif not main:
		lines=_help(u)
	else:
		var extra=_status(p,s,h,stopped)
		if extra!="":lines.append(extra)
		# 当前招式、二阶段反应和高海况规则各说明一次。
		if not tactic.is_empty():
			lines.append_array(_condition(s,u,h))
		else:
			var note=_rule(s,u,h)
			if note!=PLAIN and not note.is_empty() and note!="本轮不攻击。":lines.append(note)
			if not h.is_empty() and not h.answered and not h.wound and h.counter!="" and h.counter not in note:
				if s.pattern not in ["bell","wind","sunwing","shear","hymn","hush","mask","dial","star","sand","trial","twins","stitch","guard","buff","steal","blizzard","ember"]:
					lines.append(h.counter+"，可免"+h.label+"。")
		if not reply.is_empty():
			var detail=reply.rule
			if reply.title=="追击" and not reply.pending:
				detail="最后2张花色不同，已免去追击。再出牌会重新判断。"
			if detail not in lines:lines.append(detail)
		var late=s.get("late_rule","").strip_edges()
		if late!="":lines.append(late)
	if s.get("fragile",0)>0 and u.get("per_hit",0)>0 and u.get("hits",0)>0 and s.get("ink_stop",-1)!=index:
		lines.append("伤害已计入易伤。")
	return {"name":subject,"stamp":stamp,"body":"\n".join(lines),"ink":tint}
