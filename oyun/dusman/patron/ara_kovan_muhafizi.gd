## Mid-boss of level 20, "KOVAN MUHAFIZI" ("Sideview Sci-Fi" mech by ansimuz,
## CC0, black and magenta): one of Demir Zihin's last machines, now the hive's
## door-keeper. EYE, then CORE.
## 12.26: IŞINLAN (vanishes and strikes beside you: leave the mark) and DİREKLER
## (two pylons land around you, the arc between them fires low, then high).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "KOVAN MUHAFIZI"
	puan = 12000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/kovan_muhafizi", 146, 1.0, Vector2(73, 145))
	add_child(serit)
	govde = Rect2(-40, -128, 80, 128)
	hiz = 1.5
	var goz: PatronParcasi = parca("GÖZ", 46, Rect2(61, 29, 20, 18), Vector2(71, 38))
	var cek: PatronParcasi = parca("ÇEKİRDEK", 58, Rect2(61, 57, 20, 18), Vector2(71, 66))
	gerek = {"ates": cek, "lazer": goz, "yelpaze": cek}
	ayar = {"ates": {"sayi": 6, "ara": 8, "hiz": 2}, "lazer": {"alcak": false},
		"yelpaze": {"adet": 6, "aci": 0.22, "v": 1.5, "tekrar": 2}}
	sesi = "robot_kukre"
	gezinti = 0.7
	saldiri_1 = ["isinlan", "ates", "direkler", "hucum"]
	saldiri_2 = ["direkler", "isinlan", "yelpaze", "lazer", "isinlan"]
	temas = {"hucum": [2], "sicra": [2]}


const MACENTA := Color(1.0, 0.35, 0.85)


func _isinlan() -> void:
	match adim:
		0:
			_hazirlan(26, sesi)
			_kalan = 3 if phase2() else 2
		1:
			t -= 1
			alpha = clampf(t / 10.0, 0.0, 1.0)
			if t > 0:
				return
			dunya.ses("dogus")
			Parcacik.kivilcim(pos + Vector2(0, -60), Vector2.UP, 14, MACENTA)
			target_x = clampf(oyuncu_x() + (26.0 if _kalan % 2 == 0 else -26.0), x_min, x_max)
			izle(target_x, 40, 76.0, MACENTA)
			adim = 2
			t = 40
		2:
			t -= 1
			alpha = 0.0
			if t <= 0:
				pos.x = target_x
				alpha = 1.0
				face_player()
				_vurus()
				dunya.ses("slam")
				dunya.salla(12 / 60.0)
				HDIsik.parla(pos + Vector2(0, -40), MACENTA, 3.0, 18, 1.6)
				hamle(Vector2(pos.x, floor_y), {"gecer": true, "omur": 12, "kutu": Rect2(-42, -54, 84, 54), "ciz": _halka_ciz})
				adim = 3
				t = 44
		3:
			t -= 1
			if t <= 0:
				_kalan -= 1
				if _kalan > 0:
					_hazirlan(16)
					return
				_end_act()


func _halka_ciz(h: Hamle) -> void:
	var k := minf(1.0, h.yas / 8.0)
	h.draw_set_transform(Vector2(0, -26), 0.0, Vector2(1.0, 0.72))
	h.draw_arc(Vector2.ZERO, 46.0 * k, 0, TAU, 40, Color(MACENTA, 0.9 * (1.0 - h._son / 9.0)), 5.0, true)
	h.draw_arc(Vector2.ZERO, 46.0 * k, 0, TAU, 40, Color(1, 0.9, 1, 1.0 - h._son / 9.0), 1.6, true)
	h.draw_set_transform(Vector2.ZERO)


func _start_death() -> void:
	alpha = 1.0
	super._start_death()


var _direk := [null, null]


func _direkler() -> void:
	match adim:
		0:
			_hazirlan(36, "turret")
			_kalan = 2
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("cannon")
			var bas := nokta(Vector2(71, 60))
			var x := ekranda_x(clampf(oyuncu_x(), dunya.cam.x + 84.0, dunya.cam.x + Dunya.VIEW.x - 84.0) + (-68.0 if _kalan == 2 else 68.0))
			_direk[2 - _kalan] = hamle(bas, {"resim": Hamle.DIREK, "boy": 38.0, "ofset": Vector2(0, -8), "r": 9.0, "g": 0.14, "sek": 0.0, "uyari": 9999,
				"omur": 250, "is_adi": "direkler", "dayanik": 7, "v": Vector2((x - bas.x) / 40.0, (floor_y - 9.0 - bas.y) / 40.0 - 0.07 * 40.0), "adim": _direk_adim})
			_kalan -= 1
			t = 8
			if _kalan <= 0:
				adim = 2
				t = 44
		2:
			t -= 1
			if t <= 0:
				hamle(pos, {"gecer": true, "uyari": 9999, "omur": 9999, "is_adi": "direkler", "adim": _ark_adim, "ciz": _ark_ciz})
				adim = 3
				t = 3 * 58
		3:
			t -= 1
			if t <= 0 or not _direk_var():
				_end_act()


func _direk_adim(h: Hamle) -> void:
	if h.dokunus == 1:
		h.dokunus = 2
		h.v = Vector2.ZERO
		dunya.yonlu_ses("punch", h.global_position.x)


func _direk_var() -> bool:
	return _direk.all(func(q): return is_instance_valid(q) and q._son == 0)


## Ark sırayla alçak (zıpla) ve yüksek (yat) çakar: 40 kare haber, 18 kare akım.
func _ark_y() -> float:
	return floor_y - (9.0 if (int(t / 58.0) + act_no) % 2 == 0 else 29.0)


func _ark_adim(h: Hamle) -> void:
	if not _direk_var():
		h.bit()
		return
	var akim := t % 58 < 18
	h.global_position = Vector2(_direk[0].global_position.x, _ark_y())
	h.kutu_ver(Rect2(0, -4, _direk[1].global_position.x - _direk[0].global_position.x, 8))
	if t % 58 == 17:
		dunya.ses("fire_7")
	h.acik(akim)


func _ark_ciz(h: Hamle) -> void:
	if not _direk_var() or h._son > 0:
		return
	var uz := h.kutu.size.x
	var akim := t % 58 < 18
	if not akim:
		h.draw_line(Vector2.ZERO, Vector2(uz, 0), Color(MACENTA, 0.25 + 0.5 * float(Erisim.bit(t, 2))), 1.0, true)
		return
	for kat in [[7.0, Color(MACENTA, 0.3)], [2.6, MACENTA], [1.1, Color(1, 0.92, 1)]]:
		var hat := PackedVector2Array()
		for i in 15:
			hat.append(Vector2(uz * i / 14.0, 0.0 if i in [0, 14] else ((i * 37 + int(h.yas / 2.0) * 13) % 11 - 5) * 1.1))
		h.draw_polyline(hat, kat[1], kat[0], true)
