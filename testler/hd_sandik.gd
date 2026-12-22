extends SceneTree

func _initialize() -> void:
	var texture := load("res://assets/hd/dekor/sandik.png") as Texture2D
	var im := texture.get_image() if texture else Image.new()
	var hata := 0
	if im.is_empty() or im.get_size() != Vector2i(1024, 1024) or im.get_format() != Image.FORMAT_RGBA8:
		hata += 1
	else:
		# Köşeler kuma ait değil; orta bölge ahşap gövdenin içindedir.
		if im.get_pixel(8, 8).a > 0.02 or im.get_pixel(1015, 1015).a > 0.02:
			hata += 1
		if im.get_pixel(512, 512).a < 0.98:
			hata += 1
	var cevre_script := load("res://oyun/dunya/cevre64.gd")
	if cevre_script == null:
		hata += 1
	else:
		var kasa = cevre_script.Sandik14.new()
		if kasa.doku == null or kasa.texture_filter != CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS:
			hata += 1
		kasa.free()
	print("HD SANDIK boyut=", im.get_size(), " alfa=", im.get_pixel(8, 8).a, "/", im.get_pixel(512, 512).a, " hata=", hata)
	quit(int(hata > 0))
