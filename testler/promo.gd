extends "res://testler/ortak.gd"
## 12.82: promosyon kodu sayfası ve mağazadan dönüş. Çalıştır: res://testler/promo.tscn -- --menu --sessiz --satin-sahte --god [--resim DOSYA]

class SahtePlay extends Object:
	var cagri: Array = []
	func yenile() -> void: cagri.append("yenile")
	func tuket(t: String) -> void: cagri.append(t)
	func puan_iste() -> void: cagri.append("puan")


func _denetle() -> void:
	if not OS.has_feature("editor") or not Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	var ekran: Ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await bekle(40)
	var ana = ekran.vp.get_child(0)
	dene("promo" in ana.screen.ids, "ana menüde PROMO KOD")
	ana.screen._sec("promo")
	await bekle(10)
	var y = ana.yerel
	dene(y.acik and y.durum == "promo", "sayfa açıldı")
	Ayar.kredi = 0
	for k in ["", "ab", "KOD/../x", "KOD?x=1", "ÇÖĞÜ1", "a&b=c1"]:
		y.promo._alan.text = k
		y.promo._kullan()
		dene(Ayar.kredi == 0, "bozuk kod geçmez: " + k)
	y.promo._alan.text = " YAZ 2027 "
	y.promo._kullan()
	dene(Ayar.kredi == 500 and "500" in y.bilgi.text, "hediye gelir")
	y.promo._kullan()
	dene(Ayar.kredi == 500, "aynı kod ikinci kez kredi vermez")
	var a := OS.get_cmdline_user_args()
	if a.has("--resim"):
		await bekle(20)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[a.find("--resim") + 1])
	y.geri()
	await bekle(5)
	dene(not y.acik, "geri menüye döner")
	for os in Satin.KOD_ADRES:
		dene(Satin.KOD_ADRES[os].begins_with("https://") and Satin.KOD_ADRES[os].ends_with("code="), "adres " + os)
	# Play Store'da kullanılan kod: oyuna dönünce satın almalar yeniden sorulur
	var play := SahtePlay.new()
	Satin._eklenti = play
	Satin.mesgul = true
	Satin.notification(NOTIFICATION_APPLICATION_RESUMED)
	dene(play.cagri.is_empty(), "ödeme sürerken sorulmaz")
	Satin.mesgul = false
	Satin.notification(NOTIFICATION_APPLICATION_RESUMED)
	dene(play.cagri == ["yenile"], "dönüşte sorulur")
	Satin._tuketim("kredi_1500", "belirtec")
	Satin._tuketim("kredi_1500", "belirtec")
	dene(Ayar.kredi == 2000 and play.cagri.has("belirtec"), "mağazadan gelen paket bir kez verilir")
	# 13.2: puanlama penceresi her bölüm için bir kez istenir
	Ayar.puan_istendi = 0
	dene(not Satin.puan_iste(3) and Satin.puan_iste(4) and not Satin.puan_iste(4) and Satin.puan_iste(11) and not Satin.puan_iste(4), "puan sırası")
	dene(play.cagri.count("puan") == 2, "Google'dan iki kez istenir")
	Satin._eklenti = null
	play.free()
	print("PROMO ", say - hata, "/", say, " hata=", hata)
	get_tree().quit(1 if hata else 0)
