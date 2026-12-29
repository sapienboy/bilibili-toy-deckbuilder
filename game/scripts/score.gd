extends RefCounted
## 攻击与回信的时刻对应 battle_fx.gd。这里的时间指观众听到响声的时刻。
## 编排只读战斗快照，不用游戏的随机数。混音、音量及设备静音由 main 统一管理。
const FIRST=.16
const COMBO=.24
const IMPRINT=.57
const ART_HIT=.22
const FOE_HIT=.26
const FOLLOW=.065
const FORMATION=.09
const REFLECT=.50
const NEXT_HIT=.645
const CHANGE=.49
const CAP=12
const LEFT=-.28
const RIGHT=.28
const HERO=["blade","anchor","ink","paw"]
const Stroke=preload("res://scripts/stroke_form.gd")
# Timbral changes replace existing notes. They do not stack additional
# voices over the attack or take a channel away from a shield break.
const WEAPONS=[["slash","slash","blade"],["anchor","anchor","anchor"],["ink","spirit","ink"],["paw","bell","blade"]]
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
	11:["bell",.87],12:["wing",1.06],13:["ink",.91],14:["woodbell",1.02],
	15:["whirlpool",.88],16:["fire",.89],100:["anchor",.86],101:["shield",.85],
	102:["blade",1.08],103:["slash",1.13],104:["spirit",.83],105:["papermix",1.10],
	106:["stamp",.90],107:["woodbell",.79],108:["cannon",.81],109:["spirit",1.11],
	110:["wing",.83],111:["fire",1.11],112:["papermix",.80]
}
# 专属音标沿用同一位守门人的声源。第二幕只改变它的力度、距离和速度。
const RETURNS={
	11:.88,12:1.09,13:.92,14:1.08,15:.87,16:1.06,100:1.12,101:.89,102:1.07,
	103:1.11,104:.89,105:1.09,106:1.08,107:.90,108:.86,109:1.08,110:.93,111:1.10
}
const BACKUP={
	"blade":"slash","anchor":"impact","ink":"stamp","paw":"slash","cannon":"burst",
	"shield":"parry","wing":"card","bite":"impact","roar":"leviathan","spirit":"bell",
	"coin":"click","fire":"burst","guardbreak":"parry","tide":"burst","evolve":"leviathan",
	"heavy":"impact","draw":"card","papermix":"card","woodbell":"stamp","whirlpool":"ink","sweet":"bell"
}
# 按各段原声起音至第一个清晰瞬态的实测时长，单位为毫秒。加减速后需等比修正。
const ATTACK_MS={
	"anchor":22,"bell":144,"bite":181,"blade":70,"burst":131,"cannon":21,"card":93,
	"click":138,"coin":14,"fire":55,"impact":99,"ink":26,"leviathan":32,"parry":108,
	"paw":109,"roar":47,"shield":19,"slash":112,"spirit":23,"stamp":132,"wing":139,
	"hero0":12,"hero1":22,"hero2":13,"hero3":13,"victory":138,
	"guardbreak":19,"tide":26,"evolve":78,"heavy":29,"draw":53,"papermix":24,
	"woodbell":18,"whirlpool":49,"sweet":39,
	"headhit11":25,"headhit12":40,"headhit13":111,"headhit14":65,"headhit16":47,
	"headhit100":39,"headhit101":25,"headhit102":86,"headhit103":42,
	"headhit104":95,"headhit105":134,"headhit106":31,"headhit107":32,
	"headhit108":101,"headhit109":22,"headhit110":70,"headhit111":85
}
# 以最强的约 80ms 短窗做相对修正，削低尖锐碰撞声，给墨滴、护盾和铜钱留出空间。
const TRIM={
	"impact":-2.2,"parry":-2.5,"blade":-1.25,"bell":-1.9,"fire":-1.9,"bite":-1.4,
	"anchor":-.85,"cannon":-1.25,"roar":-.8,"stamp":-.55,"spirit":.6,"ink":2.2,
	"shield":1.8,"coin":2.4,"card":.5,"burst":.8,"hero3":1.2,"guardbreak":-.9,
	"whirlpool":-4.1,"evolve":-2.3,"heavy":-1.5,"sweet":1.6,"draw":1.8,"tide":.8,
	"headhit11":-2.4,"headhit12":1.4,"headhit13":1.4,"headhit14":-2.4,"leviathan":-.3,"headhit16":-1.,
	"headhit100":-.3,"headhit101":-.9,"headhit102":1.5,"headhit103":1.3,
	"headhit104":-2.2,"headhit105":-.4,"headhit106":-1.,"headhit107":-.9,
	"headhit108":-2.4,"headhit109":.2,"headhit110":-1.5,"headhit111":-5.1
}
# 同一动作在低动效、快速出牌、普通播放时共享同一组重要性。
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
	notes.append({"at":at,"key":key,"db":db,"rate":rate,"pan":pan,"priority":priority})

func _chain(notes:Array,old:Dictionary,now:Dictionary,at:float):
	var chain=str(now.get("combo",""))
	if now.get("art_count",0)>old.get("art_count",0):
		var h=int(old.hero)
		_beat(notes,.115,"stamp",-14.,1.09,LEFT,Priority.DETAIL)
		_beat(notes,.295,["wing","tide","ink","paw"][h],-10.1,[1.08,.78,.95,1.14][h],-.12,Priority.DETAIL)
		_beat(notes,IMPRINT,["blade","cannon","spirit","coin"][h],-7.9,[1.07,.90,1.1,1.04][h],RIGHT if now.get("seal_cue",{}).get("target",-1)>=0 else -.08,Priority.KEY)
		return
	var sound="burst"
	if "潮" in chain:sound="tide"
	elif "星" in chain:sound="spirit"
	elif "截" in chain:sound="parry"
	var pure="纯" in chain
	_beat(notes,at-.075,"stamp",-12.1,.96,LEFT*.5,Priority.DETAIL)
	_beat(notes,at,sound,-7.8 if pure else -8.7,1.04 if pure else .94,0,Priority.KEY)

func _contact(notes:Array,old:Dictionary,now:Dictionary,hero:int,at:float,pitch:float,chain:bool,art:bool=false,piercing:bool=false,form:int=-1,cap:int=4) -> float:
	var hurt=maxi(0,old.foe_hp-now.foe_hp)
	var wore=now.foe_block<old.foe_block
	if hurt==0 and not wore:return at
	# 只在己方行动中认定破盾。换轮时敌盾会自动过期再装填，不能看净变化。
	var cracked=wore and now.foe_block==0
	var pierced=hurt>0 and not wore and (piercing or old.foe_block>0 and now.foe_block==old.foe_block)
	var count=clampi(now.get("impacts",0)-old.get("impacts",0),1,cap)
	var hard=hurt>=16*count
	var tone=HERO[hero]
	if art and hero==1:tone="cannon"
	elif art and hero==2:tone="whirlpool"
	elif hero==1 and hard:tone="cannon"
	elif hero==0 and int(now.get("plays",0))%2==1 and not pierced:tone="slash"
	elif pierced:tone="ink" if hero==2 else "blade"
	if form>0 and tone!="cannon" and not pierced:tone=WEAPONS[hero][form]
	var weight=-7.8 if chain else (-7.0 if hero==0 else -5.9)
	var first=at
	if cracked:
		_beat(notes,at,"guardbreak",-6.0,.96,RIGHT,Priority.KEY)
		if hurt==0:return at
		first+=.036
		weight-=1.4
	elif not hurt:
		_beat(notes,at,"parry",-7.3,.88,RIGHT,Priority.CONTACT)
		if count>1:_beat(notes,at+FOLLOW,"shield",-10.2,1.05,.34)
		return at+minf(1,count-1)*FOLLOW
	for n in count:
		var core=n==0
		# 连击由一声主击和短促的回弹组成。长炮声、水声和脆亮的刃声只出现一次。
		var key=tone if core else (["impact","slash","impact","blade","slash"][n-1] if not pierced else "slash")
		var pan=RIGHT+[0.0,-.10,.078,-.048,.06,-.055][n]
		var speed=pitch+[0.0,.043,-.058,.073,-.036,.028][n]-(.082 if hard else 0.)
		var db=weight-[0.0,2.1,3.5,2.4,1.6,2.3][n]
		_beat(notes,first+n*FOLLOW,key,db,speed,pan,Priority.CONTACT if core else Priority.TEXTURE)
	if hard and count==1 and not pierced and not cracked and not chain and tone!="cannon":
		_beat(notes,at+.037,"heavy",-8.8,.86,RIGHT*.64)
	return first+(count-1)*FOLLOW

func _play_card(notes:Array,p,old:Dictionary,now:Dictionary,index:int,hero:int,chain:bool) -> float:
	var card=p.book.card(old.hand[index]) if index in range(old.hand.size()) else {}
	var suit=old.get("stance",-1) if hero==0 and old.get("stance",-1)>=0 else card.get("suit",0)
	var pitch=[1.025,.94,1.055][suit]-.026*card.get("cost",1)
	var at=COMBO if chain else FIRST
	var hit=old.foe_hp>now.foe_hp or old.foe_block>now.foe_block
	var form=Stroke.form(old.hand[index]) if index in range(old.hand.size()) else 0
	var drew=now.get("hand",[]).size()>=old.hand.size() and not old.hand.is_empty()
	var guard=now.block>old.block
	var healed=now.hp>old.hp
	var last=at
	if not chain and (index>=0 or hit):
		var side=clampf((index-(old.hand.size()-1)*.5)*.068,-.38,.38)
		var lift="papermix" if card.get("cost",1)>0 else "card"
		if form>0:lift=["blade","anchor","spirit","coin"][hero]
		if hero==1 and index in range(old.hand.size()) and Stroke.lantern(old.hand[index]):lift="woodbell"
		_beat(notes,.05,lift,-13.0,pitch,side,Priority.DETAIL)
	if hit:
		var piercing=false
		for fx in card.get("fx",[]):
			if fx[0] in ["pierce","mirror"] and fx[2]=="":piercing=true
		var cap=Stroke.limit(old.hand[index]) if index in range(old.hand.size()) else 4
		last=_contact(notes,old,now,hero,at,pitch,chain,false,piercing,form,cap)
	if chain:
		_chain(notes,old,now,at)
	elif not hit and not guard and not drew and not healed:
		_beat(notes,at,"woodbell" if suit==2 else "stamp",-7.8,pitch,LEFT*.57,Priority.CONTACT)
	if guard:
		_beat(notes,at+(.036 if hit else 0.),"shield",-10.2 if hit else -6.4,pitch,LEFT,Priority.TEXTURE if hit else Priority.CONTACT)
	if drew:
		_beat(notes,at+(.073 if hit or guard or chain else 0.),"draw",-11.2 if hit or chain else -8.5,1.02,LEFT*.61,Priority.TEXTURE if hit or guard or chain else Priority.CONTACT)
	if healed:
		_beat(notes,at+(.084 if hit or guard else 0.),"spirit",-9.7,.91,LEFT,Priority.CONTACT)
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

func _fragments(notes:Array,old:Dictionary,now:Dictionary,at:float,ending:bool):
	var units=old.get("targets",[])
	var after=now.get("targets",[])
	if units.is_empty() or units.size()!=after.size():return
	var report=now.get("last_attack",{})
	for i in units.size():
		if units[i].hp<=0 or after[i].hp>0 or units[i].id!=after[i].id:continue
		if i==0 and now.get("outcome","")=="win":continue
		var moment=at
		if ending:moment=.07 if report.get("ink_kill",false) and i==report.get("ink_target",-1) else REFLECT
		if ending and report.get("deferred_hit",{}).get("index",-1)==i:moment=NEXT_HIT
		if units[i].kind=="part":
			# 拆毁部件与消耗数值护盾的音色不同，拆毁还带有该守门人的回声。
			_beat(notes,moment+.045,"guardbreak",-6.1,.80,_seat(i),Priority.KEY)
			var echo="whirlpool" if old.enemy==15 else GUARDIANS.get(old.enemy,"anchor")
			_beat(notes,moment+.166,echo,-12.1,.94,RIGHT)
		else:
			_beat(notes,moment+.045,"heavy",-9.1,.88,_seat(i),Priority.CONTACT)
		# 多目标连斩只保留第一声拆毁反馈，后续由武器连击承接。
		break

func _enemy_part(notes:Array,report:Dictionary,at:float,pan:float,boss:bool,cover:Dictionary,conclude:bool,backup:bool,keeper:int=-1) -> float:
	var count=clampi(report.get("hits",0),0,4)
	var force=report.get("per_hit",0)
	var loss=report.get("loss",0)
	var kind=report.get("kind","pulse")
	var pitch=.87 if boss else .98
	var softer=-1.6 if backup else 0.
	if report.get("interrupted",false):
		_beat(notes,at,"parry",-7.1+softer,.93,pan,Priority.CONTACT)
		if not backup:_beat(notes,at+.067,"woodbell",-11.5,1.09,0,Priority.DETAIL)
		return at
	if count==0 or force==0:
		# 敌人只是架势、蓄力或施法时，只有右侧准备声。
		var key="spirit" if report.get("healed",0)>0 else FOE.get(kind,"tide")
		_beat(notes,at,key,-8.6+softer,pitch,pan,Priority.CONTACT)
		return at
	if boss and not backup and WINDUP.has(keeper):
		var cue=WINDUP[keeper]
		_beat(notes,at-.152,cue[0],-10.9,cue[1],pan,Priority.TEXTURE)
	else:
		_beat(notes,at-.152,FOE.get(kind,"papermix"),-10.6+softer,pitch,pan,Priority.DETAIL if backup else Priority.TEXTURE)
	for j in count:
		var when=at+FOLLOW*j
		# 只追随战报。首击穿盾的部分直接受伤，不耗盾，也不等破盾音。
		var through=report.get("pierced",0) if j==0 else 0
		var stopped=loss==0 or (through==0 and cover.guard>=force)
		var split=through==0 and not stopped and cover.guard>cover.cut and cover.guard<force
		var sound="impact"
		var db=(-6.3 if j==0 else -8.1)+softer
		var priority=Priority.CONTACT if j==0 else Priority.TEXTURE
		if stopped:
			sound="parry" if cover.cut>0 else "shield"
			db-=1.
		elif split:
			sound="guardbreak"
			priority=Priority.KEY
			if loss>=6:
				_beat(notes,when+.036,"heavy" if force>=14 else "impact",-9.2,.93,LEFT,Priority.CONTACT)
		else:
			if force>=14:sound="heavy"
			elif kind=="pierce" and j==0:sound="slash"
			if j==0:priority=Priority.KEY
		if conclude and j==count-1:priority=Priority.KEY
		var position=LEFT+[0.,.065,-.04,.074][j]
		var speed=(.99 if stopped else pitch)+[0.,.058,-.052,.023][j]
		_beat(notes,when,sound,db,speed,position,priority)
		cover.guard=maxi(0,cover.guard-force+through)
		cover.cut=maxi(0,cover.cut-force)
	return at+(count-1)*FOLLOW

func _enemy(notes:Array,old:Dictionary,now:Dictionary,hero:int,boss:bool) -> float:
	var hit=now.get("last_attack",{})
	var ink=hit.get("ink",0)
	var acts=hit.get("actions",[])
	if ink>0:
		_beat(notes,.07,"ink",-6.8,.94,_seat(hit.get("ink_target",0)),Priority.CONTACT)
		# 墨潮击倒护卫并不会取消其余敌人的行动。
		if hit.get("ink_kill",false) and acts.is_empty():return .07
	if hit.get("fell",false) and acts.is_empty():return .07 if ink>0 else 0.
	if acts.is_empty():acts=[hit]
	var cut=old.get("cut",0)
	var cover={"guard":cut+old.block,"cut":cut}
	var last=FOE_HIT
	var reflected=-1
	for i in mini(3,acts.size()):
		var report=acts[i]
		var pan=_seat(report.get("index",0))
		var death=now.get("outcome","")=="lose" and i==acts.size()-1
		var stop=_enemy_part(notes,report,FOE_HIT+i*FORMATION,pan,boss,cover,death,i>0,old.enemy)
		last=maxf(last,stop)
		if report.get("reflected",0)>0:reflected=report.get("index",0)
	var returned=hit.get("reflected",0)>0 or hit.get("reflected_kill",false)
	var dream=old.get("dream",0)>0 and now.get("dream",0)==0 and hero==2
	var delayed=hit.get("deferred_hit",{})
	var late=delayed.get("loss",0) if delayed.get("index",-1)==0 else 0
	if returned or dream or old.foe_hp-now.foe_hp>ink+late:
		var answer="whirlpool" if dream else ("anchor" if hero==1 else "slash")
		_beat(notes,REFLECT,answer,-7.0,1.052,_seat(maxi(0,reflected)),Priority.KEY)
		last=maxf(last,REFLECT)
	if not delayed.is_empty():
		_beat(notes,NEXT_HIT,["blade","anchor","ink","coin"][hero],-9.7,1.12,_seat(delayed.index),Priority.CONTACT)
		last=NEXT_HIT
	elif last<REFLECT and now.get("outcome","")=="" and now.get("turn",0)>old.get("turn",0) and not now.get("hand",[]).is_empty():
		_beat(notes,maxf(.455,last+.062),"draw",-12.4,.97,-.14,Priority.DETAIL)
	return last

func _notes(p,old:Dictionary,now:Dictionary,action:String,index:int) -> Array:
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
			last=_play_card(notes,p,old,now,index,hero,chain)
			if now.get("art_count",0)>old.get("art_count",0):last=maxf(last,IMPRINT)
		"end":last=_enemy(notes,old,now,hero,boss)
		"art":
			last=_art(notes,old,now,hero,index)
			primary=ART_HIT
		_:return []
	if action!="end" and slot>0:
		for n in notes:
			if n.pan>.185:n.pan=clampf(n.pan+_seat(slot)-RIGHT,.055,.445)
	_fragments(notes,old,now,primary,action=="end")
	if now.get("outcome","")=="lose":
		_beat(notes,last+.107,"roar",-7.8,.78,.07,Priority.FEATURE)
	elif now.get("outcome","")=="win":
		# 胜利主题在战利品页才响起，最后一击留给武器自身的尾音。
		if boss:_beat(notes,last+.092,"heavy",-9.5,.82,RIGHT*.57,Priority.TEXTURE)
	elif boss and now.get("phase",1)>old.get("phase",1):
		# 第二幕在结束回合后 490ms 揭幕。若同帧有反弹，留一点余地给反击。
		var reveal=maxf(CHANGE+.035,last+.066)
		var herald=call_sign(old.enemy)
		if herald!="":
			# 给这声独奏让位。保留本轮的命中与反弹，取消换轮抽牌的纸声。
			for i in range(notes.size()-1,-1,-1):
				if notes[i].key=="draw":notes.remove_at(i)
			_beat(notes,reveal,herald,-4.9,RETURNS.get(old.enemy,.94),.052,Priority.FEATURE)
		else:
			_beat(notes,reveal,"evolve",-5.5,.95,.04,Priority.FEATURE)
			_beat(notes,reveal+.147,GUARDIANS.get(old.enemy,"roar"),-11,.83,RIGHT,Priority.TEXTURE)
	return notes

func call_sign(enemy:int) -> String:
	# 星骨鲸沿用原版鲸声。它与其余十七声同样只在入场和换幕时使用。
	if enemy==112:return _resolve("stamp")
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
		"shop":_beat(notes,.093,"coin",-8.8,pitch,.16,Priority.CONTACT)
		"card":_beat(notes,.082,"draw",-9.7,pitch,-.14,Priority.CONTACT)
		"letter","event","drift":_beat(notes,.103,"papermix",-10.4,pitch,-.08,Priority.CONTACT)
		"bounty":_beat(notes,.08,"coin",-9.7,pitch,-.11,Priority.CONTACT)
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

func _enter(p) -> bool:
	var scope=_context(p)
	if _host==null or _host.get_ref()!=p or _scope!=scope:
		_clear()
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
	if together>=3 and priority<Priority.FEATURE:return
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
		if beat.key.begins_with("headhit") or beat.key=="leviathan":allowed=365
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
			if prior.priority<Priority.CONTACT or _serial-prior.sequence>2:
				_pending.remove_at(i)
	var lower=_serial%2==0
	for i in notes.size():
		var beat=notes[i]
		if rapid and beat.priority<Priority.CONTACT:continue
		if not p._motion and beat.priority<Priority.CONTACT:continue
		beat.key=_resolve(beat.key)
		if beat.key=="":continue
		var wobble=sin(_serial*2.61+i*1.79)*.025
		if beat.key in ["victory","leviathan"] or beat.key.begins_with("headhit"):wobble=0.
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
	var main=["blade","woodbell","ink","coin"][h.hero]
	var when=[[.61,.57,.40,.53],[.66,.51,.46,.33],[.49,.49,.52,.39],[.35,.59,.54,.44]][h.hero][h.form]
	var rate=[1.12,.93,1.07,1.15][h.hero]+.025*(h.form-1.5)
	var hit=when*preload("res://scripts/arrivals.gd").DURATION-ATTACK_MS[main]*.001/rate
	if previous<hit and hit<=h.age and h.age-hit<.085:
		p.sound(main,[-14.,-12.,-13.,-12.][h.hero],rate,LEFT)
	if h.hero==2:return
	for j in h.steps.size():
		var foot=([["papermix","papermix"],["anchor","anchor"],[],["paw","papermix"]])[h.hero][j]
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
	var key="woodbell" if units[slot].kind=="part" else "papermix"
	var sample=_resolve(key)
	var tick=_now_ms()
	if tick-_last.get(sample,-400)<74:return
	# 瞄准的提示不能挤掉尚未落下的上一张牌。
	_dispatch(p,{"key":sample,"db":-10.5,"pan":_seat(slot),"rate":[.97,.89,1.08][slot],"priority":Priority.CONTACT},tick)

func transition(p,kind:String,hero:int):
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
	_arrange(p,_pages(kind,hero))

func cue(p,old_view:Dictionary,new_view:Dictionary,action:String,index:int=-1,reveal_after:float=0.):
	if old_view.is_empty() or new_view.is_empty() or not _enter(p):return
	if p.v.d.get("stage","")!="battle":return
	_aim=new_view.get("target",0)
	var notes=_notes(p,old_view,new_view,action,index)
	if notes.is_empty():return
	if reveal_after>0. and new_view.get("phase",1)>old_view.get("phase",1):
		for note in notes:
			if note.priority==Priority.FEATURE:note.at=maxf(note.at,reveal_after+.035)
	_reward={}
	if new_view.get("outcome","")=="win":
		_reward={"boss":p.book.is_boss(old_view.enemy),"run":_run_id(p,old_view.hero),"deadline":_now_ms()+4000}
	_arrange(p,notes,true)
