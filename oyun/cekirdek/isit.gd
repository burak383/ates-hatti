## 13.8: GÖLGELENDİRİCİ ISITMASI. iPhone'un çizicisi (Metal) her gölgelendiriciyi çizim türü başına ayrı derler ve bunu
## ilk çizildiği karede yapar: oyun o anda donar. Burada oyunda geçen bütün çiftler menüde karede ikişer, bölüm
## perdesinin arkasında karede on ikişer, neredeyse saydam 2 piksellik çizimle önceden derletilir.
## Eksik kalanı görmek için: --rendering-method mobile ... --kare-csv DOSYA, "derleme" sütunu oyun içinde artmamalı.
class_name Isit
extends CanvasLayer      # bölümün kamerası kaydırmasın, ekran dışında çizim elenir

const IKI := 1 << 19                     # yalnız ısıtma çizimlerini gören ışığın katmanı
enum { DOKU, CIZGI, INCE, SERIT, COKGEN, KARISIK, DOKULU_COKGEN, POLIGON, AG, RENKLI_AG, KEMIKLI }
const HEPSI := [DOKU, CIZGI, INCE, SERIT, COKGEN, KARISIK, DOKULU_COKGEN, POLIGON]
const ORGU := [DOKU, DOKULU_COKGEN, KEMIKLI]
## Gölgelendirici -> çizim türleri. "": malzemesiz; "m", "+", "u": CanvasItemMaterial (düz, toplamalı, ışıksız).
## POLIGON: Polygon2D'nin örgüsü (renkli, dokusuz), AG: PozOrgu'nun örgüsü, RENKLI_AG: cevre64'ün zemin örgüsü, KEMIKLI: iskeletli gövde.
const TABLO := {
	"": HEPSI, "+": HEPSI, "m": [DOKU, DOKULU_COKGEN], "u": HEPSI,
	"res://game/piksel_hd.gdshader": HEPSI, "res://game/piksel_hd_topla.gdshader": HEPSI,
	"res://oyun/oyuncu/hd_komando.gdshader": ORGU, "res://game/iskelet_parlama.gdshader": ORGU,
	"res://game/kabartma08.gdshader": ORGU, "res://game/zirh05.gdshader": ORGU, "res://game/poz_orgu.gdshader": [AG],
	"res://game/serit_akis.gdshader": ORGU, "res://oyun/dusman/patron/parca_parlama.gdshader": ORGU,
	"res://oyun/dusman/patron/kaya_vurus.gdshader": ORGU, "res://oyun/dusman/patron/isin.gdshader": ORGU,
	"res://oyun/dusman/gaz.gdshader": [DOKU], "res://oyun/dusman/kabuk.gdshader": HEPSI + [AG, KEMIKLI], "res://oyun/dusman/bulasik.gdshader": ORGU,
	"res://oyun/oyuncu/silah_boya.gdshader": [DOKU], "res://game/mermi_renk.gdshader": HEPSI,
	"res://oyun/dunya/maske64.gdshader": [DOKU], "res://oyun/dunya/zemin64.gdshader": [DOKU, RENKLI_AG], "res://oyun/dunya/yaprak64.gdshader": [DOKU, RENKLI_AG],
	"res://oyun/dunya/lav64.gdshader": [DOKU], "res://oyun/dunya/nehir64.gdshader": [DOKU], "res://oyun/dunya/bitki_hd.gdshader": [DOKU, RENKLI_AG],
	"res://oyun/dunya/kaya_tonu.gdshader": [DOKU], "res://oyun/dunya/duvar64.gdshader": [DOKU], "res://oyun/dunya/karanlik.gdshader": [DOKU],
	"res://game/hd_manzara.gdshader": [DOKU], "res://game/derinlik.gdshader": [DOKU], "res://game/evren.gdshader": [DOKU],
	"res://game/sahne/zirh13.gdshader": [DOKU], "res://game/sahne/zirh20.gdshader": [DOKU], "res://game/bit.gdshader": [DOKU],
}

static var bitti := false
static var hizli := false                # bölüm perdesi bekliyor: karede daha çok

static var _malzemeler := {}              # malzeme bırakılırsa derlenenler de silinir: oyun boyunca elde tutulur

var _sira: Array = []                    # [malzeme, tür, ışıklı]
var _doku: ImageTexture


class Parca extends Node2D:
	var tur := DOKU
	var doku: Texture2D
	var _orgu := ArrayMesh.new()

	func _draw() -> void:
		const P := [Vector2.ZERO, Vector2(2, 0), Vector2(2, 2)]
		var c := Color(1, 1, 1, 0.02)
		match tur:
			DOKU: draw_texture(doku, Vector2.ZERO)
			CIZGI: draw_line(P[0], P[2], c, 1.0)
			INCE: draw_line(P[0], P[2], c)
			SERIT: draw_polyline(PackedVector2Array(P), c, 1.0)
			COKGEN: draw_colored_polygon(PackedVector2Array(P), c)
			KARISIK:
				draw_rect(Rect2(P[0], P[2]), c, false, 1.0)
				draw_circle(P[2], 1.0, c, true, -1.0, true)
				draw_arc(P[2], 1.0, 0.0, 3.0, 6, c, 1.0, true)
				draw_line(P[0], P[2], c, 1.0, true)
				draw_polygon(PackedVector2Array(P), PackedColorArray([c, c, Color.TRANSPARENT]))
				draw_multiline(PackedVector2Array([P[0], P[1]]), c)
				RenderingServer.canvas_item_add_nine_patch(get_canvas_item(), Rect2(P[0], P[2]), Rect2(), doku.get_rid(), P[0], P[0])
			DOKULU_COKGEN: draw_polygon(PackedVector2Array(P), PackedColorArray([c]), PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE]), doku)
			POLIGON, AG, RENKLI_AG, KEMIKLI:
				var a := []
				a.resize(Mesh.ARRAY_MAX)
				a[Mesh.ARRAY_VERTEX] = PackedVector2Array(P)
				if tur != POLIGON:
					a[Mesh.ARRAY_TEX_UV] = PackedVector2Array(P)
				a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
				if tur != AG:
					a[Mesh.ARRAY_COLOR] = PackedColorArray([c, c, c])
				if tur == KEMIKLI:
					a[Mesh.ARRAY_BONES] = PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
					a[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array([1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0])
				_orgu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES if tur != RENKLI_AG else 0)
				draw_mesh(_orgu, doku)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 99
	if bitti or DisplayServer.get_name() == "headless":
		bitti = true
		queue_free()
		return
	var im := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	im.fill(Color(1, 1, 1, 0.02))
	_doku = ImageTexture.create_from_image(im)
	for isikli in [false, true]:
		for yol: String in TABLO:
			for tur: int in TABLO[yol]:
				_sira.append([yol, tur, isikli])
	var l := PointLight2D.new()
	l.texture = _doku
	l.texture_scale = 20.0
	l.energy = 0.01
	l.range_item_cull_mask = IKI
	l.range_layer_min = layer
	l.range_layer_max = layer
	add_child(l)


static func _malzeme(yol: String) -> Material:
	if yol != "" and not _malzemeler.has(yol):
		if yol.length() > 1:
			var m := ShaderMaterial.new()
			m.shader = load(yol)
			_malzemeler[yol] = m
		else:
			var k := CanvasItemMaterial.new()
			k.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD if yol == "+" else CanvasItemMaterial.BLEND_MODE_MIX
			k.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED if yol == "u" else CanvasItemMaterial.LIGHT_MODE_NORMAL
			_malzemeler[yol] = k
	return _malzemeler.get(yol)


func _process(_d: float) -> void:
	for c in get_children():
		if c is Parca:
			c.queue_free()
	if _sira.is_empty():
		bitti = true
		queue_free()
		return
	for i in mini(_sira.size(), 12 if hizli else 2):
		var s: Array = _sira.pop_front()
		var p := Parca.new()
		p.material = _malzeme(s[0])
		p.tur = s[1]
		p.doku = _doku
		p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR      # PikselHD doğrusal süzgeçli düğüme malzeme koymaz
		p.light_mask = IKI if s[2] else 1 << 18
		add_child(p)
