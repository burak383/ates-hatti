## v5.43: kullanıcının kanatlı silah kapsülü (eşya sayfası, esya_kapsul_0..3: 4 kareli dönüş).
## Cam ekranındaki tabanca silinmiştir; silah simgesi SilahIkon'dan ekranın ortasına çizilir (yalnız
## ekranın önden göründüğü 0. ve 1. karede). Yerdeki silah kutusu ve uçan kapsül aynı simge sistemini
## (SilahIkon.KUTU) kullanır. v5.42 kapsul_0..7 kareleri yalnız yedek (yeni kare yoksa).
## Kareler araclar/grafik/v543/esya_bitis.py ile üretilir.
class_name SilahKapsul
extends RefCounted

const KARE_SURE := 8      # fizik karesi / kare (4 kare = 32 kare, saniyede ~1,9 tur)
## Ekranın kare başına çapaya göre kayması (piksel); null: ekran yok / çok dar, simge çizilmez
const EKRAN := [Vector2(0, 0), Vector2(-1, 0), null, null]


## `ci`'nin _draw()'ında kapsülü `o` noktasına (cam ortası) çizer; `t`: silah türü (attrs & 0x0f),
## `f`: dünya kare sayacı. Sprite yoksa false (çağıran eski çizime düşer).
static func ciz(ci: CanvasItem, t: int, o: Vector2, f: float) -> bool:
	if Ayar.evren == 64:
		var bilgi_hd: Array = SilahIkon.KUTU.get(t, ["normal", Color.WHITE])
		var faz := 0.0 if Erisim.sakin() else f * TAU / 48.0
		if t == 5:
			var r := 12.0 + 0.45 * sin(faz)
			parca(ci, Rect2(o-Vector2.ONE*r,Vector2.ONE*r*2.0), Rect2(275,275,200,200))
		else:
			var en := 16.0 + 0.6 * sin(faz)
			parca(ci, Rect2(o-Vector2(en,10),Vector2(en*2,20)), Rect2(3,296,246,154))
			SilahIkon.ciz(ci, bilgi_hd[0], o-Vector2(5,5), bilgi_hd[1], 10.0/9.0, false)
		return true
	if Sprites.has("esya_kapsul_0"):
		var k := (int(f) / KARE_SURE) % 4
		Sprites.ust_ciz(ci, "esya_kapsul_%d" % k, o)
		var e = EKRAN[k]
		if e != null:
			var bilgi: Array = SilahIkon.KUTU.get(t, ["normal", Color.WHITE])
			SilahIkon.ciz(ci, bilgi[0], o + e + Vector2(-4.5, -4.5), bilgi[1], 1.0)
		return true
	if not Sprites.has("kapsul_0"):
		return false
	var bilgi2: Array = SilahIkon.KUTU.get(t, ["normal", Color.WHITE])
	var i := (int(f) / 5) % 8
	Sprites.ust_ciz(ci, "kapsul_%d" % i, o)
	# cam içi: simge koyu bir zemin üstünde okunur
	ci.draw_rect(Rect2(o + Vector2(-5, -5), Vector2(10, 10)), Color(0.0, 0.12, 0.18, 0.55))
	SilahIkon.ciz(ci, bilgi2[0], o + Vector2(-4.5, -4.5), bilgi2[1], 1.0)
	return true

# Kaynak koordinatları 500x500 tasarım alanında. Asıl çizim 1261x1247.
static var _atlas: Texture2D

static func parca(ci: CanvasItem, alan: Rect2, kaynak: Rect2, renk := Color.WHITE) -> void:
	if not _atlas:
		_atlas = load("res://assets/hd/ikmal07.png")
	var oran := _atlas.get_size() / 500.0
	ci.draw_texture_rect_region(_atlas,alan,Rect2(kaynak.position*oran,kaynak.size*oran),renk)
