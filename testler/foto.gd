extends "res://testler/ortak.gd"
## 12.46: fotoğraf modu: mola menüsünden açılır, 4K resim kaydeder, oyunu değiştirmez.
## Çalıştır (pencere ister): res://testler/foto.tscn -- --bolum 5 --god --sessiz [--cikti KLASOR]

func _denetle() -> void:
	if not OS.has_feature("editor") or not Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	var a := OS.get_cmdline_user_args()
	var cikti := a[a.find("--cikti") + 1] if a.has("--cikti") else ""
	var ekran: Ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await bekle(200)
	var ana = ekran.vp.get_child(0)
	var d = ana.dunya
	d.duraklat(true)
	await bekle(5)
	dene(d.hud.durak.dugmeler.size() == 4, "mola menüsünde fotoğraf")
	if cikti != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cikti.path_join("mola.jpg"), 0.9)
	ana.mola_tusu(KEY_DOWN)
	ana.mola_tusu(KEY_DOWN)
	ana.mola_tusu(KEY_ENTER)
	await bekle(10)
	var f: FotoModu = FotoModu.aktif
	dene(f != null and not d.hud.visible and d.duraklatildi, "açılır, gösterge gizlenir")
	var kare: int = d.frame
	var yer: Vector2 = d.oyuncular[0].global_position
	f.sec("yakin")
	f.sec("yakin")
	dene(f.yakin > 1.5 and ekran.vp.global_canvas_transform.get_scale().x > 1.5, "yakınlaşır")
	f._surukle(0, Vector2.ZERO)
	f._parmak = {0: Vector2(200, 100)}
	f._surukle(0, Vector2(900, 900))
	dene(f.kay == Vector2.ZERO, "kaydırma resmin dışına çıkmaz")
	f._parmak.clear()
	for i in 4:
		f.sec("renk")
		await bekle(3)
		if cikti != "" and i in [0, 3]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(cikti.path_join("ton%d.jpg" % (i + 1)), 0.9)
	if DisplayServer.get_name() != "headless":
		var im: Image = await f.resim()
		dene(im.get_size() == Vector2i(3840, 2160), "4K resim")
		dene(ekran.vp.size == Ekran.OYUN * Ekran.ic, "çözünürlük geri gelir")
		if cikti != "":
			im.save_jpg(cikti.path_join("foto4k.jpg"), 0.92)
			f.sec("renk")
			f.sec("gorunum")
			f.sec("gorunum")
			await bekle(5)
			im = await f.resim()
			im.save_jpg(cikti.path_join("foto16.jpg"), 0.92)
	f.sec("gorunum")
	f.sec("geri")
	await bekle(5)
	dene(FotoModu.aktif == null and d.hud.visible and Ayar.evren_modu == 64 and ekran.vp.global_canvas_transform == Transform2D.IDENTITY, "kapanınca eski hâl")
	dene(d.duraklatildi and d.frame == kare and d.oyuncular[0].global_position == yer, "oyun yerinde durur")
	d.mola_sec("devam")
	await bekle(5)
	dene(not d.duraklatildi and d.frame > kare, "devam")
	print("FOTO ", say - hata, "/", say, " hata=", hata)
	get_tree().quit(1 if hata else 0)
