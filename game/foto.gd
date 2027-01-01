## 12.46: FOTOĞRAF MODU. Duraklatılmış bölümde gösterge kalkar; yakınlaştır, kaydır, görünümü ve rengi seç, tek dokunuşla
## 4K resim kaydet, paylaş. Oyunun durumuna dokunmaz, çevrimiçi oyunda açılmaz.
class_name FotoModu
extends CanvasLayer

const OYUN := Vector2(426, 240)
const TONLAR := ["KENDİ RENGİ", "SICAK", "SOĞUK", "SİYAH BEYAZ", "SİNEMA"]
const BITLER := [64, 32, 16, 8]
const YAKIN_EN_COK := 4.0
const KLASOR := "Line of Fire"

static var aktif: FotoModu

var ekran: Ekran
var dunya: Dunya
var yakin := 1.0
var kay := Vector2.ZERO          # görüntünün sol üstü (oyun birimi, yakınlaştırılmış)
var ton := 0
var logo := true
var mesgul := false
var kayit := ""                  # son resmin dosyası (Android'de içerik adresi)
var _uri                         # Android: MediaStore adresi
var _eski_bit := 64
var _arac := Arac.new()
var _ton := ColorRect.new()
var _logo := Sprite2D.new()
var _parmak := {}
var _suruklendi := false


## Alttaki düğmeler, 426x240 oyun biriminde.
class Arac extends Node2D:
	var m: FotoModu
	var dugmeler: Array = []      # [kimlik, alan, yazı]
	var secili := 5
	var mesaj := Yazi.new()

	func _ready() -> void:
		var x := 6.0
		for d in [["geri", 44, "GERİ"], ["uzak", 26, "-"], ["yakin", 26, "+"], ["gorunum", 60, ""], ["renk", 84, ""], ["cek", 74, "FOTOĞRAF ÇEK"], ["logo", 40, "LOGO"], ["paylas", 46, "PAYLAŞ"]]:
			var y := Yazi.new()
			y.hiza = Yazi.Hiza.ORTA
			y.cerceve = false
			y.golge = true
			add_child(y)
			dugmeler.append([d[0], Rect2(x, 212, d[1], 24), y, d[2]])
			x += d[1] + 2.0
		mesaj.hiza = Yazi.Hiza.ORTA
		mesaj.position = Vector2(213, 194)
		add_child(mesaj)
		yenile()

	func yenile() -> void:
		for i in dugmeler.size():
			var d: Array = dugmeler[i]
			match d[0]:
				"gorunum": d[3] = "HD" if Ayar.evren_modu == 64 else "%d BİT" % Ayar.evren_modu
				"renk": d[3] = TONLAR[m.ton]
				"paylas": d[3] = "PAYLAŞ" if OS.get_name() == "Android" else "KLASÖR"
			var y: Yazi = d[2]
			var r: Rect2 = d[1]
			y.text = d[3]
			y.visible = d[0] != "paylas" or m.kayit != ""
			y.color = Color("ffe6a6") if i == secili else Color("dfe9f6")
			y.scale = Vector2.ONE * minf(1.0, (r.size.x - 8.0) / maxf(1.0, Yazi.width_of(d[3])))
			y.position = Vector2(r.get_center().x, r.get_center().y - 5.0 * y.scale.y)
		queue_redraw()

	func _draw() -> void:
		for i in dugmeler.size():
			if dugmeler[i][2].visible:
				BaslikEkrani.Cizim.ciz(self, "secili" if i == secili or dugmeler[i][0] == "cek" else "yarim", dugmeler[i][1], Color.WHITE if i == secili else Color(0.86, 0.86, 0.9))


static func ac(ekran_: Ekran, dunya_: Dunya) -> void:
	if aktif == null and dunya_.duraklatildi:
		aktif = FotoModu.new()
		aktif.ekran = ekran_
		aktif.dunya = dunya_
		ekran_._yerlestir()      # fotoğraf 16:9 çekilir
		ekran_.add_child(aktif)


func _ready() -> void:
	layer = 60
	_eski_bit = Ayar.evren_modu
	dunya.hud.visible = false
	ekran.dokunmatik.visible = false
	_ton.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ton.material = ShaderMaterial.new()
	_ton.material.shader = preload("res://game/foto_ton.gdshader")
	add_child(_ton)
	_logo.texture = load("res://assets/hd/menu/logo_%s.webp" % ("tr" if Dil.turkce() else "en"))
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_logo.modulate.a = 0.92
	add_child(_logo)
	_arac.m = self
	add_child(_arac)
	get_viewport().size_changed.connect(_yerlestir)
	_yerlestir()
	_mesaj("SÜRÜKLE: KAYDIR   İKİ PARMAK: YAKINLAŞTIR" if Dil.dokunmatik else "YÖN TUŞLARI: SEÇ, YAKINLAŞTIR   SHIFT: KAYDIR")


func _exit_tree() -> void:
	ekran.vp.global_canvas_transform = Transform2D.IDENTITY
	if Ayar.evren_modu != _eski_bit:
		Ayar.evren_modu = _eski_bit
	if is_instance_valid(dunya) and dunya.hud:
		dunya.hud.visible = true
	ekran.dokunmatik.visible = true
	aktif = null


func _yerlestir() -> void:
	var r := Rect2(ekran.resim.position, ekran.resim.size)
	var k := r.size.x / OYUN.x
	_arac.transform = Transform2D(0.0, Vector2(k, k), 0.0, r.position)
	_ton.position = r.position
	_ton.size = r.size
	_logo_yeri(_logo, r)


func _logo_yeri(s: Sprite2D, r: Rect2) -> void:
	var en := r.size.x * 0.17
	s.scale = Vector2.ONE * en / s.texture.get_width()
	s.position = r.end - Vector2(en * 0.5 + r.size.x * 0.015, s.texture.get_height() * s.scale.y * 0.5 + r.size.x * (0.015 if ton != 4 else 0.055))


func _guncelle() -> void:
	kay = kay.clamp(OYUN * (1.0 - yakin), Vector2.ZERO)
	ekran.vp.global_canvas_transform = Transform2D(0.0, Vector2(yakin, yakin), 0.0, kay)
	_ton.material.set_shader_parameter("ton", ton)
	_ton.visible = ton > 0
	_logo.visible = logo
	_yerlestir()
	_arac.yenile()


## `p` (oyun birimi) yerinde kalacak biçimde yakınlaştırır; verilmezse kahramana yaklaşır.
func _yaklas(kat: float, p := Vector2.INF) -> void:
	if p == Vector2.INF:
		p = (dunya.oyuncular[0].global_position - dunya.cam - Vector2(0, 20)).clamp(Vector2.ZERO, OYUN) * yakin + kay
	var yeni := clampf(yakin * kat, 1.0, YAKIN_EN_COK)
	kay = p - (p - kay) * (yeni / yakin)
	yakin = yeni
	_guncelle()


func _mesaj(s: String) -> void:
	_arac.mesaj.text = s
	_arac.mesaj.scale = Vector2.ONE * minf(1.0, 410.0 / maxf(1.0, Yazi.width_of(s)))
	_arac.mesaj.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(_arac.mesaj, "modulate:a", 0.0, 0.6)


func sec(id: String) -> void:
	if mesgul:
		return
	Ses.play("menu")
	match id:
		"geri":
			queue_free()
		"uzak":
			_yaklas(1.0 / 1.25)
		"yakin":
			_yaklas(1.25)
		"gorunum":
			Ayar.evren_modu = BITLER[(BITLER.find(Ayar.evren_modu) + 1) % 4]
			_guncelle()
		"renk":
			ton = (ton + 1) % TONLAR.size()
			_guncelle()
		"logo":
			logo = not logo
			_guncelle()
		"cek":
			_cek()
		"paylas":
			_paylas()


## Ekran._input'tan bütün girdiler buraya gelir; oyuna hiçbiri geçmez.
func girdi(e: InputEvent) -> void:
	if mesgul:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_yaklas(1.1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1, ekran.oyun_noktasi(e.position))
	elif e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION):
		var no: int = e.index if e is InputEventScreenTouch else -1
		if e.pressed:
			if _parmak.is_empty():
				_suruklendi = false
			_parmak[no] = ekran.oyun_noktasi(e.position)
		else:
			_parmak.erase(no)
			if not _suruklendi and _parmak.is_empty() and not e.is_canceled():
				_dokun(ekran.oyun_noktasi(e.position))
	elif e is InputEventScreenDrag or (e is InputEventMouseMotion and _parmak.has(-1)):
		_surukle(e.index if e is InputEventScreenDrag else -1, ekran.oyun_noktasi(e.position))
	elif e is InputEventKey or e is InputEventJoypadButton or e is InputEventJoypadMotion:
		_tus(e)


func _dokun(p: Vector2) -> void:
	for i in _arac.dugmeler.size():
		var d: Array = _arac.dugmeler[i]
		if d[2].visible and d[1].grow_individual(1, 5, 1, 4).has_point(p):
			_arac.secili = i
			_arac.yenile()
			sec(d[0])
			return


func _surukle(no: int, p: Vector2) -> void:
	if not _parmak.has(no):
		return
	var once: Vector2 = _parmak[no]
	if _parmak.size() == 1:
		if not _suruklendi and p.distance_to(once) < 4.0:
			return
		_suruklendi = true
		kay += p - once
	elif _parmak.size() == 2:
		_suruklendi = true
		var oteki: Vector2 = _parmak.values()[1 - _parmak.keys().find(no)]
		var eski := maxf(4.0, once.distance_to(oteki))
		_yaklas(p.distance_to(oteki) / eski, (p + oteki) * 0.5)
	_parmak[no] = p
	_guncelle()


func _tus(e: InputEvent) -> void:
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
		if absf(e.axis_value) > 0.3:
			kay -= (Vector2.RIGHT if e.axis == JOY_AXIS_RIGHT_X else Vector2.DOWN) * e.axis_value * 4.0
			_guncelle()
		return
	if e.is_echo() and not (e is InputEventKey):
		return
	var kaydir: bool = e is InputEventKey and e.shift_pressed
	for a in [["left", Vector2.RIGHT], ["right", Vector2.LEFT], ["up", Vector2.DOWN], ["down", Vector2.UP]]:
		if e.is_action_pressed(a[0], true):
			if kaydir:
				kay += a[1] * 8.0
				_guncelle()
			elif a[1].x != 0.0:
				var n := _arac.dugmeler.size() - int(kayit == "")
				_arac.secili = wrapi(_arac.secili - int(a[1].x), 0, n)
				Ses.play("menu")
				_arac.yenile()
			else:
				_yaklas(1.15 if a[0] == "up" else 1.0 / 1.15)
			return
	if e.is_echo():
		return
	if e.is_action_pressed("select") or (e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE) or e.is_action_pressed("fire"):
		sec("geri")
	elif e.is_action_pressed("jump") or e.is_action_pressed("start"):
		sec(_arac.dugmeler[_arac.secili][0])


# ------------------------------------------------------------- resim ----

## 3840x2160 resim. Belleği 3,5 GB'tan az telefonda 2560x1440.
static func boyut() -> Vector2i:
	var ram: int = OS.get_memory_info().physical
	return Vector2i(2560, 1440) if OS.has_feature("mobile") and ram > 0 and ram < 3500000000 else Vector2i(3840, 2160)


func resim() -> Image:
	var b := boyut()
	var kat := b.y / 240
	var bitli := Ayar.evren_modu < 64
	var eski := ekran.vp.size
	if not bitli:
		ekran.vp.size = Ekran.OYUN * kat
	var fvp := SubViewport.new()
	fvp.size = b
	fvp.disable_3d = true
	fvp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var r := TextureRect.new()
	r.texture = ekran.resim.texture
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.size = b
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if bitli else CanvasItem.TEXTURE_FILTER_LINEAR
	r.material = ekran.mat.duplicate()
	r.material.set_shader_parameter("kaynak", Vector2(Ekran.OYUN * (1 if bitli else kat)))
	r.material.set_shader_parameter("olcek", float(kat) if bitli else 1.0)
	fvp.add_child(r)
	if ton > 0:
		var t := ColorRect.new()
		t.size = b
		t.material = _ton.material
		fvp.add_child(t)
	if logo:
		var l := _logo.duplicate()
		fvp.add_child(l)
		_logo_yeri(l, Rect2(Vector2.ZERO, b))
	add_child(fvp)
	for i in 3:      # yeni boy bir karede çizilir, sonraki karede okunur
		await RenderingServer.frame_post_draw
	var im := fvp.get_texture().get_image()
	fvp.queue_free()
	ekran.vp.size = eski
	im.convert(Image.FORMAT_RGB8)
	return im


func _cek() -> void:
	mesgul = true
	_arac.visible = false
	Ses.play("weapon")
	if OS.get_name() == "iOS":      # sistemde resim kaydetme yolu yok: temiz ekran bırakılır, telefonun kendi görüntüsü alınır
		await get_tree().create_timer(6.0, true, false, true).timeout
		_arac.visible = true
		mesgul = false
		return
	var im := await resim()
	var ad := "LineOfFire_%s.jpg" % Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")
	kayit = _android_kaydet(im.save_jpg_to_buffer(0.95), ad) if OS.get_name() == "Android" else _dosyaya(im, ad)
	_arac.visible = true
	mesgul = false
	_mesaj("%d x %d KAYDEDİLDİ" % [im.get_width(), im.get_height()] if kayit != "" else "RESİM KAYDEDİLEMEDİ")
	if kayit != "":
		_arac.secili = _arac.dugmeler.size() - 1
	_arac.yenile()


func _dosyaya(im: Image, ad: String) -> String:
	var k := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	k = (k if k != "" and not Kayit.yazma_kapali() else OS.get_user_data_dir()).path_join(KLASOR)
	if DirAccess.make_dir_recursive_absolute(k) != OK:
		return ""
	return k.path_join(ad) if im.save_jpg(k.path_join(ad), 0.95) == OK else ""


## Android 10+: resim galeriye (Pictures/Line of Fire) izin istemeden yazılır.
func _android_kaydet(jpg: PackedByteArray, ad: String) -> String:
	if not Engine.has_singleton("AndroidRuntime"):
		return ""
	var cozucu = Engine.get_singleton("AndroidRuntime").getActivity().getContentResolver()
	var d = JavaClassWrapper.wrap("android.content.ContentValues").ContentValues()
	d.put("_display_name", ad)
	d.put("mime_type", "image/jpeg")
	d.put("relative_path", "Pictures/" + KLASOR)
	_uri = cozucu.insert(JavaClassWrapper.wrap("android.provider.MediaStore$Images$Media").EXTERNAL_CONTENT_URI, d)
	if _uri == null:
		return ""
	var akis = cozucu.openOutputStream(_uri)
	if akis == null:
		return ""
	akis.write(jpg)
	akis.close()
	return str(_uri.toString())


func _paylas() -> void:
	if kayit == "":
		return
	if OS.get_name() != "Android":
		OS.shell_show_in_file_manager(kayit)
		return
	var Niyet = JavaClassWrapper.wrap("android.content.Intent")
	var n = Niyet.Intent()
	n.setAction(Niyet.ACTION_SEND)
	n.setType("image/jpeg")
	n.putExtra(Niyet.EXTRA_STREAM, _uri)
	n.addFlags(1)      # FLAG_GRANT_READ_URI_PERMISSION
	Engine.get_singleton("AndroidRuntime").getActivity().startActivity(Niyet.createChooser(n, KLASOR))
