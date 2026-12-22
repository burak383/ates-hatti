## Turns a level text file (levels/bolumN.txt) into a playable level scene
## (levels/bolumN.tscn). Used by the editor menu "Proje > Araçlar > Ateş Hattı:
## bölümleri metinden oluştur" and by the game's --bolum-yap option.
##
## Text format: "anahtar: değer" header lines, then a [ZEMIN] grid (ground,
## decoration, enemies; one character = one 16x16 cell) and an optional
## [ARKA] grid of the same size (background walls). See levels/OKU_BENI.txt.
@tool
class_name BolumYapici
extends RefCounted

## Themes: the same level characters drawn with a different tile set,
## background and enemy colours. Header line "tema: fabrika".
const TEMALAR := {
	"gunbatimi": {"tiles": "res://assets/tiles.tres", "json": "res://assets/tiles.json",
		"bg": "res://assets/bg", "dusman": "e", "sus_renk": Color(0.93, 0.85, 0.93),
		"katman": [["gok", 0, 0.0, 0.0], ["daglar", 118, 0.12, 0.1], ["tepeler", 150, 0.3, 0.25]]},
	"fabrika": {"tiles": "res://assets/fabrika/tiles.tres", "json": "res://assets/fabrika/tiles.json",
		"bg": "res://assets/fabrika/bg", "dusman": "f", "sus_renk": Color(0.8, 0.72, 0.68),
		"katman": [["gok", 0, 0.0, 0.0], ["daglar", 100, 0.15, 0.1], ["tepeler", 140, 0.35, 0.25]]},
	# v1.4: city skylines (CraftPix "City Backgrounds" pack the player added),
	# steel tiles of the factory, ordinary red robots
	"sehir1": {"tiles": "res://assets/fabrika/tiles.tres", "json": "res://assets/fabrika/tiles.json",
		"bg": "res://assets/sehir/sehir1", "dusman": "", "sus_renk": Color(0.73, 0.77, 0.85),
		"katman": [["1", -84, 0.0, 0.0], ["2", -84, 0.06, 0.04], ["3", -84, 0.18, 0.09], ["4", -84, 0.3, 0.15], ["5", -84, 0.42, 0.2]]},
	"sehir2": {"tiles": "res://assets/fabrika/tiles.tres", "json": "res://assets/fabrika/tiles.json",
		"bg": "res://assets/sehir/sehir2", "dusman": "", "sus_renk": Color(0.86, 0.81, 0.82),
		"katman": [["1", -84, 0.0, 0.0], ["2", -84, 0.06, 0.04], ["3", -84, 0.15, 0.08], ["4", -84, 0.24, 0.12], ["5", -84, 0.33, 0.16], ["6", -84, 0.42, 0.2]]},
	"sehir3": {"tiles": "res://assets/fabrika/tiles.tres", "json": "res://assets/fabrika/tiles.json",
		"bg": "res://assets/sehir/sehir3", "dusman": "", "sus_renk": Color(0.79, 0.84, 0.85),
		"katman": [["1", -84, 0.0, 0.0], ["2", -84, 0.06, 0.04], ["3", -84, 0.18, 0.09], ["4", -84, 0.3, 0.15], ["5", -84, 0.42, 0.2]]},
	"sehir4": {"tiles": "res://assets/fabrika/tiles.tres", "json": "res://assets/fabrika/tiles.json",
		"bg": "res://assets/sehir/sehir4", "dusman": "", "sus_renk": Color(0.89, 0.83, 0.82),
		"katman": [["1", -84, 0.0, 0.0], ["2", -84, 0.06, 0.04], ["3", -84, 0.15, 0.08], ["4", -84, 0.24, 0.12], ["5", -84, 0.33, 0.16], ["7", -84, 0.42, 0.2]]},
	"sehir5": {"tiles": "res://assets/fabrika/tiles.tres", "json": "res://assets/fabrika/tiles.json",
		"bg": "res://assets/sehir/sehir5", "dusman": "", "sus_renk": Color(0.74, 0.81, 0.86),
		"katman": [["1", -84, 0.0, 0.0], ["2", -84, 0.06, 0.04], ["3", -84, 0.18, 0.09], ["4", -84, 0.3, 0.15], ["5", -84, 0.42, 0.2]]},
	"sehir6": {"tiles": "res://assets/fabrika/tiles.tres", "json": "res://assets/fabrika/tiles.json",
		"bg": "res://assets/sehir/sehir6", "dusman": "", "sus_renk": Color(0.95, 0.87, 1.0),
		"katman": [["1", -84, 0.0, 0.0], ["2", -84, 0.06, 0.04], ["3", -84, 0.15, 0.08], ["4", -84, 0.24, 0.12], ["5", -84, 0.33, 0.16], ["6", -84, 0.42, 0.2]]},
	"sehir7": {"tiles": "res://assets/fabrika/tiles.tres", "json": "res://assets/fabrika/tiles.json",
		"bg": "res://assets/sehir/sehir7", "dusman": "", "sus_renk": Color(0.88, 0.83, 0.87),
		"katman": [["1", -84, 0.0, 0.0], ["2", -84, 0.06, 0.04], ["3", -84, 0.18, 0.09], ["4", -84, 0.3, 0.15], ["5", -84, 0.42, 0.2]]},
	"sehir8": {"tiles": "res://assets/fabrika/tiles.tres", "json": "res://assets/fabrika/tiles.json",
		"bg": "res://assets/sehir/sehir8", "dusman": "", "sus_renk": Color(0.78, 0.81, 0.84),
		"katman": [["1", -84, 0.0, 0.0], ["2", -84, 0.06, 0.04], ["3", -84, 0.18, 0.09], ["4", -84, 0.3, 0.15], ["5", -84, 0.42, 0.2]]},
	# v1.7: level 3 "Proje Magma" - red canyon, the base's steel shaft and the
	# lava reactor. Layers name the part of the level they belong to (the
	# header line "bolgeler: kanyon 0, saft 100, reaktor 170" gives the
	# columns where each part starts); "true" = the layer repeats up and down.
	# v3.6: level 2 in the CraftPix "Industrial Zone" pack (32-px plates cut
	# into quarters: "karo32" picks the quarter from the cell's parity)
	"demir": {"tiles": "res://assets/demir/tiles.tres", "json": "res://assets/demir/tiles.json",
		"bg": "res://assets/demir/bg", "dusman": "f", "sus_renk": Color(0.78, 0.76, 0.9), "karo32": true,
		"katman": [["gok", -84, 0.0, 0.0], ["1", -84, 0.04, 0.03], ["2", -84, 0.1, 0.06], ["3", -84, 0.18, 0.09],
			["4", -84, 0.27, 0.13], ["5", -84, 0.36, 0.17]]},
	"magma": {"tiles": "res://assets/magma/tiles.tres", "json": "res://assets/magma/tiles.json",
		"bg": "res://assets/magma/bg", "dusman": "m", "sus_renk": Color(0.95, 0.72, 0.66),
		"katman": [["kanyon_gok", 0, 0.0, 0.0, "kanyon"], ["kanyon_mesa", 96, 0.08, 0.05, "kanyon"],
			["kanyon_us", 150, 0.25, 0.12, "kanyon"],
			["saft_duvar", 0, 0.2, 0.2, "saft", true], ["saft_kiris", 0, 0.45, 0.45, "saft", true],
			["reaktor_doku", 0, 0.15, 0.15, "reaktor", true], ["reaktor_isik", 120, 0.0, 0.0, "reaktor"]]},
	# v1.9: level 4 "Neon Şehir" - rooftops at night ("Cyberpunk City 2" pack
	# the player added), the face of the tower being climbed, the stormy top.
	# Its big props are animated neon signs and roof tanks (NEON_SUSLAR).
	"neon": {"tiles": "res://assets/neon/tiles.tres", "json": "res://assets/neon/tiles.json",
		"bg": "res://assets/neon/bg", "dusman": "n", "sus_renk": Color.WHITE, "suslar": "neon",
		"katman": [["cati_gok", -80, 0.0, 0.13, "cati"], ["cati_uzak", 80, 0.05, 0.03, "cati"],
			["cati_orta", 80, 0.15, 0.08, "cati"], ["cati_on", 80, 0.35, 0.16, "cati"],
			["kule_cephe", 0, 0.3, 0.3, "kule", true], ["kule_kablo", 0, 0.55, 0.55, "kule", true],
			["zirve_gok", -80, 0.0, 0.13, "zirve"], ["zirve_sehir", 136, 0.04, 0.03, "zirve"]]},
	# v2.0: levels 5-10 (araclar/grafik/karolar_v2.py, arkaplan_v2.py); each
	# front has its own soldiers (dusmanlar_v2.py)
	"buzul": {"tiles": "res://assets/buzul/tiles.tres", "json": "res://assets/buzul/tiles.json",
		"bg": "res://assets/buzul/bg", "dusman": "k", "sus_renk": Color(0.86, 0.92, 1.0),
		"katman": [["kar_gok", 0, 0.0, 0.0, "kar"], ["kar_dag", 52, 0.05, 0.03, "kar"],
			["kar_kaya", 104, 0.14, 0.08, "kar"], ["kar_agac", 92, 0.3, 0.15, "kar"],
			["us_duvar", 0, 0.3, 0.3, "us", true],
			["pist_gok", 0, 0.0, 0.0, "pist"], ["pist_hangar", 84, 0.1, 0.05, "pist"]]},
	"col": {"tiles": "res://assets/col/tiles.tres", "json": "res://assets/col/tiles.json",
		"bg": "res://assets/col/bg", "dusman": "c", "sus_renk": Color(1.0, 0.93, 0.85),
		"katman": [["col_gok", 0, 0.0, 0.0, "col"], ["col_kaya", 40, 0.12, 0.06, "col"],
			["rafineri_gok", 0, 0.0, 0.0, "rafineri"], ["rafineri_kule", 52, 0.16, 0.08, "rafineri"],
			["depo_boru", 0, 0.3, 0.3, "depo", true],
			["avlu_gok", 0, 0.0, 0.0, "avlu"], ["avlu_kaya", 40, 0.12, 0.06, "avlu"]]},
	"orman": {"tiles": "res://assets/orman/tiles.tres", "json": "res://assets/orman/tiles.json",
		"bg": "res://assets/orman/bg", "dusman": "o", "sus_renk": Color(0.85, 0.95, 0.82),
		"katman": [["orman_gok", 0, 0.0, 0.0, "orman"], ["orman_uzak", 0, 0.1, 0.05, "orman"],
			["orman_orta", 0, 0.25, 0.12, "orman"],
			["bataklik_gok", 0, 0.0, 0.0, "bataklik"], ["bataklik_harabe", 64, 0.12, 0.06, "bataklik"],
			["lab_duvar", 0, 0.15, 0.08, "lab"], ["lab_tup", 0, 0.3, 0.15, "lab"]]},
	"tren": {"tiles": "res://assets/tren/tiles.tres", "json": "res://assets/tren/tiles.json",
		"bg": "res://assets/tren/bg", "dusman": "t", "sus_renk": Color(1.0, 0.9, 0.86),
		"katman": [["tren_gok", 0, 0.0, 0.0, "", false, 0.15], ["tren_bulut_uzak", 6, 0.0, 0.02, "", false, 0.35],
			["tren_bulut", 22, 0.0, 0.03, "", false, 0.7], ["tren_tepe", 80, 0.0, 0.05, "", false, 1.2],
			["tren_direk", 92, 0.0, 0.1, "", false, 5.0], ["tren_ray", 218, 0.0, 0.0, "", false, 7.0]]},
	"uzay": {"tiles": "res://assets/uzay/tiles.tres", "json": "res://assets/uzay/tiles.json",
		"bg": "res://assets/uzay/bg", "dusman": "u", "sus_renk": Color(0.9, 0.95, 1.0),
		"katman": [["ic_duvar", 0, 0.2, 0.1, "ic"],
			["dis_gok", 0, 0.0, 0.0, "dis"], ["dis_yildiz", 0, 0.03, 0.02, "dis"],
			["dis_gezegen", 0, 0.06, 0.04, "dis"],
			["cekirdek_duvar", 0, 0.15, 0.08, "cekirdek"], ["cekirdek_on", 64, 0.35, 0.15, "cekirdek"]]},
	"cekirdek": {"tiles": "res://assets/cekirdek/tiles.tres", "json": "res://assets/cekirdek/tiles.json",
		"bg": "res://assets/cekirdek/bg", "dusman": "z", "sus_renk": Color(1.0, 0.85, 0.88),
		"katman": [["inis_gok", 0, 0.0, 0.0, "inis"], ["inis_kale", 0, 0.08, 0.04, "inis"],
			["inis_on", 0, 0.2, 0.1, "inis"],
			["koridor_duvar", 0, 0.12, 0.06, "koridor"], ["koridor_yapi", 64, 0.25, 0.12, "koridor"],
			["cekirdek_isik", 0, 0.1, 0.1, "cekirdek", true]]},
	# v3.5, 2. aşama "İstila" (levels 11-20): araclar/grafik/asama2_temalar.py;
	# the soldiers are the hive's infected (set "x", eye-wasps as drones)
	"dusus": {"tiles": "res://assets/dusus/tiles.tres", "json": "res://assets/dusus/tiles.json",
		"bg": "res://assets/dusus/bg", "dusman": "x", "sus_renk": Color(0.7, 0.6, 0.6),
		"katman": [["dusus_gok", 0, 0.0, 0.0], ["dusus_meteor", 0, 0.02, 0.01, "", false, 0.25], ["dusus_dag", 100, 0.06, 0.03], ["dusus_orman", 126, 0.15, 0.08]]},
	"karantina": {"tiles": "res://assets/karantina/tiles.tres", "json": "res://assets/karantina/tiles.json",
		"bg": "res://assets/karantina/bg", "dusman": "x", "sus_renk": Color(0.75, 0.72, 0.85),
		"katman": [["karantina_gok", 0, 0.0, 0.0], ["karantina_uzak", 98, 0.06, 0.03], ["karantina_bina", 96, 0.15, 0.08], ["karantina_kovan", 92, 0.15, 0.08]]},
	"kanal": {"tiles": "res://assets/kanal/tiles.tres", "json": "res://assets/kanal/tiles.json",
		"bg": "res://assets/kanal/bg", "dusman": "x", "sus_renk": Color(0.75, 0.82, 0.7),
		"katman": [["kanal_duvar", 0, 0.2, 0.1], ["kanal_boru", 10, 0.35, 0.15]]},
	"batik": {"tiles": "res://assets/batik/tiles.tres", "json": "res://assets/batik/tiles.json",
		"bg": "res://assets/batik/bg", "dusman": "x", "sus_renk": Color(0.75, 0.9, 0.95),
		"katman": [["batik_su", 0, 0.05, 0.02], ["batik_kaya", 0, 0.2, 0.1]]},
	"magara": {"tiles": "res://assets/magara/tiles.tres", "json": "res://assets/magara/tiles.json",
		"bg": "res://assets/magara/bg", "dusman": "x", "sus_renk": Color(0.85, 0.75, 0.95),

		"sus_ozel": { "buz_kaya": Color(0.34, 0.25, 0.47), "kaya_buyuk": Color(0.55, 0.45, 0.68) },
		"katman": [["magara_bg", 0, 0.05, 0.03], ["magara_orta", 64, 0.2, 0.1]]},
	"yaban": {"tiles": "res://assets/yaban/tiles.tres", "json": "res://assets/yaban/tiles.json",
		"bg": "res://assets/yaban/bg", "dusman": "x", "sus_renk": Color(0.8, 0.95, 0.8),
		"katman": [["yaban_gok", 0, 0.04, 0.02], ["yaban_uzak", 0, 0.12, 0.06], ["yaban_orta", 0, 0.25, 0.12]]},
	"kalinti": {"tiles": "res://assets/kalinti/tiles.tres", "json": "res://assets/kalinti/tiles.json",
		"bg": "res://assets/kalinti/bg", "dusman": "x", "sus_renk": Color(1.0, 0.9, 0.8),
		"katman": [["kalinti_gok", 0, 0.0, 0.0], ["kalinti_uzak", 70, 0.05, 0.03], ["kalinti_kule", 80, 0.1, 0.05], ["kalinti_orta", 92, 0.18, 0.08]]},
	"asansor": {"tiles": "res://assets/asansor/tiles.tres", "json": "res://assets/asansor/tiles.json",
		"bg": "res://assets/asansor/bg", "dusman": "x", "sus_renk": Color(0.85, 0.9, 1.0),
		"katman": [["asansor_gok", 0, 0.0, 0.0], ["asansor_yildiz", 0, 0.02, 0.02], ["asansor_gezegen", 0, 0.05, 0.04], ["asansor_kablo", 0, 0.3, 0.3, "", true]]},
	"anagemi": {"tiles": "res://assets/anagemi/tiles.tres", "json": "res://assets/anagemi/tiles.json",
		"bg": "res://assets/anagemi/bg", "dusman": "x", "sus_renk": Color(0.9, 0.75, 0.95),
		"katman": [["anagemi_duvar", 0, 0.15, 0.1], ["anagemi_yapi", 64, 0.3, 0.15]]},
	"kalp": {"tiles": "res://assets/kalp/tiles.tres", "json": "res://assets/kalp/tiles.json",
		"bg": "res://assets/kalp/bg", "dusman": "x", "sus_renk": Color(1.0, 0.7, 0.75),
		"katman": [["kalp_duvar", 0, 0.1, 0.05], ["kalp_damar", 0, 0.2, 0.1], ["kalp_yapi", 64, 0.3, 0.15]]},
}
## Big props of the neon theme (v1.9): the same letters as the trees and
## rocks of the other themes; the 4th value is the number of frames of an
## animated sign (a strip of frames side by side, game/sus_anim.gd).
const NEON_SUSLAR := {
	"a": ["ekran", Rect2(0, 0, 90, 60), "res://assets/neon/tabela/ekran.png", 4],
	"g": ["hayat", Rect2(0, 0, 37, 60), "res://assets/neon/tabela/hayat.png", 4],
	"h": ["harf", Rect2(0, 0, 54, 65), "res://assets/neon/tabela/harf.png", 4],
	"k": ["kucuk", Rect2(0, 0, 43, 24), "res://assets/neon/tabela/kucuk.png", 4],
	"d": ["dikey", Rect2(0, 0, 19, 38), "res://assets/neon/tabela/dikey.png", 4],
	"m": ["isik", Rect2(0, 0, 55, 68), "res://assets/neon/tabela/isik.png", 4],
	"j": ["depo", Rect2(0, 0, 71, 74), "res://assets/neon/tabela/depo.png"],
	"n": ["depo_2", Rect2(0, 0, 60, 82), "res://assets/neon/tabela/depo_2.png"],
	"p": ["blok", Rect2(0, 0, 107, 64), "res://assets/neon/tabela/blok.png"],
}

var tema: Dictionary = TEMALAR.gunbatimi

## enemy character -> [type, attrs]; a level can add or change these with
## header lines like  "dusman: X = sniper 2"
const DUSMAN := {
	"R": ["soldier", 0], "S": ["soldier", 1], "J": ["soldier", 2],
	"N": ["sniper", 1], "V": ["sniper", 2], "B": ["sandbag_sniper", 0],
	"G": ["grenade_thrower", 4], "H": ["grenade_generator", 1], "D": ["soldier_generator", 0],
	"T": ["turret", 0], "@": ["boss_tank", 0], "U": ["drone", 0], "W": ["drone", 1],
	"M": ["boss_mech", 0], "K": ["ara_kaya", 0], "O": ["ara_tirpan", 0],
	"L": ["lazer_taret", 0], "Y": ["orumcek_bot", 0], "Q": ["ara_muhafiz", 0], "Z": ["boss_drake", 0],
	"E": ["yumurta_taret", 0], "P": ["ara_komiser", 0], "A": ["boss_akbaba", 0],
	"1": ["flying_capsule", 0], "2": ["flying_capsule", 1], "3": ["flying_capsule", 2],
	"4": ["flying_capsule", 3], "5": ["flying_capsule", 4], "6": ["flying_capsule", 5],
	"7": ["flying_capsule", 6],
	# v2.0: G homing missiles, R rockets, D helper drone
	"8": ["flying_capsule", 7], "9": ["flying_capsule", 8], "0": ["flying_capsule", 9],
	# v3.6: "[" lift (rises 6 cells), "]" sliding platform (6 cells right),
	# "}" press under a ceiling
	"[": ["asansor", 6], "]": ["yatay_platform", 6], "}": ["pres", 0],
}
## decoration character -> [tile, tile above it or ""]
const DEKOR := {
	"b": ["cali_a", ""], "c": ["cali_b", ""], "e": ["cali_c", ""], "o": ["tas", ""],
	"i": ["tabela_alt", "tabela_ust"], "l": ["lamba_alt", "lamba_ust"], "f": ["cit", ""],
	"u": ["varil", ""], "y": ["cam_alt", "cam_ust"],
}
## big props from assets/cevre/cevre.png (v1.4): character -> [name, region,
## optional other picture]; drawn behind the ground, standing on the ground
## below the character
const SUSLAR := {
	"a": ["cam_buyuk", Rect2(7, 137, 88, 119)], "g": ["cam_ince", Rect2(105, 272, 47, 112)],
	"h": ["cam_koyu", Rect2(202, 272, 47, 112)], "k": ["cam_karli", Rect2(5, 273, 56, 111)],
	"d": ["kuru_agac", Rect2(294, 276, 59, 108)],
	"m": ["kaya", Rect2(0, 0, 50, 34), "res://assets/cevre/kaya_kucuk.png"],
	"j": ["kaya_buyuk", Rect2(400, 171, 101, 69)],
	"n": ["buz_kaya", Rect2(390, 271, 118, 102)], "p": ["agav", Rect2(130, 47, 93, 81)],
	"q": ["agav_2", Rect2(226, 59, 92, 69)], "s": ["kaktus", Rect2(15, 11, 39, 117)],
	"t": ["kaktus_2", Rect2(78, 8, 35, 120)], "v": ["kaktus_incir", Rect2(325, 66, 57, 62)],
	"r": ["mercan_kirmizi", Rect2(130, 199, 57, 57)], "x": ["mercan_turuncu", Rect2(197, 211, 56, 45)],
	"z": ["mercan_mor", Rect2(262, 216, 50, 40)],
}
const SUS_DOKU := "res://assets/cevre/cevre.png"
const ARKA := {"W": "duvar", "n": "duvar_pencere", "v": "duvar_izgara", "s": "duvar_serit",
	"t": "duvar_ust", "p": "duvar_boru"}
const SOLID := "#/\\%&w$_<>"

var tiles := {}
var errors: PackedStringArray = []
var info := {}
var zemin: Array[String] = []
var arka: Array[String] = []
var w := 0
var h := 0


static func build_all(dir := "res://levels") -> String:
	var report := ""
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() == "txt" and f.begins_with("bolum"):
			var b := BolumYapici.new()
			var out := dir.path_join(f.get_basename() + ".tscn")
			var err := b.build(dir.path_join(f), out)
			report += "%s -> %s: %s\n" % [f, out.get_file(), "tamam" if err == "" else err]
	return report


## Builds the level node tree straight from a text file (the game uses this
## for levels placed in the "bolumler" folder next to the exe). Returns null
## and fills `errors` on failure.
func make(txt_path: String) -> Node2D:
	var err := _parse(txt_path)
	if err != "":
		errors.append(err)
		return null
	var tname := str(info.get("tema", info.get("arkaplan", "gunbatimi"))).to_lower()
	if not TEMALAR.has(tname):
		errors.append("bilinmeyen tema '%s' (gunbatimi, fabrika, demir, magma, neon, sehir1 ... sehir8)" % tname)
		tname = "gunbatimi"
	tema = TEMALAR[tname]
	info["tema"] = tname
	var data = JSON.parse_string(FileAccess.get_file_as_string(tema.json))
	if not data is Dictionary:
		errors.append(tema.json + " okunamadı")
		return null
	tiles = data
	return _make_scene(txt_path.get_file().get_basename())


func build(txt_path: String, out_path: String) -> String:
	var root := make(txt_path)
	if root == null:
		return "; ".join(errors)
	var ps := PackedScene.new()
	var r := ps.pack(root)
	root.free()
	if r != OK:
		return "sahne paketlenemedi: " + error_string(r)
	r = ResourceSaver.save(ps, out_path)
	if r != OK:
		return "kaydedilemedi: " + error_string(r)
	return "" if errors.is_empty() else "uyarılar: " + "; ".join(errors)


# ---------------------------------------------------------------- parse --

func _parse(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "dosya yok: " + path
	var section := ""
	var dusman := DUSMAN.duplicate()
	info = {"dusman": dusman}
	for raw in FileAccess.get_file_as_string(path).split("\n"):
		var line := raw.strip_edges(false, true)
		if line.begins_with("[") and line.ends_with("]"):
			section = line.substr(1, line.length() - 2).strip_edges().to_upper()
			continue
		if section == "":
			var s := line.strip_edges()
			if s == "" or s.begins_with("#") or not s.contains(":"):
				continue
			var k := s.get_slice(":", 0).strip_edges().to_lower()
			var v := s.substr(s.find(":") + 1).strip_edges()
			if k == "dusman" and v.contains("="):
				var ch := v.get_slice("=", 0).strip_edges()
				var parts := v.get_slice("=", 1).strip_edges().split(" ", false)
				if ch.length() == 1 and parts.size() >= 1:
					dusman[ch] = [parts[0], int(parts[1]) if parts.size() > 1 else 0]
			else:
				info[k] = v
		elif section == "ZEMIN":
			zemin.append(line)
		elif section == "ARKA":
			arka.append(line)
	while not zemin.is_empty() and zemin[-1].strip_edges() == "":
		zemin.pop_back()
	if zemin.is_empty():
		return "[ZEMIN] bölümü boş"
	h = zemin.size()
	for r in zemin:
		w = max(w, r.length())
	return ""


func _z(x: int, y: int) -> String:
	if y < 0 or y >= h or x < 0:
		return "."
	var r: String = zemin[y]
	return r[x] if x < r.length() else "."


func _a(x: int, y: int) -> String:
	if y < 0 or y >= arka.size() or x < 0:
		return "."
	var r: String = arka[y]
	return r[x] if x < r.length() else "."


func _solid(ch: String) -> bool:
	return SOLID.contains(ch)


# ---------------------------------------------------------------- scene --

func _make_scene(name: String) -> Node2D:
	var root := Node2D.new()
	root.name = name.capitalize().replace(" ", "")
	root.set_script(load("res://game/level.gd"))
	root.set("bolum_adi", info.get("ad", "BÖLÜM"))
	root.set("alt_baslik", info.get("alt_baslik", ""))
	root.set("muzik", info.get("muzik", "bolum1"))
	root.set("boss_muzik", info.get("boss_muzik", "boss"))
	root.set("start_lives", int(info.get("can", "3")))
	root.set("allow_scroll_down", str(info.get("asagi_kaydir", "hayir")).to_lower() in ["evet", "true", "1"])
	# v1.9.2: "su: asit" - the level's water burns (like lava) instead of
	# being swum in
	root.set("asit", str(info.get("su", "normal")).to_lower() in ["asit", "zehir", "evet", "petrol"])
	# v2.0: "hava: kar" / "hava: kum 0:90" - weather drawn over the level
	# (snow, blowing sand, leaves, sparks), optionally only between columns
	root.set("hava", str(info.get("hava", "")))
	# v2.0: "kaygan: evet" - the theme's ground is icy (see level.buzda);
	# "yercekimi: 0.55 140:190" - weaker gravity between those columns
	root.set("kaygan", str(info.get("kaygan", "hayir")).to_lower() in ["evet", "true", "1"])
	root.set("yercekimi", str(info.get("yercekimi", "")))
	# v5.3: "tekne: 42 120:54 dur:262" - river level ridden on a boat
	root.set("tekne", str(info.get("tekne", "")))
	var cam := PackedVector2Array()
	for item in str(info.get("kamera", "")).split(" ", false):
		if item.contains(":"):
			var cx := int(item.get_slice(":", 0))
			var row := int(item.get_slice(":", 1))
			cam.append(Vector2(cx * 16 - Level.TAKIP_X, row * 16 - 176))
	root.set("camera_autoscroll", cam)
	# "kamera_dur: 98:127" - the screen's left edge stops at column 98 until
	# the player gets past column 127
	var stops := PackedVector2Array()
	for item in str(info.get("kamera_dur", "")).split(" ", false):
		if item.contains(":"):
			stops.append(Vector2(int(item.get_slice(":", 0)) * 16, int(item.get_slice(":", 1)) * 16))
	root.set("camera_stops", stops)

	root.set("tema", info.tema)
	root.set("dusman_seti", tema.dusman)
	var bg := _background()
	_add(root, root, bg)
	for c in bg.get_children():
		c.owner = root
	var back := _layer("Arka")
	# the walkable surface is 6 px below the top of a ground cell (like the
	# Dekor layer, walls and doors are drawn 6 px lower so they reach it)
	back.position = Vector2(0, 6)
	_add(root, root, back)
	var props := Node2D.new()
	props.name = "Suslar"
	_add(root, root, props)
	var ground := _layer("Tiles")
	_add(root, root, ground)
	# bottoms of crates, over the open top of the floor cell below them
	var crate_feet := _layer("SandikAlt")
	_add(root, root, crate_feet)
	# v1.7: lava ("^" surface, ";" below it): no ground, kills on touch
	var lava := _layer("Lav")
	lava.position = Vector2(0, 6)
	_add(root, root, lava)
	var decor := _layer("Dekor")
	decor.position = Vector2(0, 6)
	_add(root, root, decor)
	var enemies := Node2D.new()
	enemies.name = "Enemies"
	_add(root, root, enemies)

	for y in arka.size():
		for x in arka[y].length():
			_place_back(back, x, y)
	var spawn_script := load("res://game/enemy_spawn.gd")
	var n := 0
	var tirmanma: Array = []
	for y in h:
		for x in w:
			var ch := _z(x, y)
			if ch == "." or ch == " ":
				continue
			if ch == "^" or ch == ";":
				_put(lava, x, y, "lav_ust" if ch == "^" else "lav")
			elif ch == "+":
				_put(ground, x, y, "titrek")
			elif ch == "|" or ch == ":":
				# v3.6: ladder / rope cells: no ground, the level draws them
				tirmanma.append(Vector3i(x, y, 1 if ch == ":" else 0))
			elif ch == "<" or ch == ">":
				# v3.6: a conveyor belt on top of the ground: the cell is ground,
				# the first cell of a run places the belt (its length, + 100 = left)
				# a flat metal top under the belt (not the theme's grass or slime)
				_put(ground, x, y, "metal_ust")
				if _z(x - 1, y) != ch:
					var n_bant := 1
					while _z(x + n_bant, y) == ch:
						n_bant += 1
					var mb := Marker2D.new()
					mb.set_script(spawn_script)
					n += 1
					mb.name = "bant_%d" % n
					mb.set("enemy_type", "bant")
					mb.set("attrs", n_bant + (100 if ch == "<" else 0))
					mb.position = Vector2(x * 16 + 8, y * 16 + 8)
					_add(root, enemies, mb)
			elif _solid(ch) or ch in ["=", "-", "~"]:
				_place_ground(ground, x, y, ch)
				if ch == "&" and _z(x, y + 1) != "&" and _crate_row(x, y) == 1:
					var lx := 0
					while _z(x - lx - 1, y) == "&":
						lx += 1
					_put(crate_feet, x, y + 1, "sandik_alt_sol" if lx % 2 == 0 else "sandik_alt_sag")
			elif _suslar().has(ch):
				_sus(root, props, x, y, ch)
			elif DEKOR.has(ch):
				var d: Array = DEKOR[ch]
				_put(decor, x, y, d[0])
				if d[1] != "":
					_put(decor, x, y - 1, d[1])
			elif ch == "!":
				var flag := Marker2D.new()
				flag.set_script(spawn_script)
				n += 1
				flag.name = "kontrol_%d" % n
				flag.set("enemy_type", "kontrol")
				flag.position = Vector2(x * 16 + 8, _ground_top_below(x, y) + 6)
				_add(root, enemies, flag)
			elif ch == "*":
				var start := Marker2D.new()
				start.name = "PlayerStart"
				var gy := _ground_top_below(x, y)
				start.position = Vector2(0x48, gy - 176 + 0x60)
				_add(root, root, start)
			elif info.dusman.has(ch):
				if _z(x - 1, y) == "~" and _z(x + 1, y) == "~":
					_place_ground(ground, x, y, "~")      # sıvıdaki balığın altı boş kalmasın
				var e: Array = info.dusman[ch]
				var m := Marker2D.new()
				m.set_script(spawn_script)
				n += 1
				m.name = "%s_%d" % [e[0], n]
				m.set("enemy_type", e[0])
				m.set("attrs", e[1])
				var gy := _ground_top_below(x, y)
				var p := Vector2(x * 16 + 8, y * 16 + 8)
				if e[0] in ["boss_tank", "boss_mech", "boss_drake"]:
					p.y = gy + 6
				elif e[0] != "flying_capsule" and gy - (y + 1) * 16 < 8:
					p.y = gy - 9
				m.position = p
				_add(root, enemies, m)
			else:
				errors.append("bilinmeyen karakter '%s' (%d,%d)" % [ch, x, y])
	_surprizler(root)
	if not tirmanma.is_empty():
		root.set_meta("tirmanma", tirmanma)
	# grass caps above the start piece of each slope
	for y in h:
		for x in w:
			var code := _slope_code(x, y)
			if code == 6 and _z(x, y - 1) in [".", " "]:
				_put(ground, x, y - 1, "rampa_yukari_ust")
			elif code == 9 and _z(x, y - 1) in [".", " "]:
				_put(ground, x, y - 1, "rampa_asagi_ust")
	if not root.has_node("PlayerStart"):
		errors.append("oyuncu başlangıcı (*) yok")
	return root


## "surpriz: can 40:20 2x1; olum 60:27 3x1; isinla 80:25 2x3 30:26"
## (v5.15) SurprizAlan'lar: tür, sol üst sütun:satır, genişlik x yükseklik
## (karo), isinla için hedef sütun:satır (oyuncu o sütunda, altındaki
## zemine iner).
func _surprizler(root: Node) -> void:
	var tanim := str(info.get("surpriz", "")).strip_edges()
	if tanim == "":
		return
	var turler := {"can": 0, "olum": 1, "isinla": 2}
	var betik: Script = load("res://oyun/mekanik/surpriz_alan.gd")
	var n := 0
	for parca in tanim.split(";", false):
		var p := parca.strip_edges().split(" ", false)
		if p.size() < 3 or not turler.has(p[0]) or not p[1].contains(":") or not p[2].contains("x"):
			errors.append("surpriz: anlaşılmadı '%s'" % parca.strip_edges())
			continue
		n += 1
		var c := int(p[1].get_slice(":", 0))
		var r := int(p[1].get_slice(":", 1))
		var boy := Vector2(int(p[2].get_slice("x", 0)), int(p[2].get_slice("x", 1))) * 16.0
		var a := Area2D.new()
		a.set_script(betik)
		a.name = "surpriz_%s_%d" % [p[0], n]
		a.position = Vector2(c * 16, r * 16) + boy / 2.0
		a.set("tur", turler[p[0]])
		_add(root, root, a)
		var cs := CollisionShape2D.new()
		cs.name = "Kutu"
		var sh := RectangleShape2D.new()
		sh.size = boy
		cs.shape = sh
		_add(root, a, cs)
		if p[0] == "isinla":
			if p.size() < 4 or not p[3].contains(":"):
				errors.append("surpriz isinla: hedef sütun:satır yok '%s'" % parca.strip_edges())
				continue
			var hc := int(p[3].get_slice(":", 0))
			var hr := int(p[3].get_slice(":", 1))
			var m := Marker2D.new()
			m.name = "Hedef"
			_add(root, a, m)
			m.position = Vector2(hc * 16 + 8, _ground_top_below(hc, hr) - 1) - a.position
			a.set("hedef", m)


## The big props of the current theme.
func _suslar() -> Dictionary:
	if tema.get("suslar", "") == "neon":
		var out := SUSLAR.duplicate()
		out.merge(NEON_SUSLAR, true)
		return out
	return SUSLAR


## A big prop standing on the ground below cell (x, y), centred on the cell.
func _sus(root: Node, parent: Node, x: int, y: int, ch: String) -> void:
	var d: Array = _suslar()[ch]
	var r: Rect2 = d[1]
	var s := Sprite2D.new()
	s.name = "%s_%d" % [d[0], x]
	s.texture = load(d[2] if d.size() > 2 else SUS_DOKU)
	s.region_enabled = true
	s.region_rect = r
	s.centered = false
	if d.size() > 3 and int(d[3]) > 1:
		# an animated neon sign: the strip of frames, stepped by sus_anim.gd
		s.region_rect = Rect2(r.position, Vector2(r.size.x * int(d[3]), r.size.y))
		s.hframes = int(d[3])
		s.set_script(load("res://game/sus_anim.gd"))
	var gy := _ground_top_below(x, y)
	# the surface is 6 px below the cell top; sink the foot 2 px into it
	s.position = Vector2(x * 16 + 8 - floorf(r.size.x / 2), gy + 8 - r.size.y)
	s.modulate = tema.get("sus_ozel", { }).get(d[0], tema.get("sus_renk", Color.WHITE))
	_add(root, parent, s)


func _add(root: Node, parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = root


func _layer(name: String) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = name
	l.tile_set = load(tema.tiles)
	return l


func _put(layer: TileMapLayer, x: int, y: int, tile: String) -> void:
	if not tiles.has(tile):
		errors.append("karo yok: " + tile)
		return
	var t: Dictionary = tiles[tile]
	layer.set_cell(Vector2i(x, y), 0, Vector2i(int(t.x), int(t.y)))


func _ground_top_below(x: int, y: int) -> int:
	for yy in range(y + 1, h):
		var ch := _z(x, yy)
		if _solid(ch) or ch in ["=", "-", "~", "+"]:
			return yy * 16
	return h * 16


## v3.6 "karo32" themes: the quarter of a 32-px plate for this cell -
## prefix + row class (0 surface, 1 under it, 2 / 3 even / odd deeper) +
## side (l / r edge, m0 / m1 by column parity).
func _k32(pre: String, x: int, y: int, ch: String, open_up: bool, open_l: bool, open_r: bool) -> String:
	var rc := 0
	if not open_up:
		var d := 0
		while _z(x, y - d - 1) == ch:
			d += 1
		rc = 2 if d == 0 else (1 if d == 1 else (2 if d % 2 == 0 else 3))
	var side := "l" if open_l else ("r" if open_r else "m%d" % (x % 2))
	return "%s%d_%s" % [pre, rc, side]


func _var(x: int, y: int) -> String:
	return ["a", "b", "c"][(x * 7 + y * 13) % 3]


## 6 / 8 rising (start / main), 9 / 11 falling (start / main), 0 otherwise
func _slope_code(x: int, y: int) -> int:
	var ch := _z(x, y)
	if ch == "/":
		var l := _z(x - 1, y)
		return 6 if l == "#" or l == "/" or l == "%" else 8
	if ch == "\\":
		var r := _z(x + 1, y)
		return 9 if r == "#" or r == "\\" or r == "%" else 11
	return 0


## 0 = top row of a crate, 1 = bottom row (crates are 2 cells high)
func _crate_row(x: int, y: int) -> int:
	var ly := 0
	while _z(x, y - ly - 1) == "&":
		ly += 1
	return ly % 2


func _place_ground(layer: TileMapLayer, x: int, y: int, ch: String) -> void:
	var up := _z(x, y - 1)
	# a crate standing on this cell covers its open top, so draw the surface
	var open_up := (not _solid(up) or (up == "&" and ch != "&")) and up != "~"
	var open_l := not _solid(_z(x - 1, y)) and _z(x - 1, y) != "~"
	var open_r := not _solid(_z(x + 1, y)) and _z(x + 1, y) != "~"
	match ch:
		"#":
			if _slope_code(x - 1, y) == 6:
				_put(layer, x, y, "rampa_yukari_7")
			elif _slope_code(x + 1, y) == 9:
				_put(layer, x, y, "rampa_asagi_10")
			elif tema.get("karo32", false):
				_put(layer, x, y, _k32("z", x, y, ch, open_up, open_l, open_r))
			elif open_up:
				_put(layer, x, y, "ot_sol" if open_l else "ot_sag" if open_r else "ot_" + _var(x, y))
			else:
				_put(layer, x, y, "toprak_sol" if open_l else "toprak_sag" if open_r else "toprak_" + _var(x, y))
		"/":
			_put(layer, x, y, "rampa_yukari_6" if _slope_code(x, y) == 6 else "rampa_yukari_8")
		"\\":
			_put(layer, x, y, "rampa_asagi_9" if _slope_code(x, y) == 9 else "rampa_asagi_11")
		"%":
			if tema.get("karo32", false):
				_put(layer, x, y, _k32("k", x, y, ch, open_up, open_l, open_r))
			elif open_up:
				_put(layer, x, y, "metal_ust_sol" if open_l else "metal_ust_sag" if open_r else "metal_ust")
			else:
				_put(layer, x, y, "metal_blok")
		"&":
			var lx := 0
			while _z(x - lx - 1, y) == "&":
				lx += 1
			var ly := 0
			while _z(x, y - ly - 1) == "&":
				ly += 1
			_put(layer, x, y, _crate(lx % 2, ly % 2))
		"=":
			var l := _z(x - 1, y) == "="
			var r := _z(x + 1, y) == "="
			_put(layer, x, y, ("kopru_2" if x % 2 and tiles.has("kopru_2") else "kopru") if l and r else "kopru_sol" if not l else "kopru_sag")
		"-":
			var l := _z(x - 1, y) == "-"
			var r := _z(x + 1, y) == "-"
			_put(layer, x, y, ("kaya_2" if x % 2 and tiles.has("kaya_2") else "kaya") if l and r else "kaya_sol" if not l else "kaya_sag")
		"$":
			# living tissue: glowing crust on top, veins below it, dark inside
			var top := "doku_ust_" if open_up else ("doku_alt_" if _z(x, y - 2) != "$" else "doku_")
			if open_l:
				_put(layer, x, y, top + "sol")
			elif open_r:
				_put(layer, x, y, top + "sag")
			else:
				_put(layer, x, y, top + (["a", "b"][(x * 7 + y) % 2] if top == "doku_" else _var(x, y)))
		"~":
			_put(layer, x, y, "su")
		"w":
			_put(layer, x, y, "su_derin")
		"_":
			# v2.0: ice (slippery; themes without ice tiles draw metal)
			var ad := ("buz_ust_sol" if open_l else "buz_ust_sag" if open_r else "buz_ust") if open_up else "buz_blok"
			if not tiles.has(ad):
				ad = ("metal_ust" if open_up else "metal_blok")
			_put(layer, x, y, ad)


func _crate(col: int, row: int) -> String:
	# sandik_us (upper left), sandik_ss (upper right), sandik_as (lower left), sandik_sa (lower right)
	return ["sandik_us", "sandik_ss", "sandik_as", "sandik_sa"][row * 2 + col]


func _place_back(layer: TileMapLayer, x: int, y: int) -> void:
	var ch := _a(x, y)
	if ARKA.has(ch):
		var ad: String = ARKA[ch]
		if tiles.has(ad + "_11"):        # v3.6: 32-px walls, quarter by parity
			ad += "_%d%d" % [x % 2, y % 2]
		_put(layer, x, y, ad)
	elif ch == "D":
		var lx := 0
		while _a(x - lx - 1, y) == "D":
			lx += 1
		var ly := 0
		while _a(x, y - ly - 1) == "D":
			ly += 1
		var col := "l" if lx % 2 == 0 else "r"
		var row: String = ["t", "m", "b"][ly % 3]
		_put(layer, x, y, "kapi_" + row + col)


func _background() -> CanvasLayer:
	var bg := CanvasLayer.new()
	bg.name = "ArkaPlan"
	bg.set_script(load("res://game/arka_plan.gd"))
	# parts of the level: "bolgeler: kanyon 0, saft 100, reaktor 170"
	var zones := []
	for item in str(info.get("bolgeler", "")).split(",", false):
		var parts := item.strip_edges().split(" ", false)
		if parts.size() == 2:
			zones.append([parts[0], int(parts[1]) * 16])
	if not zones.is_empty():
		bg.set_meta("bolgeler", zones)
	for l in tema.katman:
		var path: String = tema.bg.path_join("%s.png" % l[0])
		if not ResourceLoader.exists(path):
			continue
		var s := Sprite2D.new()
		s.name = str(l[0]).capitalize()
		s.texture = load(path)
		s.centered = false
		s.position = Vector2(0, l[1])
		s.set_meta("hiz", Vector2(l[2], l[3]))
		if l.size() > 4:
			s.set_meta("bolge", l[4])
		if l.size() > 5 and l[5]:
			s.set_meta("dikey", true)
		if l.size() > 6:
			s.set_meta("kayma", float(l[6]))
		bg.add_child(s)
	return bg
