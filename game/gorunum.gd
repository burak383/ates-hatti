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

## 12.81: Komando'nun kıyafet renkleri. Yalnız görünümdür, ağa gitmez; alınanlar Ayar.gorunum_acik'ta durur.
const RENKLER := [
	{"id": "beyaz", "ad": "KUTUP BEYAZI", "fiyat": 0},
	{"id": "klasik", "ad": "KLASİK MAVİ", "fiyat": 250},
	{"id": "turkuaz", "ad": "TURKUAZ", "fiyat": 350},
	{"id": "gece", "ad": "GECE ALTINI", "fiyat": 500},
	{"id": "kum", "ad": "ÇÖL TOZU", "fiyat": 300},
	{"id": "zumrut", "ad": "ZÜMRÜT", "fiyat": 350},
	{"id": "gul", "ad": "GÜL KURUSU", "fiyat": 350},
	{"id": "firtina", "ad": "FIRTINA", "fiyat": 450},
	{"id": "efsane", "ad": "EFSANE"},      # fiyatı olmayan ürün satılmaz: koleksiyon ödülü (Magaza.ODUL)
]
## 12.84: oyuncu mermisinin rengi (iz, mermi ve namlu ışığı). Düşman mermisiyle karışmasın: kızıl ve turuncu yok.
const MERMILER := [
	{"id": "iz_asil", "ad": "STANDART", "fiyat": 0, "ton": Color(0, 0, 0, 0)},
	{"id": "iz_buz", "ad": "BUZ", "fiyat": 250, "ton": Color("7fe4ff")},
	{"id": "iz_yesil", "ad": "PLAZMA YEŞİLİ", "fiyat": 300, "ton": Color("5dff7a")},
	{"id": "iz_mor", "ad": "MENEKŞE", "fiyat": 300, "ton": Color("c07bff")},
	{"id": "iz_pembe", "ad": "NEON PEMBE", "fiyat": 350, "ton": Color("ff79d8")},
	{"id": "iz_altin", "ad": "ALTIN", "fiyat": 500, "ton": Color("ffd95e")},
	{"id": "iz_gok", "ad": "GÖKKUŞAĞI", "ton": Color("ffffff")},      # koleksiyon ödülü
	{"id": "iz_firtina", "ad": "FIRTINA", "ton": Color("6f9bff"), "yol": "ETKİNLİK ÖDÜLÜ"},      # `yol`: yalnız Sezon verir
]
## 12.85.1: atılınca arkada kalan gölgelerin rengi. Gökkuşağında her gölge ayrı renktir (iz_tonu).
const IZLER := [
	{"id": "atl_asil", "ad": "STANDART", "fiyat": 0, "ton": Color(0, 0, 0, 0)},
	{"id": "atl_buz", "ad": "BUZ", "fiyat": 200, "ton": Color("7fe4ff")},
	{"id": "atl_yesil", "ad": "PLAZMA YEŞİLİ", "fiyat": 250, "ton": Color("5dff7a")},
	{"id": "atl_pembe", "ad": "NEON PEMBE", "fiyat": 300, "ton": Color("ff79d8")},
	{"id": "atl_altin", "ad": "ALTIN", "fiyat": 450, "ton": Color("ffd95e")},
	{"id": "atl_gok", "ad": "GÖKKUŞAĞI", "fiyat": 700, "ton": Color("ffffff")},
	{"id": "atl_bahar", "ad": "BAHAR", "ton": Color("ffa6c9"), "yol": "ETKİNLİK ÖDÜLÜ"},
	{"id": "atl_deniz", "ad": "DENİZ", "ton": Color("2fd5d0"), "yol": "ETKİNLİK ÖDÜLÜ"},
]
## 12.85.1: yardımcı dronun gövde rengi
const DRONLAR := [
	{"id": "dr_asil", "ad": "STANDART", "fiyat": 0, "ton": Color(0, 0, 0, 0)},
	{"id": "dr_buz", "ad": "BUZ", "fiyat": 200, "ton": Color("7fe4ff")},
	{"id": "dr_zumrut", "ad": "ZÜMRÜT", "fiyat": 250, "ton": Color("35e29a")},
	{"id": "dr_mor", "ad": "MENEKŞE", "fiyat": 300, "ton": Color("c07bff")},
	{"id": "dr_pembe", "ad": "NEON PEMBE", "fiyat": 300, "ton": Color("ff79d8")},
	{"id": "dr_altin", "ad": "ALTIN", "fiyat": 500, "ton": Color("ffd95e")},
	{"id": "dr_kiraz", "ad": "KİRAZ", "ton": Color("ff5d7a"), "yol": "ETKİNLİK ÖDÜLÜ"},
]
## 13.3: tüfeğin kaplaması (game/silah.gdshaderinc). `ton2` ve `desen`: 1 leke, 2 çizgi. Yalnız HD çizimde görünür.
const SILAHLAR := [
	{"id": "sl_asil", "ad": "STANDART", "fiyat": 0, "ton": Color(0, 0, 0, 0)},
	{"id": "sl_buz", "ad": "BUZ", "fiyat": 300, "ton": Color("8fe0ff")},
	{"id": "sl_zumrut", "ad": "ZÜMRÜT", "fiyat": 350, "ton": Color("25d88a")},
	{"id": "sl_mor", "ad": "MENEKŞE", "fiyat": 350, "ton": Color("a767ff")},
	{"id": "sl_pembe", "ad": "NEON PEMBE", "fiyat": 350, "ton": Color("ff6fd2")},
	{"id": "sl_kamuflaj", "ad": "KAMUFLAJ", "fiyat": 450, "ton": Color("a8b56a"), "ton2": Color("3f5a34"), "desen": 1},
	{"id": "sl_kaplan", "ad": "KAPLAN", "fiyat": 600, "ton": Color("ffb52e"), "ton2": Color("2a1c14"), "desen": 2},
	{"id": "sl_altin", "ad": "ALTIN", "fiyat": 800, "ton": Color("ffcf4a")},
	{"id": "sl_galaksi", "ad": "GALAKSİ", "ton": Color("7a3cff"), "ton2": Color("2bd6ff"), "desen": 1, "yol": "SEZON ÖDÜLÜ"},
	{"id": "sl_kutup", "ad": "KUTUP IŞIĞI", "ton": Color("1fe0a0"), "ton2": Color("5a4cff"), "desen": 2, "yol": "SEZON ÖDÜLÜ"},
	{"id": "sl_yakut", "ad": "YAKUT", "ton": Color("ff2f55"), "ton2": Color("7a0a24"), "desen": 1, "yol": "SEZON ÖDÜLÜ"},
	{"id": "sl_karbon", "ad": "KARBON", "ton": Color("4a5260"), "ton2": Color("e8b64a"), "desen": 2, "yol": "SEZON ÖDÜLÜ"},
	{"id": "sl_seker", "ad": "ŞEKER KAMIŞI", "ton": Color("ff2f3a"), "ton2": Color("ffffff"), "desen": 2, "yol": "ETKİNLİK ÖDÜLÜ"},
	{"id": "sl_zafer", "ad": "ZAFER", "ton": Color("e02a2a"), "ton2": Color("ffcf4a"), "desen": 2, "yol": "ETKİNLİK ÖDÜLÜ"},
	{"id": "sl_bayrak", "ad": "AL YILDIZ", "ton": Color("e3141e"), "ton2": Color("ffffff"), "desen": 1, "yol": "ETKİNLİK ÖDÜLÜ"},
]
## 13.1: yardımcı dronun gövdesi (DronGovde)
const GOVDELER := [
	{"id": "gv_gozcu", "ad": "GÖZCÜ", "fiyat": 0},
	{"id": "gv_ari", "ad": "ARI", "fiyat": 450},
	{"id": "gv_sahin", "ad": "ŞAHİN", "fiyat": 500},
	{"id": "gv_kure", "ad": "KÜRE", "fiyat": 550},
	{"id": "gv_ufo", "ad": "UFO", "fiyat": 650},
	{"id": "gv_ejder", "ad": "EJDER", "fiyat": 800},
]
## Yalnız görünüşü değiştiren raflar: ürün ön eki -> [Ayar alanı, ürünler]. Rafın ilki herkeste vardır.
## Alınanlar Ayar.gorunum_acik'ta durur, kimlikler bütün raflarda tektir.
const RAF := {"r": ["renk", RENKLER], "b": ["mermi_renk", MERMILER], "z": ["iz_renk", IZLER], "d": ["dron_renk", DRONLAR], "v": ["dron_govde", GOVDELER], "s": ["silah_renk", SILAHLAR]}

## 12.35: kıyafet renkleri (game/kahraman.gdshaderinc): pelerin ve omuz, açık zırh, koyu kumaş, vizör, desen. Alfa: boyanın gücü.
const KIYAFET := {
	"beyaz": {"ton": Color("e9e3d2"), "zirh": Color("6b7480e0"), "kumas": Color("333b48d0"), "vizor": Color("ffb347")},
	"klasik": {"ton": Color("2c81d5"), "zirh": Color("c9b48e80"), "kumas": Color("4e5a6cb0"), "vizor": Color("ffb347")},
	"turkuaz": {"ton": Color("62c4ff"), "zirh": Color("2f6fd8f0"), "kumas": Color("152a66f0"), "vizor": Color("e8fbff")},
	"gece": {"ton": Color("3a3d49"), "zirh": Color("c79a3ce8"), "kumas": Color("1b1d26e0"), "vizor": Color("ffe08a")},
	"kum": {"ton": Color("c99f62"), "zirh": Color("a58d68e0"), "kumas": Color("5a4b38d0"), "vizor": Color("7de0ff")},
	"zumrut": {"ton": Color("1fa870"), "zirh": Color("d6dedcd0"), "kumas": Color("22382fd0"), "vizor": Color("b8ffd8")},
	"gul": {"ton": Color("cf6390"), "zirh": Color("d2c8ccd0"), "kumas": Color("3d303cd0"), "vizor": Color("ffd0e4")},
	"firtina": {"ton": Color("34486e"), "zirh": Color("93a6bce0"), "kumas": Color("1f2a3ee0"), "vizor": Color("ffd24a")},
	"efsane": {"ton": Color("6a2ee0"), "zirh": Color("f0c860f0"), "kumas": Color("1c1038e0"), "vizor": Color("7dfcff"), "hale": Color("b488ff90")},
	"hayalet": {"ton": Color("0f6f78"), "zirh": Color("3d4c5af0"), "kumas": Color("20303cff"), "vizor": Color("3dfff0"), "hale": Color("27dddfc0")},
	"muhendis": {"ton": Color("e08a1e"), "zirh": Color("f2b83cd0"), "kumas": Color("5b5148c0"), "vizor": Color("ff7a2a")},
	"mavi": {"ton": Color("1a6dff"), "zirh": Color("5aa2f0f0"), "kumas": Color("16306ef0"), "vizor": Color("7dfcff")},
	"kamuflaj": {"ton": Color("8fae52"), "zirh": Color("a3a26af0"), "kumas": Color("56603cd0"), "vizor": Color("ffc24a"), "leke": 1.0},
	"mor": {"ton": Color("9a4df0"), "zirh": Color("6f6390e0"), "kumas": Color("3f3560d0"), "vizor": Color("ffd84a")},
	"oncu07": {"ton": Color("f66c1e"), "zirh": Color("4a4d55f0"), "kumas": Color("26272cd0"), "vizor": Color("ffffff")},
	"kizil": {"ton": Color("e0201c"), "zirh": Color("5a4a4ce0"), "kumas": Color("3a2428d0"), "vizor": Color("ff4a3a")},
	"cizim": {"ton": Color(1, 1, 1, 0)},      # kendi renkleriyle çizilmiş kahraman: boya yok
}


static func giydir(m: ShaderMaterial, id: String) -> void:
	var k: Dictionary = KIYAFET.get(renk(id), KIYAFET.mavi)
	for ad in ["ton", "zirh", "kumas", "vizor", "hale"]:
		m.set_shader_parameter(ad, k.get(ad, Color(1, 1, 1, 0)))
	m.set_shader_parameter("leke", k.get("leke", 0.0))


## Doğuş ışık sütunu ve atılma hayaletlerinin rengi: [ışık, hayalet] ("ikinci": iki oyuncu aynı MAVİ'deyse P2).
const ISIK := {
	"beyaz": [Color("e6ecff"), Color("dfe6f5")],
	"klasik": [Color("499aff"), Color("499aff")],
	"turkuaz": [Color("7fe0ff"), Color("7fe0ff")],
	"gece": [Color("ffd27a"), Color("ffd27a")],
	"kum": [Color("ffdca0"), Color("ffdca0")],
	"zumrut": [Color("7dffc0"), Color("7dffc0")],
	"gul": [Color("ff9cc6"), Color("ff9cc6")],
	"firtina": [Color("9dbcff"), Color("9dbcff")],
	"efsane": [Color("c9a4ff"), Color("c9a4ff")],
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

## Hikâye panellerinde ve konuşan adında kahramanın rengi.
const VURGU := {"kizil": "fa252a", "mavi": "187eff", "beyaz": "c4c0b6", "klasik": "2c81d5", "turkuaz": "62c4ff", "gece": "b98f3a", "kum": "c99f62", "zumrut": "1fa870", "gul": "cf6390", "firtina": "5674ad", "efsane": "9a6cff",
	"hayalet": "27dddf", "muhendis": "ffa92c", "kamuflaj": "76ab38", "mor": "a85ef6", "oncu07": "f66c1e"}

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


static var _malzemeler := {}


## Raflardaki ürün; yoksa {}.
static func renk_bul(id: String) -> Dictionary:
	for raf in RAF.values():
		for r in raf[1]:
			if r.id == id:
				return r
	return {}


## 13.2: ağ oyununda iki oyuncunun raflardan taktıkları (Yerel paketi 79): oyuncu sırası -> {raf: kimlik}.
## Yalnız görünüştür; oyunun hesabı bunlara bakmaz.
static var ag: Array[Dictionary] = [{}, {}]


## Bu cihazın taktıkları, rafların sırasına göre birer bayt; sonda dronun seviyesi.
static func ag_paketi() -> PackedByteArray:
	var p := PackedByteArray()
	for raf in RAF:
		var id := takili(raf)
		p.append(RAF[raf][1].find_custom(func(r: Dictionary) -> bool: return r.id == id))
	p.append(dron_seviyesi(1))
	return p


## `sira`: 0 ev sahibi, 1 konuk. Tanınmayan numara standart sayılır; kısa paket (eski sürüm) kalanı standart bırakır.
static func ag_al(sira: int, p: PackedByteArray) -> void:
	var t := {}
	for i in mini(p.size(), RAF.size()):
		var raf: String = RAF.keys()[i]
		if p[i] < RAF[raf][1].size():
			t[raf] = str(RAF[raf][1][p[i]].id)
	if p.size() > RAF.size():
		t["seviye"] = clampi(p[RAF.size()], 1, DronGovde.TECRUBE.size())
	ag[sira] = t


## Oyuncunun çizilecek kahramanı: ağda Komando'nun kıyafeti de eklenir ("komando:gece"), çünkü iki Komando ayrı giyinebilir.
static func gorunen(no: int) -> String:
	var id := secili(no)
	return "komando:" + takili("r", no) if id == "komando" and Kayit.ag_aktif else id


## Raftan takılı olan: DENE koşusunda denenen, yoksa seçili ve sahip olunan, yoksa rafın ilki.
static func takili(raf: String, no := 1) -> String:
	if Kayit.ag_aktif:
		return ag[no - 1].get(raf, str(RAF[raf][1][0].id))
	if Magaza.deneme != "":
		for u in Magaza.denenen():
			if u.begins_with(raf + "_"):
				return u.substr(2)
	var id: String = Ayar.get(RAF[raf][0])
	return id if RAF[raf][1].any(func(r: Dictionary) -> bool: return r.id == id) and renk_acik(id) else str(RAF[raf][1][0].id)


## Takılı ürünün tonu; standartta ve aynı ekrandaki 2. oyuncuda `asil`.
static func ton(raf: String, no: int, asil := Color.TRANSPARENT) -> Color:
	if no != 1 and not (no == 2 and Kayit.ag_aktif):
		return asil
	var t: Color = renk_bul(takili(raf, no)).ton
	if raf == "b" and t == Color.WHITE:      # gökkuşağı mermi: yeşilden mora sekiz ton (kızıl ve turuncu düşmanındır)
		t = Color.from_hsv(0.3 + 0.07 * (Time.get_ticks_msec() / 90 % 8), 0.55, 1.0)
	return t if t.a > 0.0 else asil


## Oyuncunun raftan taktığı; aynı ekrandaki 2. oyuncuda standart.
static func taktigi(raf: String, no: int) -> String:
	return takili(raf, no) if no == 1 or Kayit.ag_aktif else str(RAF[raf][1][0].id)


## Takılı dronun seviyesi; karşı oyuncununki ağ paketinden gelir.
static func dron_seviyesi(no: int) -> int:
	if Kayit.ag_aktif:
		return ag[no - 1].get("seviye", 1)
	return DronGovde.seviye_bul(takili("v")) if no == 1 else 1


## Kayıttan ya da yedekten gelen dron tecrübesi: yalnız tanınan gövdeler, sınır içinde.
static func tecrube_suz(d) -> Dictionary:
	var t := {}
	for g in GOVDELER:
		if d is Dictionary and (d.get(g.id) is int or d.get(g.id) is float):
			t[g.id] = clampi(int(d[g.id]), 0, DronGovde.TECRUBE[-1])
	return t


## Kahraman resminin tüfeğini kaplar; `resim`: çizimin dosyası, maskesi aynı adla assets/hd/silah içindedir.
static func silah_giydir(m: ShaderMaterial, resim: String, id: String) -> void:
	var k := renk_bul(id)
	m.set_shader_parameter("silah", k.ton)
	m.set_shader_parameter("silah2", k.get("ton2", Color.BLACK))
	m.set_shader_parameter("silah_desen", k.get("desen", 0))
	m.set_shader_parameter("silah_maske", load("res://assets/hd/silah/%s.png" % resim.get_file().get_basename()) if k.ton.a > 0.0 else null)


## Atılma gölgesinin tonu; gökkuşağında gölgenin sırasına göre.
static func iz_tonu(no: int, i: int) -> Color:
	var t := ton("z", no)
	return Color.from_hsv(i / 5.0, 0.6, 1.0) if t == Color.WHITE else t


## Bir resmi tek tona boyayan ortak malzeme; `oz`: parlak yerlerin beyaz kalan payı.
static func ton_malzeme(t: Color, oz := 1.0) -> ShaderMaterial:
	var ad := [t, oz]
	if not _malzemeler.has(ad):
		var m := ShaderMaterial.new()
		m.shader = preload("res://game/mermi_renk.gdshader")
		m.set_shader_parameter("ton", t)
		m.set_shader_parameter("oz", oz)
		_malzemeler[ad] = m
	return _malzemeler[ad]


static func renk_acik(id: String) -> bool:
	var r := renk_bul(id)
	return not r.is_empty() and (int(r.get("fiyat", 1)) == 0 or id in Ayar.gorunum_acik)


## Kahramanın renk tablosundaki adı: Komando'nunki seçili kıyafetidir, ötekilerin kendi adı.
static func renk(id: String) -> String:
	return id.substr(8) if id.begins_with("komando:") else (id if id != "komando" else takili("r"))


static func vurgu(id: String) -> Color:
	return Color(VURGU[renk(id)])


## Krediyle alınan her şeyin kimliği: imzası bozuk kayıtta silinir.
static func satilik(id) -> bool:
	return not renk_bul(str(id)).is_empty() or LISTE.any(func(g: Dictionary) -> bool: return g.id == id and g.has("fiyat"))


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
	if no == 1 and Magaza.deneme != "":
		for u in Magaza.denenen():
			if u.left(2) in ["g_", "r_"]:
				return u.substr(2) if u.begins_with("g_") else "komando"
	var id := str(Ayar.gorunum[clampi(no - 1, 0, 1)])
	# Çevrimiçinde kahramanı iki cihaz da mesajdan alır: buradaki kilide bakılsa iki oyun ayrılırdı.
	return id if LISTE.any(func(g: Dictionary) -> bool: return g.id == id) and (Kayit.ag_aktif or acik_mi(id)) else "mavi"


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
	var k := gorunen(no)
	if no==2 and k=="mavi" and secili(1)=="mavi":
		k = "ikinci"
	return ISIK[renk(k)][1 if hayalet else 0]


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
