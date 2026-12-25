## Patlama: çizilmiş kareler, şok dalgası, ışık parlaması ve kor; `kucuk`: merminin çarptığı yerdeki kıvılcım.
class_name Patlama
extends Node2D

var buyuk := false
var kucuk := false
var _sprite: Sprite2D
var _t := 0
var arac := false       # araç, taret ya da robot: kısa büyük patlama


func _draw() -> void:
	_dalga()


func _sure() -> int:
	return 6 if kucuk else ((30 if arac else 40) if buyuk else 20)


# Fizik saati ve doğum konumuna bağlı. Oyun RNG durumuna dokunmaz.
func _dalga() -> void:
	if kucuk or Erisim.sakin() or Erisim.yumusak():
		return
	var t := clampf(float(_t)/_sure(),0.0,1.0)
	var r := 42.0 if buyuk else 20.0
	var enerji := 1.0-smoothstep(0.0,0.5,t)
	if enerji > 0.0:
		var cap := r*(0.25+1.05*(1.0-pow(1.0-2.0*t,3)))
		draw_circle(Vector2.ZERO,cap,Color(1.0,0.32,0.055,0.12*enerji))
		draw_arc(Vector2.ZERO,cap,-PI,PI,40,Color(1.0,0.64,0.27,0.55*enerji),1.0+1.8*enerji,true)
	if t > 0.84:
		return
	var faz := fposmod(position.x*0.31+position.y*0.17,TAU)
	for j in (11 if buyuk else 5):
		var aci := faz + j*2.4
		var sure := 0.46 + 0.09*(j%5)
		var u := t/sure
		if u >= 1.0:
			continue
		var hiz := Vector2.from_angle(aci)*r*(1.4+0.26*(j%4))
		var yer := hiz*(0.13+u*(1.4-0.58*u))+Vector2.DOWN*r*u*(0.65*u-0.32)
		var iz := hiz*(1.4-1.16*u)+Vector2.DOWN*r*(1.3*u-0.32)
		var renk := Color(1.0,0.74-0.48*u,0.17,1.0-u)
		draw_line(yer-iz*0.07,yer,renk,1.25,true)
		if buyuk:
			draw_circle(yer,1.25-u,Color(1.0,0.88,0.45,1.0-u))


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = _atlas06()
	_sprite.region_enabled = true
	_sprite.region_filter_clip_enabled = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_sprite)
	_hd_adim()
	if kucuk:
		return
	HDIsik.parla(global_position, Color(1.0, 0.62, 0.28), 2.4 if buyuk else 1.4, 24 if buyuk else 14,
		1.7 if buyuk else 1.2)
	Parcacik.kor(global_position, 12 if buyuk else 5)
	if HDIsik.hd():
		Parcacik.kivilcim(global_position + Vector2(0, -6), Vector2.UP, 7, Color(1.0, 0.85, 0.5))
		Parcacik.duman(global_position + Vector2(0, -6), 1)


func _physics_process(_delta: float) -> void:
	_t += 1
	if not kucuk:
		queue_redraw()
	_hd_adim()


func _hd_adim() -> void:
	var sure := _sure()
	if _t > sure:
		queue_free()
		return
	var t := float(maxi(0,_t-1)) / sure
	var i := 0 if kucuk else mini(7,int((t * 1.6 if t < 0.25 else 0.4 + (t - 0.25) * 0.8) * 8.0))
	var hucre := _atlas06().get_size() / 4.0
	var boy := 25.0 if kucuk else (76.0 if buyuk else 40.0)
	_sprite.region_rect = Rect2(Vector2(i % 4, i >> 2) * hucre + Vector2.ONE,hucre - Vector2.ONE * 2.0)
	var genis := 1.0 if kucuk else 0.85+0.15*smoothstep(0.0,0.20,t)+0.14*smoothstep(0.36,1.0,t)
	_sprite.scale = Vector2.ONE * (boy * genis / hucre.x)
	_sprite.position.y = -boy * (0.1 if kucuk else 0.055+0.24*t*t)
	if not kucuk and not Erisim.sakin():
		_sprite.position.x = sin(position.x*0.12)*boy*0.09*t*t
	var guc := 0.46 + 0.54 * Erisim.flas_carpan()
	var alfa := 1.0 - smoothstep(0.0 if kucuk else 0.55,1.0,t)
	_sprite.modulate = Color(guc,guc,guc,alfa)

static var _doku06: Texture2D

static func _atlas06() -> Texture2D:
	if not _doku06:
		_doku06 = load("res://assets/hd/efekt06.png")
	return _doku06
