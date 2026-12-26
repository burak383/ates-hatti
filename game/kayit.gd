## v5.53 (P1): central, crash-safe save helper + release test-flag filter.
## Write: tmp file -> keep last good file as .bak -> rename tmp over the real file.
## Read: main file, falls back to .bak when missing/corrupt.
## Every save file carries `kayit_surumu` (missing = 1); migration hooks live in the loaders.
class_name Kayit

const SURUM := 2

## Ayar dosyalarının son satırı imzadır. Telefonda (mağaza orada) imzası tutmayan dosyanın kredi ve satın alma
## alanları kullanılmaz. Anahtar oyunun içindedir: elle değiştirmeyi önler, satın almayı mağaza doğrular.
const IMZA := "; imza "
const IMZA_ANAHTARI := "e06b7c8ce8472128bbbccc9deee337c46cac7d64dd7c5c2374261f29e8b992c0"
static var imza_zorunlu := OS.has_feature("mobile")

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
	"kosu", "kosu-oda", "kosu-guc", "kosu-tur", "kosu-kesit", "vur-kare", "ol-kare", "eski-gecis", "patron-basi", "ara-basi", "magaza-goruntu", "magaza-ad", "magaza-kare"]
## Of those, the ones that take a value (the next token is dropped too).
const HILE_DEGERLI := ["silah", "seviye", "yedek", "dron", "karakter", "karakter2", "bolum", "x", "y", "konum",
	"gecis", "meydan", "sahne", "hikaye-test", "hemen-bitir", "otopilot", "beceri", "input", "ekran",
	"kosu", "kosu-oda", "kosu-guc", "kosu-tur", "kosu-kesit", "vur-kare", "ol-kare", "magaza-goruntu", "magaza-ad", "magaza-kare"]
## Args that mean "this is a test run": nothing is written to disk.
const TEST := ["satin-sahte", "satin-test", "baslik-sayfa", "pencere-resmi", "dokunmatik-sim", "test-botu", "input", "god", "dusme-test", "otopilot", "hemen-bitir", "tum-kilitler-acik",
	"silah", "bolum", "karakter", "gecis", "meydan", "kosu", "frames", "shots", "sahne", "hikaye-test", "magaza-goruntu"]


## Dev builds: editor or debug template (a release build never honours cheat flags).
static func gelistirici() -> bool:
	return OS.is_debug_build() or OS.has_feature("editor")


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

## Kayıtta yalnız düz değer bulunur. Nesne taşıyan (elden geçmiş, başkasından alınmış) dosya hiç çözülmez: içinden betik çalışabilir.
static func _nesneli(metin: String) -> bool:
	var duz := RegEx.create_from_string("\"(?:[^\"\\\\]|\\\\.)*\"").sub(metin, "", true)
	return RegEx.create_from_string("\\b(Object|Resource|ExtResource|SubResource)\\s*\\(").search(duz) != null


static func _gecerli(metin: String, tur: String) -> bool:
	if metin.strip_edges() == "":
		return false
	if tur == "json":
		return JSON.parse_string(metin) != null
	if tur == "cfg":
		return not _nesneli(metin) and ConfigFile.new().parse(metin) == OK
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


## Günlük, haftalık ve yerel görevin kimliği (gun_N, hafta_N, yerel_N_T) sunucunun tarihine uyuyor mu.
## Gece yarısından önce başlayan görev iki saat daha geçerlidir. basliklar: "Date: Tue, 22 Dec 2026 19:58:00 GMT".
static func gunu_tutar(id: String, basliklar: PackedStringArray) -> bool:
	for b in basliklar:
		var p := b.split(" ", false)
		if p.size() != 7 or p[0].to_lower() != "date:":
			continue
		var ay := "JanFebMarAprMayJunJulAugSepOctNovDec".find(p[3]) / 3 + 1
		var t := Time.get_unix_time_from_datetime_string("%s-%02d-%sT%s" % [p[4], ay, p[2], p[5]])
		for s in [t, t - 7200]:
			var gun := floori(s / 86400.0)
			if int(id.get_slice("_", 1)) == (floori((gun + 3) / 7.0) if id.begins_with("hafta") else gun):
				return true
	return false


# ---------------------------------------------------------------- cfg/json --

static func cfg_yukle(yol: String) -> ConfigFile:
	var cfg := ConfigFile.new()
	var t := oku(yol, "cfg")
	if t != "":
		cfg.parse(t)
		var i := t.rfind(IMZA)
		cfg.set_meta("imzali", i >= 0 and t.substr(i + IMZA.length()).strip_edges() == _imza(yol, t.left(i)))
	return cfg


static func _imza(yol: String, metin: String) -> String:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, IMZA_ANAHTARI.to_utf8_buffer(),
		(yol.get_file() + "\n" + metin).to_utf8_buffer()).hex_encode()


## Kredi ve satın alma alanlarına güvenilir mi.
static func guvenli(cfg: ConfigFile) -> bool:
	return not imza_zorunlu or bool(cfg.get_meta("imzali", false))


## Version stored in a loaded config (missing = 1).
static func cfg_surum(cfg: ConfigFile) -> int:
	return int(cfg.get_value("kayit", "kayit_surumu", 1))


static func cfg_kaydet(cfg: ConfigFile, yol: String) -> bool:
	cfg.set_value("kayit", "kayit_surumu", SURUM)
	var t := cfg.encode_to_text()
	return yaz(yol, t + IMZA + _imza(yol, t) + "\n", "cfg")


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
