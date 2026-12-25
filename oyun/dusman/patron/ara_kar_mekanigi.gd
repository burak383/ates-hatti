## Mid-boss of level 5, "KAR MEKANİĞİ" (art: "Sideview Sci-Fi" mech-unit by
## ansimuz, CC0, recoloured frost-white): drops from the ice cliffs. Fires
## bursts from its chest core, stamps the floor so icicles fall from the
## roof (red marks show where), leaps to your side (shockwaves) and charges.
## Its EYE and CHEST CORE are shot to pieces one by one.
## 12.26: KAR TOPU (pushes a snowball that grows as it rolls: jump it early or
## shoot it apart).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "KAR MEKANİĞİ"
	puan = 8000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/kar_mekanigi", 146, 1.0, Vector2(73, 145))
	add_child(serit)
	govde = Rect2(-40, -128, 80, 128)
	hiz = 1.3
	var goz: PatronParcasi = parca("GÖZ", 34, Rect2(61, 29, 20, 18), Vector2(71, 38))
	var cek: PatronParcasi = parca("ÇEKİRDEK", 46, Rect2(61, 57, 20, 18), Vector2(71, 66))
	gerek = {"ates": cek, "yagmur": goz}
	ayar = {"ates": {"sayi": 5, "ara": 10, "hiz": 1}}
	sesi = "robot_kukre"
	gezinti = 0.6
	saldiri_1 = ["kar_topu", "ates", "yagmur", "hucum"]
	saldiri_2 = ["kar_topu", "yagmur", "sicra", "ates", "kar_topu"]
	temas = {"hucum": [2], "sicra": [2]}


func _kar_topu() -> void:
	match adim:
		0:
			_hazirlan(44, sesi)
			_kalan = 2 if phase2() else 1
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("punch")
			var yon := -1.0 if facing_left else 1.0
			hamle(Vector2(pos.x + yon * 46.0, floor_y - 7.0), {"resim": Hamle.KARTOPU, "boy": 14.0, "r": 6.0, "gecer": true, "dayanik": 10, "omur": 420,
				"v": Vector2(yon * 0.9, 0), "adim": _kar_topu_adim.bind(yon), "bitis": _kar_topu_dagil})
			_kalan -= 1
			t = 74
			if _kalan <= 0:
				adim = 2
				t = 100
		2:
			t -= 1
			if t <= 0:
				_end_act()


func _kar_topu_adim(h: Hamle, yon: float) -> void:
	h.boy = minf(40.0, 14.0 + h.yas * 0.2)
	h.r = h.boy * 0.42
	h.v.x = yon * minf(2.3, 0.9 + h.yas * 0.011) * Ayar.mermi_ayari()
	h.don = h.v.x / h.r
	h.global_position.y = floor_y - h.boy * 0.46
	h.kutu_ver(Rect2(-h.r, -h.r, h.r * 2.0, h.r * 2.0))
	Kutular.boyutla(h.hedef_kutu, h.kutu.grow(3.0))
	if h.yas % 6 == 0:
		Parcacik.duman(Vector2(h.global_position.x - yon * h.r, floor_y), 1, Color(0.92, 0.97, 1.0, 0.6))


func _kar_topu_dagil(h: Hamle) -> void:
	dunya.yonlu_ses("explosion", h.global_position.x)
	Parcacik.duman(h.global_position, 5, Color(0.92, 0.97, 1.0, 0.7))
	Parcacik.kivilcim(h.global_position, Vector2.UP, 12, Color(0.9, 0.98, 1.0))
