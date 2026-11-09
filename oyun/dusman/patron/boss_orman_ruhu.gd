## Boss of level 16, "ORMAN RUHU" (Andromalius by Balmer, CC-BY): what the hive
## has grown out of the jungle itself; it floats over the clearing, swoops,
## calls wasps and makes spores rain. LEFT and RIGHT TENTACLES, then the FACE.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "ARÇURA"            # v4.0: the master of the forest
	son = true
	puan = 22000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	var yeni := ResourceLoader.exists("res://assets/v57/patron/arcura/Idle.png")
	if yeni:
		serit = Serit.new("res://assets/v57/patron/arcura", 176, 1.0, Vector2(88, 70))
	else:
		serit = Serit.new("res://assets/v40/patron/arcura", 88, 2.0, Vector2(44, 60))
	add_child(serit)
	govde = Rect2(-50, -50, 100, 140) if yeni else Rect2(-50, -110, 100, 170)
	ucan = true
	ucus_y = -100.0
	hiz = 1.4
	var sol: PatronParcasi
	var sag: PatronParcasi
	var yuz: PatronParcasi
	if yeni:
		sol = parca("SOL DAL", 34, Rect2(20, 82, 46, 26), Vector2(26, 92))
		sag = parca("SAĞ DAL", 34, Rect2(112, 82, 46, 26), Vector2(150, 92))
		yuz = parca("YÜZ", 54, Rect2(70, 52, 36, 44), Vector2(87, 70))
	else:
		sol = parca("SOL DAL", 34, Rect2(22, 50, 16, 30), Vector2(30, 70))
		sag = parca("SAĞ DAL", 34, Rect2(52, 50, 16, 30), Vector2(60, 70))
		yuz = parca("YÜZ", 54, Rect2(30, 14, 28, 26), Vector2(44, 28))
	kilit = {yuz: [sol, sag]}
	gerek = {"yelpaze": yuz, "ates": sol, "bomba": sag}
	ayar = {"yelpaze": {"adet": 6, "aci": 0.22, "v": 1.4, "tekrar": 2}, "ates": {"sayi": 3, "ara": 10, "hiz": 1},
		"bomba": {"sayi": 2}, "dalis": {"yukseklik": 60}}
	yagmur_attrs = 3
	saldiri_1 = ["ates", "dalis", "yagmur", "bomba", "cagir"]
	saldiri_2 = ["yelpaze", "dalis", "yagmur", "ates", "cagir", "dalis"]
