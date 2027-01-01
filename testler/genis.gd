extends "res://testler/ortak.gd"
## 13.9: 19,5:9 telefonda bölüm bütün ekrana yayılır, kurallar 426 birimde kalır. Çalıştır:
## res://testler/genis.tscn -- --bolum 1 --god --sessiz --dokunmatik-test --pencere 1042x481 --guvenli-alan 53,0,936,458 [--kare-yol KLASOR]

func _denetle() -> void:
	if not OS.has_feature("editor") or not Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	var ekran: Ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	var ana = ekran.vp.get_child(0)
	await bekle(100)
	while ana.perde._rect.color.a > 0.0:
		await bekle(5)
	var d: Dunya = ana.dunya
	var pencere := Vector2(1042, 481)
	dene(Ekran.en > 510 and ekran.vp.size == Vector2i(Ekran.en, 240) * Ekran.ic, "bölüm geniş çizilir")
	dene(ekran.resim.position.x <= 0.0 and ekran.resim.position.x + ekran.resim.size.x >= pencere.x and is_equal_approx(ekran.resim.size.y, pencere.y), "resim ekranı kaplar")
	dene(ekran.arayuz.position.x >= 53.0 and ekran.arayuz.position.x + ekran.arayuz.size.x <= 53.0 + 936.0, "gösterge çentiğe girmez")
	dene(ekran.oyun_noktasi(ekran.arayuz.position).is_zero_approx(), "dokunuş göstergeye göre")
	var o = d.oyuncular[0]
	var p: Vector2 = ekran.oyun_noktasi(ekran.pencere_noktasi(o.global_position - d.cam))
	dene(p.distance_to(o.global_position - d.cam) < 1.0 and d.kamera.offset.x == -Kamera.kay, "dünya noktası penceredeki yerinde")
	dene(Kamera.kay == (Ekran.en - 426) / 2.0 and d.cam.x >= 0.0, "iki yanda eşit pay")
	d.cam.x = d.level_size.x - 426.0
	d.kamera.genislet()
	dene(Kamera.kay == Ekran.en - 426.0, "bölüm sonunda sağ kenar taşmaz")
	d.kamera.baslat(Vector2.ZERO)
	await bekle(3)
	d.duraklat(true)
	await bekle(5)
	await cek("mola")
	ana.mola_ayar()
	await bekle(30)
	await cek("mola_ayar")
	ana.screen.kapat() if ana.screen.has_method("kapat") else ana.geri()
	await bekle(20)
	FotoModu.ac(ekran, d)
	await bekle(5)
	dene(Ekran.en == 426 and Kamera.kay == 0.0, "fotoğraf 16:9")
	await cek("foto")
	FotoModu.aktif.sec("geri")
	await bekle(5)
	dene(Ekran.en > 510, "fotoğraftan dönünce yine geniş")
	d.duraklat(false)
	ana._game_over()
	await bekle(60)
	await cek("bitti")
	ana._bolumu_kapat()
	await bekle(5)
	dene(Ekran.en == 426 and ekran.resim.size == ekran.arayuz.size, "menüde 16:9")
	print("GENIS ", say - hata, "/", say, " hata=", hata)
	get_tree().quit(1 if hata else 0)
