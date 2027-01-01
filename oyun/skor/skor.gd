## v5.5 autoload "Skor": en iyiler sıralaması ve başarımlar.
##
## Oyunun geri kalanı yalnızca bu arayüzü kullanır; verinin nerede durduğu
## (bu bilgisayar ya da bir sunucu) burada saklıdır. Böylece çevrimiçi oyun
## geldiğinde yalnızca SkorSunucusu doldurulur, oyun kodu değişmez:
##   siraya_girer(puan, mod) -> bool      ilk 10'a giriyor mu
##   kaydet(ad, puan, bolum, mod) -> int  sıralamaya ekler, sırası (1..10)
##   liste(mod) -> Array                  yerel ilk 10 (en iyiden)
##   cevrimici_iste(mod)                  sunucudan ilk 10 ister; cevap
##                                        `cevrimici_liste` sinyaliyle gelir
##   olay(ad, veri)                       oyun olayları -> başarımlar
##   acik(id) -> bool, acilma_tarihi(id)
## Sinyaller: basarim_acildi(tanim), cevrimici_liste(mod, liste, hata)
##
## Her kayıt bir sözlüktür (SkorSunucusu ile aynı alanlar, bkz. PROTOKOL.md):
##   ad, puan, bolum, mod ("1P"/"2P"), zorluk, surum, tarih (unix),
##   oyuncu (bu kurulumun kalıcı kimliği), kimlik (kaydın kendi kimliği)
## Yerel dosyalar: user://skorlar.json, user://basarimlar.json, user://profil.cfg
## Test botu, --input ile oynatılan testler ve --god: hiçbir şey kaydedilmez.
extends Node

signal basarim_acildi(tanim: Dictionary)
signal cevrimici_liste(mod: String, liste: Array, hata: String)

const SINIR := 10
const SKOR_DOSYA := "user://skorlar.json"
const BASARIM_DOSYA := "user://basarimlar.json"
const PROFIL := "user://profil.cfg"

var etkin := true                    # main.gd testlerde kapatır
var oyuncu_kimligi := ""
var son_ad := ""
var _skorlar: Array = []
var _acik := {}                      # id -> unix zamanı
var sayac := {}                      # kalıcı sayaçlar (düşman, sandık, silahlar...)
var sunucu: SkorSunucusu


func _ready() -> void:
	var a := Kayit.arglar()
	if a.has("--test-botu") or a.has("--input") or a.has("--god"):
		etkin = false
	_profil_yukle()
	_skorlari_yukle()
	_basarimlari_yukle()
	sunucu = SkorSunucusu.new()
	add_child(sunucu)
	sunucu.kur(oyuncu_kimligi)
	sunucu.liste_geldi.connect(func(m, l, h): cevrimici_liste.emit(m, l, h))


# --------------------------------------------------------------- profil --

func _profil_yukle() -> void:
	var cfg := Kayit.cfg_yukle(PROFIL)
	oyuncu_kimligi = str(cfg.get_value("profil", "kimlik", ""))
	son_ad = str(cfg.get_value("profil", "ad", ""))
	if oyuncu_kimligi == "":
		oyuncu_kimligi = _yeni_kimlik()
		_profil_kaydet()


func _profil_kaydet() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("profil", "kimlik", oyuncu_kimligi)
	cfg.set_value("profil", "ad", son_ad)
	Kayit.cfg_kaydet(cfg, PROFIL)


static func _yeni_kimlik() -> String:
	var r := RandomNumberGenerator.new()
	r.randomize()
	var s := ""
	for i in 16:
		s += "%02x" % r.randi_range(0, 255)
	return s


# ------------------------------------------------------------- sıralama --

func _skorlari_yukle() -> void:
	var d = Kayit.json_goc(Kayit.json_yukle(SKOR_DOSYA), "skorlar")      # v1: çıplak dizi, v2: {kayit_surumu, skorlar}
	if d is Array:
		_skorlar = d.filter(func(k): return k is Dictionary and k.has("puan"))


func _skorlari_kaydet() -> void:
	Kayit.json_kaydet(SKOR_DOSYA, {"kayit_surumu": Kayit.SURUM, "skorlar": _skorlar})


## Bir moddaki ilk 10, en iyiden ("" = hepsi bir arada).
func liste(mod := "") -> Array:
	var l := _skorlar.filter(func(k): return mod == "" or k.get("mod", "1P") == mod)
	l.sort_custom(func(a, b): return int(a.puan) > int(b.puan))
	return l.slice(0, SINIR)


func siraya_girer(puan: int, mod := "1P") -> bool:
	if not etkin or puan <= 0:
		return false
	var l := liste(mod)
	return l.size() < SINIR or puan > int(l[-1].puan)


## Sıralamaya ekler; sırası (1..10, girmediyse 0). Sunucu ayarlıysa oraya da
## gönderir (gönderilemezse sırada bekler, sonra yeniden dener).
func kaydet(ad: String, puan: int, bolum: int, mod := "1P") -> int:
	if not etkin:
		return 0
	ad = ad.strip_edges().to_upper()
	if ad == "":
		ad = "ASKER"
	son_ad = ad
	_profil_kaydet()
	var k := {"ad": ad, "puan": puan, "bolum": bolum, "mod": mod, "zorluk": Ayar.ADLAR[Ayar.zorluk],
		"surum": str(ProjectSettings.get_setting("application/config/version", "")),
		"tarih": int(Time.get_unix_time_from_system()), "oyuncu": oyuncu_kimligi, "kimlik": _yeni_kimlik()}
	_skorlar.append(k)
	# her modun ilk 10'u kalır
	var kalan: Array = []
	for m in ["1P", "2P"]:
		kalan += liste(m)
	_skorlar = kalan
	_skorlari_kaydet()
	sunucu.gonder(k)
	var l := liste(mod)
	for i in l.size():
		if l[i].kimlik == k.kimlik:
			olay("siralama", i + 1)
			return i + 1
	return 0


func cevrimici_iste(mod := "1P") -> void:
	sunucu.liste_iste(mod)


# ------------------------------------------------------------ başarımlar --

func _basarimlari_yukle() -> void:
	var d = Kayit.json_yukle(BASARIM_DOSYA)      # v1 ve v2 aynı alanlar (acik, sayac); v2 + kayit_surumu
	if d is Dictionary:
		_acik = d.get("acik", {})
		sayac = sayac_oku(d.get("sayac"))


## JSON bütün sayıları ondalıklı getirir; `1 in [1.0]` yanlıştır: aynı silah her açılışta yeniden sayılırdı.
static func sayac_oku(d) -> Dictionary:
	var out := {}
	for k in (d if d is Dictionary else {}):
		if d[k] is float or d[k] is int:
			out[str(k).left(40)] = int(d[k])
		elif d[k] is Array:
			var l := []
			for x in d[k].slice(0, 64):
				x = int(x) if x is float else x
				if not x in l:
					l.append(x)
			out[k] = l
	return out


func _basarimlari_kaydet() -> void:
	Kayit.json_kaydet(BASARIM_DOSYA, {"kayit_surumu": Kayit.SURUM, "acik": _acik, "sayac": sayac})


## Uygulama kapanırken / arka plana giderken bekleyen sayaçları yaz.
func kapanista_kaydet() -> void:
	if etkin:
		_basarimlari_kaydet()


func acik(id: String) -> bool:
	return _acik.has(id)


func acik_sayisi() -> int:
	return _acik.size()


func _ac(id: String) -> void:
	if _acik.has(id) or not Basarimlar.TANIM.has(id):
		return
	_acik[id] = int(Time.get_unix_time_from_system())
	_basarimlari_kaydet()
	var t: Dictionary = Basarimlar.TANIM[id].duplicate()
	t["id"] = id
	basarim_acildi.emit(t)
	sunucu.basarim_gonder(id)
	PlatformSkor.basarim(id)


func _say(ad: String, artis := 1) -> int:
	sayac[ad] = int(sayac.get(ad, 0)) + artis
	return int(sayac[ad])


## 12.66 KARNE: biten ya da bırakılan her oyunun sayıları. `once`: DEVAM ET ile gelen, daha önce sayılmış pay.
func oyunu_say(ist: Dictionary, once: Dictionary) -> void:
	if not etkin or Kayit.yazma_kapali():
		return
	for k in ["sure", "olum", "vurulma", "atis", "isabet"]:
		_say("t:" + k, maxi(0, int(ist[k]) - int(once.get(k, 0))))
	_basarimlari_kaydet()


## Oyuncuyu düşüren: tür, patronda "tür@bölüm" (aynı patron bölüme göre başka ad taşır).
func dustu(sebep: String, bolum: int) -> void:
	if etkin:
		var t := sebep.trim_suffix(" mermisi").get_slice(":", 0)
		_say("dus:" + (t if DusmanDosyasi.DUSMAN.has(t) else "%s@%d" % [t, bolum]))


## Oyundan gelen olaylar. Hangi olayın hangi başarımı açtığı Basarimlar'da.
func olay(ad: String, veri = null) -> void:
	if not etkin:
		return
	Sezon.olay(ad)
	var once := _acik.size()
	for id in Basarimlar.kontrol(self, ad, veri):
		_ac(id)
	# sayaçlar her olayda yazılmasın (düşman öldürmek sık olur)
	if _acik.size() == once and ad != "dusman":
		_basarimlari_kaydet()
