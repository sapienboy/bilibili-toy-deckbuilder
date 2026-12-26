extends RefCounted
## Native cursor hotspots share the gold nib. The changing silhouette is useful
## on hover even before the next game frame. Touch never needs a visible cursor.
const INK="#161931"
const PACKS=["#d93b28","#228792","#9464cc","#d36622"]
const EDGES=["#ffb68a","#87eee4","#efccff","#ffda57"]
var cache={}
var current=-1

func reset():
	if current!=-1:
		Input.set_custom_mouse_cursor(null)
	current=-1
func set_hero(hero:int,active:bool):
	if DisplayServer.get_name()=="headless":return
	if hero not in range(4):
		reset()
		return
	var slot=hero+4*int(active)
	if current==slot:return
	current=slot
	Input.set_custom_mouse_cursor(icon(hero,active),Input.CURSOR_ARROW,Vector2(2,2))

func icon(hero:int,active:bool)->ImageTexture:
	var slot=hero+4*int(active)
	if not cache.has(slot):
		var svg='<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40" viewBox="0 0 48 48" stroke-linecap="round" stroke-linejoin="round">'
		var col=PACKS[hero] if not active else "#fff0a6"
		var edge=EDGES[hero] if not active else "#fffaf0"
		var silk=PACKS[hero]
		svg+='<g stroke="#100f21" stroke-width="5" fill="#fff3c5"><path d="M3 3L12 25 15 16 25 12Z"/></g><path d="M3 3L12 25 15 16 25 12Z" fill="#fff3c5" stroke="#ffc54f" stroke-width="1.4"/><path d="M4 4L15 16 25 12Z" fill="'+col+'"/>'
		match hero:
			0:
				svg+='<path d="M13 13C21 8 29 11 35 19L30 18Q45 24 45 43L31 34 32 40Q14 32 13 13Z" fill="'+silk+'" stroke="'+INK+'" stroke-width="3.6"/><path d="M15 15L44 42 33 23 34 28 25 18 23 22Z" fill="'+edge+'"/><path d="M11 12L38 36M20 23L19 29M26 28L32 28" fill="none" stroke="#fff8cb" stroke-width="2.2"/>'
			1:
				svg+='<path d="M12 12L36 36M13 24L24 13M35 18C43 39 38 44 16 35" fill="none" stroke="'+INK+'" stroke-width="8"/><path d="M12 12L36 36M13 24L24 13M35 18C43 39 38 44 16 35" fill="none" stroke="'+edge+'" stroke-width="3.6"/><path d="M31 25L32 12 44 18 39 20Z M23 32L12 32 18 44 20 39Z" stroke="'+INK+'" fill="#ffcf6b" stroke-width="2"/><circle cx="21" cy="21" r="5" fill="'+silk+'" stroke="#ffdc7d" stroke-width="2"/>'
			2:
				svg+='<path d="M13 13C31 15 43 22 40 33C36 48 17 44 18 31C18 25 16 18 13 13Z" fill="'+silk+'" stroke="'+INK+'" stroke-width="3.5"/><path d="M15 15Q33 28 26 37C41 36 37 25 15 15Z" fill="'+edge+'"/><path d="M30 17L32 26 40 28 32 30 30 39 28 30 21 28 28 26Z" fill="#fff4db"/><circle cx="12" cy="31" r="3" fill="'+edge+'" stroke="'+INK+'" stroke-width="2"/>'
			3:
				svg+='<g fill="'+edge+'" stroke="'+INK+'" stroke-width="2.8"><path d="M16 33C15 27 25 17 30 20C36 21 43 26 41 34Q40 39 33 37Q29 47 21 43Q16 41 16 33Z"/><circle cx="15" cy="20" r="4.6"/><circle cx="24" cy="15" r="4.6"/><circle cx="34" cy="15" r="4.6"/><circle cx="42" cy="22" r="4.6"/></g><path d="M22 31Q29 22 35 31Q35 34 30 34Q25 40 22 31Z" fill="'+silk+'"/>'
		if active:svg+='<circle cx="13" cy="13" r="9" fill="none" stroke="#fff3b3" stroke-width="2.2"/>'
		var im=Image.new()
		if im.load_svg_from_string(svg+'</svg>')!=OK:return null
		cache[slot]=ImageTexture.create_from_image(im)
	return cache[slot]
