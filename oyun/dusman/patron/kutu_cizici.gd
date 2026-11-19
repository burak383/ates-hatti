## v5.36: hata ayıklama (--kutu-goster): bir patronun isabet / tehlike kutularını ve namlu
## noktalarını ekrana çizer. Yeşil: mermi gövde kutusu, sarı: temas (tehlike) gövdesi,
## kırmızı: parça / silah kutuları, turuncu: saldırı kutuları, camgöbeği: namlu / el noktaları.
class_name PatronKutuCizici
extends Node2D

var patron: PatronTemel


func _init(p: PatronTemel = null) -> void:
	patron = p
	top_level = true
	z_index = 200


func _process(_d: float) -> void:
	queue_redraw()


func _draw() -> void:
	if patron == null or not is_instance_valid(patron):
		return
	var kutular: Array = patron.kutu_cizimi()
	for k in kutular:
		var r: Rect2 = k[0]
		draw_rect(r, k[1], false, 1.0)
	for n in patron.nokta_cizimi():
		var q: Vector2 = n
		draw_circle(q, 2.0, Color(0.2, 1.0, 1.0))
