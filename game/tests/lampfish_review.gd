extends SceneTree
## C、J 两条实走航线与同档分支。无图形模式验规则，图形模式另验事件与原卡、升级卡。
## Godot --headless --path game --script res://tests/lampfish_review.gd
## Godot --path game --audio-driver Dummy --script res://tests/lampfish_review.gd -- "截图绝对目录"
const Review=preload("res://tests/level_review.gd")
const Bookmark=preload("res://tests/route_bookmark.gd")
const Voyage=preload("res://tests/archived_voyage.gd")
const Fight=preload("res://tests/archived_fight.gd")
const Shore=preload("res://scripts/shore_events.gd")
const Lantern=preload("res://scripts/lampfish.gd")
const NIGHT="1_02"
const LAMPS={"1.3":16,"2.1":17,"3.3":18}
const MAIL_AT_EVENT={16:NIGHT,17:"1_32+",18:""}
# 只核对玩家看到的起手。进入第三章前，C 和 J 的操作完全相同。
const OPENINGS={
	"1.2":[439572663,3,0,["1_03","1_01","1_02","1_00","1_00"]],
	"1.4":[239262242,4,1,["1_02","1_00","1_01","1_01","1_02"]],
	"2.4":[888056437,4,2,["1_32+","1_00","1_00","1_03","1_02+","1_01"]],
	"C3.6":[1821118681,3,0,["1_03","1_02","1_31","1_00","1_50+","1_32+"]],
	"J3.6":[187010160,3,0,["1_00","1_03","1_32+","1_03","1_02","1_37"]]
}
class Post extends "res://tests/archived_post.gd":
	var words=[]
	var lines=[]
	var artwork=[]
	var missing={}
	var watching=false
	var smallest=999
	func _read(path):return {"muted":true} if path==SETTINGS else {}
	func _write(_path,_data):return true
	func _erase_backup():pass
	func _draw():
		words.clear()
		lines.clear()
		artwork.clear()
		missing.clear()
		smallest=999
		super._draw()
	func picture(r:Rect2,key:String,index:int=0,cols:int=1,rows:int=1,fit=false,pad:float=0,tint:Color=Color.WHITE,anchor:Vector2=Vector2(0.5,0.5)):
		if key=="lampfish" and _tex(key)!=null:artwork.append([index,cols,rows])
		super.picture(r,key,index,cols,rows,fit,pad,tint,anchor)
	func brush(r:Rect2,text:String,fs:float,color:Color,align:int=1):
		words.append(text)
		super.brush(r,text,fs,color,align)
	func wrap(r:Rect2,text:String,fs:float,color:Color,align:int=0,bold:bool=false):
		watching=modal=="" and text!="" and text==v.d.get("page",{}).get("text","")
		super.wrap(r,text,fs,color,align,bold)
		watching=false
	func txt(r:Rect2,text:String,fs:float,color:Color,align:int=1,bold:bool=false):
		words.append(text)
		for c in text:
			if c.unicode_at(0)>127 and not font.has_char(c.unicode_at(0)):missing[c]=true
		if watching and text!="" and r.has_area():
			lines.append(text)
			smallest=mini(smallest,roundi(fs))
		super.txt(r,text,fs,color,align,bold)

var checks=0
var errors=0
var spot=""
const SIZES={"wide":Vector2i(1600,900),"tablet":Vector2i(1280,800),"phone":Vector2i(844,390)}
var device="wide"
var pages={}
var vp:SubViewport
var p:Post
var output=""
var frames=0

func _initialize():
	call_deferred("run")

func check(ok:bool,reason:String)->bool:
	checks+=1
	if not ok:
		errors+=1
		if errors<=18:printerr("FAIL ",spot," ",reason)
	return ok

func memory(d:Dictionary,light:bool,letter:String,name:int):
	check(d.light==light and d.get("fish_letter","")==letter and d.get("fish_name",-1)==name,
		"灯鱼记录不符 "+str([d.light,d.get("fish_letter",""),d.get("fish_name",-1)]))

func restored(raw:Dictionary,legacy:bool=false):
	var data=JSON.parse_string(JSON.stringify(raw))
	if legacy:
		data.erase("fish_letter")
		data.erase("fish_name")
		data.erase("fish_carried")
	var v=Voyage.new()
	if not check(v.load_data(data),"旧存档加载失败" if legacy else "航程读回失败"):return null
	if not legacy:check(v.save_data()==raw,"存读改变了航程")
	return v

func choose(v,token:String)->bool:
	var arg=int(token.substr(1)) if token.length()>1 else -1
	return check(v.act("voy_"+Review.COMMANDS[token[0]],arg),"选项失效 "+token+" "+v.info().title)

func begin(v):
	var info=v.info()
	var f=Fight.new()
	f.start(v.d,info.enemy,info.elite,info.battle_seed)
	return f

func opening(v,f,expected:Array):
	var s=f.view()
	check([v.info().battle_seed,s.energy,s.tide,s.hand]==expected,"下一战起手、能量或潮汐变化 "+str(s.hand))
	check(s.delivered==v.d.mail_id and f.save_data().receipt==(v.d.mail_id!=""),"寄件未如期到手")
	var fresh=Fight.new()
	check(fresh.load_data(JSON.parse_string(JSON.stringify(f.save_data()))) and fresh.view()==s,"读回战斗后重复收件")

func event(v,id:int):
	var info=v.info()
	check(v.d.stage=="choice" and info.kind=="event" and info.get("event_id")==id and v.d.chapter==id-15,"相遇的章节或事件编号错误")
	check(info.title==Shore.ENTRIES[id][0] and info.text!="","灯鱼页缺少标题或正文 "+info.title)

func meet(v,key:String,where:String):
	var id=LAMPS[where]
	event(v,id)
	check(v.d.mail_id==MAIL_AT_EVENT[id],"在途邮件与灯鱼记忆混淆")
	memory(v.d,id>16,NIGHT if id>16 else "",0 if id==18 else -1)
	var info=v.info()
	if id==18:
		check("小舟" in info.text and info.options[1].label==Lantern.REPLY_NAMES[1],"第三次相遇没有认出值夜单或鱼名")
	else:check("值夜" in info.text,"救鱼时的寄件没有留下线索")
	var copies=[v.d.deck.count(NIGHT),v.d.deck.count(NIGHT+"+")]
	check(copies==([2,0] if id==16 else [1,1]),"值夜副本数变化")
	var raw=v.save_data()
	var old=restored(raw,true)
	if old!=null:
		memory(old.d,id>16,"",-1)
		check(old.d.mail_id==v.d.mail_id and old.d.deck==v.d.deck and old.d.rng==v.d.rng,"旧航程改变寄件、牌组或随机序列")
		event(old,id)
	if key=="C" or id==18:pages[key+str(id)]=raw
	print(spot," ",v.info().title,"  在途 ",v.d.mail_id,"  值夜 ",copies)

func sail(key:String):
	var route=Review.ROUTES[key]
	var v=Voyage.new()
	# C and J preserve the original chest choices and merchant stock.
	v._start_chart(route.start[0],route.start[1],route.start[2])
	var foes=[]
	var stages=[]
	var arts=0
	var peak=0
	for chapter in route.chart.size():
		var stations=route.chart[chapter].split("/")
		for i in stations.size():
			var where="%d.%d"%[chapter+1,i]
			spot=key+where
			for token in stations[i].split(" ",false):
				if token.begins_with("!"):
					if not check(v.d.stage=="battle","未进入战斗"):return
					var fight=begin(v)
					var mark=key+where if where=="3.6" else where
					if mark in OPENINGS:opening(v,fight,OPENINGS[mark])
					foes.append(v.info().enemy)
					for code in token.substr(1):
						peak=maxi(peak,fight.view().hand.size())
						arts+=int(code in "123")
						if not check(Bookmark.move(fight,code),"战斗指令失效 "+code):return
					var report=fight.view()
					if where=="1.2":check(report.sent==NIGHT,"海盗猴一战未寄值夜")
					if not check(report.outcome=="win" and v.finish_battle(report),"结算失败"):return
				else:
					if key=="C" and token.begins_with("n") and where in ["2.1","3.3"]:
						# 旧档存于靠岸前，必须能读出普通剧情，不能凭当下在途牌虚构名字或旧信。
						var old=restored(v.save_data(),true)
						if old==null or not choose(old,token):return
						event(old,LAMPS[where])
						memory(old.d,true,"",-1)
						check(old.info().text==Shore.ENTRIES[LAMPS[where]][1],"旧档无旧信却出现专属来信")
					if not choose(v,token):return
					if token.begins_with("n") and where in LAMPS:
						meet(v,key,where)
						stages.append(v.info().get("event_id",-1))
						v=restored(v.save_data())
						if v==null:return
					if token.begins_with("e") and where in LAMPS:
						memory(v.d,true,NIGHT,0 if chapter>0 else -1)
						check(v.d.get("fish_carried",-1)==(1 if chapter==2 else -1),"最后一程的托付记录错误")
						if key=="C":pages["after"+str(LAMPS[where])]=v.save_data()
	var d=v.d
	var totals=[d.wins,d.elites,d.turns,d.plays,arts,peak,d.mail_count,d.hp,d.max_hp,d.gold,d.deck.size(),d.relics.size(),d.seen_events.size(),d.purchase_count,d.upgrades,d.erasures]
	check(stages==[16,17,18] and d.stage=="ending" and v.info().won,"三次相遇或通关缺失")
	check(totals==route.summary and foes==route.foes and d.history==route.seas and d.medals==route.medals,"关卡结果改变 "+str(totals))
	check(d.combo_count==route.combos and d.cargo_log==route.cargo and d.letters==["放海","放海","放海"],"连招、托运或结局改变")
	memory(d,true,NIGHT,0)
	print(key," ",v.info().title,"  ",d.wins," 战 ",d.turns," 轮 ",d.plays," 牌 ",d.hp," 血 ",d.gold," 贝")
	v.start(route.start[0],route.start[1],route.start[2])
	memory(v.d,false,"",-1)
	check(v.d.mail_id=="" and v.d.seen_events.is_empty() and v.d.wins==0 and v.d.get("fish_carried",-1)==-1,"新航程残留旧信或站点")

func first_forks():
	spot="C1.2"
	# 从同一场第一轮已打完稳舵、破浪锚的真实存档出发，只使用可见手牌。
	var start=Bookmark.open("C1.2")
	if not check(not start.is_empty(),"找不到渡口"):return
	for k in "bc":
		if not check(Bookmark.move(start.fight,k),"渡口共同开局错误"):return
	var raw=JSON.stringify(start.fight.save_data())
	for branch in [
		["night","B.aba<2.a",NIGHT,3,OPENINGS["1.4"]],
		["ram","A.aba<2.a","1_03",3,[239262242,4,1,["1_03","1_00","1_01","1_01","1_02"]]],
		["none","b.bab2","",2,[239262242,3,2,["1_00","1_01","1_01","1_02","1_03"]]]]:
		spot="C1.2 "+branch[0]
		var v=restored(start.voyage.save_data())
		var f=Fight.new()
		if v==null or not check(f.load_data(JSON.parse_string(raw)),"渡口战斗读回失败"):return
		check(f.view().hand==["1_03",NIGHT,"1_00"] and f.view().energy==1,"投递前同手不同能量")
		for k in branch[1]:
			if not check(Bookmark.move(f,k),"出牌失败 "+k):return
		var result=f.view()
		if not check(result.outcome=="win" and result.sent==branch[2] and v.finish_battle(result),"分支未能获胜"):return
		check([result.turn,result.plays,result.hp,result.total_3colors,v.d.gold]==[branch[3],6,74,1,88],"渡口分支代价偏移")
		for token in ["v0","k3","n1"]:
			if not choose(v,token):return
		event(v,16)
		memory(v.d,false,"",-1)
		if branch[0]=="none":check(v.info().text==Shore.ENTRIES[16][1],"没寄信时不应出现信封上的字")
		else:check(v.book.card(branch[2]).name in v.info().text,"没有照亮本次寄牌的名字")
		if branch[0]=="night":check(v.save_data()==pages["C16"],"同档重放与 C 线不一致")
		else:pages[branch[0]+"16"]=v.save_data()
		for pick in ["e0","e1","e2","x"]:
			var fork=restored(v.save_data())
			if fork==null or not choose(fork,pick):return
			var rescued=pick in ["e0","e1"]
			memory(fork.d,rescued,branch[2] if rescued else "",-1)
			var annotated=not Lantern.margin(fork.d,NIGHT).is_empty()
			check(annotated==(rescued and branch[2]==NIGHT),"值夜旁注串入其他寄件")
			check(fork.d.mail_id==branch[2],"救鱼改变了投递")
			if pick!="e1":continue
			fork=restored(fork.save_data())
			if fork==null or not choose(fork,"n0"):return
			check(fork.d.gold==59 and fork.d.hp==74,"船票结算改变")
			opening(fork,begin(fork),branch[4])

func name_forks():
	spot="C2.1 取名"
	for i in [-1,0,1,2]:
		var v=restored(pages["C17"])
		if v==null:return
		if i>=0:check(["小舟","小满","小路"][i] in v.info().options[i].label,"名字与选项不符")
		if not choose(v,"x" if i<0 else "e"+str(i)):return
		memory(v.d,true,NIGHT,i)
		var resumed=restored(v.save_data())
		if resumed==null:return
		memory(resumed.d,true,NIGHT,i)
		check(resumed.d.mail_id=="1_32+","取名不应改变此刻在途的断龙骨+")
		if i<0:check(resumed.d.stage=="map" and resumed.d.floor==1,"跳过取名未正常返航")
		var note=Lantern.margin(resumed.d,NIGHT)
		if i<0:check(note==Lantern.FIRST[1],"没取名却留下了署名")
		else:check(Lantern.NAMES[i] in note,"旁注署名与选择不符")

func final_forks():
	spot="C3.3 回应"
	for i in [-1,0,1,2]:
		var v=restored(pages["C18"])
		if v==null or not choose(v,"x" if i<0 else "e"+str(i)):return
		var resumed=restored(v.save_data())
		if resumed==null:return
		memory(resumed.d,true,NIGHT,0)
		check(resumed.d.get("fish_carried",-1)==i,"第三次托付丢失")
		check((Lantern.margin(resumed.d,NIGHT)==Lantern.KEPT[1])==(i==1),"未值更却出现值更的旁注")
		if i==1:check(resumed.d.hp==82 and resumed.d.gold==229,"值更时旧有疗伤或邮贝发生变化")

func frame(label:String):
	p._process(.55)
	await RenderingServer.frame_post_draw
	frames+=1
	check(not p.portrait and p.w==1600 and p.h==900 and p.size==Vector2(vp.size),"横屏画布错误 "+device)
	var bounds=Rect2(0,0,p.w,p.h)
	for hit in p.hits:
		var top=p.at(hit[0].get_center()*p.zoom+p.offset)
		check(bounds.encloses(hit[0]) and top and top[1]==hit[1] and top[2]==hit[2],"控件越界或遮挡 "+str(hit))
	check(p.missing.is_empty(),"缺字 "+str(p.missing.keys()))
	if output!="":
		var image=vp.get_texture().get_image()
		check(image.get_size()==vp.size and image.save_png(output.path_join(label+".png"))==OK,"保存校样失败 "+label)

func card_after(id:int):
	# 先在画面上选择正线原选项，再看寄牌的详情，核对三个阶段的旁注。
	var hit_index=0 if id==17 else 1
	var hits=p.hits.filter(func(h):return h[1]=="choose" and h[2]==hit_index)
	if not check(not hits.is_empty(),"找不到灯鱼选项"):return
	var point=hits[0][0].get_center()*p.zoom+p.offset
	for down in [true,false]:
		var e
		if device!="wide":
			e=InputEventScreenTouch.new()
			e.index=1
		else:
			e=InputEventMouseButton.new()
			e.button_index=MOUSE_BUTTON_LEFT
		e.position=point
		e.pressed=down
		vp.push_input(e,true)
	var snapshot=pages["after"+str(id)]
	if not check(p.v.save_data()==snapshot,"实机选择与航线结果不符"):return
	p.cat_item=NIGHT
	p._modal("card")
	await frame(spot)
	var note=Lantern.margin(p.v.d,NIGHT)
	check(not note.is_empty() and p.words.has(note),"详情未显示本阶段旁注")
	check(p.words.has("原始") and p.words.has("升级后") and p.words.has("值夜"),"值夜原卡或升级卡详情缺失")
	p.act("back")
	check(p.modal=="" and p.v.save_data()==snapshot,"退出详情改变了航程")

func gallery():
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	p=Post.new()
	vp.add_child(p)
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.screen="run"
	p.crew=1
	for label in SIZES:
		device=label
		var dim=SIZES[label]
		vp.size=dim
		p.size=dim
		var prefix=label+"_"
		for tag in ["C16","C17","C18","J18","ram16","none16"]:
			spot=prefix+tag
			p.v=restored(pages[tag])
			if p.v==null:return
			var info=p.v.info()
			await frame(spot)
			check(p.artwork==[[info.event_id-16,3,1]],"插图缺失或与相遇阶段不符")
			check(p.words.has(info.title.replace(" · ","  ")),"未绘制事件标题")
			check("".join(p.lines).replace(" ","")==info.text.replace("\n","").replace(" ",""),"正文截断")
			check(p.smallest>=15 and p.smallest<999,"正文过小或缺失")
			var buttons=p.hits.filter(func(h):return h[1]=="choose")
			check(buttons.size()==info.options.filter(func(o):return o.enabled).size(),"事件选项数错误")
			check(p.v.save_data()==pages[tag],"绘制改变航程")
			if tag.begins_with("C"):
				spot=prefix+("night" if info.event_id==18 else "night"+str(info.event_id))
				await card_after(info.event_id)
	vp.queue_free()
	await process_frame

func run():
	var args=OS.get_cmdline_user_args()
	if args.size():output=args[0]
	for key in ["C","J"]:sail(key)
	if not errors:first_forks()
	if not errors:name_forks()
	if not errors:final_forks()
	if not errors and DisplayServer.get_name()!="headless":
		if output=="" or check(DirAccess.make_dir_recursive_absolute(output)==OK,"不能创建校样目录"):
			await gallery()
	print("灯鱼  ",checks," 项核对，",frames," 帧校样，",errors," 项失败")
	quit(int(errors>0))
