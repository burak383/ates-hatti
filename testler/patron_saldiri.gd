extends Node
## Patron saldırılarını sırayla oynatıp kare kare fotoğraflar (12.25).
##   DISPLAY=:99 godot --path . --resolution 1280x720 res://testler/patron_saldiri.tscn -- --bolum 7 --patron-basi
##     --god --sessiz --kalite orta --saldirilar bekle,yelpaze --her 12 --cikti /tmp/p/b7
## --saldirilar yoksa patronun iki turu oynar. --ofke patronu yarı cana indirir. --varyant N biçimi sabitler.
## --izgara patronun çizim koordinatlarını (nokta() girdisi) ve namlu noktalarını üstüne çizer.
## --yerlesim X oyuncuyu ekranın X noktasına koyar, --boy tam küçültmeden kaydeder.

var _a := OS.get_cmdline_user_args()


func _deger(ad: String, yoksa := "") -> String:
	var i := _a.find("--" + ad)
	return _a[i + 1] if i >= 0 and i + 1 < _a.size() else yoksa


## Kareleri 20 birimlik ızgara; kırmızı artılar parçaların namluları.
func _izgara(ci: Node2D, b) -> void:
	var yazi := ThemeDB.fallback_font
	ci.draw_set_transform(-ci.global_position)
	for i in 16:
		for j in 16:
			var p: Vector2 = b.nokta(Vector2(i, j) * 20.0)
			if not b.dunya.ekranda(p):
				continue
			ci.draw_circle(p, 0.9, Color.YELLOW if i % 2 == 0 and j % 2 == 0 else Color.CYAN)
			if i % 2 == 0 and j % 2 == 0:
				ci.draw_set_transform(p - ci.global_position, 0.0, Vector2.ONE * 0.4)
				ci.draw_string(yazi, Vector2(2, -2), "%d,%d" % [i * 20, j * 20], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
				ci.draw_set_transform(-ci.global_position)
	for pp in b.namlu:
		var q: Vector2 = b._namlu(pp)
		for v in [Vector2(4, 0), Vector2(0, 4)]:
			ci.draw_line(q - v, q + v, Color.RED, 1.2)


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
	var pilot := _a.has("--otopilot")      # oyuncuyu test botu oynatır, patronun canı bitmez
	if not pilot:
		o.koruma = 9999.0
	var on_ek := "ara_" if _a.has("--ara-basi") else "boss_"
	var yeri := Vector2.ZERO
	for y in d._yerler:
		if y.tur.begins_with(on_ek):
			yeri = y.pos
			y.oldu = false
		else:
			y.oldu = true
	for e in get_tree().get_nodes_in_group("dusman"):
		e.queue_free()
	RenderingServer.render_loop_enabled = false
	d.isinla(Vector2(yeri.x - 260.0, yeri.y - 2.0), o)
	for i in 900:
		if d.patron and d.patron.evre >= 1:
			break
		await get_tree().physics_frame
		if not d.patron:
			o.global_position.x += 1.5
	RenderingServer.render_loop_enabled = true
	var b = d.patron
	if not b or b.evre != 1:
		push_error("patron gelmedi")
		get_tree().quit(1)
		return
	if _a.has("--izgara"):
		var ci := Node2D.new()
		ci.z_index = 90
		ci.material = CanvasItemMaterial.new()
		ci.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		ci.draw.connect(_izgara.bind(ci, b))
		get_tree().physics_frame.connect(ci.queue_redraw)
		b.get_parent().add_child(ci)
		print("NAMLU ", b.tur, " ", b.namlu.values())
	if _a.has("--ofke"):
		for pp in b.parcalar:
			pp.hp = maxi(1, pp.max_hp * 45 / 100)
		b._hp_topla()
	var cikti := _deger("cikti", "/tmp/p/x")
	DirAccess.make_dir_recursive_absolute(cikti)
	var her := int(_deger("her", "12"))
	var yer := float(_deger("yerlesim", "110"))
	var liste: Array = Array(_deger("saldirilar").split(",", false))
	if liste.is_empty():
		liste = b._sira(false) + b._sira(true)
	var no := 0
	for ad in liste:
		d.mermileri_sil()
		if not pilot or no == 0:
			o.global_position = Vector2(d.cam.x + yer, d.fizik.zemin_y(d.cam.x + yer, d.cam.y + 60.0) - 1.0)
		o.velocity = Vector2.ZERO
		b.queue = [ad]
		b.set("_devam", "")  # yalnız VeriPatronu
		b.act = "rest"
		b.t = 1
		var k := 0
		while k < 420:
			await get_tree().physics_frame
			if _deger("varyant") != "" and b.adim == 0:
				b.varyant = int(_deger("varyant"))
			o.can.kalan = o.can.en_cok
			if pilot:
				for pp in b.parcalar:
					pp.hp = pp.max_hp
			if k % her == 0 and DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				var im: Image = ekran.vp.get_texture().get_image()
				if _deger("boy") != "tam":
					im.resize(639, 360, Image.INTERPOLATE_BILINEAR)
				im.save_jpg("%s/%02d_%s_%03d.jpg" % [cikti, no, ad, k], 0.9)
			k += 1
			if k > 4 and b.act == "rest":
				break
			if not is_instance_valid(b) or b.evre != 1:
				break
		print("SALDIRI %s %d kare" % [ad, k])
		no += 1
	get_tree().quit()
