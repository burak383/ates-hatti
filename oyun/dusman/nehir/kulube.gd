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
	if Ayar.evren == 64 and posmod(int(hx / 32.0), 2) == 1:
		_resim.texture = Sprites.oto_doku("nehir_kulube2")
	_resim.centered = false
	_resim.position = Vector2(-1, -57)
	add_child(_resim)
	z_index = -1
	if Ayar.evren == 64:    # ahşap döşeme, köprü karosunun önünde
		var tahta: Sprite2D = _resim.duplicate()
		tahta.region_enabled = true
		tahta.region_rect = Rect2(0, 57, 82, 4)
		tahta.position.y += 57.0
		tahta.z_index = 2
		add_child(tahta)
	anahtar = "-"


func _ekran_disi() -> bool:
	return global_position.x + 82.0 - dunya.cam.x < -8.0
