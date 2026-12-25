## v5.41: oyuncu GÖRÜNÜMLERİ (KARAKTER seçimi). Beş görünüm: MAVİ KOMANDO (varsayılan), KAMUFLAJ ve MOR
## MUHAFIZ (aynı komando çizimi, ÇALIŞMA ZAMANI PALETİ: silah_boya.gdshader'daki palet_a / palet_b
## tablosu; ek dosya yok), KIZIL MUHAFIZ (kendi el çizimi kareleri: "km_*"; ÖNCÜ-07 de v5.56'dan beri palet, eski "o7_*" için ESKI_ONCU07;
## araclar/grafik/v541/karakter_uret.py üretir). Oyuncu başına seçim Ayar.gorunum'da.
## Kilitler: Mavi açık; Kamuflaj mağazadan (600 kredi); Mor Muhafız oyunu bir kez bitirince;
## Öncü-07 mağazadan (900); Kızıl Muhafız oyunu ZOR'da bitirince. Açılanlar Ayar.gorunum_acik'ta.
## Test: --karakter ID, --karakter2 ID (kilide bakmaz, kaydedilmez), --tum-kilitler-acik.
class_name Gorunum
extends RefCounted

## v5.56: ÖNCÜ-07 artık yeni Mavi Komando'nun PALET görünümü (siyah metalik zırh, turuncu omuzluk, beyaz vizör).
## true ise eski bağımsız "o7_*" çizimi geri gelir.
const ESKI_ONCU07 := false

const LISTE := [
	{"id": "komando", "ad": "KOMANDO", "onek": "pg", "palet": "komando", "kilit": "acik"},
	{"id": "hayalet", "ad": "HAYALET", "onek": "pg", "palet": "hayalet", "kilit": "acik"},
	{"id": "muhendis", "ad": "MÜHENDİS", "onek": "pg", "palet": "muhendis", "kilit": "acik"},
	{"id": "mavi", "ad": "MAVİ KOMANDO", "onek": "pg", "palet": "", "kilit": "acik"},
	{"id": "kamuflaj", "ad": "KAMUFLAJ", "onek": "pg", "palet": "kamuflaj", "kilit": "magaza", "fiyat": 600},
	{"id": "mor", "ad": "MOR MUHAFIZ", "onek": "pg", "palet": "mor", "kilit": "bitir"},
	{"id": "oncu07", "ad": "ÖNCÜ-07", "onek": "o7" if ESKI_ONCU07 else "pg", "palet": "" if ESKI_ONCU07 else "oncu07", "kilit": "magaza", "fiyat": 900},
	{"id": "kizil", "ad": "KIZIL MUHAFIZ", "onek": "km", "palet": "", "kilit": "zor", "fiyat": 1500},
]

## 12.35: kıyafet renkleri (game/kahraman.gdshaderinc): pelerin ve omuz, açık zırh, koyu kumaş, vizör, desen. Alfa: boyanın gücü.
const KIYAFET := {
	"komando": {"ton": Color("2c81d5"), "zirh": Color("c9b48e80"), "kumas": Color("4e5a6cb0"), "vizor": Color("ffb347")},
	"hayalet": {"ton": Color("0f6f78"), "zirh": Color("3d4c5af0"), "kumas": Color("20303cff"), "vizor": Color("3dfff0"), "hale": Color("27dddfc0")},
	"muhendis": {"ton": Color("e08a1e"), "zirh": Color("f2b83cd0"), "kumas": Color("5b5148c0"), "vizor": Color("ff7a2a")},
	"mavi": {"ton": Color("187eff")},
	"kamuflaj": {"ton": Color("8fae52"), "zirh": Color("a3a26af0"), "kumas": Color("56603cd0"), "vizor": Color("ffc24a"), "leke": 1.0},
	"mor": {"ton": Color("9a4df0"), "zirh": Color("6f6390e0"), "kumas": Color("3f3560d0"), "vizor": Color("ffd84a")},
	"oncu07": {"ton": Color("f66c1e"), "zirh": Color("4a4d55f0"), "kumas": Color("26272cd0"), "vizor": Color("ffffff")},
	"kizil": {"ton": Color("e0201c"), "zirh": Color("5a4a4ce0"), "kumas": Color("3a2428d0"), "vizor": Color("ff4a3a")},
	"cizim": {"ton": Color(1, 1, 1, 0)},      # kendi renkleriyle çizilmiş kahraman: boya yok
}


static func giydir(m: ShaderMaterial, id: String) -> void:
	var k: Dictionary = KIYAFET.get(id, KIYAFET.mavi)
	for ad in ["ton", "zirh", "kumas", "vizor", "hale"]:
		m.set_shader_parameter(ad, k.get(ad, Color(1, 1, 1, 0)))
	m.set_shader_parameter("leke", k.get("leke", 0.0))


## Doğuş ışık sütunu ve atılma hayaletlerinin rengi: [ışık, hayalet] ("ikinci": iki oyuncu aynı MAVİ'deyse P2).
const ISIK := {
	"komando": [Color("499aff"), Color("499aff")],
	"hayalet": [Color("26ffdf"), Color("26ffdf")],
	"muhendis": [Color("ffbb32"), Color("ffbb32")],
	"mavi": [Color(0.55, 0.85, 1.0), Color(0.45, 0.95, 1.6)],
	"ikinci": [Color(0.6, 1.0, 0.6), Color(0.6, 1.5, 0.6)],
	"kamuflaj": [Color(0.65, 1.0, 0.55), Color(0.7, 1.4, 0.6)],
	"mor": [Color(0.75, 0.6, 1.0), Color(1.1, 0.7, 1.6)],
	"oncu07": [Color(1.0, 0.7, 0.4), Color(1.6, 1.0, 0.55)],
	"kizil": [Color(1.0, 0.5, 0.45), Color(1.6, 0.6, 0.55)],
}

## Mavi komandonun 21 renginden palet eşlemesi (kaynak RGB -> hedef RGB). Gri / siyah ve namlu alevi
## renkleri aynen kalır. Hedefler kullanıcının renk örneği GIF'lerinden (renk_kamuflaj.gif,
## renk_mor.gif) seçildi: yeşil + bej + turuncu; mor + sarı + camgöbeği.
const PALETLER := {
	"komando": [
		[[21, 42, 98], [16, 30, 83]],
		[[28, 89, 140], [24, 57, 112]],
		[[42, 100, 198], [25, 77, 167]],
		[[61, 130, 233], [36, 120, 222]],
		[[121, 155, 244], [86, 164, 255]],
		[[149, 175, 247], [146, 204, 255]],
		[[211, 245, 255], [213, 247, 255]],
		[[79, 6, 11], [103, 12, 34]],
		[[182, 7, 17], [180, 8, 36]],
		[[225, 36, 15], [243, 33, 38]],
		[[239, 90, 90], [255, 117, 71]],
		[[230, 122, 93], [223, 120, 70]],
		[[255, 180, 150], [255, 193, 138]],
		[[7, 194, 208], [91, 186, 250]],
		[[73, 231, 244], [195, 235, 255]],
	],
	"hayalet": [
		[[21, 42, 98], [16, 21, 42]],
		[[28, 89, 140], [24, 38, 54]],
		[[42, 100, 198], [40, 52, 73]],
		[[61, 130, 233], [57, 78, 104]],
		[[121, 155, 244], [82, 117, 146]],
		[[149, 175, 247], [136, 181, 192]],
		[[211, 245, 255], [200, 255, 255]],
		[[79, 6, 11], [5, 57, 69]],
		[[182, 7, 17], [0, 131, 131]],
		[[225, 36, 15], [18, 222, 202]],
		[[239, 90, 90], [138, 255, 236]],
		[[230, 122, 93], [32, 54, 70]],
		[[255, 180, 150], [73, 102, 118]],
		[[7, 194, 208], [24, 237, 223]],
		[[73, 231, 244], [201, 255, 251]],
	],
	"muhendis": [
		[[21, 42, 98], [69, 37, 31]],
		[[28, 89, 140], [120, 65, 34]],
		[[42, 100, 198], [185, 96, 16]],
		[[61, 130, 233], [244, 153, 21]],
		[[121, 155, 244], [255, 192, 54]],
		[[149, 175, 247], [255, 229, 118]],
		[[211, 245, 255], [255, 245, 188]],
		[[79, 6, 11], [35, 24, 49]],
		[[182, 7, 17], [57, 39, 55]],
		[[225, 36, 15], [85, 52, 66]],
		[[239, 90, 90], [148, 96, 78]],
		[[230, 122, 93], [209, 118, 80]],
		[[255, 180, 150], [255, 182, 129]],
		[[7, 194, 208], [229, 134, 19]],
		[[73, 231, 244], [255, 229, 113]],
	],
	"kamuflaj": [
		[[121, 155, 244], [59, 97, 54]], [[28, 89, 140], [34, 55, 32]], [[149, 175, 247], [221, 175, 98]],
		[[211, 245, 255], [238, 205, 140]], [[118, 179, 200], [86, 140, 80]],
		[[225, 36, 15], [223, 59, 9]], [[140, 32, 33], [150, 40, 8]], [[239, 90, 90], [240, 110, 50]],
		[[230, 122, 93], [238, 140, 70]], [[255, 180, 150], [255, 205, 150]],
		# v5.45: yeni Mavi Komando'nun ek renkleri (araclar/grafik/v545/palet.json), parlaklığa göre aynı aile
		[[42, 100, 198], [40, 64, 37]], [[79, 6, 11], [66, 18, 4]], [[7, 194, 208], [86, 140, 80]], [[61, 130, 233], [48, 79, 44]], [[21, 42, 98], [19, 30, 18]], [[73, 231, 244], [160, 205, 120]], [[89, 120, 176], [47, 77, 43]], [[182, 7, 17], [141, 38, 8]],
	],
	"oncu07": [
		# mavi zırh rampası -> koyu gunmetal metal (gerçek parlak vurgularla, koyu zeminde de okunur)
		[[21, 42, 98], [15, 16, 21]], [[28, 89, 140], [33, 36, 44]], [[42, 100, 198], [49, 53, 63]],
		[[61, 130, 233], [67, 73, 87]], [[89, 120, 176], [57, 62, 75]], [[118, 179, 200], [84, 92, 108]],
		[[121, 155, 244], [96, 104, 120]], [[149, 175, 247], [128, 137, 154]], [[183, 214, 246], [170, 180, 196]],
		[[211, 245, 255], [214, 222, 234]], [[220, 240, 255], [232, 238, 246]],
		# kırmızı omuzluk / diz-bot -> turuncu
		[[79, 6, 11], [92, 38, 4]], [[140, 32, 33], [166, 74, 8]], [[182, 7, 17], [208, 100, 8]], [[225, 36, 15], [243, 132, 18]],
		[[239, 90, 90], [251, 168, 62]], [[230, 122, 93], [248, 158, 66]], [[255, 180, 150], [255, 216, 150]], [[255, 126, 75], [255, 160, 52]],
		# camgöbeği vizör / ışık -> beyaz
		[[7, 194, 208], [226, 232, 240]], [[73, 231, 244], [255, 255, 255]],
	],
	"mor": [
		[[121, 155, 244], [91, 46, 141]], [[28, 89, 140], [56, 26, 91]], [[149, 175, 247], [132, 81, 192]],
		[[211, 245, 255], [211, 177, 247]], [[118, 179, 200], [70, 200, 215]],
		[[225, 36, 15], [246, 197, 68]], [[140, 32, 33], [200, 146, 34]], [[239, 90, 90], [251, 214, 94]],
		[[230, 122, 93], [251, 222, 120]], [[255, 180, 150], [255, 232, 170]],
		# v5.45: yeni Mavi Komando'nun ek renkleri (araclar/grafik/v545/palet.json), parlaklığa göre aynı aile
		[[42, 100, 198], [64, 30, 102]], [[79, 6, 11], [88, 64, 15]], [[61, 130, 233], [76, 37, 119]], [[21, 42, 98], [31, 14, 50]], [[89, 120, 176], [74, 36, 117]], [[182, 7, 17], [188, 137, 32]],
	],
}

## Palet görünümlerinde kenar (metal parıltısı) gücü: koyu kenar pikselleri hafif açılır (silah_boya.gdshader "kenar").
const PALET_KENAR := {"oncu07": 0.6}

## Test bayrağıyla zorla açılanlar (--karakter ID) ve hepsini açan bayrak (--tum-kilitler-acik).
static var zorla: Array = []
static var tum_acik := false
static var _portre_onbellek := {}
static var _namlu_tablo := {}
static var _namlu_yuklu := false


static func bul(id: String) -> Dictionary:
	for g in LISTE:
		if g.id == id:
			return g
	return LISTE[sira("mavi")]


## 12.42: DENE koşusunda satın alınmadan giyilen kahraman
static var deneme := ""


static func sira(id: String) -> int:
	for i in LISTE.size():
		if LISTE[i].id == id:
			return i
	return sira("mavi") if id!="mavi" else 0


static func acik_mi(id: String) -> bool:
	if tum_acik or id in zorla or id in Ayar.gorunum_acik or Satin.karakterler_acik():
		return true
	return str(bul(id).kilit) == "acik"


## Kilitliyken gösterilen açılma koşulu.
static func kilit_yazisi(id: String) -> String:
	var g := bul(id)
	match str(g.kilit):
		"magaza":
			return "MAĞAZADAN AL: %d KREDİ" % int(g.fiyat)
		"bitir":
			return "OYUNU BİR KEZ BİTİR" + (" YA DA MAĞAZA" if Satin.gerekli() else "")
		"zor":
			return "OYUNU ZOR'DA BİTİR YA DA MAĞAZA"
	return ""


## Oyuncu `no` (1 / 2) için etkin görünüm: seçili kimlik (kilitliyse MAVİ).
static func secili(no: int) -> String:
	if deneme != "" and no == 1:
		return deneme
	var id := str(Ayar.gorunum[clampi(no - 1, 0, 1)])
	# Çevrimiçinde kahramanı iki cihaz da mesajdan alır: buradaki kilide bakılsa iki oyun ayrılırdı.
	return id if ISIK.has(id) and id!="ikinci" and (Kayit.ag_aktif or acik_mi(id)) else "mavi"


## {id, onek, palet, ikinci, ton}: iki oyuncu aynı görünümdeyse ikincisinin tonu otomatik farklıdır
## (MAVİ'de eski yeşil / sarı çevirme, ötekilerde renk halkası yarım tur).
static func cozum(no: int) -> Dictionary:
	var id := secili(no)
	var g := bul(id)
	var ikinci := false
	var ton := 0.0
	if no == 2 and id == secili(1):
		if id == "mavi":
			ikinci = true
		else:
			ton = 0.5
	return {"id": id, "onek": str(g.onek), "palet": str(g.palet), "ikinci": ikinci, "ton": ton}


## Kare anahtarı ön eki: KLASİK seçiliyse "p", yoksa görünümün öneki ("pg" / "o7" / "km").
static func onek(no: int) -> String:
	if Ayar.karakter_onek() != "pg":
		return Ayar.karakter_onek()
	return str(bul(secili(no)).onek)


## Kendi kareleri olan görünüm (palet değil): "o7" / "km".
static func ozel(no: int) -> bool:
	return onek(no) in ["o7", "km"]


static func isik_rengi(no: int, hayalet := false) -> Color:
	var k := secili(no)
	if no==2 and k=="mavi" and secili(1)=="mavi":
		k = "ikinci"
	return ISIK[k][1 if hayalet else 0]


## Gölgelendirici malzemesine paleti / tonu yazar (oyuncu `no`'nun etkin görünümü).
static func boya_uygula(m: ShaderMaterial, no: int) -> void:
	var c := cozum(no)
	boya_id(m, str(c.id), float(c.ton), bool(c.ikinci), onek(no) == "pg")


## Verilen görünüm kimliğinin paletini yazar (KARAKTER SEÇ önizlemesi için de).
static func boya_id(m: ShaderMaterial, id: String, ton := 0.0, ikinci := false, palet_acik := true) -> void:
	m.set_shader_parameter("evren", 64)
	m.set_shader_parameter("ikinci", ikinci)
	m.set_shader_parameter("ton_kaydir", ton)
	var tablo: Array = PALETLER.get(str(bul(id).palet), [])
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for i in 24:
		if i < tablo.size():
			a.append(Vector3(tablo[i][0][0], tablo[i][0][1], tablo[i][0][2]) / 255.0)
			b.append(Vector3(tablo[i][1][0], tablo[i][1][1], tablo[i][1][2]) / 255.0)
		else:
			a.append(Vector3.ZERO)
			b.append(Vector3.ZERO)
	m.set_shader_parameter("palet_a", a)
	m.set_shader_parameter("palet_b", b)
	m.set_shader_parameter("palet_n", tablo.size() if palet_acik else 0)
	m.set_shader_parameter("kenar", float(PALET_KENAR.get(str(bul(id).palet), 0.0)) if palet_acik else 0.0)


static func malzeme(no: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://oyun/oyuncu/silah_boya.gdshader")
	boya_uygula(m, no)
	return m


## Namlu ucu tablosu ("nisan,durum" -> [x, y]); yalnız o7 / km (assets/v57/sprite/karakter_namlu.json).
static func namlu(on: String, nisan: int, durum: int) -> Variant:
	if not _namlu_yuklu:
		_namlu_yuklu = true
		var yol := "res://assets/v57/sprite/karakter_namlu.json"
		if FileAccess.file_exists(yol):
			var d = JSON.parse_string(FileAccess.get_file_as_string(yol))
			if d is Dictionary:
				_namlu_tablo = d
	var t: Dictionary = _namlu_tablo.get(on, {})
	var v = t.get("%d,%d" % [nisan, durum])
	if v == null:
		return null
	return Vector2(v[0], v[1])


## HUD portresi (18x16): oyuncu `no` için.
static func portre(no: int) -> Texture2D:
	var on := onek(no)
	var c := cozum(no)
	var anahtar := "%s_%s_%s" % [on, str(c.palet), "2" if c.ikinci else "1"]
	if _portre_onbellek.has(anahtar):
		return _portre_onbellek[anahtar]
	var dosya := "pgn" if (on == "pg" and not OyuncuGorunum.ESKI_MAVI_V545) else on     # v5.45: yeni Mavi Komando portresi
	var yol := "res://assets/v36/hud/portre_%s%s.png" % [dosya, "_2" if c.ikinci else ""]
	var tex: Texture2D = load(yol)
	var tablo: Array = PALETLER.get(str(c.palet), [])
	if tex and on == "pg" and not tablo.is_empty():
		var img: Image = tex.get_image()
		for y in img.get_height():
			for x in img.get_width():
				var px := img.get_pixel(x, y)
				if px.a < 0.5:
					continue
				for e in tablo:
					if absi(roundi(px.r * 255.0) - int(e[0][0])) <= 2 and absi(roundi(px.g * 255.0) - int(e[0][1])) <= 2 \
							and absi(roundi(px.b * 255.0) - int(e[0][2])) <= 2:
						img.set_pixel(x, y, Color8(int(e[1][0]), int(e[1][1]), int(e[1][2]), 255))
						break
		tex = ImageTexture.create_from_image(img)
	_portre_onbellek[anahtar] = tex
	return tex


## Mağazadan görünüm satın alma (`fiyat`ı olanlar). Dönüş: "alindi", "yetmez", "zaten", "" (mağazadan alınmaz).
static func satin_al(id: String) -> String:
	var g := bul(id)
	if not g.has("fiyat"):
		return ""
	if id in Ayar.gorunum_acik or Satin.karakterler_acik():
		return "zaten"
	if Ayar.kredi < int(g.fiyat):
		return "yetmez"
	Ayar.kredi -= int(g.fiyat)
	Ayar.gorunum_acik.append(id)
	Ayar.kaydet()
	Skor.olay("harcama")
	return "alindi"


## Oyun bitince (son bölüm geçildi): MOR MUHAFIZ; ZOR'da ayrıca KIZIL MUHAFIZ. Yeni açılanların adlarını döndürür.
static func bitirme_acilisi(zorluk: int) -> Array:
	var yeni: Array = []
	if not "mor" in Ayar.gorunum_acik:
		Ayar.gorunum_acik.append("mor")
		yeni.append("mor")
	if zorluk >= Ayar.ZOR and not "kizil" in Ayar.gorunum_acik:
		Ayar.gorunum_acik.append("kizil")
		yeni.append("kizil")
	if not yeni.is_empty():
		Ayar.kaydet()
	return yeni
