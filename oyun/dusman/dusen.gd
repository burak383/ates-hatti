## Düşen şeyler. attrs: 0 çıkıntı altında asılı buz sarkıtı (yaklaşınca
## titrer, düşer; asılıyken bir atış kırar), 1 düşen sarkıt (patron
## yağmuru), 2 düşen çelik levha, 3 asit damlası. Yerde kırılır; düşerken
## değmek öldürür.
extends Dusman

const G := 576.0

var _tur := 0
var _t := 0
var _evre := 0
var _titre := 0


func kur() -> void:
	_tur = attrs & 3
	puan = 300
	var kutu: Rect2 = [Rect2(-5, 0, 10, 24), Rect2(-5, 0, 10, 24), Rect2(-8, -5, 16, 10), Rect2(-4, -6, 8, 12)][_tur]
	kutular(0, kutu, kutu)
	if _tur == 0:
		for i in 48:
			if dunya.col_at(global_position.x, global_position.y - i * 2) != 0:
				global_position.y = floorf((global_position.y - i * 2) / 16.0) * 16.0 + 16.0
				break
		_evre = 0
	else:
		hedef_kutu.monitorable = false
		_evre = 2
	anahtar = ["saplit", "saplit", "dusen_1", "dusen_2"][_tur]


func _ekran_disi() -> bool:
	var s: Vector2 = global_position - dunya.cam
	return s.x < -40 or s.x > Dunya.VIEW.x + 80 or s.y > 280


func davran(delta: float) -> void:
	_t += 1
	match _evre:
		0:
			var o = en_yakin_oyuncu()
			if o and absf(o.global_position.x - global_position.x) < 44 and o.global_position.y > global_position.y \
					and global_position.x - dunya.cam.x < Dunya.VIEW.x - 8:
				_evre = 1
				_titre = 28
				dunya.ses("charge")
		1:
			_titre -= 1
			sprite.position.x = 1.0 if (_titre >> 1) & 1 else -1.0
			if _titre <= 0:
				sprite.position.x = 0.0
				_evre = 2
				hedef_kutu.monitorable = false
		2:
			velocity.y = minf(velocity.y + G * delta, 300.0)
			position += velocity * delta
			var uc: float = global_position.y + (24.0 if _tur <= 1 else 6.0)
			var k: int = dunya.col_at(global_position.x, uc)
			if k != 0 and k != 4:
				_kir()
	if _tur == 2:
		sprite.rotation = _t * 0.15


func _kir() -> void:
	dunya.patlama(global_position + Vector2(0, 18 if _tur <= 1 else 0))
	dunya.ses("hit")
	queue_free()


func oldu() -> void:
	_kir()
