## v5.62: EKRAN HIZI (AYARLAR > GÖRÜNTÜ VE SES): OTOMATİK / 60 / 90 / 120.
## Oyun mantığı hep 60 fizik karesi; görüntü fizik ara değerlemesiyle (physics_interpolation) istenen
## hızda akıcı çizilir. OTOMATİK = ekranın yenileme hızı (alınamazsa 60); dikey senkron açık.
class_name EkranHizi
extends RefCounted

const ADLAR := ["OTOMATİK", "60", "90", "120"]
const HZ := [0, 60, 90, 120]


## Şu an hedeflenen tazeleme hızı (Hz).
static func hedef_hz() -> int:
	var i := clampi(Ayar.ekran_hizi, 0, 3)
	if i > 0:
		return HZ[i]
	var r := DisplayServer.screen_get_refresh_rate()
	if r <= 1.0:
		return 60
	return clampi(roundi(r), 30, 60 if Ayar.pil else 240)


static func uygula() -> void:
	if DisplayServer.get_name() == "headless":
		return
	# test / bot koşusunda (hızlı, sınırsız) sınırlama yok
	var a := OS.get_cmdline_args()
	if a.has("--fixed-fps") or a.has("--disable-vsync"):
		return
	if DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_ENABLED:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	var hz := hedef_hz()
	if Engine.max_fps != hz:
		Engine.max_fps = hz
