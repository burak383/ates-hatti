## 12.34: AYARLAR tablosu. Her ayarın adı, değeri, değişmesi ve açıklaması tek yerde; menü sekmeleri SEKMELER'den kurulur.
## Satır: [ad, tür, değişken, ...]. Türler:
##   "ac"  [değişken, kapalı ad, açık ad]        aç / kapa
##   "sec" [değişken, ad listesi]                0'dan başlayan sıra
##   "ara" [değişken, en az, en çok, adım, biçim]
##   "ozel" kendi işlevi: _deger ve _degis içinde
class_name AyarTablosu
extends RefCounted

const AC := ["KAPALI", "AÇIK"]
const T := {
	"dil": ["DİL / LANGUAGE", "ozel", "", "Menülerin, hikâyenin ve ipuçlarının dili."],
	"egitim": ["EĞİTİM", "ozel", "", "Yeni başlayanlar için görevler: zıpla, ateş et,\nyat, atıl... AÇIK seçince baştan gösterilir."],
	"telsiz": ["TELSİZ", "ac", "telsiz", "Hikâye bölümlerinin başında ve sonunda telsiz konuşmaları."],
	"isi": ["ISI SİSTEMİ", "ac", "isi_sistemi", "Silah ateş ettikçe ısınır, kızınca sert vurur.\nKilitlenince yeşilde ateşle: soğutma dalgası!"],
	"tempo": ["KOŞU HIZI", "ac", "seri_kosu", "Seri modda %25 daha hızlı koşarsın.", ["KLASİK", "SERİ"]],
	"dmermi": ["DÜŞMAN MERMİSİ", "ara", "mermi_hizi", "Düşman mermilerinin hızı. YAVAŞ: kaçması\nkolay, HIZLI: eski (v1.9'a kadar) hız."],
	"tekvurus": ["TEK VURUŞ", "ac", "tek_vurus", "Klasik retro tarzı: her zorlukta tek vuruşta ölürsün.\nKarşılığında bölüm kredisi 1,5 kat."],
	"otoates": ["OTOMATİK ATEŞ", "ac", "otomatik_ates", "AÇIK: ateş tuşunu basılı tut, silah\nkendi hızında sürekli ateş etsin"],
	"titresim": ["TİTREŞİM", "ozel", "titresim", "Oyun kolu titreşimi: ateş, vurulma, patlama.\nTitreşimi olmayan kolda etkisizdir."],
	"profil": ["PROFİL", "ozel", "", ""],
	"hedefleme": ["NİŞAN", "sec", "hedefleme", "Ateşi sürükleyerek koşudan bağımsız nişan al.\nDestekli mod yakındaki hedefe yardım eder.", ["KLASİK", "SERBEST", "DESTEKLİ"]],
	"yardim": ["NİŞAN DESTEĞİ", "ozel", "", "Destekli nişanda hedefe çekim miktarı."],
	"otohedef": ["HEDEFTE ATEŞ", "ac", "hedef_ates", "Nişan hattında düşman varsa ateş eder."],
	"okos": ["ATEŞTE KOŞ", "ac", "oto_kos", "Kolu bırakıp ateşe basınca sağa koş."],
	"kaydir": ["ATEŞİ KORU", "ac", "kaydir_ates", "Ateşten zıplama veya atılmaya kaydır."],
	"koltip": ["YÖN KOLU", "ac", "sabit_kol", "Kayan kol parmağını takip eder.", ["KAYAN", "SABİT"]],
	"esik": ["HASSASİYET", "sec", "hassasiyet", "Yüksek ayarda küçük hareketler yeter.", ["DÜŞÜK", "ORTA", "YÜKSEK"]],
	"dtitresim": ["DOKUNMA TİTREŞİMİ", "sec", "dokunma_titresim", "Düğmeye basınca ve soğutma yeşile gelince parmakta kısa tık.", ["KAPALI", "HAFİF", "GÜÇLÜ"]],
	"solak": ["SOLAK MODU", "ac", "solak", "Kolu sağa alır. Düğmeleri taşımak için\noyunu duraklat."],
	"dboyut": ["DÜĞME BOYUTU", "ara", "dokunmatik_boyut", "Ekrandaki düğmelerin büyüklüğü."],
	"dalfa": ["GÖRÜNÜRLÜK", "ara", "dokunmatik_alfa", "Düğmelerin saydamlığı. Yüksek değer: daha belirgin."],
	"cap0": ["ATEŞ BOYUTU", "ozel", "", "Düğmeler çakışırsa normal boyut kullanılır."],
	"cap1": ["ZIPLA BOYUTU", "ozel", "", "Düğmeler çakışırsa normal boyut kullanılır."],
	"cap2": ["ATIL BOYUTU", "ozel", "", "Düğmeler çakışırsa normal boyut kullanılır."],
	"evren": ["GÖRÜNÜM", "ozel", "", "Aynı çizimler: HD ya da 32, 16, 8 bit piksel."],
	"kalite": ["GÖRÜNTÜ KALİTESİ", "ozel", "", ""],
	"grafik": ["IŞIK EFEKTLERİ", "ac", "grafik_hd", "Ek ışık ve derinlik efektlerini ayarlar."],
	"mermi": ["MERMİLER", "ac", "mermi_parlak", "PARLAK: yeni parlayan mermiler\nKLASİK: eski küçük mermiler", ["KLASİK", "PARLAK"]],
	"ekranhizi": ["EKRAN HIZI", "sec", "ekran_hizi", "OTOMATİK: ekranın hızı (120 Hz telefonlarda 120).\nOyun mantığı hep 60; hızlı ekranda görüntü daha akıcı.", EkranHizi.ADLAR],
	"cozunurluk": ["ÇÖZÜNÜRLÜK", "ozel", "", "Yüksek değer daha net, ekran kartını daha çok yorar.\nOTOMATİK: ekranının kendi çözünürlüğü."],
	"oran": ["EKRAN ORANI", "ac", "oran_1610", "Pencerenin biçimi. Tam ekranda monitörün oranı\ngeçerlidir; görüntü hiç esnetilmez.", ["16:9", "16:10"]],
	"olcek": ["GÖRÜNTÜ", "ac", "olcek_tam", "KESKİN: ekranı doldurur, pikseller net\nTAM KAT: sadece tam katlarla büyütür", ["KESKİN", "TAM KAT"]],
	"tamekran": ["TAM EKRAN", "ac", "tam_ekran", "F11 ya da Alt+Enter ile de değişir."],
	"fpsgoster": ["FPS GÖSTER", "ac", "fps_goster", "Sol üstte FPS ve kare süresi göstergesi (test için)."],
	"muzik": ["MÜZİK", "ara", "ses_muzik", "Müzik sesi (0 = kapalı)."],
	"efekt": ["EFEKT", "ara", "ses_efekt", "Efekt sesi (0 = kapalı)."],
	"telses": ["TELSİZ SESİ", "ozel", "", "A/B, Kızıl ve Mavi’nin seslerini değiştirir.\nCihazda iki ses varsa fark duyulur."],
	"epimod": ["EPİLEPSİ GÜVENLİ MOD", "ozel", "", "AÇIK: aşağıdaki her şeyi güvenli değere çeker.\nTek tek değiştirirsen ÖZEL görünür."],
	"flas": ["EKRAN FLAŞLARI", "ozel", "", "Patlama, isabet ve ekran flaşları.\nNORMAL / AZALTILMIŞ (yumuşak) / KAPALI"],
	"yanip": ["YANIP SÖNME", "ac", "yanip_yumusak", "YUMUŞAK: yanıp sönenler solar ya da yavaşlar\n(saniyede 3'ten az); dokunulmazlık yarı saydam.", ["NORMAL", "YUMUŞAK"]],
	"sarsinti": ["EKRAN SARSINTISI", "ozel", "", "Patlamalarda ve vurulunca ekranın sarsılması.\nKAPALI: ekran hiç oynamaz"],
	"donma": ["KISA DONMA", "ac", "donma", "Düşman ölümünde, vurulunca ve patron yıkılınca\nekran 2-10 kare donar. KAPALI: hiç donmaz."],
	"parlak": ["PARLAK IŞIKLAR", "ac", "parlak_kisik", "KISIK: namlu, patlama ve ışık parlaması ile\nparıltı (bloom) daha sönük.", ["NORMAL", "KISIK"]],
	"renk": ["RENK GÖRÜŞÜ", "sec", "renk_gorusu", "Renkleri ayırt etmeyi kolaylaştırır.", ["NORMAL", "KIRMIZI ZAYIF", "YEŞİL ZAYIF", "MAVİ ZAYIF"]],
	"halka": ["MERMİ HALKASI", "ac", "mermi_cerceve", "Düşman mermilerinin çevresine siyah beyaz halka çizer."],
	"arka": ["ARKA PLAN EFEKTLERİ", "ac", "arka_sakin", "SAKİN: şimşek, elektrikli zemin, neon ve alarm\nışıkları sabit ya da çok yavaş.", ["NORMAL", "SAKİN"]],
}
## Sayı aralığı: en az, en çok, adım, yazılışı
const ARA := {"mermi_hizi": [0, 2, 1, ""], "dokunmatik_boyut": [60, 130, 10, "%%%d"], "dokunmatik_alfa": [15, 80, 5, "%%%d"],
	"ses_muzik": [0, 10, 1, "%d"], "ses_efekt": [0, 10, 1, "%d"]}

const DOKUNMATIK := ["profil", "hedefleme", "yardim", "otohedef", "okos", "kaydir", "koltip", "esik", "dtitresim", "solak", "dboyut", "dalfa", "cap0", "cap1", "cap2"]
const MASAUSTU := ["cozunurluk", "oran", "tamekran"]


## AYARLAR sayfasının sekmeleri: [kimlik, ad, satırlar]
static func sekmeler(dokunmatik: bool, mobil: bool, molada := false) -> Array:
	var goruntu := ["evren", "kalite", "grafik", "mermi", "ekranhizi", "cozunurluk", "oran", "tamekran", "olcek", "fpsgoster"]
	if mobil:
		goruntu = goruntu.filter(func(k: String) -> bool: return not k in MASAUSTU)
	return [["oyun", "OYUN", ["telsiz", "tempo", "dmermi"] if molada else ["dil", "egitim", "telsiz", "isi", "tempo", "dmermi", "tekvurus", "kayit"]],
		["kontrol", "KONTROL", ["tuslar", "otoates", "titresim"] + (DOKUNMATIK if dokunmatik else [])],
		["goruntu", "GÖRÜNTÜ", goruntu],
		["ses", "SES", ["muzik", "efekt", "telses"]],
		["isik", "GÖRME", ["renk", "halka", "epimod", "flas", "yanip", "sarsinti", "donma", "parlak", "arka"]]]


static func ad(id: String) -> String:
	return T[id][0]


static func aciklama(id: String) -> String:
	match id:
		"profil":
			return ["Sekiz yönlü kol ve ayrı ateş tuşu.", "Ateşi sürükle. Koşarken geriye nişan al.", "Hedef desteği ve otomatik ateş."][Ayar.hedefleme]
		"ekranhizi":
			var hz := roundi(DisplayServer.screen_get_refresh_rate())
			if hz > 1 and EkranHizi.HZ[Ayar.ekran_hizi] > hz + 1:
				return "Ekran şu an %d Hz: oyun daha hızlı çizilemez.\n" % hz + ("Düşük güç modunu ve telefonun ekran ayarını denetle." if OS.has_feature("mobile") else "Windows ekran ayarından yenileme hızını yükselt.")
		"telses":
			if Ayar.telsiz_sesi and Ses.studyo.hazir and Ses.studyo.okuma_sesleri().is_empty():
				return "Bu cihazda bu dil için okuma sesi yok.\nCihazın metin okuma ayarından ses indir."
		"kalite":
			if Ayar.pil:
				return "Az efekt. Otomatik hız en çok 60 Hz.\nElle seçilen hız değişmez."
			if Ayar.uyarlanir:
				return "Akıcılık düşünce kalite azalır,\nhız sabitlenince yeniden yükselir."
			return "DÜŞÜK: ışık ve parlama kapalı, en akıcı; zayıf telefon.\nORTA: HD çözünürlük + ışık. YÜKSEK: parlama da açık."
	return T[id][3]


## Ses satırları (çubukla gösterilir) dışında değerler "< ... >" içinde durur: menü okları buradan tanır.
static func deger(id: String) -> String:
	if id in ["muzik", "efekt"]:
		return str(Ayar.get(T[id][2]))
	return "< %s >" % _deger(id)


static func _deger(id: String) -> String:
	var s: Array = T[id]
	match s[1]:
		"ac":
			return (s[4] if s.size() > 4 else AC)[int(Ayar.get(s[2]))]
		"sec":
			return s[4][Ayar.get(s[2])]
		"ara":
			return Ayar.MERMI_HIZI_ADLARI[Ayar.mermi_hizi] if id == "dmermi" else ARA[s[2]][3] % Ayar.get(s[2])
	match id:
		"dil":
			return Dil.ADLAR[Ayar.dil]
		"egitim":
			return "AÇIK" if Ayar.egitim and not Ayar.egitim_bitti else ("TAMAMLANDI" if Ayar.egitim else "KAPALI")
		"titresim":
			return AC[int(Ayar.titresim)]
		"profil":
			return ["ARCADE", "MODERN", "AKILLI"][Ayar.hedefleme] if Ayar.profil_uyuyor() else "ÖZEL"
		"yardim":
			return ["AZ", "ORTA", "GÜÇLÜ"][Ayar.yardim]
		"cap0", "cap1", "cap2":
			return "%%%d" % Ayar.yari_cap[int(id.right(1))]
		"evren":
			return "HD" if Ayar.evren_modu == 64 else "%d BIT" % Ayar.evren_modu
		"kalite":
			return "PİL" if Ayar.pil else ("OTOMATİK" if Ayar.uyarlanir else Ayar.KALITE_ADLARI[Ayar.kalite])
		"cozunurluk":
			return Ayar.COZUNURLUK_ADLARI[Ayar.cozunurluk]
		"telses":
			return ("B" if Ayar.telsiz_swap else "A") if Ayar.telsiz_sesi else "KAPALI"
		"epimod":
			return ["KAPALI", "AÇIK", "ÖZEL"][Erisim.mod()]
		"flas":
			return Ayar.FLAS_ADLARI[clampi(Ayar.flas_azalt, 0, 2)]
		"sarsinti":
			return Ayar.SARSINTI_ADLARI[_sarsinti_sira()]
	return ""


## Ayarı `adim` kadar ilerletir ve kaydeder.
static func degistir(id: String, adim: int) -> void:
	var s: Array = T[id]
	var alan: String = s[2]
	match s[1]:
		"ac":
			Ayar.set(alan, not Ayar.get(alan))
		"sec":
			Ayar.set(alan, wrapi(Ayar.get(alan) + adim, 0, s[4].size()))
		"ara":
			Ayar.set(alan, clampi(Ayar.get(alan) + adim * ARA[alan][2], ARA[alan][0], ARA[alan][1]))
		"ozel":
			_degis(id, adim)
	Ayar.ayar_degisti()


static func _sarsinti_sira() -> int:
	return clampi(roundi(float(Ayar.sarsinti) / Ayar.SARSINTI_ADIM), 0, Ayar.SARSINTI_ADLARI.size() - 1)


static func _degis(id: String, adim: int) -> void:
	match id:
		"dil":
			var l: Array = Dil.ADLAR.keys()
			Ayar.dil = l[wrapi(l.find(Ayar.dil) + adim, 0, l.size())]
			Dil.denetimler()
			Ayar.girdi_degisti.emit()      # ekranda kalan yazılar da (GERİ gibi) yeni dile geçer
		"egitim":
			Ayar.egitim = Ayar.egitim_bitti or not Ayar.egitim      # tamamlanmışsa baştan açılır
			Ayar.egitim_bitti = false
		"titresim":
			Ayar.titresim = not Ayar.titresim
			if not Ayar.titresim:
				GeriBildirim.durdur()
				return
			for kol in Input.get_connected_joypads():      # denemek için kısa bir titreşim
				Input.start_joy_vibration(kol, 0.3, 0.6, 0.25)
			Input.vibrate_handheld(40)
		"profil":
			Ayar.profil_sec(wrapi(Ayar.hedefleme + adim, 0, 3))
		"yardim":
			Ayar.yardim = wrapi(Ayar.yardim + adim, 0, 3)
			Ayar.hedefleme = 2
		"cap0", "cap1", "cap2":
			var i := int(id.right(1))
			Ayar.yari_cap[i] = clampi(Ayar.yari_cap[i] + adim * 5, 75, 105)
		"evren":
			Ayar.evren_modu = Ayar.EVRENLER[wrapi(Ayar.EVRENLER.find(Ayar.evren_modu) + adim, 0, Ayar.EVRENLER.size())]
		"kalite":
			var sira := wrapi((4 if Ayar.pil else (3 if Ayar.uyarlanir else Ayar.kalite)) + adim, 0, 5)
			Ayar.pil = sira == 4
			Ayar.uyarlanir = sira == 3
			Ayar.anlik_kalite = -1
			if not Ayar.pil:
				Ayar.kalite = (1 if OS.has_feature("mobile") else 2) if Ayar.uyarlanir else sira
		"cozunurluk":
			Ayar.cozunurluk = wrapi(Ayar.cozunurluk + adim, 0, Ayar.COZUNURLUK.size())
		"telses":
			var sira := wrapi((2 if Ayar.telsiz_swap else 1) + adim, 0, 3) if Ayar.telsiz_sesi else (2 if adim < 0 else 1)
			Ayar.telsiz_sesi = sira != 0
			Ayar.telsiz_swap = sira == 2
			Ses.studyo.kes(Ses.studyo.okuyan)
			Ses.studyo.oku(1, "KIZIL", Dil.cevir("Telsiz sesi böyle duyulur."))
		"epimod":
			Erisim.mod_ayarla(Erisim.mod() != Erisim.MOD_ACIK)      # KAPALI / ÖZEL -> AÇIK, AÇIK -> KAPALI
		"flas":
			Ayar.flas_azalt = wrapi(Ayar.flas_azalt + adim, 0, 3)
		"sarsinti":
			Ayar.sarsinti = clampi(_sarsinti_sira() + adim, 0, Ayar.SARSINTI_ADLARI.size() - 1) * Ayar.SARSINTI_ADIM
