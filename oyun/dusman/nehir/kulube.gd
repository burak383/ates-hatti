## v5.3 NEHİR GEÇİDİ: nehrin üstünde bambu kazıklı gözetleme kulübesi (süs).
## Zemini bölümün "=" köprü sırasıdır; işaret o sıranın sol karesine konur
## (kulübe 5 kare geniş). Askerler kulübenin döşemesinde durur.
extends Dusman

var _resim: Sprite2D


func kur() -> void:
	can.zirhli = true
	puan = 0
	# işaret karesinin zemin çizgisine otur
	var hx := floorf(global_position.x / 16.0) * 16.0
	var zy := floorf(global_position.y / 16.0) * 16.0 + 16.0 + FizikKurucu.YUZEY
	global_position = Vector2(hx, zy)
	_resim = NehirOrtak.resim("res://assets/v53/kulube.png")
	_resim.centered = false
	_resim.position = Vector2(-1, -57)
	add_child(_resim)
	z_index = -1
	anahtar = "-"


func _ekran_disi() -> bool:
	return global_position.x + 82.0 - dunya.cam.x < -8.0
