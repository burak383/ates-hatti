## v5.20: PERDE — ekranlar ve bölümler arası geçişte kararan / açılan siyah
## perde (en üst CanvasLayer, duraklatmada da çalışır). kapat() karartır,
## tam kararınca `kapandi` sinyalini verir (Main bunu bekleyip sahneyi
## değiştirir); ac() kararmış perdeyi açar. Hız delta'ya bağlıdır ama bir
## karede en çok 1/30 sn sayılır: ağır bir yükleme karesi perdeyi bir
## anda atlatmasın.
class_name Perde
extends CanvasLayer

const KAPANMA := 0.22    # saniye, karartma
const ACILMA := 0.32     # saniye, açılma (biraz yavaş: yumuşak giriş)

var _rect: ColorRect
var _hedef := 0.0        # 0 şeffaf, 1 simsiyah
var _hiz := 0.0          # saniyede alfa değişimi
var _bekle := 0          # ac() sonrası açılmaya başlamadan atlanan kare sayısı


# Perde tam karardığında bir kez gelir.
signal kapandi


func _ready() -> void:
	layer = 100
	_rect = ColorRect.new()
	_rect.color = Color(0, 0, 0, 0)
	# Kenarlardan taşırılır: ölçek / HD kaydırmada ince çizgi kalmasın.
	_rect.position = Vector2(-16, -16)
	_rect.size = Vector2(Dunya.VIEW.x + 32, Dunya.VIEW.y + 32)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	process_mode = Node.PROCESS_MODE_ALWAYS


# Siyahtan başlayıp açar. İki kare bekler: yeni sahnenin ilk karelerindeki
# yükleme takılması açılma süresini yemesin.
func ac() -> void:
	_rect.color.a = 1.0
	_rect.visible = true
	_hedef = 0.0
	_hiz = 1.0 / ACILMA
	_bekle = 2


# Simsiyah kalır (ac() gelene kadar); bölüm adı üstünde görünür.
func tut() -> void:
	_rect.color.a = 1.0
	_rect.visible = true
	_hedef = 1.0


# Karartır. Perde zaten karaysa sinyal yine de gelsin diye ertelenmiş
# (call_deferred) gönderilir; çağıran `await` ile bekliyor olabilir.
func kapat() -> void:
	_hedef = 1.0
	_rect.visible = true
	_hiz = 1.0 / KAPANMA
	_bekle = 0
	if _rect.color.a >= 0.999:
		kapandi.emit.call_deferred()


func _process(delta: float) -> void:
	if _bekle > 0:
		_bekle -= 1
		return
	var a := _rect.color.a
	if is_equal_approx(a, _hedef):
		return
	a = move_toward(a, _hedef, _hiz * minf(delta, 1.0 / 30.0))
	_rect.color.a = a
	_rect.visible = a > 0.0
	if _hedef >= 1.0 and a >= 0.999:
		kapandi.emit()
