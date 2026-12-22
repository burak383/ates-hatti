## v12.20: HD görünümde (Ayar.evren 64) malzemesi olmayan bütün 2B düğümlere piksel_hd.gdshader verir.
## Gölgelendirici yalnız büyütülmüş piksel dokularda çalışır; HD doku, yazı ve düz renkler aynen kalır.
## Diğer görünümlerde malzeme geri alınır. Özel malzemeler (gaz, parlama, su) kendi dosyalarında piksel_hd çağırır.
extends Node

var malzeme := ShaderMaterial.new()
var karo := ShaderMaterial.new()
var topla := ShaderMaterial.new()
var _evren := -1
var _hafif := false
var _bekleyen: Array[CanvasItem] = []


func _init() -> void:
	malzeme.shader = preload("res://game/piksel_hd.gdshader")
	karo.shader = malzeme.shader
	karo.set_shader_parameter("karo", 16)
	topla.shader = preload("res://game/piksel_hd_topla.gdshader")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	get_tree().node_added.connect(_eklendi)
	_tara(get_tree().root)


func _eklendi(n: Node) -> void:
	if n is CanvasItem and _uygun(n):
		_bekleyen.append(n)


func _uygun(n: Node) -> bool:
	return n is Sprite2D or n is TileMapLayer or n is TextureRect or n is NinePatchRect or n is Polygon2D or n is AnimatedSprite2D \
			or (n.get_script() != null and n.has_method("_draw"))


func _tara(n: Node) -> void:
	_eklendi(n)
	for c in n.get_children():
		_tara(c)


func _process(_delta: float) -> void:
	var hafif: bool = Ayar.etkin_kalite() == 0
	if hafif != _hafif:
		_hafif = hafif
		for m in [malzeme, karo, topla]:
			m.set_shader_parameter("ph_hafif", hafif)
	if _evren != Ayar.evren:
		_evren = Ayar.evren
		_bekleyen.clear()
		_tara(get_tree().root)
	if _bekleyen.is_empty():
		return
	for n in _bekleyen:
		if is_instance_valid(n):
			_ver(n)
	_bekleyen.clear()


func _ver(n: CanvasItem) -> void:
	var bizim := n.material == malzeme or n.material == karo
	if _evren != 64:
		if bizim:
			n.material = null
	elif n.texture_filter in [CanvasItem.TEXTURE_FILTER_LINEAR, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS]:
		return
	elif n is Sprite2D and n.material is CanvasItemMaterial and n.material.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD:
		n.material = topla
	elif n.material == null and not n.use_parent_material:
		n.material = karo if n is TileMapLayer else malzeme
