extends Sprite2D
# Her karenin sınırı ve ayak çapası. Animasyon fazı fizik saatinden gelir.
const RECTS := [
	[2,16,616,584,346,588],[642,30,616,572,942,590],[1280,16,596,580,1592,590],[1908,30,600,578,2216,574],
	[16,646,610,586,332,1216],[650,642,608,584,948,1218],[1288,642,606,576,1560,1208],[1906,642,596,576,2216,1200],
	[40,1248,532,622,312,1850],[664,1246,520,622,942,1850],[1308,1236,442,632,1554,1850],[1902,1376,580,488,2196,1846],
	[14,1882,578,496,278,2352],[642,1892,542,572,940,2448],[1194,2084,698,300,1574,2348],[1898,2100,608,318,2204,2368]]
var kim:=""
var silah := "sl_asil"
## Atlas harfi -> dosya; kahramanın kendi çizimi Kahraman.atlas ile seçilir.
const ATLAS := {"k": "komando", "a": "kosu10", "n": "nisan12", "t": "tirman05"}
var kare := ""       # çizilen karenin adı (harf + sıra)
var kilic_elde := false
var _atlas := {}     # harf -> [doku, malzeme]; atılma izi kendi atlasının malzemesini tutar

# Hücre sınırları, ayak çapası ve hedef boy. Atlasın kenar boşlukları çizilmez.
const ARA := [
	[39,45,549,525,326,558,46.0,503],
	[642,45,581,500,946,531,43.0,474],
	[35,668,520,546,320,1209,46.0,531],
	[652,668,559,546,945,1209,46.0,531]]
var ek: Texture2D
const AYAKLAR := [Vector2(64,123),Vector2(187,123),Vector2(314,123),Vector2(438,123),
	Vector2(64,248),Vector2(187,248),Vector2(314,248),Vector2(438,248),
	Vector2(57,346),Vector2(182,346),Vector2(307,346),Vector2(432,346),
	Vector2(60,493),Vector2(185,486),Vector2(307,480),Vector2(432,487)]

# Negatif ölçek, yön değişiminde fizik ara değerlemesinin karakteri
# sıkıştırmasına neden olur. Yalnız dokuyu ayak çapası etrafında çevir.
func _yon(sol: bool) -> void:
	flip_h = sol
	if sol:
		offset.x = -region_rect.size.x - offset.x


## Karenin atlası; kıyafeti ayarlı malzemesi de takılır.
func _doku(harf: String, n: int) -> Texture2D:
	kare = harf + str(n)
	if not _atlas.has(harf):
		var m := ShaderMaterial.new()
		m.shader = preload("res://oyun/oyuncu/hd_komando.gdshader")
		Gorunum.giydir(m, "cizim" if Kahraman.LISTE.has(kim) else kim)
		_atlas[harf] = [load(Kahraman.atlas(kim, ATLAS[harf])), m]
		Gorunum.silah_giydir(m, Kahraman.atlas(kim, ATLAS[harf]), silah)
		if kim == "kizil":
			m.set_shader_parameter("kilicsiz", load(Kahraman.atlas(kim, ATLAS[harf] + "_kilicsiz")))
	material = _atlas[harf][1]
	material.set_shader_parameter("kilic_yok", kilic_elde)
	return _atlas[harf][0]


func giy(id: String, kaplama := "sl_asil") -> void:
	if id != kim or kaplama != silah:
		kim = id
		silah = kaplama
		_atlas.clear()


func _ara_poz(n: int, sol: bool) -> void:
	texture = _doku("a", n)
	var a: Array = ARA[n]
	region_rect = Rect2(a[0],a[1],a[2],a[3])
	offset = Vector2(a[0]-a[4],a[1]-a[5])
	scale = Vector2.ONE*(float(a[6])/a[7])
	position = Vector2(0,-2 if n==1 else 0)
	_yon(sol)
	show()


func _ek_poz(n: int, sol: bool) -> void:
	ek = _doku("t", n)
	texture = ek
	var oran := texture.get_size() / 500.0
	var ilk := Vector2(n % 4 * 125, floori(n / 4.0) * 125)
	var boy := Vector2(125,125)
	if n in [6,7]:
		ilk.y += 2
		boy.y -= 2
	if n >= 8 and n < 12:
		ilk.y += 12
		boy.y -= 16
	if n == 7:
		ilk.x += 3
		boy.x -= 3
	region_rect = Rect2((ilk*oran).ceil(),(boy*oran).floor())
	offset = region_rect.position - AYAKLAR[n]*oran
	var k := 0.39 if n < 12 else 0.38
	scale = Vector2.ONE*k/oran
	_yon(sol)
	position = Vector2.ZERO
	show()

# Koşarken ve zıplarken yukarı ya da aşağı nişan: araclar/grafik/hd_oto/nisan.py üretir (600 piksellik hücre, 10 piksel/birim).
func _nisan_poz(n: int, sol: bool) -> void:
	texture = _doku("n", n)
	region_rect = Rect2(n % 5 * 600, floori(n / 5.0) * 600, 600, 600)
	offset = Vector2(-300, -560)
	scale = Vector2.ONE * 0.1
	position = Vector2.ZERO
	_yon(sol)
	show()


func su(yuzey: float, ust: float, dal: bool) -> void:
	# Su çizgisi ve dalış derinliği fizik katmanından gelir.
	var tepe: float = [275,281,288,275][floori(region_rect.position.x / (texture.get_width()/4.0))]
	var bas := (tepe - 346.0)*0.39
	position.y = (ust if dal else minf(ust,yuzey-12.0)) - bas
	var r := region_rect
	if position.y < yuzey + 1.0:
		# Suya girerken bel henüz yüzeyin üstünde: tam boy düşüş karesi kullan, yüzeyin altını kes.
		position.y += bas + 40.7
		_kare(13, flip_h)
		r = region_rect
	r.size.y = clampf((yuzey-position.y)/scale.y-offset.y,1,r.size.y)
	region_rect = r

func _ready()->void:
	texture = _doku("k", 8)
	centered=false
	region_enabled=true
	region_filter_clip_enabled=true
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func pose(o,anahtar:String,kos:bool,faz:int,renk:Color,adim:int = -1)->void:
	giy(Gorunum.gorunen(o.no), Gorunum.taktigi("s", o.no))
	kilic_elde = kim == "kizil" and o.get("dipcik_son") != null and o.dunya.frame - o.dipcik_son < KilicSavur.SURE
	# Kalkan ve silah efekti eski paletin renk çarpanlarını taşır.
	# HD zırhın portre tonunu koru, yalnız parlaklığı değiştir.
	var parlak := clampf(renk.v, 1.0, 1.18)
	modulate = Color(parlak, parlak, parlak, 0.36 if o.get("gorunmez") else 1.0)
	rotation = 0.0
	if o.dm.ad in ["vuruldu","yerde_olu"]:
		# Savrulmanın tepesini fizik hızından bul. Zemine değince son poza otur.
		if o.dm.ad == "yerde_olu":
			_ek_poz(15,o.sola)
			if not Erisim.sakin():
				position.y = -1.25*sin(PI*clampf(o.dm.kare/6.0,0.0,1.0))
		else:
			var vy: float = o.velocity.y
			_ek_poz(12 if vy < -76.0 else (13 if vy < 0.0 else 14),o.sola)
			if not Erisim.sakin():
				rotation = (0.10 if o.sola else -0.10)*sin(PI*clampf(o.dm.kare/36.0,0.0,1.0))
		return
	if o.dm.ad == "merdiven":
		var poz := int(o.merdiven_adim/6)%4
		if o.tabanca.geri_tepme > 0:
			poz = 7 if o.nisan in [0,12] else (5 if o.nisan in [1,11] else (6 if o.nisan in [5,7] else 4))
		_ek_poz(poz,o.sola)
		return
	if o.suda and o.dm.ad == "oyun":
		_ek_poz(8+int(o.dunya.frame/6)%4,o.sola)
		return
	var n:=8
	if not o.canli():
		n=15
	elif o.dm.ad=="atil" or o.yatiyor() or anahtar.contains("yat") or o.nisan in [5,7]:
		n=14
	elif o.nisan in [0,12]:
		n=10
	elif o.nisan in [1,11]:
		n=9
	elif o.nisan in [3,9]:
		n=18
	elif o.nisan == 6 and not o.is_on_floor():
		n=19
	elif not o.is_on_floor():
		n=12 if o.velocity.y<0. else 13
	elif kos or absf(o.velocity.x)>12.:
		n=faz%8
	elif o.girdi.basili(Girdi.ASAGI):
		n=11
	var kosuyor: bool = o.is_on_floor() and (kos or absf(o.velocity.x) > 12.0)
	if n in [9,10,18,19] and not o.is_on_floor():
		_nisan_poz({9: 8, 10: 10, 18: 20, 19: 22}[n] + (0 if o.velocity.y < 0.0 else 1),o.sola)
		return
	if n == 18 or n == 9 and kosuyor:
		var kare: int = [0,1,1,2,3,4,5,6,6,7][posmod(adim,KosFaz.DONGU)*10/KosFaz.DONGU] if adim >= 0 else faz%8
		_nisan_poz(kare + (12 if n == 18 else 0),o.sola)
		return
	# 30 piksellik eski ayak ve ses döngüsünü değiştirmeden ara pozları seç.
	if n<8 and adim>=0:
		var an := posmod(adim,KosFaz.DONGU)*10/KosFaz.DONGU
		n = [0,1,16,2,3,4,5,6,17,7][an]
		if n>=16:
			_ara_poz(n-16,o.sola)
			return
	if n==8 and o.tabanca.geri_tepme>0 and not Erisim.sakin():
		var gecen: int = o.dunya.frame-o.tabanca.son_namlu_kare
		if gecen>=0 and gecen<5:
			_ara_poz(2 if gecen<2 else 3,o.sola)
			return
	_kare(n,o.sola)
	if o.yatiyor() and o.egimde():      # eğimde yatan gövde yokuşa uyar
		rotation = (o.get_floor_normal().angle() + PI/2)*0.75
	position=Vector2(0,-1 if n==3 or n==7 else 0)
	show()


func _kare(n: int, sol: bool) -> void:
	texture = _doku("k", n)
	var r:Array=RECTS[n]
	region_rect=Rect2(r[0],r[1],r[2],r[3])
	offset=Vector2(r[0]-r[4],r[1]-r[5])
	scale=Vector2.ONE*(.086 if n<8 else (.0715 if n>=14 else .08))
	_yon(sol)
