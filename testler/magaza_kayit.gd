extends Node
## 12.85.4: mağaza ürünleri kayıt dosyasından ve bulut yedeğinden eksiksiz döner. Kayıt yazar, ayrı veri klasörü şart:
## XDG_DATA_HOME=/tmp/veri_mk godot --headless --path . res://testler/magaza_kayit.tscn -- --sessiz --kayit-dene

var say := 0
var hata := 0


func dene(ok: bool, ne: String) -> void:
	say += 1
	hata += int(not ok)
	print("OK " if ok else "HATA ", ne)


func _bos() -> void:
	Ayar.kredi = 0
	Ayar.yetenek_alinan = []
	Ayar.yetenek_takili = []
	Ayar.gorunum_acik = []
	Ayar.koleksiyon_odul = 0
	Ayar.dron_tecrube = {}
	Ayar.sezon = {}
	for raf in Gorunum.RAF.values():
		Ayar.set(raf[0], raf[1][0].id)


func _tam() -> bool:
	return (Ayar.kredi == 321 and DronGovde.seviye_bul("gv_ari") == 3 and Ayar.sezon.get("alinan") == 1 and Sezon.adim() == 1 and Magaza.satilanlar(Magaza.TUMU).all(Magaza.sahip) and Magaza.sahip("r_efsane") and Magaza.sahip("b_iz_gok")
		and Ayar.yetenek_takili == ["kalp", "dron", "cevik"] and Magaza.odul_ver().is_empty())


func _ready() -> void:
	if not OS.has_environment("XDG_DATA_HOME") or not OS.get_cmdline_user_args().has("--kayit-dene") or Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	await get_tree().process_frame
	Sunucu.f = preload("res://game/bulut830.gd").new()
	add_child(Sunucu.f)
	_bos()
	Ayar.kredi = 90000
	for u in Magaza.satilanlar(Magaza.TUMU):
		Magaza.al(u)
	Magaza.odul_ver()
	Ayar.yetenek_takili = ["kalp", "dron", "cevik"]
	for u in ["r_efsane", "b_iz_gok", "z_atl_altin", "d_dr_mor", "s_sl_altin"]:
		Magaza.tak(u)
	Ayar.kredi = 321
	Ayar.dron_tecrube = {"gv_ari": 130}
	Ayar.sezon = {"no": Sezon.no(), "puan": 70, "alinan": 1}
	dene(_tam() and Ayar.kaydet(), "hepsi alındı ve kaydedildi")
	var yedek := JSON.stringify(Yedek.topla())
	_bos()
	Input.joy_connection_changed.disconnect(TusIpucu.kol_degisti)
	Ayar._ready()
	dene(_tam() and Gorunum.takili("r") == "efsane" and Gorunum.takili("b") == "iz_gok" and Gorunum.takili("z") == "atl_altin" and Gorunum.takili("d") == "dr_mor" and Gorunum.takili("s") == "sl_altin", "kayıt dosyasından döndü")
	_bos()
	dene(Yedek.uygula(JSON.parse_string(yedek)) and _tam(), "buluttan döndü")
	var hile: Dictionary = JSON.parse_string(yedek)
	hile.gorunum_acik = ["uydurma", "iz_mor"]
	hile.koleksiyon = -5
	hile.takili = ["yuva", "kalp", "dron", "cevik", "uzman"]
	Yedek.uygula(hile)
	dene(Ayar.gorunum_acik == ["iz_mor"] and Ayar.koleksiyon_odul == 0 and Ayar.yetenek_takili == ["kalp", "dron", "cevik"], "uydurma ürün ve sınır aşımı süzülür")
	print("MAGAZA KAYIT ", say - hata, "/", say, " hata=", hata)
	get_tree().quit(1 if hata else 0)
