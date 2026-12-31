extends "res://tests/interaction_review.gd"
## Chapter-end choice fixtures. Skip the voyage to this queue entry, then
## use the live page, HUD and input dispatch. Desk never writes a profile.
const SIZE=[Vector2i(1920,1080),Vector2i(2560,1440)]
const Atlas=preload("res://scripts/atlas.gd")
const Route=preload("res://scripts/passage_hud.gd")
const TRIGGERS=[
	[["燕返","燕返"],["纯色集戳","三色合印"]],
	[["开战时","回澜炮"],["回澜炮","回澜炮每消耗"]],
	[["拓梦","没有墨"],["拓梦","有墨"]],
	[["原本的零费牌","开战时"],["付费牌","原本的零费牌"]]
]

class ReadingDesk extends Desk:
	var ink={}
	func _draw():
		ink.clear()
		super._draw()
	func txt(r:Rect2,text:String,fs:float,color:Color,align:int=1,bold:bool=false):
		if not ink.has(text):ink[text]=[]
		ink[text].append([r,fs,color])
		super.txt(r,text,fs,color,align,bold)

func _lesson(h:int,tier:int):
	p.release_pointer()
	p._modal_stack.clear()
	p._transition=-1
	p._flash_until=-1
	p._until=0
	p.modal=""
	p.screen="run"
	p.crew=h
	p.v.start(h,1,8401+h)
	var d=p.v.d
	d.chapter=tier
	d.map_id=(tier-1)*2+h%2
	d.floor=d.stations-1
	d.talent=-1 if tier==1 else h%2
	d.queue=[["talent"],["next"]]
	p.v._advance()
	move(Vector2(6,7))

func _line(text:String,area:Rect2,color:Color,min_size:int):
	check(p.ink.has(text),"missing line "+text)
	if not p.ink.has(text):return null
	var matches=p.ink[text].filter(func(record):return area.encloses(record[0]))
	check(matches.size()==1,"condition not unique in choice "+text)
	if matches.is_empty():return null
	var line=matches[0]
	check(line[2]==color,"wrong emphasis "+text)
	check(line[1]>=min_size and p._width(text,int(line[1]))<=line[0].size.x+1.,"unreadable line "+text)
	check(area.encloses(line[0]),"outside choice "+text)
	return line[0]

func _verify(h:int,tier:int):
	var options=p.v.info().options
	var boxes=[]
	for hit in p.hits:
		if hit[1]=="choose":boxes.append(hit[0])
	check(options.size()==2 and boxes.size()==2,"two choices")
	if boxes.size()!=2:return
	check(boxes[0].size==boxes[1].size and boxes[0].position.x==boxes[1].position.x and not boxes[0].intersects(boxes[1]),"equal, separate boxes")
	for i in 2:
		var card=p.book.talent(h,tier,i)
		var opt=options[i]
		check(opt.arg==i and opt.action=="voy_talent" and opt.enabled and opt.label==card.name and opt.desc==card.text,"talent identity")
		check(card.text.split("，",true,1)[0].contains(TRIGGERS[h][tier-1][i]),"action comes first "+card.name)
		_line(card.name,boxes[i],Route.dye(h),32)
		var pieces=card.text.split("。",false)
		check(pieces.size()==1,"condition count")
		for clause in pieces:
			var pair=clause.split("，",true,1)
			check(pair.size()==2 and not pair[0].is_empty(),"condition and effect "+clause)
			if pair.size()!=2:continue
			var trigger=_line(pair[0],boxes[i],Route.dye(h,4),29)
			var reward=_line(pair[1]+"。",boxes[i],Atlas.CREAM,28)
			if trigger!=null and reward!=null:
				check(not trigger.intersects(reward),"condition obscures outcome")
		for edge in [boxes[i].position+Vector2(15,15),boxes[i].end-Vector2(15,15)]:
			var target=p.at(p.offset+edge*p.zoom)
			check(target and target[1]=="choose" and target[2]==i,"wrong sheet at edge")

func _run():
	if DisplayServer.get_name()=="headless":
		printerr("Use a graphical renderer for the talent review.")
		quit(1)
		return
	var args=OS.get_cmdline_user_args()
	if args.size()>0:
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	vp=SubViewport.new()
	vp.size=SIZE[0]
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	p=ReadingDesk.new()
	vp.add_child(p)
	p.set_process(false)
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.size=vp.size
	p._motion=false
	p.t=13.
	await process_frame
	for n in 2:
		prefix=str(SIZE[n].y)
		vp.size=SIZE[n]
		p.size=vp.size
		await process_frame
		for h in 4:
			for tier in [1,2]:
				spot="%d_%d"%[h,tier]
				_lesson(h,tier)
				var before=p.v.save_data()
				await frame()
				await frame(spot)
				check(vp.size==SIZE[n] and p.size==Vector2(SIZE[n]),"wrong viewport")
				_verify(h,tier)
				var which=(h+tier+n)%2
				move(pos("choose",which))
				await frame()
				check(before==p.v.d,"hover must not select a talent")
				click("choose",which,n==1)
				var d=p.v.d
				check(d.chapter==tier+1 and d["talent" if tier==1 else "awakening"]==which,"selected wrong talent")
				if tier==2:check(d.talent==before.talent,"overwrote first choice")
	check(p.missing.is_empty(),"missing glyphs "+str(p.missing.keys()))
	print("talent choices: 8 pairs at 1080p and 1440p, ",tests," checks, ",errors.size()," failures")
	p.queue_free()
	vp.queue_free()
	await process_frame
	quit(int(not errors.is_empty()))
