## Builds the TileSet of every theme: res://assets/tiles.tres (gün batımı)
## res://assets/fabrika/tiles.tres, res://assets/magma/tiles.tres and
## res://assets/neon/tiles.tres from
## their tiles.png + tiles.json.
## Run after changing the tile art:
##   godot --headless --path . --script res://araclar/godot/karo_seti_yap.gd
extends SceneTree


const THEMES := ["res://assets", "res://assets/fabrika", "res://assets/demir", "res://assets/magma", "res://assets/neon",
	"res://assets/buzul", "res://assets/col", "res://assets/orman", "res://assets/tren", "res://assets/uzay",
	"res://assets/cekirdek", "res://assets/dusus", "res://assets/karantina", "res://assets/kanal",
	"res://assets/batik", "res://assets/magara", "res://assets/yaban", "res://assets/kalinti",
	"res://assets/asansor", "res://assets/anagemi", "res://assets/kalp"]


func _init() -> void:
	var ok := true
	for dir in THEMES:
		ok = _build(dir) and ok
	quit(0 if ok else 1)


func _build(dir: String) -> bool:
	var tex: Texture2D = load(dir.path_join("tiles.png"))
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("tiles.json")))
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_custom_data_layer(0)
	ts.set_custom_data_layer_name(0, "col")
	ts.set_custom_data_layer_type(0, TYPE_INT)
	ts.add_custom_data_layer(1)
	ts.set_custom_data_layer_name(1, "ad")
	ts.set_custom_data_layer_type(1, TYPE_STRING)
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(16, 16)
	ts.add_source(src, 0)
	for name in index:
		var t: Dictionary = index[name]
		var at := Vector2i(int(t.x), int(t.y))
		src.create_tile(at)
		var frames := int(t.frames)
		if frames > 1:
			src.set_tile_animation_columns(at, 0)
			src.set_tile_animation_frames_count(at, frames)
			src.set_tile_animation_speed(at, 6.0)
		var td := src.get_tile_data(at, 0)
		td.set_custom_data("col", int(t.col))
		td.set_custom_data("ad", name)
	var err := ResourceSaver.save(ts, dir.path_join("tiles.tres"))
	print(dir.path_join("tiles.tres"), " ", error_string(err), " ", index.size(), " tiles")
	return err == OK
