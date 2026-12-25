## v5 test botu: bölümün durulacak yerler ve aralarındaki hamlelerden bir
## haritası (eski BotHarita), hamleler Hayalet ile (oyuncunun hareketinin
## aynı fizik dünyasındaki kopyası) bulunur; bölüm sonuna en kısa yol A*.
##
## Yer ("düğüm"): oyuncunun durabildiği bir karo; sütunu ve ayağın altındaki
## satırla anahtarlanır. Hamleler ("kenar"):
##   yuru    yandaki karoya yürü
##   dus     kenardan yürüyüp düş (sürerek ya da havada dönerek)
##   zipla   zıpla: düz, yana, geç dönerek, geri, havada atılarak
##   in      ince platformdan in (aşağı + zıpla)
##   tirman  merdivenle yukarı / aşağı
## Koordinatlar ayak noktasıdır (oyuncunun kökü).
class_name YolHaritasi
extends RefCounted

const A := Girdi.ZIPLA
const DOWN := Girdi.ASAGI
const UP := Girdi.YUKARI
const LEFT := Girdi.SOL
const RIGHT := Girdi.SAG
const DASH := Girdi.ATIL
const SUTUN := 4096

var dunya
var dugumler := {}
var ceza := {}
var hedef_x := 0.0
var ara_hedef := Vector2.INF      # 12.51: önce varılacak yer (kapalı kapının şalteri); INF: bölüm sonu
var yasak: Array = []
var sim_sayisi := 0
var ayrintili := false
var _havuz: Array = []
var _kullanilan := 0


func _init(d) -> void:
	dunya = d


static func anahtar(px: float, ayak: float) -> int:
	return floori((ayak + 3.0) / 16.0) * SUTUN + floori(px / 16.0)


static func sutun(k: int) -> int:
	return k % SUTUN


static func satir(k: int) -> int:
	return k / SUTUN


func _al() -> Hayalet:
	if _kullanilan >= _havuz.size():
		var h := Hayalet.new(dunya)
		dunya.add_child(h)
		_havuz.append(h)
	_kullanilan += 1
	return _havuz[_kullanilan - 1]


func _birak() -> void:
	# zamanlı denemeler titrek platformları ileri sardıysa geri al
	for i in _kullanilan:
		if _havuz[i].zamanli:
			for tp in dunya.get_tree().get_nodes_in_group("titrek"):
				tp.gercege_don()
			break
	_kullanilan = 0


## Gerçek oyuncudan (kameralı) bir kopya; çağıran işi bitince `birak()`.
func oyuncudan(o) -> Hayalet:
	return _al().oyuncudan(o)


func birak() -> void:
	_birak()


func _fz(px: float, ayak: float) -> Hayalet:
	var f := _al().kur(px, ayak)
	f.adim(0)
	return f


func _kopya(f: Hayalet) -> Hayalet:
	var g := _al()
	g.global_position = f.global_position
	g.velocity = f.velocity
	g.zipliyor = f.zipliyor
	g.sola = f.sola
	g._hava_yon = f._hava_yon
	g._coyote = f._coyote
	g._tampon = f._tampon
	g._zipla_sure = f._zipla_sure
	g._atil = f._atil
	g._atil_t = f._atil_t
	g._atil_yon = f._atil_yon
	g._atil_bekleme = f._atil_bekleme
	g._havada_atildi = f._havada_atildi
	g._inis = f._inis
	g.set_collision_mask_value(Katman.PLATFORM, f.get_collision_mask_value(Katman.PLATFORM))
	g.ctrl = f.ctrl
	g._onceki = f._onceki
	g.kamerali = f.kamerali
	g.zamanli = f.zamanli
	g._kare = f._kare
	g.cam = f.cam
	g.olum = ""
	g.iz.clear()
	g.iz_tut = false
	g._yerlestir()
	return g


## Bir duruş noktasının yeri; ilk kullanımda yapılır.
func dugum(px: float, ayak: float) -> int:
	var k := anahtar(px, ayak)
	if not dugumler.has(k):
		var cx := sutun(k) * 16 + 8.0
		var u := _kullanilan
		var f := _fz(cx, ayak)
		if f.yerde() and f.olum == "" and anahtar(f.global_position.x, f.global_position.y) == k:
			dugumler[k] = {"x": f.global_position.x, "y": f.global_position.y, "kenar": null}
		else:
			dugumler[k] = {"x": px, "y": ayak, "kenar": null}
		_kullanilan = u
	return k


# ---------------------------------------------------------------- hamleler --

func kenarlar(k: int) -> Array:
	var d: Dictionary = dugumler[k]
	if d.kenar != null:
		return d.kenar
	var eski := _titrek_kati()
	var out := {}
	var kalkislar := [[d.x, d.y]]
	for yon in [RIGHT, LEFT]:
		_yuru(k, d, yon, out, kalkislar)
		_birak()
	var f0 := _fz(d.x, d.y)
	var su0 := f0.suda
	var platform0 := f0._platformda()
	_birak()
	var ilginc := _ilginc(d)
	for i in kalkislar.size():
		var t: Array = kalkislar[i]
		if i == 0 and not ilginc and not su0 and not ayrintili:
			continue
		for plan in _ziplama_planlari(i > 0):
			var f := _fz(t[0], t[1])
			if not f.yerde():
				_birak()
				break
			sim_sayisi += 1
			var n := f.oyna(plan, 220)
			if n >= 0:
				_ekle(out, k, {"tip": "zipla", "kalkis": t[0], "plan": plan, "kare": n + absf(t[0] - d.x),
					"atil": _atilli(plan)}, f)
			_birak()
	if platform0:
		for hava in [[], [[6, RIGHT]], [[6, LEFT]]]:
			var plan: Array = [[0, DOWN | A], [1, 0]]
			for h in hava:
				plan.append(h)
			var f := _fz(d.x, d.y)
			sim_sayisi += 1
			var n := f.oyna(plan, 220)
			if n >= 0:
				_ekle(out, k, {"tip": "in", "kalkis": d.x, "plan": plan, "kare": n, "atil": false}, f)
			_birak()
	if not dunya.tirmanma.is_empty():
		_merdiven_kenarlari(k, out)
	_titrek_geri(eski)
	d.kenar = out.values()
	return d.kenar


func _merdiven_kenarlari(k: int, out: Dictionary) -> void:
	var cx := sutun(k)
	var r := satir(k)
	var px := cx * 16 + 8.0
	var tm: Dictionary = dunya.tirmanma
	if tm.has(Vector2i(cx, r - 1)):
		var y := r - 1
		while tm.has(Vector2i(cx, y - 1)):
			y -= 1
		var ust := y - 1
		var c: int = dunya.col_at(px, ust * 16 + 8)
		if c != 0 and c != 4:
			_merdiven_ekle(k, out, px, ust, UP, r - ust)
	if tm.has(Vector2i(cx, r + 1)):
		var y := r + 1
		while tm.has(Vector2i(cx, y + 1)):
			y += 1
		var c: int = dunya.col_at(px, (y + 1) * 16 + 8)
		if c != 0 and c != 4:
			_merdiven_ekle(k, out, px, y + 1, DOWN, y + 1 - r)


func _merdiven_ekle(k: int, out: Dictionary, px: float, satir_: int, yon: int, boy: int) -> void:
	var to := dugum(px, satir_ * 16.0 + FizikKurucu.YUZEY)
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


## Zıplama planları: [[kare, o kareden sonra basılı tuşlar], ...]. Zıplama
## tuşu basılı tutulur (tam yükseklik); kısa sekme de denenir.
func _ziplama_planlari(kenardan: bool) -> Array:
	var out := []
	for yon in [RIGHT, LEFT]:
		var ters := LEFT if yon == RIGHT else RIGHT
		out.append([[0, A | yon]])
		out.append([[0, A | yon], [1, yon]])
		for g in ([4, 8, 12, 18, 22, 28, 34, 40, 48] if ayrintili else [8, 18, 28]):
			out.append([[0, A], [g, A | yon]])
		for g in [12, 24]:
			out.append([[0, A | yon], [g, A | ters]])
		for g in ([10, 22] if kenardan else [22]):
			out.append([[0, A | yon], [g, A | yon | DASH], [g + 1, A | yon]])
	out.append([[0, A]])
	return out


func _yuru(k: int, d: Dictionary, yon: int, out: Dictionary, kalkislar: Array) -> void:
	var f := _fz(d.x, d.y)
	if not f.yerde():
		return
	var cx := sutun(k)
	var px := f.global_position.x
	var py := f.global_position.y
	var dur := 0
	for i in 48:
		f.adim(yon)
		if f.olum != "":
			# sürpriz alanı tuzağı: önündeki son güvenli yer bir kalkış yeri
			# (çukur kenarı gibi; üstünden zıplanır)
			if f.olum == "tuzak" and floori(px / 16.0) == cx:
				kalkislar.append([px, py])
			return
		if not f.yerde():
			if floori(px / 16.0) == cx:
				kalkislar.append([px, py])
			var ters := LEFT if yon == RIGHT else RIGHT
			for hava in [[], [[6, ters]], [[16, ters]]]:
				var g := _kopya(f)
				var plan: Array = [[0, yon]]
				for h in hava:
					plan.append(h)
				sim_sayisi += 1
				var n := g.oyna(plan, 220)
				if n >= 0:
					_ekle(out, k, {"tip": "dus", "kalkis": d.x, "yon": yon, "hava": hava, "kare": i + n,
						"atil": false}, g)
			return
		var x := f.global_position.x
		if absf(x - px) < 0.01:
			dur += 1
			if dur >= 2:
				if floori(x / 16.0) == cx and absf(x - d.x) > 1.0:
					kalkislar.append([x, f.global_position.y])
				return
		else:
			dur = 0
		px = x
		py = f.global_position.y
		if floori(x / 16.0) != cx:
			var to := dugum(x, py)
			if to != k:
				out[to] = {"to": to, "tip": "yuru", "yon": yon, "kalkis": d.x, "kare": i + 1,
					"maliyet": float(i + 1), "inis": Vector2(x, py), "atil": false}
			return


func _ekle(out: Dictionary, k: int, e: Dictionary, f: Hayalet) -> void:
	var to := dugum(f.global_position.x, f.global_position.y)
	if to == k:
		return
	e["to"] = to
	e["inis"] = f.global_position
	e["maliyet"] = float(e.kare) + (45.0 if e.atil else 0.0) + 4.0
	if not out.has(to) or out[to].maliyet > e.maliyet:
		out[to] = e


func _ilginc(d: Dictionary) -> bool:
	var cx := floori(d.x / 16.0)
	var r := floori((d.y + 3.0) / 16.0)
	for yy in range(r - 5, r):
		for xx in range(cx - 5, cx + 6):
			if dunya.col_at(xx * 16 + 8, yy * 16 + 8) != 0:
				return true
	return false


## Planlarken titrek platformlar katı sayılır.
func _titrek_kati() -> Array:
	var eski := []
	for tp in dunya.get_tree().get_nodes_in_group("titrek"):
		eski.append([tp, tp._sekil.disabled])
		tp._sekil.disabled = false
	return eski


func _titrek_geri(eski: Array) -> void:
	for e in eski:
		e[0]._sekil.disabled = e[1]


# ----------------------------------------------------------------- arama --

func _vardi(k: int) -> bool:
	if ara_hedef.is_finite():
		return absf(dugumler[k].x - ara_hedef.x) < 9.0 and absf(dugumler[k].y - ara_hedef.y) < 12.0
	return dugumler[k].x >= hedef_x


func _h(k: int) -> float:
	if ara_hedef.is_finite():
		return absf(ara_hedef.x - dugumler[k].x) * 60.0 / Oyuncu.kosu_hizi()
	return maxf(0.0, hedef_x - dugumler[k].x) * 60.0 / Oyuncu.kosu_hizi()


func yol(bas: int, en_cok := 40000) -> Array:
	var rota := _ara(bas, en_cok)
	# Hızlı koşuda dar platforma farklı bir kalkış açısı gerekebilir.
	# İkinci denemede ilave hamleleri de aynı fizik motoruyla doğrula.
	if rota.is_empty() and not ayrintili and not _vardi(bas):
		ayrintili = true
		for d in dugumler.values():
			d.kenar = null
		rota = _ara(bas, en_cok)
	return rota


func _ara(bas: int, en_cok: int) -> Array:
	if _vardi(bas):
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
		if _vardi(k):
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


## Bu yerin zemini: [sol x, sağ x, satır].
func zemin(k: int) -> Array:
	var d: Dictionary = dugumler[k]
	var out := [d.x, d.x, satir(k)]
	for yon in [LEFT, RIGHT]:
		var f := _fz(d.x, d.y)
		if not f.yerde():
			_birak()
			return out
		for i in 400:
			var px := f.global_position.x
			f.adim(yon)
			if not f.yerde() or f.olum != "" or absf(f.global_position.x - px) < 0.01 \
					or satir(anahtar(f.global_position.x, f.global_position.y)) != out[2]:
				break
			if yon == LEFT:
				out[0] = f.global_position.x
			else:
				out[1] = f.global_position.x
		_birak()
	return out


## Bu zıplamanın kalkış yeri ne kadar geniş; ıskalamak öldürür mü.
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
		if f.yerde() and f.olum == "" and f.oyna(e.plan, 220) >= 0 \
				and satir(anahtar(f.global_position.x, f.global_position.y)) == z2[2] \
						and f.global_position.x >= z2[0] - 1 and f.global_position.x <= z2[1] + 1:
			tutan.append(x)
		_birak()
		x += 1.0
	var olumcul := false
	if not tutan.is_empty():
		for kx in [tutan[0] - 2.0, tutan[-1] + 2.0]:
			if kx < z1[0] or kx > z1[1]:
				continue
			var f := _fz(kx, y0)
			if f.yerde() and f.oyna(e.plan, 260) < 0:
				olumcul = true
			_birak()
	_titrek_geri(eski)
	return {"w": tutan.size(), "olumcul": olumcul}
