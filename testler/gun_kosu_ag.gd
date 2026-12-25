extends Node
# Günün koşusu uçtan uca: Firebase öykünücüsü ve yerel worker (firebase/worker/test/sunucu.mjs) açıkken
# godot --headless --path . res://testler/gun_kosu_ag.tscn -- --sessiz --firebase-test --lan-dene ev /tmp --sunucu-adres http://127.0.0.1:8787 [--cikti KLASOR]

var say := 0
var hata := 0
var ana
var cikti := ""

func dene(ok: bool, ne: String) -> void:
	say += 1
	if not ok:
		hata += 1
		push_error(ne)

func bekle(kosul: Callable, sn := 60.0) -> bool:
	var an := Time.get_ticks_msec()
	while not kosul.call() and Time.get_ticks_msec() - an < sn * 1000:
		await get_tree().process_frame
	return kosul.call()

func cek(ad: String) -> void:
	if cikti != "":
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(cikti.path_join(ad + ".png"))

func sayfa():
	return ana.screen._atlas if ana.screen is BaslikEkrani else null

func hazir() -> bool:
	return is_instance_valid(sayfa()) and not sayfa().mesgul

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if not OS.has_feature("editor") or not a.has("--sunucu-adres"):
		get_tree().quit(2)
		return
	if a.has("--cikti"):
		cikti = a[a.find("--cikti") + 1]
	var ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	ana = ekran.vp.get_child(0)
	await get_tree().physics_frame
	ana.ilk_baslik = false
	ana._show_title("modlar")
	ana.screen.gun_kosu_ac()
	dene(await bekle(hazir), "sayfa açıldı")
	await cek("kosu_bos")
	dene(sayfa().v.get("hak", 0) == 5 and sayfa().v.ben == null, "beş hak")
	sayfa().tus(Girdi.START)
	dene(await bekle(func(): return is_instance_valid(ana.gun_kosu) and ana.gun_kosu.kare > 0), "koşu başladı")
	dene(ana.gun_kosu.bilet != "", "biletli")
	ana.gun_kosu.kaynak = func(): return Girdi.SAG | (Girdi.ATES if ana.gun_kosu.kare % 12 < 6 else 0) | (Girdi.ZIPLA if ana.gun_kosu.kare % 50 < 8 else 0)
	await bekle(func(): return ana.gun_kosu.kare >= 400)
	await cek("kosu_oyun")
	ana.dunya.meydan_bitir(false, "test")
	dene(await bekle(func(): return hazir() and sayfa().v.get("ben") is Dictionary), "puan listede")
	dene(sayfa().son.puan == int(sayfa().v.ben.puan) and int(sayfa().v.hak) == 4 and sayfa().bekleyen.is_empty(), "gönderildi")
	print("KOŞU ", sayfa().not_, " hak=", sayfa().v.hak)
	await cek("kosu_dunya")
	for i in 3:
		sayfa().tus(Girdi.SAG)
	dene(await bekle(func(): return hazir() and sayfa().dun.has("dunya")), "dün")
	sayfa().tus(Girdi.ASAGI)
	await cek("kosu_dun")
	dene(sayfa()._izlenir(0), "birinci izlenir")
	sayfa().tus(Girdi.START)
	dene(await bekle(func(): return is_instance_valid(ana.gun_kosu) and ana.gun_kosu.kare > 100), "tekrar başladı")
	dene(ana.gun_kosu.izleme, "izleme")
	await cek("kosu_izle")
	ana.gun_kosu.kaynak = func(): return Girdi.ATES
	dene(await bekle(hazir, 400), "tekrar bitti")
	if sayfa() == null:
		get_tree().quit(1)
		return
	dene(sayfa().son.get("tutuyor", false), "kayıt tutuyor")
	print("TEKRAR ", sayfa().not_)
	await cek("kosu_izlendi")
	print("KOSU_AG %d hata=%d" % [say, hata])
	get_tree().quit(1 if hata else 0)
