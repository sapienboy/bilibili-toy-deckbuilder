extends RefCounted
## One trace belongs to one preview. Record the clause that actually paid
## out, not the name of a card or the starting state of a different copy.
const Rhythm=preload("res://scripts/courier_rhythm.gd")
const Links=preload("res://scripts/card_links.gd")
const SCALE=[
	"alt","flock","wing","dives","red","spend","sword","fletch","glide","stitch","quill","borrow","recall","reel",
	"batter","bash","slam","ram","shell","thorn","briar","rage","store","stow","boiler","pump","refit","haul",
	"unload","skewer","surge","launch","raft","peel","dream","lit","burn","dye","echo_left","echo_right",
	"pages","read_pages","page_ink","held_free","sink","price","change","market_hit","market_guard",
	"ante","stake","deal","free","run","bag","full","raise","roll","swipe","pocket","swap"]
const DRAW=["draw","page_draw","blade_draw","cheap_draw","deal","haul"]
const STRIKE=["a","hit","multi","pierce","breach","rain","flash","fletch","glide","flock","spend","red","sword","batter",
	"bash","slam","ram","thorn","briar","rage","skewer","surge","launch","raft","lit","burn","ante",
	"held_free","market_hit","swipe","free","run","full"]
const NEED={
	"feathered":"需要1羽","blade_chain":"先打出一张刃牌","following":"先打出一张牌",
	"shallow":"舱要少于4","heavyhold":"需要8舱",
	"edge":"上张须是刃牌","sea":"上张须是潮牌","sky":"上张须是星牌","other":"先出另一种花色",
	"used":"本轮还没合印","anchored":"本轮还没合印","cross":"本轮还没合印","returned":"本轮还没收回刃牌",
	"before_art":"本轮已经合印","follow":"本轮还没追斩","winged":"需要2羽","no_feather":"还有羽",
	"att":"主敌没有进攻","idle":"主敌正在进攻","under_fire":"主敌这招不是连击","crack":"敌方还没有破绽",
	"foil":"目标没有护盾","bare":"身上还有护盾","safe":"自己还没有护盾","unbroken":"上轮失去了生命",
	"full_guard":"上轮须挡住全部攻击","at_anchor":"本轮还没打出压舱牌","loaded":"需要4舱","emptyhold":"舱还没空",
	"spiked":"需要3棘","reading":"还需一张留手牌","two_pages":"手中须另有2张留手牌","on_credit":"还没存下下轮效果",
	"top_free":"明牌须为零费","top_paid":"明牌须为付费牌","no_show":"牌顶已经亮出","shown":"还没亮出牌顶",
	"on_tail":"上张须为零费牌","freeplay":"本轮没出过零费牌","first":"本轮已出过牌","early":"已过本轮前两张",
	"late":"要先打出2张牌","tiny":"打出后最多剩2张","vacant":"打出后最多剩1张","bigrack":"手中还需有4张牌"
}
const SHORT={
	"glide":"需要1羽，或先收回刃牌",
	"borrow":"没有可收回的刃牌","recall":"上张须是能收回的刃牌","reel":"本轮没有可收回的刃牌",
	"alt":"先出另一种花色","fletch":"需要1羽","stitch":"需要2羽","quill":"需要1羽和破绽",
	"spend":"没有可用的锋","red":"需要锋","sword":"本轮还没出过刃牌","wing":"需要羽","dives":"需要羽","flock":"没有可用的羽",
	"store":"没有可存的护盾","peel":"目标没有护盾","boiler":"需要3棘","batter":"没有护盾可用","ram":"没有护盾可用",
	"slam":"需要护盾","bash":"需要2点护盾","thorn":"需要棘","shell":"需要棘","briar":"需要棘","rage":"需要棘",
	"pump":"需要4舱","surge":"需要6舱","unload":"空舱","haul":"多抽需要2舱","skewer":"需要2舱","launch":"空舱","raft":"需要4舱",
	"lit":"没有可用的墨","burn":"没有可用的墨","dye":"没有可复制的墨","dream":"需要2墨","echo_left":"没有能照抄的留手牌",
	"echo_right":"没有能照抄的留手牌","pages":"没有别的留手牌","read_pages":"没有别的留手牌","page_ink":"没有别的留手牌",
	"market_hit":"需要付费明牌","market_guard":"需要付费明牌","price":"需要付费明牌","held_free":"没有别的零费牌",
	"free":"本轮还没出过零费牌","run":"本轮还没出过牌","swipe":"需要铃","raise":"没有筹","ante":"没有可用的筹",
	"deal":"需要1筹","stake":"需要2筹","change":"没有筹","pocket":"还需至少2张手牌",
	"full":"没有剩余手牌","bag":"没有剩余手牌","swap":"手牌和牌顶都要有牌","roll":"没有能置顶的手牌"
}
var rows=[]
# A single operation may print two alternatives. The preview records which
# one actually resolved, even when earlier effects changed the resource.
var branches={}
var reason=""
var missing=""
var automatic=""
var first_hit_bonus=""
var chase=false
var mark=""
var _before=[]
var _start_hit=0
var _paid=false
var _price=0
var _reveal=false
var _seen_page=false

func prepare(f):
	_seen_page=not Rhythm.margin(f).is_empty()

func _measure(f,op:String)->Array:
	var s=f.s
	if op in STRIKE:
		if op in ["flash","fletch","glide"]:return [s.flashes]
		return [f._losses.size()]
	if op in DRAW:return [s.hand.size()]
	match op:
		"refit":return [s.cargo,s.block]
		"b","wing","pump","unload","shell","dream","market_guard","raise","change","bag","pages","read_pages","peel":return [s.block]
		"echo_left","echo_right":return [s.block,s.energy,s.hand.size(),f._losses.size()]
		"returnhand":return [s.returning.size()]
		"recall","reel","borrow","swap","roll","stow","sink":return [s.hand.size(),s.known_top,s.draw.size(),s.cargo]
		"fuel","page_ink","dye":return [s.resource,s.chimes,s.flashes]
		"ballast","store","boiler":return [s.cargo]
		"alt","feather":return [s.feather]
		"price","coinbag","pocket":return [s.chips]
		"stake":return [s.chimes]
		"quill":return [s.open]
		"fresh":return [s.extra]
		"e","stitch":return [s.energy]
		"heal":return [s.hp]
		"stamp":return [s.stamps.size(),s.triggers]
		"dives":return [s.next]
		"bell":return [s.chimes]
		"wait":return [s.delay]
		_:return [s.get(op,0)]

func _why_not(f,code:String,condition:String,face:Dictionary)->String:
	var s=f.s
	if condition=="reprise":
		var suit=Rhythm.SUITS[f._printed_color]
		return "先打%s牌，再接一张非%s牌"%[suit,suit]
	if condition=="rich":return "需要2墨"
	if s.turn==1 and condition in ["full_guard","unbroken"]:return "第一轮没有上轮记录"
	if condition in ["top_free","top_paid"] and face.is_empty():return "还没亮出牌顶"
	return NEED.get(condition,SHORT.get(code,""))

func uncertain(tag:String)->bool:
	return tag in ["reading","two_pages"] and _reveal and not _seen_page

func before(f,fx:Array,allowed:bool,prior:Dictionary,face:Dictionary):
	_before=[]
	var op=fx[0]
	var tag=fx[2]
	if tag=="" and op not in SCALE:return
	# Never infer the result of a blind draw from a light or its tooltip.
	if uncertain(tag):
		missing="抽牌后检查是否还有留手牌"
		return
	if not allowed:
		if missing=="":missing=_why_not(f,op,tag,face)
		return
	var s=f.s
	if op in ["recall","reel"] and prior.get("sword_slot",-1)<0:
		missing=SHORT[op]
		return
	if op=="borrow" and Links.last_blade(s)=="":
		missing="没有可收回的刃牌，改为抽牌"
		return
	if op=="deal" and s.chips<1:
		missing=SHORT.deal
		return
	if op=="haul" and s.cargo<2:
		missing=SHORT[op]
		return
	if op=="stow":
		var slot=Links.heaviest(f.book,s.hand,-1,s.get("sealed",-1),s.get("gratis",[]))
		if slot<0 or f.hand_card(slot).cost==0:
			missing="没有付费牌，只装1舱"
			return
	if op=="sink" and (Rhythm.visible(f).is_empty() or s.draw.size()<2):return
	_paid=op=="sink"
	_price={"lit":ceili(s.resource*.5),"burn":s.resource,"spend":s.resource,"rage":s.resource,
		"ante":s.chips,"flock":s.feather,"ram":s.block,"batter":mini(s.block,3),"launch":s.cargo}.get(op,0)
	_start_hit=f._losses.size()
	_before=_measure(f,op)

func after(f,card:Dictionary,i:int):
	var fx=card.fx[i]
	var op=fx[0]
	var s=f.s
	if op=="draw":_reveal=true
	if _before.is_empty():return
	var now=_measure(f,op)
	if now==_before and not _paid or op=="haul" and now[0]-_before[0]<=1:
		if op in DRAW:
			if s.hand.size()>=f.book.HAND_LIMIT:missing="手牌已满"
			elif op in ["blade_draw","page_draw","cheap_draw"]:
				missing="抽牌堆里没有"+{"blade_draw":"刃牌","page_draw":"留手牌","cheap_draw":"零费牌"}[op]
			else:missing="没有可多抽的牌"
		elif op in STRIKE and f.Life.down(s):missing="锁血，本轮无法追加伤害"
		elif op=="heal":missing="生命已满"
		elif op in ["feather","alt"] and s.feather>=6:missing="羽已满"
		elif op in ["coinbag","pocket","price"] and s.chips>=8:missing="筹已满"
		elif op in ["ballast","boiler","store"] and s.cargo>=24:missing="舱已满"
		else:missing=SHORT.get(op,missing)
		return
	rows.append(i)
	# 只标出实际发生的分支，不标必得的抽牌或没付的费用。
	if op=="refit":branches[i]="guard" if now[0]<_before[0] else "load"
	elif op=="glide":branches[i]="free" if s.get("returned_blade",false) else "pay"
	elif op in ["borrow","stow","haul","sink"]:branches[i]=op
	var phrase=card.clauses[i]
	var cost=""
	if _price>0:
		var unit={"lit":"墨","burn":"墨","spend":"锋","rage":"棘","flock":"羽","ante":"筹","batter":"点护盾","ram":"点护盾","launch":"舱"}
		cost="消耗%d%s，"%[_price,unit[op]]
	if op in STRIKE and op not in ["flash","fletch","glide"]:
		var extra=0
		for j in range(_start_hit,f._losses.size()):extra+=f._losses[j][1]
		phrase=cost+("再造成%d点伤害" if i>0 else "造成%d点伤害")%extra
	elif op in DRAW:
		phrase=("消耗1筹，" if op=="deal" else "")+"抽%d张牌"%(now[0]-_before[0])
	elif op=="fuel":phrase="获得%d%s"%[fx[1],["锋","棘","墨","铃"][s.hero]]
	elif op=="quill":phrase="消耗1羽，延长破绽%d轮"%fx[1]
	elif op=="glide":
		phrase=("不花羽，追斩%d次" if s.get("returned_blade",false) else "消耗1羽，追斩%d次")%(now[0]-_before[0])
	elif op=="refit":
		phrase="消耗4舱，再获得%d点护盾"%(now[1]-_before[1]) if now[0]<_before[0] else "装入2舱"
	elif op=="stitch":phrase="消耗2羽，恢复%d点能量"%fx[1]
	elif op=="pump":phrase="消耗4舱，再获得%d点护盾"%(now[0]-_before[0])
	elif op=="stake":phrase="消耗2筹，响铃%d次"%fx[1]
	elif op=="returnhand":phrase="下轮收回「"+card.name+"」"
	elif op in ["wing","pages","read_pages","raise","bag","shell","dream","market_guard","change","unload","peel"]:
		phrase=("额外获得%d点护盾" if "b" in card.tags else "获得%d点护盾")%(now[0]-_before[0])
	elif op in ["price","pocket","coinbag"]:phrase="获得%d筹"%(now[0]-_before[0])
	elif op in ["feather","alt"]:phrase="获得%d羽"%(now[0]-_before[0])
	elif op in ["ballast","store","boiler"]:phrase="装入%d舱"%(now[0]-_before[0])
	elif op in ["recall","reel","echo_left","echo_right","stash","sink","stow","swap","borrow"]:phrase=""
	elif fx[2]!="" and "，" in phrase:phrase=phrase.substr(phrase.find("，")+1)
	if phrase!="":reason=phrase

func finish(f,old:Dictionary):
	var s=f.s
	if reason=="" and automatic!="":reason=automatic
	if reason=="" and first_hit_bonus!="":reason=first_hit_bonus
	if reason=="" and chase:reason="接上燕返，额外追斩1次"
	if reason=="" and mark!="":reason=mark
	var ability=""
	for code in s.boon_marks:
		if code in old.get("boon_marks",[]):continue
		# Never classify the cost of a face-down card when forecasting a draw.
		if code in ["fish_sticks","moon_debt"]:continue
		for id in s.gone:
			if code in f.book.card(id).tags:
				ability=f.book.card(id).name
				break
		if ability!="":break
	var active=not rows.is_empty() or reason!="" or ability!="" or f._seal_result!=""
	if reason=="" and ability!="":reason="发动「"+ability+"」"
	return {"ready":active,"active_rows":rows,"branches":branches,"benefit":reason,"missing":missing,"extra_power":ability}
