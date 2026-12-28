extends RefCounted
## 阿翎首轮平潮 6200124 的本地记录，随后是同一收藏下的覆海航程 6121441。
## 每章一行，沿用关卡手记的输入记号。地图和战斗只读玩家能点的操作。
## 测试单独放行难度，牌与信物均由这两趟实际操作取得，不从样本写回背包。
const Chart=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/fight.gd")
const Ledger=preload("res://scripts/registry.gd")
const Pilot=preload("res://tests/voyage_pilot.gd")
const COMMANDS=preload("res://tests/level_review.gd").COMMANDS
const PRIOR=[
	"r0 l17 / n0 d0 k6 / n1 b1 c2 / n0 !c<ba.a2c.db s / n0 !>acc<.2ab.2c.ec.dc.2cc c0 / n1 p0 / n1 !ab.d2bc.2geb.2ba s / n1 e2 / n1 $1 $2 k7 x / n1 !c2a.3abb.2ab.2cbb.2aa.aad.cd c0 b0 l33 / n0 h1 !b2b.3d.bbc.2ab.2b.c2ab.2ad.d2b.b.ca c2 l124 t1 k8 a1",
	"r2 / n2 l7 / n1 e0 / n1 $2 k8 x / n1 f0 / n0 !<cbd.2cdA.3bba.2d v0 k11 / n1 !e2daa.2bae.2ada.b c2 b0 l40 / n2 $1 x / n2 !bda.2cac.2abc.dbe.d c2 l36 / n2 !e2bc.2dcd.2ead.geA.a c1 b0 l0 / n0 h2 !d2cb.2bda.2gbb.abc.2e c2 l138 t1 k0 a1",
	"r5 / n0 b0 l24 / n1 f0 / n0 !dccAd.2fad c1 / n0 e1 / n0 !e2ba.2cacdec.2a b1 k13 / n1 !eb2dcd.2b v1 / n0 $1 $2 k9 x / n1 !d2aabc.2cfabc s / n1 $2 k15 $0 x / n0 h2 !a2baaba.e.2ecc.2a.e2abb.1dddd.f t2"
]
const CURRENT=[
	"r1 l40 / n1 e1 / n1 l2 / n0 d0 k6 / n0 !bd<a.2da.3ea. v1 / n0 !c<eb.2aa.caB.2a b1 k7 / n0 e2 c1 / n0 e0 c2 / n1 !e2bb.2ebB.2aa s / n0 $1 x / n0 h2 !>beaa.2ac.cbc.2ccc.ea.3bbb.2a c0 l84 t0 k11 a1",
	"r2 / n0 $1 x / n0 !ba2a.2ffD.2a b0 s / n1 e1 / n1 $2 k12 x / n1 b1 c2 / n0 d2 / n0 !<e2d.2gbB.2c b0 c0 / n0 !>de2aa.2cb.2bbb.2haa.ba.2cc c2 / n1 !d2ca.cb2a.2e.ab.aa.3ae s b0 l37 / n0 h1 !ed.2bcc.2eaA.2ec.2fe.2b.be.d2cb.2a c2 l138 t1 k8 a1",
	"r5 / n0 b0 l11 / n0 !d2ac.cc.2ac s / n1 e1 / n2 p0 / n0 $1 $2 k15 x / n0 !aa.2eba.b v1 / n0 !adbA.f b1 k9 / n0 $2 k13 x / n1 $2 k8 x / n0 h2 !d2caab.fb.f2ac.2geb.c.2dfb.fc c2 l176 t2"
]
const MOVES=["d2cee","d","2gcf","2bbb","2bef","2c","ac2a","d","2fbge","b","2ded","2fe","b","2e","cac","2b"]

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
	var prior=trip(1,6200124,record,PRIOR)
	if prior==null or prior.d.stage!="ending" or not prior.d.page.won:return {}
	var unlocks=Ledger.snapshot(record,0)
	if unlocks.bosses!=[101,104,111] or unlocks.seas!=[0,2,5]:return {}
	var active=trip(5,6121441,record,CURRENT)
	if active==null or active.d.history!=[1,2,5] or active.d.unlocks!=unlocks:return {}
	if active.d.chapter!=4 or active.d.page.kind!="fourth" or active.d.page.step!=0:return {}
	return {"voyage":active.save_data(),"record":record}
