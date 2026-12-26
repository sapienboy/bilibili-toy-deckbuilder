extends SceneTree
## 只读关卡回放的固定选项与出牌。每个对照在同一份 JSON 存档上另起分支。
const Review=preload("res://tests/level_review.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/fight.gd")
const Book=preload("res://scripts/book.gd")
const Tide=preload("res://scripts/tide_archive.gd")
const Registry=preload("res://scripts/registry.gd")
var book=Book.new()
var errors=0
var checks=0
var label=""
var trace=false
var visited={}
var active=0
var skipped=0
var completed=0
var opened={}
var rounds={}
var deals=0
var reactions=0
var waves=0
var endings={}
var sample=""
var category={"armor":{}, "strike":{}, "flurry":{}}
var closing=0
var tally=0
var swept=0
var arrivals={}


# 操作顺序沿用 level_review。CW、CL、CL4、CL5、FS、GT 从原战斗开始另走明确的一段。
# @ 只在 CL4 中使用，表示在第二轮先自拆一次。x、y 为该站的后续决策时点。
# rows 依次为忽略、转投、自拆。空行要求操作被拒绝，原状态不变。
# 每行是剩余操作、下轮初生命和各敌剩血及潮汐、终战轮数和出牌数及生命和潮汐、反制次数。
# 若在本轮取胜，在下轮初栏记录最后一次操作后的数值。
const CASES={
	"A1.6":{
		"title":"空戳不能转投，满锋自拆能追斩","seed":2114742680,"prefix":"<Addb.","turn":2,"hp":75,"stamps":[],"tide":2,
		"source":0,"target":0,"kind":"strike","amount":6,"price":3,
		"rows":[
			["a",[75,[0,0],2,2,4,75,2,0]],
			[],
			["a",[72,[0,0],2,2,4,72,2,0]]
		]
	},
	"A1.8":{
		"title":"穿过钟甲还是保留两个潮戳","seed":834649317,"prefix":"Baa3b.b2a.ab2b.","turn":4,"hp":78,"stamps":[1,1],"tide":1,
		"source":0,"target":0,"kind":"armor","amount":6,"price":3,
		"rows":[
			["ec.a",[78,[4,11,9],2,5,11,78,2,2]],
			["ec",[78,[0,11,9],1,4,10,78,1,2]],
			["ec.a",[75,[4,11,9],2,5,11,75,2,2]]
		]
	},
	"A2.8":{
		"title":"有甲时的末戳异色","seed":1489940305,"prefix":"aAe3cd.","turn":2,"hp":79,"stamps":[0],"tide":2,
		"source":0,"target":0,"kind":"armor","amount":6,"price":3,
		"rows":[
			["ba.2b",[77,[22],0,3,7,77,0,2]],
			[],
			["ba.2bb",[75,[28],0,3,8,75,0,2]]
		]
	},
	"A2.8x":{
		"title":"穿云破后改投刃信或自拆纯刃","seed":1489940305,"prefix":"aAe3cd.b","turn":2,"hp":79,"stamps":[0,0],"tide":2,
		"source":0,"target":0,"kind":"strike","amount":5,"price":3,
		"rows":[
			["a.2b",[77,[22],0,3,7,77,0,2]],
			["a.2b",[79,[39],2,3,7,79,0,3]],
			["a.2b",[74,[22],0,3,7,74,0,2]]
		]
	},
	"A3.8":{
		"title":"潮信转投残血星核","seed":531823123,"prefix":">c<b2ab.","turn":2,"hp":82,"stamps":[1],"tide":2,
		"source":0,"target":1,"kind":"armor","amount":6,"price":3,
		"rows":[
			["fbc.c2eb.cd",[82,[126,0,0],0,4,12,82,2,1]],
			["fb.cadd.a1d",[82,[157,0,0],2,4,12,82,1,1]],
			["fb.ccb.aab",[82,[145,0,0],0,4,12,82,2,1]]
		]
	},
	"A3.8x":{
		"title":"凤还巢破甲后信件变星","seed":531823123,"prefix":">c<b2ab.f","turn":2,"hp":82,"stamps":[1,2],"tide":2,
		"source":0,"target":0,"kind":"flurry","amount":2,"price":2,
		"rows":[
			["bc.c2eb.cd",[82,[126,0,0],0,4,12,82,2,1]],
			["b.caa.baad",[82,[179,0,0],2,4,13,82,1,1]],
			["bc.c2eb.cd",[80,[129,0,0],0,4,12,80,2,1]]
		]
	},
	"B1.2":{
		"title":"双潮自拆触发纯潮满潮","seed":729312241,"prefix":"aacb.ac2a.c","turn":3,"hp":68,"stamps":[1,1],"tide":2,
		"source":0,"target":0,"kind":"armor","amount":3,"price":2,
		"rows":[
			["a",[68,[0],0,3,9,68,0,0]],
			["a",[68,[0],2,3,9,68,2,0]],
			["a",[66,[0],0,3,9,66,0,0]]
		]
	},
	"B1.8":{
		"title":"撕掉一枚刃戳再凑纯刃","seed":104705665,"prefix":"Adca.daaeb.","turn":3,"hp":68,"stamps":[0,0],"tide":2,
		"source":0,"target":0,"kind":"strike","amount":7,"price":4,
		"rows":[
			["d",[68,[0],0,3,9,68,0,1]],
			["da",[68,[0],2,3,10,68,2,2]],
			["d",[64,[0],0,3,9,64,0,1]]
		]
	},
	"C1.2":{
		"title":"击倒领队前先压搭档血量","seed":439572663,"prefix":"bcB.","turn":2,"hp":74,"stamps":[1,0],"tide":0,
		"source":0,"target":1,"kind":"strike","amount":7,"price":4,
		"rows":[
			["aba<2.a",[74,[0,3],1,3,6,74,1,0]],
			["aba<2",[74,[0,0],1,2,5,74,1,0]],
			["aba<2.",[70,[0,0],2,2,5,70,2,0]]
		]
	},
	"C1.6":{
		"title":"转走一击与保留反伤","seed":1248251076,"prefix":"cdA1.","turn":2,"hp":70,"stamps":[1,2],"tide":2,
		"source":0,"target":0,"kind":"flurry","amount":6,"price":3,
		"rows":[
			["b3cc.",[74,[0],0,2,5,74,0,0]],
			["b3cc.",[72,[0],0,2,5,72,0,0]],
			["b3cc.",[69,[0],1,2,5,69,1,0]]
		]
	},
	"C2.8":{
		"title":"出炮前有甲且末戳异色","seed":893514789,"prefix":"eAc2bc.bba2.cd2beb.c","turn":4,"hp":66,"stamps":[2],"tide":0,
		"source":0,"target":2,"kind":"armor","amount":5,"price":3,
		"rows":[
			["2a.f2d",[58,[29,18,15],0,5,16,58,1,2]],
			[],
			["2ac.b2b",[55,[19,18,15],1,5,17,55,1,2]]
		]
	},
	"C2.8x":{
		"title":"破甲后转走末段给青面具","seed":893514789,"prefix":"eAc2bc.bba2.cd2beb.c2","turn":4,"hp":66,"stamps":[2],"tide":0,
		"source":0,"target":2,"kind":"flurry","amount":13,"price":7,
		"rows":[
			["a.f2d",[58,[29,18,15],0,5,16,58,1,2]],
			["a.fb2a.a",[66,[33,18,2],0,6,18,55,1,2]],
			["aa",[59,[0,18,15],1,4,15,59,1,2]]
		]
	},
	"C2.8y":{
		"title":"双星零能时给自己回两能","seed":893514789,"prefix":"eAc2bc.bba2.cd2beb.c2a","turn":4,"hp":66,"stamps":[2,2],"tide":0,
		"source":0,"target":0,"kind":"flurry","amount":13,"price":7,
		"rows":[
			[".f2d",[58,[29,18,15],0,5,16,58,1,2]],
			[".fb2b",[66,[20,18,15],0,5,17,66,1,2]],
			["a",[59,[0,18,15],1,4,15,59,1,2]]
		]
	},
	"C3.2":{
		"title":"领队倒下后由搭档发信","seed":321368654,"prefix":"deefb1.2","turn":2,"hp":82,"stamps":[1,0],"tide":2,
		"source":1,"target":1,"kind":"strike","amount":2,"price":2,
		"rows":[
			["bka.",[80,[0,0],0,2,8,80,0,0]],
			["bka.",[80,[0,0],0,2,8,80,0,0]],
			["bka.",[78,[0,0],1,2,8,78,1,0]]
		]
	},
	"C3.8":{
		"title":"缚雪应龙前留棘的下轮收益","seed":766935541,"prefix":"bfd2ee.be1.ab2ec.","turn":4,"hp":82,"stamps":[2,0],"tide":2,
		"source":0,"target":0,"kind":"strike","amount":7,"price":4,
		"rows":[
			["edc2.b2eb.dc2e.",[74,[101],0,6,20,28,2,6]],
			["edc2.a2e.fba2.caa",[81,[100],0,7,22,41,2,6]],
			["edc2.b2eb.dc2e",[70,[90],1,6,20,54,2,6]]
		]
	},
	"CL":{
		"title":"三血不足以自拆","seed":893514789,"prefix":"..Ek.","turn":4,"hp":3,"stamps":[2],"tide":2,
		"source":0,"target":0,"kind":"strike","amount":7,"price":4,
		"rows":[
			["o.",[0,[193,18,15],2,4,2,0,2,1]],
			[],
			[]
		]
	},
	"CL4":{
		"title":"恰好四血禁止自拆","seed":893514789,"prefix":".@.d.","turn":4,"hp":4,"stamps":[1,2],"tide":2,
		"source":0,"target":0,"kind":"strike","amount":7,"price":4,
		"rows":[
			[".",[0,[194,18,15],2,4,1,0,2,0]],
			[],
			[]
		]
	},
	"CL5":{
		"title":"五血付四血留一血","seed":893514789,"prefix":"..E.","turn":4,"hp":5,"stamps":[],"tide":2,
		"source":0,"target":0,"kind":"strike","amount":7,"price":4,
		"rows":[
			[".",[0,[194,18,15],2,4,0,0,2,0]],
			[],
			[".",[0,[194,18,15],2,4,0,0,2,0]]
		]
	},
	"CW":{
		"title":"本轮已集戳，旧版斩杀窗口关闭","seed":766935541,"prefix":Review.WAVE_C,"turn":6,"hp":67,"stamps":[2,0],"tide":2,
		"source":-1,"target":0,"kind":"","amount":0,"price":0,
		"rows":[
			[".",[43,[0],2,6,20,43,2,6]],
			[],
			[]
		]
	},
	"D1.4":{
		"title":"起锚炮之前转投潮信","seed":1283478336,"prefix":"dcda1.c","turn":2,"hp":74,"stamps":[0,1],"tide":2,
		"source":0,"target":0,"kind":"armor","amount":4,"price":2,
		"rows":[
			["2a.",[74,[0],0,2,6,74,0,0]],
			["2a",[74,[0],2,2,6,74,2,0]],
			["2a",[72,[0],0,2,6,72,0,0]]
		]
	},
	"D1.4x":{
		"title":"先轰甲再补星，三色截击满潮","seed":1283478336,"prefix":"dcda1.c2","turn":2,"hp":74,"stamps":[0,1],"tide":2,
		"source":0,"target":0,"kind":"flurry","amount":8,"price":4,
		"rows":[
			["a.",[74,[0],0,2,6,74,0,0]],
			[],
			["a.",[70,[0],0,2,6,70,0,0]]
		]
	},
	"D2.5":{
		"title":"打穿换防盾并转投第二搭档","seed":1293621410,"prefix":"e2C.ada1..d","turn":4,"hp":71,"stamps":[1,1],"tide":2,
		"source":0,"target":2,"kind":"armor","amount":5,"price":3,
		"rows":[
			["3.",[78,[0,0,0],2,4,5,78,2,0]],
			["3.",[78,[0,0,0],2,4,5,78,2,0]],
			["3.",[76,[0,0,0],0,4,5,76,0,0]]
		]
	},
	"D3.4":{
		"title":"转投或自拆直接收尾","seed":368134798,"prefix":"bbb2.db2.2","turn":3,"hp":78,"stamps":[1,0],"tide":1,
		"source":0,"target":0,"kind":"strike","amount":7,"price":4,
		"rows":[
			["b",[78,[0],1,3,6,78,1,0]],
			["",[78,[0],1,3,5,78,1,0]],
			["",[78,[0],2,3,5,78,2,0]]
		]
	},
	"E1.6":{
		"title":"回函后用两枚潮戳蓄满潮汐","seed":1403981690,"prefix":"aaka.d","turn":2,"hp":62,"stamps":[1,1],"tide":2,
		"source":0,"target":0,"kind":"armor","amount":4,"price":2,
		"rows":[
			["ac3a..",[60,[13],0,3,8,60,0,0]],
			["ac3a.",[62,[0],0,2,8,62,0,0]],
			["ac3a.",[60,[0],1,2,8,60,1,0]]
		]
	},
	"E1.8":{
		"title":"七血首领与两枚星戳","seed":1061163136,"prefix":"dc.cccb2ca.aaa.b","turn":4,"hp":64,"stamps":[2,2],"tide":2,
		"source":0,"target":0,"kind":"flurry","amount":7,"price":4,
		"rows":[
			["c3.",[64,[0],0,4,13,64,0,2]],
			["",[64,[0],2,4,12,64,2,2]],
			["c3.",[60,[0],0,4,13,60,0,2]]
		]
	},
	"E2.2":{
		"title":"第二搭档发给第一搭档","seed":878167816,"prefix":"eccd2l.c","turn":2,"hp":66,"stamps":[0],"tide":2,
		"source":2,"target":1,"kind":"strike","amount":2,"price":2,
		"rows":[
			["ba3b.a.",[66,[0,0,23],0,3,10,66,0,0]],
			["ba1.2aab.",[66,[0,11,23],2,3,11,66,0,0]],
			["ba3b.a.",[64,[0,0,23],0,3,10,64,1,0]]
		]
	},
	"F2.4":{
		"title":"回函拿到星戳后截走末段","seed":1078549353,"prefix":"bm2a.l","turn":2,"hp":60,"stamps":[2],"tide":0,
		"source":0,"target":1,"kind":"flurry","amount":10,"price":5,
		"rows":[
			["ab2..",[60,[0,6],1,3,6,60,1,0]],
			["ab2..",[60,[0,14],0,3,6,60,0,0]],
			["ab2..",[55,[0,6],1,3,6,55,1,0]]
		]
	},
	"F2.4x":{
		"title":"前一枚同色不等于末戳同色","seed":1078549353,"prefix":"bm2a.la","turn":2,"hp":60,"stamps":[2,0],"tide":0,
		"source":0,"target":0,"kind":"flurry","amount":10,"price":5,
		"rows":[
			["b2..",[60,[0,6],1,3,6,60,1,0]],
			[],
			["b2..",[55,[0,6],1,3,6,55,1,0]]
		]
	},
	"F3.1":{
		"title":"精英重击前补第三色","seed":615177750,"prefix":"ba1a.cc2.","turn":3,"hp":66,"stamps":[1,2],"tide":2,
		"source":0,"target":0,"kind":"strike","amount":7,"price":4,
		"rows":[
			["ecc3.dcc2.d.",[61,[60],0,5,12,61,1,0]],
			[],
			["ecc3.dcc2.d",[62,[50],1,5,12,62,2,0]]
		]
	},
	"FS":{
		"title":"第二次成长后追加梦值","seed":1538881008,"prefix":"cd2.bac.cced.ad","turn":4,"hp":68,"stamps":[2,1],"tide":0,
		"source":0,"target":0,"kind":"strike","amount":7,"price":4,
		"rows":[
			["d.eb.",[68,[98],1,5,14,68,1,1]],
			[],
			["d.eb.",[64,[91],1,5,14,64,2,1]]
		]
	},
	"G1.3":{
		"title":"牌堆已空时不额外洗牌","seed":564323681,"prefix":"cacb.","turn":2,"hp":67,"stamps":[1],"tide":0,
		"source":0,"target":0,"kind":"strike","amount":4,"price":2,
		"rows":[
			["e",[67,[0],0,2,5,67,0,0]],
			[],
			["e",[65,[0],0,2,5,65,0,0]]
		]
	},
	"G1.4":{
		"title":"自拆看顶再押零费","seed":95583346,"prefix":"baccc2.","turn":2,"hp":67,"stamps":[2,0],"tide":1,
		"source":0,"target":0,"kind":"strike","amount":6,"price":3,
		"rows":[
			["babc",[67,[0],0,2,9,67,0,0]],
			["bab",[67,[0],2,2,8,67,2,0]],
			["1fd",[64,[0],2,2,7,64,2,0]]
		]
	},
	"G1.7":{
		"title":"护甲转给只剩一血的搭档","seed":350224476,"prefix":">ddbA.ad","turn":2,"hp":67,"stamps":[1,1],"tide":1,
		"source":0,"target":2,"kind":"armor","amount":4,"price":2,
		"rows":[
			["2bb.ac3",[67,[21,11,0],2,3,9,67,0,0]],
			["2bb.ac3e",[67,[17,11,0],2,3,10,67,0,0]],
			["2bb.ac3e",[65,[21,11,0],2,3,10,65,0,0]]
		]
	},
	"GT":{
		"title":"双星自拆从八张抽到十张","seed":347457446,"prefix":"baAa.dc","turn":2,"hp":66,"stamps":[2,2],"tide":0,
		"source":0,"target":0,"kind":"flurry","amount":12,"price":6,
		"rows":[
			["1djffch",[73,[0],2,2,11,73,2,0]],
			["1diiffh",[66,[0],2,2,11,66,2,0]],
			["jdhdbb2g",[67,[0],0,2,12,67,0,0]]
		]
	},
	"H2.5":{
		"title":"提线双击与猜付费","seed":1358155249,"prefix":"ecca.","turn":2,"hp":57,"stamps":[2],"tide":1,
		"source":0,"target":0,"kind":"flurry","amount":11,"price":6,
		"rows":[
			["baa.edcba1e.bad3a",[53,[74],2,4,17,53,2,0]],
			["baa.edcba1e.bad3a",[57,[68],2,4,17,57,2,0]],
			["2bcaa.ba2cea.e3bad",[47,[60],0,4,17,47,2,0]]
		]
	},
	"H2.6":{
		"title":"领队倒下后仍需清场","seed":1186162870,"prefix":"adca.b","turn":2,"hp":53,"stamps":[0,0],"tide":0,
		"source":0,"target":0,"kind":"strike","amount":7,"price":4,
		"rows":[
			["dbc",[53,[0,0],1,2,8,53,1,0]],
			["dbc",[53,[0,0],1,2,8,53,1,0]],
			["dbc",[49,[0,0],1,2,8,49,1,0]]
		]
	},
	"K3.8":{
		"title":"撕星戳不通，自拆借满潮破逆鳞","seed":474277020,"prefix":">cdcb<cbbb2bcdaba.3","turn":2,"hp":65,"stamps":[1,2],"tide":2,
		"source":0,"target":1,"kind":"strike","amount":7,"price":4,
		"rows":[
			["deb.2ccaa.ca3gcd.kbcc2b.eabd3.",[65,[283,0,0],0,6,35,61,0,3]],
			[],
			["deb.2ccaa.ca3gcd.kbcc2b.eabd3.d",[61,[279,0,0],1,7,36,33,1,4]]
		]
	},
	"K3.8x":{
		"title":"终轮留戳还是多一封刃信","seed":474277020,"prefix":">cdcb<cbbb2bcdaba.3deb.2ccaa.ca3gcd.kbcc2b.e","turn":6,"hp":61,"stamps":[1,0],"tide":2,
		"source":0,"target":0,"kind":"strike","amount":7,"price":4,
		"rows":[
			["abd3.",[61,[0,0,0],0,6,35,61,0,3]],
			["abd3",[61,[0,0,0],0,6,35,61,0,3]],
			["abd3",[57,[0,0,0],1,6,35,57,1,3]]
		]
	}
}


func _initialize():
	var args=OS.get_cmdline_user_args()
	trace="--trace" in args
	var all=args.is_empty() or args==PackedStringArray(["--trace"])
	for arg in args:
		if arg!="--trace":_check(arg in Review.ROUTES,"不识别航线 "+arg)
	for name in Review.ROUTES:
		if all or name in args:_sail(name)
	if all:
		_check(visited.size()==CASES.size() and active==98 and skipped==16 and deals==25,"漏测对照")
		_check(completed==11 and endings.size()==4 and tally==17 and swept==3,"未走完全部 11 条原航程或有角色未复查结案")
		_check(reactions==25 and waves==15,"自拆直接完成连招或满潮的次数改变")
	print("对照  %d 个时点  三种均可 %d  合法结算 %d  拒绝 %d  终战结案 %d  跨章结案 %d"%[visited.size(),deals,active,skipped,tally,swept])
	print("自拆  当场集戳 %d  其中满潮 %d"%[reactions,waves])
	var total=opened.values()
	var reach=[rounds.size(),total.size(),total.filter(func(t):return t.first).size(),
		total.filter(func(t):return t.send).size(),total.filter(func(t):return t.flip).size()]
	var effects=[category.strike.size(),category.armor.size(),category.flurry.size(),
		total.filter(func(t):return t.combo).size(),total.filter(func(t):return t.wave).size(),closing]
	if all:
		_check(reach==[253,241,64,123,30],"正线来信或转投资格漂移")
		_check(effects==[136,79,56,203,62,177],"信色、集戳或满潮机会漂移")
	print("原线  首轮后 %d 轮  出现来信 %d  初始可转投 %d  任一时点可转投 %d  变换信色 %d"%reach)
	print("原线  可遇刃 %d  潮 %d  星 %d  自拆可直接集戳 %d  其中满潮 %d  本轮结组后关闭 %d"%effects)
	print("intercept_routes  %d 项核对  %d 项失败"%[checks,errors])
	quit(1 if errors else 0)

func _check(test:bool,message:String)->bool:
	checks+=1
	if not test:
		errors+=1
		push_error((label if sample=="" else sample)+"  "+message)
	return test

func _coast(v,key:String)->bool:
	var arg=int(key.substr(1)) if key.length()>1 else -1
	if key[0] not in Review.COMMANDS:return false
	var action="voy_"+Review.COMMANDS[key[0]]
	for option in v.info().options:
		if option.action==action and option.arg==arg and option.enabled:
			return v.act(action,arg)
	return false

func _act(f,key:String)->bool:
	if key=="@":return f.intercept(-1)
	if key==".":return f.end_turn()
	if key in "0<>":return f.aim("0<>".find(key))
	if key in "123":
		var index=int(key)-1
		if f.view().hero==3 and index<2 and not ("100%" in f.ability_info().options[index].desc):return false
		return f.ability(index)
	if key in Review.REPLY:return f.play(Review.REPLY.find(key),true)
	var slot=Review.HAND.find(key.to_lower())
	if slot<0:return false
	return f.mail(slot) if key==key.to_upper() else f.play(slot)

func _sail(name:String):
	var route=Review.ROUTES[name]
	var v=Voyage.new()
	v._start_chart(route.start[0],route.start[1],route.start[2],route.start[1]==4)
	var count=0
	for chapter in 3:
		var stops=route.chart[chapter].split("/")
		for stop in stops.size():
			label="%s%d.%d"%[name,chapter+1,stop]
			if not _check(v.d.chapter==chapter+1 and v.d.stage==("map" if stop else "region"),"航程位置失配"):return
			for token in stops[stop].split(" ",false):
				if not token.begins_with("!"):
					if not _check(_coast(v,token),"未能执行 "+token):return
					continue
				var p=v.info()
				if not _check(v.d.stage=="battle" and p.enemy==route.foes[count],"遭遇与航图不符"):return
				if label=="C3.8":
					label="CW"
					_check(_battle(v,Review.WAVE_C+".").get("outcome","")=="win","抛锚分支未胜")
					label="C3.8"
				if label=="F3.8":
					label="FS"
					_check(_battle(v,"cd2.bac.cced.add.eb.").get("outcome","")=="win","自然破梦分支未胜")
					label="F3.8"
				if label=="C2.8":
					label="CL4"
					_check(_battle(v,".@.d..").get("outcome","")=="lose","四血门槛分支未败")
					label="CL5"
					_check(_battle(v,"..E..").get("outcome","")=="lose","五血最低余量分支未败")
					label="CL"
					_check(_battle(v,"..Ek.o.").get("outcome","")=="lose","三血拒绝分支未败")
					label="C2.8"
				if label=="G3.6":
					label="GT"
					_check(_battle(v,CASES.GT.prefix+CASES.GT.rows[0][0]).get("outcome","")=="win","满手对照未胜")
					label="G3.6"
				var result=_battle(v,token.substr(1))
				if not _check(result.get("outcome","")=="win" and v.finish_battle(result),"原航程未胜"):return
				count+=1
	var d=v.d
	if not _check(d.stage=="ending" and count==route.foes.size() and v.info().get("won",false),"航程没有正常结束"):return
	var stats=[d.wins,d.elites,d.turns,d.plays,d.mail_count,d.hp,d.max_hp,d.gold]
	_check(stats==route.summary.slice(0,4)+route.summary.slice(6,10),"无截信对照改变结局 "+str(stats))
	_check(d.history==route.seas and d.medals==route.medals and d.cargo_log==route.cargo,"无截信海域、委托或托运改变")
	if name=="A":_check(Registry.story_complete(d) and not Registry.completed(d),"忽略截信不应改变线索")
	completed+=1
	print("原线 %s  %s  %d 战  %d 轮  %d 牌"%[name,v.info().title,d.wins,d.turns,d.plays])

func _battle(v,actions:String)->Dictionary:
	var p=v.info()
	var f=Fight.new()
	f.start(v.d,p.enemy,p.elite,p.battle_seed)
	for i in actions.length():
		var w=f.view()
		var prefix=actions.left(i)
		var key=actions[i]
		if label not in ["CL","CL4","CL5","CW","FS","GT"]:_window(w)
		for suffix in ["","x","y"]:
			var id=label+suffix
			if id not in CASES or CASES[id].prefix!=prefix:continue
			sample=id
			if not _check(actions.substr(i)==CASES[id].rows[0][0],"未干预的对照与原出牌顺序不符"):return {}
			_trial(v,f,w,CASES[id])
			sample=""
		if not _check(_act(f,key),"不能执行 "+prefix+"/"+key):return {}
	return f.view()

# 机会按原线每一轮去重。仅观察原线可见状态，不用后续抽到的牌选择行动。
func _window(w:Dictionary):
	var tag=label+"-"+str(w.turn)
	if w.turn==1:
		_check(w.intercept.is_empty(),"首轮不应出现信")
		return
	var first=tag not in rounds
	if first:rounds[tag]=w.combo_count
	var offer=w.intercept
	if w.combo_count>rounds[tag]:
		_check(offer.is_empty(),"本轮已经集戳，仍可截信")
		if tag in opened and not opened[tag].closed:
			opened[tag].closed=true
			closing+=1
		return
	if offer.is_empty():return
	if tag not in opened:
		opened[tag]={"first":first and offer.can_send,"send":false,"flip":false,"kind":offer.kind,"combo":false,"wave":false,"closed":false}
	var data=opened[tag]
	category[offer.kind][tag]=true
	data.send=data.send or offer.can_send
	data.flip=data.flip or offer.kind!=data.kind
	if offer.can_keep and w.stamps.size()==2:
		data.combo=true
		if w.tide==2:data.wave=true

func _life(w:Dictionary)->Array:
	return [w.foe_hp] if w.targets.is_empty() else w.targets.map(func(t):return t.hp)

func _trial(v,f,w:Dictionary,task:Dictionary):
	var origin=v.save_data()
	var battle=f.save_data()
	var offer=f.intercept_info()
	if not _check(offer==w.intercept and offer.is_empty()==(task.source<0),"来信显示或资格改变"):return
	if not _check(v.info().battle_seed==task.seed and [w.hp,w.turn,w.stamps,w.tide]==[task.hp,task.turn,task.stamps,task.tide],"分支起点改变"):return
	var caption="本轮已集戳"
	if not offer.is_empty():
		var stamp=-1 if w.stamps.is_empty() else w.stamps.back()
		var suit=["strike","armor","flurry"].find(offer.kind)
		_check(not offer.used and [offer.source,offer.kind,offer.amount,offer.price]==[task.source,task.kind,task.amount,task.price],"来源、种类、面额或价格改变")
		_check(offer.stamp==stamp and offer.suit==suit and offer.can_send==(stamp==suit) and offer.can_keep==(w.hp>offer.price),"末戳匹配或生命门槛错误")
		caption="%s的%s信%d，自拆%d血"%[offer.source_name,["刃","潮","星"][suit],offer.amount,offer.price]
		if offer.can_send and offer.can_keep:deals+=1
	visited[sample]=true
	print("\n%s  %s · %s  第%d轮  %s"%[sample,v.info().title,task.title,w.turn,caption])
	if trace:
		var names=w.hand.map(func(id):return book.card(id).name)
		print("    种子 %d  起点 %s  手牌 %s"%[task.seed,task.prefix," / ".join(names)])
	for index in 3:
		var branch=Voyage.new()
		var fight=Fight.new()
		if not _check(branch.load_data(JSON.parse_string(JSON.stringify(origin))) and branch.info()==v.info(),"航程未能复原"):return
		if not _check(fight.load_data(JSON.parse_string(JSON.stringify(battle))) and fight.view()==w,"交手未能复原"):return
		var choice=[-2,task.target,-1][index]
		var path=task.rows[index]
		var title=["忽略","转投","自拆"][index]
		if path.is_empty():
			var unspent=fight.save_data()
			_check(not fight.intercept(choice) and fight.save_data()==unspent,"不合资格仍扣了代价")
			print("  %s  拒绝，状态不变"%title)
			skipped+=1
			continue
		if choice!=-2:
			if not _check(fight.intercept(choice),"不能"+title):return
			_receipt(fight,w,choice,battle.taken)
		_resolve(branch,fight,choice,path,title)
	_check(origin==v.save_data() and battle==f.save_data(),"对照污染原档")

func _receipt(f,before:Dictionary,choice:int,taken:int):
	var now=f.view()
	var info=f.intercept_info()
	var offer=before.intercept
	if not _check(info.get("used",false) and info.kept==(choice==-1) and not info.can_keep and not info.can_send,"截信后凭据错误"):return
	_check([info.source,info.kind,info.amount,info.stamp]==[offer.source,offer.kind,offer.amount,offer.stamp],"截信后来源或面额改变")
	_check([before.plays,before.art_count,before.reply_used,before.sent]==[now.plays,now.art_count,now.reply_used,now.sent],"截信被算作出牌、战技、回函或寄牌")
	var stamps=before.stamps.duplicate()
	if choice>=0:
		_check(info.suit==stamps.pop_back(),"转投没有使用最右同色戳")
		var targets=_life(before)
		targets[choice]=maxi(0,targets[choice]-offer.amount)
		_check(_life(now)==targets,"转投伤害或对象错误")
		_check([before.hand,before.energy,before.combo_count,before.tide]==[now.hand,now.energy,now.combo_count,now.tide],"转投改变了手牌或连招")
	else:
		_check(f.save_data().taken==taken+offer.price,"自拆没有先支付生命代价")
		stamps.append(offer.suit)
		var group=stamps.size()==3
		_check(now.combo_count==before.combo_count+int(group),"自拆未按邮戳总数结算连招")
		if group:
			reactions+=1
			stamps.clear()
			var burst=before.tide==2
			_check(now.tide==(before.tide+1)%3 and now.tide_bursts==before.tide_bursts+int(burst),"自拆潮汐结算错误")
			if burst:waves+=1
		else:
			_check(now.tide==before.tide and now.energy==before.energy,"没有集戳时自拆改变能量或潮汐")
	_check(stamps==now.stamps and now.hand.size()<=10,"余戳或手牌上限错误")
	var saved=JSON.parse_string(JSON.stringify(f.save_data()))
	if not _check(f.load_data(saved) and f.view()==now,"截信后的存档无法恢复"):return
	_check(not f.intercept(-1) and not f.intercept(0) and f.view()==now,"恢复后可重复截信")
	if trace:print("    ",now.log,"  ",now.intent,"  ",now.status)
	match sample:
		"A1.8":
			if choice==0:_check(now.foe_block==12 and now.foe_hp==13,"铜钟蟹神应失去 6 甲与 6 血")
		"A2.8x":
			if choice==-1:_check(now.combo=="纯刃邮" and now.foe_hp==38 and now.tide==0,"纯刃满潮错误")
		"A3.8":
			if choice==1:_check(now.target==0 and not now.targets[1].alive and now.foe_hp==221 and now.foe_block==0,"星核破坏或转回本体错误")
		"C2.8x":
			if choice==2:_check(now.hits==1 and now.targets[2].hp==2 and now.incoming==0,"操丝末段未改投青面具")
		"C2.8y":
			if choice==-1:
				_check(now.combo=="纯星邮" and now.energy==2 and now.hp==59 and now.hits==2 and now.hand.front()=="1_32+","自拆没有补足终结牌费用或错误取消敌招")
		"C3.2":
			if choice==1:_check(now.targets[1].per_hit==2 and now.target==1,"领队倒下后无法处理搭档来信")
		"CL5":
			_check(now.hp==1 and now.cargo==3,"四血代价未留下最后一点生命")
		"D1.4x":
			_check(now.combo=="截击" and now.tide==0 and now.cut==10 and now.cargo==9,"破甲后的星信未触发三色满潮")
		"E1.8":
			if choice==0:_check(now.outcome=="win" and now.hits==2,"转投未直接击倒首领")
			if choice==-1:_check(now.combo=="纯星邮" and now.energy==4 and now.tide==0,"满潮与纯星邮未同时结算")
		"E2.2":
			if choice==1:_check(now.targets[1].hp==23 and now.targets[2].per_hit==2,"末位搭档的攻击折减误移给收信者")
		"F2.4":
			if choice==1:_check(now.targets[1].hp==14 and now.hits==1 and now.reply_used,"回函后没有按一段飞轮转投")
		"FS":
			_check(now.dream==30 and now.dream_age==2,"自拆重置梦龄或梦值异常")
		"G1.3":
			_check(now.draw==0 and "牌堆已空" in now.log,"自拆不应强行洗牌")
		"G1.4":
			if choice==-1:_check("100%" in f.ability_info().options[0].desc,"看顶没有给出确定信息")
		"GT":
			if choice==-1:
				if not _check(before.hand.size()==8 and now.hand.size()==10 and now.hand[9]=="3_01","纯星邮没有补到十张或第十张改变"):return
				_check(now.energy==5 and now.combo=="纯星邮" and now.hp==60,"满手时纯星邮或截信代价异常")
				var untouched=f.save_data()
				_check(not f.play(10) and not f.mail(10) and not f.ability(0) and not f.ability(1) and f.save_data()==untouched,"满手时允许翻牌或打出第十一张")
		"H2.5":
			if choice==0:_check(now.hits==1 and now.per_hit==11,"转投星信应去掉完整一段")
		"H2.6":
			_check(now.foe_hp==0 and now.target==1 and now.outcome=="","只击倒领队不应获胜")
		"K3.8":
			_check(now.combo=="截击" and now.tide==0 and now.target==0 and now.foe_hp==351 and not now.targets[1].alive,"满潮破逆鳞后没有正确转回本体")

func _resolve(v,f,choice:int,path:Array,title:String):
	var next={}
	for key in path[0]:
		var old=f.view()
		var name=key
		if trace:
			if key.to_lower() in Review.HAND or key in Review.REPLY:
				var slot=Review.REPLY.find(key) if key in Review.REPLY else Review.HAND.find(key.to_lower())
				var action="回函 " if key in Review.REPLY else ("寄出 " if key==key.to_upper() else "")
				if slot<old.hand.size():name=action+book.card(old.hand[slot]).name
			elif key==".":name="结束回合"
			elif key in "123":name=f.ability_info().options[int(key)-1].label
			elif key in "0<>":name="改选目标 "+key
		if not _check(old.outcome=="" and _act(f,key),"无法续走"+title+" "+path[0]):return
		var w=f.view()
		_check(w.hand.size()<=Book.HAND_LIMIT,"手牌超过上限")
		if sample=="GT" and choice==-1 and key=="j":
			_check(w.hand==old.hand.slice(0,9) and w.energy==4 and w.block==20,"第十张笠下藏身结算不符")
		if trace:print("    ",name,"  ",w.log,"  ",w.hp," 血  ",_life(w))
		if key==".":
			_check(old.incoming==w.last_attack.loss,"停手前预计失血和结算不符")
			if next.is_empty():next=w
			if w.outcome=="":_check(not w.intercept.get("used",false),"下一轮仍有已截信的凭据")
	var result=f.view()
	if next.is_empty():next=result
	var failure=label in ["CL","CL4","CL5"]
	if not _check(result.outcome==("lose" if failure else "win"),"分岔没有按预期完战"):return
	var zone=v.d.map_id
	var quest=Tide.QUESTS[zone]
	var hits=result[quest.field]
	var observed=[next.hp,_life(next),next.tide,result.turn,result.plays,result.hp,result.tide,hits]
	_check(observed==path[1],title+" 观察值 "+str(observed))
	if not _check(v.finish_battle(result),"航程不接受结算"):return
	if book.is_boss(result.enemy):
		_check((zone in v.d.medals)==(hits>=quest.goal and result.outcome=="win"),"委托发奖错误")
	if label=="F2.4":_check(v.d.cargo_log.back()=="sent","四轮以内仍丢托运")
	if label=="C3.8":_check(next.resource==("棘 20" if choice==-1 else "棘 11"),"次轮棘值有误")
	if label=="FS":
		_check("梦种破裂36伤" in next.log if choice==-1 else "梦种破裂33伤" in next.log,"梦种结算不符")
	if sample=="A1.8":_across_seas(v,choice,title)
	elif failure:_check(v.d.stage=="ending" and not v.info().won and not Registry.completed(v.d),"战败分支误入胜利结局")
	elif book.is_boss(result.enemy) and v.d.chapter==3:
		_conclude(v)
	active+=1
	print("  %s  首次停手或胜负 %d 血，对面 %s  结算 %d 血，%d 轮 %d 牌，反制 %d"%[
		title,next.hp,str(_life(next)),result.hp,result.turn,result.plays,hits])

# 第三章首领的分岔沿用正线末封家书。除 A1.8 外，前两章分岔止于本战结算。
func _conclude(v):
	var route=Review.ROUTES[label[0]]
	var after=false
	for token in route.chart[2].split("/")[8].split(" ",false):
		if token.begins_with("!"):
			after=true
		elif after and not _check(_coast(v,token),"末封家书无法盖戳"):return
	_check(v.d.stage=="ending" and v.info().won and v.d.letters.size()==3,"终战分岔未结案")
	if label[0]=="A":_check(Registry.story_complete(v.d) and not Registry.completed(v.d),"截信使线索失效")
	endings[v.d.hero]=true
	tally+=1

# A 的三条分支从同一个第四轮出发，按相同航图和购置走完余下两章，一路不再截信。
func _across_seas(v,choice:int,title:String):
	var route=Review.ROUTES.A
	var battles=0
	var start_tides=[]
	for chapter in 3:
		var rows=route.chart[chapter].split("/")
		for stop in rows.size():
			if chapter==0 and stop<8:continue
			var first=chapter==0
			for token in rows[stop].split(" ",false):
				if first:
					if token.begins_with("!"):first=false
					continue
				if not token.begins_with("!"):
					if not _check(_coast(v,token),"跨海航程无法继续 "+token):return
					continue
				var p=v.info()
				var f=Fight.new()
				f.start(v.d,p.enemy,p.elite,p.battle_seed)
				var w=f.view()
				var key=[p.enemy,p.battle_seed,v.d.deck.duplicate(),v.d.relics.duplicate(),
					v.d.gold,w.hp,w.energy,w.hand,w.delivered]
				if choice==-2:arrivals[battles]=key
				elif not _check(arrivals.get(battles,[])==key,"后续战斗的开局条件改变"):return
				start_tides.append(w.tide)
				battles+=1
				var actions=token.substr(1)
				# 绣娘这次没有吃到原来的满潮伤害。她剩 7 血，补第二张燕尾斩。
				if choice==0 and p.enemy==105:actions+="b"
				for i in actions.length():
					if choice==0 and p.enemy==105 and i==actions.length()-1:
						_check(f.view().foe_hp==7 and f.view().hand.size()>=2 and f.view().hand[1]=="0_00","没有出现补斩窗口")
					if not _check(_act(f,actions[i]),"跨海后续出牌失败 "+p.title):return
				var result=f.view()
				if not _check(result.outcome=="win" and v.finish_battle(result),"后续战斗未胜"):return
				if p.enemy==20:
					_check(result.tide_bursts==int(choice!=0) and v.d.cargo_log==["sent"],"碎镜伶人的满潮与托运不符")
				if trace:print("    续航  ",p.title,"  余 ",result.hp," 血，余 ",result.tide," 格")
	var d=v.d
	var send=choice==0
	_check(start_tides==([1,2,0,2,0,0] if send else [2,0,1,0,1,1]),"后续六战入场潮汐不符")
	_check([d.wins,d.turns,d.plays,d.hp,d.gold,d.tide,d.bursts]==[9,23 if send else 24,53,82,72,1 if send else 2,4],"跨章收官结果不符")
	_check(d.medals==[0,2,4] and d.mail_count==8 and d.cargo_log==["sent","sent"] and Registry.story_complete(d) and not Registry.completed(d),"跨章影响委托、托运或线索")
	swept+=1
	print("  续航 · %s  %s  后六战进场潮汐 %s  全程 %d 轮 %d 牌"%[title,v.info().title,str(start_tides),d.turns,d.plays])
