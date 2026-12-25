## v5 motoru: oyuncunun silahı ve ısı sistemi. Oyuncu her karede
## `isle(delta)` çağırır; ateş düğmesine, silahın verisine (SilahVerisi)
## ve ısıya bakıp mermileri yaratır.
## Isı (v4.0): her atış ısıtır, dinlenince soğur; 100'de silah kilitlenir.
## Kilitliyken çubuktaki işaret pencereye gelince ateşe basmak ısıyı bir
## dalga olarak boşaltır, ıskalamak kilidi uzatır.
class_name Tabanca
extends RefCounted

## Mermilerin namludan çıktığı yerler ve açıları (sağa bakarken; 7..12 aynası).
## [açı (derece, 0 sağ, 90 aşağı), ayaktan namluya]
const NISANLAR := [
	[-90.0, Vector2(2, -34)],      # 0 tam yukarı
	[-45.0, Vector2(6, -31)],      # 1 çapraz yukarı
	[0.0, Vector2(8, -20)],        # 2 ileri (ayakta / koşarken)
	[45.0, Vector2(8, -15)],       # 3 çapraz aşağı (havada)
	[0.0, Vector2(8, -12)],        # 4 ileri, eğimde yatarken
	[0.0, Vector2(8, -7)],         # 5 ileri, yatarken
	[90.0, Vector2(0, -14)],       # 6 tam aşağı (havada)
]
## KOMANDO görünümünde namlunun ucu (sağa bakarken, ayağa göre): her
## pozun karesindeki silahın gerçek ucundan ölçüldü (silahın gri
## piksellerinin nişan yönündeki en uç noktası + 2 px).
## [nişan, durum] -> nokta; durum: yer, kos, hava, su, merdiven.
const KOMANDO_NAMLU := {
	Vector2i(0, 0): Vector2(-6, -56), Vector2i(0, 2): Vector2(-6, -54), Vector2i(0, 3): Vector2(-5, -56),
	Vector2i(1, 1): Vector2(18, -46), Vector2i(1, 2): Vector2(18, -42), Vector2i(1, 3): Vector2(19, -45),
	Vector2i(2, 0): Vector2(20, -31), Vector2i(2, 1): Vector2(18, -31), Vector2i(2, 2): Vector2(20, -31),
	Vector2i(2, 3): Vector2(20, -31), Vector2i(2, 4): Vector2(40, -33),
	Vector2i(3, 1): Vector2(18, -18), Vector2i(3, 2): Vector2(18, -18),
	Vector2i(4, 0): Vector2(20, -24), Vector2i(5, 0): Vector2(16, -7), Vector2i(6, 2): Vector2(-8, -10),
}
## v5.43: ek hareket sayfasının kareleri (araclar/grafik/v543/oyuncu_ek.py --namlu ile ölçüldü; ESKI_OYUNCU_EK
## true ise kullanılmaz): yatarak ateş (5,0), çapraz yukarı koşu (1,1), ayakta dik yukarı (0,0), havada ileri ateş (2,2).
const KOMANDO_NAMLU_EK := {
	Vector2i(0, 0): Vector2(10, -51), Vector2i(1, 1): Vector2(18, -42), Vector2i(2, 2): Vector2(20, -29),
	Vector2i(5, 0): Vector2(22, -7),
}
## v5.45: yeni Mavi Komando (plazma tüfeği) namlu uçları: araclar/grafik/v545/v545.py ölçer (karelerdeki silahın
## nişan yönündeki en uç gri pikseli + 2 px; ayağa göre, sağa bakarken). OyuncuGorunum.ESKI_MAVI_V545 true ise
## yukarıdaki v5.43 tabloları kullanılır. [nişan, durum] -> nokta; durum: yer, kos, hava, su, merdiven.
## v5.52: çapraz yukarı (1,*: ayakta cz_0..2, koşu ck_0..7, havada cz_1) ve düz koşu (2,1: ks_0..7) yeni çizimlerden yeniden ölçüldü.
const KOMANDO_NAMLU_V545 := {
	Vector2i(0, 0): Vector2(8.5, -53.5), Vector2i(0, 2): Vector2(8.5, -53.5), Vector2i(0, 3): Vector2(8.5, -53.5),
	Vector2i(1, 0): Vector2(20.9, -43.6), Vector2i(1, 1): Vector2(18.7, -39.7), Vector2i(1, 2): Vector2(20.9, -43.9),
	Vector2i(1, 3): Vector2(20.9, -43.9), Vector2i(2, 0): Vector2(23.8, -28.2), Vector2i(2, 1): Vector2(23.1, -28.5),
	Vector2i(2, 2): Vector2(23.6, -25.2), Vector2i(2, 3): Vector2(19.0, -34.2), Vector2i(2, 4): Vector2(17.0, -23.5),
	Vector2i(3, 0): Vector2(18.9, -12.1), Vector2i(3, 1): Vector2(15.8, -20.7), Vector2i(3, 2): Vector2(18.9, -12.1),
	Vector2i(3, 3): Vector2(18.9, -12.1), Vector2i(4, 0): Vector2(29.2, -6.5), Vector2i(5, 0): Vector2(20.5, -9.5),
	Vector2i(6, 2): Vector2(9.1, -3.6),
}
## HD çizimlerdeki namlu uçları. Atış yine yukarıdaki noktadan hesaplanır (isabet her görünümde aynıdır); alev ve kovan
## çizilen namludan çıkar, merminin çizimi ilk karelerde yoluna oturur.
const HD64_NAMLU := {
	Vector2i(0, 0): Vector2(6.4, -48), Vector2i(1, 0): Vector2(14.5, -43.5), Vector2i(2, 0): Vector2(18.5, -33.4),
	Vector2i(3, 0): Vector2(14, -16), Vector2i(1, 1): Vector2(16.5, -41), Vector2i(2, 1): Vector2(24, -31),
	Vector2i(3, 1): Vector2(14, -16), Vector2i(0, 2): Vector2(4.2, -42), Vector2i(1, 2): Vector2(13, -37),
	Vector2i(2, 2): Vector2(20, -27.5), Vector2i(3, 2): Vector2(11.5, -12.5), Vector2i(6, 2): Vector2(2.5, -5),
	Vector2i(4, 0): Vector2(21.5, -7.3), Vector2i(5, 0): Vector2(21.5, -7.3),
}
const YER := 0
const KOS := 1
const HAVA := 2
const SU := 3
const MERDIVEN := 4
const EGIM_CAPRAZ := 27.5          # eğimdeki çaprazlar daha yatık
const EGIM_YUKARI_NAMLU := -29.0
const YAYILIM_GENIS := [0.0, -10.0, 10.0, -20.0, 20.0, -5.0, 5.0, -15.0, 15.0]   # v5.4 seviye 2-3
const HIZLI_CARPAN := 1.33         # hızlı ateş (R kapsülü): mermiler daha hızlı

## v5.35: fişek kullanan silahlar atışta kovan fırlatır (Kovan). Roket, alev, lazer,
## şimşek, güdümlü ve bomba atmaz.
const KOVANLI := ["normal", "hizli", "yayilim"]
## v5.35: silah kimliğine göre ateş itişi: [piksel, kare]. Oyuncunun görünümü bakılan
## yönün tersine bu kadar kayar (OyuncuGorunum). Lazer, alev ve şimşekte yok.
const TEPME := {
	"normal": [1, 2], "hizli": [1, 2], "yayilim": [2, 3], "lazer": [0, 0], "alev": [0, 0],
	"gudumlu": [1, 2], "roket": [3, 4], "simsek": [0, 0], "sekme": [2, 3],
}

const ISI_KIZGIN := 65.0           # bunun üstünde atışlar daha sert vurur
const ISI_SOGUMA := 33.0           # %/s, silah biraz dinlenince
const ISI_ATISTA := 6.0            # %/s, ateş sürerken
const ISI_DINLEN := 0.27           # s, son atıştan sonra hızlı soğumaya geçiş
const ISI_KILIT := 0.9             # s, aşırı ısınınca kilit
const ISI_CEZA := 0.18              # s, ıska kilidi bu kadar uzatır
const ISI_DALGA := 60.0            # boşaltma dalgasının menzili (px)

var oyuncu
var son_namlu_kare := -1000  # HD pozunun başlangıcı, ısı ve silah türünden bağımsız
var geri_tepme := 0.0              # s: ateş pozu bu kadar sürer
var tepme_px := 1                  # v5.35: son atışın itişi (piksel) ve süresi (kare)
var tepme_kare := 2
var isi := 0.0
var kilit := 0.0
var kilit_bas := 1.0
var pencere := Vector2(0.45, 0.61)
var denendi := false
var bosaltti := false
var _son_atis := 99.0
var _oto := 0.0
var guc := 0.0
var seri := 0
var seri_son := -1000

func seri_ekle() -> void:
	if not oyuncu.canli():
		return
	var an: int = oyuncu.dunya.frame
	seri = seri + 1 if an - seri_son <= 135 else 1
	seri_son = an
	if seri >= 5:
		seri = 0
		asiri_guc(2.5)

func asiri_guc(sure: float) -> void:
	if guc <= 0:
		oyuncu.dunya.yazi("AŞIRI GÜÇ", oyuncu.global_position + Vector2(0,-42), Color("69fff3"))
	guc = maxf(guc,sure)
	oyuncu.queue_redraw()


func _init(o) -> void:
	oyuncu = o


func veri() -> SilahVerisi:
	var ozel := Kahraman.silah(Gorunum.secili(oyuncu.no), oyuncu.silah_seviye) if oyuncu.silah_no == Silahlar.NORMAL else null
	return ozel if ozel else Silahlar.seviyeli(oyuncu.silah_no, oyuncu.silah_seviye)


func isi_acik() -> bool:
	return Ayar.isi_sistemi


func kizgin() -> bool:
	return isi_acik() and isi >= ISI_KIZGIN and kilit <= 0.0


func isaret() -> float:
	return clampf(1.0 - kilit / maxf(0.01, kilit_bas), 0.0, 1.0)


func sifirla() -> void:
	birlesim = 0
	seri = 0
	guc = 0.0
	oyuncu.queue_redraw()
	isi = 0.0
	kilit = 0.0
	geri_tepme = 0.0


# Silah değişimi ile kurulan tek atımlık iki ayrı birleşim.
var birlesim := 0
var birlesim_son := -240
var birlesim_bitis := -1

func birlestir(eski: int,yeni: int) -> void:
	var an: int = oyuncu.dunya.frame
	if an-birlesim_son < 180 or eski==yeni:
		return
	birlesim_son = an
	birlesim_bitis = an+78
	birlesim = 1 if eski in [Silahlar.LAZER,Silahlar.SIMSEK,Silahlar.ALEV] or yeni in [Silahlar.LAZER,Silahlar.SIMSEK,Silahlar.ALEV] else 2
	oyuncu.dunya.yazi("ÇİFT SARMAL" if birlesim==1 else "KIRICI",oyuncu.global_position-Vector2(0,42),veri().renk)


func _birlesim_at(p:Vector2,aci:float) -> void:
	if birlesim==0 or oyuncu.dunya.frame>birlesim_bitis:
		birlesim = 0
		return
	var enerji := birlesim==1
	var v: SilahVerisi = Silahlar.al(Silahlar.LAZER if enerji else Silahlar.ROKET).duplicate()
	v.hasar = 2 if enerji else 4
	v.hiz = 310 if enerji else 250
	v.alan = 37 if not enerji else 0
	v.delici = enerji
	v.olcek *= 1.16
	for i in (2 if enerji else 1):
		var m := Mermi.new()
		m.position = p
		m.kur(oyuncu.dunya,oyuncu,v,Vector2.from_angle(deg_to_rad(aci)),false)
		if enerji:
			m.sarmal = 1 if i==0 else -1
		oyuncu.dunya.aktorler.add_child(m)
		oyuncu.dunya.atis += 1
		oyuncu.dunya.oyuncu_say(oyuncu.no,"atis")
	oyuncu.dunya.ses(v.ses)
	birlesim = 0


var alistirma := false          # eğitimin soğutma görevi: çabuk ısınır, işaret yarı hızda döner
var _goruldu := false
var _tarama := -1

func _hatta() -> bool:
	if not Ayar.hedef_ates or not Dil.dokunmatik or oyuncu.no != 1 or oyuncu.dm.ad != "oyun":
		return false
	if oyuncu.dunya.frame < _tarama:
		return _goruldu
	_tarama = oyuncu.dunya.frame + 4
	_goruldu = false
	var bak := Vector2.from_angle(deg_to_rad(aci_derece(oyuncu.nisan,oyuncu.egimde())))
	var bas: Vector2 = oyuncu.global_position + namlu_konum(oyuncu.nisan,oyuncu.egimde(),durum(),oyuncu.no)
	for e in oyuncu.get_tree().get_nodes_in_group("hedef"):
		if not e.vurulabilir() or not oyuncu.dunya.ekranda(e.global_position,0):
			continue
		var fark: Vector2 = e.global_position-bas
		if fark.dot(bak)>0 and fark.length()<195 and absf(fark.cross(bak))<16:
			var q := PhysicsRayQueryParameters2D.create(bas,e.global_position,Katman.bit(Katman.ZEMIN))
			if oyuncu.get_world_2d().direct_space_state.intersect_ray(q).is_empty():
				_goruldu = true
				break
	return _goruldu


func isle(delta: float, atabilir: bool) -> void:
	if geri_tepme > 0.0:
		geri_tepme -= delta
	if guc > 0:
		guc = maxf(0.0,guc-delta)
		oyuncu.queue_redraw()
	_isi_adim(delta)
	if not atabilir:
		return
	var g: Girdi = oyuncu.girdi
	if kilit > 0.0:
		if g.yeni_basildi(Girdi.ATES):
			_bosalt_dene()
		return
	var otomatik := not g.basili(Girdi.ATES) and _hatta()
	var v := veri()
	if v.tur == "lazer":
		# lazer: yeni basış eskisini siler; basılı tutarken o bitince yenisi
		if g.yeni_basildi(Girdi.ATES):
			_mermileri_sil()
			ates()
		elif (otomatik or g.basili(Girdi.ATES)) and _mermi_sayisi() == 0:
			ates()
		return
	if v.surekli:
		if otomatik or g.basili(Girdi.ATES):
			_oto -= delta
			if _oto <= 0.0:
				_oto = v.aralik
				ates()
		else:
			_oto = 0.0
		return
	if g.yeni_basildi(Girdi.ATES):
		_oto = v.aralik
		ates()
	elif otomatik or ((Ayar.otomatik_ates or g.basili(Girdi.TURBO)) and g.basili(Girdi.ATES)):
		_oto -= delta
		if _oto <= 0.0:
			_oto = v.aralik
			ates()


func ates() -> void:
	var v := veri()
	var o = oyuncu
	son_namlu_kare = o.dunya.frame
	geri_tepme = 0.28 if o.suda or o.girdi.yatay() != 0.0 else 0.08
	var egimde: bool = v.yayilim == 0.0 and o.egimde()
	var aci := aci_derece(o.nisan, egimde)
	var namlu: Vector2 = o.global_position + namlu_konum(o.nisan, egimde, durum(), o.no)
	if o.girdi.hedef != Vector2.ZERO:
		var dogru: float = o.girdi.hedef.angle()
		if Ayar.hedefleme == 2:
			var sinir: float = [0.08,0.14,0.19][Ayar.yardim]
			var sapma := 0.0
			for e in o.get_tree().get_nodes_in_group("hedef"):
				var fark: Vector2 = e.global_position - namlu
				if fark.length() > 170 or not e.vurulabilir() or not o.dunya.ekranda(e.global_position,0.0):
					continue
				var hata := angle_difference(dogru,fark.angle())
				if absf(hata) < sinir:
					var engel := PhysicsRayQueryParameters2D.create(namlu,e.global_position,Katman.bit(Katman.ZEMIN))
					if not o.get_world_2d().direct_space_state.intersect_ray(engel).is_empty():
						continue
					sinir = absf(hata)
					sapma = hata
			dogru += sapma*float([0.42,0.70,0.88][Ayar.yardim])
		aci = rad_to_deg(dogru)
	var kiz := kizgin() or guc > 0
	var kay := Vector2.ZERO
	var yon: int = o.nisan if o.nisan <= 6 else 12 - o.nisan
	var uc: Vector2 = HD64_NAMLU.get(Vector2i(yon, durum()), Vector2.INF)
	if uc != Vector2.INF:
		if o.nisan > 6 or o.nisan == 6 and o.sola:
			uc.x = -uc.x
		if yon == 4 and o.gorunum.hd:      # eğimde yatarken
			uc = uc.rotated(o.gorunum.hd.rotation)
		kay = o.global_position + uc - namlu

	var sinir_ := maxi(v.adet, ceili(v.sinir / 2.0)) if o.ozde(Oz.ZEHIR) else v.sinir      # zehir: atış seyrekleşir
	var bos := sinir_ - _mermi_sayisi()
	if bos <= 0 or (v.adet > 1 and v.tur != "lazer" and bos < v.adet):
		return
	var kat := Kahraman.vurus_kati(o)
	for i in v.adet:
		if _mermi_sayisi() >= sinir_:
			break
		var a := aci
		if v.kimlik == "yayilim":
			a += YAYILIM_GENIS[i % YAYILIM_GENIS.size()]
		elif v.yayilim > 0.0 and v.adet > 1:
			a += (i - (v.adet - 1) / 2.0) * v.yayilim
		var m := Mermi.new()
		m.position = namlu
		m.kay = kay
		var gecikme := (1.0 + i * 2.0) / 60.0 if v.tur == "lazer" else 0.0
		m.kur(o.dunya, o, v, Vector2.from_angle(deg_to_rad(a)), kiz, gecikme)
		if o.izli_fisek>0:
			o.izli_fisek -= 1
			o.queue_redraw()
			m.hasar += 1
			m.asiri = true
		if guc > 0:
			m.asiri = true
			m.hiz *= 1.15
		if kat > 1:
			m.hasar *= kat
			m.asiri = true
		if o.hizli and v.tur == "duz":
			m.hiz *= HIZLI_CARPAN
		m.add_to_group("oyuncu_mermisi_%d" % o.no)
		o.dunya.aktorler.add_child(m)
		if o.dunya.gucler:
			o.dunya.gucler.mermi(o, m, i)
		o.dunya.atis += 1
		o.dunya.oyuncu_say(o.no, "atis")
	if birlesim!=0:
		_birlesim_at(namlu,aci)
	var perde := float({"normal":1.00,"hizli":1.12,"yayilim":0.91,"lazer":1.06,"alev":0.94,"gudumlu":1.03,"roket":0.84,"simsek":1.17,"sekme":0.88}.get(v.kimlik,1.0))
	Ses.play(v.ses,perde-0.025*(v.seviye-1))
	GeriBildirim.ates_titresim(o, v.kimlik)    # v5.32: gamepad (silaha göre çok hafif)
	# v5.35: namlu alevi (piksel + HD ışığı), kovan ve silaha göre geri tepme
	var yon_v := Vector2.from_angle(deg_to_rad(aci))
	NamluAlevi.ver(o.dunya, namlu + kay, yon_v.angle(), v)
	if v.kimlik in KOVANLI:
		Kovan.at(o.dunya, namlu + kay - yon_v * 7.0 + Vector2(0, -1), -1.0 if o.sola else 1.0, v.kimlik)
	var tp: Array = TEPME.get(v.kimlik, [1, 2])
	tepme_px = int(tp[0]) + (1 if v.seviye >= 3 and v.kimlik in ["yayilim", "roket"] else 0)
	tepme_kare = int(tp[1])
	if v.kimlik in ["roket","yayilim"]:
		tepme_px += 1
		tepme_kare += 1
	if o.dron and is_instance_valid(o.dron):
		o.dron.ates(Vector2.from_angle(deg_to_rad(aci)))
	_isi_ekle(v)


static func aci_derece(nisan: int, egimde: bool) -> float:
	var sag := nisan <= 6
	var a: float = NISANLAR[nisan if sag else 12 - nisan][0]
	if egimde and absf(a) == 45.0:
		a = signf(a) * EGIM_CAPRAZ
	return a if sag else 180.0 - a


## Oyuncunun şimdiki pozu (namlunun yeri buna göre).
func durum() -> int:
	var o = oyuncu
	if o.dm.ad == "merdiven":
		return MERDIVEN
	if o.suda:
		return SU
	if not o.is_on_floor():
		return HAVA
	return KOS if o.girdi.yatay() != 0.0 else YER


static func namlu_konum(nisan: int, egimde: bool, durum_ := YER, no := 0) -> Vector2:
	var sag := nisan <= 6
	var i := nisan if sag else 12 - nisan
	var m: Vector2 = NISANLAR[i][1]
	if egimde and i == 1:
		m.y = EGIM_YUKARI_NAMLU
	if Ayar.karakter_onek() == "pg":
		# KOMANDO'nun silahı daha uzun: o pozun karesindeki namlu ucu
		var on := Gorunum.onek(no) if no > 0 else "pg"
		for d in [durum_, KOS, YER, HAVA]:
			# v5.41: ÖNCÜ-07 / KIZIL MUHAFIZ: karelerinden ölçülen tablo (karakter_namlu.json)
			if on != "pg":
				var v = Gorunum.namlu(on, i, d)
				if v != null:
					m = v
					break
			elif not OyuncuGorunum.ESKI_MAVI_V545:
				if KOMANDO_NAMLU_V545.has(Vector2i(i, d)):
					m = KOMANDO_NAMLU_V545[Vector2i(i, d)]
					break
			elif not OyuncuGorunum.ESKI_OYUNCU_EK and KOMANDO_NAMLU_EK.has(Vector2i(i, d)):
				m = KOMANDO_NAMLU_EK[Vector2i(i, d)]
				break
			elif KOMANDO_NAMLU.has(Vector2i(i, d)):
				m = KOMANDO_NAMLU[Vector2i(i, d)]
				break
	if durum_ == SU:
		m.y += OyuncuGorunum.SU_BATMA
	return m if sag else Vector2(-m.x, m.y)


func _mermi_sayisi() -> int:
	return oyuncu.get_tree().get_nodes_in_group("oyuncu_mermisi_%d" % oyuncu.no).size()


func _mermileri_sil() -> void:
	for m in oyuncu.get_tree().get_nodes_in_group("oyuncu_mermisi_%d" % oyuncu.no):
		m.remove_from_group("oyuncu_mermisi_%d" % oyuncu.no)
		m.queue_free()


# --------------------------------------------------------------- ısı ----

func _isi_adim(delta: float) -> void:
	if not isi_acik() or not oyuncu.canli():
		isi = 0.0
		kilit = 0.0
		return
	if kilit > 0.0:
		kilit -= delta
		if oyuncu.dunya.frame % 5 == 0:
			Parcacik.duman(oyuncu.global_position + namlu_konum(oyuncu.nisan, oyuncu.egimde(), durum(), oyuncu.no), 1, Color(0.45, 0.43, 0.48, 0.3))
		if kilit <= 0.0:
			kilit = 0.0
			isi = 70.0
			_son_atis = 0.0
			oyuncu.dunya.ses("lift_stop")
		return
	_son_atis += delta
	isi = maxf(0.0, isi - (ISI_SOGUMA if _son_atis > ISI_DINLEN else ISI_ATISTA) * delta)


func _isi_ekle(v: SilahVerisi) -> void:
	if not isi_acik():
		return
	_son_atis = 0.0
	isi += (0.55 if guc > 0 else 1.0) * (2.0 if alistirma else 1.0) * v.isi * (0.67 if Magaza.var_mi("sogutucu") else 1.0) \
		* (oyuncu.dunya.gucler.isi_carpani(oyuncu) if oyuncu.dunya.gucler else 1.0)
	if isi >= 100.0:
		isi = 100.0
		kilit = ISI_KILIT * (2.0 if alistirma else 1.0)
		kilit_bas = kilit
		denendi = false
		var a := randf_range(0.32, 0.62)
		pencere = Vector2(a, a + 0.24)
		oyuncu.dunya.ses("overheat")
		if oyuncu.dunya.gucler:
			oyuncu.dunya.gucler.isindi(oyuncu)


func _bosalt_dene() -> void:
	if denendi:
		return
	denendi = true
	var m := isaret()
	if m >= pencere.x and m <= pencere.y:
		isi = 0.0
		kilit = 0.0
		_son_atis = 99.0
		bosaltti = true
		asiri_guc(2.0)
		_dalga()
		oyuncu.dunya.sogutma_basardi(oyuncu)
		oyuncu.taktik(Gorunum.secili(oyuncu.no))
		Skor.olay("sogutma")
	else:
		kilit += ISI_CEZA
		kilit_bas += ISI_CEZA
		oyuncu.dunya.ses("hit")


## Soğutma dalgası: yakındaki düşman mermilerini söndürür, düşmanları
## (patronların yalnızca bir parçasını, canı birden çoksa) vurur.
func _dalga() -> void:
	var d = oyuncu.dunya
	var p: Vector2 = oyuncu.global_position + Vector2(0, -16)
	d.ses("vent")
	d.salla(0.15)
	var halka := IsiHalkasi2.new()
	halka.position = p
	d.efektler.add_child(halka)
	Parcacik.kivilcim(p, Vector2.UP, 10, Color(1.0, 0.75, 0.4))
	for m in d.get_tree().get_nodes_in_group("dusman_mermisi"):
		if m.global_position.distance_to(p) <= ISI_DALGA:
			Parcacik.duman(m.global_position, 1, Color(0.7, 0.85, 1.0, 0.5))
			m.queue_free()
	for e in d.get_tree().get_nodes_in_group("hedef"):
		if not e.vurulabilir():
			continue
		var uzak: float = e.global_position.distance_to(p)
		if e.patron:
			if uzak < ISI_DALGA + 90.0:
				e.dalga_vurur()
		elif uzak <= ISI_DALGA + 12.0:
			e.can.vur(3)


## Boşaltma dalgasının görüntüsü: büyüyüp sönen sıcak halka.
class IsiHalkasi2 extends Node2D:
	var t := 0.0

	func _physics_process(delta: float) -> void:
		t += delta
		if t > 0.27:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k := t / 0.27
		var r := ISI_DALGA * (0.3 + 0.7 * k)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(1.0, 0.8, 0.45, 1.0 - k), 3.0)
		draw_arc(Vector2.ZERO, r - 4.0, 0.0, TAU, 40, Color(1.0, 0.45, 0.2, (1.0 - k) * 0.6), 2.0)
