extends SceneTree
## 操作层只用真实招式和结算顺序。手牌、生命和伤害为拆招样例，不计入航程对照。
const Fight=preload("res://scripts/fight.gd")
const Book=preload("res://scripts/book.gd")
const Form=preload("res://scripts/formation.gd")
const Brief=preload("res://scripts/move_brief.gd")
const Marks=preload("res://scripts/encounter_marks.gd")
var book=Book.new()
var tests=0
var errors=[]
var total=0

func check(ok:bool,why:String):
	tests+=1
	if not ok:
		if errors.size()<15:printerr("FAIL ",why)
		errors.append(why)

func fresh(id:int,group:bool=false,h:int=0,phase:int=1,step:int=1,breaks:Array=[]):
	var zone=0
	for z in 6:
		if id in book.foe_pool(z)+book.elite_pool(z)+book.boss_pool(z):zone=z
	var elite=id in range(30,48)
	var cfg={"hero":h,"hp":300,"max_hp":300,"chapter":1+floori(zone*.5),"difficulty":1,"wins":1,"rules":7,"floor":5,"map_id":zone,"deck":book.starter(h),"relics":[]}
	if group:cfg.formation=Form.lineup(zone,id,elite)
	var f=Fight.new()
	f.start(cfg,id,elite,203)
	for index in breaks:f._damage(500,true,index)
	if phase==2:
		f._damage(500,true,0)
		f.end_turn()
	for k in step-1:f.end_turn()
	f._previews.clear()
	return f

func deal(f,num:Array):
	f.s.hand=[]
	for n in num:f.s.hand.append("%d_%02d"%[f.s.hero,n])
	f.s.erase("kindled")
	f.s.erase("sealed")
	Marks.marked(f.s,book)
	f._previews.clear()

func play(f,count:int=1):
	for i in count:
		if not f.play(0):errors.append("测试用牌无法打出 "+str([f.s.enemy,f.s.hand,i]))

func note(f,index:int=0)->Dictionary:
	var source=f.save_data()
	var w=f.view()
	var unit=w.targets[index] if w.targets else {"name":book.enemy(w.enemy).name,"kind":"main","per_hit":w.per_hit,
		"hits":w.hits,"intent":w.intent,"trait":w.mechanic}
	var brief=Brief.describe(self,w,unit,index)
	check(f.save_data()==source,"查招改动档案")
	check(brief.name!="" and brief.stamp!="" and "意图" not in brief.name,"招式缺少名称")
	check("已加0伤" not in brief.body and "穿盾攻击" not in brief.body and "附带效果" not in brief.body,"无效描述 "+brief.body)
	if unit.kind!="part" and unit.hits>0 and unit.per_hit>0 and w.ink_stop!=index:
		check(("%d点伤害"%unit.per_hit) in brief.stamp,"缺少伤害 "+brief.stamp)
		if unit.hits>1:check(("攻击%d次"%unit.hits) in brief.stamp,"缺少次数 "+brief.stamp)
	return brief

func sample(f):
	var before=f.save_data()
	var w=f.view()
	var names=[]
	if w.enemy==109 and w.mechanic_progress.has("keep_suit"):
		var color="刃潮星"[w.mechanic_progress.keep_suit]
		check(color+"牌" in note(f).body,"引路色与当前招式不一致")
	for i in maxi(1,w.targets.size()):
		if w.targets and not w.targets[i].alive:continue
		var label=note(f,i)
		names.append(label.name)
		if i==0:check(w.move_name in label.name,"主敌印章和招名不符 "+label.name)
	for i in w.targets.size():
		if w.targets[i].alive:f.outlook(0,i)
	check(before==f.save_data() and f.view()==w,"试瞄改变实际攻击 "+str(names))
	check(f.end_turn(),"无法结束回合 "+str(names))
	check(f.s.hp==w.hp-w.incoming,"回合伤害不符 "+str(names))
	for a in f.s.last_attack.actions:
		var unit=w.targets[a.index] if w.targets else w
		check(unit.per_hit==a.per_hit,"每段伤害不符 "+str(names))
		if a.per_hit>0:check(unit.hits==a.hits,"次数不符 "+str(names))
		if a.get("healed",0)>0:check(unit.recipient==a.recipient and unit.restored==a.healed,"治疗目标和数值不符")
	total+=1

func examples():
	var f=fresh(100,false,0,1,2)
	deal(f,[3,0,2,1,0])
	play(f)
	check(note(f).stamp==Brief.BLOCKED and "再次命中" in note(f).body,"恰好两击可以停手")
	play(f)
	check(f.view().per_hit>0 and "无法再打断" in note(f).body,"第三击后不能继续提示可打断")
	f=fresh(106)
	deal(f,[3,0,1,2,2])
	play(f,2)
	check("超过" in note(f).body and "降至" not in note(f).body,"花费已超过落砂要求")
	f=fresh(102,false,0,2)
	deal(f,[0,1,2,1,2])
	check("燕尾斩" in note(f).body,"没写出烧哪张")
	play(f)
	check("不烧牌" in note(f).body and f.view().per_hit>0,"打出着火牌不能打断裂日")
	play(f,2)
	check(note(f).stamp==Brief.BLOCKED and "三色都用过了" not in note(f).body,"用第三色打断裂日")
	f=fresh(102,false,0,2)
	deal(f,[0,1,2,3,2])
	play(f,3)
	check(f.view().kindled>=0 and f.view().threat.answered and note(f).stamp==Brief.BLOCKED,"留着标记牌也能打断")
	check(f.end_turn() and f.s.get("singed",[]).is_empty(),"打断还烧牌")
	f=fresh(103,false,0,2)
	deal(f,[1,1,0,2,0])
	play(f,2)
	check(note(f).stamp==Brief.BLOCKED,"末两张同色没有打断")
	play(f)
	check(note(f).stamp!=Brief.BLOCKED and f.view().per_hit>0,"换色应重算")
	f=fresh(103,false,0,2,2)
	deal(f,[1,0,2,1,0])
	check("剪风" not in note(f).body and f.view().hits==4,"刃羽混入剪风")
	play(f,2)
	check(f.view().hits==3 and "已免去追击" in note(f).body,"刃羽追击未更新")
	f=fresh(12,false,0,2,1,[1])
	deal(f,[1,0,2,1,0])
	check(f.view().hits==4 and "扫三次" not in note(f).body,"断翼时追加一段")
	play(f,2)
	check(f.view().hits==3,"异色收尾少一次")
	f._damage(500,true,2)
	f._previews.clear()
	check(f.view().hits==1 and "只扫一次" in note(f).body,"破冠后只剩一段")
	f=fresh(13,false,0,2)
	deal(f,[0,2,1,1,2])
	var counter=f.view().counter.reduced
	check(f.view().per_hit==42 and ("降至%d点"%counter) in note(f).body,"操丝没算完整")
	play(f,2)
	check(f.view().per_hit==counter and counter==18,"对色后伤害不符")
	# 只在首轮看公开手牌，不用任何额外费用。让每一招用实际打牌后的数字对照。
	for example in [[104,[1,1]],[105,[2]],[106,[1,1]],[107,[1,1]]]:
		f=fresh(example[0])
		deal(f,example[1]+[1,0,2])
		var after=f.view().counter.reduced
		check(("降至%d点"%after) in note(f).body,"未说明应对后的伤害 "+str(example[0]))
		play(f,example[1].size())
		check(f.view().order_complete and f.view().per_hit==after,"应对后的伤害不符 "+str(example[0]))
		sample(f)
	f=fresh(16,false,0,2)
	deal(f,[1,2,1,0,0])
	play(f,2)
	check("还差" not in note(f).body and "已打出" in note(f).body,"够两色还要求两色")
	f=fresh(30,true)
	check(book.enemy(30).name in note(f,1).body and "护盾" in note(f,1).body,"缺援盾目标")
	f=fresh(36,true)
	f._damage(4,true,0)
	f._previews.clear()
	check(book.enemy(36).name in note(f,1).body and "恢复4点" in note(f,1).stamp,"续线缺对象或治疗量")
	f=fresh(42,true)
	deal(f,[0,1,2,1,0])
	play(f)
	check("不加力量" in note(f,2).body,"领队已吞戳")
	f=fresh(43,true)
	deal(f,[0,1,2,1,0])
	play(f)
	check("窥梦水母" in note(f,2).body and "获得1点力量" in note(f,2).body,"没写明鼓舞对象")
	f=fresh(19,true,2)
	f.s.resource=Form.hp(f.s,0)
	f._previews.clear()
	check(note(f).stamp=="墨先结算","墨会先击倒领队")
	sample(f)

func triggers():
	var f=fresh(11,false,1)
	f.s.relics=[43,44]
	var base=f.s.resource
	f.s.cargo=0
	f.s.stamps=[2,1]
	f._stamp(0)
	check(f.s.block==5 and f.s.resource==base+2,"空舱不能白拿3棘")
	f.s.cargo=3
	f.s.stamps=[2,1]
	f._stamp(0)
	check(f.s.cargo==0 and f.s.block==13 and f.s.resource==base+5,"转舱后触发海盐钉")
	for answer in [false,true]:
		f=fresh(12,false,0,1,2)
		f.s.relics=[29]
		f.s.block=113
		var hp=f.s.foe_hp
		if answer:f.s.seen=[0,1]
		f._previews.clear()
		check(f.view().per_hit==0 if answer else f.view().per_hit>0,"俯冲对照")
		check(f.end_turn() and hp-f.s.foe_hp==(0 if answer else 5),"倒刺钩只能在真正挡住攻击后触发")

func _initialize():
	# 所有明面敌人的两套招序，另测六组多敌的行动先后。
	for id in range(112):
		if id>47 and id<100:continue
		for phase in ([1,2] if book.is_boss(id) else [1]):
			for step in range(1,4):sample(fresh(id,false,0,phase,step))
	for id in [0,17,19,30,33,36,39,42,45]:
		for step in [1,2]:sample(fresh(id,true,0,1,step))
	examples()
	triggers()
	print("敌招与信物 ",total," 个回合，",tests," 项核对，",errors.size()," 处问题")
	quit(int(not errors.is_empty()))
