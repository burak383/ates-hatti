## v5.62: EKRAN HIZI (AYARLAR > GÖRÜNTÜ VE SES): OTOMATİK / 60 / 90 / 120.
## Oyun mantığı hep 60 fizik karesi; görüntü fizik ara değerlemesiyle (physics_interpolation) istenen
## hızda akıcı çizilir. OTOMATİK = ekranın yenileme hızı (alınamazsa 60); dikey senkron açık.
class_name EkranHizi
extends RefCounted

const ADLAR := ["OTOMATİK", "60", "90", "120"]
const HZ := [0, 60, 90, 120]
## OTOMATİK: ekran kartı ekranın tam hızına yetişemiyorsa kareler 2,8 - 8 ms arasında gidip gelir ve görüntü titrer.
## O zaman hız ekranın tam bölenine iner (360 -> 180 -> 120), kareler eşit aralıkla gelir.
static var bolen := 1
static var sicak := false      # telefon aşırı ısındı (TelefonOlcum): 60 karede kal, kaliteyi düşür
static var _az := 0
static var _hz := 0
static var _son := Vector2i.ZERO     # çizilen kare, zaman (us)


## Şu an hedeflenen tazeleme hızı (Hz).
static func hedef_hz() -> int:
	var i := clampi(Ayar.ekran_hizi, 0, 3)
	if i > 0:
		return HZ[i]
	var r := DisplayServer.screen_get_refresh_rate()
	if r <= 1.0:
		return 60
	return clampi(roundi(r), 30, 60 if Ayar.pil or sicak else 1000)


## Engine.max_fps değeri. Dikey senkron ekranla aynı hızdaysa sınırlayıcı kapalıdır (0): ikisi birlikte
## kareleri eşit aralıkla vermez, görüntü titrer.
static func sinir() -> int:
	var hz := hedef_hz()
	var ekran := roundi(DisplayServer.screen_get_refresh_rate())
	if bolen > 1 and Ayar.ekran_hizi == 0:
		return roundi(hz / float(bolen))
	return 0 if hz == ekran and DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED else hz


## Saniyede bir çağrılır (Ekran). Üç ardışık saniye hız tutmazsa bir alt bölene geçer.
static func izle() -> void:
	var simdi := Vector2i(Engine.get_frames_drawn(), Time.get_ticks_msec())
	var fark := simdi - _son
	_son = simdi
	if hedef_hz() != _hz:      # pencere başka ekrana geçti ya da telefon hızını değiştirdi
		_hz = hedef_hz()
		sifirla()
	if fark.y < 500 or fark.y > 3000 or Ayar.ekran_hizi != 0 or not DisplayServer.window_is_focused():
		return
	var hedef := hedef_hz() / float(bolen)
	_az = _az + 1 if fark.x * 1000.0 / fark.y < hedef * 0.93 else 0
	if _az >= 3 and hedef_hz() / float(bolen + 1) >= 59.0:
		_az = 0
		bolen += 1


static func sifirla() -> void:
	bolen = 1
	_az = 0


static func uygula() -> void:
	if DisplayServer.get_name() == "headless":
		return
	# test / bot koşusunda (hızlı, sınırsız) sınırlama yok
	var a := OS.get_cmdline_args()
	if a.has("--fixed-fps") or a.has("--disable-vsync"):
		return
	if DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_ENABLED:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	if Engine.max_fps != sinir():
		Engine.max_fps = sinir()
