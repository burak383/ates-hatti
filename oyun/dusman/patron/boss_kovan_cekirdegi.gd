## Boss of level 20, "KOVAN ÇEKİRDEĞİ" (drawn in patronlar_v35.py): the beating
## heart of the mothership, fed by two nodes. LEFT NODE, RIGHT NODE, then HEART.
extends VeriPatronu


## v5.43: kullanıcının "kale çekirdeği" kare animasyonu (assets/v543/patron/kale, araclar/grafik/v543/kale.py;
## kutular karenin kendi ölçüsünden). Şeritler: Idle (5), Attack (kol darbesi 8), Charge (çekirdek açılır ve
## şarj olur 8), Hasar (öfke evresi: bekleme yerine 4), Death (10).
const KARE_KLASOR := "res://assets/v543/patron/kale"


func _kur() -> void:
	boss_adi = "KOVAN ÇEKİRDEĞİ"
	son = true
	puan = 24000
	# v5.10: Stable Diffusion ile çizildi (assets/v57, araclar/grafik/sd); yoksa eski hali
	serit = kare_serit_kur(KARE_KLASOR)
	add_child(serit)
	govde = Rect2(-80, -20, 160, 20)
	gorunur_kutu = Rect2(-87, -169, 173, 164)    # v5.36: mermi isabeti görünür gövdeyle örtüşür (araclar/kutu_denetim.gd)
	giris_tur = "yerinde"
	sabit_yon = true
	geri_sicra = 0.0
	lock_screen_x = Level.VIEW.x - 110.0
	var sol: PatronParcasi
	var sag: PatronParcasi
	var kalp: PatronParcasi
	# kale kareleri (200x200, çapa 100,188): kol omuz / pençe ışık küreleri = düğümler (resimdeki sağ kol
	# ekranda SOL: patron oyuncuya dönük, resim aynalanır), kubbenin camı = kalp; namlular küre / kalp merkezi
	# Kolayda uzun son evreyi kısalt, düğüm sırası ve saldırı işaretleri aynı.
	var kolay := Ayar.zorluk == Ayar.KOLAY
	var zor := Ayar.zorluk == Ayar.ZOR
	sol = parca("SOL DÜĞÜM", 44 if zor else (27 if kolay else 32), Rect2(158, 138, 36, 34), Vector2(185, 157))
	sag = parca("SAĞ DÜĞÜM", 44 if zor else (27 if kolay else 32), Rect2(6, 138, 36, 34), Vector2(16, 158))
	kalp = parca("KALP", 70 if zor else (40 if kolay else 48), Rect2(76, 112, 50, 42), Vector2(101, 134))
	kilit = {kalp: [sol, sag]}
	gerek = {"ates": sol, "fuze": sag, "yelpaze": kalp, "lazer": kalp}
	ayar = {"ates": {"sayi": 5, "ara": 9, "hiz": 2}, "fuze": {"sayi": 2 if kolay else 3},
		"yelpaze": {"adet": 8, "aci": 0.18, "v": 1.5, "tekrar": 3}, "lazer": {"alcak": false}}
	yagmur_attrs = 3
	saldiri_1 = ["ates", "fuze", "yagmur", "cagir", "yelpaze"]
	saldiri_2 = ["yelpaze", "lazer", "fuze", "yagmur", "ates", "lazer", "cagir"]

	# İki kol arası 152 px. Öndeki kol söndüğünde dış kabuk, aynı
	# doğrultudaki açık arka düğümü kapatmamalı. Kalp kilidi korunur.
	isabet_derinligi = gorunur_kutu.size.x
	if not zor:
		# Düğümler kapanınca yön değiştirecek boşluk bırak.
		ayar.fuze.merge({"sayi": 2, "bosluk": 96.0, "uyari": 60}, true)
		ayar.yelpaze.merge({"adet": 6, "tekrar": 2}, true)
		ayar.lazer.merge({"uyari": 68, "sure": 20}, true)
		if kolay:
			ayar.yelpaze.tekrar = 1
			ayar.ates.merge({"sayi": 3, "ara": 13}, true)
		saldiri_1 = ["ates", "yagmur", "fuze", "yelpaze"]
		saldiri_2 = ["yelpaze", "lazer", "yagmur", "ates", "fuze"]

## v5.43: saldırı -> şerit eşlemesi (yalnız kale karelerinde). Kol darbesi YAĞMUR'a bağlı: kollar kalkar
## (telegraf: yerde kırmızı işaretler, "!"), darbe karesi (5) tam düşüş anına gelir (speed 10 x 5 = 50 kare),
## toz çıkar. ÇEKİRDEK ŞARJI: lazer (uyarı çizgisi + ışın boyunca son parlak kare tutulur), yelpaze ve çağırma.
## Öfke evresinde (< %30) bekleme yerine hasarlı döngü (duman, kıvılcım).
func _play(adi: String, hiz_ := 6, dongu := true) -> void:
	if evre == 1:
		if adi == "Idle" and ofke_evresi():
			adi = "Hasar"
			hiz_ = 9
		elif adi == "Attack":
			match act:
				"yagmur":
					hiz_ = 10
					dongu = false
				"lazer":
					adi = "Charge"
					hiz_ = 10
					dongu = false
				"yelpaze":
					adi = "Charge"
					hiz_ = 5
					dongu = false
				"cagir":
					adi = "Charge"
					hiz_ = 5
					dongu = false
				_:
					adi = "Hasar" if ofke_evresi() else "Idle"    # ates / fuze: düğümler ateş eder, kale yerinde
					hiz_ = 8
					dongu = true
	super._play(adi, hiz_, dongu)


## v5.43: ölüm şeridi (10 kare) patlama zincirine yayılır: 10 kare x 10 = 100 kare (zincir ~115 kare).
func _start_death() -> void:
	super._start_death()
	_play("Death", 10, false)
