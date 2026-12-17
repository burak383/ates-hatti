## v5.32: oyun hissi geri bildirimi, tek yerden: kamera sarsıntısı (trauma),
## gamepad titreşimi ve flaş azaltma sorgusu. Hepsi Ayar değerlerine uyar
## (Ayar.sarsinti, Ayar.titresim, Ayar.flas_azalt; AYARLAR > GÖRÜNTÜ VE SES).
## Statik işlevlerdir; `d` her zaman Dunya'dır (null olabilir, sessizce çıkar).
class_name GeriBildirim
extends RefCounted

## Sarsıntı ayarının "ORTA" değeri; çarpan = ayar / ORTA (0 = kapalı, 2 = çok güçlü).
const SARSINTI_ORTA := 50.0
## Gamepad: aynı cihazda art arda gelen istekler için en kısa ara (ms) tablosu
## silah başına; [zayıf, güçlü, süre sn, en az ara ms]
const ATES_TITRESIM := {
	"normal": [0.14, 0.0, 0.03, 0],
	"hizli": [0.10, 0.0, 0.025, 170],      # makineli: sürekli vızıltı değil, seyrek vuruş
	"yayilim": [0.22, 0.12, 0.05, 0],
	"lazer": [0.14, 0.08, 0.04, 0],
	"alev": [0.10, 0.0, 0.03, 160],
	"gudumlu": [0.14, 0.0, 0.03, 0],
	"roket": [0.15, 0.45, 0.09, 0],
	"simsek": [0.16, 0.10, 0.04, 0],
	"sekme": [0.14, 0.30, 0.07, 0],
}

# cihaz kimliği -> [bitiş ms, güç]: şiddetli bir titreşim sürerken hafif
# olanı (ateş) onu ezmesin
static var _titresim := {}
static var _ates_son := {}


# ------------------------------------------------------------ ayarlar ----

## 0 = sarsıntı kapalı, 1 = orta (varsayılan), 2 = en güçlü.
static func sarsinti_carpani() -> float:
	return clampf(float(Ayar.sarsinti) / SARSINTI_ORTA, 0.0, 2.0)


## EKRAN FLAŞLARI NORMAL dışında mı (AZALTILMIŞ ya da KAPALI).
static func flas_azalt() -> bool:
	return Ayar.flas_azalt > 0


## Tam ekran / büyük ışık parlamalarının gücü için çarpan (Erisim.flas_carpan:
## NORMAL 1, AZALTILMIŞ 0,4, KAPALI 0).
static func flas_olcek() -> float:
	return Erisim.flas_carpan()


# ------------------------------------------------------------- kamera ----

## Kamera sarsıntısı ekler (trauma, 0-1). `yon`: patlama ya da tepme yönü,
## boş değilse kısa bir "tekme" de verir. `tavan`: bu çağrının çıkarabileceği
## en yüksek trauma (art arda patlamalar sınırsız birikmesin).
static func sars(d, trauma: float, yon := Vector2.ZERO, tavan := 1.0) -> void:
	if d == null or not is_instance_valid(d) or d.kamera == null:
		return
	d.kamera.trauma_ekle(trauma, yon, tavan, false)


## Bir noktadaki olay için: ekran ortasından uzaklaştıkça sarsıntı azalır,
## ekranın çok dışındaki olay hiç sarsmaz.
static func sars_konum(d, p: Vector2, trauma: float, yon := Vector2.ZERO, tavan := 1.0) -> void:
	if d == null or not is_instance_valid(d):
		return
	var orta: Vector2 = d.cam + Dunya.VIEW * 0.5
	var f := clampf(1.0 - (p.distance_to(orta) - 140.0) / 200.0, 0.0, 1.0)
	if f > 0.0:
		sars(d, trauma * f, yon, tavan)


## Büyük patlama (roket, bomba, taret, araç): ekran sarsılır, yakındaki oyuncunun padı titrer.
static func patlama(d, p: Vector2, buyuk: bool) -> void:
	if not buyuk or d == null:
		return
	sars_konum(d, p, 0.6, Vector2.ZERO, 0.6)
	for o in d.oyuncular:
		if is_instance_valid(o) and o.canli():
			var uzak: float = o.global_position.distance_to(p)
			if uzak < 110.0:
				var f := 1.0 - uzak / 110.0
				titret(o, 0.2 + 0.2 * f, 0.4 + 0.4 * f, 0.18)


## Patron öldü (her patronun _start_death'inden): en büyük sarsıntı ve uzun titreşim.
static func patron_oldu(d) -> void:
	if d == null:
		return
	sars(d, 0.8)
	for o in d.oyuncular:
		if is_instance_valid(o):
			titret(o, 0.5, 1.0, 0.8)


## Oyuncu vuruldu (Dunya.oyuncu_vuruldu'dan): orta sarsıntı, güçlü kısa titreşim.
static func oyuncu_vuruldu(d, o, olumcul: bool) -> void:
	sars(d, 0.65 if olumcul else 0.5)
	titret(o, 0.7 if olumcul else 0.6, 1.0 if olumcul else 0.8, 0.5 if olumcul else 0.25)


## v5.35: tam ekran flaş (patron ölümü). Gücü EKRAN FLAŞLARI ayarıyla çarpılır:
## AZALTILMIŞ 0,4x, KAPALI hiç çıkmaz. `sure`: sönme süresi (sn).
static func flas(d, renk: Color, guc: float, sure: float) -> void:
	var f := flas_olcek()
	if d == null or not is_instance_valid(d) or f <= 0.0:
		return
	d.flas(renk, guc * f, sure)


## Zırhlı aracın topu: namlu yönünün tersine tekme.
static func arac_topu(d, o, yon: Vector2) -> void:
	sars(d, 0.3, -yon)
	titret(o, 0.3, 0.7, 0.12)


# ----------------------------------------------------------- titreşim ----

## Oyuncunun atışı: silaha göre çok kısa ve hafif; sık atanlarda seyrek.
static func ates_titresim(o, kimlik: String) -> void:
	var t: Array = ATES_TITRESIM.get(kimlik, ATES_TITRESIM["normal"])
	var simdi := Time.get_ticks_msec()
	var anahtar: int = o.no if o != null else 0
	if simdi - int(_ates_son.get(anahtar, -100000)) < int(t[3]):
		return
	_ates_son[anahtar] = simdi
	titret(o, float(t[0]), float(t[1]), float(t[2]))


## Oyuncunun padını titretir (oyuncu `o`: Oyuncu düğümü). Tek oyuncuda bağlı
## bütün padler, iki oyuncuda her oyuncunun kendi padi (1. oyuncu ilk pad,
## 2. oyuncu ikinci pad: main.gd'deki girdi eşlemesiyle aynı). Pad yoksa,
## bot / headless koşuda ya da ayar kapalıyken hiçbir şey yapmaz.
static func titret(o, zayif: float, guclu: float, sure: float) -> void:
	if not Ayar.titresim or o == null or not is_instance_valid(o):
		return
	var d = o.dunya
	if d == null or d.denetci != null or d.duraklatildi or DisplayServer.get_name() == "headless":
		return
	if OS.has_feature("mobile") and o.no == 1:
		Input.vibrate_handheld(clampi(roundi(sure*500), 8, 70), clampf(maxf(zayif,guclu),0.12,1.0))
	var pads: Array = Input.get_connected_joypads()
	if pads.is_empty():
		return
	var cihazlar: Array = pads
	if d.oyuncular.size() > 1:
		cihazlar = [pads[o.no - 1]] if o.no - 1 < pads.size() else []
	var simdi := Time.get_ticks_msec()
	var guc := maxf(zayif, guclu)
	for dev in cihazlar:
		var e: Array = _titresim.get(dev, [0, 0.0])
		if simdi < int(e[0]) and guc < float(e[1]):
			continue          # daha şiddetli bir titreşim sürüyor
		_titresim[dev] = [simdi + roundi(sure * 1000.0), guc]
		Input.start_joy_vibration(dev, clampf(zayif, 0.0, 1.0), clampf(guclu, 0.0, 1.0), sure)


## Bütün titreşimleri keser (duraklatma, bölüm sonu, ayar kapatma).
static func durdur() -> void:
	_titresim.clear()
	for dev in Input.get_connected_joypads():
		Input.stop_joy_vibration(dev)
