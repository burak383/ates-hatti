## 13.9: geniş ekranda oyun alanının (426 birim) kenarında biten merminin görüntüsü: resmin kenarına kadar
## sönerek uçar. Yalnız çizimdir, çarpmaz.
class_name Kacan
extends Node2D

var _hiz: Vector2


static func birak(mermi: Node2D, hiz: Vector2, gorsel: Node2D) -> void:
	if Ekran.en == Ekran.OYUN.x or gorsel == null or not gorsel.visible:
		return
	var k := Kacan.new()
	k._hiz = hiz
	mermi.dunya.efektler.add_child(k)
	k.global_transform = mermi.global_transform
	k.reset_physics_interpolation()
	gorsel.reparent(k, false)
	var t := k.create_tween()
	t.tween_property(k, "modulate:a", 0.0, 48.0 / maxf(hiz.length(), 100.0))
	t.tween_callback(k.queue_free)


func _physics_process(delta: float) -> void:
	position += _hiz * delta
