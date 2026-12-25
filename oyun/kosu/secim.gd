## RASTGELE KOŞU seçim ekranı: güç kartları ve oda kapıları. Klavye, kol ya da dokunuşla seçilir. Main.screen olur;
## "konvoy_menu" işareti dokunmatik düğmeleri gizler, dokunuşları `tikla`ya yollar.
class_name KosuSecim
extends CanvasLayer

signal secildi(i: int)

const G := 126.0
const Y := 152.0
const UST := 50.0
const ORTA := Level.VIEW.x / 2.0

var baslik := ""
var alt := ""
## Kart: {ad, metin, etiket, renk, ciz: Callable(ci, p, boy), takim (-1 yok), kat, eski}
var kartlar: Array = []
var girdi: Callable
var ek_girdi := Callable()     # 2. oyuncunun tuşları (onun sırasında ikisi de seçebilir)
var fon := 0                   # >0: arkada bölüm çizimi (dünya yokken)
var sec := 0
var t := 0
var _once := -1
var _bitti := false
var _ciz: Cizim
var _ipucu := Yazi.new()


func _ready() -> void:
	layer = 15
	set_meta("konvoy_menu", true)
	if fon > 0:
		add_child(CizHD.fon(fon, Color(0.4, 0.4, 0.55)))
	sec = kartlar.size() / 2 if kartlar.size() == 3 else 0
	_ciz = Cizim.new()
	_ciz.s = self
	add_child(_ciz)
	_ipucu.hiza = Yazi.Hiza.ORTA
	_ipucu.position = Vector2(ORTA, 219)
	_ipucu.color = Color("d6cdee")
	add_child(_ipucu)


func alan(i: int) -> Rect2:
	var n := kartlar.size()
	var x := ORTA + (i - (n - 1) / 2.0) * (G + (8.0 if n == 3 else 22.0)) - G / 2.0
	var kay := 0.0 if Erisim.sakin() else 60.0 * pow(1.0 - clampf((t - i * 4) / 14.0, 0.0, 1.0), 3.0)
	return Rect2(x, UST + kay - (4.0 if i == sec else 0.0), G, Y)


func _physics_process(_delta: float) -> void:
	t += 1
	_ciz.queue_redraw()
	var ipucu := "DOKUN: SEÇ   •   YENİDEN DOKUN: AL" if Dil.dokunmatik else "{yon} SEÇ     {jump} AL"
	if ipucu != _ipucu._ham:               # dokunmatik ile kol arasında geçilebilir
		_ipucu.text = ipucu
	if _bitti:
		return
	var simdi: int = girdi.call() | (ek_girdi.call() if ek_girdi.is_valid() else 0)
	var yeni := simdi & ~_once if _once >= 0 else 0      # odadan basılı kalan tuş seçim sayılmaz
	_once = simdi
	if yeni & (Girdi.SAG | Girdi.SOL):
		_sec(posmod(sec + (1 if yeni & Girdi.SAG else -1), kartlar.size()))
	elif t > 24 and yeni & (Girdi.ZIPLA | Girdi.START | Girdi.ATES):
		_al()


func _sec(i: int) -> void:
	if i != sec:
		sec = i
		Ses.play("menu")


func _al() -> void:
	_bitti = true
	Ses.play("weapon")
	secildi.emit(sec)


func tikla(p: Vector2) -> bool:
	if _bitti or t < 24:
		return true
	for i in kartlar.size():
		if alan(i).has_point(p):
			if i == sec:
				_al()
			else:
				_sec(i)
	return true


func esc() -> bool:
	return true


func mola() -> void:
	pass


## Ortalanmış, sığmazsa küçülen yazı.
static func orta(ci: CanvasItem, metin: String, p: Vector2, boy: int, renk: Color, gen := 400.0) -> void:
	while boy > 6 and HudHD.en(metin, boy) > gen:
		boy -= 1
	HudHD.yaz(ci, metin, p - Vector2(HudHD.en(metin, boy) / 2.0, 0), boy, renk)


class Cizim extends Node2D:
	var s: KosuSecim

	func _draw() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		draw_rect(Rect2(Vector2.ZERO, Level.VIEW), Color(0.02, 0.03, 0.08, minf(0.84, s.t * 0.07) * (0.6 if s.fon > 0 else 1.0)))
		KosuSecim.orta(self, Dil.cevir(s.baslik), Vector2(KosuSecim.ORTA, 25), 20, Color("ffe6a6"))
		KosuSecim.orta(self, s.alt, Vector2(KosuSecim.ORTA, 39), 10, Color("b9c8e6"))
		for i in s.kartlar.size():
			if s.t > i * 4:
				_kart(s.kartlar[i], s.alan(i), i == s.sec)

	func _kart(k: Dictionary, r: Rect2, secili: bool) -> void:
		var c: Color = k.renk
		var m := Vector2(r.get_center().x, r.position.y + 37.0)
		var isik := 1.0 if Erisim.sakin() else 0.85 + 0.15 * sin(s.t * 0.09)
		if secili:
			CizHD.bulut(self, r.get_center(), 112.0, Color(c, 0.3 * isik))
		BaslikEkrani.Cizim.ciz(self, "kutu", r, Color.WHITE if secili else Color(0.62, 0.66, 0.76))
		if secili:
			var cer := HudHD.kesik(r.grow(1.5), 8.0)
			cer.append(cer[0])
			cer.append(cer[1])
			HudHD.cizgi(self, cer, c.lightened(0.15), 1.6)
		CizHD.bulut(self, m, 34.0, Color(c, 0.45 if secili else 0.22))
		HudHD.daire(self, m, 21.0, Color("0b1322"))
		HudHD.yay(self, m, 21.0, 0, TAU, c if secili else c.darkened(0.25), 1.6)
		HudHD.yay(self, m, 18.6, 0, TAU, Color(c, 0.35), 0.6)
		k.ciz.call(self, m, 32.0)
		var ton := Color.WHITE if secili else Color("c3cbdc")
		KosuSecim.orta(self, k.ad, Vector2(m.x, r.position.y + 73), 13, ton, r.size.x - 16.0)
		KosuSecim.orta(self, k.etiket, Vector2(m.x, r.position.y + 83.5), 8, c.lightened(0.2), r.size.x - 16.0)
		var y := r.position.y + 98.0
		for satir in Yazi.sar(k.metin, r.size.x - 16.0, func(s: String) -> float: return HudHD.en(s, 10)):
			KosuSecim.orta(self, satir, Vector2(m.x, y), 10, ton.darkened(0.06))
			y += 10.8
		if k.get("takim", -1) < 0:
			return
		# takım: kaç kat toplandı (bu kartla dolacak göz yanık), tamamlanınca ne kazandırır
		var tc: Color = KosuGucler.TAKIM_RENK[k.takim]
		var ad := Dil.cevir(KosuGucler.TAKIM[k.takim])
		var gen := HudHD.en(ad, 8) + 4.0 + KosuGucler.TAKIM_KAT * 7.0
		KosuSecim.orta(self, Dil.cevir(KosuGucler.TAKIM_EK[k.takim]), Vector2(m.x, r.end.y - 18.0), 8,
			tc if k.eski + 1 >= KosuGucler.TAKIM_KAT else Color("7f8ca6"), r.size.x - 14.0)
		var x := m.x - gen / 2.0
		y = r.end.y - 9.0
		HudHD.yaz(self, ad, Vector2(x, y), 8, tc)
		x += HudHD.en(ad, 8) + 7.0
		for i in KosuGucler.TAKIM_KAT:
			var p := Vector2(x + i * 7.0, y - 2.9)
			HudHD.daire(self, p, 2.7, Color("05080f"))
			if i < k.eski:
				HudHD.daire(self, p, 2.0, tc)
			elif i < k.eski + 1:
				HudHD.yay(self, p, 2.0, 0, TAU, tc.lightened(0.4), 1.1)
