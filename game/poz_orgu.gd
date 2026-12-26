## 12.28: çizilmiş ana pozlarla oynayan HD patron gövdesi (araclar/grafik/hd_oto/poz.py -> assets/hd/poz/<ad>.json, .webp).
## Her poz ayrı bir çizimdir ve kendi eklem noktaları vardır. Pozdan poza geçerken eklemler döner: eski çizim yeni
## poza, yeni çizim eski pozdan doğru bükülür ve hareketin ortasında yer değiştirirler. Ara kareler böyle doğar.
## IskeletSerit bunu 60 Hz adımında çağırır; nefes, bakış, isabet gibi küçük hareketler üstüne eklenir.
## Namlular ve vuruş kutuları yuzey() ile çizimin gittiği yere gider.
## 12.38: kesilmiş kukla. Tek çizim parçalara ayrılır ("kat"), parça bükülmeden döner; bacak "ik" zinciridir: taban
## yerinde kalır, diz her adımda yeniden hesaplanır. Bir kez oynayan ara hareketler: "Topar" (saldırı bitince),
## "Sersem" (parça kırılınca), "<hareket>!" (art arda atışın geri tepmesi).
class_name PozOrgu
extends Node2D

const EN := 24.0                 # kemik çerçevesinin yan ekseni (yalnız ölçek)
const GECIK := {"bas": 0.1, "kol_s": 0.1, "kol_r": 0.14, "yumruk_s": 0.22, "yumruk_r": 0.26}
const ES := {"kalca": "kok", "govde": "gogus", "namlu_b": "namlu_a"}      # iskelet.json'daki öteki adlar
const BENZER := {"albasti": "bataklik_yaratigi"}    # aynı çizimin soluk renklisi
const DEGIS := 5                 # iki çizimin yer değiştirme süresi (kare)
const GOLGE := preload("res://game/poz_orgu.gdshader")

static var _onb := {}
static var dokular := {}         # ad -> atlas; bölüm değişince OnYukleyici bırakır

var v: Dictionary                # {ad, ebeveyn, etki, duz, es, ayna, dizi, yuru, poz: {ad: Poz}, dosya}
var n := 0
var _ek: Array[int] = []         # kemik -> IskeletSerit kemiği (ek hareketler)
var _gec: Array[float] = []
var _parca := {}                 # parça -> 0 baş, 1 göğüs
var _parla := Vector3.ZERO
var _capa_x := 0.0

# şimdiki taban poz: ebeveyne göre açı, boy, ebeveyn çerçevesinde eklem yeri
var _a: PackedFloat32Array
var _l: PackedFloat32Array
var _c: PackedVector2Array
var _t: PackedFloat32Array
var _a0: PackedFloat32Array
var _l0: PackedFloat32Array
var _c0: PackedVector2Array
var _t0: PackedFloat32Array
var _b: Array[Transform2D] = []  # kemik çerçeveleri (son iki 60 Hz adımı)
var _b0: Array[Transform2D] = []

var _oyun := ""                  # oynayan dizi
var _anim := ""
var _sira := 0
var _kare := 0
var _havada := false
var _indi := false
var _gor: Array[MeshInstance2D] = []
var _yeni := ""                  # görünen çizim, altında sönen önceki
var _eski := ""
var _gor_t := DEGIS
var _agirlik := {}
var _ara := ""                   # bir kez oynayan ara hareket
var _i: PackedVector2Array       # bağlı tabanların yeri (v.ik sırasıyla)
var _i0: PackedVector2Array
var _kopuk := false              # ilk parça koptu: çizimin öteki hâli


class Poz:
	var a: PackedFloat32Array
	var l: PackedFloat32Array
	var c: PackedVector2Array
	var t: PackedFloat32Array    # düz kemiğin (silah) elde tutulan yeri: boyunun payı
	var ters: Array[Transform2D] = []
	var dogru: PackedVector4Array
	var resim := ""
	var i: PackedVector2Array     # bağlı tabanların yeri
	var orgu: ArrayMesh
	var kopuk: ArrayMesh         # ilk parça kopunca giyilen örgü (yoksa null)
	var kes := Vector2.ZERO      # bu çizimde kopuş çizgisi
	var hucre: Vector4
	var atlas := 0               # çizimin durduğu dosya (AD.webp, AD_2.webp)
	var yer: Rect2               # çizimin örgüsü (birim) ve köşelerinin kemikleri
	var izgara: Vector2i
	var bolge := ""
	var hedef: Array[Vector2] = []
	var namlu := Vector2.INF      # doluysa atış bu pozda buradan çıkar (uzanmış yumruğun ucu)
	var yirt := 0.24             # örgünün yırtıldığı gerilme (gölgelendirici)
	var bitisik := false         # elleri gövdesinin önünde: çizim ancak poza yakınken bozulmadan görünür


static func var_mi(klasor: String) -> bool:
	return not oku(klasor).is_empty()


static func oku(klasor: String) -> Dictionary:
	var ad := (klasor.get_base_dir() if klasor.get_file().begins_with("hasar_") else klasor).get_file().trim_suffix("_hasar")
	ad = BENZER.get(ad, ad)
	if not _onb.has(ad):
		var yol := "res://assets/hd/poz/%s.json" % ad
		_onb[ad] = _derle(ad, JSON.parse_string(FileAccess.get_file_as_string(yol))) if FileAccess.file_exists(yol) else {}
	return _onb[ad]


static func yollar(klasor: String) -> Array:
	var p := oku(klasor)
	return range(p.atlas).map(func(i): return yol(p.dosya, i))


static func yol(ad: String, atlas := 0) -> String:
	return "res://assets/hd/poz/%s%s.webp" % [ad, "_%d" % (atlas + 1) if atlas else ""]


static func doku(ad: String, atlas := 0) -> Texture2D:
	return doku_yolu(yol(ad, atlas))


static func doku_yolu(k: String) -> Texture2D:
	if not dokular.has(k):
		var t: Texture2D = load(k)
		dokular[k] = CizHD.yarim(t) if CizHD.telefon else t
	return dokular[k]


static func _cerceve(aci: float, boy: float, en: float, yer: Vector2) -> Transform2D:
	var d := Vector2.from_angle(aci)
	return Transform2D(d * boy, d.orthogonal() * en, yer)


static func _derle(ad: String, j: Dictionary) -> Dictionary:
	var s := {"ad": j.kemik, "ebeveyn": j.ebeveyn, "dizi": j.dizi, "yuru": j.yuru, "yuru~": j.get("yuru~", j.yuru), "dongu": j.get("dongu", []), "poz": {}, "etki": PackedVector2Array(), "es": [], "ayna": j.ayna, "duz": [],
		"ik": [], "sis": j.get("sis", []).map(func(k): return int(k)), "adim": j.get("adim", 0.0), "mekanik": j.get("mekanik", false), "kopuk": Vector2.ZERO}
	if j.has("kopuk"):
		s.kopuk = Vector2(j.kopuk[0], j.kopuk[1])
	for i in j.kemik.size():
		s.duz.append(float(i) in j.duz)
	for e in j.es:
		s.es.append([Vector2(e[0], e[1]), Vector2(e[2], e[3])])
	for e in j.etki:
		s.etki.append(Vector2(e[0], e[1]))
	s.dosya = ad
	var boylar: Array = j.boy if j.boy[0] is Array else [j.boy]
	s.atlas = boylar.size()
	for pad in j.pozlar:
		var k: Dictionary = j.pozlar[pad]
		var p := Poz.new()
		var mutlak: Array[Transform2D] = []
		var acilar: Array[float] = []
		for i in j.kemik.size():
			var e: Array = k.eklem[i]
			var bas := Vector2(e[0], e[1])
			var uc := Vector2(e[2], e[3])
			var eb := int(j.ebeveyn[i])
			acilar.append((uc - bas).angle())
			p.dogru.append(Vector4(bas.x, bas.y, uc.x, uc.y))
			# silah gibi düz kemikler kendi açısını saklar ve hep yukarıdan döner (-270..90 derece)
			p.a.append(wrapf(acilar[i], -1.5 * PI, 0.5 * PI) if s.duz[i] else wrapf(acilar[i] - (acilar[eb] if eb >= 0 else 0.0), -PI, PI))
			p.l.append(maxf(4.0, bas.distance_to(uc)))
			var tut := bas
			p.t.append(0.0)
			if s.duz[i]:
				tut = Geometry2D.get_closest_point_to_segment(Vector2(k.eklem[eb][2], k.eklem[eb][3]), bas, uc)
				p.t[i] = bas.distance_to(tut) / p.l[i]
			p.c.append(mutlak[eb].affine_inverse() * tut if eb >= 0 else tut)
			mutlak.append(_cerceve(acilar[i], p.l[i], EN * (p.l[i] / s.poz["dur"].l[i] if i in s.sis and pad != "dur" else 1.0), bas))
			p.ters.append(mutlak[i].affine_inverse())
		for z in j.get("ik", []):
			var d := p.dogru[z[2]]
			p.i.append(Vector2(d.x, d.y))
			if pad == "dur":              # dizin büküldüğü yan
				var u := p.dogru[z[0]]
				var h := Vector2(u.x, u.y)
				s.ik.append([int(z[0]), int(z[1]), int(z[2]), signf((Vector2(u.z, u.w) - h).cross(p.i[-1] - h))])
		for h in k.hedef:
			p.hedef.append(Vector2(h[0], h[1]))
		p.resim = k.get("resim", pad)
		p.bitisik = k.get("bitisik", false)
		p.yirt = k.get("yirt", 0.24)
		p.kes = Vector2(k.kopuk[0], k.kopuk[1]) if k.has("kopuk") else s.kopuk if k.has("kat") else Vector2.ZERO
		if k.get("namlu") is float:          # hasar parçasının yeri (ağız)
			p.namlu = p.hedef[k.namlu]
		elif k.has("namlu"):
			var d := p.dogru[j.kemik.find(k.namlu)]
			p.namlu = Vector2(d.z, d.w)
		if p.resim == pad:
			p.atlas = int(k.get("atlas", 0))
			var boy: Array = boylar[p.atlas]
			p.hucre = Vector4(k.hucre[0] / boy[0], k.hucre[1] / boy[1], k.hucre[2] / boy[0], k.hucre[3] / boy[1])
			p.yer = Rect2(k.yer[0], k.yer[1], k.hucre[2] / j.birim, k.hucre[3] / j.birim)
			p.bolge = k.bolge
			p.izgara = Vector2i((p.yer.size / float(j.izgara)).ceil())
			var parca: Array = [[p.yer, Rect2(0, 0, 1, 1), p.izgara, p.bolge, 0]]
			if k.has("kat"):
				p.yer = Rect2(k.yer[0], k.yer[1], k.yer[2], k.yer[3])
				p.izgara = Vector2i((p.yer.size / float(j.izgara)).ceil())
				parca = k.kat.map(func(q): return [Rect2(q[4], q[5], q[6], q[7]), Rect2(q[0] / k.hucre[2], q[1] / k.hucre[3], q[2] / k.hucre[2], q[3] / k.hucre[3]),
					Vector2i(q[9], q[10]), q[8], int(q[11])])
				if parca.any(func(q): return q[4] == 2):
					p.kopuk = _orgu(parca.filter(func(q): return q[4] != 1))
			p.orgu = _orgu(parca.filter(func(q): return q[4] != 2))
		s.poz[pad] = p
	return s


## Köşenin kemiği (poz.py bolgele) uv.x'in tam kısmında taşınır: uv.x + 2 * kemik; büyük harf yalnız o kemiğe bağlı
## (katı) köşedir, 32 eklenir. parcalar: [yer, uv, ızgara, bölge, kopuk], alttan üste.
static func _orgu(parcalar: Array) -> ArrayMesh:
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	var nokta := PackedVector2Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for q in parcalar:
		var yer: Rect2 = q[0]
		var doku_yeri: Rect2 = q[1]
		var ag: Vector2i = q[2]
		var ilk := nokta.size()
		for y in ag.y + 1:
			for x in ag.x + 1:
				var i := y * (ag.x + 1) + x
				var u := Vector2(x, y) / Vector2(ag)
				var harf: int = q[3].unicode_at(i)
				nokta.append(yer.position + u * yer.size)
				uv.append(doku_yeri.position + u * doku_yeri.size + Vector2(2 * (harf - 97 if harf >= 97 else harf - 33), 0))
				if x < ag.x and y < ag.y:
					i += ilk
					idx.append_array([i, i + 1, i + ag.x + 1, i + 1, i + ag.x + 2, i + ag.x + 1])
	d[Mesh.ARRAY_VERTEX] = nokta
	d[Mesh.ARRAY_TEX_UV] = uv
	d[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return m


## `adlar`: IskeletSerit'in kemik adları.
func kur(klasor: String, adlar: Array[String], capa_x: float) -> void:
	v = oku(klasor)
	_capa_x = capa_x
	n = v.ad.size()
	for k in v.ad:
		var i := adlar.find(k)
		_ek.append(i if i >= 0 else adlar.find(ES.get(k, "")))
		_gec.append(GECIK.get(k, 0.0))
	for i in 2:
		var m := MeshInstance2D.new()
		m.texture = doku(v.dosya)
		m.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		m.material = ShaderMaterial.new()
		m.material.shader = GOLGE
		m.material.set_shader_parameter("kemik_sayisi", n)
		m.material.set_shader_parameter("etki", v.etki)
		m.material.set_shader_parameter("ebeveyn", PackedInt32Array(v.ebeveyn))
		m.material.set_shader_parameter("soluk", klasor.get_file() in BENZER)
		m.material.set_shader_parameter("mekanik", v.mekanik)
		m.hide()
		add_child(m)
		_gor.append(m)
	var p: Poz = v.poz["dur"]
	_a = p.a.duplicate()
	_l = p.l.duplicate()
	_c = p.c.duplicate()
	_t = p.t.duplicate()
	_i = p.i.duplicate()
	_yeni = "dur"
	_oyun = "Idle"
	_basla()
	_giydir(1, _yeni)


func _basla() -> void:
	_a0 = _a.duplicate()
	_l0 = _l.duplicate()
	_c0 = _c.duplicate()
	_t0 = _t.duplicate()
	_i0 = _i.duplicate()
	_kare = 0


func dizi_var(ad: String) -> bool:
	return v.dizi.has(ad)


## Ara hareketi başlatır ("Sersem"); tekme: süren hareketin "!" ekli geri tepmesi.
func oyna(ad: String) -> void:
	if v.dizi.has(ad):
		_ara = ad
		_oyun = ""


func tekme() -> void:
	if _ara != "Sersem":
		oyna(_anim + "!")


## İlk parça koptu: çizimin kopuk hâli ve adı ~ ile biten hareketler. Oyun adımında çağrılır.
func kop() -> void:
	if not _kopuk:
		_kopuk = true
		_giydir(1, _yeni)


func _dizi_sec(anim: String, havada: bool) -> String:
	if _havada and not havada:
		_indi = v.ik.is_empty()
		if not _indi:              # ayağı bağlı gövde, ardından hangi hareket gelirse gelsin inişini tamamlar
			oyna("inis")
	elif anim != _anim or havada:
		_indi = false
		if _ara != "Sersem" and _ara != "inis":
			_ara = "Topar" if anim == "Idle" and _anim.left(3) in ["Att", "Aim", "Ate"] and v.dizi.has("Topar") else ""
	_havada = havada
	_anim = anim
	if anim == "Death":
		return anim
	if havada:
		return "hava"
	if _indi and v.dizi.has("inis"):
		return "inis"
	if anim == "Walk" or anim == "Run" or anim.begins_with("WalkAttack"):
		_ara = ""
		return "Walk"
	if _ara != "":
		return _ara
	if v.dizi.has(anim):
		return anim
	anim = anim.get_slice("_", 0)
	return anim if v.dizi.has(anim) else "Idle"


## 60 Hz adımı. ek_*: IskeletSerit'in küçük hareketleri (kemik başına), `adim`: yürüme çevrimi.
func adim(anim: String, havada: bool, adim_: float, ek_r: PackedFloat32Array, ek_x: PackedFloat32Array, ek_y: PackedFloat32Array,
		ek_sx: PackedFloat32Array, ek_sy: PackedFloat32Array) -> void:
	var d := _dizi_sec(anim, havada)
	if _kopuk and v.dizi.has(d + "~"):
		d += "~"
	if d != _oyun:
		_oyun = d
		_sira = 0
		_basla()
	_kare += 1
	var sure := 10.0
	var p: Poz
	var q: Poz                     # yürürken bir sonraki adım
	var f := 0.0
	var resim := ""
	if d == "Walk":
		var y: Array = v["yuru~" if _kopuk else "yuru"]
		var faz := fposmod(adim_, 1.0) * y.size()
		var k := int(faz)
		f = faz - k if v.adim > 0.0 else smoothstep(0.0, 1.0, faz - k)
		p = v.poz[y[k]]
		q = v.poz[y[(k + 1) % y.size()]]
		resim = p.resim if f < 0.5 else q.resim
	else:
		var s: Array = v.dizi[d]
		if _kare > int(s[_sira][1]) + int(s[_sira][2]) and (_sira < s.size() - 1 or d in v.dongu):
			_sira = (_sira + 1) % s.size()
			_basla()
			_kare = 1
		if d.trim_suffix("~") == _ara and _sira == s.size() - 1 and _kare >= int(s[_sira][1]) + int(s[_sira][2]):
			_ara = ""
		sure = float(s[_sira][1])
		p = v.poz[s[_sira][0]]
		resim = p.resim
	var hizli := sure <= 8.0
	for i in n:
		var u := clampf((_kare / sure - _gec[i]) / (1.0 - _gec[i]), 0.0, 1.0)
		if hizli:                  # vuruş: hedefi biraz aşar, geri oturur
			u = 1.0 + 2.2 * pow(u - 1.0, 3) + 1.2 * pow(u - 1.0, 2)
		else:
			u = smoothstep(0.0, 1.0, u)
		var a1 := p.a[i]
		var l1 := p.l[i]
		var c1 := p.c[i]
		if q != null:
			a1 += (q.a[i] - a1 if v.duz[i] else angle_difference(a1, q.a[i])) * f
			l1 = lerpf(l1, q.l[i], f)
			c1 = c1.lerp(q.c[i], f)
		_a[i] = _a0[i] + (a1 - _a0[i] if v.duz[i] else angle_difference(_a0[i], a1)) * u
		_l[i] = lerpf(_l0[i], l1, u)
		_c[i] = _c0[i].lerp(c1, u)
		_t[i] = lerpf(_t0[i], p.t[i], u)
	var ik := {}                   # kemik -> bu adımda hesaplanan açı
	for k in v.ik.size():
		var u := clampf(_kare / sure, 0.0, 1.0)
		var yer := p.i[k] if q == null else p.i[k].lerp(q.i[k], f)
		_i[k] = _i0[k].lerp(yer, smoothstep(0.0, 1.0, u))
		if q == null:              # yerini değiştiren ayak sürünmez, kalkıp iner
			_i[k].y -= minf(5.0, absf(yer.x - _i0[k].x) * 0.4) * sin(PI * u)
	var yari := 0.4                # hareketin neresinde yeni çizime geçilir
	if p.bitisik != (v.poz[_yeni] as Poz).bitisik:
		yari = 0.7 if p.bitisik else 0.1
	if resim != _yeni and (d == "Walk" or _kare >= sure * yari):
		_eski = _yeni
		_yeni = resim
		_gor_t = 0
		_gor.reverse()
		move_child(_gor[1], -1)
		_giydir(1, _yeni)
	_gor_t = mini(DEGIS, _gor_t + (3 if d == "Walk" and v.adim > 0.0 else 1))     # ayağı yerde duran yürüyüşte pozlar üst üste oturur
	# çerçeveler: ebeveynden çocuğa
	_b0 = _b
	_b = []
	var aci: PackedFloat32Array
	for i in n:
		var e: int = v.ebeveyn[i]
		var k := _ek[i]
		var a := _a[i] + (aci[e] if e >= 0 and not v.duz[i] else 0.0)
		var yer: Vector2 = _b[e] * _c[i] if e >= 0 else _c[i]
		var boy := _l[i]
		var en := EN
		if k >= 0:
			a += ek_r[k]
			yer += Vector2(ek_x[k], ek_y[k])
			boy *= 1.0 + ek_sy[k]
			en *= 1.0 + ek_sx[k]
		if i in v.sis:
			en *= _l[i] / v.poz["dur"].l[i]
		for z in v.ik.size():
			if v.ik[z][0] == i:
				_bacak(v.ik[z], _i[z] - yer, ik)
		a = ik.get(i, a)
		if v.duz[i]:
			yer -= Vector2.from_angle(a) * boy * _t[i]
		aci.append(a)
		_b.append(_cerceve(a, boy, en, yer))
	if _b0.is_empty():
		_b0 = _b


## Kalçadan tabana giden iki kemiğin açıları; ek salınım tabanı yerinden oynatmaz.
func _bacak(z: Array, yol: Vector2, ik: Dictionary) -> void:
	var l1 := _l[z[0]]
	var l2 := _l[z[1]]
	var d := clampf(yol.length(), absf(l1 - l2) + 0.1, l1 + l2 - 0.02)
	var a: float = yol.angle() - z[3] * acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	ik[z[0]] = a
	ik[z[1]] = (yol.normalized() * d - Vector2.from_angle(a) * l1).angle()


## `anim` hareketinin pozundaki namlu; pozun yoksa Vector2.INF. Atış, poz daha çizilmeden sorabilir.
func namlu(anim: String) -> Vector2:
	var d := anim if v.dizi.has(anim) else anim.get_slice("_", 0)
	if _havada or not v.dizi.has(d):
		return Vector2.INF
	return v.poz[v.dizi[d][_sira if d == _oyun else 0][0]].namlu


func _giydir(sira: int, resim: String) -> void:
	var m := _gor[sira]
	var p: Poz = v.poz[resim]
	m.texture = doku(v.dosya, p.atlas)
	m.mesh = p.kopuk if _kopuk and p.kopuk else p.orgu
	m.material.set_shader_parameter("dogru", p.dogru)
	m.material.set_shader_parameter("hucre", p.hucre)
	m.material.set_shader_parameter("kopuk", p.kes)
	m.material.set_shader_parameter("yirt", p.yirt)
	m.material.set_shader_parameter("bir", p.hedef[0])
	m.material.set_shader_parameter("iki", p.hedef[1])
	m.material.set_shader_parameter("uc", p.hedef[-1])


## Ekran karesi: `f` son iki adımın arası; hasar değerleri zirh05 malzemesinden gelir.
func ciz(f: float, hasar: ShaderMaterial, guc: float) -> void:
	if _b.is_empty():
		return
	var g := clampf((_gor_t + f) / DEGIS, 0.0, 1.0)
	for i in 2:
		var m := _gor[i]
		var resim := _yeni if i == 1 else _eski
		var gor := smoothstep(0.0, 0.5, g) if i == 1 else 1.0 - smoothstep(0.5, 1.0, g)
		if _eski == "" and i == 1:
			gor = 1.0
		m.visible = gor > 0.0 and resim != ""
		if not m.visible:
			continue
		var p: Poz = v.poz[resim]
		var eksen := PackedVector4Array()
		var kayma := PackedVector2Array()
		for k in n:
			var t := Transform2D(_b0[k].x.lerp(_b[k].x, f), _b0[k].y.lerp(_b[k].y, f), _b0[k].origin.lerp(_b[k].origin, f)) * p.ters[k]
			eksen.append(Vector4(t.x.x, t.x.y, t.y.x, t.y.y))
			kayma.append(t.origin)
		var mt: ShaderMaterial = m.material
		mt.set_shader_parameter("eksen", eksen)
		mt.set_shader_parameter("kayma", kayma)
		mt.set_shader_parameter("gor", gor)
		mt.set_shader_parameter("parla", _parla)
		mt.set_shader_parameter("guc", guc)
		for ad in ["kayip", "motor", "cokme"]:
			mt.set_shader_parameter(ad, hasar.get_shader_parameter(ad))


func parlat(sahip: Object, r: Rect2, guc: float) -> void:
	if not _parca.has(sahip):
		var h: Array[Vector2] = v.poz["dur"].hedef
		var o := cevir(r.get_center())
		_parca[sahip] = range(h.size()).reduce(func(a, b): return b if o.distance_to(h[b]) < o.distance_to(h[a]) else a)
	_parla[_parca[sahip]] = guc


## Eski iskelet karesindeki nokta, dur çiziminde nerede? Çizim çevrilmişse nokta da çevrilir; bilinen eşler
## (namlu, göz, çekirdek) çevresini kendi yerine çeker.
func cevir(o: Vector2) -> Vector2:
	var y := Vector2(2.0 * _capa_x - o.x, o.y) if v.ayna else o
	var kay := Vector2.ZERO
	var toplam := 0.0
	for e in v.es:
		var ilk: Vector2 = e[0]
		var w := 1.0 / (1.0 + ilk.distance_squared_to(o))
		kay += (e[1] - (Vector2(2.0 * _capa_x - ilk.x, ilk.y) if v.ayna else ilk)) * w
		toplam += w
	return y + kay / toplam if toplam > 0.0 else y


## Kemiğe takılan düğümler (IskeletSerit.kemige_tak) için: dinlenme karesindeki `eklem` ile giden dönüşüm.
func kemik(ad: String, eklem: Vector2, f: float) -> Transform2D:
	var k: int = v.ad.find(ad)
	if k < 0 or _b.is_empty():
		return Transform2D(0.0, eklem)
	var t := _b0[k].interpolate_with(_b[k], f) * (v.poz["dur"] as Poz).ters[k]
	var x := Transform2D(t.x, t.y, Vector2.ZERO).orthonormalized()
	return Transform2D(x.x, x.y, t * cevir(eklem))


## Dinlenme karesindeki noktanın şimdiki yeri: gölgelendiriciyle aynı kemikler ve ağırlıklar.
func yuzey(nokta: Vector2) -> Vector2:
	if _b.is_empty():
		return nokta
	var anahtar := Vector2i((nokta * 2.0).round())
	nokta = cevir(nokta)
	var p: Poz = v.poz["dur"]
	if not _agirlik.has(anahtar):
		var k := Vector2i(((nokta - p.yer.position) / p.yer.size * Vector2(p.izgara)).round()).clamp(Vector2i.ZERO, p.izgara)
		var en := p.bolge.unicode_at(k.y * (p.izgara.x + 1) + k.x) - 97
		var kati := en < 0
		en += 32 if kati else 0
		var w := {}
		var toplam := 0.0
		for i in n:
			if i == en or not kati and (v.ebeveyn[i] == en or v.ebeveyn[en] == i or v.ebeveyn[i] == v.ebeveyn[en]):
				var d := p.dogru[i]
				var u: float = nokta.distance_to(Geometry2D.get_closest_point_to_segment(nokta, Vector2(d.x, d.y), Vector2(d.z, d.w))) / v.etki[i].x
				w[i] = pow(1.0 / (1.0 + u * u), 3) * v.etki[i].y
				toplam += w[i]
		for i in w:
			w[i] /= toplam
		_agirlik[anahtar] = w
	var s := Vector2.ZERO
	for i in _agirlik[anahtar]:
		s += (_b[i] * (p.ters[i] * nokta)) * _agirlik[anahtar][i]
	return s
