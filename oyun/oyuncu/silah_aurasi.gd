## v5.5: silahın seviyesi oyuncunun üstünde gözle görülür (Oyuncu'nun çocuğu).
##   seviye 1  hiçbir şey (çıplak silah)
##   seviye 2  namlunun ucunda silahın renginde dönen enerji halkası, namlu
##             boyunca parlayan bir şerit
##   seviye 3  ALTIN: çift halka, namlunun çevresinde dönen kıvılcımlar,
##             oyuncunun çevresinde nabız gibi atan bir ışık
## Aynı silahı yeniden alınca (silah_al) halka patlaması: SeviyePatlamasi.
class_name SilahAurasi
extends Node2D

const ALTIN := Color(1.0, 0.82, 0.3)

var oyuncu
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var o = oyuncu
	if o == null or not o.canli() or o.silah_seviye < 2 or not o.visible:
		return
	if o.dm.ad == "merdiven" and not o.is_on_floor():
		pass
	var v: SilahVerisi = o.tabanca.veri()
	var renk: Color = v.renk
	var s: int = o.silah_seviye
	var egimde: bool = v.yayilim == 0.0 and o.egimde()
	var namlu: Vector2 = o.tabanca.namlu_konum(o.nisan, egimde, o.tabanca.durum())
	var aci := deg_to_rad(Tabanca.aci_derece(o.nisan, egimde))
	var yon := Vector2.from_angle(aci)
	var nabiz := 0.5 + 0.5 * sin(_t * 9.0)
	# 3: oyuncunun çevresinde altın ışık
	if s >= 3:
		var ga := 0.10 + 0.08 * nabiz
		draw_circle(Vector2(0, -16), 15.0, Color(ALTIN, ga * 0.6))
		draw_circle(Vector2(0, -16), 10.0, Color(ALTIN, ga))
	# namlu boyunca parlayan şerit (geriye doğru)
	var serit := renk.lightened(0.4) if s == 2 else ALTIN
	draw_line(namlu - yon * 12.0, namlu - yon * 2.0, Color(serit, 0.55 + 0.3 * nabiz), 2.0)
	draw_line(namlu - yon * 11.0, namlu - yon * 3.0, Color(1, 1, 1, 0.5 + 0.4 * nabiz), 1.0)
	# namlu ucunda dönen enerji halkası (3'te iki tane)
	var r := 3.5 + nabiz
	_halka(namlu, r, renk.lightened(0.3), _t * 6.0)
	if s >= 3:
		_halka(namlu, r + 2.5, ALTIN, -_t * 8.0)
		for k in 3:
			var a := _t * 7.0 + k * TAU / 3.0
			var p := namlu + Vector2(cos(a), sin(a) * 0.6) * (r + 4.0)
			draw_rect(Rect2(p.round() - Vector2(0.5, 0.5), Vector2(1.5, 1.5)), Color(1.0, 0.95, 0.6))


func _halka(m: Vector2, r: float, c: Color, bas: float) -> void:
	# kesik kesik dönen halka: 3 yay
	for k in 3:
		var a := bas + k * TAU / 3.0
		draw_arc(m, r, a, a + 1.4, 6, c, 1.0)


## Seviye atlayınca oyuncunun çevresinde genişleyen halkalar.
class SeviyePatlamasi extends Node2D:
	var renk := Color.WHITE
	var seviye := 2
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t > 0.6:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / 0.6
		var c := renk if seviye < 3 else SilahAurasi.ALTIN
		for i in seviye:
			var r := 8.0 + (k * 46.0) - i * 9.0
			if r > 0.0:
				draw_arc(Vector2.ZERO, r, 0, TAU, 28, Color(c, (1.0 - k) * 0.9), 2.0 if i == 0 else 1.0)
		if seviye >= 3:
			for i in 8:
				var a := i * TAU / 8.0 + k
				draw_line(Vector2.from_angle(a) * (6.0 + k * 20.0), Vector2.from_angle(a) * (10.0 + k * 34.0),
					Color(1.0, 0.95, 0.6, 1.0 - k), 1.0)
