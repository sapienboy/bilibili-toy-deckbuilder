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
		"deck":deck,"relics":relics,"chapter":1,"difficulty":1,"wins":1}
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
	var school_seeds=[[23,98,23,1],[6,23,3,8],[23,1,3,17],[9,7,3,3]]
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
	check(a.flashes==1 and a.block==3 and a.speed==3,"drum before flash")
	check(_damage(a)-_damage(other)==3,"drum adds damage only after play")
	check(a.feather==2 and a.energy==1,"star combo with drum and changed color")
	t=_pair(0,1,[15,19,28],[[2,15,19],[2,15,28]])
	if t.is_empty():return
	check(t[0][1].feather==2,"scissors after a star")
	check(t[0].back().feather==0 and t[1].back().feather==1,"spend all or one")
	check(t[1].back().flashes==1 and t[1].back().block==3,"feather triggers flash")
	t=_pair(0,2,[32,10,12],[[32,10,12],[10,32,12]])
	if t.is_empty():return
	check(t[0][1].feather==2 and t[0].back().feather==1,"quill spent on vulnerability")
	check(t[0].back().open==2 and t[1].back().open==1,"vulnerability duration")
	check(_damage(t[0].back())-_damage(t[1].back())==4,"two boosted hits")
	t=_pair(0,3,[],[[0,1,0,"end"],[0,1,"2",0,"end"]])
	if t.is_empty():return
	check(t[0][2].combo=="刃邮" and t[1][3].combo=="截击","turn red into star")
	check(t[0][3].hp<t[1][4].hp and t[1][4].hp==68,"intercept protects")
	check(t[1][3].resource==1 and t[0][2].resource==3,"retint costs stored edge")

func _diver():
	var t=_pair(1,0,[7],[[7,3],[3,7]])
	if t.is_empty():return
	check(_damage(t[0].back())-_damage(t[1].back())==6,"shield before ram")
	check(t[0].back().block==12 and t[1].back().block==12,"ram keeps shield")
	t=_pair(1,1,[29,36,30],[[29,36,"end"],[29,36,30,"end"]],12)
	if t.is_empty():return
	var retained=t[0][1].resource
	check(retained==7 and t[0].back().resource==3,"carry and decay")
	check(_damage(t[0].back())==3*retained,"reflect each strike of the bird")
	check(t[1][2].resource==0 and t[1].back().cargo==9,"cash thorns into cargo")
	t=_pair(1,2,[18],[[2,"0",18],[18,2,"0"]])
	if t.is_empty():return
	check(t[0][1].cargo==7 and t[0][1].block==0,"crew deposits real shield")
	check(t[0].back().cargo==1 and t[1].back().cargo==7,"spend six to arm cannon")
	check(_damage(t[0].back())-_damage(t[1].back())==9,"extra three hits")
	t=_pair(1,3,[26],[[26,1,1,"end"],[26,1,"0",1,"end","1"]])
	if t.is_empty():return
	check(t[0].back().block-t[1][4].block==10,"hold shield or store")
	check(t[1][4].cargo==15 and t[1].back().cargo==0,"cargo persists until cannon")
	check(t[1].back().foe_block==0 and t[1].back().plan[3]=="bell","cannon breaks bell")

func _ink():
	var t=_pair(2,0,[6,36,19],[[6,36,19,"end"],[36,6,19,"end"]])
	if t.is_empty():return
	check(t[0].back().resource==15 and t[1].back().resource==9,"copy after first ink")
	check(_damage(t[0].back())==15 and _damage(t[1].back())==9,"ink strikes before enemy")
	t=_pair(2,1,[24,35],[[24,"end",35,2],[24,"end",3,2]])
	if t.is_empty():return
	check(t[0][1].resource==4 and t[0][2].dream==8 and t[0][2].ash==0,"all ink to dream")
	check(t[1][2].ash==2 and t[1][3].ash==0 and t[1][3].resource==7,"half ink, wash, first star")
	check(t[0].back().resource==3,"no ashes left after whale")
	t=_pair(2,2,[6],[[6,"0","end","1"],[6,"0","end","end","1"],[6,"0","end","end","end"],[6,"0","end","end","2"]])
	if t.is_empty():return
	check(t[0][2].dream==20 and _damage(t[0].back())==20,"dream one night")
	check(_damage(t[1].back())==24 and _damage(t[2].back())==14,"waking versus timeout")
	check(t[3].back().resource==8 and t[3].back().block==8,"return sleep")
	t=_pair(2,3,[6,19,31],[[6,"0","end",19,31],[6,"0","end",31,19]])
	if t.is_empty():return
	check(t[0].back().block==16 and t[1].back().block==13,"umbrella scales with ink and dream")
	check(t[0].back().dream==20 and t[0].back().dream_age==0,"rejuvenate dream")

func _cat():
	var t=_pair(3,0,[29,26],[[29,2,2,26],[26,29,2,2]])
	if t.is_empty():return
	check(t[0][2].chips==3 and t[0].back().chips==1,"two chips buy extra ring")
	check(t[0].back().chimes==2 and _damage(t[0].back())-_damage(t[1].back())==10,"ring after engine")
	t=_pair(3,1,[18,4,17],[[0,18,"0"]])
	if t.is_empty():return
	check(t[0][1].known_top!="" and b.card(t[0][1].known_top).cost==0,"guaranteed top")
	check(t[0][2].win_bet and t[0][2].chips==1 and t[0][2].hand.back()==t[0][1].known_top,"controlled bet")
	t=_pair(3,2,[11,49],[[11,49],[49,11]])
	if t.is_empty():return
	check(t[0][0].chips==2 and t[0][1].chips==0,"pocket then spend")
	check(_damage(t[0].back())==28 and _damage(t[1].back())==26,"payout versus extra card")
	check(t[0].back().block==8 and t[1].back().block==6,"early bag holds two more shield")
	t=_pair(3,3,[39,28],[[39,28],[28,39]])
	if t.is_empty():return
	check(t[0][0].hand.size()==8 and t[0][0].chimes==1,"ring draws an eighth card")
	check(_damage(t[0].back())==19 and _damage(t[1].back())==13,"fill hand before counting")
	check(t[0].back().chips==7,"two pocket gains")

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
	check(_damage(t[0].back())==70 and _damage(t[1].back())==45,"five hits multiply strength and opening")
	t=_pair(2,-1,[8,6,21],[[8,6,21],[21,6,8]])
	if t.is_empty():return
	check(t[0].back().dream==8 and t[0].back().ash==0,"lotus supplies ash before feeding")
	check(t[1].back().dream==4 and t[1].back().ash==2,"unfed seed")
	t=_pair(3,-1,[43],[[0,0,43],[43]])
	if t.is_empty():return
	check(t[0].back().known_top=="" and t[0].back().chimes==1,"full bell draws returned top")
	check(t[1].back().known_top!="" and t[1].back().chimes==0,"without bell next card stays known")
