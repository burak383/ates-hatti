## 13.6 sezon yolu ve 13.7 özel gün etkinlikleri. İkisi de oynayarak dolar, parayla alınmaz; tarih UTC'dir.
## Sezon takvim ayıdır, ay değişince baştan başlar. Sayılar Ayar.sezon ve Ayar.etkinlik içinde, imzalı kayıtta durur.
## Oyundaki olaylar Skor.olay üzerinden gelir; ödülleri Main._sezon verir (isle) ve sağ üstte yazar.
class_name Sezon

const PUAN := {"dusman": 1, "patron": 15, "madalya": 30, "bolum": 40}
## Adımların kredisi; son adımın ödülü ayın ürünüdür.
const KREDI := [20, 20, 30, 30, 75, 30, 30, 40, 40, 100, 40, 40, 50, 50, 150, 50, 50, 60, 60, 200, 60, 60, 75, 75, 0]
const URUN := ["s_sl_galaksi", "s_sl_kutup", "s_sl_yakut", "s_sl_karbon"]
const TEKRAR := 400                # ödül ürünü zaten varsa yerine verilen kredi
const GOREV_KREDI := 100
## [kimlik, ad, başladığı ay ve gün, gün sayısı, görevler [olay, sayı], hediye]
const ETKINLIK := [
	["yeniyil", "YENİ YIL", 12, 20, 17, [["dusman", 250], ["patron", 5], ["bolum", 5]], "s_sl_seker"],
	["dostluk", "DOSTLUK HAFTASI", 2, 10, 7, [["dusman", 150], ["madalya", 2], ["bolum", 3]], "d_dr_kiraz"],
	["cocuk", "ÇOCUK BAYRAMI", 4, 20, 7, [["dusman", 150], ["sektirme", 23], ["bolum", 3]], "z_atl_bahar"],
	["genclik", "GENÇLİK BAYRAMI", 5, 16, 7, [["dusman", 190], ["patron", 3], ["bolum", 3]], "b_iz_firtina"],
	["yaz", "YAZ FESTİVALİ", 7, 1, 10, [["dusman", 200], ["madalya", 3], ["bolum", 3]], "z_atl_deniz"],
	["zafer", "ZAFER BAYRAMI", 8, 27, 7, [["dusman", 300], ["patron", 4], ["bolum", 3]], "s_sl_zafer"],
	["cumhuriyet", "CUMHURİYET BAYRAMI", 10, 26, 7, [["dusman", 290], ["patron", 4], ["bolum", 3]], "s_sl_bayrak"],
]
## Etkinlik sürerken menüde yağan parçaların rengi (yılbaşında kar)
const SUS := {"yeniyil": ["ffffff", "dcecff"], "dostluk": ["ff8fab", "ffd0dc"], "cocuk": ["ff4a4a", "ffd45a", "5ac8ff", "7be07b"], "genclik": ["ff3a3a", "ffffff"],
	"yaz": ["ffd45a", "4fe0d8", "ff9ad0"], "zafer": ["ff3a3a", "ffd45a"], "cumhuriyet": ["ff2a2a", "ffffff"]}
const GOREV_AD := {"dusman": "Düşmanı yen", "patron": "Patronu yen", "bolum": "Bölümü bitir", "madalya": "Madalya kazan", "sektirme": "Mermiyi sektir"}


# ------------------------------------------------------------------- sezon --

static func _tarih() -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(Magaza.bugun() * 86400)


static func _gun(yil: int, ay: int, gun: int) -> int:
	return floori(Time.get_unix_time_from_datetime_dict({"year": yil, "month": ay, "day": gun}) / 86400.0)


static func no() -> int:
	return _tarih().year * 12 + _tarih().month - 1


static func kalan_gun() -> int:
	var s := no() + 1
	return _gun(s / 12, s % 12 + 1, 1) - Magaza.bugun()


## Bu ayın son adımının ürünü.
static func urun() -> String:
	return URUN[no() % URUN.size()]


## `n` adım için gereken toplam puan: her adım bir öncekinden 6 puan uzundur.
static func esik(n: int) -> int:
	return 60 * n + 3 * n * (n + 1)


static func adim() -> int:
	var n := 0
	while n < KREDI.size() and _sezon().puan >= esik(n + 1):
		n += 1
	return n


## Bu ayın kaydı; ay değiştiyse boş başlar.
static func _sezon() -> Dictionary:
	if Ayar.sezon.get("no") != no():
		Ayar.sezon = {"no": no(), "puan": 0, "alinan": 0}
	return Ayar.sezon


# --------------------------------------------------------------- etkinlik --

## Süren etkinlik, yoksa sıradaki: {kimlik (yıl içinde), ad, gorev, urun, bas, son (gün)}.
static func etkinlik() -> Dictionary:
	var bugun := Magaza.bugun()
	var en := {}
	for yil: int in [_tarih().year - 1, _tarih().year, _tarih().year + 1]:
		for e: Array in ETKINLIK:
			var bas := _gun(yil, e[2], e[3])
			if bas + e[4] > bugun and (en.is_empty() or bas < en.bas):
				en = {"kimlik": "%s_%d" % [e[0], yil], "ad": e[1], "gorev": e[5], "urun": e[6], "bas": bas, "son": bas + e[4]}
	return en


static func etkin_mi() -> bool:
	return etkinlik().bas <= Magaza.bugun()


## Süren etkinliğin menü süsü: renkler, yoksa boş.
static func sus() -> Array:
	return SUS[etkinlik().kimlik.get_slice("_", 0)].map(func(r: String) -> Color: return Color(r)) if etkin_mi() else []


## Süren etkinliğin sayaçları: say (görev başına), alinan (bit: görevler, sonra hediye, sonra duyuru).
static func durum() -> Dictionary:
	var k: String = etkinlik().kimlik
	if Ayar.etkinlik.get("no") != k:
		Ayar.etkinlik = {"no": k, "say": [0, 0, 0], "alinan": 0}
	return Ayar.etkinlik


## Etkinlik başlayınca bir kez doğru döner; bir sonraki kayıtla kalıcı olur.
static func duyur() -> bool:
	if not etkin_mi() or durum().alinan & 16:
		return false
	durum().alinan |= 16
	return true


# ------------------------------------------------------------ olay ve ödül --

static func olay(ad: String) -> void:
	if Magaza.deneme != "":
		return
	if PUAN.has(ad):
		_sezon().puan = mini(_sezon().puan + PUAN[ad], esik(KREDI.size()))
	if ad in GOREV_AD and etkin_mi():
		var g: Array = etkinlik().gorev
		for i in g.size():
			if g[i][0] == ad:
				durum().say[i] = mini(durum().say[i] + 1, g[i][1])


## Hak edilen ve verilmemiş ödülleri verir; [başlık, yazı] listesi döner.
static func isle() -> Array:
	var l := []
	var s := _sezon()
	while s.alinan < adim():
		s.alinan += 1
		l.append([Dil.cevir("SEZON YOLU %d / 25") % s.alinan, _ver(urun()) if s.alinan == KREDI.size() else _kredi(KREDI[s.alinan - 1])])
	if etkin_mi():
		var e := etkinlik()
		var d := durum()
		var biten := 0
		for i in e.gorev.size():
			if d.say[i] >= e.gorev[i][1]:
				biten += 1
				if not d.alinan & 1 << i:
					d.alinan |= 1 << i
					l.append([Dil.cevir(e.ad), _kredi(GOREV_KREDI)])
		if biten == e.gorev.size() and not d.alinan & 1 << biten:
			d.alinan |= 1 << biten
			l.append([Dil.cevir(e.ad), _ver(e.urun)])
	return l


static func _kredi(n: int) -> String:
	Ayar.kredi += n
	return Dil.cevir("+%d KREDİ" % n)


static func _ver(u: String) -> String:
	if Magaza.sahip(u):
		return _kredi(TEKRAR)
	Ayar.gorunum_acik.append(u.substr(2))
	return "%s: %s" % [Dil.cevir("YENİ ÜRÜN"), Dil.cevir(Magaza.bilgi(u).ad)]


## Mağazada kilitliyken de görünen ödüller: şu an kazanılabilenler.
static func gorunen() -> Array:
	return [urun(), etkinlik().urun]


# ------------------------------------------------------------------- kayıt --

static func suz_sezon(d) -> Dictionary:
	if not d is Dictionary or not ["no", "puan", "alinan"].all(func(k: String) -> bool: return d.get(k) is int or d.get(k) is float):
		return {}
	return {"no": int(d.no), "puan": clampi(int(d.puan), 0, esik(KREDI.size())), "alinan": clampi(int(d.alinan), 0, KREDI.size())}


static func suz_etkinlik(d) -> Dictionary:
	if not d is Dictionary or not d.get("no") is String or not d.get("say") is Array or d.say.size() != 3 or not (d.get("alinan") is int or d.get("alinan") is float):
		return {}
	return {"no": d.no, "say": d.say.map(func(n) -> int: return clampi(int(n), 0, 9999) if n is int or n is float else 0), "alinan": int(d.alinan) & 31}
