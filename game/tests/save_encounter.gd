extends RefCounted
## 档位测试专用：第三章门前。固定的连抽牌组让存、读跨过部位破坏和换幕。
## 仅组装海图和背包，后续使用真实的开战、出牌与胜负流程。不得用来评估难度。
const Voyage=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/stage_fight.gd")
const HAND="abcdefghij"
const TRACE="abcccccegdbbggbcaaaa."
const FINISH="abccaaaa.acccaa"

static func start(full:bool=false)->Dictionary:
	var v=Voyage.new()
	v.start(3,4,29815)
	var d=v.d
	d.chapter=3
	for i in 6:d.keepers[i]=v.book.boss_pool(i)[0]
	d.keepers[5]=16
	d.map_id=5
	d.history=[0,2,5]
	d.letters=Voyage.Tide.STAMPS.slice(0,2)
	d.talent=0
	d.awakening=1
	d.relics=[6,10,17,2,13,23] # 保留首轮多出来的能量，在第二轮继续试读档。
	# 完整读写套件还要走到结案。第一管不再吃溢出伤害，多打一个回合，用报时鸟和第四击补足。
	if full:d.relics.append_array([12,20])
	d.deck=[]
	# 滚线球只在余牌很少时补牌。用猫眼星图补足后续手牌，保持首手、峰值能量和换幕轮次。
	for i in 3:d.deck.append_array(["3_40+","3_22+","3_42+","3_22+","3_60+"])
	d.deck.append_array(["3_60+","3_22+","3_42+","3_22+","3_40+"])
	d.rows=v._chart()
	d.path=[]
	d.floor=d.stations-1
	for i in d.floor:d.path.append(0)
	d.queue=[]
	v._map_page()
	if not v.act("voy_node",0) or not v.act("voy_challenge",0):return {}
	var f=Fight.new()
	f.start(d,16,false,d.page.battle_seed)
	return {"voyage":v,"fight":f}

static func move(f,key:String)->bool:
	if key in "0<>":return f.aim("0<>".find(key))
	if key==".":return f.end_turn()
	if key=="1":return f.ability(0)
	return f.play(HAND.find(key))
