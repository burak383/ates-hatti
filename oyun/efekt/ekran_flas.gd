## v5.35: tam ekran flaş (patron ölümü). Oyun görüntüsünün üstünde, arayüzün altında tek
## bir renkli dikdörtgen; alfa gerçek zamanla söner (donma karelerinde de çalışır).
## Gücü ve sıklığı çağıran ayarlar (GeriBildirim.flas, Dunya.flas).
class_name EkranFlas
extends CanvasLayer

var _rect: ColorRect
var _hiz := 0.0


func _ready() -> void:
	layer = 40
	_rect = ColorRect.new()
	_rect.color = Color(1, 1, 1, 0)
	_rect.position = Vector2(-16, -16)
	_rect.size = Dunya.VIEW + Vector2(32, 32)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)


## `alfa` tepe gücüyle başlar, `sure` saniyede söner.
func vur(renk: Color, alfa: float, sure: float) -> void:
	if _rect == null:
		return
	_rect.color = Color(renk.r, renk.g, renk.b, clampf(alfa, 0.0, 0.9))
	_hiz = _rect.color.a / maxf(sure, 0.05)


func _process(delta: float) -> void:
	if _rect == null or _rect.color.a <= 0.0:
		return
	_rect.color.a = maxf(0.0, _rect.color.a - _hiz * minf(delta, 0.05))
