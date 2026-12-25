extends Node
## Tek düşmanı düz zeminde oynatıp yakından kare kare çeker (12.28).
##   DISPLAY=:99 godot --path . --resolution 1278x720 --fixed-fps 60 res://testler/dusman_sahne.tscn -- --windowed --bolum 17 --god --sessiz
##     --kalite orta --tur soldier --ozellik 0 --uzak 200 --yer 3190 --kare 120 --her 2 --cikti /tmp/d [--oyuncu-kos 1] [--ates]

var _a := OS.get_cmdline_user_args()


func _deger(ad: String, yoksa := "") -> String:
	var i := _a.find("--" + ad)
	return _a[i + 1] if i >= 0 and i + 1 < _a.size() else yoksa


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	var ana = ekran.vp.get_child(0)
	while not is_instance_valid(ana.dunya) or ana.dunya.frame < 60:
		await get_tree().physics_frame
	ana.ilk_baslik = false
	var d = ana.dunya
	var o = d.oyuncular[0]
	o.koruma = 9999.0
	for y in d._yerler:
		y.oldu = true
	for e in get_tree().get_nodes_in_group("dusman"):
		e.queue_free()
	var x := float(_deger("yer", "3190"))
	d.isinla(Vector2(x - 120.0, 190.0), o)
	for i in 50:
		await get_tree().physics_frame
	var e = d.dogur(_deger("tur", "soldier"), Vector2(x - 120.0 + float(_deger("uzak", "200")), o.global_position.y - 15.0 - float(_deger("yukari", "0"))), int(_deger("ozellik", "0")))
	var her := int(_deger("her", "2"))
	var cikti := _deger("cikti")
	if cikti != "":
		DirAccess.make_dir_recursive_absolute(cikti)
	var no := 0
	for i in int(_deger("kare", "120")):
		await get_tree().physics_frame
		if _a.has("--oyuncu-kos"):
			o.global_position.x += float(_deger("oyuncu-kos"))
		if not is_instance_valid(e):
			break
		if cikti != "" and i % her == 0 and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			var k := im.get_width() / 426.0
			var p: Vector2 = (e.global_position - d.cam) * k
			var b := Vector2(150, 90) * k
			im = im.get_region(Rect2i(Vector2i((p - b / 2).clamp(Vector2.ZERO, Vector2(im.get_size()) - b)), Vector2i(b)))
			im.save_jpg("%s/%03d.jpg" % [cikti, no], 0.92)
			no += 1
	get_tree().quit()
