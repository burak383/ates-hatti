## RASTGELE KOŞU'nun güçleri: tek tablo. Etkileri kosu_guc.gd uygular, kartları secim.gd çizer.
## Satır: [ad, açıklama, nadirlik (0 yaygın, 1 ender, 2 efsane), takım, en çok kat, simge].
## Simge: Hamle atlasının hücresi (sayı) ya da SilahIkon adı (yazı).
class_name KosuGucler

enum { ALEV, BUZ, SIMSEK, ISI, CELIK, RUZGAR, NAMLU }
const TAKIM := ["ALEV", "BUZ", "YILDIRIM", "ISI", "ÇELİK", "RÜZGÂR", "NAMLU"]
const TAKIM_RENK := [Color("ff8a3c"), Color("8fdcff"), Color("b79bff"), Color("ff5f4a"), Color("b9c6d8"), Color("7ff0c4"), Color("ffd35a")]
## Aynı takımdan üç kat toplanınca açılan ek.
const TAKIM_EK := ["Yanan düşman iki kat hasar alır", "Düşman iki isabet erken donar", "Her şimşek bir düşman daha çarpar",
	"Tam soğutma aşırı gücü uzatır", "Her odada bir kalp daha onarılır", "Atıldıktan sonra mermiler +1 vurur", "Her 5. mermi +2 vurur"]
const TAKIM_KAT := 3
const NADIR := ["YAYGIN", "ENDER", "EFSANE"]
const NADIR_RENK := [Color("9fc3e8"), Color("c08cff"), Color("ffb43c")]
const SANS := [62.0, 30.0, 8.0]        # nadirlik ağırlığı

const TABLO := {
	"kor": ["KOR MERMİ", "Mermilerin düşmanı tutuşturur. Yanan düşman hasar almaya devam eder.", 0, ALEV, 3, Hamle.KOR],
	"dalga": ["ISI DALGASI", "Silahın aşırı ısınınca çevrene alev dalgası yayılır.", 0, ALEV, 3, Hamle.KOMUR],
	"iz": ["ALEVLİ ATILMA", "Atılırken arkanda yanan bir iz bırakırsın.", 1, ALEV, 2, "alev"],
	"son_kor": ["SON KOR", "Yanan düşman ölünce patlar ve çevresini tutuşturur.", 1, ALEV, 2, Hamle.BAL],
	"cehennem": ["CEHENNEM", "Ateş yanındaki düşmana da sıçrar.", 2, ALEV, 1, Hamle.KIZIL_YAPRAK],
	"don": ["DON MERMİSİ", "İsabetler düşmanı yavaşlatır, art arda isabet dondurur.", 0, BUZ, 3, Hamle.BUZ_PARCA],
	"ayaz": ["AYAZ ZIRHI", "Vurulunca yakındaki düşmanlar donar, mermiler erir.", 0, BUZ, 2, Hamle.KARTOPU],
	"kirik": ["BUZ KIRIĞI", "Donmuş düşman iki kat hasar alır, ölünce buz saçar.", 1, BUZ, 2, Hamle.PLAZMA],
	"sifir": ["MUTLAK SIFIR", "Tam soğutma ekrandaki bütün düşmanları dondurur.", 2, BUZ, 1, Hamle.DAMLA],
	"statik": ["STATİK YÜK", "Her 12. isabette hedefe yıldırım düşer.", 0, SIMSEK, 3, Hamle.IGNE],
	"akim": ["AKIM ADIMI", "Atıldıktan sonraki ilk atışın zincir şimşek olur.", 0, SIMSEK, 2, "simsek"],
	"zincir": ["ZİNCİR ŞİMŞEK", "Düşman ölünce şimşek yakındakilere atlar.", 1, SIMSEK, 3, Hamle.DIREK],
	"goz": ["FIRTINA GÖZÜ", "Beş saniyede bir en yakın düşmana yıldırım düşer.", 2, SIMSEK, 1, Hamle.GOZ],
	"kizgin": ["KIZGIN NAMLU", "Silah yarıdan sıcakken mermiler +1 vurur.", 0, ISI, 3, Hamle.IZ],
	"pencere": ["USTA ELİ", "Soğutma aralığı genişler, dalgası büyür.", 0, ISI, 2, Hamle.MUHUR],
	"sogutucu": ["SOĞUTUCU", "Silah dörtte bir daha az ısınır.", 0, ISI, 2, Hamle.MUREKKEP],
	"kivilcim": ["CAN KIVILCIMI", "Tam soğutma bir kalp onarır. 12 saniyede bir çalışır.", 2, ISI, 1, Hamle.DIL],
	"levha": ["ZIRH LEVHASI", "En çok kalbin bir artar, bir kalp onarılır.", 0, CELIK, 3, "kalkan"],
	"dipcik": ["ÇELİK DİPÇİK", "Yakın saldırı önündeki mermileri geri sektirir.", 0, CELIK, 2, Hamle.YUMRUK],
	"avci": ["CAN AVCISI", "Her 20 düşmanda bir kalp onarılır.", 1, CELIK, 2, Hamle.HUCRE],
	"kalkan": ["YENİLENEN KALKAN", "20 saniyede bir, gelen ilk vuruşu kalkan karşılar.", 1, CELIK, 2, Hamle.BALON],
	"nefes": ["SON NEFES", "Tek kalbin kalınca iki kat vurursun.", 1, CELIK, 1, Hamle.KIRMIZI],
	"dron": ["YOLDAŞ DRON", "Her odaya yanında dronla girersin.", 1, CELIK, 1, "dron"],
	"sans": ["İKİNCİ ŞANS", "Ölümcül vuruştan bir kez iki kalple kurtulursun.", 2, CELIK, 1, Hamle.TOHUM],
	"cevik": ["ÇEVİK", "Atılma çok daha çabuk yenilenir.", 0, RUZGAR, 2, Hamle.YAPRAK],
	"sakin": ["SAKİN GÖZ", "Düşman mermileri beşte bir yavaşlar.", 0, RUZGAR, 2, Hamle.NISAN],
	"cift": ["ÇİFT ZIPLAMA", "Havada bir kez daha zıplarsın.", 1, RUZGAR, 1, Hamle.KABUK],
	"golge": ["GÖLGE DARBESİ", "Atılarak içinden geçtiğin düşman hasar alır.", 1, RUZGAR, 2, Hamle.MOR],
	"ayna": ["AYNA ADIM", "Sektirdiğin mermi üçe bölünür.", 1, RUZGAR, 2, Hamle.KRISTAL],
	"goz3": ["KESKİN GÖZ", "Mermiler onda bir ihtimalle üç kat vurur.", 0, NAMLU, 3, Hamle.ALTIN],
	"sekme": ["SEKEN MERMİ", "Duvara çarpan mermi en yakın düşmana seker.", 0, NAMLU, 2, "sekme"],
	"arka": ["ARKA NAMLU", "Her üç atışta bir arkana da ateş edersin.", 0, NAMLU, 2, "yayilim"],
	"cephane": ["CEPHANELİK", "Silahın bir seviye güçlenir. Tüfek yeni bir silaha döner.", 0, NAMLU, 4, "hizli"],
	"patlak": ["PATLAYICI FİŞEK", "Her 10. mermi patlar.", 1, NAMLU, 3, Hamle.MERMI_BUZ],
	"delici": ["DELİCİ UÇ", "Mermiler bir düşmanı delip geçer.", 1, NAMLU, 2, Hamle.SARI],
	"akilli": ["AVCI FİŞEK", "Her 6. mermi hedefini izler.", 1, NAMLU, 2, "gudumlu"],
	"cift_namlu": ["ÇİFT NAMLU", "Her atışta yanından bir mermi daha çıkar.", 2, NAMLU, 1, "normal"],
}


static func ad(id: String) -> String:
	return Dil.cevir(TABLO[id][0])


static func simge(ci: CanvasItem, id: String, p: Vector2, boy: float) -> void:
	var s = TABLO[id][5]
	if s is int:
		Hamle.goster(ci, s, p, boy)
	else:
		SilahIkon.hd_ciz(ci, s, Rect2(p - Vector2(boy, boy) * 0.5, Vector2(boy, boy)))


static func kat(al: Dictionary, takim: int) -> int:
	var n := 0
	for id in al:
		if TABLO[id][3] == takim:
			n += al[id]
	return n


## Üç farklı kart. `ender`: bu kadarı yaygın olmaz. Kartlardan biri, alınmış güçlerin takımından gelmeye çalışır.
static func oner(al: Dictionary, rng: RandomNumberGenerator, ender := 0, adet := 3) -> Array:
	var out := []
	var takimlar := al.keys().map(func(id): return TABLO[id][3])
	for i in adet:
		var aday := []
		var agirlik := PackedFloat32Array()
		for id in TABLO:
			var g: Array = TABLO[id]
			if id in out or al.get(id, 0) >= g[4] or i < ender and g[2] == 0:
				continue
			aday.append(id)
			agirlik.append(SANS[g[2]] / TABLO.values().filter(func(h): return h[2] == g[2]).size() * (2.5 if i == 0 and g[3] in takimlar else 1.0))
		if aday.is_empty():
			return oner(al, rng, 0, adet) if i < ender else out
		out.append(aday[rng.rand_weighted(agirlik)])
	return out
