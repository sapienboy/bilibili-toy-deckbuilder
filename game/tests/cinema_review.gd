extends SceneTree
## Three painted spreads, their public reading order, and the four courier replies.
## Only the unlocked album fixture has a completed profile. No disk slot is read or written.
const Office=preload("res://scripts/office.gd")
const Trials=preload("res://scripts/sea_trials.gd")
class Reader extends "res://scripts/main.gd":
	var film=[]
	var lines=[]
	func _read(path):return {"muted":true} if path==SETTINGS else {}
	func _write(_path,_data):return true
	func _erase_backup():pass
	func _draw():
		film.clear()
		lines.clear()
		super._draw()
	func picture(r:Rect2,key:String,index:int=0,cols:int=1,rows:int=1,fit=false,pad:float=0,tint:Color=Color.WHITE,anchor:Vector2=Vector2(.5,.5)):
		if not _help_layer and key=="cinema":
			film.append([r,index,cols,rows,pad])
		super.picture(r,key,index,cols,rows,fit,pad,tint,anchor)
	func wrap(r:Rect2,text:String,fs:float,color:Color,align:int=0,bold:bool=false):
		if not _help_layer and modal=="reel":lines.append([r,text,fs])
		super.wrap(r,text,fs,color,align,bold)

var vp:SubViewport
var p:Reader
var output=""
var errors=0
var checks=0

func check(ok:bool,why:String):
	checks+=1
	if ok:return
	errors+=1
	if errors<14:printerr("FAIL ",why)

func _initialize():call_deferred("run")

func frame():
	p._process(.5)
	p.queue_redraw()
	await RenderingServer.frame_post_draw

func photo(name:String):
	if not output.is_empty():
		var img=vp.get_texture().get_image()
		check(img.get_size()==vp.size and img.save_png(output.path_join(name+".png"))==OK,name)

func watch(index:int,hero:int):
	p._record.messenger=hero
	p._reel(index)
	for f in p.office.frame_count(index):
		await frame()
		var tag="%d_%d_%d_%d"%[vp.size.y,index,hero,f]
		check(p.modal=="reel" and p.reel_frame==f and p.reel_id==index,"page "+tag)
		check(p.film==[[Rect2(0,90,1600,532),index,1,3,3.]],"spread "+tag+str(p.film))
		var words=Office.REELS[index][f]
		if words=="@":words=Office.AFTER[hero]
		check(p.lines.size()==1 and p.lines[0][1]==words,"text "+tag)
		if p.lines.size():
			var r=p.lines[0][0]
			var rows=p.lines_for(words,r.size.x,p.lines[0][2])
			check(rows.size()<=2,"too many lines "+tag)
			check(r.position.y>=622 and r.end.y<=763,"text overlaps picture or footer "+tag)
		var go=p.at(p.zoom*Vector2(1500,824)+p.offset)
		var skip=p.at(p.zoom*Vector2(1503,48)+p.offset)
		check(skip.size()>=2 and skip[1]=="back","skip "+tag)
		check(go.size()>=2 and go[1]=="next_frame","next "+tag)
		if f==0 and hero==0:photo(tag)
		if f==0 and hero==0:
			var before=vp.get_texture().get_image().get_region(Rect2i(0,vp.size.y/10,vp.size.x,int(vp.size.y*.52)))
			await frame()
			var after=vp.get_texture().get_image().get_region(Rect2i(0,vp.size.y/10,vp.size.x,int(vp.size.y*.52)))
			check((before.get_data()!=after.get_data())==p._motion,"motion toggle "+tag)
		p.act("next_frame")
	check(p.modal!="reel","book still open")

func run():
	if DisplayServer.get_name()=="headless":
		printerr("Actual renderer required")
		quit(1)
		return
	var args=OS.get_cmdline_user_args()
	if args.size():
		output=args[0]
		check(DirAccess.make_dir_recursive_absolute(output)==OK,"proof directory")
	vp=SubViewport.new()
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.size=Vector2i(1920,1080)
	root.add_child(vp)
	p=Reader.new()
	vp.add_child(p)
	p.set_process(false)
	p.size=vp.size
	await frame()
	for i in [1,2]:
		p._reel(i)
		check(p.modal!="reel","locked spread "+str(i))
	var tex=p._tex("cinema")
	check(tex!=null and tex.get_width()==tex.get_height() and tex.get_width()>=1200,"full sized artwork")
	p._record.merge({"dawn_seal":0,"rank_clears":{"0":Trials.LAST},"true_ready":true,"true_ending":true,"seen_1":true},true)
	for width in [1920,2560]:
		vp.size=Vector2i(width,width*9/16)
		p.size=vp.size
		p._motion=width==1920
		await frame()
		for i in 3:await watch(i,0)
		for hero in [1,2,3]:await watch(2,hero)
		p._reel(0)
		await frame()
		p.act("back")
		check(p.modal!="reel","skip failed")
	print("CINEMA ",checks," checks / ",errors," failed")
	vp.queue_free()
	await process_frame
	quit(int(errors>0))
