## RASTGELE KOŞU'nun sonu: ulaşılan oda, süre, puan, kredi, tohum ve alınan güçler. secildi: 0 yeni koşu, 1 menü.
class_name KosuOzet
extends CanvasLayer

signal secildi(i: int)

const DUGME := [Rect2(92, 193, 116, 24), Rect2(218, 193, 116, 24)]
var girdi: Callable
var kazandi := false
var satirlar: Array = []       # [ad, değer, renk]
var guc: KosuGuc
var iki := false
var yeni_rekor := false
var sec := 0
var t := 0
var _once := -1
var _bitti := false
var _ciz: Cizim


func _ready() -> void:
	layer = 15
	set_meta("konvoy_menu", true)
	_ciz = Cizim.new()
	_ciz.s = self
	add_child(_ciz)


func _physics_process(_delta: float) -> void:
	t += 1
	_ciz.queue_redraw()
	if _bitti:
		return
	var simdi: int = girdi.call()
	var yeni := simdi & ~_once if _once >= 0 else 0
	_once = simdi
	if yeni & (Girdi.SAG | Girdi.SOL):
		sec = 1 - sec
		Ses.play("menu")
	elif t > 45 and yeni & (Girdi.ZIPLA | Girdi.START | Girdi.ATES):
		_al(sec)
	elif t > 45 and yeni & Girdi.SELECT:
		_al(1)


func _al(i: int) -> void:
	_bitti = true
	sec = i
	Ses.play("start" if i == 0 else "menu")
	secildi.emit(i)


func tikla(p: Vector2) -> bool:
	for i in 2:
		if t > 45 and not _bitti and DUGME[i].grow(4.0).has_point(p):
			_al(i)
	return true


func esc() -> bool:
	if t > 45 and not _bitti:
		_al(1)
	return true


func mola() -> void:
	pass


class Cizim extends Node2D:
	var s: KosuOzet

	func _draw() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		draw_rect(Rect2(Vector2.ZERO, Level.VIEW), Color(0.02, 0.03, 0.08, minf(0.86, s.t * 0.05)))
		var c := Color("ffd35a") if s.kazandi else Color("ff6a5a")
		CizHD.bulut(self, Vector2(213, 22), 120.0, Color(c, 0.2))
		KosuSecim.orta(self, Dil.cevir("KOŞU TAMAMLANDI" if s.kazandi else "KOŞU BİTTİ"), Vector2(213, 28), 22, c)
		BaslikEkrani.Cizim.ciz(self, "kutu", Rect2(28, 40, 182, 142))
		BaslikEkrani.Cizim.ciz(self, "kutu", Rect2(216, 40, 182, 142))
		var y := 61.0
		for i in s.satirlar.size():
			var r: Array = s.satirlar[i]
			if s.t > 10 + i * 5:
				HudHD.yaz(self, Dil.cevir(r[0]), Vector2(42, y), 10, Color("b9c8e6"))
				HudHD.yaz(self, r[1], Vector2(197 - HudHD.en(r[1], 12), y), 12, r[2])
			y += 17.5
		if s.yeni_rekor:
			KosuSecim.orta(self, Dil.cevir("YENİ REKOR!"), Vector2(119, 175), 11, Color("ffb43c"))
		KosuSecim.orta(self, Dil.cevir("GÜÇLER"), Vector2(307, 60), 11, Color("ffe6a6"))
		for no in (2 if s.iki else 1):
			var al: Dictionary = s.guc.al[no]
			var ust := 78.0 + no * 54.0
			if s.iki:
				HudHD.yaz(self, "%dP" % (no + 1), Vector2(228, ust + 3), 9, Gorunum.isik_rengi(no + 1))
			if al.is_empty():
				KosuSecim.orta(self, "—", Vector2(307, ust + 4), 11, Color("7c88a0"))
			var kucuk: bool = s.iki or al.size() > 14
			KosuHud.ciz(self, al, Vector2(249 if s.iki else 239, ust), 10 if kucuk else 7, false, 12.0 if kucuk else 18.0)
		for i in 2:
			var r: Rect2 = KosuOzet.DUGME[i]
			BaslikEkrani.Cizim.ciz(self, "secili" if i == s.sec else "yarim", r)
			KosuSecim.orta(self, Dil.cevir(["YENİ KOŞU", "ANA MENÜ"][i]), r.get_center() + Vector2(0, 4), 11, Color.WHITE if i == s.sec else Color("ebe5d8"))
