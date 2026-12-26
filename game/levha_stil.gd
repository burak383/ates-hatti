## Ana menünün çizilmiş levhalarını düğme ve panel zemini yapar (ağ ekranları). Levha adları: BaslikEkrani.Cizim.LEVHA.
class_name LevhaStil
extends StyleBox

const OLCEK := 858.0 / 426.0      # ağ ekranı birimi / oyun birimi
var ad: String
var renk: Color


static func yap(levha: String, r := Color.WHITE) -> LevhaStil:
	var s := LevhaStil.new()
	s.ad = levha
	s.renk = r
	s.content_margin_left = 12
	s.content_margin_right = 12
	return s


func _draw(ci: RID, r: Rect2) -> void:
	var s := BaslikEkrani.Cizim.stil(ad)
	s.modulate_color = renk
	var k := OLCEK / BaslikEkrani.Cizim.PX
	RenderingServer.canvas_item_add_set_transform(ci, Transform2D(0.0, Vector2.ONE * k, 0.0, r.position))
	s.draw(ci, Rect2(Vector2.ZERO, r.size / k))
	RenderingServer.canvas_item_add_set_transform(ci, Transform2D())
