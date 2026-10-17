## Settings and progress (autoload "Ayar"): difficulty and the levels that
## have been reached. Saved to user://ayarlar.cfg (on Windows:
## %APPDATA%\AtesHatti\ayarlar.cfg).
extends Node

enum { KOLAY, NORMAL, ZOR }
const ADLAR := ["KOLAY", "NORMAL", "ZOR"]

## What each difficulty changes:
##   can           lives at the start of a game
##   zirh          hits a life can take (shown as hearts when more than 1)
##   silah_kalir   the weapon is kept after losing a life
##   mermi_hiz     enemy bullet speed multiplier
##   ates_arasi    multiplier for the pause between enemy volleys
##   ilk_ates      extra frames before an enemy that just appeared shoots
##   dogus_koruma  frames of blinking invulnerability after a new life
##   cukur_guvenli falling into a pit costs a heart instead of a life
##   patron_can    boss hit points multiplier
##   devam         continues after game over (-1 = unlimited)
##   ekstra_can    points for each extra life (kontroller.cfg [oyun]
##                 ekstra_can=N overrides it for every difficulty)
const DEGER := [
	{"can": 5, "zirh": 3, "silah_kalir": true, "mermi_hiz": 0.75, "ates_arasi": 1.6, "ilk_ates": 45,
		"dogus_koruma": 0xc0, "cukur_guvenli": true, "patron_can": 0.6, "devam": -1, "ekstra_can": 20000},
	{"can": 3, "zirh": 1, "silah_kalir": false, "mermi_hiz": 1.0, "ates_arasi": 1.0, "ilk_ates": 0,
		"dogus_koruma": 0x80, "cukur_guvenli": false, "patron_can": 1.0, "devam": 3, "ekstra_can": 30000},
	{"can": 3, "zirh": 1, "silah_kalir": false, "mermi_hiz": 1.2, "ates_arasi": 0.8, "ilk_ates": 0,
		"dogus_koruma": 0x80, "cukur_guvenli": false, "patron_can": 1.3, "devam": 1, "ekstra_can": 50000},
]
const PATH := "user://ayarlar.cfg"

var zorluk := KOLAY
var acik_bolum := 1      # highest level that can be picked on the title screen
var ekstra_can_ayar := 0  # from kontroller.cfg; 0 = use the difficulty's value
## kontroller.cfg [oyun] asagi_zipla_atil: down + jump on the ground dashes
var asagi_zipla_atil := true


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		zorluk = clampi(int(cfg.get_value("oyun", "zorluk", KOLAY)), KOLAY, ZOR)
		acik_bolum = maxi(1, int(cfg.get_value("oyun", "acik_bolum", 1)))
	var k := ConfigFile.new()
	for path in [OS.get_executable_path().get_base_dir().path_join("kontroller.cfg"), "res://kontroller.cfg"]:
		if k.load(path) == OK:
			ekstra_can_ayar = maxi(0, int(k.get_value("oyun", "ekstra_can", 0)))
			asagi_zipla_atil = str(k.get_value("oyun", "asagi_zipla_atil", "evet")).to_lower() in ["evet", "true", "1", "e"]
			break
	# test option: --zorluk kolay|normal|zor (not saved)
	var a := OS.get_cmdline_user_args()
	var i := a.find("--zorluk")
	if i >= 0 and i + 1 < a.size():
		var z := ADLAR.find(a[i + 1].to_upper())
		if z >= 0:
			zorluk = z


func d(key: String):
	return DEGER[zorluk][key]


## Points needed for each extra life.
func ekstra_can() -> int:
	return ekstra_can_ayar if ekstra_can_ayar > 0 else int(d("ekstra_can"))


func ad() -> String:
	return ADLAR[zorluk]


func kaydet() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("oyun", "zorluk", zorluk)
	cfg.set_value("oyun", "acik_bolum", acik_bolum)
	cfg.save(PATH)


func bolum_acildi(n: int) -> void:
	if n > acik_bolum:
		acik_bolum = n
		kaydet()
