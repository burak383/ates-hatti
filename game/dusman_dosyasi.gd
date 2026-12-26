## 12.65: seni düşüren düşmanın adı ve ondan kaçmanın yolu (oyun bitti ekranı, PATRON İDMANI).
## Anahtar, Oyuncu.vur sebebidir: "tür", "tür mermisi" ya da "patron:saldırı".
class_name DusmanDosyasi

## Bölüm sırasıyla [ara patron, adı, patron, adı]
const PATRON := [
	["ara_kaya", "KAYA", "boss_tank", "ZEHİR TANKI"], ["ara_tirpan", "TIRPAN", "boss_mech", "ÇELİK DEV"], ["ara_muhafiz", "AĞIR MUHAFIZ", "boss_drake", "GİGA-DRAKE"],
	["ara_komiser", "DEMİR KOMİSER", "boss_akbaba", "KARA AKBABA"], ["ara_kar_mekanigi", "KAR MEKANİĞİ", "boss_buzul_tanki", "BUZUL TANKI"],
	["ara_iki_ayakli", "İKİ AYAKLI", "boss_kum_solucani", "KUM SOLUCANI"], ["ara_bataklik_yaratigi", "BATAKLIK YARATIĞI", "boss_biyo_cekirdek", "BİYO-ÇEKİRDEK"],
	["", "", "boss_hucumbotu", "ZIRHLI HÜCUMBOTU"], ["ara_avci_gemisi", "AVCI GEMİSİ", "boss_lokomotif", "LOKOMOTİF"],
	["ara_savas_gemisi", "SAVAŞ GEMİSİ", "boss_yorunge_lazeri", "YÖRÜNGE LAZERİ"], ["ara_son_muhafiz", "SON MUHAFIZ", "boss_demir_zihin", "DEMİR ZİHİN"],
	["ara_avci_gemisi", "AVCI GEMİSİ", "boss_tohum_kovani", "TOHUM KOVANI"], ["ara_kristal_dev", "KARAKONCOLOS", "boss_yuruyen_kovan", "YÜRÜYEN KOVAN"],
	["ara_bataklik_yaratigi", "ALBASTI", "boss_kanal_yiyici", "ŞAHMERAN"], ["ara_kurbaga_kral", "KURBAĞA KRAL", "boss_derin_kraken", "SU ANASI"],
	["ara_kristal_dev", "KARAKONCOLOS", "boss_ana_yengec", "ANA YENGEÇ"], ["ara_dev_salyangoz", "DEV SALYANGOZ", "boss_orman_ruhu", "ARÇURA"],
	["ara_iki_ayakli", "İKİ AYAKLI", "boss_kadim_bekci", "TEPEGÖZ"], ["ara_ele_gecmis_avci", "ELE GEÇMİŞ AVCI", "boss_asansor_kapisi", "KAF KAPISI"],
	["ara_kovan_muhafizi", "KOVAN MUHAFIZI", "boss_kovan_cekirdegi", "KOVAN ÇEKİRDEĞİ"], ["ara_son_muhafiz", "SON MUHAFIZ", "boss_kovan_zihni", "KOVAN ZİHNİ"],
	["ara_uy_avci", "AYAZ AVCISI", "boss_uy_tepegoz", "AYAZ TEPEGÖZ"], ["ara_uy_kapici", "KAPI MUHAFIZI", "boss_uy_yurutec", "KUŞATMA YÜRÜTECİ"],
	["ara_uy_firtina", "FIRTINA GEMİSİ", "boss_uy_yildirim", "YILDIRIM TOPU"], ["ara_uy_gok", "GÖK KARAKONCOLOS", "boss_uy_arcura", "KASIRGA ARÇURA"],
	["ara_uy_salyangoz", "KÖR SALYANGOZ", "boss_uy_karanlik", "KARANLIK ANASI"], ["ara_uy_taht", "TAHT MUHAFIZI", "boss_uy_zihin", "İLK ZİHİN"]]

const NISAN := "Ateşten önce durur: o an zıpla ya da yat."
const MERMI := "Mermiye doğru atıl: içinden geçer, sektirirsin."
const DUSMAN := {
	"soldier": ["ASKER", "Koşarak gelir: uzaktan vur, yaklaşınca zıpla."], "sniper": ["NİŞANCI", NISAN],
	"sandbag_sniper": ["SİPERDEKİ NİŞANCI", "Siperden kalkınca vur, ateş ederken yat."], "turret": ["TARET", "Yavaş döner: atılıp arkasına geç."],
	"yumurta_taret": ["YUMURTA TARET", "Kapalıyken kabuğu zırhtır: açılınca vur."], "lazer_taret": ["LAZER TARET", "Işın yerden yüksektir: yat, altından geçer."],
	"drone": ["DRON", "Yukarı nişan al, altında bekleme."], "orumcek_bot": ["ÖRÜMCEK ROBOT", NISAN],
	"grenade": ["BOMBACI", "Bomba düşmeden ileri koş, geri çekilme."], "grenade_thrower": ["BOMBACI", "Bomba düşmeden ileri koş, geri çekilme."],
	"top_mermisi": ["TOPÇU", "Yerdeki işaretten uzaklaş."], "elektrik_zemin": ["ELEKTRİKLİ ZEMİN", "Kıvılcım sönünce geç."],
	"gaz": ["GAZ BACASI", "Baca susunca geç."], "alev_jeti": ["ALEV", "Alev kesilince geç."], "pres": ["PRES", "Pres kalkınca altından atıl."],
	"dusen": ["SARKIT", "Titreyen sarkıtın altında durma."], "kiris": ["ALÇAK KİRİŞ", "Kiriş gelirken yat."],
	"dusme": ["UÇURUM", "Kenarda zıpla, havada bir kez daha atılabilirsin."], "lav": ["LAV", "Platformdan platforma zıpla, lava inme."],
	"uzayli": ["UZAYLI", "Sıçrayınca altından geç, inince vur."], "mayin": ["MAYIN", "Değme: uzaktan vur."], "nehir": ["NEHİR", "Teknenin ortasında kal, engeli zıplayarak aş."], "kutuk": ["NEHİR", "Teknenin ortasında kal, engeli zıplayarak aş."],
	"dusman_botu": ["DÜŞMAN BOTU", MERMI], "yengec": ["YENGEÇ", "Yerden gelir: zıpla, inerken vur."], "sicrayan": ["SIÇRAYAN", "Sıçrayınca altından geç, inince vur."],
	"ahtapot": ["AHTAPOT", "Yukarı nişan al, altında bekleme."], "salyangoz": ["SALYANGOZ", "Uzaktan vur: yaklaşınca üç damla tükürür."],
	"kurbaga": ["KURBAĞA", "Ağzı şişince zıpla, sonra vur."], "spor": ["SPOR", "Uzaktan patlat: dört yana mermi saçar."], "yumurta": ["YUMURTA", "Açılmadan uzaktan kır."],
	"balik": ["BALIK", "Suyun kenarında durma."], "solucan": ["SOLUCAN", "Yer titreyince oradan çekil."], "shockwave": ["ŞOK DALGASI", "Dalga yerden gelir: zıpla."],
	"kaya_tasi": ["KAYA", "Yerdeki işaretten uzaklaş."], "akbaba_fuze": ["KARA AKBABA", MERMI], "zehir_tanki": ["ZEHİR TANKI", "Gövdesine değme: aranı aç, ateşi sürdür."],
	"yildirim": ["YILDIRIM", "Yerdeki işaretten uzaklaş."], "tuzak": ["TUZAK", "Yerdeki işaretten uzaklaş."], "kara_akbaba": ["KARA AKBABA", "Üstüne gelirken ters yöne atıl."]}
## DÜŞMAN DOSYASI sayfasının sırası: [düzenleyicideki simgesi (DuzenSimge), türler]. Sayaçlar Skor.sayac içinde "av:" ve "dus:" önekiyle durur.
const DOSYA := [["R", "soldier"], ["N", "sniper"], ["B", "sandbag_sniper"], ["G", "grenade_thrower", "grenade"], ["T", "turret"], ["L", "lazer_taret"],
	["E", "yumurta_taret"], ["U", "drone"], ["Y", "orumcek_bot"], ["X", "uzayli"], ["C", "yengec"], ["F", "sicrayan"], ["K", "solucan"], ["I", "kurbaga"],
	["Z", "salyangoz"], ["O", "ahtapot"], ["A", "spor"], ["M", "yumurta"], ["P", "balik"], ["\"", "mayin"], [")", "gaz"], ["(", "alev_jeti"],
	[",", "elektrik_zemin"], ["}", "pres"], ["'", "dusen"], ["{", "kiris"]]
const SALDIRI := {
	"dalis": 0, "hucum": 0, "charge": 0, "sicra": 0, "leap": 0, "yuru": 0, "dikis": 0, "yarma": 0, "isinlan": 0, "savur": 0,
	"rest": 1, "": 1,
	"lazer": 2, "izgara": 2, "alev": 2, "nefes": 2, "bakis": 2, "yorunge": 2, "kor": 2, "ray": 2, "firtina": 2, "kasirga": 2, "hortum": 2}
const SALDIRI_OGUT := ["Üstüne gelirken ters yöne atıl.", "Gövdesine değme: aranı aç, ateşi sürdür.", "Önce yerini belli eder: işaretin dışına çık.",
	"Saldırmadan önce gerilir: o an yer değiştir."]


## [ad, öğüt]; bilinmeyen sebepte boş.
static func bilgi(sebep: String, bolum: int) -> Array:
	var mermi := sebep.ends_with(" mermisi")
	var parca := sebep.trim_suffix(" mermisi").split(":")
	var tur := parca[0]
	if DUSMAN.has(tur):
		return DUSMAN[tur]
	var p: Array = PATRON[bolum - 1] if bolum in range(1, PATRON.size() + 1) else []
	if p.is_empty() or not (tur.begins_with("ara_") or tur.begins_with("boss_") or tur == "giga_drake"):
		return []
	var ad: String = p[1] if tur == p[0] else ("BİRLEŞEN ZİHİN" if tur == "boss_uy_birlesen" else p[3])
	return [ad, MERMI if mermi else SALDIRI_OGUT[SALDIRI.get(parca[1] if parca.size() > 1 else "", 3)]]


## 12.66 PATRON İDMANI: karşılaşılmış patronlar. [bölüm, "ara" | "patron", ad]
static func idman(patron: bool) -> Array:
	var out := []
	for i in mini(Ayar.acik_bolum, PATRON.size()):
		if patron:
			out.append([i + 1, "patron", PATRON[i][3]])
		elif PATRON[i][0] != "":
			out.append([i + 1, "ara", PATRON[i][1]])
	return out


static func idman_gorevi(s: Array) -> Dictionary:
	return {"id": "idman", "ad": s[2], "bolum": s[0], "bas": s[1], "hedef": s[1], "sure": [0, 0, 1 << 24], "aciklama": ""}


static func sayi(tur_: Array, onek: String) -> int:
	return tur_.slice(1).reduce(func(t: int, k: String) -> int: return t + int(Skor.sayac.get(onek + k, 0)), 0)


## Oyuncuyu en çok düşürenin adı ("" yoksa).
static func bas_belasi() -> String:
	var en := 0
	var ad := ""
	for k in Skor.sayac:
		if str(k).begins_with("dus:") and int(Skor.sayac[k]) > en:
			var b := bilgi(str(k).trim_prefix("dus:").get_slice("@", 0), int(str(k).get_slice("@", 1)))
			if not b.is_empty():
				en = int(Skor.sayac[k])
				ad = b[0]
	return ad


## En iyi süre ve vurulmadan yenme, Skor.sayac içinde: "id:<bölüm><ara|patron>" kare, "idh:..." 1. Rekorsa true.
static func idman_kaydet(g: Dictionary, kare: int, vurulma: int) -> bool:
	var k := "%d%s" % [g.bolum, g.hedef]
	var eski: int = Skor.sayac.get("id:" + k, 1 << 30)
	if not Skor.etkin:
		return false
	Skor.sayac["id:" + k] = mini(eski, kare)
	if vurulma == 0:
		Skor.sayac["idh:" + k] = 1
	Skor._basarimlari_kaydet()
	return kare < eski


static func idman_yazisi(s: Array) -> String:
	var k := "%d%s" % [s[0], s[1]]
	if not Skor.sayac.has("id:" + k):
		return Dil.cevir("%d. BÖLÜM" % s[0])
	return Meydan.sure_yazi(Skor.sayac["id:" + k]) + ("  •  " + Dil.cevir("HASARSIZ") if Skor.sayac.has("idh:" + k) else "")
