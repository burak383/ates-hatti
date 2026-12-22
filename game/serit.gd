## A sprite drawn from animation strips: PNG files whose frames are equal
## squares side by side (the CraftPix boss art in assets/craftpix/<folder>/,
## e.g. tank/Idle.png = 6 frames of 96x96). Drawn `kat` times bigger, facing
## left when `sola` (the art faces right), with the frame pixel `capa`
## (counted in the original, right-facing picture) on the node's position.
class_name Serit
extends Sprite2D

static var _cache := {}
var _klasor_son := ""

var klasor := ""
var kare := 96
var capa := Vector2(48, 96)
var sola := true
var anim := ""
var adet := 1          # frames in the current strip
## v3.0 (retro review G1): the size the art is drawn at (2 = twice as big).
## When "<folder>_hd" exists (araclar/grafik/olcekle_hd.py, Scale2x/3x) its
## strips are drawn at 1x instead: same size on screen, but the edges have
## the same pixel size as the rest of the game. `hd` is then = kat.
var kat := 1.0
var hd := 1
## v5.35: yalnız görsel kaydırma (px, saldırı telegrafı titremesi): düğümün konumunu
## değiştirmez, bu yüzden patronun parça / isabet kutuları (serit.position) aynı kalır.
var gorsel_ofset := Vector2.ZERO


func _init(folder := "", frame_size := 96, scale_by := 2.0, anchor := Vector2(48, 96)) -> void:
	klasor = folder
	kare = frame_size
	capa = anchor
	kat = scale_by
	scale = Vector2(scale_by, scale_by)
	centered = false


static func doku(folder: String, name: String) -> Texture2D:
	# a folder under assets/craftpix, or a full res:// path (v1.7)
	var dir := folder if folder.begins_with("res://") else "res://assets/craftpix/" + folder
	var path := "%s/%s.png" % [dir, name]
	if not _cache.has(path):
		var t:= Olcum.basla()
		_cache[path] = _hd_serit(dir, name) if Ayar.evren == 64 else null
		if _cache[path] == null and ResourceLoader.exists(path):
			_cache[path] = load(path)
		Olcum.bitir("serit yukle " + path.trim_prefix("res://assets/"), t, 0.5)
	return _cache[path]


## v12.21: 6 kat HD şerit (assets/hd/serit, araclar/grafik/hd_oto/buyut.py); oyunda özgün ölçüsünü bildirir.
static func _hd_serit(dir: String, name: String) -> Texture2D:
	var yol := "res://assets/hd/serit/%s/%s.webp" % [dir.get_file(), name]
	if not ResourceLoader.exists(yol):
		return null
	return hd_doku(load(yol))


static func hd_doku(im: Image) -> Texture2D:
	var t := CizHD.doku(im)
	t.set_size_override(im.get_size() / 6)
	return t


## Shows frame `i` (wraps around) of strip `name`.
func goster(name: String, i: int) -> void:
	if name != anim or _klasor_son != klasor:
		anim = name
		_klasor_son = klasor
		hd = 1
		texture = null
		if kat > 1.0 and roundf(kat) == kat:
			texture = doku(klasor + "_hd", name)
			if texture:
				hd = int(kat)
		if texture == null:
			texture = doku(klasor, name)
		if texture == null:
			visible = false
			return
		scale = Vector2.ONE * (kat / float(hd))
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if texture is ImageTexture else CanvasItem.TEXTURE_FILTER_PARENT_NODE
		adet = maxi(1, texture.get_width() / (kare * hd))
		hframes = adet
		vframes = maxi(1, texture.get_height() / (kare * hd))
	if texture == null:
		return
	visible = true
	frame = posmod(i, adet)
	flip_h = sola
	offset = Vector2(-(kare - 1 - capa.x) * hd if sola else -capa.x * hd, -capa.y * hd) + gorsel_ofset / scale


## Frames in strip `name`.
func uzunluk(name: String) -> int:
	var t := doku(klasor, name)
	return maxi(1, t.get_width() / kare) if t else 1


## Opaque-pixel grid of one frame (cells of `cell` px; a cell counts when at
## least `min_px` of its pixels are opaque), used as a hit mask.
static func maske(folder: String, name: String, frame_i: int, size := 96, cell := 4, min_px := 4) -> PackedByteArray:
	var out := PackedByteArray()
	var t: Texture2D = load(folder + "/" + name + ".png")    # isabet kutusu her görünümde özgün kareden
	if t == null:
		return out
	var img := t.get_image()
	if img.is_compressed():
		img.decompress()
	var n := size / cell
	out.resize(n * n)
	for cy in n:
		for cx in n:
			var c := 0
			for y in cell:
				for x in cell:
					if img.get_pixel(frame_i * size + cx * cell + x, cy * cell + y).a > 0.5:
						c += 1
			out[cy * n + cx] = 1 if c >= min_px else 0
	return out
