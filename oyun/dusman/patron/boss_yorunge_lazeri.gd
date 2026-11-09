## Boss of level 9, "YÖRÜNGE LAZERİ" (art: araclar/grafik/patronlar_v2.py with
## props of "Sideview Sci-Fi" by ansimuz, CC0): the station's great gun.
## Sweeps the deck with its defence beams (high: lie down; low: jump), drops
## hull plates from above, launches fighters and fires fans from its lens.
## Destroy the UPPER and LOWER BATTERIES (AKÜ); then the LENS can be broken.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "YÖRÜNGE LAZERİ"
	son = true
	puan = 25000
	# v5.8: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	var yeni := ResourceLoader.exists("res://assets/v57/patron/yorunge_lazeri/Idle.png")
	serit = Serit.new("res://assets/v57/patron/yorunge_lazeri" if yeni else "res://assets/v2/patron/yorunge_lazeri",
		248 if yeni else 208, 1.0, Vector2(124, 246) if yeni else Vector2(104, 207))
	add_child(serit)
	govde = Rect2(-64, -34, 141, 34) if yeni else Rect2(-60, -14, 150, 14)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - (126.0 if yeni else 110.0)
	var ust: PatronParcasi
	var alt: PatronParcasi
	var odak: PatronParcasi
	if yeni:
		ust = parca("ÜST AKÜ", 36, Rect2(69, 129, 26, 30), Vector2(82, 133))
		alt = parca("ALT AKÜ", 36, Rect2(7, 161, 44, 62), Vector2(29, 179))
		odak = parca("ODAK", 52, Rect2(113, 157, 28, 24), Vector2(239, 153))
	else:
		ust = parca("ÜST AKÜ", 36, Rect2(96, 53, 64, 30), Vector2(128, 68))
		alt = parca("ALT AKÜ", 36, Rect2(96, 139, 64, 30), Vector2(128, 154))
		odak = parca("ODAK", 52, Rect2(182, 92, 26, 38), Vector2(205, 111))
	kilit = {odak: [ust, alt]}
	gerek = {"yelpaze": odak}
	ayar = {"yelpaze": {"adet": 7, "aci": 0.18, "v": 1.6, "tekrar": 2}, "lazer": {"alcak": false}}
	yagmur_attrs = 2
	yardimci = "drone"
	saldiri_1 = ["lazer", "yagmur", "yelpaze", "lazer", "cagir"]
	saldiri_2 = ["lazer", "yagmur", "lazer", "yelpaze", "cagir", "lazer"]
