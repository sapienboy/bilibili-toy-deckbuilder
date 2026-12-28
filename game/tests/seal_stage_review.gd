extends SceneTree
## 平潮 6200124 的真实首胜记录接覆海 6121441。只有覆海档位预先放行。
## 先按固定指令重走两趟航程至旧邮局，再经正式界面进粥铺、小睡、叩门。
## 同档对照第二幕反击换幕、第三幕的一色之差。不改背包、手牌、生命或判定，存取仅限内存。
## godot --path game --audio-driver Dummy --script res://tests/seal_stage_review.gd -- <绝对目录>
## 末尾加 --strokes 可把三招的关键帧细分为每幕十二张；--short 只跑 1080p。
## Dummy 也会实际混音。截取独立乐轨的短窗峰值，不向设备发声，不留音频文件。
const Score=preload("res://scripts/score.gd")
const Slots=preload("res://scripts/save_slots.gd")
const Last=preload("res://scripts/last_letter.gd")
const SIZES=[Vector2i(1920,1080),Vector2i(2560,1440)]
const Route=preload("res://tests/seal_stage_route.gd")
const DRAW=["0_00","0_00","0_45+","0_46+","0_00","0_50","0_51+"]
# 字母为打牌时的手牌位置，数字为战技分支。每行末收手，最后一行击倒。
const MOVES=Route.MOVES
const ACTIONS=["压印","涂日","落款"]
const SKINS=["dayseal","dayseal2","dayseal3"]
const ORIGINS=[Vector2(50,194),Vector2(40,124),Vector2(35,35)]
const TAGS=["impress","rubout","sign"]
const KIND=["smash","slash","volley"]
const PHASE=[1,1,1,1,1,1,2,2,2,3,3,3,3,3,3,3]
const KEY_TURNS=[5,8,9] # 每幕各抽一招做连续帧校样，其他回合同样验证落点与伤害。
const END_HP=[458,414,414,414,390,343,309,247,229,193,147,142,78,61,20]
const AFTER_HP=[68,68,68,68,68,68,68,68,68,68,64,64,62,59,44]
# 第八轮靠护盾硬接，最后一幕额外核对留色不足的两击。
const PROGRESS=[2,2,2,2,2,2,2,0,2,3,2,3,3,3,2]
const PER_HIT=[10,20,10,20,10,20,9,30,6,22,18,22,24,23,19]
const HITS=[1,1,1,1,1,1,2,2,2,1,2,1,1,1,2]
const MATERIALS=[40,2,24,84,36,37,138,11,187,5,176]

class Desk extends "res://scripts/main.gd":
	var memory={}
	var labels=[]
	var gaps={}
	var bars=[]
	var notches=[]
	var seals=[]
	var drawings=[]
	func _tex(key:String):
		var texture=super._tex(key)
		if key.begins_with("dayseal") and texture!=null and key not in drawings:drawings.append(key)
		return texture
	func _write(path,data):
		memory[path]=JSON.stringify(data,"",false,true)
		return true
	func _read(path):
		if path in memory:return JSON.parse_string(memory[path])
		return {"muted":true,"rank_clears":{"0":4}} if path==SETTINGS else {}
	func _erase_backup():pass
	func _draw():
		labels.clear()
		bars.clear()
		notches.clear()
		seals.clear()
		drawings.clear()
		super._draw()
	func box(r:Rect2,fill:Color,stroke:Color=Color.TRANSPARENT,radius:float=12,border:float=2):
		if r.position.x>1100 and r.position.y<160 and r.size.x>130 and r.size.y<32 and radius==0:bars.append(r)
		super.box(r,fill,stroke,radius,border)
	func diamond(pt:Vector2,d:float,col:Color):
		if pt.x>1100 and pt.y<160:notches.append(pt)
		super.diamond(pt,d,col)
	func brush(r:Rect2,content:String,fs:float,color:Color,align:int=1):
		seals.append(content)
		super.brush(r,content,fs,color,align)
	func txt(r:Rect2,content:String,fs:float,color:Color,align:int=1,bold:bool=false):
		for ch in content:
			var cp=ch.unicode_at(0)
			if cp>127 and not font.has_char(cp):gaps[ch]=true
		labels.append([content,r,fs])
		super.txt(r,content,fs,color,align,bold)

var vp:SubViewport
var p:Desk
var tests=0
var errors=0
var saved=0
var out=""
var spot=""
var opening={}
var sink=-1
var music_bus=-1
var meter=AudioEffectCapture.new()
var playing
var positions=[]
var peaks=[]
var detailed=false
var high_water=0
var entry={}

func _initialize():call_deferred("run")

func check(ok:bool,message:String)->bool:
	tests+=1
	if not ok:
		errors+=1
		if errors<=18:printerr("FAIL ",spot," ",message)
	return ok

func seen(text:String)->bool:return p.labels.any(func(item):return text in item[0])

func key(code:int):
	var e=InputEventKey.new()
	e.keycode=code
	for down in [true,false]:
		e.pressed=down
		vp.push_input(e,true)

func motion(point:Vector2):
	var event=InputEventMouseMotion.new()
	event.position=point*p.zoom+p.offset
	vp.push_input(event,true)

func button(point:Vector2,down:bool):
	var ev=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.position=point*p.zoom+p.offset
	ev.pressed=down
	vp.push_input(ev,true)

func click(action:String,index:int=-1):
	for h in p.hits:
		if h[1]!=action or h[2]!=index:continue
		var physical=h[0].get_center()*p.zoom+p.offset
		check(p.at(physical)==h,"中心点击被挡 "+action)
		for down in [true,false]:button(h[0].get_center(),down)
		return
	check(false,"找不到按钮 "+action+" "+str(index))

func frame(now:float,suffix:String=""):
	var snapshot=p.fight.save_data()
	# 让正式交叉淡化、压低环境音等随演出推进。最后一击另行检查结算。
	if p._battle_result.is_empty() and now>=p.t:p._process(now-p.t)
	else:p.t=now
	p.queue_redraw()
	await RenderingServer.frame_post_draw
	check(p.fight.s==snapshot,"演出改动结算")
	if out.is_empty() or suffix.is_empty():return
	var image=vp.get_texture().get_image()
	if not check(image!=null and image.get_size()==vp.size,"未取得场景"):return
	var path=out.path_join("%d_%s.png"%[vp.size.y,suffix])
	if check(image.save_png(path)==OK,"截图失败"):saved+=1

func audio_setup():
	# 音乐与其余声音在不同总线。只在汇合后的末端静音，防止靠音效误判乐轨。
	sink=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(sink,"SealReviewSilent")
	AudioServer.set_bus_mute(sink,true)
	music_bus=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(music_bus,"SealReviewMusic")
	AudioServer.set_bus_send(music_bus,"SealReviewSilent")
	meter.buffer_length=.5
	AudioServer.add_bus_effect(music_bus,meter)
	for voice in p._voices+[p._solo,p._bed]:voice.bus="SealReviewSilent"
	for voice in [p._music,p._old_music]:voice.bus="SealReviewMusic"

func audio_peak()->float:
	meter.clear_buffer()
	# The render frame that just finished may have taken longer than a mix
	# block. Wait on actual audio frames rather than the SceneTree timer.
	var deadline=Time.get_ticks_msec()+1000
	var count=0
	var peak=0.
	while Time.get_ticks_msec()<deadline and count<8192:
		await process_frame
		var available=meter.get_frames_available()
		if available<512:continue
		var sample=meter.get_buffer(mini(4096,available))
		count+=sample.size()
		for pair in sample:peak=maxf(peak,maxf(absf(pair.x),absf(pair.y)))
	check(count>=4096,"未读出音乐采样 "+str(count))
	return peak

func theme()->bool:
	var music=p._music
	return music.playing and p._music_name=="boss112" and music.stream==p._stream("boss112") and music.stream.loop

func music_options():
	if p.muted:key(KEY_M)
	await frame(p.t+1.14)
	check(theme() and p._bed_name=="subsea" and p._bed.playing,"终战没有使用独立乐曲和水声")
	click("pause")
	await frame(p.t+.3)
	if not check(p.modal=="pause" and p.music_level==2,"音乐开关入口"):return
	for expected in [3,0,1,2]:
		click("music_level")
		await frame(p.t+.82)
		check(p.music_level==expected and p._bed.playing and p.fx_level==2,"音乐开关影响了音效")
		if expected==0:
			check(not p._music.playing and not p._old_music.playing,"关闭音乐后仍在播放")
			# Godot queues stop() to the mix thread. Bound the drain by actual
			# samples (three mix blocks), never by a frame timer accelerated by a hitch.
			var start=meter.get_pushed_frames()
			var until=Time.get_ticks_msec()+450
			meter.clear_buffer()
			while meter.get_pushed_frames()-start<3072 and Time.get_ticks_msec()<until:await process_frame
			check(meter.get_pushed_frames()-start>=3072,"音乐总线没有完成停声交接")
			var quiet=await audio_peak()
			check(quiet<.00001,"静音后音乐仍有信号 "+str(quiet))
		else:check(theme(),"调音量时错曲或中断")
	key(KEY_ESCAPE)
	await frame(p.t+.32)
	key(KEY_M)
	check(p.muted and not p._music.playing and not p._bed.playing,"总静音未关音乐与环境声")
	key(KEY_M)
	await frame(p.t+1.06)
	check(theme() and p._bed.playing,"解除静音未续奏")

func phase_music(phase:int):
	if not check(theme() and not p._old_music.playing,"进入第%d幕时乐曲不对"%phase):return
	var voice=p._music.get_stream_playback()
	if phase==1:
		playing=voice
		positions.clear()
		peaks.clear()
	check(voice==playing and p._mix==1.,"换幕重启了押日兽乐曲")
	var before=p._music.get_playback_position()
	var peak=await audio_peak()
	var now=p._music.get_playback_position()
	var duration=p._music.stream.get_length()
	check(peak>.0001 and fposmod(now-before,duration)>.015,"乐曲未实际输出或播放停滞 "+str([before,now,peak,p._music.volume_db,AudioServer.get_bus_peak_volume_left_db(music_bus,0)]))
	positions.append(snappedf(now,.01))
	peaks.append(snappedf(peak,.00001))
	if phase==3:
		check(positions.size()==3 and peaks.size()==3,"三幕音频采样不全")
		print("音频 ",AudioServer.get_driver_name()," ",vp.size.y,"p boss112.ogg 播放秒 ",positions," 峰值 ",peaks)
		playing=null

func return_to_counter(manual:bool)->bool:
	# 第三站还没叩门。自动和手动两条入口都必须回到收信处，不能跳过对白进战。
	var before=p.v.save_data()
	if not check(before.page.kind=="fourth" and before.page.step==2 and before.page.text==Last.BEAST and before.path==[1,0],"叩门前站点不符"):return false
	click("pause")
	await frame(p.t+.25)
	if manual:
		click("save")
		await frame(p.t+.25)
		click("slot_pick",2)
		await frame(p.t+.25)
		if not check(p.modal=="save" and Slots.FILES[2] in p.memory,"战前手动存档失败"):return false
		click("back")
		await frame(p.t+.25)
	click("home")
	await frame(p.t+.35,"before_home")
	if not check(p.screen=="home" and p._can_continue and not p._checkpoint.has("fight"),"战前自动档成了战斗档"):return false
	if manual:
		click("load")
		await frame(p.t+.3,"before_load")
		click("slot_pick",2)
		await frame(p.t+.25)
		if not check(p.modal=="restore_slot","未能读取战前手动档"):return false
		click("slot_confirm")
	else:click("resume")
	await frame(p.t+2.6,"before_counter")
	if not check(p.screen=="run" and p.modal=="" and p.v.d==before and p.fight.s.is_empty(),"续读丢失准备或提前开战"):return false
	check(p.hits.any(func(h):return h[1]=="choose" and h[2]==0),"续读后无法叩门")
	check(seen("收信处") and seen("押日兽") and not seen("印底粘着"),"战前读档出现错误叙述")
	return true

func start(res:int):
	spot="%d 叩门"%vp.size.y
	p.release_pointer()
	p._modal_stack.clear()
	p.modal=""
	p._motion=true
	p._touch_mode=false
	p._until=0.
	p._transition=-1.
	p._battle_result.clear()
	p.screen="run"
	p.crew=0
	p.difficulty=5
	p._record.rank_clears={"0":4}
	p._record.merge(entry.record,true)
	p.v=p.make_voyage()
	p.fight=p.make_fight()
	if not check(p.v.load_data(entry.voyage),"两次实航未能接入旧邮局"):return false
	var d=p.v.d
	if not check(d.rules==7 and d.page.step==0 and d.hp==68 and d.turns==59 and d.plays==134,"前三章进度异常"):return false
	check(d.relics==MATERIALS and "0_46+" in d.deck and d.deck.size()==16,"先前领取的信物和升级牌已改变")
	p.enter_stage()
	await frame(p.t+.45)
	for i in [1,0]:
		if res==0:click("choose",i)
		else:
			key(KEY_1+i)
			check(p.overlay_index==i,"进门或小睡不能预选")
			key(KEY_ENTER)
		await frame(p.t+.4)
		if not check(d.path.back()==i and d.hp==68 and d.hp==d.max_hp,"上一战已回满，进门与小睡不叠加生命"):return false
	if not await return_to_counter(res==0):return false
	d=p.v.d
	if res==0:click("choose",0)
	else:key(KEY_ENTER)
	if not check(d.stage=="battle" and d.page.get("battle_seed")==171958216,"叩门种子"):return false
	opening=p.fight.save_data()
	check(opening.hand==DRAW and opening.hp==68 and opening.foe_hp==480,"原局开场失配")
	check(not Slots.decode(p,Slots.snapshot(p)).is_empty(),"入场存档无法恢复")
	await frame(p.t+.03)
	var curtain=p.board._curtain
	check(curtain.active(p.t),"未见首领幕")
	await frame(curtain._starts+.62,"00_gate")
	title(1)
	await frame(curtain._ends+.02)
	check(p.board._cast.arrivals.active(p.t),"入场未接续")
	await frame(p.t+.36,"01_arrival")
	await frame(p.t+1.23)
	check(p.fight.s==opening and p.hd.running,"入场遮挡或改变结算")
	return true

func title(phase:int):
	check(["一","二","三"][phase-1] in p.seals and "幕" in p.seals,"换幕印章错误")
	check(seen(ACTIONS[phase-1]),"前幕招式带入下一幕")
	skin(phase,false)

func skin(phase:int,on_board:bool=true):
	var image=SKINS[phase-1]
	check(p.drawings==[image],"预期第%d幕画像 %s，实际 %s"%[phase,image,str(p.drawings)])
	if not on_board:return
	var body=p.board._actor_pose.target
	check(body.phase==phase,"身体切换过早 "+str(body.phase))
	check(body.local==ORIGINS[phase-1] and body.fire.is_equal_approx(body.root*(body.box.position+body.box.size*ORIGINS[phase-1]/300.)),"第%d幕发力点偏离原画"%phase)

func inspect(i:int):
	var s=p.fight.view()
	var name=ACTIONS[i]
	if not check(not p.board._aim.slots.is_empty(),"敌位缺失"):return
	var target=p.board._aim.slots[0]
	skin(i+1)
	check(seen(["第一幕","第二幕","第三幕"][i]),"没有标明当前幕")
	for ratio in [.77,.47]:
		var aligned=false
		for bar in p.bars:
			var expected=bar.position+Vector2(bar.size.x*ratio,0)
			if p.notches.any(func(pt):return pt.distance_to(expected)<.5):aligned=true
		check(aligned,"血条刻度缺失 "+str(ratio))
	check(target.order_word==name and seen(name),"未显示本幕招式 "+name+" "+str(target.order_word))
	var strike=p.intel.strike_label(target.record)
	check(seen(preload("res://scripts/targeting.gd").strike_number(target.record)) and not seen(strike),"常驻攻击数值与详细说明混淆")
	check(seen("末战不可寄信") and s.last_battle and not s.can_mail,"终战未封邮")
	check(not p.hits.any(func(h):return h[1]=="mail"),"封邮仍可点")
	var before=p.fight.save_data()
	motion(target.intent_rect.get_center())
	await frame(p.t+.02)
	await frame(p.t+.2)
	check(seen(strike) and p.intel.pinned.is_empty(),"悬停未见当轮招式 "+name)
	motion(Vector2(851,448))
	await frame(p.t+.14)
	check(not seen(target.record.intent) and not seen(strike),"移出后仍留着招式详值")
	click("intent",0)
	await frame(p.t+.18,"%d1_note"%(i+1))
	check(p.intel.pinned=="intent" and seen(strike),"鼠标未展开预告 "+strike)
	var layout=p.intel._intent_layout(p,[],target.record.name,strike,target.record.trait)
	if check(not layout.is_empty(),"没有招式详情空间"):
		check(layout.fs>=20 and Rect2(0,0,p.w,p.h).encloses(layout.r),"招式详情出界或过小")
		check(not layout.r.intersects(target.intent_rect),"招式详情挡住印章")
		for line in layout.rows:check(seen(line),"缺少拆招说明 "+line)
	key(KEY_I)
	await frame(p.t+.16)
	check(p.intel.pinned.is_empty() and before==p.fight.s,"收起查看改变了手牌或生命")

func act_card(ch:String,example:bool)->bool:
	var before=p.fight.view()
	if ch in "123":
		key(KEY_Q)
		await frame(p.t+.22,"12_skill" if example else "")
		if not check(p.modal=="ability","无法打开战技"):return false
		click("art",int(ch)-1)
		if not check(p.fight.s.art_count==before.art_count+1,"战技失效 "+ch):return false
	else:
		var index="abcdefghij".find(ch)
		if not check(index in range(before.hand.size()),"手牌位置失配 "+ch+str(before.hand)):return false
		key(KEY_1+index)
		if not check(p.selected==index,"数字键未选到手牌 "+ch):return false
		if example:
			await frame(p.t+.23,"11_card")
			check(seen("末战不可寄信") and not p.hits.any(func(h):return h[1]=="mail"),"选牌后封邮失效")
		key(KEY_ENTER)
		if not check(p.fight.view().plays==before.plays+1,"未打出 "+before.hand[index]+str(before.hand)):return false
	if example:
		if not check(not p.board._events.is_empty(),"指定回合没有出手动作 "+ch):return false
		var e=p.board._events.back()
		await frame(e.time+e.hit_time+.013,"13_hit" if ch not in "123" else "14_art")
		check(e.enemy==112 and not p.hd.duel.hits.is_empty(),"动作缺失 "+ch)
	await frame(p.t+1.26)
	return true

func ink_frame(now:float,turn:int,ms:int,lost_colour:bool=false):
	var stage=PHASE[turn]
	var suffix="ink%d_%03d"%[stage,ms] if turn in KEY_TURNS or lost_colour else ""
	if lost_colour:suffix+="_two_colours"
	await frame(now+ms*.001,suffix)
	var duel=p.hd.duel
	var actor=p.board._actor_pose.target
	var hero=p.board._actor_pose.player
	high_water=maxi(high_water,duel.vertices)
	var strokes=duel.hits.filter(func(track):return track.enemy_side and track.enemy==112)
	if ms<=300:check(not strokes.is_empty(),"没有铜印出招 "+str(ms))
	for a in strokes:
		check(a.phase==stage and a.pattern==TAGS[stage-1],"提前染成下一幕")
		check(a.tip.is_equal_approx(actor.fire),"起笔与爪或口部脱离")
		check(a.target.is_equal_approx(hero.guard if a.guarded else hero.heart),"命中点不在护盾或胸前")
	# Project the actual opaque stroke edges. The soft penumbra is excluded.
	if duel.vertices>0 and not strokes.is_empty() and strokes.size()==duel.hits.size():
		var local=duel.lens.global_transform.affine_inverse()
		var top=1000.
		var bottom=0.
		for i in duel.vertices:
			if duel._channels[i].x in [1.,6.]:continue
			var pos=local*duel._points[i]
			var y=duel._cy+pos.y/(pos.z*duel._tan)
			top=minf(top,y)
			bottom=maxf(bottom,y)
		check(top>138. and bottom<586.,"出招碰到血条或手牌 "+str([ms,top,bottom]))

func contact(now:float,turn:int,beat:int,blocked:Array,cracks:Array,notes:Array,branch:String):
	var at=Score.FOE_HIT+beat*Score.FOLLOW
	var caption="hit_%d"%(turn+1)+branch+("_second" if beat>0 else "")
	if cracks[beat]:
		await frame(now+at+.005)
		check(notes.any(func(n):return is_equal_approx(n.at,at) and n.key=="guardbreak"),"没有先响起破盾声 "+caption)
	await frame(now+at+(.036 if cracks[beat] else 0.)+.015,caption)
	var matches=p.hd.duel.hits.filter(func(a):return a.enemy_side and a.enemy==112 and a.hit==beat)
	if not check(matches.size()==1,"逐击轨迹缺失或重叠 "+caption):return
	var line=matches[0]
	var hero=p.board._actor_pose.player
	check(absf(line.impact-.015)<.001 and line.strokes==blocked.size(),"落笔时间或连击数不符 "+caption)
	check(line.phase==PHASE[turn] and line.tip.is_equal_approx(p.board._actor_pose.target.fire),"命中时起笔脱离原画")
	check(line.broken==cracks[beat] and line.guarded==blocked[beat] and line.target.is_equal_approx(hero.guard if blocked[beat] else hero.heart),"实际受力点错误 "+caption)
	var sounds=["shield","parry"] if blocked[beat] else (["guardbreak"] if cracks[beat] else ["heavy","impact"])
	check(notes.any(func(n):return is_equal_approx(n.at,at) and n.key in sounds),"命中声与实际格挡不同步 "+caption)

func finish(turn:int,branch:String="")->bool:
	var lost_colour=branch=="_two_colours"
	var direct=branch=="_direct"
	var old=p.fight.view()
	var count=2 if lost_colour else HITS[turn]
	var damage=9 if direct else PER_HIT[turn]
	var next_phase=PHASE[turn+1]
	var foe=222 if direct else (224 if lost_colour else END_HP[turn])
	check(old.foe_hp==foe and old.hits==count and old.per_hit==damage,"回合末实测 "+str([old.foe_hp,old.hits,old.per_hit]))
	# 第六轮牌击过线。第九轮剩 229 生命，截击拆成 6+4，反弹 3+2 才过线。
	check(old.phase_warning==(turn==5 or direct),"换幕预告与出手前血线不符")
	var cut=old.cut
	var shield=old.block
	var reflected=0
	var bypass=0
	var injury=0
	var blocked=[]
	var cracks=[]
	for i in count:
		var caught=mini(damage,cut)
		cut-=caught
		reflected+=ceili(caught*.5)
		var absorbed=mini(shield,damage-caught-(bypass if i==0 else 0))
		shield-=absorbed
		blocked.append(damage==caught+absorbed)
		cracks.append(absorbed>0 and damage>caught+absorbed)
		injury+=damage-caught-absorbed
	var now=p.t
	key(KEY_E)
	if not check(p.fight.s.turn==turn+2,"无法结束回合"):return false
	var report=p.fight.s.last_attack

	var hp=66 if direct else (65 if lost_colour else AFTER_HP[turn])
	check(p.fight.s.hp==hp and old.hp-p.fight.s.hp==injury,"实际格挡或失血不符")
	check(report.hits==count and report.per_hit==damage and report.get("pierced",0)==bypass and report.reflected==reflected and report.loss==injury,"预告与逐击战报不符")
	check(p.fight.s.phase==next_phase,"出招后进入了错误的幕")
	if turn==8 and not direct:check(p.fight.s.foe_hp==224 and reflected==5,"第二幕未由两次截击推过血线")
	if p._motion:
		if not check(not p.board._events.is_empty(),"末招无事件"):return false
		var e=p.board._events.back()
		check(e.pattern==TAGS[old.phase-1] and e.kind==KIND[old.phase-1],"出招与预告不符 "+e.pattern+" / "+e.kind)
		check(e.loss==old.hp-p.fight.s.hp and e.hits==old.hits,"出手与实际失血不符")
		check(e.phase==(old.phase!=next_phase) and e.attack_phase==old.phase,"出招动作提早换幕")
		check(is_equal_approx(e.hit_time,Score.FOE_HIT) and e.power==damage and e.pierced==bypass and e.reply==reflected,"音画落点或伤害事件错位")
		var notes=p.score._notes(p,old,p.fight.view(),"end",-1)
		if detailed and turn in KEY_TURNS:
			for ms in [42,76,110,145]:await ink_frame(now,turn,ms,lost_colour)
		await ink_frame(now,turn,180,lost_colour)
		skin(old.phase)
		check(seen(ACTIONS[old.phase-1]),"落招前已换成下一招")
		check(p.hd.duel.hits.any(func(track):return track.enemy_side and track.pattern==e.pattern),"没有对应敌招轨迹")
		if detailed and turn in KEY_TURNS:
			for ms in [212,244]:await ink_frame(now,turn,ms,lost_colour)
		await contact(now,turn,0,blocked,cracks,notes,branch)
		check(e.loss==injury,"击中时伤害与盾不符")
		skin(old.phase)
		if detailed and turn in KEY_TURNS:
			for ms in [300,330]:await ink_frame(now,turn,ms,lost_colour)
		for beat in range(1,count):await contact(now,turn,beat,blocked,cracks,notes,branch)
		if detailed and turn in KEY_TURNS:
			for ms in [360,400,455]:await ink_frame(now,turn,ms,lost_colour)
		if e.phase:
			var curtain=p.board._curtain
			await frame(now+.488,"prior_%d"%p.fight.s.phase+branch)
			check(not curtain.active(p.t) and curtain.prior_form(p.t),"0.49 秒前已换幕")
			skin(old.phase)
			if reflected>0:
				await frame(now+.525,"counter_%d"%p.fight.s.phase+branch)
				skin(old.phase)
				check(seen("反击") and not seen("反击 %d"%reflected) and seen("第 %d 回合"%old.turn),"反击未落到上一幕或重复报数")
				var receipts=p.labels.filter(func(row):return row[0]=="-%d"%(reflected-old.foe_block) and row[1].get_center().x>900.)
				check(receipts.size()==1,"敌人身上的反击失血数字应只写一次")
				check(p.hd.duel.hits.any(func(a):return a.style=="counter" and absf(a.impact-.025)<.001),"反击轨迹被提前盖住")
			await frame(now+.94,"change_%d"%p.fight.s.phase+branch)
			check(curtain.active(p.t),"换幕未播放")
			title(p.fight.s.phase)
	else:
		await frame(now+.94,"reduced" if turn==5 else "")
		check(not p.board._curtain.active(p.t) and not p.hd.duel.active and p.board._events.is_empty(),"低动效仍在演出")
		skin(p.fight.s.phase)
	await frame(now+2.1)
	check(not p.hd.duel.active and p.hd.duel.hits.is_empty(),"敌招收势后仍留墨")
	skin(p.fight.s.phase)
	return true

func assistance():
	var before=p.fight.save_data()
	# 拿起第二张手牌，越过施放线，再拖往已经封起的邮口。
	var hand=p.hits.filter(func(h):return h[1]=="hand" and h[2]==1)
	if check(hand.size()==1,"没有可拖出的第二张牌"):
		var source=hand[0][0].get_center()
		var slot=p.board.mail_zone(p).get_center()
		button(source,true)
		motion(Vector2(source.x,508))
		motion(slot)
		await frame(p.t+.11)
		check(p.lifting and not p._at_mail(slot),"拖入终站仍能寄信")
		button(slot,false)
		motion(Vector2(851,448))
		await frame(p.t+.6)
		check(p.fight.s==before and p.modal=="" and p.pointer_id==-2,"终站误寄或误出牌")
	for action in ["buffs","deck","help","owned"]:
		if action=="owned":key(KEY_L)
		else:click(action)
		await frame(p.t+.3,"aid_"+action if action in ["buffs","owned"] else "")
		if not check(p.modal==action,"无法打开 "+action):return
		key(KEY_ESCAPE)
		await frame(p.t+.3)
		check(p.modal=="" and p.fight.s==before,"查看 "+action+" 改变了战况")

func pause_home(toggle:bool):
	click("pause")
	await frame(p.t+.3)
	if not check(p.modal=="pause","暂停失败"):return false
	if toggle:
		var was=p._motion
		click("motion")
		await frame(p.t+.3)
		if not check(p._motion!=was,"未切换动效"):return false
	click("home")
	await frame(p.t+.4,"home" if toggle and not p._motion else "")
	return check(p.screen=="home" and p._can_continue,"未能存档退回邮局")

func resume_fight():
	var before=p.fight.save_data()
	var story=p.v.save_data()
	if not await pause_home(false):return false
	click("resume")
	await frame(p.t+.39,"resume")
	if not check(p.screen=="run" and p._on_board() and p.v.d==story and p.fight.s==before,"续打没有保留盘面"):return false
	skin(before.phase)
	return check(not p.board._curtain.active(p.t) and p.board._cast.arrivals.variation==-1,"续打重播入场")

func restart(motion:bool):
	if not await pause_home(true):return false
	click("retry_battle")
	await frame(p.t+.24)
	if not check(p.modal=="retry","未弹出重开确认"):return false
	click("confirm_retry")
	await frame(p.t+.33)
	if not check(p._on_board() and p.fight.s==opening,"从头再战换了起手或沿用旧伤"):return false
	check(p._motion==motion and p.board._curtain.active(p.t)==motion,"重开没有沿用动效偏好")
	if motion:
		key(KEY_1)
		await frame(p.t+.16)
		check(not p.board._curtain.active(p.t) and p.selected==-1,"跳过幕布时误选牌")
	await frame(p.t+1.5)
	return check(not p.board._cast.arrivals.active(p.t) and p.fight.s==opening,"重开后出现第二次入场")

func reduced_and_retry():
	# 同一首轮先续打，再从头打。低动效照原手序跨入第二幕，复战不留旧状态。
	if not await act_card("c",false):return false
	if not await resume_fight():return false
	if not await restart(false):return false
	for turn in 6:
		for ch in MOVES[turn]:
			if not await act_card(ch,false):return false
		if not await finish(turn):return false
	if not check(p.fight.s.phase==2 and p.fight.s.hp==68,"低动效丢失换幕或守住的伤害"):return false
	return await restart(true)

func alternative(turn:int)->bool:
	# 两次都从快速档真实复盘，再回到同一手牌走原路。
	var direct=turn==8
	var before=p.fight.save_data()
	key(KEY_F5)
	await frame(maxf(p.t+.45,p._flash_until+.03))
	if not check(Slots.FILES[1] in p.memory,"无法留下快速档"):return false
	var branch="_direct" if direct else "_two_colours"
	for ch in ("cfa" if direct else "fd"):
		if not await act_card(ch,false):return false
	var now=p.fight.view()
	if direct:
		if not check(now.cut==0 and now.foe_hp==222 and now.foe_block==0 and now.phase_warning,"未重现直接过线的血线"):return false
	else:
		# 第十轮改留两色，落款改为两击，41 盾下净失 3 血。
		if not check(now.block==41 and now.mechanic_progress.value==2 and not now.mechanic_progress.met,"未重现两色收手"):return false
	key(KEY_I)
	await frame(p.t+.25,"ready_%d"%(turn+1)+branch)
	var intent="涂日 9×2" if direct else "落款 22×2"
	var shown="涂日 攻击2次，每次9点伤害" if direct else "落款 攻击2次，每次22点伤害"
	check(seen(shown) and now.intent==intent,"另一路的敌招预告有误")
	key(KEY_I)
	await frame(p.t+.25)
	if not await finish(turn,branch):return false
	key(KEY_F9)
	await frame(p.t+.25)
	if not check(p.modal=="restore_slot","快速档缺少恢复确认"):return false
	key(KEY_ENTER)
	await frame(p.t+.4)
	return check(p._on_board() and p.fight.s==before and not p.board._curtain.active(p.t),"未能回到同一幕同一手牌")

func duel(res:int):
	if not await start(res):return
	if res==0:
		await music_options()
		await assistance()
		if not await reduced_and_retry():return
	for turn in MOVES.size():
		spot="%d 第%d轮"%[vp.size.y,turn+1]
		var phase=PHASE[turn]
		if not check(p.fight.s.phase==phase,"幕序错误"):return
		if turn==0 or phase!=PHASE[turn-1]:
			await frame(p.t+.1,"%d0_plate"%phase)
			await phase_music(phase)
			await inspect(phase-1)
		if turn in [8,9] and res==0:
			if not await alternative(turn):return
		# 三幕连续采音后再退回主菜单，菜单切曲和战中换幕要分开核验。
		if turn==9 and res==1:
			if not await resume_fight():return
		for i in MOVES[turn].length():
			if not await act_card(MOVES[turn][i],turn==2 and i in [0,1]):return
		if turn<MOVES.size()-1:
			var state=p.fight.view()
			var progress=state.mechanic_progress
			check(progress.value==PROGRESS[turn] and progress.met==(progress.value==progress.target),"反制进度不符")
			if turn in [5,7,8,9]:
				key(KEY_I)
				await frame(p.t+.18,"ready_%d"%(turn+1))
				check(seen(p.intel.strike_label(p.board._aim.slots[0].record)),"主动查阅没有更新减伤")
				check(seen("下轮换幕")==state.phase_warning,"换幕标签与真实血线不符")
				key(KEY_I)
				await frame(p.t+.2)
			if not await finish(turn):return
	var last=p.fight.view()
	if not check(last.outcome=="win" and last.hp==48 and last.turn==16 and last.plays==35 and last.art_count==11,"十六轮终局错误 "+str([last.hp,last.turn,last.plays])):return
	p._settle_battle()
	await frame(p.t+1.1,"40_receipt")
	check(p.v.d.hp==p.v.d.max_hp,"终战胜利后未立即回满")
	check(p.v.info().kind=="fourth" and p.v.info().step==3,"胜后收据未到")
	check(p._music_name=="letter" and p._music.playing and not p._old_music.playing,"揭开收据后未换曲")

func run():
	entry=Route.opening()
	if not check(not entry.is_empty(),"首胜与覆海原始指令未能复演"):
		quit(1)
		return
	var args=OS.get_cmdline_user_args()
	detailed="--strokes" in args
	if args:
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.size=SIZES[0]
	root.add_child(vp)
	p=Desk.new()
	vp.add_child(p)
	audio_setup()
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.t=4.
	for res in (1 if "--short" in args else 2):
		vp.size=SIZES[res]
		p.size=vp.size
		p.set_typeface(res==1)
		await process_frame
		await duel(res)
		check(p.gaps.is_empty(),"缺字 "+"".join(p.gaps.keys()))
	p._stop_audio()
	playing=null
	await create_timer(.22).timeout
	vp.queue_free()
	await process_frame
	AudioServer.remove_bus(AudioServer.get_bus_index("SealReviewMusic"))
	AudioServer.remove_bus(AudioServer.get_bus_index("SealReviewSilent"))
	print("押日兽实战 ",tests," 项，",errors," 项失败，",saved," 张校样，最多 ",high_water," 个光轨顶点")
	quit(int(errors>0))
