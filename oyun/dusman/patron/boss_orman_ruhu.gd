## Boss of level 16, "ORMAN RUHU" (Andromalius by Balmer, CC-BY): what the hive
## has grown out of the jungle itself; it floats over the clearing, swoops,
## calls wasps and makes spores rain. LEFT and RIGHT TENTACLES, then the FACE.
## 12.26: KÖK (a mound hunts you under the ground, stops, then a root bursts out)
## and FIRTINA (the wind pushes you while leaves fly through at three heights).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "ARÇURA"            # v4.0: the master of the forest
	son = true
	puan = 22000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/arcura", 176, 1.0, Vector2(88, 70))
	add_child(serit)
	govde = Rect2(-50, -50, 100, 140)
	gorunur_kutu = Rect2(-74, -56, 146, 146)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	ucan = true
	ucus_y = -100.0
	hiz = 1.4
	var sol: PatronParcasi
	var sag: PatronParcasi
	var yuz: PatronParcasi
	sol = parca("SOL DAL", 34, Rect2(20, 82, 46, 26), Vector2(27, 96))
	sag = parca("SAĞ DAL", 34, Rect2(112, 82, 46, 26), Vector2(150, 96))
	yuz = parca("YÜZ", 54, Rect2(70, 52, 36, 44), Vector2(91, 75))
	kilit = {yuz: [sol, sag]}
	gerek = {"yelpaze": yuz, "ates": sol, "bomba": sag}
	ayar = {"yelpaze": {"adet": 6, "aci": 0.22, "v": 1.4, "tekrar": 2}, "ates": {"sayi": 3, "ara": 10, "hiz": 1},
		"bomba": {"sayi": 2}, "dalis": {"yukseklik": 60}}
	yagmur_attrs = 3
	zincir = {"ates": "dalis"}
	sesi = "agac_gicirti"
	suzul = Vector2(20, 11)
	saldiri_1 = ["kokler", "ates", "firtina", "bomba"]
	saldiri_2 = ["firtina", "kokler", "yelpaze", "dalis", "kokler"]


func _kokler() -> void:
	match adim:
		0:
			_hazirlan(38, sesi)
			_kalan = 3 if phase2() else 2
		1:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				_end_act()
				return
			_vurus()
			hamle(Vector2(pos.x, floor_y), {"gecer": true, "uyari": 9999, "omur": 999, "resim": Hamle.TUMSEK, "boy": 26.0, "ofset": Vector2(0, -5),
				"kutu": Rect2(-9, -62, 18, 62), "adim": _tumsek_adim})
			_kalan -= 1
			t = 62 if _kalan > 0 else 150


## Tümsek oyuncunun altına kadar sürünür, durup titrer, sonra kök fışkırır.
func _tumsek_adim(h: Hamle) -> void:
	if h.dokunus == 0:
		var hedef := oyuncu_x()
		h.global_position.x = move_toward(h.global_position.x, hedef, 2.1)
		h.ofset.y = -5.0 + sin(h.yas * 0.7)
		if h.yas % 5 == 0:
			Parcacik.duman(h.global_position, 1, Color(0.4, 0.28, 0.18, 0.5))
		if absf(h.global_position.x - hedef) < 6.0 or h.yas > 130:
			h.dokunus = 1
			h.set_meta("kare", h.yas)
			dunya.yonlu_ses("agac_gicirti", h.global_position.x)
	var gecen: int = h.yas - int(h.get_meta("kare", h.yas))
	if h.dokunus == 1:
		h.ofset = Vector2(1.5 if h.yas & 1 else -1.5, -5.0 - gecen * 0.15)
		if gecen >= 28:
			h.dokunus = 2
			h.resim = Hamle.KOK
			h.acik(true)
			dunya.salla(8 / 60.0)
			dunya.yonlu_ses("punch", h.global_position.x)
			Parcacik.parca(h.global_position, Vector2.UP, 7, Parcacik.PALET_ASKER, 1.0)
	elif h.dokunus == 2:
		var k := minf(1.0, (gecen - 28) / 5.0) * (1.0 - smoothstep(58.0, 68.0, gecen))
		h.boy = 70.0 * maxf(0.1, k)
		h.ofset = Vector2(0, -h.boy * 0.46)
		h.kutu_ver(Rect2(-9, -h.boy * 0.9, 18, h.boy * 0.9))
		if gecen > 68:
			h.bit()


func _firtina() -> void:
	match adim:
		0:
			_hazirlan(42, sesi)
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("jet_gecis")
			_tekrar = 1 if varyant != 1 else -1      # rüzgâr patrondan öteye ya da patrona doğru eser
			target_x = (-1.0 if facing_left else 1.0) * _tekrar
			hamle(pos, {"gecer": true, "uyari": 9999, "omur": 190, "is_adi": "firtina", "itme": func(_x): return target_x * 34.0, "ciz": _ruzgar_ciz})
			adim = 2
			t = 190
		2:
			t -= 1
			if t % 15 == 0 and t > 40:
				_kalan += 1
				var boy_: float = [8.0, 30.0, 54.0][_kalan * (2 if act_no % 2 == 0 else 1) % 3]
				hamle(Vector2(dunya.cam.x + (Dunya.VIEW.x + 20.0 if target_x < 0 else -20.0), floor_y - boy_), {"resim": Hamle.KIZIL_YAPRAK, "boy": 17.0,
					"r": 4.0, "gecer": true, "don": 0.16, "omur": 300, "v": Vector2(target_x * 2.1 * Ayar.mermi_ayari(), 0), "adim": _yaprak_adim.bind(floor_y - boy_)})
			if t <= 0:
				_end_act()


func _yaprak_adim(h: Hamle, y: float) -> void:
	h.global_position.y = y + sin(h.yas * 0.11) * 4.0


func _ruzgar_ciz(h: Hamle) -> void:
	h.draw_set_transform(-h.global_position)
	for i in 14:
		var x: float = dunya.cam.x + fposmod(i * 97.0 + h.yas * target_x * (5.0 + i % 3), Dunya.VIEW.x + 60.0) - 30.0
		var y: float = dunya.cam.y + 30.0 + fposmod(i * 53.0, 150.0)
		h.draw_line(Vector2(x, y), Vector2(x - target_x * (26.0 + i % 4 * 8.0), y + 1.5), Color(1.0, 0.95, 0.9, 0.22), 1.0, true)
	h.draw_set_transform(Vector2.ZERO)
