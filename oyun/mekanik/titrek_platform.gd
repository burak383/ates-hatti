## Titrek platform: yan yana "titrek" karolardan bir sıra. Bir süre katı
## durur, uyarı olarak yanıp söner, sonra bir an kaybolur (içinden düşülür).
class_name TitrekPlatform
extends StaticBody2D

const DONGU := 260
const YOK := 70
const UYARI := 50

var dunya
var hucreler: Array = []          # Vector2i
var atlas := Vector2i.ZERO
var evre := 0
var _sekil: CollisionShape2D
var _kati := true


func kur(d, h: Array) -> void:
	dunya = d
	add_to_group("titrek")
	hucreler = h
	hucreler.sort_custom(func(a, b): return a.x < b.x)
	var bas: Vector2i = hucreler[0]
	atlas = dunya.tiles.get_cell_atlas_coords(bas)
	evre = (bas.x * 37 + bas.y * 11) % DONGU
	collision_layer = Katman.bit(Katman.PLATFORM)
	collision_mask = 0
	_sekil = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(hucreler.size() * 16, 6)
	_sekil.shape = r
	_sekil.position = Vector2(bas.x * 16 + hucreler.size() * 8, bas.y * 16 + FizikKurucu.YUZEY + 3)
	_sekil.one_way_collision = true
	_sekil.one_way_collision_margin = 4.0
	add_child(_sekil)


## Bu karede katı mı (test botunun hayaleti ileriyi böyle görür).
func kati_mi(kare: int) -> bool:
	return (kare + evre) % DONGU < DONGU - YOK


## Şimdiki duruma döndür (hayalet bir şeyi denedikten sonra).
func gercege_don() -> void:
	_sekil.disabled = not _kati


func _physics_process(_delta: float) -> void:
	var k: int = (dunya.frame + evre) % DONGU
	var kati := k < DONGU - YOK
	var gorunur := kati and not (k >= DONGU - YOK - UYARI and Erisim.bit(k, 2) == 1)
	if kati != _kati:
		_kati = kati
		_sekil.set_deferred("disabled", not kati)
	for c in hucreler:
		if gorunur:
			if dunya.tiles.get_cell_source_id(c) == -1:
				dunya.tiles.set_cell(c, 0, atlas)
		elif dunya.tiles.get_cell_source_id(c) != -1:
			dunya.tiles.erase_cell(c)
