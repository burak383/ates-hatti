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
	serit = IskeletSerit.olustur("res://assets/v57/patron/yorunge_lazeri",
		248, 1.0, Vector2(124, 246))
	add_child(serit)
	govde = Rect2(-64, -34, 141, 34)
	gorunur_kutu = Rect2(-119, -121, 236, 116)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 126.0
	var ust: PatronParcasi
	var alt: PatronParcasi
	var odak: PatronParcasi
	ust = parca("ÜST AKÜ", 36, Rect2(69, 129, 26, 30), Vector2(82, 133))
	alt = parca("ALT AKÜ", 36, Rect2(7, 161, 44, 62), Vector2(29, 179))
	odak = parca("ODAK", 52, Rect2(113, 157, 28, 24), Vector2(239, 153))
	kilit = {odak: [ust, alt]}
	gerek = {"yelpaze": odak}
	ayar = {"yelpaze": {"adet": 7, "aci": 0.18, "v": 1.6, "tekrar": 2}, "lazer": {"alcak": false}}
	yagmur_attrs = 2
	yardimci = "drone"
	zincir = {"lazer": "yelpaze"}
	saldiri_1 = ["lazer", "yagmur", "yelpaze", "lazer", "cagir"]
	saldiri_2 = ["lazer", "yagmur", "lazer", "yelpaze", "cagir", "lazer"]
