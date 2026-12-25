## v5 motoru: bir patronun vurularak parçalanan silahı (eski PatronParca). A boss keeps its weapons
## in `parcalar`; the HUD draws one bar per weapon and the boss dies when the
## last one is destroyed. Shots that hit the weapon flash just that part;
## once destroyed it bursts into a few explosions and then keeps smoking,
## burning and sparking.
##
## The boss sets `position` (relative to itself) to the point the smoke
## should rise from every frame and calls tick().
class_name PatronParcasi
extends Node2D

var ad := ""
var hp := 1
var max_hp := 1
var flash := 0
var flash_ara := 0           # v5.32: parlamanın yeniden tetiklenmesine kalan kare (Isabet)
var t := 0
var _son := 0                # HD: patron öleli geçen kare; gövde yanıp erirken alev de söner
## 12.30: üçüncü seviye silah saniyede 80-140 can götürür, patronu birkaç saniyede bitirirdi. Parça oyuncu başına
## saniyede en çok 24 can kaybeder; birikmiş pay ilk atışları tam sayar.
const PAY := 10.0
const PAY_HIZI := 0.4
var _pay := PAY
var patlama_kalan := 0       # explosions still to come after destruction
var duman: Array = []        # [Sprite2D, world pos, velocity, life, max life]
var alev: Sprite2D
## Overlay that flashes only this part (a child of the boss, see parlat_*).
var parlama: Sprite2D
const PARLAMA_GOLGE:= preload("res://oyun/dusman/patron/parca_parlama.gdshader")


func _init(name := "", hit_points := 10) -> void:
	ad = name
	max_hp = maxi(1, hit_points)
	hp = max_hp


## Adds the part (and its flash overlay) to the boss.
func kur(boss: Node2D) -> void:
	boss.add_child(self)
	parlama = Sprite2D.new()
	parlama.centered = false
	parlama.visible = false
	var m:= ShaderMaterial.new()
	m.shader = PARLAMA_GOLGE
	parlama.material = m
	boss.add_child(parlama)
	alev = Sprites.make_sprite()
	add_child(alev)


func canli() -> bool:
	return hp > 0


## Takes damage; true when this hit destroyed it.
func vur(n := 1) -> bool:
	if hp <= 0:
		return false
	n = mini(n, ceili(_pay))
	_pay -= n
	hp -= mini(hp, n)
	if flash_ara <= 0:       # v5.32: arka arkaya vuruşlar tek parlamaya birleşir
		flash = 4
		flash_ara = Isabet.PARLA_ARA
	if hp == 0:
		patlama_kalan = 6
		t = 0
		return true
	return false


## Per frame: `origin` is the boss's world position, `level` spawns the
## explosions. Smoke drifts in the world, not with the boss.
func tick(dunya, origin: Vector2) -> void:
	t += 1
	_pay = minf(PAY, _pay + PAY_HIZI * dunya.oyuncular.size())
	if flash > 0:
		flash -= 1
	if flash_ara > 0:
		flash_ara -= 1
	var here := origin + position
	if get_parent().hp <= 0:
		_son += 1
	if _son > 85:
		alev.hide()
	elif not canli():
		if patlama_kalan > 0 and t % 5 == 1:
			patlama_kalan -= 1
			dunya.patlama(here + Vector2(Parcacik.rng.randi_range(-8, 8), Parcacik.rng.randi_range(-8, 6)), patlama_kalan % 3 == 0)
		if t % 6 == 0 and duman.size() < 14:
			var s := Sprites.make_sprite()
			add_child(s)
			duman.append([s, here + Vector2(Parcacik.rng.randf_range(-3, 3), -2), Vector2(Parcacik.rng.randf_range(-0.15, 0.15), -0.45), 0, 54])
		# a small fire in the wreck, now and then a spark burst
		Sprites.show(alev, "alev_%d" % ((t / 4) % 3))
		alev.position = Vector2(-1, 2)
		if t > 40 and Parcacik.rng.randi() % 110 == 0:
			dunya.patlama(here + Vector2(Parcacik.rng.randi_range(-6, 6), Parcacik.rng.randi_range(-6, 4)))
	for i in range(duman.size() - 1, -1, -1):
		var d: Array = duman[i]
		d[3] += 1
		if d[3] >= d[4]:
			d[0].queue_free()
			duman.remove_at(i)
			continue
		d[2].x += Parcacik.rng.randf_range(-0.03, 0.03)
		d[1] += d[2]
		var k: float = float(d[3]) / d[4]
		Sprites.show(d[0], "duman_%d" % mini(3, int(k * 5.0)))
		d[0].position = (d[1] - here).floor()
		d[0].modulate = Color(1, 1, 1, 0.85 * (1.0 - k * k))


func gizle_parlama() -> void:
	if parlama:
		parlama.visible = false


## Flash over an atlas frame (Sprites): `key` is the frame, drawn with its
## origin at `at` (relative to the boss), `r` the part's box relative to
## that origin.
func parlat_atlas(key: String, r: Rect2, at := Vector2.ZERO) -> void:
	if flash <= 0 or not canli():
		parlama.visible = false
		return
	var hd := Sprites.hd16_bolge(key, r)
	if not hd.is_empty():
		var olcek: float = hd[2]
		parlama.texture = hd[0]
		parlama.region_enabled = true
		parlama.region_rect = hd[1]
		parlama.offset = hd[4] / olcek
		parlama.position = at
		parlama.scale = Vector2.ONE * olcek
		parlama.rotation = hd[3]
		parlama.flip_h = false
		parlama.flip_v = false
		parlama.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var kg := Isabet.kaplama_gucu(flash)
		parlama.modulate = Color(kg, kg, kg)
		parlama.visible = true
		return
	var o = Sprites.index.get(key)
	# v5.12: atlas karesinin yerine ayrı bir resim varsa onun üstünde parla
	var u = Sprites.ust.get(key)
	if u != null:
		var t: Texture2D = u[0]
		o = [0, 0, t.get_width(), t.get_height(), u[1], u[2]]
	if o == null:
		parlama.visible = false
		return
	var i := r.intersection(Rect2(-o[4], -o[5], o[2], o[3]))
	if i.size.x <= 0 or i.size.y <= 0:
		parlama.visible = false
		return
	parlama.texture = Sprites.atlas if u == null else u[0]
	parlama.region_enabled = true
	parlama.region_rect = Rect2(o[0] + o[4] + i.position.x, o[1] + o[5] + i.position.y, i.size.x, i.size.y)
	parlama.offset = i.position
	parlama.flip_h = false
	parlama.scale = Vector2.ONE
	parlama.rotation = 0.0
	parlama.position = at
	var kg := Isabet.kaplama_gucu(flash)
	parlama.modulate = Color(kg, kg, kg)
	parlama.visible = true


## Flash over a Serit (CraftPix strip): `r` is the part's box in the frame,
## counted in the original right-facing picture.
func parlat_serit(serit: Serit, r: Rect2) -> void:
	# v5.31: iskeletli görünümde parlama bükülmüş örgünün üstünde çizilir
	if serit is IskeletSerit:
		parlama.visible = false
		(serit as IskeletSerit).parlat_bolge(self, r, Isabet.kaplama_gucu(flash) if flash > 0 and canli() else 0.0)
		return
	if flash <= 0 or not canli() or serit.texture == null or not serit.visible:
		parlama.visible = false
		return
	var k := float(serit.hd)
	parlama.texture = serit.texture
	parlama.region_enabled = true
	parlama.region_rect = Rect2((serit.frame * serit.kare + r.position.x) * k, r.position.y * k, r.size.x * k, r.size.y * k)
	parlama.flip_h = serit.sola
	parlama.scale = serit.scale
	var ox := serit.capa.x + 1 - r.position.x - r.size.x if serit.sola else -serit.capa.x + r.position.x
	parlama.offset = Vector2(ox, -serit.capa.y + r.position.y) * k
	parlama.position = serit.position
	var kg := Isabet.kaplama_gucu(flash)
	parlama.modulate = Color(kg, kg, kg)
	parlama.visible = true
