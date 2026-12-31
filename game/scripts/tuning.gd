extends RefCounted
## The shipping project never enables tuning. The separate desk registers
## only scalar values already read by the rule or by the catalogue. User
## files cannot create operations, change IDs, load resources or set paths.
static var enabled=false
static var scanning=false
static var relic_lines={}
static var values:Dictionary={}
static var fields:Dictionary={}
static var groups:Dictionary={}
static var dirty:Dictionary={}

static func reset():
	enabled=false
	scanning=false
	values={}
	fields={}
	relic_lines={}
	groups={}
	dirty={}

static func begin():
	reset()
	enabled=true
	scanning=true

static func apply(data:Dictionary):
	scanning=false
	values=data.duplicate()
	dirty={}
	for key in values:dirty[fields[key].group]=true

static func register(group:String,part:String,label_text:String,base:int,lo:int,hi:int)->int:
	var key=group+"/"+part
	if scanning and not fields.has(key):
		assert(base>=lo and base<=hi and hi>lo,key)
		fields[key]={"group":group,"label":label_text,"base":base,"lo":lo,"hi":hi}
		if not groups.has(group):groups[group]=[]
		groups[group].append(key)
	return values.get(key,base)

static func courier(who:int,attr:String,base:int)->int:
	if not enabled:return base
	return values.get("hero/%d/"%who+attr,base)

static func hero(who:int,base:Dictionary)->Dictionary:
	if not enabled:return base
	var scope="hero/%d"%who
	base.hp=register(scope,"hp","初始生命上限",base.hp,10,500)
	register(scope,"energy","每轮基础能量",3,1,10)
	register(scope,"draw","每轮基础抽牌",5,1,10)
	var msg=base.passive
	match who:
		0:
			var blades=register(scope,"blade","打出刃牌获得的锋",1,1,4)
			var damage=register(scope,"flash","追斩伤害",7,0,99)
			var ward=register(scope,"guard","追斩护盾",2,0,99)
			msg=msg.replace("1锋","%d锋"%blades).replace("7点伤害","%d点伤害"%damage).replace("2点护盾","%d点护盾"%ward)
		1:
			var thorn=register(scope,"thorn","每轮首次得盾获得的棘",2,1,12)
			msg=msg.replace("2棘","%d棘"%thorn)
		2:
			var earn=register(scope,"ink","每轮首张星牌施加的墨",2,1,12)
			var decay=register(scope,"fade","回合结束减少的墨",2,0,12)
			msg=msg.replace("增加2墨","增加%d墨"%earn).replace("减少2墨","减少%d墨"%decay)
		3:
			var bead=register(scope,"bead","打出零费牌获得的铃",1,1,4)
			var refill=register(scope,"refill","每次响铃回复的能量",1,0,5)
			var ring=register(scope,"ring","每次响铃抽牌",1,0,6)
			msg=msg.replace("得1铃","得%d铃"%bead).replace("恢复1点","恢复%d点"%refill).replace("抽1张","抽%d张"%ring)
	match who:
		0:
			register(scope,"sword","燕返 · 第二剑伤害",7,1,60)
		1:register(scope,"cannon","回澜炮 · 伤害上限",12,1,60)
		2:register(scope,"splash","拓梦 · 穿盾伤害上限",6,1,60)
		3:register(scope,"flip","顺爪 · 零费牌得筹",2,1,8)
	base.passive=msg
	return base

static func cost(id:String,amount:int)->int:
	if not enabled:return amount
	return register("card/"+id,"cost","费用",amount,0,5)

static func effect(id:String,slot:int,code:String,amount:int,phrase:String)->int:
	if not enabled or not "#" in phrase:return amount
	var limit=99
	if code in ["draw","fresh","twin","plume_draw","paper_doll","ferry_coin","geese","borrow","inkling"]:limit=8
	if code in ["future","e","repeat","flash","glide","bell","stamp","wing","winged","fuel","store","feather","roll","open","weak","hold","chime","stitch","bank_chip","coinbag","credit","bridge_toll"]:limit=9
	if code in ["launch","dye","bud","feed","kindle","drain","frost","wash","boiler","thorn","stow","ballast","pause"]:limit=24
	var label=phrase.replace("#","…").trim_suffix("。")
	if code in ["stake","bell","stamp","repeat","deal","inkling","hedge","steam","kindle","swing","bank_chip"]:limit=6
	if code in ["feather","bird","fletch","swallow_pin","plume_gap","plume_draw","quill"]:limit=6
	if code in ["coinbag","moon_debt","pocket","credit"]:limit=8
	if code in ["echo_left","echo_right"]:limit=3
	if code in ["blade_draw","page_draw","cheap_draw","price","page_ink","haul"]:limit=8
	if code in ["briar","held_free","pages","read_pages","skewer","batter","change","market_guard","market_hit","unload"]:limit=12
	if code=="bank":limit=24
	if code in ["fire","ash","ice_heart","cinder","red_incense"]:limit=12
	return register("card/"+id,"fx%d_%s"%[slot,code],label,amount,1,maxi(limit,amount))

static func foe_hp(id:int,hp:int)->int:
	if not enabled:return hp
	var minimum=3 if id==112 else (2 if id in range(11,17) or id in range(100,112) else 1)
	return register("enemy/%d"%id,"hp","基础生命",hp,minimum,3000)

static func part(id:int,idx:int,natural:int,title:String)->int:
	if not enabled:return natural
	var group="enemy/%d"%id
	var number=register(group,"part%d"%idx,title+"生命（0 随本体）",0,0,1000)
	return natural if number==0 else number

static func move(id:int,rnd:int,idx:int,entry:Array,name:String="")->Array:
	if not enabled or (not scanning and not dirty.has("enemy/%d"%id)):return entry
	var choice=entry.duplicate()
	var group="enemy/%d"%id
	var prefix="%d_%d_"%[rnd,idx]
	var label=("第%d幕 · "%rnd if rnd>0 else "")+str(idx+1)+"  "+name
	if rnd<0:label=name
	if entry[1]>0 and entry[0]>0:
		var low=[33,20,1][rnd-1] if id==112 else 1
		choice[0]=register(group,prefix+"power",label+" · 每击伤害",entry[0],low,150)
		# Static attacks only. Conditional extra hits are still decided in combat.
		if id!=112 and entry[1]<=4 and rnd>=0:
			choice[1]=register(group,prefix+"hits",label+" · 连击次数",entry[1],1,maxi(3,entry[1]))
	choice[2]=register(group,prefix+"guard",label+" · 起手护盾",entry[2],0,200)
	return choice

static func explain(id:int,line:String)->String:
	if not enabled or not dirty.has("relic/%d"%id):return line
	var args=[]
	for key in groups["relic/%d"%id]:
		args.append(values.get(key,fields[key].base))
	return relic_lines[id].format(args)

static func relic(id:int,value:int,slot:int=0)->int:
	if not enabled:return value
	return values.get("relic/%d/%d"%[id,slot],value)
