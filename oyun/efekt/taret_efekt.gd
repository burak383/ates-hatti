## v5.39: taretlerin ortak canlandırma yardımcıları (taret.gd, yumurta_taret.gd; lazer_taret.gd
## kendi katmanlı sürümünü kullanır ama aynı kuralları izler):
##   alev()      namlu ucunda kısa yıldız alevi (NamluAlevi.dusman, HD ışığı Erisim'e uyar)
##   tepme()     atıştan beri geçen kareye göre yaylı geri tepme (piksel, 0..~2)
##   nabiz()     canı <= %40 iken gövde rengini kızıl nabızla çalan renk (`renk` alanına yazılır)
##   parcala()   ölümde metal parçalar yay çizip düşer (kan yok), duman_tuttur() kararmış gövde tüter
## ERİŞİM: nabız en çok 1,5 Hz (YUMUŞAK ~0,6 Hz), FLAŞ KAPALI'da sabit hafif ton.
class_name TaretEfekt
extends RefCounted

const KAN := 0.4         # bu orandan düşük canda nabız başlar


static func alev(dunya, namlu: Vector2, yon: Vector2, renk := Color(1.0, 0.8, 0.4)) -> void:
	NamluAlevi.dusman(dunya, namlu, yon.angle(), renk, 1.0)


## Atıştan `t` kare sonra geri tepme (piksel): hemen en çok, yaylı sönüm.
static func tepme(t: int, genlik := 2.0) -> float:
	if t < 0 or t > 30:
		return 0.0
	var f := float(t)
	return genlik * exp(-f / 5.0) * cos(f * 0.3)


## Düşük canda gövde rengi (Dusman.renk). Can yüksekse beyaz.
static func nabiz(dunya, can: Can) -> Color:
	if can.oran() > KAN or can.olu:
		return Color.WHITE
	if Erisim.flas_kademe() == Erisim.FLAS_KAPALI:
		return Color(1.0, 0.82, 0.78)                 # sabit hafif kızıl ton
	var donem := 96.0 if Erisim.yumusak() else 40.0
	var a := 0.5 + 0.5 * sin(float(dunya.frame) * TAU / donem)
	return Color.WHITE.lerp(Color(1.0, 0.58, 0.52), a * (0.4 + 0.6 * Erisim.flas_carpan()))


static func parcala(dunya, p: Vector2, yon: Vector2, n := 12) -> void:
	if Parcacik.aktif != null:
		Parcacik.parca(p, yon, n, Parcacik.PALET_SICAK, 1.2)
		Parcacik.kor(p, 5, Color(1.0, 0.45, 0.15))
		Parcacik.kivilcim(p, yon, 6, Color(1.0, 0.85, 0.5))
	else:
		for i in 3:
			dunya.kivilcim(p + Vector2(Parcacik.rng.randf_range(-9, 9), Parcacik.rng.randf_range(-12, 6)))


## `ana`nin üstünde birkaç saniye süren duman (kararmış gövde tüter).
static func duman_tuttur(ana: Node2D, ofset: Vector2, kare := 200) -> void:
	var d := Tutsun.new()
	d.ofset = ofset
	d.kare = kare
	ana.add_child(d)


class Tutsun:
	extends Node
	var ofset := Vector2.ZERO
	var kare := 200
	var _t := 0

	func _physics_process(_delta: float) -> void:
		_t += 1
		if _t % 14 == 0:
			var ana: Node2D = get_parent()
			Parcacik.duman(ana.global_position + ofset, 1)
		if _t >= kare:
			queue_free()
