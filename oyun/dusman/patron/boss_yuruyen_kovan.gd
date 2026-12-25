## Boss of level 12, "YÜRÜYEN KOVAN" ("Sideview Sci-Fi" bipedal unit by ansimuz,
## CC0, overgrown): an army walker the hive took over; the sacs on its back
## breed eye-wasps. Its GUN, the COCKPIT and the SACS.
## 12.26: KESE (throws egg sacs that swell; shoot them before they hatch).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "YÜRÜYEN KOVAN"
	son = true
	puan = 20000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/yuruyen_kovan", 154, 1.0, Vector2(77, 153))
	add_child(serit)
	govde = Rect2(-50, -124, 100, 124)
	gorunur_kutu = Rect2(-64, -122, 130, 118)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "sur"
	hiz = 1.1
	var top: PatronParcasi = parca("TOP", 34, Rect2(113, 90, 26, 30), Vector2(129, 108))
	var kese: PatronParcasi = parca("KESELER", 36, Rect2(57, 30, 42, 28), Vector2(77, 38))
	var kok: PatronParcasi = parca("KOKPİT", 46, Rect2(63, 66, 28, 24), Vector2(77, 77))
	kilit = {kok: [top]}
	gerek = {"ates": top, "cagir": kese, "yelpaze": kok, "bomba": kese}
	ayar = {"ates": {"sayi": 5, "ara": 9, "hiz": 1}, "yelpaze": {"adet": 6, "aci": 0.2, "v": 1.5, "tekrar": 2},
		"bomba": {"sayi": 3}}
	gerek["keseler"] = kese
	sesi = "zihin_dalga"
	gezinti = 0.5
	saldiri_1 = ["keseler", "ates", "hucum", "bomba", "yelpaze"]
	saldiri_2 = ["yelpaze", "keseler", "sicra", "ates", "hucum"]
	temas = {"hucum": [2], "sicra": [2]}


func _keseler() -> void:
	match adim:
		0:
			_hazirlan(38, "bocek_cir")
			_kalan = 3 if phase2() else 2
			_tekrar = _kalan
		1:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				_end_act()
				return
			_vurus()
			dunya.ses("creature_jump")
			var bas := nokta(Vector2(77, 34))
			var hedef := ekranda_x(oyuncu_x() + (_kalan - (_tekrar + 1) / 2.0) * 96.0, 24.0)
			hamle(bas, {"resim": Hamle.KESE, "boy": 25.0, "r": 8.0, "g": 0.13, "sek": 0.0, "don": 0.05, "omur": 210, "dayanik": 6,
				"v": Vector2((hedef - bas.x) / 56.0, (floor_y - 8.0 - bas.y) / 56.0 - 0.065 * 56.0), "adim": _kese_adim, "bitis": _kese_ac})
			_kalan -= 1
			t = 24 if _kalan > 0 else 110


func _kese_adim(h: Hamle) -> void:
	if h.dokunus == 1:
		h.dokunus = 2
		h.v = Vector2.ZERO
		h.don = 0.0
		h.omur = h.yas + 110
		h.set_meta("kare", h.yas)
	if h.dokunus == 2:
		var k := float(h.yas - int(h.get_meta("kare"))) / 110.0
		h.boy = 25.0 + 9.0 * k + sin(h.yas * (0.2 + 0.35 * k)) * 2.0
		h.ofset.y = -(h.boy - 25.0) * 0.35


## Vurulmayan keseden göz mermileri ve bir yengeç çıkar.
func _kese_ac(h: Hamle) -> void:
	dunya.ses("acid")
	Parcacik.kor(h.global_position, 14, Color(1.0, 0.5, 0.85))
	if h.dayanik <= 0 or evre != 1:
		return
	for i in 5:
		dunya.dusman_mermisi(h.global_position + Vector2(0, -4), Vector2.from_angle(-PI * (i + 0.5) / 5.0) * 1.3 * Ayar.mermi_ayari() * 60.0, tur)
	if get_tree().get_nodes_in_group("dusman").filter(func(e): return e.tur == "yaratik").size() < 2:
		dunya.dogur("yaratik", h.global_position + Vector2(0, -8), 0)
