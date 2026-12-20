## Uçan silah kapsülü: ekranı bir yol boyunca geçer, yüksekliği etrafında
## salınır; vurulunca bir silah kutusu bırakır. attrs bit 0-3: silah,
## bit 4-5: yol.
extends Dusman

const YOLLAR := [
	[Vector2(-108, -108), "sag", 76.0],
	[Vector2(108, -108), "sol", 0.0],
	[Vector2(108, -108), "", 204.0],
	[Vector2(108, -108), "sol", 52.0],
]
const SALINIM := 432.0         # px/s²
const EN_HIZ := 108.0

var _taban := Vector2()


func kur() -> void:
	puan = 0
	kutular(0)
	govde_kutu.monitorable = false
	kod_attr = 0x01
	kod = 0x07
	var yol: Array = YOLLAR[(attrs >> 4) & 3]
	velocity = yol[0]
	if yol[2] > 0.0:
		global_position.y = dunya.cam.y + yol[2]
	if yol[1] == "sol":
		global_position.x = dunya.cam.x + 8.0
	elif yol[1] == "sag":
		global_position.x = dunya.cam.x + Dunya.VIEW.x - 8.0
	_taban = global_position
	ekrandan_cikinca_git = false


func davran(delta: float) -> void:
	# v5.42: yeni kapsül çizimi (silah simgesi SilahIkon'dan); sprite yoksa eski atlas karesi
	if Ayar.evren == 64 or Sprites.has("esya_kapsul_0") or Sprites.has("kapsul_0"):
		anahtar = "-"
	else:
		anahtar = ""
	queue_redraw()
	var d := global_position.y - _taban.y
	if d != 0.0:
		velocity.y -= signf(d) * SALINIM * delta
	velocity.y = clampf(velocity.y, -EN_HIZ, EN_HIZ)
	position += velocity * delta
	var s: Vector2 = global_position - dunya.cam
	if s.x < -16 or s.x > Dunya.VIEW.x + 16 or s.y < -32 or s.y > 256:
		queue_free()


func oldu() -> void:
	dunya.dogur.call_deferred("weapon_item", global_position, attrs & 0x0f)
	patla()


func _draw() -> void:
	if Ayar.evren == 64 or Sprites.has("esya_kapsul_0") or Sprites.has("kapsul_0"):
		SilahKapsul.ciz(self, attrs & 0x0f, Vector2.ZERO, float(dunya.frame) if dunya else 0.0)
