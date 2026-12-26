extends SceneTree
## Bundle the same transparent game artwork at native Windows icon sizes.
func _init():
	var src=Image.load_from_file(ProjectSettings.globalize_path("res://icon.png"))
	if not src or src.is_empty() or src.get_size()!=Vector2i(256,256):
		push_error("Invalid application icon")
		quit(1)
		return
	var file=FileAccess.open(ProjectSettings.globalize_path("res://../build/WhalefallPost.ico"),FileAccess.WRITE)
	if not file:
		push_error("Cannot write application icon")
		quit(1)
		return
	var sizes=[16,20,24,32,40,48,64,96,128,256]
	file.store_16(0)
	file.store_16(1)
	file.store_16(sizes.size())
	var offset=6+16*sizes.size()
	var frames=[]
	for size in sizes:
		var picture=src.duplicate()
		if size<256:picture.resize(size,size,Image.INTERPOLATE_LANCZOS)
		var pixels=picture.save_png_to_buffer()
		frames.append(pixels)
		file.store_8(size%256)
		file.store_8(size%256)
		file.store_16(0)
		file.store_16(1)
		file.store_16(32)
		file.store_32(pixels.size())
		file.store_32(offset)
		offset+=pixels.size()
	for image in frames:file.store_buffer(image)
	file.flush()
	var valid=file.get_error()==OK and file.get_length()==offset
	file.close()
	print("Whalefall icon: ",sizes," sizes, ",offset," bytes")
	quit(int(not valid))
