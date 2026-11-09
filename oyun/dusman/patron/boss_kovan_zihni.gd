## The last boss (level 20), "KOVAN ZİHNİ" (drawn in patronlar_v35.py): the
## mind of the hive - and grown into it, Demir Zihin's face: its backup, which
## uploaded itself into the hive with the last signal. Break the two LOBES; the
## face is torn away and the hive's EYE beneath it is bare.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "KOVAN ZİHNİ"
	son = true
	puan = 50000
	# v5.9: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	var yeni := ResourceLoader.exists("res://assets/v57/patron/kovan_zihni/Idle.png")
	serit = Serit.new("res://assets/v57/patron/kovan_zihni" if yeni else "res://assets/v35/patron/kovan_zihni",
		208, 1.0, Vector2(104, 207))
	add_child(serit)
	govde = Rect2(-80, -16, 160, 16)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 110.0
	hasar_klasor = "res://assets/v57/patron/kovan_zihni_hasar" if yeni else "res://assets/v35/patron/kovan_zihni_hasar"
	hasar_esik = 2
	var sol: PatronParcasi
	var sag: PatronParcasi
	var goz: PatronParcasi
	if yeni:
		sol = parca("SOL LOB", 46, Rect2(42, 53, 58, 67), Vector2(71, 75))
		sag = parca("SAĞ LOB", 46, Rect2(108, 53, 58, 67), Vector2(137, 75))
		goz = parca("ZİHİN", 90, Rect2(86, 128, 38, 47), Vector2(105, 155))
	else:
		sol = parca("SOL LOB", 46, Rect2(20, 36, 70, 100), Vector2(56, 70))
		sag = parca("SAĞ LOB", 46, Rect2(118, 36, 70, 100), Vector2(152, 70))
		goz = parca("ZİHİN", 90, Rect2(74, 90, 60, 64), Vector2(104, 120))
	kilit = {goz: [sol, sag]}
	gerek = {"ates": sol, "fuze": sag, "yelpaze": goz, "lazer": goz, "bomba": goz}
	ayar = {"ates": {"sayi": 5, "ara": 9, "hiz": 2}, "fuze": {"sayi": 3}, "bomba": {"sayi": 3},
		"yelpaze": {"adet": 9, "aci": 0.17, "v": 1.6, "tekrar": 3}, "lazer": {"alcak": false}}
	yagmur_attrs = 3
	saldiri_1 = ["ates", "yagmur", "fuze", "ates", "cagir"]
	saldiri_2 = ["yelpaze", "lazer", "bomba", "yagmur", "lazer", "cagir"]
