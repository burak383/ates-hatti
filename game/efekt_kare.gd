## v5.42: kullanıcının efekt sayfasından kare dizisi oynatan tek seferlik sprite (isabet kıvılcımı,
## duman puf'u, kalkan baloncuğu patlaması). Dizi: <önek>_0 .. <önek>_<adet-1>, her kare `sure`
## fizik karesi. Aynı anda en çok EN_COK tanesi yaşar (makineli ateşte sprite sayısı sınırlı);
## `araligi` ile aynı önekten arka arkaya doğuş seyreltilir. `flas` true ise saydamlık EKRAN
## FLAŞLARI kademesine uyar (Erisim.isabet_carpan): KAPALI'da çok sönük. v5.54: `ekle` toplamalı karışım,
## `yansit` yatay ayna; parlak karelerin _s sürümü Erisim kademesi NORMAL değilken seçilir.
class_name EfektKare
extends Sprite2D

const EN_COK := 18

static var canli := 0
static var _son := {}      # önek -> son doğuş fizik karesi

var onek := ""
var adet := 1
var sure := 2
var _t := 0
var _alfa := 1.0


## Efekti `ebeveyn` altında `p` noktasında başlatır. Seyreltme / tavan yüzünden doğmazsa null.
static func oynat(ebeveyn: Node, p: Vector2, on: String, n: int, kare_suresi: int, araligi := 0,
		flas := false, renk := Color.WHITE, olcek := 1.0, ekle := false, yansit := false) -> EfektKare:
	if ebeveyn == null or not Sprites.has(on + "_0") or canli >= EN_COK:
		return null
	var f := Engine.get_physics_frames()
	if araligi > 0 and f - int(_son.get(on, -1000)) < araligi:
		return null
	_son[on] = f
	var e := EfektKare.new()
	e.onek = on
	e.adet = n
	e.sure = kare_suresi
	e.position = p
	e.centered = false
	e.scale = Vector2(olcek, olcek)
	e._alfa = renk.a
	if flas:
		e._alfa *= lerpf(0.4, 1.0, clampf(Erisim.isabet_carpan(), 0.0, 1.0))
	e.modulate = Color(renk.r, renk.g, renk.b, e._alfa)
	if ekle:
		e.material = HDIsik.toplama()    # v5.54: toplamalı (mavi / turuncu kıvılcım): kor korunur
	e.scale.x = -olcek if yansit else olcek
	canli += 1
	ebeveyn.add_child(e)
	e._goster()
	return e


func _exit_tree() -> void:
	canli = maxi(0, canli - 1)


func _goster() -> void:
	var k := "%s_%d" % [onek, mini(_t / sure, adet - 1)]
	# v5.54: ışık hassasiyetinde parlak beyaz çekirdekli karelerin kısık (_s) sürümü varsa o kullanılır
	if Erisim.flas_kademe() != Erisim.FLAS_NORMAL and Sprites.has(k + "_s"):
		k += "_s"
	Sprites.show(self, k)


func _physics_process(_delta: float) -> void:
	_t += 1
	if _t / sure >= adet:
		queue_free()
		return
	_goster()
