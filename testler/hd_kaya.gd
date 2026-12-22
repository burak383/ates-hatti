extends SceneTree

func _initialize() -> void:
	var paths := [
		"res://assets/hd/dekor/buz_kaya_b.png",
		"res://assets/hd/dekor/buz_kaya_a.png",
		"res://assets/hd/dekor/magara_kaya.png",
		"res://assets/hd/dekor/magara_sirt.png"
	]
	var hata := 0
	for path in paths:
		var texture := load(path) as Texture2D
		if texture == null:
			hata += 1
			continue
		var im := texture.get_image()
		if im.is_empty() or im.get_pixel(0, 0).a > 0.02 or im.get_pixel(im.get_width()-1, im.get_height()-1).a > 0.02:
			hata += 1
			continue
		var opaque := 0
		for y in range(0, im.get_height(), 8):
			for x in range(0, im.get_width(), 8):
				if im.get_pixel(x, y).a > 0.98:
					opaque += 1
		if opaque < 100:
			hata += 1
	var cevre_script := load("res://oyun/dunya/cevre64.gd")
	if cevre_script == null:
		hata += 1
	else:
		var dunya := {"tema": ""}
		var cevre = cevre_script.new()
		cevre.d = dunya
		var rotalar := [
			["buzul", true, 16.0, "buz_kaya_b.png"],
			["buzul", true, 144.0, "buz_kaya_a.png"],
			["magara", false, 16.0, "magara_kaya.png"],
			["magara", false, 144.0, "magara_sirt.png"]
		]
		for rota in rotalar:
			dunya["tema"] = rota[0]
			cevre._kaya(Vector2(rota[2],70),Vector2(96,64),rota[1])
			var sprite := cevre.get_child(0) as Sprite2D
			if sprite == null or not sprite.texture.resource_path.ends_with(rota[3]) or sprite.texture_filter != CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS or not is_equal_approx(sprite.position.y,40.0):
				hata += 1
		dunya["tema"] = "orman"
		cevre._kaya(Vector2(300,70),Vector2(96,64),false)
		if cevre.get_child_count() != 7:
			hata += 1
		cevre.free()
	print("HD KAYA dokular=", paths.size(), " temalar=4 fallback=3 hata=", hata)
	quit(int(hata > 0))
