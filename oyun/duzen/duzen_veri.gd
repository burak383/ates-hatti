## 12.52 bölüm düzenleyicinin modeli: harita (levels/bolumN.txt biçimi), ayarlar, geri alma ve paylaşım kodu.
## Dışarıdan gelen metin yalnız `metinden` ile okunur: anahtarlar, değerler ve harfler izinli listeden (DuzenListe) olmak zorundadır,
## boyutlar sınırlıdır; dosya yolu, betik ya da kaynak adı hiç okunmaz.
class_name DuzenVeri

const SURUM := "1"
const EN_AZ := 60
const EN_COK := 300
const BOYLAR := [20, 30, 40]
const DUSMAN_SINIRI := 60
const DUZENEK_SINIRI := 80
const METIN_SINIRI := 40000        # açılmış bölüm metni (karakter)
const SIKI_SINIRI := 9000          # sıkıştırılmış bölüm (bayt)
const KOD_SINIRI := 12100          # paylaşım kodu (karakter)
const KOD_BASI := "AH1-"
const GECMIS := 100
const KATI := "#%&/\\_<>"
const DURAK := "İ"                 # kamera durağı: dosyaya "kamera_dur" olarak da yazılır

static var hata := ""              # metinden / koddan neden boş döndü
static var _izin: Array[RegEx] = []
static var _bant: RegEx

var ad := "BÖLÜMÜM" if Dil.turkce() else "MY LEVEL"
var ayar := {"tema": "gunbatimi", "muzik": "", "hava": "", "zorluk": 1, "patron": "boss_tank", "ara": "ara_kaya", "asit": false, "hafif": false}
var zemin: Array[String] = []
var arka: Array[String] = []
var en := 120
var boy := 20
var uyari := ""                    # son işlem neden yapılamadı
var _geri: Array = []
var _ileri: Array = []
var _once: Array = []


func _init(e := 120, b := 20) -> void:
	en = e
	boy = b
	for y in boy:
		zemin.append(".".repeat(en))
		arka.append(".".repeat(en))


# ------------------------------------------------------------ geri alma ----

func _anlik() -> Array:
	return [zemin.duplicate(), arka.duplicate(), ayar.duplicate()]


func _kur(a: Array) -> void:
	zemin = a[0]
	arka = a[1]
	ayar = a[2]
	en = zemin[0].length()
	boy = zemin.size()


## Bir işlem (fırça darbesi, ayar değişikliği) `basla` ile `bitir` arasındadır; geri al onu bütünüyle geri alır.
func basla() -> void:
	_once = _anlik()


func bitir() -> bool:
	if _once.is_empty():
		return false
	var degisti := _once != _anlik()
	if degisti:
		_geri.append(_once)
		if _geri.size() > GECMIS:
			_geri.pop_front()
		_ileri.clear()
	_once = []
	return degisti


## Süren işlemi hiç olmamış gibi bırakır (ikinci parmak değdi).
func vazgec() -> void:
	if not _once.is_empty():
		_kur(_once)
	_once = []


func geri() -> bool:
	return _gecmis(_geri, _ileri)


func yinele() -> bool:
	return _gecmis(_ileri, _geri)


func _gecmis(al: Array, ver: Array) -> bool:
	vazgec()
	if al.is_empty():
		return false
	ver.append(_anlik())
	_kur(al.pop_back())
	return true


func geri_var() -> bool:
	return not _geri.is_empty()


func ileri_var() -> bool:
	return not _ileri.is_empty()


# -------------------------------------------------------------- hücreler ----

func h(x: int, y: int) -> String:
	return zemin[y][x] if x >= 0 and y >= 0 and x < en and y < boy else "."


func ah(x: int, y: int) -> String:
	return arka[y][x] if x >= 0 and y >= 0 and x < en and y < boy else "."


## Hücredeki palet nesnesi ("" boş). Önce ön katman.
func oge(x: int, y: int) -> String:
	var c := h(x, y)
	if c != ".":
		return {"w": "~", ";": "^"}.get(c, c)
	c = ah(x, y)
	return "a" + c if c != "." else ""


func _yaz(x: int, y: int, c: String, kat := 0) -> void:
	if x >= 0 and y >= 0 and x < en and y < boy and not (c == "[" and x == 0):      # "[...]" satırı bölüm başlığı sanılmasın
		(arka if kat else zemin)[y][x] = c


func kati(x: int, y: int) -> bool:
	return KATI.contains(h(x, y))


## Bu hücrenin altındaki ilk basılacak satır (yoksa boy).
func zemin_satiri(x: int, y: int) -> int:
	for yy in range(y + 1, boy):
		if kati(x, yy) or h(x, yy) in ["=", "-", "~", "w", "+"]:
			return yy
	return boy


func bul(c: String) -> Vector2i:
	for y in boy:
		var x := zemin[y].find(c)
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(-1, -1)


func _say(harfler: Array) -> int:
	var n := 0
	for r in zemin:
		for c in harfler:
			n += r.count(c)
	return n


func dusman_say() -> int:
	return _say(DuzenListe.PALET[1])


## Uç uca bantlar tek düzenektir.
func duzenek_say() -> int:
	if _bant == null:
		_bant = RegEx.create_from_string("<+|>+")
	var n := _say(DuzenListe.PALET[2].filter(func(c: String) -> bool: return not c in ["<", ">"]))
	for r in zemin:
		n += _bant.search_all(r).size()
	return n


func _sinirda(c: String, yer: String) -> bool:
	uyari = ""
	if DuzenListe.dusman_mi(c) and not DuzenListe.dusman_mi(yer) and dusman_say() >= DUSMAN_SINIRI:
		uyari = "EN ÇOK %d DÜŞMAN" % DUSMAN_SINIRI
	elif DuzenListe.duzenek_mi(c) and not DuzenListe.duzenek_mi(yer) and duzenek_say() >= DUZENEK_SINIRI:
		uyari = "EN ÇOK %d DÜZENEK" % DUZENEK_SINIRI
	return uyari != ""


## Paletteki nesneyi hücreye koyar (sandık, kapı ve yokuş birkaç hücre kaplar).
func koy(o: String, x: int, y: int) -> void:
	uyari = ""
	if x < 0 or y < 0 or x >= en or y >= boy:
		return
	if o == "aD":
		for j in 3:
			for i in 2:
				_yaz(x + i, y - j, "D", 1)
	elif o.length() == 2:
		_yaz(x, y, o[1], 1)
	elif o == "&":
		if x + 1 < en and y > 0 and not "&" in h(x, y) + h(x + 1, y) + h(x, y - 1) + h(x + 1, y - 1):
			for i in 4:
				_yaz(x + i % 2, y - i / 2, "&")
	elif o in ["/", "\\"]:
		_yokus(o, x, y)
	elif not _sinirda(o, h(x, y)):
		if DuzenListe.TEK.contains(o):
			var eski := bul(o)
			_yaz(eski.x, eski.y, ".")
		_yaz(x, y, o)
	for i in range(maxi(0, x - 2), mini(en, x + 3)):
		_sivi(i)


## Yokuş, zeminin yüzey hücresine oturur ve bir satır yükselir. Çapraz ucuna ikinci yokuş gelince birleşirler.
func _yokus(o: String, x: int, y: int) -> void:
	if not kati(x, y) and kati(x, y + 1):
		y += 1
	var s := 1 if o == "/" else -1
	if x + s * 2 < 0 or x + s * 2 >= en or x - s < 0 or x - s >= en or y < 1:
		return
	_yaz(x, y, o)
	_yaz(x + s, y, "#")
	if h(x + s * 2, y - 1) == o:
		_yaz(x + s, y - 1, o)
	else:
		_yaz(x + s * 2, y - 1, "#")
	if h(x + s * 2, y) != o:
		_yaz(x + s * 2, y, "#")
	if h(x - s * 2, y + 1) == o:
		_yaz(x - s, y, o)
	elif not kati(x - s, y):
		_yaz(x - s, y, "#")


## Sıvının en üst hücresi yüzey, altındakiler derindir.
func _sivi(x: int) -> void:
	var ust := "."
	for y in boy:
		var c: String = zemin[y][x]
		for s in ["~w", "^;"]:
			if s.contains(c):
				_yaz(x, y, s[1] if s.contains(ust) else s[0])
		ust = c


func sil(x: int, y: int) -> void:
	var c := h(x, y)
	if c == "&":
		var sol := 0
		while h(x - sol - 1, y) == "&":
			sol += 1
		var ust := 0
		while h(x, y - ust - 1) == "&":
			ust += 1
		for i in 4:
			_yaz(x - sol % 2 + i % 2, y - ust % 2 + i / 2, ".")
	elif c != ".":
		_yaz(x, y, ".")
	else:
		_yaz(x, y, ".", 1)
	for i in range(maxi(0, x - 1), mini(en, x + 2)):
		_sivi(i)


func doldur(r: Rect2i, o: String) -> void:
	uyari = ""
	var adim := 2 if o == "&" else 1
	if o.length() == 1 and o != "&" and not DuzenListe.SUREKLI.contains(o) or o == "aD":
		uyari = "BU NESNE TEK TEK KONUR"
		return
	for y in range(r.end.y - 1, r.position.y - 1, -adim):
		for x in range(r.position.x, r.end.x + 1 - adim, adim):
			if o.length() == 2:
				_yaz(x, y, o[1], 1)
			elif o == "&":
				koy(o, x, y)
			elif not _sinirda(o, h(x, y)):
				_yaz(x, y, o)
	for x in range(maxi(0, r.position.x), mini(en, r.end.x)):
		_sivi(x)


func temizle(r: Rect2i) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			_yaz(x, y, ".")
			_yaz(x, y, ".", 1)
	for x in range(maxi(0, r.position.x), mini(en, r.end.x)):
		_sivi(x)


## Seçili dikdörtgeni `d` kadar taşır ya da kopyalar. Boş hücreler hedefi silmez.
func tasi(r: Rect2i, d: Vector2i, kopya := false) -> void:
	uyari = ""
	var once := _anlik()
	var parca := []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			parca.append([x + d.x, y + d.y, h(x, y), ah(x, y)])
	if not kopya:
		temizle(r)
	for p in parca:
		if p[2] != "." and not (kopya and DuzenListe.TEK.contains(p[2])):
			_yaz(p[0], p[1], p[2])
		if p[3] != ".":
			_yaz(p[0], p[1], p[3], 1)
	for x in range(maxi(0, r.position.x + d.x), mini(en, r.end.x + d.x)):
		_sivi(x)
	if kopya and (dusman_say() > DUSMAN_SINIRI or duzenek_say() > DUZENEK_SINIRI):
		_kur(once)
		uyari = "EN ÇOK %d DÜŞMAN" % DUSMAN_SINIRI if dusman_say() * 2 > DUSMAN_SINIRI else "EN ÇOK %d DÜZENEK" % DUZENEK_SINIRI


## Bölümü sağdan uzatır / kısaltır, yukarıdan yükseltir / alçaltır.
func boyutla(e: int, b: int) -> void:
	e = clampi(e, EN_AZ, EN_COK)
	for k in [zemin, arka]:
		for y in boy:
			var son: String = k[y][en - 1]
			k[y] = k[y].left(e) if e <= en else k[y] + (son if "#%_~w^;W".contains(son) else ".").repeat(e - en)
		while k.size() > b:
			k.pop_front()
		while k.size() < b:
			k.push_front(".".repeat(e))
	en = e
	boy = b


# --------------------------------------------------------------- ayarlar ----

func patron(ara := false) -> String:
	return ayar.ara if ara and bul("Q").x >= 0 else (ayar.patron if not ara and bul("@").x >= 0 else "")


## Patron seçilince haritada yoksa sağ uca yakın zemine konur; YOK haritadan kaldırır.
func patron_sec(tur: String, ara := false) -> void:
	var c := "Q" if ara else "@"
	if tur == "":
		var p := bul(c)
		_yaz(p.x, p.y, ".")
		return
	ayar["ara" if ara else "patron"] = tur
	if bul(c).x < 0:
		var x := en / 2 if ara else en - 9
		koy(c, x, mini(boy, _ust_zemin(x)) - 1)


func _ust_zemin(x: int) -> int:
	return zemin_satiri(x, -1)


func muzik() -> String:
	return ayar.muzik if ayar.muzik != "" else DuzenListe.TEMA[ayar.tema][2]


## Bölümün bittiği sütun (Dunya: karolu son sütunun 6 solu).
func cikis() -> int:
	for x in range(en - 1, -1, -1):
		if zemin_satiri(x, -1) < boy:
			return x + 1 - 6
	return 0


static func ad_temizle(s: String) -> String:
	var out := ""
	for c in Yazi.upper_tr(s.left(64)):
		if "ABCÇDEFGĞHIİJKLMNOÖPQRSŞTUÜVWXYZ0123456789 -.!?".contains(c) and not (c == " " and out.ends_with(" ")):
			out += c
	out = out.strip_edges().left(16).strip_edges()
	return out if out != "" and AdSuz.goster(out) == out else "BÖLÜM"


# ----------------------------------------------------------------- metin ----

func metin(adla := true) -> String:
	var s: Array[String] = ["surum: " + SURUM]
	if adla:
		s.append("ad: " + ad)
	s.append("tema: %s" % ayar.tema)
	s.append("muzik: %s" % muzik())
	s.append("boss_muzik: %s" % DuzenListe.PATRON[patron()][1])
	s.append("asagi_kaydir: evet")
	s.append("zorluk: %d" % ayar.zorluk)
	if ayar.hava != "":
		s.append("hava: %s" % ayar.hava)
	if ayar.asit:
		s.append("su: asit")
	if ayar.hafif:
		s.append("yercekimi: 0.6")
	if bul(DURAK).x >= 0:
		s.append("kamera_dur: %s" % " ".join(_duraklar()))
	for c in DuzenListe.EK_TUR:
		if bul(c).x >= 0:
			s.append("dusman: %s = %s %d" % [c, DuzenListe.EK_TUR[c][0], DuzenListe.EK_TUR[c][1]])
	for ara in [false, true]:
		if patron(ara) != "":
			s.append("dusman: %s = %s 0" % ["Q" if ara else "@", patron(ara)])
	s.append("[ZEMIN]")
	s.append_array(zemin)
	if arka.any(func(r: String) -> bool: return r.count(".") < en):
		s.append("[ARKA]")
		s.append_array(arka)
	return "\n".join(s) + "\n"


func _duraklar() -> Array:
	var x := []
	for r in zemin:
		for i in en:
			if r[i] == DURAK and not "%d:%d" % [i, i + 26] in x:
				x.append("%d:%d" % [i, i + 26])
	x.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	return x


## Adı dışında bölümün parmak izi: yapanın bitirdiği hâl ile paylaştığı hâl aynı mı.
func ozet() -> String:
	return metin(false).sha256_text()


static func _red(neden: String) -> DuzenVeri:
	hata = neden
	return null


## Bölüm metnini okur. Tanınmayan tek bir satır, harf ya da değer varsa null döner ve `hata` nedeni söyler.
static func metinden(s: String) -> DuzenVeri:
	hata = ""
	if s.length() > METIN_SINIRI:
		return _red("BÖLÜM ÇOK BÜYÜK")
	if _izin.is_empty():
		for k in 2:
			var harf := ".w;" if k == 0 else "."
			for sekme in DuzenListe.PALET:
				for o in sekme:
					if o.length() == k + 1:
						harf += o[k]
			var kacis := ""
			for c in harf:
				kacis += "\\" + c if c.unicode_at(0) < 128 and not c.is_valid_identifier() and not c.is_valid_int() else c
			_izin.append(RegEx.create_from_string("^[%s]+$" % kacis))
	var v := DuzenVeri.new(0, 0)
	v.ayar.patron = ""
	v.ayar.ara = ""
	var katlar := {}
	var kat := ""
	for ham in s.split("\n"):
		var l := ham.strip_edges(false, true)
		if l in ["[ZEMIN]", "[ARKA]"]:
			if katlar.has(l) or (l == "[ARKA]" and not katlar.has("[ZEMIN]")):
				return _red("BOZUK BÖLÜM")
			kat = l
			katlar[l] = [] as Array[String]
		elif l == "" or (kat == "" and l.begins_with("# ")):
			continue
		elif kat == "":
			var i := l.find(":")
			if i < 1 or not v._baslik_oku(l.left(i), l.substr(i + 1).strip_edges()):
				return _red("BOZUK BÖLÜM")
		else:
			if katlar[kat].size() >= BOYLAR[-1] or l.length() > EN_COK or _izin[int(kat == "[ARKA]")].search(l) == null:
				return _red("BOZUK BÖLÜM")
			katlar[kat].append(l)
	v.zemin = katlar.get("[ZEMIN]", v.zemin)
	v.boy = v.zemin.size()
	v.en = v.zemin[0].length() if v.boy else 0
	v.arka = katlar.get("[ARKA]", v.arka)
	if v.arka.is_empty():
		for y in v.boy:
			v.arka.append(".".repeat(v.en))
	if not v.boy in BOYLAR or v.arka.size() != v.boy or v.en < EN_AZ:
		return _red("BOZUK BÖLÜM")
	for r in v.zemin + v.arka:
		if r.length() != v.en or (r.begins_with("[") and r.ends_with("]")):
			return _red("BOZUK BÖLÜM")
	for c in DuzenListe.TEK:
		if v._say([c]) > 1:
			return _red("BOZUK BÖLÜM")
	if v.bul("@").x >= 0 and v.ayar.patron == "" or v.bul("Q").x >= 0 and v.ayar.ara == "":
		return _red("BOZUK BÖLÜM")
	if v.dusman_say() > DUSMAN_SINIRI or v.duzenek_say() > DUZENEK_SINIRI:
		return _red("BÖLÜMDE ÇOK FAZLA NESNE VAR")
	for x in v.en:
		v._sivi(x)
	v.ayar.patron = v.ayar.patron if v.ayar.patron != "" else "boss_tank"
	v.ayar.ara = v.ayar.ara if v.ayar.ara != "" else "ara_kaya"
	return v


func _baslik_oku(k: String, d: String) -> bool:
	match k:
		"surum":
			return d == SURUM
		"ad":
			ad = ad_temizle(d)
		"tema":
			ayar.tema = d
			return DuzenListe.TEMA.has(d)
		"muzik":
			ayar.muzik = "" if d == DuzenListe.TEMA[ayar.tema][2] else d
			return DuzenListe.muzikler().has(d)
		"boss_muzik":      # patrondan yeniden hesaplanır
			return DuzenListe.PATRON.values().any(func(p: Array) -> bool: return p[1] == d)
		"asagi_kaydir":
			return d == "evet"
		"zorluk":
			ayar.zorluk = ["0", "1", "2"].find(d)
			return ayar.zorluk >= 0
		"hava":
			ayar.hava = d
			return DuzenListe.HAVA.has(d)
		"su":
			ayar.asit = true
			return d == "asit"
		"yercekimi":
			ayar.hafif = true
			return d == "0.6"
		"kamera_dur":      # duraklar haritadaki işaretlerden gelir
			return d.length() < 400
		"dusman":
			var p := d.split(" ", false)
			if p.size() != 4 or p[1] != "=":
				return false
			if p[0] in ["@", "Q"]:
				var ara := p[0] == "Q"
				ayar["ara" if ara else "patron"] = p[2]
				return p[2] != "" and p[3] == "0" and (DuzenListe.ARA if ara else DuzenListe.PATRON).has(p[2])
			return DuzenListe.EK_TUR.has(p[0]) and DuzenListe.EK_TUR[p[0]][0] == p[2] and str(DuzenListe.EK_TUR[p[0]][1]) == p[3]
		_:
			return false
	return true


# ------------------------------------------------------------ paylaşım ----

static func _ozet4(b: PackedByteArray) -> PackedByteArray:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_SHA256)
	c.update(b)
	return c.finish().slice(0, 4)


## Paylaşım kodu: AH1- ve url güvenli base64; içinde 4 bayt özet, 2 bayt açık boy, sıkıştırılmış metin.
func kod() -> String:
	var acik := metin().to_utf8_buffer()
	var govde := PackedByteArray([0, 0])
	govde.encode_u16(0, acik.size())
	govde.append_array(acik.compress(FileAccess.COMPRESSION_DEFLATE))
	var b := _ozet4(govde)
	b.append_array(govde)
	return KOD_BASI + Marshalls.raw_to_base64(b).replace("+", "-").replace("/", "_").rstrip("=")


static func koddan(s: String) -> DuzenVeri:
	hata = ""
	if s.length() > KOD_SINIRI * 2:
		return _red("KOD ÇOK UZUN")
	for bosluk in [" ", "\n", "\r", "\t"]:      # mesaj uygulamaları satır böler
		s = s.replace(bosluk, "")
	if s.length() > KOD_SINIRI:
		return _red("KOD ÇOK UZUN")
	if not s.begins_with(KOD_BASI):
		return _red("BU BİR BÖLÜM KODU DEĞİL")
	s = s.substr(KOD_BASI.length())
	if RegEx.create_from_string("^[A-Za-z0-9_-]+$").search(s) == null or s.length() % 4 == 1:
		return _red("KOD EKSİK YA DA BOZUK")
	s = s.replace("-", "+").replace("_", "/")
	var b := Marshalls.base64_to_raw(s + "=".repeat((4 - s.length() % 4) % 4))
	if b.size() < 12 or b.size() > SIKI_SINIRI:
		return _red("KOD EKSİK YA DA BOZUK")
	var govde := b.slice(4)
	if _ozet4(govde) != b.slice(0, 4):
		return _red("KOD EKSİK YA DA BOZUK")
	var boyu := govde.decode_u16(0)
	if boyu < 1 or boyu > METIN_SINIRI:
		return _red("BÖLÜM ÇOK BÜYÜK")
	# çıktı tam `boyu` bayttan büyük olamaz: sıkıştırma bombası açılmaz
	var acik := govde.slice(2).decompress(boyu, FileAccess.COMPRESSION_DEFLATE)
	if acik.size() != boyu:
		return _red("KOD EKSİK YA DA BOZUK")
	return metinden(acik.get_string_from_utf8())


# --------------------------------------------------------------- bölüm ----

## Bölüm sahnesinin kurucusu; Dunya ve düzenleyicinin görünümü aynı kurucuyu kullanır.
func yapici() -> BolumYapici:
	var b := BolumYapici.new()
	b.tema = BolumYapici.TEMALAR[ayar.tema]
	b.tiles = JSON.parse_string(FileAccess.get_file_as_string(b.tema.json))
	var dusman := BolumYapici.DUSMAN.duplicate()
	dusman.merge(DuzenListe.EK_TUR, true)
	dusman["@"] = [ayar.patron, 0]
	dusman["Q"] = [ayar.ara, 0]
	b.info = {"ad": ad, "tema": ayar.tema, "muzik": muzik(), "boss_muzik": DuzenListe.PATRON[patron()][1], "asagi_kaydir": "evet", "hava": ayar.hava,
		"su": "asit" if ayar.asit else "normal", "yercekimi": "0.6" if ayar.hafif else "", "kamera_dur": " ".join(_duraklar()), "dusman": dusman}
	b.w = en
	b.h = boy
	for r in zemin:
		b.zemin.append(r.replace(DURAK, "."))
	b.arka.assign(arka)
	return b


## `bas`: başlangıç işareti yerine bu hücreden başlat (düzenleyicide BURADAN).
func sahne(bas := Vector2i(-1, -1)) -> Node2D:
	var b := yapici()
	var s := b._make_scene("Duzen")
	for h_ in b.errors:
		push_warning("DÜZEN: " + h_)
	if bas.x < 0:
		bas = bul("*")
	if s.has_node("PlayerStart"):      # yapıcı başlangıcı hep 4. sütuna koyar; burada işaretin sütunudur
		s.get_node("PlayerStart").position = Vector2(maxf(72.0, bas.x * 16.0 + 8.0), zemin_satiri(bas.x, bas.y) * 16.0 - 80.0)
	return s


# ------------------------------------------------------------- şablonlar ----

const SABLON := ["BOŞ", "DÜZ YOL", "DİKEY TIRMANIŞ", "PATRON ARENASI"]

static func sablon(no: int) -> DuzenVeri:
	var v: DuzenVeri = DuzenVeri.new([120, 150, 84, 66][no], [20, 20, 40, 20][no])
	v.ad = ["YENİ BÖLÜM", "DÜZ YOL", "DİKEY TIRMANIŞ", "PATRON ARENASI"][no]
	var y0 := v.boy - 4
	v.doldur(Rect2i(0, y0, v.en, 4), "#")
	v._yaz(4, y0 - 1, "*")
	match no:
		1:
			v.ayar.hava = "yaprak"
			for x in [34, 78]:
				v.temizle(Rect2i(x, y0, 3, 4))
			v.doldur(Rect2i(108, y0, 6, 3), "~")
			for p in [[14, 13, 6], [40, 13, 5], [47, 10, 7], [84, 13, 6], [92, 10, 6], [120, 13, 7]]:
				v.doldur(Rect2i(p[0], p[1], p[2], 1), "=")
			v.doldur(Rect2i(64, y0 - 1, 6, 1), "#")
			v.doldur(Rect2i(66, y0 - 2, 4, 1), "#")
			for p in [["R", 22, 15], ["N", 18, 12], ["1", 10, 15], ["R", 30, 15], ["J", 44, 15], ["N", 51, 9], ["!", 60, 15], ["G", 68, 13], ["2", 57, 15],
					["R", 76, 15], ["U", 86, 6], ["N", 96, 9], ["T", 102, 15], ["J", 118, 15], ["B", 126, 15], ["R", 136, 15], ["a", 7, 15], ["b", 12, 15],
					["o", 27, 15], ["g", 56, 15], ["c", 62, 15], ["f", 90, 15], ["i", 73, 15], ["h", 132, 15], ["e", 140, 15]]:
				v.koy(p[0], p[1], p[2])
		2:
			v.ayar.tema = "magara"
			v.koy(DURAK, 16, y0 - 1)
			v.doldur(Rect2i(41, 9, 43, 27), "#")
			for p in [[20, 33, 6], [28, 30, 6], [35, 27, 6], [27, 24, 6], [19, 21, 6], [33, 15, 8], [24, 12, 6], [33, 10, 7]]:
				v.doldur(Rect2i(p[0], p[1], p[2], 1), "=")
			v.doldur(Rect2i(22, 18, 1, 3), "|")
			v.doldur(Rect2i(20, 17, 11, 1), "=")
			for p in [["C", 18, 35], ["2", 24, 32], ["F", 37, 26], ["O", 29, 20], ["N", 28, 16], ["!", 44, 8], ["C", 56, 8], ["Z", 66, 8], ["6", 50, 8],
					["n", 10, 35], ["m", 48, 8], ["j", 72, 8]]:
				v.koy(p[0], p[1], p[2])
		3:
			v.ayar.tema = "demir"
			v.doldur(Rect2i(0, y0, v.en, 4), "%")
			v.doldur(Rect2i(16, 13, 6, 1), "=")
			v.doldur(Rect2i(40, 13, 7, 1), "=")
			for p in [["2", 12, 15], ["R", 24, 15], ["3", 19, 12], ["!", 30, 15], ["6", 33, 15], ["@", 57, 15]]:
				v.koy(p[0], p[1], p[2])
	return v
