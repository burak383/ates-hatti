## 12.36: kendi kendine oynayan kısa gösteri: kahraman bir hareketi baştan sona gösterir.
## Eğitimin sektirme görevinde ve HAZIRLIK sayfasında (kahramanın özel atışı) kullanılır.
class_name Tanitim
extends Control

const ZEMIN := 6.0                 # ayak çizgisinin alttan payı
const SURE := {"sektir": 130, "ozel": 200, "zafer": ZaferPozu.SURE + 24, "iz": 90, "dron": 120}
## Özel atışın gösterisi: [renk, mermi sayısı, yelpaze (radyan; 0 = halka)]
const OZEL := {"komando": ["66e0ff", 5, 0.09], "hayalet": ["7dfff0", 1, 0.24], "muhendis": ["ffb040", 4, 0.20], "mavi": ["5ab4ff", 7, 0.12],
	"kamuflaj": ["a6e052", 4, 0.34], "mor": ["c88cff", 8, 0.0], "oncu07": ["ff9340", 3, 0.26], "kizil": ["ff5a3c", 10, 0.0]}

var sahne := "ozel"
var kim := "komando"
var ton := Color(0, 0, 0, 0)       # mağazadaki mermi, atılma izi ya da dron rengi
var takim := false                 # paket: mermiler de aynı renkte
var t := 0.0
var zaferli := false               # özel atıştan sonra zafer pozu da gösterilir
var _asker := Sprite2D.new()
var _zafer: Array = []              # [kahramanın HD çizimi, ZaferPozu]
var _golgeler: Array[Sprite2D] = []
var _dron: Node2D
var silah := Gorunum.takili("s")
var _kare := 0.0
var _adim := 0
var govde := "gv_gozcu"
var buyuk: DronGovde                # vitrindeki büyük dron, küçüğüyle birlikte oynar


func _init(ad: String, r: Rect2) -> void:
	sahne = ad
	position = r.position
	size = r.size
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_asker)
	_asker.show_behind_parent = true


func _ready() -> void:
	if sahne == "iz":
		for i in 4:
			_golgeler.append(golge(self, Vector2.ZERO, 34.0, i, ton))
		move_child(_asker, -1)
	elif sahne == "dron":
		_dron = dron(self, Vector2.ZERO, 1.0, ton, govde)


## 13.5: özel atıştan sonra zafer pozu oynar. Pozun birimi oyununkidir, burada küçültülür.
func _zafer_adim(acik: bool) -> void:
	if acik and _zafer.is_empty():
		var kok := Node2D.new()
		kok.scale = Vector2.ONE * 34.0 / 49.0
		add_child(kok)
		_zafer = [preload("res://oyun/oyuncu/hd_komando.gd").new(), ZaferPozu.new()]
		for n: Node2D in _zafer:
			kok.add_child(n)
	if not _zafer.is_empty():
		_zafer[0].get_parent().visible = acik
	_asker.visible = not acik
	if acik:
		_zafer[0].get_parent().position = Vector2(size.x * 0.5, size.y - ZEMIN)
		_zafer[0].giy(kim, silah)
		_zafer[0].position = Vector2.ZERO
		_zafer[0].modulate.a = 1.0
		_zafer[1].uygula(_zafer[0], kim, int(t), false)


## Atılan kahramanın renkli gölgesi (sonuncusu, i = 3, kahramanın kendisi). Ayak çizgisi `ayak`.
static func golge(ust: Node, ayak: Vector2, boy: float, i: int, renk: Color, poz := 14) -> Sprite2D:
	var s := Sprite2D.new()
	ust.add_child(s)
	preload("res://game/sahne/vitrin13.gd").goster(s, Gorunum.secili(1), poz, false, boy)
	s.position = ayak - Vector2(0, 18)
	if i < 3 or ust is Tanitim:
		var t := Color.from_hsv(i / 5.0, 0.6, 1.0) if renk == Color.WHITE else (renk if renk.a > 0.0 else Gorunum.isik_rengi(1, true))
		s.get_child(0).material = Gorunum.ton_malzeme(t, 0.0)
	return s


static func dron(ust: Node, yer: Vector2, kat: float, renk: Color, govde_: String) -> Node2D:
	var n := Node2D.new()
	n.position = yer
	n.scale = Vector2.ONE * kat
	n.add_child(DronGovde.new(govde_, renk, DronGovde.seviye_bul(govde_)))
	ust.add_child(n)
	return n


func goster(id: String) -> void:
	if id != kim:
		kim = id
		t = 0.0
		if zaferli:
			sahne = "ozel"


func _process(delta: float) -> void:
	t += delta * 60.0
	if t >= SURE[sahne]:
		t = 0.0
		if zaferli:
			sahne = "zafer" if sahne == "ozel" else "ozel"
	_zafer_adim(sahne == "zafer")
	if sahne == "zafer":
		queue_redraw()
		return
	var poz := 8
	var x := 26.0
	if sahne == "sektir" and t >= 58.0 and t < 78.0:      # atılma: alçak poz, ileri kayar
		poz = 14
		x += minf(t - 58.0, 10.0) * 1.6
	elif sahne == "sektir" and t >= 78.0:
		x += 16.0
	elif sahne == "iz":
		poz = 14 if t >= 20.0 and t < 50.0 else 8
		x = 20.0 + clampf(t - 20.0, 0.0, 30.0) * 3.2
		for i in _golgeler.size():
			var g := t - 26.0 - i * 6.0
			_golgeler[i].position = Vector2(20.0 + (6.0 + i * 6.0) * 3.2, size.y - ZEMIN - 18.0)
			_golgeler[i].modulate.a = clampf(1.0 - g / 30.0, 0.0, 0.8) if g >= 0.0 else 0.0
	elif sahne == "dron":
		_dron.position = Vector2(52.0, size.y - ZEMIN - 26.0 + sin(t * TAU / 60.0) * 2.0)
		var g: DronGovde = _dron.get_child(0)
		_kare += delta * 60.0
		while _kare >= 1.0:
			_kare -= 1.0
			_adim += 1
			for d: DronGovde in [g, buyuk]:
				if d:
					if _adim % 30 == 0:
						d.ates(Vector2.RIGHT, false)
					d.adim(_adim, false)
	preload("res://game/sahne/vitrin13.gd").goster(_asker, kim, poz, false, 34.0, false, 0.0, silah)
	_asker.position = Vector2(x, size.y - ZEMIN - 18.0)
	# 12.39: Hayalet atılınca görünmez olur, sonra tek güçlü atış yapar
	_asker.modulate.a = 0.28 if sahne == "ozel" and kim == "hayalet" and fposmod(t, 100.0) < 22.0 else 1.0
	queue_redraw()


func _draw() -> void:
	var y := size.y - ZEMIN
	HudHD.cizgi(self, PackedVector2Array([Vector2(0, y + 0.5), Vector2(size.x, y + 0.5)]), Color("4d6488"), 0.8)
	match sahne:
		"sektir":
			_sektir(y - 17.0)
		"ozel":
			_ozel(Vector2(46, y - 21.0))
		"dron":
			var v: Array = DronGovde.TUR[govde]
			var g := _adim % 30 * 3.4
			var doku := preload("res://assets/hd/dron/mermi.webp")
			var h := Vector2(doku.get_width() / 6.0, doku.get_height())
			if _adim >= 30:
				draw_texture_rect_region(doku, Rect2(_dron.position + v[3] + Vector2(g, 0) - h * v[1] * 0.5, h * v[1]), Rect2(Vector2(h.x * v[0], 0), h))


func _mermi(p: Vector2, c: Color, aci := 0.0, boy := 7.0) -> void:
	CizHD.isik(self, p - Vector2.from_angle(aci) * boy, p, c, 1.6)
	HudHD.daire(self, p, 1.1, Color.WHITE)


## Mermi gelir, kahraman üstüne atılır, mermi geri döner.
func _sektir(y: float) -> void:
	const AN := 62.0
	var x := 48.0
	if t < AN:
		var p := Vector2(x + (AN - t) * 1.7, y)
		_mermi(p, Color("ff6a4a"), PI)
		HudHD.yay(self, Vector2(x - 14.0, y), 12.0 + (AN - t) * 0.5, -0.9, 0.9, Color("9af2ff", clampf(t / 30.0, 0.0, 0.9)), 1.2)
	else:
		var g := t - AN
		if g < 12.0:
			CizHD.pul(self, Vector2(x, y), 9.0 - g * 0.6, Color("d8fbff", 1.0 - g / 12.0))
			HudHD.yay(self, Vector2(x, y), 4.0 + g, 0, TAU, Color("9af2ff", 1.0 - g / 12.0), 1.4)
		_mermi(Vector2(x + g * 4.4, y), Color("8aefff"), 0.0, 12.0)


## Kahramanın özel atışı: yelpaze ya da halka.
func _ozel(n: Vector2) -> void:
	var o: Array = OZEL.get(kim, OZEL.komando)
	var c := Color(o[0]) if ton.a == 0.0 else ton
	var g := fposmod(t, 100.0)
	if kim == "muhendis":
		_taret(n, g, c)
		return
	if kim == "kizil":
		_kilic(n, g, c)
		return
	if g < 22.0:      # güç toplanır
		HudHD.yay(self, n - Vector2(20, -3), 20.0 - g * 0.6, 0, TAU, Color(c, g / 22.0 * 0.9), 1.4)
		return
	g -= 22.0
	if g < 6.0:
		CizHD.pul(self, n, 8.0 - g, c.lightened(0.5))
	for i in int(o[1]):
		var aci: float = TAU * i / float(o[1]) if o[2] == 0.0 else (i - (o[1] - 1) * 0.5) * o[2]
		var bas := n if o[2] != 0.0 else n - Vector2(20, -3)
		_mermi(bas + Vector2.from_angle(aci) * g * 3.2, Color(c, clampf((60.0 - g) / 20.0, 0.0, 1.0)), aci, 9.0)


## Mühendis: önüne taret iner, taret ateş eder.
func _taret(n: Vector2, g: float, c: Color) -> void:
	var y := size.y - ZEMIN
	var p := Vector2(n.x + 26.0, y - 9.0 - maxf(0.0, 14.0 - g) * 1.6)
	for x in [-6.0, 6.0]:
		HudHD.cizgi(self, PackedVector2Array([p, p + Vector2(x, 9)]), Color("8a94a8"), 1.6)
	CizHD.levha(self, Rect2(p - Vector2(6, 6), Vector2(12, 8)), Color("f2b030"), Color("a8641c"), 2.0, Color("2a2230"), 0.8)
	HudHD.cizgi(self, PackedVector2Array([p + Vector2(4, -3), p + Vector2(14, -3)]), Color("c9d2e0"), 2.2)
	for i in 5:
		var a := g - 24.0 - i * 14.0
		if a > 0.0 and a < 22.0:
			_mermi(p + Vector2(16.0 + a * 4.4, -3), c)


## Kızıl Muhafız: kılıcını geniş savurur, gelen mermi söner.
func _kilic(n: Vector2, g: float, c: Color) -> void:
	var o := n - Vector2(16, -2)
	if g < 40.0:
		_mermi(Vector2(o.x + 30.0 + (40.0 - g) * 2.2, o.y), Color("ffb06a"), PI)
	elif g < 58.0:
		var k := (g - 40.0) / 18.0
		HudHD.yay(self, o, 28.0, -1.5, -1.5 + 2.6 * minf(1.0, k * 1.8), Color(c, 1.0 - k * 0.8), 5.0)
		HudHD.yay(self, o, 28.0, -1.5, -1.5 + 2.6 * minf(1.0, k * 1.8), Color(1, 1, 1, 1.0 - k), 1.6)
		CizHD.pul(self, o + Vector2(30, 0), 7.0 * (1.0 - k), Color("ffe2b0"))
