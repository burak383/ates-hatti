extends Node
# Fragman çekimi: oyunun resmini 9:16 kadrajla, gösterge olmadan kaydeder. Oyuna eklenmez (override.cfg ile yüklenir).
# --cekim TANIM.json SAHNE CIKIS ; tanım: bas, son (fizik karesi), hiz [[kare, hız]...], kam [[kare, hedef, dx, dy, yakınlık]...]
const FPS := 60.0
var t := {}
var cikis := ""
var vp: SubViewport
var kadraj: SubViewport
var birik: SubViewport
var r1: TextureRect
var r2: Sprite2D
var ek: Node
var boyut := Vector2i(1080, 1920)
var ornek := 1           # çıktı karesi başına ortalanan alt kare
var kalite := 0.94
var f: FileAccess
var olay: FileAccess
var saat := 0.0          # oyun saniyesi (sahne başından)
var kalan := 0.0         # çıktı zamanı birikimi
var alt := 0
var merkez := Vector2.INF
var yakin := 1.0
var yazilan := 0
var hazir := false
var bitti := false
var tur := 0
var onceki := 0.0

func _arg(ad: String, i := 1) -> String:
	var a := OS.get_cmdline_user_args(); var k := a.find(ad)
	return a[k + i] if k >= 0 and k + i < a.size() else ""

func _ready() -> void:
	if _arg("--cekim") == "": return
	process_mode = PROCESS_MODE_ALWAYS
	process_priority = 1000
	t = JSON.parse_string(FileAccess.get_file_as_string(_arg("--cekim")))[_arg("--cekim", 2)]
	if _arg("--input") != "" and t.has("girdi"):       # ana sahne açılmadan girdi dosyasını yaz
		var g := FileAccess.open(_arg("--input"), FileAccess.WRITE); g.store_string(t.girdi); g.close()
	cikis = _arg("--cekim", 3)
	if _arg("--on") != "":       # önizleme: küçük, bulanıklıksız; "--on 2" bütün ekranı çeker (yer aramak için)
		boyut = Vector2i(405, 720) if _arg("--on") == "1" else Vector2i(426, 240); kalite = 0.8
	elif t.has("yatay"):         # mağaza videosu
		boyut = Vector2i(1920, 1080); ornek = 2; kalite = 0.9
	else:
		ornek = 2; kalite = 0.91
	f = FileAccess.open(cikis + ".mjpg", FileAccess.WRITE)
	olay = FileAccess.open(cikis + ".txt", FileAccess.WRITE)
	RenderingServer.frame_post_draw.connect(_cek)
	get_tree().node_added.connect(_gizle)

func _gizle(n: Node) -> void:        # sahne içi yazılar, hedef köşeleri ve ikmal işaretleri çekime girmesin
	if n is UcanYazi: n.visible = false
	elif n is Yazi or n is PatronTemel.HedefHalkasi or n is PatronTemel.ArenaKatmani: n.self_modulate.a = 0.0

func _kur() -> bool:
	vp = get_tree().root.find_child("Oyun", true, false)
	if vp == null: return false
	ek = vp.get_parent()
	kadraj = SubViewport.new(); kadraj.size = boyut; kadraj.disable_3d = true
	kadraj.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(kadraj)
	r1 = TextureRect.new(); r1.texture = vp.get_texture(); r1.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r1.stretch_mode = TextureRect.STRETCH_SCALE; r1.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r1.material = ek.mat.duplicate(); r1.material.set_shader_parameter("vinyet", 0.0)
	kadraj.add_child(r1)
	birik = SubViewport.new(); birik.size = boyut; birik.disable_3d = true
	birik.render_target_update_mode = SubViewport.UPDATE_ALWAYS; birik.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	add_child(birik)
	r2 = Sprite2D.new(); r2.texture = kadraj.get_texture(); r2.centered = false; birik.add_child(r2)
	var ses = get_node_or_null("/root/Ses")
	if ses: ses.yerel_efekt.connect(func(e): if hazir and not bitti: olay.store_line("%d %.4f %s" % [yazilan, saat, e]))
	return true

func _oku(l: Array, k: float) -> Array:        # anahtar karelerin yumuşak ara değeri
	if k <= l[0][0]: return l[0]
	for i in l.size() - 1:
		if k < l[i + 1][0]:
			var u: float = smoothstep(0.0, 1.0, (k - l[i][0]) / (l[i + 1][0] - l[i][0])); var s := [k]
			for j in range(1, l[i].size()):
				s.append(lerpf(l[i][j], l[i + 1][j], u) if l[i][j] is float else (l[i][j] if u < 0.5 else l[i + 1][j]))
			return s
	return l[-1]

func _hedef(ad: String) -> Vector2:
	var d = Dunya.aktif
	if ad == "o":
		for o in d.oyuncular:
			if is_instance_valid(o): return o.get_global_transform_with_canvas().origin + Vector2(0, -18)
	elif ad.begins_with("d:"):          # en yakın bu türden düşman (patron dahil)
		var en := 1e9; var p := Vector2.INF
		for e in get_tree().get_nodes_in_group("dusman"):
			if e is Node2D and str(e.get("tur")).begins_with(ad.substr(2)):
				var q: Vector2 = e.get_global_transform_with_canvas().origin
				if q.distance_to(Vector2(213, 120)) < en: en = q.distance_to(Vector2(213, 120)); p = q
		if p != Vector2.INF: return p
	return merkez if merkez != Vector2.INF else Vector2(213, 120)

func _process(delta: float) -> void:
	if t.is_empty() or bitti: return
	if kadraj == null and not _kur(): return
	if Dunya.aktif == null or not is_instance_valid(Dunya.aktif):
		bitti = hazir; return
	var kare: float = Dunya.aktif.frame + Engine.get_physics_interpolation_fraction()
	if hazir and kare < onceki - 5.0: bitti = true; return        # bölüm bitti, yenisi başladı
	onceki = kare
	if kare < t.bas - 40: return
	tur += 1
	for o in Dunya.aktif.oyuncular:
		if is_instance_valid(o): o.koruma = 0.0; o.atil_koruma = maxf(o.atil_koruma, 0.05)        # balon görünmesin, yine de vurulmasın
	var s := _oku(t.kam, kare)
	var h := _hedef(s[1]) if s[1] != "s" else Vector2.ZERO
	h += Vector2(s[2], s[3])
	var g := 1.0 - exp(-delta * float(t.get("takip", 5.0)))
	merkez = h if merkez == Vector2.INF else merkez.lerp(h, g)
	yakin = s[4]
	var a := kare / 60.0          # elde kamera: yavaş, küçük salınım
	var el := Vector2(sin(a * 2.1) + 0.6 * sin(a * 3.7 + 1.3), 0.8 * sin(a * 2.7 + 0.5) + 0.5 * sin(a * 4.3)) * float(t.get("el", 0.7))
	var k: float = boyut.y / 240.0 * yakin
	var yari := Vector2(boyut) / k / 2.0
	var m := (merkez + el).clamp(yari, Vector2(426, 240) - yari)
	r1.size = Vector2(426, 240) * k
	r1.position = Vector2(boyut) / 2.0 - m * k
	for p in ["kaynak", "efekt", "kenar", "bloom_ac", "bloom_guc"]: r1.material.set_shader_parameter(p, ek.mat.get_shader_parameter(p))
	r1.material.set_shader_parameter("olcek", maxf(k / ek.ic, 1.0))
	if not hazir and kare >= t.bas and tur > 6: hazir = true
	if not hazir: r2.modulate.a = 1.0; return
	if _arg("--on") == "2" and alt == 0: olay.store_line("K %d %d %d %d" % [yazilan, int(kare), int(Dunya.aktif.cam.x), int(Dunya.aktif.oyuncular[0].position.x)])
	saat += delta
	var adim := delta / float(_oku(t.hiz, kare)[1]) * FPS
	if _arg("--on") == "": ornek = clampi(int(0.5 / adim), 1, 8)        # yarım kare pozlama (180 derece örtücü)
	kalan += adim
	alt += 1
	r2.visible = alt <= ornek
	r2.modulate.a = 1.0 / mini(alt, ornek)
	if kare > t.son: bitti = true

func _cek() -> void:
	if not hazir: return
	if kalan >= 1.0 and not bitti:
		kalan -= 1.0; alt = 0; yazilan += 1
		f.store_buffer(birik.get_texture().get_image().save_jpg_to_buffer(kalite))
	if bitti:
		olay.store_line("SON %d" % yazilan); f.close(); olay.close(); t = {}; hazir = false
		get_tree().quit()
