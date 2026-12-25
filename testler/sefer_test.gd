extends "res://testler/ortak.gd"

const Sefer := preload("res://oyun/dunya/sefer.gd")

func _denetle() -> void:
	if not OS.has_feature("editor") or not Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	var ekran:Ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await bekle(90)
	var oyun = ekran.vp.get_child(0)
	if not oyun.screen is BaslikEkrani:
		oyun._show_title("modlar")
	var menu = oyun.screen
	menu._sayfa_kur("modlar")
	menu._sekme_sec(1)
	dene("savun" in menu.ids and "tur" in menu.ids,"Özel Modlar menüsünde iki sefer")
	var onceki:int = Ayar.acik_bolum
	Ayar.acik_bolum = 20
	menu._sec("tur")
	dene(menu.cikis==0 and "21" in menu._aciklama("tur"),"Maratonun hikâye kilidi")
	Ayar.acik_bolum = onceki
	oyun.oyun_modu = "meydan"
	oyun.meydan_g = Sefer.gorev("tur")
	oyun.level_i = 0
	oyun.seri_kare = 0
	oyun._start_level()
	var gecen := 0
	for n in range(1,22):
		await bekle(110)
		var d = oyun.dunya
		var hazir:bool = is_instance_valid(d.patron) and d.patron.tur.begins_with("boss_")
		dene(d.bolum_no==n and hazir and d.oyuncular[0].canli(),"Maraton %d giriş"%n)
		if n==8:
			dene(is_instance_valid(d.tekne) and is_equal_approx(d.tekne.global_position.x+Tekne.GENIS,d.tekne.dur_x) and d.oyuncular[0].global_position.x>=d.tekne.dur_x,"Tekne kıyıda, oyuncu iskelede")
		if not hazir:
			print("GİRİŞ ",n," kamera ",d.cam," x ",d.test_x," oyuncu ",d.oyuncular[0].global_position)
		dene(oyun.seri_kare==gecen and d.meydan.gecen==gecen and d.meydan.silah==["Y","L","R"][(n-1)%3],"Maraton %d süre ve silah"%n)
		if n<21:
			# Burada doğrulanan geçiş zinciridir. Patron dövüşünü bölüm botu oynar.
			d.tamam = true
			gecen += d.frame
			await oyun._on_finished("clear")
	oyun.meydan_g = Sefer.gorev("savun")
	oyun.seri_kare = 0
	oyun.level_i = 0
	oyun._start_level()
	await bekle(70)
	var dunya = oyun.dunya
	dunya.bitti.disconnect(oyun._on_finished)
	var mevzi = dunya.mevzi
	var o = dunya.oyuncular[0]
	dene(dunya.end_x==0 and dunya.gw==27 and not mevzi.bos(o.global_position),"Son Mevzi sınır ve güvenli doğuş")
	var bitti := [""]
	dunya.bitti.connect(func(s:String): bitti[0]=s)
	var en_cok := 0
	var dalgalar := 0
	var turler := {}
	var uyari := 0
	var kanit := false
	for i in 12200:
		if dunya.tamam:
			break
		if mevzi.isaret>0:
			uyari += 1
		if mevzi.sira>0:
			dalgalar = maxi(dalgalar,mevzi.dalga+1)
		en_cok = maxi(en_cok,mevzi.ekip.size())
		for e in mevzi.ekip:
			if is_instance_valid(e):
				turler[e.tur] = true
		if mevzi.dalga==0 and mevzi.sira==4 and not kanit:
			for e in mevzi.ekip:
				if is_instance_valid(e):
					e.queue_free()
			o.can.kalan = maxi(1,o.can.en_cok-1)
			await bekle(3)
			kanit = mevzi.mola>0 and o.can.kalan==o.can.en_cok
		if kanit:
			o.can.kalan = o.can.en_cok      # duran oyuncu son dalgayı görsün
		await get_tree().physics_frame
	dene(kanit,"Dalga erken temizlenince can yenileme")
	dene(dalgalar==8 and turler.size()==4 and uyari>=8*Sefer.HABER and en_cok<=4,"8 dalga, 4 birlik, doğuş işaretleri ve sınır")
	dene(dunya.tamam and bitti[0]=="clear" and dunya.frame<=12000,"Son Mevzi zamanında biter")
	oyun._bolumu_kapat()
	await bekle(3)
	print("SEFER ",say-hata,"/",say," hata=",hata)
	get_tree().quit(1 if hata else 0)
