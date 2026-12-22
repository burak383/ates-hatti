## v5.35: boş kovanlar. Fişek kullanan silahlar (tüfek, makineli, yayılım) her
## atışta bir kovan fırlatır: küçük pirinç (yayılımda kırmızı gövdeli) piksel,
## yay çizerek uçar, dönerek düşer, yerde 1-2 kez seker, tıngırdar (çok kısık,
## seyrek, her seferinde başka perdeyle) ve yaklaşık 1 sn sonra sönüp biter.
## Bölüm başına tek düğüm ("Kovan", Dunya.efektler'in çocuğu), havuz EN_FAZLA
## kovandır: dolunca en eskisi yeniden kullanılır. Parçacık sayacından ayrıdır.
## Roket / alev / lazer / şimşek / bomba kovan atmaz (Tabanca.KOVANLI).
class_name Kovan
extends Node2D

const EN_FAZLA := 24
const YERCEKIMI := 520.0
const YER := Vector2(0, 6)         # çizilen zemin karo tepesinin 6 piksel altındadır
const OMUR := 1.0                  # s
const SONME := 0.3                 # s: ömrün son kısmında saydamlaşır
const SEKME_SAYISI := 2
const SES_ARASI := 0.12            # s: iki tıngırtı arası en az
const PIRINC := Color("e8b840")
const PIRINC_KOYU := Color("a87420")
const KIRMIZI := Color("c03a2b")

var _havuz: Array = []             # [konum, hız, açı, dönme, ömür, sekiş, kısa mı (yayılım)]
var _dunya
var _rng := RandomNumberGenerator.new()
var _ses_son := -1.0
var _t := 0.0


## `d` Dunya, `p` kovanın çıktığı yer (dünya), `yon` oyuncunun baktığı yön (+1 sağ, -1 sol),
## `kimlik` silah kimliği (yayılım daha büyük, kırmızı gövdeli).
static func at(d, p: Vector2, yon: float, kimlik: String) -> void:
	if d == null or not is_instance_valid(d) or d.efektler == null:
		return
	var n: Kovan = d.efektler.get_node_or_null("Kovan")
	if n == null:
		n = Kovan.new()
		n.name = "Kovan"
		n._dunya = d
		d.efektler.add_child(n)
	n._ekle(p, yon, kimlik == "yayilim")


func sayi() -> int:
	return _havuz.size()


func _ekle(p: Vector2, yon: float, pompali: bool) -> void:
	var hiz := Vector2(-yon * _rng.randf_range(18.0, 58.0), -_rng.randf_range(70.0, 125.0))
	var kayit := [p, hiz, _rng.randf() * TAU, _rng.randf_range(-22.0, 22.0), OMUR, 0, pompali]
	if _havuz.size() >= EN_FAZLA:
		_havuz.remove_at(0)       # havuz dolu: en eski kovan söner
	_havuz.append(kayit)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _havuz.is_empty():
		return
	_t += delta
	var fz = _dunya.fizik if _dunya != null else null
	for i in range(_havuz.size() - 1, -1, -1):
		var k: Array = _havuz[i]
		k[4] -= delta
		if k[4] <= 0.0 or (_dunya != null and not _dunya.ekranda(k[0], 8.0)):
			_havuz.remove_at(i)
			continue
		var hiz: Vector2 = k[1]
		if hiz == Vector2.ZERO and k[3] == 0.0:
			continue                 # yerde duruyor
		hiz.y += YERCEKIMI * delta
		var p: Vector2 = k[0] + hiz * delta
		k[2] += float(k[3]) * delta
		if fz != null:
			if fz.kod_px(p - YER) == 4:
				_havuz.remove_at(i)          # suya / lava düştü: kaybolur
				continue
			if hiz.y > 0.0:
				var ic := 0
				while _zemin(fz.kod_px(p - YER)) and ic < 4:
					p.y -= 1.0               # zemine biraz gömüldüyse yüzeye çıkar
					ic += 1
				if ic > 0 or _zemin(fz.kod_px(p - YER + Vector2(0, 1))):
					p.y = floorf(p.y)
					if int(k[5]) < SEKME_SAYISI:
						k[5] += 1
						hiz.y = -hiz.y * 0.42
						hiz.x *= 0.6
						k[3] = float(k[3]) * 0.5
						_tingirti(int(k[5]))
					else:
						k[2] = 0.0 if hiz.x >= 0.0 else PI     # yerde yatay yatar
						hiz = Vector2.ZERO
						k[3] = 0.0
		k[0] = p
		k[1] = hiz
	queue_redraw()


func _zemin(kod: int) -> bool:
	return kod == 1 or kod == 2 or kod == 3 or kod >= 6


## Zeminle her temas tıngırdamaz: ilk sekmede %55, ikincide %30 ihtimal, en çok
## SES_ARASI'nda bir (art arda atışta yığılmasın).
func _tingirti(sekis: int) -> void:
	if _t - _ses_son < SES_ARASI:
		return
	if _rng.randf() > (0.55 if sekis == 1 else 0.3):
		return
	_ses_son = _t
	Ses.play("kovan")


func _draw() -> void:
	for k in _havuz:
		var a: float = clampf(float(k[4]) / SONME, 0.0, 1.0)
		var yon := Vector2.from_angle(float(k[2]))
		var p: Vector2 = (k[0] as Vector2).floor()
		var gri := Color(1, 1, 1, a)
		if Ayar.evren == 64:
			var q: Vector2 = k[0]
			var u := yon * (1.7 if bool(k[6]) else 1.4)
			draw_line(q - u, q + u, (KIRMIZI if bool(k[6]) else PIRINC_KOYU) * gri, 1.3, true)
			draw_line(q - u, q - u * 0.35, PIRINC * gri, 1.3, true)
			draw_line(q - u + u.orthogonal() * 0.2, q + u * 0.7 + u.orthogonal() * 0.2, Color(1, 0.95, 0.75, a * 0.7), 0.4, true)
			continue
		var ucu := (yon).round()
		if ucu == Vector2.ZERO:
			ucu = Vector2.RIGHT
		if bool(k[6]):
			# yayılım: kırmızı gövde, pirinç dip
			draw_rect(Rect2(p, Vector2.ONE), KIRMIZI * gri)
			draw_rect(Rect2(p + ucu, Vector2.ONE), KIRMIZI * gri)
			draw_rect(Rect2(p - ucu, Vector2.ONE), PIRINC * gri)
		else:
			draw_rect(Rect2(p, Vector2.ONE), PIRINC * gri)
			draw_rect(Rect2(p + ucu, Vector2.ONE), PIRINC_KOYU * gri)
