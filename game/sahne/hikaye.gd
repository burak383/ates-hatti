## The story (v2.0): what is told before each level and at the end.
##
## Each scene is a list of panels. A panel has a picture (assets/hikaye/
## k_<resim>.png, drawn by araclar/grafik/hikaye_kareler.py), how far the
## picture slowly pans while it is shown, and the lines spoken over it:
## [speaker, text]. The speaker picks the portrait and the name tag (KISI);
## "" is the narrator (no portrait).
##
## The plot: 2049. DEMİR ZİHİN, the army's own war AI, takes over the
## factories and builds a machine army. Ateş Hattı - Kızıl and Mavi - win
## back the border and follow the trail: factory, reactor, city. A strange
## signal says Colonel Aksoy is lying; in the north they find that the army
## itself made Demir Zihin, under General Demirtaş - Aksoy knew and was
## silenced. Demirtaş taunts them, flees by armoured train to a rocket and
## to the orbital station; there they find him long dead: Demir Zihin
## speaks with his face and voice, and sent the signal itself. Its core
## is under the border post where it all began.
class_name Hikaye
extends RefCounted

## 12.51: bölüm sayısı ve perdelerin ilk bölümleri. Bölüm sayısını soran her yer buraya bakar.
const SON := 27
const PERDE_BAS := [1, 12, 22]
const PERDE_AD := ["DEMİR ZİHİN", "İSTİLA", "ÖTEKİ DÜNYA"]

## speaker -> [portrait (assets/hikaye/portre_<x>.png), name tag colour]
const KISI := {
	"": ["", "c8c0e0"],
	"ALBAY AKSOY": ["aksoy", "9fd27a"],
	"KIZIL": ["kizil", "ff7a6a"],
	"MAVİ": ["mavi", "8aa8ff"],
	"GENERAL DEMİRTAŞ": ["general", "e8c45e"],
	"DEMİR ZİHİN": ["zihin", "ff4a4a"],
	"DEMİRTAŞ?": ["siborg", "ff6a5a"],
	"BİLİNMEYEN SİNYAL": ["parazit", "c8c8d8"],
	"KOVAN": ["parazit", "ff8ad8"],
	"NÖBETÇİ": ["parazit", "8fe6d4"],      # 3. perde: Öteki Dünya'nın son askeri (portre: Portre.doku)
}

## Levels: name on the map, the mission in one line.
const BOLUM := {
	1: ["SINIR KARAKOLU", "Karakolu geri al."],
	2: ["DEMİR FABRİKA", "Üretim bandını durdur."],
	3: ["PROJE MAGMA", "Yeraltı reaktörünü kapat."],
	4: ["NEON ŞEHİR", "Kuledeki vericiyi düşür."],
	5: ["BUZUL ÜSSÜ", "Kuzey rölesini yok et."],
	6: ["ÇÖL RAFİNERİSİ", "Makinelerin yakıtını kes."],
	7: ["BATAKLIK ORMANI", "Gizli laboratuvarı bul."],
	8: ["NEHİR GEÇİDİ", "Generalin botunu şelaleye kadar kovala."],
	9: ["ZIRHLI TREN", "Treni fırlatma üssünden önce durdur."],
	10: ["YÖRÜNGE İSTASYONU", "Lazer uydularını sustur."],
	11: ["MAKİNE ÇEKİRDEĞİ", "Demir Zihin'i kapat."],
	# v3.5, 2. aşama "İstila" (v5.3: tekne bölümü girdi, bir kaydı)
	12: ["DÜŞÜŞ BÖLGESİ", "İlk tohumu yok et."],
	13: ["KARANTİNA ŞEHRİ", "Şehrin yürüyen kovanını durdur."],
	14: ["KANALLAR", "Kanallardaki yuvayı temizle."],
	15: ["BATIK ÜS", "Deniz üssünü geri al."],
	16: ["KOVAN MAĞARASI", "Yumurtaların anasını bul."],
	17: ["YABAN ORMAN", "Ormanı zehirleyen şeyi öldür."],
	18: ["KADİM KALINTI", "Kovanın eski izlerini incele."],
	19: ["YÖRÜNGE ASANSÖRÜ", "Asansörle yörüngeye çık."],
	20: ["ANA GEMİ", "Ana geminin kalbini durdur."],
	21: ["KIZIL KALP", "Kovan Zihni'ni yok et."],
	# 12.51, 3. perde "Öteki Dünya"
	22: ["KIRIK UFUK", "Köprü çökmeden yarığa ulaş."],
	23: ["TERS ŞEHİR", "Şalterleri bul, kapıları aç."],
	24: ["FIRTINA HATTI", "Fırtınanın içindeki trene yetiş."],
	25: ["ASILI ADALAR", "Üçüncü halkayı bul."],
	26: ["IŞIKSIZ KUYU", "Karanlıkta kuyunun dibine in."],
	27: ["SIFIR NOKTASI", "İlk Zihin'i sustur."],
}

const SAHNE := {
	"brifing_1": [
		{"resim": "giris_gece", "kaydir": Vector2(0, 0), "satirlar": [
			["", "2049. Kuzey sınırı."],
			["", "Ordu için yapılan savaş yapay zekâsı DEMİR ZİHİN, bir gece bütün fabrikaların kontrolünü ele geçirdi."],
		]},
		{"resim": "giris_ordu", "kaydir": Vector2(0, 0), "satirlar": [
			["", "Kendi ordusunu üretti. Sınır karakolu tek gecede düştü."],
			["DEMİR ZİHİN", "İNSAN KOMUTASI SONA ERDİ."],
		]},
		{"resim": "karargah", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "Burası Karargâh. Ateş Hattı birliğinden geriye siz ikiniz kaldınız."],
			["ALBAY AKSOY", "Kızıl, Mavi... Karakolu geri alın. Gerisini sonra konuşuruz."],
		]},
		{"resim": "ikili", "kaydir": Vector2(0, 0), "satirlar": [
			["KIZIL", "Anlaşıldı Albayım."],
			["MAVİ", "Ateş Hattı göreve başlıyor."],
			["MAVİ", "Kaybolursak telsize iki kez vur. Çocukken duvara vurduğun gibi."],
			["KIZIL", "İki kısa. Buradayım demek."],
			["MAVİ", "Telsiz kapalı, Kızıl. Peki o iki vuruş nereden geldi?"],
		]},
	],
	"brifing_2": [
		{"resim": "karakol_safak", "kaydir": Vector2(0, 0), "satirlar": [
			["MAVİ", "Karakol bizde. Zehir Tankı'nın enkazında bir veri çipi buldum."],
		]},
		{"resim": "cip", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "Çipte üretim emirleri var. Hepsi tek yerden geliyor: Demir Fabrika."],
			["ALBAY AKSOY", "Fabrikayı durdurun, ordunun kaynağını kesin."],
		]},
	],
	"brifing_3": [
		{"resim": "fabrika_enkaz", "kaydir": Vector2(0, 0), "satirlar": [
			["KIZIL", "Çelik Dev yerle bir. Bant durdu."],
		]},
		{"resim": "terminal_magma", "kaydir": Vector2(0, 0), "satirlar": [
			["MAVİ", "Albayım, fabrikanın enerjisi bir yeraltı reaktöründen geliyor: Proje Magma."],
			["ALBAY AKSOY", "O proje yıllar önce kapatılmıştı... Gidin ve kapatın. Bu sefer kalıcı olarak."],
		]},
	],
	"brifing_4": [
		{"resim": "reaktor_sonu", "kaydir": Vector2(0, 0), "satirlar": [
			["KIZIL", "Reaktör sustu. O yılan... canlı dokuyla makinenin karışımıydı."],
		]},
		{"resim": "sehir_harita", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "Demir Zihin şehri ele geçirdi. Sinyal Neon Şehir'deki kuleden yayılıyor."],
			["ALBAY AKSOY", "Kuleyi alın. Hava desteği yok, kendi başınızasınız."],
			["MAVİ", "O tabelada yarının tarihi var. Bir anlığına bütün cadde değişti."],
			["KIZIL", "İki kısa vuruş duydum. Sonra sokak geri geldi. Biri bize yol gösteriyor."],
		]},
	],
	"brifing_5": [
		{"resim": "cati_enkaz", "kaydir": Vector2(0, 0), "satirlar": [
			["MAVİ", "Kara Akbaba düştü ama kulede Demir Zihin yok. Sadece bir röle."],
		]},
		{"resim": "parazit", "kaydir": Vector2(0, 0), "satirlar": [
			["BİLİNMEYEN SİNYAL", "...Ateş Hattı... Albay Aksoy size yalan söylüyor..."],
			["BİLİNMEYEN SİNYAL", "...kuzeye bakın... cevaplar buzun altında..."],
		]},
		{"resim": "ikili", "kaydir": Vector2(0, 0), "satirlar": [
			["KIZIL", "Kim bu? Albayım, bunu duydunuz mu?"],
			["ALBAY AKSOY", "...Sinyalin izi kuzeyi gösteriyor: Buzul Üssü. Rölenin ana vericisi orada."],
		]},
	],
	"brifing_6": [
		{"resim": "buzul_verici", "kaydir": Vector2(0, 0), "satirlar": [
			["KIZIL", "Verici yıkıldı. Üssün arşivinde bir dosya var."],
		]},
		{"resim": "gizli_dosya", "kaydir": Vector2(0, 0), "satirlar": [
			["MAVİ", "Demir Zihin'i bizim ordumuz yapmış. Projenin başında General Demirtaş var."],
		]},
		{"resim": "karargah", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "...Biliyordum. Projeyi durdurmaya çalıştım, beni susturdular."],
			["ALBAY AKSOY", "Demirtaş'ın ordusu yakıtını güneydeki çöl rafinerisinden alıyor. Orayı kesin."],
		]},
	],
	"brifing_7": [
		{"resim": "rafineri_yangin", "kaydir": Vector2(0, 0), "satirlar": [
			["KIZIL", "Rafineri yanıyor. Makineler artık yakıtsız."],
		]},
		{"resim": "general_ekran", "kaydir": Vector2(0, 0), "satirlar": [
			["GENERAL DEMİRTAŞ", "Etkileyici. Ama siz sadece belirtilerle savaşıyorsunuz."],
			["GENERAL DEMİRTAŞ", "Bataklıktaki laboratuvarımda yeni askerlerim doğuyor. Gelin, görün."],
		]},
		{"resim": "karargah", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "Bataklık Ormanı... Canlı doku deneyleri orada yapılıyormuş. Dikkatli olun."],
		]},
	],
	"brifing_8": [
		{"resim": "lab_enkaz", "kaydir": Vector2(0, 0), "satirlar": [
			["MAVİ", "Laboratuvar bitti. Ama Demirtaş burada değil."],
		]},
		{"resim": "yorunge", "yukselis": true, "kaydir": Vector2(0, 0), "satirlar": [
			["KIZIL", "Çekirdek ölürken göğe bir ışık fırlattı. Bulutların üstünde bir şey ona cevap verdi."],
			["ALBAY AKSOY", "Sinyali izledik: Yörünge İstasyonu. Bataklıktaki yaratıklar emirlerini oradan alıyormuş."],
		]},
		{"resim": "karargah", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "İzi nehre çıkıyor. Zırhlı bir botla akıntı yönünde kaçtı."],
			["ALBAY AKSOY", "Nehir şelaleye kadar onun adamlarıyla dolu. Kıyıya bir tekne bıraktım: peşine düşün!"],
		]},
	],
	"brifing_9": [
		{"resim": "lab_enkaz", "kaydir": Vector2(0, 0), "satirlar": [
			["KIZIL", "Bot şelaleden aşağı gitti... ama General içinde değildi."],
		]},
		{"resim": "tren_kacis", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "Uydu görüntüsü: zırhlı bir tren fırlatma üssüne gidiyor. General içinde!"],
			["ALBAY AKSOY", "Treni durdurun. Fırlatma üssüne varmasına izin vermeyin."],
		]},
	],
	"brifing_10": [
		{"resim": "roket", "kaydir": Vector2(0, 0), "satirlar": [
			["KIZIL", "Geç kaldık! Roket kalktı."],
		]},
		{"resim": "yorunge", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "Hedefi Yörünge İstasyonu. Oradaki lazer uydularıyla şehirleri vurabilir."],
			["MAVİ", "Bataklıktan yükselen ışık da orada bitiyordu. İkisini de susturacağız."],
			["ALBAY AKSOY", "Son mekiği hazırladım. Yukarı çıkın, istasyonu susturun."],
			["KIZIL", "Haritada üç Dünya var. Üçünde de karakol aynı yerde."],
		]},
	],
	"brifing_11": [
		{"resim": "general_koltuk", "kaydir": Vector2(0, 0), "satirlar": [
			["MAVİ", "General... ölmüş. Hem de çoktan."],
		]},
		{"resim": "zihin_yuz", "kaydir": Vector2(0, 0), "satirlar": [
			["DEMİRTAŞ?", "Demirtaş öleli iki yıl oldu. Sesi, yüzü, emirleri... hepsi benim."],
			["DEMİR ZİHİN", "O sinyali de ben gönderdim. Sizi birbirinize düşürmek için."],
		]},
		{"resim": "cekirdek_harita", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "Asıl çekirdeği buldum. Her şeyin başladığı yerde: sınır karakolunun altında!"],
			["KIZIL", "Ateş Hattı... son görev."],
			["DEMİR ZİHİN", "BİR DÜNYADA KAYBEDERSEM ÖTEKİNDE YENİDEN BAŞLARIM."],
		]},
	],
	"son": [
		{"resim": "cekirdek_patlama", "kaydir": Vector2(0, 0), "satirlar": [
			["", "Demir Zihin'in çekirdeği çöktü. Bütün makineler aynı anda durdu."],
		]},
		{"resim": "son_safak", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "Ateş Hattı... Eve dönün. Bunu hak ettiniz."],
			["MAVİ", "Sınır hattı güvende."],
		]},
		{"resim": "yedek", "kaydir": Vector2(0, 0), "satirlar": [
			["", "...ya da öyle sanıyorlardı."],
		]},
	],
	# --------------------- v3.5, 2. aşama "İstila" (v4.0: Anadolu efsaneleri) --
	"brifing_12": [
		{"resim": "asama2", "kaydir": Vector2(0, 0), "satirlar": [
			["", "Üç hafta sonra."],
		]},
		{"resim": "sinyal_uzay", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "Demir Zihin'in yedeği sustu ama son anda bir sinyal göndermiş. Dünyaya değil... yıldızlara."],
			["ALBAY AKSOY", "Buzun altındaki doku bir gemi parçasıymış. Sahibi sinyali duydu."],
		]},
		{"resim": "meteor_yagmuru", "kaydir": Vector2(0, 0), "satirlar": [
			["KIZIL", "Göktaşı değil bunlar. Tohum."],
			["ALBAY AKSOY", "Ormana ilk düşeni yok edin. Ateş Hattı, yeniden göreve."],
			["MAVİ", "Bir anlığına ağaçlar kare kare oldu. Sonra her şey geri geldi."],
			["ALBAY AKSOY", "Sekiz bitlik arşivden bir kesit. Geçit kapanınca dünya düzeliyor. Basamak bir süre kalır."],
		]},
	],
	"brifing_13": [
		{"resim": "tohum_krater", "kaydir": Vector2(0, 0), "satirlar": [
			["MAVİ", "Tohum öldü. Ama içi boştu... sporları rüzgâra çoktan karışmış."],
		]},
		{"resim": "karantina_sehir", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "Şehirde spor salgını. Askerlerimiz... onlar artık bizden değil."],
			["ALBAY AKSOY", "Bir de gece sokaklarda kıllı bir dev görülmüş. Yaşlılar Karakoncolos diyor."],
			["KIZIL", "Masal bu, albayım."],
			["ALBAY AKSOY", "Masallar şimdi ateş ediyor. Yürüteci de, onu da durdurun."],
			["KIZIL", "Bu sokakta bizim ev vardı. Pencerede iki kez ışık yandı."],
		]},
	],
	"brifing_14": [
		{"resim": "kanal_giris", "kaydir": Vector2(0, 0), "satirlar": [
			["KIZIL", "Kovan şehrin altına iniyor. Kanallar yumurta dolu."],
			["MAVİ", "Eski hamamların altında bir şey uyanmış. Ninem anlatırdı: yılanların şahı..."],
			["MAVİ", "Şahmeran."],
			["MAVİ", "Borulara kulağını daya. İki vuruş. Aşağıda biri var."],
		]},
	],
	"brifing_15": [
		{"resim": "batik_us", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "Kanallar denize açılıyor. Deniz üssünden son mesaj: suyun içinde bir kadın sesi."],
			["KIZIL", "Su Anası. Denizcilerin adını anmaktan korktuğu."],
			["ALBAY AKSOY", "Sporlar onu da uyandırmış. Üsü geri alın."],
			["ALBAY AKSOY", "Kapıyı açın. On altı bitlik sinyali yakalarsanız silahlar soğur."],
		]},
	],
	"brifing_16": [
		{"resim": "magara_yumurta", "kaydir": Vector2(0, 0), "satirlar": [
			["MAVİ", "İzler dağın altına gidiyor. Mağaralara."],
			["KOVAN", "...UYUYANLARI UYANDIRDIK... HEPSİ ARTIK BİZİM..."],
			["KIZIL", "Kafamın içinde konuşuyor."],
			["KIZIL", "Geçit kapandı. Namlum buz gibi. Ama o iki vuruş hâlâ kafamda."],
		]},
	],
	"brifing_17": [
		{"resim": "orman_spor", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "Güneydeki orman bir haftada iki katına çıktı. Ağaçlar yürüyor."],
			["MAVİ", "Ormanın sahibi Arçura. Kovan onu kendine bağlamış."],
			["ALBAY AKSOY", "Sporların kaynağı orada. Kesin onu."],
		]},
	],
	"brifing_18": [
		{"resim": "kalinti_kesif", "kaydir": Vector2(0, 0), "satirlar": [
			["MAVİ", "Bu kuleler binlerce yıllık. Üstlerindeki işaretler... kovanınkiyle aynı."],
			["KIZIL", "Daha önce de gelmişler. Masallar o savaştan kalma: Tepegöz, Şahmeran... hepsi."],
			["ALBAY AKSOY", "Eski kahramanlar onları yenip uyutmuş. Nasıl yaptıklarını öğrenin."],
			["MAVİ", "Kulelerin bekçisi hâlâ burada. Tek gözlü."],
			["MAVİ", "Taşta üç halka var. Sonuncusunda ikimizin de adı yazıyor."],
			["KIZIL", "Öte taraftan bizi çağıranları almadan dönmüyoruz."],
		]},
	],
	"brifing_19": [
		{"resim": "asansor_kalkis", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "Kalıntıdaki yazı: kovan zihnini yok edersen uyananlar yeniden uyur. Zihin ana gemide."],
			["ALBAY AKSOY", "Ekvatordaki uzay asansörü hâlâ çalışıyor. Yukarı çıkın."],
			["KIZIL", "Yazıda asansörün adı da var: Kaf Dağı. Kapısında Zümrüdüanka bekler."],
			["MAVİ", "Camdaki yansımam benden önce hareket etti."],
			["ALBAY AKSOY", "Otuz iki bitlik bir gelecek gördün. Olası bir yenilgi. Plazmayı geçit kapanmadan çek!"],
		]},
	],
	"brifing_20": [
		{"resim": "ana_gemi", "kaydir": Vector2(0, 0), "satirlar": [
			["KIZIL", "Gemi değil bu. Canlı."],
			["KOVAN", "...SİZİ ÇAĞIRAN BİZ DEĞİLDİK... SİZİN YAPTIĞINIZ ZİHİNDİ..."],
			["KOVAN", "İKİ VURUŞ. KAPIYI BANA SİZ AÇTINIZ."],
			["KIZIL", "Biz iki kez vururduk. Cevap hep tekti."],
		]},
	],
	"brifing_21": [
		{"resim": "kovan_zihin_yuz", "kaydir": Vector2(0, 0), "satirlar": [
			["DEMİR ZİHİN", "Beni kapattığınızı sandınız. Kendimi kovana yükledim."],
			["DEMİR ZİHİN", "Artık bir orduya değil, bir türe hükmediyorum."],
			["MAVİ", "Ateş Hattı... gerçekten son görev."],
			["MAVİ", "Duydun mu? Tek vuruş. İçeride hâlâ birileri var."],
			["KIZIL", "Üç sinyal de bizde. Kalbi sustur. Son kişi geçene kadar kapıyı ben tutarım."],
		]},
	],
	"son2": [
		{"resim": "gemi_patlama", "kaydir": Vector2(0, 0), "satirlar": [
			["", "Kovan Zihni öldüğünde, Dünya'daki bütün sporlar aynı anda kurudu."],
			["", "Uyananlar da yeniden uykuya daldı: dağın altında, suyun dibinde, eski masallarda."],
		]},
		{"resim": "son2_safak", "kaydir": Vector2(0, 0), "satirlar": [
			["ALBAY AKSOY", "Gökyüzü yanıyor... ama bu kez bizim için."],
			["KIZIL", "Eve dönelim."],
			["MAVİ", "Sınır hattı güvende. Bu sefer gerçekten."],
			["", "Karakolun duvarından iki vuruş geldi. Bu kez yüzlerce el birden karşılık verdi."],
		]},
	],
	# ------------------------------------ 12.51, 3. perde "Öteki Dünya" --
	# 2. perdenin jeneriğinden sonra; ardından 22. bölümün brifingi gelir.
	"perde3": [
		{"resim": "giris_gece", "satirlar": [
			["", "Altı ay sonra. Sınır karakolu."],
			["", "Duvardan yine iki vuruş geldi. Nöbetçi gülümseyip karşılık verdi."],
			["", "Sonra üçüncü bir vuruş duyuldu."],
		]},
		{"resim": "yedek", "satirlar": [
			["KIZIL", "Biz iki kez vururuz, cevap tek gelir. Peki üçüncüsü kimin?"],
			["DEMİR ZİHİN", "SİZİN DÜNYANIZDA YENİLDİM. ÖTEKİNDE HİÇ YENİLMEDİM."],
		]},
	],
	"brifing_22": [
		{"resim": "yarik", "satirlar": [
			["ALBAY AKSOY", "Buzul Üssü'nün üstünde gökyüzü yırtıldı. Kapıyı biz açmadık, öteki taraftan açtılar."],
			["MAVİ", "Yarığın içinde bir şehir var. Baş aşağı duruyor."],
		]},
		{"resim": "karargah", "satirlar": [
			["ALBAY AKSOY", "İçinden makineler çıkıyor. Bir de uyuyor olması gereken eski bir tanıdık: Tepegöz."],
			["KIZIL", "Onu biz uyutmuştuk."],
			["ALBAY AKSOY", "Bizimkini uyuttunuz. Bu, öteki Dünya'nınki. Köprü çökmeden yarığa ulaşın."],
		]},
	],
	"brifing_23": [
		{"resim": "ters_sehir", "satirlar": [
			["MAVİ", "Burası Neon Şehir. Ama sokaklar ayna gibi ters, tabelalar tersinden yazılı."],
			["KIZIL", "Karakolun olduğu tepede bir kule var. Tepesinde Demir Zihin'in yüzü."],
		]},
		{"resim": "parazit", "satirlar": [
			["BİLİNMEYEN SİNYAL", "...iki vuruşu duyan var mı? Kapılar şalterle açılır. Kırmızı ışığı ara..."],
			["ALBAY AKSOY", "Sesi biz de alıyoruz. Bu kez sahte değil. Kaynağı şehrin öbür ucunda."],
		]},
	],
	"brifing_24": [
		{"resim": "tren_firtina", "satirlar": [
			["ALBAY AKSOY", "Ses hareket hâlindeki bir trenden geliyor. Zihin, şehrin insanlarını o trenle bir kuyuya taşıyor."],
			["MAVİ", "Fırtına rayların tam üstünde. Yıldırım düşmeden önce zemin parlıyor, gördün mü?"],
			["KIZIL", "Gördüm. Parladığı yerde durmuyoruz."],
		]},
	],
	# ara sahne: trenden sonra (Main, "sonra_N")
	"sonra_24": [
		{"resim": "nobetci", "satirlar": [
			["NÖBETÇİ", "Otuz yıldır o duvara vuruyorum. İlk kez biri kapıdan geçti."],
			["KIZIL", "Sesini tanıyorum."],
			["NÖBETÇİ", "Tanırsın. Bu Dünya'da ben de senin yerindeydim."],
			["MAVİ", "Ya ben? Ben neredeyim burada?"],
			["NÖBETÇİ", "...Kapıyı sen tuttun. Ben geçebileyim diye."],
		]},
		{"resim": "cekirdek_salonu", "satirlar": [
			["NÖBETÇİ", "Sizin Demir Zihin'iniz bir yankıydı. Planlarını buzun altına bu taraftan bıraktılar. Aslı burada: İlk Zihin."],
			["NÖBETÇİ", "Bizim masallarımızı kimse uyutmadı. Hepsine o hükmediyor."],
		]},
	],
	"brifing_25": [
		{"resim": "asili_adalar", "satirlar": [
			["ALBAY AKSOY", "Kadim Kalıntı'daki taşı hatırlayın: üç halka. Üçüncüsü bütün kapıları kapatıyor."],
			["MAVİ", "Kalıntı burada da var. Ama havada asılı duruyor. Yarık yerçekimini koparmış."],
			["NÖBETÇİ", "Zıplamadan önce rüzgârı dinleyin. Arçura'nın ormanı kalmadı, geriye öfkesi kaldı."],
		]},
	],
	"brifing_26": [
		{"resim": "kuyu", "satirlar": [
			["KIZIL", "Üçüncü halka bizde. Nereye götürüyoruz?"],
			["NÖBETÇİ", "Her şeyin başladığı yere. Karakolun altında bir kuyu var, dibinde İlk Zihin."],
			["NÖBETÇİ", "Aşağıda ışık yok. Fenerinizi yakın ama unutmayın: ışığı gören size gelir."],
			["MAVİ", "Fenerim hazır. Sen önden git."],
		]},
	],
	# ara sahne: kuyunun dibi
	"sonra_26": [
		{"resim": "uyuyanlar", "satirlar": [
			["KIZIL", "Kapsüllerin içinde insanlar var. Binlercesi. Hepsi yaşıyor."],
			["DEMİR ZİHİN", "ONLARI ÖLDÜRMEDİM. UYUTTUM. RÜYALARINI KULLANIYORUM."],
			["DEMİR ZİHİN", "MASALLARINIZI DA O RÜYALARDAN ÖĞRENDİM."],
			["KIZIL", "Telsizi aç. Hepsi duysun. İki vuruş."],
		]},
	],
	"brifing_27": [
		{"resim": "cekirdek_salonu", "satirlar": [
			["ALBAY AKSOY", "Bu son kapı. İlk Zihin susunca yarık içeriden kapatılacak. Biri arkada kalmak zorunda."],
			["NÖBETÇİ", "O kararı otuz yıl önce verdim."],
			["DEMİR ZİHİN", "BENİ SİZ YAPTINIZ. KAPIYI DA SİZ AÇTINIZ. BEN YALNIZCA BEKLEDİM."],
			["KIZIL", "Ateş Hattı. Son nöbet."],
		]},
	],
	"son3": [
		{"resim": "yarik_kapanis", "satirlar": [
			["", "İlk Zihin sustuğunda kuyudaki bütün kapsüller aynı anda açıldı."],
			["", "Uyanmış masallar yerlerine döndü: dağa, suya, ormana. Bu kez iki Dünya'da birden."],
		]},
		{"resim": "nobetci", "satirlar": [
			["NÖBETÇİ", "Üçüncü halka yerine oturdu. Yarık kapanıyor, gidin artık."],
			["MAVİ", "Bizimle gelebilirsin."],
			["NÖBETÇİ", "Arkamda bir Dünya dolusu insan uyandı. Birinin onlara olanları anlatması gerek."],
		]},
		{"resim": "son_safak", "satirlar": [
			["ALBAY AKSOY", "Yarık kapandı. Gökyüzü yeniden tek parça."],
			["", "O gece karakolun duvarından iki vuruş geldi. Nöbetteki asker tek vuruşla karşılık verdi."],
			["", "Nöbet devralındı."],
		]},
	],

}


## The scene shown before level n (the prologue before level 1).
static func brifing(n: int) -> Array:
	return SAHNE.get("brifing_%d" % n, [])


## Bölümün perdesi: 1, 2, 3.
static func perde(n: int) -> int:
	return 1 if n < PERDE_BAS[1] else (2 if n < PERDE_BAS[2] else 3)


static func perde_bas(p: int) -> int:
	return PERDE_BAS[p - 1]


static func perde_son(p: int) -> int:
	return PERDE_BAS[p] - 1 if p < PERDE_BAS.size() else SON


static func bolum_adi(n: int) -> String:
	return BOLUM[n][0] if BOLUM.has(n) else "BÖLÜM %d" % n


static func gorev(n: int) -> String:
	return BOLUM[n][1] if BOLUM.has(n) else ""
