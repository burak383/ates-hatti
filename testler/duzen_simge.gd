extends Node
## Bölüm düzenleyicinin simgeleri (12.52): düşman, düzenek, eşya ve patronları oyunun kendisine çizdirip saydam PNG olarak kaydeder.
##   DISPLAY=:99 godot --path . --rendering-driver opengl3 --fixed-fps 60 --resolution 852x480 res://testler/duzen_simge.tscn -- --sessiz --windowed --menu --kalite orta --cikti /tmp/simge [--yalniz R,N,boss_tank]
## Sonra: python3 araclar/grafik/hd_oto/duzen_simge.py /tmp/simge   (assets/hd/duzen atlası)

const PX := 8                     # 1 birim = 8 piksel
var _ana
var _ekran
var _cikti := ""
var _yer := {}


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var a := OS.get_cmdline_user_args()
	_cikti = a[a.find("--cikti") + 1]
	var yalniz: Array = Array(a[a.find("--yalniz") + 1].split(",")) if a.has("--yalniz") else []
	DirAccess.make_dir_recursive_absolute(_cikti)
	_ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(_ekran)
	_ana = _ekran.vp.get_child(0)
	await _bekle(30)
	_ana.duzen = DuzenOturum.new()
	_ana.duzen.ana = _ana
	var harfler := []
	for s in [1, 2, 3]:
		for o in DuzenListe.PALET[s]:
			if DuzenListe.tur(o) != [] and not o in ["@", "Q", "D", "H", ">", "<"] and (yalniz.is_empty() or o in yalniz):
				harfler.append(o)
	if not harfler.is_empty():
		var v := DuzenVeri.new(120, 20)
		v.doldur(Rect2i(0, 16, 120, 4), "#")
		v.doldur(Rect2i(100, 16, 20, 3), "~")
		v._yaz(4, 15, "*")
		await _oyna(v)
		for o in harfler:
			await _tek(o)
	for t in DuzenListe.PATRON.keys() + DuzenListe.ARA.keys():
		if t != "" and (yalniz.is_empty() or t in yalniz):
			await _patron(t)
	var f := FileAccess.open(_cikti + "/yer.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(_yer))
	f.close()
	print("SIMGE ", _yer.size())
	get_tree().quit()


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _oyna(v: DuzenVeri, bas := Vector2i(-1, -1)) -> void:
	RenderingServer.render_loop_enabled = false
	_ana.duzen.oynanan = v
	_ana.duzen._bas = bas
	_ana.oyun_modu = "duzen"
	_ana._start_level()
	_ana.dunya.god_mode = true
	await _bekle(30)
	_ana.dunya.oyuncular[0].koruma = 9999.0


func _tek(o: String) -> void:
	var d = _ana.dunya
	var t := DuzenListe.tur(o)
	var havada: bool = o in ["U", "W", "Y", "O", "A", "[", "Ü", "]", "Ö", "}", "'"]
	var suda: bool = o in ["P", "\""]
	d.isinla(Vector2(1500.0 if suda else 160.0, 250.0))
	await _bekle(4)
	var p := Vector2(d.cam.x + (270.0 if not suda else 1700.0 - d.cam.x), 120.0 if havada else 247.0)
	var e = d.dogur(t[0], p, t[1])
	await _bekle({"flying_capsule": 90, "turret": 80, "yumurta_taret": 60, "alev_jeti": 75, "gaz_bacasi": 60, "kiris": 110}.get(t[0], 26))
	if o == "K":      # üstünden geçilince çıkar
		d.oyuncular[0].global_position.x = p.x - 24.0
		await _bekle(34)
	elif o == "P":      # suyun üstüne fırlayınca
		for i in 400:
			await _bekle(1)
			if e.global_position.y < p.y - 22.0:
				break
	if not is_instance_valid(e):
		print("YOK ", o, " ", t)
		return
	await _cek(e, o, Vector2(e.global_position.x, e.global_position.y if havada or t[0] in ["asansor", "yatay_platform"] else p.y))
	e.queue_free()
	d.mermileri_sil()
	for m in d.aktorler.get_children():
		if not m is Oyuncu:
			m.queue_free()
	await _bekle(3)


func _patron(t: String) -> void:
	var ara := t.begins_with("ara_")
	var v := DuzenVeri.new(80, 20)
	v.ayar.tema = "karantina" if ara else "gunbatimi"
	v.doldur(Rect2i(0, 16, 80, 4), "#")
	v._yaz(4, 15, "*")
	v.patron_sec(t, ara)
	if ara:
		v._yaz(40, 15, ".")
		v._yaz(66, 15, "Q")
	var yer := v.bul("Q" if ara else "@")
	await _oyna(v, Vector2i(yer.x - 24, 15))
	var d = _ana.dunya
	var n := 0
	while n < 1500 and not (d.patron and d.patron.evre >= 1):
		n += 1
		if d.patron == null:
			d.oyuncular[0].global_position.x += 1.0
		await get_tree().physics_frame
	if not d.patron or d.patron.evre < 1:
		print("GELMEDI ", t)
		return
	await _bekle(170 if t in ["boss_kum_solucani", "boss_kanal_yiyici"] else 12)
	print("PATRON ", t, " ", n, " kare, konum ", d.patron.global_position - Vector2(yer) * 16.0)
	await _cek(d.patron, t, Vector2(yer) * 16.0 + Vector2(8, 7))


## Yalnız `e` görünürken saydam zeminde fotoğraf; `yer.json` fotoğrafın işarete göre yerini tutar.
func _cek(e: Node2D, ad: String, isaret: Vector2) -> void:
	var d = _ana.dunya
	d.duraklat(true)
	var gizli := []
	if "_sahne" in e and e._sahne:
		e._sahne.hide()
	for c in d.get_children() + d.aktorler.get_children():
		if c != d.aktorler and c != e and "visible" in c and c.visible and not c is Camera2D:
			c.visible = false
			gizli.append(c)
	var eski: Vector2i = _ekran.vp.size
	_ekran.vp.size = Ekran.OYUN * PX
	_ekran.vp.transparent_bg = true
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	var im: Image = _ekran.vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	var dosya := "%04x" % ad.unicode_at(0) if ad.length() == 1 else ad
	im.save_png("%s/%s.png" % [_cikti, dosya])
	var kam: Vector2 = d.kamera.global_position
	_yer[ad] = [dosya, isaret.x - kam.x, isaret.y - kam.y]
	print("CEKILDI ", ad)
	RenderingServer.render_loop_enabled = false
	_ekran.vp.size = eski
	_ekran.vp.transparent_bg = false
	for c in gizli:
		c.visible = true
	d.duraklat(false)
