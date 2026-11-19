## Mid-boss of level 12, "KRİSTAL DEV" (golem by Redshrike and William.Thompsonj,
## CC-BY, recoloured violet): a soldier the hive has grown into crystal. Charges,
## leaps (shockwaves) and sheds crystal shards. HEAD CRYSTAL and CHEST.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "KARAKONCOLOS"      # v4.0: the shaggy winter night-walker
	puan = 9000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/karakoncolos", 134, 1.0, Vector2(67, 133))
	add_child(serit)
	govde = Rect2(-30, -116, 60, 116)
	gorunur_kutu = Rect2(-52, -115, 104, 112)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	hiz = 1.2
	# v5.37: denge ölçümü: NORMAL 5-6 sn (KOLAY 2 sn) ile en kısa ara patrondu; can ~1,6 kat (BAŞ 26 -> 42, GÖĞÜS 34 -> 54)
	var bas: PatronParcasi = parca("BAŞ", 42, Rect2(52, 20, 28, 26), Vector2(65, 32))
	var gogus: PatronParcasi = parca("GÖĞÜS", 54, Rect2(50, 56, 30, 28), Vector2(65, 69))
	gerek = {"yelpaze": bas, "ates": gogus}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.26, "v": 1.4, "tekrar": 2}, "ates": {"sayi": 4, "ara": 10, "hiz": 1}}
	saldiri_1 = ["hucum", "yelpaze", "sicra", "ates"]
	saldiri_2 = ["sicra", "yelpaze", "hucum", "ates", "sicra"]
	temas = {"hucum": [2], "sicra": [2]}
