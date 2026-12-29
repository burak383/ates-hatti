extends "res://testler/ortak.gd"
## 12.80: mola menüsünden AYARLAR, dokunuşla telsiz ve sahne geçme. Çalıştır:
## res://testler/mola.tscn -- --bolum 1 --god --sessiz --dokunmatik-test --telsiz-test --pencere 1278x720 [--kare-yol KLASOR]

func dokun(ekran: Ekran, p: Vector2, bas: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = p
	e.pressed = bas
	ekran._input(e)

func ekranda(ekran: Ekran, p: Vector2) -> Vector2:      # oyun noktası -> ekran
	var o := ekran.oyun_noktasi(Vector2.ZERO)
	return (p - o) / (ekran.oyun_noktasi(Vector2.ONE) - o)

func _denetle() -> void:
	if not OS.has_feature("editor") or not Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	var ekran: Ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await bekle(230)
	var ana = ekran.vp.get_child(0)
	var d = ana.dunya
	var k = d.hud.get_node_or_null("Telsiz")
	dene(k != null and k.visible, "telsiz açık")
	var satir: int = k._i
	dokun(ekran, ekranda(ekran, Vector2(k._sol + 30, 225)), true)
	await bekle(3)
	dene(k._i == satir + 1, "kutuya dokununca sonraki satır")
	await bekle(12)
	dokun(ekran, ekranda(ekran, k._atla_alani().get_center()), true)
	await bekle(3)
	dene(not is_instance_valid(k), "ATLA konuşmayı bitirir")
	d.duraklat(true)
	await bekle(5)
	await cek("mola")
	var kare: int = d.frame
	dokun(ekran, ekranda(ekran, d.hud.durak.position + d.hud.durak.alan(1).get_center()), true)
	await bekle(30)
	dene(ana.screen is BaslikEkrani and ana.screen.sayfa == "ayar", "AYARLAR açılır")
	await cek("ayar")
	var eski := Ayar.ses_muzik
	ana.screen._sekme_sec(3)
	await bekle(10)
	ana.screen._degistir("muzik", -1 if eski > 0 else 1)
	dene(Ayar.ses_muzik != eski, "ayar değişir")
	await cek("ses")
	ana.geri()
	await bekle(5)
	dene(ana.screen == null and d.hud.visible and d.duraklatildi and d.frame == kare, "GERİ molaya döner, oyun yerinde")
	d.mola_sec("devam")
	await bekle(20)
	dene(d.frame > kare, "oyun sürer")
	# Sahnede basılı tutmak ATLA, kısa dokunuş ileri
	ana._bolumu_kapat()
	ana.dunya = null
	var bitti := [false]
	_oynat(ana, bitti)
	await bekle(60)
	dokun(ekran, Vector2(600, 300), true)
	await bekle(5)
	dokun(ekran, Vector2(600, 300), false)
	await bekle(60)
	dene(not bitti[0], "kısa dokunuş sahneyi geçmez")
	dokun(ekran, Vector2(600, 300), true)
	await bekle(25)
	await cek("tut")
	await bekle(30)
	dokun(ekran, Vector2(600, 300), false)
	await bekle(40)
	dene(bitti[0], "basılı tutmak sahneyi geçer")
	print("MOLA ", say - hata, "/", say, " hata=", hata)
	get_tree().quit(1 if hata else 0)

func _oynat(ana, bitti: Array) -> void:
	await ana._hikaye_goster(Hikaye.brifing(8))
	bitti[0] = true
