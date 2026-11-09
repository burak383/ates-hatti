## v5.5 başarımların tanımları ve hangi olayın neyi açtığı. Skor.olay()
## buraya sorar. Yeni bir başarım: TANIM'a ekle, kontrol()'de koşulunu yaz.
##
## Olaylar (veri):
##   dusman    -                  bir düşman yok edildi
##   sandik    -                  bir ikmal sandığı kırıldı
##   silah     silah no           bir silah alındı
##   seviye    seviye             silah güçlendi
##   zincir    sıçrama sayısı     zincir şimşek bir atışta bu kadar sıçradı
##   bolum     {n, ist, derece, iki, zorluk, nehir, patron_hasarsiz, puan}
##   oyun_sonu {puan, bolum, final, devamsiz, iki}
##   siralama  sıra (1..10)
class_name Basarimlar
extends RefCounted

## id -> {ad, aciklama, simge}; sırası menüdeki sırası
const TANIM := {
	"ilk_kan": {"ad": "İLK KURŞUN", "aciklama": "İlk düşmanını yok et.", "simge": "normal"},
	"yuz_dusman": {"ad": "AVCI", "aciklama": "Toplam 100 düşman yok et.", "simge": "hizli"},
	"bin_dusman": {"ad": "TEK KİŞİLİK ORDU", "aciklama": "Toplam 1000 düşman yok et.", "simge": "yayilim"},
	"ilk_bolum": {"ad": "SINIR GERİ ALINDI", "aciklama": "İlk bölümü bitir.", "simge": "kalkan"},
	"nehir": {"ad": "NEHİR KAPTANI", "aciklama": "Nehir Geçidi'ni bitir.", "simge": "dron"},
	"kuru_ayak": {"ad": "KURU AYAK", "aciklama": "Nehir Geçidi'ni suya hiç düşmeden bitir.", "simge": "kalkan"},
	"asama1": {"ad": "DEMİR ZİHİN SUSTU", "aciklama": "11. bölümü bitir: 1. aşama tamam.", "simge": "lazer"},
	"asama2": {"ad": "KOVANIN SONU", "aciklama": "21. bölümü bitir: oyunu tamamla.", "simge": "sahin"},
	"devamsiz": {"ad": "TEK SOLUKTA", "aciklama": "Oyunu hiç DEVAM kullanmadan bitir.", "simge": "sahin"},
	"hasarsiz": {"ad": "DOKUNULMAZ", "aciklama": "Bir bölümü hiç vurulmadan bitir.", "simge": "kalkan"},
	"patron_hasarsiz": {"ad": "SOĞUKKANLI", "aciklama": "Bir patronu hiç vurulmadan yen.", "simge": "roket"},
	"ilk_s": {"ad": "S DERECE", "aciklama": "Bir bölümü S derecesiyle bitir.", "simge": "sahin"},
	"bes_s": {"ad": "SEÇKİN BİRLİK", "aciklama": "5 farklı bölümde S derecesi al.", "simge": "sahin"},
	"hepsi_s": {"ad": "EFSANE", "aciklama": "Bütün bölümlerde S derecesi al.", "simge": "sahin"},
	"hizli": {"ad": "YILDIRIM HAREKÂTI", "aciklama": "Bir bölümü hedef sürenin yarısında bitir.", "simge": "simsek"},
	"keskin": {"ad": "KESKİN NİŞANCI", "aciklama": "Bir bölümü %90 isabetle bitir.", "simge": "lazer"},
	"seviye3": {"ad": "TAM GÜÇ", "aciklama": "Bir silahı 3. seviyeye çıkar.", "simge": "roket"},
	"cephanelik": {"ad": "CEPHANELİK", "aciklama": "Her silahı en az bir kez al.", "simge": "gudumlu"},
	"zincir5": {"ad": "FIRTINA", "aciklama": "Tek şimşekle 5 düşmana sıçra.", "simge": "simsek"},
	"sandik": {"ad": "İKMALCİ", "aciklama": "50 ikmal sandığı kır.", "simge": "sekme"},
	"ikili": {"ad": "OMUZ OMUZA", "aciklama": "İki oyunculu bir bölüm bitir.", "simge": "dron"},
	"zor": {"ad": "ZOR YOLDAN", "aciklama": "ZOR zorlukta bir bölüm bitir.", "simge": "alev"},
	"puan100k": {"ad": "YÜZ BİN", "aciklama": "Bir oyunda 100.000 puan topla.", "simge": "hizli_ates"},
	"puan500k": {"ad": "YARIM MİLYON", "aciklama": "Bir oyunda 500.000 puan topla.", "simge": "hizli_ates"},
	"zirve": {"ad": "ZİRVEDE", "aciklama": "En iyiler listesinde 1. ol.", "simge": "sahin"},
}

const SILAH_SAYISI := 8              # normal hariç: H Y L A G R Z B
const BOLUM_SAYISI := 21


static func kontrol(s, ad: String, veri) -> Array:
	var ac: Array = []
	match ad:
		"dusman":
			var n: int = s._say("dusman")
			if n >= 1:
				ac.append("ilk_kan")
			if n >= 100:
				ac.append("yuz_dusman")
			if n >= 1000:
				ac.append("bin_dusman")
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
		"seviye":
			if int(veri) >= 3:
				ac.append("seviye3")
		"zincir":
			if int(veri) >= 5:
				ac.append("zincir5")
		"siralama":
			if int(veri) == 1:
				ac.append("zirve")
		"bolum":
			var v: Dictionary = veri
			var n: int = int(v.get("n", 0))
			var ist: Dictionary = v.get("ist", {})
			ac.append("ilk_bolum")
			if n == 8:
				ac.append("nehir")
				if int(v.get("nehir", 1)) == 0:
					ac.append("kuru_ayak")
			if n == 11:
				ac.append("asama1")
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
			if v.get("derece", "") == "S":
				ac.append("ilk_s")
				var sler: Array = s.sayac.get("s_bolumler", [])
				if not n in sler:
					sler.append(n)
					s.sayac["s_bolumler"] = sler
				if sler.size() >= 5:
					ac.append("bes_s")
				if sler.size() >= BOLUM_SAYISI:
					ac.append("hepsi_s")
			ac += _puan(int(v.get("puan", 0)))
		"oyun_sonu":
			var v: Dictionary = veri
			if v.get("final", false):
				ac.append("asama2")
				if v.get("devamsiz", false):
					ac.append("devamsiz")
			ac += _puan(int(v.get("puan", 0)))
	return ac


static func _puan(p: int) -> Array:
	var ac: Array = []
	if p >= 100000:
		ac.append("puan100k")
	if p >= 500000:
		ac.append("puan500k")
	return ac
