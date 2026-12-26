## Mid-boss of level 16, "DEV SALYANGOZ" (spit-snail by surt and Emcee Flesher,
## at 4x): a spitter the jungle has fed for a hundred years. Spits fans of acid
## and lobs globs. Its EYES and its MOUTH (the shell is armour).
## 12.26: HORTUM (an unbroken acid jet that sweeps from its feet to the far wall
## and back: run through under the arc).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "DEV SALYANGOZ"
	puan = 9000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/dev_salyangoz", 136, 1.0, Vector2(68, 135))
	add_child(serit)
	govde = Rect2(-64, -116, 128, 116)
	hiz = 0.5
	var goz: PatronParcasi
	var agiz: PatronParcasi
	# v5.37: denge ölçümü: NORMAL 7 sn (KOLAY 2 sn); can ~1,4 kat (GÖZLER 30 -> 42, AĞIZ 36 -> 50)
	goz = parca("GÖZLER", 42, Rect2(108, 51, 24, 27), Vector2(121, 58))
	agiz = parca("AĞIZ", 50, Rect2(102, 80, 27, 24), Vector2(112, 99))
	gerek = {"yelpaze": agiz, "bomba": goz}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.22, "v": 1.4, "tekrar": 3}, "bomba": {"sayi": 3}}
	gerek["hortum"] = agiz
	sesi = "vrak"
	saldiri_1 = ["hortum", "bomba", "hucum", "yelpaze"]
	saldiri_2 = ["yelpaze", "hortum", "bomba", "hucum", "hortum"]
	temas = {"hucum": [2]}


func _hortum() -> void:
	match adim:
		0:
			_hazirlan(int(_a("hortum", "uyari", 44)), sesi)
		1:
			t -= 1
			if t <= 0:
				_vurus()
				adim = 2
				t = 0
				_tekrar = 150 if phase2() else 110
		2:
			t += 1
			var agiz: PatronParcasi = gerek["hortum"]
			if t > _tekrar or not agiz.canli():
				_end_act()
				return
			if t % 24 == 1:
				dunya.ses("gas")
			if t % int(_a("hortum", "ara", 6)) == 0:
				var k := 0.5 - 0.5 * cos(t * 0.052 + (PI if varyant == 1 else 0.0))      # yakından uzağa, sonra geri
				var yon := -1.0 if facing_left else 1.0
				hamle(_namlu(agiz), {"resim": Hamle.SALYA, "boy": 17.0, "r": 4.0, "g": 0.1, "yonlu": true, "omur": 240,
					"v": Vector2(yon * lerpf(0.7, 3.5, k), -2.5), "bitis": _damla_patla})


func _damla_patla(h: Hamle) -> void:
	Parcacik.kor(h.global_position, 3, Color(0.7, 1.0, 0.3))
