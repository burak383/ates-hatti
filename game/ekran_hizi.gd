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
	if fark.y < 500 or fark.y > 3000 or not DisplayServer.window_is_focused():
		return
	if OS.has_feature("mobile") and bolen == 1 and kis_dene(fark.x * 1000.0 / fark.y, minf(hedef_hz(), DisplayServer.screen_get_refresh_rate()), Ekran.ic) \
			or Ayar.ekran_hizi != 0:
		return
	var hedef := hedef_hz() / float(bolen)
	_az = _az + 1 if fark.x * 1000.0 / fark.y < hedef * 0.93 else 0
	if _az >= 3 and hedef_hz() / float(bolen + 1) >= 59.0:
		_az = 0
		bolen += 1


## 12.63: telefonda 90 ve 120 Hz tutmuyorsa çizim çözünürlüğü adım adım iner (en az 3 kat, 1278x720). En altta da hız
## artmadıysa engel çizim yükü değildir: çözünürlük geri gelir ve bir daha denenmez. Deneme sürüyorsa true.
static var kis := 0
static var _kis_az := 0
static var _kis_ilk := 0.0
static var _kis_bitti := false

static func kis_dene(hiz: float, hedef: float, kat: int) -> bool:
	if _kis_bitti or hedef < 89.0 or hiz >= hedef * 0.9 or (kis == 0 and kat <= 3):
		_kis_az = 0
		return false
	_kis_az += 1
	if _kis_az >= 3:
		_kis_az = 0
		if kis == 0:
			_kis_ilk = hiz
		if kat > 3:
			kis += 1
		else:
			_kis_bitti = true
			if hiz < _kis_ilk * 1.15:
				kis = 0
	return true


## Görüntü bütçesi, çözünürlük denemesi bitene kadar kaliteye dokunmaz.
static func kis_suruyor() -> bool:
	return _kis_az > 0


static func sifirla() -> void:
	bolen = 1
	_az = 0
	kis = 0
	_kis_az = 0
	_kis_bitti = false


static func uygula() -> void:
	if DisplayServer.get_name() == "headless":
		return
	# test / bot koşusunda (hızlı, sınırsız) sınırlama yok
	var a := OS.get_cmdline_args()
	if a.has("--fixed-fps") or a.has("--disable-vsync"):
		return
	_androidden_iste()
	if DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_ENABLED:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	if Engine.max_fps != sinir():
		Engine.max_fps = sinir()


static var _istenen := -1

## 12.63: Android birçok telefonda istemeyen oyunu 60 Hz'de tutar. Ekranın aynı çözünürlükteki kiplerinden istenen hızı
## aşmayan en hızlısı pencereye yazılır; OTOMATİK 120'ye kadar ister.
static func _androidden_iste() -> void:
	var hz: int = 60 if sicak or (Ayar.pil and Ayar.ekran_hizi == 0) else (HZ[Ayar.ekran_hizi] if Ayar.ekran_hizi > 0 else 120)
	if hz == _istenen or not Engine.has_singleton("AndroidRuntime"):
		return
	_istenen = hz
	var rt = Engine.get_singleton("AndroidRuntime")
	var ac = rt.getActivity()
	if ac == null:
		return
	ac.runOnUiThread(rt.createRunnableFromGodotCallable(func() -> void:
		var ekran = ac.getWindowManager().getDefaultDisplay()
		var simdi = ekran.getMode()
		var sec = null
		for m in ekran.getSupportedModes():
			if m.getPhysicalWidth() == simdi.getPhysicalWidth() and m.getPhysicalHeight() == simdi.getPhysicalHeight() \
					and m.getRefreshRate() < hz + 1.0 and (sec == null or m.getRefreshRate() > sec.getRefreshRate()):
				sec = m
		if sec:
			var ozellik = ac.getWindow().getAttributes()
			ozellik.preferredDisplayModeId = sec.getModeId()
			ac.getWindow().setAttributes(ozellik)))
