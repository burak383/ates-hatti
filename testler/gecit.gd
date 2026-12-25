extends "res://testler/ortak.gd"

func _denetle() -> void:
	if not OS.has_feature("editor") or not Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	var ekran: Ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await bekle(115)
	await cek("hud_hd")
	var oyun = ekran.vp.get_child(0)
	var d = oyun.dunya
	var g = d.paylasim
	var p = d.oyuncular[0]
	var q = d.oyuncular[1]
	var secili_evren: int = Ayar.evren_modu
	dene(g != null,"eşli paylaşım sistemi hazır")
	dene(secili_evren in Ayar.EVRENLER,"menü evreni seçili")
	g.tus(0)
	await bekle(2)
	dene(Ayar.evren_modu == secili_evren,"savaş girdisi evreni değiştirmiyor")
	q.global_position = p.global_position + Vector2(22,0)
	p.canlar = 3
	var once: int = q.canlar
	d.girdiler[0].dokunus |= Girdi.YUKARI
	g.tus(0)
	await bekle(2)
	dene(q.canlar == once+1 and p.canlar == 2,"can paylaşımı")
	dene(Ayar.evren_modu == secili_evren,"can paylaşımı görünüm tercihini koruyor")
	p.silah_no = 1
	q.silah_no = 2
	d.girdiler[1].dokunus |= Girdi.ASAGI
	g.tus(1)
	await bekle(2)
	dene(p.silah_no == 2 and q.silah_no == 1,"silah takası")
	dene(Ayar.evren_modu == secili_evren,"silah takası görünüm tercihini koruyor")
	dene(g.takas == 2,"son frekans paylaşım kaydı")
	oyun._bolumu_kapat()
	await bekle(3)
	print("EVREN/ PAYLAŞIM ",say-hata,"/",say," hata=",hata)
	get_tree().quit(1 if hata else 0)
