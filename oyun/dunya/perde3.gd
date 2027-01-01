## 12.51: 3. perdenin bölümleri. Bölüm başlıkları "coken:", "kapi:" ve "karanlik:" burada kurulur; bölgelere göre ortam
## ışığı ve zemin renkleri de buradadır (HDIsik ve cevre64 önce bu tablolara bakar). Aynı tema böylece başka bir yer olur.
class_name Perde3
extends RefCounted

## bölüm -> bölge ("bolgeler:" başlığı) -> [ortam rengi, pus rengi, pus miktarı]
const ORTAM := {
	22: {"kar": [Color(0.86, 0.82, 1.08), Color(0.3, 0.22, 0.5), 0.14], "kopru": [Color(0.74, 0.72, 1.04), Color(0.2, 0.12, 0.42), 0.24],
		"yarik": [Color(1.06, 0.8, 0.98), Color(0.5, 0.16, 0.4), 0.2]},
	23: {"cadde": [Color(1.08, 0.74, 0.7), Color(0.34, 0.05, 0.08), 0.2], "kapilar": [Color(0.86, 0.62, 0.72), Color(0.12, 0.02, 0.06), 0.34],
		"cadde2": [Color(1.02, 0.7, 0.78), Color(0.3, 0.05, 0.14), 0.22], "kapilar2": [Color(0.9, 0.66, 0.6), Color(0.14, 0.03, 0.03), 0.32],
		"meydan": [Color(1.1, 0.82, 0.62), Color(0.4, 0.12, 0.04), 0.18]},
	24: {"istasyon": [Color(0.7, 0.8, 1.02), Color(0.08, 0.12, 0.26), 0.24], "firtina": [Color(0.6, 0.72, 1.0), Color(0.06, 0.1, 0.24), 0.32],
		"namlu": [Color(0.8, 0.78, 1.08), Color(0.16, 0.12, 0.34), 0.2]},
	25: {"kiyi": [Color(1.0, 0.86, 0.96), Color(0.3, 0.16, 0.34), 0.14], "adalar": [Color(0.84, 0.76, 1.08), Color(0.14, 0.08, 0.32), 0.18],
		"halka": [Color(1.1, 0.92, 0.84), Color(0.4, 0.2, 0.3), 0.16]},
	26: {"agiz": [Color(0.7, 0.9, 0.98), Color(0.03, 0.12, 0.16), 0.26], "kuyu": [Color(0.62, 0.86, 0.96), Color(0.01, 0.08, 0.12), 0.34],
		"dip": [Color(0.72, 1.0, 1.02), Color(0.02, 0.16, 0.18), 0.26]},
	27: {"salon": [Color(1.0, 0.9, 0.74), Color(0.2, 0.13, 0.05), 0.24], "duzenek": [Color(0.82, 0.76, 0.82), Color(0.1, 0.06, 0.08), 0.32],
		"taht": [Color(1.12, 0.94, 0.72), Color(0.34, 0.16, 0.04), 0.2]},
}
## bölüm -> cevre64 TON satırı: [gölge, taş, ışık, dolgu]
const TON := {
	22: ["1b1740", "7a72c4", "e6c8ff", "8f86d8"], 23: ["1c0a14", "7c3a44", "ff8c6a", "6a2c3c"], 24: ["0e1626", "4c5f86", "a8ccff", "405070"],
	25: ["20183a", "85709c", "ffd9b0", "7c6a92"], 26: ["061820", "2f5a66", "74f2e4", "2a6470"], 27: ["20160c", "8a6a3e", "ffd884", "7a5226"],
}


## Karo katmanlarına binen renk: aynı karo sayfası her perdede başka taş gibi durur.
const KARO := {22: Color(0.86, 0.84, 1.12), 23: Color(1.14, 0.8, 0.76), 24: Color(0.78, 0.88, 1.08), 25: Color(0.92, 0.84, 1.1),
	26: Color(0.72, 1.0, 1.04), 27: Color(1.14, 1.0, 0.8)}


static func aralik(tanim: String) -> Array:
	var l := []
	for p in tanim.split(" ", false):
		if p.contains(":"):
			l.append(Vector2(float(p.get_slice(":", 0)), float(p.get_slice(":", 1))) * 16.0)
	return l


## Çöken köprünün uzun sıraları dört karoluk parçalara ayrılır; ötekiler olduğu gibi kalır.
static func parcala(d, siralar: Array) -> Array:
	var a := aralik(d.coken)
	if a.is_empty():
		return siralar
	var out := []
	for s in siralar:
		s.sort_custom(func(p, q): return p.x < q.x)
		var x: float = s[0].x * 16.0
		if not a.any(func(r): return x >= r.x and x < r.y):
			out.append(s)
			continue
		for i in range(0, s.size(), 4):
			out.append(s.slice(i, i + 4))
	return out


## Dunya.kur: fizik kurulduktan ve titrek platformlar eklendikten sonra.
static func kur(d, fiz: Node) -> void:
	if KARO.has(d.bolum_no):
		for ad in ["Tiles", "Arka", "Dekor", "Lav"]:
			var k := d.get_node_or_null(ad) as CanvasItem
			if k:
				k.modulate *= KARO[d.bolum_no]
	var coken := aralik(d.coken)
	if not coken.is_empty():
		var sira := []
		for t in fiz.get_children():
			if t is TitrekPlatform:
				var x: float = t.hucreler[0].x * 16.0
				if coken.any(func(a): return x >= a.x and x < a.y):
					t.coken = true
					sira.append(t)
		sira.sort_custom(func(a, b): return a.hucreler[0].x < b.hucreler[0].x)
		for i in sira.size() - 1:
			# Çöküş ancak yakın komşuya yürür; aradaki sağlam zemin onu durdurur.
			if sira[i + 1].hucreler[0].x - sira[i].hucreler[-1].x <= 4:
				sira[i].sonraki = sira[i + 1]
	for tanim in d.kapi.split(" ", false):
		var k := SalterKapi.new()
		k.kur(d, tanim)
		fiz.add_child(k)


## Dunya._ready: karanlık çizim katmanıdır, oyuna dokunmaz.
static func isik(d) -> void:
	var a := aralik(d.karanlik)
	if not a.is_empty():
		var k := Karanlik.new()
		k.d = d
		k.araliklar = a
		d.add_child(k)


## Karanlık bölge: ekran kararır; oyuncunun feneri, mermiler, patron ve parlak düzenekler çevresini aydınlatır.
class Karanlik extends CanvasLayer:
	const EN_COK := 20
	const KOYU := 0.86
	var d
	var araliklar := []
	var malzeme := ShaderMaterial.new()
	var lambalar: Array[Vector2] = []

	func _ready() -> void:
		var dekor := d.get_node_or_null("Dekor") as TileMapLayer
		if dekor:
			for c in dekor.get_used_cells():
				if str(dekor.get_cell_tile_data(c).get_custom_data("ad")) == "lamba_ust":
					lambalar.append(Vector2(c) * 16.0 + Vector2(8, 10))
		layer = 2                       # oyunun üstünde, son renk geçişinin (3) altında
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var r := ColorRect.new()
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		malzeme.shader = preload("res://oyun/dunya/karanlik.gdshader")
		r.material = malzeme
		add_child(r)

	func _process(_dt: float) -> void:
		var x: float = d.cam.x + Dunya.VIEW.x * 0.5
		var k := 0.0
		for a in araliklar:
			k = maxf(k, clampf(minf(x - a.x, a.y - x) / 160.0, 0.0, 1.0))
		visible = k > 0.0
		if not visible:
			return
		var kose := Kamera.kose(d.cam)
		var l := PackedVector4Array()
		var f := PackedVector4Array()
		for o in d.oyuncular:
			if o.canli():
				var p: Vector2 = o.global_position - kose + Vector2(0, -18)
				l.append(Vector4(p.x, p.y, 62.0, 1.0))
				f.append(Vector4(p.x, p.y, -1.0 if o.sola else 1.0, 1.0))
		if is_instance_valid(d.patron) and d.patron.evre < 3:
			var m: Vector2 = d.patron.hedef_dunya().get_center() - kose
			l.append(Vector4(m.x, m.y, 118.0, 0.85))
		for q in lambalar:
			var p: Vector2 = q - kose
			if p.x > -90.0 and p.x < Ekran.en + 90.0 and p.y > -90.0 and p.y < 330.0 and l.size() < 9:
				l.append(Vector4(p.x, p.y, 92.0, 1.0))
		for grup in ["oyuncu_mermisi_1", "oyuncu_mermisi_2", "dusman_mermisi", "dusman"]:
			for e in d.get_tree().get_nodes_in_group(grup):
				if l.size() >= EN_COK:
					break
				var p: Vector2 = e.global_position - kose
				if Rect2(-20, -20, Ekran.en + 40, 280).has_point(p) and e.visible:
					var dusman: bool = grup == "dusman"
					if dusman and e.patron:
						continue
					l.append(Vector4(p.x, p.y - (10.0 if dusman else 0.0), 30.0 if dusman or grup == "dusman_mermisi" else 24.0, 0.8 if not dusman or e is Hamle else 0.5))
		if HDIsik.aktif:
			for b in HDIsik.aktif._anlik:
				if l.size() < EN_COK and b[0].enabled:
					var p: Vector2 = b[0].position - kose
					l.append(Vector4(p.x, p.y, 58.0 * b[0].texture_scale, minf(1.0, b[0].energy)))
			for s in HDIsik.aktif._sabit:
				if l.size() < EN_COK and s.enabled:
					var p: Vector2 = s.position - kose
					l.append(Vector4(p.x, p.y, 74.0 * s.texture_scale, 0.95))
		l.resize(EN_COK)
		f.resize(2)
		malzeme.set_shader_parameter("isik", l)
		malzeme.set_shader_parameter("fener", f)
		malzeme.set_shader_parameter("koyu", KOYU * k)
