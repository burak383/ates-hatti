## v3.0 (retro review G7): bridges and catwalks no longer float in the air -
## under each end of a bridge (and every few tiles along a long one) a post
## goes down to the ground below it, if there is ground within reach: wooden
## props in the forest and on the sunset hills, steel struts elsewhere.
## Decoration only, drawn behind the tiles.
class_name Destek
extends Node2D

const ARA := 6           # a post every this many tiles along a long bridge
const ERISIM := 9        # rows a post may go down

var level
var direkler := []       # [x, y top, y bottom]
var ahsap := false


func kur(lv) -> void:
	level = lv
	name = "Destek"
	ahsap = str(level.tema) in ["gunbatimi", "orman"]
	var tiles: TileMapLayer = level.tiles
	var kopru := {}
	for c in tiles.get_used_cells():
		var td := tiles.get_cell_tile_data(c)
		if td and str(td.get_custom_data("ad")).begins_with("kopru"):
			kopru[c] = true
	var bakildi := {}
	for c in kopru:
		if bakildi.has(c) or kopru.has(c - Vector2i(1, 0)):
			continue
		# a run of bridge tiles starting at c
		var son: Vector2i = c
		while kopru.has(son + Vector2i(1, 0)):
			son += Vector2i(1, 0)
			bakildi[son] = true
		var xs := [c.x]
		var x: int = c.x + ARA
		while x < son.x - 1:
			xs.append(x)
			x += ARA
		if son.x != c.x:
			xs.append(son.x)
		for tx in xs:
			var alt := _zemin(tx, c.y)
			if alt > 0:
				var px := float(tx * 16 + (3 if tx == c.x else (9 if tx == son.x else 7)))
				direkler.append([px, float(c.y * 16 + 6), float(alt)])


## The top of the ground under tile column tx below row y (0: none in reach).
func _zemin(tx: int, y: int) -> int:
	for yy in range(y + 1, mini(y + ERISIM, level.gh)):
		if level.col_at(tx * 16 + 8, yy * 16 + 8) != 0:
			return yy * 16 + 6
	return 0


func _draw() -> void:
	var koyu := Color(0.24, 0.15, 0.1) if ahsap else Color(0.12, 0.12, 0.16)
	var orta := Color(0.45, 0.3, 0.18) if ahsap else Color(0.3, 0.31, 0.38)
	var acik := Color(0.6, 0.42, 0.26) if ahsap else Color(0.5, 0.52, 0.6)
	for d in direkler:
		var x: float = d[0]
		var h: float = d[2] - d[1]
		if Ayar.evren == 64:
			if not ahsap:
				for y in range(int(d[1]) + 6, int(d[2]) - 4, 12):
					CizHD.levha(self, Rect2(x - 2.4, y - 0.6, 6.8, 2.0), acik, koyu, 0.6, koyu.darkened(0.5), 0.3)
			var k := koyu.darkened(0.45)
			draw_polygon(PackedVector2Array([Vector2(x - 1.2, d[1]), Vector2(x + 0.4, d[1]), Vector2(x + 3.2, d[1]), Vector2(x + 3.2, d[2]), Vector2(x + 0.4, d[2]), Vector2(x - 1.2, d[2])]),
				PackedColorArray([orta, acik.lightened(0.12), koyu, koyu, acik.lightened(0.12), orta]))
			for q in [x - 1.2, x + 3.2]:
				draw_line(Vector2(q, d[1]), Vector2(q, d[2]), k, 0.5, true)
			continue
		draw_rect(Rect2(x - 1, d[1], 4, h), koyu)
		draw_rect(Rect2(x, d[1], 2, h), orta)
		draw_rect(Rect2(x, d[1], 1, h), acik)
		if not ahsap:
			# cross braces every 12 px
			var y: float = d[1] + 6
			while y < d[2] - 4:
				draw_rect(Rect2(x - 2, y, 6, 1), koyu)
				y += 12
