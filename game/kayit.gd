## v5.53 (P1): central, crash-safe save helper + release test-flag filter.
## Write: tmp file -> keep last good file as .bak -> rename tmp over the real file.
## Read: main file, falls back to .bak when missing/corrupt.
## Every save file carries `kayit_surumu` (missing = 1); migration hooks live in the loaders.
class_name Kayit

const SURUM := 2

## Set when both the main file and .bak were unreadable (UI may show one line).
static var uyari := ""
## Files that were restored from .bak this run.
static var kurtarilan: Array = []

## Cheat / unlock / skip arguments. Ignored in release builds (see arglar()).
## Bot arguments (--test-botu, --bolumler, --hiz, --rapor, --bot-sure, --tohum, --acma, --iki-oyuncu,
## --gercek, --sessiz, --windowed, --dil, --zorluk, --grafik, ...) are NOT in this list.
const HILE := [
	"god", "tum-kilitler-acik", "silah", "seviye", "yedek", "dron", "karakter", "karakter2", "dusme-test",
	"bolum", "bolum-yap", "x", "y", "konum", "gecis", "meydan", "sahne", "hikaye-test", "hemen-bitir",
	"gizli-son", "dusmansiz", "otopilot", "beceri", "atilsiz", "input", "ekran", "telsiz-test", "isi-kapali",
	"vur-kare", "ol-kare", "eski-gecis", "patron-basi", "ara-basi", "magaza-goruntu", "magaza-ad", "magaza-kare"]
## Of those, the ones that take a value (the next token is dropped too).
const HILE_DEGERLI := ["silah", "seviye", "yedek", "dron", "karakter", "karakter2", "bolum", "x", "y", "konum",
	"gecis", "meydan", "sahne", "hikaye-test", "hemen-bitir", "otopilot", "beceri", "input", "ekran",
	"vur-kare", "ol-kare", "magaza-goruntu", "magaza-ad", "magaza-kare"]
## Args that mean "this is a test run": nothing is written to disk.
const TEST := ["satin-sahte", "satin-test", "baslik-sayfa", "pencere-resmi", "dokunmatik-sim", "test-botu", "input", "god", "dusme-test", "otopilot", "hemen-bitir", "tum-kilitler-acik",
	"silah", "bolum", "karakter", "gecis", "meydan", "frames", "shots", "sahne", "hikaye-test", "magaza-goruntu"]


## Dev builds: editor, debug template, or env ATES_DEV set.
static func gelistirici() -> bool:
	return OS.is_debug_build() or OS.has_feature("editor") or OS.get_environment("ATES_DEV") != ""


## Command-line user args with cheat args removed in release builds.
static func arglar() -> PackedStringArray:
	var a := OS.get_cmdline_user_args()
	return a if gelistirici() else ayikla(a)


## Removes cheat args (and their values) from `a`.
static func ayikla(a: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	var i := 0
	while i < a.size():
		var k := a[i].trim_prefix("--")
		if a[i].begins_with("--") and k in HILE:
			if k in HILE_DEGERLI and i + 1 < a.size() and not a[i + 1].begins_with("--"):
				i += 1
		else:
			out.append(a[i])
		i += 1
	return out


## True in test/bot runs: saves must not touch the player's files.
static var ag_aktif := false

static func yazma_kapali() -> bool:
	if ag_aktif:
		return true
	var a := arglar()
	for k in TEST:
		if a.has("--" + k):
			return true
	return false


# ------------------------------------------------------------------ yazma --

static func _gecerli(metin: String, tur: String) -> bool:
	if metin.strip_edges() == "":
		return false
	if tur == "json":
		return JSON.parse_string(metin) != null
	if tur == "cfg":
		return ConfigFile.new().parse(metin) == OK
	return true


static func _oku_ham(yol: String) -> String:
	if not FileAccess.file_exists(yol):
		return ""
	return FileAccess.get_file_as_string(yol)


## Atomic write. tur: "cfg" | "json" | "" (validator for the previous file).
static func yaz(yol: String, metin: String, tur := "") -> bool:
	if yazma_kapali() or not _gecerli(metin,tur):
		return false
	var tmp := yol + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(metin)
	f.flush()
	f.close()
	if _oku_ham(tmp) != metin:
		DirAccess.remove_absolute(tmp)
		return false
	# keep the previous file as .bak only if it was good (never overwrite a good .bak with garbage)
	if FileAccess.file_exists(yol) and _gecerli(_oku_ham(yol), tur):
		# Asıl kayıt sağlamken yedek yazımı başarısızsa aslına dokunma.
		if DirAccess.copy_absolute(yol, yol + ".bak") != OK or _oku_ham(yol+".bak") != _oku_ham(yol):
			DirAccess.remove_absolute(tmp)
			return false
	# Godot removes the target first on Windows, so rename is not atomic there; .bak covers that gap.
	if DirAccess.rename_absolute(tmp, yol) != OK:
		DirAccess.remove_absolute(tmp)
		return false
	return true


# ----------------------------------------------------------------- okuma --

## Text of the main file, or of .bak when the main one is missing/corrupt. "" = nothing usable.
static func oku(yol: String, tur := "") -> String:
	var m := _oku_ham(yol)
	if _gecerli(m, tur):
		return m
	var b := _oku_ham(yol + ".bak")
	if _gecerli(b, tur):
		if FileAccess.file_exists(yol):
			push_warning("Kayit: %s bozuk, .bak kullanıldı" % yol)
		kurtarilan.append(yol)
		return b
	if FileAccess.file_exists(yol) or FileAccess.file_exists(yol + ".bak"):
		uyari = "Kayıt dosyası okunamadı, varsayılanlar kullanılıyor."
		push_warning("Kayit: %s ve .bak okunamadı" % yol)
	return ""


# ---------------------------------------------------------------- cfg/json --

static func cfg_yukle(yol: String) -> ConfigFile:
	var cfg := ConfigFile.new()
	var t := oku(yol, "cfg")
	if t != "":
		cfg.parse(t)
	return cfg


## Version stored in a loaded config (missing = 1).
static func cfg_surum(cfg: ConfigFile) -> int:
	return int(cfg.get_value("kayit", "kayit_surumu", 1))


static func cfg_kaydet(cfg: ConfigFile, yol: String) -> bool:
	cfg.set_value("kayit", "kayit_surumu", SURUM)
	return yaz(yol, cfg.encode_to_text(), "cfg")


## Returns the parsed JSON (Array/Dictionary) or null.
static func json_yukle(yol: String):
	var t := oku(yol, "json")
	return JSON.parse_string(t) if t != "" else null


static func json_kaydet(yol: String, veri, girinti := "\t") -> bool:
	return yaz(yol, JSON.stringify(veri, girinti), "json")


## Migration hook for {"kayit_surumu": n, ...} dictionaries and legacy bare values.
## Add `if s < 3: ...` steps here when the format changes.
static func json_goc(veri, anahtar: String):
	if veri is Dictionary and veri.has("kayit_surumu"):
		return veri.get(anahtar)
	return veri       # v1: eski çıplak biçim
