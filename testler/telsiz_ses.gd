extends "res://testler/ortak.gd"
## 12.85.2: telsiz sesi gerçekten okunuyor mu? Ses motoru ve ekran ister (--headless olmaz):
## res://testler/telsiz_ses.tscn -- --windowed --menu --dil tr


func _denetle() -> void:
	var ekran: Ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await bekle(60)
	var b = ekran.vp.get_child(0).screen
	dene(Ses.studyo.hazir and not Ses.studyo.okuma_sesleri().is_empty(), "bu dilde ses var")
	Ayar.telsiz_sesi = false
	Ayar.telsiz_swap = false
	b._sayfa_kur("ayar")
	for durum in [["A", true], ["B", true], ["KAPALI", false]]:
		b._degistir("telses", 1)
		await get_tree().create_timer(0.4).timeout
		dene(durum[0] in b._deger("telses") and DisplayServer.tts_is_speaking() == durum[1], "ayar örneği " + durum[0])
	Ayar.telsiz_sesi = true
	var k := TelsizKutusu.new()
	k.kur(TelsizKutusu.bolum_satirlari(1, "giris", false))
	add_child(k)
	await get_tree().create_timer(1.5).timeout
	dene(DisplayServer.tts_is_speaking(), "bölüm konuşması okunur")
	k.queue_free()
	await get_tree().create_timer(0.5).timeout
	dene(not DisplayServer.tts_is_speaking(), "kutu kapanınca susar")
	print("TELSIZ SES ", say - hata, "/", say, " hata=", hata)
	get_tree().quit(1 if hata else 0)
