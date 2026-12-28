extends SceneTree
## 只按海图公开图标选路。实际泊位编号仅供抵达后核对。每战从发牌到结算走真指令。
## 先实走，再从同一份 JSON 对照收信物、收牌、吃顿饭或离开。破损副本只交给读档器。
const V=preload("res://scripts/voyage.gd")
const F=preload("res://scripts/fight.gd")
const P=preload("res://tests/voyage_pilot.gd")
const R=preload("res://scripts/shore_return.gd")
const Seas=preload("res://scripts/mist_chart.gd")
const Original=preload("res://scripts/shore_events.gd")
const Threads=preload("res://scripts/shore_threads.gd")
var checks=0
var errors=0
var saves=0
var battles=0
var saved={}
var route_name=""
# Replay all public noncombat decisions recorded on 0.7.0 (e278973).
# Card and gift rewrites must not change which event branch this test visits.
# Combat still uses live hands, public orders and the normal battle pilot.
var itineraries=JSON.parse_string(FileAccess.get_file_as_string("res://tests/shore_itineraries.json"))
var transferred=[]
var invalid=0
var rewarded=[]

func check(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:
		errors+=1
		if errors<=35:printerr("FAIL ",route_name," ",msg)
	return ok

func reload(v)->bool:
	var before=v.save_data()
	var data=JSON.parse_string(JSON.stringify(before))
	var state="%d.%d %s"%[before.chapter,before.floor+1,before.page.kind]
	if not check(v.load_data(data),"不能重读 "+state):return false
	saves+=1
	for key in ["rng","stage","chapter","map_id","floor","path","history","seen_events","errand","ticket","deck","relics","hp","gold","light","fish_name","fish_carried","journal"]:
		check(v.d.get(key)==before.get(key),"读回改变 "+key+" "+state)
	if before.page.kind=="event":check(v.d.page==before.page,"重读后续篇不一致 "+state)
	return true

func fight(v,pilot)->bool:
	var b=v.info()
	var f=F.new()
	f.start(v.d,b.enemy,b.elite,b.battle_seed)
	pilot.embark(v.d)
	for j in 420:
		var view=f.view()
		if not view.outcome.is_empty():return view.outcome=="win" and v.finish_battle(view)
		if not pilot.apply(f,view,pilot.move(f,view)):break
	return false

func route(pilot,d:Dictionary,page:Dictionary,policy:String)->Dictionary:
	var avoided=(policy=="skip" and d.chapter==2) or (policy=="pass" and d.floor==0)
	var otherwise=[]
	for option in page.options:
		if not option.enabled:continue
		if option.kind=="event" and not option.has("service"):
			if not avoided and not (policy=="cross" and d.chapter==3 and d.ticket>0 and not option.detour):return option
		else:otherwise.append(option)
	if policy=="cross" and d.chapter==3 and d.ticket>0:
		for op in otherwise:
			if not op.detour and op.arg!=1:return op
	var shown=page.duplicate()
	shown.options=otherwise
	return pilot.pick(d,shown)

func ordinary(page:Dictionary)->Dictionary:
	for i in 3:
		if page.options[i].enabled and Original.ENTRIES[page.event_id][2][i][1]=="detour":return page.options[i]
	return page.options.back()

func remember_deck(before:Dictionary):
	# 普通奇遇留下的选牌页也会重印正文。末尾第 4 个按钮是离开，没有对应回音。
	for i in 3:
		var source=Original.ENTRIES[before.page.event_id][2][i]
		if not before.page.options[i].enabled or source[1] not in ["upgrade","erase"]:continue
		var copy=V.new()
		if not check(copy.load_data(before) and copy.act("voy_event",i) and copy.d.stage=="deckpick","未能进入奇遇选牌"):return
		saved["deckpick"]=copy.save_data()
		if not reload(copy):return
		check(copy.act("voy_cancel") and copy.info()==before.page,"取消后没回到原奇遇")
		if not check(copy.load_data(saved.deckpick),"未能重读待选牌面"):return
		var pick=copy.info().options[0]
		check(copy.act(pick.action,pick.arg) and not copy.d.page.get("shore_line","").is_empty(),"读档确认后漏写回音")
		return

func events(rows:Array)->Array:
	var all=[]
	for row in rows:
		for node in row:
			if node.kind=="event" and node.has("event"):all.append(node.event)
	all.sort()
	return all

func land(v,opt:Dictionary,expected:int,proof:Dictionary)->bool:
	var d=v.d
	var ticket=d.ticket
	var row=d.floor
	var node=d.rows[row][opt.arg]
	var before=events(d.rows)
	var assigned=node.get("event",-1)
	if not check(v.act(opt.action,opt.arg),"海图输入无效"):return false
	check(d.ticket==ticket-int(opt.detour) and d.ticket>=0,"近道券错误")
	if assigned<0:return true
	if not check(d.page.kind=="event","普通奇遇未靠岸"):return false
	var seen=d.page.event_id
	check(seen==node.event and seen==d.rows[row][d.path.back()].event,"站点与实际内容不一致")
	check(before==events(d.rows),"搬到另一个泊位时挤掉或复制了另一件事")
	check(d.seen_events.count(seen)==1,"重访见闻 "+str(seen))
	if expected>=0:
		check(seen==expected,"首个可交谈的泊位应见 %d，实际 %d"%[expected,seen])
		proof.shift+=int(assigned!=seen)
		if assigned!=seen and d.chapter not in transferred:transferred.append(d.chapter)
		proof.jump+=int(opt.detour)
	else:check(seen not in [16,17,18] and not R.is_page(seen),"普通奇遇误追上旧事")
	return true

func ending(v,id:int):
	var before=v.save_data()
	var story=int((id-60)/3)
	var gift=186+story
	var card=v.book.thread_card(before.hero,story)
	var previous=before.errand.picks
	check(previous.size()==2 and before.chapter==3,"未到第三次相逢")
	for i in [0,1,2,3]:
		var other=V.new()
		if not check(other.load_data(before),"同档末幕不可读"):return
		var pick=other.info().options[i]
		if not check(other.act(pick.action,pick.arg),"末幕选择未执行"):return
		var d=other.d
		check(d.relics==(before.relics+[gift] if i==1 else before.relics),"物件错发 "+str(i))
		check(d.deck==(before.deck+[card] if i==0 else before.deck),"卡牌错发 "+str(i))
		check(d.errand.picks==(previous+[i] if i<3 else previous),"离开不算作答")
		check(d.floor==before.floor+1 and d.stage=="map","一次相逢只走一站")
		var line=Threads.echo(id,previous,i)
		check(d.page.get("shore_line","")==line,"海图回音错位")
		check(not other.act(pick.action,pick.arg),"直接重复领奖")
		if not reload(other):return
		check(not other.act(pick.action,pick.arg) and R.next(other.d)==-1,"重读后再领奖")
		if i==1:
			check(other.book.relic(gift).name in other.d.page.shore_effect,"收据与实物不符")
			if not rewarded.has(gift):rewarded.append(gift)
			saved["gift"]=other.save_data()
		if i==0:saved["card"]=other.save_data()
		if i==2:saved["other"]=other.save_data()

func sail(seed_no:int,hero:int,first:int,policy:String,answer:int=0):
	route_name="%d/%d/%s/%d"%[seed_no,first,policy,answer]
	var pilot=P.new(hero,"","plan")
	var recorded=itineraries[route_name].duplicate()
	var v=V.new()
	v.start(hero,1,seed_no)
	var proof={"shift":0,"jump":0}
	var settled=[]
	var met=[]
	var skip_return=answer==3 or (first==16 and answer==2)
	var finished=false
	for step in 185:
		if v.d.stage=="ending":break
		if v.d.stage in ["map","region"] or v.d.page.kind=="event":
			if not reload(v):return
		var d=v.d
		var page=v.info()
		if d.stage=="battle":
			if "battle" not in saved:saved["battle"]=v.save_data()
			battles+=1
			if not check(fight(v,pilot),"交锋失败 "+str([d.chapter,d.floor+1])):return
			continue
		if d.stage=="region":
			check(page.options.size()==1 and page.options[0].arg==Seas.sea(seed_no,d.chapter),"换海前后选择漂移")
		if d.stage=="map":
			if d.light and d.chapter==1:saved["fish_saved"]=v.save_data()
			if d.chapter==3 and skip_return:
				if policy=="decline":
					check(R.choices(d)==[answer] and not d.relics.any(R.is_gift),"第二次离开却算成答应")
				else:check(not d.light and not d.has("errand"),"未托付却跟船")
				check(not events(d.rows).any(func(id):return id in [17,18] or R.is_page(id)),"拒绝后预排了续篇")
				if 3 in met:
					finished=true
					break
			var opt=route(pilot,d,page,policy)
			if not check(not opt.is_empty(),"找不到固定路 "+str([d.chapter,d.floor+1])):return
			var owed=-1
			if d.chapter not in met:
				if d.chapter==1:owed=first
				elif not skip_return:owed=(15+d.chapter if first==16 else first+settled.size())
			if step==2 and first==60 and policy=="all":saved["chart"]=v.save_data()
			if not land(v,opt,owed,proof):return
			continue
		if page.kind!="event":
			if not check(not recorded.is_empty(),"运行到未记录的普通站 "+page.title):return
			var command=recorded.pop_front()
			var pick=page.options.filter(func(o):return o.enabled and o.action+" "+str(o.arg)==command)
			if not check(pick.size()==1 and v.act(pick[0].action,pick[0].arg),"普通站停在 "+page.title+" "+command):return
			continue
		if d.chapter not in met:met.append(d.chapter)
		var id=page.event_id
		if id not in [16,17,18] and not R.is_page(id):
			if not saved.has("deckpick"):remember_deck(v.save_data())
			var pick=ordinary(page)
			if not check(v.act(pick.action,pick.arg),"普通奇遇停在 "+page.title):return
			continue
		if not check(id==(15+d.chapter if first==16 else first+settled.size()),"跨章遗漏或多发"):return
		if first==60 and policy=="all":saved[id]=v.save_data()
		if first==16 and id==16:saved["fish"]=v.save_data()
		if R.is_page(id):
			check(not d.light and page.text==Threads.entry(id,settled)[1],"未按先前选择讲述")
			if id==first+2:
				ending(v,id)
				finished=true
				break
		var index=answer if id==first else 2
		if policy=="decline" and id==first+1:index=3
		var pick=page.options[index]
		var before=v.save_data()
		if not check(v.act(pick.action,pick.arg),"实际回应未达 "+str(id)):return
		if index<3:settled.append(index)
		if first==16:
			if id==16:
				check(d.light==(answer<2) and d.hp==before.hp-(7 if answer==0 else 0),"灯油救法与托付")
				check(d.gold==before.gold+[0,-29,22,0][answer],"船票、交碗或离开的费用")
			if id==17:check(d.get("fish_name")==2 and d.ticket==before.ticket+1,"小路没有带来近道券")
			if id==18:
				if policy=="skip":check(d.get("fish_name",-1)==-1 and 17 not in d.seen_events,"没取名的灯鱼不能冒出名字")
				check(d.get("fish_carried")==2 and d.light and reload(v),"灯鱼走完三章")
				finished=true
				break
		elif index<3:
			check(d.errand.picks==settled,"实际选择没有留在记录")
			if id==first+1 and policy=="skip":
				check(d.chapter==3 and d.floor==before.floor and d.path==before.path and d.page.get("event_id")==id+1,"第二章未靠岸时，中幕和末幕必须留在同一泊位")
				check(d.journal.any(func(line):return Threads.echo(id,[answer],index) in line),"连读时漏掉了中幕回音")
		else:
			check(d.deck==before.deck and d.relics==before.relics and R.choices(d)==R.choices(before),"悄悄离开也收到了东西")
			skip_return=true
	if not check(finished,"没有走完固定航程"):return
	check(recorded.is_empty(),"未按原路走完 "+str(recorded.size()))
	check(met==([1,3] if policy=="skip" else [1,2,3]),"相遇顺序 "+str(met))
	if policy=="pass":check(proof.shift>=1,"该故事没有在非预排泊位接上")
	if policy=="cross":check(proof.jump>0 and proof.shift>0,"未实际用近道券接续篇")
	check(direct_seas(v.d),"实走经过的海域不匹配")

func direct_seas(d:Dictionary)->bool:
	for chapter in d.history.size():
		if d.history[chapter]!=Seas.sea(d.seed_value,chapter+1):return false
	return d.history.size()==3

func reject(key,why:String,change:Callable):
	invalid+=1
	var raw=saved[key].duplicate(true)
	change.call(raw)
	var candidate=V.new()
	candidate.start(1,1,88)
	var other=candidate.save_data()
	check(not candidate.load_data(raw) and candidate.d==other,why)

func damaged():
	route_name="旧页、未落定的故事与破损副本"
	if not check(saved.has_all([60,61,62,"chart","battle","fish","fish_saved","card","gift","other","deckpick"]),"缺少实航对照"):return
	var old=saved[60].duplicate(true)
	old.page.title="旧题签"
	old.page.text="先前印过的正文"
	old.page.options[0].label="旧选项"
	old.page.options[0].desc="旧结果"
	var renewed=V.new()
	check(renewed.load_data(old) and renewed.d.page==saved[60].page,"旧印本未按实际进度重排")
	for id in [-1,0,16,17,18,60.5,61,62,72]:
		reject(60,"替换已登岸的故事 "+str(id),func(x):x.page.event_id=id)
	for size in [0,1,2,3,5]:
		reject(60,"选项数 "+str(size),func(x):x.page.options.resize(size))
	reject(60,"同一项按两次",func(x):x.page.options[1]=x.page.options[0])
	reject(60,"其他动作混入",func(x):x.page.options[1].action="voy_challenge")
	reject(60,"离开的按钮充作正文",func(x):x.page.options[3].erase("foot"))
	reject(60,"按钮序号越界",func(x):x.page.options[2].arg=3)
	reject(60,"靠岸位置丢失",func(x):x.path.clear())
	reject(60,"靠岸记录丢失",func(x):x.seen_events.clear())
	reject(60,"另一种页面执行奇遇",func(x):x.page.kind="story")
	reject(60,"重复抵达",func(x):x.seen_events.append(60))
	reject(60,"无故抵达末幕",func(x):x.seen_events.append(62))
	reject(60,"未选就写入第一次决定",func(x):x.errand={"start":60,"picks":[2]})
	reject(61,"改变支线",func(x):x.errand.start=63)
	reject(61,"抹去上回的决定",func(x):x.erase("errand"))
	for value in [1.5,"1",false,null,3,-1]:
		reject(62,"无效决定 "+str(value),func(x):x.errand.picks[0]=value)
	reject(62,"跳过中幕",func(x):x.seen_events.erase(61))
	reject("gift","同件重复",func(x):x.relics.append(186))
	reject("gift","换另一线实物",func(x):x.relics[-1]=187)
	reject("gift","没有收下承诺的实物",func(x):x.relics.pop_back())
	reject("gift","半个信物编号",func(x):x.relics[-1]=186.5)
	reject("gift","改成第三种回答还留下实物",func(x):x.errand.picks[-1]=2)
	reject("other","选普通回应另塞物件",func(x):x.relics.append(186))
	reject("other","选普通回应另塞牌",func(x):x.deck.append("0_72"))
	reject("card","选牌还带走实物",func(x):x.relics.append(186))
	reject("card","塞进额外升级副本",func(x):x.deck.append("0_72+"))
	reject("card","寄出未收到的另一张牌",func(x):x.mail_id="0_73")
	reject("chart","未见灯鱼却获救",func(x):x.light=true)
	reject("chart","没券走近道",func(x):x.page.options[0].detour=true)
	reject("chart","连同候选格一起预埋末幕",func(x):
		for opt in x.page.options:
			if opt.get("event")==60:
				x.rows[0][opt.arg].event=62
				x.page.rows[0][opt.arg].event=62
				opt.event=62)
	reject("chart","同页两份开场",func(x):
		for item in x.rows[1]:
			if item.has("event"):item.event=60
		x.page.rows=x.rows)
	reject("gift","把已经领过的末幕再放到前方",func(x):
		for row in range(x.floor+1,9):
			for item in x.rows[row]:
				if item.has("event"):item.event=62
		x.page.rows=x.rows)
	reject("fish","未救鱼就挂名",func(x):x.fish_name=1)
	reject("fish_saved","提前取名",func(x):x.fish_name=1)
	reject("fish_saved","提前送信",func(x):x.fish_carried=0)
	reject(60,"首站同时遇两种托付",func(x):x.light=true;x.seen_events.push_front(16))
	reject("battle","实战页挪作奇遇",func(x):x.page.kind="event";x.page.erase("event_id"))
	reject("battle","实战页越界重排",func(x):x.page.kind="event";x.page.event_id=100)
	reject("deckpick","离开项当作第四条回音",func(x):x.previous.index=3)
	reject("deckpick","上一页缺少离开项",func(x):x.previous.page.options.resize(3))
	reject("deckpick","上一页换成未抵达的故事",func(x):x.previous.page.event_id=67)
	reject("deckpick","手改上一次交费",func(x):x.previous.fee=12345)
	reject("deckpick","把奇遇改成休整",func(x):x.previous.source="camp")
	reject("deckpick","升级和移除不能混用",func(x):x.previous.kind="erase" if x.previous.kind=="upgrade" else "upgrade")

func _init():
	sail(9,1,60,"pass",0)
	sail(10,0,63,"pass",0)
	sail(13,2,66,"pass",0)
	sail(22,3,69,"pass",0)
	transferred.sort()
	check(transferred==[1,2,3] and rewarded==[186,187,188,189],"三章改道与实物未全覆盖")
	sail(47,0,63,"cross",0)
	sail(30,0,60,"skip",0)
	sail(18,1,60,"decline",0)
	sail(18,1,60,"all",3)
	sail(9,1,60,"all",0)
	sail(66,0,16,"all",0)
	sail(116,0,16,"all",1)
	sail(68,2,16,"all",2)
	sail(68,2,16,"all",3)
	sail(66,0,16,"skip",0)
	damaged()
	print("Shore priority | ",battles," battles / ",saves," rereads / ",invalid," bad copies / ",checks," checks / ",errors," failed")
	quit(int(errors>0))
