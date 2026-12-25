## The last boss, "DEMİR ZİHİN" (art: araclar/grafik/patronlar_v2.py): the
## machine mind itself, a steel mask in the heart of the core. Its LEFT EYE
## sweeps beams across the floor (high: lie down; low: jump), its RIGHT EYE
## fires fans; it calls red drones and drops the ceiling on you. Put out both
## eyes and the mask cracks open on the white-hot CORE - which fights back
## with rockets and shells as well. Destroying the core ends the game.
## 12.26: YUMRUK (rocket fist: jump it going out, lie under it coming back) and
## IZGARA (a laser grid: thin lines first; stand in an open cell).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "DEMİR ZİHİN"
	son = true
	puan = 50000
	# v5.9: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/demir_zihin",
		208, 1.0, Vector2(104, 207))
	add_child(serit)
	govde = Rect2(-50, -26, 100, 26)
	gorunur_kutu = Rect2(-81, -160, 161, 155)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 110.0
	hasar_klasor = "res://assets/v57/patron/demir_zihin_hasar"
	hasar_esik = 2
	var sol: PatronParcasi
	var sag: PatronParcasi
	var cek: PatronParcasi
	sol = parca("SOL GÖZ", 54, Rect2(82, 77, 21, 18), Vector2(91, 91))
	sag = parca("SAĞ GÖZ", 54, Rect2(105, 77, 21, 18), Vector2(118, 91))
	cek = parca("ÇEKİRDEK", 92 if Ayar.zorluk == Ayar.ZOR else 78, Rect2(85, 118, 38, 20), Vector2(104, 129))
	kilit = {cek: [sol, sag]}
	gerek = {"lazer": sol, "yelpaze": sag, "fuze": cek, "bomba": cek}
	ayar = {"yelpaze": {"adet": 7, "aci": 0.2, "v": 1.6, "tekrar": 3}, "fuze": {"sayi": 4},
		"bomba": {"sayi": 4}, "lazer": {"alcak": false}}
	yagmur_attrs = 2
	yardimci = "drone"
	sesi = "robot_kukre"
	saldiri_1 = ["yumruk", "izgara", "yelpaze", "lazer"]
	saldiri_2 = ["fuze", "bomba", "yagmur", "cagir", "fuze", "bomba"]
	if Ayar.zorluk == Ayar.ZOR:
		# Gözlerden çekirdeğe geçerken dronlarla füzeler üst üste binmesin.
		saldiri_1 = ["yumruk", "yelpaze", "izgara", "lazer"]
		ayar.fuze.merge({"sayi": 2, "bosluk": 88.0, "uyari": 52}, true)
		saldiri_2 = ["izgara", "fuze", "yumruk", "bomba"]
		ayar.bomba.sayi = 2
	else:
		# Çekirdek açıldığında göz evresinden kalan dronlara yenisini ekleme.
		saldiri_2 = ["izgara", "fuze", "yumruk", "bomba"]
		ayar.fuze.merge({"sayi": 2, "bosluk": 88.0, "uyari": 52}, true)
		ayar.bomba.sayi = 2


func _yumruk() -> void:
	match adim:
		0:
			_hazirlan(42, sesi)
			_kalan = 2 if phase2() else 1
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("fire_6")
			hamle(_el(), {"resim": Hamle.YUMRUK, "ton": Color(0.92, 0.66, 0.7), "boy": 38.0, "r": 10.0, "ters": true, "gecer": true, "omur": 400, "adim": _yumruk_adim})
			adim = 2
			t = 250
		2:
			t -= 1
			if t <= 0:
				_kalan -= 1
				if _kalan > 0:
					_hazirlan(24)
					return
				_end_act()


func _el() -> Vector2:
	return _atis(Vector2(172, 165))


## Gidiş diz hizasında (zıpla), duvarda bekler, dönüş baş hizasında (yat).
func _yumruk_adim(h: Hamle) -> void:
	var sol_: float = dunya.cam.x + 16.0
	if h.dokunus == 0:
		h.v.x = maxf(h.v.x - 0.09, -3.2 * Ayar.mermi_ayari())
		h.global_position.y = move_toward(h.global_position.y, floor_y - 13.0, 1.2)
		if h.global_position.x <= sol_:
			h.v = Vector2.ZERO
			h.dokunus = 1
			h.set_meta("kare", h.yas)
			dunya.salla(14 / 60.0)
			dunya.ses("slam")
			Parcacik.kivilcim(h.global_position, Vector2.RIGHT, 12, Color(1.0, 0.7, 0.4))
	elif h.dokunus == 1:
		h.global_position.y = move_toward(h.global_position.y, floor_y - 33.0, 0.7)
		if h.yas > int(h.get_meta("kare")) + 36:
			h.dokunus = 2
			dunya.ses("fire_6")
	else:
		var d := _el() - h.global_position
		h.v.x = minf(h.v.x + 0.07, 2.7 * Ayar.mermi_ayari())
		h.global_position.y = move_toward(h.global_position.y, floor_y - 34.0 if d.x > 40.0 else _el().y, 0.8)
		if d.x < 6.0:
			t = mini(t, 14)
			h.bit()
	if h.yas % 3 == 0 and h.v.x != 0.0:
		Parcacik.kor(h.global_position + Vector2(18.0, 0), 1)


func _izgara() -> void:
	match adim:
		0:
			_hazirlan(40, "lazer_dolum")
			_kalan = 4 if phase2() else 3
		1:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				_end_act()
				return
			_vurus()
			var kay := 23.0 * float((_kalan + varyant) % 2)
			for i in 6:
				var x: float = dunya.cam.x + 14.0 + kay + i * 46.0
				if x < pos.x - 74.0:
					_izgara_cizgi(Vector2(x, dunya.cam.y - 8.0), Vector2(x, floor_y))
			if _kalan % 2 == 0:       # her ikinci örüntüde bir de yatay: yat ya da zıpla
				var y := floor_y - (28.0 if act_no % 2 == 0 else 7.0)
				_izgara_cizgi(Vector2(pos.x - 60.0, y), Vector2(dunya.cam.x - 4.0, y))
			_kalan -= 1
			t = 74


func _izgara_cizgi(a: Vector2, b: Vector2) -> void:
	hamle(a, {"gecer": true, "uyari": 48, "omur": 62, "adim": _izgara_adim.bind(a, b)})


func _izgara_adim(h: Hamle, a: Vector2, b: Vector2) -> void:
	h.isin(a, b, 1.0 if h.yas < h.uyari else 6.0, Color(1.0, 0.28, 0.22))
	h._isin.visible = h.yas >= h.uyari or h.yas < 34 or Erisim.bit(h.yas, 2) == 0
	if h.yas == h.uyari:
		dunya.ses("fire_3")
		HDIsik.parla(b, Color(1.0, 0.35, 0.25), 1.5, 12, 1.0)
