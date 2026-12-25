## Mid-boss of level 9, "SAVAŞ GEMİSİ" (art: "Sideview Sci-Fi" spaceship by
## ansimuz, CC0, 2x): guards the station's hull. Rockets from its COCKPIT
## pods, fans from its nose GUN, shells from its ENGINES, swoops low over the
## hull (lie down) and calls fighters. 12.25: BORDA (five hull guns fire
## parallel slanted salvos: stand between the lines) and HALI (roars across the
## whole screen dropping a carpet of bombs with one gap).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "SAVAŞ GEMİSİ"
	puan = 11000
	# v5.7: Stable Diffusion ile çizildi (araclar/grafik/sd); yoksa eski resim
	serit = IskeletSerit.olustur("res://assets/v57/patron/savas_gemisi", 200, 1.0, Vector2(100, 100))
	add_child(serit)
	govde = Rect2(-92, -26, 184, 52)
	ucan = true
	ucus_y = -112.0
	hiz = 1.5
	var kok:= parca("KOKPİT", 42, Rect2(120, 79, 26, 20), Vector2(132, 81))
	var top:= parca("TOP", 40, Rect2(180, 93, 16, 16), Vector2(195, 101))
	var motor:= parca("MOTOR", 44, Rect2(4, 81, 26, 22), Vector2(8, 93))
	gerek = {"fuze": kok, "yelpaze": top, "bomba": motor}
	ayar = {"fuze": {"sayi": 3}, "yelpaze": {"adet": 5, "aci": 0.22, "tekrar": 3}, "bomba": {"sayi": 3},
		"dalis": {"yukseklik": 68}}
	yardimci = "drone"
	gerek["hali"] = motor
	sesi = "warning"
	suzul = Vector2(18, 4)
	saldiri_1 = ["borda", "fuze", "hali", "dalis"]
	saldiri_2 = ["hali", "borda", "fuze", "borda", "cagir"]
	if Ayar.zorluk == Ayar.ZOR:
		ayar.dalis.merge({"alt_sinir": 66.0, "uyari": 44}, true)
		ayar.yelpaze.tekrar = 2
	else:
		ayar.dalis.merge({"uyari": 48, "alt_sinir": 70.0}, true)
		ayar.fuze.sayi = 2
		ayar.yelpaze.tekrar = 2


func _borda() -> void:
	match adim:
		0:
			_hazirlan(42, "turret")
			_kalan = 3
		1:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				_end_act()
				return
			_vurus()
			# Paralel çizgiler: orta namlu oyuncuya bakar, salvolar yarım aralık kayar; biçim 1'de açı da değişir.
			face_player()
			var yon := (op(en_yakin_oyuncu()) - nokta(Vector2(98, 112))).normalized()
			yon = Vector2(yon.x, maxf(yon.y, 0.45)).normalized().rotated(0.0 if varyant != 1 else (0.16 if _kalan % 2 == 0 else -0.16))
			for i in 5:
				var p := nokta(Vector2(18 + i * 40, 112)) + Vector2(20.0 * (_kalan % 2), 0)
				dunya.dusman_mermisi(p, yon * 1.75 * Ayar.mermi_ayari() * 60.0, tur)
				NamluAlevi.dusman(dunya, p, yon.angle(), Color(0.6, 0.75, 1.0))
			dunya.ses("cannon")
			_kalan -= 1
			t = 44


func _hali() -> void:
	match adim:
		0:
			_hazirlan(46, sesi)
			target_x = pos.x
			_giris_x = dunya.cam.x + Dunya.VIEW.x + 130.0
		1:
			# Sağdan ekran dışına çıkar, zemindeki izler düşecek yerleri gösterir.
			t -= 1
			facing_left = false
			pos.x = move_toward(pos.x, _giris_x, 7.0)
			if t <= 0 and absf(pos.x - _giris_x) < 1.0:
				facing_left = true
				_vurus()
				dunya.ses("jet_gecis")
				var ara := 34.0
				var n := int(Dunya.VIEW.x / ara)
				var bos := clampi(int((oyuncu_x() - dunya.cam.x) / ara) + (randi_range(1, 2) * (1 if randf() < 0.5 else -1)), 1, n - 2)
				for i in n:
					if i != bos and i != bos + 1:
						var x: float = dunya.cam.x + 20.0 + i * ara
						hamle(Vector2(x, floor_y + ucus_y + 14.0), {"resim": Hamle.BOMBA, "boy": 21.0, "r": 6.0, "yonlu": true, "omur": 600,
							"uyari": 9999, "adim": _hali_adim, "ciz": _hali_ciz, "bitis": _hali_patla})
				adim = 2
				t = 40
		2:
			t -= 1
			if t > 0:
				return
			pos.x -= 4.0
			if pos.x < dunya.cam.x - 130.0:
				adim = 3
				pos.x = _giris_x
		3:
			pos.x = move_toward(pos.x, clampf(target_x, x_min, x_max), 5.0)
			if absf(pos.x - clampf(target_x, x_min, x_max)) < 1.0:
				_end_act()


## Gemi üstünden geçene kadar yalnız iz görünür, sonra bomba düşer.
func _hali_adim(h: Hamle) -> void:
	if h.g > 0.0:
		return
	if evre != 1:
		h.queue_free()
	elif act != "hali" or adim == 3 or (adim == 2 and pos.x <= h.global_position.x):
		h.g = 0.075
		h.v = Vector2(-0.35, 0.4)
		h.global_position.x += 16.0
		h.acik(true)


func _hali_ciz(h: Hamle) -> void:
	var yer := floor_y - h.global_position.y
	if h._son == 0 and yer > 4.0:
		Hamle.iz(h, Vector2(0, yer), 24.0, clampf(h.yas / 90.0, 0.0, 1.0), Color(1.0, 0.45, 0.25))
	if h.g > 0.0 and h._son == 0:
		Hamle.goster(h, h.resim, Vector2.ZERO, h.boy, h.aci)


func _hali_patla(h: Hamle) -> void:
	dunya.patlama(h.global_position + Vector2(0, -6), false)
	dunya.ses("explosion")
	dunya.salla(5 / 60.0)
	hamle(h.global_position, {"gecer": true, "omur": 8, "kutu": Rect2(-12, -18, 24, 22)})
