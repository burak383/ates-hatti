extends "res://testler/ortak.gd"
## 12.83: ad girişi, OYUN BİTTİ ve görev sonucu yalnız dokunarak geçilir (duraklat düğmesi gerekmez).
## Çalıştır: res://testler/dokun_ekran.tscn -- --bolum 1 --god --sessiz --dokunmatik-test --pencere 1278x720 [--resim KLASOR]

var ekran: Ekran
var klasor := ""


func _bekle_ekran(kosul: Callable) -> bool:
	for i in 900:
		await bekle(1)
		if kosul.call():
			await bekle(35)
			return true
	return false


## Düğmenin ortasına gerçek dokunma olayı yollar.
func _bas(ad: String) -> void:
	var k = ekran.vp.get_child(0).screen
	for d in k.dugmeler:
		if d[1] == ad:
			var p: Vector2 = (d[0] as Rect2).get_center() / Vector2(Dunya.VIEW) * ekran.resim.size + ekran.resim.position
			for basili in [true, false]:
				var e := InputEventScreenTouch.new()
				e.position = p
				e.pressed = basili
				ekran._input(e)
				await bekle(2)
			return
	dene(false, "düğme yok: " + ad)


func _resim(ad: String) -> void:
	if klasor != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(klasor + "/" + ad + ".png")


func _denetle() -> void:
	if not OS.has_feature("editor") or not Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	var a := OS.get_cmdline_user_args()
	klasor = a[a.find("--resim") + 1] if a.has("--resim") else ""
	ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	var ana = ekran.vp.get_child(0)
	await _bekle_ekran(func() -> bool: return is_instance_valid(ana.dunya) and ana.dunya.frame > 60)
	Skor.etkin = true
	ana.continues = 2
	ana.dunya.puan = 654321
	ana._game_over()
	dene(await _bekle_ekran(func() -> bool: return ana.screen is DokunKatman and ana.screen.dugmeler.size() > 20), "ad ekranı klavyeli")
	dene(ekran.dokunmatik._gorunen().is_empty(), "oyun düğmeleri gizli")
	var g: AdGirisi = ana.screen.get_child(0)
	for i in 20:
		if g.ad != "" or g._imlec > 0:
			await _bas("SİL")
	for h in ["A", "Y", "Ş", "E", "7"]:
		await _bas(h)
	dene(g.ad == "AYŞE7", "ad yazıldı: " + g.ad)
	await _resim("ad")
	await _bas("TAMAM")
	dene(await _bekle_ekran(func() -> bool: return ana.screen is DokunKatman and ana.screen.dugmeler.size() == 2), "OYUN BİTTİ düğmeli")
	dene(Skor.son_ad == "AYŞE7", "ad kaydedildi")
	await _resim("bitti")
	var eski = ana.dunya
	await _bas("DEVAM")
	dene(await _bekle_ekran(func() -> bool: return is_instance_valid(ana.dunya) and ana.dunya != eski and ana.dunya.frame > 20) and ana.continues == 1, "DEVAM bölümü başlatır")
	ana.dunya.puan = 0
	ana._game_over()
	await _bekle_ekran(func() -> bool: return ana.screen is DokunKatman and ana.screen.dugmeler.size() == 2)
	await _bas("ANA MENÜ")
	dene(await _bekle_ekran(func() -> bool: return ana.screen is BaslikEkrani), "ANA MENÜ menüye döner")
	ana.meydan_g = Meydan.sec(0)
	ana.oyun_modu = "meydan"
	ana._meydan_sonuc(false, "SÜRE DOLDU")
	dene(await _bekle_ekran(func() -> bool: return ana.screen is DokunKatman and ana.screen.dugmeler.size() == 2), "görev sonucu düğmeli")
	await _resim("gorev")
	await _bas("ANA MENÜ")
	dene(await _bekle_ekran(func() -> bool: return ana.screen is BaslikEkrani), "görevden menüye")
	var sf = preload("res://game/sahne/son_frekans.gd").new()
	ana._sahne_ekle(sf)
	await bekle(30)
	var bitti := [false]
	sf.bitti.connect(func(): bitti[0] = true)
	ana.screen.tikla(Vector2(200, 108))
	dene(sf.secim == 1, "satıra dokununca seçilir")
	await _resim("frekans")
	await _bas("ONAYLA")
	await bekle(90)
	dene(bitti[0], "ONAYLA bitirir")
	print("DOKUN EKRAN ", say - hata, "/", say, " hata=", hata)
	get_tree().quit(1 if hata else 0)
