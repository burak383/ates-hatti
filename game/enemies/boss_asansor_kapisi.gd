## Boss of level 18, "ASANSÖR KAPISI" (drawn in patronlar_v35.py): the gate at
## the top of the space elevator, overgrown by the hive. Two turrets guard it;
## the iris in the middle is a living door. UPPER and LOWER TURRETS, then the IRIS.
extends GenelPatron


func _kur() -> void:
	boss_adi = "KAF KAPISI"        # v4.0: Mount Kaf's gate, the Zümrüdüanka on it
	son = true
	score = 22000
	serit = Serit.new("res://assets/v40/patron/kaf_kapisi", 208, 1.0, Vector2(104, 207))
	add_child(serit)
	govde = Rect2(-84, -200, 168, 200)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 104.0
	var ust := parca("ÜST TARET", 40, Rect2(160, 40, 48, 28), Vector2(200, 54))
	var alt := parca("ALT TARET", 40, Rect2(160, 136, 48, 28), Vector2(200, 150))
	var iris := parca("İRİS", 60, Rect2(64, 62, 80, 80), Vector2(104, 102))
	kilit = {iris: [ust, alt]}
	gerek = {"ates": ust, "bomba": alt, "lazer": iris, "yelpaze": iris}
	ayar = {"ates": {"sayi": 5, "ara": 8, "hiz": 2}, "bomba": {"sayi": 3}, "lazer": {"alcak": true},
		"yelpaze": {"adet": 8, "aci": 0.18, "v": 1.5, "tekrar": 2}}
	yagmur_attrs = 2
	saldiri_1 = ["ates", "bomba", "cagir", "yagmur", "lazer"]
	saldiri_2 = ["ates", "lazer", "bomba", "yelpaze", "cagir", "lazer"]
