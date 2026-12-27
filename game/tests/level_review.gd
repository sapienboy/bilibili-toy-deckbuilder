extends SceneTree
## 关卡验收。此处只重放指定操作。无随机策略，无读牌堆，无修改生命、手牌或财产。
## 空参数运行 A 至 K 及补充首章 M（砚璃、阿翎各一次）。传 -- C --trace 显示钟伯逐站选择和每张出牌。
## 每章以 / 分开出海准备和八个泊位。各指令的数字是界面给出的 arg（从 0 起）。
## ! 后是战斗。a 到 j 打出当下第 1 到 10 张，A 到 J 寄牌，1 到 3 用战技，. 结束轮。
## k 到 t 是第 1 到 10 张改用回函（仍须支付牌费与 2 点生命）。z 是退回重寄。
## 0 选择主敌，< 选择第一个搭档或部位，> 选择第二个。切换目标不消耗行动。
## summary = 胜场、精英、回合、出牌、主动、手牌峰值、寄牌、余血、上限、邮贝、
## 牌组大小、信物数、奇遇数、购买、升级、移除。I 沿用 A 首章，J 沿用 C 前两章。
## combos 是全程连招次数，bursts 与 foes 一一对应，记录该场实际触发数。
const Voyage = preload("res://tests/archived_voyage.gd")
const Fight = preload("res://tests/archived_fight.gd")
const Book = preload("res://tests/archived_book.gd")
const Tide = preload("res://scripts/tide_archive.gd")
const Registry = preload("res://scripts/registry.gd")
const HAND = "abcdefghij"
const REPLY = "klmnopqrst"
const COMMANDS = {
	"r":"region","l":"relic","n":"node","h":"challenge","b":"bounty","c":"card",
	"s":"skip","p":"camp","$":"buy","k":"deck","e":"event","t":"stamp",
	"a":"talent","d":"dock","f":"freight","v":"receive","x":"leave"
}
const A1 = "r0 l37 / n1 e1 / n1 e0 l12 / n0 !ba2C.ea c0 / n1 l15 / n1 p1 k10 / n1 !<Addb.a v1 / n1 e1 k3 / n0 h2 !Baa3b.b2a.ab2b.ec.a c1 l11 t0 k11 a1"
const C1 = "r1 l43 / n1 f1 / n0 !bcB.aba<2.a v0 k3 / n1 e1 / n0 !addd1a.2 c2 / n0 p1 k9 / n1 !cdA1.b3cc. b0 s / n1 e2 k5 / n0 h2 !dacB.aac1.bee3c.abd1.2bd. c2 l15 t1 k3 a1"
const C2 = "r2 / n1 e0 l11 / n1 e1 l44 / n1 f1 / n0 !ee2a.2d c1 / n1 !Bab2.beb1.c3. v1 / n1 e0 / n0 $1 $2 k3 x / n0 h2 !eAc2bc.bba2.cd2beb.c2a.f2d c0 l47 t1 k0 a1"
const ROUTES = {
	"A": {
		"name":"三封回信","start":[0,0,111],"seas":[0,2,4],"foes":[1,2,11,20,8,105,24,25,15],
		"summary":[9,0,24,53,14,6,8,82,82,72,13,11,8,5,8,3],"medals":[0,2,4],"cargo":["sent","sent"],
		"combos":14,"bursts":[0,0,1,1,0,1,0,0,1],"replies":0,
		"chart":[
			A1,
			"r2 / n1 e0 l40 / n0 f0 / n1 e2 l16 / n1 $1 $2 k0 x / n0 !Aa2a.d v0 k3 / n0 p1 k4 / n1 !Ad2bb.3f c0 / n0 h2 !aAe3cd.ba.2b c2 l18 t1 k0 a1",
			"r4 / n1 f0 / n1 e2 l39 / n0 !Abc2cb.3a v0 k11 l24 / n0 !Aa2c.c c2 / n1 $1 $2 k0 $0 x / n2 e0 k11 / n2 e1 / n0 h2 !>c<b2ab.fbc.c2eb.cd t2"
		]
	},
	"B": {
		"name":"借风留盾","start":[0,1,126],"seas":[1,3,5],"foes":[35,33,19,34,103,40,41,40,106,28,27,7,47,45,110],
		"summary":[15,8,33,110,14,9,8,75,76,292,22,13,3,4,7,1],"medals":[1,5],"cargo":["dock","dock","dock"],
		"combos":33,"bursts":[1,1,0,1,1,0,1,0,2,0,0,1,1,0,2],"replies":0,
		"chart":[
			"r1 l12 / n2 !bbcE.2bdc.dca c0 b0 l2 / n1 !aacb.ac2a.ca c2 l1 / n0 !bcbc.d c0 / n1 d0 k10 / n1 e2 c1 / n1 $1 $2 k11 x / n0 !>eaB.cdbb. c1 / n0 h2 !Adca.daaeb.d c1 l40 t0 k15 a0",
			"r3 / n1 !c2aaa.a2ca.e c1 b0 l16 / n0 e2 l20 / n0 e1 l32 / n1 d0 k16 / n0 !Ba3b.aabdb c2 / n0 $1 $2 k13 x / n0 !Cbaaa.c c0 l37 / n0 h2 !Ac2cb.bb2a.bab3bgc c1 l39 t2 a0",
			"r5 / n2 !ebc b1 k19 / n1 !ecd2ce b0 c1 / n0 !ecc b1 k0 / n1 d0 k17 / n1 !cdF.dabe3bbd c2 / n0 !adaA2bc.d2d. c0 l6 / n0 l28 / n0 h2 !eab2a.ag2i.aaaabe t0"
		]
	},
	"C": {
		"name":"三段回火","start":[1,1,107],"seas":[1,2,5],"foes":[9,19,18,12,5,3,13,27,28,27,110],
		"summary":[11,0,35,94,32,7,7,28,82,161,12,7,7,5,4,5],"medals":[1,2,5],"cargo":["sent","lost","sent"],
		"combos":26,"bursts":[0,0,1,1,1,0,2,1,0,0,2],"replies":1,
		"chart":[
			C1,
			C2,
			"r5 / n0 f1 / n1 !deefb1.2bka. v1 / n1 e1 / n1 e1 k9 / n0 $1 $2 k0 $0 x / n0 !Ad1.b2f b0 c2 / n1 !Ae2b.c2ac.a2 c2 / n0 h2 !bfd2ee.be1.ab2ec.edc2.b2eb.dc2e. t1"
		]
	},
	"D": {
		"name":"靠岸开炮","start":[1,1,103],"seas":[0,3,4],"foes":[0,31,32,30,100,21,23,40,22,106,25,44,6,26,42,109],
		"summary":[16,6,48,118,43,6,9,78,78,118,20,12,2,7,7,3],"medals":[0,3],"cargo":["dock","dock"],
		"combos":32,"bursts":[0,1,0,0,2,0,1,0,1,1,1,1,0,1,0,1],"replies":1,
		"chart":[
			"r0 l44 / n1 e2 / n2 l43 / n0 !cA1a.ccc2. c1 / n0 !dcda1.c2a. c2 l42 / n0 !dc1B.2a. c1 / n1 !Baba1.e2a. c0 b0 l11 / n1 $1 $2 k11 $0 x / n0 h2 !Aaabb1.aaa1.ac.2abb. c2 l47 t0 k13 a0",
			"r3 / n1 e1 l5 / n1 !bcd2a.2.bd b1 k3 / n2 !d2c.edd2.ba2 c2 / n2 d0 k15 / n1 !e2C.ada1..d3. c2 / n1 $1 $2 k14 x / n0 !Abc2ca.bcd. b1 k3 / n0 h2 !bfAc2.dbd1.ea2ab.cd2a.a3. c1 l17 t0 k16 a0",
			"r4 / n0 !edcb2a.2b b1 k8 l46 / n1 !b2c.aaa1.d2cb.2eac c1 b0 l45 / n2 d0 k12 / n0 !bbb2.db2.2b c2 / n0 $1 $2 k3 x / n0 !Caa2.dad1.c2 c1 / n0 !eAb2adb.d1. c2 / n0 h2 !cam1.db2d.dcc1.aaa2.a t0"
		]
	},
	"E": {
		"name":"水面封声","start":[2,1,131],"seas":[0,2,5],"foes":[32,30,31,17,101,38,37,3,13,29,28,47,46,111],
		"summary":[14,7,40,128,27,6,0,76,76,150,22,12,4,6,7,2],"medals":[0,2,5],"cargo":["dock","dock","dock"],
		"combos":41,"bursts":[0,1,1,0,2,1,1,0,1,1,1,1,1,2],"replies":5,
		"chart":[
			"r0 l52 / n1 d0 k0 / n1 e1 / n0 !a1aa.abb2.b. c0 b0 l50 / n0 p1 k10 / n0 !cc1b.a>2<db.bb. c0 / n0 !aaka.dac3a.. c0 b0 l51 / n1 !mc.cd. c0 / n0 h2 !dc.cccb2ca.aaa.bc3. c2 l49 t2 a0",
			"r2 / n0 d0 k12 / n0 !eccd2l.cba3b.a. c1 / n1 e0 l53 / n0 !aa2cba.ba2a.b2. c2 b0 l11 / n1 e1 l48 / n0 !bdc2b.a. c2 / n1 $1 $2 k8 $0 x / n0 h2 !bcc2abla.bd2c.e. c0 l0 t0 k18 a0",
			"r5 / n1 e2 l9 / n1 !cca2b.bc. c1 / n0 !aaaamaba2a.. b1 k17 / n0 d0 k16 / n0 !bca2aa.db1cab.2. c1 b0 l21 / n0 $1 $2 k8 $0 x / n1 !<bdabb2aa.1ebb.2b. c2 / n0 h2 !addcb2.d1da.dd2cc.ca2aca. t1"
		]
	},
	"F": {
		"name":"入夜前","start":[2,1,141],"seas":[1,3,4],"foes":[33,19,102,21,10,22,14,42,6,109],
		"summary":[10,2,38,92,25,6,0,67,68,64,15,11,6,8,4,5],"medals":[1,3,4],"cargo":["dock","sent"],
		"combos":26,"bursts":[0,1,1,0,1,1,1,1,1,1],"replies":4,
		"chart":[
			"r1 l6 / n0 !abc.ccc.e. c0 l49 / n0 l51 / n0 e1 k8 / n1 p1 k9 / n0 d0 k0 / n0 e0 c1 / n1 !abab2.. v1 / n0 h2 !aa1aa.lac2.acc2.a. c1 l48 t2 a1",
			"r3 / n0 e1 l21 / n0 !akcdac2.1aa.. c2 / n1 f2 / n0 !bm2a.lab2.. v0 / n0 e0 l53 / n0 $1 $2 k10 $0 x / n1 !aaa3a.ac2.. c2 / n0 h2 !aac1.aa2a.ccd2.1db.ab3c.. c0 l7 t2 a1",
			"r4 / n1 !ba1a.cc2.ecc3.dcc2.d. c2 b0 l8 l52 / n0 $1 $2 k8 x / n0 !bcc2.bbaa2.. v1 / n1 $2 k3 $0 $1 x / n1 e0 k9 / n0 e2 k3 / n1 p2 k3 / n0 h2 !cd2.bac2.cbb.bad2.eda2.dac. t2"
		]
	},
	"G": {
		"name":"寄出第十张","start":[3,0,147],"seas":[0,3,5],"foes":[0,17,2,32,11,39,22,14,29,46,45,28,111],
		"summary":[13,4,30,134,17,10,9,79,79,276,18,10,4,2,6,2],"medals":[0,5],"cargo":["sent","sent","sent"],
		"combos":42,"bursts":[0,1,1,1,1,2,0,2,0,1,2,0,3],"replies":0,
		"chart":[
			"r0 l3 / n1 e1 / n0 !Cabb2dc.c b0 c0 / n0 !cacb.e c2 / n1 !baccc2.babc s / n1 f0 / n0 $1 $2 k11 x / n1 !>ddbA.ad2bb.ac3 v0 k10 c1 / n0 h2 !bdacdb2C.dc1d.acabc1d c1 l58 t1 k8 a0",
			"r3 / n1 e0 l7 / n1 f0 / n0 e2 l13 / n0 !dbcb2A.aa3ab.abca. v0 k12 c0 / n1 p1 k0 / n0 !aCba.ad b1 k8 / n1 l25 / n0 h2 !adaEbb2ba.e3dacc.aaa c2 l59 t0 k13 a1",
			"r5 / n1 e2 l1 / n1 !agae1. c2 / n0 f0 / n0 !<aad1dBabgf.a3bbd. v0 k14 c2 / n0 l55 / n1 !baAa.ddd1ebccdada.d c2 l11 / n0 !Acbgacc. c1 / n0 h2 !ebc1cbcabbab.3cgiababb.bb. t1"
		]
	},
	"H": {
		"name":"折帆集的账","start":[3,1,157],"seas":[1,2,4],"foes":[4,19,103,36,3,104,24,43,109],
		"summary":[9,2,38,211,22,10,0,57,57,163,14,12,8,3,7,3],"medals":[1,2,4],"cargo":["dock","dock"],
		"combos":68,"bursts":[1,1,3,1,1,4,1,3,7],"replies":0,
		"chart":[
			"r1 l0 / n1 e2 / n1 e1 c2 / n0 e1 l55 / n0 b0 l24 / n0 !abaaa.dbad. v1 / n1 p1 k10 / n0 !ebaa.babbe b0 c1 / n0 h2 !babc1ad.ae3eacda.cbbbaa2.dca3.abbadb c0 l20 t2 a1",
			"r2 / n1 e2 l57 / n1 e1 k12 / n1 e1 k11 / n0 d0 k0 / n0 !ecca.baa.edcba1e.bad3a c1 l10 / n0 !adca.bdbc v1 / n0 $1 $2 k8 $0 x / n0 h2 !babc2dccaa.ba3ba.dbaa2c.ab3ab.abece2.db3cc.ae c0 l13 t1 k8 a0",
			"r4 / n1 b0 l16 / n1 d0 k13 / n1 e1 k11 / n1 e0 l3 / n0 !abecccad2cabca.a3cc. v1 l58 / n1 p2 k5 / n1 !cbba1caaadcaba.bc3bcca.abaeab.da c1 l5 / n0 h2 !baacddggeeabaa.acc2cca.d1cdeaaa.aac3ada.cbbdbb.bccc2cc.abaa3ba.babebb.aaab1d.cb t0"
		]
	},
	"I": {
		"name":"法庭留能","start":[0,0,111],"seas":[0,3,5],"foes":[1,2,11,23,22,107,28,7,110],
		"summary":[9,0,21,52,12,6,6,87,90,127,13,11,8,4,8,2],"medals":[0,3,5],"cargo":["sent","sent"],
		"combos":14,"bursts":[0,0,1,1,0,1,0,0,1],"replies":5,
		"chart":[
			A1,
			"r3 / n1 e0 l40 / n0 f0 / n1 e2 l16 / n1 $1 $2 k4 x / n0 !Aab2c.pa v0 k5 / n0 p1 k8 / n1 !c2dk. c1 / n0 h2 !Bb2c.l2b.cd2am c0 l5 t1 k0 a1",
			"r5 / n0 f0 / n1 !ad3ba b1 k0 / n1 e2 l20 / n0 !Ad3d.ea. v0 k11 / n1 e2 c1 / n0 e1 l39 / n0 $1 $2 k12 x / n0 h2 !bcd2a.bbc.na t2"
		]
	},
	"J": {
		"name":"止住日蚀","start":[1,1,107],"seas":[1,2,4],"foes":[9,19,18,12,5,3,13,24,25,24,108],
		"summary":[11,0,34,83,30,7,7,74,74,148,12,8,7,5,5,5],"medals":[1,2,4],"cargo":["sent","lost","sent"],
		"combos":23,"bursts":[0,0,1,1,1,0,2,1,0,0,1],"replies":0,
		"chart":[
			C1,
			C2,
			"r4 / n0 f1 / n1 !abbc2.bc1.a2 v0 k0 l3 / n1 e1 / n1 e1 k8 / n0 $1 $2 k6 $0 x / n0 !A1e.ac1.a2. b0 c0 / n1 !Bdd1.ec2 c1 / n0 h2 !abca1.ad2a.bdd1.c t1"
		]
	},
	"K": {
		"name":"夜闯龙门","start":[3,4,157],"seas":[1,3,5],"foes":[4,19,103,39,21,106,45,28,47,16],
		"summary":[10,3,39,221,23,9,0,61,65,105,16,12,8,4,6,2],"medals":[1,3,5],"cargo":["dock","dock"],
		"combos":69,"bursts":[1,1,2,3,1,3,3,2,3,4],"replies":3,
		"chart":[
			"r1 l0 / n1 e2 / n1 e1 c2 / n0 e1 l55 / n0 b0 l24 / n0 !abaaa.dbbd2ac.cb v1 / n1 p1 k10 / n0 !ebaa.babbe b0 c1 / n0 h2 !babc1ad.aec3da.aaa.bdb1c.abcad c0 l20 t2 a1",
			"r3 / n1 e2 l57 / n1 e0 l25 / n1 e1 k12 / n0 d0 k11 / n0 !ccbca1bbca.da3adac.bcfc.ebbb c1 l58 / n0 !abcc1acddf v1 / n0 $1 $2 k13 x / n0 h2 !bbbb.daa2ceecdba.b3eec.aaba1f.aab3ba.fba c1 l54 t1 k8 a0",
			"r5 / n0 e2 c2 / n1 e0 k13 / n1 !bbacb1chdbedcc.bkaba3.deeaa2.abab c1 b0 l59 / n0 d0 k14 / n1 !caba.cdabcb.ddebcbbaaaa.ded v1 / n1 !adcba2edbbabcdba.bbaak3aa.aacd2.a c0 b0 l7 / n0 $1 $2 k8 x / n0 h2 !>cdcb<cbbb2bcdaba.3deb.2ccaa.ca3gcd.kbcc2b.eabd3. t0"
		]
	}
}

# 所有正线用过回函的战斗。到第一次回函为止操作完全相同，此后只用普通牌面和战技。
# 记录战斗种子、余血、回合、出牌、反制。每条路线按实际摸到的牌继续。
const STANDARD = {
	"C 3.2":["deefb1.2bab.",[321368654,82,2,8,0]],
	"D 3.8":["cac1.2abc.ce2adb.b2.",[2027067336,78,4,12,0]],
	"E 1.6":["aaaa.cab3.c.",[1403981690,64,3,8,0]],
	"E 1.7":["cc.dbb.",[1593426167,64,2,5,0]],
	"E 2.2":["eccd2bc.eb2.",[878167816,68,2,8,0]],
	"E 2.8":["bcc2abba.ac2aba.bb2.",[460830866,68,3,14,2]],
	"E 3.3":["aaaac2caaa.2.",[188423212,76,2,9,0]],
	"F 1.8":["aa1aa.bac2.ada2.a.",[1967911685,52,4,11,1]],
	"F 2.2":["aacd1e.de2",[581669864,64,2,7,0]],
	"F 2.4":["bc1d.bc2..",[1078549353,64,3,5,0]],
	"I 2.5":["Aab2c.f",[1388231921,82,2,4,0]],
	"I 2.7":["c2da",[476310554,82,1,3,0]],
	"I 2.8":["Bb2c.bb.bba",[677851107,82,3,7,2]],
	"I 3.8":["bcd2a.bbc.dfb",[1881638380,89,3,10,2]],
	"K 3.3":["bbacb1chdbedcc.baaba3.dc1afd.abe3",[960476889,60,4,26,0]],
	"K 3.6":["adcba2edbbabcdba.bbaaa2.3gefdac.acac",[817754078,59,4,30,0]],
	"K 3.8":[">cdcb<cbbb2bcdaba.3deb.2ccaa.ca3gcd.abc2cb.eabd.",[474277020,60,6,35,3]]
}

# 六海渡口与部位各一组。记录余血、回合、出牌、反制、阶段和每个目标的余血。
const FORKS = {
	"A 1.6":["先破螺甲","Addb.ab",[75,2,5,0,1,[0,0]]],
	"A 1.8":["先钳后槌",">Baa<3b.b2a.ac2c.ec.a",[78,5,11,2,2,[0,0,0]]],
	"A 3.8":["直攻鲸身","bb2ae.ea3c.eb",[82,3,9,0,2,[0,22,19]]],
	"B 1.7":["直攻旗鲨","eaB.cdbb.d",[68,3,7,0,1,[0,0,0]]],
	"B 2.5":["先打攻位",">Ba3b.aabdbb",[52,2,8,0,1,[0,0,0]]],
	"C 1.8":["先冠后翼",">daB1a<.ada1.b3eac.ad2c",[72,4,13,2,2,[0,0,0]]],
	"C 2.8":["先青后红",">eAc2<bc.dca2.b2aba.dfe2.fcd2.f2c",[74,6,19,4,2,[0,0,0]]],
	"D 3.7":["先打夺光",">eAb2adb.d1.2",[78,3,6,0,1,[0,0,0]]],
	"E 2.2":["先切续线","<eccd2l.cba3b.a.",[66,3,10,0,1,[0,0,0]]],
	"F 2.8":["先针后摆",">aac1.aa<2a.ccd2.1db.abc2.b.",[68,6,15,5,2,[0,0,0]]],
	"G 3.4":["直攻剑客","aad1dBabgf.a3bbd.acc",[79,3,15,0,1,[0,0,0]]],
	"K 3.8":["直攻天海龙","cdcbcaca2ddabaab.eb3ee.dbaee.ba.bba2abb.bka3cac.daaf",[51,7,42,2,2,[0,33,29]]]
}

# 在指定泊位执行原指令前，另存一份实走取牌支线，直至指定的战斗获胜。
# 指令、目标能力、改走的路径、战斗序列、预期战斗种子和余血／回合／出牌。
const STUDIES = {
	"A 2.3":[
		["e2","0_66","e1 z2 c2 n1 x n0","bec.eda",[1593371738,82,2,6]],
		["e2","0_69","e1 c0 n1 x n0","bd2ac.ad",[1041943618,82,2,6]]
	],
	"B 3.2":[
		["c1","0_64","z2 c2 n0","cae2bc.eaa",[1164696857,76,2,8]],
		["c1","0_67","z0 c0 n0","cfa.2db",[1164696857,76,2,5]]
	],
	"C 2.2":[
		["e1","1_65","e2 z0 c0 n1 f1 n0","ccdc1.eb2a.fd.",[2004639511,74,3,9]]
	],
	"C 3.3":[
		["e1","1_64","e0 c2 n1 e1 k9 n0 x n0","bf2c.cb2.ab",[1406086470,82,3,7]]
	],
	"D 3.4":[
		["c2","1_66","c1 n0 x n0","ad1.b2d.",[1147653551,78,2,4]],
		["c2","1_66","c1 n0 x n0 !ad1.cd2. c1 n0 !beca2.1aec. c0 n0 h2","cd2baa.da2c.2aee.cd1f.d3a.",[2027067336,76,5,16]]
	],
	"E 2.5":[
		["e1","2_64","e0 c1 n0","cdl1.aa.ed2ab.",[529153173,60,3,9]]
	],
	"E 3.3":[
		["b1","2_68","b0 z1 c1 n0 d2 n0","dacb2.cl2acaa.b1.",[599449584,76,3,11]]
	],
	"G 3.6":[
		["c2","3_68","z2 c2 l57 n0","ccccb.b1f.",[1768521359,79,2,7]]
	],
	"H 2.8":[
		["c0","3_65","c1 l13 t1 k8 a0 r4 n1 b0 l16 n1 d0 k11 n1 e0 c0 n1 e1 n0","ab1ch",[1155453836,63,1,4]]
	],
	"H 3.3":[
		["e1","3_65","e0 c0 n1 e1 n0","afc1bccbbccaccb.b3bb",[1155453836,63,2,17]]
	],
	"I 3.6":[
		["e1","0_65","e2 c2 n0 x n0 h2","bcdb2aaa.a2ed.ca",[16979156,90,3,12]]
	],
	"J 3.7":[
		["n1","1_68","n0 $0 x n0 h2","bbl1.dd1.2aca.d2a.f2c",[1799072149,74,5,12]]
	],
	"K 3.3":[
		["c1","3_67","c0 b0 l59 n0 d0 k14 n1","abbaaa.aaaaa.dbe2edaeabaa.ac3.",[1128035654,65,4,24]]
	]
}
# 同走 G 的种子。第二站换不同的牌，重寄并升级同编号能力，各打完首章。
const MIRROR = {
	2:["2_65","r0 l3 / n1 e1 / n0 !bbcac.b. b0 c0 / n0 !caa2.a. c2 / n2 e2 z0 c0 / n1 f0 / n1 p1 k12 / n1 !bcA.aaac.cd.d. v0 k10 c1 / n0 h2 !Abcb.aba.abd2.e. c2 l1 t1 k8 a0"],
	0:["0_65","r0 l3 / n1 e1 / n0 !aaa.ca b0 c1 / n0 !cc.da c2 / n2 e2 z0 c0 / n1 f0 / n1 p1 k12 / n1 !bcA.aaka.aaa v0 k10 c0 / n0 h2 !Abc1b.bca.ddc c1 l1 t1 k8 a0"]
}
const WAVE_C = "bfd2ee.be1.d2abd.d2ee.d2eb.ca2e"

var squads = [0,0]
var leader_first = {}
var broken_parts = {}
var squad_seas = {}
var part_seas = {}
var book = Book.new()
var trace = false
var checks = 0
var faults = 0
var location = ""
var covered = {}
var phase_two = {}
var commissioned = {}
var advance = {}
var events = {}
var limits = {}
var current = ""
var totals = {}
var played = []
var installed = {}
var marks = {}
var end_effects = {}
var sea_routes = {}
var correct_guess = false
var observed_reply = 0
var extra = {}
var replies = {}
var floor_checks = {}
var primary_plays = 0
var boss_count = 0
var medals = 0
var counter_tests = 0
var pressure_checks = {}
var pace = {"encounters":0,"bursts":0,"combos":0,"first":0,"double":0,"charged":0}

func _initialize():
	var selected = OS.get_cmdline_user_args()
	trace = "--trace" in selected
	if trace:selected.remove_at(selected.find("--trace"))
	var full = selected.is_empty()
	if full:
		selected = PackedStringArray(ROUTES.keys())
		selected.append("M")
	for key in selected:
		if key=="M":
			current=key
			for hero in MIRROR:_mirror(hero)
		elif _check(ROUTES.has(key),"无此路线 "+key):
			current = key
			_sail(ROUTES[key])
	if full:
		for id in book.enemy_ids():
			_check(id in covered, "未遇见"+book.enemy(id).name)
			if book.is_boss(id):
				_check(id in phase_two, "未到第二阶段 "+book.enemy(id).name)
				_check(id in commissioned, "缺少成功委托 "+book.enemy(id).name)
		_check(advance.size()==16,"进阶覆盖不足")
		_check(events.size()==27 and counter_tests==5,"奇遇或五组招式对照不足")
		_check(limits.has("B") and limits.has("G"),"缺少两位角色自然满手复测")
		for hero in 4:
			_check(replies.get(hero,0)>0,"缺少角色回函实战")
			for number in range(64,72):
				var id="%d_%d"%[hero,number]
				_check(id in installed or id in extra,"未在真实旅程中打出 "+book.card(id).name)
		_check(installed.size()==17 and primary_plays==126 and extra.size()==15,"新能力牌取样发生变化")
		_check(floor_checks.has(2) and floor_checks.has(3) and floor_checks.has("lock"),"缺少连续回函或扣血门槛试验")
		_check(observed_reply==STANDARD.size(),"回函对照覆盖不足")
		_check(sea_routes.size()==8,"缺少海图组合")
		_check(boss_count==33 and medals==30,"航程首领或实收委托总数异常")
		_check(marks.size()==28 and end_effects.size()==3 and correct_guess,"能力生效、轮末结算或赊月钱对照不足")
		for point in ["龙骨钉","第五张","集戳","旅人","清星","第五轮","第六轮"]:
			_check(point in pressure_checks,"未走到难度对照 "+point)
		print("能力变化  轮中标记 %d 种  轮末核对 %d 种  赊月钱猜中不额外送筹  回函同档 %d 场"%[marks.size(),end_effects.size(),observed_reply])
		print("能力  正线 %d 种、%d 次  支线补足 %d 种  回函 %s  招式对照 %d 组"%[
			installed.size(),primary_plays,extra.size(),str(replies),counter_tests])
		_check(squads==[21,12],"每条主线应有三个渡口")
		_check(squad_seas.size()==6 and part_seas.size()==6,"缺少整片海的目标对照")
		_check(broken_parts.size()==12 and leader_first.size()==27,"部位或先倒领队未覆盖")
		print("渡口  双敌 %d  三敌 %d  领队先倒仍须作战 %d 场  已拆部位 %d"%[
			squads[0],squads[1],leader_first.size(),broken_parts.size()])
		print("覆盖  敌人 %d  首领第二阶段 %d  首领委托 %d  进阶 %d  奇遇 %d"%[
			covered.size(),phase_two.size(),commissioned.size(),advance.size(),events.size()])
	print("正线  首领战 %d 场  委托达成 %d 次"%[boss_count,medals])
	print("正线  %d 场  %d 次连招  %d 次潮汐  %d 场触发  其中 %d 次在首轮  同轮第二次触发 %d 次"%[
		pace.encounters,pace.combos,pace.bursts,pace.charged,pace.first,pace.double])
	print("level_review  %d 项核对  %d 项失败"%[checks,faults])
	quit(1 if faults else 0)

func _check(condition:bool, reason:String) -> bool:
	checks += 1
	if not condition:
		faults += 1
		push_error("%s %s   %s" % [current, location, reason])
	return condition

# 经与本机存档相同的 JSON 编解码，从合法存档恢复。各对照分支不污染原行程。
func _clone_voyage(v):
	var clone = Voyage.new()
	if not _check(clone.load_data(JSON.parse_string(JSON.stringify(v.save_data()))), "航程读档失败"):
		return null
	_check(clone.info()==v.info(), "读档后当前选项改变")
	_check([clone.d.tide,clone.d.bursts,clone.d.combo_count]==[v.d.tide,v.d.bursts,v.d.combo_count],"读档改变潮汐进度")
	return clone

func _sail(route:Dictionary):
	var v = Voyage.new()
	var logbook = {}
	var alternate_entry = []
	var config = route.start
	v._start_chart(config[0],config[1],config[2],config[1]==4)
	totals = {"max_hand":0,"arts":0,"replies":0,"blocked":0,"low":v.d.hp,"stops":0,"choices":0,"battle_moves":0,"longest":0,"loss":0}
	played = []
	print("\n%s %s  %s  种子 %d"%[current,route.name,book.hero(config[0]).name,config[2]])
	for leg in 3:
		var stations = route.chart[leg].split("/")
		if not _check(stations.size()==9,"缺少泊位"):return
		for stop in stations.size():
			location = "%d.%d"%[leg+1,stop]
			var stage = "region" if stop==0 else "map"
			if not _check(v.d.stage==stage and v.d.chapter==leg+1, "海图进度不符"):return
			if stop:
				totals.stops += 1
				if not _check(v.d.floor==stop-1, "站次不符"):return
			v = _clone_voyage(v)
			if v==null:return
			if current=="H" and location=="1.6":_peek(v)
			var before = faults
			for token in stations[stop].split(" ",false):
				if token.begins_with("!"):
					var id = v.info().get("enemy",-1)
					if not _check(v.d.stage=="battle" and played.size()<route.foes.size() and route.foes[played.size()]==id, "遭遇与剧本不符 "+str(id)):return
					if current=="C" and location=="3.7":
						alternate_entry=_spend_at_seventh(v)
					if current=="C" and location=="3.8":
						_check(_boss_entry(v)==alternate_entry and v.d.tide==2,"两条分支的首领开场条件不同")
					_before_duel(v,current+" "+location,token.substr(1))
					var result = _duel(v,token.substr(1),true)
					if result.is_empty() or not _check(result.outcome=="win","主线战斗失败"):return
					var previous_bursts=v.d.bursts
					if not _check(v.finish_battle(result),"航程未接受战斗结果"):return
					_check_commission(v,id,result)
					_check(previous_bursts+result.tide_bursts==v.d.bursts and v.d.tide==result.tide,"战后进度错误")
					_check(v.d.combo_count==v.d.bursts*3+v.d.tide,"已结算的连招与潮汐进度不一致")
					_check(result.tide_bursts==route.bursts[played.size()-1],"单场潮汐次数改变 "+str(result.tide_bursts))
					totals.battle_moves+=token.length()-1
					if current=="A" and id==1:_peek(v)
					if current=="A" and id==20:
						_check(v.d.hp==75 and v.d.cargo_log==["sent"] and v.d.mail_id=="0_02","渡口寄牌没有兑现")
					if book.is_boss(id):
						boss_count+=1
						_check(result.phase==2,"正线首领未进入第二阶段")
						var receipt = Registry.award(logbook,config[0],v.d.map_id,id)
						_check(receipt.get("cards",[]).size()==2 and receipt.get("relic",-1)>=60,"首通奖励不完整")
						_check(Registry.award(logbook,config[0],v.d.map_id,id).is_empty(),"首通奖励重复")
						_check(v.d.unlocks=={"seas":[],"bosses":[]},"局内提前改变下一局奖池")
						if v.d.map_id in v.d.medals:
							commissioned[id]=true
							medals+=1
				else:
					_before_choice(v,token)
					if not _choose(v,token,true):return
					totals.choices+=1
				if faults>before:return
				totals.low=mini(totals.low,v.d.hp)
	var d = v.d
	_check(d.combo_count==route.combos and played.size()==route.bursts.size(),"旅程连招基线变化")
	pace.combos+=d.combo_count
	pace.bursts+=d.bursts
	pace.encounters+=d.wins
	print("  全程连招 %d，潮汐触发 %d 次，收官余 %d 格"%[d.combo_count,d.bursts,d.tide])
	var summary = [d.wins,d.elites,d.turns,d.plays,totals.arts,totals.max_hand,d.mail_count,d.hp,d.max_hp,d.gold,d.deck.size(),d.relics.size(),d.seen_events.size(),d.purchase_count,d.upgrades,d.erasures]
	_check(d.stage=="ending" and v.info().get("won",false) and totals.stops==24 and d.floor==8,"未完整走完 24 站")
	sea_routes[d.history]=true
	_check(d.history==route.seas and played==route.foes,"海图或交手名单改变")
	_check(d.medals==route.medals and d.cargo_log==route.cargo,"委托或托运结果改变")
	_check(totals.replies==route.replies,"回函总次数与路线不符")
	_check(summary==route.summary,"数值变化 预期 %s 观察 %s"%[str(route.summary),str(summary)])
	_check(d.letters.size()==3 and d.talent>=0 and d.awakening>=0,"遗漏寄信或进阶")
	_check(totals.blocked==0,"有轮初无可支付手牌的情况")
	_check(Registry.snapshot(logbook,config[0]).seas==d.history,"首通记录未带到档案")
	for id in d.seen_events:
		events[id]=true
	if current=="A":
		_check(d.light and d.ship==["红帆","夜灯"],"灯鱼或托运旅程改变")
		_check(d.mail_count>=3 and (d.light or not d.ship.is_empty()),"航程缺少寄牌或援助")
		_check(d.letters==["归岸","放海","守灯"] and Registry.story_complete(d) and not Registry.completed(d),"旧航程应满足线索但不能打开终幕")
		_check(Registry.delivered([0,1,0]) and not Registry.delivered([1,0,2]),"末封信移戳规则改变")
	if current=="G":
		_check(d.ship==["船桅","红帆","夜灯"] and not Registry.completed(d),"三次托运不应替代三种印章")
	if current=="H":
		_check(not Registry.completed(d),"三枚异戳不足以独立触发真结局")
	print("%s  %s  %d 战（%d 精英）  %d 轮  %d 牌  %d 次战技  %d 次寄牌  余 %d/%d 血、%d 贝"%[
		current,v.info().title,d.wins,d.elites,d.turns,d.plays,totals.arts,d.mail_count,d.hp,d.max_hp,d.gold])
	print("  回函 %d 次"%totals.replies)
	print("  手牌峰值 %d  轮初无可支付牌 %d  最低生命 %d  单轮最多出牌 %d  共 %d 次操作  累计净战损 %d"%[
		totals.max_hand,totals.blocked,totals.low,totals.longest,totals.choices+totals.battle_moves,totals.loss])

func _choose(v,token:String,record:bool)->bool:
	var arg = -1 if token.length()==1 else token.substr(1).to_int()
	var page=v.info()
	if token[0]=="z":
		if not _check(page.kind=="card" and arg in range(3),"重寄选项错误"):return false
		var old=page.options[arg].card
		if not _check(v.scout_cards(arg),"退回重寄失败"):return false
		var replacement=v.info().options[arg].card
		_check(old!=replacement and book.card(old).rank==book.card(replacement).rank,"重寄未维持稀有度")
		_check(not v.scout_cards(arg),"同章重复重寄")
		if trace:print("    退回重寄  %s → %s"%[book.card(old).name,book.card(replacement).name])
		return true
	if not _check(token[0] in COMMANDS,"无法识别指令 "+token):return false
	var action = "voy_"+COMMANDS[token[0]]
	for item in page.options:
		if item.action!=action or item.arg!=arg or not item.enabled:continue
		if trace:
			print("%s  %s  →  %s  %s  （%d 血，%d 贝）"%[location if record else "    对照",page.title,item.label,item.desc,v.d.hp,v.d.gold])
		if record and action=="voy_talent":
			advance[[v.d.hero,v.d.chapter,arg]]=true
		return _check(v.act(action,arg),"游戏拒绝 "+token)
	return _check(false,"无可用指令 "+token+"，当前为 "+page.title)

# 对照只改变本次决策，之后分别按实际手牌继续。相同战斗种子不等于删牌后仍有相同手牌。
func _pair(v,description:String,travel:String,actions:String,expected:Array):
	if trace:print("    同档分支  ",description)
	var original = v.save_data()
	var branch = _clone_voyage(v)
	if branch==null:return
	for token in travel.split(" ",false):
		if not _choose(branch,token,false):return
	var p=branch.info()
	if not _check(branch.d.stage=="battle","对照没有进入战斗"):return
	if p.enemy==104 and current=="H":
		_check(original.gold==218 and branch.d.gold==(122 if travel.begins_with("$1") else 171),"妆面摊价格或委托押金改变")
	if p.enemy==13 and current=="C":
		_check(branch.d.gold==119 and branch.d.hp==74,"删牌对照的生命或邮贝不等")
	var result=_duel(branch,actions,false)
	if result.is_empty():return
	var zone=branch.d.map_id
	var actual=[p.battle_seed,result.hp,result.turn,result.plays,result[Tide.QUESTS[zone].field]]
	print("  同档 · %s  %s  %d 血  %d 轮  %d 牌  %d 次战技  %d 次反制"%[
		description,p.title,result.hp,result.turn,result.plays,result.art_count,actual[4]])
	_check(actual==expected,description+" 实测 "+str(actual))
	_check(branch.finish_battle(result),"对照结算失败")
	_check_commission(branch,p.enemy,result)
	_check((result.outcome=="lose")==(expected[1]==0),"分岔胜负错误")
	if expected[1]==0:
		_check(branch.d.stage=="ending" and not branch.info().won and not Registry.completed(branch.d),"战败必须终止航程")
		branch._start_chart(original.hero,original.difficulty,original.seed_value)
		_check(branch.d.wins==0 and branch.d.tide==0 and branch.d.bursts==0 and branch.d.hp==branch.d.max_hp and branch.d.letters.is_empty() and branch.d.relics.is_empty(),"失败重开残留上局状态")
	elif p.enemy==20:
		_check(branch.d.hp==69 and branch.d.cargo_log==["lost"] and branch.d.mail_id=="","托运失约扣血或状态不符")
	_check(v.save_data()==original,"分岔污染原存档")

func _check_commission(v,enemy:int,result:Dictionary):
	if not book.is_boss(enemy):return
	var area=v.d.map_id
	var ticket=Tide.QUESTS[area]
	var earned=result.outcome=="win" and result[ticket.field]>=ticket.goal
	_check((area in v.d.medals)==earned,"反制次数与实收委托不符 "+book.enemy(enemy).name)

func _before_duel(v,tag:String,actions:String):
	if tag in FORKS:
		_test_fork(v,FORKS[tag])
	var first=-1
	for index in actions.length():
		if actions[index] in REPLY:
			first=index
			break
	_check((first>=0)==(tag in STANDARD),"回函场次缺少普通牌面对照")
	if first>=0 and tag in STANDARD:
		var sample=STANDARD[tag]
		var opening=actions.left(first)+HAND[REPLY.find(actions[first])]
		_check(sample[0].begins_with(opening) and not Array(sample[0].split("")).any(func(c):return c in REPLY),"普通牌面对照未复现回函前的相同操作")
		observed_reply+=1
		_pair(v,"沿用普通牌面","",sample[0],sample[1])
	match tag:
		"A 2.5":
			_pair(v,"渡口不寄","","b2b.d",[1263337603,75,2,3,0])
		"A 3.8":
			_pair(v,"直攻但等一次吞星","","bb2ae.ce.cd3de.ee",[531823123,82,4,12,1])
		"B 3.8":
			_pair(v,"先扇后箭，打出第十张","","eab2a.hj3e.caadbda",[1695390374,75,3,14,1])
		"C 2.8":
			_pair(v,"弃守试回函，三血压至一血","","..Ek.o.",[893514789,0,4,2,1])
			_pair(v,"弃守试回函，两血只能普通打出","","...f.",[893514789,0,4,1,1])
		"C 3.8":
			_pair(v,"留两格潮汐，第三轮先抛锚","",WAVE_C+".",[766935541,43,6,20,6])
			# 前五轮与正线相同。先值夜集星邮，摸到断龙骨+和抛锚+之后，再决定急救收尾。
			_pair(v,"第六轮先值夜，急救留盾给断龙骨+","","bfd2ee.be1.ab2ec.edc2.b2eb.abf3e",[766935541,62,6,21,5])
		"D 3.4":
			_pair(v,"集戳前先开炮，留 3 舱触发灯船引","","bb2b.db2.2",[368134798,78,3,5,0])
		"E 3.7":
			_pair(v,"萤灯渡后用回函得烬，再打普通点梦","","<bdabb2aa.1ckb.ag2.",[1278670496,76,3,12,0])
		"F 3.8":
			_pair(v,"保留梦种至自然破裂","","cd2.bac.cced.add.eb.",[1538881008,68,5,14,1])
		"G 3.7":
			_pair(v,"不先寄盾，寄第十张","","cbhJe.",[711222931,73,1,4,0])
		"K 3.8":
			_pair(v,"优先绕开逆鳞","","cdcbcaca2ddabaab.eb3ee.dabe.ab.eb.akab.ad2bkc",[474277020,37,7,36,3])

func _before_choice(v,token:String):
	var tag=current+" "+location
	for study in STUDIES.get(tag,[]):
		if study[0]==token:_study(v,study)
	match tag:
		"C 2.7":
			if token=="k3":
				_pair(v,"删稳舵，封存战技","k3 x n0 h2","eAcbc.dca.bfabb.bb.fba.dbc.fbd.aa",[893514789,17,8,25,4])
				_pair(v,"删破浪锚，封存战技","k0 x n0 h2","Adad.abcb.eed.eae.ad",[893514789,74,5,15,4])
				_pair(v,"删破浪锚，启用战技","k0 x n0 h2","Adad1.fab1.2fe.",[893514789,57,3,8,3])
		"H 2.7":
			if token=="$1":
				_pair(v,"仅买折纸灯船","$1 x n0 h2","cbac1daba.aa3ab.ba2ba.dbd3da.cebe",[1692386192,51,5,25,5])
				_pair(v,"仅删猫爪剪影","$2 k8 x n0 h2","abcb.aca1adccbd.bcabba3.beab2.dbc3ab.de",[1692386192,53,6,30,5])
		"K 3.6":
			if token=="c0":
				_pair(v,"将鲤落满城换成第二张九命神君","c2 b0 l7 n0 $1 $2 k8 x n0 h2",">bccbaac2gd<bbaaaba.a1faea.ce3aaba.ceaaabb.cda2abaa.3aaaeca.bbaaaa.dbab2ba.3abaaab.bb1aeb.aaaa3ba.c1g",[474277020,65,12,78,3])

# 从真实奖励、重寄或商店获得指定卡，并验证其能力图标，排除寄牌造成的假阳性。
func _stacks(w:Dictionary,id:String)->int:
	for active in w.powers:
		if active.id.trim_suffix("+")==id:return active.stacks
	return 0

func _copies(deck:Array,id:String)->int:
	return deck.count(id)+deck.count(id+"+")

func _study(v,study:Array):
	var original=v.save_data()
	var branch=_clone_voyage(v)
	if branch==null:return
	var id=study[1]
	if trace:print("    取牌分支  ",book.card(id).name)
	for token in study[2].split(" ",false):
		if token.begins_with("!"):
			if not _check(branch.d.stage=="battle","能力支线缺少中途战斗"):return
			var mid=_duel(branch,token.substr(1),false)
			if mid.is_empty() or not _check(mid.outcome=="win" and branch.finish_battle(mid),"能力支线中途战败"):return
		elif not _choose(branch,token,false):return
	if not _check(branch.d.stage=="battle" and _copies(branch.d.deck,id)==_copies(v.d.deck,id)+1,"没有获得指定能力 "+id):return
	var p=branch.info()
	var result=_duel(branch,study[3],false)
	if result.is_empty():return
	var observed=[p.battle_seed,result.hp,result.turn,result.plays]
	_check(observed==study[4],"能力对照结果变化 "+id+" "+str(observed))
	_check(_stacks(result,id)>0 and result.outcome=="win" and branch.finish_battle(result),"能力未实际装上或战斗未获胜 "+id)
	_check_commission(branch,p.enemy,result)
	_check(v.save_data()==original,"能力对照污染原存档")
	extra[id]=true
	print("  同档 · %s  取得并打出%s  %s  %d 轮  %d 牌"%[location,book.card(id).name,p.title,result.turn,result.plays])

func _mirror(hero:int):
	var v=Voyage.new()
	var id=MIRROR[hero][0]
	v._start_chart(hero,0,147)
	print("\nM  %s走橘九的首章  种子 147"%book.hero(hero).name)
	var rows=MIRROR[hero][1].split("/")
	for stop in rows.size():
		location="1.%d"%stop
		if stop>0 and not _check(v.d.stage=="map" and v.d.floor==stop-1,"补充首章错位"):return
		v=_clone_voyage(v)
		if v==null:return
		for token in rows[stop].split(" ",false):
			if not token.begins_with("!"):
				if not _choose(v,token,false):return
				continue
			if not _check(v.d.stage=="battle","补充路线未进战斗"):return
			var result=_duel(v,token.substr(1),false)
			if result.is_empty() or not _check(result.outcome=="win" and v.finish_battle(result),"补充路线未获胜"):return
			_check_commission(v,result.enemy,result)
			if stop>=7:
				_check(id+"+" in v.d.deck and _stacks(result,id)==1,"重寄的能力未升级或未安装")
				extra[id]=true
	_check(v.d.stage=="region" and v.d.chapter==2 and v.d.wins==4 and v.d.medals==[0] and v.d.cargo_log==["sent"],"补充首章未收尾")
	print("  %s  退回重寄取得，重写后用于闯关和铜钟蟹神"%book.card(id).name)

func _duel(v,sequence:String,record:bool)->Dictionary:
	var p=v.info()
	var f=Fight.new()
	f.start(v.d,p.enemy,p.elite,p.battle_seed)
	var open=f.view()
	if trace:print("    %s  %s  战斗种子 %d"%["正线" if record else "对照",p.title,p.battle_seed])
	if trace and not open.targets.is_empty():
		var target_list=open.targets.map(func(t):return "%s（%d 血，%s）"%[t.name,t.hp,t.intent])
		print("    开场  "," / ".join(target_list))
	_check(open.tide==v.d.tide and open.tide_bursts==0 and open.tide_max==3,"潮汐跨战保留或本场计数错误")
	var high_mark=open.energy
	_check(open.energy_capacity==high_mark,"开局能量与能量环格数不符")
	var last_wave=0
	if v.d.mail_id!="":
		_check(open.energy>=4,"上一战寄件没有回能")
		if v.d.mail_id in v.d.deck:
			_check(open.delivered.trim_suffix("+")==v.d.mail_id.trim_suffix("+"),"在途卡被错误替换")
	if open.base_enemy>=15:
		_check(not open.can_mail and not f.mail(0),"终战错误允许寄牌")
	if open.delivered!="":
		_check(open.hand[0]==open.delivered and open.energy>=4, "寄件未进入首张手牌或没有回能")
	_check(open.powers.is_empty() and not open.reply_used,"新战斗残留上战能力或回函")
	_check_party(v,p,open,record)
	if record:
		played.append(p.enemy)
		covered[p.enemy]=true
	var last_turn=0
	for i in sequence.length():
		var key=sequence[i]
		var w=f.view()
		if not _check(w.outcome=="","战斗提前结束 "+p.title+" "+sequence.substr(0,i)):return {}
		if not _check(w.hand.size()<=Book.HAND_LIMIT,"手牌溢出"):return {}
		if record:
			totals.max_hand=maxi(totals.max_hand,w.hand.size())
			totals.low=mini(totals.low,w.hp)
			if last_turn!=w.turn and not w.hand.any(func(id):return book.card(id).cost<=w.energy):
				totals.blocked+=1
		if w.hand.size()==10 and current in ["B","G"] and current not in limits and key in "jJ":
			_tenth(f)
		if record and current=="H" and location=="3.7" and w.turn==2 and w.played==5 and key=="a":
			_stop_or_ring(f,w)
		if not record and current=="J" and p.enemy==108 and sequence.substr(i)=="2c" and _stacks(w,"1_68")==1:
			_keel_order(f,w)
		if current=="C" and w.enemy==13 and w.turn==4 and w.hp==2 and key=="f":
			var why=f.reply_info(5)
			_check(w.hand.size()>5 and w.hand[5]=="1_02" and why.get("reason","")=="回函须留1点生命","两血回函应显示拒绝原因")
			_check(not f.play_legacy(5) and f.view()==w,"两血仍能回函或拒绝后污染状态")
			floor_checks[2]=true
		if record and w.phase==2 and p.enemy not in phase_two:
			var resumed=Fight.new()
			if not _check(resumed.load_data(JSON.parse_string(JSON.stringify(f.save_data()))) and resumed.view()==w,"首领第二阶段存档未能还原"):return {}
			phase_two[p.enemy]=true
		if record and w.turn!=last_turn:
			if current=="A" and w.enemy==1 and w.turn==2:_tactic(f,"a","b",[0,0,0,0,12],[0,0,0,0,11])
			if current=="A" and w.enemy==2 and w.turn==1:_tactic(f,"b","c",[6,7,0,8,-1],[5,5,0,7,-1])
			if current=="D" and w.enemy==30 and w.turn==1:_tactic(f,"bc","bb",[12,1,0,12,-1],[11,8,10,1,-1])
			if current=="E" and w.enemy==46 and w.turn==1:_tactic(f,"baa","aba",[10,2,3,21,-1],[8,2,3,17,-1])
			if current=="G" and w.enemy==17 and w.turn==1:_tactic(f,"ac","aa",[10,4,5,5,-1],[6,1,0,6,-1])
		if trace and w.turn!=last_turn:
			var labels=w.hand.map(func(id):return book.card(id).name)
			print("    %s  第%d轮  %s  %s  %s"%[p.title,w.turn,w.intent,w.mechanic," / ".join(labels)])
		last_turn=w.turn
		var ok=false
		var move=""
		var preview=""
		var card_id=""
		var sending=false
		var returning=key in REPLY
		var taken=f.save_data().taken if returning else 0
		if key in "0<>":
			var slot="0<>".find(key)
			if not _check(slot<w.targets.size(),"没有这个目标"):return {}
			move="瞄准 "+w.targets[slot].name
			ok=f.aim(slot)
		elif key==".":
			move="结束回合"
			ok=f.end_turn()
			var post=f.view()
			_check(post.last_attack.get("loss",-1)==w.incoming,"预演和实际受创不符 "+str(w.incoming)+" / "+str(post.last_attack))
		elif key in "123":
			var ability=int(key)-1
			var option=f.ability_info().options[ability]
			if w.hero==3 and ability<2:
				if not _check("100%" in option.desc,"只允许控顶或概率确定后押铃 "+option.desc):return {}
			move=option.label
			ok=f.ability(ability)
		else:
			var pos=REPLY.find(key) if returning else HAND.find(key.to_lower())
			if not _check(pos>=0 and pos<w.hand.size(),"手牌位置失效 "+p.title+" "+sequence.substr(0,i+1)):return {}
			sending=key==key.to_upper()
			card_id=w.hand[pos]
			move=("寄出 " if sending else ("回函 " if returning else ""))+book.card(card_id).name
			if returning:
				var offer=f.reply_info(pos)
				_check(not w.reply_used and w.hp>=3 and offer.get("price",0)==2 and offer.get("enabled",false),"回函不可用 "+card_id)
			elif not sending and (w.tide==2 or not w.targets.is_empty()):
				preview=f.preview(pos)
				if not w.targets.is_empty():_check(preview.begins_with(w.targets[w.target].name),"预演目标不一致")
				_check(f.view()==w,"出牌预演改变实战进度")
			ok=f.mail(pos) if sending else f.play_legacy(pos,returning)
		if not _check(ok,"无法进行 "+move+" "+p.title+" "+sequence.substr(0,i+1)):return {}
		var state=f.view()
		if record:_pressure(w,state,key)
		high_mark=state.energy if state.turn!=w.turn else maxi(high_mark,state.energy)
		_check(state.energy_capacity==high_mark and state.energy>=0,"能量环错格 "+p.title+" "+move)
		if not state.powers.is_empty():
			_check_power(f,w,state,key,record)
		if key=="." and state.outcome=="":
			_check(not state.reply_used,"回合开始没有恢复回函")
		if returning:
			_check(f.save_data().taken==taken+2,"回函代价错误，须在回血效果前扣 2 血")
			_check_reply(f,w,state)

			if record:
				totals.replies+=1
				replies[w.hero]=replies.get(w.hero,0)+1
		if card_id!="" and book.card(card_id).kind=="power":
			var base=card_id.trim_suffix("+")
			_check(_stacks(state,base)==_stacks(w,base)+int(not sending),"能力未正确叠加或寄出后误激活 "+card_id)
			if not sending and book.card(card_id).art>=64:

				var copy=Fight.new()
				_check(copy.load_data(JSON.parse_string(JSON.stringify(f.save_data()))) and copy.view()==state,"安装能力后读档改变 "+card_id)
				if record:
					installed[base]=true
					primary_plays+=1
		if not state.targets.is_empty():
			_check_focus(v,f,w,state,key,record)
		_check(open.tide+state.combo_count==3*state.tide_bursts+state.tide and state.tide in range(3),"潮汐错误增长")
		if key=="." or key in "123" or key==key.to_upper():
			_check(state.combo_count==w.combo_count and state.tide_bursts==w.tide_bursts,"非出牌动作增加潮汐")
		if state.tide_bursts>w.tide_bursts:
			_check_wave(f,w,state,preview,record)
			if record:
				if w.turn==1:pace.first+=1
				if w.turn==last_wave:pace.double+=1
				if last_wave==0:pace.charged+=1
				last_wave=w.turn
		elif preview!="":
			_check(not (w.tide_name in preview),"预演错误显示潮汐")
		if state.hero==1 and state.cargo==24 and state.outcome=="" and not state.art_used:
			_check(not f.ability_info().options[0].enabled and not f.ability(0) and f.view()==state,"满舱不应再次压舱")
		_check(state.hand.size()<=10,"超过十张手牌")
		if record:
			totals.longest=maxi(totals.longest,state.played)
			totals.max_hand=maxi(totals.max_hand,state.hand.size())
		if trace:
			var target_hp=str(state.foe_hp) if state.targets.is_empty() else "/".join(state.targets.map(func(t):return str(t.hp)))
			print("      %s  %s  →  %d 血 %d 盾 %d 能，敌方各目标 %s 血，余牌 %d"%[
				key,move,state.hp,state.block,state.energy,target_hp,state.hand.size()])
	var result=f.view()
	if not _check(result.outcome in ["win","lose"],"操作不完整 "+p.title+" 仍剩 "+str(result.foe_hp)+" 血"):return {}
	if record:
		totals.arts+=result.art_count
		totals.loss+=maxi(0,open.hp-result.hp)
		if book.is_boss(p.enemy) or trace:
			print("  %s  %s  %d → %d 血  %d 轮  %d 牌  战技 %d 次  阶段 %d  反制 %d"%[
				location,p.title,open.hp,result.hp,result.turn,result.plays,result.art_count,result.phase,result[Tide.QUESTS[v.d.map_id].field]])
	return result

# 读取上一操作产生的本轮效果标记，不解析牌堆。轮末触发后立即清空的三种效果另校验。
func _check_power(f,before:Dictionary,after:Dictionary,key:String,record:bool):
	var flags=f.save_data().boon_marks
	for effect in flags:
		if effect in marks:continue
		marks[effect]=true
		match effect:
			"lightship":
				_check(before.cargo==3 and after.block-before.block==9,"先开炮后集戳没有获得灯船引的盾")
			"brush_cloak":
				_check("羽2" in before.status and "羽1" in after.status and after.block-before.block==12,"归巢双燕触发追斩和拂衣诀不符")
			"bronze_coat":
				_check(before.resource=="棘 10" and after.resource=="棘 0" and after.block-before.block==6,"深渊巨口清棘后护盾不符")
			"firefly":
				_check("烬5" in before.status and "烬3" in after.status and before.foe_hp-after.foe_hp==8,"点梦消耗回函积烬后未追加萤灯渡")
			"butterfly":
				_check(before.dream==26 and after.dream==0 and after.resource=="墨 43" and "梦种破裂33伤" in after.log,"自然破裂、蝶返魂和墨衰减不符")
			"red_incense":
				_check(before.resource=="墨 3" and after.resource=="墨 1" and "烬6" in after.status,"焚梦未触发绛雪香")
			"gold_thread":
				_check("筹7" in before.status and "下击+4" in after.status and "筹7" not in after.status,"鲤落满城清筹后未标明下击加伤")
		if trace:
			for power in after.powers:
				if effect in power.values:print("      首次观察能力生效  ",power.name,"  ",after.log)
	if _stacks(after,"3_68")>0 and key in "12":
		# 猜零费命中，通常 1 筹、铜孔钱 2 筹。赊月钱猜错补偿不应发生。
		_check(after.win_bet and "筹3" in after.status and "moon_debt" not in flags,"猜中时错误获得赊月钱补偿")
		correct_guess=true
	if not record or key!="." or before.turn!=1:return
	match current+" "+location:
		"C 3.8":
			_check(_stacks(before,"1_69")==1 and before.foe_hp-after.foe_hp==6 and after.last_attack.loss==0,"抱礁印没有穿盾 6 伤")
			end_effects["reef_seal"]=true
		"D 1.6":
			_check(_stacks(before,"1_71")==1 and before.cargo==15 and before.resource=="棘 11" and after.resource=="棘 7","北溟垒未多保留 2 棘")
			end_effects["north_wall"]=true
		"D 3.1":
			_check(_stacks(before,"1_67")==1 and before.cargo==8 and after.cargo==14 and after.block==13,"回响甲与归帆索未合计装 6 舱")
			end_effects["mooring"]=true

# 看过当前手牌和放电意图后，比较立刻停手与多打一张铃儿响。两支都让敌人实际行动。
func _stop_or_ring(f,w:Dictionary):
	var original=f.save_data()
	if not _check(not w.hand.is_empty() and book.card(w.hand[0]).name=="铃儿响" and w.stamps.is_empty(),"第五张未清戳或手牌改变"):return
	_check([w.hp,w.foe_hp,w.block,w.hits,w.per_hit]==[57,45,37,3,12],"窥梦水母追击前的战况改变")
	for ring in [false,true]:
		var test=Fight.new()
		if not _check(test.load_data(JSON.parse_string(JSON.stringify(original))) and test.view()==w,"追击前回读不符"):return
		if ring:
			_check(test.play(0) and test.view().stamps==[2] and test.view().per_hit==13,"第六张留星后放电未增至每段13")
		if not _check(test.end_turn(),"无法让窥梦水母放电"):return
		var next=test.view()
		var observed=[next.turn,next.hp,next.foe_hp,next.last_attack.loss]
		_check(observed==([3,55,41,2] if ring else [3,57,45,0]),"第五张停手和追打一张的代价变化 "+str(observed))
	_check(f.save_data()==original,"追击对照污染主线")
	pressure_checks["第五张"]=true
	print("  同档 · 窥梦水母  37盾挡12×3，追一张留星改为13×3，多打4伤、损2血")

func _pressure(before:Dictionary,after:Dictionary,key:String):
	match current+" "+location:
		"K 3.8":
			if before.turn==1 and before.played==8 and key=="2":
				_check(before.per_hit==40 and after.per_hit==40 and after.played==8,"押铃不应增加追击")
			if before.turn==1 and before.played==8 and after.played==9:
				_check(before.stamps==[0,1] and before.per_hit==40 and after.stamps.is_empty() and after.per_hit==28,"第九张集戳应清除追击，仅保留触鳞")
				pressure_checks["集戳"]=true
		"G 3.8":
			if before.turn==2 and before.played==5 and after.played==6:
				_check(after.stamps==[1,2] and before.per_hit==13 and after.per_hit==13,"旅人难度留戳不应触发追击")
				pressure_checks["旅人"]=true
		"D 3.8":
			if before.turn==3 and before.played==1 and after.played==2:
				_check([before.stars,before.per_hit,after.stars,after.per_hit]==[2,38,1,32],"引梦沉星释放一星应削减6点鲸歌")
				pressure_checks["清星"]=true
		"C 3.8":
			if key=="." and before.turn in [5,6]:
				var turn="第五轮" if before.turn==5 else "第六轮"
				var hit=[before.per_hit,after.last_attack.loss,after.hp]
				_check(hit==([22,16,58] if before.turn==5 else [30,30,28]),turn+"缚雪应龙久战伤害变化 "+str(hit))
				pressure_checks[turn]=true

# 第五轮断龙骨+之后只剩1能。用同一手牌对调起锚炮和撞角，检验龙骨钉能否赶在吞日前斩杀。
func _keel_order(f,w:Dictionary):
	var original=f.save_data()
	if not _check([w.turn,w.foe_hp,w.energy,w.cargo]==[5,18,1,3] and w.hand.size()>=3 and book.card(w.hand[2]).name=="撞角","龙骨钉收尾手牌变化"):return
	for cannon_first in [false,true]:
		var test=Fight.new()
		if not _check(test.load_data(JSON.parse_string(JSON.stringify(original))) and test.view()==w,"龙骨钉回读不符"):return
		if cannon_first:
			_check(test.ability(1) and test.view().foe_hp==15 and test.play(2) and test.view().outcome=="win","先开炮应让撞角正好收尾")
		else:
			_check(test.play(2) and test.view().foe_hp==7 and test.ability(1) and test.view().foe_hp==4 and test.view().outcome=="","先撞角不应提前获得炮后加伤")
	_check(f.save_data()==original,"炮击顺序对照改变了原战斗")
	pressure_checks["龙骨钉"]=true
	print("  同档 · 龙骨钉  先开炮再撞角斩杀，先撞角再开炮仍剩4血")

func _tenth(f):
	var state=f.save_data()
	var copy=Fight.new()
	if not _check(copy.load_data(JSON.parse_string(JSON.stringify(state))),"十张满手读档失败"):return
	var w=copy.view()
	if not _check(w.hand==f.view().hand and w.hand.size()==10,"满手顺序改变"):return
	_check(not copy.play(10) and not copy.mail(10) and copy.view()==w,"不存在的第十一张造成状态变化")
	var id=w.hand[9]
	if current=="B":
		_check(id=="0_46+" and copy.play(9),"阿翎第十张破笼+不可打出")
		_check(copy.view().energy==w.energy-1 and copy.view().foe_hp==190 and w.foe_hp==248,"第十张牌没有生效")
	elif current=="G":
		_check(id=="3_02" and copy.mail(9),"橘九第十张铃儿响不可投递")
		_check(copy.view().sent==id and copy.view().energy==w.energy-1 and copy.view().hand.size()==9,"第十张投递未正常结算")
		_check(not copy.mail(0),"同战重复寄牌")
	_check(f.save_data()==state,"满手测试污染正线")
	limits[current]=true
	print("  同档 · 满手第十张  %s  %s"%[book.card(id).name,copy.view().log])

func _check_reply(f,before:Dictionary,after:Dictionary):
	_check(after.reply_used and after.plays==before.plays+1,"回函没有消耗本轮次数或没算出牌")
	var copy=Fight.new()
	if not _check(copy.load_data(JSON.parse_string(JSON.stringify(f.save_data()))) and copy.view()==after,"回函后读档改变手牌或次数"):return
	if before.hp==3:
		_check(after.hp==1 and before.cargo==5 and after.cargo==9,"三血回函未正确保留最后一血")
		floor_checks[3]=true
	if current=="E" and location=="1.6" and before.turn==1:
		_check(before.block==6 and after.block==6 and after.hp==before.hp-2 and after.resource=="墨 7","点梦回函未穿盾付血或墨数不符")
		_check(after.energy>=1 and after.hand.size()>1 and after.hand[1]=="2_02" and copy.reply_info(1).get("reason","")=="本轮已回函","回函后有足够能量却未标注已用")
		_check(not copy.play_legacy(1) and copy.view()==after and copy.play(1),"同回合应禁止再次回函并允许普通打出")
		floor_checks["lock"]=true

# 每组从同一轮、同一手牌起步。比较出牌后的公开意图，纸鹤要等蓄势结束再看下轮。
func _read_intent(f,seq:String)->Array:
	var copy=Fight.new()
	if not _check(copy.load_data(JSON.parse_string(JSON.stringify(f.save_data()))),"读招存档损坏"):return []
	var names=[]
	for key in seq:
		var pos=HAND.find(key)
		var cards=copy.view().hand
		if not _check(pos in range(cards.size()),"读招缺牌"):return []
		names.append(book.card(cards[pos]).name)
		if not _check(copy.play(pos),"读招出牌失败"):return []
	var w=copy.view()
	var next_damage=-1
	if w.enemy==1:
		if not _check(copy.end_turn(),"纸鹤蓄势前已死亡"):return []
		next_damage=copy.view().per_hit
	var score=[w.per_hit,w.foe_block,w.block,w.incoming,next_damage]
	if trace:print("      读招 · "," → ".join(names),"  ",score)
	return score

func _tactic(f,a:String,b:String,first:Array,second:Array):
	var original=f.save_data()
	var observed1=_read_intent(f,a)
	var observed2=_read_intent(f,b)
	if observed1.size()==5 and observed2.size()==5:
		if f.view().enemy==1:
			print("  同档 · 纸鹤  下轮突刺 %d / %d"%[observed1[4],observed2[4]])
		else:
			print("  同档 · %s  每段预告 %d / %d，预计失血 %d / %d"%[book.enemy(f.view().enemy).name,observed1[0],observed2[0],observed1[3],observed2[3]])
	counter_tests+=1
	_check(observed1==first and observed2==second,"招式差异改变")
	_check(f.save_data()==original,"读招分支污染原战斗")

func _peek(v):
	var original=v.save_data()
	var branch=_clone_voyage(v)
	if branch==null:return
	if current=="A":
		var old=branch.info().options[1].card
		_check(branch.scout_cards(1),"退回重寄未生效")
		var new_card=branch.info().options[1].card
		_check(new_card!=old and book.card(new_card).rank==book.card(old).rank,"重寄未维持稀有度")
		_check(not branch.scout_cards(0),"同章重复重寄")
		print("  同档 · 退回重寄  %s → %s"%[book.card(old).name,book.card(new_card).name])
	else:
		if not _choose(branch,"n0",false):return
		var lot=branch.info().options[1]
		print("  同档 · 风车铺  %s  %d 贝，持有 %d 贝"%[lot.label,lot.price,branch.d.gold])
		_check(lot.kind=="relic" and lot.price==65 and branch.d.gold==55,"折扣或预算改变")
		_check(not lot.enabled and not branch.act("voy_buy",1),"允许透支购买")
	_check(original==v.save_data(),"价格对照改变真实账本")


# 同一张第三章第七站的战斗存档，先在雪鬃螭消耗满潮，再沿相同选择进入末战。
# 只比较两边实际影响开局的条件，累计回合和出牌量本就会因取舍而异。
func _boss_entry(v)->Array:
	var page=v.info()
	var f=Fight.new()
	f.start(v.d,page.enemy,page.elite,page.battle_seed)
	return [page.enemy,page.battle_seed,v.d.hp,v.d.max_hp,v.d.gold,v.d.deck,v.d.relics,
		v.d.mail_id,v.d.talent,v.d.awakening,f.view().energy,f.view().hand]

func _spend_at_seventh(v)->Array:
	if trace:print("    同档分支  在雪鬃螭处用掉满潮")
	var original=v.save_data()
	var branch=_clone_voyage(v)
	if branch==null:return []
	var first=_duel(branch,"Ae2b.aa2a.decc2",false)
	if first.is_empty() or not _check(branch.finish_battle(first),"第七站未完成"):return []
	_check(first.turn==3 and first.tide_bursts==1 and branch.d.tide==0,"前一战未按计划耗掉满潮")
	for token in ["c2","n0","h2"]:
		if not _choose(branch,token,false):return []
	var entry=_boss_entry(branch)
	var boss=_duel(branch,WAVE_C,false)
	if boss.is_empty() or not _check(branch.finish_battle(boss),"提前满潮分支未结算"):return []
	_check_commission(branch,boss.enemy,boss)
	_check(boss.outcome=="win" and boss.turn==6 and boss.hp==67 and boss.clear_scales==6,"零格启战对照改变")
	_check(v.save_data()==original,"改用潮汐的分支污染正线")
	print("  同档 · 前战先用满潮  雪鬃螭 3 轮，缚雪应龙 6 轮，余 ",boss.hp," 血")
	return entry

func _check_wave(f,before:Dictionary,after:Dictionary,preview:String,record:bool):
	_check(before.tide==2 and after.tide==0 and after.tide_bursts==before.tide_bursts+1,"满潮未消耗或重复结算")
	_check(after.tide_name in after.log,"行动记录缺少满潮效果")
	# 回函替换牌面，普通牌面预演不可用来核对回函。
	if after.outcome=="" and not (after.reply_used and not before.reply_used):
		_check(after.tide_name in preview,"预演未报告满潮")
	var copy=Fight.new()
	_check(copy.load_data(JSON.parse_string(JSON.stringify(f.save_data()))) and copy.view()==after,"满潮存档读回发生变化")
	if trace:print("      满潮 · %s  第%d轮，本战第%d次"%[after.tide_name,after.turn,after.tide_bursts])
	if not record:return
	match current+" "+location:
		"A 1.8":
			_check(after.turn==1 and after.played==3 and after.foe_hp==85 and after.block==16 and "羽2" in after.status,"追斩与风羽结算不符")
		"B 3.8":
			if after.turn==1:
				_check(_stacks(after,"0_71")==2 and "纯刃邮" in after.log and after.foe_hp==255,"双归雁阵叠加与纯色连招失效")
		"C 3.8":
			if after.turn==1:
				_check(before.cargo==6 and after.cargo==14 and "留盾1" in after.status,"值夜与齐桨未同时装舱")
		"E 1.5":
			_check(before.dream==4 and after.dream==10 and after.resource=="墨 8","点梦和水月重明收益不符")
		"H 3.8":
			if after.tide_bursts==2:
				_check(before.turn==1 and after.played==12 and "筹8" in after.status,"同轮第二次满潮或筹码上限错误")
		"K 3.8":
			if after.tide_bursts==1:
				_check(before.hand.size()==7 and after.hand.size()==6 and after.targets[1].hp==27 and after.foe_hp==before.foe_hp,"满袋未对逆鳞造成 6 伤")
			elif after.tide_bursts==2:
				_check(before.targets[1].hp==3 and after.targets[1].hp==0 and after.foe_hp==before.foe_hp-6,"逆鳞拆掉后满袋没有转向本体")

func _test_fork(v,variant:Array):
	if trace:print("    改选目标  ",variant[0])
	var original=v.save_data()
	var copy=_clone_voyage(v)
	if copy==null:return
	var area=v.d.map_id
	if copy.info().get("crossing",false):squad_seas[area]=true
	else:part_seas[area]=true
	var actual=_duel(copy,variant[1],false)
	if actual.is_empty():return
	var targets=actual.targets.map(func(t):return t.hp)
	var result=[actual.hp,actual.turn,actual.plays,actual[Tide.QUESTS[area].field],actual.phase,targets]
	print("  同档 · %s  %s  余 %d 血  %d 轮  %d 牌  目标余血 %s"%[
		variant[0],copy.info().title,actual.hp,actual.turn,actual.plays,str(targets)])
	_check(result==variant[2],variant[0]+" 结果改变 "+str(result))
	_check(actual.outcome=="win" and copy.finish_battle(actual),"分支未完整获胜")
	_check_commission(copy,actual.enemy,actual)
	_check(copy.d.wins==original.wins+1 and v.save_data()==original,"分支重复奖励或污染主线")

func _check_party(v,page:Dictionary,w:Dictionary,record:bool):
	if page.get("crossing",false):
		var count=3 if page.elite else 2
		if not _check(w.has_squad and w.targets.size()==count,"渡口敌人数错误"):return
		if record:squads[count-2]+=1
		_check(w.targets.map(func(t):return t.id)==page.formation,"搭档与海图不符")
		_check(page.formation==v.d.rows[v.d.floor][v.d.path.back()].formation,"地图与战斗编组不同")
	elif w.enemy in range(11,17):
		_check(not w.has_squad and w.targets.size()==3 and w.targets[1].kind=="part" and w.targets[2].kind=="part","首领部位不完整")
	else:
		_check(w.targets.is_empty() and not w.has_squad,"单体遭遇出现额外目标")

func _check_focus(v,f,before:Dictionary,after:Dictionary,key:String,record:bool):
	var mark=current+" "+location
	var slots=after.targets
	var restore=false
	if key in "0<>":
		_check(after.target=="0<>".find(key),"瞄准错位")
		_check([after.hand,after.energy,after.played,after.stamps,after.tide,after.turn]==[
			before.hand,before.energy,before.played,before.stamps,before.tide,before.turn],"切换目标消耗了资源")
		restore=true
	if after.outcome=="":
		_check(slots[after.target].alive,"未切到仍存活的目标")
	if after.has_squad:
		_check((after.outcome=="win")==slots.all(func(t):return not t.alive),"群战必须全灭才获胜")
		if before.foe_hp>0 and after.foe_hp==0 and after.outcome=="":
			if record:leader_first[mark]=true
			_check(after.target>0 and not v.finish_battle(after),"只击倒领队提前付奖")
			restore=true
		if key=="." and before.foe_hp==0:
			for hit in after.last_attack.actions:
				_check(hit.index>0,"已倒下的领队仍发动攻击")
	else:
		_check((after.outcome=="win")==not slots[0].alive,"部位不应阻止本体死亡结算")
	for i in slots.size():
		if before.targets[i].alive and not slots[i].alive:
			_check(not f.aim(i),"能重新选中已经击倒的目标")
			if slots[i].kind=="part":
				broken_parts[slots[i].id]=true
				restore=true
				match slots[i].id:
					200:_check(after.hammer_broken,"撞钟槌失效")
					202:_check(after.wind_goal==after.phase,"断翼未降低所需颜色数")
					205:_check(after.order.size()<=1,"青面具已毁仍要求两色")
					208:_check(after.stars==0,"星核已毁仍有胃星")
					211:_check(after.foe_block==0,"龙珠已毁仍有护甲")
	if restore:
		var copy=Fight.new()
		if not _check(copy.load_data(JSON.parse_string(JSON.stringify(f.save_data()))) and copy.view()==after,"换目标或击破后读档不一致"):return
		if after.target!=0 and slots[0].alive and after.outcome=="":
			_check(copy.aim(0) and copy.view().target==0,"无法切回主敌")
	if not record:return
	match mark:
		"A 1.6":
			if before.targets[1].alive and not slots[1].alive:
				_check(before.foe_block==12 and after.foe_block==2 and "刃邮" in after.log,"撤去 4 援盾并结算 6 点刃邮后应余 2 盾")
		"D 2.5":
			if key=="." and before.turn==1:
				_check(before.targets[1].hits==0 and slots[2].hits==0 and slots[1].hits>0,"钟庭搭档没有换防")
		"B 2.5":
			if key=="." and before.turn==1:
				var actors=after.last_attack.actions
				_check(before.foe_hp==0 and actors.size()==2 and actors[0].index==1 and actors[1].index==2 and actors[1].loss==3,"领队倒下后两位搭档应继续攻击")
		"C 1.2":
			if key=="." and before.turn==1:
				var actors=after.last_attack.actions
				_check(actors.size()==2 and actors[0].reflected==9 and actors[1].reflected==3 and slots[0].hp==12 and slots[1].hp==12,"反伤未分还各攻击者")
		"E 2.2":
			if key=="." and before.turn==1:
				var actors=after.last_attack.actions
				_check(actors.size()==3 and actors[1].healed==0 and actors[2].interrupted,"双星与潮牌未阻止续线和伴舞")
		"E 3.7":
			if key=="." and before.turn==3:
				_check(after.last_attack.ink_target==2 and after.last_attack.ink_kill and after.last_attack.actions.is_empty(),"墨未转向最后的接焰者或其倒下后仍行动")
