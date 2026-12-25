## v5.32: isabet geri bildirimi için ortak yardımcılar (statik, düğüm değil).
##   - Yüzey türü: vurulan şeyin neye benzediği (metal / organik / kalkan).
##     Kıvılcımın rengi ve çarpma sesi buna göre seçilir.
##   - İsabet parlaması: eskiden gövde 3 kare tam beyaz (modulate 2.2) oluyordu,
##     hızlı ateşte lekeye dönüyordu. Şimdi kısmi ve sönümlü (ARA ile sınırlı).
##   - Parlama yoğunluğu çarpanı: tek yer, `parlama_carpani()`.
class_name Isabet
extends RefCounted

enum { METAL, ORGANIK, KALKAN }

## Parlama: kaç kare sürer, en erken ne kadar sonra yeniden tetiklenebilir.
## 6 karelik ara: arka arkaya vuruşlar tek parlamaya birleşir (lazer, makineli),
## parlamanın ardından en az 3 kare normal renk görünür.
const PARLA_KARE := 3
const PARLA_ARA := 6
## Parlamanın en güçlü karedeki beyaza karışım oranı (1.0 tam beyaz olurdu).
const PARLA_TEPE := 0.7
## Tam karışımda gövde rengi çarpanı (eski değer).
const PARLA_PARLAK := 2.2
## Parçaların / iskeletin üstüne bindirilen toplamalı parlamanın eski tepe değeri.
const KAPLAMA_TEPE := 2.6

## Gerçek bir hedefin yüzeyi organik sayılan betikler (dosya adı). Geri kalan
## hepsi metaldir (robot, makine, zırh).
const ORGANIK_BETIK := ["asker", "bombaci", "keskin_nisanci", "arka_topcu", "uzayli", "yaratik",
	"ara_kaya", "ara_bataklik_yaratigi", "ara_kurbaga_kral", "ara_dev_salyangoz", "ara_kovan_muhafizi",
	"boss_kum_solucani", "boss_kanal_yiyici", "boss_biyo_cekirdek", "boss_ana_yengec", "boss_derin_kraken",
	"boss_orman_ruhu", "boss_yuruyen_kovan", "boss_kovan_cekirdegi", "boss_kovan_zihni",
	"boss_tohum_kovani", "boss_kadim_bekci", "ara_uy_gok", "ara_uy_salyangoz", "boss_uy_tepegoz", "boss_uy_yurutec",
	"boss_uy_arcura", "boss_uy_karanlik", "boss_uy_birlesen"]

## Silah kimliği -> kıvılcım ölçeği (1.0: 8 parça). Makineli küçük, roket büyük.
const SILAH_OLCEK := { "normal": 1.2, "hizli": 1.0, "yayilim": 1.0, "lazer": 1.2, "alev": 1.0,
	"gudumlu": 1.5, "simsek": 1.5, "roket": 2.5, "sekme": 2.5 }

## Bu kare içinde bir mermi zırha / gövde plakasına çarptı mı (kalkan sekmesi).
## Hedefin vur() işlevi "hit" sesini çalarken `sekme()` ile işaretler; mermi
## çarpma sonrası okur ve sıfırlar.
static var sekme_bayragi := false

## Kıvılcım bütçesi: bir fizik karesinde en çok bu kadar isabet parçası doğar.
const KARE_BUTCESI := 28
static var _butce_kare := -1
static var _butce := 0


## Ayar.flas_azalt bağlanınca parlama yoğunluğunun çarpanı (1.0: olduğu gibi,
## 0.0: hiç parlama yok). Şimdilik Ayar'a bağlı değil.
static func parlama_carpani() -> float:
	# v5.32: EKRAN FLAŞLARI kademesine göre (NORMAL 1, AZALTILMIŞ 0,5, KAPALI 0,15)
	return Erisim.isabet_carpan()


## `kalan` karelik parlamanın o karedeki beyaza karışım oranı (0..PARLA_TEPE).
## 3 ve üstü en güçlü, sonra söner: 0.7, 0.45, 0.2.
static func parlama_gucu(kalan: int) -> float:
	if kalan <= 0:
		return 0.0
	var g := PARLA_TEPE if kalan >= 3 else (0.45 if kalan == 2 else 0.2)
	return g * clampf(parlama_carpani(), 0.0, 1.0)


## Gövdenin çarpanlı rengi (modulate). `kalan` <= 0 ise `taban`.
static func parlama_rengi(kalan: int, taban := Color.WHITE) -> Color:
	var g := parlama_gucu(kalan)
	if g <= 0.0:
		return taban
	var k := 1.0 + (PARLA_PARLAK - 1.0) * g
	return Color(taban.r * k, taban.g * k, taban.b * k, taban.a)


## Parçaya / iskelet örgüsüne bindirilen toplamalı parlamanın gücü (0 kapalı).
static func kaplama_gucu(kalan: int) -> float:
	return KAPLAMA_TEPE * parlama_gucu(kalan)


## Vurulan hedefin yüzeyi (hedef `yuzey_turu()` bilirse onu kullanır).
static func yuzey(hedef) -> int:
	if hedef == null or not is_instance_valid(hedef):
		return METAL
	if hedef.has_method("yuzey_turu"):
		return hedef.yuzey_turu()
	return betik_yuzeyi(hedef)


## Betiğin dosya adından yüzey (ORGANIK_BETIK listesi).
static func betik_yuzeyi(hedef) -> int:
	var s = hedef.get_script()
	if s != null and s.resource_path.get_file().get_basename() in ORGANIK_BETIK:
		return ORGANIK
	return METAL


## Zırhlı hedefin vur()'u: çarpma sesi + kalkan işareti.
static func sekme(dunya) -> void:
	sekme_bayragi = true
	dunya.ses("hit")


## Yüzeye göre hasar (çarpma) sesi olayı.
static func ses_hasar(hedef) -> String:
	return "hit_organic" if yuzey(hedef) == ORGANIK else "hit_metal"


## Yüzeye göre düşman ölüm sesi olayı.
static func ses_olum(hedef) -> String:
	return "enemy_down_organic" if yuzey(hedef) == ORGANIK else "enemy_down_metal"


## Bir mermi (silah kimliği `kimlik`, seviyesi `seviye`) isabetinde kaç parça.
static func parca_sayisi(kimlik: String, seviye: int) -> int:
	var o: float = SILAH_OLCEK.get(kimlik, 1.0) * (1.0 + 0.15 * (seviye - 1))
	return maxi(8, roundi(8.0 * o))


## Karedeki kıvılcım bütçesinden `n` parça ister; aşırı yüklenmede azaltılmış
## (en az 3) bir sayı döner, bütçe bitmişse 0.
static func butce(n: int) -> int:
	var f := Engine.get_physics_frames()
	if f != _butce_kare:
		_butce_kare = f
		_butce = 0
	var kalan := KARE_BUTCESI - _butce
	if kalan < 3:
		return 0
	var ver := mini(n, kalan)
	_butce += ver
	return ver
