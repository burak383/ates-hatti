## 12.45: bağlantı kopunca iki cihazda da görünen geri sayım. Süre dolarsa kalan oyuncu tek başına sürdürür ya da çıkar.
## Süre dolduktan sonra da bağlanma denemeleri sürer; eş dönerse oyun kaldığı adımdan devam eder.
extends Control

const SURE := 30000
var son := 0
var yerel
var _yazi: Label
var _alt: Label
var _dugmeler: Array[Button] = []


func kur(y) -> void:
	yerel = y
	hide()
	size = y.BOY
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kutu := Panel.new()
	kutu.add_theme_stylebox_override("panel", y._stil(Color("081120f2"), Color("ffca5e")))
	y._yer(kutu, Rect2(189, 130, 480, 182), self)
	_yazi = _satir(Rect2(199, 146, 460, 44), 27, y.ALTIN)
	_alt = _satir(Rect2(199, 190, 460, 34), 17, y.SOLUK)
	_dugmeler = [y._dugme("TEK BAŞINA SÜRDÜR", Rect2(209, 240, 270, 54), y.yalniz_sur, true, self),
		y._dugme("ÇIK", Rect2(491, 240, 158, 54), func(): y.bitir("Odadan ayrıldın.", false), false, self)]


func _satir(r: Rect2, boy: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_color", c)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	yerel._yer(l, r, self)
	return l


func basla() -> void:
	son = Time.get_ticks_msec() + SURE
	for b in _dugmeler:
		b.hide()
	show()
	_process(0)


func bit() -> void:
	hide()


func doldu() -> bool:
	return visible and Time.get_ticks_msec() >= son


func _process(_dt: float) -> void:
	if not visible:
		return
	var kalan := ceili((son - Time.get_ticks_msec()) / 1000.0)
	_yazi.text = "BAĞLANTI KOPTU, BEKLENİYOR %d" % kalan if kalan > 0 else "ARKADAŞIN DÖNMEDİ"
	_alt.text = "Oyun durdu. Bağlantı gelince kaldığı yerden sürer." if kalan > 0 else "Görevi tek başına bitirebilirsin."
	if kalan <= 0 and not _dugmeler[0].visible:
		for b in _dugmeler:
			b.show()
		_dugmeler[0].grab_focus()


## Dokunuş (Yerel.girdi). Düğmeye geldiyse true.
func tikla(p: Vector2) -> bool:
	for b in _dugmeler:
		if b.is_visible_in_tree() and b.get_global_rect().has_point(p):
			b.pressed.emit()
			return true
	return false
