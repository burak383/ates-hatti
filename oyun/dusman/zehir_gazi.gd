## Zehirli gaz bulutu (tankın topundan ya da bataklık bacasından): çıkar,
## yere doğru çöker, bir süre asılı kalıp söner. Yalnızca koyu yeri yakar:
## yatarak altından geçilir, uzak durmak güvenli, atılarak içinden geçilir.
## attrs: zeminin y'si.
extends Dusman

const CAPA := Vector2(0, 50)
const KUTU := {
	"Gas_Start": [[0, 43, 25, 56], [0, 41, 36, 58], [0, 36, 48, 60], [0, 29, 60, 63], [0, 30, 71, 74], [0, 28, 75, 83], [0, 17, 76, 84], [0, 14, 78, 78]],
	"Gas_Sycle": [[0, 16, 80, 81], [0, 17, 84, 84], [0, 12, 86, 81], [0, 13, 89, 84], [0, 13, 91, 84], [0, 19, 92, 83], [0, 17, 93, 84], [0, 13, 94, 78]],
	"Gas_End": [[0, 16, 80, 81], [9, 17, 84, 84], [17, 12, 86, 81], [20, 13, 89, 84], [36, 13, 91, 84], [50, 19, 92, 83], [59, 17, 93, 84], [60, 13, 94, 78]],
}
const HIZ := 4

var _serit: Serit
var _t := 0
var _anim := "Gas_Start"
var _kare := 0
var _dip := 0.0
var _alan: Area2D


func kur() -> void:
	can.zirhli = true
	_serit = Serit.new("tank", 96, 2.0, CAPA)
	var m:= ShaderMaterial.new()
	m.shader = preload("res://oyun/dusman/gaz.gdshader")
	m.set_shader_parameter("hd", true)
	_serit.material = m
	add_child(_serit)
	_dip = float(attrs) - 16.0 - 46.0
	_alan = tehlike(Rect2(0, 0, 1, 1), "gaz")
	ekrandan_cikinca_git = false


func davran(_delta: float) -> void:
	_t += 1
	var i := _t / HIZ
	var dongu := 3 if Ayar.zorluk == Ayar.ZOR else 2
	if i < 8:
		_anim = "Gas_Start"
		_kare = i
	elif i < 8 + 8 * dongu:
		_anim = "Gas_Sycle"
		_kare = (i - 8) % 8
	elif i < 16 + 8 * dongu:
		_anim = "Gas_End"
		_kare = i - 8 - 8 * dongu
	else:
		queue_free()
		return
	# Tankın attığı bulut çöker, bacadan çıkan yükselir; ikisi de altından yatarak geçilecek boyda durur.
	global_position.y = move_toward(global_position.y, _dip, 0.5 if global_position.y < _dip else 1.5)
	_serit.goster(_anim, _kare)
	_serit.material.set_shader_parameter("adet", _serit.hframes)
	var a := 0.62
	if _anim == "Gas_End":
		a *= 1.0 - _kare / 9.0
	_serit.modulate.a = a
	_alan.monitorable = _t >= 10 and not (_anim == "Gas_End" and _kare >= 5)
	var b: Array = KUTU[_anim][_kare]
	var r := Rect2(-b[2] * 2.0, (b[1] - CAPA.y) * 2.0, (b[2] - b[0]) * 2.0, (b[3] - b[1]) * 2.0)
	Kutular.boyutla(_alan, r.grow_individual(-r.size.x * 0.12, -r.size.y * 0.12, -r.size.x * 0.06, -r.size.y * 0.15))
