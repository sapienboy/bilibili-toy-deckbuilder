extends SceneTree
## Deterministic reward and persistence tests. Navigation is staged just
## before the requested berth. Results below are settlement fixtures,
## not a simulation of a player winning an encounter or a run.
const Voyage=preload("res://scripts/voyage.gd")
const Book=preload("res://scripts/book.gd")
const Gifts=preload("res://scripts/keeper_gifts.gd")
const Afterword=preload("res://scripts/keeper_afterword.gd")
const Relics=preload("res://scripts/reliquary.gd")
const Ledger=preload("res://scripts/registry.gd")
const Shore=preload("res://scripts/shore_events.gd")
const Tide=preload("res://scripts/tide_archive.gd")
const Fourth=preload("res://scripts/fourth.gd")
const Mist=preload("res://scripts/mist_chart.gd")
const Stories=preload("res://scripts/shore_return.gd")
const FIRST_SEEDS=[1,1,6,4]
var b=Book.new()
var checks=0
var failures=0
var snapshots=0
var rejected=0
var focus=""
var bosses={}
var gifts={}
var claimed={}
var comparisons=0

func check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		if failures<=22:printerr("FAIL ",focus," ",why)
	return ok

func restore(v):
	var saved=JSON.parse_string(JSON.stringify(v.save_data(),"",false,true))
	var copy=Voyage.new()
	snapshots+=1
	if not check(copy.load_data(saved),"拒绝有效存档 "+v.d.page.kind):return v
	for key in ["rng","stage","chapter","difficulty","queue","deck","relics","unlocks","keepers","seen","stock"]:
		check(copy.d[key]==v.d[key],"读回改变 "+key)
	check(copy.info()==v.info(),"读回改变当前候选或选项")
	return copy

func deny(data:Dictionary,why:String):
	var v=Voyage.new()
	if check(not v.load_data(data),"错误接纳 "+why):rejected+=1

func act(v,action:String,arg:int=-1)->bool:
	return check(v.act("voy_"+action,arg),"动作被拒绝 "+action+" "+str(arg))

# Use the real chart generator. Only chapter prerequisites and the berth
# needed by the case are fixed. All card selection and RNG are production.
func chart(h:int,sea:int=0,difficulty:int=1,keeper:int=-1,seed_value:int=8729):
	var v=Voyage.new()
	v.start(h,difficulty,seed_value)
	var d=v.d
	d.chapter=1+floori(sea/2.)
	for i in d.chapter*2:
		if d.keepers[i]<0:d.keepers[i]=b.boss_pool(i)[0]
	if keeper>=0:d.keepers[sea]=keeper
	d.map_id=sea
	d.history=[0,2,4].slice(0,d.chapter-1)+[sea]
	d.letters=Tide.STAMPS.slice(0,d.chapter-1)
	d.talent=0 if d.chapter>=2 else -1
	d.awakening=0 if d.chapter>=3 else -1
	d.rows=v._chart()
	d.path=[]
	d.floor=0
	d.queue=[]
	v._map_page()
	return v

func berth(v,kind:String,who:int=-1,crossing:bool=false,payout:int=-1):
	var d=v.d
	var floor_index=0 if kind=="fight" else 1
	if kind=="boss":floor_index=d.stations-1
	elif crossing:floor_index=d.crossing_at
	else:
		while floor_index in [d.dock_at,d.crossing_at]:floor_index+=1
	d.floor=floor_index
	d.path=[]
	for i in d.floor:d.path.append(0)
	if kind!="boss":
		if kind=="fight":who=b.foe_pool(d.map_id)[0]
		if kind=="elite":who=b.elite_pool(d.map_id)[0]
		var node=v._port(kind,d.floor,0,who)
		node.next=d.rows[d.floor][0].next
		node.erase("bounty")
		if payout>=0:node.bounty=payout
		d.rows[d.floor][0]=node
	v._map_page()
	act(v,"node",0)
	if kind=="boss":act(v,"challenge",0)

func settle(v,win:bool=true):
	var d=v.d
	var result={"outcome":"win" if win else "lose","enemy":d.page.enemy,"hp":d.hp if win else 0,"turn":3,"plays":8}
	if d.page.has("formation"):
		result.targets=[]
		for id in d.page.formation:result.targets.append({"id":id,"alive":false,"hp":0})
	check(v.finish_battle(result),"战斗结算失败")
	var paid=v.save_data()
	check(not v.finish_battle(result) and v.d==paid,"同一场胜负重复发奖")

func card_ids(v,minimum:int,up:bool=false)->Array:
	var page=v.info()
	var ids=[]
	if not check(page.kind=="card" and page.options.size()==4,"选牌页应有三张和跳过"):return []
	var pool=b.reward_ids(v.d.hero,v.d.unlocks)
	var best=0
	for i in 3:
		var o=page.options[i]
		var base=o.card.trim_suffix("+")
		var c=b.card(o.card)
		check(o.enabled and o.action=="voy_card" and o.arg==i and o.label==c.name and o.desc==c.text,"候选与实际卡不符")
		check(base in pool and base not in ids and base in v.d.seen,"重复、越组或尚未开放 "+base)
		check(o.card.ends_with("+")==up and c.rank in range(1,5),"牌的版本或品级不符")
		ids.append(base)
		best=maxi(best,c.rank)
	check(best>=minimum,"缺少品级下限 "+str(minimum))
	check(page.options[3].action=="voy_skip" and page.options[3].enabled,"缺少跳过选项")
	return ids

func claim(v,id:int):
	var choice=Voyage.new()
	if not check(choice.load_data(v.save_data()),"赠礼存档不能分支"):return
	var carried=choice.d.relics.duplicate()
	act(choice,"relic",id)
	check(choice.d.relics==carried+[id] and choice.d.page.kind=="letter","只收下点选的一件")
	check(not choice.act("voy_relic",id),"同一选项重复结算")
	restore(choice)
	claimed[id]=true

func all_four(v,enemy:int):
	# These two RNG checkpoints immediately before dispatch offer
	# two distinct triples. No gift or option is injected into the page.
	for checkpoint in [4,5]:
		var other=Voyage.new()
		if not check(other.load_data(v.save_data()),"领牌前无法恢复"):return
		other.d.rng=checkpoint
		act(other,"skip")
		for opt in other.info().options:
			check(Gifts.owner(opt.arg)==enemy,"跳过卡牌后赠礼来源错误")
			if opt.arg not in claimed:claim(other,opt.arg)
	for id in Gifts.pool(enemy):check(claimed.has(id),"实际候选未覆盖 "+str(id))

func _gift_checks(v,enemy:int):
	var page=v.info()
	if not check(page.kind=="relic" and page.get("source")=="boss" and page.get("enemy")==enemy,"信物来源不符"):return
	var scene=Afterword.page(enemy)
	check(page.title==scene.title and page.text==scene.text and page.bequest==(v.d.chapter==3),"守门人与留物文字不符")
	var allowed=Gifts.pool(enemy)
	# A saved 0.7.2 award could contain both discontinued offsets. Restore
	# the surviving choice in its slot. Never roll the map RNG to fill a gap.
	var legacy=v.save_data()
	legacy.erase("print_version")
	legacy.mail_id="%d_00"%legacy.hero
	legacy.mail_count=2
	legacy.mail_stars=0
	for i in 3:
		var id=allowed[0]+[4,0,5][i]
		legacy.page.options[i].arg=id
		legacy.page.options[i].relic=id
		legacy.page.options[i].desc="先前信物"
	var migrated=Voyage.new()
	if check(migrated.load_data(legacy),"旧首领结算页"):
		var chosen=[]
		for opt in migrated.d.page.options:
			check(opt.arg in allowed and opt.arg not in chosen and opt.desc==b.relic(opt.arg).text,"旧赠礼重排")
			chosen.append(opt.arg)
		check(chosen[1]==allowed[0] and migrated.d.rng==legacy.rng and not migrated.d.has("mail_id"),"旧选择或随机数丢失")
		restore(migrated)
	var seen=[]
	check(page.options.size()==3,"首领应给出三个选项")
	for option in page.options:
		var id=option.relic
		var item=b.relic(id)
		check(option.action=="voy_relic" and option.enabled and option.arg==id and option.label==item.name and option.desc==item.text,"信物标识或文字错位")
		check(id in allowed and id not in seen and Gifts.owner(id)==enemy and Relics.keeper(id)==enemy,"三选一混池或重复")
		seen.append(id)
	# The other sea in this chapter cannot be an earlier legitimate stop.
	var alt=b.boss_pool(v.d.map_id^1)[0]
	var bad=v.save_data()
	bad.page.options[0].relic=Gifts.pool(alt)[0]
	bad.page.options[0].arg=bad.page.options[0].relic
	deny(bad,"别组信物")
	bad=v.save_data()
	bad.page.options[0]=bad.page.options[1].duplicate(true)
	deny(bad,"重复候选")
	bad=v.save_data()
	bad.page.options[0].arg=page.options[1].arg
	deny(bad,"领取参数与物品不一致")
	bad=v.save_data()
	bad.page.source="chest"
	deny(bad,"普通来源冒领专属")
	bad=v.save_data()
	bad.page.enemy=alt
	deny(bad,"替换赠礼人")
	bad=v.save_data()
	bad.relics.append(allowed[0])
	deny(bad,"领过又领同组")
	bad=v.save_data()
	bad.page.options.pop_back()
	deny(bad,"缺失第三个选项")
	bad=v.save_data()
	bad.page.erase("enemy")
	deny(bad,"赠礼人丢失")
	var choice=restore(v)
	act(choice,"relic",seen[0])
	bad=choice.save_data()
	bad.relics.append(allowed[1 if allowed[0]==seen[0] else 0])
	deny(bad,"同组两件随身")
	bad=choice.save_data()
	bad.relics[bad.relics.size()-1]=Gifts.pool(alt)[0]
	deny(bad,"已领取信物换成未抵达首领的礼物")

func keeper(h:int,sea:int,enemy:int,difficulty:int):
	focus="首领 %d / %d档"%[enemy,difficulty]
	var v=chart(h,sea,difficulty,enemy)
	var d=v.d
	berth(v,"boss")
	check(d.page.enemy==enemy and d.path.size()==d.stations,"首领站未绑定")
	v=restore(v)
	var lost=Voyage.new()
	check(lost.load_data(v.save_data()),"失败分支无法开始")
	settle(lost,false)
	check(lost.d.stage=="ending" and lost.d.queue.is_empty() and not lost.d.page.won and lost.d.relics.is_empty(),"战败不发首领奖励")
	settle(v)
	var last=sea>=4
	var fourth=last and difficulty==5
	var end_task="fourth" if fourth else ("ending" if last else "next")
	if not last or fourth:
		card_ids(v,4)
		check(v.d.queue==[["relic","boss"],["letter"],[end_task]],"先选传说牌再发信物")
		all_four(v,enemy)
		var skip=restore(v)
		act(skip,"skip")
		var before=v.d.deck.size()
		act(v,"card",1)
		check(v.d.deck.size()==before+1 and skip.info()==v.info(),"选牌与跳过应抵达同一组三件")
		check(v.d.queue==[["letter"],[end_task]],"赠礼后没有额外奖励")
		v=restore(v)
		_gift_checks(v,enemy)
		act(v,"relic",v.d.page.options[1].arg)
	else:
		check(v.d.relics.is_empty() and v.d.deck==b.starter(h) and v.d.seen.is_empty(),"普通终章不得先行发牌或首领信物")
	check(v.d.page.kind=="letter" and v.d.queue==[[end_task]],"终章或过章队列错位")
	v=restore(v)
	act(v,"stamp",2)
	if fourth:check(v.d.chapter==4 and v.d.page.kind=="fourth" and v.d.relics.size()==1,"未带奖励进入第四章")
	elif last:check(v.d.stage=="ending" and v.d.page.won and v.d.chapter==3 and v.d.relics.is_empty(),"低档未在第三章收尾")
	else:
		check(v.d.page.kind=="talent" and v.d.queue==[["next"]],"领悟与觉醒次序")
		act(v,"talent",0)
		check(v.d.stage=="region" and v.d.relics.size()==1,"未带信物换海")
	check(v.d.queue.is_empty(),"结算队列未消费干净")
	restore(v)

func all_keepers():
	for sea in 6:
		for enemy in b.boss_pool(sea):
			check(enemy not in bosses and enemy in Gifts.KEEPERS,"首领分海重复或遗漏")
			bosses[enemy]=true
			var group=Gifts.pool(enemy)
			var first=78+6*(enemy-11 if enemy<100 else 6+enemy-100)
			check(group==range(first,first+4),"单个首领的四件实物编号错位")
			for id in group:
				check(id not in gifts and Gifts.valid(id) and Gifts.owner(id)==enemy,"四件固定池重叠")
				var item=b.relic(id)
				check(item.rank==Gifts.rank(id) and item.rank==5 and item.rarity=="镇海" and not item.name.is_empty() and not item.text.is_empty(),"专属的品级或说明有误")
				gifts[id]=true
			keeper(sea%4,sea,enemy,5 if sea>=4 else 1)
	for rank in range(1,5):
		keeper(rank-1,4+rank%2,b.boss_pool(4+rank%2)[rank%3],rank)
	check(bosses.size()==18 and gifts.size()==72 and claimed.size()==72,"守门人和信物覆盖不全")

func source_binding():
	focus="专属来源"
	var boss=b.boss_pool(0)[0]
	var gift=Gifts.pool(boss)[0]
	var v=chart(0,0,1,boss)
	berth(v,"boss")
	var bad=v.save_data()
	bad.relics.append(gift)
	deny(bad,"开战尚未获胜就拥有本海专属")
	settle(v)
	bad=v.save_data()
	bad.relics.append(gift)
	deny(bad,"选牌时提前拥有尚未发放的本海专属")
	act(v,"skip")
	bad=v.save_data()
	bad.page.options[0].arg=0
	bad.page.options[0].relic=0
	deny(bad,"专属三选一混入普通信物")
	bad=v.save_data()
	bad.queue=[["letter"],["ending"]]
	deny(bad,"领取首章赠礼后跳过下章")
	bad=v.save_data()
	bad.page.erase("enemy")
	for i in 3:
		var item=b.relic(i)
		bad.page.options[i]=v._opt(item.name,item.text,"relic",i,true,{"kind":"relic","relic":i})
	deny(bad,"专属赠礼去掉首领后整组换成普通信物")
	act(v,"relic",v.d.page.options[0].arg)
	act(v,"stamp",0)
	check(v.d.stage=="deckpick" and v.d.previous.source=="letter","收下赠礼后仍可在信件上升级")
	v=restore(v)
	act(v,"cancel")
	check(v.d.page.kind=="letter" and v.d.relics.size()==1,"取消重写不能重领首领赠礼")
	v=restore(v)
	act(v,"stamp",2)
	check(v.d.page.kind=="talent" and v.d.relics.size()==1,"携带赠礼进入领悟")
	restore(v)
	var ordinary=chart(0)
	berth(ordinary,"fight")
	settle(ordinary)
	bad=ordinary.save_data()
	bad.queue.push_front(["relic","boss"])
	deny(bad,"普通遭遇战塞入首领赠礼任务")
	var ending=chart(2,5,4)
	berth(ending,"boss")
	settle(ending)
	bad=ending.save_data()
	bad.queue.push_front(["relic","boss"])
	deny(bad,"第四档第三封信后追加专属")
	bad=ending.save_data()
	bad.queue.push_front(["card",2])
	deny(bad,"第四档第三封信后追加首领选牌")
	var shop=chart(0)
	berth(shop,"shop")
	bad=shop.save_data()
	bad.stock[1].relic=gift
	deny(bad,"商店货架混入专属")
	bad=shop.save_data()
	bad.page.options[1].relic=gift
	deny(bad,"商店说明混入专属")

func _reroll(v):
	var before=v.save_data()
	var index=-1
	for i in 3:
		if not v.scout_pool(i).is_empty():
			index=i
			break
	if not check(index>=0,"三张都不能重寄"):return
	var pool=v.scout_pool(index)
	var old=before.page.options[index].card
	var exclusions=[]
	for item in before.page.options:
		if item.has("card"):exclusions.append(item.card.trim_suffix("+"))
	check(before==v.d,"查看重寄候选消耗状态")
	var possible=b.reward_ids(v.d.hero,v.d.unlocks)
	for id in pool:
		check(id in possible and id not in exclusions and b.card(id).rank==b.card(old).rank,"重寄预览越组、重名或改品级")
	check(v.scout_cards(index),"有候选却不能重寄")
	var fresh=v.info().options[index].card
	check(fresh.trim_suffix("+") in pool and old.ends_with("+")==fresh.ends_with("+"),"重寄丢升级或偷换候选")
	check(v.d.deck==before.deck and v.d.gold==before.gold and v.d.queue==before.queue,"重寄不应收费或提前入组")
	for i in 3:
		if i!=index:check(v.info().options[i]==before.page.options[i],"误换邻牌")
	var paid=v.save_data()
	check(not v.scout_cards((index+1)%3) and v.d==paid,"同章重寄两次")
	var resumed=restore(v)
	check(resumed.scout_pool(index).is_empty() and not resumed.scout_cards(index),"存读绕过本章重寄")

func _common(v,source:String,minimum:int=1):
	var page=v.info()
	if not check(page.kind=="relic" and page.source==source and page.options.size()==3,"普通信物来源错误 "+source):return
	var available=Relics.pool(v.d.hero,v.d.unlocks)
	var ids=[]
	var best=0
	for option in page.options:
		var id=option.relic
		check(id in available and id not in v.d.relics and id not in ids and not Gifts.valid(id),"普通信物错池或重复")
		check(option.enabled and option.arg==id and option.label==b.relic(id).name,"普通信物显示与领取不一致")
		best=maxi(best,b.relic(id).rank)
		ids.append(id)
	check(best>=minimum,"普通信物低于保底")

func first_battles(h:int):
	# No route edits here. Follow the assigned sea, pick a
	# starter item and take a normal encounter in the very first column.
	focus="真实首站 "+str(h)
	for i in FIRST_SEEDS.size():
		var serial=FIRST_SEEDS[i]
		var v=Voyage.new()
		v.start(h,1,serial)
		var sea=Mist.sea(serial,1)
		check(v.info().options.size()==1 and v.info().options[0].arg==sea,"偏离本航程海域")
		var before=v.save_data()
		check(not v.act("voy_region",sea^1) and v.d==before,"误入另一海域")
		act(v,"region",sea)
		_common(v,"starter")
		var starter=v.info().options[0]
		act(v,"relic",starter.arg)
		var candidates=v.info().options.filter(func(o):return o.kind=="fight")
		if not check(not candidates.is_empty(),"首站夹具不再有普通战 "+str(serial)):continue
		act(v,"node",candidates[0].arg)
		var reached=v.d.rows[0][v.d.path.back()]
		check(v.d.map_id==sea and not reached.has("formation") and not reached.has("bounty"),"首战误进结阵或赏格 "+str(serial))
		check(v.d.stage=="battle" and v.d.floor==0 and v.d.wins==0,"不是首战")
		settle(v)
		var offered=card_ids(v,1)
		check(offered.any(func(id):return b.card(id).rank==i+1),"首战缺品级 "+str([serial,i+1]))

# 真实首站，选第一件信物和第一个普通战，只在结算时注入胜利。
func _first_offer(h:int,serial:int):
	var v=Voyage.new()
	v.start(h,1,serial)
	act(v,"region",v.info().options[0].arg)
	act(v,"relic",v.info().options[0].arg)
	act(v,"node",v.info().options.filter(func(o):return o.kind=="fight")[0].arg)
	settle(v)
	return v

func _refresh_snapshot(v):
	var original=restore(v).save_data()
	var old=original.duplicate(true)
	for page in [old.page,old.previous.get("page",{})]:
		for o in page.get("options",[]):
			if not o.has("card"):continue
			o.desc="旧说明"
			if not o.get("sold",false):o.label="旧牌名"
	var loaded=Voyage.new()
	check(loaded.load_data(old) and loaded.d==original,"重读牌面不应改变书签、售价、售罄、服务和返回页")

func _offer_variety():
	focus="选牌同档对照"
	# 0.8.1 三张都等到轮末。换掉一张，另两张、品级、后续随机数不动。
	var v=_first_offer(2,21)
	var ids=card_ids(v,1)
	check(ids.slice(0,2)==["2_06","2_30"] and b.card(ids[2]).rank==1 and
		not b.card(ids[2]).fx.any(func(e):return e[2]=="left"),"三张都要留手")
	check(v.d.rng==424292127 and v.d.seen==ids,"多掷了一次签或把未亮的牌记作已见")
	# 已经打开的旧选牌页不许再换，只更新牌面。
	var old=b.card("2_22")
	v.d.page.options[2].merge({"card":old.id,"label":old.name,"desc":old.text},true)
	v.d.seen[2]=old.id
	_refresh_snapshot(v)
	v=_first_offer(1,45)
	check(card_ids(v,1)==["1_07","1_40","1_46"],"同为保留护盾，潮与星仍是两种选择")
	# 钟伯 2029 第八站，同为刃，花舱、装舱、看舱不花各有用途。
	var group=["1_18","1_06","1_09"]
	var peers=v._card_pool(1,group)
	Voyage.Offers.refine(b,group,{0:peers,1:peers,2:peers},2029)
	check(group==["1_18","1_06","1_09"],"三张同色被误判为同一种选择")
	v=_first_offer(1,152)
	check(card_ids(v,1)==["1_17","1_23","1_07"] and v.scout_cards(2),"无法复现换牌")
	ids=card_ids(v,1)
	check(ids.slice(0,2)==["1_17","1_23"] and not b.card(ids[2]).fx.any(func(e):return e[2]=="under_fire")
		and v.d.rng==1638078968,"换牌后全等连击、换错位置或消耗额外随机数")
	v=chart(2)
	v.d.unlocks.seas=[0,1,2,3,4,5]
	v.d.rng=2029+104729*163
	v._card_page(3)
	ids=card_ids(v,3,true)
	check(ids.slice(1)==["2_43","2_45"] and ids[0]!="2_07" and b.card(ids[0]).rank==1 and
		v.d.rng==192183940 and v.d.seen==ids,"升级版护盾加抽留手牌重复，或保底、已见、随机数改变")
	# 没有合适替代时，不能硬改花色、降品级、越过未解锁边界。
	var only=["2_06","2_30","2_22"]
	Voyage.Offers.refine(b,only,{2:["2_22","2_04"]},3)
	check(only==["2_06","2_30","2_22"],"可用候选全要留手，仍强制换牌")
	v=chart(1)
	v.d.gold=500
	berth(v,"shop")
	_refresh_snapshot(v)
	act(v,"buy",0)
	_refresh_snapshot(v)
	act(v,"buy",2)
	_refresh_snapshot(v)
	v=chart(2)
	berth(v,"camp")
	for option in [1,2]:
		act(v,"camp",option)
		_refresh_snapshot(v)
		act(v,"cancel")

func _same_chapter_inputs(h:int):
	# This is a sampler, not a save. Keep the same hero, sea, incoming
	# random state and eligibility; vary only the chapter number. Compare
	# card IDs and post-draw RNG, not just a broad frequency interval.
	focus="同种跨章 "+str(h)
	for seed_value in [2,7,31,93,157,661,1139,2184,3700,8741,60117,393920]:
		var v=Voyage.new()
		v.start(h,1,seed_value)
		v.d.map_id=0
		var initial=v.save_data()
		for tier in [0,1,2,3,12,13,14,-1]:
			var reference=[]
			for chapter in range(1,4):
				v.d=initial.duplicate(true)
				v.d.chapter=chapter
				var result=[]
				if tier==-1:
					v._make_shop()
					result=[v.d.stock[0].card,v.d.stock[0].price]
					check(b.card(result[0]).rank>=2,"商店首张卡低于稀有")
				else:
					v._card_page(tier)
					var minimum=tier-10 if tier>=10 else [1,3,4,3][tier]
					result=card_ids(v,minimum,tier==3)
					check(v.scout_cards(0),"同种测试的首张没有重寄候选")
					result.append_array(card_ids(v,minimum,tier==3))
				result.append(v.d.rng)
				if chapter==1:reference=result
				else:
					check(result==reference,"章号单独改变了抽卡 "+str([seed_value,tier,chapter]))
					comparisons+=1

func _battle_rewards(h:int):
	for mode in ["fight","elite","crossing","escort","company","bounty","elite_bounty"]:
		focus="战后 "+str(h)+" "+mode
		var v=chart(h)
		var kind="elite" if mode in ["elite","crossing","elite_bounty"] else "fight"
		if mode=="company":
			var found=false
			for i in v.d.rows.size():
				for j in v.d.rows[i].size():
					if not v.d.rows[i][j].get("company",false):continue
					v.d.floor=i
					v.d.path=[]
					for prev in i:v.d.path.append(0)
					v.d.ticket=1
					v._map_page()
					act(v,"node",j)
					found=true
					break
				if found:break
			check(found and v.d.page.has("formation") and not v.d.page.crossing,"未进入双敌遭遇")
		else:
			berth(v,kind,-1,mode in ["crossing","escort"],{"bounty":0,"elite_bounty":4}.get(mode,-1))
		var old=v.save_data()
		settle(v)
		if mode=="escort":
			check(v.d.page.kind=="drift" and v.d.queue==[["complete"]] and v.d.seen==old.seen,"护送不能发选牌或信物")
			check(v.d.gold-old.gold in range(32,38),"护送没有额外14邮贝")
			act(v,"receive",1)
			check(v.d.stage=="map","护送未返回地图")
			continue
		if mode=="bounty":
			check(v.d.page.kind=="bounty" and v.d.seen==old.seen,"赏格不应提前抽牌")
			act(v,"bounty",0)
		var guaranteed=3 if kind=="elite" else 1
		card_ids(v,guaranteed,mode=="crossing")
		v=restore(v)
		_reroll(v)
		card_ids(v,guaranteed,mode=="crossing")
		var choice=v.d.page.options[2].card
		act(v,"card",2)
		check(v.d.deck==old.deck+[choice],"重寄后领取的牌与显示不同")
		if mode=="elite_bounty":
			check(v.d.page.kind=="bounty" and v.d.page.payout==4,"精英赏格应在卡牌后")
			act(v,"bounty",0)
		if mode in ["elite","elite_bounty"]:
			_common(v,"elite",3)
			act(v,"relic",v.d.page.options[0].arg)
		else:check(v.d.relics==old.relics,"遭遇或闯关额外发信物")
		check(v.d.stage=="map" and v.d.floor==old.floor+1,"战后奖励次数不对")

func _offers(h:int):
	focus="奇遇和商店 "+str(h)
	for entry in [[2,1,2],[1,1,3],[4,0,4],[0,1,0]]:
		# An unvisited first-chapter errand would replace the ordinary
		# event on arrival. Stage the second sea pair without any errand.
		var v=chart(h,3)
		check(Stories.next(v.d)<0,"仍有未办的长线奇遇")
		var effect=Shore.ENTRIES[entry[0]][2][entry[1]]
		check(effect[1]==("relic" if entry[2]==0 else "card") and effect[2]==entry[2],"事件夹具已变化")
		berth(v,"event",entry[0])
		check(v.info().event_id==entry[0],"奇遇被另一桩托付替代")
		act(v,"event",entry[1])
		if entry[2]==0:_common(v,"event")
		else:
			card_ids(v,entry[2])
			_reroll(v)
			card_ids(v,entry[2])
		restore(v)
	var special=chart(h,2)
	berth(special,"fight")
	settle(special)
	card_ids(special,1)
	check(not "至少有一张" in special.d.page.text,"倒悬戏台不应有普通战保底")
	var star=chart(h,4)
	berth(star,"fight")
	settle(star)
	card_ids(star,1)
	act(star,"skip")
	check(star.d.stage=="map" and not star.d.star_gift,"首战不再附送星海信物")
	restore(star)
	berth(star,"fight")
	settle(star)
	check(star.d.queue==[["complete"]] and not star.d.star_gift,"星海赠礼仍在生效")
	var chest=chart(h)
	berth(chest,"chest",-1,false,3)
	var binder=restore(chest)
	act(chest,"bounty",0)
	_common(chest,"chest")
	act(binder,"bounty",1)
	card_ids(binder,3,true)
	_reroll(binder)
	card_ids(binder,3,true)
	var shop=chart(h)
	shop.d.gold=500
	berth(shop,"shop")
	var lot=shop.d.stock
	check(lot.size()==3 and lot[0].kind=="card" and lot[1].kind=="relic" and lot[1].relic<Gifts.BASE,"商店混池")
	check(lot[0].card in b.reward_ids(h) and b.card(lot[0].card).rank>=2,"商店待售卡非法")
	shop=restore(shop)
	act(shop,"buy",1)
	check(not shop.act("voy_buy",1) and shop.d.relics==[lot[1].relic],"商店可以重复领取")
	shop._make_shop()
	var next=shop.d.stock
	check(next[1].kind=="card" and b.card(next[1].card).rank==3 and next[1].card!=next[0].card,"同章售出信物后未补独立史诗")

func _unlocks(h:int):
	focus="首胜资格 "+str(h)
	var book_log={}
	var v=chart(h)
	v.d.unlocks=Ledger.snapshot(book_log,h)
	var frozen=v.d.unlocks.duplicate(true)
	for sea in 6:
		var boss=b.boss_pool(sea)[2]
		var receipt=Ledger.award(book_log,h,sea,boss)
		var first=52+2*sea
		check(receipt.cards==[first,first+1] and receipt.relic==60+Relics.KEEPERS.find(boss),"首次击退登记不符")
		check(Ledger.award(book_log,h,sea,boss).is_empty(),"重复首胜")
		var later=Ledger.snapshot(book_log,h)
		var other=Ledger.snapshot(book_log,(h+1)%4)
		check(v.d.unlocks==frozen and b.reward_ids(h,v.d.unlocks).size()==60,"首胜改动当前航程")
		check(receipt.relic not in Relics.pool(h,frozen) and receipt.relic in Relics.pool((h+1)%4,other),"通用信物解锁时点错误")
		for slot in [first,first+1]:
			var id="%d_%02d"%[h,slot]
			check(id not in b.reward_ids(h,frozen) and id in b.reward_ids(h,later) and sea not in other.seas,"海域卡解锁越过角色或航次")
			var next=Voyage.new()
			next.start(h,1,7829)
			next.d.unlocks=later
			next.d.seen=b.reward_ids(h,later)
			next.d.seen.erase(id)
			check(next._draw_card(b.card(id).rank,[])==id,"新航程漏发唯一未见牌 "+id)
			check(next._draw_card(b.card(id).rank,[id])!=id,"见尽同品级后同屏重复")
		for gift in Gifts.pool(boss):check(gift not in Relics.pool(h,later),"专属错误进入下一航程普通池")
	check(b.reward_ids(h,Ledger.snapshot(book_log,h)).size()==72,"六次首胜未集全卡位")

func fourth_boundary():
	focus="第四章前后的赠礼"
	var v=chart(0,4,5)
	berth(v,"boss")
	settle(v)
	act(v,"skip")
	act(v,"relic",v.d.page.options[0].arg)
	var held=v.d.relics.duplicate()
	act(v,"stamp",2)
	v=restore(v)
	act(v,"last_path",0)
	v=restore(v)
	act(v,"last_rest",0)
	act(v,"last_knock",0)
	check(v.d.page.enemy==Fourth.ENEMY and v.d.queue.is_empty(),"第四章误用旧海域战斗队列")
	v=restore(v)
	var stash=[v.d.deck.duplicate(),v.d.seen.duplicate(),v.d.gold]
	settle(v)
	check(v.d.page.kind=="fourth" and v.d.page.step==3 and v.d.relics==held and v.d.queue.is_empty(),"第四章重复发放选牌或首领专属")
	check(stash==[v.d.deck,v.d.seen,v.d.gold],"第四章胜利误发普通奖励")
	v=restore(v)
	act(v,"last_open",0)
	check(v.d.stage=="ending" and v.d.page.won and v.d.relics==held,"第四章收尾丢失正确专属")
	restore(v)

func _init():
	all_keepers()
	source_binding()
	fourth_boundary()
	_offer_variety()
	for hero in 4:
		first_battles(hero)
		_same_chapter_inputs(hero)
		_battle_rewards(hero)
		_offers(hero)
		_unlocks(hero)
	print("First-column seeds (ranks 1..4): ",FIRST_SEEDS," / identical chapter comparisons: ",comparisons)
	print("Rarity pools: %d keepers, %d gifts claimed, %d reloads, %d rejected saves, %d checks, %d failures"%[bosses.size(),claimed.size(),snapshots,rejected,checks,failures])
	quit(int(failures>0))
