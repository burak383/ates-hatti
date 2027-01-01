## Window root. The game itself (main.tscn) runs in a fixed 426x240 (16:9)
## SubViewport; this node scales that picture to the window:
##   * whole-number scaling wherever it fits exactly: 720p 3x, 1440p 6x,
##     4K (3840x2160) 9x - every game pixel is a clean square,
##   * in-between sizes (1080p = 4.5x) use "sharp bilinear" scaling: pixels
##     stay crisp and evenly sized, only their edges get a 1-px blend.
## kontroller.cfg [ekran] olcek="tam" uses only whole-number scaling (black
## borders on 1080p), olcek="keskin" (default) fills the screen.
## F11 / Alt+Enter toggles fullscreen, Esc pauses or goes back.
## v3.0 HD-2D: the game's 426x240 picture is rendered at a whole multiple of
## its size, as close to the screen as possible (720p 3x, 1080p 4x, 1440p
## 6x, 4K 9x): pixel art stays pixel art, but turned / scaled things,
## lights, glows and particles are drawn at screen resolution. The final
## shader (hd2d.gdshader) adds bloom, a colour grade and a vignette.
## AYARLAR > GRAFİK: KLASİK renders at 426x240 without effects.
class_name Ekran
extends Node

const OYUN := Vector2i(426, 240)
const EN_COK := 534            # 20:9 telefonun tamamı
const TAM := Rect2(-64, -16, 554, 272)      # 426x240'a göre çizilen karartma ve flaş her genişlikte ekranı kaplar

## 13.9: bölümde çizilen genişlik. 16:9'dan geniş ekranda iki yandan fazlası görünür; oyun kuralları 426 birimde kalır.
static var en := OYUN.x

var yerel
var vp: SubViewport
var resim: TextureRect
var mat: ShaderMaterial
var sadece_tam := false
## Internal render scale (1 = classic 426x240). Other code reads Ekran.ic.
static var ic := 1
## v3.0: the in-level HUD is drawn into its own transparent viewport on top,
## so lights, glow and the colour grade never touch it.
static var arayuz_vp: SubViewport
var arayuz: TextureRect
var mat_ui: ShaderMaterial
## v5.52: dokunmatik düğmeler (oyun/arayuz/dokunmatik.gd), pencerenin üstünde
var dokunmatik: Dokunmatik
var _cerceve := Cerceve.new()
var _pencere_secim := Vector2i.ZERO

# Resmin sığmadığı kenarlar: resmin bulanık aynası (kenar.gdshader). Yalnız boş kalan şeritler çizilir.
class Cerceve extends Node2D:
	var resim: Rect2

	func _init() -> void:
		material = ShaderMaterial.new()
		material.shader = preload("res://game/kenar.gdshader")

	func _draw() -> void:
		var tam := get_viewport_rect().size
		material.set_shader_parameter("yer", Vector4(resim.position.x, resim.position.y, resim.size.x, resim.size.y))
		for r: Rect2 in [Rect2(0, 0, resim.position.x, tam.y), Rect2(resim.end.x, 0, tam.x - resim.end.x, tam.y),
				Rect2(resim.position.x, 0, resim.size.x, resim.position.y), Rect2(resim.position.x, resim.end.y, resim.size.x, tam.y - resim.end.y)]:
			if r.size.x > 0.0 and r.size.y > 0.0:
				draw_rect(r, Color.WHITE)


func _ready() -> void:
	if TelefonOlcum.gerekli():
		add_child(TelefonOlcum.new())
	get_tree().auto_accept_quit = false
	_ayar_oku()
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is CanvasLayer:
			_ortala.call_deferred(n))
	Dil.denetimler()
	# v5.62 test: --pencere WxH (başsız koşuda 64x64 yerine telefon boyutu; dokunmatik testleri için)
	var pa := OS.get_cmdline_user_args()
	var pw := pa.find("--pencere")
	if pw >= 0 and pw + 1 < pa.size():
		var wh := pa[pw + 1].split("x")
		if wh.size() == 2:
			get_window().size = Vector2i(int(wh[0]), int(wh[1]))
			get_window().content_scale_size = Vector2i.ZERO
	var siyah := ColorRect.new()
	siyah.color = Color.BLACK
	siyah.set_anchors_preset(Control.PRESET_FULL_RECT)
	siyah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(siyah)
	add_child(_cerceve)
	vp = SubViewport.new()
	vp.name = "Oyun"
	vp.size = OYUN
	vp.size_2d_override = OYUN
	vp.size_2d_override_stretch = true
	vp.disable_3d = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.snap_2d_transforms_to_pixel = true
	# Dünya dönüşümünü tek kez hizala. Ölçekli ve dönen parçaların köşelerini
	# ayrı ayrı yuvarlamak genişliklerini bir piksel ileri geri oynatır.
	vp.snap_2d_vertices_to_pixel = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	resim = TextureRect.new()
	resim.texture = vp.get_texture()
	resim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	resim.stretch_mode = TextureRect.STRETCH_SCALE
	resim.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	resim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat = ShaderMaterial.new()
	mat.shader = preload("res://game/hd2d.gdshader")
	mat.set_shader_parameter("kaynak", Vector2(OYUN))
	mat.set_shader_parameter("oyun", Vector2(OYUN))
	resim.material = mat
	add_child(resim)
	arayuz_vp = SubViewport.new()
	arayuz_vp.name = "Arayuz"
	arayuz_vp.size = OYUN
	arayuz_vp.size_2d_override = OYUN
	arayuz_vp.size_2d_override_stretch = true
	arayuz_vp.disable_3d = true
	arayuz_vp.transparent_bg = true
	arayuz_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	arayuz_vp.snap_2d_transforms_to_pixel = true
	arayuz_vp.snap_2d_vertices_to_pixel = true
	arayuz_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(arayuz_vp)
	arayuz = TextureRect.new()
	arayuz.texture = arayuz_vp.get_texture()
	arayuz.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arayuz.stretch_mode = TextureRect.STRETCH_SCALE
	arayuz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat_ui = ShaderMaterial.new()
	mat_ui.shader = preload("res://game/hd2d.gdshader")
	mat_ui.set_shader_parameter("oyun", Vector2(OYUN))
	arayuz.material = mat_ui
	add_child(arayuz)
	var ana := preload("res://game/main.tscn").instantiate()
	vp.add_child(ana)
	# v5.52: dokunmatik katman (masaüstünde dokunmatik ekran / --dokunmatik-test yoksa görünmez)
	var kat := CanvasLayer.new()
	kat.layer = 50
	add_child(kat)
	dokunmatik = Dokunmatik.new()
	dokunmatik.ana = ana
	dokunmatik.ekran = self
	kat.add_child(dokunmatik)
	yerel = preload("res://game/yerel.gd").new()
	yerel.ekran = self
	yerel.ana = ana
	ana.yerel = yerel
	add_child(yerel)
	var olcer := KareOlcer.new()      # v5.62: FPS göstergesi / --kare-log
	add_child(olcer)
	EkranHizi.uygula()
	# Pil tasarrufu ve ekran modu değiştiğinde fizik hızı sabit kalır.
	if DisplayServer.get_name() != "headless":
		if not OS.has_feature("mobile"):
			_pencere_olc()      # kayıtlı çözünürlük ve oran
		var denetim := Timer.new()
		denetim.wait_time = 1.0
		denetim.ignore_time_scale = true
		add_child(denetim)
		denetim.timeout.connect(_otomatik_hiz)
		denetim.start()
	get_viewport().size_changed.connect(_yerlestir)
	_yerlestir()
	# test option: --pencere-resmi FILE FRAME saves the whole window once
	var a := OS.get_cmdline_user_args()
	var i := a.find("--pencere-resmi")
	if i >= 0 and i + 2 < a.size():
		_pencere_resmi(a[i + 1], int(a[i + 2]))
	# v5.61: --magaza-goruntu DIR [--magaza-ad NN] [--magaza-kare F[,F2...]]: pencereyi (gerçek çözünürlük) DIR/NN.png
	# (birden çok karede NN_F.png) kaydedip çıkar; aradaki kareler çizilmez, yalnız oynanır
	var mi := a.find("--magaza-goruntu")
	if mi >= 0 and mi + 1 < a.size():
		_magaza_goruntusu(a[mi + 1], a[a.find("--magaza-ad") + 1] if a.has("--magaza-ad") else "goruntu",
				a[a.find("--magaza-kare") + 1].split(",") if a.has("--magaza-kare") else PackedStringArray(["240"]))
	# test option (v5.32): --parlaklik FILE N writes the screen's mean relative
	# luminance for N frames ("kare,L"), for the photosensitivity measurement
	var pi := a.find("--parlaklik")
	if pi >= 0 and pi + 2 < a.size():
		_parlaklik_olc(a[pi + 1], int(a[pi + 2]))


func _parlaklik_olc(path: String, n: int) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_line("kare,L")
	for k in n:
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.resize(48, 27, Image.INTERPOLATE_BILINEAR)
		var top := 0.0
		for y in 27:
			for x in 48:
				var c := img.get_pixel(x, y)
				var lin: Array = [c.r, c.g, c.b]
				for j in 3:
					var v: float = lin[j]
					lin[j] = v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
				top += 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]
		f.store_line("%d,%.5f" % [k, top / (48.0 * 27.0)])
	f.close()
	Ses.guvenli_cikis()


func _magaza_goruntusu(klasor: String, ad: String, kareler: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(klasor)
	for k in kareler:
		RenderingServer.render_loop_enabled = false
		while Engine.get_physics_frames() < int(k) - 12:          # son 12 kare çizilir: ışık ve doku yerleşsin
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		await _pencere_resmi(klasor.path_join(ad + ("_" + k if kareler.size() > 1 else "") + ".png"), int(k))
	Ses.guvenli_cikis()


func _pencere_resmi(path: String, at_frame: int) -> void:
	while Engine.get_physics_frames() < at_frame:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _ayar_oku() -> void:
	sadece_tam = Ayar.olcek_tam
	if not Ayar.degisti.is_connected(_ayar_degisti):
		Ayar.degisti.connect(_ayar_degisti)


func _ayar_degisti() -> void:
	sadece_tam = Ayar.olcek_tam
	EkranHizi.sifirla()
	EkranHizi.uygula()
	_yerlestir()
	if not OS.has_feature("editor") and not OS.has_feature("mobile"):
		var w := get_window()
		var want := Window.MODE_FULLSCREEN if Ayar.tam_ekran else Window.MODE_WINDOWED
		if w.mode != want and (w.mode == Window.MODE_FULLSCREEN or w.mode == Window.MODE_WINDOWED):
			w.mode = want
			_pencere_secim = Vector2i(-1, 0)
		_pencere_olc()


## v12.21: pencere modunda seçilen çözünürlük ve biçim; masaüstüne sığmazsa oranı korunarak küçülür.
func _pencere_olc() -> void:
	var w := get_window()
	var secim := Vector2i(Ayar.cozunurluk, int(Ayar.oran_1610))
	if w.mode != Window.MODE_WINDOWED or secim == _pencere_secim:
		return
	_pencere_secim = secim
	var en := roundi(maxi(720, Ayar.COZUNURLUK[Ayar.cozunurluk]) * 16 / 9.0)
	var boy := roundi(en * (10 if Ayar.oran_1610 else 9) / 16.0)
	var alan := DisplayServer.screen_get_usable_rect(w.current_screen)
	var pay := minf(1.0, minf(alan.size.x / float(en), (alan.size.y - 40) / float(boy)))
	w.size = Vector2i(Vector2(en, boy) * pay)
	w.position = alan.position + (alan.size - w.size) / 2


## Fits the game picture into the window, centred, keeping 16:9.
var _hd := false
var _bit := 64
var _kis := 0
var _bolumde := false

func _process(_delta: float) -> void:
	if _bolumde != _bolum_acik() or _hd != Ayar.hd_etkin() or _bit != Ayar.evren_modu or _kis != EkranHizi.kis:
		_yerlestir()


## Bölümün üstünde açılan menü ve yazı katmanları (8 ve üstü) 426 birime göre dizilir, geniş resimde ortada durur.
func _ortala(k) -> void:
	if is_instance_valid(k) and k.layer >= 8 and k.get_viewport() == vp:
		k.offset.x = (en - OYUN.x) / 2.0


func _bolum_acik() -> bool:
	return vp.get_child_count() > 0 and is_instance_valid(vp.get_child(0).dunya) and FotoModu.aktif == null


## 12.31: 32, 16 ve 8 bit görünüm: oyun ve arayüz yine HD çizilir, bu görüntü alanı onları 426x240 piksele ve az renge indirir.
var bit_vp: SubViewport

func _bit_kur() -> void:
	bit_vp = SubViewport.new()
	bit_vp.size = OYUN
	bit_vp.disable_3d = true
	bit_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	add_child(bit_vp)
	for v: SubViewport in [vp, arayuz_vp]:
		var r := TextureRect.new()
		r.texture = v.get_texture()
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.size = OYUN
		r.material = ShaderMaterial.new()
		r.material.shader = preload("res://game/bit.gdshader")
		bit_vp.add_child(r)

func _yerlestir() -> void:
	_hd = Ayar.hd_etkin()
	_bit = Ayar.evren_modu
	_kis = EkranHizi.kis
	_bolumde = _bolum_acik()
	var bitli := _bit < 64
	if bitli and bit_vp == null:
		_bit_kur()
	if bit_vp:
		bit_vp.get_child(1).visible = not Dil.genis()
		bit_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if bitli else SubViewport.UPDATE_DISABLED
		for r in bit_vp.get_children():
			r.material.set_shader_parameter("bit", _bit)
			r.material.set_shader_parameter("palet", load("res://assets/hd/palet_%d.png" % _bit) if _bit < 32 else null)
	resim.texture = bit_vp.get_texture() if bitli else vp.get_texture()
	arayuz.visible = not bitli or Dil.genis()      # Japonca ve Korece küçük pikselde okunmaz: gösterge HD kalır
	var pencere_tam := get_viewport().get_visible_rect().size
	# v5.52: çentik / ana ekran çubuğu olan telefonlarda resim güvenli alana sığdırılır
	# (HUD de resmin içinde olduğundan çentiğin altında kalmaz); artan yer siyah bant.
	var alan := guvenli_alan(pencere_tam)
	var pencere := alan.size
	var k := minf(pencere.x / OYUN.x, pencere.y / OYUN.y)
	en = OYUN.x
	if _bolumde and _hd and not bitli and not sadece_tam and pencere_tam.x / pencere_tam.y > 1.8:
		alan = Rect2(alan.position.x, 0, alan.size.x, pencere_tam.y)      # gösterge çentiğe girmez, resim bütün ekrana yayılır
		k = minf(pencere_tam.y / OYUN.y, alan.size.x / OYUN.x)
		en = clampi(ceili(pencere_tam.x / k / 2.0) * 2, OYUN.x, mini(EN_COK, int(vp.get_child(0).dunya.level_size.x)))
	elif sadece_tam and k >= 1.0:
		k = floorf(k)
	elif absf(k - roundf(k)) < 0.01:
		k = roundf(k)
	var boyut := (Vector2(OYUN) * k).round()
	arayuz.size = boyut
	arayuz.position = (alan.position + (alan.size - boyut) / 2.0).floor()
	resim.size = Vector2(roundf(en * k), boyut.y)
	resim.position = arayuz.position - Vector2(roundf((resim.size.x - boyut.x) / 2.0), 0)
	_cerceve.resim = Rect2(resim.position, resim.size)
	_cerceve.material.set_shader_parameter("resim", resim.texture)
	_cerceve.queue_redraw()
	# HD tamponu (426x240'ın katı). Mantıksal koordinatlar, güvenli alan ve fizik değişmez.
	var yeni := Ayar.ic_azami()
	if bitli:
		yeni = mini(yeni, 3)
	elif Ayar.cozunurluk > 0:      # v12.21: oyuncunun seçtiği çözünürlük
		yeni = clampi(ceili(Ayar.COZUNURLUK[Ayar.cozunurluk] / 240.0 - .01), 3, 6 if OS.has_feature("mobile") else 9)
	else:
		# Masaüstünde YÜKSEK kalite pencereden 1,5 kat büyük çizer: ince dal, çim ve kenarlar basamaksız küçülür.
		var kat := 1.5 if Ayar.etkin_kalite() == 2 and not OS.has_feature("mobile") else 1.0
		yeni = clampi(ceili(k * kat - .01), mini(3, yeni), yeni)
	yeni = maxi(mini(yeni, 3), yeni - _kis)
	var boy := Vector2i(en, OYUN.y)
	if yeni != ic or vp.size != boy * yeni:
		ic = yeni
		vp.size = boy * ic
		vp.size_2d_override = boy
		if vp.get_child_count() > 0 and is_instance_valid(vp.get_child(0).dunya):
			vp.get_child(0).dunya.kamera.genislet()
		for n in vp.find_children("*", "CanvasLayer", true, false):
			_ortala(n)
		arayuz_vp.size = OYUN * ic
	var kat_ekran := 1 if bitli else ic
	var kalan := k / float(kat_ekran)
	mat.set_shader_parameter("kaynak", Vector2(boy * kat_ekran))
	mat.set_shader_parameter("oyun", Vector2(boy))
	mat.set_shader_parameter("olcek", maxf(kalan, 1.0))
	mat.set_shader_parameter("kenar", 0.0 if bitli else 1.0)
	mat.set_shader_parameter("efekt", 1.0 if _hd else 0.0)
	mat.set_shader_parameter("bloom_ac", 1.0 if Ayar.bloom_etkin() else 0.0)
	# v5.32: PARLAK IŞIKLAR: KISIK bloom'u da kısar (0,38 -> 0,14)
	mat.set_shader_parameter("bloom_guc", 0.14 if Erisim.isik_kisik() else 0.38)
	mat_ui.set_shader_parameter("kaynak", Vector2(OYUN * ic))
	mat_ui.set_shader_parameter("olcek", maxf(kalan, 1.0))
	for m in [mat, mat_ui]:
		m.set_shader_parameter("goz", Ayar.renk_gorusu)
	# whole-number scale (720p, 1440p, 4K): plain nearest pixels, exact
	var tam := absf(kalan - roundf(kalan)) < 0.01
	arayuz.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if tam else CanvasItem.TEXTURE_FILTER_LINEAR
	resim.texture_filter = arayuz.texture_filter if bitli else CanvasItem.TEXTURE_FILTER_LINEAR
	if dokunmatik:
		dokunmatik._yerlestir()      # v5.53: düğmeler resmin (HUD'un) yerine göre


## v5.52: pencere içinde güvenli alan (iPhone çentiği / ana ekran çubuğu dışı).
## Masaüstünde tüm pencere; test için --guvenli-alan x,y,w,h ile sahte alan verilebilir.
static func guvenli_alan(pencere: Vector2) -> Rect2:
	var tam := Rect2(Vector2.ZERO, pencere)
	var a := OS.get_cmdline_user_args()
	var i := a.find("--guvenli-alan")
	if i >= 0 and i + 1 < a.size():
		var p := a[i + 1].split(",")
		if p.size() == 4:
			return tam.intersection(Rect2(float(p[0]), float(p[1]), float(p[2]), float(p[3])))
	if OS.has_feature("mobile"):
		var r := Rect2(DisplayServer.get_display_safe_area())
		r.position -= Vector2(DisplayServer.window_get_position())
		if r.size.x > 0.0 and r.size.y > 0.0:
			var kes := tam.intersection(r)
			if kes.size.x > 0.0 and kes.size.y > 0.0:
				return kes
	return tam


## Pencere noktası -> oyun resmi koordinatı (426x240).
func oyun_noktasi(p: Vector2) -> Vector2:
	return (p - arayuz.position) / arayuz.size * Vector2(OYUN)


## Bölümdeki noktanın (kameraya göre) penceredeki yeri.
func pencere_noktasi(p: Vector2) -> Vector2:
	return resim.position + (p + Vector2(Kamera.kay, 0)) * resim.size.y / OYUN.y


## v5.57: Android geri tuşu ve arka plana geçiş
func _otomatik_hiz() -> void:
	EkranHizi.izle()
	EkranHizi.uygula()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_otomatik_hiz()
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		if vp and vp.get_child_count() > 0 and vp.get_child(0).dunya and not vp.get_child(0).dunya.tamam:
			vp.get_child(0).yer_birak()
		Ses.guvenli_cikis()
		return
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_liste_parmak = -1
	var oyun: Node = vp.get_child(0) if vp and vp.get_child_count() > 0 else null
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if yerel and yerel.acik:
			yerel.geri()
			return
		if oyun and oyun.has_method("geri"):
			oyun.geri()
	elif OS.has_feature("mobile") and (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT):
		if oyun and oyun.has_method("arka_plana_gecti"):
			oyun.arka_plana_gecti()


# Uzun listelerde parmak kalkana kadar seçimi beklet. Kaydırmak ayar değiştirmez.
var _liste_parmak := -1
var _liste_bas := Vector2.ZERO
var _liste_ekran: BaslikEkrani
var _liste_sayfa := ""
var _suruklendi := false


func _liste_girdisi(e: InputEvent) -> bool:
	if not (e is InputEventScreenTouch or e is InputEventScreenDrag):
		return false
	var sc = vp.get_child(0).get("screen") if vp.get_child_count() else null
	if e is InputEventScreenTouch and e.pressed:
		if not sc is BaslikEkrani or not sc.kaydirilabilir():
			return false
		if _liste_parmak >= 0:
			return true
		_liste_parmak = e.index
		_liste_bas = oyun_noktasi(e.position)
		_liste_ekran = sc
		_liste_sayfa = sc.sayfa
		_suruklendi = false
		return true
	if e.index != _liste_parmak:
		return false
	if not is_instance_valid(_liste_ekran) or sc != _liste_ekran or sc.sayfa != _liste_sayfa:
		_liste_parmak = -1
		return true
	var p := oyun_noktasi(e.position)
	var dy := _liste_bas.y - p.y
	if absf(dy) > 9.0:
		_suruklendi = true
	if absf(dy) >= 17.0:
		var adim := int(dy / 17.0)
		_liste_ekran.kaydir(adim)
		_liste_bas.y -= adim * 17.0
	if e is InputEventScreenTouch:
		_liste_parmak = -1
		if not _suruklendi and not e.canceled and p.distance_to(_liste_bas) < 12.0:
			_liste_ekran.tikla(p)
	return true


func _input(event: InputEvent) -> void:
	if FotoModu.aktif:
		FotoModu.aktif.girdi(event)
		get_viewport().set_input_as_handled()
		return
	if yerel and is_instance_valid(yerel.ana) and is_instance_valid(yerel.ana.dunya):
		var paylasim = yerel.ana.dunya.paylasim
		if paylasim!=null and paylasim.girdi(event,self):
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(yerel.mesaj) and yerel.mesaj.girdi(event,self):
			get_viewport().set_input_as_handled()
			return
	if yerel and yerel.acik:
		if yerel.girdi(event):
			get_viewport().set_input_as_handled()
		if yerel.panel.visible or yerel.konuk() or get_viewport().is_input_handled():
			return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_UP,KEY_DOWN,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and not event.alt_pressed:
		var ana = vp.get_child(0) if vp.get_child_count() else null
		if ana and ana.has_method("mola_tusu") and ana.mola_tusu(event.keycode):
			get_viewport().set_input_as_handled()
			return
	if event is InputEventJoypadButton and event.pressed:      # 12.46: mola menüsü oyun koluyla da gezilir
		var ana = vp.get_child(0)
		var tus: int = {JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN, JOY_BUTTON_A: KEY_ENTER}.get(event.button_index, 0)
		if tus > 0 and ana.has_method("mola_tusu") and ana.mola_tusu(tus):
			get_viewport().set_input_as_handled()
			return
	# v5.52: dokunma (ve fare) -> önce dokunmatik düğmeler, sonra menü satırları
	var dokun := event is InputEventScreenTouch or event is InputEventScreenDrag
	if dokun and dokunmatik and dokunmatik.girdi(event):
		get_viewport().set_input_as_handled()
		return
	if dokun and _liste_girdisi(event):
		get_viewport().set_input_as_handled()
		return
	var p := Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		p = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		p = event.position
	else:
		return
	var oyun: Node = vp.get_child(0) if vp.get_child_count() > 0 else null
	if oyun and oyun.has_method("menu_tikla") and oyun.menu_tikla(oyun_noktasi(p)):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		Ayar.tam_ekran = w.mode == Window.MODE_FULLSCREEN
		_pencere_secim = Vector2i(-1, 0)
		_pencere_olc()
		Ayar.kaydet()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_ESCAPE:
		# Esc hiçbir ekranda masaüstü uygulamasını kapatmamalı.
		var oyun: Node = vp.get_child(0) if vp.get_child_count() > 0 else null
		if oyun and oyun.has_method("esc"):
			oyun.esc()
		get_viewport().set_input_as_handled()
