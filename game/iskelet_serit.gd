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
##
## 12.30: katı parça. Kemiğin "parca" kutuları [x0, y0, x1, y1] örgüden ayrılır, gövdenin
## altına çizilir ve bükülmeden kemiğin ekseninde döner: namlu, çatal, taret başı. "aralik": en az ve en çok
## açı (derece); parça bu aralıkta oyuncuya ya da `nisan` açısına döner. "hasar": bağlı parçanın sırası;
## parça yok olunca namlu düşer.
## Tabloları araclar/grafik/hd_oto/pozlar.py (PARCA) yazar.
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
var _isabet_v := 0.0
var _son_parla := 0
var _olum_t := 0.0
var _sag := 0                   # duran parça sayısı: azalınca gövde sersemler

var _sald_a := 0.0

# 12.28: son iki 60 Hz pozu (dönüş, x, y, sx, sy; kemik sayısı kadar) ve ikincil hareket
const DONUS := 7                # sağa sola dönüş süresi (kare)
const BAKIS := {"bas": 0.24, "kafa": 0.14, "kule": 0.16, "goz": 0.12, "yuz": 0.08, "burun": 0.08, "kubbe": 0.05, "beyin": 0.05}
## yumuşak kemikler: adın başı -> [yay, sönüm, savrulma]
const YUMUSAK := {"anten": [130.0, 5.0, 0.9], "boynuz": [160.0, 6.0, 0.8], "dal": [150.0, 9.0, 0.5], "dok": [140.0, 9.0, 0.6],
	"alt": [120.0, 8.0, 0.6], "etek": [200.0, 10.0, 0.4], "lob": [260.0, 14.0, 0.4], "kuyruk": [130.0, 8.0, 0.6], "uc": [220.0, 14.0, 0.5],
	"yumruk": [420.0, 24.0, 0.4], "kol": [420.0, 25.0, 0.35], "tufek": [600.0, 34.0, 0.2], "kanat": [320.0, 14.0, 0.25],
	"bas": [520.0, 30.0, 0.25], "kafa": [520.0, 30.0, 0.2], "mizrak": [420.0, 20.0, 0.3], "lamba": [200.0, 7.0, 0.6]}
var _poz_simdi: PackedFloat32Array
var _poz_once: PackedFloat32Array
var _ivme := Vector2.ZERO       # bu karedeki hız değişimi (birim/kare)
var _ivme_v := Vector2.ZERO
var _bakis := 0.0
var _egim := 0.0
var _egim_kemik := 0
var _egim_k := 1.0
var _donus := 0
var _son_sola := -1
var nisan := INF                 # katı parçaların tutacağı açı (derece, öne ve aşağı artı); INF: oyuncuyu izle
var _aralik: PackedVector2Array  # kemik başına açı sınırı (radyan); ZERO: nişan almaz
var _nisan: PackedFloat32Array
var _ezme := 0.0
var _ezme_once := 0.0
var _ezme_v := 0.0
var _bakis_k: PackedFloat32Array
var _yay_k: PackedFloat32Array
var _yay_c: PackedFloat32Array
var _yay_it: PackedFloat32Array
var _yay_x: PackedFloat32Array
var _yay_v: PackedFloat32Array
var _yonler: PackedVector2Array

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


## v12.20: bölüm yüklenirken çağrılır; örgü ve ağırlıklar patron doğduğu karede hesaplanmasın.
static func isit(folder: String, frame_size: int) -> void:
	if _json_oku(folder).is_empty():
		return
	var t := Olcum.basla()
	var s := IskeletSerit.new(folder, frame_size, 1.0, Vector2.ZERO)
	s._kur_dugumler()
	if not PozOrgu.var_mi(folder):
		s._orgu(_dizin(folder))
	s.free()
	Olcum.bitir("ISIT orgu " + folder.get_file(), t, 0.5)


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
	_poli.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if _veri.get("filtre", "dogrusal") == "dogrusal" else CanvasItem.TEXTURE_FILTER_NEAREST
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
		var aci := deg_to_rad(float(k.get("aci", 90.0)))
		_yonler.append(Vector2(cos(aci), sin(aci)))
		_bakis_k.append(BAKIS.get(k["ad"], 0.0))
		var ar: Array = k.get("aralik", [0.0, 0.0])
		_aralik.append(Vector2(deg_to_rad(ar[0]), deg_to_rad(ar[1])))
		var yay := [0.0, 0.0, 0.0]
		for on_ek in YUMUSAK:
			if str(k["ad"]).begins_with(on_ek):
				yay = YUMUSAK[on_ek]
		_yay_k.append(yay[0])
		_yay_c.append(yay[1])
		_yay_it.append(yay[2])
		if k["ad"] in ["govde", "gogus"] and ebeveyn != "":
			_egim_kemik = _kemikler.size() - 1
		if k["ad"] == "palet":
			_egim_k = 0.0           # raydaki ve paletli gövde öne yatmaz
	for dizi in [_r, _px, _py, _sx, _sy, _yay_x, _yay_v, _nisan]:
		dizi.resize(_kemikler.size())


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
var _kabartma: ShaderMaterial
var _takili := false            # kemiğe takılı düğüm var
var boya := Color.TRANSPARENT   # 12.51: uyanmış patronun gövde rengi (a: karışım payı, 0: özgün renk)
var boya_isik := Color.WHITE
var cizim_adi := ""            # 12.57: iskeleti ve kutuları eskisinden alan patronun kendi çizimi (assets/hd/poz/<ad>)
var _cizim: PozOrgu             # 12.28: çizilmiş pozları olan patronun HD gövdesi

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
	var poz := cizim_adi if cizim_adi else k
	if _cizim and not is_same(PozOrgu.oku(poz), _cizim.v):      # hasarlı klasör aynı kuklayı sürdürür
		_cizim.queue_free()
		_cizim = null
	if _cizim == null and _zirh_no >= 0 and PozOrgu.var_mi(poz):
		_cizim = PozOrgu.new()
		_ic.add_child(_cizim)
		_ic.move_child(_cizim, _poli.get_index())
		_cizim.kur(poz, _kemik_ad, capa.x)
		for p in _isik.values():
			p.hide()
	_poli.visible = _cizim == null
	for dizi in [_kb_bas, _kb_bit, _kb_etki, _kb_ag, _kb_parca, _agirlik_onb]:
		dizi.clear()
	if _zirh_no < 0:
		if not _kabartma:
			_kabartma = ShaderMaterial.new()
			_kabartma.shader = preload("res://game/kabartma08.gdshader")
		_poli.material = _kabartma
	_poli.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if boya.a > 0.0:
		for m in [_poli.material] + (_cizim._gor.map(func(g): return g.material) if _cizim else []):
			m.set_shader_parameter("uyanis", Vector4(boya.r, boya.g, boya.b, boya.a))
			m.set_shader_parameter("uyanis_isik", Vector3(boya_isik.r, boya_isik.g, boya_isik.b))
	anim = ""
	if _cizim:
		return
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


## HD patron atlasının dosya adı (ZIRH.tip sırası). Çizilmiş pozu olan patronlar PozOrgu'dan çizilir.
static func atlas_adi(tip: int) -> String:
	if tip >= 17:
		return ["doga09","arac09","zihin09"][(tip-17)/4]
	if tip >= 8:
		return "kovan07"
	return "patron06" if tip >= 4 else "zirh05"


func _orgu(k: String) -> Dictionary:
	var tip := ZIRH.tip(k)
	var anahtar := k + "#hd" if tip >= 0 else k
	if tip >= 0 and not _orgu_onbellek.has(anahtar):
		var dosya := atlas_adi(tip)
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
	_kemik_sabitleri()
	var g := int(_veri.get("izgara", 8))
	var w := img.get_width()
	var h := img.get_height()
	var xs := range(0, w, g) + [w]
	var ys := range(0, h, g) + [h]
	var pts := PackedVector2Array()
	var polys: Array = []
	var satir: Array[PackedFloat32Array] = []      # köşe -> kemik ağırlıkları
	# katı parçalar önce: gövdenin altında kalırlar
	for q in _kb_parca:
		var k: Rect2 = q[0]
		if _kati(k.position + Vector2(-1, 1)) < 0:
			k = k.grow_side(SIDE_LEFT, 3.0)      # gövdenin altına uzanır: dönünce dipte boşluk açılmaz
		var n := pts.size()
		pts.append_array([k.position, Vector2(k.end.x, k.position.y), Vector2(k.position.x, k.end.y), k.end])
		polys.append_array([PackedInt32Array([n, n + 1, n + 2]), PackedInt32Array([n + 1, n + 3, n + 2])])
		for i in 4:
			satir.append(_tek_kemik(q[1]))
		xs.append_array([q[0].position.x, k.end.x])
		ys.append_array([k.position.y, k.end.y])
	xs.sort()
	ys.sort()
	var idx := {}
	for cy in ys.size() - 1:
		for cx in xs.size() - 1:
			var yer := Rect2(xs[cx], ys[cy], xs[cx + 1] - xs[cx], ys[cy + 1] - ys[cy])
			if not yer.has_area() or not tam and not _hucre_dolu(img, xs[cx], ys[cy], g) or _kati(yer.get_center()) >= 0:
				continue
			var v: Array = []
			for q in [yer.position, Vector2(yer.end.x, yer.position.y), Vector2(yer.position.x, yer.end.y), yer.end]:
				if not idx.has(q):
					idx[q] = pts.size()
					pts.append(q)
					satir.append(_yumusak_agirlik(q))
				v.append(idx[q])
			polys.append(PackedInt32Array([v[0], v[1], v[2]]))
			polys.append(PackedInt32Array([v[1], v[3], v[2]]))
	var agirlik: Array = []
	for bi in _kb_etki.size():
		var w_k := PackedFloat32Array()
		w_k.resize(pts.size())
		for vi in pts.size():
			w_k[vi] = satir[vi][bi]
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
func goster(ad: String, _i: int, _pay := 0.0, _dongu := true) -> void:
	_kur_dugumler()
	if not _hazir:
		visible = false
		return
	if klasor != _klasor_son:
		_yukle(klasor)
	if _poli.texture == null and _cizim == null:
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
		if _durum != "Hazirla" and not _poz.has(_haz_poz):
			var ters := "saldiri" + ad.trim_prefix("Prepare")      # poz yoksa bu saldırının tersi tutulur
			_sald_poz = ters if _poz.has(ters) else "saldiri"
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
	_kok.position = gorsel_ofset    # v5.35: saldırı telegrafı titremesi (yalnız görsel katman)


func govde_dokusu() -> Texture2D:
	return PozOrgu.doku(_cizim.v.dosya) if _cizim else _poli.texture


func poz_var(ad: String) -> bool:
	_kur_dugumler()
	return _poz.has(ad) or (_cizim != null and _cizim.dizi_var(ad.replace("hazirla_", "Prepare_").replace("saldiri_", "Attack_")))


## 12.25: aynı saldırıda art arda atışlar: vuruş baştan oynar (geri tepme).
func tekme() -> void:
	if _cizim:
		_cizim.tekme()
	if _cizim and _durum == "Attack":
		_ezme_v -= 0.8
	if _durum == "Attack" and _sald_tut < 0.4 and _sald_t > float(_veri.get("saldiri_hazirlik", 0.2)) + 0.1:
		_sald_t = float(_veri.get("saldiri_hazirlik", 0.2)) + float(_veri.get("saldiri_vurus", 0.08)) * 0.6


func _physics_process(_delta: float) -> void:
	if not _hazir:
		return
	var p := get_parent() as Node2D
	if p == null:
		return
	var k := p.global_position
	var hiz := k - _son_konum
	_son_konum = k
	if hiz.length() < 40.0:
		_hiz = lerpf(_hiz, hiz.length() * 60.0, 0.25)
		_ivme = (hiz - _ivme_v).limit_length(6.0)
		_ivme_v = hiz
	else:
		_ivme = Vector2.ZERO
	if _son_sola != int(sola):
		_donus = 0 if _son_sola < 0 or _durum == "Death" else DONUS
		_son_sola = int(sola)
	_donus = maxi(0, _donus - 1)
	if _ivme.y < -2.0 and hiz.y < 0.5 and _durum != "Death":      # düşerken durdu: indi
		_ezme_v -= 1.6
	_ezme_once = _ezme
	_ezme_v += (-420.0 * _ezme - 22.0 * _ezme_v) / 60.0
	_ezme = clampf(_ezme + _ezme_v / 60.0, -0.12, 0.08)
	# isabet: patronun gövde / parça parlaması yeni başladıysa yay tekmelenir
	var parla := int(p.get("_parla")) if p.get("_parla") != null else 0
	var parcalar = p.get("parcalar")
	if parcalar is Array:
		var sag := 0
		for pp in parcalar:
			parla = maxi(parla, int(pp.flash))
			sag += int(pp.canli())
		if _cizim and sag < _sag and _durum != "Death":
			_cizim.oyna("Sersem")
		_sag = sag
	if parla > _son_parla and _durum != "Death":
		_isabet_v = clampf(_isabet_v + float(_veri.get("isabet_itis", 30.0)), -50.0, 50.0)
	_son_parla = parla
	if _zirh_no >= 0 and parcalar is Array and parcalar.size() >= 2:
		_zirh.guncelle(parcalar, _durum == "Death")
		if _cizim and parcalar[0].hp <= 0:
			_cizim.kop()
	if visible:
		_poz_adimi()


## 12.28: poz oyunun 60 Hz adımında hesaplanır; namlular ve vuruş kutuları ekran hızından bağımsızdır
## (çevrimiçi oyunda iki cihaz aynı pozu görür). _process yalnız son iki pozun arasını çizer.
func _poz_adimi() -> void:
	const ADIM := 1.0 / 60.0
	var p := get_parent()
	var ofkeli: bool = p is PatronTemel and p.ofke_evresi()
	_t += ADIM * (1.35 if ofkeli else 1.0)      # öfkede soluk hızlanır
	var havada: bool = bool(p.get("air")) if p.get("air") != null else false

	# --- adım fazı (yürümede hıza bağlı)
	var adim_px := float(_veri.get("adim_px", 40.0))
	if _cizim and _cizim.v.adim > 0.0:      # kesilmiş kukla: ayak yerde kaymasın diye adım yolu izler
		_adim += _ivme_v.x * (-1.0 if sola else 1.0) / _cizim.v.adim
	elif _durum == "Walk":
		_adim += maxf(_hiz / adim_px, float(_veri.get("adim_taban", 0.7))) * ADIM
	elif _hiz > 8.0:
		_adim += _hiz / adim_px * ADIM

	# --- durum ağırlıkları (üstel yumuşatma, 0.1-0.25 sn)
	_w_yuru = _yaklas(_w_yuru, 1.0 if _durum == "Walk" else 0.0, ADIM, 0.12)
	_w_hava = _yaklas(_w_hava, 1.0 if havada and _durum != "Death" else 0.0, ADIM, 0.09)
	_w_olum = _yaklas(_w_olum, 1.0 if _durum == "Death" else 0.0, ADIM, 0.15)
	_w_hazir = _yaklas(_w_hazir, 1.0 if _durum == "Hazirla" else 0.0, ADIM, 0.1 if _durum == "Hazirla" else 0.06)
	_w_yuru2 = _yaklas(_w_yuru2, 1.0 if _durum == "Walk" and _yuru_sald else 0.0, ADIM, 0.12)
	if _durum == "Death":
		_olum_t += ADIM

	# --- saldırı skaleri: geriye yaslan, öne it, sönümlü dön
	_sald_t += ADIM
	_sald_a = _saldiri_degeri(ADIM)

	# --- isabet yayı
	_isabet_v += (-float(_veri.get("isabet_yay", 900.0)) * _isabet_h - float(_veri.get("isabet_sonum", 18.0)) * _isabet_v) * ADIM
	_isabet_h += _isabet_v * ADIM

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
	var pozlu := float(_cizim == null)          # çizilmiş pozlarda hareketi çizim taşır, iskelet yalnız nefes ve isabet ekler
	_ekle(_poz["bekle"], (1.0 - _w_yuru) * diri * (1.25 if ofkeli else 1.0), c, u)
	_ekle(_poz["yuru"], _w_yuru * diri * pozlu, c, u)
	_ekle(_poz["hava"], _w_hava * diri * pozlu, c, u)
	_ekle(_poz[_sald_poz], _sald_a * diri * pozlu, c, u)
	if _w_hazir > 0.001 and _cizim == null:
		if _poz.has(_haz_poz):
			_ekle(_poz[_haz_poz], _w_hazir * diri, c, u)
		else:
			_ekle(_poz[_sald_poz], -_w_hazir * diri, c, u)
	_ekle(_poz.get("yuru2", []), _w_yuru2 * diri * pozlu, c, u)
	_ekle(_poz["isabet"], clampf(_isabet_h, -1.5, 1.5) * diri, c, u)
	_ekle(_poz["olum"], _w_olum * pozlu, c, u)
	_ikincil(p, diri, ADIM)
	if _cizim:
		_cizim.adim(anim, havada, _adim, _r, _px, _py, _sx, _sy)
	_poz_once = _poz_simdi
	_poz_simdi = _r + _px + _py + _sx + _sy
	if _poz_once.is_empty():
		_poz_once = _poz_simdi
	_skin_kirli = true


## 12.28: ikincil hareket. Baş ve kule oyuncuya döner, gövde gidiş yönüne eğilir; kol, anten, kuyruk gibi
## yumuşak kemikler pozu yayla izler: geç kalkar, biraz aşar, patron durunca ya da yere inince savrulur.
func _ikincil(p: Node, diri: float, adim: float) -> void:
	var yon := -1.0 if sola else 1.0
	var o = p.en_yakin_oyuncu() if p is Dusman else null
	var bakis := 0.0
	if o != null and _durum != "Death":
		var d: Vector2 = o.global_position + Vector2(0, -18) - (p as Node2D).global_position - Vector2(0, -capa.y * kat * 0.6)
		bakis = clampf(atan2(d.y, maxf(absf(d.x), 40.0)), -1.0, 1.0)
	_bakis = _yaklas(_bakis, bakis, adim, 0.18)
	_egim = _yaklas(_egim, clampf(_ivme_v.x * yon * 0.03, -0.08, 0.08), adim, 0.12)
	_r[_egim_kemik] += _egim * _egim_k * diri
	for i in _kemikler.size():
		if _aralik[i] != Vector2.ZERO:
			_nisanla(p, i, o, yon, adim)
			continue
		_r[i] += _bakis * _bakis_k[i] * diri
		if _yay_k[i] <= 0.0:
			continue
		var tork := (_yonler[i].y * _ivme.x * yon - _yonler[i].x * _ivme.y) * _yay_it[i]
		_yay_v[i] += tork + (_yay_k[i] * (_r[i] - _yay_x[i]) - _yay_c[i] * _yay_v[i]) * adim
		_yay_x[i] += _yay_v[i] * adim
		_r[i] = _yay_x[i]


## Katı parçayı açısına döndürür. Ebeveynlerin eğimi düşülür: gövde sallanırken namlu hedefte kalır.
func _nisanla(p: Node, i: int, o: Node2D, yon: float, adim: float) -> void:
	var hedef := 0.0
	var bagli := int(_veri["kemikler"][i].get("hasar", -1))
	if _durum == "Death" or bagli >= 0 and p is PatronTemel and not p.parcalar[bagli].canli():
		hedef = 0.35
	elif is_finite(nisan):
		hedef = deg_to_rad(nisan)
	elif o != null:
		var d: Vector2 = o.global_position + Vector2(0, -18) - (p as Node2D).global_position
		var mil := (_kemik_mutlak[i] - capa) * kat
		hedef = atan2(d.y - mil.y, maxf(d.x * yon - mil.x, 10.0))
	_nisan[i] = _yaklas(_nisan[i], clampf(hedef, _aralik[i].x, _aralik[i].y), adim, 0.12 if is_inf(nisan) else 0.05)
	var ust := 0.0
	var e := _ebeveyn_i[i]
	while e >= 0:
		ust += _r[e]
		e = _ebeveyn_i[e]
	_r[i] = _nisan[i] - ust
	var geri := Vector2(_px[i], _py[i]).rotated(_r[i])      # geri tepme namlunun ekseninde
	_px[i] = geri.x
	_py[i] = geri.y


func _process(_delta: float) -> void:
	if not _hazir or not visible:
		return
	if _poz_simdi.is_empty():
		return
	if _zirh_no >= 0:
		# Görsel katman kemik / vuruş kutusu hesabına karışmaz.
		_zirh.hamle11(_durum, _sald_a, maxf(_w_hazir, _w_yuru2), _t)
	var f := Engine.get_physics_interpolation_fraction() if get_tree().physics_interpolation else 1.0
	var n := _kemikler.size()
	if _cizim:
		if _takili:
			for i in n:      # kemiğe takılı düğümler çizimle birlikte gitsin
				var g := _cizim.kemik(_kemik_ad[i], _kemik_mutlak[i], f)
				var e := _ebeveyn_i[i]
				_kemikler[i].transform = _kemikler[e].get_relative_transform_to_parent(_iskelet).affine_inverse() * g if e >= 0 else g
		_cizim.ciz(f, _zirh.kaplama, clampf(maxf(_w_hazir * 0.6, absf(_sald_a)), 0.0, 1.0) if _durum != "Death" else 0.0)
		n = 0
	for i in n:
		var b := _kemikler[i]
		b.position = _kemik_dinlenme[i] + Vector2(_ara(i + n, f), _ara(i + n * 2, f))
		b.rotation = _ara(i, f)
		b.scale = Vector2(1.0 + _ara(i + n * 3, f), 1.0 + _ara(i + n * 4, f))
	# dönüş ve iniş: yalnız görüntü. Dönerken gövde daralıp yeni yöne açılır, inişte ezilip toparlanır.
	var d := clampf((_donus - f) / DONUS, 0.0, 1.0)
	var en := lerpf(1.0, 0.3, sin(PI * d))
	var ez := lerpf(_ezme_once, _ezme, f)
	_kok.scale = Vector2((-kat if sola != (d > 0.5) else kat) * en * (1.0 - ez * 0.6), kat * (1.0 + ez))


func _ara(i: int, f: float) -> float:
	return lerpf(_poz_once[i], _poz_simdi[i], f)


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
		var tut: Dictionary = _veri.get("tut", {})          # 12.25: saldırının kendi tutma payı
		var hedef := float(tut.get(_sald_poz, _veri.get("saldiri_tut", 0.25))) if _durum == "Attack" else 0.0
		_sald_tut = _yaklas(_sald_tut, hedef, delta, 0.15)
		if tut.has(_sald_poz):
			a *= 1.0 - _sald_tut          # tutulan poz aşılmasın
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
	if _cizim:
		_cizim.parlat(sahip, r, guc)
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
var _kb_parca: Array = []            # [kutu, kemik sırası]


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
		for b in k.get("parca", []):
			_kb_parca.append([Rect2(b[0], b[1], b[2] - b[0], b[3] - b[1]), _kb_ag.size() - 1])


## Noktayı içine alan katı parçanın kemiği, yoksa -1.
func _kati(v: Vector2) -> int:
	for q in _kb_parca:
		if q[0].has_point(v):
			return q[1]
	return -1


func _tek_kemik(bi: int) -> PackedFloat32Array:
	var w := PackedFloat32Array()
	w.resize(_kb_etki.size())
	w[bi] = 1.0
	return w


## Bir kare resmi noktasının kemik ağırlıkları (toplamı 1): örgü köşeleriyle aynı formül.
func _agirlik_hesapla(v: Vector2) -> PackedFloat32Array:
	_kemik_sabitleri()
	var kati := _kati(v)
	return _tek_kemik(kati) if kati >= 0 else _yumusak_agirlik(v)


func _yumusak_agirlik(v: Vector2) -> PackedFloat32Array:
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
		var yerel := Transform2D(_r[i], Vector2(1.0 + _sx[i], 1.0 + _sy[i]), 0.0, _kemik_dinlenme[i] + Vector2(_px[i], _py[i]))
		var e := _ebeveyn_i[i]
		cur[i] = (cur[e] * yerel) if e >= 0 else yerel
		_skin[i] = cur[i] * Transform2D(0.0, _kemik_mutlak[i]).affine_inverse()
	_skin_kirli = false


## 12.28: `ad` hareketinin çizilmiş pozunda namlu varsa (uzanmış yumruk) onun, yoksa `v` noktasının yeri.
func namlu_nokta(v: Vector2, ad: String) -> Vector2:
	var y := _cizim.namlu(ad) if _cizim else Vector2.INF
	return y if y.is_finite() else yuzey_nokta(v)


## Kemiğin DÜNYA dönüşümü (ekleminin yeri, dönüşü, ölçeği; aynalama dahil).
func kemik_donusum(ad: String) -> Transform2D:
	var i := _kemik_ad.find(ad)
	if i < 0 or not _hazir:
		return get_global_transform()
	return _kemikler[i].get_global_transform()


## 12.26: kare resmi uzayında yerleştirilmiş düğümü kemiğe takar; kemikle birlikte döner.
func kemige_tak(ad: String, d: Node2D) -> void:
	var i := _kemik_ad.find(ad)
	d.position -= _kemik_mutlak[i]
	d.z_index = 1
	_kemikler[i].add_child(d)
	_takili = true


## Kare resmindeki `v` noktasının, yalnız bu kemiği izleyen dünya yeri (çizim anında).
func kemik_yeri(ad: String, v: Vector2) -> Vector2:
	return kemik_donusum(ad) * (v - _kemik_mutlak[_kemik_ad.find(ad)])


## Sağa bakan kare resmindeki `v` noktası, çizimin yüzeyine bağlanınca: kare resmi uzayında.
func yuzey_nokta(v: Vector2) -> Vector2:
	return yuzey_ham(v) if kutu_takip else v


## `yuzey_nokta` ama --kutu-sabit anahtarına bakmaz (denetim: görünen çizimin gerçek yeri).
func yuzey_ham(v: Vector2) -> Vector2:
	if not _hazir or _kemikler.is_empty():
		return v
	if _cizim:
		return _cizim.yuzey(v)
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
