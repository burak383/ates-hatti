





class_name Perde
extends CanvasLayer

const KAPANMA:= 0.22
const ACILMA:= 0.32

var _rect: ColorRect
var _hedef:= 0.0
var _hiz:= 0.0
var _bekle:= 0


signal kapandi


func _ready() -> void:
	layer = 100
	_rect = ColorRect.new()
	_rect.color = Color(0, 0, 0, 0)
	_rect.position = Vector2(-16, -16)
	_rect.size = Vector2(Dunya.VIEW.x + 32, Dunya.VIEW.y + 32)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	process_mode = Node.PROCESS_MODE_ALWAYS



func ac() -> void:
	_rect.color.a = 1.0
	_rect.visible = true
	_hedef = 0.0
	_hiz = 1.0 / ACILMA
	_bekle = 2



func kapat() -> void:
	_hedef = 1.0
	_rect.visible = true
	_hiz = 1.0 / KAPANMA
	_bekle = 0
	if _rect.color.a >= 0.999:
		kapandi.emit.call_deferred()


func karanlik() -> bool:
	return _rect.color.a >= 0.999


func _process(delta: float) -> void:
	if _bekle > 0:
		_bekle -= 1
		return
	var a:= _rect.color.a
	if is_equal_approx(a, _hedef):
		return
	a = move_toward(a, _hedef, _hiz * minf(delta, 1.0 / 30.0))
	_rect.color.a = a
	_rect.visible = a > 0.0
	if _hedef >= 1.0 and a >= 0.999:
		kapandi.emit()
