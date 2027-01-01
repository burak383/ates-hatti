## v5 motoru: bütün düşmanların temeli. CharacterBody2D (yürüyenler Godot
## fiziğiyle yürür; duranlar hiç çarpışmaz). Kökü eski oyundaki `pos` ile
## aynı yerdedir (ayakta duranların ayağı +15'te), böylece eski kutular ve
## namlu konumları aynen geçerlidir.
##
## Bileşenler:
##   can          Can düğümü (kurşun geçirmezse zirhli)
##   hedef_kutu   Area2D, DUSMAN_HASAR: oyuncu mermileri buna değer
##   govde_kutu   Area2D, DUSMAN_VURUS: oyuncu buna değerse vurulur
##   sprite       Sprite2D (eski kare kodları ve bölümün düşman seti)
## Alt sınıflar `kur()` (bir kez) ve `davran(delta)` (her kare) yazar;
## isterlerse `oldu()` ile ölüşü değiştirir.
class_name Dusman
extends CharacterBody2D

## Hazır boyutlar: [mermi hedefi, oyuncuyu vuran gövde]
const SINIF := {
	0: [Rect2(-12, -12, 24, 24), Rect2(-6, -6, 12, 12)],      # dron, kapsül, eşya
	1: [Rect2(-8, -8, 16, 16), Rect2(-2, -2, 4, 4)],           # mermi, bomba, dalga
	2: [Rect2(-12, -19, 24, 37), Rect2(-4, -10, 8, 24)],       # askerler
	3: [Rect2(-19, -19, 38, 38), Rect2(-12, -12, 24, 24)],     # büyük yuvarlaklar
	4: [Rect2(-16, -5, 32, 19), Rect2(-10, -2, 20, 12)],       # kum torbası ardında
}
const Takim := preload("res://oyun/dusman/takim.gd")
const DUSUS_YERCEKIMI := 684.0
const DUSUS_SURE := 0.27
# v5.35: ÖLÜM SAVRULMASI. Düşman mermi yönünde (silah gücüne göre) yay çizerek savrulur,
# dönerek yere çarpar, bir kez seker, sonra patlar. Yalnızca görsel + kendi hareketi:
# çarpışma kutuları ve maskeleri aynı (ölü gövde çarpışmasız). `DUSUS_SURE` (0,27 sn)
# yerde duranlar için DUSUS_SON'a (0,55 sn) uzar: yay + sekme sığsın.
const DUSUS_SON := 0.55
## v5.43: asker koşusu ve bombacı atışı kullanıcının sayfasından (<set>_kosu_0..7, <set>_bomba_0..5, <set>_yuru_0..7;
## araclar/grafik/v543/v543.py). Setinde bu kareler yoksa eski atlas kareleri kullanılır; v5.54: L1 "e", L2 "f", L4 "n" de bu karelere geçti.
const DUSUS_AYAK := 15.0
const SAVRUL_YATAY := 70.0            # px/s, silah gücü 1'de
const SAVRUL_DIKEY := -125.0          # px/s, ilk sıçrama
const SEKME_KALAN := 0.4             # yere çarpınca dikey hızın kalan oranı
## Ölümde 3 kare donan büyük düşman / taretler (diğerleri 2) ve duman çıkaranlar.
const BUYUK_TUR := ["turret", "lazer_taret", "yumurta_taret", "orumcek_bot", "arka_topcu", "sandbag_sniper"]
const DUMANLI_TUR := ["turret", "lazer_taret", "yumurta_taret", "orumcek_bot", "drone", "arka_topcu"]
## Metal parçanın askerî (haki) paletiyle çıktığı insansı düşmanlar (TEMİZ: kan / et yok).
const ASKER_TUR := ["soldier", "sniper", "sandbag_sniper", "grenade_thrower"]
# v5.39: ASKER ÖLÜM ANİMASYONU (kullanıcının sprite sayfası, <set>_olum_0..8). Havada kareler
# 0-3 (0-2 sabit süreli, 3 yere inene kadar), yere inince 4-8 (aşağıdaki sürelerle). Kare
# animasyonu devrilmeyi / dönmeyi zaten içerdiğinden sprite ayrıca döndürülmez.
const OLUM_HAVA_SURE := [4, 6, 6]
const OLUM_YER_SURE := [5, 5, 6, 7, 12]
const OLUM_PARCA_KARE := 19           # yere indikten sonraki bu karede parça / kıvılcım saçılır

var dunya
var tur := ""
var attrs := 0
var puan := 100
var patron := false
var can := Can.new()
var sprite: Sprite2D
var hedef_kutu: Area2D
var govde_kutu: Area2D
var kod := 0                         # eski kare kodu (0-1: görünmez)
var kod_attr := 0                    # eski öznitelik baytı: 0x40 aynalı, 0x80 ters, &3 palet
var anahtar := ""                    # doğrudan bir sprite anahtarı (koddan önce gelir)
var renk := Color.WHITE
var olu := false
var ekrandan_cikinca_git := true
var _parla := 0
var _parla_ara := 0                  # v5.32: parlamanın yeniden tetiklenmesine kalan kare
var _yuzey_t := -1                   # v5.32: yüzey türü önbelleği (Isabet.METAL / ORGANIK)
var _dusus_t := -1.0
var _vurus_yonu := Vector2.ZERO      # v5.35: son isabetin yönü (mermi hızı ya da patlama merkezinden dışarı)
var _vurus_guc := 1.0                # v5.35: silahın ölçeği (Isabet.SILAH_OLCEK)
var _donme := 0.0                    # v5.35: ölüm savrulmasında dönme (rad/s)
var _sekme_say := 0
var _olum_on := ""                   # v5.39: ölüm karesi dizisinin öneki ("c_olum_"); boşsa eski savrulma
var _olum_n := 0                     # v5.39: havada geçen kare
var kareli_olum := false             # v5.41: ölüm kare animasyonu var (orumcek_bot): kendi duman / parçası sprite'ta
var _yer_n := -1                     # v5.39: yere indikten beri kare (-1: havada)


# v5.25: ELE GEÇİRİLMİŞ MAKİNELER. 2. perdede (12. bölüm ve sonrası)
# Kovan, Demir Zihin'in makinelerini sarmıştır: çizime nabız gibi atan mor
# et lekesi gölgelendiricisi (bulasik.gdshader) ve kıpırdayan dallar
# (BulasikDallar) eklenir; makine ölünce içinden Kovan yaratığı çıkabilir.
# BULASIK: düşman türü -> [çıkan yaratığın cinsi, çıkma ihtimali].
# Cins: 7 süzülen spor, 0 yengeç, 1 sıçrayan (asker/dron/taret spor; nişancı
# yengeç; lazer tareti sıçrayan).
const BULASIK_BOLUM := 12
const BULASIK := { "soldier": [7, 0.6], "sniper": [0, 0.6], "sandbag_sniper": [0, 1.0], "drone": [7, 1.0],
	"turret": [7, 1.0], "lazer_taret": [1, 1.0], "grenade_thrower": [0, 1.0], "orumcek_bot": [7, 1.0] }
const BULASIK_GOLGE := preload("res://oyun/dusman/bulasik.gdshader")
var kosu_etki: KosuEtki = null    # RASTGELE KOŞU: yanma, donma
var bulasik := false    # bu düşman Kovan tarafından sarılmış mı


class ZirhiKopan extends Node2D:
	var an := 0
	var yon := 1
	func _draw() -> void:
		for i in 3:
			var t := an*0.11
			var u := Vector2(yon*(4+(4+i)*t),-7-(8+i*2)*t+4*t*t).round()
			var a := Vector2.from_angle(t*(2.0+i))*2.2
			var b := a.orthogonal()
			CizHD.cokgen(self,PackedVector2Array([u-a,u+b*0.7,u+a*0.8,u+a*0.2-b*0.8]),Color("d8c18d"),Color("4a4238"),Color("171c31"),0.4)
	func _physics_process(_delta: float) -> void:
		an += 1
		if an >= 28:
			queue_free()
		else:
			queue_redraw()

var _temas: Polygon2D

func _ready() -> void:
	if tur in ASKER_TUR:
		_temas = Polygon2D.new()
		_temas.polygon = PackedVector2Array([Vector2(-10,0),Vector2(-5,-1),Vector2(6,-1),Vector2(10,0),Vector2(6,2),Vector2(-6,2)])
		_temas.color = Color("08112977")
		add_child(_temas)
	var _t_olcum := Olcum.basla()    # v5.19: kurulumu yavaş türler --olcum ile bulunur
	collision_layer = 0
	collision_mask = 0
	sprite = Sprites.make_sprite()
	add_child(sprite)
	add_child(can)
	add_to_group("dusman")
	can.bitti.connect(func(_k): _can_bitti())
	can.hasar_aldi.connect(func(m, _k): _hasar(m))
	kur()
	if dunya.bolum_no >= BULASIK_BOLUM and dunya.bolum_no < Hikaye.perde_bas(3) and BULASIK.has(tur):
		bulasik = true
		var mt := ShaderMaterial.new()
		mt.shader = BULASIK_GOLGE
		mt.set_shader_parameter("tohum", randf() * 40.0)    # her düşmanın nabzı farklı fazda
		sprite.material = mt
		if tur != "sandbag_sniper":
			add_child(BulasikDallar.new())
	if not patron and (can.en_cok > 1 or dunya.gucler and not tur in Dunya.SAYILMAZ) and not can.zirhli:
		can.kur(maxi(1, ceili(can.en_cok * float(Ayar.d("dusman_can")))))
	_kabuk_yenile()
	if Ekran.en > Dunya.VIEW.x and not patron and absf(global_position.x - dunya.cam.x - Dunya.VIEW.x / 2.0) > Dunya.VIEW.x / 2.0:
		modulate.a = 0.0      # geniş resimde kenarda birden belirmesin
		create_tween().tween_property(self, "modulate:a", 1.0, 0.3)
	Olcum.bitir("dusman _ready " + tur, _t_olcum, 0.5)


## Alt sınıflar: bir kez, sahneye girince.
func kur() -> void:
	pass


## Alt sınıflar: her fizik karesi (ölmemişken).
func davran(_delta: float) -> void:
	pass


## Can bitince: varsayılan geri savrulup patlamak.
func oldu() -> void:
	dusus_baslat(kod)


## Mermi hedefi ve gövde kutusu (SINIF'tan ya da özel kutulardan).
func kutular(sinif := 0, hedef := Rect2(), govde := Rect2()) -> void:
	var s: Array = SINIF.get(sinif, SINIF[0])
	if hedef.size == Vector2.ZERO:
		hedef = s[0]
	if govde.size == Vector2.ZERO:
		govde = s[1]
	if hedef_kutu == null:
		hedef_kutu = Kutular.alan(hedef, Katman.DUSMAN_HASAR, [])
		hedef_kutu.set_meta("hasar_kutusu", self)
		add_child(hedef_kutu)
		add_to_group("hedef")
	else:
		Kutular.boyutla(hedef_kutu, hedef)
	if govde_kutu == null:
		govde_kutu = Kutular.alan(govde, Katman.DUSMAN_VURUS, [])
		govde_kutu.set_meta("sebep", tur)
		add_child(govde_kutu)
	else:
		Kutular.boyutla(govde_kutu, govde)


const Kabuk := preload("res://oyun/dusman/kabuk.gd")
var _kabuk_tip := -1

func _kabuk_yenile() -> void:
	var tip := int(yuzey_turu() == Isabet.ORGANIK) + 2 * int(patron) + 4 * int(Ayar.etkin_kalite() > 0)
	if tip != _kabuk_tip:
		_kabuk_tip = tip
		Kabuk.uygula(self,tip,_kabuk_ekle)

func _kabuk_ekle(n: Node) -> void:
	if _kabuk_tip >= 0:
		Kabuk.uygula(n,_kabuk_tip,_kabuk_ekle)

var savrul := 0.0

func _physics_process(delta: float) -> void:
	_kabuk_yenile()
	if savrul != 0 and not olu:
		move_and_collide(Vector2(savrul*delta,0))
		savrul = move_toward(savrul,0,delta*880)
	if _dusus_t >= 0.0:
		_dusus_adim(delta)
		if is_queued_for_deletion():
			return
	elif not olu and not (kosu_etki and kosu_etki.tutar()):
		davran(delta)
	if is_queued_for_deletion():
		return
	if ekrandan_cikinca_git and _ekran_disi():
		queue_free()
		return
	_ciz()
	if _hd_birim:
		_hd_birim.hide()
	if sprite.visible:
		if _dusus_t >= 0.0 and tur in ASKER_TUR:
			_hd_dusus()
		elif not olu and _dusus_t < 0.0:
			_hd_goster()
		elif olu and tur == "orumcek_bot":
			_hd_goster()

func _hd_dusus() -> void:
	if not _hd_birim:
		_hd_poz(false,0,Vector2.ZERO)
	_hd_birim.dus(tur,_olum_n,_yer_n,_dusus_t,(kod_attr & 64) != 0)
	sprite.hide()



var _hd_birim: Sprite2D

func _hd_goster() -> void:
	pass


func _hd_poz(mekanik: bool, kare: int, konum: Vector2, kesim := INF) -> void:
	if not _hd_birim:
		_hd_birim = preload("res://oyun/dusman/hd_birim.gd").new()
		_hd_birim.z_index = sprite.z_index
		_hd_birim.texture = load("res://assets/hd/mekanik.png" if mekanik else "res://assets/hd/nobet.png")
		if bulasik:
			_hd_birim.material = sprite.material
		add_child(_hd_birim)
		move_child(_hd_birim, sprite.get_index()+1)
	_hd_birim.poz(mekanik,kare,konum,(kod_attr & 64) != 0,kesim)
	_hd_birim.skew = sprite.skew
	sprite.hide()


## Alt sınıflar değiştirebilir (ekranın dışında da yaşayanlar).
func _ekran_disi() -> bool:
	var s: Vector2 = global_position - dunya.cam
	return s.x < 6.0 or s.x > Dunya.VIEW.x + 48.0 or s.y >= 248.0 or s.y < -64.0


var _darbe_kare := 0
var _once_yon := -1
var _donus_kare := 0

func govde_pozu() -> float:
	return 0.0


func _ciz() -> void:
	if tur in ASKER_TUR:
		if _temas:
			_temas.visible = not olu and (tur != "soldier" or is_on_floor())
		sprite.skew = 0.0
		if not olu and not Erisim.sakin():
			var taraf := kod_attr & 64
			if _once_yon >= 0 and taraf != _once_yon:
				_donus_kare = 4
			_once_yon = taraf
			var egim := govde_pozu()
			if _donus_kare > 0:
				egim += [-0.01, 0.035, 0.09, 0.04][_donus_kare-1]
				_donus_kare -= 1
			sprite.skew = egim * (-1 if taraf else 1)
			if _darbe_kare > 0:
				sprite.skew += _vurus_yonu.x * minf(1.6,_vurus_guc) * [0.0,-0.035,0.045,0.10,0.14][_darbe_kare-1]
				_darbe_kare -= 1
	if _olum_on != "" and not Erisim.sakin():
		var yon := signf(_vurus_yonu.x)
		if _yer_n < 0:
			sprite.skew = yon * clampf(-velocity.y/950.0,-0.14,0.14)
		elif _yer_n < 6:
			sprite.skew = yon * [0.10,0.065,0.02,-0.04,-0.015,0.0][_yer_n]
	if _olum_on != "":
		Sprites.show(sprite, _olum_kare(), kod_attr & 0x40 != 0, kod_attr & 0x80 != 0)
	elif anahtar != "":
		Sprites.show(sprite, anahtar, kod_attr & 0x40 != 0, kod_attr & 0x80 != 0)
	elif kod <= 1:
		sprite.visible = false
	else:
		Sprites.show(sprite, kare_anahtari(kod, kod_attr), kod_attr & 0x40 != 0, kod_attr & 0x80 != 0)
	# v5.32: tam beyaz yerine kısmi, sönen parlama (Isabet); parlamadan sonra en az
	# birkaç kare normal renk (_parla_ara), böylece hızlı ateşte lekeye dönmez.
	modulate = Isabet.parlama_rengi(_parla, renk)
	if _parla > 0:
		_parla -= 1
	if _parla_ara > 0:
		_parla_ara -= 1


## Döngü kare sırası. Dizi 3 katına çıkarıldıysa (kare sayısı 3'e bölünür:
## 24, 30, 33) hız 3 katı olur; döngü süresi (4 fizik karesinde bir gerçek kare)
## ve `sira` kayması aynı kalır.
func _dizi_sirasi(n: int, sira: int) -> int:
	var c := 3 if n % 3 == 0 else 1
	return (((dunya.frame * c) >> 2) + sira * c) % n


## Bir kare kodunun anahtarı; bölümün düşman seti varsa onunkiler.
func kare_anahtari(k: int, a: int) -> String:
	var anah := Sprites.enemy_key(k, a)
	var ds: String = dunya.dusman_seti
	if ds != "" and k >= 27 and k <= 31 and Sprites.has(ds + "_kosu_0"):
		# v5.43: kullanıcının 8 karelik koşu sayfası (<set>_kosu_0..7); döngü eski 33 karelik koşuyla aynı
		# sürede (44 fizik karesi), `sira` kayması aynı. v5.54: e / f / n (L1, L2, L4) de; bunların eski
		# `_kos_` dizisi yok, o yüzden bu dal kos_sayisi'ndan bağımsız.
		return "%s_kosu_%d" % [ds, (dunya.frame * 2 / 11 + int(get_instance_id() % 8)) % 8]
	if ds != "" and Sprites.kos_sayisi(ds) > 0:
		if _dusus_t >= 0.0 and Sprites.has(ds + "_vurul"):
			return ds + "_vurul"
		var ucan: String = Sprites.ucan_seti(ds)
		var sira := int(get_instance_id() % 8)
		if k >= 27 and k <= 31:
			return "%s_kos_%d" % [ds, _dizi_sirasi(Sprites.kos_sayisi(ds), sira)]
		if k == 0x50 or k == 0x51:
			return "%s_uc_%d" % [ucan, _dizi_sirasi(Sprites.seri_sayisi(ucan + "_uc"), sira)]
		if k == 0x52:
			return "%s_pike_%d" % [ucan, _dizi_sirasi(Sprites.seri_sayisi(ucan + "_pike"), sira)]
	if ds != "":
		var k2: String = ds + anah.substr(1)
		if Sprites.has(k2):
			return k2
	return anah


# ------------------------------------------------------------ vurulma ----

var _son_vuran := 1             # v5.33: son vuran oyuncunun no'su

## Bir oyuncu mermisi (ya da patlama) değdi. Mermiyi tükettiyse true.
func vur(miktar: int, _kaynak = null) -> bool:
	if olu or hedef_kutu == null or not hedef_kutu.monitorable:
		return false
	if _kaynak is Mermi and _kaynak.sahip != null:
		_son_vuran = _kaynak.sahip.no    # v5.33: öldürmeyi kim aldı (2 oyunculu karne)
	if _kaynak is Mermi:
		_vurus_kaydet(_kaynak)
		_darbe_kare = 5 if _vurus_guc >= 1.0 else 3
	if can.zirhli:
		Isabet.sekme(dunya)
		if not (_kaynak is Mermi):    # mermi kendi yönlü kıvılcımını çıkarır
			Parcacik.kivilcim(global_position, Vector2.UP, 5, Color(1.0, 0.95, 0.7))
		return true
	can.vur(miktar)
	return true


## v5.35: ölüm savrulması için isabetin yönü. Roket / bomba patlamasında yön patlama
## merkezinden dışarı, mermilerde mermi hızı yönündedir.
func _vurus_kaydet(m) -> void:
	var yon := Vector2.ZERO
	var kimlik := ""
	if m.veri != null:
		kimlik = m.veri.kimlik
	if kimlik in ["roket", "sekme"]:
		var d: Vector2 = global_position - m.global_position
		if d.length() > 3.0:
			yon = d.normalized()
	if yon == Vector2.ZERO and m.hiz.length() > 1.0:
		yon = m.hiz.normalized()
	if yon != Vector2.ZERO:
		_vurus_yonu = yon
		_vurus_guc = float(Isabet.SILAH_OLCEK.get(kimlik, 1.0))


func vurulabilir() -> bool:
	return not olu and hedef_kutu != null and hedef_kutu.monitorable and (not can.zirhli or patron)


func _hasar(m: int) -> void:
	if m > 0 and not can.olu:
		if _parla_ara <= 0:
			_parla = Isabet.PARLA_KARE
			_parla_ara = Isabet.PARLA_ARA
		dunya.ses(Isabet.ses_hasar(self))


func _can_bitti() -> void:
	if olu:
		return
	olu = true
	dunya.puan_ekle(puan)
	if tur != "flying_capsule":
		dunya.oldurulen += 1
		dunya.oyuncu_say(_son_vuran, "oldurulen")
		if puan > 0 and _son_vuran > 0 and _son_vuran <= dunya.oyuncular.size():
			dunya.oyuncular[_son_vuran-1].tabanca.seri_ekle()
		# v5.21 ARCADE: her öldürme puan çarpanını yükseltir (vurulunca x1'e döner).
		dunya.carpan =minf(dunya.carpan + Dunya.CARPAN_ADIM, Dunya.CARPAN_SINIR)
		Skor.olay("dusman", govde_kutu.get_meta("sebep", tur) if govde_kutu else tur)
		if Skor.etkin:
			if _son_vuran >= 1 and _son_vuran <= dunya.oyuncular.size() and dunya.oyuncular[_son_vuran - 1].yatiyor():
				Skor.olay("yatarak_oldur")
			if has_meta("yukleme_kurbani"):
				Skor.olay("yukleme_oldur")
	_kutulari_kapat()
	if dunya.gucler:
		dunya.gucler.dusman_oldu(self)
	if bulasik and randf() < float(BULASIK[tur][1]):
		_parazit_cikar(int(BULASIK[tur][0]))
	DusenEsya.dusur(self)    # v5.43: düşen eşyalar (sağlık / kredi / kask); tek merkez
	if not patron:
		_olum_hissi()
	oldu()


## v5.35: ölüm anı: kısa küresel donma (sıradan 2 kare, büyük düşman / taret 3),
## metal parça + kıvılcım saçılımı (HD'de Parcacik, klasikte küçük patlama kareleri),
## taret / dron / robotta duman. Kan ve et yok.
func _olum_hissi() -> void:
	if tur in Dunya.SAYILMAZ or puan < 200:
		return
	var buyuk: bool = tur in BUYUK_TUR
	dunya.donma(3 if buyuk else 2, "dusman_%s@%d:%d" % [tur, int(global_position.x - dunya.cam.x), int(global_position.y - dunya.cam.y)], true)
	var p := global_position + Vector2(0, -2)
	var yon := _vurus_yonu
	var guc := clampf(sqrt(_vurus_guc), 0.8, 1.6)
	var palet := Parcacik.PALET_ASKER if tur in ASKER_TUR else (Parcacik.PALET_SICAK if buyuk else Parcacik.PALET_CELIK)
	if kareli_olum:
		# v5.41: ölüm kareleri patlama / duman / enkazı kendisi çizer; anda yalnızca birkaç yeşil kıvılcım
		if Parcacik.aktif != null:
			Parcacik.kivilcim(p, yon, 4, Color(0.55, 1.0, 0.35))
		return
	if Parcacik.aktif != null:
		if yuzey_turu() == Isabet.ORGANIK and tur not in ASKER_TUR:
			# canlı yaratık: kan / et yok; koyu toz sıçraması (Isabet'in organik yüzeyi)
			Parcacik.vurus(p, yon, Isabet.ORGANIK, 10, 1.6)
			# v5.54: canlı yaratık ölümü: yeşil asit sıçraması (yerde, kan değil)
			EfektKare.oynat(dunya.efektler, p + Vector2(0, 10), "fx_asit", 8, 4, 0, false, Color(1, 1, 1, 0.95),
				1.3 if buyuk else 1.0, false, Parcacik.rng.randi() & 1 == 0)
		else:
			Parcacik.parca(p, yon, 12 if buyuk else 8, palet, guc)
			Parcacik.kivilcim(p, yon, 7 if buyuk else 5, Color(1.0, 0.85, 0.5))
			# v5.54: robot / makine ölümü: metal parçalanma sprite'ı (Parcacik.parca ile birlikte, ayna rastgele)
			if tur not in ASKER_TUR:
				EfektKare.oynat(dunya.efektler, p, "fx_kirik", 8, 3, 0, false, Color.WHITE,
					1.3 if buyuk else 1.0, false, Parcacik.rng.randi() & 1 == 0)
		if tur in DUMANLI_TUR:
			Parcacik.duman(p + Vector2(0, -4), 3 if buyuk else 2)
			# v5.54: büyük (taret / örümcek bot / topçu) enkazı: siyah duman sütunu; küçük olanlar (dron) eski puf
			if buyuk and Sprites.has("fx_duman_0"):
				EfektKare.oynat(dunya.efektler, p + Vector2(0, 8), "fx_duman", 8, 7, 0, false, Color(1, 1, 1, 0.85), 1.2)
			else:
				# v5.42: ölüm dumanı puf'u (sprite; sayı Efekt tavanıyla sınırlı)
				EfektKare.oynat(dunya.efektler, p + Vector2(0, -6), "puf", 6, 4, 2, false,
					Color(1, 1, 1, 0.8), 1.0 if not buyuk else 1.5)
	else:
		# klasik grafik: parçacık yok; birkaç küçük çarpma karesi saçılır
		for i in (3 if buyuk else 2):
			dunya.kivilcim(p + Vector2(Parcacik.rng.randf_range(-9, 9), Parcacik.rng.randf_range(-12, 6)))


# Ele geçirilmiş makinenin içinden Kovan yaratığı çıkar (dunya.dogur ile).
func _parazit_cikar(cins: int) -> void:
	var p := global_position + Vector2(0, -6)
	Parcacik.kivilcim(p, Vector2.UP, 10, Color(0.6, 1.0, 0.4))
	Parcacik.duman(p, 2, Color(0.7, 0.3, 0.6, 0.6))
	dunya.dogur("yaratik", p + Vector2(0, -6 if cins == 7 else 0), cins)


# Makinenin üstünde kıpırdayan dallar (kodla çizilir): her dal pembe gövde,
# yeşil uç; sinüsle yana salınır, kök kısmı koyu mor kalındır.
class BulasikDallar extends Node2D:
	var _t := randf() * 10.0
	const KOK := [Vector2(-5, -9), Vector2(2, -12), Vector2(6, -7)]

	func _physics_process(delta: float) -> void:
		_t += delta
		visible = not get_parent().olu
		queue_redraw()

	func _draw() -> void:
		for i in KOK.size():
			var boy := 6 + i * 2
			var dal := PackedVector2Array()
			for k in boy:
				dal.append(KOK[i] + Vector2(sin(_t * 3.0 + i * 2.1 + k * 0.55) * (k * 0.35), -k))
			draw_polyline(dal, Color("43103a"), 2.2, true)
			draw_polyline(dal, Color("d94db3"), 1.2, true)
			CizHD.pul(self, dal[-1], 1.2, Color("b3ff73"))


func _kutulari_kapat() -> void:
	if hedef_kutu:
		hedef_kutu.set_deferred("monitorable", false)
	if govde_kutu:
		govde_kutu.set_deferred("monitorable", false)
	remove_from_group("hedef")


## Mermi yönünde savrulup düşer, yere çarpıp bir kez seker, sonra patlar (v5.35).
## Yön bilinmiyorsa (patlama, temas) eski gibi arkaya sıçrar.
func dusus_baslat(k: int) -> void:
	olu = true
	_kutulari_kapat()
	kod = k
	anahtar = ""
	var yon_x: float = signf(_vurus_yonu.x)
	if yon_x == 0.0:
		yon_x = 1.0 if kod_attr & 64 else -1.0      # eski: bakışın tersi
	var g := clampf(_vurus_guc, 0.8, 2.5)
	var yatay := SAVRUL_YATAY * (0.7 + 0.3 * g)
	if _vurus_yonu != Vector2.ZERO:
		yatay *= clampf(absf(_vurus_yonu.x) + 0.35, 0.35, 1.0)
	velocity = Vector2(yon_x * yatay, SAVRUL_DIKEY * (0.85 + 0.15 * g))
	if _vurus_yonu.y < -0.5:
		velocity.y *= 1.2                            # yukarıdan gelen isabet daha çok kaldırır
	var sx: float = global_position.x - dunya.cam.x
	if sx < 16.0 or sx >= Dunya.VIEW.x - 16.0:
		velocity.x = 0.0
	_donme = yon_x * randf_range(9.0, 13.0)
	# v5.39: asker setinin ölüm kareleri varsa sprite döndürülmez, kareler oynar; kareler
	# sağa bakan askerin GERİYE (sola) devrilişini çizer: savrulma sağa ise ayna alınır.
	var ds: String = dunya.dusman_seti
	if tur in ASKER_TUR and ds != "" and Sprites.has(ds + "_olum_0"):
		_olum_on = ds + "_olum_"
		if not Erisim.sakin():
			var zirh := ZirhiKopan.new()
			zirh.position = global_position
			zirh.yon = -1 if yon_x < 0 else 1
			dunya.efektler.add_child(zirh)
		_olum_n = 0
		_yer_n = -1
		_donme = 0.0
		kod_attr = (kod_attr & ~0x40) | (0x40 if yon_x > 0.0 else 0)
	collision_mask = 0
	_dusus_t = 0.0
	dunya.ses(Isabet.ses_olum(self))


## Savrulma adımı (_physics_process): yay, dönme, yere çarpıp seker.
func _dusus_adim(delta: float) -> void:
	if _olum_on != "":
		_olum_adim(delta)
		return
	_dusus_t += delta
	velocity.y += DUSUS_YERCEKIMI * delta
	var onceki_y := global_position.y
	if global_position.y - dunya.cam.y >= 8.0:
		position += velocity * delta
	sprite.rotation += _donme * delta
	if velocity.y > 0.0 and _sekme_say < 2:
		var ayak := global_position.y + DUSUS_AYAK
		var zy: float = dunya.fizik.zemin_y(global_position.x, onceki_y + DUSUS_AYAK - 4.0)
		if zy < INF and ayak >= zy and ayak - zy < 24.0:
			global_position.y = zy - DUSUS_AYAK
			_sekme_say += 1
			if dunya.donma_log:
				dunya.donma_log.store_line("#sekme,%d,%s" % [Engine.get_physics_frames(), tur])
			if _sekme_say == 1:
				velocity.y = -velocity.y * SEKME_KALAN
				velocity.x *= 0.6
				_donme *= 0.5
				if Parcacik.aktif != null:
					Parcacik.kivilcim(Vector2(global_position.x, zy), Vector2.UP, 3, Color(1.0, 0.85, 0.5))
					Parcacik.duman(Vector2(global_position.x, zy), 1, Color(0.55, 0.5, 0.42, 0.4))
				else:
					dunya.kivilcim(Vector2(global_position.x, zy - 2.0))
			else:
				patla()
				return
	if _dusus_t >= DUSUS_SON or (_sekme_say == 0 and _dusus_t >= DUSUS_SURE and velocity.y > 0.0 and \
			dunya.fizik.zemin_y(global_position.x, global_position.y) == INF):
		patla()


## v5.39: asker ölüm animasyonunun adımı. Havada: aynı savrulma yayı (kare 0-3); yere
## inince seker değil kayarak durur, kareler 4-8 oynar (yere devrilir, parçalanıp dağılır),
## en sonda duman + parça saçılır ve düşman silinir (patlama yok). Zemin yoksa (çukur) eski
## gibi patlar.
func _olum_adim(delta: float) -> void:
	_dusus_t += delta
	if _yer_n < 0:
		_olum_n += 1
		velocity.y += DUSUS_YERCEKIMI * delta
		var onceki_y := global_position.y
		if global_position.y - dunya.cam.y >= 8.0:
			position += velocity * delta
		if velocity.y > 0.0:
			var ayak := global_position.y + DUSUS_AYAK
			var zy: float = dunya.fizik.zemin_y(global_position.x, onceki_y + DUSUS_AYAK - 4.0)
			if zy < INF and ayak >= zy and ayak - zy < 24.0:
				if dunya.fizik.kod_px(Vector2(global_position.x, zy + 2.0)) == 4:     # suya / asite düştü
					Parcacik.kivilcim(Vector2(global_position.x, zy), Vector2.UP, 8, Color(0.6, 0.85, 1.0))
					queue_free()
					return
				global_position.y = zy - DUSUS_AYAK
				_yer_n = 0
				velocity = Vector2(velocity.x * 0.6, 0.0)
				if dunya.donma_log:
					dunya.donma_log.store_line("#sekme,%d,%s" % [Engine.get_physics_frames(), tur])
				if Parcacik.aktif != null:
					Parcacik.kivilcim(Vector2(global_position.x, zy), Vector2.UP, 3, Color(1.0, 0.85, 0.5))
					Parcacik.duman(Vector2(global_position.x, zy), 1, Color(0.55, 0.5, 0.42, 0.4))
				else:
					dunya.kivilcim(Vector2(global_position.x, zy - 2.0))
				return
		if _dusus_t >= DUSUS_SON or (_dusus_t >= DUSUS_SURE and velocity.y > 0.0 and \
				dunya.fizik.zemin_y(global_position.x, global_position.y) == INF):
			patla()
		return
	_yer_n += 1
	velocity.x *= 0.86
	position.x += velocity.x * delta
	var toplam := 0
	for d in OLUM_YER_SURE:
		toplam += d
	if _yer_n == OLUM_PARCA_KARE:
		# parçalanma anı: mor / koyu parçalar + kıvılcım (7. karenin ortası)
		var p := global_position + Vector2(0, 8)
		if Parcacik.aktif != null:
			Parcacik.parca(p, Vector2.UP, 6, Parcacik.PALET_ASKER, 0.8)
			Parcacik.kivilcim(p, Vector2.UP, 4, Color(1.0, 0.85, 0.5))
		else:
			dunya.kivilcim(p)
	if _yer_n >= toplam:
		if Parcacik.aktif != null:
			Parcacik.duman(global_position + Vector2(0, 6), 1, Color(0.35, 0.3, 0.38, 0.5))
		queue_free()


## v5.39: ölüm karesinin anahtarı: havada kare 0-3 (süreli), yerde 4-8.
func _olum_kare() -> String:
	var i := 0
	if _yer_n < 0:
		var t := _olum_n
		while i < 3 and t >= OLUM_HAVA_SURE[i]:
			t -= OLUM_HAVA_SURE[i]
			i += 1
	else:
		var t := _yer_n
		var j := 0
		while j < 4 and t >= OLUM_YER_SURE[j]:
			t -= OLUM_YER_SURE[j]
			j += 1
		i = 4 + j
	return _olum_on + str(i)


## v5.32: vurulan yüzeyin türü (Isabet.METAL / ORGANIK): kıvılcım rengi ve ses
## buna göre. Betik adına göre, önbellekli; alt sınıflar ezebilir.
func yuzey_turu() -> int:
	if _yuzey_t < 0:
		_yuzey_t = Isabet.betik_yuzeyi(self)
	return _yuzey_t


func patla(buyuk := false) -> void:
	olu = true
	_kutulari_kapat()
	dunya.patlama(global_position, buyuk, not patron)
	dunya.ses("explosion")
	queue_free()


# ---------------------------------------------------------- yardımcılar --

## Yürüyen düşman: Godot fiziğiyle yerde duran bir kapsül gövde (altı
## köke göre `ayak` aşağıda).
func govde_kur(ayak := 15.0, yaricap := 5.0, boy := 24.0) -> void:
	collision_mask = Katman.maske([Katman.ZEMIN, Katman.PLATFORM, Katman.SU_ZEMIN])
	floor_snap_length = 6.0
	floor_max_angle = deg_to_rad(50.0)
	floor_constant_speed = true
	var cs := CollisionShape2D.new()
	var sh := CapsuleShape2D.new()
	sh.radius = yaricap
	sh.height = maxf(boy, yaricap * 2.0)
	cs.shape = sh
	cs.position = Vector2(0, ayak - sh.height / 2.0)
	add_child(cs)


## Yerde `yon` (-1 / 1) yönünde yürür; kenarda ve duvarda durur. Havada
## düşer. Yürüyebildiyse true.
func yuru(yon: float, hiz: float, delta: float, ayak := 15.0, g := 720.0) -> bool:
	var ilerle := true
	if is_on_floor():
		var on := global_position + Vector2(yon * 14.0, ayak + 5.0)
		if dunya.fizik.kod_px(on) == 0 or is_on_wall() and get_wall_normal().x * yon < 0.0:
			ilerle = false
	if ilerle and hiz > 0 and tur in ["yaratik", "uzayli", "orumcek_bot"] and dunya.yol_dolu(self,yon,32):
		ilerle = false
	velocity.x = yon * hiz if ilerle else 0.0
	velocity.y = minf(velocity.y + g * delta, 300.0)
	move_and_slide()
	return ilerle


## Oyuncuyu vuran bir bölge (lazer ışını, alev, gaz...): önce kapalı.
func tehlike(kutu: Rect2, sebep := "") -> Area2D:
	var a := Kutular.alan(kutu, Katman.DUSMAN_VURUS, [])
	a.set_meta("sebep", sebep if sebep != "" else tur)
	a.monitorable = false
	add_child(a)
	return a

## Görünmez oyuncuyu sıradan düşman hiç görmez; patron arenada kalır, son gördüğü yere nişan alır (hedef_noktasi).
func en_yakin_oyuncu():
	return dunya.en_yakin_oyuncu(global_position, not patron)


## Hedef alınan nokta: oyuncunun eski `pos`'u (gövdenin ortası, ayağın 18 üstü).
func hedef_noktasi(o) -> Vector2:
	return (o.son_gorulen if o.gorunmez > 0.0 else o.global_position) + Vector2(0, -18)


func oyuncu_solda() -> bool:
	var o = en_yakin_oyuncu()
	return o == null or o.global_position.x < global_position.x


## Oyuncuya nişanlı mermi (hız sınıfı 0..4).
## 12.28: `ongor` ile oyuncunun gideceği yere atılır (mermi süresi kadar ileri, zorluğa göre).
func nisanla_ates(from: Vector2, sinif := 2, ongor := false) -> DusmanMermisi:
	var o = en_yakin_oyuncu()
	var hedef: Vector2 = hedef_noktasi(o) if o else dunya.cam + Vector2(Dunya.VIEW.x / 2.0, 255.0)
	if ongor and o:
		hedef = Takim.ongoru(self, o, minf(from.distance_to(hedef) / (Dunya.nisanli_hiz(from, hedef, sinif).length() * Ayar.mermi_carpani()), 1.0))
	var m: DusmanMermisi = dunya.dusman_mermisi(from, Dunya.nisanli_hiz(from, hedef, sinif), tur)
	if m:
		dunya.yonlu_ses("enemy_fire",global_position.x)
	return m


## Ayağı (+15) aşağıdaki ilk zemine oturur (işaretler kabaca konabilsin).
func yere_otur(ayak := 15.0) -> void:
	var y: float = dunya.fizik.zemin_y(global_position.x, global_position.y + ayak - 24.0)
	if y < INF and y - (global_position.y + ayak) < 80.0:
		global_position.y = y - ayak


## Ateş arası (kare) zorluğa göre.
func ates_arasi(kare: int) -> int:
	return maxi(1, roundi(kare * float(Ayar.d("ates_arasi"))))


func ilk_ates(kare: int) -> int:
	return kare + int(Ayar.d("ilk_ates"))
