## Boss of level 12, "YÜRÜYEN KOVAN" ("Sideview Sci-Fi" bipedal unit by ansimuz,
## CC0, overgrown): an army walker the hive took over; the sacs on its back
## breed eye-wasps. Its GUN, the COCKPIT and the SACS.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "YÜRÜYEN KOVAN"
	son = true
	puan = 20000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/yuruyen_kovan", 154, 1.0, Vector2(77, 153))
	add_child(serit)
	govde = Rect2(-50, -124, 100, 124)
	gorunur_kutu = Rect2(-64, -122, 130, 118)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "sur"
	hiz = 1.1
	var top: PatronParcasi = parca("TOP", 34, Rect2(113, 90, 26, 30), Vector2(129, 108))
	var kese: PatronParcasi = parca("KESELER", 36, Rect2(57, 30, 42, 28), Vector2(77, 38))
	var kok: PatronParcasi = parca("KOKPİT", 46, Rect2(63, 66, 28, 24), Vector2(77, 77))
	kilit = {kok: [top]}
	gerek = {"ates": top, "cagir": kese, "yelpaze": kok, "bomba": kese}
	ayar = {"ates": {"sayi": 5, "ara": 9, "hiz": 1}, "yelpaze": {"adet": 6, "aci": 0.2, "v": 1.5, "tekrar": 2},
		"bomba": {"sayi": 3}}
	saldiri_1 = ["ates", "cagir", "hucum", "bomba", "yelpaze"]
	saldiri_2 = ["ates", "sicra", "bomba", "cagir", "yelpaze", "hucum"]
	temas = {"hucum": [2], "sicra": [2]}
