extends RefCounted
## A fourth chapter has three places, no seventh ordinary sea, and no new
## random stream. The same sealed route can resume on any side of a choice.
const Story=preload("res://scripts/last_letter.gd")
const Trial=preload("res://scripts/sea_trials.gd")
const MAP=6
const ENEMY=112
const STOPS=3
const ROUTES=["沿灯绳下街","进粥铺歇脚","趟水到柜台"]
const PREP=["倚墙小睡","理一回信袋","卸下旧信"]
const STAGES=["潮落","楼梯口","收信处","印底"]
const WAY_HELP=["开战得14盾","首轮多抽2张牌","首轮多1能"]

static func zone()->Dictionary:
	return {"name":"水下邮局","subtitle":Story.TITLE,"text":Story.ARRIVAL,"boon":"","boss":ENEMY,
		"witness":Story.BEAST,"risk":"押日兽守着柜台。","quote":Story.WON,"lost":Story.LOST}

static func open_to(d:Dictionary)->bool:
	return Trial.current(d) and d.difficulty==Trial.LAST

static func enter(v):
	var d=v.d
	d.erase("route_ink")
	d.chapter=4
	d.map_id=MAP
	d.stations=STOPS
	d.path=[]
	d.rows=[]
	d.stock=[]
	d.queue=[]
	d.previous={}
	d.floor=0
	d.dock_at=-1
	d.crossing_at=-1
	d.topology=-1
	d.report=""
	d.reward=""
	d.hp=d.max_hp
	v._log_entry("第四章",Story.TITLE)
	show(v,0)

static func rest_gain(d:Dictionary)->int:
	return mini(ceili(d.max_hp*(Trial.REST[d.difficulty]/100.)),d.max_hp-d.hp)

static func show(v,step:int):
	var d=v.d
	var opts=[]
	var line=Story.ARRIVAL
	match step:
		0:
			for i in 3:opts.append(v._opt(ROUTES[i],WAY_HELP[i],"last_path",i))
		1:
			line=Story.WAY[d.path[0]]+"\n"+Story.REST
			var gain=rest_gain(d)
			opts.append(v._opt(PREP[0],("回复%d点生命，"%gain if gain>0 else "")+"第2轮获得10点护盾","last_rest",0,true,{"amount":gain}))
			opts.append(v._opt(PREP[1],"升级一张牌","last_rest",1,v._usable("upgrade")))
			opts.append(v._opt(PREP[2],"移除一张牌","last_rest",2,v._usable("erase")))
		2:
			line=Story.BEAST
			opts.append(v._opt("叩一叩柜台","“请把簿子借我看看。”","last_knock",0))
		3:
			line=Story.WON
			opts.append(v._opt("扶稳这只手","翻开值夜簿","last_open",0))
	d.floor=mini(2,step)
	v._show("choice","第四章 · "+Story.TITLE,STAGES[step],line,opts,"fourth",{"step":step})

static func act(v,operation:String,i:int):
	var d=v.d
	match operation:
		"voy_last_path":
			d.path.append(i)
			if i==1 and d.page.options[i].desc=="回复18点生命":d.hp=mini(d.max_hp,d.hp+18)
			v._log_entry(ROUTES[i],Story.WAY[i])
			show(v,1)
		"voy_last_rest":
			if i==0:
				d.hp=mini(d.max_hp,d.hp+d.page.options[0].amount)
				prepared(v,i)
			else:v._deck_page("upgrade" if i==1 else "erase","fourth",0,i)
		"voy_last_knock":
			d.path.append(0)
			v._battle(ENEMY,false)
		"voy_last_open":
			v._ending(true)

static func prepared(v,i:int):
	v.d.path.append(i)
	v._log_entry("楼梯口",PREP[i])
	show(v,2)

static func won(v):
	v.d.seal_lifted=true
	v._log_entry("取件",Story.WON)
	show(v,3)

# Only the courier who crossed all three seas on the highest setting can
# hold this bookmark. No substitute battle, crew, rewards or extra seal.
static func valid(d:Dictionary)->bool:
	if not open_to(d) or d.map_id!=MAP or d.stations!=STOPS or d.history.size()!=3 or d.letters.size()!=3:return false
	if not d.rows.is_empty() or not d.stock.is_empty() or not d.queue.is_empty():return false
	if not d.delivery.is_empty() or not d.contract.is_empty() or d.dock_at!=-1 or d.crossing_at!=-1:return false
	if not d.get("seal_lifted",false) is bool:return false
	for i in d.path.size():
		if not d.path[i] is int or d.path[i] not in range(3) or (i>1 and d.path[i]!=0):return false
	var lifted=d.get("seal_lifted",false)
	match d.stage:
		"battle":return not lifted and d.floor==2 and d.path.size()==3
		"ending":return lifted==(d.hp>0) and d.path.size()==3 and d.floor==(3 if lifted else 2)
		"deckpick":return not lifted and d.floor==1 and d.path.size()==1 and d.previous.get("source")=="fourth"
		"choice":
			var step=d.page.get("step",-1)
			return step in range(4) and d.floor==mini(2,step) and d.path.size()==step and lifted==(step==3)
	return false

static func page_valid(d:Dictionary,page:Dictionary)->bool:
	if page.kind=="battle":
		return d.stage=="battle" and page.get("enemy")==ENEMY and page.get("elite")==false and page.get("battle_seed") is int and page.battle_seed>=0 and not page.has("formation") and page.options.is_empty()
	if page.kind=="ending":return d.stage=="ending" and page.get("won")==d.get("seal_lifted",false) and page.get("ending_id") in range(-1,8)
	if page.kind!="fourth":return false
	var step=page.get("step",-1)
	if step not in range(4) or step!=d.path.size() or page.options.size()!=(3 if step<2 else 1):return false
	var operation=["voy_last_path","voy_last_rest","voy_last_knock","voy_last_open"][step]
	for i in page.options.size():
		var option=page.options[i]
		if not option is Dictionary or option.get("action")!=operation or option.get("arg")!=i:return false
		if not option.get("label") is String or not option.get("desc") is String or not option.get("enabled") is bool:return false
		if step==1 and i==0 and option.get("amount")!=rest_gain(d):
			# A bookmark already open at the old stairs keeps its quoted rest.
			var quoted=mini(ceili(d.max_hp*.26),d.max_hp-d.hp)
			if option.get("amount")!=quoted or option.desc!="回复%d点生命"%quoted:return false
		if step==1 and i==1 and option.enabled!=d.deck.any(func(id):return not id.ends_with("+")):return false
		if step==1 and i==2 and option.enabled!=(d.deck.size()>6):return false
		if (step!=1 or i==0) and not option.enabled:return false
	return true
