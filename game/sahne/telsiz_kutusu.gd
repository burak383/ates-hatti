## v5.44: TELSİZ KUTUSU. Hikâye bölümlerinin başında (oyun içi) ve sonunda (geçiş sinematiği) alt
## orta şeritte yarı saydam koyu bir kutu: solda 18x16 portre, yanında konuşanın adı ve daktilo
## yazısı. Metinler assets/dil/telsiz.json (araclar/metin/telsiz_uret.py üretir):
##   {"1": {"giris": [[konusan, tr, en]], "cikis": [...]}, ..., "ara11": [tr, en], "final21": [tr, en],
##    "gizli": [[konusan, tr, en]]}
## Konuşan: KOMUTAN (ekranda ALBAY AKSOY, portresi assets/hikaye/portre_aksoy_telsiz.png), MAVİ, KIZIL ya da "" (anlatım: portresiz, italik).
## Tek oyuncuda MAVİ ve KIZIL kendi adı ve portresiyle konuşur; iki oyuncuda P1 = MAVİ, P2 = KIZIL
## (P1 KIZIL MUHAFIZ ise roller yer değiştirir). Her satır ~1,5 sn + uzunluğu kadar kalır;
## 12.80: dokunmatikte kutuya dokununca sonraki satır, köşedeki ATLA hepsini geçer. Klavye ve kolda ATEŞ bir sonraki satıra geçirir (oyun içinde `atla_cb`). Oyun duraklatılınca bekler.
## `oto` kapalıysa sahip (geçiş sinematiği) her karede adim() çağırır. Erisim: yanıp sönme yok,
## kutu yavaşça belirir / söner.
class_name TelsizKutusu
extends Node2D

signal bitti

const Portre = preload("res://game/sahne/portre13.gd")
var yuz := Sprite2D.new()
var boy := Vector2(18,16)
const SOL := 6.0
const ALT := 234.0
const YUKSEK := 46.0
const PORTRE := Vector2(18, 16)
const SATIR_ADIM := 12.0
const MAX_SATIR := 3
const MAX_SATIR_DOKUNMATIK := 6      # v5.53: dar şeritte daha çok satır
const RENK_KONUSAN := {
	"KOMUTAN": Color("ffd36a"), "MAVİ": Color("8cc8ff"), "KIZIL": Color("ff8a7a"), "": Color("b9b4d6"),
}
static var _veri := {}

var liste: Array = []              # [{kim, ad, metin, portre, egik}]
var oto := true
var atla_cb := Callable()          # oyun içinde: bu karede ATEŞ yeni basıldı mı
var dunya = null                   # duraklatma için (isteğe bağlı)
var genislik := 426.0 - 12.0       # kutunun genişliği (geçişte panele değmesin diye daraltılır)
var baslama_gecikmesi := 60        # oto kipinde ilk satırdan önce
var _sol := SOL                    # v5.53: kutunun sol kenarı / genişliği (dokunmatikte düğmelerin arasına sığar)
var _gen := 426.0 - 12.0
var _max := MAX_SATIR
var _i := 0
var _t := 0
var _sure := 0
var _k := 1.0
var _rows: Array = []              # [str]: bu satırın sarılmış metni
var _ad_y: Yazi
var _yaz: Array = []
var _portre: Texture2D = null
var _gor := 0.0                    # 0..1 kutunun görünürlüğü
var _bitti := false
var _dokundu := false
var _atla_yazi: Yazi               # yalnız dokunmatikte
var _basladi := false


# ------------------------------------------------------------ veri ----

static func yukle() -> Dictionary:
	if _veri.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/dil/telsiz.json"))
		_veri = d if d is Dictionary else {"_": true}
	return _veri


static func _dilli(sat: Array) -> String:
	return Dil.iki(str(sat[1]), str(sat[2])) if sat.size() > 2 else str(sat[1])


## Bir bölümün girişi ("giris") ya da çıkışı ("cikis"). Çıkışta L11'de ARA SAHNE anlatımı konuşmalardan
## SONRA gelir (Kızıl sinyali haber verir, ekran kararır); L21'de FİNAL anlatımı konuşmalardan SONRA gelir.
static func bolum_satirlari(bolum: int, kip: String, iki: bool) -> Array:
	var v := yukle()
	var out: Array = []
	for sat in v.get(str(bolum), {}).get(kip, []):
		out.append(_satir(sat, iki))
	if kip == "cikis" and bolum == 11 and v.has("ara11"):
		out.append(_anlatim(v["ara11"]))
	if kip == "cikis" and v.has("final%d" % bolum):      # perde sonları: 21, 27
		out.append(_anlatim(v["final%d" % bolum]))
	return out


static func gizli_satirlari(iki: bool) -> Array:
	var out: Array = []
	for sat in yukle().get("gizli", []):
		out.append(_satir(sat, iki))
	return out


static func _anlatim(sat: Array) -> Dictionary:
	return {"kim": "", "ad": "", "metin": Dil.iki(str(sat[0]), str(sat[1])) if sat.size() > 1 else str(sat[0]), "portre": null, "egik": true}


static func _satir(sat: Array, iki: bool) -> Dictionary:
	var kim := str(sat[0])
	if kim == "":
		return _anlatim([sat[1], sat[2] if sat.size() > 2 else sat[1]])
	if Portre.YUZ.has(kim):
		var id := Portre.kim(kim,iki)
		return {"kim":kim, "ad":gorunen_ad(kim) if id.is_empty() else Portre.ad(kim,iki), "metin":_dilli(sat), "portre":Portre.doku(kim), "id":id, "egik":false}
	return {"kim": kim, "ad": gorunen_ad(kim), "metin": _dilli(sat), "portre": portre_al(kim, iki), "egik": false}


## Konuşanın portresi. İki oyuncuda MAVİ = P1, KIZIL = P2 (P1 KIZIL MUHAFIZ ise yer değiştirir).
static func portre_al(kim: String, iki: bool) -> Texture2D:
	if kim == "KOMUTAN":
		return komutan_portresi()
	if iki:
		var p1_kizil: bool = Gorunum.secili(1) == "kizil"
		var no := 1 if (kim == "MAVİ") != p1_kizil else 2
		return Gorunum.portre(no)
	return load("res://assets/v36/hud/portre_%s.png" % (("pg" if OyuncuGorunum.ESKI_MAVI_V545 else "pgn") if kim == "MAVİ" else "km"))


static var _komutan: Texture2D
## v5.45: 18x16 ALBAY AKSOY portresi (kullanıcının çizimi, alan ortalamalı küçültme; araclar/grafik/v545/karargah.py).
static func komutan_portresi() -> Texture2D:
	if _komutan == null:
		_komutan = load("res://assets/hikaye/portre_aksoy_telsiz.png")
	return _komutan


## v5.45: veri dosyasındaki "KOMUTAN" ekranda ALBAY AKSOY (EN: COL. AKSOY) görünür.
static func gorunen_ad(kim: String) -> String:
	if kim == "KOMUTAN":
		return Dil.cevir("ALBAY AKSOY")
	return kim


# ----------------------------------------------------------- akış ----

## `sigdir` > 0: toplam süre (kare) bu değeri geçecekse satırlar orantılı kısalır.
func kur(l: Array, sigdir := -1) -> void:
	liste = l
	var toplam := 0
	for s in liste:
		toplam += _ham_sure(s)
	_k = 1.0
	if sigdir > 0 and toplam > sigdir:
		_k = float(sigdir) / float(toplam)
	_ad_y = Yazi.new()
	add_child(_ad_y)
	for j in MAX_SATIR_DOKUNMATIK:
		var y := Yazi.new()
		add_child(y)
		_yaz.append(y)
	visible = false
	if liste.is_empty():
		_bitir()


func _ready() -> void:
	add_child(yuz)
	yuz.hide()
	set_physics_process(oto)    # (GDScript, _ready'de _physics_process'i kendiliğinden açar)


static func _ham_sure(s: Dictionary) -> int:
	return 90 + int(1.5 * str(s.metin).length())


var _konusuyor := false
var _bekle := 0
func _ses_kes() -> void:
	if _konusuyor:
		Ses.studyo.kes(get_instance_id())
		_konusuyor = false

func _exit_tree() -> void:
	_ses_kes()

func _satiri_ac() -> void:
	var s: Dictionary = liste[_i]
	_t = 0
	_bekle = 0
	_sure = maxi(60, int(_ham_sure(s) * _k))
	_ses_kes()
	if not Ses.muted and Ses.studyo.oku(get_instance_id(),str(s.kim),str(s.metin)):
		_konusuyor = true
		_sure = maxi(_sure,mini(420,str(s.metin).length()*4))
	_portre = s.portre
	_yerles()
	boy = Vector2.ONE*24 if s.has("id") and _gen>=170 else PORTRE
	Portre.goster(yuz,_portre,str(s.get("id","")),boy)
	var ic := _gen - 16.0 - (boy.x + 8.0 if _portre != null else 0.0)
	_rows = Yazi.sar(str(s.metin), ic)
	_ad_y.text = str(s.ad)
	_ad_y.scale.x = minf(1.0,ic / maxf(1.0,float(Yazi.width_of(_ad_y.text))))
	_ad_y.color = RENK_KONUSAN.get(str(s.kim), Color.WHITE)
	if not str(s.get("id","")).is_empty():
		_ad_y.color = Gorunum.vurgu(s.id).lightened(0.4)
	for j in _yaz.size():
		var y: Yazi = _yaz[j]
		y.color = Color("c8c2e6") if s.egik else Color("f2f0ff")
		y.egik = 0.28 if s.egik else 0.0
		y.text = ""
	queue_redraw()


## v5.53: dokunmatik denetimler görünürken kutu, joystick ile sağ düğmeler arasındaki boş şeride sığar
## (Dokunmatik.serit, oyun koordinatı); satır sayısı artar.
func _yerles() -> void:
	_sol = SOL
	_gen = genislik
	_max = MAX_SATIR
	if Dil.dokunmatik and Dokunmatik.serit.y - Dokunmatik.serit.x > 90.0:
		var x0 := maxf(SOL, Dokunmatik.serit.x + 4.0)
		var x1 := minf(SOL + genislik, Dokunmatik.serit.y - 4.0)
		if x1 - x0 > 80.0:
			_sol = x0
			_gen = x1 - x0
			_max = MAX_SATIR_DOKUNMATIK


func _physics_process(_delta: float) -> void:
	if is_queued_for_deletion() or (dunya != null and (not is_instance_valid(dunya) or dunya.is_queued_for_deletion())):
		return
	if dunya != null and is_instance_valid(dunya):
		visible = _basladi and not dunya.duraklatildi
		if dunya.duraklatildi:
			_ses_kes()
			return
	var atla := _dokundu or atla_cb.is_valid() and bool(atla_cb.call()) and _basladi
	_dokundu = false
	adim(atla)


func _atla_alani() -> Rect2:
	return Rect2(_sol + _gen - 45.0, ALT - _kutu_yuk() - 13.0, 45.0, 13.0)


## Oyun noktasındaki dokunuş kutuya mı geldi?
func tikla(p: Vector2) -> bool:
	if _bitti or not _basladi or not visible:
		return false
	if _atla_alani().grow(6).has_point(p):
		_bitir()
		return true
	_dokundu = Rect2(_sol, ALT - _kutu_yuk(), _gen, _kutu_yuk()).has_point(p)
	return _dokundu


## Bir kare ilerler (geçiş sinematiği her _adim()'de çağırır).
func adim(atla := false) -> void:
	if _bitti:
		return
	if not _basladi:
		if baslama_gecikmesi > 0:
			baslama_gecikmesi -= 1
			return
		_basladi = true
		visible = true
		_satiri_ac()
	# uzun cümle okunurken kutu bekler (en çok 4 saniye); süresi belli sinematikte beklemez
	if oto and _konusuyor and _bekle < 240 and _t == _sure - 21 and DisplayServer.tts_is_speaking():
		_bekle += 1
	else:
		_t += 1
	var son := _i >= liste.size() - 1
	# kutu yavaşça belirir; son satırdan sonra yavaşça söner
	if _i == 0 and _t <= 20:
		_gor = float(_t) / 20.0
	elif son and _t > _sure - 20:
		_gor = maxf(0.0, float(_sure - _t) / 20.0)
	else:
		_gor = 1.0
	modulate.a = _gor
	_yazilari_guncelle()
	if (atla and _t > 8) or _t >= _sure:
		_i += 1
		if _i >= liste.size():
			_bitir()
			return
		_satiri_ac()


func _yazilari_guncelle() -> void:
	var yaz_sure := maxf(1.0, float(_sure) * 0.55)
	var kalan := int(ceil(float(_toplam_harf()) * clampf(float(_t) / yaz_sure, 0.0, 1.0)))
	var ust := ALT - _kutu_yuk() + 17.0
	var sag := Yazi.arapca("".join(_rows))
	var x := _sol + _gen - 8.0 if sag else _metin_x()
	_ad_y.hiza = Yazi.Hiza.SAG if sag else Yazi.Hiza.SOL
	_ad_y.position = Vector2(x, ALT - _kutu_yuk() + 4.0)
	for j in _max:
		var y: Yazi = _yaz[j]
		y.hiza = _ad_y.hiza
		y.position = Vector2(x, ust + j * SATIR_ADIM)
		if j < _rows.size():
			var s: String = _rows[j]
			var g := mini(kalan, s.length())
			y.text = Yazi.ilk(s, g)
			kalan -= g
		else:
			y.text = ""
	if Dil.dokunmatik and dunya != null:
		if _atla_yazi == null:
			_atla_yazi = Yazi.new()
			_atla_yazi.hiza = Yazi.Hiza.ORTA
			_atla_yazi.color = Color("ffe2b0")
			add_child(_atla_yazi)
		var c := _atla_alani()
		_atla_yazi.text = Dil.cevir("ATLA")
		_atla_yazi.scale = Vector2.ONE * minf(0.8, (c.size.x - 6.0) / maxf(1.0, Yazi.width_of(_atla_yazi.text)))
		_atla_yazi.position = c.position + Vector2(c.size.x * 0.5, 2.0)
	queue_redraw()


func _toplam_harf() -> int:
	var n := 0
	for s in _rows:
		n += s.length()
	return n


func _kutu_yuk() -> float:
	return 21.0 + _rows.size() * SATIR_ADIM if not _rows.is_empty() else YUKSEK


func _metin_x() -> float:
	return _sol + 8.0 + (boy.x + 8.0 if _portre != null else 0.0)


func _bitir() -> void:
	if _bitti:
		return
	_ses_kes()
	_bitti = true
	visible = false
	bitti.emit()
	if oto:
		queue_free()


func _draw() -> void:
	if not _basladi or _bitti or _i >= liste.size():
		return
	var yuk := _kutu_yuk()
	var r := Rect2(_sol, ALT - yuk, _gen, yuk)
	var vurgu: Color = _ad_y.color
	if _atla_yazi:
		draw_rect(_atla_alani(), Color(0.02, 0.04, 0.09, 0.88))
		draw_rect(_atla_alani(), Color("ffb45a", 0.9), false, 1.0)
	draw_rect(r, Color(0.02, 0.04, 0.09, 0.88))
	draw_rect(r, Color("5e7398", 0.8), false, 1.0)
	draw_rect(Rect2(r.position, Vector2(2, yuk)), vurgu)
	draw_rect(Rect2(r.position, Vector2(26, 1)), vurgu)
	for j in 4:
		draw_rect(Rect2(r.end.x - 17 + j * 3, r.position.y + 10 - j * 2, 2, 2 + 2 * j), vurgu)
	if _portre != null:
		var p := Vector2(_sol + 6.0, r.position.y + 5.0)
		draw_rect(Rect2(p - Vector2(1, 1), boy + Vector2(2, 2)), Color(0.45, 0.55, 0.8, 0.9))
		yuz.position = p
