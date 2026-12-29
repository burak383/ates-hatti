## v5.19: ÖN YÜKLEYİCİ — bölüm başında düşman / patron betiklerini, sesleri
## ve resimleri arka planda önceden yükler; ilk karşılaşmadaki 13-40 ms'lik
## takılmalar gitsin diye. Yüklenecekler: DusmanKatalogu.YOLLAR + KLASORLER
## altındaki UZANTILAR dosyaları (_tara özyinelemeli gezer). Yükleme
## ResourceLoader.load_threaded_* ile ayrı iş parçacığında yürür; sonuçlar
## `tutulan`da tutulur ki önbellekten düşüp yeniden yüklenmesinler.
## Ayrıca ISIT gölgelendiricileri (ilk kullanımda derleme takılması yapanlar)
## birkaç kare görünmez bir dokuyla çizilerek ısıtılır (v5.20).
## `bitti` hepsi yüklenince true olur.
## v5.53: BÖLÜM BAŞINA YÜKLEME (iOS bellek). Açılışta yalnız betikler, sesler,
## mermiler ve gölgelendirici ısıtması; patron / düşman dokuları ise Dunya.kur'un
## verdiği bölüm türlerinin betiklerinde geçen klasörlerle sınırlı yüklenir
## (bolum_icin). Bölüm kapanınca birak() `tutulan`ı ve Serit önbelleğini
## boşaltır; referans sayacı düşünce doku Godot önbelleğinden de gider.
class_name OnYukleyici
extends Node

# Açılışta yüklenenler (küçük). v57/sprite Sprites.ust'ta zaten kalıcı tutulur.
const KLASORLER := ["res://assets/sfx", "res://assets/mermi"]
const UZANTILAR := ["png", "wav", "ogg", "gd"]


# Patron parçası parlaması, gaz bulutu ve silah boyası: ilk görünüşte bir
# karelik derleme takılması yapıyorlardı (v5.20).
const ISIT := ["res://oyun/dusman/patron/parca_parlama.gdshader", "res://oyun/dusman/gaz.gdshader",
	"res://oyun/oyuncu/silah_boya.gdshader",
	# v12.20: HD görünümün gölgelendiricileri
	"res://game/piksel_hd.gdshader", "res://game/piksel_hd_topla.gdshader", "res://game/zirh05.gdshader",
	"res://game/iskelet_parlama.gdshader", "res://game/kabartma08.gdshader",
	"res://oyun/oyuncu/hd_komando.gdshader", "res://oyun/dusman/kabuk.gdshader", "res://oyun/dusman/bulasik.gdshader",
	"res://oyun/dusman/patron/kaya_vurus.gdshader", "res://oyun/dunya/maske64.gdshader", "res://oyun/dunya/zemin64.gdshader",
	"res://oyun/dunya/yaprak64.gdshader", "res://oyun/dunya/lav64.gdshader", "res://oyun/dunya/nehir64.gdshader",
	"res://game/sahne/zirh13.gdshader", "res://game/sahne/zirh20.gdshader", "res://game/hd_manzara.gdshader",
	"res://game/serit_akis.gdshader", "res://game/poz_orgu.gdshader", "res://game/bit.gdshader",
	"res://oyun/dunya/bitki_hd.gdshader", "res://oyun/dunya/duvar64.gdshader", "res://oyun/dunya/karanlik.gdshader",
	"res://oyun/dusman/patron/isin.gdshader"]

## v12.20: her bölümde kullanılan HD atlaslar. İlk ateş / ölüm / patlama karesinde diskten okunup
## 20-60 ms takılıyordu; açılışta arka planda yüklenip bellekte kalır (yalnız HD görünümde).
const HD_KALICI := ["komando", "nisan12", "kosu10", "tirman05", "olum10", "dusme05", "efekt06", "efekt06_silah",
	"ikmal07", "nobet", "mekanik", "piyade", "portre13", "arac06", "armalar", "kahraman/parca"]
const OTO := "res://assets/hd/oto/"
const P16 := "res://assets/hd/p16/"
var _serit_yer := {}            # HD şerit dosyası -> özgün şerit yolu (Serit önbelleği anahtarı)
var _oto_sira: Array = []       # [anahtar, Image]: karede birkaçı dokuya çevrilir
var _orgu_sira: Array = []      # [klasör, kare ölçüsü]: karede bir patron örgüsü
var _p16_ad: Array = []
var _oto_ad: Array = []
var _isit: Node2D
var _sicak: Array[Texture2D] = []    # sürücü dokuyu ekran kartına ilk çizimde aktarır: karede biri 2 pikselde çizilir, patron gelince takılmaz
var _sicak_s := Sprite2D.new()
var _isit_kare := 0

static var bitti := false
var _aktif_dokular := {}
static var ornek: OnYukleyici = null
var _bekleyen: Array[String] = []    # yüklemesi süren yollar
var tutulan: Array = []              # bölüme özgü yüklenmiş dokular (birak() boşaltır)
var kalici: Array = []               # açılışta yüklenen betik / ses (bölümler arası kalır)
var _kalici_yollar := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ornek = self
	var yollar: Array[String] = []
	# 4.8: birbirini preload eden GDScript'leri eşzamanlı ayrıştırma.
	# Sadece medya dosyaları arka planda yüklenir. Yinelenen yolları tekilleştir.
	var betikler := {}
	for y in DusmanKatalogu.YOLLAR.values():
		if not betikler.has(y):
			betikler[y] = true
			kalici.append(load(y))
	for k in KLASORLER:
		_tara(k, yollar)
	# Isıtma: her gölgelendiriciyle 2x2'lik, neredeyse saydam bir sprite çizilir.
	_isit = Node2D.new()
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0.02))
	var doku := ImageTexture.create_from_image(img)
	for yol in ISIT:
		var sp := Sprite2D.new()
		sp.texture = doku
		sp.centered = false
		sp.position = Vector2(_isit.get_child_count() * 2, 0)
		var m := ShaderMaterial.new()
		m.shader = load(yol)
		sp.material = m
		_isit.add_child(sp)
	add_child(_isit)
	_sicak_s.centered = false
	_sicak_s.modulate.a = 0.01
	add_child(_sicak_s)
	yollar.append_array(_hd_ortak())
	for y in yollar:
		if ResourceLoader.has_cached(y) or not ResourceLoader.exists(y):
			continue
		if ResourceLoader.load_threaded_request(y, "", false) == OK:
			_bekleyen.append(y)
			_kalici_yollar[y] = true


# Klasörü ve alt klasörlerini gezip tanınan uzantılı dosyaları listeye ekler.
func _tara(klasor: String, liste: Array[String], uzantilar: Array = UZANTILAR) -> void:
	if not DirAccess.dir_exists_absolute(klasor):
		return
	for ad in ResourceLoader.list_directory(klasor):
		if ad.ends_with("/"):
			_tara(klasor.path_join(ad.trim_suffix("/")), liste, uzantilar)
		elif ad.get_extension() in uzantilar:
			liste.append(klasor.path_join(ad))


func _process(_delta: float) -> void:
	# Isıtma sprite'ları 8 kare sonra kaldırılır.
	if _isit != null:
		_isit_kare += 1
		if _isit_kare > 8:
			_isit.queue_free()
			_isit = null
	# Biten yüklemeleri topla (sürenler sonraki kareye kalır).
	var i := 0
	while i < _bekleyen.size():
		var y := _bekleyen[i]
		var d := ResourceLoader.load_threaded_get_status(y)
		if d == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			i += 1
			continue
		if d == ResourceLoader.THREAD_LOAD_LOADED:
			var r = ResourceLoader.load_threaded_get(y)
			if CizHD.telefon and r is Texture2D and y.begins_with("res://assets/hd/") and (y.begins_with(P16) or _kalici_yollar.has(y)):
				r = CizHD.yarim(r)
			if r is Texture2D:
				_sicak.append(r)
			if _serit_yer.has(y):
				_oto_sira.append([_serit_yer[y], r])
			elif y.begins_with(OTO):
				_oto_sira.append([y.get_file().get_basename(), r])
			elif _kalici_yollar.has(y):
				kalici.append(r)
				if y.ends_with("_ara.webp"):
					_sicak.append(AraKare.atlas(y.get_file().trim_suffix("_ara.webp")))
			elif y.begins_with("res://assets/hd/poz/"):
				_sicak.append(PozOrgu.doku_yolu(y))
			elif _aktif_dokular.has(y):
				tutulan.append(r)
		_bekleyen.remove_at(i)
	# Görüntüler ekran kartına bölünerek gönderilir (karede en çok ~3 ms).
	# Küçültme ve mip üretimi önceden arka iş parçacığında biter: büyük ara kare atlası tek başına 30 ms tutuyordu.
	for j in range(_oto_sira.size() - 1, maxi(-1, _oto_sira.size() - 5), -1):
		if _oto_sira[j].size() == 2:
			_oto_sira[j].append(null)      # sonucun yeri işten önce açılır
			_oto_sira[j].append(WorkerThreadPool.add_task(_isle.bind(_oto_sira[j])))
	var t0 := Time.get_ticks_usec()
	while not _oto_sira.is_empty() and Time.get_ticks_usec() - t0 < 3000:
		if _oto_sira[-1].size() < 4 or not WorkerThreadPool.is_task_completed(_oto_sira[-1][3]):
			break
		var o: Array = _oto_sira.pop_back()
		WorkerThreadPool.wait_for_task_completion(o[3])
		CizHD.hazir[o[1]] = o[2]
		if o[0].begins_with("res://"):
			Serit._cache[o[0]] = Serit.hd_doku(o[1])
			_sicak.append(Serit._cache[o[0]])
		else:
			Sprites.oto_koy(o[0], o[1])
			if Sprites._oto_doku.has(o[0]):
				_sicak.append(Sprites._oto_doku[o[0]])
		CizHD.hazir.erase(o[1])
	if _bekleyen.is_empty() and _oto_sira.is_empty() and not _orgu_sira.is_empty():
		var g: Array = _orgu_sira.pop_back()
		IskeletSerit.isit(g[0], g[1])
	_sicak_s.texture = null if _sicak.is_empty() else _sicak.pop_front()
	if _sicak_s.texture:
		_sicak_s.scale = Vector2(2, 2) / _sicak_s.texture.get_size()
	if _bekleyen.is_empty() and _oto_sira.is_empty() and _orgu_sira.is_empty():
		bitti = true
		if _isit == null and _sicak_s.texture == null:
			set_process(false)


# ------------------------------------------------- bölüm başına (v5.53) --

## Bölümün kullandığı türlerin (Dunya._yerler) betiklerinde adı geçen patron /
## craftpix doku klasörlerini arka planda yükler. Önce önceki bölümün kalıntısı
## bırakılır.
static func bolum_icin(turler: Array) -> void:
	if ornek == null:
		return
	ornek._bolum_yukle(turler)


## Bölüm kapanırken: tutulan dokular ve Serit önbelleği bırakılır.
static func birak() -> void:
	if ornek != null:
		ornek._birak()
	else:
		Serit._cache.clear()


func _exit_tree() -> void:
	for y in _bekleyen:
		ResourceLoader.load_threaded_get(y)
	_bekleyen.clear()
	_sirayi_bosalt()
	ornek = null
	bitti = false


static func _isle(o: Array) -> void:
	o[2] = CizHD.isle(o[1])


func _sirayi_bosalt() -> void:
	for o in _oto_sira:
		if o.size() == 4:
			WorkerThreadPool.wait_for_task_completion(o[3])
	_oto_sira.clear()
	CizHD.hazir.clear()


func _birak() -> void:
	_aktif_dokular.clear()
	_sicak.clear()
	_sicak_s.texture = null
	tutulan.clear()
	_sirayi_bosalt()
	_orgu_sira.clear()
	Serit._cache.clear()
	Sprites._hd16_doku.clear()
	PozOrgu.dokular.clear()


func _bolum_yukle(turler: Array) -> void:
	_birak()
	if "yumurta" in turler or "boss_yuruyen_kovan" in turler:      # içlerinden yengeç çıkar
		turler.append("yengec")
	var klasorler := {}
	var gorulen := {}
	for t in turler:
		gorulen[t] = true
		for k in tablo().turler.get(t, {}).get("klasor", []):
			klasorler[k] = true
	var yollar: Array[String] = []
	for k in klasorler:
		var hd: Array[String] = []
		_tara("res://assets/hd/serit/" + k.get_file(), hd, ["webp"])
		for y in hd:
			_serit_yer[y] = "%s/%s.png" % [k, y.get_file().get_basename()]
		if hd.is_empty():
			_tara(k, hd, ["png"])
		yollar.append_array(hd)
	for y in _hd_ortak():
		_kalici_yollar[y] = true
		yollar.append(y)
	yollar.append_array(_hd_bolum(gorulen.keys()))
	for y in yollar:
		if not _kalici_yollar.has(y):
			_aktif_dokular[y] = true
		if y in _bekleyen:
			continue
		if ResourceLoader.has_cached(y) or not ResourceLoader.exists(y):
			# önbellekte olan (başka yerden tutulan) kaynak yine de bu bölümde tutulsun
			if ResourceLoader.has_cached(y):
				tutulan.append(load(y))
			continue
		if ResourceLoader.load_threaded_request(y, "", false) == OK:
			_bekleyen.append(y)
	bitti = _bekleyen.is_empty() and _orgu_sira.is_empty()
	if not bitti:
		set_process(true)


func _hd_ortak() -> Array[String]:
	var l: Array[String] = []
	for ad in HD_KALICI:
		l.append("res://assets/hd/%s.png" % ad)
	for ad in ["piyade", "nobet", "mekanik"]:
		l.append("res://assets/hd/%s_ara.webp" % ad)
	return l


# Bölümdeki türlerin HD kareleri, patron atlasları ve örgü ısıtma sırası.
func _hd_bolum(turler: Array) -> Array[String]:
	if _oto_ad.is_empty():
		Sprites._hd16_hazirla()
		_oto_ad = Sprites._oto.keys()
		for f in ResourceLoader.list_directory(P16):
			if f.ends_with(".png"):
				_p16_ad.append(f.get_basename())
	var l: Array[String] = []
	for no in Ayar.oyuncu_sayisi:        # seçilen kahramanın kendi atlasları
		var kim := Gorunum.secili(no + 1)
		if Kahraman.LISTE.has(kim):
			for ad in preload("res://oyun/oyuncu/hd_komando.gd").ATLAS.values():
				l.append(Kahraman.atlas(kim, ad))
				if kim == "kizil":
					l.append(Kahraman.atlas(kim, ad + "_kilicsiz"))
	var var_olan := {}
	for a in tablo().aileler:
		var_olan[a] = a in turler    # yaratıkların cins adı da türlerle birlikte gelir
	for t in turler:
		var v: Dictionary = tablo().turler.get(t, {"klasor": [], "aile": []})
		for a in v.aile:
			var_olan[a] = true
		if v.has("poz"):
			l.append_array(PozOrgu.yollar(v.poz))
		for k in v.klasor:
			if not v.has("kare") or not FileAccess.file_exists(k + "/iskelet.json"):
				continue
			_orgu_sira.append([k, int(v.kare)])
			var tip: int = IskeletSerit.ZIRH.tip(k)
			if tip >= 0 and not (v.has("poz") and k == v.klasor[0]):
				l.append_array(PozOrgu.yollar(k) if PozOrgu.var_mi(k) else ["res://assets/hd/%s.png" % IskeletSerit.atlas_adi(tip)])
	var tut := {}
	for k in _oto_ad:
		var aile: String = k.get_slice("_", 0)
		if not var_olan.get(aile, true):
			continue
		tut[k] = true
		if not Sprites._oto_doku.has(k):
			l.append(Sprites.oto_yol(k))
	# Bu bölümde geçmeyen yaratıkların dokuları bırakılır (telefon belleği).
	for k in Sprites._oto_doku.keys():
		if not tut.has(k):
			Sprites._oto_doku.erase(k)
	for k in _p16_ad:
		if var_olan.get(k.get_slice("_", 0), true):
			l.append(P16 + k + ".png")
	return l


static var _tablo := {}

## turler: tür -> {klasor, aile, kare}. Yayın paketinde betiklerin kaynak metni bulunmaz; bu yüzden tablo
## geliştirirken araclar/on_yukleme_uret.py ile üretilir (yeni düşman eklenince yeniden çalıştır).
static func tablo() -> Dictionary:
	if _tablo.is_empty():
		_tablo = JSON.parse_string(FileAccess.get_file_as_string("res://oyun/cekirdek/on_yukleme.json"))
	return _tablo
