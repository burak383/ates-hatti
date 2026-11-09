## v5.3 NEHİR GEÇİDİ: nehrin suyu. Karo değil, çizim: yüzeyin (y) altı
## baştan sona akan su; içinde durulmaz - düşen oyuncu "nehre düştü" sayılır
## (Oyuncu._nehir_denetle) ve tekneye geri çıkar.
##
## İki katman: ARKA (teknenin ve oyuncunun arkasında: koyu su, akıntı
## çizgileri) ve ÖN (önlerinde: yarı saydam su, köpük), böylece teknenin
## gövdesi ve suya düşen şeyler suya batmış görünür. Zemin karosu olan
## sütunlarda (iskele, kıyı) su çizilmez. Bölümün sonunda (selale_x) nehir
## şelaleden aşağı dökülür.
class_name Nehir
extends Node2D

const DERIN := Color("1d3d3a")
const ORTA := Color("2c5c52")
const ACIK := Color("4f8c74")
const PARLAK := Color("9fd8b8")
const KOPUK := Color("e6f6ee")

var dunya
var y := 208.0
var selale_x := INF
var on := false                     # ön katman mı
var _t := 0.0


func kur(d, yuzey: float, selale: float, on_katman: bool) -> void:
	dunya = d
	y = yuzey
	selale_x = selale
	on = on_katman
	z_index = 2 if on else 0


func _process(delta: float) -> void:
	if dunya == null:
		return
	if not dunya.duraklatildi:
		_t += delta
	queue_redraw()


## Bu x'te su var mı (altında zemin karosu yok)?
func su_var(x: float) -> bool:
	if x >= selale_x:
		return false
	var c: int = dunya.fizik.kod_px(Vector2(x, y + 10.0))
	return c == 0 or c == 4


func _draw() -> void:
	var cam: Vector2 = dunya.cam
	var x0 := floorf(cam.x / 16.0) * 16.0 - 16.0
	var x1 := cam.x + Dunya.VIEW.x + 16.0
	var dip := cam.y + Dunya.VIEW.y + 8.0
	var x := x0
	while x < x1:
		if su_var(x + 8.0):
			if on:
				_on_ciz(x, dip)
			else:
				_arka_ciz(x, dip)
		x += 16.0
	if not on and selale_x < x1 and selale_x + 200.0 > x0:
		_selale(dip)


func _arka_ciz(x: float, dip: float) -> void:
	draw_rect(Rect2(x, y, 16, dip - y), DERIN)
	draw_rect(Rect2(x, y, 16, 5), ORTA)
	# akıntı çizgileri: nehirle birlikte sağa akar
	for k in 3:
		var yy := y + 8.0 + k * 9.0
		var kay := fmod(_t * (22.0 + k * 9.0) + k * 37.0, 48.0)
		var bx := floorf((x - kay) / 48.0) * 48.0 + kay
		while bx < x + 16.0:
			var a := maxf(bx, x)
			var b := minf(bx + 14.0 - k * 3.0, x + 16.0)
			if b > a:
				draw_rect(Rect2(a, yy + (k % 2), b - a, 1), ORTA if k else ACIK)
			bx += 48.0


func _on_ciz(x: float, dip: float) -> void:
	var renk := ORTA
	renk.a = 0.55
	draw_rect(Rect2(x, y + 3, 16, dip - y - 3), renk)
	# yüzeyde kıpırdayan parlak çizgi ve köpük
	for i in 16:
		var px := x + i
		var dy := roundf(sin(px * 0.21 + _t * 3.2) * 1.2)
		var c := PARLAK if int(px + _t * 30.0) % 11 < 6 else ACIK
		draw_rect(Rect2(px, y + 1 + dy, 1, 1), c)
		if int(px * 7.0 + floorf(_t * 6.0) * 13.0) % 29 == 0:
			draw_rect(Rect2(px, y + dy, 2, 1), KOPUK)


func _selale(dip: float) -> void:
	var sx := selale_x
	# şelalenin kenarı: köpüklü dudak, sonra aşağı dökülen su perdesi
	draw_rect(Rect2(sx - 6, y - 1, 10, 4), KOPUK)
	draw_rect(Rect2(sx, y + 2, 120, dip - y), Color(0.12, 0.24, 0.24, 0.9))
	for i in 60:
		var lx := sx + 2 + i * 2
		var uz := 10.0 + fmod(i * 7.3, 13.0)
		var bas := fmod(_t * 160.0 + i * 23.0, dip - y + uz) + y - uz
		draw_rect(Rect2(lx, maxf(bas, y + 2), 1, uz), PARLAK if i % 3 else KOPUK)
	# sis
	for i in 9:
		var r := 8.0 + fmod(i * 5.1, 9.0) + sin(_t * 2.0 + i) * 2.0
		draw_circle(Vector2(sx + 6 + i * 13, dip - 10 - fmod(i * 7.0, 14.0)), r, Color(0.9, 0.97, 1.0, 0.22))
