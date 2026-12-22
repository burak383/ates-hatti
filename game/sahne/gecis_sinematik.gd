## v5.33: bölüm geçişi sinematiği (eski ZaferEkrani + HaritaEkrani yerine).
##
## Komando(lar) helikoptere biner ve kalkar (2. perdeden yörünge bölümlerine
## mekikle), araç taktik haritanın üstünden önceki bölümün yerinden sonrakine
## uçar: harita kayar / yakınlaşır, altında paralaks bulutlar, arkasında uçuş
## yolu çizgisi uzar. Uçuşun sağındaki karne paneli sayarak dolar (puan, süre,
## öldürülen, isabet, hasar, ölüm, derece, kredi, rozetler; 2 oyuncuda iki
## sütun). Hedefe yaklaşınca bölümün adı ve görevi yazılır, ipten inilir.
##
## Zaman çizelgesi (60 kare/sn, normal hız ~16 sn):
##   0-150    yerde: komandolar koşup biner, pervane hızlanır, toz
##   150-262  kalkış: zemin aşağı kayar, bulut örtüsü, harita belirir
##   262-742  uçuş (karne paneli 280'den itibaren sayar)
##   700-770  bölüm adı + görev yazılır
##   770-850  ip sarkar, komandolar kayarak iner; 850+ araç ayrılır
##   960      kendiliğinden biter
## ZIPLA / ATEŞ / START: ilk saniyeden sonra bir basış 3 kat hızlandırır, ikinci
## basış atlar. Işık hassasiyeti (Erisim): bulut örtüsü kısık, nabızlar yavaş.
## `hedef` 0 ise (son bölüm) mekik Dünya'ya döner. Sinyal: `bitti`.
##
## v5.34: kamyon ve tekne gerçek kasalı. Kamyon: arka kapak iner, komando koşup atlar, kapağa basıp
## kasaya çıkar ve yan kapağın ARKASINDA çömelir (z sırası: kasa içi < arka kapak < komando < yan
## kapak); hedefte kalkıp kapaktan iner. Tekne: aynı, küpeşte ön katmandır. Harita uçuşunda komando
## aracın ölçeğinde, oturmuş, araçla sallanır. Zamanlar _zamanlari_hesapla()'da.
class_name GecisSinematik
extends Node2D

signal bitti

## v5.42: kullanıcının geçiş araçları sayfası (helikopter2 6 kare, mekik2 4, kamyon2 + kamyon2_on +
## kamyon2_kapak, tekne2 4 kare + tekne2_on). `true` yapılırsa eski çizimler ve eski ayarlar geri gelir.
const ESKI_GECIS := false
## v5.49: kullanıcının yeni araç sayfaları (araclar/grafik/v548/arac.py -> *3.png: kamyon 4 kare + yan panel ön katmanı
## (kasa kapaksız: komandolar yerden kasaya atlar), helikopter 4 kare (ip çizimde yok, kodda), tekne 4 kare + gövde şeridi,
## mekik 4 kare). `true` yapılırsa v5.42 araçları ve ayarları (AYARLAR_YENI) geri gelir.
const ESKI_ARAC_V549 := false
const ESKI_V542 := ESKI_GECIS or ESKI_ARAC_V549
## v5.50: kullanıcının yeni açılış arka planları (araç / bölüme göre; araclar/grafik/v548/gecis_arka.py ->
## assets/gecis/arka_*.png), metal karne çerçevesi (panel_v550.png) ve derece madalyaları (madalya_S/A/B/C.png).
## `true` yapılırsa eski gün batımı gökyüzü + düz karne kutusu + harf derecesi geri gelir.
const ESKI_GECIS_V550 := false
const ARKA_KARAKOL := "res://assets/gecis/arka_karakol.png"
const ARKA_HELIPAD := "res://assets/gecis/arka_helipad.png"
const ARKA_NEHIR := "res://assets/gecis/arka_nehir.png"
const ARKA_BUZUL := "res://assets/gecis/arka_buzul.png"
const ARKA_FIRLATMA := "res://assets/gecis/arka_firlatma.png"
const PANEL_YOL := "res://assets/gecis/panel_v550.png"
const PANEL_YER := Vector2(240.0, 4.0)       # çerçevenin sol üstü (186x233; iç alan x 256-408, y 40-220)
const ETK_X := 246.0 if ESKI_GECIS_V550 else 259.0           # karne etiketlerinin x'i
const DEGER_SAG := 412.0 if ESKI_GECIS_V550 else 405.0       # değerlerin sağ kenarı
const SATIR_ADIM := 12.0
const SATIR_Y0 := 20.0 if ESKI_GECIS_V550 else 40.0
const MADALYA_X := 360.0 if ESKI_GECIS_V550 else 345.0       # derece (harf / madalya) merkezi
const HELI_YOL := "res://assets/gecis/helikopter.png" if ESKI_GECIS else ("res://assets/gecis/helikopter2.png" if ESKI_ARAC_V549 else "res://assets/gecis/helikopter3.png")
const MEKIK_YOL := "res://assets/gecis/mekik.png" if ESKI_GECIS else ("res://assets/gecis/mekik2.png" if ESKI_ARAC_V549 else "res://assets/gecis/mekik3.png")
const HELI_N := 6 if ESKI_V542 else 4
const MEKIK_N := 3 if ESKI_GECIS else 4
const MEKIK_BOSTA := 0 if ESKI_V542 else 3      # yerde beklerken kare (yeni sayfada 3. kare en küçük alev)
## ip çıkışı (kare merkezine göre, kapı eşiği), yerde heli yüksekliği, mekik yer / motor ofsetleri
const IP_ORJ := Vector2(0.0, 12.0) if ESKI_V542 else Vector2(9.0, 4.5)
const HELI_YER := 60.0 + 2.0 * IP_ORJ.y
const MEKIK_YER_Y := 21.0 if ESKI_V542 else 43.0
const MEKIK_MOTOR := Vector2(-60.0, 12.0) if ESKI_V542 else Vector2(-54.0, 2.0)
const TEKNE_N := 1 if ESKI_GECIS else 4
const ATLA_SON := 60            # ilk bu kadar karede atlanamaz
const T_BINIS := 20
const T_KALK := 150
const T_UCUS := 262
const T_PANEL := 280
const T_YAZI := 700
const T_VAR := 742
const T_IP := 770
const T_AYRIL := 850
const T_BIT := 960
const ZEMIN := 198.0            # yerdeki ayak çizgisi
const HX := 118.0               # uçuşta aracın ekran x'i
const HY := 94.0                # aracın ekran y'si (merkez)
const GY := 136.0               # aracın altındaki yer noktası (harita)
const PX := 238.0               # panelin sol kenarı
const PW := 182.0
const YORUNGE := [10, 20, 21]   # bu bölümlere mekikle gidilir (2. perdeden: 20, 21)

var input_source: Callable
var bolum := 1                 # biten bölüm
var hedef := 2                 # gidilecek bölüm (0: son bölüm, Dünya'ya dönüş)
var ist := {}                  # Dunya.istatistik()
var toplam := 0                # şimdiye kadarki toplam puan
var karakter := 1
var iki := false               # 2 oyuncu
var kredi := 0                 # bu bölümden kazanılan kredi
var rozetler: Array = []       # [{"tur": "rekor"|"derece"|"madalya"|"basarim", "ad": String}]
var ses_calsin := true
var telsiz: Array = []         # v5.44: çıkış telsiz satırları (TelsizKutusu.bolum_satirlari); boşsa kutu yok
var _telsiz_k: TelsizKutusu

var _t := 0
var _hiz := 1
var _onceki := 0
var _bitti := false
var _arac := "heli"
var _perde2 := false
var _yeni := false              # v5.46: 1. perde haritası (bölüm 1-11'e giden geçişler)
var _a := Vector2.ZERO          # çıkış yeri (harita pikseli)
var _b := Vector2.ZERO          # varış yeri
var _zmid := 2.6
var _z := 3.6
var _p := Vector2.ZERO          # aracın altındaki harita noktası
var _yon := 1.0                 # aracın baktığı yön (1 sağ, -1 sol)
var _rotor := 0.0
var _satirlar: Array = []       # panel satırları
var _derece_t := -1
var _arka_tex: Texture2D        # v5.50: açılış arka planı (null: eski gökyüzü)
var _gok_serit: ImageTexture
var _arka_ust := Color.BLACK    # kalkışta üstte açılan boşluğun rengi
var _panel_tex: Texture2D
var _madalya: Sprite2D
var _harf := "C"
var _bonus := 0
var _rozet_t0 := 0
var _parcalar: Array = []       # toz / duman: [pos, vel, ömür, azami, yarıçap, renk]
var _bulutlar: Array = []       # [x, y, w, h, derinlik]
var _zemin: Arka
var _rota: Arka
var _bulut_arka: Arka
var _ip: Arka
var _bulut_on: Arka
var _cerceve: Arka
var _harita: Node2D
var _arac_s: Sprite2D
var _askerler: Array = []       # [Sprite2D, kapi_gecikmesi]
var _ust: Yazi
var _ad: Yazi
var _bolum_no: Yazi
var _gorev: Yazi
var _ipucu: Yazi
var _derece_y: Yazi
var _hasarsiz_y: Yazi
var _rutbe_y: Yazi
var _toplam_y: Yazi
var _basliklar: Array = []
var _arac_konum := Vector2.ZERO
var _hd_govde: Node2D
var _hd_doku: Texture2D
## v12.14: HD kamyon (assets/hd/kamyon_hd.png, kamyon_on_hd.png): kamyon3 düzeninin 4 kat çözünürlüklü karşılığı.
const KAMYON_HD_KAT := 8.0
var _hd_on: Node2D
var _hd_on_doku: Texture2D

func _hd_gecis_ciz() -> void:
	var c := _hd_govde
	match _arac:
		"heli":
			c.draw_texture_rect_region(_hd_doku, Rect2(-37,-18,78,36), Rect2(10,1414,1070,492))
			var r := 14.0 + absf(cos(_rotor*0.8))*26.0
			c.draw_line(Vector2(13-r,-18),Vector2(13+r,-18),Color("bbcfd6"),1.2)
		"mekik":
			c.draw_texture_rect_region(_hd_doku, Rect2(-51,-31,102,60), Rect2(2092,1378,966,578))
		"tekne":
			c.draw_texture_rect_region(_hd_doku, Rect2(-88,-12,176,36), Rect2(24,296,1150,232))
		"kamyon":
			_kamyon_karesi(c, _hd_doku, _arac_s)


func _hd_on_ciz() -> void:
	_kamyon_karesi(_hd_on, _hd_on_doku, _on_s)


# Eski şeridin karesiyle aynı yer ve boy; doku 4 kat çözünürlüklü.
func _kamyon_karesi(c: Node2D, doku: Texture2D, s: Sprite2D) -> void:
	var w := doku.get_width() / KAMYON_HD_KAT / s.hframes
	var h := doku.get_height() / KAMYON_HD_KAT
	var k := KAMYON_HD_KAT
	c.draw_texture_rect_region(doku, Rect2(-w / 2.0, -h / 2.0, w, h), Rect2(s.frame * w * k, 0, w * k, h * k))

var _arac_olcek := 1.0
var _arac_aci := 0.0
var _arac_gorunur := true
var _zy := ZEMIN                # bu aracın yer çizgisi
var _teker := 0.0               # tekerlek evresi
var _vel := 0.0                 # aracın ekrandaki hızı (px/kare)
var _dp_ekran := Vector2.ZERO   # bu karede haritanın ekran kayması (parçacıklar yere yapışık kalsın)
var _ip_ust := Vector2.ZERO     # ipin üst ucu (ekran)
var _ip_alt := 0.0              # ipin alt ucunun y'si
var _ip_sall := 0.0             # ipin sallanma genliği
var _ip_acik := false
var _arac_x_onceki := 0.0
var _kapak_s: Sprite2D          # v5.34: kamyonun arka kapağı
var _on_s: Sprite2D             # v5.34: yan kapak / küpeşte (komandoların önünde)
var _bz: Array = []             # biniş zamanları (komando başına): [atlama, iniş, ezilme sonu, koltuğa vardı, oturdu]
var _iz: Array = []             # iniş zamanları: [kalkma, ayakta, kıça vardı, atlama sonu, ezilme sonu, yürüyüş sonu]
var _t_gidis := 150             # yerde araç hızlanıp gider
var _t_kapak_yer := 150         # yerde arka kapak kalkmaya başlar
var _t_kapak_harita := 850      # hedefte arka kapak kalkmaya başlar
var _t_ayril := 860             # hedefte araç ayrılır


## Bölüm -> o bölümden ayrılırken kullanılan araç ("kamyon": kara, "tekne": su,
## "heli": havada asılı helikopter + ip, "mekik": uzay). Yörünge bölümlerine
## (10, 20, 21) ve son bölümden sonra (hedef 0) mekik, tablodan bağımsız kullanılır.
const ARAC_TABLO := {1: "kamyon", 2: "kamyon", 3: "heli", 4: "kamyon", 5: "kamyon", 6: "kamyon",
	7: "tekne", 8: "tekne", 9: "heli", 10: "mekik", 11: "heli",
	12: "kamyon", 13: "kamyon", 14: "tekne", 15: "tekne", 16: "heli", 17: "kamyon",
	18: "heli", 19: "mekik", 20: "mekik", 21: "mekik"}
const KAMYON_YOL := "res://assets/gecis/kamyon.png" if ESKI_GECIS else ("res://assets/gecis/kamyon2.png" if ESKI_ARAC_V549 else "res://assets/gecis/kamyon3.png")
const TEKNE_YOL := "res://assets/v53/tekne.png" if ESKI_GECIS else ("res://assets/gecis/tekne2.png" if ESKI_ARAC_V549 else "res://assets/gecis/tekne3.png")
const KAMYON_N := 4
const ON_N := 1 if ESKI_V542 else 4       # ön katman sayfasının kare sayısı (v5.49: ana sayfayla aynı hücre, kare kare)
const KAMYON_ON_YOL := "res://assets/gecis/kamyon_on.png" if ESKI_GECIS else ("res://assets/gecis/kamyon2_on.png" if ESKI_ARAC_V549 else "res://assets/gecis/kamyon3_on.png")       # v5.34: yan kapak / korkuluk (ön katman)
const KAMYON_KAPAK_YOL := "res://assets/gecis/kamyon_kapak.png" if ESKI_GECIS else "res://assets/gecis/kamyon2_kapak.png" # v5.34: arka kapak (5 kare)
const TEKNE_ON_YOL := "res://assets/gecis/tekne_on.png" if ESKI_GECIS else ("res://assets/gecis/tekne2_on.png" if ESKI_ARAC_V549 else "res://assets/gecis/tekne3_on.png")         # v5.34: küpeşte (ön katman)
## Araç başına sayılar (v5.34: kamyon / tekne gerçek kasalı, komandolar İÇİNE biner):
##   zy yerdeki zemin çizgisi, y0 yerdeki merkez y'si, yucus uçuştaki merkez y'si, olcek_u uçuş ölçeği,
##   ayak ayakta komandonun kasa zeminindeki ayak çizgisi (merkeze göre), coke oturunca ayağın batma payı,
##   yuk koltukların x'i (merkeze göre; [0] ön koltuk, [1] arka koltuk), arka aracın arka kenarı,
##   kapak arka kapak var mı (kamyon) + hinge menteşe, kapak_boy / kapak_aci iniş eğimi (derece, y aşağı),
##   inis (kapaksızsa) komandonun atlayıp indiği güverte noktası, kuyruk (kapaksızsa) inerken çıktığı kıç noktası,
##   on_rel ön katmanın (yan kapak / küpeşte) merkezinin araç merkezine göre yeri, gelis durma karesi,
##   tj her komandonun atlayış karesi, ivme gidişte hızlanma, ivme_h haritadan ayrılırken hızlanma,
##   toz toz / köpük çıkış noktası (merkeze göre), kapak_ofs kapak hücresinin merkezinin menteşeye göre yeri.
static var AYARLAR: Dictionary = AYARLAR_ESKI if ESKI_GECIS else (AYARLAR_YENI if ESKI_ARAC_V549 else AYARLAR_V549)
const AYARLAR_ESKI := {
	"kamyon": {"zy": 198.0, "y0": 198.0 - 32.0, "yucus": 136.0 - 32.0 * 0.55, "olcek_u": 0.55, "ayak": 10.0, "coke": 2.0,
		"yuk": [-4.0, -36.0], "arka": -56.0, "kapak": true, "hinge": Vector2(-54.0, 10.0), "kapak_boy": 20.0,
		"kapak_aci": -30.0, "kapak_ofs": Vector2(-14.0, -5.0), "on_rel": Vector2(-18.0, 2.0), "gelis": 70,
		"tj": [84, 102], "ivme": 0.1, "ivme_h": 0.09, "toz": Vector2(-48.0, 30.0)},
	"tekne": {"zy": 180.0, "y0": 180.0 + 14.0, "yucus": 136.0 - 4.0, "olcek_u": 0.5, "ayak": -10.0, "coke": 2.0,
		"yuk": [-20.0, -42.0], "arka": -76.0, "kapak": false, "inis": Vector2(-62.0, -10.0), "kuyruk": Vector2(-68.0, -10.0),
		"on_rel": Vector2(-35.0, -15.0), "gelis": 90, "tj": [92, 106], "ivme": 0.06, "ivme_h": 0.045,
		"toz": Vector2(-72.0, 14.0)},
}
## v5.42: yeni araç çizimlerine göre ölçülmüş ayarlar (nesneler.py ölçümleri; kare merkezine göre px):
##   kamyon: kasa zemini (turuncu şerit üstü) merkezden +6, arka kenar -55; korkuluk katmanı (67x21)
##   tekne: omurga (su çizgisi) merkezden +20, güverte +2, kıç -66; küpeşte katmanı kıç güvertede.
const AYARLAR_YENI := {
	"kamyon": {"zy": 198.0, "y0": 198.0 - 32.0, "yucus": 136.0 - 32.0 * 0.55, "olcek_u": 0.55, "ayak": 6.0, "coke": 2.0,
		"yuk": [-4.0, -36.0], "arka": -57.0, "kapak": true, "hinge": Vector2(-55.0, 6.0), "kapak_boy": 20.0,
		"kapak_aci": -30.0, "kapak_ofs": Vector2(-14.0, -5.0), "on_rel": Vector2(-21.5, -0.5), "gelis": 70,
		"tj": [84, 102], "ivme": 0.1, "ivme_h": 0.09, "toz": Vector2(-48.0, 30.0)},
	"tekne": {"zy": 180.0, "y0": 180.0 + 14.0, "yucus": 136.0 - 4.0, "olcek_u": 0.5, "ayak": 2.0, "coke": 2.0,
		"yuk": [-20.0, -42.0], "arka": -70.0, "kapak": false, "inis": Vector2(-60.0, 2.0), "kuyruk": Vector2(-66.0, 2.0),
		"on_rel": Vector2(-27.5, -0.5), "gelis": 90, "tj": [92, 106], "ivme": 0.06, "ivme_h": 0.045,
		"toz": Vector2(-68.0, 18.0)},
}
## v5.49: arac.py ölçümleri (hücre merkezine göre px). Kamyon kasası kapaksız: komando yerden arka kenara atlar (hop = sıçrama
## yüksekliği). kamyon: tekerlek altı +32, kasa arka kenarı -67, panel -16..+5.5 (ön katman, hücre ile aynı boyut -> on_rel 0);
## tekne: gövde güverte çizgisi +4.5 (sol) .. +1.6 (baş), gövde altı +17, kıç -88. Koltuklar mürettebatın üstünde.
const AYARLAR_V549 := {
	"kamyon": {"zy": 198.0, "y0": 198.0 - 32.0, "yucus": 136.0 - 32.0 * 0.55, "olcek_u": 0.55, "ayak": -14.0, "coke": 2.0,
		"yuk": [-22.0, -48.0], "arka": -67.0, "kapak": false, "inis": Vector2(-58.0, 2.0), "kuyruk": Vector2(-62.0, 2.0),
		"on_rel": Vector2.ZERO, "gelis": 70, "tj": [84, 102], "ivme": 0.1, "ivme_h": 0.09, "toz": Vector2(-62.0, 30.0), "hop": 24.0},
	"tekne": {"zy": 180.0, "y0": 180.0 - 4.0, "yucus": 126.0, "olcek_u": 0.5, "ayak": 6.0, "coke": 2.0,
		"yuk": [-24.0, -46.0], "arka": -86.0, "kapak": false, "inis": Vector2(-70.0, 8.0), "kuyruk": Vector2(-76.0, 8.0),
		"on_rel": Vector2.ZERO, "gelis": 90, "tj": [92, 106], "ivme": 0.06, "ivme_h": 0.045,
		"toz": Vector2(-84.0, 22.0), "hop": 16.0},
}
const XD := 250.0           # yerde durma yeri
const GEZ_HIZ := 2.6        # kasada yürüme hızı (araç birimi / kare)
const HOP := 16             # kasaya / kapağa atlayış süresi (kare)
const HOP2 := 14            # inişte yere atlayış süresi
const KAPAK_SURE := 16      # arka kapak inip kalkma süresi
const KAPAK_N := 5          # kapak kare sayısı


## Açılış (biniş) arka planı: araca / bölüme göre. "" = eski gün batımı gökyüzü.
## Mekik: fırlatma üssü YALNIZ yerden yörüngeye kalkışta (9->10, 19->20); yörüngeden dönüş (10->11), yörünge
## bölümleri (20->21) ve Dünya'ya dönüş (21->0) eski gökyüzünde kalır (üssün sabit roketi dönüşe uymaz).
static func arka_yol(biten: int, gidilen: int) -> String:
	if ESKI_GECIS_V550:
		return ""
	match arac_sec(biten, gidilen):
		"kamyon":
			return ARKA_BUZUL if biten == 5 else ARKA_KARAKOL
		"heli":
			return ARKA_HELIPAD
		"tekne":
			return ARKA_NEHIR
		"mekik":
			if gidilen in YORUNGE and not (biten in YORUNGE):
				return ARKA_FIRLATMA
	return ""


static func arac_sec(biten: int, gidilen: int) -> String:
	if gidilen == 0 or gidilen in YORUNGE:
		return "mekik"
	return str(ARAC_TABLO.get(biten, "heli"))


## Araç kara / su aracı mı (yerde gelir, tekerle / suda gider).
func _yerli() -> bool:
	return _arac == "kamyon" or _arac == "tekne"


func _ready() -> void:
	_perde2 = bolum >= 12
	_arac = arac_sec(bolum, hedef)
	_yeni = HaritaEkrani.yeni_mu(hedef)
	var yer: Dictionary = HaritaEkrani.yer_tablosu(_yeni)
	_a = yer.get(bolum, Vector2(196, 96))
	_b = yer.get(hedef, yer.get(12, Vector2(228, 112))) if hedef > 0 else yer.get(12, Vector2(228, 112))
	var mesafe := maxf(_a.distance_to(_b), 40.0)
	_zmid = clampf(420.0 / mesafe, 1.9, 2.8)
	_p = _a
	_yon = signf(_b.x - _a.x) if absf(_b.x - _a.x) > 0.5 else 1.0
	if _yerli():
		_zy = AYARLAR[_arac].zy
	if not ESKI_GECIS_V550:
		_panel_tex = load(PANEL_YOL)
	var ayol := arka_yol(bolum, hedef)
	if Ayar.evren == 64 and _arac == "mekik" and ayol.is_empty():
		ayol = ARKA_FIRLATMA
	if ayol != "":
		_arka_tex = load(ayol)
		_arka_ust = _arka_tex.get_image().get_pixel(0, 0)
		var hd_yol := ayol.replace("res://assets/gecis/", "res://assets/hd/gecis/").replace(".png", ".jpg")
		if Ayar.evren == 64 and ResourceLoader.exists(hd_yol):
			var hd_arka := ImageTexture.create_from_image(load(hd_yol))
			hd_arka.set_size_override(Vector2i(_arka_tex.get_size()))
			_arka_tex = hd_arka
		if Ayar.evren == 64:
			var serit: Image = _arka_tex.get_image()
			if serit.is_compressed():
				serit.decompress()
			serit = serit.get_region(Rect2i(0, 0, serit.get_width(), maxi(2, serit.get_height() / 12)))
			serit.resize(7, 1, Image.INTERPOLATE_LANCZOS)
			serit.resize(426, 1, Image.INTERPOLATE_CUBIC)
			_gok_serit = ImageTexture.create_from_image(serit)
	_harf = ZaferEkrani.derece_hesap(ist)
	_bonus = int(ZaferEkrani.BONUS[_harf])
	# katmanlar (alttan üste)
	_zemin = Arka.new()
	_zemin.e = self
	_zemin.kat = 0
	if _arka_tex is ImageTexture:
		_zemin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_zemin)
	_harita = Node2D.new()
	_harita.visible = false
	var m := Sprite2D.new()
	m.centered = false
	m.texture = HaritaEkrani.doku(_yeni)
	m.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if Ayar.evren == 64 else CanvasItem.TEXTURE_FILTER_NEAREST
	m.scale = Vector2(426, 240) / m.texture.get_size()
	m.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR     # kenara yaklaşınca haritanın dışı boş kalmaz
	m.region_enabled = true
	m.region_rect = Rect2(m.texture.get_size() * -0.5, m.texture.get_size() * 2.0)
	m.position = Vector2(-213, -120)
	_harita.add_child(m)
	add_child(_harita)
	_rota = _katman(1)
	_bulut_arka = _katman(2)
	_ip = _katman(5)
	_arac_s = Sprite2D.new()
	var yollar := {"heli": HELI_YOL, "mekik": MEKIK_YOL, "kamyon": KAMYON_YOL, "tekne": TEKNE_YOL}
	var kareler := {"heli": HELI_N, "mekik": MEKIK_N, "kamyon": KAMYON_N, "tekne": TEKNE_N}
	_arac_s.texture = load(yollar[_arac])
	_arac_s.hframes = kareler[_arac]
	add_child(_arac_s)
	if _yerli():
		# v5.34: z sırası kasa içi (_arac_s) < arka kapak < komandolar < yan kapak / küpeşte
		var ay: Dictionary = AYARLAR[_arac]
		if ay.kapak:
			_kapak_s = Sprite2D.new()
			_kapak_s.texture = load(KAMYON_KAPAK_YOL)
			_kapak_s.hframes = KAPAK_N
			add_child(_kapak_s)
	_askerleri_kur()
	if _yerli():
		_on_s = Sprite2D.new()
		_on_s.texture = load(KAMYON_ON_YOL if _arac == "kamyon" else TEKNE_ON_YOL)
		_on_s.hframes = ON_N
		add_child(_on_s)
	if Ayar.evren == 64 and _arac == "kamyon" and _on_s != null:
		_hd_doku = load("res://assets/hd/kamyon_hd.png")
		_hd_on_doku = load("res://assets/hd/kamyon_on_hd.png")
		_hd_govde = Node2D.new()
		_hd_govde.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_hd_govde.draw.connect(_hd_gecis_ciz)
		_arac_s.self_modulate = Color.TRANSPARENT
		_arac_s.add_child(_hd_govde)
		_hd_on = Node2D.new()
		_hd_on.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_hd_on.draw.connect(_hd_on_ciz)
		_on_s.self_modulate = Color.TRANSPARENT
		_on_s.add_child(_hd_on)
	elif Ayar.evren == 64 and _arac in ["tekne","mekik","heli"]:
		_hd_doku = load("res://assets/hd/arac06.png")
		_hd_govde = Node2D.new()
		_hd_govde.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_hd_govde.draw.connect(_hd_gecis_ciz)
		_arac_s.self_modulate = Color.TRANSPARENT
		if _arac == "tekne":
			_on_s.self_modulate = Color.TRANSPARENT
			_on_s.add_child(_hd_govde)
		else:
			_arac_s.add_child(_hd_govde)
	_bulut_on = _katman(3)
	_cerceve = _katman(4)
	_bulutlari_dagit()
	_yazilari_kur()
	_panel_kur()
	if not telsiz.is_empty():
		# v5.44: telsiz konuşmaları t=40..690 arasında biter (panel T_PANEL'de, bölüm adı T_YAZI'da gelir)
		_telsiz_k = TelsizKutusu.new()
		_telsiz_k.oto = false
		_telsiz_k.baslama_gecikmesi = 40
		if not ESKI_GECIS_V550:
			_telsiz_k.genislik = PANEL_YER.x - 10.0 - 6.0     # metal çerçevenin soluna sığar
		_telsiz_k.kur(telsiz, 650)
		add_child(_telsiz_k)
	Ses.song("gecis2" if _perde2 else "gecis1")


func _katman(k: int) -> Arka:
	var a := Arka.new()
	a.e = self
	a.kat = k
	add_child(a)
	return a


func _askerleri_kur() -> void:
	var n := 2 if iki else 1
	for i in n:
		var s := Sprites.make_sprite()
		s.material = Gorunum.malzeme(i + 1)       # v5.41: oyuncunun seçtiği görünüm (palet / ton)
		add_child(s)
		s.set_meta("oyuncu",i+1)
		_askerler.append([s, i * (10 if _yerli() else 16), 0])
	if _yerli():
		_zamanlari_hesapla()


# -------------------------------------------------- v5.34: kasaya biniş / iniş ----

## Kapağın (ya da güvertenin) ucu: kamyonda iniş eğimindeki kapağın ucu, teknede kıç noktası (araç birimi).
func _uc_nokta() -> Vector2:
	var ay: Dictionary = AYARLAR[_arac]
	if ay.kapak:
		var h: Vector2 = ay.hinge
		var a := deg_to_rad(float(ay.kapak_aci))
		return h + Vector2(-cos(a), -sin(a)) * float(ay.kapak_boy)
	return ay.kuyruk


## Atlayıp indiği nokta: kamyonda kapağın ortasına doğru, teknede güverte.
func _inis_noktasi() -> Vector2:
	var ay: Dictionary = AYARLAR[_arac]
	if ay.kapak:
		var h: Vector2 = ay.hinge
		return h.lerp(_uc_nokta(), 0.45)
	return ay.inis


## Komandonun koltuğu (ayakta ayak çizgisi, araç birimi). 0: ön, 1: arka.
func _koltuk(i: int) -> Vector2:
	var ay: Dictionary = AYARLAR[_arac]
	return Vector2(float(ay.yuk[i]), float(ay.ayak))


## Biniş yolu: iniş noktasından (kamyonda menteşeden geçerek) koltuğa.
func _binis_yolu(i: int) -> Array:
	var ay: Dictionary = AYARLAR[_arac]
	if ay.kapak:
		return [_inis_noktasi(), ay.hinge, _koltuk(i)]
	return [_inis_noktasi(), _koltuk(i)]


## İniş yolu: koltuktan (kamyonda menteşeden geçerek) kapağın / kıçın ucuna.
func _inis_yolu(i: int) -> Array:
	var ay: Dictionary = AYARLAR[_arac]
	if ay.kapak:
		return [_koltuk(i), ay.hinge, _uc_nokta()]
	return [_koltuk(i), _uc_nokta()]


static func _yol_boy(pts: Array) -> float:
	var d := 0.0
	for k in range(1, pts.size()):
		d += (pts[k] as Vector2).distance_to(pts[k - 1])
	return d


## Yol üzerinde d uzaklığındaki nokta.
static func _yol_nokta_d(pts: Array, d: float) -> Vector2:
	for k in range(1, pts.size()):
		var a: Vector2 = pts[k - 1]
		var b: Vector2 = pts[k]
		var l := a.distance_to(b)
		if d <= l or k == pts.size() - 1:
			return a.lerp(b, clampf(d / maxf(l, 0.001), 0.0, 1.0))
		d -= l
	return pts[0]


func _zamanlari_hesapla() -> void:
	var ay: Dictionary = AYARLAR[_arac]
	var n := _askerler.size()
	_bz.clear()
	_iz.clear()
	var son_oturma := 0
	for i in n:
		var tj: int = int(ay.tj[i])
		var tl := tj + HOP
		var ts := tl + 4
		var tg := ts + ceili(_yol_boy(_binis_yolu(i)) / GEZ_HIZ)
		var to := tg + 10
		_bz.append([tj, tl, ts, tg, to])
		son_oturma = maxi(son_oturma, to)
	# hedefte: arka koltuktaki önce iner
	var son_atlama := 0
	for i in n:
		var sira := n - 1 - i
		var td := T_IP + 14 + sira * 18
		var ta := td + 8
		var tk := ta + ceili(_yol_boy(_inis_yolu(i)) / GEZ_HIZ)
		var tc := tk + HOP2
		var tz := tc + 3
		var te := tz + 12
		_iz.append([td, ta, tk, tc, tz, te])
		son_atlama = maxi(son_atlama, tc)
	_t_kapak_yer = son_oturma + 3
	_t_gidis = _t_kapak_yer + (KAPAK_SURE - 2 if ay.kapak else 8)
	_t_kapak_harita = son_atlama + 2
	_t_ayril = _t_kapak_harita + (KAPAK_SURE - 4 if ay.kapak else 4)


## Arka kapağın açıklığı: 0 kapalı, 1 sonuna kadar inik.
func _kapak_oran() -> float:
	var ay: Dictionary = AYARLAR[_arac]
	if not ay.kapak:
		return 0.0
	var ac := 0.0
	var kapa := 0.0
	if _t < 232:
		ac = yumusak(clampf(float(_t - (int(ay.gelis) + 2)) / KAPAK_SURE, 0.0, 1.0))
		kapa = yumusak(clampf(float(_t - _t_kapak_yer) / KAPAK_SURE, 0.0, 1.0))
	else:
		ac = yumusak(clampf(float(_t - T_IP) / KAPAK_SURE, 0.0, 1.0))
		kapa = yumusak(clampf(float(_t - _t_kapak_harita) / KAPAK_SURE, 0.0, 1.0))
	return ac * (1.0 - kapa)


func _bulutlari_dagit() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5330 + bolum
	# [x, y, w, h, derinlik]: derinlik 0 uzak (aracın arkasında), 1 yakın (önünde).
	# Gökte: bulut; karada: toz / ağaç; suda: dalga / köpük çizgisi.
	var uzak := [26.0, 52.0, 7.0, 12.0]
	var yakin := [40.0, 78.0, 9.0, 15.0]
	var nu := 9
	var ny := 6
	if _arac == "kamyon":
		uzak = [30.0, 60.0, 5.0, 9.0]
		yakin = [5.0, 13.0, 4.0, 8.0]
		ny = 14
	elif _arac == "tekne":
		uzak = [30.0, 70.0, 2.0, 4.0]
		yakin = [14.0, 36.0, 2.0, 3.0]
		nu = 12
		ny = 14
	for i in nu:
		_bulutlar.append([r.randf_range(0, 640), r.randf_range(0, 300), r.randf_range(uzak[0], uzak[1]), r.randf_range(uzak[2], uzak[3]), 0])
	for i in ny:
		_bulutlar.append([r.randf_range(0, 640), r.randf_range(0, 300), r.randf_range(yakin[0], yakin[1]), r.randf_range(yakin[2], yakin[3]), 1])


func _yazi(p: Vector2, t: String, c: Color, b := Yazi.KUCUK, h := Yazi.Hiza.SOL) -> Yazi:
	var y := Yazi.new()
	y.position = p
	y.text = t
	y.color = c
	y.boyut = b
	y.hiza = h
	add_child(y)
	return y


func _yazilari_kur() -> void:
	_ust = _yazi(Vector2(8, 2), "BÖLÜM %d TAMAMLANDI" % bolum, Color("ffc868"))
	_bolum_no = _yazi(Vector2(8, 173), "", Color("9fd27a"))
	_ad = _yazi(Vector2(8, 185), "", Color("ffc868"), Yazi.BUYUK)
	_gorev = _yazi(Vector2(8, 205), "", Color("e8e0f4"))
	if _yeni:
		# v5.46: 1. perde: levha altta ortada (sol alan 0..236), sarı başlık + "GÖREV:" satırı
		for y in [_bolum_no, _ad, _gorev]:
			y.hiza = Yazi.Hiza.ORTA
			y.position.x = 118.0
		_bolum_no.position.y = 172.0
		_ad.position.y = 183.0
		_gorev.position.y = 200.0
	_ipucu = _yazi(Vector2(Level.VIEW.x - 6 if ESKI_GECIS_V550 else PX - 4.0, 228), "", Color("8a80a0"), Yazi.KUCUK, Yazi.Hiza.SAG)


# ------------------------------------------------------------ panel ----

func _satir_ekle(etiket: String, tur: int, degerler: Array, bicim: String, renk := Color.WHITE) -> void:
	var s := {"etiket": _yazi(Vector2(ETK_X, 0), etiket, Color("c8c0e0")), "tur": tur, "hedef": degerler,
		"bicim": bicim, "y": [], "t0": 0, "bitti": false}
	for i in degerler.size():
		var v := _yazi(Vector2(DEGER_SAG - (degerler.size() - 1 - i) * 52, 0), "", renk, Yazi.KUCUK, Yazi.Hiza.SAG)
		v.visible = false
		s.y.append(v)
	s.etiket.visible = false
	_satirlar.append(s)


func _panel_kur() -> void:
	var oy: Dictionary = ist.get("oyuncular", {})
	var o1: Dictionary = oy.get(1, {})
	var o2: Dictionary = oy.get(2, {})
	_satir_ekle("PUAN", 0, [int(ist.get("puan", 0))], "%d", Color("ffffff"))
	_satir_ekle("SÜRE", 0, [int(ist.get("sure", 0)) / 60], "sure")
	if iki and not o1.is_empty():
		_basliklar = [_yazi(Vector2(DEGER_SAG - 52, 0), "1P", Color("6ab4ff"), Yazi.KUCUK, Yazi.Hiza.SAG),
			_yazi(Vector2(DEGER_SAG, 0), "2P", Color("9be86a"), Yazi.KUCUK, Yazi.Hiza.SAG)]
		for b in _basliklar:
			b.visible = false
		_satir_ekle("ÖLDÜRÜLEN", 1, [int(o1.get("oldurulen", 0)), int(o2.get("oldurulen", 0))], "%d")
		_satir_ekle("İSABET", 1, [roundi(_isabet(o1)), roundi(_isabet(o2))], "%d%%")
		_satir_ekle("HASAR", 1, [int(o1.get("vurulma", 0)), int(o2.get("vurulma", 0))], "%d")
		_satir_ekle("ÖLÜM", 1, [int(o1.get("olum", 0)), int(o2.get("olum", 0))], "%d")
	else:
		_satir_ekle("ÖLDÜRÜLEN", 0, [int(ist.get("oldurulen", 0))], "%d")
		_satir_ekle("İSABET", 0, [roundi(ZaferEkrani.isabet_yuzde(ist))], "%d%%")
		_satir_ekle("HASAR", 0, [int(ist.get("vurulma", ist.get("olum", 0)))], "%d")
		_satir_ekle("ÖLÜM", 0, [int(ist.get("olum", 0))], "%d")
	_satir_ekle("DERECE BONUSU", 0, [_bonus], "+%d", Color("ffd66e"))
	_satirlar[-1]["ozel"] = "derece"
	_satir_ekle("KREDİ", 0, [kredi], "+%d", Color("8fe0ff"))
	_derece_y = _yazi(Vector2(MADALYA_X, 0), _harf, Color({"S": "ffd66e", "A": "9fd27a", "B": "8ab4ff", "C": "c8c0e0"}[_harf]),
		Yazi.BUYUK, Yazi.Hiza.ORTA)
	_derece_y.visible = false
	_hasarsiz_y = _yazi(Vector2(ETK_X, 0), "HASARSIZ!", Color("ff8a5a"))
	_hasarsiz_y.visible = false
	_toplam_y = _yazi(Vector2(ETK_X, 0), "", Color("ffffff"))
	_toplam_y.visible = false
	_rutbe_y = _yazi(Vector2(ETK_X, 0), "", Color("9fd27a"))
	_rutbe_y.visible = false
	var y := SATIR_Y0
	if not _basliklar.is_empty():
		y = SATIR_Y0 + (12.0 if ESKI_GECIS_V550 else 9.0)
		_basliklar_y(SATIR_Y0)
	var k := 0
	var gap := 0.0
	for s in _satirlar:
		var yy := y + k * SATIR_ADIM + gap
		s.etiket.position.y = yy
		for v in s.y:
			v.position.y = yy
		s.t0 = T_PANEL + k * 30
		k += 1
		if s.get("ozel", "") == "derece":
			# derece harfi (büyük) bu satırın ortasında belirir; altına sığması için boşluk
			_derece_y.position.y = yy - 2.0
			_hasarsiz_y.position.y = yy + 12.0
			gap = 14.0
			if not ESKI_GECIS_V550:
				gap = 20.0      # madalya (44x33) bu satırın altındaki boşluğa, değerlerin altında sağda oturur
				_madalya_kur(Vector2(MADALYA_X, yy + SATIR_ADIM + 12.0))
	var ky := y + k * SATIR_ADIM + gap + 4.0
	_toplam_y.position.y = ky
	_rutbe_y.position.y = ky + (12.0 if ESKI_GECIS_V550 else 11.0)
	_rozet_t0 = T_PANEL + k * 30 + 60
	_rozet_y0 = ky + (28.0 if ESKI_GECIS_V550 else 23.0)


var _rozet_y0 := 150.0


## v5.50: derece madalyası (S / A / B altın-gümüş-bronz, C gri tonlu bronz); yerine oturunca "damga" animasyonu.
func _madalya_kur(p: Vector2) -> void:
	_madalya = Sprite2D.new()
	_madalya.texture = load("res://assets/gecis/madalya_%s.png" % _harf)
	_madalya.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_madalya.position = p
	_madalya.visible = false
	add_child(_madalya)


## Çerçevenin iç alanına sığacak rozet satırı sayısı (2 oyunculu karnede iki sütun yer kaplar: 2).
func _rozet_azami() -> int:
	return 2 if (iki and not ESKI_GECIS_V550) else 3


func _basliklar_y(y: float) -> void:
	for b in _basliklar:
		b.position.y = y


static func _isabet(o: Dictionary) -> float:
	if int(o.get("atis", 0)) <= 0:
		return 0.0
	return 100.0 * int(o.get("isabet", 0)) / int(o.atis)


func _deger_yaz(s: Dictionary, p: float) -> void:
	for i in s.y.size():
		var hdf := float(s.hedef[i]) * (1.0 - pow(1.0 - p, 2.0))
		var v: Yazi = s.y[i]
		v.visible = true
		if s.bicim == "sure":
			var d := int(hdf)
			v.text = "%d:%02d" % [d / 60, d % 60]
		else:
			v.text = s.bicim % int(hdf)


# ------------------------------------------------------------ akış ----

func _physics_process(_delta: float) -> void:
	if _bitti:
		return
	var inp: int = input_source.call() if input_source.is_valid() else 0
	var basildi := inp & ~_onceki
	_onceki = inp
	if basildi & (Girdi.ZIPLA | Girdi.ATES | Girdi.START) and _t > ATLA_SON:
		if _hiz == 1:
			_hiz = 3
		else:
			_bitir()
			return
	for s in _hiz:
		_adim(s == 0)
		if _bitti:
			return
	for k in [_zemin, _rota, _bulut_arka, _ip, _bulut_on, _cerceve]:
		k.queue_redraw()


func _adim(ilk: bool) -> void:
	_t += 1
	_arac_guncelle()
	_askerleri_guncelle()
	_parcalari_isle()
	_harita_guncelle()
	_yazilari_guncelle(ilk)
	if _telsiz_k != null:
		_telsiz_k.adim()
	if _t >= T_BIT:
		_bitir()


func _bitir() -> void:
	if _bitti:
		return
	_bitti = true
	bitti.emit()


static func yumusak(a: float) -> float:
	return a * a * (3.0 - 2.0 * a)


func _nabiz() -> float:
	# 1,25 Hz'lik yumuşak nabız; ışık hassasiyeti açıkken genliği düşer
	var g := 0.5 + 0.5 * sin(_t * TAU / 48.0)
	return g * (1.0 if Erisim.flas_kademe() == 0 else 0.4)


## Geçiş örtüsünün rengi: gökte bulut, karada toz, suda sis (ışık hassasiyetinde daha koyu).
func orty_rengi() -> Color:
	var kisik := Erisim.flas_kademe() > 0
	match _arac:
		"kamyon":
			return Color("a49870") if not kisik else Color("847a5a")
		"tekne":
			return Color("90b0c8") if not kisik else Color("708aa0")
	return Color("a4b2cc") if not kisik else Color("8a96b0")


## 0..1: ground sahnesinden uçuşa geçen bulut örtüsünün kapsama oranı.
func bulut_orani() -> float:
	var m := 1.0 if Erisim.flas_kademe() == 0 else 0.7
	if _t < 196 or _t > 292:
		return 0.0
	if _t < 240:
		return yumusak(float(_t - 196) / 44.0) * m
	return (1.0 - yumusak(clampf(float(_t - 244) / 48.0, 0.0, 1.0))) * m


func _ucus_orani() -> float:
	return clampf(float(_t - T_UCUS) / float(T_VAR - T_UCUS), 0.0, 1.0)


func _yol_nokta(s: float) -> Vector2:
	return rota_nokta(bolum, hedef, _yeni, s)


## bol -> hed uçuş yolunun s (0..1) noktası. Yeni haritada ara noktalı yollar (tekne nehri izler) çokgen,
## diğerleri bezier. Geçmiş yolları çizmek için de kullanılır.
static func rota_nokta(bol: int, hed: int, yeni: bool, s: float) -> Vector2:
	var yer: Dictionary = HaritaEkrani.yer_tablosu(yeni)
	var a: Vector2 = yer.get(bol, Vector2(196, 96))
	var b: Vector2 = yer.get(hed, yer.get(12, Vector2(228, 112))) if hed > 0 else yer.get(12, Vector2(228, 112))
	if hed == bol + 1 and HaritaEkrani.rota(yeni).has(bol):
		var pts: Array = HaritaEkrani.yol(bol, yeni)
		return HaritaEkrani.yol_nokta(pts, HaritaEkrani.yol_boy(pts) * s)
	var bend := clampf(maxf(a.distance_to(b), 40.0) * 0.12, 6.0, 22.0) * (1.0 if bol % 2 == 0 else -1.0)
	var c := (a + b) * 0.5 + (b - a).orthogonal().normalized() * bend
	return a.lerp(c, s).lerp(c.lerp(b, s), s)


func _harita_guncelle() -> void:
	if _t < 196:
		return
	_harita.visible = _t >= 240
	var u := yumusak(_ucus_orani())
	var onceki := _p
	_p = _yol_nokta(u)
	_dp_ekran = (_p - onceki) * _z
	if absf(_p.x - onceki.x) > 0.02:
		_yon = signf(_p.x - onceki.x)
	var k := clampf(float(_t - T_UCUS) / 110.0, 0.0, 1.0)
	var z := lerpf(3.6, _zmid, yumusak(k))
	var v := clampf(float(_t - (T_VAR - 150)) / 150.0, 0.0, 1.0)
	_z = lerpf(z, 3.4, yumusak(v))
	_harita.scale = Vector2(_z, _z)
	_harita.position = Vector2(HX, GY) - _p * _z


## Harita noktasının ekran karşılığı.
func ekran(p: Vector2) -> Vector2:
	return Vector2(HX, GY) + (p - _p) * _z


func _arac_guncelle() -> void:
	_arac_x_onceki = _arac_konum.x
	match _arac:
		"heli":
			_heli_guncelle()
		"mekik":
			_mekik_guncelle()
		_:
			_yerli_guncelle()
	_arac_s.visible = _arac_gorunur
	_arac_s.position = _arac_konum
	_arac_s.scale = Vector2(_arac_olcek, _arac_olcek)
	var ucuyor := _t >= (232 if (_yerli() or _arac == "mekik") else T_UCUS)
	_arac_s.rotation = _arac_aci * (_yon if ucuyor else 1.0)
	_arac_s.flip_h = _yon < 0.0 and ucuyor
	if _yerli():
		_yerli_katmanlari()
	if _hd_govde:
		_hd_govde.scale.x = -1.0 if _arac_s.flip_h else 1.0
		_hd_govde.queue_redraw()
	if _hd_on:
		_hd_on.scale.x = -1.0 if _on_s.flip_h else 1.0
		_hd_on.queue_redraw()
	_ip_guncelle()


func _rotor_ilerlet(kuvvet: float) -> void:
	var yavas := 0.5 if (Erisim.flas_kademe() > 0 or Erisim.yumusak()) else 1.0
	_rotor += (0.12 + 0.5 * kuvvet) * yavas


## Havada asılı helikopter: ip sarkar, komandolar ipe tutunup tırmanır; sonra yükselip uçar.
func _heli_guncelle() -> void:
	var s := yumusak(clampf(float(_t - T_KALK) / float(T_UCUS - T_KALK), 0.0, 1.0))
	_rotor_ilerlet(1.0 if _t > 20 else 0.5)
	var olcek := lerpf(2.0, 1.0, s)
	var bob := sin(_t * 0.05) * 2.0 * (1.0 - s) + sin(_t * 0.06) * 1.6 * s
	var pos := Vector2(lerpf(250.0 - 2.0 * IP_ORJ.x, HX, s), lerpf(_zy - HELI_YER, HY, s) + bob)
	if _t >= T_UCUS:
		pos = Vector2(HX, HY + bob)
		if _t >= T_AYRIL:
			var q := float(_t - T_AYRIL)
			pos.y -= q * q * 0.02
			pos.x += q * 0.5 * _yon
	_arac_konum = pos
	_arac_olcek = olcek
	_arac_aci = 0.0
	_arac_gorunur = _t < T_UCUS or pos.y > -40
	_arac_s.frame = int(_rotor) % HELI_N
	# yere inen rüzgâr: kalkarken toz
	if _t > 70 and _t < T_KALK + 50 and _t % 3 == 0:
		_toz_ekle(pos.x)


## Mekik: pistte hızlanıp havalanır, uçuş konumuna soldan girer.
func _mekik_guncelle() -> void:
	var olcek := 1.5
	var pos := Vector2.ZERO
	var aci := 0.0
	var gorunur := true
	if _t < 120:
		pos = Vector2(250, _zy - MEKIK_YER_Y)
	elif _t < 232:
		var q := float(_t - 120)
		pos = Vector2(250 + q * q * 0.045, _zy - MEKIK_YER_Y - maxf(0.0, q - 40.0) * (q - 40.0) * 0.03)
		aci = -clampf(q - 50.0, 0.0, 60.0) / 60.0 * 0.45
		gorunur = pos.x < Level.VIEW.x + 90 and pos.y > -50
	elif _t < T_UCUS + 30:
		var g := yumusak(clampf(float(_t - 232) / 60.0, 0.0, 1.0))
		pos = Vector2(lerpf(-70.0, HX, g), lerpf(HY + 24.0, HY, g))
		aci = -0.2
		olcek = 1.0
	else:
		pos = Vector2(HX, HY + sin(_t * 0.05) * 1.5)
		aci = -0.2
		olcek = 1.0
		if _t >= T_AYRIL:
			var q2 := float(_t - T_AYRIL)
			pos.x += q2 * q2 * 0.03 * _yon
			pos.y -= q2 * 0.4
			gorunur = pos.y > -40 and absf(pos.x - HX) < 300
	var kare := MEKIK_BOSTA if _t < 120 else (1 + (_t / 4) % (MEKIK_N - 1) if ESKI_V542 else (_t / 4) % MEKIK_N)
	_arac_s.frame = clampi(kare, 0, MEKIK_N - 1)
	if _t >= 120 and _t < 232 and _t % 2 == 0 and gorunur:
		_duman_ekle(pos + MEKIK_MOTOR * olcek, Color(1, 0.85, 0.6) if _t % 4 == 0 else Color(0.9, 0.9, 0.95))
	_arac_konum = pos
	_arac_olcek = olcek
	_arac_aci = aci
	_arac_gorunur = gorunur


## Kamyon / tekne: yavaşlayarak gelip durur, komandolar atlar, hızlanıp gider; haritada
## yolda / suyolunda gider (toz / köpük izi), hedefte yavaşlayıp durur.
func _yerli_guncelle() -> void:
	var ay: Dictionary = AYARLAR[_arac]
	var tekne := _arac == "tekne"
	var pos := Vector2.ZERO
	var olcek := 1.0
	var gorunur := true
	if _t < 232:
		var x := XD
		var gelis: int = int(ay.gelis)
		if _t < gelis:
			var a := float(_t) / gelis
			x = lerpf(-100.0, XD, 1.0 - pow(1.0 - a, 2.0))
		elif _t >= _t_gidis:
			var q := float(_t - _t_gidis)
			x = XD + q * q * float(ay.ivme)
		gorunur = x < Level.VIEW.x + 100
		pos = Vector2(x, ay.y0)
	else:
		olcek = ay.olcek_u
		var g := 1.0 - pow(1.0 - clampf(float(_t - 232) / 66.0, 0.0, 1.0), 2.0)
		var x2 := lerpf(-110.0, HX, g)
		if _t >= _t_ayril:
			var q2 := float(_t - _t_ayril)
			x2 = HX + q2 * q2 * float(ay.ivme_h) * _yon
			gorunur = absf(x2 - HX) < 330
		pos = Vector2(x2, ay.yucus)
	# hız (ekrandaki araç hızı + haritanın kayması): tekerlek / titreşim
	var dx := absf(pos.x - _arac_x_onceki) if _arac_x_onceki != 0.0 and _t > 1 else 0.0
	_vel = dx + _dp_ekran.length()
	# yaylanma: hızla artan çukur / tümsek; durunca hafif motor titremesi
	var yay := clampf(_vel / 1.2, 0.0, 1.0)
	if tekne:
		pos.y += sin(_t * 0.07) * 1.5 + sin(_t * 0.19) * 0.6 * (0.4 + yay)
		if TEKNE_N > 1:
			# v5.42: dalga / köpük kareleri: durunca 0, giderken 1..3 (3,75 adım/sn)
			_arac_s.frame = 0 if _vel < 0.3 else 1 + (_t >> 4) % (TEKNE_N - 1)
	else:
		pos.y += sin(_t * 0.9) * 0.9 * yay + sin(_t * 1.9) * 0.25
		_teker += _vel * 0.22 / maxf(olcek, 0.4)
		_arac_s.frame = int(_teker) % KAMYON_N
	_arac_konum = pos
	_arac_olcek = olcek
	_arac_aci = 0.0
	_arac_gorunur = gorunur
	# toz / köpük: araç hareket halindeyken arkasında
	if gorunur and _vel > 0.35 and _t % 2 == 0:
		var yon := 1.0 if _t < 232 else _yon
		var tz: Vector2 = ay.toz
		if tekne:
			_kopuk_ekle(pos + Vector2(tz.x * yon * olcek, tz.y * olcek), yon, olcek)
		else:
			_toz_yerli_ekle(pos + Vector2(tz.x * yon * olcek, tz.y * olcek), yon, olcek)


## Araç birimindeki noktanın ekran karşılığı (aracın konumu, ölçeği ve yönüyle).
func _kt(rel: Vector2) -> Vector2:
	var yon := 1.0 if _t < 232 else _yon
	return _arac_konum + Vector2(rel.x * yon, rel.y) * _arac_olcek


## Kapak ve ön katman (yan kapak / küpeşte) sprite'larını aracın yerine oturtur.
func _yerli_katmanlari() -> void:
	var ay: Dictionary = AYARLAR[_arac]
	var yon := 1.0 if _t < 232 else _yon
	var ucuyor := _t >= 232
	var olcek := Vector2(_arac_olcek, _arac_olcek)
	if _on_s != null:
		_on_s.visible = _arac_gorunur
		_on_s.position = _kt(ay.on_rel)
		_on_s.scale = olcek
		_on_s.flip_h = yon < 0.0 and ucuyor
		_on_s.frame = _arac_s.frame if ON_N > 1 else 0
	if _kapak_s != null:
		_kapak_s.visible = _arac_gorunur
		_kapak_s.position = _kt((ay.hinge as Vector2) + (ay.kapak_ofs as Vector2))
		_kapak_s.scale = olcek
		_kapak_s.flip_h = yon < 0.0 and ucuyor
		_kapak_s.frame = clampi(roundi(_kapak_oran() * (KAPAK_N - 1)), 0, KAPAK_N - 1)


func _toz_yerli_ekle(p: Vector2, yon: float, olcek: float) -> void:
	_parcalar.append([p + Vector2(randf_range(-3, 3), 0), Vector2(-yon * randf_range(0.5, 1.1), randf_range(-0.35, -0.08)),
		0, 42, randf_range(2.0, 4.5) * maxf(olcek, 0.6), Color(0.78, 0.68, 0.5, 0.55)])


func _kopuk_ekle(p: Vector2, yon: float, olcek: float) -> void:
	_parcalar.append([p + Vector2(randf_range(-3, 3), randf_range(-2, 2)), Vector2(-yon * randf_range(0.3, 0.9), randf_range(-0.05, 0.05)),
		0, 56, randf_range(2.0, 4.0) * maxf(olcek, 0.6), Color(0.92, 0.97, 1.0, 0.7)])
	if randf() < 0.5:    # baştan sıçrayan serpinti
		_parcalar.append([p + Vector2(144.0 * yon * olcek, -8.0 * olcek), Vector2(yon * randf_range(0.1, 0.5), randf_range(-0.7, -0.3)),
			0, 22, randf_range(1.5, 2.5), Color(1, 1, 1, 0.75)])


func _toz_ekle(x: float) -> void:
	for d in [-1.0, 1.0]:
		var yon: float = d
		_parcalar.append([Vector2(x + yon * randf_range(10, 40), _zy - 3.0), Vector2(yon * randf_range(0.8, 1.8), randf_range(-0.25, -0.05)),
			0, 40, randf_range(3, 6), Color(0.75, 0.68, 0.55, 0.5)])


func _duman_ekle(p: Vector2, renk: Color) -> void:
	renk.a = 0.55
	_parcalar.append([p, Vector2(randf_range(-1.6, -0.8), randf_range(0.2, 0.9)), 0, 50, randf_range(3, 6), renk])


func _parcalari_isle() -> void:
	var i := _parcalar.size() - 1
	while i >= 0:
		var q: Array = _parcalar[i]
		q[0] += q[1]
		if _t >= 240:
			q[0] -= _dp_ekran    # uçuşta parçacıklar yere yapışık kalır (harita kayar)
		q[2] += 1
		if q[2] >= q[3]:
			_parcalar.remove_at(i)
		i -= 1


## Ip: heliyle yerdeyken (komandolar tırmanır) ve hedefte (inerler). Üstte aracın kapısı.
func _ip_guncelle() -> void:
	_ip_acik = false
	if _arac != "heli" and _arac != "mekik":
		return
	var ust := _arac_konum + Vector2(0.0, (12.0 if _arac == "mekik" else 0.0))
	if _arac == "heli":
		var sx := -1.0 if (_t >= T_UCUS and _yon < 0.0) else 1.0      # sprite hedefte yöne göre aynalanır
		ust = _arac_konum + Vector2(IP_ORJ.x * sx, IP_ORJ.y) * _arac_olcek
	if _arac == "heli" and _t < T_UCUS:
		# yerdeki helikopter: ip yere kadar sarkar (heli yükselince kısalır)
		_ip_acik = true
		_ip_ust = ust
		_ip_alt = ust.y + 72.0 * _arac_olcek / 2.0
		var tirmanan := 0
		for a in _askerler:
			if a[2] > 0:
				tirmanan += 1
		_ip_sall = 3.0 + 2.5 * sin(_t * 0.031) + tirmanan * 2.5
	elif _t >= T_IP and _t < T_AYRIL + 30:
		_ip_acik = true
		_ip_ust = ust
		var u := clampf(float(_t - T_IP) / 24.0, 0.0, 1.0)
		_ip_alt = lerpf(ust.y, GY + 4.0, yumusak(u))
		_ip_sall = 2.5 + 2.0 * sin(_t * 0.04) * u


## İpin f (0 üst, 1 alt) noktası: yukarıdan aşağı sarkan sallanan çizgi.
func ip_nokta(f: float) -> Vector2:
	var y := lerpf(_ip_ust.y, _ip_alt, f)
	var x := _ip_ust.x + sin(_t * 0.08 + f * 2.0) * _ip_sall * f * f
	return Vector2(x, y)


# ---------------------------------------------------------- askerler ----

func _kare_anahtar(kos: bool, i: int) -> String:
	var on: String = Gorunum.onek(i + 1)
	if on in ["o7", "km"]:
		# v5.41: kendi karelerine sahip görünümler (6 kareli koşu, KosFaz fazından)
		return "%s_kos_n_%d" % [on, posmod(_t + i * 11, 52) * 8 / 52] if kos else "%s_dur" % on
	if kos:
		if on == "pg":
			# v5.36: 40 kareli koşu döngüsü, faz tablosundan (ayak kaymaz)
			var k := "pg_kos_n_%d_0" % KosFaz.kare(_t + i * 11)
			if Sprites.has(k):
				return k
		return "%s_%02x_0" % [on, [2, 3, 4, 5][((_t + i * 3) / 5) % 4]]
	return "%s_02_0" % on


func _askerleri_guncelle() -> void:
	for i in _askerler.size():
		var s: Sprite2D = _askerler[i][0]
		var gec: int = _askerler[i][1]
		_askerler[i][2] = 0
		match _arac:
			"heli":
				_asker_heli(s, i, gec)
			"mekik":
				_asker_mekik(s, i, gec)
			_:
				_asker_yerli(s, i, gec)


## Mekik: kapıya koşup sıçrar, içeri girer; hedefte ipten iner.
func _asker_kare(s: Sprite2D, anahtar: String, ters := false) -> void:
	var no := int(s.get_meta("oyuncu",1))
	var n := 8
	if "_merdiven_" in anahtar:
		n = 16 + (_t/6)%4
	elif "_kos" in anahtar or anahtar.ends_with("_02_0"):
		n = ((_t+no*11)/4)%8
	elif "_inis" in anahtar or "_23_" in anahtar:
		n = 11
	elif "_zipla" in anahtar:
		n = 12
	elif "_01_" in anahtar:
		n = 13
	if preload("res://game/sahne/vitrin13.gd").goster(s,Gorunum.secili(no),n,ters):
		s.show()
	else:
		Sprites.show(s,anahtar,ters)


func _asker_mekik(s: Sprite2D, i: int, gec: int) -> void:
	var t0 := T_BINIS + gec
	if _t < t0:
		s.visible = false
		return
	var kapi_x := 253.0 + i * 3.0
	var x := 30.0 - gec * 0.4 + (_t - t0) * 2.6
	var son := kapi_x - 4.0
	if x < son - 16.0:
		_asker_kare(s, _kare_anahtar(true, i))
		s.position = Vector2(x, _zy - 18.0)
		s.scale = Vector2.ONE
	elif x < son:
		var q := (x - (son - 16.0)) / 16.0
		_asker_kare(s, _kare_anahtar(true, i))
		s.position = Vector2(x, _zy - 18.0 - 18.0 * q - 6.0 * sin(PI * q))
		s.scale = Vector2.ONE
	elif _t < T_IP + 18 + gec:
		s.visible = false
	else:
		_asker_ip_kay(s, i, gec)


## Helikopter: ipe koşar, tutunup tırmanır (ip sallanır), kapıdan girer; hedefte ipten kayar.
func _asker_heli(s: Sprite2D, i: int, gec: int) -> void:
	var t0 := T_BINIS + gec
	if _t < t0:
		s.visible = false
		return
	var hiz := 2.6
	var xr := 30.0 - gec * 0.4 + (_t - t0) * hiz
	var tut := 250.0 - 2.0                 # ipin yerdeki x'i
	var t_tut := t0 + int((tut - (30.0 - gec * 0.4)) / hiz)
	if _t < t_tut:
		_asker_kare(s, _kare_anahtar(true, i))
		s.position = Vector2(xr, _zy - 18.0)
		s.scale = Vector2.ONE
		return
	if _t < T_UCUS + 20 and _ip_acik and _t < T_IP:
		# tırmanış: ipin altından (f=1) kapıya (f=0) yarım px/kare
		var uz := maxf(_ip_alt - _ip_ust.y, 1.0)
		var f := 1.0 - float(_t - t_tut) * 1.25 / uz
		if f <= 0.02:
			s.visible = false
			return
		_askerler[i][2] = 1
		var p := ip_nokta(f)
		var k := "pg_merdiven_%d_0" % ((_t / 6) % 4)
		if Gorunum.onek(i + 1) != "pg" or not Sprites.has(k):
			k = _kare_anahtar(false, i)
		_asker_kare(s, k)
		var ol := clampf(_arac_olcek / 2.0, 0.62, 1.0)
		s.scale = Vector2(ol, ol)
		s.position = Vector2(p.x, p.y - 12.0 * ol)
		return
	if _t < T_IP + 18 + gec:
		s.visible = false
	else:
		_asker_ip_kay(s, i, gec)


## Hedefte ipten kayarak iniş (heli / mekik): asker küçük çizilir.
func _asker_ip_kay(s: Sprite2D, i: int, gec: int) -> void:
	var t0 := T_IP + 18 + gec
	var q := clampf(float(_t - t0) / 36.0, 0.0, 1.0)
	var p := ip_nokta(clampf(q, 0.0, 1.0)) if _ip_acik else Vector2(HX, GY + 4.0)
	p.x = lerpf(p.x, HX, q * q)    # inince ipin sallanmasından bağımsız yerinde durur
	var k := "pg_merdiven_%d_0" % ((_t / 6) % 4)
	if q >= 1.0 or Gorunum.onek(i + 1) != "pg" or not Sprites.has(k):
		k = _kare_anahtar(false, i)
	_asker_kare(s, k)
	s.scale = Vector2(0.62, 0.62)
	s.position = Vector2(p.x + (i * 9.0 - (4.0 if iki else 0.0)) * q, p.y - 18.0 * 0.62)


## Komandoyu verilen ayak noktasına, anahtar ve ezilme / uzama çarpanıyla yerleştirir
## (ayak yerinde kalır: ölçek ayağın 18 px üstündeki dönme noktasından uygulanır).
func _poz(s: Sprite2D, ayak: Vector2, anahtar: String, ters: bool, ol: float, sx := 1.0, sy := 1.0) -> void:
	_asker_kare(s, anahtar, ters)
	s.scale = Vector2(ol * sx, ol * sy)
	s.position = ayak - Vector2(0.0, 18.0 * ol * sy)


## Çömelme karesi (oyuncu sprite'ının eğimde diz çöken karesi, 0x23; P2 rengi malzemeden gelir).
func _coke_anahtar(i := 0) -> String:
	var k: String = Gorunum.onek(i + 1) + "_23_0"
	if Gorunum.onek(i + 1) in ["o7", "km"]:
		k = Gorunum.onek(i + 1) + "_inis"
	if Sprites.has(k):
		return k
	return _kare_anahtar(false, i)


## Ayakta durma karesi (0x08; 0x02 koşu adımıdır).
func _dur_anahtar(i := 0) -> String:
	var k: String = Gorunum.onek(i + 1) + "_08_0"
	if Gorunum.onek(i + 1) in ["o7", "km"]:
		k = Gorunum.onek(i + 1) + "_dur"
	if Sprites.has(k):
		return k
	return _kare_anahtar(false, i)


func _hava_anahtar(yukari: bool, i := 0) -> String:
	var on: String = Gorunum.onek(i + 1)
	var k := on + "_zipla_f_0"
	if yukari and Sprites.has(k):
		return k
	k = on + "_01_0"
	if Sprites.has(k):
		return k
	return _kare_anahtar(true, 0)


## Kamyon / tekne: yerde kasanın kapağına / güverteye doğru koşar, atlar, basıp çıkar, kasanın
## İÇİNDE çömelir (yalnız beli ve omuzları yan kapağın üstünden görünür). Hedefte kalkar, kapağa
## / kıça yürür, yere atlar.
func _asker_yerli(s: Sprite2D, i: int, _gec: int) -> void:
	var ay: Dictionary = AYARLAR[_arac]
	var yon := 1.0 if _t < 232 else _yon
	var ters := yon < 0.0
	var ol := _arac_olcek
	var coke: float = ay.coke
	var koltuk := _koltuk(i)
	var oturan := _kt(koltuk + Vector2(0.0, coke))
	# yolculukta aracın sarsıntısına yarım adım geriden eşlik eder
	var yay := clampf(_vel / 1.2, 0.0, 1.0)
	oturan.y += sin(_t * 0.45 + i * 1.7) * 0.55 * yay * ol
	var bz: Array = _bz[i]
	var iz: Array = _iz[i]
	if _t < bz[1]:
		# yerde: kapağa / kıç iskeleye koşar, sonra atlar
		var x_al := _atlama_x()
		var yer := Vector2(x_al, _zy)
		if _t < bz[0]:
			var x := x_al - GEZ_HIZ * float(bz[0] - _t)
			_poz(s, Vector2(x, yer.y), _kare_anahtar(true, i), ters, 1.0)
			return
		var q := float(_t - bz[0]) / HOP
		var hedef := _kt(_inis_noktasi())
		var ee := yumusak(q)
		var ayak := yer.lerp(hedef, ee) + Vector2(0.0, -float(ay.get("hop", 14.0)) * sin(PI * q))
		# havada uzar; ilk yarıda yukarı bakan atlayış karesi, sonra düşüş
		_poz(s, ayak, _hava_anahtar(q < 0.55, i), ters, ol, 1.0 - 0.05 * sin(PI * q), 1.0 + 0.1 * sin(PI * q))
		return
	if _t < bz[2]:
		# iniş: ezilme
		var q2 := float(_t - bz[1]) / 4.0
		_poz(s, _kt(_inis_noktasi()), _kare_anahtar(true, i), ters, ol, 1.0 + 0.08 * sin(PI * q2), 1.0 - 0.14 * sin(PI * q2))
		return
	if _t < bz[3]:
		# kapakta / kasada koltuğa yürür
		var d := float(_t - bz[2]) * GEZ_HIZ
		_poz(s, _kt(_yol_nokta_d(_binis_yolu(i), d)), _kare_anahtar(true, i), ters, ol)
		return
	if _t < bz[4]:
		# koltukta çömelir: önce hafif ezilir, sonra çömelme karesine geçip oturur
		var q3 := float(_t - bz[3]) / 10.0
		if q3 < 0.4:
			_poz(s, _kt(koltuk), _dur_anahtar(i), ters, ol, 1.0, 1.0 - 0.14 * yumusak(q3 / 0.4))
		else:
			var e3 := yumusak((q3 - 0.4) / 0.6)
			_poz(s, _kt(koltuk + Vector2(0.0, coke * e3)), _coke_anahtar(i), ters, ol, 1.0, lerpf(0.93, 1.0, e3))
		return
	if _t < iz[0]:
		# yolculuk: kasada oturur
		_poz(s, oturan, _coke_anahtar(i), ters, ol)
		return
	# --- hedefte iniş: ayağa kalkar, kapağa / kıça yürür, yere atlar
	var gy := GY
	var bitis := Vector2(HX - yon * (54.0 + i * 18.0), gy)
	var uc := _kt(_uc_nokta())
	var yere := Vector2(uc.x - yon * 8.0, gy)
	var kucuk := 0.62
	if _t < iz[1]:
		var q4 := float(_t - iz[0]) / 8.0
		if q4 < 0.5:
			var e4 := yumusak(q4 / 0.5)
			_poz(s, _kt(koltuk + Vector2(0.0, coke * (1.0 - e4))), _coke_anahtar(i), ters, ol, 1.0, lerpf(1.0, 0.9, e4))
		else:
			_poz(s, _kt(koltuk), _dur_anahtar(i), ters, ol, 1.0, lerpf(0.9, 1.0, yumusak((q4 - 0.5) / 0.5)))
		return
	if _t < iz[2]:
		var d2 := float(_t - iz[1]) * GEZ_HIZ
		_poz(s, _kt(_yol_nokta_d(_inis_yolu(i), d2)), _kare_anahtar(true, i), not ters, ol)
		return
	var q5 := clampf(float(_t - iz[2]) / HOP2, 0.0, 1.0)
	if _t < iz[3]:
		var ol5 := lerpf(ol, kucuk, q5)
		var e5 := yumusak(q5)
		var ay5 := uc.lerp(yere, e5) + Vector2(0.0, -12.0 * sin(PI * q5))
		_poz(s, ay5, _hava_anahtar(q5 < 0.5, i), not ters, ol5, 1.0 - 0.05 * sin(PI * q5), 1.0 + 0.1 * sin(PI * q5))
		return
	if _t < iz[4]:
		var q6 := float(_t - iz[3]) / 3.0
		_poz(s, yere, _kare_anahtar(true, i), not ters, kucuk, 1.0 + 0.08 * sin(PI * q6), 1.0 - 0.14 * sin(PI * q6))
		return
	if _t < iz[5]:
		var q7 := yumusak(float(_t - iz[4]) / 12.0)
		_poz(s, yere.lerp(bitis, q7), _kare_anahtar(true, i), not ters, kucuk)
		return
	# vardı: ileri (yolculuk yönüne) döner
	_poz(s, bitis, _dur_anahtar(i), ters, kucuk)


## Yerde komandonun atlayış noktasının x'i (aracın durma yerine göre).
func _atlama_x() -> float:
	var ay: Dictionary = AYARLAR[_arac]
	var rel := _inis_noktasi()
	return XD + rel.x - 24.0 if ay.kapak else XD + rel.x - 26.0


# ------------------------------------------------------------ yazılar ----

## v5.37: görev satırı sağdaki karne panelinin (x = PX) altına girmesin diye kelime sarar.
func _sar(s: String, genis: int) -> String:
	var out := ""
	var satir := ""
	for kelime in s.split(" "):
		var dene: String = kelime if satir == "" else satir + " " + kelime
		if satir != "" and Yazi.width_of(dene) > genis:
			out += satir + "\n"
			satir = kelime
		else:
			satir = dene
	return out + satir


func _yazilari_guncelle(ilk: bool) -> void:
	# uçuşun sonunda ad + görev (daktilo)
	if _t >= T_YAZI:
		var u := float(_t - T_YAZI)
		if hedef > 0:
			_bolum_no.text = "BÖLÜM %d" % hedef
			_ad.text = Hikaye.bolum_adi(hedef)
			var g := _sar(Dil.cevir("GÖREV: " + Hikaye.gorev(hedef)), int(PX) - 16)     # çeviri önce, sonra sar, en son daktilo
			_gorev.text = g.substr(0, mini(g.length(), int(u * 0.9)))
		else:
			_ad.text = "İSTİLA DURDURULDU"
			var g2 := Dil.cevir("DÜNYA GÜVENDE.")
			_gorev.text = g2.substr(0, mini(g2.length(), int(u * 0.9)))
	_ipucu.text = ""
	if _t > ATLA_SON and _t < T_BIT - 40 and not (_telsiz_k != null and _telsiz_k.visible and _telsiz_k.modulate.a > 0.05):      # telsiz kutusunun altında kalmasın
		_ipucu.text = "ZIPLA / ATEŞ: HIZLANDIR" if _hiz == 1 else "ZIPLA / ATEŞ: GEÇ"
	# panel
	var sayiyor := false
	for s in _satirlar:
		if _t < s.t0:
			continue
		s.etiket.visible = true
		var p := clampf(float(_t - s.t0) / 24.0, 0.0, 1.0)
		_deger_yaz(s, p)
		if p < 1.0:
			sayiyor = true
		elif not s.bitti:
			s.bitti = true
			if ilk and ses_calsin:
				Ses.play("enemy_down")
		if s.get("ozel", "") == "derece" and _derece_t < 0 and _t >= s.t0 + 4:
			_derece_goster(ilk)
	for b in _basliklar:
		b.visible = _t >= T_PANEL
	if sayiyor and ilk and ses_calsin and _t % 3 == 0:
		Ses.play("menu")
	# derece harfi: büyük başlar, 2'ye oturur
	if _derece_t >= 0 and _madalya != null:
		var km := _t - _derece_t
		var sc := 2.2 if km < 6 else (1.5 if km < 10 else 1.0)
		_madalya.scale = Vector2(sc, sc)
	elif _derece_t >= 0:
		var k := _t - _derece_t
		_derece_y.olcek = 4 if k < 6 else (3 if k < 10 else 2)
		_derece_y.position.y = _derece_y.get_meta("y0") - (_derece_y.olcek - 2) * 8.0
	# toplam + rütbe + rozetler
	if _t >= _rozet_t0 - 40:
		_toplam_y.visible = true
		_toplam_y.text = "TOPLAM PUAN %d" % toplam
		_rutbe_y.visible = _t >= _rozet_t0 - 20
		_rutbe_y.text = "RÜTBE: %s" % ZaferEkrani.rutbe_adi(toplam)
	if ilk and ses_calsin:
		for r in mini(rozetler.size(), _rozet_azami()):
			if _t == _rozet_t0 + r * 34:
				Ses.play("extra_life")


func _derece_goster(ilk: bool) -> void:
	_derece_t = _t
	_derece_y.visible = _madalya == null
	if _madalya != null:
		_madalya.visible = true
	_derece_y.set_meta("y0", _derece_y.position.y)
	_hasarsiz_y.visible = int(ist.get("vurulma", 1)) == 0
	if ilk and ses_calsin:
		Ses.play("big_explosion")


## Paneldeki rozet satırı için metin ve renk.
func rozet_metni(r: Dictionary) -> Array:
	var tur := str(r.get("tur", ""))
	match tur:
		"rekor":
			return [Dil.cevir("YENİ REKOR!"), Color("ffd66e")]
		"derece":
			return [Dil.cevir("YENİ DERECE!"), Color("9fd27a")]
		"madalya":
			return [Dil.cevir("YENİ MADALYA!"), Color("d8e0f0")]
	return [Dil.cevir(str(r.get("ad", ""))), Color("8fe0ff")]


# ------------------------------------------------------------ çizim ----

## Tek sınıf, çok katman: `kat` hangi katmanı çizdiğini söyler.
class Arka extends Node2D:
	var e: GecisSinematik
	var kat := 0

	func _draw() -> void:
		match kat:
			0: _zemin()
			1: _rota()
			2: _bulutlar(0)
			3: _bulutlar(1)
			4: _cerceve()
			5: _ip()

	# ---- yerdeki sahne
	func _zemin() -> void:
		if e._t >= 262:
			return
		var W := Level.VIEW.x
		var zy: float = e._zy
		var dy := 0.0
		if (e._arac == "heli" or e._arac == "mekik") and e._t > T_KALK:
			dy = pow(float(e._t - T_KALK), 1.5) * 0.9
		if e._arka_tex != null:
			_arka_zemin(dy)
			return
		var pal: Array = [Color("120a22"), Color("5a1a3a"), Color("d8483a")] if e._perde2 \
			else [Color("2a1e4a"), Color("c8587a"), Color("ffb36a")]
		draw_rect(Rect2(0, 0, W, Level.VIEW.y), pal[0])
		for i in 18:
			var t := i / 17.0
			var c: Color = (pal[0] as Color).lerp(pal[1], t * 2.0) if t < 0.5 else (pal[1] as Color).lerp(pal[2], (t - 0.5) * 2.0)
			draw_rect(Rect2(0, 14.0 + i * 11.0 + dy * 0.2, W, 12), c)
		# güneş / gezegen
		if e._perde2:
			e._puf(self, Vector2(330, 96 + dy * 0.2), 34, 34, Color("7a1e34"))
			e._puf(self, Vector2(322, 90 + dy * 0.2), 10, 10, Color("5a1228"))
		else:
			e._puf(self, Vector2(330, 126 + dy * 0.2), 30, 30, Color("ffd890"))
			e._puf(self, Vector2(330, 126 + dy * 0.2), 22, 22, Color("fff0c0"))
		# uzak dağlar
		var dag := PackedVector2Array([Vector2(0, zy + dy * 0.5)])
		for x in range(0, int(W) + 24, 24):
			dag.append(Vector2(x, zy - 34.0 - 22.0 * absf(sin(x * 0.019 + 1.0)) + dy * 0.5))
		dag.append(Vector2(W, zy + dy * 0.5))
		draw_colored_polygon(dag, Color("2a1a3a") if not e._perde2 else Color("2a0f22"))
		# yakın siluetler: çam / kovan kuleleri
		for i in 16:
			var x := 10.0 + i * 28.0 + (i % 3) * 5
			var h := 18.0 + (i * 7) % 13
			var y0 := zy + dy * 0.8
			if e._perde2:
				draw_rect(Rect2(x, y0 - h - 8, 4, h + 8), Color("1c0a1a"))
				draw_rect(Rect2(x - 2, y0 - h - 10, 8, 4), Color("3a0f26"))
			else:
				draw_colored_polygon(PackedVector2Array([Vector2(x - 7, y0), Vector2(x, y0 - h - 6), Vector2(x + 7, y0)]), Color("17102a"))
		var y1 := zy + dy
		match e._arac:
			"tekne":
				_su_iskele(zy)
			"kamyon":
				# toprak yol: asfalt şerit, kenar taşı, kesik orta çizgi (araç geldikçe kayar)
				draw_rect(Rect2(0, y1, W, 40), Color("26222c"))
				draw_rect(Rect2(0, y1, W, 2), Color("4a4454"))
				draw_rect(Rect2(0, y1 + 3, W, 14), Color("34303c"))
				for k in 12:
					draw_rect(Rect2(fposmod(k * 44.0 - e._t * 0.0, W + 44.0) - 10, y1 + 9, 22, 2), Color("d8b848"))
			_:
				draw_rect(Rect2(0, y1, W, 40), Color("26222c"))
				draw_rect(Rect2(0, y1, W, 2), Color("4a4454"))
				if e._arac == "mekik":
					draw_rect(Rect2(160, y1, 190, 6), Color("5c5868"))
					draw_rect(Rect2(160, y1, 190, 1), Color("8a8498"))
					for k in 8:
						draw_rect(Rect2(170 + k * 24, y1 + 3, 12, 1), Color("e8c050"))
		# birkaç sandık / çuval, anten
		if e._arac != "tekne":
			draw_rect(Rect2(20, y1 - 12, 18, 12), Color("4a3c28"))
			draw_rect(Rect2(20, y1 - 12, 18, 2), Color("6a5a3a"))
			draw_rect(Rect2(40, y1 - 8, 14, 8), Color("3a4a2a"))
		draw_rect(Rect2(386, y1 - 20, 3, 20), Color("3a3646"))
		draw_rect(Rect2(385, y1 - 22, 5, 3), Color("c83a2a") if (e._t / 40) % 2 == 0 or Erisim.yumusak() else Color("5a2a2a"))
		# duman / toz / köpük (uçuş başlayınca haritanın üstünde çizilir)
		if e._t < 240:
			_parcaciklar()

	## v5.50: kullanıcının arka planı. Kalkışta (helikopter / mekik) bütün görüntü kameranın yükselişi gibi aşağı kayar.
	func _arka_zemin(dy: float) -> void:
		var W := Level.VIEW.x
		draw_rect(Rect2(0, 0, W, Level.VIEW.y), e._arka_ust)
		if dy > 0.0:      # görüntünün üstünde açılan boşluk: üst kenar renginden koyu moraya yumuşak geçiş
			var koyu := Color("120a22") if e._perde2 else Color("2a1e4a")
			var y := dy
			while y > 0.0:
				y -= 12.0
				draw_rect(Rect2(0, y, W, 12), e._arka_ust.lerp(koyu, clampf((dy - y) / 160.0, 0.0, 1.0)))
		draw_texture(e._arka_tex, Vector2(0, dy))
		if dy > 0.0 and e._gok_serit != null:
			# HD: açılan gökyüzü, resmin üst kenarının yumuşatılmış renkleriyle sürer ve resme erir
			var ko := Color("120a22") if e._perde2 else Color("2a1e4a")
			for i in 48:
				var sy := dy + 34.0 - (i + 1) * (dy + 34.0) / 48.0
				var ust := clampf((dy - sy) / 160.0, 0.0, 1.0)
				var alfa := smoothstep(dy + 34.0, dy - 2.0, sy)
				draw_texture_rect(e._gok_serit, Rect2(0, sy, W, (dy + 34.0) / 48.0), false, Color(Color.WHITE.lerp(ko * 1.6, ust * 0.6), alfa))
		if e._arac == "tekne":
			var zy: float = e._zy
			for k in 10:
				var y := zy + 12.0 + k * 3.5
				var a := 0.07 + 0.03 * (k % 3)
				for m in 10:
					var x := fposmod(m * 52.0 + k * 17.0 + e._t * (0.25 + 0.05 * (k % 4)), W + 60.0) - 30.0
					draw_rect(Rect2(x, y, 14 + (k % 3) * 6, 1), Color(0.8, 0.9, 1.0, a))
		if e._t < 240:
			_parcaciklar()

	## İskele + su (tekne): sol yarıda tahta iskele, altı ve sağı su; dalga çizgileri kayar.
	func _su_iskele(zy: float) -> void:
		var W := Level.VIEW.x
		var su_y := zy + 20.0
		draw_rect(Rect2(0, zy + 8.0, W, Level.VIEW.y), Color("123a5a"))
		for k in 14:
			var y := su_y + 2.0 + k * 3.5
			var a := 0.10 + 0.04 * (k % 3)
			for m in 10:
				var x := fposmod(m * 52.0 + k * 17.0 + e._t * (0.25 + 0.05 * (k % 4)), W + 60.0) - 30.0
				draw_rect(Rect2(x, y, 14 + (k % 3) * 6, 1), Color(0.7, 0.85, 1.0, a))
		draw_rect(Rect2(0, zy + 8.0, W, 2), Color("2a6a8a"))
		# iskele
		draw_rect(Rect2(0, zy, 180, 5), Color("7a5430"))
		draw_rect(Rect2(0, zy, 180, 1), Color("a8783f"))
		for k in 8:
			draw_rect(Rect2(8 + k * 24, zy + 5, 5, 24), Color("4a3220"))
		for k in 15:
			draw_rect(Rect2(k * 12, zy + 1, 1, 4), Color("5a3c20"))

	func _parcaciklar() -> void:
		for q in e._parcalar:
			var a: float = 1.0 - float(q[2]) / float(q[3])
			var c2: Color = q[5]
			c2.a *= a
			var r: float = q[4] * (1.0 + (1.0 - a))
			if Ayar.evren == 64:
				CizHD.bulut(self, q[0], r * 1.7, c2)
			else:
				draw_rect(Rect2((q[0] as Vector2).x - r, (q[0] as Vector2).y - r, r * 2, r * 2), c2)

	# ---- uçuş yolu + hedef işareti (ekran uzayında)
	func _rota() -> void:
		if e._t < 240:
			return
		var h := e.hedef
		var bas := 12 if e.bolum >= 12 else 1
		var Y: Dictionary = HaritaEkrani.yer_tablosu(e._yeni)
		# şimdiye kadarki yol (kesik çizgi; yeni haritada uçulan gerçek yol)
		for n in range(bas, e.bolum):
			if Y.has(n) and Y.has(n + 1):
				if e._yeni or Ayar.evren == 64:
					var o: Vector2 = e.ekran(Y[n])
					for i in range(1, 25):
						var q: Vector2 = e.ekran(GecisSinematik.rota_nokta(n, n + 1, e._yeni, i / 24.0))
						_nokta_cizgi(o, q, Color(0.95, 0.92, 0.85, 0.7), 6)
						o = q
				else:
					_nokta_cizgi(e.ekran(Y[n]), e.ekran(Y[n + 1]), Color(0.95, 0.92, 0.85, 0.55), 6)
		# tamamlanan yerler
		for n in range(bas, e.bolum + 1):
			if Y.has(n) and not (n == 1 and e.bolum == 10 and not e._yeni):
				_isaret(e.ekran(Y[n]), Color("8ad06a"), 3)
		var son: bool = h == 11 or h == 21 or h == 0
		var renk := Color("ff5a4a") if son else Color("ffd66e")
		# öndeki yol (soluk) ve arkada kalan yol (parlak): bezier örnekleri
		var u := yumusak(e._ucus_orani())
		var onceki: Vector2 = e.ekran(e._yol_nokta(0.0))
		for i in range(1, 41):
			var s := i / 40.0
			var cur: Vector2 = e.ekran(e._yol_nokta(s))
			if s <= u + 0.001:
				_nokta_cizgi(onceki, cur, renk, 4)
			else:
				_nokta_cizgi(onceki, cur, Color(1, 1, 1, 0.28), 8)
			onceki = cur
		# hedef
		if h > 0:
			var hp: Vector2 = e.ekran(e._b)
			var c: Color = Color("ff3a2a") if son else Color("ffd66e")
			if e._yeni:
				# v5.46: yumuşak nabız; Erisim.sakin() açıkken nabız yok, yanıp sönme yok
				var nb := HaritaEkrani.nabiz(e._t)
				_isaret(hp, c, 4)
				var r2 := 12.0 + 2.5 * nb
				var c2 := c
				c2.a = 0.75 + 0.2 * nb
				draw_arc(hp, r2, 0, TAU, 32, Color("05030a"), 3.0)
				draw_arc(hp, r2, 0, TAU, 32, c2, 1.5)
			else:
				var yanip := Erisim.bit(e._t, 3) == 0
				_isaret(hp, c if yanip else Color.WHITE, 4)
				var r := float((e._t * 2) % 48) / 2.0 + 6.0
				var cc := c
				cc.a = clampf(1.0 - (r - 6.0) / 24.0, 0.0, 1.0)
				draw_arc(hp, r, 0, TAU, 28, cc, 1.0)
		else:
			_isaret(e.ekran(e._b), Color("8ad06a"), 4)
		if e._t >= 240:
			_parcaciklar()
		# aracın yer gölgesi (gökte uçanlar)
		if (e._arac == "heli" or e._arac == "mekik") and e._arac_gorunur and e._t >= GecisSinematik.T_UCUS - 10:
			var g := Color(0, 0, 0, 0.32)
			e._puf(self, Vector2(HX + 4, GY + 2), 28.0 * e._arac_olcek, 4.0, g)

	func _isaret(p: Vector2, c: Color, r: int) -> void:
		if Ayar.evren == 64:
			CizHD.pul(self, p, r + 1.6, c)
			return
		draw_rect(Rect2(p - Vector2(r + 1, r + 1), Vector2(r * 2 + 3, r * 2 + 3)), Color("05030a"))
		draw_rect(Rect2(p - Vector2(r, r), Vector2(r * 2 + 1, r * 2 + 1)), c)

	func _nokta_cizgi(a: Vector2, b: Vector2, c: Color, adim: int) -> void:
		var d := a.distance_to(b)
		var n := int(d / 2.0)
		if Ayar.evren == 64:
			for i in range(0, n, 4 if adim > 4 else 2):
				var p1 := a.lerp(b, i * 2.0 / maxf(d, 1.0))
				var p2 := a.lerp(b, minf((i + 2) * 2.0 / maxf(d, 1.0), 1.0))
				draw_line(p1, p2, Color(0.02, 0.01, 0.04, c.a), 3.2, true)
				draw_line(p1, p2, c, 1.6, true)
			return
		for i in n:
			if (i / 2) % 2 == 1 and adim > 4:
				continue
			var p := a.lerp(b, i * 2.0 / maxf(d, 1.0)).floor()
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(4, 4)), Color(0.02, 0.01, 0.04, c.a))
			draw_rect(Rect2(p, Vector2(2, 2)), c)

	# ---- bulutlar (uzak: aracın arkasında; yakın: önünde) + geçiş örtüsü
	func _bulutlar(on: int) -> void:
		if e._t < 150:
			return
		var iz := clampf(float(e._t - 230) / 40.0, 0.0, 1.0)
		var uc := e._ucus_orani()
		var kay: Vector2 = e._p * e._z
		if on == 0:
			if iz > 0.0:
				_bulut_katmani(0, 0.35, 0.3, 0.30 * iz, kay)
		else:
			if iz > 0.0:
				_bulut_katmani(1, 0.9, 0.9, 0.22 * iz, kay)
			# kalkıştaki bulut örtüsü
			var o: float = e.bulut_orani()
			if o > 0.0:
				var c := e.orty_rengi()
				c.a = o * 0.92
				draw_rect(Rect2(Vector2.ZERO, Level.VIEW), c)
				for i in 14:
					var x := fposmod(i * 61.0 + e._t * (0.6 + (i % 3) * 0.4), 520.0) - 60.0
					var y := 30.0 + (i * 37) % 180
					var c2 := c
					c2.a = o * 0.8
					e._puf(self, Vector2(x, y), 54 + (i % 4) * 8, 18 + (i % 3) * 4, c2)

	func _bulut_katmani(derinlik: int, par: float, drift: float, alfa: float, kay: Vector2) -> void:
		var renk := Color(1, 1, 1)
		var golge := e._arac == "heli" or e._arac == "mekik"
		if e._arac == "kamyon":
			renk = Color("c8b48c") if derinlik == 0 else Color("18401c")
			alfa = 0.2 if derinlik == 0 else 0.7
			par = 0.5 if derinlik == 0 else 1.7
			drift = 0.4 if derinlik == 0 else 1.7
		elif e._arac == "tekne":
			renk = Color("cfe8ff")
			alfa = 0.13 if derinlik == 0 else 0.5
			par = 0.6 if derinlik == 0 else 1.5
			drift = 0.7 if derinlik == 0 else 1.9
		for c in e._bulutlar:
			if int(c[4]) != derinlik:
				continue
			var x := fposmod(float(c[0]) - kay.x * par * 0.5 - e._t * drift, 640.0) - 110.0
			var y := fposmod(float(c[1]) - kay.y * par * 0.4, 330.0) - 40.0
			var col := renk
			col.a = alfa
			e._puf(self, Vector2(x, y), float(c[2]), float(c[3]), col)
			if derinlik == 0 and golge:
				e._puf(self, Vector2(x + 14, y + 20), float(c[2]) * 0.9, float(c[3]) * 0.8, Color(0, 0, 0, alfa * 0.35))

	static func yumusak(a: float) -> float:
		return a * a * (3.0 - 2.0 * a)

	# ---- sinema şeritleri + panel zemini
	func _cerceve() -> void:
		var W := Level.VIEW.x
		draw_rect(Rect2(0, 0, W, 14), Color("05030a"))
		draw_rect(Rect2(0, 226, W, 14), Color("05030a"))
		draw_rect(Rect2(0, 14, W, 1), Color(1.0, 0.68, 0.36, 0.5))
		draw_rect(Rect2(0, 225, W, 1), Color(1.0, 0.68, 0.36, 0.5))
		# yazıların altı okunur olsun
		if e._t >= GecisSinematik.T_YAZI:
			if e._yeni:
				var lv := Rect2(6, 170, 224, 54)
				draw_rect(lv.grow(1), Color(0.02, 0.01, 0.05, 0.9))
				draw_rect(lv, Color(0.05, 0.07, 0.14, 0.86))
				draw_rect(Rect2(lv.position, Vector2(lv.size.x, 1)), Color(1.0, 0.82, 0.45, 0.9))
			else:
				draw_rect(Rect2(0, 168, 236, 58), Color(0.02, 0.01, 0.05, 0.72))
		if e._t >= GecisSinematik.T_PANEL - 10:
			var a := clampf(float(e._t - GecisSinematik.T_PANEL + 10) / 14.0, 0.0, 1.0)
			if ESKI_GECIS_V550:
				var r := Rect2(PX, 18, PW - 4, 204)
				draw_rect(r.grow(1), Color(0.02, 0.01, 0.05, 0.9 * a))
				draw_rect(r, Color(0.07, 0.05, 0.13, 0.84 * a))
				draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color(1.0, 0.82, 0.45, a))
			else:
				draw_texture(e._panel_tex, PANEL_YER, Color(1, 1, 1, a))
			# rozetler
			var n := mini(e.rozetler.size(), e._rozet_azami())
			for i in n:
				var t0: int = e._rozet_t0 + i * 34
				if e._t < t0:
					continue
				var y: float = e._rozet_y0 + i * (15.0 if ESKI_GECIS_V550 else 14.0)
				var info: Array = e.rozet_metni(e.rozetler[i])
				var c: Color = info[1]
				var gelis := clampf(float(e._t - t0) / 10.0, 0.0, 1.0)
				var parla := 0.35 + 0.65 * e._nabiz()
				draw_rect(Rect2(ETK_X - 4, y, DEGER_SAG - ETK_X + 8, 13), Color(0.12, 0.09, 0.2, 0.95 * gelis))
				var cc := c
				cc.a = (0.4 + 0.6 * parla) * gelis
				draw_rect(Rect2(ETK_X - 4, y, DEGER_SAG - ETK_X + 8, 13), cc, false, 1.0)
				e._rozet_yazi(i, str(info[0]), Vector2(ETK_X, y + 1), c, gelis)

	# ---- ip (sallanan): ip_nokta(f) üzerinden parçalı çizgi
	func _ip() -> void:
		if not e._ip_acik:
			return
		var onceki: Vector2 = e.ip_nokta(0.0)
		for k in range(1, 11):
			var p: Vector2 = e.ip_nokta(k / 10.0)
			draw_line(onceki + Vector2(0, 0), p, Color("14101c"), 3.0)
			draw_line(onceki + Vector2(1, 0), p + Vector2(1, 0), Color("c8b080"), 1.0)
			onceki = p
		draw_rect(Rect2(onceki - Vector2(1, 1), Vector2(4, 4)), Color("14101c"))


## Yumuşak kenarlı, satır satır çizilen elips (bulut, güneş, gölge, toz).
func _puf(c: CanvasItem, p: Vector2, w: float, h: float, col: Color) -> void:
	if Ayar.evren == 64:
		c.draw_set_transform(p, 0.0, Vector2(1.0, h / maxf(w, 0.1)))
		CizHD.bulut(c, Vector2.ZERO, w * 1.25, col)
		c.draw_set_transform(Vector2.ZERO)
		return
	var r := int(h)
	var i := -r
	while i <= r:
		var f := sqrt(maxf(0.0, 1.0 - pow(float(i) / maxf(h, 1.0), 2.0)))
		var yarim := w * f
		c.draw_rect(Rect2(floorf(p.x - yarim), floorf(p.y) + i, floorf(yarim * 2.0), 3), col)
		i += 3


var _rozet_yazilari: Array = []


## Rozet yazısı: Yazi düğümleri bir kez kurulur, sonra konumlanır.
func _rozet_yazi(i: int, metin: String, p: Vector2, c: Color, a: float) -> void:
	while _rozet_yazilari.size() <= i:
		var y := Yazi.new()
		y.color = c
		y.z_index = 5
		add_child(y)
		_rozet_yazilari.append(y)
	var yz: Yazi = _rozet_yazilari[i]
	if yz.text != metin:
		yz.text = metin
	yz.position = p
	yz.color = Color(c.r, c.g, c.b, a)
	yz.visible = a > 0.0
