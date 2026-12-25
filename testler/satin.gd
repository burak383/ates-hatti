extends Node
# 12.47 satın alma doğrulaması: sahte fişte ürün verilmez; doğrulama kurulmadıysa ya da internet yoksa oyuncu beklemez.
# Çalıştırma testler/yedek.gd ile aynı (ayrı XDG_DATA_HOME, --yedek-dene, --firebase-test --lan-dene ev /tmp --sunucu-adres ...).

class SahteMagaza extends RefCounted:
	var biten: Array = []
	func finish_transaction(id): biten.append(id)
	func get_pending_event_count(): return 0

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if not OS.has_feature("editor") or not a.has("--yedek-dene") or not a.has("--sunucu-adres") or not OS.has_environment("XDG_DATA_HOME") or Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	var f = preload("res://game/bulut830.gd").new()
	add_child(f)
	Sunucu.f = f
	await f.nabiz()
	var m := SahteMagaza.new()
	Satin._ios = m
	Ayar.kredi = 0
	Ayar.kredi_islemleri = []
	Satin.sahip = {}
	var s: Array = []
	await Satin._ios_teslim("kredi_500", "9001", "a.b.c")
	s.append(Ayar.kredi == 0 and m.biten == ["kredi_500"] and Satin.durum == "SATIN ALMA DOĞRULANAMADI")
	await Satin._ios_teslim("tam_surum", "9002", "a.b.c")
	s.append(not Satin.sahip_mi("tam_surum"))
	await Satin._ios_teslim("kredi_500", "9003", "")            # Apple anahtarı kurulmamış: cihazdaki cevap
	s.append(Ayar.kredi == 500)
	await Satin._ios_teslim("kredi_500", "9003", "")
	s.append(Ayar.kredi == 500)                                 # aynı işlem ikinci kez kredi vermez
	Sunucu.kesik = true
	await Satin._ios_teslim("tam_surum", "9004", "a.b.c")       # internet yok
	s.append(Satin.sahip_mi("tam_surum"))
	Sunucu.kesik = false
	Satin._ios = null
	await Satin._android_tuketim("kredi_500", "g".repeat(40))
	s.append(Ayar.kredi == 1000)
	print("SATIN ", s)
	get_tree().quit(0 if s.size() == 6 and s.all(func(x): return x) else 1)
