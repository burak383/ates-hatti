## Boss of level 15, "ANA YENGEÇ" ("Warped Caves" crab by ansimuz, CC0, at 4x):
## the mother of the cave crabs, as big as a truck. Charges, leaps, snaps its
## claws; stones fall from the cave roof. LEFT CLAW, RIGHT CLAW, then the BODY.
## 12.26: KÖPÜK (blows a drift of bubbles; every shot pops one: cut a way through).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "ANA YENGEÇ"
	son = true
	puan = 22000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/ana_yengec", 192, 1.0, Vector2(96, 190))
	add_child(serit)
	govde = Rect2(-56, -100, 112, 100)
	gorunur_kutu = Rect2(-73, -149, 146, 146)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	hiz = 1.6
	var sol: PatronParcasi
	var sag: PatronParcasi
	var gov: PatronParcasi
	sol = parca("SOL KISKAÇ", 60, Rect2(24, 41, 56, 56), Vector2(50, 59))
	sag = parca("SAĞ KISKAÇ", 60, Rect2(112, 41, 56, 56), Vector2(142, 59))
	gov = parca("GÖVDE", 120, Rect2(76, 97, 42, 40), Vector2(95, 144))
	kilit = {gov: [sol, sag]}
	gerek = {"ates": sag, "bomba": sol, "yelpaze": gov}
	ayar = {"ates": {"sayi": 4, "ara": 9, "hiz": 2}, "bomba": {"sayi": 3},
		"yelpaze": {"adet": 6, "aci": 0.24, "v": 1.5, "tekrar": 2}}
	yagmur_attrs = 1
	zincir = {"hucum": "sicra"}
	sesi = "bocek_cir"
	gezinti = 0.8
	saldiri_1 = ["kopukler", "hucum", "ates", "sicra", "yagmur"]
	saldiri_2 = ["hucum", "kopukler", "yelpaze", "sicra", "ates"]
	temas = {"hucum": [2], "sicra": [2]}


func _kopukler() -> void:
	match adim:
		0:
			_hazirlan(40, sesi)
			_kalan = 12 if phase2() else 9
		1:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				_end_act()
				return
			if _kalan % 3 == 0:
				_vurus()
			dunya.yonlu_ses("su_fiskirma" if _kalan % 4 == 0 else "land", pos.x)
			var olcu: float = [16.0, 26.0, 20.0][_kalan % 3]
			var yon := -1.0 if facing_left else 1.0
			hamle(nokta(Vector2(95, 145)), {"resim": Hamle.BALON, "boy": olcu, "r": olcu * 0.36, "gecer": true, "dayanik": 1, "omur": 330,
				"v": Vector2(yon * (1.9 + 0.35 * (_kalan % 4)), [0.1, -0.75, -0.3, -1.2][_kalan % 4]), "adim": _balon_adim.bind(yon * (0.75 + 0.1 * (_kalan % 3))), "bitis": _balon_patla})
			_kalan -= 1
			t = 8 if _kalan > 0 else 120


## Balon hızla çıkar, havada yavaşlar ve salınarak süzülür.
func _balon_adim(h: Hamle, hiz_: float) -> void:
	h.v.x = move_toward(h.v.x, hiz_, 0.035)
	h.v.y = lerpf(h.v.y, sin(h.yas * 0.05 + h.boy) * 0.28, 0.03)
	h.global_position.y = minf(h.global_position.y, floor_y - h.r - 1.0)


func _balon_patla(h: Hamle) -> void:
	dunya.yonlu_ses("part_hit", h.global_position.x)
	Parcacik.kivilcim(h.global_position, Vector2.UP, 7, Color(0.8, 0.97, 1.0))
