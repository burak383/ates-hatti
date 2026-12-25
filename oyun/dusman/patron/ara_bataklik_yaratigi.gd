## Mid-boss of level 7, "BATAKLIK YARATIĞI" (art: "Sideview Sci-Fi" alien
## walker by ansimuz, CC0, swamp green, 3x): crawls out of the bog. Charges,
## leaps on you (shockwaves), spits fans of acid from its MOUTH and calls the
## swamp wasps with the sac on its BACK. Shoot both to pieces.
## 12.26: BALÇIK (globs that leave bubbling poison pools on the floor).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "BATAKLIK YARATIĞI"
	puan = 9000
	# v4.0: met again in the 2nd stage (the sewers) it is Albastı, the hag of
	# the marshes the spores woke
	if dunya and dunya.bolum_no >= 12:
		boss_adi = "ALBASTI"
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali. Albastı aynı çizimin soluk renklisi.
	var klasor:= "res://assets/v57/patron/" + ("albasti" if boss_adi == "ALBASTI" else "bataklik_yaratigi")
	serit = IskeletSerit.olustur(klasor, 120, 1.0, Vector2(60, 119))
	add_child(serit)
	govde = Rect2(-42, -60, 84, 60)
	hiz = 1.6
	# v5.53: zayıf nokta kutuları büyütüldü (AĞIZ 28x20 -> 36x26, SIRT 22x16 -> 30x22): NORMAL ölçümü 57 / 29 sn
	var agiz: PatronParcasi = parca("AĞIZ", 54, Rect2(41, 91, 36, 26), Vector2(59, 104))
	var sirt: PatronParcasi = parca("SIRT", 58, Rect2(49, 51, 30, 22), Vector2(63, 60))
	gerek = {"yelpaze": agiz, "cagir": sirt}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.26, "v": 1.6, "tekrar": 2}}
	yardimci = "drone"
	gerek["balcik"] = agiz
	sesi = "kukreme"
	gezinti = 0.7
	saldiri_1 = ["balcik", "hucum", "yelpaze", "sicra"]
	saldiri_2 = ["hucum", "balcik", "sicra", "yelpaze", "cagir"]
	temas = {"hucum": [2], "sicra": [2]}


func _balcik() -> void:
	match adim:
		0:
			_hazirlan(36, "acid")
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
			dunya.ses("acid")
			var bas := _atis(Vector2(59, 98))
			var hedef := ekranda_x(oyuncu_x() + (_kalan - (_tekrar + 1) / 2.0) * 62.0, 20.0)
			hamle(bas, {"resim": Hamle.CAMUR, "boy": 21.0, "r": 6.0, "g": 0.14, "sek": 0.0, "yonlu": true, "omur": 400,
				"v": Vector2((hedef - bas.x) / 48.0, (floor_y - 6.0 - bas.y) / 48.0 - 0.07 * 48.0), "adim": _balcik_adim})
			_kalan -= 1
			t = 18 if _kalan > 0 else 80


## Yere düşen topak üç saniye kaynayan bir zehir birikintisi olur.
func _balcik_adim(h: Hamle) -> void:
	if h.dokunus == 1:
		h.dokunus = 2
		h.v = Vector2.ZERO
		h.gecer = true
		h.global_position.y = floor_y
		h.omur = h.yas + 170
		h.kutu_ver(Rect2(-17, -5, 34, 6))
		h.ciz = _birikinti_ciz
		h.set_meta("kare", h.yas)
		dunya.yonlu_ses("acid", h.global_position.x)
	elif h.dokunus == 2 and h.yas % 14 == 0:
		Parcacik.kor(h.global_position + Vector2(sin(h.yas * 1.7) * 12.0, -2), 1, Color(0.65, 1.0, 0.3))


func _birikinti_ciz(h: Hamle) -> void:
	var gecen: int = h.yas - int(h.get_meta("kare"))
	var k := minf(1.0, gecen / 8.0) * (1.0 - h._son / 9.0) * minf(1.0, (h.omur - h.yas) / 20.0 + 0.2)
	Hamle.buyuk(h, preload("res://assets/hd/saldiri/zehir.png"), Vector2(0, 1), Vector2(0.5, 0.68), Vector2(0.96, 0.62 + 0.04 * sin(gecen * 0.13)) * k)
	for i in 3:
		var f := fposmod(gecen * 0.03 + i * 0.37, 1.0)
		h.draw_circle(Vector2((i - 1) * 10.0, -3.0 - 12.0 * f), 2.4 * (1.0 - f) * k + 0.3, Color(0.8, 1.0, 0.4, 0.9 - 0.7 * f), true, -1.0, true)
