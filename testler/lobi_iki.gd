extends Node
## İki süreç gerçek sunucuda arkadaş olur, davetle buluşur, oynar, menüye döner ve hesaplarını siler.
##   rm -f /tmp/iki_kod; her rol için: XDG_DATA_HOME=/tmp/iki_ROL godot --headless --path . res://testler/lobi_iki.tscn -- --sessiz --menu --dil tr --rol A|B
var l; var b; var rol: String
func yaz(s): print("IKI ", rol, " ", s)
func bekle(ad: String, f: Callable, sn := 60.0) -> bool:
	var son := Time.get_ticks_msec() + int(sn * 1000)
	while Time.get_ticks_msec() < son:
		if f.call(): yaz("OK " + ad); return true
		await get_tree().create_timer(0.1).timeout
	yaz("OLMADI %s | sayfa=%s durum=%s bilgi=%s hata=%s dost=%s" % [ad, b.sayfa, l.durum, l.bilgi.text, b.f.hata, b.dostlar])
	await b.f.hesap_sil(); get_tree().quit(1); return false
func dugme(m: String) -> bool:
	for c in l.panel.find_children("*", "Button", true, false):
		if c.text == m: c.pressed.emit(); yaz("bas " + m); return true
	return false
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); rol = a[a.find("--rol") + 1]
	var e = preload("res://game/ekran.tscn").instantiate(); add_child(e); l = e.yerel; b = l.lobi
	await get_tree().create_timer(1.5).timeout
	l.ac(true)
	b.otomatik = false
	if not await bekle("ana sayfa", func(): return b.sayfa == "ARKADAŞLAR" and b.f.kodum != ""): return
	b.f.ad = "Ayla" if rol == "A" else "Bora"; await b.f.nabiz()
	if a.has("--lobi-kural"):      # emülatör: yalnız lobideki oyuncu listesi
		l.geri()
		l.ac()
		if not await bekle("lobide goruyor", func(): return b.lobi_kisi.size() == 1, 40): return
		yaz(str(b.lobi_kisi))
		await get_tree().create_timer(25 if rol == "A" else 3).timeout
		if rol == "A": yaz("ayrilan silindi " + str(b.lobi_kisi.is_empty()))
		await b.f.hesap_sil()
		yaz("bitti"); get_tree().quit(); return
	if rol == "A":
		var k := FileAccess.open("/tmp/iki_kod", FileAccess.WRITE); k.store_string(b.f.kodum); k.close()
		if not await bekle("istek geldi", func(): return dugme("KABUL")): return
		if not await bekle("davet gonder", func(): return b.sayfa == "ARKADAŞLAR" and dugme("DAVET ET")): return
	else:
		if not await bekle("kod dosyasi", func(): return FileAccess.file_exists("/tmp/iki_kod")): return
		dugme("+  ARKADAŞ EKLE"); b.alan.text = FileAccess.get_file_as_string("/tmp/iki_kod"); dugme("İSTEK GÖNDER")
		if not await bekle("davet geldi", func(): return dugme("KATIL")): return
	if not await bekle("hazir odasi", func(): return b.ekip): return
	await get_tree().create_timer(1.5 if rol == "A" else 3.0).timeout
	dugme("GÖREVİ BAŞLAT" if rol == "A" else "HAZIRIM")
	if not await bekle("oyun basladi", func(): return (l.evde() or l.konuk()) and l.ana.dunya and l.ana.dunya.frame > 60): return
	await get_tree().create_timer(3).timeout
	yaz("oyuncu %d kare %d relay %s" % [l.ana.dunya.oyuncular.size(), l.ana.dunya.frame, b.aktarim])
	if rol == "B": l.geri(); await get_tree().create_timer(0.3).timeout; l.geri()
	if not await bekle("menuye dondu", func(): return b.sayfa == "ARKADAŞLAR" and l.durum == "bulut"): return
	if not await bekle("listede", func(): return b.dostlar.size() == 1 and b.dostlar[0][1] == "dost"): return
	yaz(str(b.dostlar)); l.geri()
	l.ac()      # lobi: iki oyuncu birbirini ve açılan odayı görür
	if not await bekle("lobi", func(): return b.sayfa == "LOBİ"): return
	if rol == "A":
		await get_tree().create_timer(6).timeout
		dugme("ODA AÇ")
		if not await bekle("yabanci istedi", func(): return dugme("KABUL ET")): return
	else:
		if not await bekle("oda gorundu", func(): return not b.lobi_oda.is_empty()): return
		dugme("HEMEN OYNA")
	if not await bekle("lobiden hazir odasi", func(): return b.ekip): return
	await get_tree().create_timer(3 if rol == "A" else 9).timeout
	if b.ekip: l.geri()      # A ayrılır, B kopunca kendiliğinden döner
	if not await bekle("lobiye dondu", func(): return b.sayfa == "LOBİ"): return
	dugme("AYNI WI-FI"); yaz("lan durum " + l.durum); l.geri()
	if not await bekle("landan geri", func(): return b.sayfa == "LOBİ"): return
	await get_tree().create_timer(3).timeout
	yaz("hesap sil %s" % await b.f.hesap_sil()); l.geri(); yaz("kapandi %s" % (not l.acik)); get_tree().quit()
