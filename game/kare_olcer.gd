## v5.62: KARE ÖLÇER / FPS GÖSTERGESİ.
##  * AYARLAR > GÖRÜNTÜ VE SES > FPS GÖSTER (Ayar.fps_goster) ya da --fps-goster: sol üstte
##    FPS, son kare süresi, son 2 sn'nin en uzun karesi, >20 ms kare sayısı ve ekran hızı.
##  * --kare-log DOSYA: koşu boyunca her çizim karesinin gerçek süresini ölçer; çıkışta özet
##    (ortalama / en büyük / p99 / >20 ms sayısı / en kötü 12 kare) DOSYA'ya yazılır.
##    --kare-csv DOSYA: kare kare CSV; ekran kartı süresi, bölüm, bot payı ve Olcum olaylarıyla.
##    --kare-hedef N: ilk N kare ısınma sayılır, özet yalnız sonrasını kapsar (varsayılan 60).
## Kapalıyken (varsayılan) hiçbir şey yapmaz, _process bile çalışmaz.
class_name KareOlcer
extends CanvasLayer

var _son := 0
var _etiket: Label
var _bg: ColorRect
var _log := ""
var _csv: FileAccess = null
var _isinma := 60
var _kareler: Array = []          # [kare_no, ms, surec_ms, fizik_ms, dugum, nesne]
var _pencere: Array = []          # son ~2 sn (ms)
var _metin_zaman := 0.0
var _toplam_kare := 0
var _goster := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	_goster = Ayar.fps_goster or a.has("--fps-goster")
	var i := a.find("--kare-log")
	if i >= 0 and i + 1 < a.size():
		_log = a[i + 1]
	i = a.find("--kare-csv")
	if i >= 0 and i + 1 < a.size():
		_csv = FileAccess.open(a[i + 1], FileAccess.WRITE)
		if _csv:
			_csv.store_line("kare,ms,surec_ms,fizik_ms,dugum,nesne,bolum,gpu_ms,cizim,bot_ms,derleme,olay")
			Olcum.acik = true
			for v in _gorunumler():
				RenderingServer.viewport_set_measure_render_time(v, true)
	i = a.find("--kare-hedef")
	if i >= 0 and i + 1 < a.size():
		_isinma = int(a[i + 1])
	if _goster:
		_bg = ColorRect.new()
		_bg.color = Color(0, 0, 0, 0.55)
		_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bg)
		_etiket = Label.new()
		_etiket.add_theme_font_size_override("font_size", 22)
		_etiket.add_theme_color_override("font_color", Color("9cff9c"))
		_etiket.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_etiket)
	set_process(_goster or _log != "" or _csv != null)
	Ayar.degisti.connect(_ayar_degisti)
	_son = Time.get_ticks_usec()


func _gorunumler() -> Array:
	return [get_viewport().get_viewport_rid(), get_parent().vp.get_viewport_rid(), get_parent().arayuz_vp.get_viewport_rid()]


func _ayar_degisti() -> void:
	# AYARLAR'dan açılıp kapatılabilsin: düğümleri ilk açılışta kurmak yerine sahneyi yenile
	var yeni: bool = Ayar.fps_goster or OS.get_cmdline_user_args().has("--fps-goster")
	if yeni == _goster:
		return
	_goster = yeni
	if _goster and _etiket == null:
		_bg = ColorRect.new()
		_bg.color = Color(0, 0, 0, 0.55)
		_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_bg)
		_etiket = Label.new()
		_etiket.add_theme_font_size_override("font_size", 22)
		_etiket.add_theme_color_override("font_color", Color("9cff9c"))
		_etiket.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_etiket)
	if _etiket:
		_etiket.visible = _goster
		_bg.visible = _goster
	set_process(_goster or _log != "" or _csv != null)
	_son = Time.get_ticks_usec()


func _process(delta: float) -> void:
	var simdi := Time.get_ticks_usec()
	var ms := (simdi - _son) / 1000.0
	_son = simdi
	_toplam_kare += 1
	var surec := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var fizik := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var dugum := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var nesne := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	if _log != "" or _csv != null:
		if _csv:
			var gpu := 0.0
			for v in _gorunumler():
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(v)
			var bot := 0.0
			var olay := ""
			for o in Olcum.olaylar:
				if o[2] == "BOT girdi":
					bot += o[1]
				elif o[2] != "BOT plan":
					olay += "%s %.1f;" % [o[2], o[1]]
			Olcum.olaylar.clear()
			_csv.store_line("%d,%.3f,%.3f,%.3f,%d,%d,%d,%.3f,%d,%.1f,%d,%s" % [_toplam_kare, ms, surec, fizik, dugum, nesne, Olcum.bolum, gpu,
					int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), bot, int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS)), olay])
		if _toplam_kare > _isinma:
			_kareler.append([_toplam_kare, ms, surec, fizik, dugum, nesne])
	if _goster:
		_pencere.append(ms)
		if _pencere.size() > 240:
			_pencere.pop_front()
		_metin_zaman += delta
		if _metin_zaman >= 0.25 and _etiket:
			_metin_zaman = 0.0
			var en := 0.0
			var uzun := 0
			var top := 0.0
			for m in _pencere:
				en = maxf(en, m)
				top += m
				if m > 20.0:
					uzun += 1
			var ort := top / maxf(1.0, _pencere.size())
			_etiket.text = "%d FPS  %.1f ms  en uzun %.1f  >20ms: %d  [%d / %d Hz, %dp]" % [
				roundi(1000.0 / maxf(0.1, ort)), ms, en, uzun, EkranHizi.hedef_hz(), roundi(DisplayServer.screen_get_refresh_rate()), Ekran.ic * 240]
			var g := Ekran.guvenli_alan(Vector2(get_viewport().get_visible_rect().size))
			_etiket.position = g.position + Vector2(8, 4)
			_bg.position = _etiket.position - Vector2(6, 2)
			_bg.size = _etiket.size + Vector2(12, 4)


func _exit_tree() -> void:
	if _csv:
		_csv.close()
	if _log == "" or _kareler.is_empty():
		return
	var f := FileAccess.open(_log, FileAccess.WRITE)
	if f == null:
		return
	var n := _kareler.size()
	var ms_l: Array = []
	var top := 0.0
	var en := 0.0
	var s20 := 0
	var s10 := 0
	var sm := 0.0
	var fz := 0.0
	for k in _kareler:
		var m: float = k[1]
		ms_l.append(m)
		top += m
		en = maxf(en, m)
		if m > 20.0:
			s20 += 1
		if m > 10.0:
			s10 += 1
		sm = maxf(sm, k[2])
		fz = maxf(fz, k[3])
	ms_l.sort()
	var ort := top / n
	var p99: float = ms_l[mini(n - 1, int(n * 0.99))]
	var med: float = ms_l[n / 2]
	f.store_line("kare=%d  ort=%.2f ms  medyan=%.2f ms  p99=%.2f ms  en_buyuk=%.2f ms  >10ms=%d  >20ms=%d" % [n, ort, med, p99, en, s10, s20])
	f.store_line("surec_en_buyuk=%.2f ms  fizik_en_buyuk=%.2f ms  dugum_son=%d  nesne_son=%d" % [sm, fz, _kareler[n - 1][4], _kareler[n - 1][5]])
	var sirali := _kareler.duplicate()
	sirali.sort_custom(func(x, y): return x[1] > y[1])
	f.store_line("en kotu 12 kare (kare_no, ms, surec_ms, fizik_ms, dugum, nesne):")
	for j in mini(12, sirali.size()):
		var k: Array = sirali[j]
		f.store_line("  %d, %.2f, %.2f, %.2f, %d, %d" % [k[0], k[1], k[2], k[3], k[4], k[5]])
	f.close()
