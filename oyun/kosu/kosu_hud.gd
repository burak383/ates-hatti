## RASTGELE KOŞU göstergesi: alınan güçlerin simgeleri, oyuncu kümesinin altında. Yalnız değişince çizilir.
class_name KosuHud
extends Node2D

const SIRA := 14
var d
var _anahtar := []


func _init(dunya) -> void:
	d = dunya


func _physics_process(_delta: float) -> void:
	var yeni: Array = d.gucler.al.map(func(a): return a.duplicate())
	if yeni != _anahtar:
		_anahtar = yeni
		queue_redraw()


func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for no in range(1, d.oyuncular.size() + 1):
		ciz(self, d.gucler.al[no - 1], Vector2(9.0, 48.0), SIRA, no == 2)


## Simge dizisi; `sag`: ekranın sağ kenarından sola.
static func ciz(ci: CanvasItem, al: Dictionary, p: Vector2, sira: int, sag := false, boy := 9.0) -> void:
	var i := 0
	for id in al:
		var g: Array = KosuGucler.TABLO[id]
		var q := p + Vector2(i % sira, i / sira) * (boy + 1.6)
		if sag:
			q.x = Dunya.VIEW.x - q.x
		HudHD.daire(ci, q, boy * 0.56, Color(HudHD.KOYU, 0.75))
		HudHD.yay(ci, q, boy * 0.56, 0, TAU, Color(KosuGucler.TAKIM_RENK[g[3]], 0.9), 0.6)
		KosuGucler.simge(ci, id, q, boy * 0.95)
		for k in al[id] - 1:
			HudHD.daire(ci, q + Vector2(-1.5 + k * 3.0, boy * 0.56), 1.1, Color("ffe588"))
		i += 1
