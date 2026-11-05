## v5 motoru: geçici gösterge (Faz 5'te asıl HUD buraya taşınacak).
## Her oyuncu için can, kalp (zırh), silah harfi ve ısı çubuğu; ortada
## puan; bölüm adı, kısa notlar ve duraklama yazısı.
class_name MiniHud
extends CanvasLayer

var dunya
var _puan: Yazi
var _oyuncu: Array = []            # Yazi
var _orta: Yazi
var _alt: Yazi
var _not: Yazi
var _cizim: Node2D
var _orta_sure := 0.0
var _not_sure := 0.0


func _ready() -> void:
	layer = 10
	_cizim = Node2D.new()
	_cizim.draw.connect(_ciz)
	add_child(_cizim)
	_puan = _yazi(Vector2(Dunya.VIEW.x / 2.0, 6), Yazi.Hiza.ORTA)
	for i in dunya.oyuncular.size():
		_oyuncu.append(_yazi(Vector2(6 if i == 0 else Dunya.VIEW.x - 6, 6),
			Yazi.Hiza.SOL if i == 0 else Yazi.Hiza.SAG))
	_orta = _yazi(Vector2(Dunya.VIEW.x / 2.0, 92), Yazi.Hiza.ORTA)
	_orta.boyut = Yazi.BUYUK
	_alt = _yazi(Vector2(Dunya.VIEW.x / 2.0, 112), Yazi.Hiza.ORTA)
	_not = _yazi(Vector2(Dunya.VIEW.x / 2.0, 200), Yazi.Hiza.ORTA)
	_not.color = Color("ffe08a")


func _yazi(p: Vector2, h: int) -> Yazi:
	var y := Yazi.new()
	y.position = p
	y.hiza = h
	add_child(y)
	return y


func baslik(a: String, b: String) -> void:
	_orta.text = a
	_alt.text = b
	_orta_sure = 2.5


func not_goster(t: String) -> void:
	_not.text = t
	_not_sure = 2.5


func uyari(b) -> void:
	_orta.text = "UYARI!"
	_alt.text = b.boss_adi if "boss_adi" in b else ""
	_orta.color = Color("ff5a4a")
	_orta_sure = 2.0


func duraklama(acik: bool) -> void:
	_orta.text = "DURAKLATILDI" if acik else ""
	_alt.text = "SELECT: MENÜ" if acik else ""
	_orta_sure = 9999.0 if acik else 0.0


func yenile() -> void:
	var dt := 1.0 / 60.0
	_puan.text = "%07d" % dunya.puan
	for i in _oyuncu.size():
		var o = dunya.oyuncular[i]
		var harf: String = Silahlar.al(o.silah_no).harf
		_oyuncu[i].text = "%dP x%d %s%s" % [i + 1, maxi(o.canlar, 0), harf, "+" if o.hizli else ""]
	if _orta_sure > 0.0:
		_orta_sure -= dt
		if _orta_sure <= 0.0:
			_orta.color = Color.WHITE
			_orta.text = ""
			_alt.text = ""
	if _not_sure > 0.0:
		_not_sure -= dt
		if _not_sure <= 0.0:
			_not.text = ""
	_cizim.queue_redraw()


func _ciz() -> void:
	var b = dunya.patron
	if b != null and is_instance_valid(b) and b.evre >= 1:
		var r := Rect2(Dunya.VIEW.x / 2.0 - 100, Dunya.VIEW.y - 12, 200, 5)
		_cizim.draw_rect(r.grow(1), Color(0.06, 0.03, 0.12))
		_cizim.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(float(b.hp) / maxf(1.0, b.max_hp), 0.0, 1.0), r.size.y)),
			Color("ff4a5a"))
	for i in dunya.oyuncular.size():
		var o = dunya.oyuncular[i]
		var x := 6.0 if i == 0 else Dunya.VIEW.x - 6.0 - 60.0
		# kalpler
		for k in o.can.en_cok:
			var r := Rect2(x + k * 8.0, 18, 6, 6)
			_cizim.draw_rect(r, Color("ff5a6a") if k < o.can.kalan else Color(0.25, 0.2, 0.3))
		# ısı çubuğu
		if Ayar.isi_sistemi:
			var t: Tabanca = o.tabanca
			var bar := Rect2(x, 27, 60, 4)
			_cizim.draw_rect(bar.grow(1), Color(0.06, 0.03, 0.12))
			var renk := Color("8ae0ff").lerp(Color("ff6a3a"), t.isi / 100.0)
			_cizim.draw_rect(Rect2(bar.position, Vector2(bar.size.x * t.isi / 100.0, bar.size.y)), renk)
			if t.kilit > 0.0:
				var p := t.pencere
				_cizim.draw_rect(Rect2(bar.position.x + bar.size.x * p.x, bar.position.y - 1,
					bar.size.x * (p.y - p.x), bar.size.y + 2), Color(1, 1, 1, 0.35))
				_cizim.draw_rect(Rect2(bar.position.x + bar.size.x * t.isaret() - 1, bar.position.y - 2, 2,
					bar.size.y + 4), Color.WHITE)
