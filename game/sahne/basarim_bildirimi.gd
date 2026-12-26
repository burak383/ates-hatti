## v5.5: "BAŞARIM AÇILDI" bildirimi: sağ üstten kayarak iner, 3 saniye
## durur, geri çekilir. Birden çok açılırsa sırayla gösterilir.
class_name BasarimBildirimi
extends CanvasLayer

const SURE := 3.2
const GEN := 168.0

var _sira: Array = []
var _t := 0.0
var _simdi: Dictionary = {}
var _ciz: Node2D
var _ad: Yazi
var _ust: Yazi


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ciz = Cizim.new()
	_ciz.b = self
	_ciz.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # _process ile kayar; açıkken ilk karede sol üstte beliriyordu
	add_child(_ciz)
	_ust = Yazi.new()
	_ust.text = "BAŞARIM AÇILDI"
	_ust.color = Color("ffd66e")
	_ciz.add_child(_ust)
	_ad = Yazi.new()
	_ad.color = Color.WHITE
	_ciz.add_child(_ad)
	_ciz.visible = false


func ekle(t: Dictionary) -> void:
	_sira.append(t)


func _process(delta: float) -> void:
	if _simdi.is_empty():
		if _sira.is_empty():
			_ciz.visible = false
			return
		if Dunya.aktif and Dunya.aktif.hud and Dunya.aktif.hud.mesgul():      # patron kartı ve ipucu şeridi bitsin
			_ciz.visible = false
			return
		_simdi = _sira.pop_front()
		_t = 0.0
		_ad.text = str(_simdi.get("ad", ""))
		_ust.text = str(_simdi.get("ust", "BAŞARIM AÇILDI"))
		for y in [_ad, _ust]:
			y.scale = Vector2.ONE * minf(1.0, (GEN - 42.0) / maxf(1.0, Yazi.width_of(y.text)))
		_ciz.visible = true
		Ses.play("extra_life")
	_t += delta
	var giris := clampf(_t / 0.25, 0.0, 1.0)
	var cikis := clampf((_t - SURE) / 0.25, 0.0, 1.0)
	var kay := (1.0 - giris) + cikis
	_ciz.position = Vector2(Level.VIEW.x - GEN - 6, 30 - kay * 44.0)
	_ust.position = Vector2(34, 4)
	_ad.position = Vector2(34, 17)
	_ciz.queue_redraw()
	if _t > SURE + 0.3:
		_simdi = {}


class Cizim extends Node2D:
	var b: BasarimBildirimi

	func _draw() -> void:
		BaslikEkrani.Cizim.ciz(self, "kutu", Rect2(0, 0, BasarimBildirimi.GEN, 32))
		var parla := 0.5 + 0.5 * sin(b._t * 10.0)
		SilahIkon.ciz(self, str(b._simdi.get("simge", "sahin")), Vector2(9, 7), Color(1.0, 0.82, 0.35).lerp(Color.WHITE, parla * 0.3), 2.0, false)
