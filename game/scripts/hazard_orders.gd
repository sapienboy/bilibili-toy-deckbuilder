extends RefCounted
## 只看领队此刻亮出的招式。入口由开战时决定，续打时不看地图，也不抽签。
const Trial=preload("res://scripts/sea_trials.gd")
const Orders=preload("res://scripts/enemy_orders.gd")
const Form=preload("res://scripts/formation.gd")
const Master=preload("res://scripts/master_orders.gd")
const KEYWORDS={"open":"易伤","weak":"虚弱","lock":"锁牌","clog":"湿信","burn":"着火"}
const SUITS=["刃","潮","星"]

# 敌人编号 → 招式、后果、旧存档招名。后排不另挂危招。连用同一招的守门人只在指定轮次施加。
const ROSTER={
	0:["guard","clog","浸信"],1:["buff","weak","掸羽"],2:["sword","open","挑甲"],
	3:["spark","lock","电缚"],4:["buff","open","凿甲"],5:["buff","lock","缠线"],
	6:["wipe","clog","卷潮"],7:["venom","weak","蛇毒"],8:["sword","open","探隙"],
	9:["claw","lock","擒腕"],10:["guard","lock","绞齿"],
	17:["salt","open","蚀甲"],18:["steal","weak","窃力"],19:["gust","clog","卷纸"],
	20:["mirror","weak","眩目"],21:["spring","open","刺穴"],22:["ratchet","lock","卡簧"],
	23:["hollow","open","震甲"],24:["frost","weak","寒侵"],25:["crumb","clog","吞信"],
	26:["arrow","open","穿隙"],27:["snow","lock","冰封"],28:["cinder","burn","火尾"],
	29:["flame","burn","吹火"],
	30:["reef","clog","拍浪"],31:["tax","weak","夺气"],32:["steel","lock","穿袖"],
	33:["plunder","lock","夺信"],34:["jaw","open","撕甲"],35:["pray","weak","逆风"],
	36:["redthread","weak","缚臂"],37:["lantern","burn","走火"],38:["stage","open","挑襟"],
	39:["parity","lock","咬合"],40:["dirge","weak","丧音"],41:["inspect","lock","扣件"],
	42:["siphon","clog","倒灌"],43:["veil","weak","入梦"],44:["lure","open","牵钩"],
	45:["horn","weak","蛟毒"],46:["rime","lock","封锋"],47:["lamp","burn","烛火"],
	11:["bell","clog","钟浪"],12:["wind","weak","折风"],13:["mask","weak","牵丝"],
	14:["dial","lock","停针"],15:["star","clog","鲸涌"],16:["dragon","burn","龙焰"],
	100:["hymn","weak","震耳"],101:["hush","lock","噤声"],102:["sunwing","burn","灼羽"],
	103:["shear","open","断带"],104:["twins","weak","夺面"],105:["stitch","weak","牵愁"],
	106:["sand","clog","漏沙"],107:["trial","lock","封卷"],108:["star","clog","沉笺"],
	109:["star","lock","困梦"],110:["blizzard","lock","封雪"],111:["ember","burn","引烛"]
}

static func forecast(s:Dictionary,book)->Dictionary:
	if not s.get("hazards",false) or s.get("foe_hp",0)<=0 or not s.get("outcome","").is_empty():return {}
	var id=int(s.enemy)
	if not ROSTER.has(id):return {}
	var entry=ROSTER[id]
	if s.plan[3]!=entry[0]:return {}
	if id in [104,105,111]:
		if s.phase!=1 or s.pturn!=2:return {}
	elif id in [13,14,15,16,106,107,108,109,110] and s.pturn%3!=1:return {}
	if id in [2,4] and s.pturn%3!=1:return {}
	var out={"kind":entry[1],"label":KEYWORDS[entry[1]],"counter":"","met":false,"wound":false}
	var step=Orders.assessment(s)
	if not step.is_empty():
		out.met=step.met
		out.counter=step.rule
	elif id in range(30,48):
		out.met=Trial.elite_force(s)==0
		out.counter=_elite(s)
	elif id in range(11,17) or id>=100:
		out.met=Trial.exposure(s)==0
		out.counter=_keeper(s,book)
	else:
		_patrol(s,out)
	return out

static func _patrol(s:Dictionary,out:Dictionary):
	match s.enemy:
		0,5,10,23:
			out.counter="击破敌盾"
			out.met=s.foe_block<=0
		1:
			out.counter="打出星牌"
			out.met=not Orders.can_buff(s)
		2:
			out.counter="打出刃牌"
			out.met=s.suits[0]>0
		3,7:
			out.counter="挡住这招不失血"
			out.wound=true
		4:
			out.counter="出一张至少2费的牌"+("或连出两张同色牌" if s.get("patrol",false) else "")
			out.met=not Orders.can_buff(s)
		6:
			out.counter="不留残戳"
			if s.difficulty==5:out.counter+="或留两枚同色戳"+("或击倒搭档" if s.team_zone>=0 else "")
			out.met=s.stamps.is_empty() or Master.keep_stamps(s)
		8:
			out.counter="最后两张同色"
			out.met=s.played_colors.size()>=2 and s.played_colors[-2]==s.played_colors[-1]
		9:
			out.counter="以潮牌收尾"
			out.met=s.last==1
		17:
			out.counter="破盾或命中两次"
			out.met=s.foe_block<=0 or s.impacts>=2
		18:
			out.counter="用完能量"
			out.met=s.energy==0
		19,28:
			out.counter="首张出星牌"
			out.met=Orders.prior(s)==2
		20:
			out.counter="相邻两张不重色"
			out.met=Orders.repeats(s)==0
		21:
			out.counter="至少留1能"
			out.met=s.energy>=1
		22:
			out.counter="避开恰好3张"
			out.met=s.played!=3
		24:
			out.counter="打出两种花色"
			out.met=s.seen.size()>=2
		25:
			out.counter="不留残戳" if s.difficulty!=5 else "最多留一枚残戳"
			out.met=s.stamps.is_empty() or (s.difficulty==5 and s.stamps.size()==1)
		26:
			out.counter="手里至多留2张"
			out.met=s.hand.size()<=2
		27:
			out.counter="先刃后潮，可隔牌"
			out.met=Orders.has_pair(s,0,1)
		29:
			out.counter="集戳" if s.difficulty==5 else "出一张至少2费的牌"
			out.met=Master.douse(s)

static func _elite(s:Dictionary)->String:
	match s.enemy:
		35:return "以%s牌收尾"%SUITS[Orders.thread(s)]
		39:return "出奇数张" if s.turn%2==1 else "出偶数张，至少2张"
		45:return "末张避开%s"%SUITS[Orders.ban(s)]
	return Trial.elite_opening(s.enemy)

static func _keeper(s:Dictionary,_book)->String:
	match s.enemy:
		11:return "击破钟甲或撞钟槌"
		12:return "打出%d种花色"%Form.wind_goal(s)
		13:return "按序对齐面具或击碎红面具"
		14:return "对准刻度或拆钟摆"
		15:return "放完胃中星或击破胃骨"
		16:return ("不触发逆鳞" if s.phase==1 else "至少出两色且不触发逆鳞")+"或击破龙珠"
		100:return "恰好命中%d次"%(s.phase+1)
		101:return "盾与截击合计至少%d"%Orders.guard_target(s)
		102:return "至少出%d张，最后一张用本轮没出过的花色"%(s.phase+1)
		103:return "连出同色牌" if s.phase==1 else "最后两张同色"
		104:return "至少%d张，首尾%s色"%[s.phase+1,"同" if s.turn%2==1 else "异"]
		105:return "打出%s牌"%SUITS[Orders.thread(s)]+("后再集戳" if s.phase==2 else "")
		106:return "恰好花%d能"%s.ticks
		107:return "出牌后恰好留%d能"%s.ticks
		108,109:return "放完胃中星"
		110:return "至少出%d张，不连出同色牌，合印或以%s牌收尾"%[s.phase,SUITS[Orders.thread(s)]]
		111:return "避开禁色并出牌"
	return ""
