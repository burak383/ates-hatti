## 12.43: GÜNÜN KOŞUSU. Herkes aynı günde aynı bölümü aynı silah, karakter, can ve rastgelelikle oynar.
## Her fizik adımının girdisi (Yerel'in tuş ve nişan biçimi) kaydedilir; aynı kayıt başka cihazda aynı puanı verir.
##   Koşu:       GununKosusu.baslat(ana, gun, tohum, bilet)
##   Tekrar:     GununKosusu.izle(ana, kayit)            ATEŞ ya da ZIPLA basılıyken 4 kat hızlı
##   Doğrulama:  godot --headless --fixed-fps 60 --path . -- --kosu-dogrula DOSYA    (çıkış kodu 0 tutuyor, 1 tutmuyor, 3 okunamadı)
## Kayıt: gzip("AHK1", u32 başlık boyu, JSON başlık, adım başına 6 bayt: u16 tuşlar, s16 nişan x, s16 nişan y).
class_name GununKosusu
extends Node

signal bitti(sonuc: Dictionary)

const BOLUMLER := [1, 2, 3, 4, 5]      # ücretsiz bölümler: tam sürümü olmayan oyuncu da eşit yarışır
const SILAHLAR := ["Y", "L", "A", "G", "R", "H"]
const SURE := 480                      # saniye
const EN_COK_KARE := SURE * 60 + 600
const IZ_ARA := 300                    # denetim noktası aralığı (adım)
const EN_COK_KAYIT := 200000           # sıkıştırılmış bayt
## Herkeste aynı oynanış ayarları. Nişan biçimi gibi kumanda tercihleri kaydın başlığında durur.
const ORTAK := {"zorluk": Ayar.NORMAL, "mermi_hizi": 1, "tek_vurus": false, "isi_sistemi": true, "seri_kosu": true, "donma": false,
	"hedef_ates": false, "oyuncu_sayisi": 1, "karakter": 1, "ekstra_can_ayar": 0, "parcalar": [], "egitim_bitti": true}
const TERCIH := ["hedefleme", "yardim", "otomatik_ates", "asagi_zipla_atil"]

var ana
var dunya: Dunya
var bas := {}                          # kaydın başlığı
var bilet := ""
var kaynak := Callable()               # test: tuşları veren işlev
var izleme := false
var kare := 0
var bir := 0                           # bu adımın tuşları (Main._read_input)
var ilk_fark := -1                     # izlemede puanı ya da yeri tutmayan ilk denetim noktası
var _adimlar := PackedByteArray()
var _iz: Array = []
var _eski := {}
var _molada := false
var _mola_iste := false
var _tuslar := 0
var _kapi: FizikKapisi
var _son_tus := 0
var _start := true
var _okuyor := false
var _bitmis := false
var _hiz := 1


# ------------------------------------------------------------- günün planı --

static func plan(gun: int, tohum: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	return {"bolum": BOLUMLER[posmod(gun * 2, BOLUMLER.size())], "silah": SILAHLAR[r.randi() % SILAHLAR.size()], "seviye": 2,
		"kisi": ["komando", "hayalet", "muhendis"][r.randi() % 3]}


static func gorev(b: Dictionary) -> Dictionary:
	return {"id": "kosu", "ad": "GÜNÜN KOŞUSU", "bolum": int(b.bolum), "bas": 0, "hedef": "patron", "sure": [180, 270, SURE],
		"silah": str(b.silah), "seviye": int(b.seviye), "aciklama": ""}


## Bölüm puanı + bitirdiyse kalan süre (saniyesi 30) ve kalan can (2000).
static func puan_hesap(d, sonuc: String) -> int:
	return d.puan + ((SURE * 60 - mini(d.frame, SURE * 60)) / 2 + d.oyuncular[0].canlar * 2000 if sonuc == "clear" else 0)


# ----------------------------------------------------------------- başlatma --

static func baslat(ana_, gun: int, tohum: int, bilet_ := "") -> GununKosusu:
	var k := GununKosusu.new()
	k.bilet = bilet_
	k.bas = {"surum": preload("res://game/yerel.gd").SURUM, "gun": gun, "tohum": tohum}
	k.bas.merge(plan(gun, tohum))
	k.bas["tercih"] = TERCIH.map(func(t): return int(Ayar.get(t)))
	k._ac(ana_)
	return k


## Bozuk ya da başka sürümün kaydında null döner.
static func izle(ana_, kayit: PackedByteArray) -> GununKosusu:
	var c := coz(kayit)
	if c.is_empty() or c.bas.surum != preload("res://game/yerel.gd").SURUM:
		return null
	var k := GununKosusu.new()
	k.izleme = true
	k.bas = c.bas
	k._adimlar = c.adimlar
	k._ac(ana_)
	return k


## Sıralama sayfasından koşu ya da tekrar başlatır; bitince sonucuyla aynı sayfaya döner.
static func menuden(ana_, g: Dictionary) -> void:
	Ses.stop_song()
	await ana_._karart()
	var k: GununKosusu = izle(ana_, g.kayit) if g.has("kayit") else baslat(ana_, g.gun, g.tohum, g.bilet)
	if k == null:
		ana_._show_title("modlar")
		return
	k.bas["ad"] = g.get("ad", "")
	var s: Dictionary = await k.bitti
	s["kim"] = g.get("kim", "")
	ana_._show_title("modlar")
	ana_.screen.gun_kosu_ac(s)


func _ac(ana_) -> void:
	ana = ana_
	process_physics_priority = -1000
	for a in ORTAK.keys() + TERCIH + ["gorunum"]:
		_eski[a] = Ayar.get(a)
	_eski["skor"] = Skor.etkin
	Kayit.ag_aktif = true              # geçici ayarlar dosyaya yazılmaz
	for a in ORTAK:
		Ayar.set(a, ORTAK[a].duplicate() if ORTAK[a] is Array else ORTAK[a])
	for i in TERCIH.size():
		Ayar.set(TERCIH[i], int(bas.tercih[i]) if i < 2 else bool(bas.tercih[i]))
	Ayar.gorunum = [str(bas.kisi), "hayalet"]
	Skor.etkin = Skor.etkin and not izleme
	ana.gun_kosu = self
	ana.oyun_modu = "meydan"
	ana.seri_kare = 0
	ana.carry = {}
	ana.resume = {}
	ana.meydan_g = gorev(bas)
	for i in ana.levels.size():
		if ana.levels[i].n == int(bas.bolum):
			ana.level_i = i
	ana.add_child(self)
	_kapi = FizikKapisi.new(ana, _karar)
	add_child(_kapi)
	# Önceki dünya tamamen kalkar, yenisi fizik adımının başında kurulur: her koşu aynı yerden başlar.
	ana._clear_screen()
	ana._bolumu_kapat()
	for i in 2:
		await get_tree().physics_frame
	seed(int(bas.tohum))
	DusenEsya._rng.seed = int(bas.tohum)
	ana._start_level()
	_kapi.uygula(false)
	dunya = ana.dunya


func surer() -> bool:
	return not _okuyor and not _bitmis


## Ekranın altındaki satır (Main._mod_yazi).
func yazi() -> String:
	if izleme:
		return "TEKRAR   •   %s   •   ATEŞ: HIZLI" % AdSuz.goster(bas.get("ad", ""))
	return "KALAN   %s" % Meydan.sure_yazi(maxi(0, SURE * 60 - dunya.frame))


func _ham() -> int:
	if kaynak.is_valid():
		return int(kaynak.call())
	_okuyor = true
	var b: int = ana._read_input()
	_okuyor = false
	return b


# --------------------------------------------------------------- fizik adımı --

# Adımdan önce (FizikKapisi): tuşlar okunur, mola başlar ya da biter. Mola kaydedilmez, dönünce tuşlar moladan önceki adımdan sürer.
func _karar() -> bool:
	if _bitmis or not is_instance_valid(dunya) or dunya.tamam:
		return is_instance_valid(dunya)
	var g: Girdi = dunya.girdiler[0]
	_tuslar = _ham() | g.dokunus
	var bas_start := _tuslar & Girdi.START and not _start
	_start = _tuslar & Girdi.START != 0
	if _mola_iste or bas_start and dunya.duraklatildi == _molada:
		_mola_iste = false
		dunya.duraklat(not dunya.duraklatildi)
	if dunya.duraklatildi:
		if not _molada:
			_molada = true
			_son_tus = g.simdi
		bir = _tuslar & ~Girdi.START
		g.dokunus = 0
		return false
	if _molada:
		_molada = false
		g.simdi = _son_tus
		g.iptal_et()
	return true


func _physics_process(_delta: float) -> void:
	if _bitmis or not is_instance_valid(dunya) or dunya.tamam:
		return
	dunya.process_mode = Node.PROCESS_MODE_INHERIT if _kapi.acik or _molada else Node.PROCESS_MODE_DISABLED
	if not _kapi.acik:
		return
	if dunya.duraklatildi:             # karardan sonra istenen mola sonraki adımda başlar
		dunya.duraklat(false)
		_mola_iste = true
	var g: Girdi = dunya.girdiler[0]
	var ham := _tuslar
	if izleme:
		_hizlan(4 if ham & (Girdi.ATES | Girdi.ZIPLA) and _ekranli() else 1)
		if kare * 6 >= _adimlar.size():
			dunya.meydan_bitir(false, "KAYIT BİTTİ")
			return
		_oynat(g)
	else:
		_yaz(g, ham)
	if kare % IZ_ARA == 0:
		var o: Vector2 = dunya.oyuncular[0].global_position
		var n := [dunya.puan, roundi(o.x), roundi(o.y)]
		_iz.append(n)
		var i := _iz.size() - 1
		if izleme and ilk_fark < 0 and (i >= bas.iz.size() or bas.iz[i].map(func(v): return int(v)) != n):
			ilk_fark = kare
	kare += 1
	seed((int(bas.tohum) * 73856093) ^ (kare * 19349663))


func _ekranli() -> bool:
	return DisplayServer.get_name() != "headless"


func _hizlan(k: int) -> void:
	if k != _hiz:
		_hiz = k
		Engine.physics_ticks_per_second = 60 * k      # adım süresi (1/60) aynı kalır
		Engine.time_scale = k


func _yaz(g: Girdi, ham: int) -> void:
	bir = ham & 1023 & ~Girdi.START
	g.dokunus &= 1008 & ~Girdi.START
	var h := (g.hedef.limit_length() * 32000).round()
	var n := _adimlar.size()
	_adimlar.resize(n + 6)
	_adimlar.encode_u16(n, bir | g.dokunus << 6)
	_adimlar.encode_s16(n + 2, int(h.x))
	_adimlar.encode_s16(n + 4, int(h.y))
	g.hedef = h / 32000.0


func _oynat(g: Girdi) -> void:
	var n := kare * 6
	bir = _adimlar.decode_u16(n) & 1023
	g.dokunus = _adimlar.decode_u16(n) >> 6 & 1008
	g.hedef = Vector2(_adimlar.decode_s16(n + 2), _adimlar.decode_s16(n + 4)) / 32000.0


# ------------------------------------------------------------------- bitiş --

## Main._on_finished: "clear", "game_over", "meydan_fail" ya da "menu".
func sonuc(ne: String) -> void:
	if _bitmis:
		return
	_bitmis = true
	_kapi.uygula(true)
	_hizlan(1)
	var s := {"izleme": izleme, "puan": puan_hesap(dunya, ne), "kare": kare, "bitirdi": ne == "clear", "vazgecti": ne == "menu", "bilet": bilet,
		"gun": int(bas.gun), "ad": str(bas.get("ad", ""))}
	if izleme:
		s["tutuyor"] = not s.vazgecti and ilk_fark < 0 and s.puan == int(bas.puan) and kare == int(bas.kare) and kare * 6 == _adimlar.size()
		s["ilk_fark"] = ilk_fark
	else:
		bas.merge({"puan": s.puan, "kare": kare, "sonuc": ne, "iz": _iz}, true)
		s["kayit"] = kodla(bas, _adimlar)
	await ana._wait_frames(110 if _ekranli() and not s.vazgecti else 1)
	await ana._karart()
	for a in _eski:
		if a == "skor":
			Skor.etkin = _eski[a]
		else:
			Ayar.set(a, _eski[a])
	Kayit.ag_aktif = false
	ana.gun_kosu = null
	bitti.emit(s)
	queue_free()


# ------------------------------------------------------------------- kayıt --

static func kodla(b: Dictionary, adimlar: PackedByteArray) -> PackedByteArray:
	var ust := JSON.stringify(b).to_utf8_buffer()
	var v := "AHK1".to_ascii_buffer()
	v.resize(8)
	v.encode_u32(4, ust.size())
	return (v + ust + adimlar).compress(FileAccess.COMPRESSION_GZIP)


## {"bas": başlık, "adimlar": baytlar}; tanınmayan ya da sınırı aşan kayıtta boş.
static func coz(kayit: PackedByteArray) -> Dictionary:
	if kayit.is_empty() or kayit.size() > EN_COK_KAYIT:
		return {}
	var v := kayit.decompress_dynamic(EN_COK_KARE * 6 + 65536, FileAccess.COMPRESSION_GZIP)
	if v.size() < 8 or v.slice(0, 4).get_string_from_ascii() != "AHK1":
		return {}
	var boy := v.decode_u32(4)
	if boy > 65536 or 8 + boy > v.size():
		return {}
	var b = JSON.parse_string(v.slice(8, 8 + boy).get_string_from_utf8())
	if not b is Dictionary or not b.has_all(["surum", "gun", "tohum", "bolum", "silah", "seviye", "kisi", "tercih", "puan", "kare", "iz"]) \
			or not b.tercih is Array or b.tercih.size() != TERCIH.size() or not b.iz is Array or not int(b.bolum) in BOLUMLER:
		return {}
	var p := plan(int(b.gun), int(b.tohum))
	for a in p:
		if str(b[a]) != str(p[a]) and not (b[a] is float and int(b[a]) == p[a]):
			return {}                  # günün planından başka bölüm, silah ya da karakter
	return {"bas": b, "adimlar": v.slice(8 + boy)}


## --kosu-dogrula DOSYA: kaydı ekransız yeniden oynatır, sonucu yazıp çıkar.
static func dogrula(ana_, dosya: String) -> void:
	var k := izle(ana_, FileAccess.get_file_as_bytes(dosya))
	if k == null:
		print("KOSU OKUNAMADI (bozuk kayıt ya da başka sürüm): ", dosya)
		ana_.get_tree().quit(3)
		return
	var s: Dictionary = await k.bitti
	print("KOSU %s puan=%d kayıttaki=%d kare=%d ilk_fark=%d" % ["TUTUYOR" if s.tutuyor else "TUTMUYOR", s.puan, int(k.bas.puan), s.kare, s.ilk_fark])
	ana_.get_tree().quit(0 if s.tutuyor else 1)
