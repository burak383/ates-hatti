## 12.47: bulut yedek ve taşıma kodu. Yedek oyuncunun çevrimiçi kimliğine (Firebase uid) bağlı ve imzalıdır.
## Buluttan gelen kayıt da cihazdaki gibi denetlenir: imza, sahibi, sınırlar, tanınan ürünler. Gerçek parayla alınan
## kalıcı ürünler yedekte yoktur; mağazanın "satın alımları geri yükle" yolundan gelir.
class_name Yedek

const KREDI_TAVAN := 30000         # bütün mağazanın fiyatından fazla (testler/magaza.gd denetler)
const ARA := 300000                # otomatik yedek en çok 5 dakikada bir (ms)
const HARF := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"      # karışan I, L, O, 0, 1 yok
const KOD_BOY := 12                # 31^12: 59 bit

static var durum := ""             # son işin kısa adı: "", "tamam", "cakisma", "baglanti"
static var _son := -ARA


## Çevrimiçi hesabı olan cihaz (Bulut830 oturum dosyası).
static func hesap_var() -> bool:
	return Sunucu.f != null and (Sunucu.f.uid != "" or Sunucu.f.dosya != "" and FileAccess.file_exists(Sunucu.f.dosya))


static func cihaz() -> String:
	return Skor.oyuncu_kimligi


# ------------------------------------------------------------------- içerik --

static func topla() -> Dictionary:
	return {"s": 1, "uid": Sunucu.f.uid, "acik_bolum": Ayar.acik_bolum, "dereceler": Ayar.dereceler, "rekorlar": Ayar.bolum_rekorlari,
		"madalyalar": Ayar.madalyalar, "kredi": Ayar.kredi, "islemler": Ayar.kredi_islemleri.slice(-200), "parcalar": Ayar.parcalar,
		"finaller": Ayar.finaller, "alinan": Ayar.yetenek_alinan, "takili": Ayar.yetenek_takili, "gorunum_acik": Ayar.gorunum_acik, "koleksiyon": Ayar.koleksiyon_odul, "dron_tecrube": Ayar.dron_tecrube, "sezon": Ayar.sezon, "etkinlik": Ayar.etkinlik,
		"egitim_bitti": Ayar.egitim_bitti, "basarim": Skor._acik, "sayac": Skor.sayac, "skorlar": Skor._skorlar,
		"yer": Marshalls.variant_to_base64(Surdur.al())}      # tür ve anahtarlar JSON'da bozulmasın


static func ozet() -> Dictionary:
	return {"bolum": Ayar.acik_bolum, "derece": Ayar.dereceler.size(), "kredi": Ayar.kredi, "basarim": Skor.acik_sayisi()}


static func _imza(uid: String, metin: String) -> String:
	return Kayit._imza("bulut-" + uid, metin)


static func paketle() -> String:
	var metin := JSON.stringify(topla())
	return metin + "\n" + _imza(Sunucu.f.uid, metin)


## İmzası ve sahibi tutan yedeğin içeriği, yoksa boş.
static func coz(veri: String, uid: String) -> Dictionary:
	var i := veri.rfind("\n")
	if i < 0 or veri.substr(i + 1) != _imza(uid, veri.left(i)):
		return {}
	var d = JSON.parse_string(veri.left(i))
	return d if d is Dictionary and d.get("uid") == uid and int(d.get("s", 0)) == 1 else {}


static func _sozluk(d: Dictionary, ad: String) -> Dictionary:
	return d[ad] if d.get(ad) is Dictionary else {}


static func _dizi(d: Dictionary, ad: String, uygun: Callable) -> Array:
	return d[ad].filter(uygun) if d.get(ad) is Array else []


## Çözülmüş yedeği cihazın ilerlemesinin yerine koyar. Ses, ekran ve kumanda ayarları cihazda kalır.
static func uygula(d: Dictionary) -> bool:
	if d.is_empty() or Kayit.yazma_kapali():
		return false
	Ayar.acik_bolum = clampi(int(d.get("acik_bolum", 1)), 1, Hikaye.SON)
	Ayar.dereceler = {}
	for k in _sozluk(d, "dereceler"):
		if int(k) in range(1, Hikaye.SON + 1) and str(d.dereceler[k]) in ["S", "A", "B", "C"]:
			Ayar.dereceler[int(k)] = str(d.dereceler[k])
	Ayar.bolum_rekorlari = {}
	for k in _sozluk(d, "rekorlar"):
		if int(k) in range(1, Hikaye.SON + 1):
			Ayar.bolum_rekorlari[int(k)] = clampi(int(d.rekorlar[k]), 0, 9999999)
	Ayar.madalyalar = {}
	for k in _sozluk(d, "madalyalar"):
		var m = d.madalyalar[k]
		if m is Dictionary and str(m.get("m")) in Meydan.MADALYA_AD and str(k).length() < 40:
			Ayar.madalyalar[str(k)] = {"m": str(m.m), "sure": int(m.get("sure", 1 << 30))}
	Ayar.kredi = clampi(int(d.get("kredi", 0)), 0, KREDI_TAVAN)
	for i in _dizi(d, "islemler", func(x): return x is String):
		if not i in Ayar.kredi_islemleri:      # bu cihazda verilmiş kredi yeniden verilmesin
			Ayar.kredi_islemleri.append(i)
	Ayar.parcalar = _dizi(d, "parcalar", func(x): return int(x) in Dunya.PARCA_BOLUM).map(func(x): return int(x))
	Ayar.finaller = int(d.get("finaller", 0)) & 7
	Ayar.yetenek_alinan = _dizi(d, "alinan", func(x): return x is String and Magaza.LISTE.any(func(y): return y.id == x))
	Ayar.yetenek_takili = _dizi(d, "takili", func(x): return x in Ayar.yetenek_alinan and x != "yuva").slice(0, Magaza.sinir())
	Ayar.sezon = Sezon.suz_sezon(d.get("sezon"))
	Ayar.etkinlik = Sezon.suz_etkinlik(d.get("etkinlik"))
	Ayar.dron_tecrube = Gorunum.tecrube_suz(d.get("dron_tecrube"))
	Ayar.gorunum_acik = _dizi(d, "gorunum_acik", func(x): return Gorunum.satilik(x) or Gorunum.LISTE.any(func(g): return g.id == x))
	Ayar.koleksiyon_odul = clampi(int(d.get("koleksiyon", 0)), 0, Magaza.ODUL.size())
	Ayar.egitim_bitti = bool(d.get("egitim_bitti", false))
	Skor._acik = {}
	for k in _sozluk(d, "basarim"):
		if Basarimlar.TANIM.has(k):
			Skor._acik[k] = int(d.basarim[k])
	Skor.sayac = Skor.sayac_oku(d.get("sayac"))
	Skor._skorlar = _dizi(d, "skorlar", func(k): return k is Dictionary and k.has("puan"))
	Surdur.koy(Marshalls.base64_to_variant(d.yer) if d.get("yer") is String and d.yer != "" else {})
	Skor._skorlari_kaydet()
	Skor._basarimlari_kaydet()
	return Ayar.kaydet()


# ------------------------------------------------------------------- bulut --

## Yedeği yazar. Bulutta başka cihazın yedeği varsa durum "cakisma" olur, `zorla` ile üstüne yazılır.
static func yaz(zorla := false) -> Dictionary:
	if not await Sunucu.f.nabiz():
		durum = "baglanti"
		return {"ok": false, "hata": ""}
	var r := await Sunucu.istek("/yedek/yaz", {"cihaz": cihaz(), "veri": paketle(), "ozet": JSON.stringify(ozet()), "zorla": zorla})
	durum = "tamam" if r.ok else ("cakisma" if r.hata == "cakisma" else "baglanti")
	if r.ok:
		_son = Time.get_ticks_msec()
	return r


## Bölüm bitince (Main._on_finished). Çevrimiçi hesabı olmayan oyuncuda hiçbir şey göndermez.
static func oto() -> void:
	if durum == "cakisma" or Time.get_ticks_msec() - _son < ARA or Kayit.yazma_kapali() or not hesap_var():
		return
	_son = Time.get_ticks_msec()
	await yaz()


## {"var": false} ya da {"var": true, "an": ms, "benim": bool, "ozet": {...}, "icerik": {...}}; bağlantı yoksa boş.
static func oku() -> Dictionary:
	if not await Sunucu.f.nabiz():
		return {}
	var r := await Sunucu.istek("/yedek/oku")
	if not r.ok:
		return {}
	if not r.get("var", false):
		return {"var": false}
	var o = JSON.parse_string(str(r.get("ozet", "")))
	return {"var": true, "an": float(r.an), "benim": r.cihaz == cihaz(), "ozet": o if o is Dictionary else {}, "icerik": coz(str(r.veri), Sunucu.f.uid)}


# ------------------------------------------------------------- taşıma kodu --
# Kod yalnız iki cihazda bilinir. Sunucuya kodun özeti ve kodla şifrelenmiş kimlik gider; sunucu kimliği okuyamaz.

static func _anahtar(kod: String, is_: String) -> PackedByteArray:
	return ("ah-" + is_ + "|" + kod).sha256_buffer()


static func duzelt(kod: String) -> String:
	var s := ""
	for h in kod.to_upper():
		if h in HARF:
			s += h
	return s


static func sifrele(metin: String, kod: String) -> String:
	var v := metin.to_utf8_buffer()
	var dolgu := 16 - v.size() % 16
	for i in dolgu:
		v.append(dolgu)
	var iv := Crypto.new().generate_random_bytes(16)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, _anahtar(kod, "sifre"), iv)
	v = iv + aes.update(v)
	aes.finish()
	return Marshalls.raw_to_base64(v + Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _anahtar(kod, "imza"), v))


static func ac(paket: String, kod: String) -> String:
	var v := Marshalls.base64_to_raw(paket)
	if v.size() < 64 or v.size() % 16 != 0:
		return ""
	var ic := v.slice(0, v.size() - 32)
	var c := Crypto.new()
	if not c.constant_time_compare(v.slice(v.size() - 32), c.hmac_digest(HashingContext.HASH_SHA256, _anahtar(kod, "imza"), ic)):
		return ""
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, _anahtar(kod, "sifre"), ic.slice(0, 16))
	var a := aes.update(ic.slice(16))
	aes.finish()
	return a.slice(0, a.size() - a[-1]).get_string_from_utf8()


## Eski telefon: önce yedek yazılır, sonra 15 dakikalık kod. Dönen: kod ya da "".
static func kod_uret() -> String:
	if not (await yaz()).ok:           # bulutta başka cihazın yedeği varsa önce oyuncu seçer (durum "cakisma")
		return ""
	var kod := ""
	while kod.length() < KOD_BOY:
		for b in Crypto.new().generate_random_bytes(16):
			if b < HARF.length() * 8 and kod.length() < KOD_BOY:      # eşit dağılsın
				kod += HARF[b % HARF.length()]
	var r := await Sunucu.istek("/tasima/kur", {"ozet": _anahtar(kod, "tasima").hex_encode(), "paket": sifrele(JSON.stringify(Sunucu.f.kayit()), kod)})
	return kod if r.ok else ""


## Yeni telefon: kodla gelen çevrimiçi kimliği bu cihaza yazar. Dönen: "" ya da hata yazısı. İlerlemeyi oku() getirir.
static func kod_kullan(ham: String) -> String:
	var kod := duzelt(ham)
	if kod.length() != KOD_BOY:
		return "Kod 12 harf ve rakamdır."
	var r := await Sunucu.istek("/tasima/al", {"ozet": _anahtar(kod, "tasima").hex_encode()}, false)
	if not r.ok:
		return {"kod": "Kod yanlış, kullanılmış ya da süresi dolmuş.", "yavas": "Çok deneme yapıldı. Bir saat sonra dene."}.get(r.hata, "Bağlantı yok. İnternetini kontrol et.")
	var d = JSON.parse_string(ac(str(r.get("paket", "")), kod))
	if not d is Dictionary or str(d.get("refresh", "")) == "":
		return "Kod çözülemedi. Eski telefonda yeni kod üret."
	return "" if await Sunucu.f.kimlik_al(d) else "Bağlantı yok. İnternetini kontrol et."
