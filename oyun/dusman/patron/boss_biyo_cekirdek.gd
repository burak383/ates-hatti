## Boss of level 7, "BİYO-ÇEKİRDEK" (art: araclar/grafik/patronlar_v2.py with
## the cloning tubes of "Warped Sci-Fi Lab" by ansimuz, CC0): the thing Demir
## Zihin grows in the lab, a heart of biomass in a vat between two cloning
## tubes. Drips acid from the pipes above (red marks), spits fans from its
## eye, calls wasps and sweeps a green beam (high: lie down; low: jump).
## Break the LEFT and RIGHT TUBES; then the HEART's glass gives way.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "BİYO-ÇEKİRDEK"
	son = true
	puan = 20000
	# v5.8: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/biyo_cekirdek",
		192, 1.0, Vector2(96, 190))
	add_child(serit)
	govde = Rect2(-88, -20, 176, 20)
	gorunur_kutu = Rect2(-85, -184, 170, 182)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 100.0
	var sol: PatronParcasi
	var sag: PatronParcasi
	var kalp: PatronParcasi
	sol = parca("SOL TÜP", 46, Rect2(33, 110, 28, 34), Vector2(47, 121))
	sag = parca("SAĞ TÜP", 46, Rect2(132, 110, 28, 34), Vector2(146, 121))
	kalp = parca("KALP", 64, Rect2(70, 66, 50, 48), Vector2(95, 91))
	kilit = {kalp: [sol, sag]}
	gerek = {"yelpaze": kalp}
	ayar = {"yelpaze": {"adet": 6, "aci": 0.22, "v": 1.5, "tekrar": 3}, "lazer": {"alcak": false}}
	yagmur_attrs = 3
	yardimci = "drone"
	saldiri_1 = ["yagmur", "yelpaze", "lazer", "cagir", "yagmur"]
	saldiri_2 = ["yagmur", "yelpaze", "lazer", "lazer", "cagir"]
