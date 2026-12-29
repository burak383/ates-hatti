extends "res://testler/ortak.gd"
## 12.36: eğitim baştan sona oynanır. Çalıştır: res://testler/egitim.tscn -- --bolum 1 --egitim --sessiz

func _denetle() -> void:
	if not OS.has_feature("editor") or not Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	var ekran: Ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await bekle(110)
	var oyun = ekran.vp.get_child(0)
	oyun.script_steps = [[999999, 0]]
	var d = oyun.dunya
	var e: EgitimGorevleri = d.hud.get_children().filter(func(n) -> bool: return n is EgitimGorevleri)[0]
	var o = d.oyuncular[0]
	var can0: int = o.can.kalan
	var iska := 0
	var sure := {}
	for i in 5000:
		if e.simdi < 0:
			break
		var ad: String = EgitimGorevleri.GOREVLER[e.simdi][0]
		sure[ad] = sure.get(ad, 0) + 1
		var b := 0
		if e.tik == 0:
			match ad:
				"ilerle": b = Girdi.SAG
				"zipla": b = Girdi.ZIPLA if i % 20 < 8 else 0
				"ates": b = Girdi.ATES if i % 10 < 4 else 0
				"yukari": b = Girdi.YUKARI | (Girdi.ATES if i % 10 < 4 else 0)
				"yat": b = Girdi.ASAGI if o.is_on_floor() else 0
				"turbo": b = Girdi.TURBO | Girdi.ATES
				"atil": b = Girdi.ATIL if i % 40 < 3 else 0
				"sektir":
					for m in get_tree().get_nodes_in_group("dusman_mermisi"):
						if m.has_meta("alistirma"):
							var x: float = absf(m.global_position.x - o.global_position.x)
							if iska == 0:      # ilk mermiye hiç dokunma: can yakmamalı
								if x < 24.0:
									iska = 1
									await bekle(30)
							elif x < 46.0:
								b = Girdi.ATIL
				"sogut":
					if o.tabanca.kilit > 0.0:
						dene(o.tabanca.kilit_bas > Tabanca.ISI_KILIT * 1.5, "işaret yavaş") if not sure.has("k") else null
						sure["k"] = 1
						b = Girdi.ATES if o.tabanca.isaret() > (o.tabanca.pencere.x + o.tabanca.pencere.y) * 0.5 else 0
					else:
						b = Girdi.ATES | Girdi.TURBO
				"silah": o.silah_no = Silahlar.LAZER
		oyun.script_held = b
		await bekle(1)
	print(sure)
	dene(e.simdi < 0 and Ayar.egitim_bitti, "bütün görevler biter")
	dene(iska == 1 and o.can.kalan == can0, "alıştırma mermisi can yakmaz")
	dene(sure.get("sektir", 9999) < 700 and sure.get("sogut", 9999) < 900, "sektirme ve soğutma kendi süresinde")
	dene(not o.tabanca.alistirma, "alıştırma kapanır")
	await bekle(400)
	dene(oyun.oyun_modu == "hikaye" and not is_instance_valid(d), "eğitim bitince alan kapanır, bölüme geçilir")
	oyun.script_steps = []
	Ayar.egitim_bitti = false
	oyun._bolume_git(0)
	await bekle(60)
	dene(oyun.oyun_modu == "egitim" and oyun.dunya.meydan.id == "egitim", "ilk oyunda önce eğitim açılır")
	dene(get_tree().get_nodes_in_group("dusman").is_empty(), "eğitimde düşman yok")
	oyun.dunya.bitti.emit("yeniden")
	await bekle(60)
	dene(oyun.oyun_modu == "hikaye" and Ayar.egitim_bitti, "mola menüsünden atlanır")
	print("EGITIM ", say - hata, "/", say, " hata=", hata)
	get_tree().quit(1 if hata else 0)
