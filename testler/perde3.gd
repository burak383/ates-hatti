extends "res://testler/ortak.gd"
# 12.51 · 3. perde: bölümler kurulur, patronlar gelir, harita, hikâye, telsiz ve eski kayıt.
# godot --headless --path . --fixed-fps 60 res://testler/perde3.tscn -- --sessiz [--cikti KLASOR]  (resim için --headless yazma)

const PATRON := {22: ["ara_uy_avci", "boss_uy_tepegoz"], 23: ["ara_uy_kapici", "boss_uy_yurutec"], 24: ["ara_uy_firtina", "boss_uy_yildirim"],
	25: ["ara_uy_gok", "boss_uy_arcura"], 26: ["ara_uy_salyangoz", "boss_uy_karanlik"], 27: ["ara_uy_taht", "boss_uy_zihin"]}
var oyun

func _denetle() -> void:
	if not OS.has_feature("editor") or not Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	_yazilar()
	_kayit()
	var ekran: Ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await bekle(90)
	oyun = ekran.vp.get_child(0)
	dene(oyun.levels.size() == Hikaye.SON and Hikaye.SON == 27, "27 bölüm")
	await _haritalar()
	RenderingServer.render_loop_enabled = false      # yalnız resim alırken çizer
	for n in PATRON:
		await _bolum(n)
	print("PERDE3 ", say - hata, "/", say, " hata=", hata)
	get_tree().quit(1 if hata else 0)


func _yazilar() -> void:
	var en: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dil/en.json"))
	var metinler := []
	for n in range(22, 28):
		dene(Hikaye.BOLUM.has(n) and Hikaye.brifing(n).size() > 0, "%d adı ve brifingi" % n)
		metinler.append_array([Hikaye.bolum_adi(n), Hikaye.gorev(n)])
		for kip in ["giris", "cikis"]:
			var s := TelsizKutusu.bolum_satirlari(n, kip, false)
			dene(s.size() >= 2, "%d telsiz %s" % [n, kip])
			for x in TelsizKutusu.yukle()[str(n)][kip]:
				dene(x.size() == 3 and x[1] != "" and x[2] != "" and x[1] != x[2], "%d telsiz iki dilde" % n)
	dene(TelsizKutusu.bolum_satirlari(27, "cikis", false)[-1].kim == "", "final anlatımı")
	for ad in ["perde3", "sonra_24", "sonra_26", "son3"] + range(22, 28).map(func(n): return "brifing_%d" % n):
		for p in Hikaye.SAHNE[ad]:
			dene(ResourceLoader.exists("res://assets/hd/hikaye/%s.jpg" % p.resim) or ResourceLoader.exists("res://assets/hikaye/k_%s.png" % p.resim), "panel " + p.resim)
			for s in p.satirlar:
				metinler.append(s[1])
	for m in metinler:
		dene(en.get(m, "") != "", "İngilizcesi yok: " + m)


func _kayit() -> void:
	# Kayit yazması kapalı: dosyayı elle kur, Ayar'ı yeniden okut, sonra her şeyi geri koy.
	var yedek := FileAccess.get_file_as_bytes(Ayar.PATH)
	var onceki := [Ayar.acik_bolum, Ayar.dereceler.duplicate(), Ayar.finaller]
	for satir in [[21, true, 22], [21, false, 21], [9, true, 9], [25, true, 25]]:
		var c := ConfigFile.new()
		c.set_value("oyun", "acik_bolum", satir[0])
		c.set_value("oyun", "bolum_duzeni", 2)
		if satir[1]:
			c.set_value("derece", str(satir[0]), "B")
		c.save(Ayar.PATH)
		Ayar.dereceler = {}
		Ayar.finaller = 0
		Input.joy_connection_changed.disconnect(TusIpucu.kol_degisti)
		Ayar._ready()
		dene(Ayar.acik_bolum == satir[2], "eski kayıt %s -> %d" % [satir, Ayar.acik_bolum])
	if yedek.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Ayar.PATH))
	else:
		var f := FileAccess.open(Ayar.PATH, FileAccess.WRITE)
		f.store_buffer(yedek)
		f.close()
	Ayar.acik_bolum = onceki[0]
	Ayar.dereceler = onceki[1]
	Ayar.finaller = onceki[2]


func _haritalar() -> void:
	var gorulen := {}
	for p in [1, 2, 3]:
		var yer := HaritaEkrani.yer_tablosu(p)
		gorulen[HaritaEkrani.doku(p)] = true
		for n in range(Hikaye.perde_bas(p), Hikaye.perde_son(p) + 1):
			dene(yer.has(n) and Rect2(0, 0, 426, 240).has_point(yer[n]), "harita %d yer %d" % [p, n])
			if n < Hikaye.perde_son(p):
				dene(HaritaEkrani.yol(n, p).size() >= 2, "harita %d yol %d" % [p, n])
	dene(gorulen.size() == 3, "üç ayrı harita")
	var h := HaritaEkrani.new()
	h.hedef = 26
	add_child(h)
	await bekle(100)
	dene(h.ad.text != "", "3. harita ekranı")
	await cek("harita3")
	h.queue_free()


func _bolum(n: int) -> void:
	for tur in PATRON[n]:       # her patron için bölüm yeniden kurulur: ilk arenanın kilidi ikinciye kalmasın
		oyun.oyun_modu = "hikaye"
		oyun.level_i = n - 1
		oyun._start_level()
		await bekle(100)
		var d = oyun.dunya
		var o = d.oyuncular[0]
		dene(d.bolum_no == n and o.canli(), "%d kuruldu" % n)
		d.bitti.disconnect(oyun._on_finished)
		dene(d._yerler.filter(func(y): return y.tur == tur).size() == 1, "%d haritasında %s" % [n, tur])
		o.koruma = 9999.0
		var yeri := Vector2.ZERO
		for y in d._yerler:
			y.oldu = y.tur != tur
			if y.tur == tur:
				yeri = y.pos
		for e in get_tree().get_nodes_in_group("dusman"):
			e.queue_free()
		d.isinla(Vector2(yeri.x - 260.0, yeri.y - 2.0), o)
		for i in 900:
			if d.patron and d.patron.evre >= 1:
				break
			await get_tree().physics_frame
			if not d.patron:
				o.global_position.x += 1.5
		var geldi: bool = is_instance_valid(d.patron) and d.patron.tur == tur
		dene(geldi, "%d patronu %s geldi" % [n, tur])
		if geldi:
			dene(d.patron.boss_adi != "", tur + " adı")
			await bekle(200)
			await cek("%d_%s" % [n, tur])


func cek(ad: String) -> void:
	var i := OS.get_cmdline_user_args().find("--cikti")
	if i < 0:
		return
	var k: String = OS.get_cmdline_user_args()[i + 1]
	DirAccess.make_dir_recursive_absolute(k)
	RenderingServer.render_loop_enabled = true
	await bekle(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(k.path_join(ad + ".jpg"), 0.9)
	RenderingServer.render_loop_enabled = false
