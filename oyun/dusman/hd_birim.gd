extends Sprite2D

# Çapalar 500 birimlik önizlemede. Ayak, rotor ve gövde eksenleri sabit kalır.
const NOBET := [
	Vector2(55,117),Vector2(181,117),Vector2(307,117),Vector2(432,117),
	Vector2(55,242),Vector2(181,242),Vector2(298,242),Vector2(424,242),
	Vector2(48,370),Vector2(171,370),Vector2(295,370),Vector2(420,370),
	Vector2(43,493),Vector2(166,493),Vector2(297,493),Vector2(435,493)]
const MAKINE := [
	Vector2(55,48),Vector2(180,48),Vector2(305,48),Vector2(430,48),
	Vector2(56,172),Vector2(183,173),Vector2(308,174),Vector2(431,172),
	Vector2(60,302),Vector2(184,302),Vector2(309,302),Vector2(434,302),
	Vector2(60,431),Vector2(184,431),Vector2(309,431),Vector2(434,431)]

func _init() -> void:
	centered = false
	region_enabled = true
	region_filter_clip_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

var _ana: Texture2D

func poz(mekanik: bool, n: int, yer: Vector2, sol: bool, kesim: float) -> void:
	self_modulate.a = 1.0
	if _ana == null:
		_ana = texture
	texture = _ana
	var k := (0.33 if n < 8 else 0.36) if mekanik else (0.32 if n < 8 else 0.355)
	var atlas := "mekanik" if mekanik else "nobet"
	var ara := AraKare.sec(self, "%s_%d" % [atlas, n]) if kesim == INF else []
	if ara:
		texture = AraKare.atlas(atlas)
		region_rect = AraKare.hucre(atlas, ara[1])
		var c: Array = AraKare.tablo[atlas].capa
		offset = -Vector2(c[0], c[1])
		position = yer
		_yonlu_olcek(sol, k, _ana.get_size() / 500.0)
		show()
		return
	var oran := texture.get_size() / 500.0
	var eksen: Vector2 = MAKINE[n] if mekanik else NOBET[n]
	var ilk := Vector2(n % 4 * 125, floori(n / 4.0) * 125)
	var boy := Vector2(125,125)
	# Fırlatılan el bombası ayrı bir oyun nesnesidir.
	if not mekanik and n == 6:
		boy.x = 107
	if not mekanik and n == 7:
		ilk.x += 10
		boy.x -= 10
	if kesim < INF:
		boy.y = minf(boy.y, eksen.y - ilk.y + (kesim - yer.y) / k)
	if boy.y < 1.0:
		hide()
		return
	region_rect = Rect2((ilk*oran).ceil(),(boy*oran).floor())
	offset = region_rect.position - eksen * oran
	position = yer
	_yonlu_olcek(sol,k,oran)
	show()

# Negatif ve pozitif ölçek arasında ara değerleme bir kareliğine gövdeyi inceltir.
func _yonlu_olcek(sol: bool, k: float, oran: Vector2) -> void:
	var dondu := (scale.x < 0) != sol
	scale = Vector2(-k if sol else k,k) / oran
	if dondu and is_inside_tree():
		reset_physics_interpolation()

# Namlu patlamasıyla eşzamanlı omuz tepkisi. Ayak ile siper kesimi sabittir.
func tepme(kalan: int) -> void:
	if not visible or kalan <= 0 or Erisim.sakin():
		return
	var evre := clampi(kalan,0,5)
	var geri: float = [0.0,0.12,0.42,0.98,1.55,0.65][evre]
	skew += (1.0 if scale.x < 0 else -1.0) * geri / 32.0

const DUS_CAPA := [Vector2(58,125),Vector2(179,125),Vector2(303,113),Vector2(432,100),
	Vector2(61,224),Vector2(186,224),Vector2(311,224),Vector2(436,224),
	Vector2(58,377),Vector2(179,377),Vector2(303,363),Vector2(432,349),
	Vector2(58,500),Vector2(179,500),Vector2(303,489),Vector2(432,480)]
var dusme: Texture2D
var inis: Texture2D

# Yere değme, sekme, gevşeme ve durma. Çapa gövdenin zemine değdiği çizgidir.
func _inis(tur: String, yer: int, sol: bool) -> void:
	if not inis:
		inis = load("res://assets/hd/olum10.png")
	texture = inis
	var satir := 0 if tur == "soldier" else (1 if tur == "grenade_thrower" else 2)
	var i := 0 if yer < 5 else (1 if yer < 10 else (2 if yer < 16 else 3))
	var oran := texture.get_size() / Vector2(1448,1086)
	var x := 362*i
	var y := 100 + satir*329
	region_rect = Rect2((Vector2(x,y)*oran).ceil(),(Vector2(362,195)*oran).floor())
	offset = region_rect.position - Vector2(x+181,269+satir*329)*oran
	position = Vector2(0,15)
	_yonlu_olcek(sol,0.115,oran)
	skew = 0
	self_modulate.a = clampf((35.0-yer)/12.0,0.0,1.0)
	show()

func dus(tur: String, hava: int, yer: int, sure: float, sol: bool) -> void:
	if yer >= 0:
		_inis(tur,yer,sol)
		return
	self_modulate.a = 1.0
	if not dusme:
		dusme = load("res://assets/hd/dusme05.png")
	texture = dusme
	var satir := 0 if tur == "soldier" else (2 if tur == "grenade_thrower" else 3)
	var n := satir*4 + mini(3,maxi(hava,int(sure*60))/3)
	var oran := texture.get_size()/500.0
	var ilk := Vector2(n%4*125, floori(n/4.0)*125)
	var boy := Vector2(125,125)
	if n in [8,9]:
		boy.y += 3
	if n >= 12:
		ilk.y += 4
		boy.y -= 4
	region_rect = Rect2((ilk*oran).ceil(),(boy*oran).floor())
	offset = region_rect.position - DUS_CAPA[n]*oran
	position = Vector2(0,15)
	_yonlu_olcek(sol,0.31,oran)
	skew = 0
	show()
