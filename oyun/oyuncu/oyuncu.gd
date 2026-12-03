## v5 motoru: oyuncu. CharacterBody2D; kökü AYAKLARDA (görünen zemin
## çizgisinde). Godot fiziği yürür, eğimlere oturur, platformlardan geçer;
## bu betik yalnızca hızları ve durumları belirler.
##
## Durumlar (DurumMakinesi): dogus (ekranın üstünden düşer), oyun (yerde /
## havada / suda), atil (hızlı kaçış), merdiven, vuruldu (geri savrulur),
## yerde_olu (yatar, sonra yeni can).
##
## Eski oyuna göre iyileştirmeler: kenardan düşünce kısa bir süre daha
## zıplanabilir (coyote time), yere değmeden az önce basılan zıplama
## sayılır (jump buffer), zıplama erken bırakılırsa daha alçak zıplanır.
##
## v5.19-v5.28'de eklenenler (ayrıntı DEGISIKLIKLER.txt):
##   v5.19  yeni silahta ad / halka / parlama; suda göğüse kadar gömülme
##   v5.20  ışık sütunuyla doğuş (kamera dönüşü beklenir), can gidince kızıl parlama
##   v5.22  ikinci silah yuvası (yedek_silah, SELECT ile geçiş), mağaza yetenekleri
##   v5.23  SELECT basılı tutulunca AŞIRI YÜKLEME, TEK VURUŞ modu (tek kalp)
##   v5.24  atılırken değen düşman mermisi SEKER
##   v5.27  dron varken D kapsülü dronun cinsini değiştirir
##   v5.28  "arac" durumu: zırhlı araca binince hasarı araç alır
class_name Oyuncu
extends CharacterBody2D

const YURU := 60.0                  # px/s
const YERCEKIMI := 500.0            # px/s²
const ZIPLA := -246.0               # px/s
const SU_ZIPLA := -180.0
const KISA_ZIPLA := -120.0          # zıplama erken bırakılınca hız buna iner
const KISA_SURE := 0.1              # ...ama en az bu kadar basılı tutulmuşsa
const EN_HIZLI_DUSUS := 300.0
const COYOTE := 0.1                 # s: kenardan düşünce hâlâ zıplanabilir
const TAMPON := 0.12                # s: yere inmeden basılan zıplama sayılır
const BUZ_IVME := 162.0             # px/s²: buzda hızlanma
const BUZ_SURTUNME := 79.0          # px/s²: buzda yavaşlama
const ATIL_HIZ := 210.0
const ATIL_SURE := 0.267
const ATIL_KORUMA := 0.367
const ATIL_BEKLEME := 0.467
const TIRMAN_HIZ := 60.0
const KENAR := 20.0                 # ekran kenarından en az bu kadar içeride
const GOVDE_YARICAP := 6.0
const GOVDE_BOY := 26.0
const BAS_PAYI_PG := 4.0

var dunya
var girdi: Girdi
var no := 1
var dm := DurumMakinesi.new(self)
var can := Can.new()
var tabanca := Tabanca.new(self)
var gorunum: OyuncuGorunum
var hasar_kutusu: Area2D

var canlar := 3
var silah_no := Silahlar.NORMAL
var silah_seviye := 1               # v5.4: aynı silahı yeniden alınca 2, 3
var hizli := false
var sola := false
var nisan := 2
var suda := false
var yuzey := 0                      # ayağın altındaki karonun kodu (0 havada)
var zipliyor := false               # zıplayarak havalandı (düşmedi)
var koruma := 0.0                   # s: yeni can / vurulma koruması (yanıp söner)
var kalkan := 0.0                   # s: kalkan kutusu (B): renk değiştirir
var atil_koruma := 0.0
var atil_bekleme := 0.0
var havada_atildi := false
var _atil_yon := 1.0
var _hava_yon := 0.0                # havada süren yatay yön (eski oyundaki gibi)
var _coyote := 0.0
var _tampon := 0.0
var _zipla_sure := 0.0
var _platformdan_in := 0.0
var _cukur_kurtar := false
var _olu_sure := 0.0
var merdiven_adim := 0
var dron = null                     # yardımcı dron (D kapsülü)

# v5.22: İKİNCİ SİLAH YUVASI. Elinde özel silah varken başka silah alınırsa
# eskisi buraya geçer (-1: boş); SELECT ile ikisi arasında geçilir.
var yedek_silah := -1
var yedek_seviye := 1
var _yedek_ipucu := false        # "SELECT: SİLAH DEĞİŞTİR" ipucu bir kez gösterilir

# v5.23: AŞIRI YÜKLEME. SELECT bu kadar kare (yaklaşık yarım saniye) basılı
# tutulursa asiri_yukle() çalışır; daha kısa basış silah değiştirir.
const YUKLEME_BASILI := 26

# v5.24: SEKTİRME. Atılmanın (atıl) ilk SEKTIRME_PENCERE saniyesinde değen
# düşman mermisi sönmez, güçlü bir mermi olarak geri gönderilir (_sektir).
const SEKTIRME_PENCERE := 0.15
const SEKTIRME_HASAR := 6
const SEKTIRME_PUAN := 200
var _select_kare := 0            # SELECT kaç karedir basılı
var _yukleme_ipucu := false      # "SELECT BASILI TUT" ipucu bir kez gösterilir
var _ust_merdiven := false
var _teknede := false               # v5.3: en son teknenin güvertesine bastı


func _ready() -> void:
	collision_layer = Katman.bit(Katman.OYUNCU)
	collision_mask = Katman.maske([Katman.ZEMIN, Katman.PLATFORM, Katman.SU_ZEMIN])
	floor_snap_length = 6.0
	floor_max_angle = deg_to_rad(50.0)   # kenarın yuvarlak köşesinde de durulsun
	floor_constant_speed = true
	floor_stop_on_slope = true
	safe_margin = 0.05
	var cs := CollisionShape2D.new()
	var sh := CapsuleShape2D.new()
	sh.radius = GOVDE_YARICAP
	sh.height = GOVDE_BOY
	cs.shape = sh
	cs.position = Vector2(0, -GOVDE_BOY / 2.0)
	add_child(cs)
	hasar_kutusu = Kutular.alan(Rect2(-5, -32, 10, 35), Katman.OYUNCU_HASAR,
		[Katman.DUSMAN_VURUS, Katman.TOPLANIR])
	add_child(hasar_kutusu)
	add_child(can)
	can.kur(_kalp_sayisi())
	gorunum = OyuncuGorunum.new()
	gorunum.oyuncu = self
	add_child(gorunum)
	# v5.5: silahın seviyesi (2: enerji halkası, 3: altın) oyuncunun üstünde görünür
	var aura := SilahAurasi.new()
	aura.oyuncu = self
	add_child(aura)
	# v5.42: kalkan / doğuş koruması baloncuğu (kullanıcının efekt sayfası)
	var balon := KalkanBalonu.new()
	balon.oyuncu = self
	add_child(balon)
	visible = false
	dm.gec("dogus")


## Hasar kutusunun dünyadaki dikdörtgeni (patronların vuruş testleri için).
func govde_rect() -> Rect2:
	var cs := hasar_kutusu.get_child(0) as CollisionShape2D
	var b: Vector2 = (cs.shape as RectangleShape2D).size
	return Rect2(global_position + cs.position - b / 2.0, b)


# "arac": v5.28'de zırhlı araçtayken de oyuncu canlı sayılır (hasarı araç alır).
func canli() -> bool:
	return dm.ad in ["oyun", "atil", "merdiven", "arac"]


## Oyunda mı (canı bitip seyirci olmadı mı)?
func oyunda() -> bool:
	return dm.ad != "bitti"


func yerde_mi() -> bool:
	return canli() and is_on_floor() and not (asit_suyu())


func egimde() -> bool:
	return yuzey >= 6 and yuzey <= 11


func dalgin() -> bool:
	return suda and girdi.basili(Girdi.ASAGI) and is_on_floor()


func yatiyor() -> bool:
	return dm.ad == "oyun" and is_on_floor() and not suda and girdi.basili(Girdi.ASAGI) \
			and girdi.yatay() == 0.0


func asit_suyu() -> bool:
	return dunya.asit and suda


func _physics_process(delta: float) -> void:
	if koruma > 0.0:
		koruma -= delta
	if kalkan > 0.0:
		kalkan -= delta
	if atil_koruma > 0.0:
		atil_koruma -= delta
	if atil_bekleme > 0.0:
		atil_bekleme -= delta
	if _platformdan_in > 0.0:
		_platformdan_in -= delta
		if _platformdan_in <= 0.0:
			set_collision_mask_value(Katman.PLATFORM, true)
	dm.fizik(delta)
	if OS.has_environment("V5IZ") and dunya.frame % 10 == 0 and dunya.frame > int(OS.get_environment("V5IZ")): print("IZ ", dunya.frame, " ", global_position.round(), " ", dm.ad, " f=", is_on_floor(), " w=", is_on_wall(), " v=", velocity.round())
	tabanca.isle(delta, canli() and not dalgin() and dm.ad != "arac")
	# SELECT: kısa basış silah değiştirir (bırakılınca), YUKLEME_BASILI kare
	# basılı tutuş aşırı yüklemeyi başlatır. Tutarken silah renginde kıvılcım
	# çıkar (ipucu). Araçtayken (araç kendi silahını kullanır) ve ekran
	# durmuşken sayılmaz.
	if canli() and dm.ad != "arac" and not dunya.tamam and not dunya.duraklatildi:
		if girdi.basili(Girdi.SELECT):
			_select_kare += 1
			if _select_kare == YUKLEME_BASILI:
				asiri_yukle()
			elif _select_kare > 8 and _select_kare < YUKLEME_BASILI and silah_no != Silahlar.NORMAL and _select_kare % 4 == 0:
				Parcacik.kivilcim(global_position + Vector2(0, -18), Vector2.UP, 2, Silahlar.al(silah_no).renk.lightened(0.4))
		else:
			if _select_kare > 0 and _select_kare < YUKLEME_BASILI:
				silah_degistir()
			_select_kare = 0
	else:
		_select_kare = 0
	if canli():
		_isabetleri_denetle()
		if canli() and _nehir_denetle():
			pass
		elif global_position.y - dunya.cam.y >= Dunya.VIEW.y + 2.0:
			koruma = 0.0
			vur("dusme")
	gorunum.guncelle(delta)


# ------------------------------------------------------------ doğuş ----


# v5.28: ZIRHLI ARAÇ (oyun/mekanik/zirhli_arac.gd). Binince "arac" durumuna
# geçilir: oyuncu aracın konumunu ve yönünü izler, çarpışması kapanır, hasarı
# araç alır (vur() erken döner).
var arac = null


func araca_bin(a) -> void:
	arac = a
	dm.gec("arac")


# Araçtan iner (zipla: AŞAĞI+ZIPLA ile hoplayarak). Aracın içinden çıkıp
# yere gömülmesin diye 22 px yukarı alınır; kısa koruma verilir.
func aractan_in(zipla: bool) -> void:
	dm.gec("oyun")
	global_position.y -= 22.0
	reset_physics_interpolation()
	velocity = Vector2(0.0, ZIPLA * 0.85 if zipla else 0.0)
	zipliyor = zipla
	koruma = maxf(koruma, 1.0)


# "arac" durumunun giriş / her kare / çıkış kancaları.
func _arac_gir() -> void:
	velocity = Vector2.ZERO
	collision_mask = 0
	atil_koruma = 0.0


func _arac_fizik(_delta: float) -> void:
	if arac == null or not is_instance_valid(arac):
		dm.gec("oyun")
		return
	global_position = arac.global_position
	sola = arac.sola


func _arac_cik() -> void:
	arac = null
	collision_mask = Katman.maske([Katman.ZEMIN, Katman.PLATFORM, Katman.SU_ZEMIN])


# Doğuş iki aşamalıdır (v5.20): _dogus_gir kamera gerekirse önce yukarı
# döner (kamera.dogus_oncesi); dönüş bitince _dogus_yap oyuncuyu ışık
# sütunuyla yerleştirir.
func _dogus_gir() -> void:
	visible = true
	velocity = Vector2.ZERO
	sola = false
	_hava_yon = 0.0
	tabanca.sifirla()
	set_collision_mask_value(Katman.PLATFORM, true)
	set_collision_mask_value(Katman.ZEMIN, true)
	# Kamera uzun bir dönüşe girdiyse oyuncu görünmez bekler.
	if dunya.kamera.dogus_oncesi():
		visible = false
		_dogus_bekliyor = true
		return
	_dogus_yap()


var _dogus_bekliyor := false


# Doğuş durumunun her karesi: kamera dönüşü bitince doğuşu tamamlar.
func _dogus_fizik(_delta: float) -> void:
	if _dogus_bekliyor and not dunya.kamera.donuyor():
		_dogus_bekliyor = false
		visible = true
		_dogus_yap()


# Oyuncuyu kameranın içine yerleştirir, canı / korumayı verir, ışık sütununu
# ve sesi başlatır.
func _dogus_yap() -> void:
	var cam: Vector2 = dunya.cam
	var y: float = cam.y + 96.0 + 18.0
	var x: float = cam.x + 72.0 - float(int(cam.x) & 15) + (24.0 if no == 2 else 0.0)
	if _cukur_kurtar and dunya.kamera.guvenli_x >= 0.0:
		var geri := clampf(dunya.kamera.guvenli_x - 20.0, cam.x + 24.0, cam.x + Dunya.VIEW.x - 32.0)
		if _guvenli_inis(geri, y, false):
			x = geri
	x = _inis_x(x, y)
	# ikili oyun: yerdeki ortağın yanına iner
	for o in dunya.oyuncular:
		if o != self and o.canli() and o.is_on_floor():
			var yan := -18.0 if no == 2 else 18.0
			var ox: float = o.global_position.x
			var hedef := clampf(ox + yan, cam.x + 24.0, cam.x + Dunya.VIEW.x - 32.0)
			x = hedef if _bos_mu(hedef, o.global_position.y - 4.0) else ox
			y = o.global_position.y - 4.0
			koruma += 1.0
	# v5.3: nehirde tekne yoldaysa güvertenin üstüne iner
	var tk = dunya.tekne
	if tk != null and tk.gidiyor(dunya.frame):
		x = tk.orta() + (14.0 if no == 2 else -10.0)
		y = tk.global_position.y - 36.0
		_teknede = true
	global_position = Vector2(x, y)
	reset_physics_interpolation()    # v5.19: yeni yerde eski konumdan süzülmesin
	if _cukur_kurtar:
		_cukur_kurtar = false
	else:
		canlar -= 1
		can.kur(_kalp_sayisi())
	koruma = float(Ayar.d("dogus_koruma")) / 60.0 + (koruma if koruma > 0.0 else 0.0)
	_konum_tazele()
	gorunum.dogus_efekti()
	dunya.ses("dogus")
	dm.gec("oyun")


## Oyuncu bir yere taşındı (doğuş, ışınlama): yerde mi bilgisi eski yerden
## kalmasın diye bir kez sıfır hızla fiziğe sorar.
func _konum_tazele() -> void:
	velocity = Vector2(0, 1)
	move_and_slide()
	velocity = Vector2.ZERO


func _bos_mu(x: float, ayak: float) -> bool:
	for k in [-24.0, -12.0, -2.0]:
		var c: int = dunya.fizik.kod_px(Vector2(x, ayak + k))
		if c >= 2 and c != 4:
			return false
	return true


func _guvenli_inis(x: float, y: float, genis := true) -> bool:
	if not _bos_mu(x, y):
		return false
	var dip: float = dunya.cam.y + Dunya.VIEW.y
	var noktalar := [x, x + 16.0, x + 30.0, x - 8.0] if genis else [x]
	for nx in noktalar:
		if not dunya.fizik.zemin_var(Vector2(nx, y), dip):
			return false
	return true


func _inis_x(x: float, y: float) -> float:
	if _guvenli_inis(x, y):
		return x
	var cam: Vector2 = dunya.cam
	var sx := 40.0 - float(int(cam.x) & 15)
	while sx < Dunya.VIEW.x - 32.0:
		if _guvenli_inis(cam.x + sx, y):
			return cam.x + sx
		sx += 16.0
	sx = 40.0 - float(int(cam.x) & 15)
	while sx < Dunya.VIEW.x - 32.0:
		if _guvenli_inis(cam.x + sx, y, false):
			return cam.x + sx
		sx += 16.0
	return x


# -------------------------------------------------------- oyun durumu ----

func _oyun_fizik(delta: float) -> void:
	var yerde := is_on_floor()
	var suda_once := suda
	suda = yerde and dunya.fizik.kod_px(global_position + Vector2(0, -4)) == 4
	if suda and not suda_once:
		Skor.olay("dalis")
	yuzey = dunya.fizik.kod_px(global_position + Vector2(0, 4 - FizikKurucu.YUZEY)) if yerde else 0
	if yerde and yuzey == 0:
		yuzey = dunya.fizik.kod_px(global_position + Vector2(0, 12 - FizikKurucu.YUZEY))
	if yerde:
		_coyote = COYOTE
		havada_atildi = false
		if zipliyor or _hava_yon != 0.0:
			if not suda:
				dunya.ses("land")
				# v5.54: iniş tozu (yalnız gerçek iniş: havadayken; yeni yanıp sönme yok)
				EfektKare.oynat(dunya.efektler, global_position + Vector2(0, 14), "fx_toz", 6, 4, 8, false,
					Color(1, 1, 1, 0.9), 0.8)
		zipliyor = false
		_hava_yon = 0.0
	else:
		_coyote -= delta
	if girdi.yeni_basildi(Girdi.ZIPLA):
		_tampon = TAMPON
	elif _tampon > 0.0:
		_tampon -= delta
	# hızlı kaçış
	if girdi.yeni_basildi(Girdi.ATIL) and _atilabilir():
		dm.gec("atil")
		return
	var yon := girdi.yatay()
	if dalgin():
		yon = 0.0
	# zıplama (ya da aşağı + zıplama: platformdan in / atıl)
	if _tampon > 0.0 and _coyote > 0.0:
		var sadece_asagi := girdi.basili(Girdi.ASAGI) and yon == 0.0 and not girdi.basili(Girdi.YUKARI)
		if sadece_asagi and yerde and _platformda():
			_tampon = 0.0
			_platformdan_in = 0.25
			set_collision_mask_value(Katman.PLATFORM, false)
			global_position.y += 2.0
			_hava_yon = yon
		elif sadece_asagi and yerde and Ayar.asagi_zipla_atil and _atilabilir():
			_tampon = 0.0
			dm.gec("atil")
			return
		else:
			_tampon = 0.0
			_coyote = 0.0
			velocity.y = SU_ZIPLA if suda else ZIPLA
			zipliyor = true
			_zipla_sure = 0.0
			_hava_yon = yon
			yerde = false
	if not yerde:
		_zipla_sure += delta
		var k: float = dunya.yercekimi_k(global_position.x)
		velocity.y = minf(velocity.y + YERCEKIMI * k * delta, EN_HIZLI_DUSUS * (1.0 if k >= 1.0 else 0.7))
		# değişken zıplama yüksekliği
		if zipliyor and velocity.y < KISA_ZIPLA and not girdi.basili(Girdi.ZIPLA) and _zipla_sure >= KISA_SURE:
			velocity.y = KISA_ZIPLA
		if yon != 0.0:
			_hava_yon = yon
		velocity.x = _hava_yon * YURU
	else:
		var hedef := yon * YURU
		if dunya.buzda(global_position) and not egimde():
			velocity.x = move_toward(velocity.x, hedef, (BUZ_IVME if hedef != 0.0 else BUZ_SURTUNME) * delta)
		else:
			velocity.x = hedef
		if not zipliyor:
			velocity.y = maxf(velocity.y, 0.0)
	if yon > 0.0:
		sola = false
	elif yon < 0.0:
		sola = true
	elif not yerde and _hava_yon != 0.0:
		sola = _hava_yon < 0.0
	# v5.2 tipi: rüzgâr bu karelik iter (kendi hızına eklenmez)
	var r: float = dunya.ruzgar(global_position.x, dunya.frame, yerde) + _tasima(yerde)
	var vx := velocity.x
	velocity.x += r
	_ekran_siniri()
	move_and_slide()
	if r != 0.0:
		velocity.x = 0.0 if (is_on_wall() or velocity.x == 0.0) else vx
	_ekrana_sikistir()
	nisan = nisan_hesapla(girdi.simdi, sola, not is_on_floor(), egimde())
	if _merdivene_tutun():
		dm.gec("merdiven")


## v5.3: tekne güvertedekini kendi hızıyla taşır; güverteden zıplayan da
## havada teknenin hızını korur (yoksa tekne altından kayıp giderdi).
func _tasima(yerde: bool) -> float:
	var t = dunya.tekne
	if t == null:
		return 0.0
	if yerde:
		_teknede = t.ustunde(global_position)
	return t.hiz(dunya.frame) if _teknede else 0.0


## v5.3: nehre düştü mü? (suyun içinde durulmaz)
func _nehir_denetle() -> bool:
	var n = dunya.nehir
	if n == null or global_position.y < n.y + 8.0 or not n.su_var(global_position.x):
		return false
	Parcacik.kivilcim(Vector2(global_position.x, n.y), Vector2.UP, 12, Color(0.8, 0.95, 1.0))
	dunya.ses("dive")
	vur("nehir")
	return true


## İnce bir platformun (ya da hareketli zeminin) üstünde mi? (aşağı + zıpla ile inilir)
func _platformda() -> bool:
	if yuzey == 1:
		return true
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_normal().y < -0.5 and (c.get_collider() is HareketliZemin or c.get_collider() is TitrekPlatform):
			return true
	return false


func _ekran_siniri() -> void:
	var sx: float = global_position.x - dunya.cam.x
	if velocity.x < 0.0 and sx <= KENAR:
		velocity.x = 0.0
	elif velocity.x > 0.0 and sx >= Dunya.VIEW.x - KENAR:
		velocity.x = 0.0


func _ekrana_sikistir() -> void:
	var cam: Vector2 = dunya.cam
	global_position.x = clampf(global_position.x, cam.x + KENAR - 1.0, cam.x + Dunya.VIEW.x - KENAR + 1.0)


## Eski oyunla aynı nişan (0..12): yukarı, çapraz yukarı, ileri, çapraz
## aşağı, eğimde yatış, yatış, havada aşağı; 7..12 sola bakarken aynası.
static func nisan_hesapla(tuslar: int, sol: bool, havada: bool, egim: bool) -> int:
	var yukari := tuslar & Girdi.YUKARI != 0
	var asagi := tuslar & Girdi.ASAGI != 0
	var yatay := tuslar & (Girdi.SAG | Girdi.SOL) != 0
	var i := 2
	if asagi and yatay:
		i = 3
	elif asagi:
		i = 6 if havada else (4 if egim else 5)
	elif yukari:
		i = 1 if yatay else 0
	return 12 - i if sol else i


# ---------------------------------------------------------- atılma ----

func _atilabilir() -> bool:
	if atil_bekleme > 0.0 or suda:
		return false
	return is_on_floor() or not havada_atildi


func _atil_gir() -> void:
	var yon := girdi.yatay()
	_atil_yon = yon if yon != 0.0 else (-1.0 if sola else 1.0)
	sola = _atil_yon < 0.0
	atil_koruma = ATIL_KORUMA
	if not is_on_floor():
		havada_atildi = true
		zipliyor = true
	velocity = Vector2(_atil_yon * ATIL_HIZ, 0.0)
	dunya.ses("dash")
	if is_on_floor():
		EfektKare.oynat(dunya.efektler, global_position + Vector2(-_atil_yon * 8.0, 14), "fx_toz", 6, 3, 8, false,
			Color(1, 1, 1, 0.9), 0.7, false, _atil_yon < 0.0)    # v5.54: atılma tozu (geride kalır)
	Skor.olay("atilma")


func _atil_fizik(_delta: float) -> void:
	velocity = Vector2(_atil_yon * ATIL_HIZ + _tasima(is_on_floor()), 0.0)
	_ekran_siniri()
	move_and_slide()
	_ekrana_sikistir()
	if dm.kare % 3 == 0:
		gorunum.hayalet()
	if dm.sure >= ATIL_SURE:
		atil_bekleme = ATIL_BEKLEME
		velocity.x = 0.0
		_hava_yon = girdi.yatay()
		dm.gec("oyun")


# -------------------------------------------------------- merdiven ----

func _merdiven_var(p: Vector2) -> bool:
	return dunya.fizik.merdiven.has(Vector2i(floori(p.x) >> 4, floori(p.y) >> 4))


func _merdivene_tutun() -> bool:
	if dunya.fizik.merdiven.is_empty() or suda:
		return false
	var p := global_position
	if girdi.basili(Girdi.YUKARI) and (_merdiven_var(p + Vector2(0, -18)) or _merdiven_var(p + Vector2(0, -7))):
		return not (zipliyor and velocity.y < -90.0)
	if girdi.basili(Girdi.ASAGI) and is_on_floor() and _merdiven_var(p + Vector2(0, 11)) \
			and not _merdiven_var(p + Vector2(0, 1)):
		global_position.y += 8.0
		return true
	return false


func _merdiven_gir() -> void:
	global_position.x = floorf(global_position.x / 16.0) * 16.0 + 8.0
	velocity = Vector2.ZERO
	zipliyor = false
	_hava_yon = 0.0
	collision_mask = 0


func _merdiven_cik() -> void:
	collision_mask = Katman.maske([Katman.ZEMIN, Katman.PLATFORM, Katman.SU_ZEMIN])


func _merdiven_fizik(_delta: float) -> void:
	if girdi.basili(Girdi.SOL):
		sola = true
	elif girdi.basili(Girdi.SAG):
		sola = false
	nisan = nisan_hesapla(0, sola, false, false)
	if girdi.yeni_basildi(Girdi.ZIPLA):
		velocity = Vector2(girdi.yatay() * YURU, ZIPLA * 0.7)
		zipliyor = true
		_zipla_sure = 0.0
		_hava_yon = girdi.yatay()
		dm.gec("oyun")
		# hemen bir adım: "yerde" bilgisi merdivene tutunmadan önceki yerden kalmasın
		move_and_slide()
		return
	var dy := 0.0
	if girdi.basili(Girdi.YUKARI):
		dy = -TIRMAN_HIZ
	elif girdi.basili(Girdi.ASAGI):
		dy = TIRMAN_HIZ
	var ayak := global_position
	var fz: FizikKurucu = dunya.fizik
	if dy != 0.0 and dunya.frame % 14 == 0:
		dunya.ses("ladder")
	var adim := dy / 60.0
	if dy < 0.0:
		var bacak := ayak + Vector2(0, -6)
		if not _merdiven_var(bacak):
			var kod := fz.kod_px(bacak)
			if kod != 0 and kod != 4:
				# merdivenin tepesi: ayaklar üstteki zemine gelince orada dur
				var hedef := fz.zemin_y(ayak.x, bacak.y)
				if ayak.y + adim <= hedef:
					global_position.y = hedef
					velocity = Vector2.ZERO
					Skor.olay("merdiven")
					dm.gec("oyun")
					return
			else:
				# merdivenin tepesi zemindeki bir boşlukta: yandaki zemine çık
				# (eski oyunda burada asılı kalınıyordu)
				for yan in ([-10.0, 10.0] if sola else [10.0, -10.0]):
					var k := fz.kod_px(Vector2(ayak.x + yan, bacak.y))
					if k >= 1 and k <= 3:
						var hedef := fz.zemin_y(ayak.x + yan, bacak.y)
						if ayak.y + adim <= hedef + 1.0:
							global_position = Vector2(ayak.x + yan, hedef)
							velocity = Vector2.ZERO
							Skor.olay("merdiven")
							dm.gec("oyun")
							return
						break
				if fz.kod_px(Vector2(ayak.x - 10.0, bacak.y)) == 0 and fz.kod_px(Vector2(ayak.x + 10.0, bacak.y)) == 0:
					adim = 0.0      # ipin tepesi açıkta: orada asılı kal
		elif fz.kati_mi(floori(ayak.x) >> 4, floori(ayak.y - 34.0) >> 4):
			adim = 0.0
	elif dy > 0.0:
		var kod := fz.kod_px(ayak + Vector2(0, 4))
		if kod != 0 and kod != 1 and not _merdiven_var(ayak + Vector2(0, 4)):
			dm.gec("oyun")
			return
		if not _merdiven_var(ayak + Vector2(0, -7)) and not _merdiven_var(ayak + Vector2(0, 5)):
			dm.gec("oyun")
			return
	global_position.y += adim
	if adim != 0.0:
		merdiven_adim += 1


# ------------------------------------------------------- vurulma ----

func _isabetleri_denetle() -> void:
	for a in hasar_kutusu.get_overlapping_areas():
		if a.has_meta("toplanir"):
			var t = a.get_meta("toplanir")
			if is_instance_valid(t):
				t.al(self)
			continue
		if not a.has_meta("sebep"):
			continue
		if not canli():
			return
		# v5.24: atılmanın ilk anlarında (SEKTIRME_PENCERE) mermi vurmaz, sekler.
		if a is DusmanMermisi and atil_koruma > ATIL_KORUMA - SEKTIRME_PENCERE and not a.is_queued_for_deletion():
			_sektir(a)
			continue
		if vur(str(a.get_meta("sebep")), a.get_meta("oldurur", false)) and a is DusmanMermisi:
			a.queue_free()


## Vurulan oyuncu: zırh varsa bir kalp gider ve kısa koruma; yoksa ölür.
## Çukur, lav ve asit zırhı geçer (kolay zorlukta çukur bir kalp alır).
## Vuruş sayıldıysa true.
func vur(sebep: String, oldurur := false) -> bool:
	# Bölüm bitmişken ve araçtayken (hasarı araç alır) oyuncu vurulmaz.
	if not canli() or dunya.tamam or dm.ad == "arac":
		return false
	if sebep == "nehir":
		# v5.3: nehre düşen tekneye geri çıkarılır; son kalbi değilse ölmez
		var korunuyor := koruma > 0.0 or kalkan > 0.0
		if korunuyor or can.kalan > 1:
			dunya.oyuncu_vuruldu(self, sebep, false)
			if not korunuyor:
				can.vur(1)
				dunya.ses("player_hurt")
			koruma = 1.5
			_cukur_kurtar = true
			dm.gec("dogus")
			return true
	var cukur := sebep in ["dusme", "lav", "asit", "nehir"] or oldurur
	if not cukur and kalkan > 0.0:
		Skor.olay("kalkan_engel")
	if not cukur and (koruma > 0.0 or kalkan > 0.0 or atil_koruma > 0.0 or dalgin()):
		return false
	if cukur and (koruma > 0.0 or kalkan > 0.0) and sebep != "dusme":
		return false
	var olumcul: bool = can.kalan <= 1 or (cukur and not Ayar.d("cukur_guvenli"))
	dunya.olum += 1 if olumcul else 0
	dunya.oyuncu_say(no, "vurulma")
	if olumcul:
		dunya.oyuncu_say(no, "olum")
	dunya.oyuncu_vuruldu(self, sebep, olumcul)
	if not olumcul:
		can.vur(1)
		koruma = 1.5
		# v5.4: vurulunca silah bir seviye düşer
		# SAĞLAM KABZA (mağaza) seviye kaybını önler.
		if not Magaza.var_mi("saglam"):
			silah_seviye = maxi(1, silah_seviye - 1)
		dunya.ses("player_hurt")
		# v5.20: can gidince karakter kızıl parlar, ekran kısa sarsılır.
		gorunum.silah_parla(Color(1.0, 0.25, 0.2))
		gorunum.sendele()        # v5.40: kısa sendeleme (yalnız çizim; kontrol kilitlenmez)
		# v5.32: sarsıntı ve titreşim artık Dunya.oyuncu_vuruldu -> GeriBildirim'de
		if cukur:
			_cukur_kurtar = true
			dm.gec("dogus")
		return true
	if dunya.god_mode:
		canlar += 1
		_silah_kaybet()
		dm.gec("dogus")
		return true
	dunya.ses("player_death")
	dm.gec("vuruldu")
	return true


# Doğuşta verilen kalp sayısı: zorluğun zırhı (+ ZIRH PLAKASI mağaza
# yeteneği); TEK VURUŞ modunda (meydan okuma dışında) her zorlukta tek kalp.
func _kalp_sayisi() -> int:
	if Ayar.tek_vurus and Magaza.etkin:
		return 1
	return int(Ayar.d("zirh")) + (1 if Magaza.var_mi("kalp") else 0)


# v5.24 SEKTİRME: atıl sırasında değen düşman mermisi sönmek yerine güçlü
# (1,5 kat hızlı, SEKTIRME_HASAR) bir oyuncu mermisi olarak geri gider: ekrandaki
# en yakın düşmana, yoksa geldiği yöne. Bonus puan, "SEKTİ!" yazısı ve
# 0,14 sn'lik ağır çekim verir.
func _sektir(dm_: DusmanMermisi) -> void:
	var p: Vector2 = dm_.global_position
	var yon: Vector2 = -dm_.hiz.normalized() if dm_.hiz.length() > 1.0 else Vector2(-1.0 if sola else 1.0, 0.0)
	var en := 1000000000.0
	for e in get_tree().get_nodes_in_group("hedef"):
		if not e.vurulabilir() or not dunya.ekranda(e.global_position, 0.0):
			continue
		var u: float = e.global_position.distance_to(p)
		if u < en:
			en = u
			yon = (e.global_position - p).normalized()
	dm_.queue_free()
	var m := Mermi.new()
	m.position = p
	m.kur(dunya, self, Silahlar.al(Silahlar.NORMAL), yon, true)
	m.hiz *= 1.5
	m.hasar = SEKTIRME_HASAR
	dunya.aktorler.add_child(m)
	dunya.puan_ekle(SEKTIRME_PUAN)
	dunya.ses("hit")
	dunya.ses("weapon")
	dunya.yazi("SEKTİ!", global_position + Vector2(0, -44), Color("9af0ff"))
	Parcacik.kivilcim(p, yon, 8, Color(0.7, 0.95, 1.0))
	HDIsik.parla(p, Color(0.6, 0.9, 1.0), 1.6, 26, 0.5)
	gorunum.silah_parla(Color(0.6, 0.9, 1.0))
	Skor.olay("sektirme")
	# Kısa ağır çekim; başka bir ağır çekim sürerken üst üste binmez.
	if is_equal_approx(Engine.time_scale, 1.0):
		Engine.time_scale = 0.35
		get_tree().create_timer(0.14, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


# v5.23 AŞIRI YÜKLEME: elindeki özel silahın bir seviyesi feda edilir
# (1. seviyedeyse silah gider; yedek varsa o ele gelir). Karşılığında
# silahın seviyesine (sv) göre büyüyen bir yarıçapta düşman mermileri söner
# (3. seviyede ekrandakilerin hepsi), düşmanlar hasar alır (patronlar
# dalga_vurur ile birkaç vuruş), kısa dokunulmazlık gelir. Tüfekte (NORMAL)
# yapılamaz.
func asiri_yukle() -> void:
	if silah_no == Silahlar.NORMAL:
		dunya.ses("hit")
		return
	var sv := silah_seviye
	var renk: Color = Silahlar.al(silah_no).renk
	# Bedel: silah bir seviye düşer ya da yedeğe / tüfeğe dönülür.
	if silah_seviye > 1:
		silah_seviye -= 1
	elif yedek_silah >= 0:
		silah_no = yedek_silah
		silah_seviye = yedek_seviye
		yedek_silah = -1
		yedek_seviye = 1
	else:
		silah_no = Silahlar.NORMAL
		silah_seviye = 1
	# Etki: mermileri söndür, hedeflere hasar ver, korunma süresi kazan.
	var p: Vector2 = global_position + Vector2(0, -16)
	var yaricap := 80.0 + 30.0 * sv
	for m in get_tree().get_nodes_in_group("dusman_mermisi"):
		if sv >= 3 or m.global_position.distance_to(p) <= yaricap:
			Parcacik.duman(m.global_position, 1, Color(renk.lightened(0.5), 0.6))
			m.queue_free()
	for e in get_tree().get_nodes_in_group("hedef"):
		if not e.vurulabilir():
			continue
		var uzak: float = e.global_position.distance_to(p)
		if e.patron:
			if uzak < yaricap + 90.0:
				for i in sv + 1:
					e.dalga_vurur()
		elif uzak <= yaricap:
			e.set_meta("yukleme_kurbani", true)
			e.can.vur(4 + 6 * sv)
	koruma = maxf(koruma, 0.8 + 0.5 * sv)
	dunya.ses("explosion")
	dunya.ses("vent")
	dunya.salla(0.2 + 0.08 * sv)
	dunya.yazi("AŞIRI YÜKLEME!", global_position + Vector2(0, -50), renk.lightened(0.4))
	HDIsik.parla(p, renk, 2.2, int(yaricap), 0.6)
	var h := YuklemeHalkasi.new()
	h.renk = renk
	h.yaricap = yaricap
	h.position = p
	dunya.efektler.add_child(h)
	gorunum.silah_parla(renk)
	Skor.olay("yukleme", sv)


# Aşırı yükleme halkası: 0,4 sn'de yarıçapa kadar genişleyip söner.
class YuklemeHalkasi extends Node2D:
	var renk := Color.WHITE
	var yaricap := 100.0
	var t := 0.0

	func _physics_process(delta: float) -> void:
		t += delta
		if t > 0.4:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k := t / 0.4
		var r := yaricap * (0.15 + 0.85 * sqrt(k))
		draw_circle(Vector2.ZERO, r, Color(renk.lightened(0.6), 0.22 * (1.0 - k)))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(renk.lightened(0.7), 1.0 - k), 4.0)
		draw_arc(Vector2.ZERO, r * 0.72, 0.0, TAU, 40, Color(renk, (1.0 - k) * 0.7), 2.0)
		for i in 12:
			var yon := Vector2.from_angle(i * TAU / 12.0 + 0.2)
			draw_line(yon * r * 0.5, yon * r, Color(1, 1, 1, (1.0 - k) * 0.6), 1.0)


# v5.22: eldeki silahla yedek yuva yer değiştirir (SELECT kısa basış).
func silah_degistir() -> void:
	if yedek_silah < 0:
		return
	var s := silah_no
	var sv := silah_seviye
	silah_no = yedek_silah
	silah_seviye = yedek_seviye
	yedek_silah = s
	yedek_seviye = sv
	gorunum.silah_parla(Silahlar.al(silah_no).renk)
	dunya.ses("weapon")


# Ölünce silahın akıbeti. SİLAH MİRASI (mağaza) silahı korur; yedek silah
# varsa kaybedilen yerine o ele gelir (v5.22).
func _silah_kaybet() -> void:
	if Magaza.var_mi("miras"):
		return
	if not Ayar.d("silah_kalir"):
		if yedek_silah >= 0:
			silah_no = yedek_silah
			silah_seviye = yedek_seviye
			yedek_silah = -1
			yedek_seviye = 1
			hizli = false
			dron_kaybet()
			return
		silah_no = Silahlar.NORMAL
		silah_seviye = 1
		hizli = false
		dron_kaybet()
	else:
		silah_seviye = maxi(1, silah_seviye - 1)


## D kapsülü: yardımcı dron (can kaybedince gider). Dron varken yeni kapsül
## cinsini değiştirir: SALDIRI -> KALKAN -> AVCI (v5.27).
func dron_al() -> void:
	if dron and is_instance_valid(dron):
		dron.cins_degis((dron.cins + 1) % YardimciDron.ADLAR.size())
		dunya.ses("power_up")
		return
	dron = YardimciDron.new()
	dron.kur(dunya, self)


func dron_kaybet() -> void:
	if dron and is_instance_valid(dron):
		dron.git()
	dron = null


func _vuruldu_gir() -> void:
	velocity = Vector2(75.0 if sola else -75.0, -135.0)
	collision_mask = Katman.maske([Katman.ZEMIN, Katman.PLATFORM, Katman.SU_ZEMIN])


func _vuruldu_fizik(delta: float) -> void:
	velocity.y = minf(velocity.y + 450.0 * delta, 240.0)
	velocity.x = 75.0 if sola else -75.0
	move_and_slide()
	if global_position.y - dunya.cam.y >= Dunya.VIEW.y + 16.0 or (is_on_floor() and dm.sure > 0.1):
		dm.gec("yerde_olu")


func _yerde_olu_gir() -> void:
	velocity = Vector2.ZERO


func _yerde_olu_fizik(_delta: float) -> void:
	if dm.sure < 1.6:
		return
	if canlar <= 0:
		visible = false
		dm.gec("bitti")
		dunya.oyuncu_bitti(self)
		return
	_silah_kaybet()
	# v5.20: ceset yok olurken küçük bir toz / kıvılcım kalır.
	Parcacik.kivilcim(global_position + Vector2(0, -4), Vector2.UP, 6, Color(0.8, 0.85, 1.0))
	dm.gec("dogus")


# v5.19: yeni silah alınınca adı yazılır; silahın renginde ışık, halka ve
# karakter parlaması çıkar.
func _yeni_silah_goster() -> void:
	var v: SilahVerisi = Silahlar.al(silah_no)
	var renk: Color = v.renk
	dunya.yazi(Silahlar.ADLAR.get(v.kimlik, ""), global_position + Vector2(0, -48), renk.lightened(0.35))
	HDIsik.parla(global_position + Vector2(0, -18), renk, 1.2, 26, 0.45)
	var pt := SilahAurasi.SeviyePatlamasi.new()
	pt.renk = renk
	pt.seviye = 1
	pt.position = global_position + Vector2(0, -16)
	dunya.efektler.add_child(pt)
	gorunum.silah_parla(renk)


## Silah kutusundan: yeni silah (R hızlı ateşi açar).
## v5.22: yedekteki silahın aynısı alınırsa önce ona geçilir, sonra güçlenir;
## başka bir silahta eldeki yedeğe geçer (yuva boşsa). HAZIR SİLAH mağaza
## yeteneği yeni silahı 2. seviyeden başlatır.
func silah_al(no_: int) -> void:
	if no_ < 0:
		hizli = true
	elif no_ == silah_no:
		# v5.4: aynı silahı yeniden aldı: güçlenir (en çok 3)
		if silah_seviye < 3:
			silah_seviye += 1
			Skor.olay("seviye", silah_seviye)
			var renk: Color = Silahlar.al(silah_no).renk
			dunya.yazi("SEVİYE %d!" % silah_seviye if silah_seviye < 3 else "SEVİYE 3 - EN GÜÇLÜ!",
				global_position + Vector2(0, -44), renk.lightened(0.3) if silah_seviye < 3 else SilahAurasi.ALTIN)
			HDIsik.parla(global_position + Vector2(0, -18), renk, 1.4, 30, 0.5)
			var pt := SilahAurasi.SeviyePatlamasi.new()
			pt.renk = renk
			pt.seviye = silah_seviye
			pt.position = global_position + Vector2(0, -16)
			dunya.efektler.add_child(pt)
			dunya.salla(0.12)
			if not _yukleme_ipucu and dunya.hud:
				_yukleme_ipucu = true
				dunya.hud.not_goster("SELECT BASILI TUT: AŞIRI YÜKLEME")
		else:
			dunya.puan_ekle(2000)
			dunya.yazi("+2000", global_position + Vector2(0, -44), Color("ffe060"))
	elif no_ == yedek_silah:
		silah_degistir()
		silah_al(no_)
		return
	else:
		if silah_no != Silahlar.NORMAL and yedek_silah < 0:
			yedek_silah = silah_no
			yedek_seviye = silah_seviye
			Skor.olay("yedek")
			if not _yedek_ipucu and dunya.hud:
				_yedek_ipucu = true
				dunya.hud.not_goster("SELECT: SİLAH DEĞİŞTİR")
		silah_no = no_
		silah_seviye = 2 if Magaza.var_mi("hazir") and no_ > 0 else 1
		_yeni_silah_goster()
	if no_ >= 0:
		Skor.olay("silah", no_)
	dunya.ses("weapon")
