extends SceneTree
## Headless scenarios for the active abilities and their interaction with the
## twenty-four-stop progression. Does not require window, art or audio files.
const Fight = preload("res://scripts/fight.gd")
const Book = preload("res://scripts/book.gd")
const Weave = preload("res://scripts/weave.gd")
var book=Book.new()
var total=0
var failures=0

func _init():
	_interfaces()
	_sword()
	_captain()
	_witch()
	_cat()
	_weave()
	_living_decks()
	_round_trips()
	_guard()
	if "--focused" not in OS.get_cmdline_user_args():_fuzz()
	print("art checks: ",total,", failures: ",failures)
	quit(1 if failures else 0)

func check(condition:bool,label:String):
	total+=1
	if not condition:
		failures+=1
		if failures<20: printerr("FAIL: ",label)

func start(h:int,t:int=-1,a:int=-1,enemy:int=0) -> RefCounted:
	var f=Fight.new()
	var hp=book.hero(h).hp
	f.start({"hero":h,"hp":hp,"max_hp":hp,"deck":book.starter(h),"relics":[],"chapter":1,
		"difficulty":1,"talent":t,"awakening":a,"delivery":{"objective":"试寄一张牌"}},enemy,false,190)
	return f

func same(f) -> RefCounted:
	var copy=Fight.new()
	check(copy.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"decoded game")
	check(copy.s==f.s and copy.ability_info()==f.ability_info(),"art state survives round trip")
	return copy

func _interfaces():
	var names=[]
	for h in 4:
		var f=start(h)
		var old=f.save_data()
		var info=f.ability_info()
		check(info.title==book.art(h).name and not info.detail.is_empty(),"art info")
		check(info.summary.length()<=18 and info.options.size()==3,"short summary")
		for i in 3:
			var item=info.options[i]
			check(item.label.length()<=5 and item.desc.length()<=50 and item.enabled is bool,"option fields")
			if not item.enabled:check(not f.ability(i),"disabled option")
		check(not f.ability(-1) and not f.ability(3) and f.s==old,"invalid art index is inert")
		check("试寄一张牌" in " ".join(f.view().buffs),"delivery reminder")
		for tier in [1,2]:
			for index in 2:
				var t=book.talent(h,tier,index)
				check(t.name!="" and t.text!="" and t.name not in names,"distinct talent")
				names.append(t.name)
		f.s.outcome="win"
		for i in 3:check(not f.ability(i),"nothing after terminal state")
	check(names.size()==16,"16 progression branches")

func _sword():
	var f=start(0,0)
	f.s.resource=2
	f.s.hand=["0_04","0_01"]
	check(f.ability(0) and f.s.stance==0 and f.s.resource==0,"hold sword")
	check(f.s.stamps.is_empty() and f.s.played==0 and f.s.energy==3,"stance is not a play")
	var old=f.save_data()
	f.preview(0)
	check(f.save_data()==old,"no preview leakage")
	var copy=same(f)
	check(copy.play(0) and f.play(0) and f.s==copy.s,"restored sword technique")
	check(f.s.resource==2 and f.s.feather==2 and f.s.stanced,"refund + feather")
	check(f.s.stance==-1 and not f.ability(1),"single use and release")
	f=start(0,1)
	f.s.resource=1
	f.s.hand=["0_00"]
	f.s.block=12
	f.ability(1)
	f.play(0)
	check(f.s.stamps==[1] and f.s.suits==[0,1,0] and f.s.seen==[1],"retinted stamp and enemy memory")
	check(f.s.hold==1 and f.s.block==16,"tide ward")
	f.end_turn()
	check(f.s.block>0 and f.s.hold==0 and not f.s.art_used and not f.s.stanced,"shield carried once")
	f=start(0,0,0)
	f.s.resource=1
	var card_count=f.s.hand.size()
	f.ability(2)
	f.play(0)
	check(f.s.suits[2]==1 and f.s.hand.size()==card_count,"star redraw")
	var hp=f.s.foe_hp
	for i in 3:f._stamp(2)
	check(f.s.foe_hp==hp-10 and f.s.flashes==1,"pure star trio adds slash")
	f=start(0,1,1)
	for i in 6:f._stamp(i%3)
	check(f.s.energy==4 and f.s.hand.size()==6 and f.s.cut==20,"one free bridge per round")
	f=start(0)
	f.s.resource=2
	f.ability(0)
	f.end_turn()
	check(f.s.stance==-1 and f.s.resource==0,"unused sword expires")
	f.s.resource=3
	f.s.hand=["0_00"]
	f.s.energy=0
	check(not f.ability(0),"no free stance when no card is playable")

func _captain():
	var f=start(1,0)
	check(f.s.cargo==6 and f.ability(1) and f.s.cargo==0,"sail with cargo")
	f=start(1,1,0,15)
	f._shield(17)
	check(f.ability(0) and f.s.cargo==10 and f.s.block==7,"store actual armor")
	check(f.s.resource==4 and f.s.stay==1,"store grants thorns and hold")
	check(not f.ability(1),"cannot store and fire together")
	f=same(f)
	f.end_turn()
	check(f.s.resource==4 and f.s.cargo==10 and f.s.block==0,"cargo retained without armor")
	var hp=f.s.foe_hp+f.s.foe_block
	check(f.ability(1) and f.s.cargo==5 and f.s.foe_hp+f.s.foe_block==hp-14,"half ammo loaded")
	f=start(1,0,1,15)
	f.s.hp-=10
	f.s.block=40
	var before=f.s.hp
	check(f.ability(2) and f.s.cargo==0 and f.s.block==44 and f.s.hp==before+4,"lifeboat costs six")
	f.end_turn()
	check(f.s.block>0,"lifeboat carry")
	f.s.cargo=24
	f.ability(2)
	f.end_turn()
	check(f.s.repairs==2 and not f.ability(2),"cannot heal without limit")
	f=start(1)
	f.s.cargo=23
	f.s.block=10
	f.ability(0)
	check(f.s.block==9 and f.s.cargo==24,"overfill does not consume excess")
	f=start(1)
	f.s.hp=50
	f.s.cargo=7
	check(not f.ability(2),"insufficient standard cargo")
	f.s.cargo=8
	check(f.ability(2) and f.s.cargo==0 and f.s.hp==54 and f.s.block==4,"ordinary repair")

func _witch():
	var f=start(2,0,0,15)
	f.s.resource=7
	check(f.ability(0) and f.s.dream==12 and f.s.resource==1 and f.s.block==6,"seed and protective veil")
	f=same(f)
	f.end_turn()
	check(f.s.dream_age==1 and f.s.dream==16,"seed grows")
	f.s.resource=4
	f.ability(0)
	check(f.s.dream_age==1 and f.s.dream==24,"top-up does not reset clock")
	f.end_turn()
	var hp=f.s.foe_hp
	f.s.foe_block=81
	check(f.ability(1) and f.s.foe_hp==hp-28 and f.s.foe_block==81 and f.s.resource==9,"manual detonation and refund")
	check(f.s.dream==0 and f.s.dream_age==0,"wake clears timer")
	f=start(2,1,1,15)
	f.s.resource=6
	f.ability(0)
	for i in 2:
		f.s.block=99
		f.end_turn()
	check(f.s.dream==26 and f.s.dream_age==2,"seven growth")
	hp=f.s.foe_hp
	f.s.block=99
	f.end_turn()
	check(f.s.foe_hp==hp-33 and f.s.dream==0 and f.s.hand.size()==6,"full auto burst")
	f=start(2)
	f.s.dream=24
	f.s.dream_age=2
	hp=f.s.foe_hp
	f.end_turn()
	check(f.s.foe_hp==hp-14 and f.s.dream==0,"unattended seed deals half")
	f=start(2)
	f.s.resource=1
	check(not f.ability(0),"not enough ink")
	f.s.resource=8
	f.s.dream=34
	check(not f.ability(0) and f.s.resource==8,"no overfill")
	check(f.ability(2) and f.s.dream==0 and f.s.resource==19 and f.s.block==11,"convert dream into ink and shield")

func _cat():
	var f=start(3)
	f.s.resource=1
	f.s.draw=["3_01","3_00","3_01","3_00"]
	var before=f.save_data()
	var info=f.ability_info()
	check("50%" in info.options[0].desc and "50%" in info.options[1].desc,"published odds")
	check(f.s==before,"no card peek when checking odds")
	f._effect("fare",1,2)
	check(f.s.known_top=="3_01" and "1费" in f.ability_info().detail,"known paid card")
	f=same(f)
	check(f.ability(1) and f.s.win_bet and f.s.wager==1 and f.s.chips==1 and f.s.luck==1,"successful paid bet")
	check(f.s.known_top=="" and f.s.hand.back()=="3_01" and f.s.resource==0,"draw clears top and pays")
	check(not f.ability(2),"once per round")
	f.end_turn()
	f.s.draw=["3_01","3_01"]
	f.s.resource=1
	check(not f.ability_info().options[1].enabled and not f.ability(1),"repeat has surcharge")
	var hp=f.s.foe_hp+f.s.foe_block
	check(f.ability(2) and f.s.luck==0 and f.s.foe_hp+f.s.foe_block==hp-4,"settle streak")
	f=start(3,1,1)
	f.s.draw=["3_01","3_00"]
	f.s.hedge=2
	check(f.ability(1) and not f.s.win_bet,"free first bet can miss")
	check(f.s.spent.back()=="3_00" and f.s.energy==5 and f.s.hedge==0 and f.s.block==3,"insurance triggers once and consolation shield")
	f=start(3,0,0)
	f.s.resource=1
	f.s.draw=["3_01","3_00"]
	f.ability(1)
	check(f.s.hand.back()=="3_00" and f.s.luck==0 and f.s.chips==0,"recovered losing card")
	f=start(3,0,0)
	f.s.resource=1
	f.s.draw=["3_01","3_00"]
	f._effect("plan",1,1)
	check(f.s.known_top=="3_00" and not f.ability_info().options[1].enabled,"controlled zero")
	check(f.ability(0) and f.s.resource==1 and f.s.hand.size()==7 and f.s.known_top=="","zero refund and extra draw")
	f=start(3,1,1)
	f.s.luck=1
	f.s.last_wager=1
	f.s.draw=["3_01","3_00"]
	f.ability(0)
	check(f.s.luck==2 and f.s.chimes==1 and f.s.energy==4,"two-win ring")
	f=start(3)
	f.s.resource=2
	f.s.draw=[]
	f.s.discard=[]
	check(not f.ability(1) and not f.ability(0),"no available card")
	f.s.discard=["3_03","3_01","3_00"]
	check("33%" in f.ability_info().options[0].desc,"reshuffled odds")
	f.s.hand+=["3_02","3_00","3_01","3_00","3_03"]
	check(not f.ability(1),"hand full")
	f.s.hand.pop_back()
	check(f.ability(1) and f.s.draw.size()==2 and f.s.discard.is_empty(),"reshuffle for bet")
	f=start(3)
	f._effect("roll",1,0)
	check(f.s.known_top==f.s.draw.back(),"returned card is known")
	f._draw(1)
	check(f.s.known_top=="","ordinary draw consumes known card")

func _weave():
	var f=start(0)
	f._effect("feather",8,0)
	check(f.s.feather==6 and "羽6" in f.view().status,"feather limit and status")
	f._effect("stitch",1,2)
	check(f.s.feather==4 and f.s.energy==4,"spend feathers")
	f._effect("bird",1,2)
	for i in 3:f._stamp(i)
	check(f.s.feather==5,"postmark engine")
	f=start(1)
	f._effect("ballast",16,1)
	f._effect("return",5,1)
	f.end_turn()
	check(f.s.block==5 and f.s.cargo==11,"automatic return from cargo")
	f.start({"hero":2,"max_hp":64,"hp":64,"relics":[],"deck":book.starter(2),"chapter":1,"difficulty":1},15,false,102)
	f.s.resource=5
	f._effect("lit",1,0)
	check(f.s.resource==2 and f.s.ash==3 and "烬3" in f.view().status,"half burn to ash")
	f._effect("burn",1,0)
	check(f.s.resource==0 and f.s.ash==5,"full burn to ash")
	f._effect("feed",3,2)
	check(f.s.dream==6 and f.s.ash==2,"ash feeds dream")
	f._effect("fog",2,2)
	f.end_turn()
	check(f.s.resource==2 and f.s.ash==1 and f.s.dream==10,"ash conversion before dream")
	f=start(3)
	f._effect("credit",3,0)
	for i in 3:f._stamp(i)
	check(f.s.chips==3 and "筹3" in f.view().status,"chip engine")

func _round_trips():
	for hero in 4:
		for t in [-1,0,1]:
			for a in [-1,0,1]:
				var f=start(hero,t,a,15)
				var saved=f.save_data()
				same(f)
				f.s.block=12
				f.s.resource=[2,0,6,2][hero]
				for idx in 3:
					if f.ability_info().options[idx].enabled:
						var next=same(f)
						check(next.ability(idx),"legal action")
						same(next)
						check(not next.ability(idx),"reentry blocked after save")
				for k in ["talent","awakening","art_count","art_used","dream","dream_age","cargo","repairs","known_top","wager","luck","bets","stance","stanced","feather","ash","chips"]:
					saved.erase(k)
				var legacy=Fight.new()
				check(legacy.load_data(saved) and legacy.s.talent==-1 and legacy.s.awakening==-1,"pre-ability save")
				for k in ["talent","awakening","dream","cargo","stance","wager","repairs"]:
					var bad=f.save_data()
					bad[k]=999
					check(not legacy.load_data(bad),"invalid "+k)

func _living_decks():
	# Real card IDs, not mocked effects: resource builders, active decisions,
	# and payoffs in the same or following round.
	var f=start(0,-1,-1,15)
	f.s.hand=["0_00","0_04","0_28"]
	f.play(0)
	check(f.ability(2) and f.play(0),"sword into star")
	check(f.s.stamps==[0,2] and f.s.feather==2,"retint grants feathers")
	check(f.play(0) and f.s.flashes==1 and f.s.feather==1 and f.s.combo=="刃邮","feather slash and combo")
	f=start(0)
	f.s.resource=2
	f.s.stamps=[0,1]
	var hints=f.ability_info().options
	check("截击" in hints[2].desc and "刃邮" in hints[0].desc and "潮邮" in hints[1].desc,"stance predicts actual stamps")
	f=start(1,-1,-1,15)
	f.s.hand=["1_02","1_18"]
	check(f.play(0) and f.s.cargo==2 and f.s.resource==2 and f.s.block==5,"watch fills armor, cargo and thorns")
	check(f.ability(0) and f.s.cargo==7 and f.s.block==0,"armor transfers to cargo")
	var hp=f.s.foe_hp
	check(f.play(0) and f.s.cargo==1 and hp-f.s.foe_hp==21,"three-hit cargo payoff")
	f=start(2,-1,-1,15)
	f.s.hand=["2_00","2_00","2_02"]
	f.play(0)
	check(f.ability(0) and f.play(0) and f.s.dream==4 and f.s.ash==1,"active dream leaves ash")
	check(f.play(0) and f.s.ash==0 and f.s.resource==6,"ash, ink, star passive")
	f.end_turn()
	check(f.s.resource==4 and f.s.dream==8,"ink decays while dream grows")
	f.s.hand=["2_35"]
	check(f.play(0) and f.s.resource==0 and f.s.ash==0 and f.s.dream==16,"burnt ink feeds the pending dream")
	hp=f.s.foe_hp
	check(f.ability(1) and f.s.dream==0 and f.s.foe_hp==hp-16,"detonate fed dream")
	f=start(3,-1,-1,15)
	f.s.hand=["3_00","3_18","3_49"]
	f.s.draw=["3_00","3_01","3_02"]
	check(f.play(0) and f.play(0) and f.s.known_top=="3_00" and f.s.resource==1,"fish bone, draw and plan")
	check(f.ability(0) and f.s.win_bet and f.s.chips==1 and f.s.known_top=="","wager pays chips")
	hp=f.s.foe_hp
	check(f.play(0) and f.s.chips==0 and hp-f.s.foe_hp==27,"spend chip and complete stamp pattern")

func _guard():
	for difficulty in 3:
		for chapter in range(1,4):
			var f=Fight.new()
			f.start({"hero":3,"max_hp":61,"hp":61,"relics":[],"deck":book.starter(3),"chapter":chapter,"difficulty":difficulty},15,false,913)
			f.s.hand=["3_00","3_00","3_00","3_00","3_00"]
			for i in 3:f.play(0)
			check(f.s.foe_block==0,"fourth card not yet played")
			f.play(0)
			var value=f.Foes.surge_guard(f.s)
			check(f.s.foe_block==value and (value>0)==(chapter>1 and difficulty>0),"surge guard conditions")
			f.play(0)
			check(f.s.foe_block==maxi(0,value-4),"shield granted exactly once")

func _fuzz():
	var rng=RandomNumberGenerator.new()
	rng.seed=7732026
	var actions=[0,0,0,0]
	var pilots=[0,0,0,0]
	for run in 240:
		var hero=run%4
		var f=Fight.new()
		var deck=book.starter(hero)
		var relics=[]
		for i in 9:
			deck.append("%d_%02d"%[hero,rng.randi_range(0,51)]+("+" if i%2==0 else ""))
		for i in 24:
			if rng.randi_range(0,4)==0:relics.append(i)
		f.start({"hero":hero,"max_hp":64,"hp":64,"relics":relics,"deck":deck,"chapter":3,"difficulty":1,"talent":rng.randi()%2,"awakening":rng.randi()%2},11+run%6,false,rng.randi())
		for n in 250:
			if f.s.outcome!="":break
			if n%7==0:f=same(f)
			var before=f.save_data()
			var opts=f.ability_info().options
			check(before==f.s,"menu does not change RNG")
			var legal=[]
			for i in opts.size():
				if opts[i].enabled:legal.append(i)
			if not legal.is_empty() and rng.randi_range(0,2)>0:
				check(f.ability(legal[rng.randi()%legal.size()]),"random legal ability")
				actions[hero]+=1
			elif f.view().can_mail and rng.randi_range(0,8)==0:
				f.mail(0)
			else:
				var hand=[]
				for i in f.s.hand.size():
					if f._can_play(i):hand.append(i)
				if hand.is_empty():f.end_turn()
				else:f.play(hand[rng.randi()%hand.size()])
			check(f.s.hand.size()<=Book.HAND_LIMIT and f.s.energy>=0 and f.s.resource>=0,"no overflow or negative stocks")
			check(f.s.hand.size()+f.s.draw.size()+f.s.spent.size()+f.s.discard.size()+f.s.gone.size()==deck.size(),"card count preserved after mail, guess, use")
			check(f.s.known_top=="" or (not f.s.draw.is_empty() and f.s.draw.back()==f.s.known_top),"no stale peek")
		check(f.s.outcome!="","no infinite engines")
		pilots[hero]+=1
	print("stress battles ",pilots," / legal actions ",actions)
