## Mid-boss of level 10, "SON MUHAFIZ" (art: "Sideview Sci-Fi" mech-unit by
## ansimuz, CC0, black armour and a red core): the core's last guard, a
## faster, angrier brother of the Kar Mekaniği. Bursts from its chest core,
## homing rockets from its eye, debris from the ceiling, leaps and charges.
## 12.26: YARMA (marks a line, then tears along it and leaves the floor burning).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "SON MUHAFIZ"
	puan = 12000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/son_muhafiz", 146, 1.0, Vector2(73, 145))
	add_child(serit)
	govde = Rect2(-40, -128, 80, 128)
	hiz = 1.7
	var zor := Ayar.zorluk == Ayar.ZOR
	var goz: PatronParcasi = parca("GÖZ", 46 if zor else 39, Rect2(61, 29, 20, 18), Vector2(71, 38))
	var cek: PatronParcasi = parca("ÇEKİRDEK", 58 if zor else 48, Rect2(61, 57, 20, 18), Vector2(71, 66))
	gerek = {"ates": cek, "fuze": goz, "yagmur": goz}
	ayar = {"ates": {"sayi": 7, "ara": 7, "hiz": 2}, "fuze": {"sayi": 3}}
	yagmur_attrs = 2
	sesi = "robot_kukre"
	gezinti = 0.9
	saldiri_1 = ["yarma", "ates", "sicra", "fuze"]
	saldiri_2 = ["yarma", "fuze", "sicra", "yagmur", "yarma"]
	temas = {"yarma": [2], "sicra": [2]}
	if not zor:
		ayar.ates.merge({"sayi": 5, "ara": 10}, true)
		ayar.fuze.merge({"sayi": 2, "bosluk": 84.0, "uyari": 56}, true)
		ayar["sicra"] = {"uyari": 46}
		saldiri_2 = ["yarma", "sicra", "fuze", "yarma", "ates"]


func _yarma() -> void:
	match adim:
		0:
			_hazirlan(46, sesi)
			_kalan = 2 if phase2() else 1
			_yarma_iz()
		1:
			t -= 1
			if t <= 0:
				_vurus()
				dunya.ses("jet_gecis")
				adim = 2
				_giris_x = pos.x
		2:
			pos.x = move_toward(pos.x, target_x, 6.4)
			if absf(pos.x - _giris_x) >= 19.0:
				_giris_x += signf(target_x - _giris_x) * 19.0
				hamle(Vector2(_giris_x, floor_y), {"gecer": true, "uyari": 10, "omur": 84, "kutu": Rect2(-7, -13, 14, 13), "ciz": _yangin_ciz})
			if pos.x == target_x:
				dunya.salla(12 / 60.0)
				dunya.ses("slam")
				adim = 3
				t = 34
		3:
			t -= 1
			if t <= 0:
				_kalan -= 1
				if _kalan > 0:
					_hazirlan(36, sesi)
					_yarma_iz()
					return
				_end_act()


func _yarma_iz() -> void:
	target_x = clampf(oyuncu_x() + (-74.0 if facing_left else 74.0), x_min, x_max)
	hamle(Vector2(pos.x, floor_y), {"gecer": true, "uyari": 9999, "omur": t, "ciz": _yarma_iz_ciz.bind(target_x - pos.x, float(t))})


func _yarma_iz_ciz(h: Hamle, uz: float, sure: float) -> void:
	var k := clampf(h.yas / sure, 0.0, 1.0)
	h.draw_line(Vector2.ZERO, Vector2(uz, 0), Color(1.0, 0.25, 0.15, 0.3), 7.0, true)
	h.draw_line(Vector2.ZERO, Vector2(uz * minf(1.0, k * 1.6), 0), Color(1.0, 0.45, 0.25, 0.95), 2.4, true)


func _yangin_ciz(h: Hamle) -> void:
	var k := minf(1.0, h.yas / 10.0) * (1.0 - h._son / 9.0) * minf(1.0, (h.omur - h.yas) / 18.0 + 0.15)
	var f := h.yas * 0.4 + h.global_position.x
	Hamle.buyuk(h, preload("res://assets/hd/saldiri/ates.png"), Vector2(0, 2), Vector2(0.5, 1.0), Vector2((0.62 + 0.05 * sin(f * 0.7)) * (1.0 if int(h.global_position.x / 19.0) % 2 == 0 else -1.0), (0.66 + 0.12 * sin(f)) * k))
