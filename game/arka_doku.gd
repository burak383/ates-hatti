## v5.38: iç mekân arka duvarı dokusu (bölüm 2 'demir', bölüm 11 'cekirdek').
## Arka katmanındaki duvar karoları 16 px'lik tek desenin tekrarıydı; büyük alanda düz ve
## sıkıcı duruyordu. Çalışma zamanında bu karolar katmandan silinir, yerine SD'den üretilmiş
## (araclar/grafik/sd/duvar_v538.py) dikişsiz, koyulaştırılmış 256x256 doku dünya
## koordinatına hizalı basılır (karo bloğu = dokunun aynı konumdaki 16x16 parçası; yani
## komşu karolar kesintisiz devam eder). Doku bölüm boyunca Sprite2D parçalarıyla çizilir
## (show_behind_parent: katmanda kalan özel karoların ARKASINDA kalır).
## Çarpışma, oyun alanı ve .tscn dosyaları değişmez: Arka katmanında çarpışma yok.
class_name ArkaDoku
extends RefCounted

const KARO := 16
const PARCA_KARO := 128      # sprite parçası genişliği (karo); doku dokusu 2048 px'i aşmaz

## Doku ile örtülen düz duvar karoları (atlas koordinatı).
const DUZ := {
	"demir": [Vector2i(5, 2), Vector2i(2, 7), Vector2i(3, 7), Vector2i(4, 7), Vector2i(5, 7)],
	"cekirdek": [Vector2i(5, 2)],
}
## Özel duvar karoları (pencere, ızgara, şerit, üst bant, boru): doku içinde zaten benzer
## çeşitlilik (boru, ızgara, ışıklı kanal) var; aynı karolar dokunun üzerinde tekrar tekrar
## görününce dokuyu bozuyor. OZEL_KORU true ise katmanda kalır, false ise dokuyla örtülür.
const OZEL := {
	"demir": [Vector2i(6, 2), Vector2i(7, 2), Vector2i(8, 2), Vector2i(9, 2), Vector2i(10, 2),
			Vector2i(6, 7), Vector2i(7, 7), Vector2i(8, 7), Vector2i(9, 7),
			Vector2i(10, 7), Vector2i(11, 7), Vector2i(12, 7), Vector2i(13, 7),
			Vector2i(14, 7), Vector2i(15, 7), Vector2i(0, 8), Vector2i(1, 8),
			Vector2i(2, 8), Vector2i(3, 8), Vector2i(4, 8), Vector2i(5, 8),
			Vector2i(6, 8), Vector2i(7, 8), Vector2i(8, 8), Vector2i(9, 8)],
	"cekirdek": [Vector2i(6, 2), Vector2i(7, 2), Vector2i(8, 2), Vector2i(9, 2), Vector2i(10, 2)],
}
const OZEL_KORU := {"demir": false, "cekirdek": true}


## Dönüş: doku uygulandıysa true. Doku dosyası yoksa eski davranış (ArkaKenar) sürer.
static func uygula(arka: TileMapLayer, tema: String) -> bool:
	if arka == null or arka.tile_set == null or not DUZ.has(tema):
		return false
	var yol := "res://assets/%s/duvar_doku.png" % tema
	if not ResourceLoader.exists(yol):
		return false
	var tex := load(yol) as Texture2D
	if tex == null:
		return false
	var doku: Image = tex.get_image()
	if doku == null:
		return false
	if doku.is_compressed():
		doku.decompress()
	if doku.get_format() != Image.FORMAT_RGBA8:
		doku.convert(Image.FORMAT_RGBA8)
	var dw := doku.get_width()
	var dh := doku.get_height()
	if dw % KARO != 0 or dh % KARO != 0:
		return false
	var kapsanan: Array = DUZ[tema].duplicate()
	if not OZEL_KORU[tema]:
		kapsanan.append_array(OZEL[tema])
	var hucreler: Array[Vector2i] = []
	for c in arka.get_used_cells():
		if arka.get_cell_atlas_coords(c) in kapsanan:
			hucreler.append(c)
	if hucreler.is_empty():
		return false
	# kaplama: tüm örtülecek hücrelerin dokusu (dünya hizalı), ArkaKenar da buradan okur
	var r := Rect2i(hucreler[0], Vector2i.ONE)
	for c in hucreler:
		r = r.expand(c)
		r = r.expand(c + Vector2i.ONE)
	var kap := Image.create(r.size.x * KARO, r.size.y * KARO, false, Image.FORMAT_RGBA8)
	for c in hucreler:
		var sx := posmod(c.x * KARO, dw)
		var sy := posmod(c.y * KARO, dh)
		kap.blit_rect(doku, Rect2i(sx, sy, KARO, KARO), (c - r.position) * KARO)
	var org := r.position * KARO
	# kırık kenar (cekirdek): kenar sütunları doku renkleriyle çizilir ve katmandan silinir
	if tema == "cekirdek":
		ArkaKenar.uygula(arka, kap, org)
	# kalan duvar hücreleri doku ile örtülür
	var kalan: Array[Vector2i] = []
	for c in hucreler:
		if arka.get_cell_source_id(c) != -1:
			kalan.append(c)
	var x0 := r.position.x
	var parca_say := ceili(float(r.size.x) / PARCA_KARO)
	for p in parca_say:
		var px0 := x0 + p * PARCA_KARO
		var pw := mini(PARCA_KARO, x0 + r.size.x - px0)
		var img := Image.create(pw * KARO, r.size.y * KARO, false, Image.FORMAT_RGBA8)
		var dolu := false
		for c in kalan:
			if c.x >= px0 and c.x < px0 + pw:
				img.blit_rect(kap, Rect2i((c - r.position) * KARO, Vector2i(KARO, KARO)), Vector2i(c.x - px0, c.y - r.position.y) * KARO)
				dolu = true
		if not dolu:
			continue
		var sp := Sprite2D.new()
		sp.texture = ImageTexture.create_from_image(img)
		sp.centered = false
		sp.show_behind_parent = true
		sp.name = "Doku%d" % p
		sp.position = Vector2(px0 * KARO, r.position.y * KARO)
		arka.add_child(sp)
	for c in kalan:
		arka.erase_cell(c)
	return true
