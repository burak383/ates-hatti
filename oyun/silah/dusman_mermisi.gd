## v5 motoru: düşman mermisi. Değdiği oyuncunun canını alır (oyuncunun
## HasarKutusu onu DUSMAN_VURUS katmanında görür), zemine değince söner.
## Önce dört kare namlu alevi, sonra parlayan mermi.
class_name DusmanMermisi
extends Area2D

var dunya
var hiz := Vector2.ZERO
var kaynak := "mermi"            # kimin attığı (bot raporu)
var gumus := false
var oz := Oz.YOK
var gor: Array                   # görünüşü: Oz tablosunun satırı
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
	gor = Oz.bul(k, d.tema)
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
	if Ayar.mermi_cerceve:
		add_child(Halka.new())
	body_entered.connect(_soner)


## AYARLAR > GÖRME > MERMİ HALKASI: her zeminde seçilen mermi.
class Halka extends Node2D:
	func _draw() -> void:
		HudHD.yay(self, Vector2.ZERO, 7.0, 0.0, TAU, Color(0, 0, 0, 0.85), 2.6)
		HudHD.yay(self, Vector2.ZERO, 7.0, 0.0, TAU, Color.WHITE, 1.2)


func _soner(_b) -> void:
	Parcacik.kor(global_position, 3, Oz.RENK[oz])
	queue_free()


var _kenar := Vector2.INF
func _draw() -> void:
	if _t > 4 and _kendi():
		Hamle.goster(self, gor[0], Vector2.ZERO, gor[1], hiz.angle())
	if _kenar.is_finite():
		var yon := signf(hiz.x)
		for k in 4:
			CizHD.blok(self,Rect2(_kenar+Vector2(-yon*k,-k),Vector2(2,2*k+1)),Color("ffba54"))

func _kendi() -> bool:
	return not gumus and Parlak.ac()

func _physics_process(delta: float) -> void:
	var yer: Vector2 = global_position-Kamera.kose(dunya.cam)
	var yeni := Vector2.INF
	if (yer.x < 0 and hiz.x>0) or (yer.x>Ekran.en and hiz.x<0):
		yeni = Vector2(clampf(yer.x,7,Ekran.en-7),clampf(yer.y,32,231))-yer
	if yeni!=_kenar:
		_kenar = yeni
		queue_redraw()
	_t += 1
	if _t > 4:
		position += Oz.yol(oz, _t, hiz, delta)
		if oz != Oz.YOK and _t % 7 == 0 and Ayar.kalite > 0:
			Parcacik.kor(global_position, 1, Oz.RENK[oz])
		if kaynak=="boss_asansor_kapisi" and is_instance_valid(dunya.patron) and dunya.patron.has_method("plaka_tutar") and dunya.patron.plaka_tutar(global_position):
			queue_free()
			return
	if not dunya.ekranda(global_position, 16.0):
		Kacan.birak(self, hiz, _parlak if _parlak.visible else _sprite)
		queue_free()
		return
	if _t <= 4:
		# namluda büyüyen parıltı
		Parlak.goster(_parlak, "dusman_gumus" if gumus else "dusman")
		_parlak.scale = Vector2.ONE * (0.5 + 0.25 * _t)
		return
	if _kendi():
		_parlak.visible = false
		if _t == 5:
			Hamle.gorunum(self)
			queue_redraw()
	elif Parlak.ac():
		_sprite.visible = false
		Parlak.goster(_parlak, "dusman_gumus" if gumus else "dusman")
		_parlak.scale = Vector2.ONE * (1.0 + 0.12 * sin(_t * 0.6))
	else:
		_parlak.visible = false
		Sprites.show(_sprite, "e_%02x_%d" % [50 if gumus else 49, (_t >> 2) & 3])
		_sprite.modulate = Oz.RENK[oz] if oz != Oz.YOK else Color.WHITE
