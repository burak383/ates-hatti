## Görsel katman. Tek malzeme aynı tipteki bütün karelerde paylaşılır.
## Parlama, gaz ve darbe maskesi gibi özel malzemelerin üstüne yazılmaz.
extends RefCounted

const HD := preload("res://oyun/dusman/kabuk.gdshader")
const BULASIK := preload("res://oyun/dusman/bulasik.gdshader")
static var depo := {}

static func malzeme(tip: int) -> ShaderMaterial:
	if not depo.has(tip):
		var m := ShaderMaterial.new()
		m.shader = HD
		for ad in ["organik","buyuk","ayrinti"]:
			var bit := 1 if ad == "organik" else (2 if ad == "buyuk" else 4)
			m.set_shader_parameter(ad,float(int((tip & bit) != 0)))
		depo[tip] = m
	return depo[tip]

static func uygula(n: Node, tip: int, bag: Callable) -> void:
	if tip >= 0:
		if not n.child_entered_tree.is_connected(bag):
			n.child_entered_tree.connect(bag)
	elif n.child_entered_tree.is_connected(bag):
		n.child_entered_tree.disconnect(bag)
	if n is Sprite2D or n is Polygon2D or n is CharacterBody2D or n is MeshInstance2D:
		var c := n as CanvasItem
		var eski := c.material as ShaderMaterial
		if c.material == null or c.material == PikselHD.malzeme or (eski != null and eski.shader == HD):
			c.material = malzeme(tip) if tip >= 0 else null
		elif eski != null and eski.shader == BULASIK:
			eski.set_shader_parameter("hd_kabuk",tip >= 0)
			eski.set_shader_parameter("ayrinti",float(int((tip & 4) != 0)))
	for cocuk in n.get_children():
		uygula(cocuk,tip,bag)
