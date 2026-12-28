extends "res://lab/desk_view.gd"
## Desktop controls for the offline tuning desk. Only a confirmed numeric
## field changes the catalogue. Opening a file always gives a preview first.
var remember_draft=true
var disk=Model.DRAFT
var profiles="user://tuning/voyages/"
var last_dir=""
var _notice_timer:Timer
var _down=[]
var _finishing=false
var _moving=false
var _run_locked=false

func command(op:String,n:int=-1,fast:bool=false):
	if _in_scene():
		match op:
			"desk":_return_desk()
			"retry":
				if scene.solo:
					scene.begin_practice()
					queue_redraw()
		return
	if _run_locked or not _commit():return
	_clear_message()
	if not dialog.is_empty() and op not in ["jump","close","undo_single","log","wipe","confirm"]:return
	var fields=Tune.groups[active]
	match op:
		"tab":_select_section(n)
		"item":
			if n>=0 and n<found.size():_go(found[n])
		"level":
			var key=active.trim_suffix("+")
			_go(key+("+" if n else ""))
		"only":
			modified_only=not modified_only
			list_start=0
			_refresh(true)
		"clear_filter":_select_section(tab)
		"filter":
			chosen_filter=n
			list_start=0
			_refresh(true)
		"shelf":list_start=clampi((floori(float(list_start)/CHUNK)+n)*CHUNK,0,(_pages(found.size(),CHUNK)-1)*CHUNK)
		"field":field_start=clampi(field_start+ROWS*n,0,(_pages(fields.size(),ROWS)-1)*ROWS)
		"log":log_start=clampi(log_start+LOG_ROWS*n,0,(_pages(log_keys.size(),LOG_ROWS)-1)*LOG_ROWS)
		"number":
			if n>=0 and n<fields.size():_edit(fields[n])
		"inc","dec","clear_value":
			if n<0 or n>=fields.size():return
			var key=fields[n]
			var f=Tune.fields[key]
			var amount=model.value(key)+(5 if fast else 1)*(1 if op=="inc" else -1)
			if op=="clear_value":amount=f.base
			if model.set_value(key,clampi(amount,f.lo,f.hi)):last_change=key
			elif not model.last_error.is_empty():_inform(model.last_error)
			_refresh()
		"clear_group":
			model.reset(active)
			_refresh()
		"pin":
			var prior=model.game.duplicate()
			if model.equip(active):
				_inform("已放入"+model.index[active].name+("。角色已更换，不能共用的牌和信物已取出。" if model.game.hero!=prior.hero else "。"))
			_refresh()
		"slot":
			var key=Model.CHANNEL[n]+"/"+str(model.game[Model.CHANNEL[n]])
			_select_section(n,key if model.index.has(key) else "")
			if n==0 and not model.index.has(key):
				chosen_filter=model.game.hero+1
				_refresh(true)
				_reveal()
		"unpin":
			model.remove_pin(Model.CHANNEL[n])
			_refresh()
		"seed":_edit("seed")
		"rank":model.pick("rank",clampi(model.game.rank+n,1,5))
		"history":
			log_start=0
			_refresh()
			_modal("history")
		"jump":
			if n not in range(_jump_keys.size()):return
			var field_key=_jump_keys[n]
			var group=Tune.fields[field_key].group
			_modal("")
			_select_section(model.index[group].section,group)
			field_start=ROWS*floori(float(Tune.groups[group].find(field_key))/ROWS)
		"undo_single":
			if n>=0 and n<log_keys.size():
				var k=log_keys[n]
				if not model.set_value(k,Tune.fields[k].base) and not model.last_error.is_empty():_inform(model.last_error)
				_refresh()
		"undo","redo":
			if model.undo(op=="redo"):
				if last_change not in model.changes:last_change=""
				_refresh()
				_inform("已撤销上一步。" if op=="undo" else "已重做。")
		"import":_browse(false)
		"export":_browse(true)
		"sail","play":_launch(op=="play")
		"close":_modal("")
		"wipe","usage":_modal(op)
		"confirm":
			if dialog=="close_failed":
				get_tree().quit()
				return
			if dialog=="sealed":
				_launch(true)
				return
			if dialog=="load":
				model.accept(pending)
				_select_section(tab)
				_inform("方案已导入。点「查看全部」核对改动，也可按 Ctrl+Z 撤销。")
			if dialog=="wipe":model.reset()
			_modal("")
			_refresh()
	queue_redraw()

func _key(event:InputEventKey)->bool:
	if event.keycode==KEY_F8 and _in_scene():
		command("desk")
		return true
	if event.keycode==KEY_F7 and _in_scene():
		command("retry")
		return true
	if _in_scene() or _run_locked:return false
	if event.keycode==KEY_ESCAPE:
		if editing!="":_finish_edit()
		elif dialog!="":_modal("")
		elif reading.has_focus():
			reading.release_focus()
			queue_redraw()
		elif query!="" or chosen_filter!=0 or modified_only:_select_section(tab)
		return true
	if dialog!="":
		if dialog=="history":
			if event.keycode in [KEY_PAGEDOWN,KEY_RIGHT]:command("log",1)
			elif event.keycode in [KEY_PAGEUP,KEY_LEFT]:command("log",-1)
		elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]:command("confirm")
		return true
	if event.ctrl_pressed:
		match event.keycode:
			KEY_F:
				if _commit():
					reading.grab_focus()
					reading.select_all()
			KEY_S:command("export")
			KEY_O:command("import")
			KEY_Z,KEY_Y:
				if editing!="" or reading.has_focus():return false
				command("redo" if event.keycode==KEY_Y or event.shift_pressed else "undo")
			_:return false
		return true
	if editing!="" or reading.has_focus():return false
	match event.keycode:
		KEY_F7:command("play")
		KEY_LEFT,KEY_RIGHT:
			if tab==0 and not found.is_empty():command("level",int(event.keycode==KEY_RIGHT))
		KEY_UP,KEY_DOWN:
			var i=found.find(active.trim_suffix("+"))
			if found.is_empty():return true
			_go(found[clampi(i+(1 if event.keycode==KEY_DOWN else -1),0,found.size()-1)])
			_reveal()
		KEY_PAGEUP,KEY_PAGEDOWN:command("shelf",1 if event.keycode==KEY_PAGEDOWN else -1)
		KEY_ENTER,KEY_KP_ENTER:
			if not found.is_empty():command("pin")
		_:return false
	return true

func _input(event):
	if is_instance_valid(picker) and picker.visible:return
	if event is InputEventKey and event.pressed:
		if event.keycode==KEY_F11 and get_parent()==get_tree().root:
			get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			get_viewport().set_input_as_handled()
			return
		if event.echo and event.keycode not in [KEY_DOWN,KEY_UP,KEY_PAGEDOWN,KEY_PAGEUP]:return
		if _key(event):get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		if not _in_scene() or event.position.y<=scene.position.y:queue_redraw()
		return
	if not event is InputEventMouseButton:return
	var pos=event.position
	if _in_scene() and pos.y>=scene.position.y:return
	if reading.visible and reading.get_rect().has_point(pos):
		if editing!="" and not _commit():get_viewport().set_input_as_handled()
		return
	if number.visible and number.get_rect().has_point(pos):return
	if event.pressed:
		if not _commit():
			get_viewport().set_input_as_handled()
			return
		reading.release_focus()
	if event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP] and event.pressed:
		var loc=(pos-offset)/maxf(.001,zoom)
		var delta=1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
		if dialog=="history":command("log",delta)
		elif dialog=="":
			if LIST.has_point(loc):
				list_start=clampi(list_start+delta*CHUNK,0,maxi(0,(_pages(found.size(),CHUNK)-1)*CHUNK))
				queue_redraw()
			elif DETAILS.has_point(loc):command("field",delta)
		return
	if event.button_index!=MOUSE_BUTTON_LEFT:return
	var hit_now=at(pos)
	if event.pressed:
		_down=hit_now
		return
	var prior=_down
	_down=[]
	if not prior.is_empty() and not hit_now.is_empty() and prior[1]==hit_now[1] and prior[2]==hit_now[2]:
		command(hit_now[1],hit_now[2],event.shift_pressed)
		get_viewport().set_input_as_handled()
func _editbox(center:bool)->LineEdit:
	var e=LineEdit.new()
	e.alignment=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	e.max_length=10 if center else 70
	e.context_menu_enabled=true
	e.select_all_on_focus=center
	e.caret_blink=true
	e.add_theme_font_override("font",_desk_font)
	e.add_theme_font_size_override("font_size",22 if center else 20)
	var theme_box=StyleBoxFlat.new()
	theme_box.bg_color=Color("fff8de" if center else "081d24")
	theme_box.border_color=LEAF if center else Color("426867")
	theme_box.set_border_width_all(1)
	theme_box.set_corner_radius_all(4)
	theme_box.content_margin_left=6 if center else 14
	theme_box.content_margin_right=6
	e.add_theme_stylebox_override("normal",theme_box)
	var focus=theme_box.duplicate()
	focus.set_border_width_all(2)
	focus.border_color=CARMINE if center else GOLDEN
	focus.bg_color=Color.TRANSPARENT
	e.add_theme_stylebox_override("focus",focus)
	e.add_theme_color_override("font_color",WRITING if center else BISQUE)
	e.add_theme_color_override("font_selected_color",Color.WHITE)
	e.add_theme_color_override("caret_color",LEAF if center else HONEY)
	e.add_theme_color_override("font_placeholder_color",SEA)
	e.add_theme_color_override("selection_color",WATER)
	add_child(e)
	return e

func _ready():
	init_canvas()
	var sans=SystemFont.new()
	sans.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","DengXian","Noto Sans CJK SC"])
	sans.fallbacks=[font]
	_desk_font=sans
	font=_desk_font
	strong_font.base_font=font
	brush_font.fallbacks=[font]
	_motion=false
	mouse_filter=Control.MOUSE_FILTER_STOP
	_notice_timer=Timer.new()
	_notice_timer.one_shot=true
	add_child(_notice_timer)
	_notice_timer.timeout.connect(_clear_message)
	model.open(remember_draft,disk)
	reading=_editbox(false)
	reading.placeholder_text="搜索名称、效果或编号"
	reading.clear_button_enabled=true
	reading.text_changed.connect(_search)
	reading.text_submitted.connect(_choose_first)
	number=_editbox(true)
	number.hide()
	number.text_submitted.connect(_submit)
	number.focus_exited.connect(_focus_lost)
	number.gui_input.connect(_number_input)
	if get_parent()==get_tree().root:
		Engine.max_fps=60
		get_window().title=window_title+" "+Model.VERSION
		get_window().min_size=Vector2i(1024,576)
		get_tree().auto_accept_quit=false
		get_window().close_requested.connect(_exit)
		get_window().files_dropped.connect(files)
	resized.connect(_fit)
	_refresh(true)
	_fit()
	if model.found_backup and model.autosave_error=="":_inform("上次草稿不完整，已读回备份。")
	if get_parent()==get_tree().root:
		for argument in OS.get_cmdline_args():
			if argument.to_lower().ends_with(".json") and argument.is_absolute_path():
				files.call_deferred(PackedStringArray([argument]))
				break

func _fit():
	if not is_instance_valid(reading):return
	if _in_scene():
		var top=roundf(size.x/w*56.)
		scene.position=Vector2(0,top)
		scene.size=Vector2(size.x,maxf(1.,size.y-top))
		scene.queue_redraw()
	else:
		zoom=minf(size.x/w,size.y/h)
		offset=(size-Vector2(w,h)*zoom)*.5
		_place(reading,SEARCH,20)
		if editing!="":_place(number,_number_area(),23)
	queue_redraw()

func _place(edit:LineEdit,r:Rect2,fs:int):
	var location=(r.position*zoom+offset).round()
	edit.add_theme_font_size_override("font_size",maxi(12,roundi(fs*zoom)))
	edit.position=location
	edit.size=(r.size*zoom).round()

func _number_area()->Rect2:
	if editing=="seed":return Rect2(1242,847,325,43)
	return _field_area(Tune.groups[active].find(editing)-field_start)

func _search(s:String):
	if _moving:return
	query=s.strip_edges().to_lower()
	list_start=0
	_refresh(true)

func _choose_first(_text:String):
	if not found.is_empty():_go(found.front())
	reading.release_focus()
	queue_redraw()

func _matches(item:Dictionary)->bool:
	if modified_only and not (model.changed(item.key) or model.changed(item.key+"+")):return false
	if chosen_filter>0:
		if tab==0:
			if chosen_filter<5 and item.hero!=chosen_filter-1:return false
			if chosen_filter==5 and item.kind!="能力":return false
		elif tab!=2 and item.kind!=_filters()[chosen_filter]:return false
	if query!="":
		for word in query.split(" ",false):
			if word not in item.search and word not in model.face(item.key):return false
	return true

func _go(key:String):
	if not model.index.has(key):return
	tab=model.index[key].section
	active=key
	section_last[tab]=active
	field_start=0
	queue_redraw()

func _refresh(suggest:bool=false):
	found.clear()
	for k in model.sections[tab]:
		if _matches(model.index[k]):found.append(k)
	list_start=clampi(list_start,0,maxi(0,(_pages(found.size(),CHUNK)-1)*CHUNK))
	if (suggest or modified_only) and not found.is_empty() and active.trim_suffix("+") not in found:
		_go(found.front())
		list_start=0
	log_keys=model.sorted_changes()
	if log_start>=log_keys.size():log_start=maxi(0,(_pages(log_keys.size(),LOG_ROWS)-1)*LOG_ROWS)
	if log_keys.is_empty() and dialog=="history":_modal("")
	queue_redraw()

func _select_section(which:int,focus_key:String=""):
	_moving=true
	reading.text=""
	reading.release_focus()
	_moving=false
	query=""
	chosen_filter=0
	modified_only=false
	list_start=0
	_go(section_last[which] if focus_key.is_empty() else focus_key)
	_refresh()
	_reveal()

func _reveal():
	var target=found.find(active.trim_suffix("+"))
	if target<list_start or target>=list_start+CHUNK:
		list_start=maxi(0,CHUNK*floori(float(target)/CHUNK))
	queue_redraw()

func _inform(body:String):
	message=body
	_notice_timer.start(3.8)
	queue_redraw()

func _clear_message():
	message=""
	queue_redraw()

func _edit(key:String):
	if not _commit():return
	editing=key
	number.text=str(model.game.seed if key=="seed" else model.value(key))
	_place(number,_number_area(),23)
	number.show()
	number.grab_focus()
	number.select_all()
	queue_redraw()

func _finish_edit():
	_finishing=true
	editing=""
	number.hide()
	number.release_focus()
	_finishing=false
	queue_redraw()

func _focus_lost():
	if not _finishing and editing!="":_commit.call_deferred()

func _commit()->bool:
	if editing=="" or _finishing:return true
	var digits=number.text.strip_edges()
	var key=editing
	var low=1 if key=="seed" else Tune.fields[key].lo
	var high=999999999 if key=="seed" else Tune.fields[key].hi
	if not digits.is_valid_int() or int(digits)<low or int(digits)>high:
		_inform("请填 %d 至 %d 的整数。按 Esc 取消。"%[low,high])
		number.grab_focus()
		number.select_all()
		return false
	var n=int(digits)
	if key=="seed":
		if not model.pick("seed",n) and n!=model.game.seed:
			_inform("请用 1 至 999999999 的整数。")
			return false
	elif not model.set_value(key,n) and not model.last_error.is_empty():
		_inform(model.last_error)
		number.grab_focus()
		return false
	_finish_edit()
	last_change=key
	_refresh()
	return true

func _submit(_value:String):
	_commit()

func _number_input(event):
	if event is InputEventKey and event.pressed and event.keycode in [KEY_UP,KEY_DOWN]:
		var current=int(number.text)
		var delta=(1 if event.keycode==KEY_UP else -1)*(5 if event.shift_pressed else 1)
		var low=1 if editing=="seed" else Tune.fields[editing].lo
		var high=999999999 if editing=="seed" else Tune.fields[editing].hi
		number.text=str(clampi(current+delta,low,high))
		number.select_all()
		number.accept_event()

func _modal(name:String):
	dialog=name
	reading.visible=name=="" and not _in_scene()
	reading.release_focus()
	if name!="load":pending={}
	_down=[]
	queue_redraw()

func files(paths:PackedStringArray):
	if _in_scene() or not dialog.is_empty() or not _commit():return
	if paths.size()!=1 or paths[0].get_extension().to_lower()!="json":
		_inform("请一次拖入一个方案文件（.json）。")
		return
	var data=model.read_file(paths[0].simplify_path())
	if data.is_empty():
		_inform(model.last_error)
		return
	last_dir=paths[0].get_base_dir()
	pending=data
	_modal("load")

func _export(path:String):
	if not path.to_lower().ends_with(".json"):path+=".json"
	if model.store_file(path):
		last_dir=path.get_base_dir()
		_inform("方案已导出到 "+path.get_file()+"。")
	else:_inform("写入失败。请换到可写入的文件夹。")

func _browse(saving:bool):
	if is_instance_valid(picker):picker.queue_free()
	picker=FileDialog.new()
	picker.use_native_dialog=DisplayServer.get_name()!="headless"
	picker.access=FileDialog.ACCESS_FILESYSTEM
	picker.file_mode=FileDialog.FILE_MODE_SAVE_FILE if saving else FileDialog.FILE_MODE_OPEN_FILE
	picker.title="导出方案" if saving else "导入方案"
	picker.filters=PackedStringArray(["*.json ; 鲸落邮局数值方案"])
	picker.exclusive=true
	add_child(picker)
	picker.current_dir=OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS) if last_dir=="" else last_dir
	if saving:
		picker.current_file="鲸落邮局方案-"+str(model.game.seed)+".json"
		picker.file_selected.connect(_export)
	else:picker.file_selected.connect(func(path):files(PackedStringArray([path])))
	picker.popup_centered_ratio(.75)

func _launch(practice:bool):
	if _run_locked or _in_scene():return
	if practice and model.game.enemy==112 and dialog!="sealed":
		_modal("sealed")
		return
	_modal("")
	reading.hide()
	scene=Runner.new()
	scene.configure(model,practice,profiles)
	scene.leave_requested.connect(_return_desk,CONNECT_DEFERRED)
	scene.score_ready.connect(queue_redraw)
	scene.position=Vector2(0,roundf(size.x/1600.*56.))
	scene.size=Vector2(size.x,size.y-scene.position.y)
	add_child(scene)
	_fit()
	mouse_default_cursor_shape=Control.CURSOR_ARROW

func _return_desk():
	if not _in_scene() or _run_locked:return
	if not scene.before_leaving():return
	_run_locked=true
	var old=scene
	scene=null
	old.hide()
	old.set_process_input(false)
	old.set_process(false)
	old.queue_free()
	reading.show()
	_fit()
	await get_tree().process_frame
	_run_locked=false
	queue_redraw()

func _exit():
	if not _commit():return
	if model.save_enabled and model.autosave_error!="" and not model.store_file(model.local_file,true):
		if _in_scene():_return_desk()
		_modal("close_failed")
		return
	if _in_scene() and not scene.before_leaving():return
	get_tree().quit()
