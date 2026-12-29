## v5 motoru: üstünde durulan, hareket eden zemin (asansör, kayan platform,
## yürüyen bant). AnimatableBody2D: Godot oyuncuyu ve askerleri kendiliğinden
## taşır; üstü tek yönlü (alttan geçilir, aşağı + zıpla ile inilir).
## Kökü işaretin hücresinde, yürünen üst yüzey hücrenin 6 px içinde.
## Alt sınıflar `kur_mekanik()` ve `adim()` (her kare, px/kare) yazar.
class_name HareketliZemin
extends AnimatableBody2D

var dunya
var tur := ""
var attrs := 0
var genis := 48.0
var _sekil: CollisionShape2D


func _ready() -> void:
	collision_layer = Katman.bit(Katman.PLATFORM)
	collision_mask = 0
	sync_to_physics = true
	add_to_group("dusman")      # dünyanın düşman sayımı ve patron temizliği için
	add_child(can)
	var cx := floorf(position.x / 16.0)
	var cy := floorf(position.y / 16.0)
	position = Vector2(cx * 16.0, cy * 16.0 + FizikKurucu.YUZEY)
	kur_mekanik()
	_sekil = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(genis, 6)
	_sekil.shape = r
	_sekil.position = Vector2(genis / 2.0, 3)
	_sekil.one_way_collision = true
	_sekil.one_way_collision_margin = 4.0
	add_child(_sekil)


## Düşmanlarla aynı arayüz (Dunya ve patronlar bunlara bakar).
var patron := false
var olu := false
var can := Can.new()


func patla(_b := false) -> void:
	pass


func kur_mekanik() -> void:
	pass


func adim() -> void:
	pass


func _physics_process(_delta: float) -> void:
	adim()
	if global_position.x - dunya.cam.x + genis + _gidis() < -96:
		queue_free()


## Sağa doğru ne kadar gider (ekrandan çıkma payı için).
func _gidis() -> float:
	return 0.0


func ses(ad: String) -> void:
	var s: Vector2 = global_position - dunya.cam
	if s.x > -genis and s.x < Dunya.VIEW.x + 16 and s.y > -32 and s.y < Dunya.VIEW.y + 32:
		dunya.ses(ad)


## Bir oyuncu şu an bu platformun üstünde mi duruyor?
func oyuncu_ustunde() -> bool:
	for o in dunya.oyuncular:
		if o.canli() and o.is_on_floor() and o.get_last_slide_collision() \
				and o.get_last_slide_collision().get_collider() == self:
			return true
	return false


## Asansör / kayan platform motor sesi: yalnız üstünde oyuncu varken
## (boş platformlar ekranda gidip gelirken sürekli motor sesi gelmesin).
func motor_sesi(ad: String) -> void:
	if oyuncu_ustunde():
		ses(ad)
