extends SceneTree
## Godot --headless --path game --audio-driver Dummy --script res://tests/trial_locks_test.gd
## 仅在内存中模拟旧档与通关结算。正式选人、确认读档、战斗和结局入口不作替换。
const Trials=preload("res://scripts/sea_trials.gd")
const Registry=preload("res://scripts/registry.gd")
const Slots=preload("res://scripts/save_slots.gd")
const Voyage=preload("res://scripts/voyage.gd")
const Fight=preload("res://scripts/fight.gd")
const MIGRATED=[0,1,4]

class Desk extends "res://scripts/main.gd":
	var memory={}
	func _read(path):
		if memory.has(path):return JSON.parse_string(memory[path])
		return {"muted":true,"seen_0":true} if path==SETTINGS else {}
	func _write(path,data):
		memory[path]=JSON.stringify(data,"",false,true)
		return true
	func _erase_backup():memory.erase(SLOT+".bak")

var p:Desk
var checks=0
var errors=0

func _initialize():call_deferred("_run")

func check(ok:bool,label:String)->bool:
	checks+=1
	if not ok:
		errors+=1
		if errors<=16:printerr("FAIL ",label)
	return ok

func go(action:String,arg:int=-1):
	p.t+=1.
	p.act(action,arg)

func restart():
	# 只交接序列化后的文件，丢掉所有运行时对象与缓存。
	var files=p.memory.duplicate()
	p.free()
	p=Desk.new()
	p.memory=files
	root.add_child(p)
	p.set_process(false)

func progression():
	var record={}
	for hero in 4:
		for rank in range(1,6):
			var mark={"hero":hero,"difficulty":rank,"stage":"ending","page":{"won":false}}
			var old=record.duplicate(true)
			check(not Trials.clear(record,mark) and record==old,"失败推进难度")
			mark.page.won=true
			mark.stage="battle"
			check(not Trials.clear(record,mark) and record==old,"未结案推进难度")
			mark.stage="ending"
			mark.difficulty=rank+1
			check(not Trials.clear(record,mark) and record==old,"跳档通关")
			mark.difficulty=rank
			check(Trials.cap(record,hero)==rank and Trials.clear(record,mark),"正常通关未记档")
			var once=record.duplicate(true)
			check(not Trials.clear(record,mark) and once==record,"重复通关多开一档")
			mark.difficulty=1
			check(not Trials.clear(record,mark) and once==record,"重玩低档改了进度")
			record=JSON.parse_string(JSON.stringify(record))
			for other in 4:
				var expected=5 if other<hero else (rank if other==hero else 0)
				check(Trials.wins(record,other)==expected,"四人进度混用")
				for level in range(7):
					check(Trials.allowed(record,other,level)==(level>=1 and level<=mini(5,expected+1)),"可出海档位不符")
	for bad in [null,-1,6,1.5,"4",true,{},[]]:
		check(Trials.cap({"rank_clears":{"0":bad}},0)==1,"损坏纪录提升了上限")
	check(Trials.wins({"rank_clears":[5]},0)==0,"误读旧格式")

func departures():
	p._record={"muted":true,"seen_0":true,"rank_clears":{"0":4}}
	go("new")
	go("crew",0)
	go("difficulty",5)
	check(p.difficulty==5,"已解锁档不可选")
	go("crew",1)
	check(p.difficulty==1,"换人带走了高档")
	for rank in [0,2,3,4,5,6]:
		go("difficulty",rank)
		check(p.difficulty==1,"越级选档 "+str(rank))
		p.difficulty=rank
		go("start")
		check(p.screen=="crew" and p.modal=="","越级开航 "+str(rank))
		p.start_run()
		check(p.screen=="crew","绕过开航检查")
		p.difficulty=1
	go("preview_level",5)
	go("start")
	check(p.screen=="crew" and p.preview_level==5,"预览时误开航程")
	go("preview_level",0)
	go("start")
	check(p.screen=="run" and p.v.d.hero==1 and p.v.d.difficulty==1,"正常开航失败")

# 这里仅固定结案条件，不模拟整趟战斗或计入真实通关。
func complete_story():
	p.screen="run"
	var d=p.v.d
	d.chapter=3
	d.history=[0,2,4]
	d.map_id=4
	d.letters=["守灯","放海","归岸"]
	d.light=true
	d.upgrades=3
	if d.difficulty==5 and Trials.current(d):
		var incomplete=d.duplicate(true)
		incomplete.stage="ending"
		incomplete.page={"won":true}
		check(not Registry.completed(incomplete),"第三章不能代替取件")
		check(not Trials.clear(p._record.duplicate(true),incomplete),"漏过押日兽不能记作覆海通关")
		p.v._fourth()
		d.path=[0,0,0]
		d.seal_lifted=true
	p.v._ending(true)
	p.enter_stage()

func final_seal():
	var stale={"true_ready":true,"true_ending":true,"rank_clears":{"0":5,"1":4}}
	for seal in [-1,1,4,0.5,"0",null]:
		var old=stale.duplicate(true)
		old.dawn_seal=seal
		check(not Registry.has_final(old),"没有有效封印却能回寄 "+str(seal))
	p._record=stale
	p.save_settings()
	restart()
	go("puzzle")
	go("reel",2)
	check(p.modal=="","旧 true_ready 可直接进终局")
	p._record={"muted":true,"seen_0":true}
	for rank in range(1,6):
		p.difficulty=rank
		p.crew=2
		p.v=Voyage.new()
		p.v.start(p.crew,rank,715)
		if rank==5:
			for missing in ["letters","upgrades","light"]:
				var candidate={"hero":2,"stage":"ending","page":{"won":true},"difficulty":5,
					"letters":["守灯","放海","归岸"],"upgrades":3,"light":true,"chapter":4,"rules":7,"seal_lifted":true}
				check(Registry.completed(candidate),"完整结案条件仍被挡住")
				candidate.erase(missing)
				check(not Registry.completed(candidate),"缺少剧情条件 "+missing)
		complete_story()
		check(p.level_wins(2)==rank,"结案未更新通关档")
		check(Registry.has_final(p._read(p.SETTINGS))==(rank==5),"第五档封印时机错误")
		restart()
		check(p.level_wins(2)==rank and p.level_wins(0)==0,"重启后通关档错误")
		check(Registry.has_final(p._record)==(rank==5),"重启后封印时机错误")
	check(p._record.get("dawn_seal")==2,"封印归属错误")
	go("puzzle")
	check(p.modal=="puzzle","取得封印后无法回寄")
	go("back")

# 用正式海图生成有效站点与战斗，旧 0/1/2 的平衡数据由现行兼容路径提供。
func make_save(rank:int,battle:bool,archived:bool=false)->Dictionary:
	p.screen="run"
	p.crew=0
	p.difficulty=rank
	p.v=Voyage.new()
	p.fight=Fight.new()
	for serial in range(41,81):
		p.v._start_chart(p.crew,rank,serial,archived)
		p.v.act("voy_region",0)
		var starter=p.v.info().options.front()
		p.v.act(starter.action,starter.arg)
		if not battle:break
		for choice in p.v.info().options:
			if choice.kind!="fight":continue
			p.v.act(choice.action,choice.arg)
			break
		if p.v.d.stage=="battle":break
	if battle:
		if not check(p.v.d.stage=="battle","缺战斗测试泊位"):return {}
		var info=p.v.info()
		p.fight.start(p.v.d,info.enemy,info.elite,info.battle_seed)
		check(p.fight.end_turn() and p.fight.s.outcome=="","未进入第二回合")
	return Slots.snapshot(p)

func legacy():
	for old in 3:
		var rank=MIGRATED[old]
		for battle in [false,true]:
			p._record={"muted":true,"seen_0":true}
			var expected=make_save(rank,battle,true)
			if expected.is_empty():return
			var raw=expected.duplicate(true)
			raw.voyage.version=2
			raw.voyage.difficulty=old
			raw.voyage.erase("old_course")
			if battle:
				raw.fight.difficulty=old
				raw.fight.erase("old_course")
			var index=old+2
			var path=Slots.FILES[index]
			p._write(path,raw)
			var original=p.memory[path]
			var saved=p.slots.read(p,index)
			var label="v2 %d %s"%[old,"战斗" if battle else "海图"]
			if not check(not saved.entry.empty and saved.entry.level==p.LEVELS[0] and saved.world.voyage.d.difficulty==rank,label+" 手动档预览"):continue
			p.slots.open(p,"load")
			p.slots.pick(p,index)
			check(p.modal=="restore_slot",label+" 缺确认")
			p.slots.confirm(p)
			check(p.modal=="" and p.memory[path]==original,label+" 读档改写原槽")
			expected.voyage.old_course=true
			check(p.difficulty==rank and p.v.save_data()==expected.voyage,label+" 海图或难度变动")
			if battle:
				check(p.fight.save_data()==expected.fight,label+" 战斗状态变动")
			var auto=Slots.decode(p,p._read(p.SLOT))
			check(not auto.is_empty() and auto.voyage.save_data()==expected.voyage,label+" 自动存档丢失旧标志")
			if not check(p.slots.store(p,index),label+" 无法重新写入"):continue
			var again=p._read(path)
			check(again.voyage.version==3 and again.voyage.old_course,label+" 没有写成 v3")
			p.save_settings()
			restart()
			check(p._can_continue and p.level_wins(0)==0,label+" 重启后续航资格错误")
			go("resume")
			check(p.screen=="run" and p.v.save_data()==expected.voyage,label+" 重启后自动档变化")
			if battle:check(p.fight.save_data()==expected.fight,label+" 重启后战斗变化")
			var loaded=p.slots.read(p,index).world
			if not check(p._resume_world(loaded),label+" 二次读取失败"):continue
			if battle:
				check(p.fight.save_data()==expected.fight and p.fight.end_turn(),label+" 续战失败")
			elif check(p.v.d.stage=="map" and not p.v.info().options.is_empty(),label+" 续航失败"):
				var first=p.v.info().options.front()
				check(p.v.act(first.action,first.arg) and p.v.d.path.size()==1,label+" 续航未能靠岸")
			# 已满足前置时也不能让旧航程记成一次晋级。
			var previous=maxi(0,rank-1)
			p._record.rank_clears={"0":previous}
			complete_story()
			restart()
			check(p.level_wins(0)==previous and not Registry.has_final(p._record),label+" 错误晋级")

func invalid():
	p._record={"muted":true,"seen_0":true}
	var raw=make_save(1,true)
	if raw.is_empty():return
	var live=p.v.save_data()
	var fight=p.fight.save_data()
	var cases=[
		["voyage","difficulty",0],["voyage","difficulty",5],["voyage","difficulty",6],
		["voyage","difficulty",1.5],["voyage","version",2.5],["voyage","version",4],
		["voyage","old_course","yes"],["fight","difficulty",2],["fight","difficulty",1.5],
		["voyage","hero",0.5],["fight","hero",0.5],["fight","old_course",true],
		["voyage","old_course",true],["voyage","difficulty","1"]]
	for fields in cases:
		var bad=raw.duplicate(true)
		bad[fields[0]][fields[1]]=fields[2]
		check(Slots.decode(p,bad).is_empty(),"接受损坏档 "+str(fields))
	for rank in [2,3,5]:
		var bad=raw.duplicate(true)
		bad.voyage.difficulty=rank
		bad.fight.difficulty=rank
		check(Slots.decode(p,bad).is_empty(),"手动档可越级 "+str(rank))
		bad.voyage.old_course=true
		bad.fight.old_course=true
		check(Slots.decode(p,bad).is_empty(),"伪旧档可越级 "+str(rank))
	var old=raw.duplicate(true)
	old.voyage.version=2
	old.fight.difficulty=2
	check(Slots.decode(p,old).is_empty(),"错档旧战斗")
	old.voyage.difficulty=3
	old.fight.difficulty=3
	check(Slots.decode(p,old).is_empty(),"旧档有不存在的难度")
	p._write(Slots.FILES[2],old)
	var failed=p.slots.read(p,2)
	check(failed.entry.broken and failed.world.is_empty(),"无效手动档被当成可读")
	p._write(Slots.FILES[2]+".bak",raw)
	var recovery=p.slots.read(p,2)
	check(recovery.entry.get("previous",false) and recovery.world.fight.save_data()==fight,"损坏后无法恢复同档备份")
	check(p.v.save_data()==live and p.fight.save_data()==fight,"坏档污染当前航程")

func _run():
	p=Desk.new()
	root.add_child(p)
	p.set_process(false)
	progression()
	departures()
	final_seal()
	legacy()
	invalid()
	print("试航解锁与旧档  %d 项核对  %d 项失败"%[checks,errors])
	p.queue_free()
	await process_frame
	quit(int(errors>0))
