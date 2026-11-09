## Boss of level 8, "LOKOMOTİF" (art: araclar/grafik/patronlar_v2.py): the
## armoured engine hauling the rocket to the launch base, fought from the
## flatcar behind it. Its roof TURRET fires bursts and fans, the SMOKESTACK
## lobs burning shells, the SEARCHLIGHT sweeps a beam (jump it) and hot coal
## rains from the tender. With the turret and the light gone, the EYE on its
## boiler is open to fire.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "LOKOMOTİF"
	son = true
	puan = 22000
	var yeni := ResourceLoader.exists("res://assets/v57/patron/lokomotif/Idle.png")
	# v5.7: Stable Diffusion ile çizildi (araclar/grafik/sd); yoksa eski resim
	serit = Serit.new("res://assets/v57/patron/lokomotif", 220, 1.0, Vector2(110, 210)) if yeni else Serit.new("res://assets/v2/patron/lokomotif", 208, 1.0, Vector2(104, 207))
	add_child(serit)
	govde = Rect2(-100, -48, 200, 48) if yeni else Rect2(-98, -40, 196, 40)
	giris_tur = "sur"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 110.0
	var taret := parca("TARET", 34, Rect2(138, 154, 32, 34) if yeni else Rect2(150, 60, 57, 22), Vector2(170, 169) if yeni else Vector2(205, 70))
	var baca := parca("BACA", 28, Rect2(72, 89, 28, 40) if yeni else Rect2(96, 56, 28, 50), Vector2(86, 91) if yeni else Vector2(110, 56))
	var far := parca("FAR", 26, Rect2(178, 161, 20, 18) if yeni else Rect2(190, 118, 17, 20), Vector2(198, 170) if yeni else Vector2(204, 128))
	var goz := parca("GÖZ", 44, Rect2(34, 129, 30, 20) if yeni else Rect2(72, 120, 32, 30), Vector2(48, 139) if yeni else Vector2(88, 135))
	kilit = {goz: [taret, far]}
	gerek = {"ates": taret, "yelpaze": taret, "bomba": baca, "lazer": far}
	ayar = {"ates": {"sayi": 6, "ara": 8, "hiz": 2}, "yelpaze": {"adet": 5, "aci": 0.2, "tekrar": 2},
		"bomba": {"sayi": 3}, "lazer": {"alcak": true}}
	yagmur_attrs = 2
	saldiri_1 = ["ates", "bomba", "lazer", "yagmur", "yelpaze"]
	saldiri_2 = ["ates", "bomba", "lazer", "yelpaze", "yagmur", "lazer"]
