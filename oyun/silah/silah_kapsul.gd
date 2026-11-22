## v5.42: kullanıcının silah kapsülü çizimi (efekt sayfası, satır 3): kapsul_0..7 kareleri
## (içindeki tüfek silinmiş, cam boş). Silah simgesi SilahIkon'dan camın ortasına çizilir; böylece
## yerdeki silah kutusu ve uçan kapsül aynı simge sistemini (SilahIkon.KUTU) kullanır.
class_name SilahKapsul
extends RefCounted

const KARE_SURE := 5      # fizik karesi / kare (8 kare = 40 kare, saniyede 1,5 tur)


## `ci`'nin _draw()'ında kapsülü `o` noktasına (cam ortası) çizer; `t`: silah türü (attrs & 0x0f),
## `f`: dünya kare sayacı. Sprite yoksa false (çağıran eski çizime düşer).
static func ciz(ci: CanvasItem, t: int, o: Vector2, f: float) -> bool:
	if not Sprites.has("kapsul_0"):
		return false
	var bilgi: Array = SilahIkon.KUTU.get(t, ["normal", Color.WHITE])
	var renk: Color = bilgi[1]
	var i := (int(f) / KARE_SURE) % 8
	Sprites.ust_ciz(ci, "kapsul_%d" % i, o)
	# cam içi: simge koyu bir zemin üstünde okunur
	ci.draw_rect(Rect2(o + Vector2(-5, -5), Vector2(10, 10)), Color(0.0, 0.12, 0.18, 0.55))
	SilahIkon.ciz(ci, bilgi[0], o + Vector2(-4.5, -4.5), renk, 1.0)
	return true
