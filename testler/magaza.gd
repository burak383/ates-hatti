extends "res://testler/ortak.gd"
## 12.42: mağaza: ürün sayfası, satın alma, DENE koşusu ve dönüş. Çalıştır: res://testler/magaza.tscn -- --menu --sessiz

func _denetle() -> void:
	if not OS.has_feature("editor") or not Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	var ekran: Ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await bekle(40)
	var ana = ekran.vp.get_child(0)
	var b = ana.screen
	Ayar.kredi = 1000
	Ayar.yetenek_alinan.clear()
	Ayar.yetenek_takili.clear()
	Ayar.gorunum_acik.erase("kamuflaj")
	b._sayfa_kur("magaza")
	dene(b.ids.size() >= Magaza.LISTE.size() and b.kartlar.size() == b.ids.size(), "yetenek kartları")
	b._sec("y_kalp")
	dene(b.sayfa == "urun" and b._urun_durumu()[0] == "SATIN AL", "ürün sayfası")
	b._sec("al")
	dene(Ayar.kredi == 750 and "kalp" in Ayar.yetenek_takili and b._urun_durumu()[0] == "ÇIKAR", "satın al ve tak")
	b._sec("al")
	dene(not "kalp" in Ayar.yetenek_takili and b._urun_durumu()[0] == "TAK", "çıkar")
	b._geri()
	dene(b.sayfa == "magaza" and b.ids[b.satir] == "y_kalp", "geri dönünce aynı kart")
	b._sekme_sec(1)
	b._sec("g_oncu07")
	b._sec("al")
	dene(Ayar.kredi == 750 and not Gorunum.acik_mi("oncu07"), "kredi yetmezse alınmaz")
	for urun in ["g_kizil", "y_dron", "y_miras"]:
		var kredi: int = Ayar.kredi
		b.urun = urun
		b._sayfa_kur("urun")
		b._sec("dene")
		for i in 400:
			await bekle(1)
			if is_instance_valid(ana.dunya) and ana.dunya.frame > 30:
				break
		var d = ana.dunya
		if not is_instance_valid(d):
			dene(false, "deneme açılmadı " + urun)
			break
		var o = d.oyuncular[0]
		dene(ana.oyun_modu == "meydan" and d.meydan.id == "dene" and not Magaza.etkin, "deneme koşusu " + urun)
		match urun:
			"g_kizil":
				dene(Gorunum.secili(1) == "kizil" and not Gorunum.acik_mi("kizil"), "kilitli kahraman denenir")
			"y_dron":
				dene(o.dron != null and Magaza.var_mi("dron") and not Magaza.var_mi("kalp"), "dron denenir")
			"y_miras":
				dene(o.silah_no != Silahlar.NORMAL, "miras silahla denenir")
		d.meydan["gecen"] = 59 * 60      # süre dolmak üzere
		for i in 600:
			await bekle(1)
			if is_instance_valid(ana.screen) and ana.screen is BaslikEkrani:
				break
		b = ana.screen
		dene(b is BaslikEkrani and b.sayfa == "urun" and b.urun == urun, "ürüne dönüş " + urun)
		dene(Magaza.deneme == "" and Gorunum.deneme == "" and Ayar.kredi == kredi and not Ayar.madalyalar.has("dene"), "iz kalmaz " + urun)
		await bekle(20)
	print("MAGAZA ", say - hata, "/", say, " hata=", hata)
	get_tree().quit(1 if hata else 0)
