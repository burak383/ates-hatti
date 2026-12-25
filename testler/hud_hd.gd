extends Node
## v12.27 HD gösterge denetimi: her durumda taşma ve görünürlük; --cikti KLASOR verilirse fotoğraf da çeker.
##   DISPLAY=:99 godot --path . --resolution 1704x960 res://testler/hud_hd.tscn -- --bolum 7 --patron-basi --god --sessiz --cikti /tmp/hud [--iki-oyuncu]

var _a := OS.get_cmdline_user_args()
var hata := 0


func _bak(iyi: bool, ad: String) -> void:
	if not iyi:
		hata += 1
		printerr("HUD HATA: ", ad)


func _foto(ad: String) -> void:
	for i in 3:
		await get_tree().process_frame
	var i := _a.find("--cikti")
	if i < 0 or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(_a[i + 1])
	get_viewport().get_texture().get_image().save_jpg(_a[i + 1].path_join(ad + ".jpg"), 0.92)


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	var ana = ekran.vp.get_child(0)
	while not is_instance_valid(ana.dunya) or ana.dunya.frame < 100:
		await get_tree().physics_frame
	var d = ana.dunya
	var h: Gosterge = d.hud
	while not d.oyuncular.all(func(o): return o.canli()):
		await get_tree().physics_frame
	await _foto("1_bas")
	for o in d.oyuncular:
		o.koruma = 9999.0
		o.silah_seviye = 3
		o.yedek_silah = 3
		o.hizli = true
		o.tabanca.isi = 88.0
		o.kombo = 20
		o.kombo_an = d.frame + 3
		o.tabanca.guc = 2.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _foto("2_kizgin_kombo")
	for o in d.oyuncular:
		o.tabanca.guc = 0.0
		o.tabanca.isi = 100.0
		o.tabanca.kilit = 0.6
		o.tabanca.kilit_bas = 0.9
		o.can.kalan = 1
	await get_tree().physics_frame
	await get_tree().physics_frame
	for i in 2:                    # sinyal, düğümlerin _process adımından önce gelir
		await get_tree().process_frame
	_bak(h.ust.hd.isi.u.isi_kilit, "kilit göstergeye geçmedi")
	_bak(d.oyuncular[0].get_children().any(func(c): return c is HudHD.Halka and c.visible), "soğutma halkası yok")
	await _foto("3_kilit")
	if _a.has("--patron-basi") or _a.has("--ara-basi"):
		for y in d._yerler:
			y.oldu = not y.tur.begins_with("ara_" if _a.has("--ara-basi") else "boss_")
			if not y.oldu:
				for o in d.oyuncular:
					d.isinla(Vector2(y.pos.x - 260.0, y.pos.y - 2.0), o)
		for i in 900:
			if d.patron and d.patron.evre >= 1:
				break
			await get_tree().physics_frame
			if not d.patron:
				for o in d.oyuncular:
					o.global_position.x += 1.5
		for f in [1.0, 0.45, 0.2]:
			d.patron.hp = maxi(1, int(d.patron.max_hp * f))
			for i in 40:
				await get_tree().physics_frame
			_bak(h.patron_hd.evre == {1.0: 1, 0.45: 2, 0.2: 3}[f], "evre yanlış %s" % f)
			var cubuk: Array = h.patron_hd.liste[0]
			_bak(cubuk[0] - 9.0 >= HudHD.GENIS - 6.0, "patron çubuğu kümenin üstünde")
			await _foto("4_patron_%d" % h.patron_hd.evre)
	for e in Ayar.EVRENLER:
		Ayar.evren_modu = e
		await get_tree().physics_frame
		await get_tree().physics_frame
		_bak(h.ust.hd.visible, "görünüm %d" % e)
	print("HUD HD hata=", hata)
	get_tree().quit(int(hata > 0))
