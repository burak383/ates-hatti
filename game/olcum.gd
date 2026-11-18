

class_name Olcum
extends RefCounted

static var acik:= false
static var olaylar: Array = []
static var kare:= 0


static func basla() -> int:
	return Time.get_ticks_usec() if acik else 0


static func bitir(etiket: String, bas: int, esik_ms:= 1.0) -> void:
	if not acik:
		return
	var ms:= (Time.get_ticks_usec() - bas) / 1000.0
	if ms >= esik_ms:
		olaylar.append([kare, ms, etiket])
