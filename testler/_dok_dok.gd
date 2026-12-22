extends SceneTree
func _init() -> void:
	await process_frame
	var sp = root.get_node("Sprites")
	var keys := FileAccess.get_file_as_string("/tmp/dump/keys.txt").split("\n", false)
	var out := {}
	for k in keys:
		var img: Image
		var ax := 0.0
		var ay := 0.0
		var u = sp.ust.get(k)
		if u != null:
			img = (u[0] as Texture2D).get_image(); ax = u[1]; ay = u[2]
		else:
			var o = sp.index.get(k)
			if o == null: continue
			if img == null:
				var at: Image = sp.atlas.get_image()
				img = at.get_region(Rect2i(o[0], o[1], o[2], o[3])); ax = o[4]; ay = o[5]
		if img.is_compressed(): img.decompress()
		img.save_png("/tmp/dump/%s.png" % k)
		out[k] = [ax, ay, img.get_width(), img.get_height()]
	FileAccess.open("/tmp/dump/capa.json", FileAccess.WRITE).store_string(JSON.stringify(out))
	print("DUMP ", out.size())
	quit()
