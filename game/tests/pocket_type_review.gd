extends "res://tests/battle_bookmark_review.gd"
## Native landscape screenshots and printed sizes from the same draw pass.
## Pass a folder after -- to save the PNGs and a row per physical text line.

class Phone extends Desk:
	var lines=[]
	var area="hud"
	var card_id=""
	var in_body=false
	func _touch_host()->bool:return true
	func _draw():
		lines.clear()
		super._draw()
	func _device_line(face:Font,r:Rect2,text:String,px:int,color:Color,align:int):
		var part=area
		if card_id!="":
			part+="/body" if in_body else ("/title" if text==book.card(card_id).name else "/seal")
		var width=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		lines.append([part,card_id,text,px,r,width])
		super._device_line(face,r,text,px,color,align)

class Paper extends "res://scripts/cards_view.gd":
	func paint(p,id:String,r:Rect2,selected:bool=false,dimmed:bool=false,hovered:bool=false)->void:
		p.area="hand"
		if p._reading_card and r.position==Vector2.ZERO:p.area="hold"
		elif p.lifting and selected:p.area="drag"
		elif selected:p.area="selected"
		p.card_id=id
		super.paint(p,id,r,selected,dimmed,hovered)
		p.card_id=""
		p.area="hud"
	func _print_text(p,raw:String,field:Rect2,fs:float)->void:
		p.in_body=true
		super._print_text(p,raw,field,fs)
		p.in_body=false

var table:FileAccess

# Floors from both viewport samples. The extra card after playing the first
# has longer text than the initial five and needs a separate comparison.
func minimum(ranges:Dictionary,label:String,kind:String,wide:int,narrow:int):
	var required=wide if vp.size.x==915 else narrow
	var actual=ranges.get(kind,Vector2i.ZERO).x
	check(actual>=required,"%s %s measured %d px, expected at least %d px"%[label,kind,actual,required])

func capture(label:String,delta:float=.47):
	await frame(label,delta)
	check(p.pocket and p.size==Vector2(vp.size),"mobile layout "+label)
	var ranges={}
	for row in p.lines:
		var group:String=row[0]
		if group=="hud" and label.begins_with("dragon"):
			if "未触逆鳞" in row[2]:group="objective"
			elif row[2]=="0/2":group="counter"
			elif row[2]=="龙珠":group="pearl"
		var px:int=row[3]
		var r:Rect2=row[4]
		check(px>0 and row[5]<=r.size.x+.5,"physical text too wide "+str(row))
		if not ranges.has(group):ranges[group]=Vector2i(px,px)
		ranges[group]=Vector2i(mini(px,ranges[group].x),maxi(px,ranges[group].y))
		if table:
			table.store_csv_line(PackedStringArray([prefix,label,group,row[1],row[2],str(px),
				str(r.position.x),str(r.position.y),str(r.size.x),str(r.size.y),str(row[5])]))
	check(ranges.has("hud") and ranges.has("hand/body"),"missing mobile text sample "+label)
	minimum(ranges,label,"hand/title",13,13)
	if label.begins_with("dragon"):
		minimum(ranges,label,"objective",12,12)
		minimum(ranges,label,"counter",12,12)
		if label!="dragon_drag":minimum(ranges,label,"pearl",12,12)
		if label=="dragon_played":minimum(ranges,label,"hand/body",10,10)
		else:minimum(ranges,label,"hand/body",11,11)
		if label=="dragon_drag":minimum(ranges,label,"drag/body",13,12)
	else:
		minimum(ranges,label,"hand/body",11,10)
		if label!="ten_rest":minimum(ranges,label,"selected/body",12,11)
		if label=="ten_hold":minimum(ranges,label,"hold/body",23,22)
	var report=[]
	for group in ["hud","objective","counter","pearl","hand/title","hand/body","selected/body","drag/body","hold/body"]:
		if ranges.has(group):report.append("%s %d-%d"%[group,ranges[group].x,ranges[group].y])
	print(prefix," ",label," px  ",", ".join(report))
	return ranges

func dragon():
	await load_scene("K3.8",0)
	p.board.skip_intro(p.t)
	await capture("dragon_first",.8)
	await frame("",.04)
	await capture("dragon_open",.04)
	click("aim",2,true)
	await frame()
	check(p.fight.s.target==2,"dragon pearl was not selected")
	var n=p.fight.s.total_played
	button(pos("hand",0),true,true)
	move(pos("aim",2),true)
	await capture("dragon_drag",.12)
	check(p.lifting and p.scrub_index==0 and p.aim_hover==2,"lost card or pearl during drag")
	button(pos("aim",2),false,true)
	await capture("dragon_played")
	check(p.fight.s.total_played==n+1,"first card did not play")

func ten():
	await load_scene("G3.7",4)
	p.board.skip_intro(p.t)
	check(p.fight.s.hand.size()==10,"bookmark did not reach ten cards")
	var saved=p.fight.save_data().duplicate(true)
	await capture("ten_rest",.8)
	click("hand",9,true)
	var selected=await capture("ten_selected")
	check(p.selected==9 and selected.has("selected/body"),"missing selected text")
	var seat=pos("hand",9)
	button(seat,true,true)
	var large=await capture("ten_hold",.42)
	check(p._reading_card and large.has("hold/body"),"missing enlarged text")
	if large.has("hold/body") and selected.has("selected/body"):
		check(large["hold/body"].x>selected["selected/body"].x,"hold did not enlarge text")
	button(seat,false,true)
	await frame()
	check(not p._reading_card and p.selected==9 and p.fight.save_data()==saved,"reading altered play")

func _run():
	if DisplayServer.get_name()=="headless":
		printerr("Use a graphical renderer for the mobile type review.")
		quit(1)
		return
	var args=OS.get_cmdline_user_args()
	if args and args[0]!="":
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
		table=FileAccess.open(out.path_join("type.csv"),FileAccess.WRITE)
		check(table!=null,"cannot write mobile type report")
		if table:table.store_csv_line(PackedStringArray(["viewport","shot","group","card","text","px","x","y","w","h","printed_width"]))
	vp=SubViewport.new()
	vp.size=Vector2i(915,412)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	p=Phone.new()
	vp.add_child(p)
	p.cards=Paper.new()
	p.set_process(false)
	p._attach_display()
	p.t=13.
	for size in [Vector2i(915,412),Vector2i(844,390)]:
		prefix="%dx%d"%[size.x,size.y]
		vp.size=size
		p.size=vp.size
		await process_frame
		await dragon()
		await ten()
	if table:table.close()
	check(p.missing.is_empty(),"missing glyphs "+str(p.missing))
	print("Pocket type | ",frames," frames, ",tests," checks, errors ",errors.size())
	vp.queue_free()
	await process_frame
	quit(int(not errors.is_empty()))
