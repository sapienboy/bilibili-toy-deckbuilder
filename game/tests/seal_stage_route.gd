extends RefCounted
## 阿翎首轮平潮 6190866 的本地记录，随后是同一收藏下的覆海航程 5820556。
## 每章一行，沿用关卡手记的输入记号。地图和战斗只读玩家能点的操作。
## 测试单独放行难度，牌与信物均由这两趟实际操作取得，不从样本写回背包。
const Chart=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/fight.gd")
const Ledger=preload("res://scripts/registry.gd")
const Pilot=preload("res://tests/voyage_pilot.gd")
const COMMANDS=preload("res://tests/level_review.gd").COMMANDS
const PRIOR=[
	"r0 l24 / n0 b0 l12 / n1 e0 / n1 !a2aa.2cbc.2bbd.2acb.ca c1 / n0 $2 k8 x / n1 f0 / n0 !b2adc.2ab.b2dc c1 / n1 e0 / n1 !c2dbA.2ccbc.aba.2ab.2aa.c2a.2bab.2bab. s l36 / n0 !d<cacadb.2aac. v1 / n0 h1 !a2dbac.2b.aa2aa.2ca.2d.a2ab.2db.a.c2aa.2bda.2ca.d.c2b.2e c0 l121 t0 k11 a1",
	"r2 / n0 l40 / n0 e0 / n0 $1 $2 k8 x / n0 e0 / n1 $2 k9 x / n0 !<daecc.2bda.2aaa.a s / n1 !e2abb.2bd.a s / n0 f0 / n0 !<adbc.2ddaaaa. v1 / n0 h1 !<abaa.cacA.bcaa.2bba.bbc.ab2cb.2bbb.2bab.2bb c1 l90 t0 k11 a1",
	"r5 / n2 l17 / n1 e0 / n0 e0 k8 / n0 !bAbab.2adbb.2a b1 k3 / n1 !e2ccaca.3eaaab v1 / n1 e2 / n2 !a2bb.aaabB.2ec s / n0 p0 / n0 $1 $2 k4 $0 x / n0 h2 !>ce1.2aabbadd.2cbbda.dab.bc2.ab3bda.3eeeb.2acb.caab2.a3aac t2"
]
const CURRENT=[
	"r0 l37 / n1 e0 / n1 e0 / n2 l17 / n0 e1 c1 / n0 !a<2aa.2ada.2aca. v1 / n0 !d2ab.2acc.2abb.2adc.2a c1 l38 / n1 $1 x / n1 !eaa.2adb.2ad b1 / n0 !d2bb.2aab.2ba s l24 / n0 h1 !<c2aa.ace.a2ab.2ab.aaa.adA.c3ab.2aa c2 l80 t0 k11 a1",
	"r2 / n0 b0 l67 / n1 e0 / n0 e2 k12 / n1 e1 k10 / n0 $2 k6 x / n0 !<baaA.2aca.2d b1 k7 / n0 f0 / n0 !>e2a0c>.2a<ad.>2aab.add.2fa v1 c2 / n1 !d.2ba.2e s / n0 h1 !aba.2ca.2abA.a2ea.abb.2f c2 l142 t1 k8 a1",
	"r4 / n0 b0 l12 / n0 !d2d.3cfeea.a s / n0 e0 / n1 f0 / n0 p0 / n0 $2 k8 x / n0 !d.2caec.ab v1 / n1 !daa.2aaae.2ab c2 / n1 e0 / n0 h1 !>e.2dbaB.2dba.a2baa.2aa.deaaa.a2bbb.2ba c0 l107 t2"
]
const MOVES=["ec","2dbb","2dfd","2deddd","2addc","2ba","e2af","a2afd","fab","2adb","2ae","2fca"]

static func trip(rank:int,serial:int,record:Dictionary,commands:Array):
	var v=Chart.new()
	v.start(0,rank,serial)
	v.d.unlocks=Ledger.snapshot(record,0)
	var pilot=Pilot.new(0,"","plan")
	for route in commands:
		for input in route.replace("/"," ").split(" ",false):
			var page=v.info()
			if input[0]!="!":
				var arg=int(input.substr(1)) if input.length()>1 else -1
				if v.act("voy_"+COMMANDS[input[0]],arg):continue
				printerr("押日兽前置航程 ",serial," ",page.title," ",input)
				return null
			if page.kind!="battle":return null
			var f=Fight.new()
			f.start(v.d,page.enemy,page.elite,page.battle_seed)
			pilot.embark(v.d)
			for command in input.substr(1):
				if pilot.apply(f,f.view(),command):continue
				printerr("押日兽前置战斗 ",serial," ",v.d.chapter,".",v.d.floor+1," ",input," ",command)
				return null
			if f.s.outcome!="win" or not v.finish_battle(f.view()):
				printerr("押日兽前置战报 ",serial," ",page.enemy," ",input)
				return null
			if v.book.is_boss(page.enemy):
				Ledger.award(record,0,v.d.history.back(),page.enemy)
	return v

static func opening()->Dictionary:
	var record={}
	var prior=trip(1,6190866,record,PRIOR)
	if prior==null or prior.d.stage!="ending" or not prior.d.page.won:return {}
	var unlocks=Ledger.snapshot(record,0)
	if unlocks.bosses!=[101,13,16] or unlocks.seas!=[0,2,5]:return {}
	var active=trip(5,5820556,record,CURRENT)
	if active==null or active.d.history!=[0,2,4] or active.d.unlocks!=unlocks:return {}
	if active.d.chapter!=4 or active.d.page.kind!="fourth" or active.d.page.step!=0:return {}
	return {"voyage":active.save_data(),"record":record}
