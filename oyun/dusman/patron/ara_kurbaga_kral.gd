## Mid-boss of level 14, "KURBAĞA KRAL" (frogman by Redshrike, Evert and
## Puffalotti, CC-BY): the oldest of the frogmen, crowned with coral. Leaps at
## you (shockwaves), charges with its trident. Its CROWN and its TRIDENT.
## 12.25: DİL (tongue lash: lie down or jump) and GAYZER (the trident strikes,
## water columns run along the floor: stand between them).
extends VeriPatronu


func _kur() -> void:
	boss_adi = "KURBAĞA KRAL"
	puan = 9000
	# v5.11: Stable Diffusion ile çizildi, bacak animasyonu araclar/grafik/sd/serit_yap.py
	# (yuruyen_serit); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/kurbaga_kral", 110, 1.0, Vector2(55, 109))
	add_child(serit)
	govde = Rect2(-48, -78, 96, 78)
	gorunur_kutu = Rect2(-31, -91, 62, 88)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	hiz = 1.5
	var tac: PatronParcasi = parca("TAÇ", 40, Rect2(39, 16, 22, 12), Vector2(49, 20))
	var zip: PatronParcasi = parca("ZIPKIN", 46, Rect2(76, 18, 14, 18), Vector2(83, 22))
	gerek = {"ates": zip, "yelpaze": tac}
	ayar = {"ates": {"sayi": 3, "ara": 8, "hiz": 2}, "yelpaze": {"adet": 5, "aci": 0.3, "v": 1.3, "tekrar": 2}}
	gerek["gayzer"] = zip
	sesi = "vrak"
	gezinti = 0.6
	saldiri_1 = ["dil", "sicra", "gayzer", "yelpaze"]
	saldiri_2 = ["gayzer", "dil", "sicra", "ates", "dil"]
	temas = {"hucum": [2], "sicra": [2]}


const KAFA := Vector2(48.5, 26.8)     # baş resminin (200, 200) noktası; 10 piksel = 1 birim
const DIL_YOL := preload("res://assets/hd/kurbaga_dil.png")
const KAFA_YOL := preload("res://assets/hd/kurbaga_kafa.png")
enum { SIS, VUR, DON }
var _dil_uzun := 0.0
var _dil_hedef := Vector2.ZERO
var _kafa: Sprite2D


func _agiz_yer() -> Vector2:
	return Vector2(46.5, 32.4) if adim == 2 and t < 39 else Vector2(52.5, 31.6)


func _agiz() -> Vector2:
	return nokta(_agiz_yer())


## 12.26: şişen boğaz -> fırlayan dil -> kıvrılarak dönüş (kurbaga_dil.py).
func _dil() -> void:
	match adim:
		0:
			_hazirlan(42, sesi)
			_kalan = 2 if phase2() else 1
			_dil_hedef = op(en_yakin_oyuncu())
			_dil_uzun = 0.0
			hamle(_agiz(), {"gecer": true, "uyari": 9999, "omur": 9999, "is_adi": "dil", "kutu": Rect2(0, -3, 2, 6), "adim": _dil_adim, "ciz": _dil_ciz})
		1:
			t -= 1
			if t > 14:       # son 14 karede nişan kilitlenir
				face_player()
				_dil_hedef = op(en_yakin_oyuncu())
			if t <= 0:
				_vurus()
				dunya.ses("scythe")
				adim = 2
				t = 0
		2:
			t += 1
			var boy_ := minf(215.0, _agiz().distance_to(_dil_hedef) + 24.0)
			if t <= 38:
				_dil_uzun = minf(boy_, _dil_uzun + 8.5)
			else:
				_dil_uzun = maxf(0.0, _dil_uzun - 6.5)
				if _dil_uzun <= 0.0:
					_kalan -= 1
					adim = 3
					t = 16
		3:
			t -= 1
			if t % 5 == 0:
				Parcacik.duman(_agiz() + Vector2(0, -4), 1, Color(0.85, 0.94, 1.0, 0.45))
			if t <= 0:
				if _kalan > 0:
					_hazirlan(26, sesi)
					return
				_end_act()


func _dil_adim(h: Hamle) -> void:
	h.global_position = _agiz()
	h.rotation = (_dil_hedef - h.global_position).angle()
	h.kutu_ver(Rect2(0, -4, maxf(2.0, _dil_uzun), 8))
	if adim == 2 and t <= 1 or adim != 2 or t == 39:
		h.acik(adim == 2 and t < 39)      # dönen dil vurmaz
	if adim == 2 and t < 26 and t % 3 == 0:
		Parcacik.kivilcim(h.to_global(Vector2(_dil_uzun, 0)), Vector2.from_angle(h.rotation + PI), 2, Color(0.8, 0.97, 1.0))
	_kafa_goster(-1 if h._son > 0 else SIS if adim <= 1 else VUR if adim == 2 and t < 39 else DON)


func _kafa_goster(kare: int) -> void:
	if not is_instance_valid(_kafa):
		_kafa = Sprite2D.new()
		_kafa.texture = KAFA_YOL
		_kafa.hframes = 3
		_kafa.centered = false
		_kafa.offset = Vector2(-200, -200)
		_kafa.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_kafa.material = CanvasItemMaterial.new()
		_kafa.flip_h = true
		_kafa.position = KAFA
		(serit as IskeletSerit).kemige_tak("bas", _kafa)
	_kafa.visible = kare >= 0
	if not _kafa.visible:
		return
	_kafa.frame = kare
	_kafa.scale = Vector2(0.1, 0.1) * (1.0 + (0.025 * sin(t * 0.6) if kare == SIS else 0.0))


func _dil_ciz(h: Hamle) -> void:
	if adim <= 1:
		_dil_uyari(h)
		return
	if adim != 2:
		return
	var n := 18
	var hat := PackedVector2Array()
	var donus := clampf((t - 38) / 14.0, 0.0, 1.0)
	# Kök, o anda çizilen ağza bağlıdır (gövde pozu fizik adımları arasında da ilerler).
	var kok := h.to_local((serit as IskeletSerit).kemik_yeri("bas", _agiz_yer()))
	for i in n + 1:
		var k := float(i) / n
		hat.append(Vector2(_dil_uzun * k, sin(k * 9.0 - t * 0.7) * 1.6 * sin(k * PI) + donus * sin(k * TAU * 0.95 + t * 0.12) * minf(16.0, _dil_uzun * 0.16) * k) + kok * lerpf(1.0, (1.0 - k) * (1.0 - k), minf(1.0, _dil_uzun / 70.0)))
	# Uç (resmin sağ üçte biri) boyunu korur, gövde uzar.
	const UC := 32.0
	var yan := PackedVector2Array()
	var u := PackedFloat32Array()
	for i in n + 1:
		yan.append((hat[mini(i + 1, n)] - hat[maxi(i - 1, 0)]).normalized().orthogonal() * -10.5 if _dil_uzun > 1.0 else Vector2(0, -10.5))
		var kalan_ := _dil_uzun * (1.0 - float(i) / n)
		u.append(1.0 - 0.36 * kalan_ / UC if kalan_ < UC else 0.05 + 0.59 * (_dil_uzun - kalan_) / maxf(1.0, _dil_uzun - UC))
	# Dil sola giderken resim ters dönmesin: ışık hep üstten.
	var ust := 1.0 if cos(h.rotation) < 0.0 else 0.0
	for i in n:
		h.draw_primitive(PackedVector2Array([hat[i] - yan[i], hat[i + 1] - yan[i + 1], hat[i + 1] + yan[i + 1], hat[i] + yan[i]]), PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]),
			PackedVector2Array([Vector2(u[i], ust), Vector2(u[i + 1], ust), Vector2(u[i + 1], 1.0 - ust), Vector2(u[i], 1.0 - ust)]), DIL_YOL)


## Ağızdan hedefe açılan kırmızı koni, ilerleyen yaylar ve ağızda çakan kıvılcımlar.
func _dil_uyari(h: Hamle) -> void:
	var kilit := t <= 14
	var c := Color(1.0, 0.22, 0.16)
	var a := 0.42 if kilit else 0.26
	var aci := 0.11 if kilit else 0.2
	var uz := 215.0
	h.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(-aci) * uz, Vector2.from_angle(aci) * uz]), PackedColorArray([Color(c, a), Color(c, a * 0.35), Color(c, a * 0.35)]))
	for s in [-1.0, 1.0]:
		h.draw_line(Vector2.ZERO, Vector2.from_angle(aci * s) * uz, Color(1.0, 0.45, 0.35, a + 0.25), 1.2, true)
	for i in 3:
		var r_ := fposmod(h.yas * 2.6 + i * 60.0, 180.0) + 20.0
		h.draw_arc(Vector2.ZERO, r_, -aci, aci, 12, Color(1.0, 0.5, 0.4, a * 1.4 * (1.0 - r_ / 215.0)), 1.4, true)
	for i in 3:
		var kir := PackedVector2Array()
		var y := Vector2.from_angle(-1.1 + i * 1.1 + PI) * -9.0
		for j in 5:
			kir.append(y * (1.0 + j * 0.35) + Vector2(0, ((i * 37 + j * 23 + h.yas / 4 * 13) % 11 - 5) * 0.9))
		h.draw_polyline(kir, Color(0.85, 0.3, 1.0, 0.5), 2.6, true)
		h.draw_polyline(kir, Color(1.0, 0.8, 1.0), 1.0, true)


func _gayzer() -> void:
	match adim:
		0:
			_hazirlan(40, sesi)
		1:
			t -= 1
			if t > 0:
				return
			_vurus()
			dunya.salla(10 / 60.0)
			dunya.ses("slam")
			_su_dizisi(0.0)
			adim = 2
			t = 60
			_tekrar = int(phase2())
		2:
			t -= 1
			if t <= 0:
				if _tekrar > 0:       # ikinci dizi ilkinin aralarından çıkar
					_tekrar = 0
					_vurus()
					dunya.ses("slam")
					_su_dizisi(23.0)
					t = 60
					return
				_end_act()


func _su_dizisi(kay: float) -> void:
	var yon := -1.0 if facing_left else 1.0
	var son: float = dunya.cam.x if facing_left else dunya.cam.x + Dunya.VIEW.x
	var n := mini(9, int(absf(son - pos.x) / 46.0))
	for i in n:
		var sira := i if varyant != 1 else n - 1 - i      # biçim 1: uzaktan patrona doğru
		hamle(Vector2(pos.x + yon * (40.0 + kay + i * 46.0), floor_y), {"gecer": true, "uyari": 34 + sira * 8, "omur": 54 + sira * 8,
			"kutu": Rect2(-8, -78, 16, 78), "adim": _su_adim, "ciz": _su_ciz})


func _su_adim(h: Hamle) -> void:
	if h.yas == h.uyari:
		dunya.yonlu_ses("su_fiskirma", h.global_position.x)
		Parcacik.kivilcim(h.global_position, Vector2.UP, 8, Color(0.7, 0.95, 1.0))


func _su_ciz(h: Hamle) -> void:
	if h.yas < h.uyari:
		Hamle.iz(h, Vector2.ZERO, 20.0, float(h.yas) / h.uyari, Color(0.45, 0.9, 1.0))
		return
	var k := minf(1.0, (h.yas - h.uyari + 1) / 5.0) * (1.0 - h._son / 9.0)
	if k < 0.05:
		return
	var boy_ := 80.0 * k
	for kat in [[9.5, Color("0c3f7c")], [8.2, Color("2583cf")], [4.6, Color("56b9ee")], [1.5, Color("d9f8ff")]]:
		var sol := PackedVector2Array()
		var sag := PackedVector2Array()
		for i in 9:
			var y := -boy_ * i / 8.0
			var gen: float = maxf(0.4, kat[0] * (1.0 - 0.35 * i / 8.0) + 1.4 * sin(i * 1.7 - h.yas * 0.9 + kat[0]))
			sol.append(Vector2(-gen, y))
			sag.insert(0, Vector2(gen, y))
		h.draw_colored_polygon(sol + sag, kat[1])
	for i in 5:
		var a := h.yas * 0.35 + i * 1.3
		var p := Vector2(sin(a) * 9.0, -boy_ - 3.0 * absf(cos(a)))
		CizHD.bulut(h, p, 7.0 * k + 0.6, Color(0.8, 0.96, 1.0, 0.9))
