## v12.27: hikâyenin yükselen karesi (HD). Biyo-Çekirdek ölürken bataklıktan göğe çıkan ışık izlenir:
## orman, bulutlar, yıldızlar, en üstte Yörünge İstasyonu. HikayeEkrani "yukselis" anahtarlı panelde kurar.
extends Node2D

const EN := HikayeEkrani.KARE.size.x
const BOY := HikayeEkrani.KARE.size.y
const RESIM := 200.0           # arka planların kare içindeki boyu
const YOL := 520.0             # kameranın çıktığı yükseklik
const SURE := 420.0            # kare
var t := 0.0
var alt := CizHD.ufuk(7, EN / RESIM)
var ust := CizHD.ufuk(10, EN / RESIM)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _physics_process(_delta: float) -> void:
	t = minf(t + 1.0, SURE) if not Erisim.sakin() else SURE
	queue_redraw()


## Resmin üstü (bas) ile altı (son) arasında saydamlığı değişen bant.
func _bant(doku: Texture2D, y: float, solma: float, usten: bool) -> void:
	var e := [0.0, solma, 1.0] if usten else [0.0, 1.0 - solma, 1.0]
	var a := [0.0, 1.0, 1.0] if usten else [1.0, 1.0, 0.0]
	for i in 2:
		var p := PackedVector2Array([Vector2(0, y + RESIM * e[i]), Vector2(EN, y + RESIM * e[i]), Vector2(EN, y + RESIM * e[i + 1]), Vector2(0, y + RESIM * e[i + 1])])
		var uv := PackedVector2Array([Vector2(0, e[i]), Vector2(1, e[i]), Vector2(1, e[i + 1]), Vector2(0, e[i + 1])])
		var c := PackedColorArray([Color(1, 1, 1, a[i]), Color(1, 1, 1, a[i]), Color(1, 1, 1, a[i + 1]), Color(1, 1, 1, a[i + 1])])
		draw_polygon(p, c, uv, doku)


func _draw() -> void:
	var k := smoothstep(0.12, 0.92, t / SURE)
	var kay := YOL * k                       # kameranın yüksekliği
	var yer := BOY - RESIM + kay             # bataklık resminin üstü
	var gok := yer - YOL + (RESIM - BOY)     # istasyon resminin üstü
	# gök: yeşil sis, lacivert, uzay
	var ton := [Color("04060f"), Color("0a1230"), Color("173a52"), Color("1d4a3c")]
	for i in 3:
		var a := gok + (yer + 60.0 - gok) * i / 3.0
		var b := gok + (yer + 60.0 - gok) * (i + 1) / 3.0
		draw_polygon(PackedVector2Array([Vector2(0, a), Vector2(EN, a), Vector2(EN, b), Vector2(0, b)]), PackedColorArray([ton[i], ton[i], ton[i + 1], ton[i + 1]]))
	for i in 70:
		var y := gok + fposmod(i * 61.7, yer - gok - 90.0) + 40.0
		draw_circle(Vector2(fposmod(i * 97.3, EN), y), 0.5 + (i % 3) * 0.3, Color(0.85, 0.93, 1.0, smoothstep(yer - 120.0, gok + 160.0, y)))
	_bant(ust, gok, 0.45, false)
	_bant(alt, yer, 0.5, true)
	for i in 14:
		var y := yer - 30.0 - i * 13.0
		CizHD.bulut(self, Vector2(fposmod(i * 131.0 + t * (0.12 + i % 3 * 0.06), EN + 160.0) - 80.0, y), 46.0 + i % 4 * 12.0, Color(0.5, 0.78, 0.7, 0.2))
	# ışık sütunu
	var x := EN * 0.5
	var nabiz := 0.85 + 0.15 * sin(t * 0.21)
	var dip := yer + RESIM - 34.0
	var tepe := maxf(gok + 92.0, dip - (YOL + 120.0) * smoothstep(0.02, 0.62, t / SURE))
	var yesil := Color("7dff5a")
	for w in [[26.0, 0.42], [7.0, 0.7], [2.2, 1.0]]:      # ortası parlak, kenarı eriyen sütun
		var c := Color(yesil.lerp(Color.WHITE, 0.8 if w[0] < 4.0 else 0.0), w[1] * nabiz)
		for y in [-1.0, 1.0]:
			draw_polygon(PackedVector2Array([Vector2(x, tepe), Vector2(x + y * w[0], tepe), Vector2(x + y * w[0] * 1.4, dip), Vector2(x, dip)]),
				PackedColorArray([c, Color(yesil, 0), Color(yesil, 0), c]))
	CizHD.bulut(self, Vector2(x, dip), 46.0, Color(yesil, 0.5 * nabiz))
	CizHD.bulut(self, Vector2(x, tepe), 30.0 * nabiz, Color(0.85, 1.0, 0.75, 0.75))
	for i in 7:                              # sütunla yükselen halkalar ve hücreler
		var z := fposmod(t * 0.011 + i / 7.0, 1.0)
		var y := lerpf(dip, tepe, z)
		draw_set_transform(Vector2(x, y), 0.0, Vector2(1.0, 0.28))
		draw_arc(Vector2.ZERO, 16.0 + 8.0 * sin(i * 2.0), 0, TAU, 36, Color(yesil, 0.75 * sin(z * PI)), 1.6, true)
		draw_set_transform(Vector2.ZERO)
		Hamle.goster(self, Hamle.HUCRE, Vector2(x + sin(t * 0.05 + i * 1.9) * 15.0, lerpf(dip, tepe, fposmod(z + 0.07, 1.0))), 9.0 + i % 3 * 3.0, t * 0.03 + i, Color(1, 1, 1, sin(z * PI)))
