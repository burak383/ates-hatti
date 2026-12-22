## v5 motoru: düşman mermisi. Değdiği oyuncunun canını alır (oyuncunun
## HasarKutusu onu DUSMAN_VURUS katmanında görür), zemine değince söner.
## Önce dört kare namlu alevi, sonra parlayan mermi.
class_name DusmanMermisi
extends Area2D

var dunya
var hiz := Vector2.ZERO
var kaynak := "mermi"            # kimin attığı (bot raporu)
var gumus := false
var _t := 0
var _parlak: Sprite2D
var _sprite: Sprite2D


func kur(d, v: Vector2, k: String) -> void:
	dunya = d
	hiz = v
	kaynak = k
	collision_layer = Katman.bit(Katman.DUSMAN_VURUS)
	collision_mask = Katman.bit(Katman.ZEMIN)
	set_meta("sebep", k + " mermisi")
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 2.5
	cs.shape = sh
	add_child(cs)
	z_index = 3
	_sprite = Sprites.make_sprite()
	add_child(_sprite)
	_parlak = Parlak.sprite()
	add_child(_parlak)
	body_entered.connect(func(_b): queue_free())


var _kenar := Vector2.INF
func _draw() -> void:
	if _kenar.is_finite():
		var yon := signf(hiz.x)
		for k in 4:
			CizHD.blok(self,Rect2(_kenar+Vector2(-yon*k,-k),Vector2(2,2*k+1)),Color("ffba54"))

func _physics_process(delta: float) -> void:
	var yer: Vector2 = global_position-dunya.cam
	var yeni := Vector2.INF
	if (yer.x < 0 and hiz.x>0) or (yer.x>Dunya.VIEW.x and hiz.x<0):
		yeni = Vector2(clampf(yer.x,7,Dunya.VIEW.x-7),clampf(yer.y,32,231))-yer
	if yeni!=_kenar:
		_kenar = yeni
		queue_redraw()
	_t += 1
	if _t > 4:
		position += hiz * delta
		if kaynak=="boss_asansor_kapisi" and is_instance_valid(dunya.patron) and dunya.patron.has_method("plaka_tutar") and dunya.patron.plaka_tutar(global_position):
			queue_free()
			return
	if not dunya.ekranda(global_position, 16.0):
		queue_free()
		return
	if _t <= 4:
		if Ayar.evren == 64:      # namluda büyüyen parıltı
			Parlak.goster(_parlak, "dusman_gumus" if gumus else "dusman")
			_parlak.scale = Vector2.ONE * (0.5 + 0.25 * _t)
		else:
			Sprites.show(_sprite, "e_02_2")
			_parlak.visible = false
		return
	if Parlak.ac():
		_sprite.visible = false
		Parlak.goster(_parlak, "dusman_gumus" if gumus else "dusman")
		_parlak.scale = Vector2.ONE * (1.0 + 0.12 * sin(_t * 0.6))
	else:
		_parlak.visible = false
		Sprites.show(_sprite, "e_%02x_%d" % [50 if gumus else 49, (_t >> 2) & 3])
