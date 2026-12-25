## 12.52 bölüm düzenleyici: palet, temalar, müzik, hava ve patron listeleri. Paylaşılan bir bölümde yalnız burada adı geçen
## değerler geçerlidir (DuzenVeri.metinden), bu yüzden dosya yolu ya da betik adı oyuncudan hiçbir zaman gelmez.
class_name DuzenListe

const SEKME := ["ZEMİN", "DÜŞMAN", "DÜZENEK", "EŞYA", "SÜS"]
## Sekmelerin nesneleri. Tek harf [ZEMIN] katmanı, "a" ile başlayan iki harf [ARKA] katmanıdır.
const PALET := [
	["#", "%", "=", "-", "&", "/", "\\", "~", "^", "_", "+", "|", ":"],
	["R", "S", "J", "N", "V", "B", "G", "H", "D", "T", "L", "E", "U", "W", "Y", "X", "C", "F", "K", "I", "Z", "O", "A", "M", "P", "\"", "Q", "@"],
	["[", "Ü", "]", "Ö", ">", "<", "}", "'", "(", "Ş", ")", ",", "{", "İ"],
	["*", "!", "1", "2", "3", "4", "8", "9", "`", "?", "5", "6", "7", "0"],
	["b", "c", "e", "o", "i", "l", "f", "u", "a", "g", "h", "k", "d", "m", "j", "n", "s", "t", "v", "p", "q", "r", "x", "z",
		"aW", "an", "av", "as", "at", "ap", "aD"]]
const AD := {
	"#": "TOPRAK", "%": "METAL", "=": "KÖPRÜ", "-": "KAYA ÇIKINTISI", "&": "SANDIK", "/": "YOKUŞ YUKARI", "\\": "YOKUŞ AŞAĞI", "~": "SU", "^": "LAV",
	"_": "BUZ", "+": "TİTREK PLATFORM", "|": "MERDİVEN", ":": "İP",
	"R": "KOŞAN ASKER", "S": "ARKADAN GELEN", "J": "TAKİPÇİ ASKER", "N": "NİŞANCI", "V": "SERİ NİŞANCI", "B": "SİPERDEKİ NİŞANCI", "G": "BOMBACI",
	"H": "GİZLİ HAVAN", "D": "ASKER KAPISI", "T": "TARET", "L": "LAZER TARET", "E": "YUMURTA TARET", "U": "DRON", "W": "DALICI DRON", "Y": "ÖRÜMCEK ROBOT",
	"X": "UZAYLI", "C": "YENGEÇ", "F": "SIÇRAYAN", "K": "SOLUCAN", "I": "KURBAĞA", "Z": "SALYANGOZ", "O": "AHTAPOT", "A": "SPOR", "M": "YUMURTA",
	"P": "BALIK", "\"": "MAYIN", "Q": "ARA PATRON", "@": "PATRON",
	"[": "ASANSÖR", "Ü": "UZUN ASANSÖR", "]": "KAYAN PLATFORM", "Ö": "UZUN KAYAN PLATFORM", ">": "BANT, SAĞA", "<": "BANT, SOLA", "}": "PRES", "'": "SARKIT",
	"(": "ALEV", "Ş": "ALEV, SONRAKİ SIRA", ")": "GAZ BACASI", ",": "ELEKTRİKLİ ZEMİN", "{": "ALÇAK KİRİŞ", "İ": "KAMERA DURAĞI",
	"*": "BAŞLANGIÇ", "!": "KONTROL NOKTASI", "1": "HIZLI SİLAH", "2": "YAYILIM", "3": "LAZER", "4": "ALEV SİLAHI", "8": "GÜDÜMLÜ", "9": "ROKET",
	"`": "ŞİMŞEK", "?": "SEKEN BOMBA", "5": "TURBO", "6": "KALKAN", "7": "TEMİZLİK BOMBASI", "0": "YARDIMCI DRON",
	"b": "ÇALI 1", "c": "ÇALI 2", "e": "ÇALI 3", "o": "TAŞ", "i": "TABELA", "l": "LAMBA", "f": "TEL ÇİT", "u": "VARİL",
	"a": "BÜYÜK ÇAM", "g": "İNCE ÇAM", "h": "KOYU ÇAM", "k": "KARLI ÇAM", "d": "KURU AĞAÇ", "m": "KAYA", "j": "BÜYÜK KAYA", "n": "BUZ KAYASI",
	"s": "KAKTÜS 1", "t": "KAKTÜS 2", "v": "İNCİR KAKTÜSÜ", "p": "AGAV 1", "q": "AGAV 2", "r": "KIRMIZI MERCAN", "x": "TURUNCU MERCAN", "z": "MOR MERCAN",
	"aW": "DUVAR", "an": "PENCERELİ DUVAR", "av": "IZGARALI DUVAR", "as": "ŞERİTLİ DUVAR", "at": "DUVAR ÜSTÜ", "ap": "BORU", "aD": "KAPI"}
const NEON_AD := {"a": "NEON EKRAN", "g": "DİKEY TABELA", "h": "HARF TABELASI", "k": "KÜÇÜK TABELA", "d": "İNCE TABELA", "m": "IŞIK PANELİ", "j": "SU DEPOSU",
	"n": "UZUN DEPO", "p": "ÇATI ODASI"}
## Bölüm dosyasına "dusman: harf = tür sayı" olarak yazılanlar; geri kalan harfler BolumYapici.DUSMAN'daki anlamındadır.
const EK_TUR := {"X": ["uzayli", 0], "C": ["yaratik", 0], "F": ["yaratik", 1], "O": ["yaratik", 2], "Z": ["yaratik", 3], "K": ["yaratik", 4], "I": ["yaratik", 5],
	"P": ["yaratik", 6], "A": ["yaratik", 7], "M": ["yaratik", 8], "\"": ["yaratik", 9], "[": ["asansor", 5], "Ü": ["asansor", 10], "]": ["yatay_platform", 5],
	"Ö": ["yatay_platform", 10], "'": ["dusen", 0], "(": ["alev_jeti", 0], "Ş": ["alev_jeti", 3], ")": ["gaz_bacasi", 0], ",": ["elektrik_zemin", 4],
	"{": ["kiris", 0], "`": ["flying_capsule", 10], "?": ["flying_capsule", 11]}
## Basılı tutup sürükleyince arka arkaya konanlar; kalanlar dokunuş başına bir tanedir.
const SUREKLI := "#%=-_+~^|:<>f"
## Bir bölümde yalnız bir tane bulunabilenler.
const TEK := "*@Q"

## tema -> [ad, arka planı ve patron rengi alınan bölüm, müzik]
const TEMA := {
	"gunbatimi": ["SINIR KARAKOLU", 1, "bolum1"], "demir": ["DEMİR FABRİKA", 2, "bolum2"], "magma": ["PROJE MAGMA", 3, "bolum3"],
	"neon": ["NEON ŞEHİR", 4, "bolum4"], "buzul": ["BUZUL ÜSSÜ", 5, "bolum5"], "col": ["ÇÖL RAFİNERİSİ", 6, "bolum6"],
	"orman": ["BATAKLIK ORMANI", 7, "bolum7"], "uzay": ["YÖRÜNGE İSTASYONU", 10, "bolum9"], "cekirdek": ["MAKİNE ÇEKİRDEĞİ", 11, "bolum10"],
	"dusus": ["DÜŞÜŞ BÖLGESİ", 12, "istila"], "karantina": ["KARANTİNA ŞEHRİ", 13, "karantina"], "kanal": ["KANALLAR", 14, "kanal"],
	"batik": ["BATIK ÜS", 15, "batik"], "magara": ["KOVAN MAĞARASI", 16, "magara"], "yaban": ["YABAN ORMAN", 17, "yaban"],
	"kalinti": ["KADİM KALINTI", 18, "kalinti"], "asansor": ["YÖRÜNGE ASANSÖRÜ", 19, "asansor"], "anagemi": ["ANA GEMİ", 20, "ana_gemi"],
	"kalp": ["KIZIL KALP", 21, "kalp"]}
const HAVA := {"": "AÇIK", "kar": "KAR", "kum": "KUM FIRTINASI", "yaprak": "YAPRAK", "kivilcim": "KIVILCIM", "yagmur": "YAĞMUR", "yagmur simsek": "FIRTINA"}
const ZORLUK := ["KOLAY", "NORMAL", "ZOR"]
## tür -> [ad, müziği (boss_muzik)]. Lav, nehir ya da tren isteyen patronlar listede yok.
const PATRON := {"": ["YOK", "boss"],
	"boss_tank": ["ZEHİR TANKI", "patron01"], "boss_mech": ["ÇELİK DEV", "patron02"], "boss_akbaba": ["KARA AKBABA", "patron04"],
	"boss_buzul_tanki": ["BUZUL TANKI", "patron05"], "boss_kum_solucani": ["KUM SOLUCANI", "patron06"], "boss_biyo_cekirdek": ["BİYO-ÇEKİRDEK", "patron07"],
	"boss_yorunge_lazeri": ["YÖRÜNGE LAZERİ", "patron10"], "boss_demir_zihin": ["DEMİR ZİHİN", "patron11"], "boss_tohum_kovani": ["TOHUM KOVANI", "patron12"],
	"boss_yuruyen_kovan": ["YÜRÜYEN KOVAN", "patron13"], "boss_kanal_yiyici": ["ŞAHMERAN", "patron14"], "boss_derin_kraken": ["SU ANASI", "patron15"],
	"boss_ana_yengec": ["ANA YENGEÇ", "patron16"], "boss_orman_ruhu": ["ARÇURA", "patron17"], "boss_kadim_bekci": ["TEPEGÖZ", "patron18"],
	"boss_asansor_kapisi": ["KAF KAPISI", "patron19"], "boss_kovan_cekirdegi": ["KOVAN ÇEKİRDEĞİ", "patron20"], "boss_kovan_zihni": ["KOVAN ZİHNİ", "patron21"]}
const ARA := {"": ["YOK"],
	"ara_kaya": ["KAYA"], "ara_tirpan": ["TIRPAN"], "ara_muhafiz": ["AĞIR MUHAFIZ"], "ara_komiser": ["DEMİR KOMİSER"], "ara_kar_mekanigi": ["KAR MEKANİĞİ"],
	"ara_iki_ayakli": ["İKİ AYAKLI"], "ara_bataklik_yaratigi": ["BATAKLIK YARATIĞI"], "ara_avci_gemisi": ["AVCI GEMİSİ"], "ara_savas_gemisi": ["SAVAŞ GEMİSİ"],
	"ara_son_muhafiz": ["SON MUHAFIZ"], "ara_kristal_dev": ["KARAKONCOLOS"], "ara_kurbaga_kral": ["KURBAĞA KRAL"], "ara_dev_salyangoz": ["DEV SALYANGOZ"],
	"ara_ele_gecmis_avci": ["ELE GEÇMİŞ AVCI"], "ara_kovan_muhafizi": ["KOVAN MUHAFIZI"]}


## Müzik dosyası -> ad ("" temanın müziği).
static func muzikler() -> Dictionary:
	var out := {"": "TEMANIN MÜZİĞİ"}
	for t in TEMA.values():
		out[t[2]] = t[0]
	out["nehir"] = "NEHİR GEÇİDİ"
	out["bolum8"] = "ZIRHLI TREN"
	return out


static func ad(oge: String, tema: String) -> String:
	if tema == "neon" and NEON_AD.has(oge):
		return NEON_AD[oge]
	if oge in ["b", "c", "e", "o"] and tema in preload("res://oyun/dunya/cevre64.gd").SANAYI:
		return "KÜÇÜK SÜS"      # sanayi karo takımlarında bu harfler vana, kutu gibi başka çizimlerdir
	return AD.get(oge, "")


static func sekme(oge: String) -> int:
	for i in PALET.size():
		if oge in PALET[i]:
			return i
	return 0


## Harfin oyundaki türü: [tür, sayı]; zemin ve süsse boş.
static func tur(oge: String) -> Array:
	return EK_TUR.get(oge, BolumYapici.DUSMAN.get(oge, [])) if oge in PALET[1] or oge in PALET[2] or oge in PALET[3] else []


static func dusman_mi(h: String) -> bool:
	return h in PALET[1]


static func duzenek_mi(h: String) -> bool:
	return h in PALET[2]
