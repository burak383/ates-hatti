## The last boss (level 20), "KOVAN ZİHNİ" (drawn in patronlar_v35.py): the
## mind of the hive - and grown into it, Demir Zihin's face: its backup, which
## uploaded itself into the hive with the last signal. Break the two LOBES; the
## face is torn away and the hive's EYE beneath it is bare.
## 12.26: ZİHİN (broken rings of thought spread over the arena: stand where the
## green mark shows the gap) and PENCE (its legs stab down after you: keep running).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "KOVAN ZİHNİ"
	son = true
	puan = 50000
	# v5.9: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/kovan_zihni",
		208, 1.0, Vector2(104, 207))
	add_child(serit)
	govde = Rect2(-80, -16, 160, 16)
	gorunur_kutu = Rect2(-78, -160, 155, 155)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 110.0
	hasar_klasor = "res://assets/v57/patron/kovan_zihni_hasar"
	hasar_esik = 2
	var sol: PatronParcasi
	var sag: PatronParcasi
	var goz: PatronParcasi
	sol = parca("SOL LOB", 46, Rect2(42, 53, 58, 67), Vector2(71, 75))
	sag = parca("SAĞ LOB", 46, Rect2(108, 53, 58, 67), Vector2(137, 75))
	goz = parca("ZİHİN", 90, Rect2(86, 128, 38, 47), Vector2(105, 155))
	kilit = {goz: [sol, sag]}
	gerek = {"ates": sol, "fuze": sag, "yelpaze": goz, "lazer": goz, "bomba": goz}
	ayar = {"ates": {"sayi": 5, "ara": 9, "hiz": 2}, "fuze": {"sayi": 3}, "bomba": {"sayi": 3},
		"yelpaze": {"adet": 9, "aci": 0.17, "v": 1.6, "tekrar": 3}, "lazer": {"alcak": false}}
	yagmur_attrs = 3
	zincir = {"ates": "fuze", "yelpaze": "lazer"}
	sesi = "zihin_dalga"
	saldiri_1 = ["zihin", "ates", "pence", "fuze", "yagmur"]
	saldiri_2 = ["pence", "zihin", "yelpaze", "lazer", "bomba", "pence"]


const PEMBE := Color(1.0, 0.45, 0.75)
const ARALIK := 0.24         # halkadaki boşluğun yarı açısı (rad)


func _zihin() -> void:
	match adim:
		0:
			_hazirlan(48, sesi)
			_kalan = 3 if phase2() else 2
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("zihin_dalga")
			var merkez := nokta(Vector2(104, 96))
			var yer := clampf(oyuncu_x() + (46.0 if _kalan % 2 == 0 else -46.0), dunya.cam.x + 26.0, pos.x - 100.0)
			izle(yer, 96, 34.0, Color(0.45, 1.0, 0.6), true)
			var halka := hamle(merkez, {"gecer": true, "uyari": 9999, "omur": 170, "ciz": _halka_ciz.bind((Vector2(yer, floor_y - 16.0) - merkez).angle()),
				"adim": _halka_vur.bind((Vector2(yer, floor_y - 16.0) - merkez).angle())})
			halka.set_meta("bosluk", yer)
			_kalan -= 1
			t = 84
			if _kalan <= 0:
				adim = 2
				t = 130
		2:
			t -= 1
			if t <= 0:
				_end_act()


func _halka_r(h: Hamle) -> float:
	return 14.0 + h.yas * 2.0 * Ayar.mermi_ayari()


func _halka_vur(h: Hamle, bosluk: float) -> void:
	for o in dunya.oyuncular:
		if o.canli():
			var d: Vector2 = o.global_position + Vector2(0, -15) - h.global_position
			if absf(d.length() - _halka_r(h)) < 6.0 and absf(angle_difference(d.angle(), bosluk)) > ARALIK:
				o.vur(tur + ":zihin")


func _halka_ciz(h: Hamle, bosluk: float) -> void:
	var a := 1.0 - h._son / 9.0
	for k in [[11.0, Color(PEMBE, 0.22 * a)], [5.0, Color(PEMBE, 0.8 * a)], [1.8, Color(1.0, 0.92, 0.97, a)]]:
		h.draw_arc(Vector2.ZERO, _halka_r(h), bosluk + ARALIK, bosluk + TAU - ARALIK, 90, k[1], k[0], true)


func _pence() -> void:
	match adim:
		0:
			_hazirlan(36, "bocek_cir")
			_kalan = 8 if phase2() else 6
		1:
			t -= 1
			if t > 0:
				return
			if _kalan <= 0:
				_end_act()
				return
			_vurus()
			hamle(Vector2(ekranda_x(oyuncu_x()), floor_y), {"gecer": true, "uyari": 32, "omur": 58, "kutu": Rect2(-6, -230, 12, 230),
				"adim": _bacak_adim, "ciz": _bacak_ciz})
			_kalan -= 1
			t = 21 if _kalan > 0 else 60


func _bacak_adim(h: Hamle) -> void:
	if h.yas == h.uyari:
		dunya.yonlu_ses("punch", h.global_position.x)
		dunya.salla(5 / 60.0)
		Parcacik.duman(h.global_position, 2)


## Yukarıdan inen eklemli bacak: 5 karede saplanır, ömrünün sonunda çekilir. Üst eklemler aynı çizimden zikzakla uzar.
func _bacak_ciz(h: Hamle) -> void:
	if h.yas < h.uyari:
		Hamle.iz(h, Vector2.ZERO, 22.0, float(h.yas) / h.uyari, Color(0.85, 0.4, 1.0))
	var in_ := clampf((h.yas - h.uyari + 5) / 5.0, 0.0, 1.0) - h._son / 9.0
	if in_ <= 0.0:
		return
	const BACAK := preload("res://assets/hd/saldiri/bacak.png")
	h.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in [2, 1, 0]:
		h.draw_set_transform(Vector2(-31.0 + (73.0 if i == 1 else 0.0), -118.0 - 46.0 * i - 230.0 * (1.0 - in_)), 0.0, Vector2(-1.0 if i == 1 else 1.0, 1.0))
		h.draw_texture_rect_region(BACAK, Rect2(0, 0, 66, 120 if i == 0 else 58), Rect2(0, 0, 629, 1136 if i == 0 else 549))
	h.draw_set_transform(Vector2.ZERO)
