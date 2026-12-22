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
static var bolum := 0   # KareOlcer için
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


# ---------------------------------------------------------------- bellek --
# v5.53: --bellek-rapor DOSYA: bölüm başında, ortasında ve patronda doku /
# statik bellek satırı yazar (CSV: bolum,etiket,kare,doku_mb,statik_mb,
# rss_mb,tepe_rss_mb,dugum,kare_ms_en_kotu). Doku belleği başsız (--headless)
# çalışmada 0 görünür (kukla çizici); gerçek değer için Xvfb + OpenGL ile aç.
static var bellek_dosya := ""
static var _bellek_f: FileAccess = null
static var _bellek_kayitli := {}     # "bolum:etiket" -> true (aynı noktayı iki kez yazma)


static func bellek_ac(yol: String) -> void:
	bellek_dosya = yol
	_bellek_f = FileAccess.open(yol, FileAccess.WRITE)
	if _bellek_f:
		_bellek_f.store_line("bolum,etiket,kare,doku_mb,statik_mb,rss_mb,tepe_rss_mb,dugum")


## Bir ölçüm noktası yazar. `bir_kez`: aynı bölüm+etiket çifti yalnız ilk seferde.
static func bellek(bolum: int, etiket: String, kare_no: int, bir_kez := true) -> void:
	if _bellek_f == null:
		return
	var anahtar := "%d:%s" % [bolum, etiket]
	if bir_kez:
		if _bellek_kayitli.has(anahtar):
			return
		_bellek_kayitli[anahtar] = true
	var rss := 0.0
	var tepe := 0.0
	var pf := FileAccess.open("/proc/self/status", FileAccess.READ)
	if pf:
		while not pf.eof_reached():
			var satir := pf.get_line()
			if satir.begins_with("VmRSS:"):
				rss = float(satir.get_slice(":", 1).strip_edges().get_slice(" ", 0)) / 1024.0
			elif satir.begins_with("VmHWM:"):
				tepe = float(satir.get_slice(":", 1).strip_edges().get_slice(" ", 0)) / 1024.0
	_bellek_f.store_line("%d,%s,%d,%.1f,%.1f,%.1f,%.1f,%d" % [bolum, etiket, kare_no,
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			OS.get_static_memory_usage() / 1048576.0, rss, tepe,
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	_bellek_f.flush()
