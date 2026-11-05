## v5 motoru: bölüm dosyalarındaki düşman adları -> yeni motordaki betikler.
## Bölüm dosyaları eski adları kullanmaya devam eder (soldier, turret...);
## henüz yazılmamış bir tür sessizce atlanır (Dunya bir kez yazar).
class_name DusmanKatalogu
extends RefCounted

const YOLLAR := {
	"soldier": "res://oyun/dusman/asker.gd",
	"soldier_generator": "res://oyun/dusman/asker_kapisi.gd",
	"sniper": "res://oyun/dusman/keskin_nisanci.gd",
	"sandbag_sniper": "res://oyun/dusman/siper.gd",
	"turret": "res://oyun/dusman/taret.gd",
	"drone": "res://oyun/dusman/dron.gd",
	"flying_capsule": "res://oyun/dusman/ucan_kapsul.gd",
	"weapon_item": "res://oyun/dusman/silah_kutusu.gd",
}

static var _onbellek := {}


static func betik(tur: String):
	if _onbellek.has(tur):
		return _onbellek[tur]
	var b = null
	if YOLLAR.has(tur) and ResourceLoader.exists(YOLLAR[tur]):
		b = load(YOLLAR[tur])
	_onbellek[tur] = b
	return b
