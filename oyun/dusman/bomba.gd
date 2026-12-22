## El bombası: bir yay çizerek uçar, yere değince patlar (patlamanın ilk
## karesi de yakar). attrs bit 0-1: 1 asker attı, 2 fırlatıcı attı; bit 7:
## sola düşer.
extends Dusman

const HIZ := [Vector2(-60, -240), Vector2(-75, -60), Vector2(-15, -180), Vector2(-15, -60)]
const KARELER := [0x30, 0x2f, 0x2e, 0x2d, 0x2c, 0x2b, 0x2a, 0x29]

var _t := 0
var _patladi := -1


func kur() -> void:
	can.zirhli = true
	kutular(1)
	hedef_kutu.monitorable = false
	govde_kutu.monitorable = (attrs & 3) == 0
	if velocity == Vector2.ZERO:
		velocity = HIZ[attrs & 3]
		if not attrs & 0x80:
			velocity.x = -velocity.x
	kod = 0x29


func davran(delta: float) -> void:
	_t += 1
	if _patladi >= 0:
		_patladi += 1
		var i := _patladi / 5
		if _patladi == 5:
			govde_kutu.monitorable = false
		if i >= Patlama.YUVARLAK.size():
			queue_free()
			return
		kod = Patlama.YUVARLAK[i] if Ayar.evren != 64 else 0      # HD: boyalı patlama başta bir kez doğar
		kod_attr = 0x02
		return
	kod = KARELER[(_t / 4) % KARELER.size()]
	position += velocity * delta
	velocity.y += 288.0 * delta
	kod_attr = [0x01, 0x01, 0x21, 0x01][attrs & 3]
	if velocity.y >= 0:
		govde_kutu.monitorable = true
		kod_attr = 0x01
	var k: int = dunya.fizik.kod_px(global_position)
	if k != 0 and global_position.y - dunya.cam.y > 16.0:
		_patladi = 0
		kod = Patlama.YUVARLAK[0] if Ayar.evren != 64 else 0
		if Ayar.evren == 64:
			dunya.patlama(global_position + Vector2(0, -6))
		Kutular.boyutla(govde_kutu, Rect2(-10, -10, 20, 20))
		govde_kutu.monitorable = true
		dunya.ses("explosion")
		HDIsik.parla(global_position, Color(1.0, 0.62, 0.28), 2.0, 18, 1.4)
		Parcacik.kor(global_position, 8)
