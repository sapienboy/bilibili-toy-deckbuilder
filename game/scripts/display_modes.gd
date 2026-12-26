extends RefCounted
## Window presets are local preferences. They never resize the monitor or alter
## a saved route. A size matching the current monitor uses borderless full screen.
const PICKS=[Vector2i(1280,720),Vector2i(1366,768),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(1920,1200),Vector2i(2560,1440),Vector2i(2560,1600),Vector2i(3840,2160)]
const FALLBACK=Vector2i(1280,720)
var last_window=FALLBACK
var full=false
var screen=Vector2i.ZERO
var desk=Rect2i()
var host:Window

static func describe(dim:Vector2i)->String:
	return "%d × %d"%[dim.x,dim.y]

static func fits(res:Vector2i,native:Vector2i,area:Vector2i)->bool:
	if res==native:return true
	return res.x<=area.x-16 and res.y<=area.y-48

func _measure():
	var n=host.current_screen
	screen=DisplayServer.screen_get_size(n)
	desk=DisplayServer.screen_get_usable_rect(n)

func attach(win:Window,saved:Dictionary):
	host=win
	_measure()
	var stored=saved.get("window_size","")
	for option in PICKS:
		if stored==describe(option) and option!=screen and fits(option,screen,desk.size):
			last_window=option
			break
	full=saved.get("wide_fullscreen",false)==true
	if full or stored!="":_apply()

func _apply():
	if full:
		host.mode=Window.MODE_FULLSCREEN
	else:
		host.mode=Window.MODE_WINDOWED
		var max_box=(desk.size-Vector2i(18,52)).max(Vector2i(640,360))
		var ratio=minf(1.,minf(float(max_box.x)/last_window.x,float(max_box.y)/last_window.y))
		host.size=Vector2i(Vector2(last_window)*ratio)
		host.position=desk.position+(desk.size-host.size)/2

func choose(p,index:int):
	if not host:return
	_measure()
	if index==-1:full=host.mode!=Window.MODE_FULLSCREEN
	elif index in range(PICKS.size()):
		var goal=PICKS[index]
		if not fits(goal,screen,desk.size):return
		full=goal==screen
		if not full:last_window=goal
	else:return
	p.release_pointer()
	_apply()
	p._record.window_size=describe(last_window)
	p._record.wide_fullscreen=full
	p.save_settings()

func paint(p,library,r:Rect2):
	if not host:return
	if host.current_screen!=DisplayServer.get_primary_screen() or screen!=DisplayServer.screen_get_size(host.current_screen):_measure()
	var mid=r.get_center().x
	var y=r.position.y
	var mode=host.mode==Window.MODE_FULLSCREEN
	var label="全屏" if mode else "窗口"
	p.txt(Rect2(mid-316,y+118,632,52),label+"   "+describe(host.size)+"     ·     上限 60 FPS",29,library.HONEY)
	for i in PICKS.size():
		var res=PICKS[i]
		var selected=res==host.size
		var area=Rect2(mid-306+(i%2)*310,y+190+floori(i/2.)*92,302,79)
		library._tool(p,area,describe(res),"res_pick",i,"gold" if selected else "blue",fits(res,screen,desk.size))
	library._tool(p,Rect2(mid-305,y+575,610,81),("回到窗口" if mode else "切到全屏")+"   F11","res_pick")
	p.txt(Rect2(mid-326,y+669,652,60),"灰色尺寸超出可用区域。屏幕原尺寸以全屏显示。",23,library.SILVER)
