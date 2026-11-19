## Boss of level 19, "KOVAN ÇEKİRDEĞİ" (drawn in patronlar_v35.py): the beating
## heart of the mothership, fed by two nodes. LEFT NODE, RIGHT NODE, then HEART.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "KOVAN ÇEKİRDEĞİ"
	son = true
	puan = 24000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/kovan_cekirdegi",
		208, 1.0, Vector2(104, 207))
	add_child(serit)
	govde = Rect2(-60, -16, 120, 16)
	gorunur_kutu = Rect2(-87, -169, 173, 164)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 110.0
	var sol: PatronParcasi
	var sag: PatronParcasi
	var kalp: PatronParcasi
	sol = parca("SOL DÜĞÜM", 44, Rect2(72, 99, 21, 19), Vector2(82, 108))
	sag = parca("SAĞ DÜĞÜM", 44, Rect2(111, 99, 21, 19), Vector2(121, 108))
	kalp = parca("KALP", 70, Rect2(72, 42, 63, 47), Vector2(103, 66))
	kilit = {kalp: [sol, sag]}
	gerek = {"ates": sol, "fuze": sag, "yelpaze": kalp, "lazer": kalp}
	ayar = {"ates": {"sayi": 5, "ara": 9, "hiz": 2}, "fuze": {"sayi": 3},
		"yelpaze": {"adet": 8, "aci": 0.18, "v": 1.5, "tekrar": 3}, "lazer": {"alcak": false}}
	yagmur_attrs = 3
	saldiri_1 = ["ates", "fuze", "yagmur", "cagir", "yelpaze"]
	saldiri_2 = ["yelpaze", "lazer", "fuze", "yagmur", "ates", "lazer", "cagir"]
