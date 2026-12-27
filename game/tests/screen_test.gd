extends SceneTree
## Render full campaign screens and verify navigability. Run with a real renderer and --audio-driver Dummy.
## Pass an optional absolute path after -- to save a compact screenshot set for local review.
const Mist=preload("res://scripts/mist_chart.gd")
class RenderPost extends "res://scripts/main.gd":
	var missing={}
	var small={}
	var label_count=0
	func _read(file):return {"muted":true} if file==SETTINGS else {}
	func _write(_file,_data):pass
	func _erase_backup():pass
	func txt(r:Rect2,text:String,fs:float,color:Color,align:int=1,bold:bool=false):
		if text and font:
			label_count+=1
			if fs>=18 and _width(text,roundi(fs))>r.size.x*fs/15.0:
				small[text]=screen+" / "+modal
			for c in text:
				if c.unicode_at(0)>127 and not font.has_char(c.unicode_at(0)):
					missing[c]=1
		super.txt(r,text,fs,color,align,bold)
var target
var p
var out=""
var scenes={}
var errors=0
var controls=0
var frames=0
var covered={}
var captured={}
var prefix=""
var demos=0

func _initialize():
	call_deferred("run")

func _fail(msg):
	errors+=1
	if errors<15:printerr(msg)

func _act(action,arg=-1):
	p.t+=1
	p._until=0
	p.act(action,arg)
	if not p._battle_result.is_empty():
		p.t+=2
		p._process(.02)

func _shot(label,save=true):
	p.t+=.65
	p.queue_redraw()
	await RenderingServer.frame_post_draw
	frames+=1
	var bounds=Rect2(0,0,p.w,p.h)
	if p.hits.size()==0:_fail(label+" has no hit areas")
	for entry in p.hits:
		controls+=1
		if not bounds.encloses(entry[0]):_fail(label+" off canvas "+str(entry))
		var top=p.at(entry[0].get_center()*p.zoom+p.offset)
		if not top or top[1]!=entry[1] or top[2]!=entry[2]:_fail(label+" blocked "+str(entry)+" by "+str(top))
	if out!="" and save and not captured.has(prefix+label):
		captured[prefix+label]=true
		var image=target.get_texture().get_image()
		if image.is_empty():_fail("No frame for "+label)
		else:image.save_png(out+"/"+prefix+label+".png")

func _choose(idx):
	var opt=p.v.info().options[idx]
	if p.v.d.stage=="deckpick":
		p.overlay_page=floori(idx/float(8 if p.portrait else 10))
		_act("inspect",idx)
		await _shot("inspect")
	_act("choose",idx)

func _through(seed_number,hero):
	seed(seed_number)
	_act("new")
	_act("crew",hero)
	_act("difficulty",1)
	await _shot("crew")
	await _shot("crew"+str(hero))
	_act("introduction")
	await _shot("intro"+str(hero))
	_act("back")
	_act("start")
	var loop=0
	while loop<140:
		loop+=1
		if p.modal=="reel":
			await _shot("reel"+str(p.reel_id))
			_act("back")
		if p.modal=="receipt":
			await _shot("receipt")
			_act("back")
		var d=p.v.d
		var info=p.v.info()
		if d.stage=="ending":
			await _shot("ending")
			_act("journal")
			await _shot("journal")
			_act("back")
			_act("finish")
			return
		if d.stage=="battle":
			await _shot("enemy"+str(info.enemy),p.book.is_boss(info.enemy))
			if not covered.has(prefix+"hand"):
				covered[prefix+"hand"]=true
				_act("ability")
				await _shot("ability")
				_act("back")
				var original=p.fight.save_data()
				p.fight._draw(5)
				await _shot("ten")
				_act("hand",4)
				await _shot("ten_pick")
				p.fight.load_data(original)
				p.selected=-1
				_act("hand",0)
				await _shot("hand")
				_act("mail")
				await _shot("send")
				_act("confirm_mail")
				await _shot("sent")
				for key in ["deck","buffs","back","owned","back","back","pause","help","back","back"]:
					_act(key)
					await _shot("battle_"+key,key!="back")
			for action in 140:
				if p.v.d.stage!="battle":break
				var s=p.fight.view()
				var best=-1000.0
				var id=-1
				for i in s.hand.size():
					var c=p.book.card(s.hand[i])
					if c.cost>s.energy:continue
					var score=c.rank+int("伤" in c.text)*4+int("盾" in c.text and s.incoming>0)*3+int(not s.stamps.has(c.suit))*2
					if score>best:
						best=score
						id=i
				if id<0:
					_act("end")
				else:
					_act("hand",id)
					_act("play")
				if p.v.d.stage=="battle" and p.fight.view().phase==2 and p.book.is_boss(info.enemy):
					var phase="phase"+str(info.enemy)
					if not covered.has(prefix+phase):
						covered[prefix+phase]=true
						await _shot(phase)
			continue
		await _shot(info.kind)
		if d.stage=="region":
			var coast=Mist.sea(d.seed_value,d.chapter)
			var buttons=p.hits.filter(func(h):return h[1]=="choose")
			if info.options.size()!=1 or info.options[0].arg!=coast or buttons.size()!=1 or buttons[0][2]!=0:
				_fail("assigned sea and departure button differ")
				return
			if info.options[0].has("enemy") or info.options[0].has("risk"):_fail("gate intelligence in departure")
		if d.stage=="map":
			for o in info.options:
				if o!=Mist.visible(o) or o.get("desc")!="":_fail("berth shown before landing")
		if info.kind=="card" and not covered.has(prefix+"redraw"):
			covered[prefix+"redraw"]=true
			_act("scout")
			await _shot("scout")
			_act("back")
		if info.kind=="relic" and not covered.has(prefix+"relic"):
			covered[prefix+"relic"]=true
			_act("relic_detail",info.options[0].relic)
			await _shot("inscription")
			_act("back")
		if d.stage=="map" and not covered.has(prefix+"port"):
			covered[prefix+"port"]=true
			_act("port",50)
			await _shot("port")
			_act("back")
		var best=-1
		var high=-1000
		for i in info.options.size():
			var o=info.options[i]
			if not o.enabled or o.action=="voy_cancel":continue
			var score=0
			match o.action:
				"voy_region":score=11
				"voy_node":
					if o.kind=="event" and d.floor==0:score+=4
					if o.kind=="shop" and d.gold>24:score+=3
					if o.kind=="camp" and d.hp<d.max_hp-15:score+=4
				"voy_buy":score+=7 if o.kind=="relic" else 3
				"voy_leave","voy_skip":score-=5
				"voy_stamp":score=12 if i==d.chapter-1 else 1
				"voy_card":score=int(p.book.card(o.card).rank)*3
				"voy_challenge":score=10 if i==2 else score
				"voy_camp":score=5 if i==1 and d.hp>d.max_hp*.55 else score
			if score>high:
				high=score
				best=i
		if best<0:
			_fail("No action in "+str(info))
			break
		await _choose(best)
	_fail("stuck in voyage")

func run():
	if OS.get_cmdline_user_args().size():
		out=OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(out)
	target=SubViewport.new()
	target.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(target)
	p=RenderPost.new()
	target.add_child(p)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.set_process(false)
	p.muted=true
	p._motion=false
	for dim in [Vector2i(1440,810),Vector2i(844,390)]:
		target.size=dim
		p.size=dim
		prefix="m_" if dim.x==844 else "w_"
		await process_frame
		await _shot("home")
		_act("office")
		await _shot("office")
		_act("office_tab",1)
		await _shot("relic_office")
		_act("office_tab",2)
		await _shot("letters")
		_act("back")
		_act("options")
		await _shot("options")
		_act("licenses")
		for group in 3:
			_act("overlay_page",group)
			await _shot("license"+str(group))
			if not p.notices.visible or p.notices.text.length()<900:_fail("missing legal notice "+str(group))
		_act("back")
		await _shot("return_to_options",false)
		if p.notices.visible:_fail("license text retained outside the overlay")
		_act("back")
		for r in 2:
			await _through(1038+r, r+(2 if dim.x==844 else 0))
		var real=p._record.duplicate(true)
		for sea in 6:
			for id in p.book.boss_pool(sea):p.Registry.award(p._record,p.crew,sea,id)
		p._record.true_ready=true # Only the layout of the unlocked page.
		p._record.rank_clears={str(p.crew):5}
		p._record.dawn_seal=p.crew
		_act("office")
		await _shot("opened")
		_act("office_tab",1)
		await _shot("collected")
		_act("office_tab",2)
		await _shot("mailbox")
		_act("puzzle")
		await _shot("puzzle")
		for pos in [1,3,8]:_act("move_seal",pos)
		_act("deliver")
		await _shot("puzzle_hint")
		for pos in [0,4,6]:_act("move_seal",pos)
		_act("deliver")
		await _shot("dawn")
		_act("back")
		_act("back")
		p._record=real
		_act("archive")
		for tab in 6:
			_act("tab",tab)
			await _shot("tab"+str(tab))
			if tab==0:
				for hero in 4:
					_act("filter_hero",hero)
					_act("rank",4)
					await _shot("rare"+str(hero))
					_act("catalog_card",50)
					await _shot("detail"+str(hero))
					_act("back")
				_act("rank",-1)
			elif tab==5:
				for j in p._record.get("album",{}).keys():
					_act("catalog_page",int(j))
					await _shot("completed")
		_act("back")
	print("Screen review: ",frames," rendered screens, ",controls," controls, ",errors," hit errors. ",p.label_count," labels. Missing glyphs ",p.missing.keys(),". Small labels ",p.small.keys().slice(0,10))
	if p.missing.size():errors+=1
	target.queue_free()
	await process_frame
	quit(int(errors>0))
