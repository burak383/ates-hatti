extends Sprite2D
# Her karenin sınırı ve ayak çapası. Animasyon fazı fizik saatinden gelir.
const RECTS := [
	[1,8,308,292,173,294],[321,15,308,286,471,295],[640,8,298,290,796,295],[954,15,300,289,1108,287],
	[8,323,305,293,166,608],[325,321,304,292,474,609],[644,321,303,288,780,604],[953,321,298,288,1108,600],
	[20,624,266,311,156,925],[332,623,260,311,471,925],[654,618,221,316,777,925],[951,688,290,244,1098,923],
	[7,941,289,248,139,1176],[321,946,271,286,470,1224],[597,1042,349,150,787,1174],[949,1050,304,159,1102,1184]]
const COLOURS := {"kizil":"fa252a","mavi":"187eff","komando":"2c81d5","hayalet":"27dddf","muhendis":"ffa92c","kamuflaj":"76ab38","mor":"a85ef6","oncu07":"f66c1e"}
var kim:=""

var hareket: Texture2D
# Hücre sınırları, ayak çapası ve hedef boy. Atlasın kenar boşlukları çizilmez.
const ARA := [
	[39,45,549,525,326,558,46.0,503],
	[642,45,581,500,946,531,43.0,474],
	[35,668,520,546,320,1209,46.0,531],
	[652,668,559,546,945,1209,46.0,531]]
var ana: Texture2D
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


func _ara_poz(n: int, sol: bool) -> void:
	if not hareket:
		hareket = load("res://assets/hd/kosu10.png")
	texture = hareket
	var a: Array = ARA[n]
	region_rect = Rect2(a[0],a[1],a[2],a[3])
	offset = Vector2(a[0]-a[4],a[1]-a[5])
	scale = Vector2.ONE*(float(a[6])/a[7])
	position = Vector2(0,-2 if n==1 else 0)
	_yon(sol)
	show()


func _ek_poz(n: int, sol: bool) -> void:
	if not ek:
		ek = load("res://assets/hd/tirman05.png")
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

func su(yuzey: float, ust: float, dal: bool) -> void:
	# Su çizgisi ve dalış derinliği fizik katmanından gelir.
	var tepe: float = [275,281,288,275][floori(region_rect.position.x / (texture.get_width()/4.0))]
	var bas := (tepe - 346.0)*0.39
	position.y = (ust if dal else minf(ust,yuzey-12.0)) - bas
	var r := region_rect
	r.size.y = clampf((yuzey-position.y)/scale.y-offset.y,1,r.size.y)
	region_rect = r

func _ready()->void:
	texture=load("res://assets/hd/komando.png")
	ana = texture
	centered=false
	region_enabled=true
	region_filter_clip_enabled=true
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://oyun/oyuncu/hd_komando.gdshader")
	material=mat

func pose(o,anahtar:String,kos:bool,faz:int,renk:Color,adim:int = -1)->void:
	var id:String=Gorunum.secili(o.no)
	if id!=kim:
		kim=id
		material.set_shader_parameter("ton",Color(COLOURS.get(id,"ff392b")))
		material.set_shader_parameter("ozgun",id=="kizil")
	modulate = Color(renk,1.0)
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
	texture = ana
	var n:=8
	if not o.canli():
		n=15
	elif o.dm.ad=="atil" or o.yatiyor() or anahtar.contains("yat") or o.nisan in [5,7]:
		n=14
	elif o.nisan in [0,12]:
		n=10
	elif o.nisan in [1,11]:
		n=9
	elif not o.is_on_floor():
		n=12 if o.velocity.y<0. else 13
	elif kos or absf(o.velocity.x)>12.:
		n=faz%8
	elif o.girdi.basili(Girdi.ASAGI):
		n=11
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
	var r:Array=RECTS[n]
	region_rect=Rect2(r[0],r[1],r[2],r[3])
	offset=Vector2(r[0]-r[4],r[1]-r[5])
	var k:=.172 if n<8 else .16
	if n==14 or n==15:k=.143
	scale=Vector2.ONE*k
	_yon(o.sola)
	position=Vector2(0,-1 if n==3 or n==7 else 0)
	modulate=Color(renk,1.0)
	show()
