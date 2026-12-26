## v5.5 başarımların tanımları ve hangi olayın neyi açtığı. Skor.olay()
## buraya sorar. Yeni bir başarım: TANIM'a ekle, kontrol()'de koşulunu yaz.
## v5.44: 57 başarım (25 eski + kullanıcının 40'ı - 8 birleşme). Ad / açıklama kullanıcının metni;
## "gizli": true olanlar açılana dek listede "???" görünür.
##
## Olaylar (veri):
##   dusman    -                  bir düşman yok edildi
##   sandik    -                  bir ikmal sandığı kırıldı
##   silah     silah no           bir silah alındı
##   seviye    seviye             silah güçlendi
##   zincir    sıçrama sayısı     zincir şimşek bir atışta bu kadar sıçradı
##   bolum     {n, ist, derece, iki, zorluk, nehir, patron_hasarsiz, puan, tek_vurus, gorunumler}
##   oyun_sonu {puan, bolum, final, devamsiz, iki, zorluk}
##   siralama  sıra (1..10)
##   v5.44: harcama, silahsiz, parca (adet), gizli_son, sogutma, yukleme_oldur, atilma, sektirme,
##   yatarak_oldur, merdiven, dalis, dron (cins 0/1/2), kalkan_engel, yedek, kaplan, arka_topcu, siper,
##   carpan5, madalya
class_name Basarimlar
extends RefCounted

## id -> {ad, aciklama, simge, gizli?}; sırası menüdeki sırası
const TANIM := {
	"ilk_kan": {"ad": "İLK HURDA", "aciklama": "Makine ordusu ilk kaybını verdi.", "simge": "normal"},
	"asama1": {"ad": "FİŞİ ÇEKTİK", "aciklama": "Demir Zihin artık düşünemiyor.", "simge": "lazer", "gizli": true},
	"asama2": {"ad": "KOVAN DAĞILDI", "aciklama": "İstilaya son noktayı koydun.", "simge": "sahin", "gizli": true},
	"perde3": {"ad": "NÖBET DEVRALINDI", "aciklama": "Öteki Dünya'yı da uyandırdın.", "simge": "sahin", "gizli": true},
	"alisveris": {"ad": "ALIŞVERİŞ TERAPİSİ", "aciklama": "Savaşın da bir maliyeti var.", "simge": "hizli_ates"},
	"silahsiz": {"ad": "SİLAHSIZLANDIRMA", "aciklama": "Patronu parçalarına ayırdın.", "simge": "roket"},
	"bes_parca": {"ad": "BEŞ PARÇA, TEK SIR", "aciklama": "Saklanan bütün izleri buldun.", "simge": "lazer", "gizli": true},
	"gercek": {"ad": "GERÇEĞİN ARDINDA", "aciklama": "Savaş bitti ama sorular bitmedi.", "simge": "sahin", "gizli": true},
	"s_hizli": {"ad": "TETİĞİ HAFİFLET", "aciklama": "Hızlı silahla tanıştın.", "simge": "hizli"},
	"s_yayilim": {"ad": "HER YERE BİRAZ", "aciklama": "Tek mermiyle yetinmiyorsun.", "simge": "yayilim"},
	"s_lazer": {"ad": "IŞIK HIZINDA", "aciklama": "Biraz fazla parlak oldu.", "simge": "lazer"},
	"s_alev": {"ad": "ORTAM ISINDI", "aciklama": "Ateşe ateşle karşılık ver.", "simge": "alev"},
	"s_gudumlu": {"ad": "ADRESİNİ BİLİYORUM", "aciklama": "Kaçsan da bulur.", "simge": "gudumlu"},
	"s_roket": {"ad": "BÜYÜK KONUŞAN", "aciklama": "Sorun büyükse çözüm de büyük.", "simge": "roket"},
	"s_simsek": {"ad": "AKIM KAPILDI", "aciklama": "Elektrik faturası kabaracak.", "simge": "simsek"},
	"s_sekme": {"ad": "SEKEREK GELDİ", "aciklama": "Fizik kuralları senin yanında.", "simge": "sekme"},
	"seviye3": {"ad": "ÜÇE KATLADIM", "aciklama": "Silahın son seviyeye ulaştı.", "simge": "roket"},
	"sogutma": {"ad": "TAM ZAMANINDA", "aciklama": "Sıcak kafayla savaşılmaz.", "simge": "alev"},
	"asiri": {"ad": "HEPSİNİ KAPAT", "aciklama": "Silah seviyesini feda etmeye değdi.", "simge": "simsek"},
	"atilma": {"ad": "YERİMDE DURAMAM", "aciklama": "Hareket hayat kurtarır.", "simge": "hizli"},
	"geri_sektir": {"ad": "İADE-İ ZİYARET", "aciklama": "Merminizi geri gönderiyoruz.", "simge": "sekme"},
	"yatarak": {"ad": "YERE YAKIN", "aciklama": "Tehlike geçene kadar yat.", "simge": "normal"},
	"merdiven": {"ad": "YÜKSEKLİK KORKUM YOK", "aciklama": "Yukarı çıkmanın bir yolunu buldun.", "simge": "sahin"},
	"dalis": {"ad": "DERİN NEFES", "aciklama": "Su altında da savaş devam ediyor.", "simge": "kalkan"},
	"dron_s": {"ad": "HAVA DESTEĞİ", "aciklama": "Küçük yardımcın iş başında.", "simge": "dron"},
	"dron_k": {"ad": "ÖNCE GÜVENLİK", "aciklama": "Savunmayı başkasına bıraktın.", "simge": "kalkan"},
	"dron_a": {"ad": "AVCI AVCIYI BULDU", "aciklama": "Hedefleme artık daha kolay.", "simge": "dron"},
	"kalkan_engel": {"ad": "BANA İŞLEMEZ", "aciklama": "Kalkanın hakkını verdi.", "simge": "kalkan"},
	"yedek": {"ad": "YEDEKTE DURSUN", "aciklama": "Her ihtimale bir silah.", "simge": "gudumlu"},
	"kaplan": {"ad": "KAPLANIN SIRTINDA", "aciklama": "Artık ağır vasıtasın.", "simge": "roket"},
	"arka_topcu": {"ad": "ARKA PLANA ALINDI", "aciklama": "Uzaktaki silah da tehlikelidir.", "simge": "lazer"},
	"siper": {"ad": "SİPERİN ARKASINA SAKLANMA", "aciklama": "Artık siperin de yok.", "simge": "yayilim"},
	"patron_hasarsiz": {"ad": "DİŞLERİNİ SÖKTÜM", "aciklama": "Bir patronu hiç hasar almadan yendin.", "simge": "roket"},
	"carpan5": {"ad": "KİMSE YETİŞEMİYOR", "aciklama": "Arcade çarpanını zirveye taşıdın.", "simge": "hizli_ates"},
	"madalya10": {"ad": "MADALYA KOLEKSİYONCUSU", "aciklama": "On görev, on madalya.", "simge": "sahin"},
	"tek_hata": {"ad": "TEK HATA LÜKS", "aciklama": "Kusursuz olmak zorundasın.", "simge": "kalkan"},
	"ikili": {"ad": "OMUZ OMUZA", "aciklama": "İki asker, tek hedef.", "simge": "dron"},
	"zor_hikaye": {"ad": "ZORU SEVERİM", "aciklama": "Kolay yol sana göre değil.", "simge": "alev"},
	"ilk_s": {"ad": "SINIFIN BİRİNCİSİ", "aciklama": "Daha yüksek notu yok.", "simge": "sahin"},
	"bes_yuz": {"ad": "BEŞ FARKLI YÜZ", "aciklama": "Her zırhın bir hikâyesi var.", "simge": "kalkan"},
	"hepsi_s": {"ad": "KUSURSUZ OPERASYON", "aciklama": "Bütün bölümlerin hakkını verdin.", "simge": "sahin"},
	"yuz_dusman": {"ad": "AVCI", "aciklama": "Toplam 100 düşman yok et.", "simge": "hizli"},
	"bin_dusman": {"ad": "TEK KİŞİLİK ORDU", "aciklama": "Toplam 1000 düşman yok et.", "simge": "yayilim"},
	"ilk_bolum": {"ad": "SINIR GERİ ALINDI", "aciklama": "İlk bölümü bitir.", "simge": "kalkan"},
	"nehir": {"ad": "NEHİR KAPTANI", "aciklama": "Nehir Geçidi'ni bitir.", "simge": "dron"},
	"kuru_ayak": {"ad": "KURU AYAK", "aciklama": "Nehir Geçidi'ni suya hiç düşmeden bitir.", "simge": "kalkan"},
	"devamsiz": {"ad": "TEK SOLUKTA", "aciklama": "Oyunu hiç DEVAM kullanmadan bitir.", "simge": "sahin"},
	"hasarsiz": {"ad": "DOKUNULMAZ", "aciklama": "Bir bölümü hiç vurulmadan bitir.", "simge": "kalkan"},
	"bes_s": {"ad": "SEÇKİN BİRLİK", "aciklama": "5 farklı bölümde S derecesi al.", "simge": "sahin"},
	"hizli": {"ad": "YILDIRIM HAREKÂTI", "aciklama": "Bir bölümü hedef sürenin yarısında bitir.", "simge": "simsek"},
	"keskin": {"ad": "KESKİN NİŞANCI", "aciklama": "Bir bölümü %90 isabetle bitir.", "simge": "lazer"},
	"cephanelik": {"ad": "CEPHANELİK", "aciklama": "Her silahı en az bir kez al.", "simge": "gudumlu"},
	"zincir5": {"ad": "FIRTINA", "aciklama": "Tek şimşekle 5 düşmana sıçra.", "simge": "simsek"},
	"sandik": {"ad": "İKMALCİ", "aciklama": "50 ikmal sandığı kır.", "simge": "sekme"},
	"zor": {"ad": "ZOR YOLDAN", "aciklama": "ZOR zorlukta bir bölüm bitir.", "simge": "alev"},
	"puan100k": {"ad": "YÜZ BİN", "aciklama": "Bir oyunda 100.000 puan topla.", "simge": "hizli_ates"},
	"puan500k": {"ad": "YARIM MİLYON", "aciklama": "Bir oyunda 500.000 puan topla.", "simge": "hizli_ates"},
	"ilk_zihin": {"ad": "ZİHNE KARŞI YALIN AYAK", "aciklama": "İlk Zihin'i iki aşamada da hiç vurulmadan yen.", "simge": "kalkan"},
	"karanlik": {"ad": "GÖZÜ KARANLIĞA ALIŞIK", "aciklama": "Işıksız Kuyu'yu en az A notuyla bitir.", "simge": "lazer"},
	"zirve": {"ad": "ZİRVEDE", "aciklama": "En iyiler listesinde 1. ol.", "simge": "sahin"},
	"duzen_yap": {"ad": "MİMAR", "aciklama": "Kendi bölümünü yap ve bitir.", "simge": "kalkan"},
	"duzen_paylas": {"ad": "SIRA SENDE", "aciklama": "Bir bölümünü paylaş.", "simge": "gudumlu"},
}

## Steam entegrasyonu YOK; ileride başarım kimliklerini Steamworks adlarına eşlemek için.
const STEAM := {
	"ilk_kan": "ACH_ILK_KAN",
	"asama1": "ACH_ASAMA1",
	"asama2": "ACH_ASAMA2",
	"perde3": "ACH_PERDE3",
	"ilk_zihin": "ACH_ILK_ZIHIN",
	"karanlik": "ACH_KARANLIK",
	"alisveris": "ACH_ALISVERIS",
	"silahsiz": "ACH_SILAHSIZ",
	"bes_parca": "ACH_BES_PARCA",
	"gercek": "ACH_GERCEK",
	"s_hizli": "ACH_S_HIZLI",
	"s_yayilim": "ACH_S_YAYILIM",
	"s_lazer": "ACH_S_LAZER",
	"s_alev": "ACH_S_ALEV",
	"s_gudumlu": "ACH_S_GUDUMLU",
	"s_roket": "ACH_S_ROKET",
	"s_simsek": "ACH_S_SIMSEK",
	"s_sekme": "ACH_S_SEKME",
	"seviye3": "ACH_SEVIYE3",
	"sogutma": "ACH_SOGUTMA",
	"asiri": "ACH_ASIRI",
	"atilma": "ACH_ATILMA",
	"geri_sektir": "ACH_GERI_SEKTIR",
	"yatarak": "ACH_YATARAK",
	"merdiven": "ACH_MERDIVEN",
	"dalis": "ACH_DALIS",
	"dron_s": "ACH_DRON_S",
	"dron_k": "ACH_DRON_K",
	"dron_a": "ACH_DRON_A",
	"kalkan_engel": "ACH_KALKAN_ENGEL",
	"yedek": "ACH_YEDEK",
	"kaplan": "ACH_KAPLAN",
	"arka_topcu": "ACH_ARKA_TOPCU",
	"siper": "ACH_SIPER",
	"patron_hasarsiz": "ACH_PATRON_HASARSIZ",
	"carpan5": "ACH_CARPAN5",
	"madalya10": "ACH_MADALYA10",
	"tek_hata": "ACH_TEK_HATA",
	"ikili": "ACH_IKILI",
	"zor_hikaye": "ACH_ZOR_HIKAYE",
	"ilk_s": "ACH_ILK_S",
	"bes_yuz": "ACH_BES_YUZ",
	"hepsi_s": "ACH_HEPSI_S",
	"yuz_dusman": "ACH_YUZ_DUSMAN",
	"bin_dusman": "ACH_BIN_DUSMAN",
	"ilk_bolum": "ACH_ILK_BOLUM",
	"nehir": "ACH_NEHIR",
	"kuru_ayak": "ACH_KURU_AYAK",
	"devamsiz": "ACH_DEVAMSIZ",
	"hasarsiz": "ACH_HASARSIZ",
	"bes_s": "ACH_BES_S",
	"hizli": "ACH_HIZLI",
	"keskin": "ACH_KESKIN",
	"cephanelik": "ACH_CEPHANELIK",
	"zincir5": "ACH_ZINCIR5",
	"sandik": "ACH_SANDIK",
	"zor": "ACH_ZOR",
	"puan100k": "ACH_PUAN100K",
	"puan500k": "ACH_PUAN500K",
	"zirve": "ACH_ZIRVE",
	"duzen_yap": "ACH_DUZEN_YAP",
	"duzen_paylas": "ACH_DUZEN_PAYLAS",
}

const SILAH_SAYISI := 8              # normal hariç: H Y L A G R Z B
const BOLUM_SAYISI := Hikaye.SON
const SILAH_ID := {1: "s_hizli", 2: "s_yayilim", 3: "s_lazer", 4: "s_alev", 5: "s_gudumlu", 6: "s_roket",
	7: "s_simsek", 8: "s_sekme"}
const DRON_ID := ["dron_s", "dron_k", "dron_a"]
const YUZ_SAYISI := 5                # Gorunum.LISTE


static func gizli_mi(id: String) -> bool:
	return bool(TANIM.get(id, {}).get("gizli", false))


## S dereceli bölümler: bu oturumda sayılanlar + kayıtlı Ayar.dereceler.
static func s_bolumleri(s) -> Array:
	var l: Array = s.sayac.get("s_bolumler", []).duplicate()
	for n in Ayar.dereceler:
		if str(Ayar.dereceler[n]) == "S" and not int(n) in l:
			l.append(int(n))
	return l


static func kontrol(s, ad: String, veri) -> Array:
	var ac: Array = []
	match ad:
		"dusman":
			var n: int = s._say("dusman")
			s._say("av:" + str(veri))
			if n >= 1:
				ac.append("ilk_kan")
			if n >= 100:
				ac.append("yuz_dusman")
			if n >= 1000:
				ac.append("bin_dusman")
		"patron":
			s._say("patron")
		"sandik":
			if s._say("sandik") >= 50:
				ac.append("sandik")
		"silah":
			var alinan: Array = s.sayac.get("silahlar", [])
			if int(veri) > 0 and not int(veri) in alinan:
				alinan.append(int(veri))
				s.sayac["silahlar"] = alinan
			if alinan.size() >= SILAH_SAYISI:
				ac.append("cephanelik")
			if SILAH_ID.has(int(veri)):
				ac.append(SILAH_ID[int(veri)])
		"seviye":
			if int(veri) >= 3:
				ac.append("seviye3")
		"zincir":
			if int(veri) >= 5:
				ac.append("zincir5")
		"siralama":
			if int(veri) == 1:
				ac.append("zirve")
		"duzen_yap", "duzen_paylas":
			ac.append(ad)
		"harcama":
			ac.append("alisveris")
		"silahsiz":
			ac.append("silahsiz")
		"parca":
			if int(veri) >= Dunya.PARCA_BOLUM.size():
				ac.append("bes_parca")
		"gizli_son":
			ac.append("gercek")
		"sogutma":
			ac.append("sogutma")
		"yukleme_oldur":
			ac.append("asiri")
		"atilma":
			ac.append("atilma")
		"sektirme":
			ac.append("geri_sektir")
		"yatarak_oldur":
			ac.append("yatarak")
		"merdiven":
			ac.append("merdiven")
		"dalis":
			ac.append("dalis")
		"dron":
			if int(veri) >= 0 and int(veri) < DRON_ID.size():
				ac.append(DRON_ID[int(veri)])
		"kalkan_engel":
			ac.append("kalkan_engel")
		"yedek":
			ac.append("yedek")
		"kaplan":
			ac.append("kaplan")
		"arka_topcu":
			ac.append("arka_topcu")
		"siper":
			ac.append("siper")
		"carpan5":
			ac.append("carpan5")
		"madalya":
			if Ayar.madalyalar.size() >= Meydan.LISTE.size():
				ac.append("madalya10")
		"bolum":
			var v: Dictionary = veri
			var n: int = int(v.get("n", 0))
			var ist: Dictionary = v.get("ist", {})
			ac.append("ilk_bolum")
			if n == 8:
				ac.append("nehir")
				if int(v.get("nehir", 1)) == 0:
					ac.append("kuru_ayak")
			if n == Hikaye.perde_son(1):
				ac.append("asama1")
			if n == 26 and str(v.get("derece", "")) in ["A", "S"]:
				ac.append("karanlik")
			if n == Hikaye.SON:
				ac.append("perde3")
				if v.get("son_patron_hasarsiz", false):
					ac.append("ilk_zihin")
			if int(ist.get("vurulma", 1)) == 0:
				ac.append("hasarsiz")
			if v.get("patron_hasarsiz", false):
				ac.append("patron_hasarsiz")
			if int(ist.get("sure", 1 << 30)) * 2 <= int(ist.get("hedef", 0)):
				ac.append("hizli")
			if int(ist.get("atis", 0)) >= 20 and int(ist.get("isabet", 0)) * 10 >= int(ist.get("atis", 0)) * 9:
				ac.append("keskin")
			if v.get("iki", false):
				ac.append("ikili")
			if int(v.get("zorluk", 0)) >= 2:
				ac.append("zor")
			if v.get("tek_vurus", false):
				ac.append("tek_hata")
			# 5 farklı görünümle bölüm bitirme (kalıcı sayaç)
			var yuzler: Array = s.sayac.get("yuzler", [])
			for g in v.get("gorunumler", []):
				if not str(g) in yuzler:
					yuzler.append(str(g))
			s.sayac["yuzler"] = yuzler
			if yuzler.size() >= YUZ_SAYISI:
				ac.append("bes_yuz")
			if v.get("derece", "") == "S":
				ac.append("ilk_s")
				var sler: Array = s.sayac.get("s_bolumler", [])
				if not n in sler:
					sler.append(n)
					s.sayac["s_bolumler"] = sler
			var hepsi := s_bolumleri(s)
			if hepsi.size() >= 5:
				ac.append("bes_s")
			if hepsi.size() >= BOLUM_SAYISI:
				ac.append("hepsi_s")
			ac += _puan(int(v.get("puan", 0)))
		"oyun_sonu":
			var v: Dictionary = veri
			if v.get("final", false):
				ac.append("asama2")
				if v.get("devamsiz", false):
					ac.append("devamsiz")
				if int(v.get("zorluk", 0)) >= 2 and v.get("hikaye", true):
					ac.append("zor_hikaye")
			ac += _puan(int(v.get("puan", 0)))
	return ac


static func _puan(p: int) -> Array:
	var ac: Array = []
	if p >= 100000:
		ac.append("puan100k")
	if p >= 500000:
		ac.append("puan500k")
	return ac
