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
	Ayar.koleksiyon_odul = Magaza.ODUL.size()      # ödüller aşağıda ayrı sınanır
	Magaza.sabit_gun = 20000
	while Magaza.gunun().any(func(u: String) -> bool: return u in ["y_kalp", "g_oncu07", "r_klasik", "b_iz_mor"]):
		Magaza.sabit_gun += 1
	Ayar.kredi = 1000
	Ayar.yetenek_alinan.clear()
	Ayar.yetenek_takili.clear()
	Ayar.gorunum_acik.erase("kamuflaj")
	b._sekme_son["magaza"] = 1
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
	b._sekme_sec(2)
	b._sec("g_oncu07")
	b._sec("al")
	dene(Ayar.kredi == 750 and not Gorunum.acik_mi("oncu07"), "kredi yetmezse alınmaz")
	Ayar.gorunum_acik.erase("klasik")
	Ayar.renk = "beyaz"
	b._geri()
	b._sekme_sec(3)
	dene(b.ids.filter(func(i: String) -> bool: return i.begins_with("r_")).size() == Gorunum.RENKLER.size(), "renk kartları")
	b._sec("r_klasik")
	dene(b._urun_durumu()[0] == "SATIN AL" and Gorunum.renk("komando") == "beyaz", "renk kilitli")
	b._sec("al")
	dene(Ayar.kredi == 500 and Gorunum.renk_acik("klasik"), "renk alındı")
	b._sec("al")
	dene(Gorunum.secili(1) == "komando" and Gorunum.renk("komando") == "klasik" and b._urun_durumu()[0] == "SEÇİLİ", "renk giyildi")
	dene(Magaza.al("r_klasik") == "zaten" and Magaza.al("r_beyaz") == "zaten" and Gorunum.satilik("klasik") and not Gorunum.satilik("mavi"), "renk iki kez alınmaz")
	Ayar.renk = "yok"
	dene(Gorunum.renk("komando") == "beyaz" and Gorunum.vurgu("komando") != Gorunum.vurgu("mavi"), "bozuk renk kurtarılır")
	# mermi rengi: kıyafetten bağımsız, yalnız 1. oyuncuda, ağda standart
	Ayar.gorunum_acik.erase("iz_mor")
	Ayar.mermi_renk = "iz_asil"
	b._geri()
	b._sekme_sec(5)
	dene(b.ids.filter(func(i: String) -> bool: return i.begins_with("b_")).size() == Gorunum.MERMILER.filter(func(m: Dictionary) -> bool: return not m.has("yol") or "b_" + m.id in Sezon.gorunen()).size(), "mermi kartları")
	b._sec("b_iz_mor")
	b._sec("al")
	b._sec("al")
	dene(Ayar.kredi == 200 and Gorunum.takili("b") == "iz_mor" and b._urun_durumu()[0] == "SEÇİLİ" and Gorunum.secili(1) == "komando", "mermi rengi alındı ve takıldı")
	var mavi := Color.BLUE
	dene(Gorunum.ton("b", 1, mavi) == Gorunum.renk_bul("iz_mor").ton and Gorunum.ton("b", 2, mavi) == mavi, "renk yalnız 1. oyuncuda")
	Kayit.ag_aktif = true
	dene(Gorunum.ton("b", 1, mavi) == mavi, "ağda standart")
	Kayit.ag_aktif = false
	Ayar.mermi_renk = "zumrut"
	dene(Gorunum.takili("b") == "iz_asil", "kıyafet kimliği mermi olmaz")
	Ayar.renk = "iz_mor"
	dene(Gorunum.renk("komando") == "beyaz", "mermi kimliği kıyafet olmaz")
	Ayar.renk = "beyaz"
	# kimlikler çakışmasın, her yeteneğin kartı olsun
	var kimlik: Array = (Gorunum.LISTE + Gorunum.RENKLER + Gorunum.MERMILER + Gorunum.IZLER + Gorunum.DRONLAR + Gorunum.GOVDELER + Gorunum.SILAHLAR).map(func(g: Dictionary) -> String: return g.id)
	var toplam := 0
	for u in Magaza.LISTE + Gorunum.LISTE + Gorunum.RENKLER + Gorunum.MERMILER + Gorunum.IZLER + Gorunum.DRONLAR + Gorunum.GOVDELER + Gorunum.SILAHLAR:
		toplam += int(u.get("fiyat", 0))
	print("mağazanın toplamı ", toplam)
	dene(toplam < Yedek.KREDI_TAVAN, "kredi tavanı bütün mağazaya yeter")
	dene(kimlik.all(func(k: String) -> bool: return kimlik.count(k) == 1), "kimlikler tek")
	dene(Magaza.LISTE.all(func(y: Dictionary) -> bool: return ResourceLoader.exists("res://assets/hd/kart/y_%s.webp" % y.id)), "yetenek kart resimleri")
	# atılma izi ve dron rengi
	Ayar.gorunum_acik.append_array(["atl_gok", "dr_mor"])
	Ayar.iz_renk = "atl_gok"
	Ayar.dron_renk = "dr_mor"
	dene(Gorunum.iz_tonu(1, 0) != Gorunum.iz_tonu(1, 2) and Gorunum.iz_tonu(2, 0).a == 0.0, "gökkuşağı izi")
	dene(Gorunum.ton("d", 1) == Gorunum.renk_bul("dr_mor").ton and Gorunum.ton("d", 2).a == 0.0, "dron rengi")
	Ayar.iz_renk = "dr_mor"
	dene(Gorunum.takili("z") == "atl_asil", "başka rafın ürünü takılmaz")
	Ayar.iz_renk = "atl_asil"
	Ayar.dron_renk = "dr_asil"
	for kim in ["", "hayalet_", "kizil_", "muhendis_"]:
		for ad in ["komando", "kosu10", "nisan12", "tirman05"]:
			dene(ResourceLoader.exists("res://assets/hd/silah/%s%s.png" % [kim, ad]), "tüfek maskesi " + kim + ad)
	# her kart ürün sayfasını açar
	for i in b.MAGAZA.size():
		b._sayfa_kur("magaza")
		b._sekme_sec(i)
		for id in b.ids.duplicate():
			if id == "premium":
				continue
			b._sec(id)
			dene(b.sayfa == "urun" and b.urun == id and b._urun_durumu()[1] != "", "kart açılır " + id)
			b._geri()
	# günün fırsatları ve paketler
	Ayar.gorunum_acik.clear()
	Ayar.yetenek_alinan.clear()
	Ayar.yetenek_takili.clear()
	var gorulen := {}
	for g in 60:
		for u in Magaza.gunun(20000 + g):
			gorulen[u] = true
	dene(gorulen.size() == Magaza.satilanlar(Magaza.TUMU).size(), "her ürün fırsat olur")
	var f: String = Magaza.gunun()[0]
	dene(Magaza.fiyat(f) < int(Magaza.bilgi(f).fiyat) and Magaza.fiyat(f) >= int(Magaza.bilgi(f).fiyat) * 0.69, "fırsat fiyatı")
	var tam: int = Magaza.fiyat("p_altin")
	dene(tam == roundi((500 + 500 + 450 + 500 + 800) * 0.075) * 10, "paket fiyatı")
	Ayar.gorunum_acik.append("iz_altin")
	dene(Magaza.fiyat("p_altin") == roundi((500 + 450 + 500 + 800) * 0.075) * 10, "sahip olunan sayılmaz")
	Ayar.kredi = tam - 400
	dene(Magaza.al("p_altin") == "yetmez" and Magaza.al("p_yok") == "" and Magaza.al("g_mor") == "", "olmayan alınmaz")
	Ayar.kredi = tam
	dene(Magaza.al("p_altin") == "alindi" and Magaza.sahip("p_altin") and Ayar.kredi == tam - roundi(2250 * 0.075) * 10 and Magaza.al("p_altin") == "zaten", "paket alındı")
	dene(Ayar.gorunum_acik.count("iz_altin") == 1 and Magaza.tak("p_altin") == "takildi" and Magaza.takili("p_altin") and Gorunum.renk("komando") == "gece", "takım giyildi")
	Ayar.kredi = 1000
	dene(Magaza.al("p_ilk") == "alindi" and Ayar.yetenek_takili.size() == Magaza.sinir() and Ayar.yetenek_alinan.size() == 3, "yetenek paketi sınırı aşmaz")
	Ayar.kredi = 5000
	dene(Magaza.al("y_yuva") == "alindi" and Magaza.sinir() == 3 and not "yuva" in Ayar.yetenek_takili and Magaza.tak("y_yuva") == "", "yuva yer tutmaz")
	dene(Magaza.tak("y_sogutucu") == "takildi" and Ayar.yetenek_takili.size() == 3 and Magaza.al("y_dron") == "alindi" and Magaza.tak("y_dron") == "dolu", "üç yetenek takılır")
	# koleksiyon ödülleri
	var hepsi := Magaza.satilanlar(Magaza.TUMU)
	dene(Magaza.ODUL[-1][0] == hepsi.size(), "son ödül bütün mağaza (%d ürün)" % hepsi.size())
	Ayar.gorunum_acik.clear()
	Ayar.yetenek_alinan.clear()
	Ayar.koleksiyon_odul = 0
	Ayar.kredi = 0
	dene(Magaza.odul_ver().is_empty() and not Magaza.sahip("r_efsane") and Magaza.al("r_efsane") == "" and Magaza.fiyat("b_iz_gok") == 0, "ödül ürünü satılmaz")
	for u in hepsi.slice(0, 10):
		Ayar.yetenek_alinan.append(u.substr(2))
	b._sayfa_kur("magaza")
	dene(Ayar.kredi == 400 and Ayar.koleksiyon_odul == 2 and Magaza.odul_ver().is_empty(), "ödül bir kez verilir")
	for u in hepsi.slice(10):
		(Ayar.yetenek_alinan if u.begins_with("y_") else Ayar.gorunum_acik).append(u.substr(2))
	Magaza.odul_ver()
	dene(Magaza.sahip("r_efsane") and Magaza.sahip("b_iz_gok") and Ayar.kredi == 1550 and Ayar.koleksiyon_odul == Magaza.ODUL.size(), "bütün ödüller")
	Magaza.tak("b_iz_gok")
	dene(Gorunum.ton("b", 1, Color.RED).h > 0.25, "gökkuşağı mermi kızıl olmaz")
	Ayar.yetenek_takili.clear()
	for p in Magaza.PAKETLER:
		dene(p.urunler.all(func(u: String) -> bool: return int(Magaza.bilgi(u).get("fiyat", 0)) > 0), "paket ürünleri " + p.id)
	for raf in Gorunum.RAF.values():
		Ayar.set(raf[0], raf[1][0].id)
	Ayar.gorunum_acik.clear()
	Ayar.yetenek_alinan.clear()
	Ayar.yetenek_takili.clear()
	# yetenek etkileri
	Magaza.deneme = "y_kazanc"
	var fazla := Magaza.bolum_kredisi(100000)
	Magaza.deneme = ""
	dene(fazla == roundi(Magaza.bolum_kredisi(100000) * 1.25), "ganimetçi")
	for r in Gorunum.RENKLER:
		dene(Gorunum.KIYAFET.has(r.id) and Gorunum.ISIK.has(r.id) and Gorunum.VURGU.has(r.id), "renk tablosu " + r.id)
	for urun in ["g_kizil", "r_gece", "b_iz_altin", "z_atl_gok", "d_dr_altin", "v_gv_ejder", "s_sl_kaplan", "p_neon", "p_savas", "y_yuva", "y_miknatis", "y_cevik", "y_uzman", "y_canta", "y_dron", "y_miras"]:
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
			"b_iz_altin":
				o.tabanca.ates_et() if o.tabanca.has_method("ates_et") else null
				dene(Gorunum.takili("b") == "iz_altin" and not Gorunum.renk_acik("iz_altin"), "kilitli mermi rengi denenir")
			"z_atl_gok":
				o.gorunum.hayalet()
				dene(o.gorunum._hayaletler.any(func(g: Array) -> bool: return g[1] > 0 and g[0].material.get_shader_parameter("ton") != null), "iz denenir")
			"d_dr_altin":
				dene(o.dron != null and o.dron._sprite.material.get_shader_parameter("ton") == Gorunum.renk_bul("dr_altin").ton, "dron rengi denenir")
			"v_gv_ejder":
				dene(o.dron._govde.kimlik == "gv_ejder" and o.dron._govde.visible, "gövde denenir")
				o.dron.ates(Vector2.RIGHT)
				var m = get_tree().get_nodes_in_group("oyuncu_mermisi_1").back()
				dene(o.dron._govde.saldiri > 0 and m._giysi != null and m.hasar == Silahlar.al(Silahlar.NORMAL).hasar and m.position == o.dron.global_position + Vector2(0, 2), "gövdenin kendi mermisi, aynı hasar ve yol")
			"s_sl_kaplan":
				var hd = o.gorunum.find_children("*", "Sprite2D", true, false).filter(func(n: Node) -> bool: return n.get("silah") != null)
				dene(not hd.is_empty() and hd[0].silah == "sl_kaplan" and hd[0].material.get_shader_parameter("silah_maske") != null and Gorunum.taktigi("s", 2) == "sl_asil", "tüfek kaplaması denenir")
			"p_neon":
				dene(Gorunum.renk("komando") == "gul" and Gorunum.takili("b") == "iz_pembe" and Gorunum.takili("z") == "atl_pembe" and o.dron != null, "takım denenir")
			"y_yuva":
				dene(Magaza.var_mi("kalp") and Magaza.var_mi("cevik") and o.dron != null, "üç yetenek denenir")
			"y_miknatis":
				DusenEsya._dogur(d, DusenEsya.Tur.SAGLIK, o.global_position + Vector2(80, -20), 0.0, 0, 0)
				DusenEsya._dogur(d, DusenEsya.Tur.SAGLIK, o.global_position + Vector2(190, -20), 0.0, 0, 0)
				await bekle(70)
				dene(get_tree().get_nodes_in_group("dusen_esya").size() == 1, "mıknatıs yakındakini çeker, uzaktakini çekmez")
			"p_savas":
				dene(Magaza.var_mi("miras") and Magaza.var_mi("hazir") and not Magaza.var_mi("dron"), "yetenek paketi denenir")
			"y_uzman":
				dene(o._ozel_ara("mavi") == int(Kahraman.bekleme("mavi") * 0.67), "uzman")
			"y_canta":
				o.can.kalan = 1
				d._bayraklar.append({"x": o.global_position.x - 1.0, "sprite": d._bayraklar[0].sprite if d._bayraklar else Sprites.make_sprite(), "gecildi": false})
				d.test_x = -9999.0
				await bekle(3)
				dene(o.can.kalan == 2, "sahra çantası kalp yeniler")
			"y_cevik":
				dene(Magaza.var_mi("cevik"), "çevik denenir")
			"r_gece":
				dene(Gorunum.secili(1) == "komando" and Gorunum.renk("komando") == "gece" and not Gorunum.renk_acik("gece"), "kilitli renk denenir")
			"y_dron":
				var g = o.dron._govde
				Ayar.dron_tecrube = {g.kimlik: 118}
				d.oyuncu_say(1, "oldurulen")
				dene(Ayar.dron_tecrube[g.kimlik] == 118, "deneme koşusunda dron tecrübe almaz")
				Magaza.deneme = ""
				d.oyuncu_say(2, "oldurulen")
				d.oyuncu_say(1, "oldurulen")
				dene(Ayar.dron_tecrube[g.kimlik] == 119 and g.seviye == 2 and DronGovde.seviye_bul(g.kimlik) == 2, "dron tecrübe alır")
				var hasar: int = Silahlar.al(Silahlar.NORMAL).hasar
				d.dron_tecrubesi(1, 10)
				dene(g.seviye == 3 and Ayar.dron_tecrube[g.kimlik] == 129 and Silahlar.al(Silahlar.NORMAL).hasar == hasar, "dron seviye atlar, gücü değişmez")
				d.dron_tecrubesi(1, 9999)
				dene(g.seviye == 5 and Ayar.dron_tecrube[g.kimlik] == DronGovde.TECRUBE[-1], "son seviye")
				dene(Gorunum.tecrube_suz({"gv_ari": 1e9, "yok": 5, "gv_ufo": "x"}) == {"gv_ari": 600}, "bozuk tecrübe süzülür")
				Ayar.dron_tecrube = {}
				Magaza.deneme = "y_dron"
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
		dene(Magaza.deneme == "" and Ayar.kredi == kredi and not Ayar.madalyalar.has("dene"), "iz kalmaz " + urun)
		await bekle(20)
	print("MAGAZA ", say - hata, "/", say, " hata=", hata)
	get_tree().quit(1 if hata else 0)
