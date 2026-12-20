## İskeletli patron görünümü (v5.31 animasyon pilotu): Serit ile AYNI arayüzü
## sunar (klasor, kare, capa, kat, sola, goster(ad, i), uzunluk(), anim...),
## ama kare kare şerit oynatmak yerine patronun Idle şeridinin ilk karesini
## bir örgü (Polygon2D) olarak çizer ve Skeleton2D kemikleriyle her karede
## (60 fps) BÜKER. Hareketler kodla üretilir: bekleme nefesi, yürüme
## salınımı, saldırıda hazırlık / vuruş / sönümlü geri tepme, isabette
## yaylı ezilme ve ölümde yalpalayıp çökme. Durumlar arası geçiş 0.1-0.25 sn
## içinde karışır.
##
## Tanım dosyası: <klasor>/iskelet.json (bkz. assets/v57/patron/karakoncolos).
## Dosya yoksa `IskeletSerit.olustur()` düz Serit döndürür (eski şerit oynatma).
## Örgü ve kemik ağırlıkları çalışma anında üretilir: görselin saydam olmayan
## yerini kaplayan ızgara, ağırlık = kemik doğru parçasına uzaklığa göre
## yumuşak düşüş (kemik alanı: konum + bas_ofset boyunca aci yönünde uzunluk).
## Elle ağırlık boyamak yok.
##
## v5.31 (ara patronlar): şerit adı -> durum eşlemesi genişledi (geriye
## uyumlu; eski adlar aynı davranır): Run / WalkAttack* = Walk; Attack2,
## Attack3 ... = saldırı, ama "saldiri2", "saldiri3" pozuyla (yoksa "saldiri");
## Prepare, Prepare2 = hazırlık: "hazirla", "hazirla2" pozunu tutar; Aim ve
## Ates = nişan: "nisan" pozunu tutar (yoksa "hazirla")
## (poz yoksa saldırı pozunun tersi = geriye yaslanma). WalkAttack yürürken
## ek olarak "yuru2" pozunu karıştırır. Poz adları serbesttir (json'daki
## her "hareket" anahtarı derlenir).
##
## Hareket verisi (iskelet.json > "hareket"): poz adı -> kemik adı -> terim
## listesi. Terim: {rot (derece), x, y (px), sx, sy (ölçek farkı), f, faz, k}.
## k: "s" sabit, "t" zamanla sinüs (f Hz), "a" yürüme adım fazıyla sinüs
## (f = adım çevrimi başına katsayı), "c" ölümde çökme ilerlemesi (0..1),
## "y" ölümde yalpa (sin(t) x çökmenin ortasında en güçlü). k yoksa: f varsa
## "t", yoksa "s" ("olum" pozunda "c").
class_name IskeletSerit
extends Serit

const K_S := 0
const K_T := 1
const K_A := 2
const K_C := 3
const K_Y := 4
const POZLAR := ["bekle", "yuru", "hava", "saldiri", "isabet", "olum"]
const PARLAMA_GOLGE := preload("res://game/iskelet_parlama.gdshader")

## klasor -> hazır örgü {pts, uv, polys, tex, agirlik: Array[PackedFloat32Array]}
static var _orgu_onbellek := {}
static var _json_onbellek := {}

var _ilk_klasor := ""
var _veri: Dictionary = {}
var _kok: Node2D          # ölçek (kat) ve sola dönme (aynalama)
var _ic: Node2D           # resim koordinatlarını capa'ya göre kaydırır
var _iskelet: Skeleton2D
var _poli: Polygon2D
var _kemikler: Array[Bone2D] = []
var _kemik_ad: Array[String] = []
var _kemik_dinlenme: Array[Vector2] = []
var _kemik_mutlak: Array[Vector2] = []   # v5.36: dinlenme konumu (kare resminde, iskelet uzayı)
var _ebeveyn_i: Array[int] = []          # v5.36: ebeveyn kemiğin sırası (-1: kök)
var _isik := {}           # parça nesnesi -> parlama örgüsü
var _poz := {}            # poz adı -> terim listesi (derlenmiş)
var _hazir := false

# durum
var _durum := "Idle"
var _t := 0.0
var _adim := 0.0
var _hiz := 0.0                 # px/sn (yumuşatılmış)
var _son_konum := Vector2.ZERO
var _w_yuru := 0.0
var _w_hava := 0.0
var _w_olum := 0.0
var _w_hazir := 0.0
var _w_yuru2 := 0.0
var _yuru_sald := false
var _sald_poz := "saldiri"
var _haz_poz := "hazirla"
var _sald_t := 99.0             # saldırı başlayalı beri süre
var _sald_tut := 0.0
var _isabet_h := 0.0
var _isabet_artik := 0.0
var _isabet_v := 0.0
var _son_parla := 0
var _olum_t := 0.0

# kemik başına birikim
var _r: PackedFloat32Array
var _px: PackedFloat32Array
var _py: PackedFloat32Array
var _sx: PackedFloat32Array
var _sy: PackedFloat32Array


func _init(folder := "", frame_size := 96, scale_by := 2.0, anchor := Vector2(48, 96)) -> void:
	super(folder, frame_size, scale_by, anchor)
	_ilk_klasor = folder
	scale = Vector2.ONE


## Klasörde iskelet.json varsa IskeletSerit, yoksa düz Serit döndürür. Patron
## betikleri `Serit.new(...)` yerine bunu çağırır (aynı bağımsız değişkenler).
static func olustur(folder: String, frame_size: int, scale_by: float, anchor: Vector2) -> Serit:
	# test seçeneği: --iskeletsiz eski şerit oynatmayı zorlar (önce/sonra karşılaştırması)
	if _json_oku(folder).is_empty() or "--iskeletsiz" in OS.get_cmdline_user_args():
		return Serit.new(folder, frame_size, scale_by, anchor)
	return IskeletSerit.new(folder, frame_size, scale_by, anchor)


static func _dizin(folder: String) -> String:
	return folder if folder.begins_with("res://") else "res://assets/craftpix/" + folder


static func _json_oku(folder: String) -> Dictionary:
	var yol := _dizin(folder) + "/iskelet.json"
	if not _json_onbellek.has(yol):
		var d := {}
		if FileAccess.file_exists(yol):
			var f := FileAccess.open(yol, FileAccess.READ)
			var j = JSON.parse_string(f.get_as_text())
			if j is Dictionary:
				d = j
			else:
				push_warning("iskelet.json okunamadı: " + yol)
		_json_onbellek[yol] = d
	return _json_onbellek[yol]


# ------------------------------------------------------------- kurulum --

func _ready() -> void:
	_kur_dugumler()


func _kur_dugumler() -> void:
	if _hazir:
		return
	_veri = _json_oku(_ilk_klasor)
	if _veri.is_empty():
		return
	_hazir = true
	_kok = Node2D.new()
	_kok.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_kok)
	_ic = Node2D.new()
	_ic.position = -capa
	_kok.add_child(_ic)
	_iskelet = Skeleton2D.new()
	_ic.add_child(_iskelet)
	_kemikleri_kur()
	_poli = Polygon2D.new()
	_poli.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if _veri.get("filtre", "dogrusal") == "dogrusal" else CanvasItem.TEXTURE_FILTER_NEAREST
	_ic.add_child(_poli)
	_poli.skeleton = _poli.get_path_to(_iskelet)
	_pozlari_derle()
	_kok.scale = Vector2(-kat if sola else kat, kat)


func _kemikleri_kur() -> void:
	var liste: Array = _veri.get("kemikler", [])
	var bul := {}
	var mutlak: Array[Vector2] = []
	for k in liste:
		var b := Bone2D.new()
		b.name = k["ad"]
		b.set_autocalculate_length_and_angle(false)
		b.set_length(float(k.get("uzunluk", 10.0)))
		var h := Vector2(k["konum"][0], k["konum"][1])
		var ebeveyn: String = k.get("ebeveyn", "")
		var yerel := h
		if ebeveyn != "" and bul.has(ebeveyn):
			yerel = h - mutlak[_kemik_ad.find(ebeveyn)]
			(bul[ebeveyn] as Bone2D).add_child(b)
		else:
			_iskelet.add_child(b)
		b.position = yerel
		b.rest = Transform2D(0.0, yerel)
		bul[k["ad"]] = b
		_kemikler.append(b)
		_kemik_ad.append(k["ad"])
		_kemik_dinlenme.append(yerel)
		_kemik_mutlak.append(h)
		_ebeveyn_i.append(_kemik_ad.find(ebeveyn) if ebeveyn != "" and bul.has(ebeveyn) else -1)
		mutlak.append(h)
	var n := _kemikler.size()
	_r.resize(n)
	_px.resize(n)
	_py.resize(n)
	_sx.resize(n)
	_sy.resize(n)


func _pozlari_derle() -> void:
	var hareket: Dictionary = _veri.get("hareket", {})
	var adlar: Array = POZLAR.duplicate()
	for k in hareket:
		if not adlar.has(k):
			adlar.append(k)
	for ad in adlar:
		var liste: Array = []
		var poz: Dictionary = hareket.get(ad, {})
		for kemik_ad in poz:
			var bi := _kemik_ad.find(kemik_ad)
			if bi < 0:
				push_warning("iskelet.json: bilinmeyen kemik " + str(kemik_ad))
				continue
			var terimler = poz[kemik_ad]
			if terimler is Dictionary:
				terimler = [terimler]
			for t in terimler:
				var f := float(t.get("f", 0.0))
				var kind := K_S
				var k := str(t.get("k", ""))
				if k == "":
					k = "t" if f != 0.0 else ("c" if ad == "olum" else "s")
				match k:
					"t": kind = K_T
					"a": kind = K_A
					"c": kind = K_C
					"y": kind = K_Y
				liste.append([bi, kind, f, float(t.get("faz", 0.0)),
					deg_to_rad(float(t.get("rot", 0.0))), float(t.get("x", 0.0)), float(t.get("y", 0.0)),
					float(t.get("sx", 0.0)), float(t.get("sy", 0.0))])
		_poz[ad] = liste


const ZIRH := preload("res://game/zirh05.gd")
var _zirh: Node2D
var _zirh_no := -1
var _hd08 := false
var _kabartma: ShaderMaterial

## Geçerli klasörün Idle karesinden örgüyü ve kemik ağırlıklarını kurar.
func _yukle(k: String) -> void:
	_klasor_son = k
	var once := _zirh_no
	_zirh_no = ZIRH.tip(k)
	if _zirh_no >= 0:
		if not _zirh:
			_zirh = ZIRH.new()
			_ic.add_child(_zirh)
		_zirh.kur(_poli,_zirh_no)
	elif once >= 0:
		_zirh.kapat()
		_poli.material = null
	_hd08 = Ayar.evren == 64
	if _zirh_no < 0:
		if _hd08 and not _kabartma:
			_kabartma = ShaderMaterial.new()
			_kabartma.shader = preload("res://game/kabartma08.gdshader")
		_poli.material = _kabartma if _hd08 else null
	_poli.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if _hd08 or _veri.get("filtre", "dogrusal") == "dogrusal" else CanvasItem.TEXTURE_FILTER_NEAREST
	anim = ""
	var o := _orgu(k)
	if o.is_empty():
		_poli.polygon = PackedVector2Array()
		_poli.texture = null
		visible = false
		return
	_poli.texture = o["tex"]
	_poli.polygon = o["pts"]
	_poli.uv = o["uv"]
	_poli.polygons = o["polys"]
	_poli.clear_bones()
	for i in _kemikler.size():
		_poli.add_bone(_poli.get_path_to(_kemikler[i]), o["agirlik"][i])
	for p in _isik.values():
		_isik_donat(p)


func _isik_donat(p: Polygon2D) -> void:
	var o := _orgu(klasor)
	if o.is_empty():
		return
	p.texture_filter = _poli.texture_filter
	p.material.set_shader_parameter("zirh_no",_zirh_no)
	p.texture = o["tex"]
	p.polygon = o["pts"]
	p.uv = o["uv"]
	p.polygons = o["polys"]
	p.clear_bones()
	for i in _kemikler.size():
		p.add_bone(p.get_path_to(_kemikler[i]), o["agirlik"][i])


func _orgu(k: String) -> Dictionary:
	var tip := ZIRH.tip(k)
	var anahtar := k + "#hd" if tip >= 0 else k
	if tip >= 0 and not _orgu_onbellek.has(anahtar):
		var dosya := "patron06" if tip >= 4 else "zirh05"
		if tip >= 17:
			dosya = ["doga09","arac09","zihin09"][(tip-17)/4]
		elif tip >= 8:
			dosya = "kovan07" if tip >= 12 and tip < 16 else "organik07"
		var atlas: Texture2D = load("res://assets/hd/%s.png" % dosya)
		_orgu_onbellek[anahtar] = _orgu_uret(Image.create_empty(kare,kare,false,Image.FORMAT_RGBA8),atlas,true)
	if _orgu_onbellek.has(anahtar):
		return _orgu_onbellek[anahtar]
	var t0 := Olcum.basla()
	var sonuc := {}
	var tex := Serit.doku(k, _veri.get("kare_ad", "Idle"))
	if tex != null:
		var img: Image = tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var ki := int(_veri.get("kare_i", 0))
		var h := mini(img.get_height(), kare)
		var parca := img.get_region(Rect2i(ki * kare, 0, kare, h))
		parca.fix_alpha_edges()
		sonuc = _orgu_uret(parca, ImageTexture.create_from_image(parca))
	_orgu_onbellek[k] = sonuc
	Olcum.bitir("iskelet orgu " + k.trim_prefix("res://assets/"), t0, 2.0)
	return sonuc


func _orgu_uret(img: Image, tex: Texture2D, tam := false) -> Dictionary:
	var g := int(_veri.get("izgara", 8))
	var w := img.get_width()
	var h := img.get_height()
	var nx := ceili(float(w) / g)
	var ny := ceili(float(h) / g)
	var idx := PackedInt32Array()
	idx.resize((nx + 1) * (ny + 1))
	idx.fill(-1)
	var pts := PackedVector2Array()
	var polys: Array = []
	for cy in ny:
		for cx in nx:
			if not tam and not _hucre_dolu(img, cx * g, cy * g, g):
				continue
			var koseler := [Vector2i(cx, cy), Vector2i(cx + 1, cy), Vector2i(cx, cy + 1), Vector2i(cx + 1, cy + 1)]
			var v: Array = []
			for q in koseler:
				var s: int = q.y * (nx + 1) + q.x
				if idx[s] < 0:
					idx[s] = pts.size()
					pts.append(Vector2(mini(q.x * g, w), mini(q.y * g, h)))
				v.append(idx[s])
			polys.append(PackedInt32Array([v[0], v[1], v[2]]))
			polys.append(PackedInt32Array([v[1], v[3], v[2]]))
	var nb: int = _veri.get("kemikler", []).size()
	var duz := PackedFloat32Array()
	duz.resize(pts.size() * nb)
	for vi in pts.size():
		var wv := _agirlik_hesapla(pts[vi])
		for bi in nb:
			duz[vi * nb + bi] = wv[bi]
	var agirlik: Array = []
	for bi in nb:
		var w_k := PackedFloat32Array()
		w_k.resize(pts.size())
		for vi in pts.size():
			w_k[vi] = duz[vi * nb + bi]
		agirlik.append(w_k)
	return {"pts": pts, "uv": pts.duplicate(), "polys": polys, "tex": tex, "agirlik": agirlik}


static func _hucre_dolu(img: Image, x0: int, y0: int, g: int) -> bool:
	var w := img.get_width()
	var h := img.get_height()
	for y in range(maxi(0, y0 - 1), mini(h, y0 + g + 1)):
		for x in range(maxi(0, x0 - 1), mini(w, x0 + g + 1)):
			if img.get_pixel(x, y).a > 0.02:
				return true
	return false


# ------------------------------------------------------- Serit arayüzü --

## Patronun her karedeki çağrısı: şerit adı seçilen DURUM'u belirler (Idle,
## Walk, Attack, Death; başka ad Idle sayılır). Kare numarası kullanılmaz.
func goster(ad: String, _i: int) -> void:
	_kur_dugumler()
	if not _hazir:
		visible = false
		return
	if klasor != _klasor_son or _hd08 != (Ayar.evren == 64):
		_yukle(klasor)
	if _poli.texture == null:
		visible = false
		return
	visible = true
	anim = ad
	var d := "Idle"
	var sald_poz := _sald_poz
	var yuru_sald := false
	if ad == "Walk" or ad == "Run" or ad.begins_with("WalkAttack"):
		d = "Walk"
		yuru_sald = ad.begins_with("WalkAttack")
	elif ad == "Death":
		d = "Death"
	elif ad == "Ates":
		d = "Hazirla"      # ateş: namlu tutulur ("nisan" pozu, yoksa "hazirla")
		_haz_poz = "nisan" if _poz.has("nisan") else "hazirla"
	elif ad.begins_with("Attack"):
		d = "Attack"
		sald_poz = "saldiri" + ad.trim_prefix("Attack")
		if not _poz.has(sald_poz):
			sald_poz = "saldiri"
	elif ad.begins_with("Prepare") or ad == "Aim":
		d = "Hazirla"
		_haz_poz = "hazirla" + ad.trim_prefix("Prepare")
		if ad == "Aim":
			_haz_poz = "nisan" if _poz.has("nisan") else "hazirla"
	_yuru_sald = yuru_sald
	if d != _durum or (d == "Attack" and sald_poz != _sald_poz):
		if d == "Attack":
			# hazırlıktan geliyorsa geriye yaslanma tamam sayılır: doğrudan vuruş
			_sald_t = float(_veri.get("saldiri_hazirlik", 0.2)) if _durum == "Hazirla" else 0.0
			if _durum == "Hazirla" and not _poz.has(_haz_poz):
				_w_hazir = 0.0   # tersi zaten saldırı eğrisinin başında (-1): çift sayma
			_sald_tut = 0.0
		if d == "Death":
			_olum_t = 0.0
		_durum = d
	if d == "Attack":
		_sald_poz = sald_poz
	_kok.scale = Vector2(-kat if sola else kat, kat)
	_kok.position = gorsel_ofset    # v5.35: saldırı telegrafı titremesi (yalnız görsel katman)


func _physics_process(_delta: float) -> void:
	if not _hazir:
		return
	var p := get_parent() as Node2D
	if p == null:
		return
	var k := p.global_position
	var dx := (k - _son_konum).length()
	_son_konum = k
	if dx < 40.0:
		_hiz = lerpf(_hiz, dx * 60.0, 0.25)
	# isabet: patronun gövde / parça parlaması yeni başladıysa yay tekmelenir
	var parla := int(p.get("_parla")) if p.get("_parla") != null else 0
	var parcalar = p.get("parcalar")
	if parcalar is Array:
		for pp in parcalar:
			parla = maxi(parla, int(pp.flash))
	if parla > _son_parla and _durum != "Death":
		_isabet_v = clampf(_isabet_v + float(_veri.get("isabet_itis", 30.0)), -50.0, 50.0)
	_son_parla = parla
	if _zirh_no >= 0 and parcalar is Array and parcalar.size() >= 2:
		_zirh.guncelle(parcalar, _durum == "Death")


func _process(delta: float) -> void:
	if not _hazir or not visible:
		return
	# Sabit pozda goster() tekrar çağrılmadan da evren değişebilir.
	if _hd08 != (Ayar.evren == 64):
		var eski_anim := anim
		_yukle(klasor)
		anim = eski_anim
	delta = minf(delta, 0.05)
	_t += delta
	var p := get_parent()
	var havada: bool = bool(p.get("air")) if p != null and p.get("air") != null else false
	var ham_hiz := maxf(_hiz, 0.0)

	# --- adım fazı (yürümede hıza bağlı)
	var adim_px := float(_veri.get("adim_px", 40.0))
	var taban := float(_veri.get("adim_taban", 0.7))
	if _durum == "Walk":
		_adim += maxf(ham_hiz / adim_px, taban) * delta
	elif ham_hiz > 8.0:
		_adim += ham_hiz / adim_px * delta

	# --- durum ağırlıkları (üstel yumuşatma, 0.1-0.25 sn)
	_w_yuru = _yaklas(_w_yuru, 1.0 if _durum == "Walk" else 0.0, delta, 0.12)
	_w_hava = _yaklas(_w_hava, 1.0 if havada and _durum != "Death" else 0.0, delta, 0.09)
	_w_olum = _yaklas(_w_olum, 1.0 if _durum == "Death" else 0.0, delta, 0.15)
	_w_hazir = _yaklas(_w_hazir, 1.0 if _durum == "Hazirla" else 0.0, delta, 0.1 if _durum == "Hazirla" else 0.06)
	_w_yuru2 = _yaklas(_w_yuru2, 1.0 if _durum == "Walk" and _yuru_sald else 0.0, delta, 0.12)
	if _durum == "Death":
		_olum_t += delta

	# --- saldırı skaleri: geriye yaslan, öne it, sönümlü dön
	_sald_t += delta
	var a := _saldiri_degeri(delta)
	if _zirh_no >= 0:
		# Görsel katman kemik / vuruş kutusu hesabına karışmaz.
		_zirh.hamle11(_durum, a, maxf(_w_hazir, _w_yuru2), _t)

	# --- isabet yayı
	var kn := float(_veri.get("isabet_yay", 900.0))
	var sn := float(_veri.get("isabet_sonum", 18.0))
	# 60 Hz referans adımını koru. Ara görüntülerde yalnız kalan süreyi örnekle.
	_isabet_artik += delta
	const ADIM := 1.0 / 60.0
	while _isabet_artik >= ADIM - 0.00000001:
		_isabet_v += (-kn * _isabet_h - sn * _isabet_v) * ADIM
		_isabet_h += _isabet_v * ADIM
		_isabet_artik = maxf(0.0, _isabet_artik - ADIM)
	var darbe := _isabet_h + _isabet_artik * (_isabet_v - (kn*_isabet_h + sn*_isabet_v)*ADIM)

	# --- ölüm ilerlemesi
	var ol_sure := maxf(0.2, float(_veri.get("olum_sure", 1.5)))
	var u := clampf(_olum_t / ol_sure, 0.0, 1.0)
	var c := u * u * (3.0 - 2.0 * u)

	# --- poz birikimi
	for i in _kemikler.size():
		_r[i] = 0.0
		_px[i] = 0.0
		_py[i] = 0.0
		_sx[i] = 0.0
		_sy[i] = 0.0
	var diri := 1.0 - _w_olum
	var kal := 1.0 - _w_yuru
	_ekle(_poz["bekle"], kal * diri, c, u)
	_ekle(_poz["yuru"], _w_yuru * diri, c, u)
	_ekle(_poz["hava"], _w_hava * diri, c, u)
	_ekle(_poz[_sald_poz], a * diri, c, u)
	if _w_hazir > 0.001:
		if _poz.has(_haz_poz):
			_ekle(_poz[_haz_poz], _w_hazir * diri, c, u)
		else:
			_ekle(_poz[_sald_poz], -_w_hazir * diri, c, u)
	_ekle(_poz.get("yuru2", []), _w_yuru2 * diri, c, u)
	_ekle(_poz["isabet"], clampf(darbe, -1.5, 1.5) * diri, c, u)
	_ekle(_poz["olum"], _w_olum, c, u)
	for i in _kemikler.size():
		var b := _kemikler[i]
		b.position = _kemik_dinlenme[i] + Vector2(_px[i], _py[i])
		b.rotation = _r[i]
		b.scale = Vector2(1.0 + _sx[i], 1.0 + _sy[i])
	_skin_kirli = true


func _ekle(poz: Array, k: float, c: float, u: float) -> void:
	if absf(k) < 0.0001:
		return
	for t in poz:
		var g := 1.0
		match int(t[1]):
			K_T: g = sin(TAU * (t[2] * _t + t[3]))
			K_A: g = sin(TAU * (t[2] * _adim + t[3]))
			K_C: g = c
			K_Y: g = sin(TAU * (t[2] * _t + t[3])) * sin(PI * u)
		g *= k
		var b: int = t[0]
		_r[b] += t[4] * g
		_px[b] += t[5] * g
		_py[b] += t[6] * g
		_sx[b] += t[7] * g
		_sy[b] += t[8] * g


## Saldırı eğrisi: hazırlık (negatif, geriye yaslanma) -> vuruş (pozitif,
## öne itiş) -> sönümlü yayla sıfıra dönüş. Saldırı sürerken küçük bir
## "tutma" payı kalır, bitince o da erir.
func _saldiri_degeri(delta: float) -> float:
	var th := float(_veri.get("saldiri_hazirlik", 0.2))
	var tv := float(_veri.get("saldiri_vurus", 0.08))
	var t := _sald_t
	if t >= 90.0:
		return 0.0
	var a := 0.0
	if t < th:
		var u := t / th
		a = -(1.0 - (1.0 - u) * (1.0 - u))
	elif t < th + tv:
		var u := (t - th) / tv
		a = lerpf(-1.0, 1.15, u * u)
	else:
		var tau := t - th - tv
		var sn := float(_veri.get("saldiri_sonum", 6.5))
		var fr := float(_veri.get("saldiri_yay", 15.0))
		a = 1.15 * exp(-sn * tau) * cos(fr * tau)
		var hedef := float(_veri.get("saldiri_tut", 0.25)) if _durum == "Attack" else 0.0
		_sald_tut = _yaklas(_sald_tut, hedef, delta, 0.15)
		a += _sald_tut
		if tau > 1.5 and absf(_sald_tut) < 0.003:
			_sald_t = 99.0
	return a


static func _yaklas(x: float, hedef: float, delta: float, tau: float) -> float:
	return lerpf(x, hedef, 1.0 - exp(-delta / tau))


# ---------------------------------------------------------- parça parlaması --

## Patron parçasının (PatronParcasi) vurulma parlaması: `r`, sağa bakan kare
## resmindeki parça kutusu; `guc` 0 ise parlama kapanır.
func parlat_bolge(sahip: Object, r: Rect2, guc: float) -> void:
	if not _hazir or _poli == null:
		return
	var p: Polygon2D = _isik.get(sahip)
	if p == null:
		if guc <= 0.0:
			return
		p = Polygon2D.new()
		var m := ShaderMaterial.new()
		m.shader = PARLAMA_GOLGE
		p.material = m
		p.texture_filter = _poli.texture_filter
		_ic.add_child(p)
		p.skeleton = p.get_path_to(_iskelet)
		_isik[sahip] = p
		_isik_donat(p)
	p.visible = guc > 0.0 and visible
	if guc > 0.0:
		var m2 := p.material as ShaderMaterial
		m2.set_shader_parameter("bolge", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
		m2.set_shader_parameter("guc", guc)


# ------------------------------------------------- v5.36: kemik sorguları --
## Vuruş kutuları, namlular ve saldırı kutuları çizimle birlikte gitsin diye:
## patron betikleri kare resmindeki (dinlenme pozundaki) bir noktanın / kutunun
## şimdiki (bükülmüş) yerini sorar. İki yol:
##  * yuzey_nokta(v): noktayı çizimin yüzeyine bağlar (örgüyle AYNI ağırlıklar:
##    görünen resim neresine gittiyse nokta da oraya gider). Varsayılan yol.
##  * kemik_nokta(ad, v): noktayı tek bir kemiğe katı bağlar.
## `v` hep SAĞA bakan kare resminin pikselidir; dönüş kare resmi uzayındadır
## (dunya_*: dünya uzayı, ölçek / aynalama / patron konumu dahil).
## --kutu-sabit: eski davranış (kutular sabit), karşılaştırma için.
static var kutu_takip := not ("--kutu-sabit" in OS.get_cmdline_user_args())

var _skin: Array[Transform2D] = []   # kemik başına: şimdiki poz x dinlenme^-1 (iskelet uzayı)
var _skin_kirli := true
var _agirlik_onb := {}               # Vector2i(yarım piksel) -> PackedFloat32Array
var _kb_bas: Array[Vector2] = []
var _kb_bit: Array[Vector2] = []
var _kb_etki := PackedFloat32Array()
var _kb_ag := PackedFloat32Array()


func _kemik_sabitleri() -> void:
	if not _kb_etki.is_empty() or _veri.is_empty():
		return
	for k in _veri.get("kemikler", []):
		var kafa := Vector2(k["konum"][0], k["konum"][1])
		var a := deg_to_rad(float(k.get("aci", 90.0)))
		var yon := Vector2(cos(a), sin(a))
		var bas := kafa + yon * float(k.get("bas_ofset", 0.0))
		_kb_bas.append(bas)
		_kb_bit.append(bas + yon * float(k.get("uzunluk", 10.0)))
		_kb_etki.append(maxf(1.0, float(k.get("etki", 16.0))))
		_kb_ag.append(float(k.get("agirlik", 1.0)))


## Bir kare resmi noktasının kemik ağırlıkları (toplamı 1): örgü köşeleriyle aynı formül.
func _agirlik_hesapla(v: Vector2) -> PackedFloat32Array:
	_kemik_sabitleri()
	var nb := _kb_etki.size()
	var w := PackedFloat32Array()
	w.resize(nb)
	var toplam := 0.0
	for bi in nb:
		var d := v.distance_to(Geometry2D.get_closest_point_to_segment(v, _kb_bas[bi], _kb_bit[bi]))
		var q := 1.0 / (1.0 + (d / _kb_etki[bi]) * (d / _kb_etki[bi]))
		var ws := q * q * _kb_ag[bi]
		w[bi] = ws
		toplam += ws
	for bi in nb:
		w[bi] /= maxf(toplam, 0.000001)
	return w


func _skin_hesapla() -> void:
	var n := _kemikler.size()
	var cur: Array[Transform2D] = []
	cur.resize(n)
	_skin.resize(n)
	for i in n:
		var yerel := _kemikler[i].transform
		var e := _ebeveyn_i[i]
		cur[i] = (cur[e] * yerel) if e >= 0 else yerel
		_skin[i] = cur[i] * Transform2D(0.0, _kemik_mutlak[i]).affine_inverse()
	_skin_kirli = false


## Kemiğin sırası (-1: yok).
func kemik_sira(ad: String) -> int:
	return _kemik_ad.find(ad)


## Kemiğin DÜNYA dönüşümü (ekleminin yeri, dönüşü, ölçeği; aynalama dahil).
func kemik_donusum(ad: String) -> Transform2D:
	var i := _kemik_ad.find(ad)
	if i < 0 or not _hazir:
		return get_global_transform()
	return _kemikler[i].get_global_transform()


## Kemiğin ekleminin DÜNYA konumu.
func kemik_konum(ad: String) -> Vector2:
	return kemik_donusum(ad).origin


## Sağa bakan kare resmindeki `v` noktası, tek bir kemiğe katı bağlanınca: kare resmi uzayında.
func kemik_nokta(ad: String, v: Vector2) -> Vector2:
	var i := _kemik_ad.find(ad)
	if i < 0 or not _hazir or not kutu_takip:
		return v
	if _skin_kirli:
		_skin_hesapla()
	return _skin[i] * v


## Sağa bakan kare resmindeki `v` noktası, çizimin yüzeyine bağlanınca: kare resmi uzayında.
func yuzey_nokta(v: Vector2) -> Vector2:
	return yuzey_ham(v) if kutu_takip else v


## `yuzey_nokta` ama --kutu-sabit anahtarına bakmaz (denetim: görünen çizimin gerçek yeri).
func yuzey_ham(v: Vector2) -> Vector2:
	if not _hazir or _kemikler.is_empty():
		return v
	if _skin_kirli:
		_skin_hesapla()
	var anahtar := Vector2i(roundi(v.x * 2.0), roundi(v.y * 2.0))
	var w: PackedFloat32Array
	if _agirlik_onb.has(anahtar):
		w = _agirlik_onb[anahtar]
	else:
		w = _agirlik_hesapla(v)
		_agirlik_onb[anahtar] = w
	var r := Vector2.ZERO
	for i in w.size():
		if w[i] > 0.0005:
			r += (_skin[i] * v) * w[i]
	return r


## `yuzey_nokta` sonucu DÜNYA uzayında (bu düğümün ölçeği / aynalaması dahil).
func yuzey_nokta_dunya(v: Vector2) -> Vector2:
	if not _hazir:
		return to_global(Vector2.ZERO)
	return _iskelet.get_global_transform() * yuzey_nokta(v)


## Bu noktaya en çok etki eden kemiğin adı (denetim / hata ayıklama).
func baskin_kemik(v: Vector2) -> String:
	if not _hazir:
		return ""
	var w := _agirlik_hesapla(v)
	var en := 0
	for i in w.size():
		if w[i] > w[en]:
			en = i
	return _kemik_ad[en]
