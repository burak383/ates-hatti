## Duvar saatindeki kareleri ölçer. Yalnız görüntü bütçesini değiştirir.
extends RefCounted
var zaman := 0
var pencere := 0.0
var kare := 0
var agir := 0
var rahat := 0
var gecis := 3.0
var geri := 12

func sifirla() -> void:
	zaman = 0
	pencere = 0.0
	kare = 0
	agir = 0
	rahat = 0
	gecis = 3.0

func karar(fps: float, hedef: float, kalite: int, tavan: int) -> int:
	agir = agir + 1 if fps < hedef * 0.86 else 0
	rahat = rahat + 1 if fps >= hedef * 0.965 else 0
	if (agir >= 3 and kalite > 0) or kalite > tavan:
		sifirla()
		return kalite - 1
	if rahat >= geri and kalite < tavan:
		# Aynı yerde sürekli kalite değişmesini önle.
		geri = mini(60,geri * 2)
		sifirla()
		return kalite + 1
	return kalite

func izle(aktif: bool) -> void:
	if not aktif or not Ayar.uyarlanir or Ayar.pil or EkranHizi.kis_suruyor() or DisplayServer.get_name() == "headless":
		if zaman != 0:
			sifirla()
		return
	var an := Time.get_ticks_usec()
	var dt := (an - zaman) / 1000000.0
	if zaman == 0 or dt > 0.50:
		sifirla()
		zaman = an
		return
	zaman = an
	if gecis > 0.0:
		gecis -= dt
		return
	kare += 1
	pencere += dt
	if pencere < 1.0:
		return
	var hedef := minf(120.0, EkranHizi.hedef_hz() / float(EkranHizi.bolen))    # 144-360 Hz ekranda kalite boşuna düşmesin
	var fiziksel := DisplayServer.screen_get_refresh_rate()
	if fiziksel > 1.0:
		hedef = minf(hedef,fiziksel)
	var mevcut := Ayar.etkin_kalite()
	var yeni := karar(kare / pencere,hedef,mevcut,0 if EkranHizi.sicak else (1 if OS.has_feature("mobile") else 2))
	kare = 0
	pencere = 0.0
	if yeni != mevcut:
		Ayar.anlik_kalite = yeni
		Ayar.degisti.emit()
