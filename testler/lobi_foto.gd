extends Node
## Çevrimiçi sayfaların fotoğrafı; sunucuya bağlanmaz, örnek kişiler kullanır.
##   godot --path . --resolution 1280x660 res://testler/lobi_foto.tscn -- --windowed --menu --sessiz --cikti KLASOR [--dil en]
const DOST := [[0, "davet", "a", "▲  Burak", "Seni oyuna çağırıyor", "123456"], [1, "istek", "b", "◆  Elif", "Arkadaş olmak istiyor", ""], [2, "dost", "c", "★  Kaan", "Çevrimiçi", ""],
	[3, "dost", "d", "☀  Mert", "Oyunda", ""], [4, "dost", "e", "●  Zeynep", "Çevrimdışı", ""], [5, "bekle", "f", "✚  Deniz", "Onay bekleniyor", ""]]



func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var yol := a[a.find("--cikti") + 1]
	var e = preload("res://game/ekran.tscn").instantiate()
	add_child(e)
	var l = e.yerel
	var b = l.lobi
	await get_tree().create_timer(0.8).timeout
	b.f.taban = ""      # ağ yok
	l.ac(true)
	await get_tree().create_timer(0.4).timeout
	l.cevrimdisi = false
	b.f.ad = "Volkan"
	b.f.kodum = "DC3EAB2D"
	l.durum = "ornek"
	var sayfalar := {"bos": func(): b.dostlar = []; b.menu(); b.tam_bak = 1; b._satirlari_ciz(),
		"ana": func(): b.dostlar = DOST.duplicate(true); b.menu(),
		"lobi_bos": func(): b.lobide = true; b.menu(),
		"lobi": func(): b.lobi_oda = [["1", "Kaan", 3], ["2", "Zeynep", 1], ["3", "Mert", 12], ["4", "Deniz", 7]]; b.lobi_kisi = [["a", "★  Burak"], ["b", "◆  Elif"], ["c", "●  Uzun Oyuncu Adı"], ["d", "▲  Ayla"], ["e", "✚  Bora"], ["f", "☀  Can"]]; b.menu(),
		"oyuncu": func(): b.oyuncu_sayfa("a", "★  Burak"),
		"dost": func(): b.dost_sayfa(DOST[2]), "ekle": b.ekle_sayfa, "kod": b.kod_sayfa, "profil": b.profil,
		"kurulu": func(): b.ekran("ÖZEL ODA    /    BÖLÜM 1"); b._kod_goster("903758"); l.bilgi.text = "Konuk bekleniyor. Oda 5 dakika açık kalır.",
		"hazir": func(): b.kanal = OfflineMultiplayerPeer.new(); b.ev = true; b.diger_ad = "Kaan"; b.hazirlik(false); l.durum = "ornek",
		"hazir_konuk": func(): b.ev = false; b.hazirlik(false); l.durum = "ornek"}
	var hata := 0
	for s in sayfalar:
		sayfalar[s].call()
		for i in 4:
			await get_tree().process_frame
		for c in l.panel.find_children("*", "", true, false):
			if (c is Button or c is Label) and c.is_visible_in_tree() and c.text != "" and c.autowrap_mode == TextServer.AUTOWRAP_OFF:
				var en: float = c.get_theme_font("font").get_string_size(tr(c.text), HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x
				if en > c.size.x - (20.0 if c is Button else 0.0) + 1.0:
					hata += 1
					print("SIĞMADI ", s, " | ", tr(c.text), " | ", int(en), " > ", int(c.size.x))
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(yol.path_join("lobi_%s.png" % s))
	hata += await _dokunmatik(l, b)
	print("LOBI FOTO hata=", hata)
	get_tree().quit(mini(hata, 1))


## Parmakla kaydırma listeyi oynatır ve düğmeye basmaz; kısa dokunuş basar.
func _dokunmatik(l, b) -> int:
	b.lobide = true
	b.menu()
	for i in 4:
		await get_tree().process_frame
	var kay: ScrollContainer = b.kisiler_v.get_parent()
	var p := kay.get_global_rect().position + Vector2(40, 90)
	_parmak(l, p, true)
	for i in 8:
		var s := InputEventScreenDrag.new()
		s.relative = Vector2(0, -8)
		p += s.relative
		s.position = p
		l.girdi(s)
	_parmak(l, p, false)
	var hata := int(kay.scroll_vertical < 10 or b.sayfa != "LOBİ")
	p = kay.get_global_rect().position + Vector2(40, 90)
	_parmak(l, p, true)
	_parmak(l, p, false)
	hata += int(b.sayfa != "OYUNCU KARTI")
	if hata:
		print("DOKUNMATIK ", kay.scroll_vertical, " ", b.sayfa)
	return hata


func _parmak(l, p: Vector2, bas: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.position = p
	t.pressed = bas
	l.girdi(t)
