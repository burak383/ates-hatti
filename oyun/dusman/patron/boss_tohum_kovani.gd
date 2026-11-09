## Boss of level 11, "TOHUM KOVANI" (drawn in araclar/grafik/patronlar_v35.py):
## the first seed pod of the hive, crashed in the forest. Its shell has cracked
## open; the core grows wasps and pours spore rain. Break the LEFT and RIGHT
## SHELL; then the CORE lies bare.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "TOHUM KOVANI"
	son = true
	puan = 20000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	var yeni := ResourceLoader.exists("res://assets/v57/patron/tohum_kovani/Idle.png")
	serit = Serit.new("res://assets/v57/patron/tohum_kovani" if yeni else "res://assets/v35/patron/tohum_kovani",
		176, 1.0, Vector2(88, 175))
	add_child(serit)
	govde = Rect2(-80, -20, 160, 20)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 100.0
	var sol: PatronParcasi
	var sag: PatronParcasi
	var cek: PatronParcasi
	if yeni:
		sol = parca("SOL KABUK", 44, Rect2(14, 23, 58, 60), Vector2(42, 43))
		sag = parca("SAĞ KABUK", 44, Rect2(108, 23, 58, 60), Vector2(138, 43))
		cek = parca("ÇEKİRDEK", 66, Rect2(70, 59, 38, 32), Vector2(89, 75))
	else:
		sol = parca("SOL KABUK", 44, Rect2(22, 70, 50, 86), Vector2(46, 90))
		sag = parca("SAĞ KABUK", 44, Rect2(104, 70, 50, 86), Vector2(130, 90))
		cek = parca("ÇEKİRDEK", 66, Rect2(64, 64, 48, 60), Vector2(88, 96))
	kilit = {cek: [sol, sag]}
	gerek = {"yelpaze": cek, "ates": sol, "bomba": sag}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.24, "v": 1.4, "tekrar": 2}, "ates": {"sayi": 3, "ara": 12, "hiz": 1},
		"bomba": {"sayi": 2}}
	yagmur_attrs = 3
	saldiri_1 = ["ates", "yagmur", "bomba", "cagir", "yelpaze"]
	saldiri_2 = ["yelpaze", "yagmur", "ates", "cagir", "bomba"]
