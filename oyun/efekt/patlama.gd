## v5 motoru: patlama kareleri (eski oyunun dikenli / yuvarlak patlaması),
## HD-2D'de ışık parlaması ve kor; `kucuk`: merminin çarptığı yerdeki kıvılcım.
class_name Patlama
extends Node2D

const DIKENLI := [0x02, 0x0f, 0x10, 0x11]
const YUVARLAK := [0x12, 0x13, 0x14]

var buyuk := false
var kucuk := false
var _sprite: Sprite2D
var _t := 0
var _k := false       # v5.42: kullanıcının küçük patlaması (patlama_k_0..7), eski dikenli dizinin yerine
var arac := false       # v5.54: büyük patlama: araç / taret / robot (fx_bpat), patronlar patlama_b
var _fx := ""         # v5.54: kullanıcının yeni patlama sayfası: "fx_kpat" (küçük) / "fx_bpat" (büyük)
var _b := false       # v5.39: kullanıcının 16 karelik büyük patlaması (patlama_b_0..15)

## v5.39: büyük patlama süreleri (fizik karesi): ateş topu (0-7) 2'şer, duman (8-15) 3'er kare
## = 40 kare; son 4 karede duman yarı saydam söner.
const B_KARE := 16
const B_SURE := [2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3]
## v5.54: yeni sayfa: küçük 7 kare (20 fizik karesi, eskisiyle aynı süre), büyük 11 kare (30 fizik karesi).
## Parlak çekirdek kareleri (küçük 1-3, büyük 0-3) Erisim kademesi NORMAL değilse _s (kısık) sürümüyle çizilir.
const FX_SURE := {
	"fx_kpat": [2, 2, 2, 3, 3, 4, 4],
	"fx_bpat": [2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3],
}
## v5.42: küçük patlama (8 kare), toplam 20 fizik karesi (eski 4 kare x 5)
const K_KARE := 8
const K_SURE := [2, 2, 2, 2, 3, 3, 3, 3]


func _draw() -> void:
	if not buyuk or _t >= 16 or Erisim.sakin() or Erisim.yumusak():
		return
	for i in range(4):
		draw_circle(Vector2.ZERO, 16+i*7+_t, Color(1,0.56,0.18,0.065*(1.0-_t/16.0)))


func _ready() -> void:
	_sprite = Sprites.make_sprite()
	add_child(_sprite)
	if kucuk:
		return
	if not buyuk and Sprites.has("fx_kpat_0"):
		_fx = "fx_kpat"
	elif buyuk and arac and Sprites.has("fx_bpat_0"):
		_fx = "fx_bpat"
	_k = _fx == "" and not buyuk and Sprites.has("patlama_k_0")
	if _k:
		_t = 0
	_b = _fx == "" and buyuk and Sprites.has("patlama_b_0")
	if _b:
		_t = _baslangic_t()
	HDIsik.parla(global_position, Color(1.0, 0.62, 0.28), 2.4 if buyuk else 1.4, 24 if buyuk else 14,
		1.7 if buyuk else 1.2)
	Parcacik.kor(global_position, 12 if buyuk else 5)
	if HDIsik.hd():
		Parcacik.kivilcim(global_position + Vector2(0, -6), Vector2.UP, 7, Color(1.0, 0.85, 0.5))
		Parcacik.duman(global_position + Vector2(0, -6), 1)


func _physics_process(_delta: float) -> void:
	_t += 1
	if buyuk and _t <= 16 and not Erisim.sakin() and not Erisim.yumusak():
		queue_redraw()
	if kucuk:
		if _t > 6:
			queue_free()
		else:
			Sprites.show(_sprite, "e_04_2")
		return
	if _fx != "":
		_fx_adim()
		return
	if _b:
		_b_adim()
		return
	if _k:
		_k_adim()
		return
	var dizi: Array = YUVARLAK if buyuk else DIKENLI
	var i := _t / 5
	if i >= dizi.size():
		queue_free()
		return
	Sprites.show(_sprite, Sprites.enemy_key(dizi[i], 2))


## v5.54: yeni sayfa patlaması. Işık hassasiyetinde (Erisim kademesi NORMAL değil) parlak kareler _s;
## yeni yanıp sönme yok (kare süreleri eski küçük patlamayla aynı toplam).
func _fx_adim() -> void:
	var sure: Array = FX_SURE[_fx]
	var t := _t - 1
	var i := 0
	while i < sure.size() and t >= sure[i]:
		t -= sure[i]
		i += 1
	if i >= sure.size():
		queue_free()
		return
	var k := "%s_%d" % [_fx, i]
	if Erisim.flas_kademe() != Erisim.FLAS_NORMAL and Sprites.has(k + "_s"):
		k += "_s"
	Sprites.show(_sprite, k)


## v5.42: küçük patlama: kare süreleri K_SURE, parlak çekirdek karelerde Erisim kademesi.
func _k_adim() -> void:
	var t := _t - 1
	var i := 0
	while i < K_KARE and t >= K_SURE[i]:
		t -= K_SURE[i]
		i += 1
	if i >= K_KARE:
		queue_free()
		return
	Sprites.show(_sprite, "patlama_k_%d" % i)
	_sprite.modulate = Erisim.kucuk_patlama_rengi(i)


## v5.39: ışığa duyarlılık: EKRAN FLAŞLARI KAPALI'da beyaz çekirdek kareleri atlanır.
func _baslangic_t() -> int:
	var t := 0
	for i in Erisim.patlama_ilk_kare():
		t += B_SURE[i]
	return t


func _b_adim() -> void:
	var t := _t - 1
	var i := 0
	while i < B_KARE and t >= B_SURE[i]:
		t -= B_SURE[i]
		i += 1
	if i >= B_KARE:
		queue_free()
		return
	Sprites.show(_sprite, "patlama_b_%d" % i)
	var renk := Erisim.patlama_kare_rengi(i)
	if i >= B_KARE - 4:
		renk.a = 0.9 - 0.18 * float(i - (B_KARE - 4))   # duman sönerken yarı saydam
	_sprite.modulate = renk
