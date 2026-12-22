## v5 motoru: patlama kareleri (eski oyunun dikenli / yuvarlak patlaması),
## HD-2D'de ışık parlaması ve kor; `kucuk`: merminin çarptığı yerdeki kıvılcım.
class_name Patlama
extends Node2D

var _hd06 := false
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
	if _hd06:
		_dalga()
		return
	if not buyuk or _t >= 16 or Erisim.sakin() or Erisim.yumusak():
		return
	for i in range(4):
		draw_circle(Vector2.ZERO, 16+i*7+_t, Color(1,0.56,0.18,0.065*(1.0-_t/16.0)))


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
	_sprite = Sprites.make_sprite()
	add_child(_sprite)
	if Ayar.evren == 64:
		_evren_ayarla(true)
		_hd_adim()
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
	if _b and not _hd06:
		_t = _baslangic_t()
	HDIsik.parla(global_position, Color(1.0, 0.62, 0.28), 2.4 if buyuk else 1.4, 24 if buyuk else 14,
		1.7 if buyuk else 1.2)
	Parcacik.kor(global_position, 12 if buyuk else 5)
	if HDIsik.hd():
		Parcacik.kivilcim(global_position + Vector2(0, -6), Vector2.UP, 7, Color(1.0, 0.85, 0.5))
		Parcacik.duman(global_position + Vector2(0, -6), 1)


func _evren_ayarla(hd: bool) -> void:
	_hd06 = hd
	queue_redraw()
	_sprite.centered = hd
	_sprite.offset = Vector2.ZERO
	_sprite.position = Vector2.ZERO
	_sprite.scale = Vector2.ONE
	_sprite.modulate = Color.WHITE
	_sprite.material = null
	_sprite.texture = _atlas06() if hd else Sprites.atlas
	_sprite.region_enabled = true
	_sprite.region_filter_clip_enabled = hd
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if hd else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	_sprite.show()

func _physics_process(_delta: float) -> void:
	if _hd06 != (Ayar.evren == 64):
		_evren_ayarla(Ayar.evren == 64)
	_t += 1
	if (_hd06 and not kucuk) or (buyuk and _t <= 16):
		queue_redraw()
	if _hd06:
		_hd_adim()
		return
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
