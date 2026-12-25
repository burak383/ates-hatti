## Boss of level 14, "DERİN KRAKEN" (drawn in patronlar_v35.py): it nests in the
## flooded dock of the sea base. Its arms slam and spray, its eye fires fans
## and a beam, water rains from above. LEFT ARM, RIGHT ARM, then the EYE.
## 12.26: KAMÇI (a tentacle breaks through the floor beside you and slams down:
## cross to its other side or jump) and DALGA (a tidal wave crosses the arena).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "SU ANASI"          # v4.0: the water mother of the old tales
	son = true
	puan = 22000
	# v5.9: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/derin_kraken",
		208, 1.0, Vector2(104, 207))
	add_child(serit)
	govde = Rect2(-90, -24, 180, 24)
	gorunur_kutu = Rect2(-86, -166, 173, 161)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 110.0
	var sol: PatronParcasi
	var sag: PatronParcasi
	var goz: PatronParcasi
	sol = parca("SOL KOL", 38, Rect2(17, 59, 39, 63), Vector2(59, 63))
	sag = parca("SAĞ KOL", 38, Rect2(152, 59, 39, 63), Vector2(151, 63))
	goz = parca("GÖZ", 56, Rect2(85, 41, 39, 31), Vector2(105, 57))
	kopuk = {sol: Vector2(19, 90), sag: Vector2(188, 90)}
	kilit = {goz: [sol, sag]}
	gerek = {"bomba": sol, "ates": sag, "yelpaze": goz, "lazer": goz}
	ayar = {"bomba": {"sayi": 3}, "ates": {"sayi": 4, "ara": 10, "hiz": 1},
		"yelpaze": {"adet": 7, "aci": 0.2, "v": 1.4, "tekrar": 2}, "lazer": {"alcak": false}}
	yagmur_attrs = 3
	sesi = "derin_inilti"
	saldiri_1 = ["kamci", "bomba", "dalga", "ates"]
	saldiri_2 = ["dalga", "kamci", "yelpaze", "lazer", "kamci"]
	if Ayar.zorluk == Ayar.ZOR:
		ayar.lazer.merge({"uyari": 74, "sure": 19}, true)
	else:
		ayar.lazer.merge({"uyari": 64, "sure": 21}, true)
		ayar.bomba.sayi = 2


func _kamci() -> void:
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
			hamle(Vector2(clampf(oyuncu_x() + 36.0, dunya.cam.x + 60.0, pos.x - 96.0), floor_y), {"gecer": true, "uyari": 34, "omur": 124,
				"kutu": Rect2(-6, -4, 12, 4), "adim": _kol_adim, "ciz": _kol_ciz})
			_kalan -= 1
			t = 86 if _kalan > 0 else 110


## Kolun yatıklığı: 0 dik, 1 sola yere serili.
func _kol_yat(h: Hamle) -> float:
	return pow(clampf((h.yas - 88) / 9.0, 0.0, 1.0), 2.0)


func _kol_boy(h: Hamle) -> float:
	return 88.0 * smoothstep(34.0, 52.0, h.yas) * (1.0 - smoothstep(110.0, 124.0, h.yas))


func _kol_adim(h: Hamle) -> void:
	var boy_ := _kol_boy(h)
	if h.yas == 34:
		dunya.yonlu_ses("su_fiskirma", h.global_position.x)
		Parcacik.duman(h.global_position, 3)
		dunya.salla(6 / 60.0)
	if h.yas == 97:
		dunya.ses("slam")
		dunya.salla(14 / 60.0)
		Parcacik.kivilcim(h.global_position + Vector2(-50, 0), Vector2.UP, 14, Color(0.6, 1.0, 0.95))
	if h.yas < 88:
		h.kutu_ver(Rect2(-6, -boy_, 12, maxf(4.0, boy_)))
	elif h.yas < 97:
		h.kutu_ver(Rect2(-60, -60, 60, 60))
	else:
		h.kutu_ver(Rect2(-boy_, -13, boy_ + 6.0, 13))


const DOKUNAC := preload("res://assets/hd/saldiri/dokunac.png")


## Çizim, sallanan omurga boyunca dilimlenir; vantuzlu yanı sola, yatınca yere bakar.
func _kol_ciz(h: Hamle) -> void:
	if h.yas < h.uyari:
		Hamle.iz(h, Vector2.ZERO, 26.0, float(h.yas) / h.uyari, Color(0.4, 1.0, 0.9))
		return
	h.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var boy_ := _kol_boy(h)
	var yat := _kol_yat(h)
	var p := Vector2(0, lerpf(4.0, -9.0, yat))
	var gen := 28.0 * minf(1.0, boy_ / 50.0)
	var once := PackedVector2Array()
	const N := 14
	for i in N + 1:
		var k := float(i) / N
		var yon := Vector2.from_angle(lerpf(-PI / 2.0 + sin(h.yas * 0.16 - k * 3.2) * 0.34 * k * (1.0 - yat), -PI + 0.05 - 0.4 * k * (1.0 - yat), yat))
		var kenar := PackedVector2Array([p + yon.orthogonal() * gen * 0.42, p - yon.orthogonal() * gen * 0.58])
		if i > 0 and boy_ > 4.0:
			h.draw_primitive(PackedVector2Array([once[0], once[1], kenar[1], kenar[0]]), PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]),
				PackedVector2Array([Vector2(0, 1.0 - k + 1.0 / N), Vector2(1, 1.0 - k + 1.0 / N), Vector2(1, 1.0 - k), Vector2(0, 1.0 - k)]), DOKUNAC)
		once = kenar
		p += yon * boy_ / N


func _dalga() -> void:
	match adim:
		0:
			_hazirlan(50, "dalga_kabar")
			_kalan = 2 if phase2() else 1
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.ses("dalga_kabar")
			hamle(Vector2(pos.x - 88.0, floor_y), {"gecer": true, "uyari": 16, "omur": 400, "kutu": Rect2(-15, -30, 34, 30),
				"adim": _dalga_adim, "ciz": _dalga_ciz})
			_kalan -= 1
			t = 118
			if _kalan <= 0:
				adim = 2
				t = 130
		2:
			t -= 1
			if t <= 0:
				_end_act()


func _dalga_adim(h: Hamle) -> void:
	h.position.x -= 2.1 * Ayar.mermi_ayari() * minf(1.0, h.yas / 24.0)
	if h.yas % 4 == 0:
		Parcacik.kivilcim(h.global_position + Vector2(-14, -28), Vector2(-1, -0.6), 2, Color(0.8, 1.0, 1.0))


func _dalga_ciz(h: Hamle) -> void:
	var k := minf(1.0, h.yas / 26.0) * (1.0 - h._son / 9.0)
	Hamle.buyuk(h, preload("res://assets/hd/saldiri/dalga.png"), Vector2(2, 3), Vector2(0.5, 1.0), Vector2(0.84 + 0.03 * sin(h.yas * 0.21), 0.84 * k * (1.0 + 0.05 * sin(h.yas * 0.17))))
