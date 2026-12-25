## 12.51: 3. perdenin "uyanmış" patronları. Eski patronun gövdesi yeni ad, renk ve canla gelir; betikleri (ara_uy_*, boss_uy_*)
## eski patronu genişletir ve iki patronun saldırısını birleştiren bir saldırı ekler. Buradakiler ortak parçalardır.
class_name Uyanis
extends RefCounted


## `cizim`: kendi çizimi (assets/hd/poz/<cizim>); o zaman gövde boyanmaz (govde saydam verilir).
## `govde`: yeni gövde rengi (a: karışım payı), `isik`: gözlerin, çekirdeğin ve ışıkların rengi, `can`: parçaların can katı.
static func uyandir(b, ad: String, govde: Color, isik: Color, can: float, cizim := "") -> void:
	b.boss_adi = ad
	b.puan = roundi(b.puan * 1.5)
	if b.serit is IskeletSerit:
		b.serit.boya = govde
		b.serit.boya_isik = isik
		b.serit.cizim_adi = cizim
	for pp in b.parcalar:
		pp.max_hp = maxi(3, roundi(pp.max_hp * can))
		pp.hp = pp.max_hp


## Yukarıdan inen nesne: `uyari` kare zeminde iz, sonra düşüş.
static func dusur(b, x: float, resim: int, boy: float, uyari: int, ton := Color(1.0, 0.45, 0.25)) -> Hamle:
	return b.hamle(Vector2(b.ekranda_x(x), b.dunya.cam.y - 12.0), {"resim": resim, "boy": boy, "r": boy * 0.28, "yonlu": true, "uyari": uyari,
		"omur": uyari + 240, "adim": _dusur_adim, "ciz": _dusur_ciz.bind(b.floor_y, ton), "bitis": _kiril.bind(ton)})


static func _dusur_adim(h: Hamle) -> void:
	if h.yas == h.uyari:
		h.v.y = 2.0
		h.g = 0.12


static func _dusur_ciz(h: Hamle, zemin: float, ton: Color) -> void:
	var yer := zemin - h.global_position.y
	if h._son == 0 and yer > 6.0:
		Hamle.iz(h, Vector2(0, yer), h.boy + 4.0, clampf(float(h.yas) / h.uyari, 0.0, 1.0), ton)
	if h.v.y > 0.0:
		Hamle.goster(h, h.resim, h.ofset, h.boy * (1.0 + 0.05 * h._son), h.aci, Color(1, 1, 1, 1.0 - float(h._son) / Hamle.SONME))


static func _kiril(h: Hamle, ton: Color) -> void:
	h.dunya.yonlu_ses("punch", h.global_position.x)
	Parcacik.kivilcim(h.global_position, Vector2.UP, 9, ton.lightened(0.4))
	Parcacik.duman(h.global_position, 1)


## a'dan c'ye ışın: önce ince çizgi haber verir, `uyari` karede yanar.
static func isin(b, a: Vector2, c: Vector2, uyari: int, sure: int, kal: float, renk: Color) -> Hamle:
	return b.hamle(a, {"gecer": true, "uyari": uyari, "omur": uyari + sure, "adim": _isin_adim.bind(a, c, kal, renk)})


## Tavandan zemine inen ışın.
static func direk(b, x: float, uyari: int, renk: Color, kal := 9.0, sure := 14) -> Hamle:
	return isin(b, Vector2(x, b.dunya.cam.y - 8.0), Vector2(x, b.floor_y), uyari, sure, kal, renk)


static func _isin_adim(h: Hamle, a: Vector2, c: Vector2, kal: float, renk: Color) -> void:
	h.isin(a, c, 1.0 if h.yas < h.uyari else kal, renk)
	h._isin.visible = h.yas >= h.uyari or h.yas < h.uyari - 14 or Erisim.bit(h.yas, 2) == 0
	if h.yas == h.uyari:
		h.dunya.yonlu_ses("fire_3", c.x)
		HDIsik.parla(c, renk, 1.6, 12, 1.0)
		Parcacik.kivilcim(c, Vector2.UP, 5, renk.lightened(0.4))


## Oyuncuyu kendine çeken karadelik. `sure` kare yaşar; itişi hamle.gd `itme` üstünden rüzgâr gibi işler.
static func delik(b, yer: Vector2, sure: int, guc := 36.0) -> Hamle:
	return b.hamle(yer, {"gecer": true, "omur": sure, "r": 10.0, "ciz": _delik_ciz, "bitis": _delik_kapan,
		"itme": func(x: float) -> float: return clampf((yer.x - x) / 40.0, -1.0, 1.0) * guc})


static func _delik_ciz(h: Hamle) -> void:
	var k := minf(1.0, h.yas / 50.0) * (1.0 - h._son / 9.0)
	CizHD.bulut(h, Vector2.ZERO, 56.0 * k, Color(0.2, 0.5, 0.75, 0.4))
	Hamle.buyuk(h, preload("res://assets/hd/saldiri/karadelik.png"), Vector2.ZERO, Vector2(0.49, 0.495), Vector2.ONE * k * (0.95 + 0.04 * sin(h.yas * 0.2)),
		Color(0.7, 1.0, 1.1), h.yas * 0.07)


static func _delik_kapan(h: Hamle) -> void:
	h.dunya.ses("explosion")
	h.dunya.salla(8 / 60.0)
	HDIsik.parla(h.global_position, Color(0.4, 0.9, 1.0), 2.4, 14, 1.3)


## Yerde bekleyen, bir süre yakan leke ya da diken.
static func leke(b, x: float, resim: int, boy: float, sure: int) -> Hamle:
	return b.hamle(Vector2(x, b.floor_y), {"resim": resim, "boy": boy, "ofset": Vector2(0, -boy * 0.36), "gecer": true, "uyari": 12, "omur": sure,
		"kutu": Rect2(-boy * 0.3, -boy * 0.5, boy * 0.6, boy * 0.5)})
