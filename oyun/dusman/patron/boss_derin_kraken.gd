## Boss of level 14, "DERİN KRAKEN" (drawn in patronlar_v35.py): it nests in the
## flooded dock of the sea base. Its arms slam and spray, its eye fires fans
## and a beam, water rains from above. LEFT ARM, RIGHT ARM, then the EYE.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "SU ANASI"          # v4.0: the water mother of the old tales
	son = true
	puan = 22000
	# v5.9: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/derin_kraken",
		208, 1.0, Vector2(104, 207))
	add_child(serit)
	govde = Rect2(-90, -24, 180, 24)
	gorunur_kutu = Rect2(-86, -166, 173, 161)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 110.0
	var sol: PatronParcasi
	var sag: PatronParcasi
	var goz: PatronParcasi
	sol = parca("SOL KOL", 38, Rect2(17, 59, 39, 63), Vector2(36, 72))
	sag = parca("SAĞ KOL", 38, Rect2(152, 59, 39, 63), Vector2(172, 72))
	goz = parca("GÖZ", 56, Rect2(85, 41, 39, 31), Vector2(105, 57))
	kopuk = {sol: Vector2(19, 90), sag: Vector2(188, 90)}
	kilit = {goz: [sol, sag]}
	gerek = {"bomba": sol, "ates": sag, "yelpaze": goz, "lazer": goz}
	ayar = {"bomba": {"sayi": 3}, "ates": {"sayi": 4, "ara": 10, "hiz": 1},
		"yelpaze": {"adet": 7, "aci": 0.2, "v": 1.4, "tekrar": 2}, "lazer": {"alcak": false}}
	yagmur_attrs = 3
	saldiri_1 = ["bomba", "ates", "yagmur", "yelpaze", "cagir"]
	saldiri_2 = ["yelpaze", "lazer", "yagmur", "bomba", "ates", "cagir"]
	if Ayar.zorluk == Ayar.ZOR:
		ayar.lazer.merge({"uyari": 74, "sure": 19}, true)
		saldiri_2 = ["yelpaze", "lazer", "bomba", "ates", "yagmur"]
	else:
		ayar.lazer.merge({"uyari": 64, "sure": 21}, true)
		ayar.bomba.sayi = 2
		saldiri_2 = ["yelpaze", "lazer", "yagmur", "bomba", "ates"]
