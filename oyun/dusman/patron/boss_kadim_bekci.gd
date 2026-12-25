## Boss of level 17, "KADİM BEKÇİ" (golem by Redshrike and William.Thompsonj,
## CC-BY, gold and turquoise, at 3x): the guardian the hive left in the desert
## thousands of years ago. Its eyes fire a beam, it leaps and charges. HEAD
## CRYSTAL, CHEST, then the... it has only two weak points, but they are hard.
## 12.26: BAKIŞ (while its eye is open whoever moves is burned: stand still) and
## DEPREM (it stamps in rhythm and the whole floor strikes: be in the air).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "TEPEGÖZ"           # v4.0: the one-eyed giant of Dede Korkut
	son = true
	puan = 22000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/tepegoz", 188, 1.0, Vector2(94, 187))
	add_child(serit)
	govde = Rect2(-46, -174, 92, 174)
	gorunur_kutu = Rect2(-70, -169, 140, 166)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	hiz = 1.1
	var bas: PatronParcasi = parca("GÖZ", 46, Rect2(79, 38, 28, 26), Vector2(93, 51))
	var gogus: PatronParcasi = parca("GÖĞÜS", 64, Rect2(81, 124, 26, 26), Vector2(93, 126))
	kilit = {gogus: [bas]}
	gerek = {"lazer": bas, "yelpaze": gogus, "ates": bas}
	ayar = {"lazer": {"alcak": false}, "yelpaze": {"adet": 7, "aci": 0.2, "v": 1.4, "tekrar": 2},
		"ates": {"sayi": 4, "ara": 9, "hiz": 2}}
	yagmur_attrs = 2
	gerek["bakis"] = bas
	sesi = "dev_kukre"
	gezinti = 0.4
	saldiri_1 = ["bakis", "hucum", "deprem", "ates"]
	saldiri_2 = ["deprem", "yelpaze", "bakis", "sicra", "deprem", "lazer"]
	temas = {"hucum": [2], "sicra": [2]}


var _yerler := {}      # bakış sırasında oyuncu no -> bir önceki yeri


func _bakis() -> void:
	match adim:
		0:
			_hazirlan(66, sesi)
			for o in dunya.oyuncular:
				if o.canli():
					dunya.yazi("KIPIRDAMA!", o.global_position + Vector2(0, -46), Color(1.0, 0.45, 0.35))
			hamle(pos, {"gecer": true, "uyari": 9999, "omur": 9999, "is_adi": "bakis", "ciz": _bakis_ciz})
		1:
			t -= 1
			if t <= 0:
				_vurus()
				dunya.ses("lazer_dolum")
				_yerler = {}
				adim = 2
				t = 78
		2:
			t -= 1
			for o in dunya.oyuncular:
				var once = _yerler.get(o.no)
				_yerler[o.no] = o.global_position
				# İlk 8 kare durmak için pay.
				if once != null and t < 70 and o.canli() and once.distance_to(o.global_position) > 0.4 and o.vur(tur + ":bakis"):
					dunya.ses("fire_3")
					HDIsik.parla(o.global_position + Vector2(0, -16), Color(1.0, 0.85, 0.4), 2.2, 14, 1.4)
					Parcacik.kivilcim(o.global_position + Vector2(0, -16), Vector2.UP, 12, Color(1.0, 0.85, 0.4))
			if t <= 0:
				_end_act()


## Gözden zemine inen ışık konisi: hazırlıkta ince, açılınca dolu.
func _bakis_ciz(h: Hamle) -> void:
	var goz := nokta(Vector2(93, 51)) - h.global_position
	var acik_ := adim == 2
	var k := (1.0 if h._son > 0 else clampf((78 - t) / 8.0, 0.0, 1.0) if acik_ else 0.12) * (1.0 - h._son / 9.0)          # sönerken t yeni bekleyişin sayacıdır
	var uzak := (-1.0 if facing_left else 1.0) * 400.0
	var y := floor_y - h.global_position.y
	for kat in [[1.0, 0.20], [0.62, 0.20]]:
		var a := Vector2(goz.x + uzak * (0.55 - 0.3 * float(kat[0]) * k), y)
		var b := Vector2(goz.x + uzak, goz.y + 60.0 * (1.0 - float(kat[0])))
		h.draw_polygon(PackedVector2Array([goz, a, Vector2(b.x, y), b]), PackedColorArray([Color(1.0, 0.95, 0.6, 0.5 * k), Color(1.0, 0.8, 0.3, kat[1] * k), Color(1.0, 0.8, 0.3, 0.05), Color(1.0, 0.8, 0.3, 0.05)]))
	CizHD.bulut(h, goz, 26.0 * (0.6 + k), Color(1.0, 0.9, 0.5, 0.85 if acik_ else 0.35))


func _deprem() -> void:
	match adim:
		0:
			_hazirlan(40, sesi)
			_kalan = 4 if phase2() else 3
			_deprem_iz(t)
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("slam")
			dunya.salla(20 / 60.0)
			for i in 5:
				Parcacik.duman(Vector2(dunya.cam.x + 40.0 + i * 86.0, floor_y), 2)
			darbe(Vector2(dunya.cam.x, floor_y), Rect2(0, -7, Dunya.VIEW.x, 7), 5)
			_kalan -= 1
			adim = 2
			t = 24
		2:
			t -= 1
			if t <= 0:
				if _kalan > 0:
					_hazirlan(34 if varyant != 2 else 44)
					_deprem_iz(t)
					return
				_end_act()


func _deprem_iz(sure: int) -> void:
	hamle(Vector2(dunya.cam.x, floor_y), {"gecer": true, "uyari": 9999, "omur": sure, "ciz": _deprem_ciz.bind(float(sure))})


## Zemin boyunca sağdan sola koşan çatlak; vuruş anında tamamlanır.
func _deprem_ciz(h: Hamle, sure: float) -> void:
	var k := clampf(h.yas / sure, 0.0, 1.0)
	var hat := PackedVector2Array()
	for i in 31:
		hat.append(Vector2(Dunya.VIEW.x * i / 30.0, 2.0 + (i * 37 % 11 - 5) * 0.55))
	var c := Color(1.0, 0.55, 0.2, 0.35 + 0.6 * k)
	h.draw_polyline(hat, Color(c, c.a * 0.35), 6.0 * k + 1.0, true)
	h.draw_polyline(hat, c, 1.6, true)
