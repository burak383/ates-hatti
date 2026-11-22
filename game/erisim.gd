## v5.32: erişilebilirlik (ışığa duyarlı epilepsi) için tek yer. AYARLAR > IŞIK
## HASSASİYETİ sayfasındaki ayarlar (Ayar.flas_azalt, yanip_yumusak, parlak_kisik,
## arka_sakin, sarsinti) oyunun her yanıp sönmesine / flaşına buradan ulaşır;
## dağınık `if Ayar...` yerine hep bu yardımcılar kullanılır.
##
## Hedef (güvenli mod): WCAG 2.3.1, saniyede 3'ten fazla parlaklık flaşı yok,
## büyük alanda doygun kırmızı flaş yok. Oyun okunurluğu korunur: uyarılar
## (dokunulmazlık, "!") hâlâ görünür, yalnız daha yavaş / yumuşak.
class_name Erisim
extends RefCounted

## EKRAN FLAŞLARI kademeleri.
const FLAS_NORMAL := 0
const FLAS_AZALTILMIS := 1
const FLAS_KAPALI := 2
## Büyük ışık flaşlarının (tam ekran perde, patlama ışığı, patron parçası
## parlaması) gücü kademeye göre.
const FLAS_CARPAN := [1.0, 0.4, 0.0]
## İsabet parlamasının (gövde rengi) gücü kademeye göre; KAPALI'da bile çok hafif
## bir ton kalır (düşman vurulduğu anlaşılsın, ama flaş olmasın).
const ISABET_CARPAN := [1.0, 0.5, 0.15]
## YUMUŞAK yanıp sönmede bir yarım döngünün en kısa süresi: 2^4 = 16 kare. Tam
## döngü 32 kare = 1,9 Hz (60 kare/sn), yani 3 Hz'in altında.
const EN_YAVAS_KAYMA := 4
## Ana ayar sayfasındaki "ÖZEL" durumu için kodlar.
const MOD_KAPALI := 0
const MOD_ACIK := 1
const MOD_OZEL := 2


static func flas_kademe() -> int:
	return clampi(Ayar.flas_azalt, 0, 2)


## Büyük ışık flaşlarının çarpanı (1: olduğu gibi, 0: hiç).
static func flas_carpan() -> float:
	return FLAS_CARPAN[flas_kademe()]


static func isabet_carpan() -> float:
	return ISABET_CARPAN[flas_kademe()]


static func yumusak() -> bool:
	return Ayar.yanip_yumusak


static func isik_kisik() -> bool:
	return Ayar.parlak_kisik


static func sakin() -> bool:
	return Ayar.arka_sakin


## `(t >> kayma) & 1` yerine: kare sayacından 0 / 1 yanıp sönme. YUMUŞAK açıkken
## yarım döngü en az 16 kare (en çok 1,9 Hz) olur.
static func bit(t: int, kayma: int) -> int:
	if Ayar.yanip_yumusak and kayma < EN_YAVAS_KAYMA:
		kayma = EN_YAVAS_KAYMA
	return (t >> kayma) & 1


## bit(t, kayma) == 0 mı (çoğu "göster / gizle" yanıp sönmesi).
static func yanip(t: int, kayma: int) -> bool:
	return bit(t, kayma) == 0


## Yanıp sönen şeyin alfa'sı: normalde `1.0 if bit else alt` (sert), YUMUŞAK'ta
## aynı hızda değil, 1,2 saniyelik bir döngüyle `alt` ile 1 arasında sinüs.
static func alfa(t: int, kayma: int, alt := 0.35) -> float:
	if not Ayar.yanip_yumusak:
		return 1.0 if (t >> kayma) & 1 else alt
	return lerpf(alt, 1.0, 0.5 - 0.5 * cos(float(t) * TAU / 72.0))


## Dokunulmazlık gibi "bir süre korunuyorsun" göstergesinin görünürlük alfa'sı.
## Normalde kareler arası sert yanıp sönme (1 kare görünür, 1 kare gizli, yani 30 Hz:
## eski oyun gibi); YUMUŞAK'ta sabit yarı saydam, yavaş (yaklaşık 1 Hz) nabızla.
static func dokunulmaz_alfa(kare: int) -> float:
	if not Ayar.yanip_yumusak:
		return 1.0 if kare & 1 == 0 else 0.0
	return 0.5 + 0.2 * (0.5 - 0.5 * cos(float(kare) * TAU / 60.0))


## Sert kızıl-beyaz geçişi sakinleştirir: `c` rengini `taban`a doğru çeker
## (flaş kademesine göre). KAPALI: tamamen taban.
static func renk_flas(taban: Color, c: Color) -> Color:
	return taban.lerp(c, flas_carpan())


## Parça / gövde parlaması için beyaza doğru çarpan renk (Color(2.4,2.4,2.4) gibi).
static func parlak_renk(c: Color) -> Color:
	return Color.WHITE.lerp(c, flas_carpan())


## v5.39: büyük patlama sprite dizisinin (patlama_b_0..15) beyaz çekirdek kareleri (0-2,
## geniş saf beyaz alan). EKRAN FLAŞLARI KAPALI'da bu kareler atlanır (patlama turuncu
## ateş topundan başlar); AZALTILMIŞ'ta gösterilir ama sönük turuncu tonla.
const PATLAMA_BEYAZ_KARE := 3


## Büyük patlamanın ilk gösterilecek karesi.
static func patlama_ilk_kare() -> int:
	return PATLAMA_BEYAZ_KARE if flas_kademe() == FLAS_KAPALI else 0


## Büyük patlama karesinin gövde rengi (çarpan): beyaz çekirdek karelerinde kademeye göre kısık.
static func patlama_kare_rengi(i: int) -> Color:
	if i < PATLAMA_BEYAZ_KARE and flas_kademe() == FLAS_AZALTILMIS:
		return Color(0.85, 0.62, 0.45)
	return Color.WHITE


## v5.42: küçük patlama sprite dizisinin (patlama_k_0..7) parlak çekirdek kareleri (2-3: sarı-beyaz).
## AZALTILMIŞ'ta sönük turuncu ton, KAPALI'da daha da sönük.
static func kucuk_patlama_rengi(i: int) -> Color:
	if i == 2 or i == 3:
		match flas_kademe():
			FLAS_AZALTILMIS:
				return Color(0.9, 0.68, 0.5)
			FLAS_KAPALI:
				return Color(0.75, 0.52, 0.4)
	return Color.WHITE


## ARKA PLAN EFEKTLERİ: SAKİN iken `normal` yerine `sakin` değeri.
static func arka(normal, sakin_deger):
	return sakin_deger if Ayar.arka_sakin else normal


# ----------------------------------------------------- EPİLEPSİ GÜVENLİ MOD ----

## Güvenli mod değerleri (hepsi birden).
const GUVENLI_SARSINTI := 25


## Hepsi güvenli değerde mi, hepsi varsayılanda mı, yoksa karışık mı.
static func mod() -> int:
	var guvenli: bool = Ayar.flas_azalt == FLAS_KAPALI and Ayar.yanip_yumusak and Ayar.parlak_kisik \
		and Ayar.arka_sakin and Ayar.sarsinti <= GUVENLI_SARSINTI
	if guvenli:
		return MOD_ACIK
	var varsayilan: bool = Ayar.flas_azalt == FLAS_NORMAL and not Ayar.yanip_yumusak and not Ayar.parlak_kisik \
		and not Ayar.arka_sakin and Ayar.sarsinti == Ayar.SARSINTI_VARSAYILAN
	return MOD_KAPALI if varsayilan else MOD_OZEL


## Epilepsi güvenli modu açar (hepsini güvenli değere çeker) ya da kapatır
## (hepsini varsayılana döndürür). Kaydetmez; çağıran `Ayar.ayar_degisti()` der.
static func mod_ayarla(acik: bool) -> void:
	Ayar.flas_azalt = FLAS_KAPALI if acik else FLAS_NORMAL
	Ayar.yanip_yumusak = acik
	Ayar.parlak_kisik = acik
	Ayar.arka_sakin = acik
	Ayar.sarsinti = GUVENLI_SARSINTI if acik else Ayar.SARSINTI_VARSAYILAN
