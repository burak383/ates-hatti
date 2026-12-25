## Mid-boss of level 8, "AVCI GEMİSİ" (art: "Warped Vehicles" hover ship by
## ansimuz, CC0, gunmetal and red): hunts the train from the air. Bursts from
## its twin GUNS, homing rockets from its COCKPIT pods, shells dropped from
## its ENGINE, and low swoops along the roofs (lie down under it or dash).
## 12.26: DİKİŞ (its guns stitch a line of hits along the floor: jump over it).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "AVCI GEMİSİ"
	puan = 10000
	# v5.7: Stable Diffusion ile çizildi (araclar/grafik/sd); yoksa eski resim
	serit = IskeletSerit.olustur("res://assets/v57/patron/avci_gemisi", 176, 1.0, Vector2(88, 88))
	add_child(serit)
	govde = Rect2(-66, -24, 132, 48)
	ucan = true
	ucus_y = -96.0
	hiz = 1.8
	var top:= parca("TOP", 30, Rect2(145, 90, 14, 14), Vector2(158, 97))
	kopuk[top] = Vector2(143, 97)
	var kok:= parca("KOKPİT", 30, Rect2(57, 74, 26, 20), Vector2(69, 84))
	var motor:= parca("MOTOR", 34, Rect2(21, 88, 24, 22), Vector2(27, 108))
	gerek = {"ates": top, "fuze": kok, "bomba": motor}
	ayar = {"ates": {"sayi": 6, "ara": 7, "hiz": 2}, "fuze": {"sayi": 3}, "bomba": {"sayi": 3},
		"dalis": {"yukseklik": 46}}
	gerek["dikis"] = top
	sesi = "jet_gecis"
	suzul = Vector2(56, 16)
	saldiri_1 = ["dikis", "dalis", "fuze", "ates"]
	saldiri_2 = ["dikis", "dalis", "bomba", "dikis", "fuze"]
	if Ayar.zorluk == Ayar.ZOR:
		# Hızlı mermiler çekilmeden ikinci kez dalma. Zeminden geçen
		# oyuncu için gövdenin altında kesintisiz kaçış alanı bırak.
		ayar.dalis.merge({"alt_sinir": 64.0, "uyari": 48}, true)
		ayar.ates.ara = 9
		ayar.fuze.merge({"uyari": 48, "bosluk": 80.0}, true)
		saldiri_2 = ["dikis", "dalis", "fuze", "bomba"]


func _dikis() -> void:
	match adim:
		0:
			_hazirlan(40, "turret")
			_tekrar = 1 if phase2() else 0
			_giris_x = (dunya.cam.x + Dunya.VIEW.x - 10.0) if facing_left else dunya.cam.x + 10.0
			target_x = (dunya.cam.x - 4.0) if facing_left else dunya.cam.x + Dunya.VIEW.x + 4.0
		1:
			t -= 1
			if t <= 0:
				_vurus()
				adim = 2
				t = 0
		2:
			t += 1
			if serit is IskeletSerit:      # namlu dikişi izler
				var d := Vector2(_giris_x, floor_y) - pos
				serit.nisan = rad_to_deg(atan2(d.y, absf(d.x)))
			if not gerek["dikis"].canli():
				_end_act()
				return
			if t % 5 != 0:
				return
			_giris_x = move_toward(_giris_x, target_x, 14.0)
			if t % 10 == 0:
				dunya.yonlu_ses("enemy_fire", _giris_x)
				_vurus()
			hamle(Vector2(_giris_x, floor_y), {"gecer": true, "uyari": 9, "omur": 19, "kutu": Rect2(-6, -17, 12, 17),
				"adim": _dikis_adim, "ciz": _dikis_ciz.bind(_namlu(gerek["dikis"]))})
			if _giris_x == target_x:
				if _tekrar > 0:      # ikinci geçiş: ters yönden
					_tekrar = 0
					target_x = (dunya.cam.x + Dunya.VIEW.x + 4.0) if target_x < dunya.cam.x + 100.0 else dunya.cam.x - 4.0
					facing_left = not facing_left
					adim = 1
					t = 26
					return
				_end_act()


func _dikis_adim(h: Hamle) -> void:
	if h.yas == h.uyari:
		Parcacik.kivilcim(h.global_position, Vector2.UP, 5, Color(1.0, 0.8, 0.4))
		Parcacik.duman(h.global_position, 1)


func _dikis_ciz(h: Hamle, namlu_: Vector2) -> void:
	if h.yas < h.uyari:
		var k := float(h.yas) / h.uyari
		var a := namlu_ - h.global_position
		h.draw_line(a.lerp(Vector2.ZERO, maxf(0.0, k - 0.35)), a.lerp(Vector2.ZERO, k), Color(1.0, 0.35, 0.2, 0.9), 2.6, true)
		h.draw_line(a.lerp(Vector2.ZERO, maxf(0.0, k - 0.2)), a.lerp(Vector2.ZERO, k), Color(1.0, 0.95, 0.75), 1.1, true)
		return
	var s := 1.0 - float(h.yas - h.uyari) / 11.0
	if s > 0.05:
		h.draw_colored_polygon(PackedVector2Array([Vector2(-6 * s, 0), Vector2(-2 * s, -20 * s - 3), Vector2(1 * s, -9 * s - 2), Vector2(4 * s, -15 * s - 3), Vector2(6 * s, 0)]), Color(1.0, 0.62, 0.2, 0.95))
		h.draw_colored_polygon(PackedVector2Array([Vector2(-3 * s, 0), Vector2(-s, -12 * s - 2), Vector2(3 * s, 0)]), Color(1.0, 0.97, 0.8))
