## 13.1: çizilmiş yardımcı dron (araclar/grafik/hd_oto/dron.py). Atlas 6x2 hücre: üst satır uçuş, alt satır saldırı.
## Yalnız görünüştür: mermi her gövdede aynı yerden, aynı hız ve hasarla çıkar.
## 13.4: dron düşman yendikçe seviye atlar (Ayar.dron_tecrube): büyür, ışıklanır. Güç eklemez.
class_name DronGovde
extends Sprite2D

const HUCRE := Vector2(300, 280)
const BOY := 0.104          # atlas pikseli -> oyun birimi (gövde yaklaşık 26 birim)
const SURE := 14            # saldırı pozu, fizik karesi
## Seviyenin istediği yenilen düşman sayısı ve gövdenin büyüklüğü
const TECRUBE := [0, 40, 120, 300, 600]
const BUYUME := [1.0, 1.08, 1.16, 1.25, 1.36]
## Gövde -> mermi hücresi, mermi boyu, iz rengi, namlu (gövdenin ortasına göre, sağa bakarken), kare hızı
const TUR := {
	"gv_gozcu": [0, 0.075, Color("5fe6ff"), Vector2(11, 8), 2],
	"gv_sahin": [1, 0.08, Color("b9d2f2"), Vector2(12, 2), 5],
	"gv_ari": [2, 0.07, Color("ffd95e"), Vector2(11, 7), 1],
	"gv_kure": [3, 0.075, Color("48f0e0"), Vector2(6, 0), 6],
	"gv_ejder": [4, 0.085, Color("6dff5c"), Vector2(13, 0), 6],
	"gv_ufo": [5, 0.075, Color("b6ff4a"), Vector2(1, 8), 5],
}

var kimlik := "gv_gozcu"
var saldiri := 0            # kalan saldırı karesi
var _yon := 0.0             # atış açısı (bakılan yöne göre)
var seviye := 1:
	set(yeni):
		seviye = clampi(yeni, 1, TECRUBE.size())
		scale = Vector2.ONE * BOY * BUYUME[seviye - 1]
var _isik: Isik


## Gövdenin yendiği düşmana göre seviyesi (1-5).
static func seviye_bul(k: String) -> int:
	var n := int(Ayar.dron_tecrube.get(k, 0))
	return TECRUBE.filter(func(e: int) -> bool: return n >= e).size()


func _init(k := "gv_gozcu", ton := Color.TRANSPARENT, seviye_ := 1) -> void:
	kimlik = k
	texture = load("res://assets/hd/dron/%s.webp" % k.substr(3))
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hframes = 6
	vframes = 2
	seviye = seviye_
	if ton.a > 0.0:
		material = Gorunum.ton_malzeme(ton, 0.5)
	_isik = Isik.new()
	_isik.scale = Vector2.ONE / BOY
	_isik.show_behind_parent = true
	_isik.renk = ton if ton.a > 0.0 else TUR[k][2]
	add_child(_isik)


## `sola` bakarken `yon` doğrultusunda saldırı pozunu başlatır.
func ates(yon: Vector2, sola: bool) -> void:
	saldiri = SURE
	_yon = clampf(Vector2(-yon.x if sola else yon.x, yon.y).angle(), -0.6, 0.6)


func namlu(sola: bool) -> Vector2:
	var n: Vector2 = TUR[kimlik][3]
	return Vector2(-n.x if sola else n.x, n.y) * BUYUME[seviye - 1]


## Bir fizik karesi: kanat/pervane karesi ve gövdeye özgü saldırı hareketi.
func adim(t: int, sola: bool) -> void:
	var hizi: int = TUR[kimlik][4] * (3 if Erisim.yumusak() else 1)
	frame = t / hizi % 6 + (6 if saldiri > 0 else 0)
	flip_h = sola
	var yer := Vector2.ZERO
	var aci := 0.0
	var olcek := 1.0
	if saldiri > 0:
		saldiri -= 1
		var g := sin(PI * saldiri / SURE)
		var vur := saldiri / float(SURE)
		aci = _yon * g
		match kimlik:
			"gv_gozcu":                      # namlu geri teper
				yer.x = -3.5 * vur
				aci -= 0.12 * vur
			"gv_sahin":                      # öne atılır
				yer = Vector2(8, 2) * g
			"gv_ari":                        # iğneyi batırır
				yer.x = 5.0 * g
				aci += 0.35 * g
			"gv_kure":                       # şişer
				olcek = 1.0 + 0.16 * vur
			"gv_ejder":                      # başını uzatır
				yer.x = 4.0 * g
				aci += 0.1 * g
			"gv_ufo":                        # öne yatar
				aci += 0.24 * g
	position = Vector2(-yer.x if sola else yer.x, yer.y)
	rotation = -aci if sola else aci
	scale = Vector2.ONE * BOY * BUYUME[seviye - 1] * olcek
	_isik.visible = seviye > 1
	if seviye > 1:
		_isik.t = t
		_isik.seviye = seviye
		_isik.sola = sola
		_isik.queue_redraw()


## Bu gövdenin mermi resmi.
static func mermi(k: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/hd/dron/mermi.webp")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.hframes = 6
	s.frame = TUR[k][0]
	s.scale = Vector2.ONE * TUR[k][1]
	return s


## Seviye ışıkları: 2 hale, 3 arkada iz, 4 dönen kıvılcımlar, 5 altın halka.
class Isik extends Node2D:
	var t := 0
	var seviye := 1
	var sola := false
	var renk := Color.WHITE

	func _draw() -> void:
		var a := t * (0.03 if Erisim.yumusak() else 0.07)
		var c := Color("ffd45a") if seviye == 5 else renk
		CizHD.bulut(self, Vector2.ZERO, 13.0 + seviye + sin(a), Color(c, 0.16 + 0.05 * seviye))
		if seviye >= 3:      # dalgalanan iz
			for i in 7:
				var k := 1.0 - i / 7.0
				CizHD.bulut(self, Vector2((1.0 if sola else -1.0) * (9.0 + i * 3.6), 2.0 + sin(a * 2.0 - i * 0.8) * 0.4 * i), 1.5 + 4.0 * k, Color(c, 0.75 * k))
		var elips := Vector2(19.0, 6.5) if seviye == 5 else Vector2(17.0, 11.0)
		if seviye == 5:
			var halka := PackedVector2Array()
			for i in 41:
				halka.append(Vector2.from_angle(TAU * i / 40.0) * elips)
			HudHD.cizgi(self, halka, Color(c, 0.3), 2.6)
			HudHD.cizgi(self, halka, Color("fff0b8", 0.9), 0.8)
		if seviye >= 4:
			for i in seviye - 2:
				var p := Vector2.from_angle(a + TAU * i / (seviye - 2)) * elips
				CizHD.bulut(self, p, 4.0, Color(c, 0.9))
				HudHD.daire(self, p, 0.9, Color.WHITE)
