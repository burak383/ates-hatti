## v5 motoru: oyuncunun görüntüsü. Oyuncunun durumundan (yerde, koşuyor,
## nişan, ateş, su, merdiven, ölüm) bir kare seçer; kareler eski
## oyununkiyle aynı (KLASİK "p_XX", KOMANDO "pg_*"). Atılırken arkada
## hayaletler bırakır, 2. oyuncuyu yeşile boyar, korumada yanıp söner.
## Ayrıca oyuncunun hasar kutusunu poza göre boyutlar.
## v5.19: suda yüzerken göğsüne kadar suya gömülür (dalınca yalnız miğfer
## görünür); elindeki silahın renginde boyanır (silah_boya.gdshader, 2.
## oyuncu rengi de aynı gölgelendiricide); yeni silahta kısa parlama.
## v5.20: doğuşta gökten ışık sütunu (DogusIsini) iner, karakter ışının
## içinde incecik belirip yerine oturur; ölü karakter yok olmadan önce
## yanıp söner.
## v5.31: akıcılık: koşu başlarken döngü hep 0. kareden başlar, dururken
## adım en yakın "ayaklar yerde" karesinde (0 ya da 12) 3-6 fizik karesinde biter;
## inişte kısa ezilme + toz, zıplama başında kısa uzama, ateşte 1 px itiş.
## Hepsi yalnız çizimdedir; fizik, hız ve vuruş kutuları değişmez.
## v5.36: koşuda ayak kayması giderildi: 40 karelik döngü (bacaklar da gerçek ara
## karelerle) ve KosFaz tablosu (kos_faz.gd): yere basan ayak temas boyunca dünyaya
## göre sabit (<= 1 px). Zıplama 5 bacak aşamalı (kalkış, dizler toplanır, toplu, açılır,
## iniş hazırlığı); nişan değişiminde (koşu, ayakta, havada) tek ara kare (2 fizik karesi).
class_name OyuncuGorunum
extends Node2D

const KOS := [0x01, 0x02, 0x03, 0x04, 0x02, 0x05]
const KOS_ATES := [0x06, 0x07, 0x08, 0x09, 0x07, 0x0a]
const KOS_YUKARI := [0x0c, 0x0d, 0x0e, 0x0f, 0x0d, 0x10]
const KOS_ASAGI := [0x11, 0x12, 0x13, 0x14, 0x12, 0x15]
const SU := [0x25, 0x26, 0x27, 0x28, 0x29, 0x2a, 0x2b]
const OLUM := [0x1e, 0x1f, 0x20, 0x21, 0x1e, 0x22]
const KOS_SATIR := {0x01: "n", 0x02: "n", 0x03: "n", 0x04: "n", 0x05: "n",
	0x06: "f", 0x07: "f", 0x08: "f", 0x09: "f", 0x0a: "f",
	0x0c: "u", 0x0d: "u", 0x0e: "u", 0x0f: "u", 0x10: "u",
	0x11: "d", 0x12: "d", 0x13: "d", 0x14: "d", 0x15: "d"}
const KOS_KARE := KosFaz.KARE       # v5.36: KOMANDO koşu döngüsündeki kare sayısı (40; v5.52 yeni Mavi: 8)
const HAVA_NISAN := ["y", "u", "f", "d", "f", "f", "a", "f", "f", "d", "f", "u", "y"]
const AYAK := 18.0                  # karelerin kökü ayağın bu kadar üstünde
## v5.43: KOMANDO (pg_*) ek hareket sayfası (araclar/grafik/v543/oyuncu_ek.py): takla, yatarak ateş,
## çapraz yukarı koşu (8), ayakta dik yukarı nişan, merdiven tırmanışı. true = v5.42 kareleri
## (Tabanca.KOMANDO_NAMLU_EK de devre dışı kalır). Öncü-07 / Kızıl kendi karelerini kullanır.
const ESKI_OYUNCU_EK := false
## v5.45: yeni Mavi Komando (mavi zırh, kırmızı omuz, plazma tüfeği; araclar/grafik/v545). true = v5.43 kareleri
## (KosFaz 40 karelik eski tablo, Tabanca eski namlu tabloları, eski HUD portresi, eski palet eşlemeleri).
## Öncü-07 / Kızıl Muhafız etkilenmez. Kare anahtarları aynı ("pg_*"): Sprites yeni kareleri harita.json ile bağlar.
const ESKI_MAVI_V545 := false
const BEKLE_N := 8 if ESKI_MAVI_V545 else 6          # nefes döngüsündeki kare sayısı
const TIRMAN_N := 6 if ESKI_MAVI_V545 else 8         # merdiven tırmanış kareleri
const TAKLA_AD := "pg_takla_%d"      # v5.45 (takla_b.gif, 16 kare): 0-2 çömelme, 3-6 yükseliş, 7-10 takla (top), 11-14 düşüş, 15 iniş
## ESKI_MAVI_V545 true ise v5.43 tablosu (8 kare): 0 çömelme, 1 sıçrama, 2 yükseliş, 3-5 takla, 6 düşüş, 7 iniş

# Suda yüzme (v5.19): çizim SU_BATMA px aşağı kayar; dalınca (dalgin) yalnız
# DALIS_GORUNUR px'i su yüzeyinin (SU_YUZEY) üstünde kalır. Yüzeyin altı
# region_rect ile kesilir.
const SU_BATMA := 20.0
const DALIS_GORUNUR := 5.0
const SU_ADIM := 3.5               # v5.31: suya batışta kare başına en çok px
const SU_YUZEY := -FizikKurucu.YUZEY

var oyuncu
var sprite: Sprite2D
var hd: Sprite2D
var kod := 0
var son_anahtar := ""               # v5.36: son çizilen karenin anahtarı
# v5.36: ATES_OYUNCU_IZ=DOSYA ortam değişkeni: her fizik karesinde "kare,oyuncu x,anahtar,sola,
# sprite x,yerde" satırı yazar (araclar/grafik/v536/ayak_iz.py ayak kaymasını ölçer).
static var _iz: FileAccess = null
static var _iz_acildi := false
var _kare := 0
var _kare_t := 0
var _kos := 0
var _adim_kesri := 0.0
var _golge: Polygon2D
var _olum_kare := 0
var _olum_t := 0
var _hayaletler: Array = []         # [Sprite2D, kalan kare, evren]
var _su_halka: SuHalkasi       # suyun yüzeyindeki küçük halka (yüzerken)
# v5.31: koşu fazı ve geçişler (yalnız çizim)
const KOS_DURGUN := 0
const KOS_KOSUYOR := 1
const KOS_DURUYOR := 2          # koşu bitti, bacaklar en yakın "ayak yerde" karesine varıyor
const INIS_K := [1.0, 0.8, 0.5, 0.2, -0.2, -0.08]     # iniş ezilmesi (yaylı dönüş, 6 kare)
const ZIPLA_K := [1.0, 0.65, 0.3]                     # zıplama başı uzaması (3 kare)
const ATIL_K := [1.0, 0.6, 0.25]                      # atılma başı / sonu (3 kare)
var _su_y := -AYAK              # çizilen su içi yüksekliği (yumuşatılmış)
var _kos_durum := KOS_DURGUN
var _kos_kare := 0              # çizilecek koşu karesi (0..KOS_KARE-1)
var _kos_dx := 0                # v5.36: koşuda ayağı kilitleyen yatay çizim düzeltmesi (px)
var _kos_goster := false        # bu karede koşu karesi (ya da duruş geçişi) çiziliyor
var _dur_f := 0.0
var _dur_hiz := 0.0
var _dur_t := 0
var _yerde_once := true
var _hava_t := 0
var _vy_son := 0.0
var _adim_yon := 0
var _fren := 0
var _omuz := 0.0
var _imza: Ekipman
class Ekipman extends Node2D:
	# Aynı iskelet üzerinde, çizim ölçeğinde elle tanımlı 13x12 portreler.
	const BAS := {
		"komando":[
			"   kkkkkkk   ",
			"  kblwwllbk  ",
			" kblhlbbllbk ",
			" klhbbbbbdbk ",
			" kbbddbbblbbk",
			" kddkkkddddd ",
			" kdbsksskkfk ",
			"  kdsksfkwsk ",
			"   kkksffsssk",
			"   kskkdksdk ",
			"   kddkksfsk ",
			"    kkkkkkk  "],
		"hayalet":[
			"   kkkkkkk   ",
			"  kdghhhhgk  ",
			" kdgghggggdk ",
			" kdgddddgggk ",
			" kddgkkkkkkk ",
			" kdgdktwwwwtk",
			" kgtgdkttttk ",
			" kdgddkkggdk ",
			"  kddgdkdggk ",
			"   kkdggdddk ",
			"   kttkddgk  ",
			"    kttkkk   "],
		"muhendis":[
			"   kkkkkkk   ",
			"  krraaaark  ",
			" kraagarrark ",
			" krrarrkrrrk ",
			" krrrkssskrrk",
			" krrksfffskr ",
			" krasksskkfk ",
			"  krskffkwsk ",
			"  krksffffssk",
			"  krksfsfssk ",
			"  krkssssfsk ",
			"   kkssskkk  "]}
	const PALET := {"k":Color("121323"),"d":Color("1a2941"),"g":Color("3b5068"),"h":Color("91c8ed"),"w":Color("ecffff"),"t":Color("06edd2"),"b":Color("2354a1"),"l":Color("438bfc"),"s":Color("d47b50"),"f":Color("ffbf87"),"r":Color("392535"),"a":Color("754050")}
	func _bas_ciz() -> void:
		if not BAS.has(kim):
			return
		draw_rect(Rect2(-4,-40,9,2),Color("121323"))
		draw_rect(Rect2(-6,-38,12,4),Color("121323"))
		for y in 12:
			var satir:String = BAS[kim][y]
			for x in satir.length():
				if satir[x]!=" ":
					draw_rect(Rect2(x-6,y-40,1,1),PALET[satir[x]])
	# Başın üst noktası duruşta -46, eğimli koşuda -42 ve atışta -41.
	static func bag(kare:String) -> Vector2:
		if kare.begins_with("pg_ates_"):
			return Vector2(2,-1)
		if kare.begins_with("pg_kos"):
			if "_d_" in kare or "_nd_" in kare or "_fd_" in kare:
				return Vector2(4,-2)
			if "_u_" in kare or "_nu_" in kare or "_fu_" in kare:
				return Vector2(1,-3)
			return Vector2(1,-5 if "_3_0" in kare else -6)
		return Vector2(0,-6)
	var kim := ""
	var faz := 0
	func _draw() -> void:
		var golge := Color("111727")
		var dalga: int = [0,-1,-2,-1,0,1,1,0][faz]
		var uc: int = [1,0,-1,-2,-1,0,1,1][faz]
		if kim == "muhendis":
			# Yüksek bağlı saç, bakır toka ve zırhlı omuzluk.
			for i in 13:
				var y := -40 + absi(i-4)/2 + roundi(lerpf(dalga,uc,i/12.0)*i/12.0)
				draw_rect(Rect2(-4-i,y,1,5-i/4),golge)
				draw_rect(Rect2(-4-i,y+1,1,2 if i<9 else 1),Color("76404c"))
			draw_rect(Rect2(-7,-39,2,4),Color("ffc338"))
			_bas_ciz()
			draw_rect(Rect2(-12,-30,8,6),golge)
			draw_rect(Rect2(-11,-30,6,4),Color("eb8117"))
			draw_rect(Rect2(-11,-30,6,1),Color("ffed83"))
			draw_rect(Rect2(-10,-26,5,1),Color("b35a1b"))
			draw_rect(Rect2(-9,-29,2,2),Color("fff3c4"))
			return
		var c := Color("ff342a") if kim=="komando" else Color("25f7d7")
		for i in 15:
			var y := -26 + roundi(lerpf(dalga,uc,i/14.0)*i/14.0) + (1 if i>8 else 0)
			draw_rect(Rect2(-3-i,y,1,4 if i<11 else 3),golge)
			draw_rect(Rect2(-3-i,y,1,2 if i<11 else 1),c)
			if i<10:
				draw_rect(Rect2(-3-i,y+2,1,1),c.darkened(0.45))
		_bas_ciz()
		draw_rect(Rect2(-5,-29,8,2),c)
		draw_rect(Rect2(-4,-27,6,1),c.darkened(0.42))

var _donanim: KosDonanimi

class KosDonanimi extends Node2D:
	var faz := 0
	var agir := false
	var kademe := 1
	var el := Vector2.ZERO
	var renk := Color.WHITE
	func _draw() -> void:
		var koyu := Color("121a31")
		# Omuz askısı, kemer tokası ve rüzgârda açılan iki kat kumaş.
		var dalga: int = [0,-1,-2,-1,0,1,2,1][faz]
		for i in 10:
			var y := -26 + roundi(dalga*i/9.0) + (1 if i>6 else 0)
			draw_rect(Rect2(-6-i,y,1,3),koyu)
			draw_rect(Rect2(-6-i,y,1,1),renk)
		for k in 6:
			draw_rect(Rect2(-5+k,-22+k,2,2),koyu)
			draw_rect(Rect2(-5+k,-22+k,1,1),Color("947558"))
		draw_rect(Rect2(-2,-17,4,2),Color("343648"))
		draw_rect(Rect2(-1,-17,2,1),Color("e5c080"))
		# Kalın ön eldiven ağır silahta namluya yaklaşır.
		var u := el.round()
		for h in range(kademe-1):
			draw_rect(Rect2(u+Vector2(2+h*3,-3),Vector2(3,3)),koyu)
			draw_rect(Rect2(u+Vector2(2+h*3,-2),Vector2(2,1)),renk)
		draw_rect(Rect2(u,Vector2(4,4 if agir else 3)),koyu)
		draw_rect(Rect2(u+Vector2(1,0),Vector2(2,2)),Color("977c61"))
		draw_rect(Rect2(u+Vector2(1,0),Vector2(2,1)),Color("e8b687"))

var alt_govde: Sprite2D
var _adim_son := Vector2.ZERO
var _inis_t := 0
var _inis_g := 1.0
var _zipla_t := 0
var _tepme_once := 0.0
var _tepme_t := 0
var _tepme_px := 1.0
var _dm_once := ""
var _atil_t := 0                # atılma başı: kısa yatay uzama
var _atil_son_t := 0            # atılma sonu: kısa toparlanma
# v5.36: nişan geçişi (koşu "kos", ayakta "dur", havada "hava"): gösterilen konum zincirde
# bir adımsa yarım kare, daha uzaksa zincirin ortasındaki poz 2 fizik karesi gösterilir.
var _gc_grup := ""
var _gc_poz := 0
var _gc_t := 0
var _gc_goster := Vector2i.ZERO
var _gc_son := -10
# v5.40: kullanıcının komando kareleri (assets/v57/sprite/pg_bekle_*, pg_ates_*, pg_sendele_*, pg_olum_*)
const BEKLE_GECIKME := 24       # kare: ayakta hareketsiz bu kadar durunca nefes döngüsü başlar
const BEKLE_KARE_SURE := 10     # fizik karesi / nefes karesi (8 kare = 1,33 sn)
const SENDELE_SURE := 12        # kare (0,2 sn): ölümcül olmayan vurulma sendelemesi
# Ağır silahta (roket, yayılım sv3, seken bomba) ayakta ateşte geriye yaslanma: [ates karesi, süre]
const AGIR_ATES_ESKI := [[3, 1], [4, 2], [5, 3], [6, 2], [7, 2]]
const AGIR_ATES_YENI := [[1, 1], [2, 2], [3, 3], [4, 2], [5, 2]]       # v5.45: SHOOT 6 kare (yeni ates_0..5)
const AGIR_ATES := AGIR_ATES_ESKI if ESKI_MAVI_V545 else AGIR_ATES_YENI
const HAFIF_ATES := 3 if ESKI_MAVI_V545 else -1     # hafif silahta ayakta ateş karesi (yeni: ayakta karesi + 1 px itiş)
var _bekle_t := 0
var _sendele_t := 0
var _ates_say := -1             # ağır silah ateş animasyonunun başından beri kare (-1: yok)
var _olum_say := 0              # vuruldu başından beri kare
var _yer_say := -1              # yerde_olu başından beri kare
var _parla_t := 0              # yeni silah parlamasının kalan karesi
var _parla_renk := Color.WHITE


# Silah boyası: hem silahı rengine boyar hem 2. oyuncunun renklerini
# (maviler yeşile, kırmızılar sarıya) çevirir. Eskiden 2. oyuncu için
# kodla üretilen ayrı bir gölgelendirici vardı; ikisi tek dosyada birleşti.
const SILAH_BOYA := preload("res://oyun/oyuncu/silah_boya.gdshader")
var _boya: ShaderMaterial
var _eski_bir := ""
var _eski_iki := ""
var _eski_tip := -1                 # v5.41: görünüm seçimi değişince malzeme yenilenir
var _vurul_parla := false           # v5.41: o7 / km vurulma beyaz parlaması
var _bekle_ozel_t := 0              # v5.41: o7 / km nefes sayacı


var _eklem := preload("res://oyun/oyuncu/eklem.gd").new()
var _itme := 0.0
var _darbe_say := 0
var _darbe_yon := 0.0
var _donus_kare := 0
var _dinlenme := 0

# Yalnız görünüm. İlk sıçrama adımında diz kırılır, hız ve hasar kutusu değişmez.
func _poz_1020(o, su: bool) -> void:
	if su or o.dm.ad!="oyun" or _belir_t>0 or not o.canli() or Erisim.sakin():
		_dinlenme = 0
		_darbe_say = 0
		_donus_kare = 0
		_itme = 0.0
		return
	var yerde: bool = o.is_on_floor()
	var yon := -1.0 if o.sola else 1.0
	var n := -1
	var atis: bool = o.tabanca.geri_tepme>0
	if not yerde:
		_donus_kare = 0
		# Özgün takla ve dikey tüfek pozlarını kesme.
		if o.zipliyor and HAVA_NISAN[clampi(o.nisan,0,12)]=="f" and not son_anahtar in ["pg_takla_7","pg_takla_8","pg_takla_9","pg_takla_10"]:
			n = 0 if _hava_t==1 else 1+_zip_asama(o)
	elif _inis_t>=2 and not atis and not o.yatiyor() and kod==8:
		n = 6 if _inis_t>=4 else 7
	elif _kos_goster and KOS_SATIR.has(kod):
		if _donus_kare>0:
			n = 16
		elif o.girdi.basili(Girdi.ASAGI) and not atis:
			n = 8+_kos_kare%8
	_donus_kare = maxi(0,_donus_kare-1)
	if n>=0:
		_eklem.uygula(sprite,n,Gorunum.isik_rengi(o.no))
	var sakin: bool = yerde and not atis and kod==8 and not _kos_goster and _darbe_say==0 and _inis_t==0
	_dinlenme = (_dinlenme+1)%360 if sakin else 0
	if _dinlenme>36:
		var nefes := sin((_dinlenme-36)*TAU/108.0)
		sprite.scale.y = 1.0+nefes*0.011
		sprite.position.y = -AYAK*sprite.scale.y
	# Darbe omuzdan yayılır, namlu yönünün tersine kısa bir yay çıkışı.
	var tep := _itme
	_itme *= 0.68 if _agir_silah(o) else 0.52
	if _itme < 0.02:
		_itme = 0.0
	if not o.yatiyor() and (tep>0 or _darbe_say>0):
		var aci := -yon*tep*0.045
		if _darbe_say>0:
			var katsayi: float = [1.0,0.86,0.61,0.35,0.1,-0.12,-0.08,0.0][8-_darbe_say]
			aci += katsayi*_darbe_yon*0.116
		sprite.skew += aci
		if not alt_govde.visible and not _eklem.visible:
			sprite.position.x += AYAK*aci
	_darbe_say = maxi(0,_darbe_say-1)


func _ready() -> void:
	# Ayak altına sabit, pikselli temas gölgesi. Kenarlarda karakterin yönünü bozmaz.
	_golge = Polygon2D.new()
	_golge.polygon = PackedVector2Array([Vector2(-11,0), Vector2(-6,-1), Vector2(6,-1),
		Vector2(11,0), Vector2(11,1), Vector2(6,2), Vector2(-6,2), Vector2(-11,1)])
	_golge.color = Color(0.018, 0.02, 0.06, 0.53)
	_golge.visible = false
	add_child(_golge)
	for i in 5:
		var g := Sprites.make_sprite()
		g.top_level = true
		g.z_index = -1
		# Hayaletler top_level olduğundan fizik ara değerlemesi onları (0,0)'dan
		# kaydırırdı; kapalı (v5.19).
		g.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(g)
		_hayaletler.append([g, 0, -1])
	sprite = Sprites.make_sprite()
	sprite.position = Vector2(0, -AYAK)
	add_child(sprite)
	alt_govde = Sprites.make_sprite()
	alt_govde.visible = false
	add_child(alt_govde)
	add_child(_eklem)
	_eklem.visible = false
	_imza = Ekipman.new()
	add_child(_imza)
	_donanim = KosDonanimi.new()
	add_child(_donanim)
	_donanim.visible = false
	_su_halka = SuHalkasi.new()
	_su_halka.position = Vector2(0, SU_YUZEY)
	_su_halka.visible = false
	add_child(_su_halka)
	_boya = ShaderMaterial.new()
	_boya.shader = SILAH_BOYA
	Gorunum.boya_uygula(_boya, oyuncu.no)       # v5.41: seçili görünümün paleti / tonu
	_secimi_sakla()
	sprite.material = _boya
	alt_govde.material = _boya
	for g in _hayaletler:
		g[0].material = _boya


# Elindeki silahın rengini gölgelendiriciye verir: boyanacak bölge namlu
# çizgisidir (a: namlu ucu, b: geriye doğru `boy` px; çapraz nişanda daha uzun).
# "normal" silahta ve atılma / koşu dışı durumlarda boya kapalıdır (guc 0).
func _silah_boya(o) -> void:
	var v: SilahVerisi = o.tabanca.veri()
	var guc := 0.0 if v.kimlik == "normal" or not o.dm.ad in ["oyun", "atil"] else 0.85
	_boya.set_shader_parameter("guc", guc)
	_boya.set_shader_parameter("atil_izi", son_anahtar == "pg_atil_2" and not ESKI_MAVI_V545)
	if guc == 0.0:
		return
	var egimde: bool = v.yayilim == 0.0 and o.egimde()
	var namlu: Vector2 = o.tabanca.namlu_konum(o.nisan, egimde, o.tabanca.durum(), o.no)
	var yon := Vector2.from_angle(deg_to_rad(Tabanca.aci_derece(o.nisan, egimde)))
	var uc: Vector2 = (namlu - yon * 2.0 - sprite.position) / sprite.scale
	_boya.set_shader_parameter("a", uc)
	var boy := 30.0 if absf(yon.x) > 0.3 and absf(yon.y) > 0.3 else 24.0
	_boya.set_shader_parameter("b", uc - yon * boy)
	_boya.set_shader_parameter("renk", v.renk)


const BELIRME := 12     # kare: doğuşta karakterin ışının içinde incecik belirme süresi
var _belir_t := 0


# v5.20: doğuş (bölüm başı, can kaybı, çukurdan kurtulma). Gökten ışık sütunu
# iner; karakter ince başlayıp (_belir_t) yerine oturur. Sütunun rengi 1.
# oyuncuda mavi, 2.'de yeşildir.
func dogus_efekti() -> void:
	_belir_t = BELIRME
	var o = oyuncu
	var e := DogusIsini.new()
	e.position = o.global_position
	e.ust = o.dunya.cam.y - o.global_position.y - 8.0
	e.renk = Gorunum.isik_rengi(o.no)
	o.dunya.efektler.add_child(e)
	HDIsik.parla(o.global_position + Vector2(0, -18), e.renk, 1.4, 20, 0.5)


# Yeni silah alınca karakter silahın renginde parlar (v5.19).
## v5.40: ölümcül olmayan vuruluşta kısa sendeleme (yalnız ayakta, hareketsiz ve ateş etmiyorsa
## çizilir; kontrolü kilitlemez, hareket / ateş hemen iptal eder).
func sendele(yon := 0.0) -> void:
	_darbe_say = 8
	_darbe_yon = yon if yon != 0.0 else (1.0 if oyuncu.sola else -1.0)
	_sendele_t = SENDELE_SURE


func silah_parla(renk: Color) -> void:
	_parla_renk = renk
	_parla_t = 28


func _secimi_sakla() -> void:
	_eski_bir = Ayar.gorunum[0]
	_eski_iki = Ayar.gorunum[1]
	_eski_tip = Ayar.karakter


func guncelle(_delta: float) -> void:
	var hd_gorunurdu := hd != null and hd.visible
	if hd_gorunurdu:
		hd.hide()
	_hayaletleri_isle()
	var o = oyuncu
	if _eski_bir!=Ayar.gorunum[0] or _eski_iki!=Ayar.gorunum[1] or _eski_tip!=Ayar.karakter:
		_secimi_sakla()
		Gorunum.boya_uygula(_boya, o.no)
	var h: float = 32.0 + (Oyuncu.BAS_PAYI_PG if Ayar.karakter_onek() == "pg" else 0.0)
	_kos_dx = 0
	match o.dm.ad:
		"oyun", "atil", "merdiven":
			_kod_hesapla()
			if o.yatiyor() or (o.dm.ad=="atil" and o.kayiyor):
				h = 13.0
			elif not o.is_on_floor() and o.zipliyor:
				h = 22.0
		"vuruldu", "yerde_olu":
			_olum_say += 1
			_yer_say = _yer_say + 1 if o.dm.ad == "yerde_olu" else -1
			_olum_t -= 1
			if _olum_t <= 0:
				_olum_t = 6
				_olum_kare = mini(_olum_kare + 1, 5)
			kod = OLUM[_olum_kare]
		_:
			kod = 0
	if not o.dm.ad in ["oyun", "atil"]:
		_kos_durum = KOS_DURGUN
	if o.dm.ad == "vuruldu" and o.dm.kare == 1:
		_olum_kare = 0
		_olum_t = 6
		_olum_say = 0
		_yer_say = -1
	_gecisleri_izle(o)
	# Suda yüzerken hasar kutusu aşağıda görünen kısma göre boyutlanır (aşağıda).
	var suda_yuzuyor: bool = o.suda and o.canli() and o.dm.ad == "oyun"
	if not suda_yuzuyor:
		Kutular.boyutla(o.hasar_kutusu, Rect2(-5, 3.0 - h, 10, h))
	_golge.visible = o.dm.ad == "oyun" and o.is_on_floor() and not o.suda and not o.egimde()
	_su_halka.visible = suda_yuzuyor
	_imza.visible = false
	_eklem.visible = false
	sprite.position = Vector2(float(_kos_dx) * (-1.0 if o.sola else 1.0), -AYAK)
	sprite.scale = Vector2.ONE
	sprite.rotation = 0.0
	sprite.skew = 0.0
	if _belir_t > 0:
		_belir_t -= 1
	# Ölü karakter, yok olmadan önceki son anlarda (1,15 sn sonrası) yanıp söner.
	var soner: bool = o.dm.ad == "yerde_olu" and o.dm.sure > 1.15 and Erisim.bit(o.dunya.frame, 1)
	# Koruma süresince karakter ve animasyonu sürekli görünür.
	var korunuyor: bool = o.koruma > 0.0 and o.canli() and _belir_t <= 0
	alt_govde.visible = false
	_donanim.visible = false
	if kod == 0 or soner:
		sprite.visible = false
		return
	son_anahtar = _anahtar()
	Sprites.show(sprite, son_anahtar, o.sola)
	_iz_yaz(o)
	# Doğuş belirmesi: önce ince ve uzun, sonra normal boya iner.
	if _belir_t > 0:
		var k := float(_belir_t) / BELIRME
		sprite.scale = Vector2(1.0 - 0.7 * k, 1.0 + 0.9 * k)
		# v5.31: ölçek çapa noktasında uygulanır; ayak yerde kalsın (eskiden ilk karelerde
		# 15 px yere gömülüyordu)
		sprite.position.y = -AYAK * sprite.scale.y
	if not suda_yuzuyor:
		_su_y = -AYAK
	if suda_yuzuyor and not sprite.region_enabled and sprite.texture != null:
		# v5.45: ayrı kare (assets/v545) bütün dokuyu kapsayan region ile kesilir (su yüzeyinin altı gizlenir)
		sprite.region_enabled = true
		sprite.region_rect = Rect2(Vector2.ZERO, sprite.texture.get_size())
	if suda_yuzuyor and sprite.region_enabled:
		# Göğse kadar suya gömül, 24 karede bir 1 px hafif sallan; dalınca
		# yalnız miğfer görünsün. Su yüzeyinin altı kesilir ve hasar kutusu
		# görünen kısma küçülür.
		# v5.31: çizim hedef yüksekliğe en çok SU_ADIM px/kare ile iner (suya
		# girişte / dalışta 20 px'lik ani sıçrama olmasın); hasar kutusu eskisi gibi
		# doğrudan hedefe göre boyutlanır.
		var hedef_y: float = -AYAK + SU_BATMA + su_sallanma(o.dunya.frame)
		if o.dalgin():
			hedef_y = SU_YUZEY - DALIS_GORUNUR - sprite.offset.y
		_su_y = move_toward(_su_y, hedef_y, SU_ADIM)
		sprite.position.y = _su_y
		var ust: float = sprite.position.y + sprite.offset.y
		var tam: float = sprite.region_rect.size.y
		sprite.region_rect.size.y = clampf(SU_YUZEY - ust, 0.0, tam)
		var ust_h: float = hedef_y + sprite.offset.y
		var gorunur_h := clampf(SU_YUZEY - ust_h, 0.0, tam)
		Kutular.boyutla(o.hasar_kutusu, Rect2(-5, ust_h + 2.0, 10, maxf(gorunur_h - 2.0, 6.0)))
	_ezilme_uygula(o, suda_yuzuyor)
	_agirlik(o, suda_yuzuyor)
	_ayir(o)
	_poz_1020(o, suda_yuzuyor)
	_silah_boya(o)
	# kalkan: eski oyundaki gibi renk yanıp söner
	sprite.modulate = Color(1.6, 1.3, 0.6) if o.kalkan > 0.0 and Erisim.bit(o.dunya.frame, 2) else Color.WHITE
	if _vurul_parla:
		sprite.modulate = Color(3, 3, 3)
	# Yeni silah parlaması: 28 kare boyunca dört karede bir silah renginde göz kırpar.
	if _parla_t > 0:
		_parla_t -= 1
		if Erisim.bit(_parla_t, 2):
			sprite.modulate = Color(1, 1, 1).lerp(_parla_renk * 2.2, 0.55)
	if korunuyor:
		# Kalkan halkası korumayı zaten gösterir. Oyuncuyu kare atlayarak gizleme.
		sprite.modulate.a = 0.96 if Erisim.sakin() or Erisim.yumusak() else 0.95 + 0.05 * sin(o.dunya.frame * TAU / 64.0)

	if _eklem.visible:
		_eklem.modulate = sprite.modulate
	if alt_govde.visible:
		alt_govde.modulate = sprite.modulate
		_donanim.modulate = sprite.modulate
	if o.dm.ad == "oyun" and not o.suda and _belir_t <= 0 and (alt_govde.visible or son_anahtar.begins_with("pg_bekle") or son_anahtar.begins_with("pg_08") or son_anahtar.begins_with("pg_ates_")):
		_imza.kim = Gorunum.secili(o.no)
		_imza.visible = _imza.kim in ["komando","hayalet","muhendis"]
		if _imza.visible:
			_imza.scale.x = -1 if o.sola else 1
			_imza.modulate = sprite.modulate
			var bag := Ekipman.bag(son_anahtar)
			_imza.position = Vector2(sprite.position.x+bag.x*_imza.scale.x,bag.y+sprite.position.y+AYAK)
			var yeni_faz:int = 0 if Erisim.sakin() else ((_kos_kare+1)%8 if alt_govde.visible else (o.dunya.frame / 10)%8)
			if _imza.faz!=yeni_faz or _imza.get_meta("once","")!=_imza.kim:
				_imza.faz = yeni_faz
				_imza.set_meta("once",_imza.kim)
				_imza.queue_redraw()
	if Ayar.evren == 64:
		if hd==null:
			hd=preload("res://oyun/oyuncu/hd_komando.gd").new()
			add_child(hd)
		var onceki_atlas: Texture2D = hd.texture
		hd.pose(o,son_anahtar,_kos_goster,floori(_kos_kare*8./KOS_KARE),sprite.modulate,_kos if _kos_durum == KOS_KOSUYOR else -1)
		if suda_yuzuyor:
			hd.su(SU_YUZEY, sprite.position.y + sprite.offset.y, o.dalgin())
		if _belir_t > 0:
			hd.scale *= Vector2(1.0 - 0.24 * _belir_t / BELIRME,1.0)
		# Atlas değişince piksel boyu da değişir. Eski ölçeği yeni bölgeye taşıma.
		if not hd_gorunurdu or hd.texture != onceki_atlas:
			hd.reset_physics_interpolation()
		sprite.hide()
		alt_govde.hide()
		_eklem.hide()
		_donanim.hide()
		_imza.hide()


# Yüklenmiş tek kareyi kemerde iki bölgeye ayır. Doku ve çarpışma sabit kalır.
func _ayir(o) -> void:
	if not _kos_goster or not o.is_on_floor() or o.suda or o.dm.ad != "oyun" or _belir_t > 0:
		return
	if not sprite.visible or sprite.region_enabled or not "_kos" in son_anahtar or sprite.texture == null:
		return
	if not Erisim.sakin() and (_donus_kare>0 or (o.girdi.basili(Girdi.ASAGI) and o.tabanca.geri_tepme<=0)):
		return
	var kes := roundi(2.0 - sprite.offset.y)
	var boy := sprite.texture.get_height()
	var en := sprite.texture.get_width()
	if kes < 8 or boy-kes < 6 or sprite.scale != Vector2.ONE:
		return
	alt_govde.texture = sprite.texture
	alt_govde.region_enabled = true
	alt_govde.region_rect = Rect2(0,kes,en,boy-kes)
	alt_govde.flip_h = sprite.flip_h
	alt_govde.offset = sprite.offset + Vector2(0,kes)
	alt_govde.position = sprite.position
	alt_govde.visible = true
	_donanim.visible = true
	_donanim.scale.x = -1 if o.sola else 1
	_donanim.position.y = 0
	_donanim.position.x = sprite.position.x
	_donanim.renk = Gorunum.isik_rengi(o.no).darkened(0.24)
	_donanim.faz = 0 if Erisim.sakin() else _kos_kare%8
	_donanim.agir = _agir_silah(o)
	_donanim.kademe = o.silah_seviye
	var namlu := Tabanca.namlu_konum(o.nisan,o.egimde(),o.tabanca.durum(),o.no)
	_donanim.el = Vector2(0,-21).lerp(Vector2(absf(namlu.x),namlu.y),0.61 if _donanim.agir else 0.44)-Vector2(2,0)
	_donanim.queue_redraw()
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0,0,en,kes)
	if Erisim.sakin():
		return
	# Adım ile silahın itişini ayır. Kemer hizasındaki fark bir pikseli aşmaz.
	var taraf := -1.0 if o.sola else 1.0
	var agir := _agir_silah(o)
	var vurus := _tepme_t > 0
	alt_govde.position.x -= roundf(_omuz*AYAK)
	if vurus:
		alt_govde.position.x += taraf * _tepme_px
	sprite.position.x = alt_govde.position.x + clampf(sprite.position.x-alt_govde.position.x,-1,1)
	sprite.skew = clampf(_omuz + taraf*(0.045 if agir else 0.0),-0.13,0.13)
	# 8 ayak pozu x 2 üst gövde fazı. Temas kilidi alt gövdede korunur.
	var ara := kos_pozu(_kos,_adim_kesri)
	var salinim: float = [0,1,2,2,1,0,-1,-2,-2,-1,0,1,1,0,-1,-1][ara]
	sprite.skew += taraf * salinim * (0.009 if agir else 0.017)
	_donanim.position.y = -1 if ara in [2,3,10,11] else 0
	_donanim.position.x += taraf * roundf(salinim * 0.5)
	if vurus:
		sprite.skew -= taraf * (0.065 if agir else 0.035)


# Suda yüzen oyuncunun hafif aşağı yukarı sallanması: 24 karede bir 0 / 1 px.
# (Kutu ve silah ucu da aynı değeri kullanabilsin diye static.)
static func su_sallanma(kare: int) -> float:
	return 1.0 if (kare / 24) % 2 == 1 else 0.0


## v5.31: koşu bitince bacakların varacağı kare ve süre. Hedef 0. ya da 12. kare
## (ayakta duruşa en çok benzeyen geniş duruşlar); adım hep ileri tamamlanır
## (bacaklar geri yürümesin), en çok 6 karede ve en çok kare başına 2 kare hızla.
## 1 kare ya da daha yakınsa geçiş gerekmez. Dönüş: geçiş başladı mı.
static func kos_pozu(mesafe: int, kesir: float) -> int:
	return floori(fposmod(mesafe+kesir,KosFaz.DONGU)*16.0/KosFaz.DONGU)

func _durus_planla() -> bool:
	if not ESKI_MAVI_V545:
		return false        # v5.45: kosu karelerinde "ayaklar yerde" duruş karesi yok; doğrudan ayakta karesi
	var f: int = KosFaz.kare(_kos)
	var n: int = (20 - f % 20) % 20
	if n < 3:
		return false
	_dur_t = clampi(ceili(n * 0.36), 3, 6)
	_dur_f = float(f)
	_dur_hiz = float(n) / _dur_t
	return true


## v5.31: yerden kopma / yere değme / ateş itişi için sayaçları işletir.
func _gecisleri_izle(o) -> void:
	var yerde: bool = o.is_on_floor()
	var oyunda: bool = o.dm.ad == "oyun" and kod != 0
	if not yerde:
		_hava_t += 1
		_vy_son = o.velocity.y
		if _yerde_once and oyunda and o.zipliyor and o.velocity.y < 0.0:
			_zipla_t = ZIPLA_K.size()
	elif not _yerde_once:
		# yere değdi: yeterince uzun süre düşüldüyse ezilme + toz
		if oyunda and not o.suda and o.dunya.fizik.kod_px(o.global_position + Vector2(0, -4)) != 4 \
				and _hava_t >= 4 and _vy_son > 100.0:
			_inis_g = clampf((_vy_son - 100.0) / 140.0, 0.4, 1.0)
			_inis_t = INIS_K.size()
			if _inis_g > 0.75:
				var t := IniszToz.new()
				t.position = o.global_position
				o.dunya.efektler.add_child(t)
		_hava_t = 0
		_zipla_t = 0
	_yerde_once = yerde
	var tepme: float = o.tabanca.geri_tepme
	if tepme > _tepme_once + 0.0001:
		_tepme_t = o.tabanca.tepme_kare       # v5.35: silaha göre itiş (lazer yok, roket belirgin)
		_tepme_px = float(o.tabanca.tepme_px)
		_itme = (1.0 if _agir_silah(o) else 0.56) if _tepme_t>0 else 0.0
		_ates_say = 0 if _agir_silah(o) else -1     # v5.40: ağır silah yaslanma dizisi
	elif _ates_say >= 0:
		_ates_say += 1
		var top := 0
		for a in AGIR_ATES:
			top += int(a[1])
		if _ates_say >= top:
			_ates_say = -1
	_tepme_once = tepme
	if o.dm.ad == "atil" and _dm_once != "atil":
		_atil_t = ATIL_K.size()
	elif o.dm.ad == "oyun" and _dm_once == "atil":
		_atil_son_t = ATIL_K.size()
	_dm_once = o.dm.ad
	if o.dm.ad != "oyun":
		_inis_t = 0
		_zipla_t = 0
		_tepme_t = 0
	if o.dm.ad != "atil":
		_atil_t = 0
	if o.dm.ad != "oyun":
		_atil_son_t = 0


## v5.31: ezilme / uzama ölçeği ve ateş itişi. Ayak hep yerde kalır
## (ölçek çapa noktasında uygulandığından konum ölçekle birlikte kaydırılır);
## ölçekler küçük ve birkaç kare sürer. Suda ve doğuş belirmesinde uygulanmaz.
func _ezilme_uygula(o, suda_yuzuyor: bool) -> void:
	if suda_yuzuyor or _belir_t > 0:
		return
	var k := 0.0      # >0 ezilme, <0 uzama
	if _inis_t > 0:
		k = INIS_K[INIS_K.size() - _inis_t] * _inis_g * 0.08
		_inis_t -= 1
	elif _zipla_t > 0:
		k = -ZIPLA_K[ZIPLA_K.size() - _zipla_t] * 0.08
		_zipla_t -= 1
	if k != 0.0:
		sprite.scale = Vector2(1.0 + k, 1.0 - k)
		sprite.position.y = -AYAK * sprite.scale.y
	elif _atil_t > 0:
		# atılma başı: öne doğru yatay uzama
		var q: float = ATIL_K[ATIL_K.size() - _atil_t]
		sprite.scale = Vector2(1.0 + 0.10 * q, 1.0 - 0.06 * q)
		sprite.position.y = -AYAK * sprite.scale.y
		_atil_t -= 1
	elif _atil_son_t > 0:
		# atılma sonu: hafif dikleşme
		var q: float = ATIL_K[ATIL_K.size() - _atil_son_t]
		sprite.scale = Vector2(1.0 - 0.05 * q, 1.0 + 0.05 * q)
		sprite.position.y = -AYAK * sprite.scale.y
		_atil_son_t -= 1
	if _tepme_t > 0:
		sprite.position.x += _tepme_px if o.sola else -_tepme_px
		_tepme_t -= 1



# Ayak temasını ve namlu hesabını koruyarak yön değişiminde gövdeyi yatır.
func _agirlik(o, su: bool) -> void:
	if su or o.dm.ad != "oyun" or Erisim.sakin():
		_adim_yon = 0
		_omuz = 0
		_fren = 0
		return
	var yon := int(signf(o.velocity.x)) if o.is_on_floor() else 0
	if _adim_yon != 0 and yon != _adim_yon and o.is_on_floor():
		_fren = 5
		if yon != 0:
			_donus_kare = 3
			var toz := IniszToz.new()
			toz.position = o.global_position
			o.dunya.efektler.add_child(toz)
	_adim_yon = yon
	var hedef := yon * (0.079 if _agir_silah(o) else 0.064) if _kos_goster else 0.0
	if _fren > 0:
		hedef *= 2.0
		_fren -= 1
	if _tepme_t > 0:
		hedef += (1.0 if o.sola else -1.0) * minf(0.09, _tepme_px * 0.032)
	_omuz = lerpf(_omuz, hedef, 0.48)
	sprite.skew = _omuz
	sprite.position.x += roundf(_omuz * AYAK)


func _kod_hesapla() -> void:
	_kos_dx = 0
	var o = oyuncu
	var g: Girdi = o.girdi
	var ates: bool = o.tabanca.geri_tepme > 0.0
	var hareket := g.yatay() != 0.0
	if o.dm.ad == "merdiven":
		kod = 0x18
		_kos_durum = KOS_DURGUN
		return
	if o.suda:
		_kos_durum = KOS_DURGUN
		var y := 2 if g.basili(Girdi.ASAGI) else 0
		if ates and y == 0:
			y = 4
			if g.basili(Girdi.YUKARI):
				y = 6 if hareket else 5
		kod = SU[y]
		return
	if o.dm.ad == "atil":
		kod = KOS[3]
		_kos_durum = KOS_DURGUN
		return
	if not o.is_on_floor():
		if not hareket or _kos_durum == KOS_DURUYOR:
			_kos_durum = KOS_DURGUN
		if o.zipliyor:
			_kare_t += 1
			if _kare_t >= 5:
				_kare_t = 0
				_kare = (_kare + 1) % 4
			kod = 0x1a + _kare
		else:
			kod = 0x01
		return
	var yon_tusu: bool = g.basili(Girdi.ASAGI) or g.basili(Girdi.YUKARI)
	_kos_goster = false
	if hareket:
		# v5.31: durgundan başlarken döngü 0. kareden (ayakta duruşa en yakın) başlar;
		# duruş geçişi yarıda kalmışsa bacaklar bulundukları fazdan sürer.
		if _kos_durum == KOS_DURGUN:
			_kos = -1
		elif _kos_durum == KOS_DURUYOR:
			_kos = KosFaz.faz_bul(posmod(roundi(_dur_f), KOS_KARE)) - 1
		# Faz tablosu piksel cinsinden. İlk kare korunur, sonraki adımlar hıza uyar.
		if _kos_durum != KOS_KOSUYOR:
			_adim_kesri = 1.0
		else:
			# Duvara dayanınca yürüyüşü dondur, yavaşlama ve eğimlerde gerçek mesafeyi kullan.
			_adim_kesri += minf(3.0,absf(o.global_position.x-_adim_son.x))
		_adim_son = o.global_position
		_kos_durum = KOS_KOSUYOR
		var adim := floori(_adim_kesri)
		_kos += adim
		_adim_kesri -= adim
		var onceki_kare := _kos_kare
		_kos_kare = KosFaz.kare(_kos)
		if _kos_kare != onceki_kare and KosFaz.temas(_kos_kare):
			o.dunya.ses("step")     # v5.53 P7: ayak yere basınca kısık bot adımı
		_kos_dx = KosFaz.dx(_kos)
		_kos_goster = true
		_kare_t += 1
		if _kare_t >= 6:
			_kare_t = 0
			_kare = (_kare + 1) % 6
	else:
		_kare_t = 0
		_kare = 2
		if _kos_durum == KOS_KOSUYOR:
			_kos_durum = KOS_DURUYOR if not yon_tusu and _durus_planla() else KOS_DURGUN
		if _kos_durum == KOS_DURUYOR:
			if yon_tusu:
				_kos_durum = KOS_DURGUN
			else:
				_dur_f += _dur_hiz
				_dur_t -= 1
				_kos_kare = posmod(roundi(_dur_f), KOS_KARE)
				_kos_goster = true
				if _dur_t <= 0:
					_kos_durum = KOS_DURGUN
	if g.basili(Girdi.ASAGI) or g.basili(Girdi.YUKARI):
		if hareket:
			kod = (KOS_ASAGI if g.basili(Girdi.ASAGI) else KOS_YUKARI)[_kare]
		else:
			var s := 0 if g.basili(Girdi.ASAGI) else 2
			if g.basili(Girdi.ASAGI) and o.egimde():
				s = 4
			if ates:
				s += 1
			kod = [0x16, 0x17, 0x18, 0x19, 0x23, 0x24][s]
	elif ates:
		kod = KOS_ATES[_kare] if _kos_goster else 11
	else:
		kod = KOS[_kare] if _kos_goster else 8


## Seçilen görünümde (AYARLAR > KARAKTER) karenin anahtarı.
func _anahtar() -> String:
	var o = oyuncu
	var pal := 0
	var pre: String = Ayar.karakter_onek()
	if Gorunum.ozel(o.no):
		return _anahtar_ozel(o, Gorunum.onek(o.no))
	# v5.45: atılma (DASH 5 kare, süreye göre) ve yüzme (SWIM 8 kare; yukarı ateşte dik yukarı nişan karesi)
	if not ESKI_MAVI_V545 and pre == "pg" and Sprites.has("pg_atil_0"):
		if o.dm.ad == "atil":
			if o.kayiyor and Sprites.has("pg_yatis_0"):
				return "pg_yatis_%d" % [0,2,3,2,0][clampi(int(o.dm.sure/Oyuncu.ATIL_SURE*5),0,4)]
			return "pg_atil_%d" % clampi(int(o.dm.sure / Oyuncu.ATIL_SURE * 5.0), 0, 4)
		if o.suda and o.dm.ad == "oyun" and o.canli() and Sprites.has("pg_yuz_0"):
			if kod in [0x2a, 0x2b]:
				return "pg_yukari_3"
			return "pg_yuz_%d" % ((o.dunya.frame / 6) % 8)
	if o.dm.ad == "merdiven":
		if pre == "pg":
			if o.tabanca.geri_tepme > 0.0:
				return "pg_merdiven_ates_%d" % pal
			if not ESKI_OYUNCU_EK and Sprites.has("pg_tirman_0"):
				return "pg_tirman_%d" % ((o.merdiven_adim / 6) % TIRMAN_N)
			return "pg_merdiven_%d_%d" % [(o.merdiven_adim / 8) % 4, pal]
		return "%s_18_%d" % [pre, pal]
	if pre == "pg" and not o.canli() and o.dm.ad in ["vuruldu", "yerde_olu"] and Sprites.has("pg_olum_0"):
		return "pg_olum_%d" % _olum_kare_pg()
	if pre == "p" or not o.canli():
		return "%s_%02x_%d" % [pre, kod, pal]
	var ates: bool = o.tabanca.geri_tepme > 0.0
	if not o.is_on_floor() and o.zipliyor and not o.suda and o.dm.ad == "oyun":
		# v5.36: 5 bacak aşaması + yön ara kareleri; kare yoksa eski tek poz
		var ad: String = "ziplaa" if ates else "zipla"
		var yon: String = HAVA_NISAN[clampi(o.nisan, 0, 12)]
		var yon_i: int = "yufda".find(yon)
		var asama := _zip_asama(o)
		var g := _gecis_adim("hava", yon_i, o)
		if not ESKI_OYUNCU_EK and yon == "f" and g.x == 2 and g.y == 0 and Sprites.has("pg_takla_0"):
			return _takla_kare(o, ates)
		var an := "%s_%s_%s_%d_%d" % [pre, ad, yon, asama, pal]
		if g.y == 1:
			# v5.37: yu / da da var (silah döndürülerek üretildi, araclar/grafik/v537);
			# kare yoksa doğrudan hedef poz
			var ara_an := "%s_%s_%s_%d_%d" % [pre, ad, ["yu", "uf", "fd", "da"][g.x], asama, pal]
			if Sprites.has(ara_an):
				an = ara_an
		elif g.x != yon_i:
			an = "%s_%s_%s_%d_%d" % [pre, ad, "yufda"[g.x], asama, pal]
		return an if Sprites.has(an) else "%s_%s_%s_%d" % [pre, ad, yon, pal]
	if o.dm.ad == "oyun" and _kos_goster and o.is_on_floor() and not o.suda and KOS_SATIR.has(kod):
		var satir: String = KOS_SATIR[kod]
		if satir == "f":
			ates = true
		# v5.36: nişan geçişi: zincir d (aşağı çapraz) - n/f (düz) - u (yukarı çapraz)
		var zincir := {"d": 0, "n": 1, "f": 1, "u": 2}
		var g := _gecis_adim("kos", zincir[satir], o)
		var duz := "f" if ates else "n"
		if g.y == 1:
			satir = duz + ("u" if g.x == 1 else "d")
		elif g.x != zincir[satir]:
			satir = ["d", duz, "u"][g.x]
		# v5.43: çapraz yukarı koşu: kullanıcının 8 karelik döngüsü (ayak kilidi dx yok; 52 px / döngü)
		# v5.52: yeni Mavi Komando: 8 karelik çapraz yukarı koşu (ck), düz koşuyla aynı faz (KosFaz.kare), kendi ayak kilidi DX_U
		if not ESKI_MAVI_V545 and satir == "u":
			sprite.position.x = float(KosFaz.dx_u(_kos)) * (-1.0 if o.sola else 1.0)
		elif not ESKI_OYUNCU_EK and satir == "u" and Sprites.has("pg_kos8_u_0"):
			sprite.position.x = 0.0
			return "pg_kos8_u_%d" % (posmod(_kos, OZEL_KOS_DONGU) * 8 / OZEL_KOS_DONGU)
		# v5.31: koşu 24 kare (RIFE ara kareleri, araclar/grafik/v531); döngü
		# süresi eskisiyle aynı (40 fizik karesi), kare başına 5/3 fizik karesi
		return "%s_%s_%s_%d_%d" % [pre, "kosa" if ates else "kos", satir, _kos_kare, pal]
	# v5.43: yatarak ateş (4 kare: 0 / 2 / 3 nefes, 1 ateş) ve iniş çömelmesi
	if not ESKI_OYUNCU_EK and pre == "pg" and o.dm.ad == "oyun" and o.is_on_floor() and not o.suda:
		if kod == 0x16 and Sprites.has("pg_yatis_0"):
			return "pg_yatis_%d" % [0, 2, 3, 2][(o.dunya.frame / 14) % 4]
		if kod == 0x17 and Sprites.has("pg_yatis_1"):
			return "pg_yatis_1"
		if _inis_t >= 4 and _inis_g > 0.6 and Erisim.sakin() and kod == 8 and not _kos_goster and Sprites.has("pg_takla_7"):
			return "pg_takla_7" if ESKI_MAVI_V545 else "pg_takla_15"
	# v5.36: ayakta düz <-> yukarı nişan: ara poz (yukarı çapraz gövde, ayakta bacaklar)
	if pre == "pg" and o.dm.ad == "oyun" and o.is_on_floor() and not o.suda and kod in [8, 11, 0x18, 0x19]:
		var gd := _gecis_adim("dur", 1 if kod in [0x18, 0x19] else 0, o)
		if gd.y == 1:
			# v5.43: silah kalkış kareleri (pg_yukari_1 / _2)
			if not ESKI_OYUNCU_EK and Sprites.has("pg_yukari_1"):
				return "pg_yukari_%d" % (2 if kod in [11, 0x19] else 1)
			return "pg_dur_nu%s_0" % ("a" if kod in [11, 0x19] else "")
		if not ESKI_OYUNCU_EK and kod in [0x18, 0x19] and Sprites.has("pg_yukari_3"):
			return "pg_yukari_3"
		if gd.x == 0 and kod in [8, 11]:
			var yeni := _dur_kare(o)
			if yeni != "":
				return yeni
	else:
		_bekle_t = 0
		_sendele_t = 0
	return "%s_%02x_%d" % [pre, kod, pal]


## v5.41: ÖNCÜ-07 / KIZIL MUHAFIZ ("o7" / "km"): az sayıda el çizimi kare (araclar/grafik/v541).
## Anahtarlar: <on>_dur, _dur_f (ateş), _dur_y (dik yukarı), _bekle_1 (nefes), _yat, _inis,
## _kos_{n,u,d}_{0..5}, _zipla_{f,u,y,d,a}_{0,1}. Vurulma / ölüm karesi YOK (kullanıcıdan istendi):
## vurulmada beyaz parlama + savrulma dönüşü (dm "vuruldu"), yerde yatarak kare + duman; anahtarlar
## OLUM_* sabitlerinde, yeni kare gelince yalnız onlar değişir.
const OZEL_VURUL := "dur_f"
const OZEL_OLU := "yat"
const OZEL_KOS_KARE := 8             # koşu kareleri (kullanıcının 8 karelik koşu sayfaları)
const OZEL_KOS_DONGU := 52           # bir koşu döngüsü = 52 px (KosFaz.DONGU; 60 px/sn hızda 52 fizik karesi, kare başına 6,5)
const OZEL_OLUM := {"o7": [5, 6, 8, 9], "km": [4, 5, 7, 9]}


func _anahtar_ozel(o, pre: String) -> String:
	_vurul_parla = false
	if not o.canli() and o.dm.ad in ["vuruldu", "yerde_olu"]:
		_bekle_ozel_t = 0
		if Sprites.has(pre + "_olum_0"):
			# v5.41: el çizimi ölüm kareleri (10): ÖNCÜ-07 GIF'ten, KIZIL MUHAFIZ sayfadan. OZEL_OLUM: uçuş
			# son kare, çarpma ilk kare (2 kare), yatış ilk kare, son kare (duman); pg_olum ile aynı zamanlama
			var tb: Array = OZEL_OLUM.get(pre, [5, 6, 8, 9])
			if o.dm.ad == "vuruldu" or _yer_say < 0:
				return "%s_olum_%d" % [pre, clampi(1 + _olum_say / 6, 1, int(tb[0]))]
			if _yer_say < 14:
				return "%s_olum_%d" % [pre, int(tb[1]) + _yer_say / 7]
			return "%s_olum_%d" % [pre, mini(int(tb[2]) + (_yer_say - 14) / 9, int(tb[3]))]
		if o.dm.ad == "vuruldu":
			# savrulma: geriye doğru dönüş (yön: bakışın tersi) + ilk karelerde beyaz parlama
			var q := clampf(float(_olum_say) / 16.0, 0.0, 1.0)
			sprite.rotation = (-1.35 if not o.sola else 1.35) * q
			_vurul_parla = _olum_say < 4
			return "%s_%s" % [pre, OZEL_VURUL]
		if _yer_say >= 0 and _yer_say < 24 and _yer_say % 6 == 0:
			Parcacik.duman(o.global_position + Vector2(-6.0 if o.sola else 6.0, -4.0), 1)
		return "%s_%s" % [pre, OZEL_OLU]
	var ates: bool = o.tabanca.geri_tepme > 0.0
	# v5.41: vurulma sendelemesi (yalnız karede varsa: ÖNCÜ-07'de GIF'in 2-3. kareleri)
	if _sendele_t > 0 and Sprites.has(pre + "_sendele_0"):
		if ates or o.girdi.yatay() != 0.0 or o.dm.ad != "oyun" or not o.is_on_floor():
			_sendele_t = 0
		else:
			var r := _sendele_t
			_sendele_t -= 1
			if Sprites.has(pre + "_sendele_2"):
				return "%s_sendele_%d" % [pre, 1 if r > 9 else (2 if r > 2 else 0)]     # 3 kareli (KIZIL MUHAFIZ)
			return "%s_sendele_%d" % [pre, 1 if r > 3 and r <= 9 else 0]
	if o.dm.ad == "merdiven":
		if pre == "km" and not ates:
			return "km_tirman_%d" % ((o.merdiven_adim / 6) % 4)
		return pre + "_dur_y"
	if o.suda:
		return pre + ("_dur_f" if ates else "_dur")
	if o.dm.ad == "atil":
		# Özel görünümler tek pozda donmasın. İtiş, süzülme ve basış.
		var an := clampi(int(o.dm.sure / Oyuncu.ATIL_SURE * 5.0), 0, 4)
		if pre == "km":
			return "km_atil_%d" % an
		return "%s_kos_n_%d" % [pre, an+1]
	if not o.is_on_floor():
		if o.zipliyor and o.dm.ad == "oyun":
			var yon: String = HAVA_NISAN[clampi(o.nisan, 0, 12)]
			return "%s_zipla_%s_%d" % [pre, yon, 0 if _zip_asama(o) < 3 else 1]
		return pre + "_zipla_f_1"
	if _inis_t >= 4 and _inis_g > 0.6 and (Erisim.sakin() or kod!=8) and o.dm.ad == "oyun":
		return pre + "_inis"
	if o.dm.ad == "oyun" and _kos_goster and KOS_SATIR.has(kod):
		var satir: String = KOS_SATIR[kod]
		satir = "n" if satir == "f" else satir
		return "%s_kos_%s_%d" % [pre, satir, posmod(_kos, OZEL_KOS_DONGU) * OZEL_KOS_KARE / OZEL_KOS_DONGU]
	if kod in [0x16, 0x17, 0x23, 0x24]:
		return pre + "_yat"
	if kod in [0x18, 0x19]:
		return pre + "_dur_y"
	if ates:
		_bekle_ozel_t = 0
		return pre + "_dur_f"
	if kod != 8 or not o.canli():
		_bekle_ozel_t = 0
		return pre + "_dur"
	# nefes: uzun beklemede gövde (bel üstü) 1 px iner / çıkar, 30 karede bir
	_bekle_ozel_t += 1
	if not Erisim.sakin() and _dinlenme>=300 and _dinlenme<328:
		return pre+"_dur_f"
	if _bekle_ozel_t > BEKLE_GECIKME and ((_bekle_ozel_t - BEKLE_GECIKME) / 30) % 2 == 1:
		return pre + "_bekle_1"
	return pre + "_dur"


## v5.40: vuruldu / yerde_olu karesi. Vuruldu: 2-7. kareler (isabet, sarsılma, savrulma) 6'şar
## kare; fizik savrulmayı verir, kare ayrıca dönmez. Yerde: çarpma (2 x 7 kare), yatış ve duman.
func _olum_kare_pg() -> int:
	var o = oyuncu
	if o.dm.ad == "vuruldu" or _yer_say < 0:
		return clampi(1 + _olum_say / 6, 1, 6)
	if _yer_say < 14:
		return 7 + _yer_say / 7
	var j: int = (_yer_say - 14) / 9
	return 9 + j if j < 3 else 10 + (j - 3) % 2


## v5.40: ayakta düz nişan: sendeleme (vurulma), ateş (hafif: kare 3; ağır: yaslanma dizisi),
## uzun beklemede nefes döngüsü. "" = normal kare. Namlu ucu pg_08 ile aynı noktada (ölçüldü).
func _dur_kare(o) -> String:
	var kar: bool = o.tabanca.geri_tepme > 0.0
	if _sendele_t > 0:
		if kar or o.girdi.yatay() != 0.0:
			_sendele_t = 0
		else:
			_bekle_t = 0
			var r := _sendele_t
			_sendele_t -= 1
			return "pg_sendele_%d" % (2 if r > 3 and r <= 9 else 1)
	# ağır silah ateş dizisi (atış anında başlar; gecikme yok)
	if _ates_say >= 0:
		var t := _ates_say
		for a in AGIR_ATES:
			if t < int(a[1]):
				_bekle_t = 0
				return "pg_ates_%d" % int(a[0])
			t -= int(a[1])
	if kar:
		_bekle_t = 0
		return ("pg_ates_%d" % HAFIF_ATES) if (_hafif_silah(o) and HAFIF_ATES >= 0) else ""
	if kod != 8 or not o.canli():
		_bekle_t = 0
		return ""
	_bekle_t += 1
	if not Erisim.sakin() and _dinlenme>=296 and _dinlenme<332:
		return "pg_yukari_1" if _dinlenme>=302 and _dinlenme<326 else "pg_ates_0"
	if _bekle_t <= BEKLE_GECIKME:
		return ""
	return "pg_bekle_%d" % (((_bekle_t - BEKLE_GECIKME - 1) / BEKLE_KARE_SURE) % BEKLE_N)


func _hafif_silah(o) -> bool:
	return not _agir_silah(o)


func _agir_silah(o) -> bool:
	var v: SilahVerisi = o.tabanca.veri()
	return v.kimlik in ["roket", "sekme"] or (v.kimlik == "yayilim" and v.seviye >= 3)


func _iz_yaz(o) -> void:
	if not _iz_acildi:
		_iz_acildi = true
		var yol := OS.get_environment("ATES_OYUNCU_IZ")
		if yol != "":
			_iz = FileAccess.open(yol, FileAccess.WRITE)
			if _iz:
				_iz.store_line("frame,px,kare,sola,sprite_x,yerde,durum,py,camx,camy")
	if _iz and o.no == 1:
		_iz.store_line("%d,%.3f,%s,%d,%.1f,%d,%s" % [o.dunya.frame, o.global_position.x, son_anahtar,
				int(o.sola), sprite.position.x, int(o.is_on_floor()), o.dm.ad]
				+ ",%.1f,%.1f,%.1f" % [o.global_position.y, o.dunya.cam.x, o.dunya.cam.y])
		_iz.flush()


## v5.43: ileri zıplama (nişan düz): takla kareleri. Ateşte takla yok: silah yatay (kare 1 / 2).
## Yükselirken sıçrama (1), dik yükseliş (2), tepede takla (3-5), düşerken açılış (6).
func _takla_kare(o, ates: bool) -> String:
	var vy: float = o.velocity.y
	if ESKI_MAVI_V545:
		var e := 6
		if vy < -200.0:
			e = 1
		elif vy < -140.0:
			e = 2
		elif vy < -70.0:
			e = 3
		elif vy < -5.0:
			e = 4
		elif vy < 70.0:
			e = 5
		if ates:
			e = 1 if e == 1 else 2
		return TAKLA_AD % e
	# v5.45: dikey hıza göre 3-14: kalkış / yükseliş (3-6, silah düz), tepede top gibi takla (7-10), düşüş (11-14, silah düz)
	var n := 14
	if vy < -225.0:
		n = 3
	elif vy < -190.0:
		n = 4
	elif vy < -155.0:
		n = 5
	elif vy < -90.0:
		n = 6
	elif vy < -55.0:
		n = 7
	elif vy < -20.0:
		n = 8
	elif vy < 20.0:
		n = 9
	elif vy < 55.0:
		n = 10
	elif vy < 90.0:
		n = 11
	elif vy < 140.0:
		n = 12
	elif vy < 200.0:
		n = 13
	# ateşte silah düz kalır: takla karelerinin yerine yükselişin son / düşüşün ilk düz silahlı karesi
	if ates and n >= 7 and n <= 10:
		n = 6 if vy < 0.0 else 11
	return TAKLA_AD % n


## v5.36: zıplama bacak aşaması (0 kalkış, 1 dizler toplanıyor, 2 toplu, 3 açılıyor,
## 4 iniş hazırlığı), dikey hıza göre: yükselirken -246 px/s'den, düşerken 300'e.
func _zip_asama(o) -> int:
	var vy: float = o.velocity.y
	if vy < -200.0:
		return 0
	if vy < -120.0:
		return 1
	if vy < 40.0:
		return 2
	if vy < 160.0:
		return 3
	return 4


## v5.36: nişan değişince gösterilen poz zincirde ani atlamasın. grup: "kos", "dur", "hava";
## hedef: zincirdeki konum. Dönüş: (konum, yarım): yarım 1 ise konum ile konum+1 arasındaki ara
## kare. Bir adımlık değişimde ara kare, daha uzaksa zincirin ortasındaki poz 2 fizik karesi gösterilir
## (görsel gecikme <= 2 kare; mantık / ateş yönü beklemez).
func _gecis_adim(grup: String, hedef: int, o) -> Vector2i:
	var kare: int = o.dunya.frame
	if grup != _gc_grup or kare - _gc_son > 2:
		_gc_grup = grup
		_gc_poz = hedef
		_gc_t = 0
	_gc_son = kare
	if _gc_t > 0:
		_gc_t -= 1
		if _gc_t == 0:
			return Vector2i(hedef, 0)
		return _gc_goster
	if hedef == _gc_poz:
		return Vector2i(hedef, 0)
	var fark: int = hedef - _gc_poz
	if absi(fark) == 1:
		_gc_goster = Vector2i(mini(_gc_poz, hedef), 1)
	else:
		_gc_goster = Vector2i(_gc_poz + signi(fark) * (absi(fark) / 2), 0)
	_gc_t = 2
	_gc_poz = hedef
	return _gc_goster


func hayalet() -> void:
	var kaynak: Sprite2D = hd if Ayar.evren == 64 else sprite
	if not kaynak or not kaynak.visible or kaynak.texture == null:
		return
	for g in _hayaletler:
		if g[1] <= 0:
			var s: Sprite2D = g[0]
			s.texture = kaynak.texture
			s.material = kaynak.material
			s.texture_filter = kaynak.texture_filter
			s.region_filter_clip_enabled = kaynak.region_filter_clip_enabled
			s.region_enabled = kaynak.region_enabled
			s.region_rect = kaynak.region_rect
			s.offset = kaynak.offset
			s.flip_h = kaynak.flip_h
			s.global_transform = kaynak.global_transform
			s.visible = true
			g[1] = 12
			g[2] = Ayar.evren
			return


func _hayaletleri_isle() -> void:
	for g in _hayaletler:
		var s: Sprite2D = g[0]
		if g[2] != Ayar.evren:
			g[1] = 0
		if g[1] > 0:
			g[1] -= 1
			var hr := Gorunum.isik_rengi(oyuncu.no, true)
			s.modulate = Color(hr.r, hr.g, hr.b, g[1] / 16.0)
		s.visible = g[1] > 0


# v5.31: iniş tozu: yere değen ayağın iki yanından yayılan birkaç açık renkli
# piksel (ilk karelerde 2x2, sonra 1x1); 12 fizik karesinde söner.
class IniszToz extends Node2D:
	const OMUR := 12
	var _t := 0

	func _ready() -> void:
		z_index = 1

	func _physics_process(_delta: float) -> void:
		_t += 1
		if _t >= OMUR:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var a := 1.0 - float(_t) / OMUR
		if Ayar.evren == 64:
			for i in 6:
				var yon := -1.0 if i % 2 else 1.0
				CizHD.bulut(self, Vector2(yon * (3.0 + i * 1.6 + _t * 0.7), -1.0 - i % 3 - _t * 0.12), 2.0 + _t * 0.22, Color(0.9, 0.85, 0.75, 0.42 * a))
			return
		var c := Color(0.95, 0.9, 0.8, minf(1.0, 1.4 * a))
		var boy := 2 if _t < 5 else 1
		for yon: float in [-1.0, 1.0]:
			for i in 4:
				var x: float = yon * (4.0 + i * 2.5 + _t * (0.8 - i * 0.12))
				var y := -boy - i * 0.7 - _t * 0.15 * (i + 1)
				draw_rect(Rect2(floorf(x), floorf(y), boy, boy), c)


# Yüzen oyuncunun su yüzeyindeki halkası: ortada ince çizgi, iki yanda
# dışa kayan köpük noktaları (v5.19).
class SuHalkasi extends Node2D:
	var _t := 0.0

	func _process(delta: float) -> void:
		if visible:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var g := 9.0 + sin(_t * 6.0) * 1.0
		if Ayar.evren == 64:
			# Yüzeyde yayılan iki halka
			for i in 2:
				var h := fmod(_t * 0.9 + i * 0.5, 1.0)
				draw_set_transform(Vector2(0, 0.5), 0.0, Vector2(1.0, 0.16))
				draw_arc(Vector2.ZERO, g + h * 9.0, 0.0, TAU, 40, Color(0.85, 0.97, 1.0, 0.6 * (1.0 - h)), 1.6, true)
			draw_set_transform(Vector2.ZERO)
			return
		var ac := Color(0.85, 0.97, 1.0, 0.85)
		draw_line(Vector2(-g, 0), Vector2(g, 0), ac, 1.0)
		draw_line(Vector2(-g - 3.0, 1), Vector2(-g + 2.0, 1), Color(0.6, 0.85, 1.0, 0.6), 1.0)
		draw_line(Vector2(g - 2.0, 1), Vector2(g + 3.0, 1), Color(0.6, 0.85, 1.0, 0.6), 1.0)
		var k := fmod(_t * 14.0, 6.0)
		draw_rect(Rect2(-g - 1.0 - k, -1, 1, 1), Color(1, 1, 1, 0.7 - k * 0.1))
		draw_rect(Rect2(g + k, -1, 1, 1), Color(1, 1, 1, 0.7 - k * 0.1))


# v5.20: doğuş ışık sütunu. SURE saniyede daralarak söner; `ust` sütunun
# tepesinin (ekranın üstü) ayağa göre yüksekliği. Oyuncu doğuşunda ve Asker
# Kapısı ışınlanmasında (kızıl renkle) kullanılır.
class DogusIsini extends Node2D:
	const SURE := 0.42
	var ust := -140.0
	var renk := Color(0.55, 0.85, 1.0)
	var _t := 0.0

	func _ready() -> void:
		z_index = 4

	func _process(delta: float) -> void:
		_t += delta
		if _t >= SURE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := _t / SURE
		var a := 1.0 - k
		var w := lerpf(13.0, 1.0, k * k)
		if Ayar.evren == 64:
			for q in [[1.5, 0.16], [0.8, 0.26], [0.35, 0.5]]:
				var e: float = w * q[0]
				var ac := Color(renk.lightened(0.6 - 0.3 * q[0]), q[1] * a)
				var bos := Color(ac, 0.0)
				draw_polygon([Vector2(-e, ust), Vector2(0, ust), Vector2(0, 0), Vector2(-e, 0)], [bos, ac, ac, bos])
				draw_polygon([Vector2(0, ust), Vector2(e, ust), Vector2(e, 0), Vector2(0, 0)], [ac, bos, bos, ac])
			CizHD.bulut(self, Vector2.ZERO, 6.0 + 16.0 * k, Color(renk.lightened(0.5), 0.6 * a))
			for i in 5:
				CizHD.bulut(self, Vector2((i - 2) * 5.0 + sin(i * 2.4) * 2.0, -6.0 - k * (22.0 + i * 7.0)), 1.6, Color(1, 1, 1, a))
			return
		draw_rect(Rect2(-w, ust, w * 2.0, -ust), Color(renk, 0.22 * a))
		draw_rect(Rect2(-w * 0.45, ust, w * 0.9, -ust), Color(renk.lightened(0.6), 0.5 * a))

		var r := 4.0 + 22.0 * k
		draw_rect(Rect2(-r, -1.0, r * 2.0, 1.0), Color(renk.lightened(0.5), a))
		for i in 5:
			var x := (i - 2) * 5.0 + sin(i * 2.4) * 2.0
			var y := -6.0 - k * (22.0 + i * 7.0)
			draw_rect(Rect2(floorf(x), floorf(y), 1, 2), Color(1, 1, 1, a))
