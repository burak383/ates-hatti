## v12.20: HD görünümün ortak çizim araçları (yuvarlak köşeli, renk geçişli levha; pul; ışıklı çizgi).
class_name CizHD
extends RefCounted

static var _yumusak: GradientTexture2D


## Kenarı eriyen ışık / duman yuvarlağı.
static func bulut(ci: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	if _yumusak == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.62), Color(1, 1, 1, 0)])
		_yumusak = GradientTexture2D.new()
		_yumusak.gradient = g
		_yumusak.width = 128
		_yumusak.height = 128
		_yumusak.fill = GradientTexture2D.FILL_RADIAL
		_yumusak.fill_from = Vector2(0.5, 0.5)
		_yumusak.fill_to = Vector2(1.0, 0.5)
	ci.draw_texture_rect(_yumusak, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, c)


static func levha(ci: CanvasItem, r: Rect2, ust: Color, alt: Color, kose := 1.0, kontur := Color(0.04, 0.05, 0.11), kal := 0.6) -> void:
	var p := PackedVector2Array()
	kose = minf(kose, minf(r.size.x, r.size.y) * 0.5)
	for j in 4:
		var m := Vector2(r.end.x - kose if j < 2 else r.position.x + kose, r.position.y + kose if j in [0, 3] else r.end.y - kose)
		for i in 4:
			p.append(m + Vector2.from_angle(-PI / 2 + j * PI / 2 + i * PI / 6) * kose)
	cokgen(ci, p, ust, alt, kontur, kal)


## Küçük blok: HD görünümde yumuşak kenarlı, üstten ışıklı parça; diğer görünümlerde düz dikdörtgen.
static func blok(ci: CanvasItem, r: Rect2, c: Color) -> void:
	if r.size.x > 0.0:
		levha(ci, r, c.lightened(0.22), c.darkened(0.18), minf(r.size.x, r.size.y) * 0.45, c.darkened(0.1), 0.25)


static func cokgen(ci: CanvasItem, p: PackedVector2Array, ust: Color, alt: Color, kontur := Color(0.04, 0.05, 0.11), kal := 0.6) -> void:
	var a := p[0].y
	var b := p[0].y
	for q in p:
		a = minf(a, q.y)
		b = maxf(b, q.y)
	var c := PackedColorArray()
	for q in p:
		c.append(ust.lerp(alt, (q.y - a) / maxf(b - a, 0.01)))
	ci.draw_polygon(p, c)
	if kal > 0.0 and kontur.a > 0.0:
		p.append(p[0])
		ci.draw_polyline(p, kontur, kal, true)


static func isik(ci: CanvasItem, a: Vector2, b: Vector2, c: Color, w := 1.0) -> void:
	ci.draw_line(a, b, Color(c, c.a * 0.22), w * 3.4, true)
	ci.draw_line(a, b, c, w, true)
	ci.draw_line(a, b, Color(c.lightened(0.65), c.a), w * 0.4, true)


static func pul(ci: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	ci.draw_circle(p, r, Color(0.04, 0.05, 0.11), true, -1.0, true)
	ci.draw_circle(p, r * 0.72, c, true, -1.0, true)
	ci.draw_circle(p - Vector2(r, r) * 0.22, r * 0.28, c.lightened(0.6), true, -1.0, true)


## Telefonda büyük dokular bellek için yarı ölçüde tutulur (bilgisayarda deneme: --telefon-doku).
static var telefon := OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--telefon-doku")


## Yüklenmiş dokunun yerine geçen yarı ölçülü kopya: oyuna özgün ölçüsünü bildirir, load() da artık bunu verir.
static func yarim(t: Texture2D) -> Texture2D:
	var im := t.get_image()
	im.shrink_x2()
	var y := ImageTexture.create_from_image(im)
	y.set_size_override(t.get_size())
	y.take_over_path(t.resource_path)
	return y


## 4K çizimleri dokuya çevirir; telefonda bellek için yarı ölçüde.
static func doku(im: Image) -> ImageTexture:
	var h: Image = hazir.get(im)
	hazir.erase(im)
	return ImageTexture.create_from_image(h if h else isle(im))


static var hazir := {}      # Image -> arka iş parçacığında işlenmişi (OnYukleyici)

## Küçültme ve mip üretimi: doku()'nun ağır kısmı, her iş parçacığında çalışır.
static func isle(im: Image) -> Image:
	var h: Image = im.duplicate()
	if telefon:
		h.shrink_x2()
	if not h.has_mipmaps():
		h.generate_mipmaps()          # küçülünce ince çizgiler titremesin
	return h


## Bölümün geniş arka planı (7680x2304, telefonda yarısı), uzaktan titremesin diye mip'li. `oran` > 0: yalnız sol başı.
static func ufuk(no: int, oran := 0.0) -> ImageTexture:
	if no != _ufuk_no or oran > 0.0:
		return ImageTexture.create_from_image(_ufuk_resmi(no, oran))
	WorkerThreadPool.wait_for_task_completion(_ufuk_is)
	var im := _ufuk_im
	_ufuk_no = 0
	_ufuk_im = null
	return ImageTexture.create_from_image(im)


static var _ufuk_no := 0
static var _ufuk_is := -1
static var _ufuk_im: Image


## Sıradaki arka planı arka iş parçacığında çözer (brifing, görev listesi); ufuk() onu beklemeden alır.
static func ufuk_hazirla(no: int) -> void:
	if no == _ufuk_no:
		return
	if _ufuk_no > 0:
		WorkerThreadPool.wait_for_task_completion(_ufuk_is)
	_ufuk_no = no
	_ufuk_is = WorkerThreadPool.add_task(func(): _ufuk_im = _ufuk_resmi(no))


static func ufuk_hazir(no: int) -> bool:
	return no == _ufuk_no and WorkerThreadPool.is_task_completed(_ufuk_is)


static func _ufuk_resmi(no: int, oran := 0.0) -> Image:
	var im: Image = load("res://assets/hd/ufuk/%02d.jpg" % no)
	im = im.get_region(Rect2i(0, 0, int(im.get_height() * oran) if oran > 0.0 else im.get_width(), im.get_height()))
	if telefon:
		im.shrink_x2()
	im.generate_mipmaps()
	return im


## Menü ve bilgi ekranlarının arkasına bölüm çizimi (426x240'ı doldurur).
static func fon(no: int, ton: Color) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = ufuk(no, 426.0 / 240.0)
	s.centered = false
	s.scale = Vector2(426, 240) / s.texture.get_size()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.modulate = ton
	return s
