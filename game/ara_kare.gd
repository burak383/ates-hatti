## 12.28: HD düşman karelerinin ara kareleri (araclar/grafik/hd_oto/ara_kare.py).
## Çizilen kare değişince yeni kareden önce geçişin iki ara karesi görünür; oyun mantığı bunu bilmez.
## Geçiş, bir önceki karenin süresine uyar: hızlı koşuda 2-4, yavaş nefeste en çok 9 fizik karesi sürer.
class_name AraKare

const SUTUN := 8
static var tablo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/ara_kare.json"))
static var _cift := {}          # "A>B" -> [dizi adı, ilk hücre]
static var _atlas := {}


## Bu düğümde `kare` çizilecek: ara kare gerekiyorsa [dizi adı, hücre], yoksa boş.
static func sec(n: Node, kare: String) -> Array:
	if _cift.is_empty():
		for ad in tablo:
			for c in tablo[ad].cift:
				_cift[c] = [ad, int(tablo[ad].cift[c])]
	var simdi := Engine.get_physics_frames()
	if not n.has_meta("ara"):
		n.set_meta("ara", [kare, "", simdi, 6])      # çizilen kare, geçiş, başladığı an, önceki süre
		return []
	var m: Array = n.get_meta("ara")
	if m[0] != kare:
		m[1] = m[0] + ">" + kare
		m[0] = kare
		m[3] = simdi - m[2]
		m[2] = simdi
	var gecen: int = simdi - m[2]
	var sure := clampi(roundi(m[3] * 0.7), 2, 9)
	if gecen >= sure or not _cift.has(m[1]):
		return []
	var v: Array = _cift[m[1]]
	return [v[0], v[1] + int(gecen * 2 >= sure)]


## piyade, nobet ve mekanik için ara atlas. Asıl atlasın ölçüsünü bildirir: çizen düğümün ölçeği hiç değişmez,
## yoksa fizik ara değerlemesi gövdeyi bir kareliğine büyütüp küçültür.
static func atlas(ad: String) -> Texture2D:
	if not _atlas.has(ad):
		var im: Image = load("res://assets/hd/%s_ara.webp" % ad)
		_atlas[ad] = CizHD.doku(im)
		_atlas[ad].set_size_override(Vector2i(Vector2(im.get_size()) / float(tablo[ad].kat)))
	return _atlas[ad]


## Hücrenin şeritteki yeri.
static func hucre(ad: String, i: int) -> Rect2:
	var b: Array = tablo[ad].boy
	return Rect2(i % SUTUN * b[0], i / SUTUN * b[1], b[0], b[1])
