## 12.39: kahramanların eşya resimleri (taret, enerji kılıcı, silah simgeleri): assets/hd/kahraman/parca.png ve parca.json
## (ad -> [x, y, en, boy, çapa x, çapa y, birim]).
class_name KahramanParca
extends RefCounted

static var YER: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/hd/kahraman/parca.json"))
static var _resim: Texture2D


## Resmi bir düğümün üstüne çizer.
static func ciz(ci: CanvasItem, ad: String, t: Transform2D) -> void:
	if not _resim:
		_resim = load("res://assets/hd/kahraman/parca.png")
	var y: Array = YER[ad]
	var k: float = 1.0 / y[6]
	ci.draw_set_transform_matrix(t)
	ci.draw_texture_rect_region(_resim, Rect2(-y[4] * k, -y[5] * k, y[2] * k, y[3] * k), Rect2(y[0], y[1], y[2], y[3]))
	ci.draw_set_transform(Vector2.ZERO)
