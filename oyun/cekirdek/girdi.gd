## v5 motoru: bir oyuncunun tuşları. Godot InputMap eylemlerini okur
## ("left", "jump"...; 2. oyuncu "left2"...) ya da bir bot / test betiği
## için verilen bit maskesini (eski Player.* bitleri) kullanır.
## Her fizik karesinde bir kez `guncelle()` çağrılır; sonra basili(),
## yeni_basildi() ve birakildi() o karenin durumunu verir.
class_name Girdi
extends RefCounted

const SAG := 0x01
const SOL := 0x02
const ASAGI := 0x04
const YUKARI := 0x08
const START := 0x10
const SELECT := 0x20
const ATES := 0x40
const ZIPLA := 0x80
const ATIL := 0x100
const TURBO := 0x200

const EYLEMLER := {"right": SAG, "left": SOL, "down": ASAGI, "up": YUKARI, "start": START,
	"select": SELECT, "fire": ATES, "jump": ZIPLA, "dash": ATIL, "turbo": TURBO | ATES}

var no := 1
## Bot / test: bit maskesi veren bir Callable (boşsa InputMap okunur).
var kaynak: Callable
var simdi := 0
var onceki := 0
## v5.35: küresel donma (hit-stop) sırasında basılan tuşlar için tampon: donma
## bitince ilk karede "yeni basıldı" olarak görünür (kısa dokunuşlar kaybolmaz).
var _yakalanan := 0
# Aynı fizik karesi arasında basılıp bırakılan dokunuşu da bir kez işle.
# Tampon dünya/oyuncu ile birlikte silinir, sonraki sahneye taşınmaz.
var dokunus := 0
var hedef: Vector2 = Vector2.ZERO


func _init(oyuncu_no := 1, k: Callable = Callable()) -> void:
	no = oyuncu_no
	kaynak = k


## Dunya donmayı botta kapatır. İnsan oyuncu da Main üzerinden Callable kullanır.
func yakala() -> void:
	if kaynak.is_valid():
		_yakalanan |= int(kaynak.call()) & (ZIPLA | ATIL | ATES | SELECT | START)
		return
	var ek := "" if no == 1 else "2"
	for e in EYLEMLER:
		if InputMap.has_action(e + ek) and Input.is_action_pressed(e + ek):
			_yakalanan |= EYLEMLER[e]


func iptal_et(maske: int = -1) -> void:
	dokunus &= ~maske
	_yakalanan &= ~maske


func guncelle() -> void:
	onceki = simdi
	if kaynak.is_valid():
		simdi = int(kaynak.call())
	else:
		simdi = 0
		var ek := "" if no == 1 else "2"
		for e in EYLEMLER:
			if InputMap.has_action(e + ek) and Input.is_action_pressed(e + ek):
				simdi |= EYLEMLER[e]
	if _yakalanan != 0:
		# donma sırasında basılıp bırakılmış olsa bile bu karede bir kez "basılı" görünsün
		simdi |= _yakalanan
		_yakalanan = 0
	if dokunus:
		simdi |= dokunus
		onceki &= ~dokunus
		dokunus = 0
	# karşıt yönler birbirini siler
	if simdi & SAG and simdi & SOL:
		simdi &= ~(SAG | SOL)
	if simdi & YUKARI and simdi & ASAGI:
		simdi &= ~(YUKARI | ASAGI)


func basili(b: int) -> bool:
	return simdi & b != 0


func yeni_basildi(b: int) -> bool:
	return simdi & b != 0 and onceki & b == 0


func birakildi(b: int) -> bool:
	return simdi & b == 0 and onceki & b != 0


## Yatay yön: -1, 0, 1.
func yatay() -> float:
	return (1.0 if simdi & SAG else 0.0) - (1.0 if simdi & SOL else 0.0)


func dikey() -> float:
	return (1.0 if simdi & ASAGI else 0.0) - (1.0 if simdi & YUKARI else 0.0)
