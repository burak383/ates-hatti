## 12.83: dokunmatikte kendi düğmeleri olan ekran katmanı (OYUN BİTTİ, görev sonucu, ad girişi). `kur` çağrılınca oyun düğmeleri
## gizlenir, dokunma buraya gelir (Dokunmatik ve Main "konvoy_menu" metasına bakar); basılan düğmenin değeri `al` ile okunur.
class_name DokunKatman
extends CanvasLayer

signal basildi(deger: Variant)

var dugmeler: Array = []            # [Rect2, yazı ("": çizilmez, yalnız dokunma alanı), değer, vurgulu mu]
var _secilen: Variant = null


## Dokunmatik değilse kurmaz ve false döner: ekran klavye / kol ipucunu gösterir.
func kur(kok: Node, liste: Array) -> bool:
	if not Dil.dokunmatik:
		return false
	dugmeler = liste
	set_meta("konvoy_menu", true)
	var cizim := Node2D.new()
	cizim.draw.connect(_ciz.bind(cizim))
	kok.add_child(cizim)
	for d in dugmeler:
		if d[1] == "":
			continue
		var r: Rect2 = d[0]
		var y := Yazi.new()
		y.text = d[1]
		y.hiza = Yazi.Hiza.ORTA
		y.scale = Vector2.ONE * minf(1.0, (r.size.x - 8.0) / maxf(1.0, Yazi.width_of(Dil.cevir(d[1]))))
		y.position = Vector2(r.get_center().x, r.get_center().y - 5.0 * y.scale.y)
		kok.add_child(y)
	return true


func _ciz(c: Node2D) -> void:
	for d in dugmeler:
		var r: Rect2 = d[0]
		if d[1] == "":
			continue
		if r.size.x < 90.0:
			CizHD.levha(c, r, Color("26405f"), Color("111d31"), 3.0, Color("5f86ad"), 0.7)
		else:
			BaslikEkrani.Cizim.ciz(c, "secili" if d[3] else "yarim", r)


func al() -> Variant:
	var s: Variant = _secilen
	_secilen = null
	return s


func tikla(p: Vector2) -> bool:
	for d in dugmeler:
		if (d[0] as Rect2).grow(1.5).has_point(p):
			_secilen = d[2]
			Ses.play("menu")
			basildi.emit(d[2])
			break
	return true


## Android geri tuşu: son düğme (menü / tamam).
func esc() -> bool:
	if not dugmeler.is_empty():
		_secilen = dugmeler[-1][2]
		basildi.emit(_secilen)
	return true


func mola() -> void:
	pass
