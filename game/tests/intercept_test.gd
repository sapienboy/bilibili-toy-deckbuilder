extends SceneTree
## All forks use ordinary plays from the same save. The only controlled
## variables are the original run config, deck order and authored commands.
const Fight=preload("res://scripts/fight.gd")
const Book=preload("res://scripts/book.gd")
const Form=preload("res://scripts/formation.gd")
const SEED=314159
var book=Book.new()
var checks=0
var failures=0
var forks=0
var steps=0
var label=""

func _init():
	_every_courier()
	_limits()
	_hits()
	_parts()
	_squads()
	_momentum()
	_changing_orders()
	_persistence()
	print("Interception: ",forks," save forks, ",steps," actions, ",checks," checks, ",failures," failures.")
	quit(int(failures>0))

func check(ok:bool,note:String):
	checks+=1
	if ok:return
	failures+=1
	if failures<=35:printerr("FAIL ",label," ",note)

func _id(h:int,n:int)->String:
	return "%d_%02d"%[h,absi(n)]+("+" if n<0 else "")

# Marker deck mirrors the deterministic shuffle. No in-battle hand, resource,
# cooldown, HP or intent manipulation. Negative card numbers denote upgrades.
func _deal(h:int,foe:int,ordered:Array=[],options:Dictionary={}):
	var hp=book.hero(h).hp
	var cfg={"hero":h,"hp":hp,"max_hp":hp,"difficulty":1,"wins":1,"chapter":1,"relics":[]}
	cfg.merge(options,true)
	var elite=foe in range(30,48)
	if cfg.has("map_id"):
		cfg.formation=Form.lineup(cfg.map_id,foe,elite)
	var hand=[]
	var rest=book.starter(h)
	for n in ordered:
		hand.append(_id(h,n))
		rest.erase(_id(h,absi(n)))
	hand.append_array(rest)
	cfg.deck=book.collection_ids(h).slice(0,hand.size())
	var probe=Fight.new()
	probe.start(cfg,foe,elite,SEED)
	var stack=probe.s.draw.duplicate()
	stack.reverse()
	var positions=probe.s.hand+stack
	for i in positions.size():cfg.deck[book.card(positions[i]).art]=hand[i]
	var f=Fight.new()
	f.start(cfg,foe,elite,SEED)
	stack=f.s.draw.duplicate()
	stack.reverse()
	check(f.s.hand+stack==hand,"deterministic opening")
	return f

func _fork(f):
	var other=Fight.new()
	var ok=other.load_data(JSON.parse_string(JSON.stringify(f.save_data())))
	check(ok,"JSON reload")
	if not ok:return f
	check(other.s==f.s and other.view()==f.view(),"state and intent survive reload")
	forks+=1
	return other

func _do(f,op)->bool:
	if op is int:return f.play(f.s.hand.find(_id(f.s.hero,op)))
	match op:
		"end":return f.end_turn()
		"keep":return f.intercept(-1)
		"reply":return f.play(f.s.hand.find(_id(f.s.hero,2)),true)
		"mail":return f.mail(0)
		"art":return f.ability(0)
		"sheath":return f.ability(1)
	if str(op).begins_with("aim"):return f.aim(int(op[-1]))
	return f.intercept(int(op[-1]))

func _step(f,op):
	var old=f.save_data()
	var v=f.view()
	var shadow=_fork(f)
	var offer=f.intercept_info()
	check(v.intercept==offer and f.s==old,"reading a letter cannot consume it")
	if op is int:
		var idx=f.s.hand.find(_id(f.s.hero,op))
		check(idx>=0 and not f.preview(idx).is_empty() and old==f.s,"legal card preview "+str(op))
	var ok=_do(f,op)
	check(ok,"unaccepted step "+str(op)+" "+str(offer))
	if not ok:return false
	steps+=1
	check(_do(shadow,op) and shadow.s==f.s and shadow.view()==f.view(),"reproducible action "+str(op))
	if str(op)=="end":
		check(f.s.last_attack.loss==v.incoming,"actual enemy loss matches projection")
	elif str(op)=="keep" or str(op).begins_with("send"):
		var receipt=f.intercept_info()
		check(receipt.used and not receipt.can_keep and not receipt.can_send,"one use")
		check(receipt.source==offer.source and receipt.source_name==offer.source_name,"source stays fixed")
		for key in ["kind","suit","price","stamp","amount"]:
			check(receipt[key]==offer[key],"fixed receipt "+key)
		for key in ["played","total_played","suits","seen","last","free","art_used","art_count",
				"reply_used","impacts","paid_sum","played_colors","heavy_count"]:
			check(f.s[key]==old[key],"independent of card or art "+key)
		if op=="keep":
			check(receipt.kept,"kept flag")
			if old.stamps.size()<2:
				check(f.s.stamps==old.stamps+[offer.suit] and f.s.energy==old.energy,"one stamp without an energy charge")
			else:
				check(f.s.stamps.is_empty() and f.s.triggers==old.triggers+1,"normal completed set")
		else:
			check(not receipt.kept and receipt.stamp==receipt.suit,"sent flag + matching seal")
			check(f.s.stamps==old.stamps.slice(0,old.stamps.size()-1),"only last stamp spent")
			for key in ["energy","triggers","combos","tide","tide_bursts","cut","seed"]:
				check(f.s[key]==old[key],"transfer preserves "+key)
		var after=f.save_data()
		check(not f.intercept(-1) and not f.intercept(0) and f.s==after,"no double dispatch")
		_fork(f)
	return true

func _play(f,ops:Array):
	for op in ops:
		if not _step(f,op):break
	return f

func _reject(f,targets:Array):
	var old=f.save_data()
	var view=f.view()
	for target in targets:check(not f.intercept(target) and f.s==old and f.view()==view,"refuse "+str(target))

func _every_courier():
	for h in 4:
		label=book.hero(h).name
		var f=_deal(h,0,[1,0,0,3,3,2,1,1,4,5,10,12])
		check(f.intercept_info().is_empty(),"first round is clear")
		_reject(f,[-2,-1,0,1])
		_play(f,[1,"end"])
		var old=f.save_data()
		var offer=f.intercept_info()
		check(offer.source==0 and offer.source_name==book.enemy(0).name and offer.amount==6,"sender and amount")
		check(offer.kind=="armor" and offer.price==3 and offer.suit==1,"armor letter")
		check(offer.can_keep and offer.can_send and offer.stamp==1 and not offer.used,"two legal destinations")
		var normal=_fork(f)
		var sent=_fork(f)
		_reject(f,[-2,1,2,99])
		_step(f,"keep")
		check(f.s.hp==old.hp-3 and f.s.taken==3 and f.s.block==old.block,"paid with HP")
		check(f.s.foe_hp==old.foe_hp and f.s.draw==old.draw and f.s.hand==old.hand,"keep leaves cards untouched")
		check(f.view().per_hit==normal.view().per_hit and f.s.foe_block==old.foe_block,"self does not weaken enemy")
		match h:
			0:check(f.s.resource==old.resource+1 and f.s.feather==old.feather+1,"1 edge, 1 feather")
			1:check(f.s.cargo==old.cargo+3 and f.s.stay==1,"3 cargo and no decay")
			2:check(f.s.dream==4 and f.s.dream_age==0 and f.s.ash==1,"new dream and ember")
			3:check(f.s.chips==old.chips+1 and f.s.known_top==old.draw.back(),"known top without draw")
		_step(sent,"send0")
		check(sent.s.foe_hp==old.foe_hp-6 and sent.s.foe_block==1,"take real armor then pierce")
		check(sent.s.hp==old.hp and sent.view().per_hit==normal.view().per_hit,"one armor still enables smash")
		_step(normal,"end")
		_step(sent,"end")
		_step(f,"end")
		check(sent.s.hp==normal.s.hp and f.s.hp==normal.s.hp-3,"self cost in addition to original attack")
		check(not normal.s.has("intercepted") and not sent.s.has("intercepted"),"unused turn leaves no receipt")
		check(sent.intercept_info().can_keep and not sent.intercept_info().used,"third round immediately available")
		if h==1:check(f.s.resource==old.resource and f.s.stay==0,"only this round's thorns retained")

func _limits():
	label="自拆门槛与末戳"
	check(Fight.new().intercept_info().is_empty() and not Fight.new().intercept(-1),"before battle")
	for life in [1,2,3,4]:
		var low=_play(_deal(0,0,[0,1,0,0,1,1],{"hp":life+9}),[0,"end"])
		var info=low.intercept_info()
		check(low.s.hp==life and not info.can_send and info.can_keep==(life>3),"life "+str(life))
		_reject(low,[0])
		if life<=3:
			_reject(low,[-1])
			_play(low,[1,"send0"])
			check(low.s.hp==life,"can still send")
		else:
			_step(low,"keep")
			check(low.s.hp==1,"leave one life")
	var empty=_play(_deal(3,0),["end"])
	check(empty.s.draw.is_empty() and not empty.intercept_info().can_send,"empty deck, no residual stamp")
	_reject(empty,[0])
	_step(empty,"keep")
	check(empty.s.known_top=="" and empty.s.draw.is_empty() and empty.s.chips==1,"empty deck never reshuffles")
	var safe=_play(_deal(0,1,[0,1,1,2,3,-3],{"map_id":0}),["end",-3])
	check(safe.view().targets[0].hits==0 and safe.view().targets[1].per_hit==2,"small escort beside a quiet leader")
	check(safe.intercept_info().is_empty(),"weak single strike cannot fund a dispatch")
	_reject(safe,[-1,0,1])
	var block=_play(_deal(0,0,[0,0,0,1,1,1,2]),["end",1])
	var shield=block.s.block
	var hp=block.s.hp
	_step(block,"keep")
	check(block.s.block==shield and block.s.hp==hp-3,"existing shields cannot pay the cost")
	_step(block,"reply")
	check(block.s.reply_used and block.s.hp==hp-5 and block.s.stamps.is_empty(),"using a reply after accepting a letter")
	var order=_play(_deal(0,0,[0,0,1,1,3,1,22,2]),[0,"end"])
	var wait=_play(_fork(order),[22,1])
	check(wait.s.combos==1 and wait.intercept_info().is_empty(),"third stamp closes window")
	_reject(wait,[-1,0])
	var misread=_play(_fork(order),[22])
	check(misread.intercept_info().stamp==0 and not misread.intercept_info().can_send,"wrong last stamp")
	var broken=_play(_fork(order),[0])
	check(broken.intercept_info().kind=="strike" and broken.intercept_info().amount==3 and broken.intercept_info().can_send,"full break changes a tide into an available blade")
	_step(broken,"send0")
	check(broken.view().per_hit==3,"original seven armor is not transferred twice")
	var sheath=_play(_fork(order),["sheath",22])
	check(sheath.intercept_info().can_send and sheath.s.stamps==[0,1],"actual stance changes last stamp")
	_step(sheath,"send0")
	_play(order,[1,"send0"])
	check(order.s.stamps==[0] and sheath.s.stamps==[0],"stance and printed suit both usable")
	var buried=_play(_deal(0,0,[1,0]),[1,0,"end"])
	check(buried.s.stamps==[1,0] and not buried.intercept_info().can_send,"matching stamp underneath is inaccessible")
	_reject(buried,[0])
	var empty_energy=_play(_deal(0,0,[1,1,0,0,0,1,3]),[1,"end","mail",3])
	check(empty_energy.s.energy==0 and empty_energy.intercept_info().can_send,"mail and cards can spend all energy before transfer")
	var mailed=empty_energy.s.sent
	_step(empty_energy,"send0")
	check(mailed!="" and empty_energy.s.sent==mailed and empty_energy.s.energy==0,"posted card and energy unchanged")

func _hits():
	label="拆连击、重击、虚弱、截击"
	var base=_play(_deal(0,22,[0,2,0,1,3,0,1,2],{"tide":1}),[0,2,"end"])
	var letter=base.intercept_info()
	check(base.view().hits==2 and base.view().per_hit==5 and base.s.stamps==[0,2],"two hits prepared")
	check(letter.kind=="flurry" and letter.amount==5 and letter.suit==2 and letter.price==3,"send one full follow-up")
	var sent=_play(_fork(base),["send0"])
	check(sent.s.stamps==[0] and sent.view().hit_values==[5] and sent.s.foe_hp==base.s.foe_hp-5,"only the follow-up leaves")
	check(sent.view().intent.contains("已截") and not sent.view().intent.contains("×2") and sent.view().incoming==5,"changed intent")
	var cross=_play(_fork(sent),[1,2])
	check(cross.s.cut==10 and cross.s.tide==2,"removed stamp delays ordinary combo")
	_step(cross,"end")
	check(cross.s.last_attack.reflected==3 and cross.s.last_attack.loss==0,"reflection only on actual strike")
	_step(base,"end")
	_step(sent,"end")
	check(base.s.last_attack.loss==10 and sent.s.last_attack.loss==5,"one follow-up diverted")
	check(sent.s.last_attack.hit_values==[5] and sent.s.last_attack.actions[0].intent.contains("已截"),"report holds changed intent")
	var whale=_play(_deal(1,109,[2]),[2,"end"])
	check(whale.s.stars==1 and whale.view().intent=="鲸歌 9×3","one star adds six across three hits")
	check(whale.view().hits==3 and whale.intercept_info().amount==9 and whale.intercept_info().price==5,"three hits")
	_step(whale,"send0")
	check(whale.view().hit_values==[9,9] and whale.view().intent.contains("9×2") and "每星每段+2攻" in whale.view().mechanic,"two remain")
	_step(whale,"end")
	check(whale.s.last_attack.hits==2 and whale.s.last_attack.loss==18,"actual two remain")
	var weak=_play(_deal(1,22,[44],{"difficulty":0,"relics":[32]}),[44,"end"])
	check(weak.view().per_hit==3 and weak.view().hits==2 and weak.intercept_info().price==2,"weakness, floor price")
	var thorns=weak.s.resource
	_play(weak,["send0","end"])
	check(weak.s.last_attack.hits==1 and weak.s.last_attack.reflected==thorns and weak.s.last_attack.loss==3,"no phantom dock or thorns")
	var heavy=_play(_deal(0,9,[0]),[0,"end"])
	check(heavy.intercept_info().kind=="strike" and heavy.view().per_hit==17 and heavy.intercept_info().amount==7,"capped single")
	var accepted=_play(_fork(heavy),["keep"])
	check(accepted.view().per_hit==17 and accepted.s.hp==heavy.s.hp-4,"pay four, no double discount")
	_step(heavy,"send0")
	check(heavy.view().per_hit==10 and heavy.view().hit_values==[10],"declared strike is weaker")
	_step(heavy,"end")
	check(heavy.s.last_attack.per_hit==10 and heavy.s.last_attack.loss==10,"actual single")
	var half=_play(_deal(0,4,[3]),[3,"end"])
	check(half.view().per_hit==9 and half.intercept_info().amount==4 and half.intercept_info().price==2,"round damage down, price up")

func _parts():
	label="拆钟甲、钟槌与连招打断"
	var f=_play(_deal(0,11,[4,1]),["aim1",4,1,"end"])
	check(f.intercept_info().source==0 and f.s.target==1,"a part can receive, never send")
	var old=f.save_data()
	var hammer=_fork(f)
	_step(f,"send2")
	check(f.s.target==1 and f.s.sides[1].hp==old.sides[1].hp-6,"third target receives without stealing aim")
	check(f.s.foe_block==7 and f.view().targets[0].per_hit==23 and not f.view().targets[2].has("hit_values"),"armor still holds")
	_step(f,"end")
	check(f.s.last_attack.loss==23 and f.s.last_attack.actions.size()==1,"body alone attacks")
	check(hammer.s.sides[0].hp in range(1,7),"hammer left in range")
	_step(hammer,"send1")
	check(hammer.s.target==0 and hammer.view().hammer_broken and not hammer.s.last_break.is_empty(),"shatter part, automatic retarget")
	check(hammer.view().per_hit==0 and hammer.view().intent=="已打断","broken hammer suppresses remaining armor")
	_step(hammer,"end")
	check(hammer.s.last_attack.hits==0 and hammer.s.last_attack.loss==0 and hammer.s.broken_bell==1,"real counter credited")
	var guard=_play(_deal(0,11,[1,1,0,0,3,0,1],{"relics":[60]}),["end",0,1])
	check(guard.s.foe_block==6 and guard.s.block==7,"prepared final plate")
	_step(guard,"send0")
	check(guard.s.foe_block==0 and guard.s.block==13 and 60 in guard.s.extra_once,"real armor consumed and relic fires")
	check(guard.view().per_hit==0,"no attack without the bell guard")
	_step(guard,"end")
	check(guard.s.broken_bell==1,"guard counter credited")
	var over=_play(_deal(0,11,[1,1,0,0,3,3]),["end",3])
	check(over.s.foe_block==0 and over.intercept_info().is_empty(),"ordinary full break removes opportunity")
	var invalid=_play(_deal(0,11,[4,1]),["aim2",4,1,"end"])
	check(invalid.s.sides[1].hp==0 and invalid.intercept_info().can_send,"dead part is not a legal recipient")
	_reject(invalid,[2])
	var wind=_play(_deal(0,12,[1,0,0,1,1,0,1]),["end"])
	var diverted=_fork(wind)
	_play(wind,[0,1])
	check(wind.s.combos==0 and wind.intercept_info().is_empty(),"stopping the order removes an unused letter")
	_reject(wind,[0,-1])
	_play(diverted,[0,"send0",1])
	check(diverted.intercept_info().used and diverted.view().per_hit==0,"later cancellation cannot mint a second letter")
	_step(diverted,"end")
	check(diverted.s.last_attack.interrupted,"bird order was stopped")

func _squads():
	label="合击、援盾、同伴寄信与领队先倒"
	var duo=_play(_deal(0,18,[2],{"map_id":1,"chapter":2}),[2,"end"])
	var before=duo.view()
	check(before.has_squad and before.targets.size()==2 and before.targets[1].hits==2,"two enemies ready")
	_step(duo,"send1")
	var after=duo.view()
	check(after.targets[1].hp==before.targets[1].hp-before.per_hit and after.targets[1].intent==before.targets[1].intent,"leader's attack redirected onto escort")
	check(after.targets[0].hit_values==[before.per_hit],"leader follow-up removed")
	_step(duo,"end")
	check(duo.s.last_attack.actions.size()==2 and not duo.s.last_attack.actions[1].has("hit_values"),"escort stays at full strength")
	var back=_play(_deal(0,1,[1,1,0,0,3,-3],{"chapter":3,"map_id":0}),["end"])
	check(back.intercept_info().source==0 and back.intercept_info().kind=="armor","leader's armor first")
	_step(back,-3)
	check(back.intercept_info().source==1 and back.view().targets[1].per_hit==4,"breaking armor reveals escort")
	_step(back,"send0")
	check(back.view().targets[1].hit_values==[2] and back.view().targets[1].intent.contains("已截"),"escort now shows two")
	_step(back,"end")
	var report=back.s.last_attack.actions[1]
	check(report.hits==1 and report.per_hit==2 and report.loss==2,"escort report")
	var ward=_play(_deal(0,0,[1],{"map_id":0}),[1,"end"])
	check(ward.s.ward==4 and ward.s.foe_block==11,"an actual escort guard")
	_step(ward,"send1")
	check(ward.s.ward==0 and ward.s.foe_block==5,"consume lent armor before main armor")
	var lone=_play(_deal(0,9,[-4,-4],{"map_id":1}),[-4,-4,"end"])
	check(lone.s.foe_hp in range(1,8),"authored lethal transfer")
	_step(lone,"send0")
	check(lone.s.foe_hp==0 and lone.s.target==1 and lone.s.outcome=="" and lone.intercept_info().source==0,"sender down, squad still fighting")
	_step(lone,"end")
	check(lone.s.last_attack.actions.size()==1 and lone.s.last_attack.actions[0].index==1 and lone.s.last_attack.loss==2,"no spill to surviving escort")
	var trio=_play(_deal(0,30,[-3,-4,-22,-22,1,0,0,7],{"map_id":0}),[-3,-4,-22,-22,"end"])
	check(trio.s.foe_hp==0 and trio.view().targets[1].per_hit==2 and trio.intercept_info().source==2,"skip dead leader and small striker")
	_reject(trio,[0])
	_step(trio,"send1")
	check(trio.view().targets[2].hit_values==[3] and not trio.view().targets[1].has("hit_values"),"third sender pinned")
	_step(trio,"end")
	check(trio.s.last_attack.actions.size()==2 and trio.s.last_attack.actions[1].hit_values==[3],"third sender's receipt")

func _momentum():
	label="自拆实盖戳、追斩、留棘、封梦、看牌与击败"
	var swift=_play(_deal(0,0,[0,1,1]),[0,1,1,"end","keep"])
	check(swift.s.flashes==1 and swift.s.block==3 and swift.s.resource==0 and swift.s.feather==1,"edge threshold triggers a real pursuit")
	var tide=_play(_deal(0,0,[0,70],{"tide":2}),[0,70,"end","keep"])
	check(tide.s.cut==10 and tide.s.total_3colors==1 and tide.s.combo=="截击","letter completes three colors")
	check(tide.s.tide_bursts==1 and tide.s.tide==0 and tide.s.flashes==1,"natural full meter")
	check(tide.s.resource==3 and "sun_halo" in tide.s.boon_marks,"白虹贯日 receives the real intercept")
	check(tide.s.played==0 and tide.s.suits==[0,0,0] and tide.s.energy==3,"letter is not a played card")
	check(tide.intercept_info().used and tide.s.combos==1,"receipt remains available after a set")
	var pure=_play(_deal(0,0,[1,1]),[1,1,"end","keep"])
	check(pure.s.block==12 and pure.s.combo=="纯潮邮" and pure.s.tide==1,"pure tides")
	var red=_play(_deal(0,4,[0,3]),[0,3,"end"])
	var before=red.s.foe_hp
	_step(red,"keep")
	check(red.s.foe_hp==before-12 and red.s.combo=="纯刃邮","pure blade damage only from stamps")
	var star=_play(_deal(2,22,[2,2,1,1,0,0,4,5,6,7,8,9,10,11,12]),[2,2,"end"])
	var ink_before=star.s.resource
	_step(star,"keep")
	check(star.s.energy==5 and star.s.hand.size()==7 and star.s.resource==ink_before,"native pure-star refund, no free first-star proc")
	var thorn=_play(_deal(1,0,[43]),[43,"end"])
	var held=thorn.s.stay
	_step(thorn,"keep")
	check(thorn.s.stay==held and held>=2,"short keep cannot shorten longer freeze")
	var ink=_play(_deal(2,11,[6]),[6,"end"])
	var dream=ink.s.dream
	var age=ink.s.dream_age
	_step(ink,"keep")
	check(age==1 and ink.s.dream_age==age and ink.s.dream==dream+4,"growing dream keeps its clock")
	var cat=_play(_deal(3,0,[0,0,1,1,1,3,3,3,1,1,0,3]),[0,"end","keep"])
	check(cat.s.known_top=="3_00" and cat.ability_info().options[0].enabled and not cat.ability_info().options[1].enabled,"revealed top informs legal bet")
	_step(cat,"art")
	check(cat.s.win_bet and cat.s.known_top=="","reveal clears when card is drawn")
	var win=_play(_deal(0,0,[3,0,-22,1,1,0,7]),[3,0,-22,"end",7])
	check(win.s.foe_hp in range(1,4),"last delivery wins")
	_step(win,"send0")
	check(win.s.outcome=="win" and win.s.foe_hp==0 and not win.end_turn(),"no counter after victory")
	_reject(win,[-1,0])

func _changing_orders():
	label="动态换信、二阶段与引焰联携"
	var last=_play(_deal(0,0,[1,0,0,1,3,8,1]),["end",8,1])
	check(last.s.foe_block==1 and last.intercept_info().amount==1 and last.intercept_info().price==2,"one actual point of armor, minimum cost")
	var hp=last.s.foe_hp
	_step(last,"send0")
	check(last.s.foe_hp==hp-1 and last.s.foe_block==0 and last.view().per_hit==6,"remove last plate and recompute real strike")
	var whale=_play(_deal(0,15,[1,0,0,1,3,-2]),["end"])
	check(whale.intercept_info().kind=="armor","whale starts protected")
	_step(whale,-2)
	check(whale.intercept_info().kind=="flurry" and whale.intercept_info().can_send,"star attack uncovers a second order")
	_step(whale,"send0")
	check(whale.s.stars==2 and whale.intercept_info().amount==11,"two unreleased stars add four per original hit")
	check(whale.view().hit_values==[11,11] and whale.s.foe_block==0,"only remove a real segment")
	var second=_play(_deal(0,11,[-34,-34,-3,-3,-3,-22,1,1]),[-34,-34,-3,-3,-3,-22,"end"])
	check(second.s.turn==2 and second.s.phase==2 and second.s.pturn==1,"second phase starts on round two")
	check(second.intercept_info().kind=="armor" and second.s.foe_block==18,"phase count is not round count")
	_play(second,[1,"send0"])
	check(second.s.foe_block==12 and second.view().per_hit>0,"remaining armor keeps second phase attack live")
	var fire=_play(_deal(0,45,[-3,-4,18,1,1,1,2,22],{"map_id":5}),[-3,-4,18,"end"])
	var origin=fire.intercept_info()
	check(fire.s.foe_hp==0 and origin.get("source")==2 and origin.get("kind")=="flurry","last escort follows the living fire starter")
	_play(fire,["aim2",2,"send2"])
	check(fire.view().targets[2].hits==1 and fire.view().targets[2].per_hit==2,"star removes the linked bonus blow")
	_step(fire,22)
	check(fire.view().targets[1].per_hit==0 and fire.view().targets[2].hits==1,"breaking the same link cannot erase the opener")
	_step(fire,"end")
	check(fire.s.last_attack.actions[1].hits==1 and fire.s.last_attack.actions[1].loss==2,"no double cancellation")

func _persistence():
	label="跨轮、读档与无操作兼容"
	var start=_deal(0,11,[1,1,1,1,1])
	var one=start.save_data()
	var receipt={"source":0,"kind":"armor","amount":6,"stamp":1,"kept":false}
	check(not one.has("intercepted"),"old format unchanged on first round")
	one.intercepted=receipt
	check(not Fight.new().load_data(one),"forged first round")
	_play(start,[1,"end"])
	var legacy=start.save_data()
	check(not legacy.has("intercepted") and _fork(start).intercept_info().can_send,"legacy round can opt in")
	for item in [{"source":-1},{"source":1},{"source":"0"},{"stamp":4},{"stamp":true},{"stamp":0},
			{"kind":"flurry","stamp":2},{"kind":"invalid"},{"amount":7},{"amount":-6},{"kept":1},{"extra":4}]:
		var bad=legacy.duplicate(true)
		bad.intercepted=receipt.duplicate()
		bad.intercepted.merge(item,true)
		check(not start.load_data(bad) and start.s==legacy,"reject invalid receipt "+str(item))
	var old=_fork(start)
	_play(start,["send0","end"])
	check(not start.intercept_info().used and start.intercept_info().kind=="flurry","third round refreshed")
	_play(start,["keep","end"])
	check(start.intercept_info().can_keep and not start.intercept_info().used,"fourth round refreshed")
	_step(old,"end")
	check(old.s.last_attack.per_hit==23 and not old.s.has("intercepted"),"unused letter leaves exact original order")
