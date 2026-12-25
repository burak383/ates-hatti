## Mid-boss of level 12, "KRİSTAL DEV" (golem by Redshrike and William.Thompsonj,
## CC-BY, recoloured violet): a soldier the hive has grown into crystal. Charges,
## leaps (shockwaves) and sheds crystal shards. HEAD CRYSTAL and CHEST.
## 12.25: SAVUR (tears a boulder out of the ground and throws it; it breaks into
## crystal) and GÖK (leaps out of the screen; watch the shadow).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "KARAKONCOLOS"      # v4.0: the shaggy winter night-walker
	puan = 9000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/karakoncolos", 134, 1.0, Vector2(67, 133))
	add_child(serit)
	govde = Rect2(-30, -116, 60, 116)
	gorunur_kutu = Rect2(-52, -115, 104, 112)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	hiz = 1.2
	# v5.37: denge ölçümü: NORMAL 5-6 sn (KOLAY 2 sn) ile en kısa ara patrondu; can ~1,6 kat (BAŞ 26 -> 42, GÖĞÜS 34 -> 54)
	var bas: PatronParcasi = parca("BAŞ", 56, Rect2(52, 20, 28, 26), Vector2(66, 39))
	var gogus: PatronParcasi = parca("GÖĞÜS", 74, Rect2(50, 56, 30, 28), Vector2(65, 69))
	gerek = {"yelpaze": bas, "ates": gogus}
	ayar = {"yelpaze": {"adet": 5, "aci": 0.26, "v": 1.4, "tekrar": 2}, "ates": {"sayi": 4, "ara": 10, "hiz": 1}}
	sesi = "kukreme"
	gezinti = 0.45
	saldiri_1 = ["savur", "hucum", "gok", "yelpaze"]
	saldiri_2 = ["gok", "savur", "hucum", "ates", "savur"]
	temas = {"hucum": [2], "gok": [3]}


const EL := Vector2(66, -4)      # kaldırılan kayanın yeri (resimde)


func _savur() -> void:
	match adim:
		0:
			_hazirlan(58, sesi)
			_kalan = 2 if varyant == 2 else 1
			_kaya_cikar()
		1:
			t -= 1
			if t <= 0:
				_vurus()
				dunya.ses("punch")
				_kalan -= 1
				adim = 2
				t = 52
		2:
			t -= 1
			if t <= 0:
				if _kalan > 0:
					_hazirlan(40)
					_kaya_cikar()
					return
				_end_act()


func _kaya_cikar() -> void:
	dunya.salla(8 / 60.0)
	dunya.ses("slam")
	Parcacik.duman(Vector2(pos.x, floor_y), 5)
	hamle(Vector2(pos.x, floor_y - 6.0), {"resim": Hamle.KAYA, "boy": 30.0, "r": 11.0, "gecer": true, "uyari": 9999, "omur": 900,
		"adim": _kaya_adim.bind(float(t)), "bitis": _kaya_kir})


func _kaya_adim(h: Hamle, sure: float) -> void:
	if not h.gecer:
		return
	if adim == 1 and act == "savur":
		var k := smoothstep(0.0, 0.5, h.yas / sure)
		h.global_position = Vector2(pos.x, floor_y - 6.0).lerp(nokta(EL), k)
		return
	# Elden çıktı: 50 karede oyuncunun durduğu yere iner.
	h.gecer = false
	h.acik(true)
	h.g = 0.15
	h.don = -0.13 if facing_left else 0.13
	var hedef := Vector2(oyuncu_x(), floor_y - 11.0) if act == "savur" else h.global_position
	h.v = (hedef - h.global_position) / 50.0 - Vector2(0, 0.5 * h.g * 50.0)


func _kaya_kir(h: Hamle) -> void:
	dunya.salla(12 / 60.0)
	dunya.ses("explosion")
	Parcacik.duman(h.global_position, 4)
	Parcacik.kivilcim(h.global_position, Vector2.UP, 10, Color(1.0, 0.5, 0.95))
	var n := 4 if phase2() else 3
	for i in n:
		hamle(h.global_position + Vector2(0, -4), {"resim": Hamle.KRISTAL, "boy": 19.0, "r": 4.0, "g": 0.11, "yonlu": true,
			"v": Vector2.from_angle(-PI / 2.0 + (i - (n - 1) / 2.0) * 0.5) * 2.7})


func _gok() -> void:
	match adim:
		0:
			_hazirlan(30, sesi)
			_kalan = 2 if varyant == 1 else 1
		1:
			t -= 1
			if t <= 0:
				_vurus()
				dunya.ses("creature_jump")
				Parcacik.duman(Vector2(pos.x, floor_y), 5)
				air = true
				adim = 2
				t = 112 if varyant != 2 else 86
				hamle(Vector2(pos.x, floor_y), {"gecer": true, "uyari": 9999, "omur": 9999, "is_adi": "gok", "adim": _golge_adim, "ciz": _golge_ciz})
		2:
			# Ekranın üstünde: gölgesi oyuncuyu izler, son 20 karede kilitlenir.
			pos.y = maxf(dunya.cam.y - 150.0, pos.y - 8.0)
			t -= 1
			if t > 20 and pos.y < dunya.cam.y - 20.0:
				pos.x = move_toward(pos.x, clampf(oyuncu_x(), x_min, x_max), 2.3)
			if t == 20:
				dunya.ses("dive")
			if t <= 0:
				adim = 3
				pos.y = dunya.cam.y - 70.0
		3:
			pos.y = minf(floor_y, pos.y + 8.5)
			if pos.y >= floor_y:
				air = false
				_landed()
				dunya.salla(22 / 60.0)
				dunya.ses("slam")
				Parcacik.duman(Vector2(pos.x, floor_y), 6)
				for yon in [-1, 1]:
					var w = dunya.dogur("shockwave", Vector2(pos.x + yon * 30, floor_y), 0 if yon < 0 else 1)
					if w:
						w.hiz = 2.4 if phase2() else 2.0
				adim = 4
				t = 34
		4:
			t -= 1
			if t <= 0:
				_kalan -= 1
				if _kalan > 0:
					_hazirlan(18)
					return
				_end_act()


func _golge_adim(h: Hamle) -> void:
	h.global_position.x = pos.x
	if adim > 3:
		h.queue_free()


func _golge_ciz(h: Hamle) -> void:
	var yakin := 1.0 if adim == 3 else (0.35 + 0.4 * (1.0 - t / 112.0))
	h.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.2))
	h.draw_circle(Vector2.ZERO, 46.0 * (0.5 + 0.5 * yakin), Color(0.03, 0.0, 0.08, 0.3 + 0.4 * yakin), true, -1.0, true)
	h.draw_set_transform(Vector2.ZERO)
	if adim == 2:
		Hamle.iz(h, Vector2.ZERO, 58.0, clampf(1.0 - t / 112.0, 0.0, 1.0), Color(1.0, 0.45, 0.9))


func _start_death() -> void:
	pos.y = minf(pos.y, floor_y)
	super._start_death()
