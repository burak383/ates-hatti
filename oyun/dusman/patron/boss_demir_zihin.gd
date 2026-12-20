## The last boss, "DEMİR ZİHİN" (art: araclar/grafik/patronlar_v2.py): the
## machine mind itself, a steel mask in the heart of the core. Its LEFT EYE
## sweeps beams across the floor (high: lie down; low: jump), its RIGHT EYE
## fires fans; it calls red drones and drops the ceiling on you. Put out both
## eyes and the mask cracks open on the white-hot CORE - which fights back
## with rockets and shells as well. Destroying the core ends the game.
extends VeriPatronu


func _kur() -> void:
	boss_adi = "DEMİR ZİHİN"
	son = true
	puan = 50000
	# v5.9: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = IskeletSerit.olustur("res://assets/v57/patron/demir_zihin",
		208, 1.0, Vector2(104, 207))
	add_child(serit)
	govde = Rect2(-50, -26, 100, 26)
	gorunur_kutu = Rect2(-81, -160, 161, 155)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 110.0
	hasar_klasor = "res://assets/v57/patron/demir_zihin_hasar"
	hasar_esik = 2
	var sol: PatronParcasi
	var sag: PatronParcasi
	var cek: PatronParcasi
	sol = parca("SOL GÖZ", 54, Rect2(82, 77, 21, 18), Vector2(95, 88))
	sag = parca("SAĞ GÖZ", 54, Rect2(105, 77, 21, 18), Vector2(115, 88))
	cek = parca("ÇEKİRDEK", 92 if Ayar.zorluk == Ayar.ZOR else 78, Rect2(85, 118, 38, 20), Vector2(104, 129))
	kilit = {cek: [sol, sag]}
	gerek = {"lazer": sol, "yelpaze": sag, "fuze": cek, "bomba": cek}
	ayar = {"yelpaze": {"adet": 7, "aci": 0.2, "v": 1.6, "tekrar": 3}, "fuze": {"sayi": 4},
		"bomba": {"sayi": 4}, "lazer": {"alcak": false}}
	yagmur_attrs = 2
	yardimci = "drone"
	saldiri_1 = ["lazer", "yelpaze", "yagmur", "cagir", "lazer", "yelpaze"]
	saldiri_2 = ["fuze", "bomba", "yagmur", "cagir", "fuze", "bomba"]
	if Ayar.zorluk == Ayar.ZOR:
		# Gözlerden çekirdeğe geçerken dronlarla füzeler üst üste binmesin.
		saldiri_1 = ["lazer", "yelpaze", "yagmur", "lazer", "yelpaze"]
		ayar.fuze.merge({"sayi": 2, "bosluk": 88.0, "uyari": 52}, true)
		saldiri_2 = ["yagmur", "fuze", "bomba"]
		ayar.bomba.sayi = 2
	else:
		# Çekirdek açıldığında göz evresinden kalan dronlara yenisini ekleme.
		saldiri_2 = ["fuze", "yagmur", "bomba"]
		ayar.fuze.merge({"sayi": 2, "bosluk": 88.0, "uyari": 52}, true)
		ayar.bomba.sayi = 2
