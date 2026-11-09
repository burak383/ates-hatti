## Boss of level 18, "ASANSÖR KAPISI" (drawn in patronlar_v35.py): the gate at
## the top of the space elevator, overgrown by the hive. Two turrets guard it;
## the iris in the middle is a living door. UPPER and LOWER TURRETS, then the IRIS.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "KAF KAPISI"        # v4.0: Mount Kaf's gate, the Zümrüdüanka on it
	son = true
	puan = 22000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd; taretler
	# taret_ciz.py ile eklendi); yoksa eski hali
	var yeni := ResourceLoader.exists("res://assets/v57/patron/kaf_kapisi/Idle.png")
	if yeni:
		serit = Serit.new("res://assets/v57/patron/kaf_kapisi", 216, 1.0, Vector2(105, 215))
	else:
		serit = Serit.new("res://assets/v40/patron/kaf_kapisi", 208, 1.0, Vector2(104, 207))
	add_child(serit)
	govde = Rect2(-92, -192, 170, 192) if yeni else Rect2(-84, -200, 168, 200)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - (111.0 if yeni else 104.0)
	var ust: PatronParcasi
	var alt: PatronParcasi
	var iris: PatronParcasi
	if yeni:
		ust = parca("ÜST TARET", 40, Rect2(172, 77, 35, 18), Vector2(206, 85))
		alt = parca("ALT TARET", 40, Rect2(172, 151, 35, 18), Vector2(206, 159))
		iris = parca("İRİS", 60, Rect2(89, 79, 34, 34), Vector2(106, 96))
	else:
		ust = parca("ÜST TARET", 40, Rect2(160, 40, 48, 28), Vector2(200, 54))
		alt = parca("ALT TARET", 40, Rect2(160, 136, 48, 28), Vector2(200, 150))
		iris = parca("İRİS", 60, Rect2(64, 62, 80, 80), Vector2(104, 102))
	kilit = {iris: [ust, alt]}
	gerek = {"ates": ust, "bomba": alt, "lazer": iris, "yelpaze": iris}
	ayar = {"ates": {"sayi": 5, "ara": 8, "hiz": 2}, "bomba": {"sayi": 3}, "lazer": {"alcak": true},
		"yelpaze": {"adet": 8, "aci": 0.18, "v": 1.5, "tekrar": 2}}
	yagmur_attrs = 2
	saldiri_1 = ["ates", "bomba", "cagir", "yagmur", "lazer"]
	saldiri_2 = ["ates", "lazer", "bomba", "yelpaze", "cagir", "lazer"]
