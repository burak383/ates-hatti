## Boss of level 17, "KADİM BEKÇİ" (golem by Redshrike and William.Thompsonj,
## CC-BY, gold and turquoise, at 3x): the guardian the hive left in the desert
## thousands of years ago. Its eyes fire a beam, it leaps and charges. HEAD
## CRYSTAL, CHEST, then the... it has only two weak points, but they are hard.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "TEPEGÖZ"           # v4.0: the one-eyed giant of Dede Korkut
	son = true
	puan = 22000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/tepegoz", 188, 1.0, Vector2(94, 187))
	add_child(serit)
	govde = Rect2(-46, -174, 92, 174)
	gorunur_kutu = Rect2(-70, -169, 140, 166)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	hiz = 1.1
	var bas: PatronParcasi = parca("GÖZ", 46, Rect2(79, 38, 28, 26), Vector2(93, 51))
	var gogus: PatronParcasi = parca("GÖĞÜS", 64, Rect2(81, 124, 26, 26), Vector2(93, 136))
	kilit = {gogus: [bas]}
	gerek = {"lazer": bas, "yelpaze": gogus, "ates": bas}
	ayar = {"lazer": {"alcak": false}, "yelpaze": {"adet": 7, "aci": 0.2, "v": 1.4, "tekrar": 2},
		"ates": {"sayi": 4, "ara": 9, "hiz": 2}}
	yagmur_attrs = 2
	saldiri_1 = ["lazer", "hucum", "ates", "sicra", "yagmur"]
	saldiri_2 = ["sicra", "yelpaze", "hucum", "lazer", "yagmur", "yelpaze"]
	temas = {"hucum": [2], "sicra": [2]}
