## Test bot (v1.9.3): the level as a map of places to stand and the moves
## between them, worked out with BotFizik (the copy of the player's
## movement), and the shortest way to the end of the level (A*).
##
## A place ("düğüm") is a tile the player can stand on, keyed by its column
## and the row under the feet. Moves ("kenar") from it:
##   yuru  walk to the next tile left or right
##   dus   walk off a ledge (keeping on, or turning back in the air)
##   zipla jump: straight, sideways, turning late or back, with an air dash
##   in    drop through a floating platform (down + jump)
## Moves are only worked out for the places the search reaches, once each.
class_name BotHarita
extends RefCounted

const A := Player.A
const DOWN := Player.DOWN
const LEFT := Player.LEFT
const RIGHT := Player.RIGHT
const DASH := Player.DASH
const SUTUN := 4096

var lv
var dugumler := {}        # key -> {"x", "y", "kenar": Array or null}
var ceza := {}            # "from>to" -> extra cost (moves that failed when tried)
var hedef_x := 0.0
var yasak: Array = []     # [floor, floor]: moves between these two are not used (Denetci)
var sim_sayisi := 0       # simulations run (for the report)
var _titrek_hucre: Array = []


func _init(level) -> void:
	lv = level
	for t in level.titrek:
		for c in t.cells:
			_titrek_hucre.append(c)


static func anahtar(px: float, py: float) -> int:
	return floori((py + Player.LANDING_TEST) / 16.0) * SUTUN + floori(px / 16.0)


static func sutun(k: int) -> int:
	return k % SUTUN


static func satir(k: int) -> int:
	return k / SUTUN


## The place under a standing point; made on first use.
func dugum(px: float, py: float) -> int:
	var k := anahtar(px, py)
	if not dugumler.has(k):
		# the middle of the tile, standing (slopes change the height)
		var cx := sutun(k) * 16 + 8.0
		var f := BotFizik.new().kur(lv, cx, py)
		f.adim(0)
		if f.js == 0 and f.olum == "" and anahtar(f.x, f.y) == k:
			dugumler[k] = {"x": f.x, "y": f.y, "kenar": null}
		else:
			dugumler[k] = {"x": px, "y": py, "kenar": null}
	return k


func _fz(px: float, py: float) -> BotFizik:
	var f := BotFizik.new().kur(lv, px, py)
	f.adim(0)   # settle: lands, finds its surface
	return f


# ---------------------------------------------------------------- moves --

## Moves from a place: [{"to", "tip", "kalkis", "plan", "hava", "yon", "kare",
## "maliyet", "inis"}]
func kenarlar(k: int) -> Array:
	var d: Dictionary = dugumler[k]
	if d.kenar != null:
		return d.kenar
	var eski := _titrek_kati()
	var out := {}
	var kalkislar := [[d.x, d.y]]
	for yon in [RIGHT, LEFT]:
		_yuru(k, d, yon, out, kalkislar)
	var f0 := _fz(d.x, d.y)
	var ilginc := _ilginc(d)
	for i in kalkislar.size():
		var t: Array = kalkislar[i]
		# from the middle of the floor jumps only matter with something above
		if i == 0 and not ilginc and f0.surface != 4:
			continue
		for plan in _ziplama_planlari(i > 0):
			var f := _fz(t[0], t[1])
			if f.js != 0:
				break
			sim_sayisi += 1
			var n := f.oyna(plan, 220)
			if n < 0:
				continue
			_ekle(out, k, {"tip": "zipla", "kalkis": t[0], "plan": plan, "kare": n + absf(t[0] - d.x),
				"atil": _atilli(plan)}, f)
	if f0.surface == 1:
		for hava in [[], [[6, RIGHT]], [[6, LEFT]]]:
			var plan: Array = [[0, DOWN | A], [1, 0]]
			for h in hava:
				plan.append(h)
			var f := _fz(d.x, d.y)
			sim_sayisi += 1
			var n := f.oyna(plan, 220)
			if n >= 0:
				_ekle(out, k, {"tip": "in", "kalkis": d.x, "plan": plan, "kare": n, "atil": false}, f)
	if not lv.tirmanma.is_empty():
		_merdiven_kenarlari(k, out)
	_titrek_geri(eski)
	d.kenar = out.values()
	return d.kenar


## v3.6: up a ladder / rope from its foot to the floor at its top, and down
## from that floor to its foot ("tirman": hold up or down until there).
func _merdiven_kenarlari(k: int, out: Dictionary) -> void:
	var cx := sutun(k)
	var r := satir(k)
	var px := cx * 16 + 8.0
	if lv.tirmanma.has(Vector2i(cx, r - 1)):
		var y := r - 1
		while lv.tirmanma.has(Vector2i(cx, y - 1)):
			y -= 1
		var ust := y - 1
		var c: int = lv.col_at(px, ust * 16 + 8)
		if c != 0 and c != 4:
			_merdiven_ekle(k, out, px, ust, Player.UP, r - ust)
	if lv.tirmanma.has(Vector2i(cx, r + 1)):
		var y := r + 1
		while lv.tirmanma.has(Vector2i(cx, y + 1)):
			y += 1
		var c: int = lv.col_at(px, (y + 1) * 16 + 8)
		if c != 0 and c != 4:
			_merdiven_ekle(k, out, px, y + 1, Player.DOWN, y + 1 - r)


func _merdiven_ekle(k: int, out: Dictionary, px: float, satir_: int, yon: int, boy: int) -> void:
	var to := dugum(px, satir_ * 16.0 + 9.0 - Player.LANDING_TEST)
	if to == k or not dugumler.has(to):
		return
	var e := {"tip": "tirman", "to": to, "kalkis": px, "yon": yon, "plan": [[0, yon]], "kare": boy * 16.0,
		"atil": false, "inis": Vector2(dugumler[to].x, dugumler[to].y), "maliyet": boy * 16.0 + 10.0}
	if not out.has(to) or out[to].maliyet > e.maliyet:
		out[to] = e


func _atilli(plan: Array) -> bool:
	for p in plan:
		if p[1] & DASH:
			return true
	return false


## Jump plans: [[frame, buttons held from then], ...]
func _ziplama_planlari(kenardan: bool) -> Array:
	var out := []
	for yon in [RIGHT, LEFT]:
		var ters := LEFT if yon == RIGHT else RIGHT
		out.append([[0, A | yon], [1, yon]])
		for g in [8, 18, 28]:
			out.append([[0, A], [1, 0], [g, yon]])
		for g in [12, 24]:
			out.append([[0, A | yon], [1, yon], [g, ters]])
		for g in ([10, 22] if kenardan else [22]):
			out.append([[0, A | yon], [1, yon], [g, yon | DASH], [g + 1, yon]])
	out.append([[0, A], [1, 0]])
	return out


## Walking one way from the middle of the place: to the next tile, or off
## the ledge (then in the air: keep on, or turn back). The last standing
## point before a ledge or a wall is also a good place to jump from.
func _yuru(k: int, d: Dictionary, yon: int, out: Dictionary, kalkislar: Array) -> void:
	var f := _fz(d.x, d.y)
	if f.js != 0:
		return
	var cx := sutun(k)
	var px := f.x
	var py := f.y
	var dur := 0
	for i in 48:
		f.adim(yon)
		if f.olum != "":
			return
		if f.js != 0:
			# off the ledge
			if floori(px / 16.0) == cx:
				kalkislar.append([px, py])
			var ters := LEFT if yon == RIGHT else RIGHT
			for hava in [[], [[6, ters]], [[16, ters]]]:
				var g := f.kopya()
				var plan: Array = [[0, yon]]
				for h in hava:
					plan.append(h)
				sim_sayisi += 1
				var n := g.oyna(plan, 220)
				if n >= 0:
					_ekle(out, k, {"tip": "dus", "kalkis": d.x, "yon": yon, "hava": hava, "kare": i + n,
						"atil": false}, g)
			return
		if absf(f.x - px) < 0.01:
			dur += 1
			if dur >= 2:
				# a wall: jump from right in front of it
				if floori(f.x / 16.0) == cx and absf(f.x - d.x) > 1.0:
					kalkislar.append([f.x, f.y])
				return
		else:
			dur = 0
		px = f.x
		py = f.y
		if floori(f.x / 16.0) != cx:
			var to := dugum(f.x, f.y)
			if to != k:
				out[to] = {"to": to, "tip": "yuru", "yon": yon, "kalkis": d.x, "kare": i + 1,
					"maliyet": float(i + 1), "inis": Vector2(f.x, f.y), "atil": false}
			return


func _ekle(out: Dictionary, k: int, e: Dictionary, f: BotFizik) -> void:
	var to := dugum(f.x, f.y)
	if to == k:
		return
	e["to"] = to
	e["inis"] = Vector2(f.x, f.y)
	# an air dash is the last resort (like for a player): only when it saves a lot
	e["maliyet"] = float(e.kare) + (45.0 if e.atil else 0.0) + 4.0
	if not out.has(to) or out[to].maliyet > e.maliyet:
		out[to] = e


## Anything to jump up onto, or a wall in the way, within reach?
func _ilginc(d: Dictionary) -> bool:
	var cx := floori(d.x / 16.0)
	var r := floori((d.y + Player.LANDING_TEST) / 16.0)
	for yy in range(r - 5, r):
		for xx in range(cx - 5, cx + 6):
			var c: int = lv.col_at(xx * 16 + 8, yy * 16 + 8)
			if c != 0:
				return true
	return false


## Flickering platforms count as solid while planning.
func _titrek_kati() -> Array:
	var eski := []
	for c in _titrek_hucre:
		var i: int = c.y * lv.gw + c.x
		eski.append(lv.grid[i])
		lv.grid[i] = 1
	return eski


func _titrek_geri(eski: Array) -> void:
	for j in _titrek_hucre.size():
		var c: Vector2i = _titrek_hucre[j]
		lv.grid[c.y * lv.gw + c.x] = eski[j]


# --------------------------------------------------------------- search --

func _h(k: int) -> float:
	return maxf(0.0, hedef_x - dugumler[k].x)


## The cheapest way from place `bas` to any place at or past hedef_x.
## Returns the moves in order ([] when there is none, or already there).
func yol(bas: int, en_cok := 40000) -> Array:
	if dugumler[bas].x >= hedef_x:
		return []
	var g := {bas: 0.0}
	var geldi := {}
	var heap: Array = [[_h(bas), bas]]
	var kapali := {}
	var n := 0
	while not heap.is_empty() and n < en_cok:
		var top: Array = _pop(heap)
		var k: int = top[1]
		if kapali.has(k):
			continue
		kapali[k] = true
		n += 1
		if dugumler[k].x >= hedef_x:
			var out := []
			while geldi.has(k):
				out.push_front(geldi[k][1])
				k = geldi[k][0]
			return out
		for e in kenarlar(k):
			if not yasak.is_empty() and _yasak_mi(k, e.to):
				continue
			var c: float = g[k] + e.maliyet + float(ceza.get("%d>%d" % [k, e.to], 0.0))
			if not g.has(e.to) or c < g[e.to]:
				g[e.to] = c
				geldi[e.to] = [k, e]
				_push(heap, [c + _h(e.to), e.to])
	return []


func _zeminde(k: int, z: Array) -> bool:
	var d: Dictionary = dugumler[k]
	return satir(k) == z[2] and d.x >= z[0] - 8 and d.x <= z[1] + 8


func _yasak_mi(a: int, c: int) -> bool:
	for y in yasak:
		if _zeminde(a, y[0]) and _zeminde(c, y[1]):
			return true
	return false


## Cost of the cheapest way from `bas` to the end ([] / INF: none).
func yol_maliyeti(bas: int) -> float:
	var y := yol(bas)
	if y.is_empty():
		return INF if dugumler[bas].x < hedef_x else 0.0
	var c := 0.0
	for e in y:
		c += e.maliyet
	return c


func _push(heap: Array, item: Array) -> void:
	heap.append(item)
	var i := heap.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if heap[p][0] <= heap[i][0]:
			break
		var t = heap[p]
		heap[p] = heap[i]
		heap[i] = t
		i = p


func _pop(heap: Array) -> Array:
	var top: Array = heap[0]
	var last: Array = heap.pop_back()
	if not heap.is_empty():
		heap[0] = last
		var i := 0
		var n := heap.size()
		while true:
			var l := 2 * i + 1
			var r := l + 1
			var m := i
			if l < n and heap[l][0] < heap[m][0]:
				m = l
			if r < n and heap[r][0] < heap[m][0]:
				m = r
			if m == i:
				break
			var t = heap[m]
			heap[m] = heap[i]
			heap[i] = t
			i = m
	return top


## The floor the player stands on at this place: [left x, right x, row]
## (walking both ways on the copy until a ledge or a wall).
func zemin(k: int) -> Array:
	var d: Dictionary = dugumler[k]
	var out := [d.x, d.x, satir(k)]
	for yon in [LEFT, RIGHT]:
		var f := _fz(d.x, d.y)
		if f.js != 0:
			return out
		for i in 400:
			var px := f.x
			f.adim(yon)
			if f.js != 0 or f.olum != "" or absf(f.x - px) < 0.01 or satir(anahtar(f.x, f.y)) != out[2]:
				break
			if yon == LEFT:
				out[0] = f.x
			else:
				out[1] = f.x
	return out


## How wide the take-off spot is for getting from the floor of place `k` to
## the floor of `e.to` with this jump: on how many pixels of the floor the
## same jump lands there. And whether missing it (jumping a little too
## early or too late) kills: {"w": px, "olumcul": bool}.
func pencere(e: Dictionary, k: int) -> Dictionary:
	if e.tip != "zipla":
		return {"w": 99, "olumcul": false}
	var eski := _titrek_kati()
	var z1 := zemin(k)
	var z2 := zemin(e.to)
	var tutan: Array = []
	var y0: float = dugumler[k].y
	var x := floorf(z1[0])
	while x <= z1[1]:
		var f := _fz(x, y0)
		if f.js == 0 and f.olum == "" and f.oyna(e.plan, 220) >= 0 and satir(anahtar(f.x, f.y)) == z2[2] \
				and f.x >= z2[0] - 1 and f.x <= z2[1] + 1:
			tutan.append(x)
		x += 1.0
	var olumcul := false
	if not tutan.is_empty():
		for kx in [tutan[0] - 2.0, tutan[-1] + 2.0]:
			if kx < z1[0] or kx > z1[1]:
				continue
			var f := _fz(kx, y0)
			if f.js == 0 and f.oyna(e.plan, 260) < 0:
				olumcul = true
	_titrek_geri(eski)
	return {"w": tutan.size(), "olumcul": olumcul}
