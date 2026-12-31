extends RefCounted
## 首击与连击沿用 battle_fx.gd 的时刻，每一段实战数据来自 impact_gauges.gd。
## 编排只读战斗快照，不用游戏的随机数。混音、音量及设备静音由 main 统一管理。
const FIRST=.16
const COMBO=.24
const IMPRINT=.57
const SHATTER_DELAY=.045
const ART_HIT=.22
const FOE_HIT=.26
const FOLLOW=.065
const FORMATION=.09
const REFLECT=.50
# 两次命中分开记。穿过前排的余力需再走一段，反击只能落在各自的来招之后。
const INTERCEPT=.445
const THROUGH=.565
const FRONT_REPLY=.387
const REAR_REPLY=.627
const NEXT_HIT=.645
const CHANGE=.49
const CAP=12
const LEFT=-.28
const RIGHT=.28
const HERO=["blade","anchor","ink","paw"]
const Stroke=preload("res://scripts/stroke_form.gd")
# Timbral changes replace existing notes. They do not stack additional
# voices over the attack or take a channel away from a shield break.
const WEAPONS=[
	["blade","slash","point"],["anchor","anchor","bowwave"],
	["ink","whirlpool","ink"],["paw","bellstrike","fin"]
]
const IMPRINTS=["returning","cannon","mirror","lucky"]
const GESTURE=["sweep","haul","brush","gust"]
const COUNTER=["slash","anchor","ink","paw"]
const STRIKE=["impact","impact2","impact3"]
# 敌人起手先听招式和身体材质。最后一段仍由实际抵挡/扣血决定。
const MATERIAL={
	"gear":"flywheel","silk":"thread","current":"spark","point":"pin","pincer":"clamp",
	"bite":"bite","beak":"pin","plume":"wing","claw":"gust","reef":"bowwave",
	"rim":"clapper","bash":"haul","breath":"fire","wave":"tide","wind":"wing","ink":"brush"
}
const ART=[
	["blade","shield","wing"],["anchor","cannon","spirit"],
	["ink","whirlpool","spirit"],["coin","coin","papermix"]
]
const FOE={
	"bell":"bell","wind":"wing","mask":"spirit","dial":"woodbell","swallow":"whirlpool",
	"dragon":"fire","slash":"blade","volley":"wing","pierce":"bite","smash":"anchor",
	"bind":"ink","charge":"tide","parry":"shield","pulse":"spirit"
}
# 主旋律由宿主切换。守门人现身和转阶段的两次重音随具体对手变化。
const GUARDIANS={
	11:"bell",12:"wing",13:"ink",14:"woodbell",15:"leviathan",16:"roar",
	100:"anchor",101:"tide",102:"fire",103:"blade",104:"spirit",105:"papermix",
	106:"stamp",107:"guardbreak",108:"whirlpool",109:"spirit",110:"wing",111:"fire"
}
# 预备动作用短音。数秒长的登场声只给揭幕和变身，绝不随多段攻击重复。
const WINDUP={
	11:["clamp",.80],12:["wing",1.06],13:["thread",.91],14:["flywheel",1.02],
	15:["whirlpool",.88],16:["fire",.89],100:["anchor",.86],101:["shield",.85],
	102:["fire",1.08],103:["sweep",1.13],104:["clapper",.83],105:["thread",1.10],
	106:["spark",.90],107:["stamp",.79],108:["haul",.81],109:["spirit",1.11],
	110:["spark",.83],111:["fire",1.11],112:["papermix",.80]
}
# 专属音标沿用同一位守门人的声源。第二幕只改变它的力度、距离和速度。
const RETURNS={
	11:.88,12:1.09,13:.92,14:1.08,15:.87,16:1.06,100:1.12,101:.89,102:1.07,
	103:1.11,104:.89,105:1.09,106:1.08,107:.90,108:.86,109:1.08,110:.93,111:1.10,112:.91
}
const BACKUP={
	"blade":"slash","anchor":"impact","ink":"stamp","paw":"slash","cannon":"burst",
	"shield":"parry","wing":"card","bite":"impact","roar":"leviathan","spirit":"bell",
	"coin":"click","fire":"burst","guardbreak":"parry","tide":"burst","evolve":"leviathan",
	"heavy":"impact","draw":"card","papermix":"card","woodbell":"stamp","whirlpool":"ink","sweet":"bell"
}
# 原声的起音先按混好的 Ogg 测量，调速后在调度时等比修正。
const ATTACK_MS=preload("res://scripts/foley_onsets.gd").START
# 其余音色已经按短时响度平衡，补偿清脆高频与环境声掩蔽的差别。
const TRIM={
	"blade":.5,"slash":.35,"point":.2,"anchor":-.5,"ink":1.25,"paw":.55,"fin":.7,
	"coin":-.45,"bell":-1.35,"bellstrike":-.4,"guardbreak":-.6,"impact":.7,
	"shield":-.2,"brace":.8,"whirlpool":.75,"papermix":.35,"draw":.6,"tide":.5,
	"returning":1.35,"cannon":.55,"mirror":1.15,"lucky":.75,"burst":-.25,
	"headhit11":.6,"headhit100":-.6,"headhit101":.5,
	"headhit12":-1.3,"headhit102":-.9,"headhit103":-.2,
	"headhit13":.35,"headhit104":.45,"headhit105":-.7,
	"headhit14":.1,"headhit106":-.55,"headhit107":.35,
	"leviathan":.8,"headhit112":.2,"headhit108":-.2,"headhit109":.6,
	"headhit16":.2,"headhit110":-.7,"headhit111":.1
}
enum Priority { DETAIL, TEXTURE, CONTACT, KEY, FEATURE }
var _pool={}
var _pending=[]
var _last={}
var _recent=[]
var _clock=-10000
var _serial=0
var _scope=[]
var _opened=false
var _aim=-1
var _transitioned=""
var _reward={}
var _host:WeakRef
var _tree:WeakRef
var _pan_enabled=false
var _waiting:int:
	get:return _pending.size()

func _resolve(key:String) -> String:
	if _pool.has(key):return _pool[key]
	var chosen=key
	while not chosen.is_empty() and not ResourceLoader.exists("res://assets/audio/"+chosen+".ogg"):
		chosen=BACKUP.get(chosen,"")
	_pool[key]=chosen
	return chosen

func _beat(notes:Array,at:float,key:String,db:float,rate:float,pan:float,priority:int=Priority.TEXTURE):
	notes.append({"at":at,"key":key,"db":clampf(db,-19.,-4.),"rate":clampf(rate,.75,1.22),
		"pan":clampf(pan,-.45,.45),"priority":priority})

func _chain(notes:Array,old:Dictionary,now:Dictionary,at:float):
	var chain=str(now.get("combo",""))
	if now.get("art_count",0)>old.get("art_count",0):
		var h=int(old.hero)
		_beat(notes,.115,"stamp",-14.,1.09,LEFT,Priority.DETAIL)
		_beat(notes,.295,["fan","haul","brush","fan"][h],-10.2,[1.08,.84,.89,1.16][h],-.12,Priority.TEXTURE)
		var target=now.get("seal_cue",{}).get("target",-1)
		_beat(notes,IMPRINT,IMPRINTS[h],-5.9,[1.04,.97,1.02,1.01][h],_seat(target) if target>=0 else -.08,Priority.FEATURE)
		return
	var sound="burst"
	if "潮" in chain:sound="tide"
	elif "星" in chain:sound="spirit"
	elif "截" in chain:sound="parry"
	var pure="纯" in chain
	_beat(notes,at-.075,"stamp",-12.1,.96,LEFT*.5,Priority.DETAIL)
	_beat(notes,at,sound,-7.8 if pure else -8.7,1.04 if pure else .94,0,Priority.KEY)

func _tone(hero:int,form:int,through:bool,hard:bool)->String:
	if through:return ["point","bowwave","ink","fin"][hero]
	if hero==1 and hard:return "cannon"
	return WEAPONS[hero][clampi(form,0,2)]

func _follow(hero:int,index:int)->String:
	# 连击留住角色音色，不让铃声、重炮或长水声重复堆叠。
	match hero:
		0:return ["impact","slash","impact2","point","impact3"][(index-1)%5]
		1:return ["impact2","clapper","impact3"][(index-1)%3]
		2:return ["brush","ink","impact2"][(index-1)%3]
		_:return ["paw","fin","impact3"][(index-1)%3]

# 不播放动画的战斗没有分段记录。只取结算过的伤盾变化，不猜尚未生效的状态。
func _summary(old:Dictionary,now:Dictionary,at:float,cap:int,piercing:bool)->Array:
	var hurt=maxi(0,old.foe_hp-now.foe_hp)
	var wear=maxi(0,old.foe_block-now.foe_block)
	var count=clampi(now.get("impacts",0)-old.get("impacts",0),1,cap)
	var through=hurt>0 and wear==0 and (piercing or old.foe_block>0)
	var result=[]
	if wear>0:
		result.append({"slot":0,"at":at,"guard":at,"delta":Vector2i(0,-wear),"cracked":now.foe_block==0})
		if now.foe_block==0:at+=.036
	if hurt>0:
		for i in count:
			result.append({"slot":0,"at":at+i*FOLLOW,"delta":Vector2i(-maxi(1,roundi(float(hurt)/count)),0),"through":through})
	return result

func _contact(notes:Array,old:Dictionary,now:Dictionary,hero:int,at:float,pitch:float,chain:bool,art:bool=false,piercing:bool=false,form:int=-1,cap:int=4,cues:Dictionary={}) -> float:
	var strokes=cues.strikes if cues.has("strikes") else _summary(old,now,at,cap,piercing)
	var sounded={}
	var seq=0
	var last=at
	var split=false
	for step in strokes:
		var seat=_seat(step.slot)
		if step.delta.y<0:
			var broken=step.get("cracked",false)
			var key="guardbreak" if broken else "parry"
			_beat(notes,step.guard,key,-6.5 if broken else -7.6,.96 if broken else .90,seat,Priority.KEY if broken else Priority.CONTACT)
			split=split or broken
			last=maxf(last,step.guard)
		if step.delta.x>=0:continue
		last=maxf(last,step.at)
		# 合印本身就是这一段的命中，第三张牌不提前借用它的伤害音。
		if step.get("seal",false):continue
		var beat=roundi(step.at*1000.)
		if sounded.has(beat):continue
		sounded[beat]=true
		var hard=step.delta.x<=-16
		var through=step.get("through",false)
		var tone=_tone(hero,form,through,hard)
		if art:tone=["blade","cannon","whirlpool","paw"][hero]
		if seq>0:tone=_follow(hero,seq)
		var gain=(-7.2 if chain else -5.9)-minf(4.,seq*1.35)-(1.2 if split else 0.)
		var speed=pitch+[0.,.043,-.058,.073,-.036,.028][seq%6]-(.08 if hard else 0.)
		var pan=seat+[0.,-.072,.045,-.045,.06,-.055][seq%6]
		_beat(notes,step.at,tone,gain,speed,pan,Priority.CONTACT if seq==0 or seq==1 else Priority.TEXTURE)
		if seq==0 and hard and not split and not chain and not through and tone!="cannon":
			_beat(notes,step.at+.037,"heavy",-9.4,.86,seat*.78,Priority.TEXTURE)
		seq+=1
	return last

func _play_card(notes:Array,p,old:Dictionary,now:Dictionary,index:int,hero:int,chain:bool,cues:Dictionary={}) -> float:
	var id=old.hand[index] if index in range(old.hand.size()) else ""
	var card=p.book.card(id) if id!="" else {}
	var suit=clampi(card.get("suit",0),0,2)
	var pitch=[1.025,.94,1.055][suit]-.026*card.get("cost",1)
	var at=COMBO if chain else FIRST
	var hit=old.foe_hp>now.foe_hp or old.foe_block>now.foe_block
	var swing=hit
	if cues.has("strikes"):
		hit=not cues.strikes.is_empty()
		swing=cues.strikes.any(func(s):return not s.get("seal",false))
	var form=Stroke.form(id)
	var hand=now.get("hand",[])
	var recovery=hero==0 and card.get("fx",[]).any(func(fx):return fx[0] in ["reel","recall","borrow"])
	var removed=card.get("fx",[]).any(func(fx):return fx[0]=="ex")
	var saved_blade=recovery and now.get("returned_blade",false) and now.get("spent",0)<old.get("spent",0)+int(not removed)
	var hands=not old.hand.is_empty() and hand.size()>=old.hand.size()
	var wash="wet" in old.hand and "wet" not in hand
	var opened=old.get("sealed",-1)>=0 and now.get("sealed",-1)<0 and now.get("combo_count",0)>old.get("combo_count",0)
	var trick=now.get("art_count",0)>old.get("art_count",0)
	var guard=now.block>old.block+int(now.get("seal_cue",{}).get("guard",0))
	var healed=now.hp>old.hp
	var power=card.get("kind","")=="power"
	var last=at
	var side=clampf((index-(old.hand.size()-1)*.5)*.068,-.38,.38)
	if not chain and (index>=0 or hit):
		_beat(notes,.016,"papermix",-12.3 if swing else -10.6,pitch,side,Priority.DETAIL)
	if swing:
		var start=GESTURE[hero]
		if hero==1 and Stroke.lantern(id):start="woodbell"
		_beat(notes,maxf(.032,at-.114),start,-10.0 if not chain else -12.,pitch,LEFT,Priority.TEXTURE)
	if hit:
		var piercing=false
		for fx in card.get("fx",[]):
			if fx[0] in ["pierce","mirror"] and fx[2]=="":piercing=true
		last=_contact(notes,old,now,hero,at,pitch,chain,false,piercing,form,Stroke.limit(id),cues)
	if chain:_chain(notes,old,now,at)
	if power:
		_beat(notes,at,"press",-7.2,pitch,LEFT,Priority.CONTACT)
	elif not chain and not hit and not guard and not hands and not healed and not saved_blade:
		var prep=["sweep","haul","brush","sparkle"][hero]
		if hero==1 and Stroke.lantern(id):prep="woodbell"
		_beat(notes,at,prep,-7.8,pitch,LEFT*.57,Priority.CONTACT)
	if guard:
		_beat(notes,at+(.036 if swing else 0.),"brace",-10.0 if swing else -6.8,pitch,LEFT,Priority.TEXTURE if swing else Priority.CONTACT)
	if saved_blade:
		_beat(notes,at+.058,"recall",-8.1,1.,-.13,Priority.CONTACT)
	if wash or opened:
		_beat(notes,at+.027,"fresh" if wash else "unlock",-7.3,1.,-.04,Priority.KEY)
	elif hands and not saved_blade and not (trick and hero==3):
		_beat(notes,at+(.073 if swing or guard or chain else 0.),"draw",-10.7 if swing or chain else -8.0,1.02,LEFT*.61,Priority.TEXTURE if swing or guard else Priority.CONTACT)
	if hero==3 and now.get("chimes",0)>old.get("chimes",0):
		_beat(notes,at+.09,"bell",-8.8,1.13,LEFT,Priority.CONTACT)
	if hero==1 and not trick and now.get("cargo",0)!=old.get("cargo",0):
		_beat(notes,at+.082,"clapper",-10.2,1.08 if now.cargo>old.cargo else .85,LEFT,Priority.TEXTURE)
	if healed:
		_beat(notes,at+(.084 if hit or guard else 0.),"fresh",-8.5,.91,LEFT,Priority.CONTACT)
	elif now.hp<old.hp:
		_beat(notes,at+.046,"impact",-9.7,.85,LEFT,Priority.KEY)
	return last

func _art(notes:Array,old:Dictionary,now:Dictionary,hero:int,_index:int) -> float:
	var branch=preload("res://scripts/post_arts.gd").FORM[hero]
	var tone=ART[hero][branch]
	var hit=now.foe_hp<old.foe_hp or now.foe_block<old.foe_block
	var last=ART_HIT
	# 角色短音色的尾音较长，只在这场第一次发动合印时出现。
	if old.get("art_count",0)==0:
		_beat(notes,.029,"hero"+str(hero),-13.8,1.0,LEFT,Priority.DETAIL)
	if hero==3 and branch!=2:
		var won=now.get("win_bet",false)
		_beat(notes,.108,"draw",-10.6,1.03,-.16)
		tone="coin" if won else "woodbell"
		_beat(notes,ART_HIT,tone,-7.2 if won else -9.8,1.07 if won else .78,.04,Priority.KEY)
	elif not hit:
		_beat(notes,ART_HIT,tone,-6.5,1.01-.04*branch,LEFT,Priority.CONTACT)
	if hit:
		last=_contact(notes,old,now,hero,ART_HIT,.97,false,true,hero==2 and branch==1)
		if hero==3 and branch==2:_beat(notes,ART_HIT+.069,"coin",-7.6,.94,.1)
	elif now.block>old.block and tone!="shield":
		_beat(notes,ART_HIT+.069,"shield",-9.4,.92,LEFT)
	return last

func _seat(index:int) -> float:
	# 主位偏右，两个护卫或部件分别靠里、靠外。最窄屏幕也保留左右辨识度。
	return [RIGHT,.13,.41][clampi(index,0,2)]

func _focus(view:Dictionary,slot:int) -> Dictionary:
	var units=view.get("targets",[])
	if slot<=0 or slot>=units.size():return view
	var copy=view.duplicate()
	copy.foe_hp=units[slot].hp
	copy.foe_block=units[slot].block
	return copy

func _fragments(notes:Array,old:Dictionary,now:Dictionary,at:float,ending:bool,cues:Dictionary):
	var units=old.get("targets",[])
	var after=now.get("targets",[])
	if units.is_empty() or units.size()!=after.size():return
	var report=now.get("last_attack",{})
	for i in units.size():
		if units[i].hp<=0 or after[i].hp>0 or units[i].id!=after[i].id:continue
		if i==0 and now.get("outcome","")=="win":continue
		var moment=at
		for stroke in cues.get("strikes",[]):
			if stroke.slot==i and stroke.delta.x<0:moment=maxf(moment,stroke.at)
		if ending:moment=.07 if report.get("ink_kill",false) and i==report.get("ink_target",-1) else REFLECT
		if ending and report.get("deferred_hit",{}).get("index",-1)==i:moment=NEXT_HIT
		if units[i].kind=="part":
			# 拆毁部件与消耗数值护盾的音色不同，拆毁还带有该守门人的回声。
			moment=cues.get("breaks",{}).get(i,moment)
			_beat(notes,moment+SHATTER_DELAY,"shards",-6.4,.89,_seat(i),Priority.KEY)
			var echo="whirlpool" if old.enemy==15 else GUARDIANS.get(old.enemy,"anchor")
			_beat(notes,moment+.166,echo,-12.1,.94,RIGHT)
		else:
			moment=cues.get("falls",{}).get(i,moment)
			_beat(notes,moment+.045,"fall",-8.6,.88,_seat(i),Priority.CONTACT)
		# 多目标连斩只保留第一声拆毁反馈，后续由武器连击承接。
		break

static func order_beat(order:Dictionary,position:int)->float:
	if order.has("crossfire"):return THROUGH if order.crossfire.spill>0 else INTERCEPT
	if order.has("backstitch"):return INTERCEPT
	return FOE_HIT+position*FORMATION

static func reply_beat(slot:int,paired:bool)->float:
	if not paired:return REFLECT
	return FRONT_REPLY if slot==0 else REAR_REPLY

func _enemy_part(notes:Array,report:Dictionary,at:float,pan:float,boss:bool,cover:Dictionary,conclude:bool,backup:bool,keeper:int,pattern:String,received:Dictionary) -> float:
	var count=clampi(report.get("hits",0),0,4)
	var force=report.get("per_hit",0)
	var loss=report.get("loss",0)
	var kind=report.get("kind","pulse")
	var pitch=.87 if boss else .98
	var softer=-1.6 if backup else 0.
	if report.get("interrupted",false):
		_beat(notes,at,"interrupt",-6.8+softer,.93,pan,Priority.KEY)
		if not backup:_beat(notes,at+.067,"woodbell",-11.5,1.09,0,Priority.DETAIL)
		return at
	if report.has("backstitch"):
		var snapped=report.backstitch.snapped
		_beat(notes,at-.17,"thread",-9.6,1.1,.41,Priority.DETAIL)
		if snapped:
			_beat(notes,at,"pin",-6.6,1.17,.41,Priority.CONTACT)
		elif report.get("healed",0)>0:
			_beat(notes,at,"spirit",-8.4,1.05,.12,Priority.CONTACT)
		return at
	if report.has("crossfire"):
		var shot=report.crossfire
		var metal=report.get("id",4)!=6
		_beat(notes,INTERCEPT-.153,"flywheel" if metal else "spark",-9.8,.98,.41,Priority.DETAIL)
		if shot.hp+shot.shield>0:
			var strike="shield" if shot.hp==0 else ("guardbreak" if shot.shield>0 else "point")
			_beat(notes,INTERCEPT,strike,-6.9,.94,.12,Priority.CONTACT)
		if shot.spill<=0:return at
	elif count==0 or force==0:
		# 敌人只是架势、蓄力或施法时，只有右侧准备声。
		var key="spirit" if report.get("healed",0)>0 else FOE.get(kind,"tide")
		_beat(notes,at,key,-8.6+softer,pitch,pan,Priority.CONTACT)
		return at
	elif boss and not backup and WINDUP.has(keeper):
		var cue=WINDUP[keeper]
		_beat(notes,at-.152,cue[0],-10.9,cue[1],pan,Priority.TEXTURE)
	else:
		var form=Stroke.contact(report.get("id",keeper),kind,pattern)
		var material=MATERIAL.get(form,FOE.get(kind,"gust"))
		if material=="blade":material="sweep"
		_beat(notes,at-.152,material,-10.6+softer,pitch,pan,Priority.DETAIL if backup else Priority.TEXTURE)
	for j in count:
		var when=at+FOLLOW*j
		var receipt=received.get(Vector2i(report.get("index",0),j),{})
		var stopped=loss==0 or cover.guard>=force
		var split=not stopped and cover.guard>cover.cut and cover.guard<force
		var wound=when+.036
		if not receipt.is_empty():
			when=receipt.guard
			stopped=receipt.delta.x>=0
			split=not stopped and receipt.delta.y<0
			wound=receipt.wound
		var sound=STRIKE[j%3]
		var db=(-6.3 if j==0 else -8.1)+softer
		var priority=Priority.CONTACT if j==0 else Priority.TEXTURE
		if stopped:
			sound="parry" if cover.cut>0 else "shield"
			db-=1.
		elif split:
			sound="guardbreak"
			priority=Priority.KEY
			if not receipt.is_empty() or loss>=6:
				_beat(notes,wound,"heavy" if force>=14 else "impact",-8.7,.93,LEFT,Priority.CONTACT)
		else:
			if force>=14:sound="heavy"
			elif kind=="pierce" and j==0:sound="point"
			if j==0:priority=Priority.KEY
		if conclude and j==count-1:priority=Priority.KEY
		var position=LEFT+[0.,.065,-.04,.074][j]
		var speed=(.99 if stopped else pitch)+[0.,.058,-.052,.023][j]
		_beat(notes,when,sound,db,speed,position,priority)
		cover.guard=maxi(0,cover.guard-force)
		cover.cut=maxi(0,cover.cut-force)
	return at+(count-1)*FOLLOW

func _enemy(notes:Array,old:Dictionary,now:Dictionary,hero:int,boss:bool,cues:Dictionary) -> float:
	var hit=now.get("last_attack",{})
	var ink=hit.get("ink",0)
	var acts=hit.get("actions",[])
	if old.get("life_bar",{}).get("down",false) and acts.is_empty():return 0.
	if not cues.is_empty() and not old.get("hand",[]).is_empty() and now.get("turn",0)>old.get("turn",0):
		_beat(notes,.026,"discard",-12.2,.97,0.,Priority.DETAIL)
	if ink>0:
		_beat(notes,.07,"silt",-7.5,.94,_seat(hit.get("ink_target",0)),Priority.CONTACT)
		# 墨潮击倒护卫并不会取消其余敌人的行动。
		if hit.get("ink_kill",false) and acts.is_empty():return .07
	if hit.get("fell",false) and acts.is_empty():return .07 if ink>0 else 0.
	if acts.is_empty():acts=[hit]
	var cut=old.get("cut",0)
	var cover={"guard":cut+old.block,"cut":cut}
	var last=FOE_HIT
	var reflected=-1
	var crossed=0
	var paired=false
	var answers=[]
	for i in mini(3,acts.size()):
		var report=acts[i]
		var pan=_seat(report.get("index",0))
		var death=now.get("outcome","")=="lose" and i==acts.size()-1
		var main=report.get("index",0)==0
		paired=paired or report.has("crossfire") or report.has("backstitch")
		crossed+=int(report.get("crossfire",{}).get("hp",0))
		if report.get("reflected",0)>0:answers.append(int(report.get("index",0)))
		var stop=_enemy_part(notes,report,order_beat(report,i),pan,boss,cover,death,not main,
			old.enemy,old.get("pattern","") if main else "",cues.get("received",{}))
		last=maxf(last,stop)
		if report.get("reflected",0)>0:reflected=report.get("index",0)
	var returned=hit.get("reflected",0)>0 or hit.get("reflected_kill",false)
	var dream=old.get("dream",0)>0 and now.get("dream",0)==0 and hero==2
	var delayed=hit.get("deferred_hit",{})
	var late=delayed.get("loss",0) if delayed.get("index",-1)==0 else 0
	if paired and not answers.is_empty():
		for index in answers:
			var beat=reply_beat(index,true)
			_beat(notes,beat,COUNTER[hero],-7.8,1.052,_seat(index),Priority.KEY)
			last=maxf(last,beat)
	if dream or (not paired and returned) or (answers.is_empty() and old.foe_hp-now.foe_hp>ink+late+crossed):
		var answer="whirlpool" if dream else COUNTER[hero]
		_beat(notes,REFLECT,answer,-7.0,1.052,_seat(maxi(0,reflected)),Priority.KEY)
		last=maxf(last,REFLECT)
	if not delayed.is_empty():
		_beat(notes,NEXT_HIT,["blade","anchor","ink","coin"][hero],-9.7,1.12,_seat(delayed.index),Priority.CONTACT)
		last=NEXT_HIT
	if now.get("outcome","")=="" and now.get("turn",0)>old.get("turn",0) and not now.get("hand",[]).is_empty():
		var reveal=cues.get("reveal",maxf(.40,last+.018))
		if now.get("phase",1)==old.get("phase",1):
			_beat(notes,reveal+.032,"draw",-11.7,.97,-.14,Priority.TEXTURE)
			_hand_status(notes,now,reveal,cues.get("ready",reveal+.113))
	return last

func _hand_status(notes:Array,now:Dictionary,reveal:float,ready:float):
	var hit=now.get("last_attack",{})
	var slot=now.get("sealed",-1)
	var side=clampf((slot-(now.hand.size()-1)*.5)*.065,-.24,.24)
	# 只看实际收到的牌和战报。标记不能提前泄露下一手，也不能把烫手牌当作已烧毁。
	if hit.get("burned",-1)>=0:_beat(notes,maxf(.016,reveal-.16),"burn",-8.7,.92,-.07,Priority.CONTACT)
	if slot>=0:_beat(notes,maxf(reveal,ready-.05),"lock",-7.5,1.0,side,Priority.KEY)
	elif "wet" in now.hand:_beat(notes,reveal+.067,"snag",-7.9,1.09,-.12,Priority.CONTACT)
	elif now.get("fragile",0)>0:_beat(notes,reveal+.069,"fracture",-8.1,.9,LEFT,Priority.CONTACT)
	elif now.get("weakened",0)>0:_beat(notes,reveal+.056,"wane",-8.4,.94,LEFT,Priority.CONTACT)
	if now.get("kindled",-1)>=0 and now.get("threat",{}).get("pending",false) and hit.get("burned",-1)<0:
		_beat(notes,reveal+.091,"burn",-12.,1.16,.125,Priority.TEXTURE)

func _notes(p,old:Dictionary,now:Dictionary,action:String,index:int,cues:Dictionary={}) -> Array:
	var notes=[]
	var hero=clampi(old.hero,0,3)
	var boss=p.book.is_boss(old.enemy)
	var last=0.
	var slot=old.get("target",0)
	if action!="end" and slot>0:
		# 只读上一次瞄准的位置。击破后战斗会自动切换目标。
		old=_focus(old,slot)
		now=_focus(now,slot)
	var primary=FIRST
	match action:
		"play":
			var chain=now.get("combo_count",0)>old.get("combo_count",0) or not str(now.get("combo","")).is_empty()
			primary=COMBO if chain else FIRST
			last=_play_card(notes,p,old,now,index,hero,chain,cues)
			if now.get("art_count",0)>old.get("art_count",0):last=maxf(last,IMPRINT)
		"end":last=_enemy(notes,old,now,hero,boss,cues)
		"art":
			last=_art(notes,old,now,hero,index)
			primary=ART_HIT
		_:return []
	if action!="end" and slot>0:
		for n in notes:
			if n.pan>.185 and cues.is_empty() and n.key not in IMPRINTS:
				n.pan=clampf(n.pan+_seat(slot)-RIGHT,.055,.445)
	_fragments(notes,old,now,primary,action=="end",cues)
	if now.get("outcome","")=="lose":
		_beat(notes,last+.107,"roar",-7.8,.78,.07,Priority.FEATURE)
	elif now.get("outcome","")=="win":
		# 胜利主题在战利品页才响起，最后一击留给武器自身的尾音。
		if boss:_beat(notes,last+.092,"hull",-8.5,.86,RIGHT*.57,Priority.KEY)
		elif old.foe_hp>0 and now.foe_hp==0 and not _already_fell(notes):
			_beat(notes,last+.086,"fall",-9.3,.99,_seat(slot),Priority.CONTACT)
	elif boss and now.get("phase",1)>old.get("phase",1):
		# 第二幕在结束回合后 490ms 揭幕。若同帧有反弹，留一点余地给反击。
		var reveal=maxf(CHANGE+.035,last+.066)
		var herald=call_sign(old.enemy)
		if herald!="":
			# 给这声独奏让位。保留本轮的命中与反弹，取消换轮抽牌的纸声。
			for i in range(notes.size()-1,-1,-1):
				if notes[i].key=="draw":notes.remove_at(i)
			var speed=1.075 if old.enemy==112 and now.phase==3 else RETURNS.get(old.enemy,.94)
			_beat(notes,reveal,herald,-4.9,speed,.052,Priority.FEATURE)
		else:
			_beat(notes,reveal,"evolve",-5.5,.95,.04,Priority.FEATURE)
			_beat(notes,reveal+.147,GUARDIANS.get(old.enemy,"roar"),-11,.83,RIGHT,Priority.TEXTURE)
	return notes

func _already_fell(notes:Array)->bool:
	return notes.any(func(n):return n.key=="fall")

func call_sign(enemy:int) -> String:
	# 对应守门人的长音只在入场和换幕时使用。
	if enemy==112:return _resolve("headhit112")
	if enemy==15:return _resolve("leviathan")
	if not GUARDIANS.has(enemy):return ""
	return _resolve("headhit"+str(enemy))

func _opening(view:Dictionary,boss:bool,elite:bool) -> Array:
	var notes=[]
	if boss:
		var herald=call_sign(view.enemy)
		if herald!="":
			_beat(notes,maxf(.104,ATTACK_MS[herald]*.001),herald,-5.5,1.,.20,Priority.FEATURE)
			return notes
		_beat(notes,.104,GUARDIANS.get(view.enemy,"roar"),-8.8,.87,RIGHT,Priority.KEY)
		_beat(notes,.265,"draw",-10.4,.92,LEFT)
	elif elite:
		_beat(notes,.10,"anchor",-8.6,1.03,RIGHT,Priority.KEY)
		_beat(notes,.19,"draw",-10.8,.99,LEFT)
	else:
		_beat(notes,.068,"draw",-8.9,.97,LEFT*.54,Priority.CONTACT)
	if view.get("delivered","")!="":
		_beat(notes,.255,"woodbell",-8.6,1.10,LEFT,Priority.KEY)
	return notes

func _pages(kind:String,hero:int) -> Array:
	var notes=[]
	var pitch=[1.02,.93,.98,1.064][clampi(hero,0,3)]
	match kind:
		"relic":_beat(notes,.12,"sweet",-9.6,pitch,.05,Priority.CONTACT)
		"shop":_beat(notes,.093,"woodbell",-10.2,.91,.16,Priority.CONTACT)
		"card":_beat(notes,.082,"draw",-9.7,pitch,-.14,Priority.CONTACT)
		"letter","event","drift":_beat(notes,.103,"folio",-10.4,pitch,-.08,Priority.CONTACT)
		"bounty":_beat(notes,.08,"folio",-9.7,pitch,-.11,Priority.CONTACT)
		"talent":
			_beat(notes,.092,"spirit",-10.3,pitch*.91,.08,Priority.CONTACT)
			_beat(notes,.245,HERO[hero],-12.3,pitch,LEFT,Priority.DETAIL)
		"region":_beat(notes,.13,"tide",-11.0,.86,.02,Priority.CONTACT)
	return notes

# 一个短队列覆盖整场，同时只监听一份 process_frame，不为每段连击启动独立的计时器。
# 时间以绝对毫秒记录，低帧率时丢弃迟到的装饰音，切出当前页面则立即撤销剩余音符。
func _context(p) -> Array:
	var d=p.v.d
	var page=d.get("page",{})
	return [p.screen,p.get("modal"),d.get("seed_value",-1),d.get("chapter",0),d.get("floor",0),d.get("stage",""),
		page.get("kind",""),page.get("battle_seed",-1),page.get("title","")]

func _run_id(p,hero:int) -> Array:
	var d=p.v.d
	return [d.get("seed_value",-1),d.get("chapter",0),d.get("map_id",-1),hero]

# Capture tests override this single clock at their fixed movie frame rate.
func _now_ms()->int:
	return Time.get_ticks_msec()

func _sleep():
	var loop=_tree.get_ref() if _tree!=null else null
	if loop!=null and loop.process_frame.is_connected(_drain):loop.process_frame.disconnect(_drain)
	_tree=null

func _clear():
	_pending.clear()
	_sleep()

func silence():
	_clear()
	_recent.clear()
	_last.clear()
	_clock=-10000

# 重开同一战时种子和站点完全相同。将新棋盘与上一次的开场隔开，
# 只在显式 begin 时送出新登场声。继续手牌和静音恢复都不会重播。
func reset_board():
	silence()
	_scope=[]
	_opened=false
	_aim=-1
	_reward={}
	_transitioned=""

func _enter(p) -> bool:
	var scope=_context(p)
	if _host==null or _host.get_ref()!=p or _scope!=scope:
		silence()
		_scope=scope
		_host=weakref(p)
		_pan_enabled=Callable(p,"sound").get_argument_count()>=4
		_opened=false
		_aim=-1
		_transitioned=""
		_clock=-10000
	return p.screen=="run" and p.is_inside_tree()

func _dispatch(p,beat:Dictionary,tick:int):
	var key=beat.key
	if key.is_empty():return
	var priority=beat.priority
	var since=tick-_last.get(key,-5000)
	if since<32 or (since<98 and priority<Priority.CONTACT):return
	while not _recent.is_empty() and tick-_recent.front()>217:_recent.pop_front()
	var pressure=_recent.size()
	var together=0
	for recent in _recent:
		if tick-recent<31:together+=1
	if priority<Priority.CONTACT and (together>=2 or pressure>=5):return
	if together>=3 and priority<Priority.KEY:return
	# 相邻同源片段让后拍退后一点。前景重叠时压低弱拍，保持主重音清晰。
	var db=beat.db+TRIM.get(key,0.)-minf(3.4,maxi(0,pressure-1)*.68)-together*1.35
	if since<215:db-=2.3
	_last[key]=tick
	_recent.append(tick)
	db=clampf(db,-19.,-4.)
	if _pan_enabled:p.sound(key,db,beat.rate,beat.pan)
	else:p.sound(key,db,beat.rate)

func _drain():
	var p=_host.get_ref() if _host!=null else null
	if p==null or not p.is_inside_tree() or _context(p)!=_scope or not p._motion:
		_clear()
		return
	var tick=_now_ms()
	while not _pending.is_empty() and _pending.front().due<=tick+3:
		var beat=_pending.pop_front()
		var allowed=114 if beat.priority>=Priority.CONTACT else 63
		if beat.priority==Priority.FEATURE:allowed=365
		if tick-beat.due<=allowed:_dispatch(p,beat,tick)
	if _pending.is_empty():_sleep()

func _by_importance(a:Dictionary,b:Dictionary) -> bool:
	return a.priority>b.priority if a.priority!=b.priority else a.due<b.due

func _by_time(a:Dictionary,b:Dictionary) -> bool:
	return a.due<b.due if a.due!=b.due else a.priority>b.priority

func _arrange(p,notes:Array,active:bool=false):
	if notes.is_empty():return
	_serial+=1
	var tick=_now_ms()
	var rapid=active and tick-_clock<181
	if active:_clock=tick
	if not p._motion:
		_clear()
	else:
		# 快速出牌时保留已经起势的首击，收掉上次动作的纸声和装饰性尾音。
		for i in range(_pending.size()-1,-1,-1):
			var prior=_pending[i]
			if prior.priority<Priority.CONTACT or (_serial-prior.sequence>2 and prior.priority<Priority.FEATURE):
				_pending.remove_at(i)
	var lower=_serial%2==0
	for i in notes.size():
		var beat=notes[i]
		if rapid and beat.priority<Priority.CONTACT:continue
		if not p._motion and beat.priority<Priority.CONTACT:continue
		beat.key=_resolve(beat.key)
		if beat.key=="":continue
		var wobble=sin(_serial*2.61+i*1.79)*.025
		if beat.key in ["victory","leviathan"] or beat.key in IMPRINTS or beat.key.begins_with("headhit"):wobble=0.
		elif lower:wobble-=.018
		beat.rate=clampf(beat.rate+wobble,.75,1.22)
		beat.pan=clampf(beat.pan,-.45,.45)
		beat.sequence=_serial
		beat.due=tick+maxi(0,roundi(beat.at*1000.-ATTACK_MS.get(beat.key,15)/beat.rate))
		_pending.append(beat)
	if not p._motion:
		_pending.sort_custom(_by_importance)
		for i in mini(2,_pending.size()):_dispatch(p,_pending[i],tick)
		_pending.clear()
		return
	if _pending.size()>CAP:
		_pending.sort_custom(_by_importance)
		_pending.resize(CAP)
	_pending.sort_custom(_by_time)
	_drain()
	if not _pending.is_empty() and _tree==null:
		var loop=p.get_tree()
		_tree=weakref(loop)
		loop.process_frame.connect(_drain)

# Entry cues follow the same clock as the rig. Never enqueue a delayed
# landing: a skipped entrance or a restored hand must fall silent at once.
func arrival(p,h:Dictionary,previous:float):
	if not p._motion or previous>=h.age or not p.has_method("sound"):return
	var main=["sweep","haul","brush","bell"][h.hero]
	var when=[[.61,.57,.40,.53],[.66,.51,.46,.33],[.49,.49,.52,.39],[.35,.59,.54,.44]][h.hero][h.form]
	var rate=[1.12,.93,1.07,1.15][h.hero]+.025*(h.form-1.5)
	var hit=when*preload("res://scripts/arrivals.gd").DURATION-ATTACK_MS[main]*.001/rate
	if previous<hit and hit<=h.age and h.age-hit<.085:
		p.sound(main,[-14.,-12.,-13.,-12.][h.hero],rate,LEFT)
	if h.hero==2:return
	for j in h.steps.size():
		var foot=([["heel","heel2"],["heel2","heel"],[],["softstep","softstep"]])[h.hero][j]
		var pitch=(.82 if h.hero==1 else 1.11)+.072*j
		var time=h.steps[j].y*preload("res://scripts/arrivals.gd").DURATION-ATTACK_MS[foot]*.001/pitch
		if previous<time and time<=h.age and h.age-time<.064:
			p.sound(foot,-16. if h.hero!=1 else -15.,pitch,LEFT-.05)

func begin(p,view:Dictionary):
	if view.is_empty() or not _enter(p) or _opened or p.v.d.get("stage","")!="battle":return
	_opened=true
	_aim=view.get("target",0)
	_reward={}
	var elite=p.v.d.page.get("elite",false)
	_arrange(p,_opening(view,p.book.is_boss(view.enemy),elite))

func target(p,view:Dictionary):
	if not _enter(p) or p.v.d.get("stage","")!="battle":return
	var units=view.get("targets",[])
	var slot=view.get("target",-1)
	if slot not in range(units.size()) or slot==_aim or units[slot].hp<=0:return
	_aim=slot
	var key="woodbell" if units[slot].kind=="part" else "sparkle"
	var sample=_resolve(key)
	var tick=_now_ms()
	if tick-_last.get(sample,-400)<74:return
	# 瞄准的提示不能挤掉尚未落下的上一张牌。
	_dispatch(p,{"key":sample,"db":-10.5,"pan":_seat(slot),"rate":[.97,.89,1.08][slot],"priority":Priority.CONTACT},tick)

func transition(p,kind:String,hero:int):
	var back_to_counter=_transitioned in ["upgrade","erase"] and kind in ["shop","camp","bounty","drift","event"]
	if not _enter(p):return
	var name=p.v.d.get("page",{}).get("kind","")
	if not _reward.is_empty() and (_reward.run!=_run_id(p,hero) or _now_ms()>_reward.deadline):
		_reward={}
	if kind=="win":
		if _reward.is_empty() or p.v.d.get("stage","")=="battle":return
		var boss=_reward.boss
		_reward={}
		_clear()
		_transitioned=name
		var notes=[]
		if boss:
			_beat(notes,.14,"victory",-6.4,1.,0.,Priority.FEATURE)
		else:
			notes=_pages(name,hero)
			if name!="relic":_beat(notes,.183,"woodbell",-9.6,1.03,.09,Priority.KEY)
		_arrange(p,notes)
		return
	if name!=kind or _transitioned==kind:return
	# enter_stage 先送达战利品所在页，再发 win。合并成一次提示，避免胜利主题和宝箱声相撞。
	if not _reward.is_empty() and kind in ["relic","card","bounty","letter","drift","map"]:return
	_transitioned=kind
	if not back_to_counter:_arrange(p,_pages(kind,hero))

func cue(p,old_view:Dictionary,new_view:Dictionary,action:String,index:int=-1,reveal_after:float=0.,cues:Dictionary={}):
	if old_view.is_empty() or new_view.is_empty() or not _enter(p):return
	if p.v.d.get("stage","")!="battle":return
	_aim=new_view.get("target",0)
	var notes=_notes(p,old_view,new_view,action,index,cues)
	if notes.is_empty():return
	if reveal_after>0. and new_view.get("phase",1)>old_view.get("phase",1):
		for note in notes:
			if note.priority==Priority.FEATURE:note.at=maxf(note.at,reveal_after+.035)
	_reward={}
	if new_view.get("outcome","")=="win":
		_reward={"boss":p.book.is_boss(old_view.enemy),"run":_run_id(p,old_view.hero),"deadline":_now_ms()+4000}
	_arrange(p,notes,true)
