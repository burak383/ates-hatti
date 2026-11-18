## v5.19: ÖLÇÜM — kare süresi avcılığı için hafif zamanlayıcı. Test
## seçeneği --olcum DOSYA ile `acik` olur; kapalıyken basla() 0 döner ve
## bitir() hiçbir şey yapmaz (oyunda maliyeti yok). Yükleme / doğma gibi
## takılma şüphesi olan yerler basla() ... bitir("etiket", t, esik) ile
## sarılır; eşiği aşan süreler `olaylar`a [kare, ms, etiket] olarak girer,
## Main bunları dosyaya yazar.
class_name Olcum
extends RefCounted

static var acik := false
static var olaylar: Array = []
static var kare := 0    # Main her karede günceller; olaya hangi karede olduğu yazılsın


# Sayacı başlatır (mikrosaniye); ölçüm kapalıysa 0.
static func basla() -> int:
	return Time.get_ticks_usec() if acik else 0


# bas'tan beri geçen süre esik_ms'yi aşıyorsa olay olarak kaydeder.
static func bitir(etiket: String, bas: int, esik_ms := 1.0) -> void:
	if not acik:
		return
	var ms := (Time.get_ticks_usec() - bas) / 1000.0
	if ms >= esik_ms:
		olaylar.append([kare, ms, etiket])
