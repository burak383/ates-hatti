## Mid-boss of level 12, "KRİSTAL DEV" (golem by Redshrike and William.Thompsonj,
## CC-BY, recoloured violet): a soldier the hive has grown into crystal. Charges,
## leaps (shockwaves) and sheds crystal shards. HEAD CRYSTAL and CHEST.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "KARAKONCOLOS"      # v4.0: the shaggy winter night-walker
	puan = 9000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	var yeni := ResourceLoader.exists("res://assets/v57/patron/karakoncolos/Idle.png")
	if yeni:
		serit = Serit.new("res://assets/v57/patron/karakoncolos", 134, 1.0, Vector2(67, 133))
	else:
		serit = Serit.new("res://assets/v40/patron/karakoncolos", 72, 2.0, Vector2(35, 71))
	add_child(serit)
	govde = Rect2(-30, -116, 60, 116)
	hiz = 1.2
	var bas: PatronParcasi = parca("BAŞ", 26, Rect2(52, 20, 28, 26), Vector2(65, 32)) if yeni \
		else parca("BAŞ", 26, Rect2(30, 13, 14, 12), Vector2(37, 18))
	var gogus: PatronParcasi = parca("GÖĞÜS", 34, Rect2(50, 56, 30, 28), Vector2(65, 69)) if yeni \
		else parca("GÖĞÜS", 34, Rect2(26, 28, 20, 16), Vector2(36, 36))
	gerek = {"yelpaze": bas, "ates": gogus}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.26, "v": 1.4, "tekrar": 2}, "ates": {"sayi": 4, "ara": 10, "hiz": 1}}
	saldiri_1 = ["hucum", "yelpaze", "sicra", "ates"]
	saldiri_2 = ["sicra", "yelpaze", "hucum", "ates", "sicra"]
	temas = {"hucum": [2], "sicra": [2]}
