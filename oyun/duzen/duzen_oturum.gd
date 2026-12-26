## 12.52: düzenleyici ile oyun arasındaki bağ. Main'in `duzen` alanında durur: açık bölüm, geri alma geçmişi ve görünüm yeri
## deneme oyunu boyunca burada kalır. Oyuncu bölümleri puan, kredi, rekor ve başarım vermez (Skor.etkin kapalı, dunya.meydan dolu).
class_name DuzenOturum
extends RefCounted

var ana
var sayfa := "liste"
var veri: DuzenVeri               # düzenlenen bölüm
var no := 0                       # depodaki yeri (0: yok)
var kirli := false                # son kayıttan beri değişti
var donus := "liste"              # AD ve PAYLAŞ sayfalarından dönülecek yer
var secili := 0                   # listede seçili satır
# haritadaki yer ve araçlar
var kam := Vector2.ZERO           # görünen alanın sol üstü (dünya)
var yakin := 1.0
var sekme := 0
var oge := "#"
var arac := "ciz"
var kaydirma := 0.0               # palet
# oyun
var oynanan: DuzenVeri
var deneme := false               # düzenleyiciden denendi: duraklatmak geri getirir
var tam := false                  # başlangıçtan oynanıyor
var sonuc := {}
var mesaj := ""                   # düzenleyici açılınca gösterilecek kısa yazı
var _bas := Vector2i(-1, -1)
var _devam := {}
var _skor := true
var _bitiyor := false


## Deneme oyununda DURAKLAT düzenleyiciye döndürür.
class Bekci extends Node:
	func _physics_process(_dt: float) -> void:
		var d = get_parent()
		if d.duraklatildi and not d.tamam:
			d.mola_bitir("menu")


static func ac(main) -> void:
	if main.duzen == null:
		main.duzen = DuzenOturum.new()
		main.duzen.ana = main
	main.duzen.sayfa = "liste"
	await main._karart()
	main.duzen.ekran()


func ekran() -> void:
	ana._clear_screen()
	var e := Duzenleyici.new()
	e.o = self
	ana.screen = e
	ana.add_child(e)
	ana.perde.ac()
	Ses.song("baslik")


## Bölümü oynatır. `bas`: bu hücreden başla (yoksa bölümün başından).
func oyna(v: DuzenVeri, deniyor: bool, bas := Vector2i(-1, -1)) -> void:
	oynanan = v
	deneme = deniyor
	tam = bas.x < 0
	_bas = bas
	_devam = {}
	_baslat()


func tekrar() -> void:      # canı biten, son kontrol noktasından sürdürür
	_baslat()


func _baslat() -> void:
	await ana._karart()
	Skor.kapanista_kaydet()
	_skor = Skor.etkin
	Skor.etkin = false
	Ayar.zorluk_kayit = Ayar.zorluk
	Ayar.zorluk = oynanan.ayar.zorluk
	ana.oyun_modu = "duzen"
	ana.carry = {}
	ana.resume = _devam
	_bitiyor = false
	ana._start_level()


## Main._make_level
func sahne() -> Node2D:
	return oynanan.sahne(_bas)


## Main._yeni_motor: kurulmadan önce. `meydan` dolu olunca bölüme özgü ekler (parça, araç, takip, düşen kredi) konmaz.
func hazirla(d) -> void:
	d.bolum_no = DuzenListe.TEMA[oynanan.ayar.tema][1]
	d.meydan = {"id": "duzen", "ad": oynanan.ad, "hedef": "son", "bas": 0, "sure": [0, 0, 1 << 30]}
	Magaza.etkin = false
	if deneme:
		d.add_child(Bekci.new())


## Main._on_finished
func bitti(s: String) -> void:
	if _bitiyor:
		return
	_bitiyor = true
	var d = ana.dunya
	sonuc = {"tamam": s == "clear", "kare": d.frame, "puan": d.puan, "vurulma": d.vurulma}
	_devam = ana.resume if s == "game_over" else {}
	if s != "menu":
		var kat := CanvasLayer.new()
		kat.layer = 20
		d.add_child(kat)
		ana._text(kat, "BÖLÜM TAMAM!" if sonuc.tamam else "OYUN BİTTİ", Vector2(213, 84), Color("8cf0a0") if sonuc.tamam else Color("ff6a5a"), true)
		await ana._wait_frames(100)
		await ana._karart()
	var ilk: bool = sonuc.tamam and tam and no > 0 and veri == oynanan and not d.god_mode and not DuzenDepo.bitti_mi(no, veri)
	_birak()
	if ilk:
		DuzenDepo.bitirildi(no, veri)
		Skor.olay("duzen_yap")
	if deneme:
		sayfa = "harita"
		mesaj = "ARTIK PAYLAŞABİLİRSİN" if ilk else ("BÖLÜM TAMAM  %s" % Meydan.sure_yazi(sonuc.kare) if sonuc.tamam else ("CANIN BİTTİ" if s == "game_over" else ""))
	else:
		sayfa = "liste" if s == "menu" else "sonuc"
	ekran()


func _birak() -> void:
	ana._bolumu_kapat()
	Ayar.zorluk = Ayar.zorluk_kayit
	Ayar.zorluk_kayit = -1
	Skor.etkin = _skor
	ana.oyun_modu = "hikaye"
	ana.resume = {}
	ana.carry = {}

func menuye() -> void:
	ana._show_title("modlar")
