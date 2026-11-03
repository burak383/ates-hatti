## Boss of level 9, "YÖRÜNGE LAZERİ" (art: araclar/grafik/patronlar_v2.py with
## props of "Sideview Sci-Fi" by ansimuz, CC0): the station's great gun.
## Sweeps the deck with its defence beams (high: lie down; low: jump), drops
## hull plates from above, launches fighters and fires fans from its lens.
## Destroy the UPPER and LOWER BATTERIES (AKÜ); then the LENS can be broken.
extends GenelPatron


func _kur() -> void:
	boss_adi = "YÖRÜNGE LAZERİ"
	son = true
	score = 25000
	serit = Serit.new("res://assets/v2/patron/yorunge_lazeri", 208, 1.0, Vector2(104, 207))
	add_child(serit)
	govde = Rect2(-60, -14, 150, 14)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 110.0
	var ust := parca("ÜST AKÜ", 30, Rect2(96, 53, 64, 30), Vector2(128, 68))
	var alt := parca("ALT AKÜ", 30, Rect2(96, 139, 64, 30), Vector2(128, 154))
	var odak := parca("ODAK", 44, Rect2(182, 92, 26, 38), Vector2(205, 111))
	kilit = {odak: [ust, alt]}
	gerek = {"yelpaze": odak}
	ayar = {"yelpaze": {"adet": 7, "aci": 0.18, "v": 1.6, "tekrar": 2}, "lazer": {"alcak": false}}
	yagmur_attrs = 2
	yardimci = "drone"
	saldiri_1 = ["lazer", "yagmur", "yelpaze", "lazer", "cagir"]
	saldiri_2 = ["lazer", "yagmur", "lazer", "yelpaze", "cagir", "lazer"]
