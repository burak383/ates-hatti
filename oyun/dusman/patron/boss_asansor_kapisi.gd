## Boss of level 19, "ASANSÖR KAPISI" (drawn in patronlar_v35.py): the gate at
## the top of the space elevator, overgrown by the hive. Two turrets guard it;
## the iris in the middle is a living door. UPPER and LOWER TURRETS, then the IRIS.
extends VeriPatronu


func plaka_tutar(p:Vector2) -> bool:
	return _muhur!=null and _muhur.tutar(p)


func _kur() -> void:
	boss_adi = "KAF KAPISI"        # v4.0: Mount Kaf's gate, the Zümrüdüanka on it
	son = true
	puan = 22000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd; taretler
	# taret_ciz.py ile eklendi); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/kaf_kapisi", 216, 1.0, Vector2(105, 215))
	add_child(serit)
	govde = Rect2(-92, -192, 170, 192)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 111.0
	var ust: PatronParcasi
	var alt: PatronParcasi
	var iris: PatronParcasi
	var zorlu := Ayar.zorluk == Ayar.ZOR
	ust = parca("ÜST TARET", 32 if zorlu else 29, Rect2(172, 77, 35, 18), Vector2(206, 85))
	alt = parca("ALT TARET", 32 if zorlu else 29, Rect2(172, 151, 35, 18), Vector2(206, 159))
	iris = parca("İRİS", 50 if zorlu else 44, Rect2(89, 79, 34, 34), Vector2(106, 96))
	kilit = {iris: [ust, alt]}
	gerek = {"ates": ust, "bomba": alt, "lazer": iris, "yelpaze": iris}
	ayar = {"ates": {"sayi": 5, "ara": 8, "hiz": 2}, "bomba": {"sayi": 3}, "lazer": {"alcak": true},
		"yelpaze": {"adet": 8, "aci": 0.18, "v": 1.5, "tekrar": 2}}
	yagmur_attrs = 2
	saldiri_1 = ["ates", "bomba", "yagmur", "lazer"]
	saldiri_2 = ["ates", "lazer", "bomba", "yelpaze"]
	if zorlu:
		# Salvolar arasında iki taretin ortasından geçilebilsin.
		ayar.ates.merge({"sayi": 1, "ara": 24}, true)
		ayar.bomba["sayi"] = 1
		# Üst taret ile alt topun atışları arasına iniş aralığı koy.
		saldiri_1 = ["ates", "yagmur", "bomba", "lazer"]
		saldiri_2 = ["yelpaze", "lazer", "bomba", "ates"]
		ayar.yelpaze.merge({"adet": 3, "tekrar": 1}, true)
		ayar.lazer.merge({"uyari": 56, "sure": 24}, true)
	else:
		# İris açıldığında çağrılan spor ile ışın aynı kaçış yolunu kapatmasın.
		# Alçak yerçekiminde dönüşe zaman bırak. Üst taretin dördüncü
		# atışı ile alttan gelen ikinci bomba iniş alanını kapatıyordu.
		ayar.ates.merge({"sayi": 3, "ara": 16}, true)
		ayar.bomba["sayi"] = 1
		ayar.lazer.merge({"uyari": 70, "sure": 20}, true)
		ayar.yelpaze["adet"] = 6
	# İki gövdeye kaçış aralığı bırak. Düşen yükleri izleyen salvo kısalır.
	if dunya.oyuncular.size()>1:
		# İki kişi aynı güvenli alanı paylaşırken tavandan ek yük düşmesin.
		saldiri_1 = ["ates","bomba","lazer"]
		ayar.bomba["sayi"] = 1
		ayar.lazer.merge({"uyari":82,"sure":18},true)
		ayar.ates.merge({"sayi":2,"ara":18},true)
		ayar.yelpaze.merge({"adet":5,"tekrar":1},true)
