## v5.52: DOKUNMATİK DÜĞMELER (iOS / dokunmatik ekran).
## Pencerenin üstünde (Ekran'ın CanvasLayer'ı) çizilir; oyunun kendi girdi
## eylemlerine (right/left/down/up, jump, fire, dash, select, start)
## Input.action_press / action_release ile bağlanır, oyun mantığına dokunmaz.
##  * Sol altta yön kolu (8 yön; sabit, ayarla kayan), sağ altta ATEŞ (büyük) / ZIPLA / ATIL,
##    sağ üstte DURAKLAT (start) ve SİLAH (select; basılı tut = aşırı yük).
##  * Çoklu dokunma: her parmak ayrı bir denetime bağlanır.
##  * Yalnız dokunmatik cihazda ya da --dokunmatik-test ile görünür. Kol takılırsa
##    gizlenir, ekrana dokunulunca geri gelir. 2 oyuncuda yalnız 1. oyuncuyu sürer.
##  * Menülerde (BaslikEkrani) yalnız sol üstte GERİ düğmesi görünür; satırlara
##    dokunma Ekran -> Main.menu_tikla -> BaslikEkrani.tikla yoludur.
##  * --dokunmatik-sim "kare:tip:parmak:x:y;..." (tip d=bas, s=sürükle, b=bırak):
##    test için sahte InputEventScreenTouch / ScreenDrag gönderir.
class_name Dokunmatik
extends Node2D

## 2 oyunculu yolun (Main._oyuncu_tuslari) okuduğu bit maskesi (yalnız 1. oyuncu).
static var bitler := 0

const EYLEM_BIT := {"right": Girdi.SAG, "left": Girdi.SOL, "down": Girdi.ASAGI, "up": Girdi.YUKARI,
	"jump": Girdi.ZIPLA, "fire": Girdi.ATES, "dash": Girdi.ATIL, "select": Girdi.SELECT, "start": Girdi.START}

const CERCEVE := {"ates": Color("ff9a4a"), "zipla": Color("ffc060"), "atil": Color("7fd8ff"),
	"select": Color("c9b6ff"), "start": Color("f2ead8")}

const MAVI := Color("86deff")
const ZEMIN := Color("0a1325")
const KENAR := Color("040816")
const OKLAR := [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]
const YONLER := [Girdi.SAG, Girdi.SOL, Girdi.ASAGI, Girdi.YUKARI]

var ana: Node                       # Main
var ekran: Ekran                    # v5.53: resmin yeri (düğme yerleşimi)
var _gorunur_istek := false         # cihaz dokunmatik mi / test bayrağı
var _kol_var := false
var _gizli := false                 # kol takılı: gizle (dokunuşta geri gelir)
var _guvenli := Rect2()
var _u := 40.0                      # birim (piksel)
var _kontrol := {}                  # kimlik -> [merkez, yarıçap]
var _stick_alan := Rect2()
var _stick_r := 80.0
var _dokunus := {}                  # parmak -> {"tip": "stick"/"dugme", "id", "orig", "pos"}
var _basili := {}                   # eylem -> true (şu an Input'a basılı gönderilen)
var _son_mod := -1
var _son_alan := Rect2()
var _son_boyut := 0.0
var _kol_yonu := 0
var _test := false
const EYLEMLER := ["ates", "zipla", "atil"]
const ESIK := [0.26, 0.17, 0.10]
const MM_EN_COK := 8.5
const YAKALA := 1.1            # düğme kenarından bu kadar birim uzağa düşen parmak da düğmeyi basar
const KAYMA_EN_COK := 0.22     # isabet merkezinin parmağa doğru en çok kayması (yarıçap payı)
var _dpi := 0                  # test: cihaz yerine kullanılacak nokta yoğunluğu
var _kayma := {}               # kimlik -> alışılmış sapma (yarıçap payı); çizim yerinde kalır, isabet alanı kayar
## Bu bölümdeki dokunuşlar: [düğmeye, yakına düşüp yakalanan, boşa]
static var sayac := PackedInt32Array([0, 0, 0])
## Eğitimin şu an istediği denetim (stick, ates, zipla, atil, select): çevresinde halka atar.
static var vurgu := ""
var _sim: Array = []
var _kare := 0


## Bu cihazda dokunmatik denetimler kullanılabilir mi (menüde satırları göstermek için de)?
static func kullanilabilir() -> bool:
	return OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--dokunmatik-test") or DisplayServer.is_touchscreen_available()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var a := OS.get_cmdline_user_args()
	_test = a.has("--dokunmatik-test")
	_gorunur_istek = OS.has_feature("mobile") or _test
	# masaüstünde dokunmatik ekran varsa ilk gerçek dokunuşa kadar gizli
	_kol_var = not Input.get_connected_joypads().is_empty() and not _test
	_gizli = _kol_var
	Input.joy_connection_changed.connect(_kol_degisti)
	var si := a.find("--dokunmatik-sim")
	if si >= 0 and si + 1 < a.size():
		for kayit in a[si + 1].split(";", false):
			var p := kayit.split(":")
			if p.size() >= 5:
				_sim.append([int(p[0]), p[1], int(p[2]), Vector2(float(p[3]), float(p[4]))])
	Dil.dokunmatik_ayarla(gorunur_mu())
	_yerlestir()


func _kol_degisti(_dev: int, _bagli: bool) -> void:
	if _test:
		return
	_kol_var = not Input.get_connected_joypads().is_empty()
	_gizli = _kol_var
	if _gizli:
		_hepsini_birak()
	Dil.dokunmatik_ayarla(gorunur_mu())
	queue_redraw()


func gorunur_mu() -> bool:
	if not (_gorunur_istek or _dokunmatik_goruldu) or _gizli:
		return false
	return true


var _dokunmatik_goruldu := false


# ------------------------------------------------------------ yerleşim ----

## Bir milimetre kaç çizim birimi (dpi bilinmiyorsa sınır koyma).
func _mm() -> float:
	var dpi := _dpi if _dpi > 0 else (DisplayServer.screen_get_dpi() if OS.has_feature("mobile") else 0)
	return dpi / 25.4 * get_viewport().get_visible_rect().size.y / maxf(1.0, get_window().size.y) if dpi > 60 else 1e6


func _yerlestir() -> void:
	_kayma.clear()
	var pencere := get_viewport().get_visible_rect().size
	_guvenli = Ekran.guvenli_alan(pencere)
	var carpan := float(Ayar.dokunmatik_boyut) / 100.0
	# v5.53: birim resmin yüksekliğine göre (iPad 4:3'te alt/üst siyah bant düğmeleri şişirmesin)
	var taban := minf(_guvenli.size.x, _guvenli.size.y)
	if ekran != null and ekran.resim != null and ekran.resim.size.y > 1.0:
		taban = minf(taban, ekran.resim.size.y)
	# Sağ üçgen ile üst komutlar ve ortadaki telsiz arasında yer bırak.
	# 12.37: tablette düğmeler parmağa göre büyür, ekrana göre değil: birim en çok 8,5 mm.
	_u = clampf(minf(taban * 0.102, MM_EN_COK * _mm()) * carpan, 18.0, minf(204.0, taban * 0.132))
	var u := _u
	var s := _guvenli
	var m := 0.55 * u
	_kontrol.clear()
	_kontrol["ates"] = [s.end - Vector2(1.98, 2.12) * u, 1.36 * u]
	_kontrol["zipla"] = [s.end - Vector2(4.64, 1.65) * u, 1.10 * u]
	_kontrol["atil"] = [s.end - Vector2(3.71, 3.97) * u, 0.93 * u]
	_ust_dugmeler(s, u, m)
	_stick_r = 1.72 * u
	var varsayilan := _kontrol.duplicate(true)
	for i in 3:
		_kontrol[["ates","zipla","atil"][i]][1] *= float(Ayar.yari_cap[i])/100.0
	var yerler := _taslak if _duzen else Ayar.dugme_yerleri
	for id in EYLEMLER:
		var v = yerler.get(id)
		if v is Vector2 and v.is_finite():
			_kontrol[id][0] = s.end - v * u
	# Boyut/ekran değişince tek düğmeyi diğerinin üstüne düşürme.
	if not _uygun():
		for id in EYLEMLER:
			_kontrol[id][1] = varsayilan[id][1]
	if not _uygun():
		_kontrol = varsayilan
		if _duzen:
			_taslak.clear()
	if _solak():
		for id in EYLEMLER + ["start", "select"]:
			_kontrol[id][0] = _ayna(_kontrol[id][0])
	_serit_hesapla()
	_stick_alan = Rect2(s.position.x, s.position.y + s.size.y * 0.3, s.size.x * 0.42, s.size.y * 0.7)
	if _solak():
		_stick_alan.position.x = s.end.x - _stick_alan.size.x
	if s != _son_alan or not is_equal_approx(_son_boyut, u):
		_son_alan = s
		_son_boyut = u
		if not _dokunus.is_empty():
			_hepsini_birak()
	queue_redraw()


## v5.53: DURAKLAT / SİLAH, HUD'un (skor / 1UP, resmin üst ~32 oyun pikseli) üstüne binmesin:
##  1) resmin üstünde siyah bant yeterliyse (iPad 4:3) bandın içinde, yan yana (gerekirse küçülür);
##  2) yanlarda siyah bant yeterliyse (19,5:9) sağ bandda, üst üste;
##  3) yoksa (16:9) sağ üstte, HUD'un hemen altında yan yana.
func _ust_dugmeler(s: Rect2, u: float, m: float) -> void:
	var resim := s
	if ekran != null and ekran.resim != null and ekran.resim.size.x > 1.0:
		resim = Rect2(ekran.resim.position, ekran.resim.size).intersection(s)
	var k := resim.size.x / 426.0
	var ust_bant := resim.position.y - s.position.y
	var sag_bant := s.end.x - resim.end.x
	var r := 0.7 * u
	var yer := 3
	var kucuk := minf(r, (ust_bant - 0.2 * u) / 2.0)
	if ust_bant >= 1.0 and kucuk >= 0.45 * u:
		yer = 1
		r = kucuk
	elif sag_bant >= 1.45 * u:
		yer = 2
	var cs := s.end.x - m - r                      # sağ düğmenin merkezi (x)
	match yer:
		1:
			var cy := s.position.y + ust_bant / 2.0
			_kontrol["start"] = [Vector2(cs, cy), r]
			_kontrol["select"] = [Vector2(cs - 2.3 * r - 0.3 * u, cy), r]
		2:
			var cx := resim.end.x + sag_bant / 2.0
			_kontrol["start"] = [Vector2(cx, s.position.y + m + r), r]
			_kontrol["select"] = [Vector2(cx, s.position.y + m + 3.3 * r), r]
		_:
			var cy2 := resim.position.y + 33.0 * k + 0.25 * u + r
			_kontrol["start"] = [Vector2(cs, cy2), r]
			_kontrol["select"] = [Vector2(cs - 2.3 * r - 0.3 * u, cy2), r]


## Alttaki boş şerit (oyun koordinatı, x aralığı): joystick'in sağı ile sağ düğmelerin solu arası.
## Telsiz kutusu dokunmatikte bu şeride sığar.
static var serit := Vector2(0.0, 426.0)


func _serit_hesapla() -> void:
	var sol := _guvenli.position.x + 0.55 * _u + 2.0 * _stick_r + 0.4 * _u
	var sag: float = _guvenli.end.x
	if _solak():
		sag -= sol - _guvenli.position.x
		sol = _guvenli.position.x
	for id in EYLEMLER:
		var c: Array = _kontrol[id]
		if _solak():
			sol = maxf(sol, c[0].x + c[1])
		else:
			sag = minf(sag, c[0].x - c[1])
	if ekran != null and ekran.resim != null and ekran.resim.size.x > 1.0:
		serit = Vector2(clampf(ekran.oyun_noktasi(Vector2(sol, 0)).x, 0.0, 426.0),
			clampf(ekran.oyun_noktasi(Vector2(sag, 0)).x, 0.0, 426.0))
	else:
		serit = Vector2(0.0, 426.0)


func _dinlenme_merkezi() -> Vector2:
	return _ayna(Vector2(_guvenli.position.x + 0.55 * _u + _stick_r + 0.4 * _u, _guvenli.end.y - 0.55 * _u - _stick_r))


# ------------------------------------------------------------- kipler ----

func _menu_modu() -> bool:
	if ana and is_instance_valid(ana.get("screen")) and ana.get("screen").has_meta("konvoy_menu"):
		return bool(ana.get("screen").get_meta("konvoy_menu"))
	if ekran and ekran.yerel and ekran.yerel.ikinci():
		return false
	if ana == null:
		return false
	# v5.58: TAM SÜRÜM ekranı da menü gibi: düğmeler gizli, dokunmalar satırlara
	var se = ana.get("_satin_ekrani")
	return ana.get("screen") is BaslikEkrani or (se != null and is_instance_valid(se))


func _baslik_sayfa() -> String:
	var b = ana.get("screen") if ana else null
	return str(b.sayfa) if b is BaslikEkrani else ""


func _duraklatildi() -> bool:
	var d = ana.get("dunya") if ana else null
	return d != null and is_instance_valid(d) and bool(d.duraklatildi)


## O an görünen denetimlerin kimlikleri.
func _gorunen() -> Array:
	if not gorunur_mu():
		return []
	if _menu_modu():      # menünün kendi GERİ düğmesi var
		return []
	if _duraklatildi():
		return EYLEMLER if _duzen else ["start", "select"]
	if _kontrol_sahnesi():
		return []
	if _gecis_sahnesi():
		return ["start"]
	return ["ates", "zipla", "atil", "start", "select"]


## v5.53: hikâye / harita / jenerik: yalnız ilerlet (ekrana dokun) ve atla (start); joystick ve
## ATEŞ / ZIPLA / ATIL yazıyı örtmesin.
func _kontrol_sahnesi() -> bool:
	var sc = ana.get("screen") if ana else null
	return sc is CanvasLayer and sc.get_child_count() > 0 and sc.get_child(0) is KontrolEkrani


func _gecis_sahnesi() -> bool:
	var sc = ana.get("screen") if ana else null
	if sc is CanvasLayer and sc.get_child_count() > 0:
		var n = sc.get_child(0)
		return n is HikayeEkrani or n is HaritaEkrani or n is Jenerik or n is GecisSinematik or n is KontrolEkrani
	return false


func _stick_acik() -> bool:
	return gorunur_mu() and not _menu_modu() and (not _duraklatildi() or _duzen) and not _gecis_sahnesi()


var _isi_ciz := false
var _yesilde := false
var _yakin_tehdit := false
var _tehlike := {}
var _tarama_kare := -1
func _process(_d: float) -> void:
	_tut_adim()
	# 120 Hz'de de fizik karesi başına en çok bir yakınlık taraması.
	var fizik := Engine.get_physics_frames()
	var tara := fizik-_tarama_kare >= 4
	if tara:
		_tarama_kare = fizik
	if tara and gorunur_mu() and not _dunya_yok() and not _duzen and not _duraklatildi():
		var yakin := {}
		_yakin_tehdit = false
		var no := 1 if ekran and ekran.yerel and ekran.yerel.ikinci() else 0
		var o = ana.dunya.oyuncular[no] if ana.dunya.oyuncular.size()>no else null
		for grup in ["dusman","dusman_mermisi"]:
			for e in get_tree().get_nodes_in_group(grup):
				if o != null and o.global_position.distance_squared_to(e.global_position) < 4900.0:
					_yakin_tehdit = true
				var nokta: Vector2 = (e.global_position - ana.dunya.cam) / Vector2(Dunya.VIEW) * ekran.resim.size + ekran.resim.position
				for id in EYLEMLER:
					if _kontrol.has(id) and nokta.distance_to(_kontrol[id][0]) < _kontrol[id][1]*1.35:
						yakin[id] = true
		if _tehlike != yakin:
			_tehlike = yakin
			queue_redraw()
	if _duzen and (not _duraklatildi() or not gorunur_mu()):
		_duzen_bitir(false)
	if gorunur_mu() and not _dunya_yok() and not ana.dunya.oyuncular.is_empty():
		var silah: Tabanca = ana.dunya.oyuncular[0].tabanca
		var kilitli := silah.kilit > 0
		var yesil := kilitli and silah.isaret() >= silah.pencere.x and silah.isaret() <= silah.pencere.y
		if yesil and not _yesilde:      # soğutma penceresi parmakta da duyulur
			_tikla(18)
		_yesilde = yesil
		var aracta: bool = ana.dunya.oyuncular[0].dm.ad == "arac"
		if vurgu != "" or aracta or _aracta:
			queue_redraw()
		_aracta = aracta
		if kilitli or _isi_ciz:
			queue_redraw()
		_isi_ciz = kilitli
	_kare += 1
	if _kare % 600 == 1 and Ayar.dokunma_titresim > 0 and Engine.has_singleton("iOS"):
		Engine.get_singleton("iOS").start_haptic_engine()      # uyuyan titreşim motoru basış anında açılırsa oyun takılır; önceden, arka planda açılır
	while not _sim.is_empty() and int(_sim[0][0]) <= _kare:
		var k: Array = _sim.pop_front()
		var ev: InputEvent
		if k[1] == "s":
			var sd := InputEventScreenDrag.new()
			sd.index = k[2]
			sd.position = k[3]
			ev = sd
		else:
			var st := InputEventScreenTouch.new()
			st.index = k[2]
			st.position = k[3]
			st.pressed = k[1] == "d"
			ev = st
		Input.parse_input_event(ev)
	Dil.dokunmatik_ayarla(gorunur_mu())      # v5.53: ipuçları dokunmatik / klavye-kol arasında geçer
	# Görünümler arasında sayfa adı biçimlendirmeden değişiklikleri izle.
	var mod := int(gorunur_mu()) | (int(_menu_modu()) << 1) | (int(_duraklatildi()) << 2) | (int(_gecis_sahnesi()) << 3)
	if mod & 2 and _baslik_sayfa() in ["ana", "giris", ""]:
		mod |= 16
	if _kontrol_sahnesi():
		mod |= 32
	if mod != _son_mod:
		_son_mod = mod
		if not _dokunus.is_empty():
			# kip değişti: gereksiz basılı kalmasın
			for p in _dokunus.keys():
				if _dokunus[p].tip == "stick" or not (_dokunus[p].id in _gorunen()):
					_dokunus.erase(p)
			_esitle()
		queue_redraw()



# --------------------------------------------------------------- girdi ----

## Ekran._input'tan gelen her dokunma olayı; bir denetim tüketirse true.
func girdi(e: InputEvent) -> bool:
	if e is InputEventScreenTouch:
		var st := e as InputEventScreenTouch
		if st.canceled:
			return _birak(st.index, true)
		if st.pressed:
			if not _dokunmatik_goruldu and not _gorunur_istek:
				_dokunmatik_goruldu = true
				_yerlestir()
			if _gizli:
				_gizli = false
				_yerlestir()
			Dil.dokunmatik_ayarla(true)
			return _bas(st.index, st.position)
		return _birak(st.index)
	if e is InputEventScreenDrag:
		var sd := e as InputEventScreenDrag
		return _surukle(sd.index, sd.position)
	return false


func _bas(idx: int, p: Vector2) -> bool:
	if not gorunur_mu():
		return false
	if _duraklatildi() and _duzen_bas(idx, p):
		return true
	var oyunda := _stick_acik() and not _duzen
	if oyunda and p.distance_to(_dinlenme_merkezi()) > _stick_r * 1.5 and ana.has_method("telsiz_tikla") and ana.telsiz_tikla(ekran.oyun_noktasi(p)):
		return true
	var en_yakin := _hangi(p, oyunda)
	if en_yakin == "start" and _gecis_sahnesi():
		_darbe("start")
		return true
	if en_yakin != "":
		_dokunus[idx] = {"tip": "dugme", "id": en_yakin, "ilk": en_yakin, "baslangic":p, "fark":Vector2.ZERO}
		if oyunda:
			_tikla(10)
		_esitle()
		queue_redraw()
		return true
	if _stick_acik() and _stick_alan.has_point(p):
		for temas in _dokunus.values():
			if temas.tip == "stick":
				return true
		# Ok üzerine basmak anında yön verir. Dışarıdaki ilk dokunuş nötrdür.
		var merkez := _dinlenme_merkezi()
		var uzaklik := merkez.distance_to(p)
		var o := merkez if Ayar.sabit_kol or (uzaklik >= 0.32 * _stick_r and uzaklik <= 1.08 * _stick_r) else p
		_kol_yonu = 0
		_dokunus[idx] = {"tip": "stick", "id": "stick", "orig": o, "pos": p,
			"ilk_nokta": p, "ilk_an": Engine.get_physics_frames(), "ilk_hareket": not Ayar.sabit_kol and o != p}
		_esitle()
		queue_redraw()
		return true
	if oyunda:
		sayac[2] += 1
	# boş yere dokunma: menü dışı sahnelerde (hikâye, jenerik...) "A" (ZIPLA) darbesi
	if ana and is_instance_valid(ana.get("screen")) and ana.get("screen").has_meta("konvoy_menu"):
		return false
	if not _menu_modu() and (_dunya_yok() or _gecis_sahnesi()):
		if _gecis_sahnesi():
			_tut_idx = idx
			_tut_kare = Engine.get_physics_frames()
			_tut_yer = p
		_darbe("jump")
		return true
	return false


## Parmağın bastığı düğme. Oyunda, düğmelerin tarafında kenarın biraz dışına düşen parmak da sayılır.
func _hangi(p: Vector2, oyunda: bool) -> String:
	var secilen := ""
	var en := INF
	for id in _gorunen():
		var c: Array = _kontrol[id]
		var r: float = c[1]
		var kenar: float = p.distance_to(c[0] + _kayma.get(id, Vector2.ZERO) * r) - r
		if kenar < en and kenar <= (YAKALA * _u if oyunda and id in EYLEMLER else 0.2 * r) and not (kenar > 0.2 * r and _stick_alan.has_point(p)):
			en = kenar
			secilen = id
	if oyunda and secilen in EYLEMLER:
		var c: Array = _kontrol[secilen]
		sayac[0 if en <= 0.2 * c[1] else 1] += 1
		_kayma[secilen] = _kayma.get(secilen, Vector2.ZERO).lerp((p - c[0]) / c[1], 0.12).limit_length(KAYMA_EN_COK)
	return secilen


## Parmak ucunda kısa tık (AYARLAR > KONTROL > DOKUNMA TİTREŞİMİ).
static func _tikla(ms: int) -> void:
	if Ayar.dokunma_titresim > 0 and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms * Ayar.dokunma_titresim, 0.28 * Ayar.dokunma_titresim)


func _dunya_yok() -> bool:
	var d = ana.get("dunya") if ana else null
	return d == null or not is_instance_valid(d)


func _komsu(p: Vector2) -> bool:
	for id in ["zipla","atil"]:
		if p.distance_to(_kontrol[id][0]) < _kontrol[id][1]*0.96:
			return true
	return false

func _surukle(idx: int, p: Vector2) -> bool:
	if _duzen and not _prova:
		if _tasi == idx:
			var once := _taslak.duplicate()
			_taslak[_hedef] = (_guvenli.end - _ayna(p + _sapma)) / _u
			if not _taslak_uygun():
				_taslak = once
			_yerlestir()
		return true
	if not _dokunus.has(idx):
		return false
	var d: Dictionary = _dokunus[idx]
	if d.tip == "stick":
		d.pos = p
		if not Ayar.sabit_kol:
			# Bir oka basıp hemen ters yöne sürüklemek kaydırma niyetidir.
			# Parmağı merkezin öteki tarafına kadar taşımayı gerektirme.
			if d.ilk_hareket:
				var fark: Vector2 = p - d.ilk_nokta
				if Engine.get_physics_frames() - d.ilk_an > 14:
					d.ilk_hareket = false
				elif fark.length() >= ESIK[Ayar.hassasiyet] * _stick_r:
					if fark.dot(d.ilk_nokta - d.orig) < 0:
						d.orig = d.ilk_nokta
					d.ilk_hareket = false
			# Parmağın gerisinden gelerek uzun sürükleme sonrası ters yöne geçişi kısalt.
			d.orig = p - (p - Vector2(d.orig)).limit_length((0.56 if Ayar.hassasiyet==2 else 0.62) * _stick_r)
		_esitle()
		queue_redraw()
	elif d.ilk == "ates" and Ayar.hedefleme > 0 and d.id == "ates" and not _duzen and (not Ayar.kaydir_ates or not _komsu(p)):
		d.fark = p - d.baslangic
		_esitle()
		queue_redraw()
	elif d.ilk in EYLEMLER and Ayar.kaydir_ates:
		# Hedefin içine girmeden değiştirme. Sınırda titreme, menüye kaçış yok.
		for id in EYLEMLER:
			var c: Array = _kontrol[id]
			if id != d.id and p.distance_to(c[0]) < float(c[1]) * 0.96:
				d.id = id
				if id=="ates":
					d.fark = Vector2.ZERO
					d.baslangic = p
				_esitle()
				queue_redraw()
				break
	return true


func _birak(idx: int, iptal := false) -> bool:
	if idx == _tut_idx:
		_tut_idx = -1
		queue_redraw()
	if _duzen and not _prova:
		if _tasi == idx:
			_tasi = -1
			_hedef = ""
			if iptal:
				_taslak = _yedek
			_yerlestir()
		return true
	if not _dokunus.has(idx):
		return false
	var d: Dictionary = _dokunus[idx]
	_dokunus.erase(idx)
	if iptal and d.tip=="stick":
		for temas in _dokunus.values():
			temas["kosma"] = true
	var eski := bitler
	_esitle()
	if iptal:
		var g := _oyuncu_girdisi()
		if g != null:
			g.iptal_et(eski & ~bitler)
	queue_redraw()
	return true


# Basma ve bırakma eşikleri farklıdır. Yatay koşuda küçük dikey sapmalar
# çömelme, merdiven veya çapraz nişan sayılmaz.
func _yon(v: Vector2) -> int:
	var esik: float = (maxf(0.09, ESIK[Ayar.hassasiyet] * 0.7) if Ayar.sabit_kol else ESIK[Ayar.hassasiyet]) * _stick_r      # sabit kolda ölü alan küçük
	# İlk kaçış hareketi daha çabuk başlar. Basılı kolun yönü kendiliğinden değişmez.
	if _yakin_tehdit and Ayar.hedefleme == 2 and _kol_yonu == 0:
		esik *= 0.78
	if v.length() < esik * (0.64 if _kol_yonu != 0 else 1.0):
		return 0
	var ax := absf(v.x)
	var ay := absf(v.y)
	var yatay := Girdi.SAG if v.x > 0.0 else Girdi.SOL
	var dikey := Girdi.ASAGI if v.y > 0.0 else Girdi.YUKARI
	var xs := (0.57 if v.y > 0.0 else 0.43) + (-0.07 if _kol_yonu & yatay else 0.04)
	var ys := (0.54 if v.y > 0.0 else 0.47) + (-0.08 if _kol_yonu & dikey else 0.04)
	return (yatay if ax >= xs * ay else 0) | (dikey if ay >= ys * ax else 0)


func _oyuncu_girdisi() -> Girdi:
	if ekran and ekran.yerel and ekran.yerel.ikinci():
		return ekran.yerel.sanal
	var d = ana.get("dunya") if ana else null
	if is_instance_valid(d) and not d.tamam and not d.girdiler.is_empty():
		return d.girdiler[0]
	return null


## Parmakların durumundan basılı eylem kümesini çıkarır, Input'a yansıtır.
func _esitle() -> void:
	var hedef_g := _oyuncu_girdisi()
	if hedef_g:
		hedef_g.hedef = Vector2.ZERO
	var olmali := {}
	for idx in _dokunus:
		var d: Dictionary = _dokunus[idx]
		if d.tip == "stick":
			_kol_yonu = _yon(d.pos - d.orig)
			for a in ["right", "left", "down", "up"]:
				if _kol_yonu & int(EYLEM_BIT[a]):
					olmali[a] = true
		else:
			if d.ilk == "ates" and Ayar.kaydir_ates:
				olmali["fire"] = true
			if hedef_g and not _duzen and (d.id=="ates" or Ayar.kaydir_ates) and d.ilk=="ates" and d.fark.length() > _kontrol.ates[1]*(0.20 if d.get("kilitli",false) else 0.33):
				var yeni: Vector2 = d.fark.normalized()
				var eski: Vector2 = d.get("son_yon",Vector2.ZERO)
				# Küçük parmak salınımında nişan açısını koru, ters çevirmede gecikme ekleme.
				if d.get("kilitli",false) and yeni.dot(eski) > (0.996 if Ayar.hedefleme==2 else 0.999):
					yeni = eski
				d.son_yon = yeni
				hedef_g.hedef = yeni
				d.kilitli = true
			else:
				d.kilitli = false
			match d.id:
				"ates": olmali["fire"] = true
				"zipla": olmali["jump"] = true
				"atil": olmali["dash"] = true
				"select": olmali["select"] = true
				"start": olmali["start"] = true
	if Ayar.oto_kos and hedef_g and not _duzen and olmali.has("fire") and not olmali.has("select") and not olmali.has("start"):
		var elle := false
		for d in _dokunus.values():
			if d.tip=="stick" or d.get("kosma",false):
				elle = true
		if not elle:
			olmali["right"] = true
	if _duzen:
		_prova_ates = olmali.has("fire")
		olmali.clear()
	for a in EYLEM_BIT:
		var iste: bool = olmali.has(a) or _darbede.has(a)
		if iste and not _basili.has(a):
			if a in ["jump", "dash", "fire", "select", "start"]:
				var g := _oyuncu_girdisi()
				if g != null:
					g.dokunus |= int(EYLEM_BIT[a])
			Input.action_press(a)
			_basili[a] = true
		elif not iste and _basili.has(a):
			Input.action_release(a)
			_basili.erase(a)
	var b := 0
	for a in _basili:
		b |= int(EYLEM_BIT[a])
	bitler = b


var _darbede := {}


## Kısa bir basış (menü dışı sahnelerde ekranın boş yerine dokunma = A).
func _darbe(eylem: String) -> void:
	var an := Engine.get_physics_frames()
	_darbede[eylem] = an
	_esitle()
	await get_tree().create_timer(0.06).timeout
	if _darbede.get(eylem, -1) != an:
		return
	_darbede.erase(eylem)
	_esitle()


func _hepsini_birak() -> void:
	_tasi = -1
	_hedef = ""
	_dokunus.clear()
	_darbede.clear()
	_kol_yonu = 0
	var g := _oyuncu_girdisi()
	if g != null:
		g.iptal_et()
	_esitle()
	queue_redraw()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_hepsini_birak()


func _exit_tree() -> void:
	for a in _basili:
		Input.action_release(a)
	bitler = 0


# -------------------------------------------------------------- çizim ----

# Vektör konturları doğrudan ekran çözünürlüğünde çizilir. Düğmeye basmak,
# boyutu veya saydamlığı değiştirmek doku indirme/yükleme gerektirmez.
func _cizgi(noktalar: PackedVector2Array, renk: Color, kalinlik: float) -> void:
	draw_polyline(noktalar, Color(KENAR, renk.a * 0.84), kalinlik * 1.47, false)
	draw_polyline(noktalar, renk, kalinlik, false)


func _ok(p: Vector2, d: Vector2, boy: float, renk: Color, kalinlik: float) -> void:
	var k := d.orthogonal() * boy
	var o := d * boy * 0.48
	_cizgi(PackedVector2Array([p - o + k, p + o, p - o - k]), renk, kalinlik)


const ATES_CIZIM := preload("res://assets/hd/arayuz/ates.webp")
const TUT := 36                   # sahnede parmağı bu kadar kare basılı tutmak sahneyi geçer
var _tut_idx := -1
var _tut_kare := 0
var _tut_yer := Vector2.ZERO


## Sahnede (hikâye, harita, geçiş) basılı tutulan parmak: halka dolunca ATLA.
func _tut_adim() -> void:
	if _tut_idx < 0:
		return
	if not _gecis_sahnesi():
		_tut_idx = -1
	elif Engine.get_physics_frames() - _tut_kare >= TUT:
		_tut_idx = -1
		_darbe("start")
	queue_redraw()


func _simge(id: String, p: Vector2, r: float, c: Color) -> void:
	var u := r * 0.1
	draw_set_transform(p, 0.0, Vector2(u, u))
	match id:
		"zipla":
			_ok(Vector2(0,-1.2), Vector2.UP, 4.35, c, 1.55)
			_cizgi(PackedVector2Array([Vector2(0,-2.2), Vector2(0,4.6)]), c, 1.6)
		"atil":
			for x in [-2.2, 2.2]:
				_ok(Vector2(x,0), Vector2.RIGHT, 3.65, c, 1.7)
		"select":
			for d in [-1, 1]:
				_cizgi(PackedVector2Array([Vector2(-4,-1.7) * d, Vector2(4,-1.7) * d,
					Vector2(1,-4.7) * d]), c, 1.5)
		"in":      # araçtan in
			_ok(Vector2(0,1.4), Vector2.DOWN, 3.6, c, 1.5)
			_cizgi(PackedVector2Array([Vector2(0,-5), Vector2(0,2)]), c, 1.5)
			_cizgi(PackedVector2Array([Vector2(-4,4.6), Vector2(4,4.6)]), c, 1.5)
		"start":
			for x in [-3.4, 1.2]:
				draw_rect(Rect2(x,-4,2.2,8), c)
		"atla":
			for x in [-4.6, -0.6]:
				draw_colored_polygon(PackedVector2Array([Vector2(x,-3.8), Vector2(x + 4.0,0), Vector2(x,3.8)]), c)
			draw_rect(Rect2(3.4,-3.8,1.5,7.6), c)
		"devam":
			draw_colored_polygon(PackedVector2Array([Vector2(-2.8,-4.8), Vector2(4.4,0), Vector2(-2.8,4.8)]), c)
		"menu":
			for y in [-3.5, 0.0, 3.5]:
				draw_rect(Rect2(-4, y - 0.8, 8, 1.6), c)
	draw_set_transform(Vector2.ZERO)


func _yuz(p: Vector2, r: float, renk: Color, alfa: float, bas: bool) -> void:
	var z := ZEMIN.lerp(renk, 0.51 if bas else 0.08)
	var k := maxf(1.5, r * 0.043)
	draw_circle(p, r, Color(z, minf(0.93, alfa + (0.24 if bas else 0.04))), true, -1, true)
	draw_arc(p, r, 0, TAU, 64, Color(KENAR, alfa), k * 1.8, true)
	draw_arc(p, r, 0, TAU, 64, Color(renk, minf(1.0, alfa + 0.18)), k, true)
	draw_arc(p, r * 0.88, 0, TAU, 64, Color(renk, alfa * 0.56), k * 0.46, true)
	for i in 2:
		var a := PI * (0.5 + i)
		draw_arc(p, r * 0.94, a - 0.28, a + 0.28, 12, Color(renk, alfa + 0.14), 1.25 * k, true)


func _vurgula(p: Vector2, r: float, renk: Color) -> void:
	var k := 0.5 if Erisim.sakin() else fposmod(_kare / 48.0, 1.0)
	draw_arc(p, r * (1.04 + 0.28 * k), 0, TAU, 64, Color(renk.lightened(0.35), 1.0 - k * 0.9), r * 0.07, true)


func _draw() -> void:
	if not gorunur_mu():
		return
	var alfa := float(Ayar.dokunmatik_alfa) * 0.01
	if _duraklatildi():
		_duzen_ciz()
	if _duzen:
		alfa = 0.76
	var tutulan := {}
	var merkez := _dinlenme_merkezi()
	var kol := Vector2.ZERO
	for d in _dokunus.values():
		tutulan[d.id] = true
		if d.tip == "stick":
			merkez = d.orig
			kol = (d.pos - d.orig).limit_length(_stick_r * 0.55)
	if _basili.has("fire") or (_duzen and _prova_ates):
		tutulan["ates"] = true
	if _stick_acik():
		var r := _stick_r
		var aktif := tutulan.has("stick")
		# Kenardan başlanan dokunuşta da okları güvenli alan içinde göster.
		merkez = merkez.clamp(_guvenli.position + Vector2.ONE * r, _guvenli.end - Vector2.ONE * r)
		_yuz(merkez, r, MAVI, alfa * 0.72, false)
		if vurgu == "stick" and not aktif:
			_vurgula(merkez, r, MAVI)
		for i in 4:
			var yon: Vector2 = OKLAR[i]
			var acik: bool = aktif and (_kol_yonu & YONLER[i]) != 0
			var c := MAVI if acik else Color("e1edff")
			c.a = 1.0 if acik else minf(0.96, alfa + 0.28)
			_ok(merkez + yon * r * 0.68, yon, r * 0.15, c, r * 0.06)
		var kn := merkez + kol
		_yuz(kn, r * 0.348, MAVI, minf(0.9, alfa + 0.19), aktif)
		draw_circle(kn, r * 0.095, Color(MAVI, alfa + 0.15), true, -1, true)
	var paused := _duraklatildi()
	if _tut_idx >= 0:
		var pay := float(Engine.get_physics_frames() - _tut_kare) / TUT
		if pay > 0.25:
			draw_arc(_tut_yer, _u * 0.8, -PI / 2.0, -PI / 2.0 + TAU * pay, 48, Color("ffd08a"), _u * 0.12, true)
	for id in _gorunen():
		var c: Array = _kontrol[id]
		var bas: bool = tutulan.has(id) or _hedef == id
		var simge: String = ("devam" if id == "start" else "menu") if paused and not _duzen else ("atla" if id == "start" and _gecis_sahnesi() else id)
		var renk: Color = CERCEVE[id]
		var aracta: bool = id == "select" and not paused and not _dunya_yok() and not ana.dunya.oyuncular.is_empty() and ana.dunya.oyuncular[0].dm.ad == "arac"
		if aracta:
			simge = "in"
			_vurgula(c[0], c[1], renk)
		var r: float = float(c[1]) * (0.94 if bas else 1.0)
		var soluk := _tehlike.has(id) and not paused and not _duzen
		if id == "ates":
			draw_texture_rect(ATES_CIZIM, Rect2(c[0] - Vector2.ONE * r, Vector2.ONE * r * 2.0), false,
				Color(1.3, 1.25, 1.2, 1.0) if bas and not soluk else Color(1, 1, 1, alfa * 0.4 if soluk else minf(1.0, alfa + 0.42)))
		else:
			_yuz(c[0], r, renk, alfa*0.24 if soluk else alfa, bas and not soluk)
		if vurgu == id and not paused and not bas:
			_vurgula(c[0], r, renk)
		var girdi := _oyuncu_girdisi()
		if id=="ates" and girdi and girdi.hedef != Vector2.ZERO:
			var uc: Vector2 = c[0]+girdi.hedef*r*1.23
			var yan: Vector2 = girdi.hedef.orthogonal()*r*.11
			var dip: Vector2 = uc-girdi.hedef*r*.21
			draw_colored_polygon(PackedVector2Array([uc,dip+yan,dip-yan]),Color("bcfff6"))
			draw_line(c[0]+girdi.hedef*r*0.64,c[0]+girdi.hedef*r*1.12,Color("8affed"),r*0.09,true)
		var ton := Color.WHITE if bas else renk.lightened(0.25)
		ton.a = 0.38 if soluk else minf(1.0, alfa + 0.36)
		_simge(simge, c[0], r, ton)
		if id=="ates" and not paused and _isi_ciz and not _dunya_yok() and not ana.dunya.oyuncular.is_empty():
			var silah = ana.dunya.oyuncular[0].tabanca
			draw_arc(c[0],r*1.06,TAU*silah.pencere.x-PI/2,TAU*silah.pencere.y-PI/2,20,Color("54ffd0"),r*0.09,true)
			draw_circle(c[0]+Vector2.UP.rotated(TAU*silah.isaret())*r*1.06,r*0.085,Color.WHITE)

# Düğmelerin merkezleri sağ alt köşeden, düğme boyu biriminde saklanır.
# Solak görünüm sadece çizim / temas sırasında aynalanır.
var _aracta := false
var _duzen := false
var _prova := false
var _prova_ates := false
var _taslak := {}
var _yedek := {}
var _taslak_sol := false
var _tasi := -1
var _hedef := ""
var _sapma := Vector2.ZERO


func _solak() -> bool:
	return _taslak_sol if _duzen else Ayar.solak


func _ayna(p: Vector2) -> Vector2:
	if _solak():
		p.x = _guvenli.position.x + _guvenli.end.x - p.x
	return p


func _taslak_uygun() -> bool:
	var gercek := _kontrol
	_kontrol = gercek.duplicate(true)
	for id in EYLEMLER + ["start", "select"]:
		_kontrol[id][0] = _ayna(gercek[id][0])
	_kontrol[_hedef][0] = _guvenli.end - _taslak[_hedef] * _u
	var sonuc := _uygun()
	_kontrol = gercek
	return sonuc


func _uygun() -> bool:
	var s := _guvenli
	var minimum := s.position.x + s.size.x * 0.48
	if ekran and ekran.resim:
		minimum = maxf(minimum, s.position.x + 4.39 * _u + 90 * ekran.resim.size.x / 426.0)
	for id in EYLEMLER:
		var p: Vector2 = _kontrol[id][0]
		var r: float = _kontrol[id][1]
		if p.x - r < minimum or p.y - r < s.position.y + s.size.y * 0.27:
			return false
		if p.x + r > s.end.x or p.y + r > s.end.y:
			return false
		for diger in EYLEMLER + ["start", "select"]:
			if id != diger and p.distance_to(_kontrol[diger][0]) < r + float(_kontrol[diger][1]) + 0.04 * _u:
				return false
	return true


func _duzen_bitir(kaydet: bool) -> void:
	_hepsini_birak()
	_duzen = false
	_prova = false
	if kaydet:
		Ayar.solak = _taslak_sol
		Ayar.dugme_yerleri = _taslak.duplicate()
		Ayar.ayar_degisti()
	_yerlestir()


func _panel() -> Dictionary:
	if _menu_modu():
		return {}
	var s := _guvenli
	var h := minf(s.size.y * 0.104, s.size.x * 0.065)
	var x := s.get_center().x
	if not _duzen:
		return {"ac": Rect2(s.end - Vector2(4.6, 1.2) * h, Vector2(4.6, 1.0) * h)}      # mola menüsünün dışında, sağ alt köşe
	var w := minf(s.size.x * 0.18, h * 3.15)
	var d := {}
	for i in 5:
		d[["sol", "sifir", "dene", "iptal", "kaydet"][i]] = Rect2(x + (i-2.48)*w, s.position.y + s.size.y*0.13, 0.96*w, h)
	return d


func _duzen_bas(idx: int, p: Vector2) -> bool:
	var panel := _panel()
	for islem in panel:
		if not panel[islem].has_point(p):
			continue
		_hepsini_birak()
		match islem:
			"ac":
				_duzen = true
				_taslak_sol = Ayar.solak
				_taslak = Ayar.dugme_yerleri.duplicate()
			"sol": _taslak_sol = not _taslak_sol
			"sifir": _taslak.clear()
			"dene": _prova = not _prova
			"iptal", "kaydet": _duzen_bitir(islem == "kaydet")
		_yerlestir()
		return true
	if not _duzen or _prova:
		return false
	if _tasi == -1:
		for id in EYLEMLER:
			if p.distance_to(_kontrol[id][0]) <= float(_kontrol[id][1]) * 1.1:
				_yedek = _taslak.duplicate()
				_tasi = idx
				_hedef = id
				_sapma = _kontrol[id][0] - p
				queue_redraw()
				break
	return true


func _etiket(r: Rect2, yazi: String, renk: Color) -> void:
	var f := ThemeDB.fallback_font
	var t := Dil.cevir(yazi)
	var boy := maxi(10, int(r.size.y * 0.38))
	var olcu := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, boy)
	boy = maxi(1, int(boy * minf(1.0, r.size.x * 0.91 / maxf(1, olcu.x))))
	draw_string(f, Vector2(r.position.x, r.get_center().y + (f.get_ascent(boy)-f.get_descent(boy))*0.5), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, boy, renk)


func _duzen_ciz() -> void:
	var s := _guvenli
	if _duzen:
		draw_rect(get_viewport_rect(), Color("08142a"))
		var yazi := "BİRLİKTE BASARAK DENE" if _prova else "ATEŞ, ZIPLA VE ATIL DÜĞMELERİNİ SÜRÜKLE"
		_etiket(Rect2(s.position, Vector2(s.size.x, 0.13*s.size.y)), yazi, MAVI)
	var etiket := {"ac":"TUŞLARI DÜZENLE", "sol":"SOLAK" if _solak() else "SAĞ EL",
		"sifir":"SIFIRLA", "dene":"DÜZENLE" if _prova else "DENE", "iptal":"İPTAL", "kaydet":"KAYDET"}
	var panel := _panel()
	for id in panel:
		var r: Rect2 = panel[id]
		var kenar := Color("6ef6be") if id == "kaydet" else MAVI
		if id == "iptal":
			kenar = Color("ffa290")
		draw_rect(r, Color("142641"))
		draw_rect(r, kenar, false, maxf(1, r.size.y*0.032))
		_etiket(r, etiket[id], kenar)
