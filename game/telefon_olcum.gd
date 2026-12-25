## 12.32: TELEFON ÖLÇÜMÜ ve ÇÖKME KAYDI. Her bölümün kare hızı, takılması, belleği, ısısı ve pili cihazda saklanır (son 40
## bölüm); oyun beklenmedik biçimde kapanırsa bir sonraki açılışta nerede ve hangi hatayla kapandığı kayda geçer.
## Hiçbir şey kendiliğinden gönderilmez: oyuncu AYARLAR > TEŞHİS sayfasından raporu kendisi yollar ya da kopyalar.
class_name TelefonOlcum
extends Node

const YOL := "user://olcum.json"
const OTURUM := "user://oturum.json"      # açıkken "acik": true; düzgün kapanış ve arka plan false yazar
const HATALAR := "user://son_hatalar.txt"
const EN_COK := 40
const SICAK := 3                         # Android ısı durumu: 3 = ağır, telefon kendini yavaşlatmaya başlar

static var ornek: TelefonOlcum
static var cokme_var := false            # geçen oturum yarıda kaldı (menü bir kez sorar)

var veri := {"bolumler": [], "cokmeler": []}
var _b := {}                             # süren bölüm
var _kova := PackedInt32Array()          # kare süresi dağılımı, 1 ms'lik 100 kova
var _son := 0
var _saniye := 0.0
var _kayitci: Kayitci


## Motor hataları anında dosyaya yazılır: çökme olursa bellektekiler kaybolur.
class Kayitci extends Logger:
	var kilit := Mutex.new()
	var gorulen := {}

	func _log_error(islev: String, dosya: String, satir: int, kod: String, neden: String, _ed: bool, _tur: int, _iz: Array[ScriptBacktrace]) -> void:
		kilit.lock()
		var k := "%s:%d %s" % [dosya.get_file(), satir, neden if neden != "" else kod]
		if gorulen.size() < 20 and not gorulen.has(k):
			gorulen[k] = true
			var f := FileAccess.open(HATALAR, FileAccess.READ_WRITE if FileAccess.file_exists(HATALAR) else FileAccess.WRITE)
			if f:
				f.seek_end()
				f.store_line((k + " @" + islev).left(200))
		kilit.unlock()


static func gerekli() -> bool:
	return DisplayServer.get_name() != "headless" and (not Kayit.yazma_kapali() or Kayit.arglar().has("--teshis"))      # --teshis: testte de ölç


func _ready() -> void:
	ornek = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	veri.merge(_oku(YOL), true)
	var eski := _oku(OTURUM)
	if eski.get("acik", false):
		eski.erase("acik")
		eski["hatalar"] = FileAccess.get_file_as_string(HATALAR).strip_edges().split("\n", false)
		veri.cokmeler = ([eski] + veri.cokmeler).slice(0, 5)
		cokme_var = true
		_yaz(YOL, veri)
	if FileAccess.file_exists(HATALAR):
		DirAccess.remove_absolute(HATALAR)
	_kayitci = Kayitci.new()
	OS.add_logger(_kayitci)
	_oturum(true)
	set_process(false)


func _exit_tree() -> void:
	OS.remove_logger(_kayitci)
	bolum_bitti("çıkış")
	_oturum(false)
	ornek = null


func _notification(ne: int) -> void:
	match ne:
		NOTIFICATION_APPLICATION_PAUSED:
			_son = 0
			_oturum(false)
		NOTIFICATION_APPLICATION_RESUMED:
			_oturum(true)
		NOTIFICATION_WM_CLOSE_REQUEST:
			_oturum(false)
		NOTIFICATION_OS_MEMORY_WARNING:
			if not _b.is_empty():
				_b.uyari += 1
			if Ayar.uyarlanir:                # çizim tamponları küçülsün
				Ayar.anlik_kalite = 0
				Ayar.degisti.emit()


static func _oku(yol: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(yol)) if FileAccess.file_exists(yol) else null
	return d if d is Dictionary else {}


static func _yaz(yol: String, d: Dictionary) -> void:
	var f := FileAccess.open(yol, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func _oturum(acik: bool) -> void:
	_yaz(OTURUM, {"acik": acik, "surum": ProjectSettings.get_setting("application/config/version"), "bolum": _b.get("b", 0),
			"sure": int(_b.get("s", 0.0)), "bellek": int(_b.get("mb", 0)), "tarih": Time.get_datetime_string_from_system()})


func bolum_basla(n: int, mod: String) -> void:
	bolum_bitti("yarım")
	var g := _guc()
	_b = {"b": n, "mod": mod, "s": 0.0, "kare": 0, "uzun": 0, "mb": 0, "bos_mb": -1, "isi": g[0], "pil": g[1], "kalite": Ayar.etkin_kalite(), "uyari": 0}
	Dokunmatik.sayac.fill(0)
	_kova.resize(100)
	_kova.fill(0)
	_son = 0
	_oturum(true)
	set_process(true)


func bolum_bitti(sonuc: String) -> void:
	set_process(false)
	if _b.get("kare", 0) < 300:          # beş saniyeden kısa oyun ölçü değildir
		_b = {}
		return
	var kare: int = _b.kare
	var top := 0
	var p99 := 99
	for i in 100:
		top += _kova[i]
		if top >= kare * 0.99:
			p99 = i
			break
	var g := _guc()
	veri.bolumler.append({"b": _b.b, "mod": _b.mod, "sonuc": sonuc, "s": int(_b.s), "fps": snappedf(kare / _b.s, 0.1), "p99": p99 + 1,
			"uzun": _b.uzun, "mb": _b.mb, "bos_mb": _b.bos_mb, "kalite": _b.kalite, "isi": maxi(_b.isi, g[0]),
			"pil": _b.pil - g[1] if g[1] >= 0 else 0, "uyari": _b.uyari, "dok": Array(Dokunmatik.sayac), "surum": ProjectSettings.get_setting("application/config/version")})
	veri.bolumler = veri.bolumler.slice(-EN_COK)
	_b = {}
	_yaz(YOL, veri)
	_oturum(true)


func _process(_dt: float) -> void:
	var an := Time.get_ticks_usec()
	var ms := (an - _son) / 1000.0
	var ilk := _son == 0
	_son = an
	if ilk or ms > 1000.0 or get_tree().paused:      # arka plandan dönüş ya da yükleme
		return
	_b.kare += 1
	_b.s += ms / 1000.0
	_b.uzun += int(ms > 33.4)
	_kova[mini(99, int(ms))] += 1
	_saniye += ms
	if _saniye > 5000.0:
		_saniye = 0.0
		var bellek := OS.get_memory_info()
		_b.mb = maxi(_b.mb, int((OS.get_static_memory_usage() + Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576.0))
		var bos := int(bellek.available / 1048576)
		_b.bos_mb = bos if _b.bos_mb < 0 else mini(_b.bos_mb, bos)
		_b.kalite = mini(_b.kalite, Ayar.etkin_kalite())
		var isi: int = _guc()[0]
		_b.isi = maxi(_b.isi, isi)
		EkranHizi.sicak = isi >= SICAK
		_oturum(true)


## [ısı durumu 0..6, pil yüzdesi]; yalnız Android bildirir, öteki cihazlarda [-1, -1].
var _android: Array = []

func _guc() -> Array:
	if not Engine.has_singleton("AndroidRuntime"):
		return [-1, -1]
	if _android.is_empty():
		var ac = Engine.get_singleton("AndroidRuntime").getActivity()
		_android = [ac.getSystemService("power"), ac.getSystemService("batterymanager")]
	var isi: int = _android[0].getCurrentThermalStatus() if _android[0] and _android[0].has_java_method("getCurrentThermalStatus") else -1
	var pil: int = _android[1].getIntProperty(4) if _android[1] and _android[1].has_java_method("getIntProperty") else -1
	return [isi, pil]


# ------------------------------------------------------------- rapor --

## Teşhis sayfasının özeti: [oynanan bölüm sayısı, ortalama hız, en yavaş bölüm, en çok bellek, çökme sayısı]
func ozet() -> Dictionary:
	var l: Array = veri.bolumler
	var o := {"say": l.size(), "fps": 0.0, "yavas": 0, "yavas_fps": INF, "mb": 0, "cokme": veri.cokmeler.size()}
	for b in l:
		o.fps += b.fps / l.size()
		o.mb = maxi(o.mb, int(b.mb))
		if b.fps < o.yavas_fps:
			o.yavas_fps = b.fps
			o.yavas = int(b.b)
	return o


func rapor() -> String:
	var bellek := OS.get_memory_info()
	var s := "Line of Fire / Ateş Hattı %s\n%s, %s %s, %s\n%s, %dx%d @ %d Hz, RAM %d MB, %s\n" % [ProjectSettings.get_setting("application/config/version"),
			OS.get_model_name(), OS.get_name(), OS.get_version(), OS.get_processor_name(), RenderingServer.get_video_adapter_name(),
			DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y, roundi(DisplayServer.screen_get_refresh_rate()),
			int(bellek.physical / 1048576), Ayar.KALITE_ADLARI[Ayar.kalite]]
	s += "bölüm mod sonuç sn fps p99 >33ms bellek boş kalite ısı pil uyarı dokunuş/yakalanan/boşa\n"
	for b in veri.bolumler:
		s += "%d %s %s %d %.1f %d %d %d %d %d %d %d %d %s\n" % [b.b, b.mod, b.sonuc, b.s, b.fps, b.p99, b.uzun, b.mb, b.bos_mb, b.kalite, b.isi, b.pil, b.uyari, "/".join(b.get("dok", []).map(func(x) -> String: return str(int(x))))]
	for c in veri.cokmeler:
		s += "KAPANMA %s %s bölüm %d, %d sn, %d MB\n" % [c.tarih, c.surum, c.bolum, c.sure, c.bellek]
		for h in c.get("hatalar", []):
			s += "  %s\n" % h
	return s


func gonder() -> void:
	OS.shell_open("mailto:%s?subject=%s&body=%s" % [AdSuz.DESTEK, "Line of Fire: teşhis / diagnostics".uri_encode(), rapor().left(6000).uri_encode()])
