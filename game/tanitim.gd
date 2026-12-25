## 12.36: kendi kendine oynayan kısa gösteri: kahraman bir hareketi baştan sona gösterir.
## Eğitim görevlerinde (soğutma, sektirme) ve HAZIRLIK sayfasında (kahramanın özel atışı) kullanılır.
class_name Tanitim
extends Control

const ZEMIN := 6.0                 # ayak çizgisinin alttan payı
const SURE := {"sogut": 190, "sektir": 130, "ozel": 200}
## Özel atışın gösterisi: [renk, mermi sayısı, yelpaze (radyan; 0 = halka)]
const OZEL := {"komando": ["66e0ff", 5, 0.09], "hayalet": ["7dfff0", 1, 0.24], "muhendis": ["ffb040", 4, 0.20], "mavi": ["5ab4ff", 7, 0.12],
	"kamuflaj": ["a6e052", 4, 0.34], "mor": ["c88cff", 8, 0.0], "oncu07": ["ff9340", 3, 0.26], "kizil": ["ff5a3c", 10, 0.0]}

var sahne := "sogut"
var kim := "komando"
var t := 0.0
var _asker := Sprite2D.new()


func _init(ad: String, r: Rect2) -> void:
	sahne = ad
	position = r.position
	size = r.size
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_asker)
	_asker.show_behind_parent = true


func goster(id: String) -> void:
	if id != kim:
		kim = id
		t = 0.0


func _process(delta: float) -> void:
	t = fposmod(t + delta * 60.0, SURE[sahne])
	var poz := 8
	var x := 26.0
	if sahne == "sektir" and t >= 58.0 and t < 78.0:      # atılma: alçak poz, ileri kayar
		poz = 14
		x += minf(t - 58.0, 10.0) * 1.6
	elif sahne == "sektir" and t >= 78.0:
		x += 16.0
	preload("res://game/sahne/vitrin13.gd").goster(_asker, kim, poz, false, 34.0)
	_asker.position = Vector2(x, size.y - ZEMIN - 18.0)
	# 12.39: Hayalet atılınca görünmez olur, sonra tek güçlü atış yapar
	_asker.modulate.a = 0.28 if sahne == "ozel" and kim == "hayalet" and fposmod(t, 100.0) < 22.0 else 1.0
	queue_redraw()


func _draw() -> void:
	var y := size.y - ZEMIN
	HudHD.cizgi(self, PackedVector2Array([Vector2(0, y + 0.5), Vector2(size.x, y + 0.5)]), Color("4d6488"), 0.8)
	match sahne:
		"sogut":
			_sogut(Vector2(26, y - 17.0))
		"sektir":
			_sektir(y - 17.0)
		"ozel":
			_ozel(Vector2(46, y - 21.0))


func _mermi(p: Vector2, c: Color, aci := 0.0, boy := 7.0) -> void:
	CizHD.isik(self, p - Vector2.from_angle(aci) * boy, p, c, 1.6)
	HudHD.daire(self, p, 1.1, Color.WHITE)


## Ateş edilir, halka dolar, kilitlenir; işaret yeşile gelince basılır ve ısı boşalır.
func _sogut(m: Vector2) -> void:
	const DOLMA := 80.0
	const KILIT := 60.0
	const PENCERE := Vector2(0.52, 0.80)
	const R := 21.0
	var ust := -PI / 2.0
	if t < DOLMA:
		for i in 7:
			var g := t - i * 11.0
			if g > 0.0 and g < 26.0:
				_mermi(m + Vector2(20.0 + g * 5.0, -4.0), Color("ffd257"))
		HudHD.yay(self, m, R, ust, ust + TAU * maxf(0.02, t / DOLMA), HudHD.Isi.renk(t / DOLMA), 1.8)
		return
	var k := (t - DOLMA) / KILIT
	var bas := (PENCERE.x + PENCERE.y) * 0.5
	if k < bas:
		HudHD.yay(self, m, R, 0, TAU, Color("5cc8ff", 0.5), 1.0)
		HudHD.yay(self, m, R, ust, ust + TAU * k, Color("ff7a3a"), 1.8)
		HudHD.yay(self, m, R, ust + TAU * PENCERE.x, ust + TAU * PENCERE.y, Color("46e07a"), 3.4)
		var u := Vector2.from_angle(ust + TAU * k)
		CizHD.isik(self, m + u * (R - 4.0), m + u * (R + 4.0), Color.WHITE, 1.4)
		return
	var g := t - DOLMA - KILIT * bas      # basıldı: dalga yayılır, sonra güçlü atışlar
	if g < 24.0:
		HudHD.yay(self, m, R + g * 2.4, 0, TAU, Color("9af2ff", 1.0 - g / 24.0), 2.4)
	for i in 4:
		var a := g - 16.0 - i * 9.0
		if a > 0.0 and a < 26.0:
			_mermi(m + Vector2(20.0 + a * 5.0, -4.0), Color("8aefff"), 0.0, 13.0)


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
	var c := Color(o[0])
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
