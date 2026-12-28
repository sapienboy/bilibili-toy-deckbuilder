extends SceneTree
## Fixed-seed fixtures use real starter decks with named draft additions. The
## engine does all shuffling, drawing, charging, spending, counters and damage.
## Neither enemy HP nor hero meters are assigned by this test.
const Fight=preload("res://scripts/fight.gd")
const Book=preload("res://scripts/book.gd")
const Schools=preload("res://tests/schools.gd")
var b=Book.new()
var checks=0
var failures=0
var covered={}
var seeds=[]

func _init():
	_catalogue()
	_sword()
	_diver()
	_ink()
	_cat()
	_limits()
	print("build paths: ",covered.size(),"/16 · paired scenarios ",seeds.size()," · checks ",checks," · failures ",failures)
	quit(int(failures>0 or covered.size()!=16))

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func _catalogue():
	for h in 4:
		var ids=b.ids(h)
		for k in 4:
			var links=Schools.LINKS[h][k]
			check(links.size()>0,"empty school")
			var used=[]
			for index in links:
				check(index in range(52) and index not in used,"valid unique index")
				used.append(index)
		for id in ids:
			var c=b.card(id)
			check(not Schools.tags(h,c.art).is_empty(),"missing school "+c.name)
			check(b.card(id+"+").art==c.art,"upgrade linked "+c.name)

func _start(h:int,extra:Array,enemy:int,roll:int,relics:Array):
	var deck=b.starter(h)
	for i in extra:deck.append("%d_%02d"%[h,i])
	var cfg={"hero":h,"hp":b.hero(h).hp,"max_hp":b.hero(h).hp,
		"deck":deck,"relics":relics,"chapter":1,"difficulty":1,"wins":1,"rules":7}
	var f=Fight.new()
	f.start(cfg,enemy,false,roll)
	return f

func _act(f,move)->bool:
	if move is int:
		var index=f.view().hand.find("%d_%02d"%[f.s.hero,move])
		return index>=0 and f.play(index)
	if move=="end":return f.end_turn()
	return f.ability(int(move))

# Both branches replay the same preselected seed. Only the move
# sequence changes. Strings "0", "1", "2" are active options, numbers are cards.
func _pair(h:int,k:int,extra:Array,branches:Array,enemy:int=11,relics:Array=[],fixed:int=0) -> Array:
	var name=Schools.PATHS[h][k][0] if k>=0 else str(extra)
	var school_seeds=[[23,98,23,1],[6,23,3,8],[23,1,3,17],[128,7,3,3]]
	if fixed<=0:
		fixed=school_seeds[h][k] if k>=0 else {8:23,43:10}.get(extra[0],3)
	for roll in [fixed]:
		var f=_start(h,extra,enemy,roll,relics)
		var init=f.save_data()
		var traces=[]
		var good=true
		for seq in branches:
			if not f.load_data(init):
				check(false,"fixture load "+name)
				return []
			var trace=[]
			for move in seq:
				if not _act(f,move):
					good=false
					break
				check(f.s.hand.size()<=Book.HAND_LIMIT and f.s.energy>=0,"hand and energy bounds "+name)
				var deck=f.s.hand+f.s.draw+f.s.discard+f.s.spent+f.s.gone+f.s.get("singed",[])
				deck.erase("wet")
				deck.sort()
				var issued=init.hand+init.draw
				issued.sort()
				check(deck==issued,"physical deck "+name)
				trace.append(f.save_data())
			if not good:break
			traces.append(trace)
		if not good:continue
		seeds.append(roll)
		if k>=0:covered[[h,k]]=true
		var brief=[]
		for trace in traces:
			var s=trace.back()
			brief.append("伤%d 盾%d HP%d 能%d 连%d"%[s.foe_max-s.foe_hp,s.block,s.hp,s.energy,s.triggers])
		print(name," seed ",roll," | "," / ".join(brief))
		return traces
	check(false,"no legal shuffled opening "+name)
	return []

func _damage(s:Dictionary)->int:return s.foe_max-s.foe_hp

func _sword():
	var t=_pair(0,0,[27,8,5],[[27,8,5],[8,5,27]])
	if t.is_empty():return
	var a=t[0].back()
	var other=t[1].back()
	check(a.flashes==1 and a.block==2 and a.speed==3,"drum before flash")
	check(_damage(a)-_damage(other)==3,"drum adds damage only after play")
	check(t[0][0].feather==1 and t[0][1].feather==0 and t[0][1].open==1,"spend the drum's first feather to expose the target")
	check(a.feather==1 and a.energy==0 and a.postmark==[2,1] and other.open==0,"star set waits for a later paid card")
	t=_pair(0,1,[15,19,28],[[2,15,19],[2,15,28]])
	if t.is_empty():return
	check(t[0][1].block==5 and t[0][1].feather==0,"scissors after a star defend without feathers")
	check(t[1].back().flashes==0 and t[1].back().returning==["0_28"],"swallows can return even without a feather")
	t=_pair(0,1,[7,19,28],[[2,7,19],[2,7,28]])
	if t.is_empty():return
	check(t[0][1].feather==2 and t[0].back().feather==0 and t[1].back().feather==1,"spend all or one")
	check(t[1].back().flashes==1 and t[1].back().block==8 and t[0].back().extra==1,"flash now or draw next turn")
	t=_pair(0,2,[32,10,12],[[32,10,12],[10,32,12]])
	if t.is_empty():return
	check(t[0][1].feather==1 and t[0][1].open==2 and t[1][1].feather==0,"second blade gains two feathers and immediately spends one")
	check(t[0].back().feather==1 and t[0].back().returning==["0_12"],"third blade reserved without paying a second feather")
	check(t[0].back().open==2 and t[1].back().open==1,"vulnerability duration")
	check(_damage(t[0].back())-_damage(t[1].back())==4,"two boosted hits")
	t=_pair(0,3,[],[[0,1,0,"end"],[0,1,"2",0,"end"]])
	if t.is_empty():return
	check(t[0][2].combo=="刃邮" and t[1][3].combo=="截击","turn red into star")
	check(t[0][3].hp==t[1][4].hp and t[1][4].postmark==[3,1] and t[0][3].postmark==[0,1],"same hit, different next-turn marks")
	check(t[1][3].resource==1 and t[0][2].resource==3,"retint costs stored edge")

func _diver():
	# 玉背龟的10盾可全数压入舱，两路均达到撞角的4舱门槛。
	var t=_pair(1,0,[7],[["0",7,3],["0",3,7]],11,[6])
	if t.is_empty():return
	check(_damage(t[0].back())-_damage(t[1].back())==6,"shield before ram")
	check(t[0].back().block==12 and t[1].back().block==12 and t[0].back().cargo==10 and t[1].back().cargo==10,"ram keeps shield and hold")
	t=_pair(1,1,[29,36,30],[[29,36,"end"],[29,36,30,"end"]],12)
	if t.is_empty():return
	var retained=t[0][1].resource
	check(retained==7 and t[0].back().resource==3,"carry and decay")
	check(t[0].back().last_attack.reflected==3*retained and _damage(t[0].back())==3*retained,"reflect each strike, unused ram deals no damage")
	check(t[1][2].resource==0 and t[1].back().cargo==9,"cash thorns into cargo")
	t=_pair(1,2,[18],[[2,"0",18],[18,2,"0"]],11,[6])
	if t.is_empty():return
	check(t[0][1].cargo==12 and t[0][1].block==3,"crew deposits real shield")
	check(t[0].back().cargo==6 and t[1].back().cargo==12,"spend six to arm cannon")
	check(_damage(t[0].back())-_damage(t[1].back())==9,"extra three hits")
	t=_pair(1,3,[26],[[26,1,1,"end"],[26,1,"0",1,"end","1"]])
	if t.is_empty():return
	check(t[0][2].block-t[1][3].block==10 and t[0].back().block>t[1][4].block,"hold shield or store")
	check(t[1][4].cargo==10 and t[1].back().cargo==0,"only deposited armor persists as cargo")
	check(t[1].back().foe_block==0 and t[1].back().plan[3]=="bell","cannon breaks bell")

func _ink():
	var t=_pair(2,0,[6,36,19],[[6,36,19,"end"],[36,6,19,"end"]])
	if t.is_empty():return
	check(t[0].back().resource==13 and t[1].back().resource==8,"copy after first ink")
	check(_damage(t[0].back())==13 and _damage(t[1].back())==8,"ink strikes before enemy")
	t=_pair(2,1,[24,35],[[24,"end",35,2],[24,"end",3,2]])
	if t.is_empty():return
	check(t[0][1].resource==4 and t[0][2].dream==8 and t[0][2].ash==0,"all ink to dream")
	check(t[1][2].ash==2 and t[1][3].ash==0 and t[1][3].resource==6,"half ink, wash, first star")
	check(t[0].back().resource==2,"no ashes left after whale")
	t=_pair(2,2,[6],[[6,"0","end","1"],[6,"0","end","end","1"],[6,"0","end","end","end"],[6,"0","end","end","2"]],0)
	if t.is_empty():return
	check(t[0][2].dream==18 and _damage(t[0].back())==18,"dream one night")
	check(_damage(t[1].back())==22 and _damage(t[2].back())==13,"waking versus timeout "+str([_damage(t[1].back()),_damage(t[2].back())]))
	check(t[3].back().resource==7 and t[3].back().block-t[3][3].block==7,"return sleep on top of retained veil")
	t=_pair(2,3,[6,19,31],[[6,"0","end",19,31],[6,"0","end",31,19],[6,"end","0",19,31]])
	if t.is_empty():return
	check(t[0].back().block-t[0][2].block==15 and t[1].back().block-t[1][2].block==13,"umbrella scales with ink and dream")
	check(t[0].back().dream==18 and t[0].back().dream_age==1,"yesterday's spell cannot reset age")
	check(t[2][2].dream_age==1 and t[2].back().dream_age==0 and t[2].back().dream==14,"use a spell this round to rejuvenate the dream")

func _cat():
	var t=_pair(3,0,[29,17,26],[[29,17,2,26],[26,29,17,2]])
	if t.is_empty():return
	check(t[0][2].chips==2 and t[0].back().chips==0,"two chips buy extra ring")
	check(t[0].back().chimes==2 and _damage(t[0].back())-_damage(t[1].back())==10,"ring after engine")
	t=_pair(3,1,[18,4,17],[[18,0,"0"],[0,18]])
	if t.is_empty():return
	check(t[0][1].known_top!="" and b.card(t[0][1].known_top).cost==0,"guaranteed top")
	check(t[0][2].win_bet and t[0][2].chips==2 and t[0][2].hand.back()==t[0][1].known_top,"controlled bet after a tide and a dart")
	check(t[1][1].known_top=="" and t[1][1].chips==0 and t[1][1].hand==t[0][2].hand,"dart first keeps the bell and draws the same card")
	t=_pair(3,2,[11,49],[[11,49],[49,11]])
	if t.is_empty():return
	check(t[0][0].chips==2 and t[0][1].chips==0,"pocket then spend")
	check(_damage(t[0].back())==28 and _damage(t[1].back())==26,"payout versus extra card")
	check(t[0].back().block==8 and t[1].back().block==6,"early bag holds two more shield")
	t=_pair(3,3,[39,28],[[39,28],[28,39]])
	if t.is_empty():return
	check(t[0][0].hand.size()==8 and t[0][0].chimes==1,"ring draws an eighth card")
	check(_damage(t[0].back())==19 and _damage(t[1].back())==13,"fill hand before counting")
	check(t[0].back().chips==4 and t[0].back().returning==["3_28"],"one pocket gain and one reservation")

func _limits():
	# Guard against a buff appearing after its intended payoff.
	var t=_pair(0,-1,[23,8],[[8,"0",23],[8,23]])
	if t.is_empty():return
	check(_damage(t[0].back())==24 and _damage(t[1].back())==12,"rain gets strength before its hits")
	t=_pair(1,-1,[36,32],[[36,32],[32,36]])
	if t.is_empty():return
	check(t[0][0].block==4 and t[0][0].resource==4,"mirror stacks before scaling shield")
	check(_damage(t[0].back())==8 and _damage(t[1][0])==0,"empty shield is an empty ram")
	t=_pair(2,-1,[24,44],[[24,44],[44,24]])
	if t.is_empty():return
	check(_damage(t[0].back())==27 and _damage(t[1][0])==0,"zero-cost finisher needs ink or ash")
	check(t[0].back().ash==6 and t[0].back().resource==0,"burn then use ash without spending it")
	t=_pair(3,-1,[50],[[50]])
	if t.is_empty():return
	check(t[0].back().block==8 and t[0].back().energy==4,"legendary bell protects immediately")
	t=_pair(0,-1,[42,40],[[42,40],[40,42]],11,[16])
	if t.is_empty():return
	check(_damage(t[0].back())==67 and _damage(t[1].back())==42,"five hits multiply strength and opening")
	t=_pair(2,-1,[8,6,21],[[8,21,6],[8,6,21],[21,6,8]])
	if t.is_empty():return
	check(t[0].back().dream==4 and t[0].back().ash==0 and t[0][1].dream==4,"lotus supplies ash before a mirror starts the dream")
	check(t[1].back().dream==4 and t[1].back().ash==2 and t[2].back().ash==2,"existing dream blocks the mirror's ash spend")
	t=_pair(3,-1,[43],[[0,0,43],[43]])
	if t.is_empty():return
	check(t[0].back().known_top=="" and t[0].back().chimes==1,"full bell draws returned top")
	check(t[1].back().known_top!="" and t[1].back().chimes==0,"without bell next card stays known")
