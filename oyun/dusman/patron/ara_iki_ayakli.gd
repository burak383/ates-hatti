## Mid-boss of level 6, "İKİ AYAKLI" (art: "Sideview Sci-Fi" bipedal unit by
## ansimuz, CC0, in desert camouflage): stalks the pipe yard. Fires bursts
## from its nose gun, sprays a fan from its cockpit, leaps to your side
## (shockwaves) and charges. Its GUN and COCKPIT are shot to pieces.
## 12.25: DÖŞE (lobs mines that arm and blow; shoot them) and ALEV (walks at
## you behind a flame jet: back off or dash past).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "İKİ AYAKLI"
	puan = 9000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/iki_ayakli", 96, 1.0, Vector2(48, 95))
	add_child(serit)
	# only the legs and the hull's belly stop bullets
	govde = Rect2(-34, -70, 68, 70)
	hiz = 1.5
	var top: PatronParcasi = parca("TOP", 36, Rect2(66, 47, 20, 18), Vector2(85, 55))
	kopuk[top] = Vector2(68, 56)
	var kok: PatronParcasi = parca("KOKPİT", 46, Rect2(30, 47, 24, 18), Vector2(42, 53))
	gerek = {"ates": top, "yelpaze": kok}
	ayar = {"ates": {"sayi": 4, "ara": 8, "hiz": 2}, "yelpaze": {"adet": 5, "aci": 0.24, "tekrar": 2}}
	gerek["alev"] = top
	sesi = "lift"
	gezinti = 0.7
	saldiri_1 = ["dose", "ates", "alev", "hucum"]
	saldiri_2 = ["alev", "dose", "ates", "sicra", "dose"]
	temas = {"hucum": [2], "sicra": [2]}


func _dose() -> void:
	match adim:
		0:
			_hazirlan(32, "turret")
			_kalan = 4 if phase2() else 3
			_tekrar = _kalan
		1:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				_end_act()
				return
			_vurus()
			dunya.ses("cannon")
			var bas := nokta(Vector2(42, 44))
			var hedef := clampf(oyuncu_x() + (_kalan - (_tekrar + 1) / 2.0) * (54.0 if varyant != 1 else 40.0), dunya.cam.x + 16.0, dunya.cam.x + Dunya.VIEW.x - 16.0)
			var sure := 46.0
			hamle(bas, {"resim": Hamle.MAYIN, "boy": 21.0, "r": 7.0, "g": 0.14, "sek": 0.0, "don": 0.09, "uyari": 9999, "omur": 240, "dayanik": 2,
				"v": Vector2((hedef - bas.x) / sure, (floor_y - 7.0 - bas.y) / sure - 0.07 * sure), "adim": _mayin_adim, "bitis": _mayin_patla})
			_kalan -= 1
			t = 16


## Yere oturan mayın yarım saniyede kurulur; yaklaşılınca ya da süresi dolunca patlar.
func _mayin_adim(h: Hamle) -> void:
	if h.dokunus == 0:
		return
	if h.dokunus == 1:
		h.dokunus = 2
		h.v = Vector2.ZERO
		h.don = 0.0
		h.aci = 0.0
		h.set_meta("kur", h.yas)
		dunya.yonlu_ses("bip_kur", h.global_position.x)
	var gecen: int = h.yas - int(h.get_meta("kur"))
	h.renk = Color(1.6, 0.8, 0.7) if Erisim.bit(gecen, 3 if gecen < 90 else 2) == 1 else Color.WHITE
	if h.omur < 300 and gecen > 34:
		for o in dunya.oyuncular:
			if o.canli() and absf(o.global_position.x - h.global_position.x) < 20.0 and absf(o.global_position.y - floor_y) < 30.0:
				h.omur = h.yas + 18          # tık: kaçmak için üçte bir saniye
				h.dokunus = 3
				dunya.ses("bip_kur")
				h.set_meta("kur", h.yas + 9999)
				break


func _mayin_patla(h: Hamle) -> void:
	dunya.patlama(h.global_position + Vector2(0, -4), h.dayanik > 0)
	dunya.ses("explosion")
	if h.dayanik > 0:        # vurularak yok edilen mayın zarar vermez
		dunya.salla(6 / 60.0)
		hamle(h.global_position, {"gecer": true, "omur": 9, "kutu": Rect2(-20, -22, 40, 28)})


func _alev() -> void:
	match adim:
		0:
			_hazirlan(40, "vent")
		1:
			t -= 1
			if t <= 0:
				_vurus()
				dunya.ses("fire_4")
				hamle(_alev_agzi(), {"gecer": true, "omur": 9999, "is_adi": "alev", "kutu": Rect2(0, -8, 4, 16), "adim": _alev_adim, "ciz": _alev_ciz})
				adim = 2
				t = 0
		2:
			t += 1
			_play("WalkAttack", 5)
			var yon := -1.0 if facing_left else 1.0
			pos.x = clampf(pos.x + yon * 0.7, x_min, x_max)
			if t % 22 == 0:
				dunya.ses("fire_4")
			if t > (104 if phase2() else 84):
				_end_act()


func _alev_agzi() -> Vector2:
	return nokta(Vector2(85, 55))


func _alev_boyu() -> float:
	return 98.0 * smoothstep(0.0, 26.0, t)


func _alev_adim(h: Hamle) -> void:
	h.global_position = _alev_agzi()
	h.rotation = PI - 0.13 if facing_left else 0.13
	h.kutu_ver(Rect2(2, -9, maxf(2.0, _alev_boyu() - 8.0), 20))


func _alev_ciz(h: Hamle) -> void:
	var u := _alev_boyu() * (1.0 - h._son / 9.0)
	var doku: Texture2D = preload("res://assets/hd/efekt06.png")
	var b := doku.get_width() / 4.0
	var i: int = (h.yas >> 2) % 3
	h.draw_texture_rect_region(doku, Rect2(-6, -u * 0.36, u * 1.12, u * 0.72), Rect2(i * b + 2, 3 * b + 2, b - 4, b - 4), Color.WHITE, false, true)
	CizHD.bulut(h, Vector2(u * 0.6, 0), u * 0.5, Color(1.0, 0.5, 0.15, 0.22))
