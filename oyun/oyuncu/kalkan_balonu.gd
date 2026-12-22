## v5.42: kullanıcının mavi altıgen kalkan baloncuğu (efekt sayfası, satır 4: balon_0..5).
## Oyuncunun çevresinde, kalkan kutusu (B) ya da doğuş / vurulma koruması sürerken görünür;
## süre biterken yavaşça söner. Davranışa dokunmaz: yalnız çizim.
class_name KalkanBalonu
extends Sprite2D

const MERKEZ := Vector2(0, -22)
const KARE_SURE := 5
const ALFA := 0.34

var oyuncu
var _t := 0


func _ready() -> void:
	centered = false
	visible = false
	z_index = 1


func _physics_process(_delta: float) -> void:
	_t += 1
	var o = oyuncu
	if o == null or not is_instance_valid(o) or not o.canli() or not o.visible \
			or not Sprites.has("balon_0"):
		visible = false
		return
	var kalan := maxf(float(o.kalkan), float(o.koruma))
	if kalan <= 0.0:
		visible = false
		return
	Sprites.show(self, "balon_%d" % ((_t / KARE_SURE) % 6))
	position = Vector2(0, -11) if o.suda or o.yatiyor() or o.dm.ad == "atil" else MERKEZ
	var a := ALFA
	if kalan < 0.9:
		a *= smoothstep(0.0, 0.9, kalan)
	modulate = Color(1, 1, 1, a)
