## v5.37: iç mekân arka duvarı (Arka katmanındaki koyu tuğla dikdörtgenler; bölüm 11, 13, 15, 18)
## dış arka plana düz, sert bir dikey kenarla bitiyordu. Dikdörtgenin sol ve sağ kenar
## sütunu kaldırılıp yerine düzensiz kırık bir tuğla kenarı çizilir: kursa kursa değişen
## derinlikte kopmuş tuğlalar, dışarı taşan birkaç tuğla, koyu kenar çizgisi ve içe doğru
## noktalı (dither) bir gölge. Renkler tile atlasından alınır (her temada uyar). Yalnız
## görseldir: Arka katmanında çarpışma yok, oyun alanı değişmez.
class_name ArkaKenar
extends RefCounted

const KURS := 4          # tuğla kursu (satır) yüksekliği, px
const DIS := 8           # kenarın dışına taşabilen en çok px
const IC := 6            # içe gölge genişliği, px
const GOLGE := [0.75, 0.55, 0.4, 0.28, 0.16, 0.08]   # sütun başına dolu piksel oranı


## arka: Arka TileMapLayer (modulate'ı bu düğümden miras alınır). Dönüş: kaldırılan sütun sayısı.
## v5.38: kap (isteğe bağlı) = ArkaDoku'nun dünya hizalı doku kaplaması (org: sol üst dünya px);
## doluysa kenar pikselleri atlas yerine bu dokudan alınır (kenar ile duvar aynı görünür).
static func uygula(arka: TileMapLayer, kap: Image = null, org: Vector2i = Vector2i.ZERO) -> int:
	if arka == null or arka.tile_set == null:
		return 0
	var kaynak := arka.tile_set.get_source(0) as TileSetAtlasSource
	if kaynak == null or kaynak.texture == null:
		return 0
	var atlas: Image = kaynak.texture.get_image()
	if atlas == null:
		return 0
	if atlas.is_compressed():
		atlas.decompress()
	var ts := arka.tile_set.tile_size
	var sutlar := {}
	for c in arka.get_used_cells():
		if not sutlar.has(c.x):
			sutlar[c.x] = []
		sutlar[c.x].append(c.y)
	var xs: Array = sutlar.keys()
	xs.sort()
	var gruplar: Array = []
	for x in xs:
		if not gruplar.is_empty() and gruplar[-1][1] == x - 1:
			gruplar[-1][1] = x
		else:
			gruplar.append([x, x])
	var n := 0
	for g in gruplar:
		if g[0] == g[1]:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = 5370 + int(g[0]) * 31 + int(g[1])
		for sol in [true, false]:
			var sx: int = g[0] if sol else g[1]
			var ys: Array = sutlar[sx]
			ys.sort()
			var s := _serit(arka, atlas, ts, sx, ys, sol, rng, kap, org)
			if s == null:
				continue
			for y in ys:
				arka.erase_cell(Vector2i(sx, y))
			var sp := Sprite2D.new()
			sp.texture = ImageTexture.create_from_image(s)
			sp.centered = false
			sp.name = "Kenar%s%d" % ["Sol" if sol else "Sag", sx]
			# serit dış kenardan içe doğru üretilir (sütun k = dıştan k - DIS px); sağ kenarda
			# görüntü yatay çevrilmiş, sol kenar sütununun sol ucu dışa bakar
			if sol:
				sp.position = Vector2(sx * ts.x - DIS, ys[0] * ts.y)
			else:
				sp.position = Vector2((sx + 1) * ts.x - (s.get_width() - DIS), ys[0] * ts.y)
			arka.add_child(sp)
			n += 1
	return n


## v5.38: bir kenar pikseli; kaplama dolu (alfa>0.5) ise ondan, değilse atlas karesinden.
static func _px(arka: TileMapLayer, atlas: Image, ts: Vector2i, kap: Image, org: Vector2i, sx: int, cy: int, tx: int, ty: int) -> Color:
	if kap != null:
		var wx := sx * ts.x + tx - org.x
		var wy := cy * ts.y + ty - org.y
		if wx >= 0 and wy >= 0 and wx < kap.get_width() and wy < kap.get_height():
			var p := kap.get_pixel(wx, wy)
			if p.a > 0.5:
				return p
	var ac: Vector2i = arka.get_cell_atlas_coords(Vector2i(sx, cy))
	return atlas.get_pixel(ac.x * ts.x + tx, ac.y * ts.y + ty)


static func _serit(arka: TileMapLayer, atlas: Image, ts: Vector2i, sx: int, ys: Array, sol: bool, rng: RandomNumberGenerator, kap: Image = null, org: Vector2i = Vector2i.ZERO) -> Image:
	var h := ys.size() * ts.y
	var w := DIS + ts.x + IC
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	# renk sınırları: koyu kenar çizgisi için atlas karesinin en koyu rengi
	var koyu := Color(1, 1, 1)
	for i in ys.size():
		for ty in ts.y:
			for tx in ts.x:
				var p := _px(arka, atlas, ts, kap, org, sx, ys[i], tx, ty)
				if p.a > 0.5 and p.get_luminance() < koyu.get_luminance():
					koyu = p
	# kopma derinliği profili (kurs başına), dıştan içe px; eksi: dışa taşan tuğla
	var kurs_say := ceili(float(h) / KURS)
	var derin: Array = []
	var d := rng.randi_range(0, 3)
	for k in kurs_say:
		d += rng.randi_range(-3, 3)
		d = clampi(d, -5, 7)
		var v := d
		if rng.randf() < 0.12:
			v = rng.randi_range(8, 11)      # kopmuş bir tuğla deliği
		derin.append(v)
	# tuğla enine hizalama: dışa taşan pikseller kenarın içindeki tuğladan kopyalanır
	for y in h:
		var c: int = derin[y / KURS]
		var tile_i: int = y / ts.y
		for o in range(-DIS, ts.x):
			if o < c:
				continue
			var tx := o if o >= 0 else o + ts.x      # dışa taşan: aynı kurstan komşu piksel
			if not sol:
				tx = ts.x - 1 - tx
			var p := _px(arka, atlas, ts, kap, org, sx, ys[tile_i], tx, y % ts.y)
			if p.a < 0.5:
				continue
			img.set_pixel(o + DIS, y, p)
	# kenar çizgisi: boşluğa bakan opak pikseller koyulaşır
	var kopya := img.duplicate() as Image
	for y in h:
		for k in range(0, DIS + ts.x):
			if kopya.get_pixel(k, y).a > 0.5 and (k == 0 or kopya.get_pixel(k - 1, y).a < 0.5):
				img.set_pixel(k, y, koyu)
	# içe doğru noktalı gölge (iç sütunlar)
	for i in IC:
		for y in h:
			if rng.randf() < GOLGE[i]:
				if (y + i) % 2 == 0 or GOLGE[i] > 0.5:
					img.set_pixel(DIS + ts.x + i, y, Color(0, 0, 0, 0.4))
	if not sol:
		img.flip_x()
	return img
