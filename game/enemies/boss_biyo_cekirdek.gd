## Boss of level 7, "BİYO-ÇEKİRDEK" (art: araclar/grafik/patronlar_v2.py with
## the cloning tubes of "Warped Sci-Fi Lab" by ansimuz, CC0): the thing Demir
## Zihin grows in the lab, a heart of biomass in a vat between two cloning
## tubes. Drips acid from the pipes above (red marks), spits fans from its
## eye, calls wasps and sweeps a green beam (high: lie down; low: jump).
## Break the LEFT and RIGHT TUBES; then the HEART's glass gives way.
extends GenelPatron


func _kur() -> void:
	boss_adi = "BİYO-ÇEKİRDEK"
	son = true
	score = 20000
	serit = Serit.new("res://assets/v2/patron/biyo_cekirdek", 176, 1.0, Vector2(88, 175))
	add_child(serit)
	govde = Rect2(-88, -20, 176, 20)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 100.0
	var sol := parca("SOL TÜP", 46, Rect2(6, 60, 34, 58), Vector2(23, 80))
	var sag := parca("SAĞ TÜP", 46, Rect2(136, 60, 34, 58), Vector2(153, 80))
	var kalp := parca("KALP", 64, Rect2(64, 58, 48, 50), Vector2(88, 82))
	kilit = {kalp: [sol, sag]}
	gerek = {"yelpaze": kalp}
	ayar = {"yelpaze": {"adet": 6, "aci": 0.22, "v": 1.5, "tekrar": 3}, "lazer": {"alcak": false}}
	yagmur_attrs = 3
	yardimci = "drone"
	saldiri_1 = ["yagmur", "yelpaze", "lazer", "cagir", "yagmur"]
	saldiri_2 = ["yagmur", "yelpaze", "lazer", "lazer", "cagir"]
