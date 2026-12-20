## Boss of level 16, "ORMAN RUHU" (Andromalius by Balmer, CC-BY): what the hive
## has grown out of the jungle itself; it floats over the clearing, swoops,
## calls wasps and makes spores rain. LEFT and RIGHT TENTACLES, then the FACE.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "ARÇURA"            # v4.0: the master of the forest
	son = true
	puan = 22000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/arcura", 176, 1.0, Vector2(88, 70))
	add_child(serit)
	govde = Rect2(-50, -50, 100, 140)
	gorunur_kutu = Rect2(-74, -56, 146, 146)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	ucan = true
	ucus_y = -100.0
	hiz = 1.4
	var sol: PatronParcasi
	var sag: PatronParcasi
	var yuz: PatronParcasi
	sol = parca("SOL DAL", 34, Rect2(20, 82, 46, 26), Vector2(26, 92))
	sag = parca("SAĞ DAL", 34, Rect2(112, 82, 46, 26), Vector2(150, 92))
	yuz = parca("YÜZ", 54, Rect2(70, 52, 36, 44), Vector2(87, 70))
	kilit = {yuz: [sol, sag]}
	gerek = {"yelpaze": yuz, "ates": sol, "bomba": sag}
	ayar = {"yelpaze": {"adet": 6, "aci": 0.22, "v": 1.4, "tekrar": 2}, "ates": {"sayi": 3, "ara": 10, "hiz": 1},
		"bomba": {"sayi": 2}, "dalis": {"yukseklik": 60}}
	yagmur_attrs = 3
	zincir = {"ates": "dalis"}
	saldiri_1 = ["ates", "dalis", "yagmur", "bomba", "cagir"]
	saldiri_2 = ["yelpaze", "dalis", "yagmur", "ates", "cagir", "dalis"]
