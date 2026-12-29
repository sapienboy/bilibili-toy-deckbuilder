extends RichTextLabel
## Scrollable, offline attribution from the engine embedded in this export.
## Source text is plain text. No links, tracker or external page is opened.
var section=-1
var cached={}

func _ready():
	visible=false
	bbcode_enabled=false
	selection_enabled=true
	scroll_active=true
	mouse_filter=Control.MOUSE_FILTER_STOP
	autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_theme_color_override("default_color",Color("f7e8c8"))
	add_theme_constant_override("line_separation",5)

static func copy_for(group:int)->String:
	if group==0:
		return "Godot Engine "+Engine.get_version_info().string+"\n\n"+Engine.get_license_text()
	if group==1:
		var fonts={"TideKai  /  LXGW WenKai Medium, with new game numerals":"OFL-Kai",
			"TideBrush  /  Ma Shan Zheng":"OFL-Brush","TideTitle  /  Zhi Mang Xing":"OFL-Zhi",
			"TideSerif  /  Noto Serif SC":"OFL"}
		var notices=[]
		for label in fonts:
			notices.append(label+"\n\n"+FileAccess.get_file_as_string("res://assets/fonts/"+fonts[label]+".txt"))
		return "\n\n".join(notices)
	var rows=PackedStringArray([FileAccess.get_file_as_string("res://credits/EARSHOT.txt"),""])
	if OS.has_feature("web"):
		rows.append(FileAccess.get_file_as_string("res://credits/WEB-UNPACK.txt"))
		rows.append("")
	for library in Engine.get_copyright_info():
		rows.append(library.name)
		for entry in library.parts:
			rows.append("\n".join(entry.copyright))
			rows.append(entry.license)
		rows.append("")
	var notices=Engine.get_license_info()
	for id in notices:
		rows.append(id)
		rows.append(notices[id])
		rows.append("")
	return "\n".join(rows)

func display(p,r:Rect2,group:int):
	position=p.offset+r.position*p.zoom
	size=r.size*p.zoom
	var fs=maxi(12,roundi((26 if p.portrait else 21)*p.zoom))
	if get_theme_font_size("normal_font_size")!=fs:add_theme_font_size_override("normal_font_size",fs)
	if group!=section or not visible:
		if not cached.has(group):cached[group]=copy_for(group)
		text=cached[group]
		section=group
		call_deferred("scroll_to_line",0)
	visible=true
