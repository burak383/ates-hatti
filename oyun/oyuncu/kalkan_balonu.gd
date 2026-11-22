## v5.42: kullanıcının mavi altıgen kalkan baloncuğu (efekt sayfası, satır 4: balon_0..5).
## Oyuncunun çevresinde, kalkan kutusu (B) ya da doğuş / vurulma koruması sürerken görünür;
## süre biterken yanıp söner (Erisim: YUMUŞAK'ta yavaş nabız). Davranışa dokunmaz: yalnız çizim.
class_name KalkanBalonu
extends Sprite2D

const MERKEZ := Vector2(0, -17)
const KARE_SURE := 5
const ALFA := 0.62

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
	position = MERKEZ
	var a := ALFA
	if kalan < 0.9:    # biterken: sert yanıp sönme (YUMUŞAK'ta nabız)
		a *= Erisim.alfa(_t, 2, 0.25)
	modulate = Color(1, 1, 1, a)
