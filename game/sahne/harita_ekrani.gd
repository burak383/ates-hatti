## World map between levels (v2.0): the way so far drawn on the tactical
## map (assets/hikaye/harita.png), then the line to the next target grows
## dot by dot with a marker running along it; the target blinks and the
## mission is written under the map. Jump / fire / START: on (after a
## moment). Emits `bitti`.
class_name HaritaEkrani
extends Node2D

signal bitti

const UZAT := 70          # frames the new line takes to grow

## HD haritalar (araclar/grafik/hd_oto/v1221/harita1.jpg, harita2.jpg). Kamyon çizilen yolu, tekne suyu izler.
## 1. perde: 1 sınır çayırı, 2 fabrika, 3 magma, 4 yıkık kule, 5 buzul vadisi, 6 rafineri, 7 bataklık, 8 bataklık nehri,
## 9 köprü, 10 fırlatma rampası, 11 uzay penceresi.
const YER1 := {1: Vector2(150, 96), 2: Vector2(98, 113), 3: Vector2(112, 190), 4: Vector2(257, 88),
	5: Vector2(176, 62), 6: Vector2(330, 187), 7: Vector2(305, 128), 8: Vector2(316, 95),
	9: Vector2(362, 141), 10: Vector2(392, 124), 11: Vector2(400, 30)}
const ROTA1 := {
	1: [Vector2(140, 91), Vector2(110, 90), Vector2(80, 98), Vector2(57, 107), Vector2(62, 120)],
	2: [Vector2(118, 130), Vector2(126, 139), Vector2(112, 151), Vector2(119, 161), Vector2(148, 163), Vector2(157, 168),
		Vector2(150, 176), Vector2(151, 183), Vector2(137, 189)],
	4: [Vector2(248, 108), Vector2(232, 118), Vector2(218, 124), Vector2(219, 135), Vector2(198, 137), Vector2(184, 131),
		Vector2(178, 117), Vector2(169, 101), Vector2(166, 86), Vector2(171, 73)],
	5: [Vector2(171, 73), Vector2(166, 86), Vector2(169, 101), Vector2(178, 117), Vector2(184, 131), Vector2(198, 137),
		Vector2(222, 138), Vector2(236, 148), Vector2(231, 155), Vector2(250, 163), Vector2(270, 166), Vector2(265, 178),
		Vector2(282, 187), Vector2(289, 198), Vector2(310, 202)],
	6: [Vector2(310, 202), Vector2(289, 198), Vector2(282, 187), Vector2(265, 178), Vector2(270, 166), Vector2(292, 160)],
	7: [Vector2(313, 122), Vector2(324, 118), Vector2(335, 112), Vector2(326, 106), Vector2(315, 101)],
	8: [Vector2(315, 101), Vector2(326, 106), Vector2(335, 112), Vector2(324, 118), Vector2(315, 123), Vector2(331, 128),
		Vector2(349, 131)]}
## 2. perdenin HD haritası: 11 karlı kasaba (dönüş), 12 yanardağ, 13 büyük şehir,
## 14 nehir kavşağı, 15 boğaz, 16 kayalık kıyı, 17 orman, 18 çöl kalıntısı, 19 liman kalesi, 20 uydu, 21 kızıl gezegen.
const YER2 := {11: Vector2(85, 39), 12: Vector2(62, 109), 13: Vector2(216, 122), 14: Vector2(241, 147),
	15: Vector2(314, 97), 16: Vector2(331, 67), 17: Vector2(183, 101), 18: Vector2(133, 171),
	19: Vector2(360, 184), 20: Vector2(405, 20), 21: Vector2(389, 35)}
const ROTA2 := {
	12: [Vector2(74, 102), Vector2(97, 109), Vector2(106, 120), Vector2(124, 125), Vector2(145, 133), Vector2(165, 131),
		Vector2(184, 139), Vector2(203, 133)],
	13: [Vector2(229, 131), Vector2(233, 142)],
	14: [Vector2(248, 144), Vector2(261, 141), Vector2(266, 132), Vector2(284, 127), Vector2(290, 119), Vector2(304, 108)],
	15: [Vector2(325, 88), Vector2(332, 77)],
	17: [Vector2(187, 120), Vector2(184, 139), Vector2(165, 143), Vector2(150, 153), Vector2(140, 164)]}

## 3. perde, Öteki Dünya: 2. haritanın aynası (araclar/grafik/hd_oto/perde3.py harita). Yerin üstünde bölümün madalyonu durur.
const YER3 := {22: Vector2(366, 46), 23: Vector2(239, 107), 24: Vector2(169, 140), 25: Vector2(296, 158), 26: Vector2(66, 176),
	27: Vector2(118, 58)}
const ROTA3 := {
	22: [Vector2(357, 60), Vector2(345, 52), Vector2(318, 54), Vector2(290, 62), Vector2(262, 52), Vector2(236, 58), Vector2(234, 82)],
	23: [Vector2(226, 118), Vector2(208, 124), Vector2(192, 128)],
	24: [Vector2(188, 148), Vector2(214, 150), Vector2(238, 158), Vector2(262, 168), Vector2(280, 172)],
	25: [Vector2(276, 178), Vector2(248, 186), Vector2(214, 180), Vector2(180, 176), Vector2(146, 182), Vector2(110, 180)],
	26: [Vector2(74, 150), Vector2(92, 122), Vector2(104, 92)]}


## `perde`: 1, 2, 3 (Hikaye.perde).
static func yer_tablosu(perde: int) -> Dictionary:
	return [YER1, YER2, YER3][perde - 1]


static func rota(perde: int) -> Dictionary:
	return [ROTA1, ROTA2, ROTA3][perde - 1]


## n -> n+1 yolunun noktaları (başlangıç, ara noktalar, varış); ara nokta yoksa [a, b].
static func yol(n: int, perde: int) -> Array:
	var y := yer_tablosu(perde)
	return [y[n]] + rota(perde).get(n, []) + [y[n + 1]]


static func yol_boy(pts: Array) -> float:
	var d := 0.0
	for i in pts.size() - 1:
		d += (pts[i] as Vector2).distance_to(pts[i + 1])
	return d


static func yol_nokta(pts: Array, d: float) -> Vector2:
	for i in pts.size() - 1:
		var l: float = (pts[i] as Vector2).distance_to(pts[i + 1])
		if d <= l or i == pts.size() - 2:
			return (pts[i] as Vector2).lerp(pts[i + 1], clampf(d / maxf(l, 0.001), 0.0, 1.0))
		d -= l
	return pts[0]


## Bir yolun hedef işareti nabzı: Erisim.sakin() açıkken sabit.
static func nabiz(t: int) -> float:
	return 0.0 if Erisim.sakin() else sin(t * 0.07)

var input_source: Callable
var hedef := 1            # the level about to be played
var _t := 0
var _onceki := 0
var _bitti := false
var ad: Yazi
var gorev: Yazi
var ust: Yazi
var cizim: Node2D


## Perdenin haritası; HD görünümde 3200 piksellik çizim (araclar/grafik/hd_oto/harita.py).
static func doku(perde: int) -> Texture2D:
	return load("res://assets/hd/harita%d.jpg" % perde)


func _ready() -> void:
	var s := Sprite2D.new()
	s.centered = false
	s.texture = doku(Hikaye.perde(hedef))
	s.scale = Vector2(426, 240) / s.texture.get_size()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(s)
	cizim = Cizim.new()
	cizim.ekran = self
	add_child(cizim)
	ust = _yazi(Vector2(8, 5), "TAKTİK HARİTA", Color("9fd27a"))
	ad = _yazi(Vector2(213, 200), "", Color("ffc868"))
	ad.boyut = Yazi.BUYUK
	ad.hiza = Yazi.Hiza.ORTA
	gorev = _yazi(Vector2(213, 222), "", Color("e8e0f4"))
	gorev.hiza = Yazi.Hiza.ORTA
	Ses.song("harita")


func _yazi(p: Vector2, t: String, c: Color) -> Yazi:
	var y := Yazi.new()
	y.position = p
	y.text = t
	y.color = c
	add_child(y)
	return y


## How far along the new line is (0..1).
func ilerleme() -> float:
	return clampf((_t - 20.0) / UZAT, 0.0, 1.0)


func _physics_process(_delta: float) -> void:
	if _bitti:
		return
	_t += 1
	cizim.queue_redraw()
	var u := ilerleme()
	if u >= 1.0:
		ad.text = "BÖLÜM %d · %s" % [hedef, Hikaye.bolum_adi(hedef)]
		var g := Dil.cevir("GÖREV: " + Hikaye.gorev(hedef))      # önce çevir, sonra harf harf yaz
		var n := mini(g.length(), int((_t - 20 - UZAT) * 1.2))
		gorev.text = Yazi.ilk(g, n)
	if _t == 20 + UZAT:
		Ses.play("checkpoint")
	var inp: int = input_source.call() if input_source.is_valid() else 0
	var basildi := inp & ~_onceki
	_onceki = inp
	if basildi & Girdi.START:      # ATLA
		_bitir()
		return
	if basildi & (Girdi.ZIPLA | Girdi.ATES):
		if u < 1.0:
			_t = 20 + UZAT
		elif _t > 30 + UZAT:
			_bitir()
	if _t > 20 + UZAT + 480:
		_bitir()


func _bitir() -> void:
	if _bitti:
		return
	_bitti = true
	bitti.emit()


class Cizim extends Node2D:
	var ekran: HaritaEkrani

	func _draw() -> void:
		_golge(28.0, 0.0)          # yazıların altı koyulaşır
		_golge(176.0, 240.0)
		var h := ekran.hedef
		var t := ekran._t
		var perde := Hikaye.perde(h)
		var Y: Dictionary = HaritaEkrani.yer_tablosu(perde)
		# v3.5: each stage draws its own route
		var bas := Hikaye.perde_bas(perde)
		var bit := Hikaye.perde_son(perde)
		var son := h == bit
		# the way so far (v5.46, 1st act: dashed, along the real route)
		for n in range(bas, h - 1):
			_yol_cizgi(HaritaEkrani.yol(n, perde), 1.0, Color("f2ead8"), true)
		# the new line, growing
		if h > bas:
			var renk := Color("ff5a4a") if son else Color("ffd66e")
			var pts: Array = HaritaEkrani.yol(h - 1, perde)
			var u := ekran.ilerleme()
			_yol_cizgi(pts, u, renk, true)
			if u < 1.0:
				var p := HaritaEkrani.yol_nokta(pts, HaritaEkrani.yol_boy(pts) * u)
				_isaret(p, renk, 1)
		# places done
		for n in range(bas, h):
			_isaret(Y[n], Color("8ad06a"), 2)
		# the target
		var hp: Vector2 = Y[h]
		# Aktif bölge için kaç etap kaldığını gösteren bölümlü gösterge.
		for i in range(bas, bit + 1):
			var cx := 213 + roundi((i - (bas + bit) * 0.5) * 9.0)
			var c := Color("62e2ce") if i<h else (Color("ffcb57") if i==h else Color("404660"))
			draw_rect(Rect2(cx-1,33,9,5),Color("0e1020"))
			draw_rect(Rect2(cx,34,6,3),c)
		if not Erisim.sakin():
			var aci := t*0.032
			for i in 5:
				var v := Vector2.from_angle(aci-i*0.08)
				draw_line(hp+v*10,hp+v*24,Color(0.36,1,0.85,0.65-i*0.11))
			draw_arc(hp,24,0,TAU,40,Color("70ffe84c"),1)
			var uc := hp + Vector2.from_angle(aci)*24
			draw_circle(uc, 1.5, Color("acffec"), true, -1.0, true)
		if ekran.ilerleme() >= 1.0 or h == bas:
			var c := Color("ff3a2a") if son else Color("ffd66e")
			if perde == 1:
				# v5.46: gentle pulse (no pulse with Erisim.sakin()), no blinking
				var nb := HaritaEkrani.nabiz(t)
				_isaret(hp, c, 3)
				var r := 9.0 + 1.5 * nb
				var cc := c
				cc.a = 0.75 + 0.2 * nb
				draw_arc(hp, r, 0, TAU, 28, Color("05030a"), 3.0)
				draw_arc(hp, r, 0, TAU, 28, cc, 1.0)
			else:
				var yanip := Erisim.bit(t, 3) == 0
				_isaret(hp, c if yanip else Color("ffffff"), 3)
				var r := float((t * 2) % 40) / 2.0 + 4.0
				var cc := c
				cc.a = clampf(1.0 - (r - 4.0) / 20.0, 0.0, 1.0)
				draw_arc(hp, r, 0, TAU, 24, cc, 1.0)

	func _golge(bas: float, son: float) -> void:
		var koyu := Color(0.02, 0.02, 0.06, 0.8)
		draw_polygon([Vector2(0, bas), Vector2(426, bas), Vector2(426, son), Vector2(0, son)],
			[Color(koyu, 0.0), Color(koyu, 0.0), koyu, koyu])

	func _isaret(p: Vector2, c: Color, r: int) -> void:
		CizHD.pul(self, p, r + 1.6, c)

	func _yol_cizgi(pts: Array, u: float, c: Color, kesik: bool) -> void:
		var d := HaritaEkrani.yol_boy(pts)
		var n := int(d * u)
		for pass_i in 2:
			for i in range(0, n, 6 if kesik else 3):
				draw_line(HaritaEkrani.yol_nokta(pts, float(i)), HaritaEkrani.yol_nokta(pts, minf(i + 3.2, d * u)), Color("05030a") if pass_i == 0 else c, 2.6 if pass_i == 0 else 1.2, true)
