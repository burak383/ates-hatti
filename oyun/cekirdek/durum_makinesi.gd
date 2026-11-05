## v5 motoru: basit durum makinesi. Durumlar, sahibinin `_<ad>_gir`,
## `_<ad>_fizik(delta)` ve `_<ad>_cik` yöntemleridir (olmayanlar atlanır):
## kod tek dosyada okunur kalır, her durumun girişi/çıkışı açıktır.
class_name DurumMakinesi
extends RefCounted

var sahip: Object
var ad := ""
var onceki := ""
var sure := 0.0          # bu durumda geçen saniye
var kare := 0            # bu durumda geçen fizik karesi


func _init(s: Object) -> void:
	sahip = s


func gec(yeni: String) -> void:
	if yeni == ad:
		return
	if ad != "" and sahip.has_method("_%s_cik" % ad):
		sahip.call("_%s_cik" % ad)
	onceki = ad
	ad = yeni
	sure = 0.0
	kare = 0
	if sahip.has_method("_%s_gir" % ad):
		sahip.call("_%s_gir" % ad)


func fizik(delta: float) -> void:
	sure += delta
	kare += 1
	var y := "_%s_fizik" % ad
	if sahip.has_method(y):
		sahip.call(y, delta)


func bu(a: String) -> bool:
	return ad == a
