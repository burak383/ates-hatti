## 12.45: eşli oyunun ve günün koşusunun adım kapısı. Bir fizik adımı ya bütünüyle işlenir ya hiç başlamaz.
## Motor her adımın başında önce çarpışma olaylarını dağıtır, sonra düğümleri çalıştırır. Duracağımıza düğümlerde karar
## verirsek olaylar dağıtılmış olur (mermi bir adım erken silinir) ve iki cihaz ayrışır. Karar bu yüzden olaylardan önce,
## 3B fizik sunucusunun geri çağrısında verilir: o sunucu her adımda 2B'den önce çalışır.
class_name FizikKapisi
extends Node

var acik := false                  # bu adım işlenecek
var _ana
var _karar: Callable
var _uzay := PhysicsServer3D.space_create()
var _cisim := PhysicsServer3D.body_create()
var _son := 0


func _init(ana, karar: Callable) -> void:
	_ana = ana
	_karar = karar
	process_physics_priority = -2000
	PhysicsServer3D.space_set_active(_uzay, true)
	PhysicsServer3D.body_set_mode(_cisim, PhysicsServer3D.BODY_MODE_RIGID)
	PhysicsServer3D.body_set_space(_cisim, _uzay)
	PhysicsServer3D.body_set_param(_cisim, PhysicsServer3D.BODY_PARAM_GRAVITY_SCALE, 0.0)
	PhysicsServer3D.body_set_state(_cisim, PhysicsServer3D.BODY_STATE_CAN_SLEEP, false)
	PhysicsServer3D.body_set_state_sync_callback(_cisim, func(_durum): sor())
	_son = Engine.get_physics_frames() + 3


func sor() -> void:
	_son = Engine.get_physics_frames()
	uygula(bool(_karar.call()))


func uygula(ac: bool) -> void:
	acik = ac
	PhysicsServer2D.space_set_active(_ana.get_viewport().world_2d.space, ac)


# Geri çağrı gelmezse (3B sunucusu olmayan yapı) oyun donmasın.
func _physics_process(_dt: float) -> void:
	if Engine.get_physics_frames() > _son:
		sor()


func _exit_tree() -> void:
	uygula(true)
	PhysicsServer3D.free_rid(_cisim)
	PhysicsServer3D.free_rid(_uzay)
