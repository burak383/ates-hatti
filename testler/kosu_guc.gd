## RASTGELE KOŞU güçleri: her gücün etkisi gerçek bir odada, gerçek oyuncu ve düşmanla tek tek sınanır.
extends Node

var say := 0
var hata := 0
var args := {}
var carry := {}
var bot = null
var kosu: Kosu
var d: Dunya
var o: Oyuncu
var tus := 0


func dene(ok: bool, ne: String) -> void:
	say += 1
	if not ok:
		hata += 1
		print("HATA ", ne)


func _iki_oyuncu() -> bool:
	return false


func bekle(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Düz bir odada (13. bölüm) güçlü oyuncu; düşmanlar elle konur.
func oda(guc: Dictionary, tur := "normal", no := 1) -> void:
	if d:
		d.queue_free()
		await get_tree().process_frame
	tus = 0
	kosu.oda = no
	kosu.guc = KosuGuc.new()
	kosu.guc.al = [guc.duplicate(), {}]
	var i := 0
	for k in KosuKesit.liste("oda"):
		if int(k.b) == 13 and int(k.c[0]) == 62:
			i = KosuKesit.liste("oda").find(k)
	kosu.plan = {"tur": tur, "liste": "oda", "i": i, "kesit": KosuKesit.liste("oda")[i], "ayna": false}
	d = Dunya.new()
	d.bolum_no = 13
	var sahne := kosu.sahne()
	kosu.hazirla(d)
	d.kur(sahne, false, [func(): return tus])
	d._yerler.clear()
	add_child(d)
	o = d.oyuncular[0]
	await bekle(30)
	while o.canli() and not o.is_on_floor():
		await bekle(1)
	o.koruma = 0.0


func dusman(dx: float, can := 20, tur := "sniper", dy := 0.0) -> Dusman:
	var e: Dusman = d.dogur(tur, o.global_position + Vector2(dx, -15.0 + dy), 1)
	await bekle(2)
	e.can.kur(can)
	e.bulasik = false                # içinden yaratık çıkıp sayıları karıştırmasın
	return e


func mermi(e: Dusman) -> Mermi:
	var m := Mermi.new()
	m.position = e.global_position - Vector2(30, 0)
	m.kur(d, o, Silahlar.al(Silahlar.NORMAL), Vector2.RIGHT, false)
	d.aktorler.add_child(m)
	d.gucler.mermi(o, m, 1)
	return m


func vurulana(e: Dusman, n := 1) -> void:
	for i in n:
		mermi(e)
		await bekle(9)


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	kosu = Kosu.new()
	kosu.ana = self
	kosu.tohum = 99
	await _ates_buz()
	await _simsek_isi()
	await _celik_ruzgar()
	await _namlu()
	await _odalar()
	print("KOSU_GUC %d hata=%d" % [say, hata])
	get_tree().quit(1 if hata else 0)


func _ates_buz() -> void:
	await oda({"kor": 1})
	dene(o.can.en_cok == KosuGuc.KALP[Ayar.zorluk] and o.can.kalan == o.can.en_cok and o.canlar == 0, "tek can, kalpler")
	var e := await dusman(90)
	await vurulana(e)
	var c := e.can.kalan
	dene(c < 20 and e.kosu_etki.ates > 0, "kor: tutuştu")
	await bekle(130)
	dene(e.can.kalan <= c - 3 and e.kosu_etki.ates == 0, "kor: yandı ve söndü (%d -> %d)" % [c, e.can.kalan])
	await oda({"son_kor": 1, "kor": 1})
	e = await dusman(90, 1)
	var f := await dusman(116, 20)
	d.gucler.tutustur(e, 1)
	d.gucler.vur(e, 1, 1)
	await bekle(12)
	dene(e.olu and f.can.kalan < 20 and f.kosu_etki != null, "son kor: patladı, yandaki tutuştu")
	await oda({"cehennem": 1, "kor": 1})
	e = await dusman(90)
	f = await dusman(112)
	d.gucler.tutustur(e, 1)
	await bekle(40)
	dene(f.kosu_etki != null and f.kosu_etki.ates > 0, "cehennem: sıçradı")
	await oda({"dalga": 1})
	e = await dusman(60)
	o.tabanca._isi_ekle(_sicak())
	await bekle(3)
	dene(o.tabanca.kilit > 0.0 and e.can.kalan < 20 and e.kosu_etki.ates > 0, "ısı dalgası")
	await oda({"iz": 1})
	e = await dusman(40)
	tus = Girdi.SAG | Girdi.ATIL
	await bekle(2)
	tus = Girdi.SAG
	await bekle(16)
	tus = 0
	await bekle(25)
	dene(d.efektler.get_children().any(func(n): return n is KosuGuc.AlevIzi) and e.can.kalan < 20, "alevli atılma: iz ve hasar %d" % e.can.kalan)
	await oda({"don": 1})
	e = await dusman(90)
	await vurulana(e, 6)
	dene(e.kosu_etki.don > 0, "don: altı isabette dondu")
	var yer := e.global_position
	await bekle(20)
	dene(e.global_position == yer and not e.govde_kutu.monitorable, "don: kıpırdamaz, değince vurmaz")
	await bekle(90)
	dene(e.kosu_etki.don == 0 and e.govde_kutu.monitorable, "don: çözüldü")
	await oda({"kirik": 1, "don": 1})
	e = await dusman(90, 20)
	d.gucler.dondur(e, 1)
	var m := mermi(e)
	dene(d.gucler.hasar(m, e) == 2, "buz kırığı: iki kat")
	await bekle(9)
	e.can.kalan = 1
	d.gucler.vur(e, 1, 1)
	await bekle(2)
	dene(d.aktorler.get_children().filter(func(n): return n is Mermi).size() >= 6, "buz kırığı: parçalar")
	await oda({"ayaz": 1})
	e = await dusman(60)
	d.dusman_mermisi(o.global_position + Vector2(50, -40), Vector2(-1, 0), "test")
	await bekle(2)
	o.vur("test")
	await bekle(2)
	dene(e.kosu_etki != null and e.kosu_etki.don > 0 and get_tree().get_nodes_in_group("dusman_mermisi").is_empty(), "ayaz zırhı")
	await oda({"sifir": 1})
	e = await dusman(200)
	d.sogutma_basardi(o)
	dene(e.kosu_etki != null and e.kosu_etki.don > 0, "mutlak sıfır")


func _sicak() -> SilahVerisi:
	var v: SilahVerisi = Silahlar.al(0).duplicate()
	v.isi = 120.0
	return v


func _simsek_isi() -> void:
	await oda({"zincir": 1})
	var e := await dusman(90, 1)
	var f := await dusman(150, 20)
	d.gucler.vur(e, 1, 1)
	await bekle(8)
	dene(f.can.kalan == 18, "zincir şimşek %d" % f.can.kalan)
	await oda({"statik": 3})
	e = await dusman(90, 40)
	await vurulana(e, 6)
	dene(e.can.kalan <= 40 - 6 - 5, "statik yük: altıncı isabette yıldırım (%d)" % e.can.kalan)
	await oda({"akim": 1})
	tus = Girdi.ATIL
	await bekle(2)
	tus = 0
	await bekle(24)
	dene(d.gucler._s[0].akim, "akım adımı: yüklendi")
	tus = Girdi.ATES
	await bekle(2)
	dene(not d.gucler._s[0].akim and d.aktorler.get_children().any(func(n): return n is Mermi and n.veri.tur == "simsek"), "akım adımı: şimşek mermisi")
	await oda({"goz": 1})
	e = await dusman(90, 20)
	d.frame = 149
	await bekle(3)
	dene(e.can.kalan == 16, "fırtına gözü %d" % e.can.kalan)
	await oda({"kizgin": 2})
	e = await dusman(90)
	var m := mermi(e)
	o.tabanca.isi = 60.0
	dene(d.gucler.hasar(m, e) == 3, "kızgın namlu")
	await oda({"pencere": 2, "sogutucu": 1})
	dene(is_equal_approx(d.gucler.isi_carpani(o), 0.75), "soğutucu")
	o.tabanca._isi_ekle(_sicak())
	dene(o.tabanca.kilit == 0.0, "soğutucu: 120 yerine 90 ısındı")
	o.tabanca._isi_ekle(_sicak())
	dene(o.tabanca.pencere.y - o.tabanca.pencere.x > 0.45, "usta eli: geniş aralık")
	await oda({"kivilcim": 1})
	o.can.kalan = 2
	d.sogutma_basardi(o)
	d.sogutma_basardi(o)
	dene(o.can.kalan == 3, "can kıvılcımı: arka arkaya bir kez")
	await oda({"pencere": 1, "sogutucu": 1, "kizgin": 1})
	d.sogutma_basardi(o)
	dene(o.tabanca.guc >= 3.9, "ısı takımı: aşırı güç uzar")


func _celik_ruzgar() -> void:
	await oda({"levha": 2})
	dene(o.can.en_cok == KosuGuc.KALP[Ayar.zorluk] + 2, "zırh levhası")
	await oda({"kalkan": 1})
	d.gucler._s[0].kalkan = 20 * 60 - 1
	await bekle(2)
	var k: int = o.can.kalan
	dene(d.gucler.kalkan_hazir(1) and not o.vur("test") and o.can.kalan == k, "kalkan vuruşu karşıladı")
	o.koruma = 0.0
	dene(o.vur("test") and o.can.kalan == k - 1, "kalkan bir kez")
	await oda({"nefes": 1})
	var e := await dusman(90)
	var m := mermi(e)
	o.can.kalan = 1
	dene(d.gucler.hasar(m, e) == 2, "son nefes")
	await oda({"sans": 1})
	o.can.kalan = 1
	dene(o.vur("test") and o.canli() and o.can.kalan == 2 and not d.gucler.al[0].has("sans"), "ikinci şans")
	o.koruma = 0.0
	o.can.kalan = 1
	o.vur("test")
	dene(not o.canli(), "ikinci şans tek kullanımlık")
	await oda({"avci": 1})
	o.can.kalan = 1
	d.gucler.av[0] = 19
	e = await dusman(90, 1)
	d.gucler.vur(e, 1, 1)
	dene(o.can.kalan == 2, "can avcısı")
	await oda({"dron": 1})
	dene(o.dron != null, "yoldaş dron")
	await oda({"dipcik": 1})
	d.dusman_mermisi(o.global_position + Vector2(30, -17), Vector2(-10, 0), "test")
	await bekle(1)
	dene(o.yakin_destek() and d.gucler._s[0].has("dipcik"), "çelik dipçik")
	await bekle(2)
	dene(get_tree().get_nodes_in_group("dusman_mermisi").is_empty() and d.aktorler.get_children().any(func(n): return n is Mermi and n.hiz.x > 0), "çelik dipçik: mermi geri döndü")
	await oda({"cift": 1})
	var y0: float = o.global_position.y
	tus = Girdi.ZIPLA
	await bekle(18)
	tus = 0
	await bekle(12)
	var y1: float = o.global_position.y
	tus = Girdi.ZIPLA
	await bekle(18)
	dene(o.global_position.y < y1 - 20.0 and o.global_position.y < y0 - 70.0, "çift zıplama (%.0f %.0f %.0f)" % [y0, y1, o.global_position.y])
	tus = 0
	await bekle(2)
	tus = Girdi.ZIPLA
	var v: float = o.velocity.y
	await bekle(2)
	dene(o.velocity.y >= v, "üçüncü zıplama yok")
	await oda({"cevik": 1, "golge": 1})
	e = await dusman(34, 20)
	tus = Girdi.SAG | Girdi.ATIL
	await bekle(2)
	tus = 0
	await bekle(17)
	dene(e.can.kalan == 16, "gölge darbesi bir kez (%d)" % e.can.kalan)
	dene(o.atil_bekleme <= Oyuncu.ATIL_BEKLEME * 0.5, "çevik")
	await oda({"ayna": 1})
	var dm := d.dusman_mermisi(o.global_position + Vector2(12, -17), Vector2(-60, 0), "test")
	await bekle(1)
	o._sektir(dm)
	await bekle(2)
	dene(d.aktorler.get_children().filter(func(n): return n is Mermi and n.hasar == Oyuncu.SEKTIRME_HASAR).size() == 3, "ayna adım")
	Engine.time_scale = 1.0
	await oda({"sakin": 1})
	dene(is_equal_approx(Ayar.d("mermi_hiz"), Ayar.DEGER[Ayar.zorluk].mermi_hiz * 0.8), "sakin göz")


func _namlu() -> void:
	await oda({"sekme": 1})
	var e := await dusman(120, 20)
	var m := Mermi.new()
	m.position = o.global_position + Vector2(60, -30)
	m.kur(d, o, Silahlar.al(0), Vector2(0.3, 1), false)
	d.aktorler.add_child(m)
	await bekle(30)
	dene(e.can.kalan < 20, "seken mermi yerden sekip vurdu")
	await oda({"delici": 1})
	e = await dusman(80)
	var f := await dusman(150)
	var g := await dusman(220)
	mermi(e)
	await bekle(45)
	dene(e.can.kalan == 19 and f.can.kalan == 19 and g.can.kalan == 20, "delici uç: ikisini vurdu (%d %d %d)" % [e.can.kalan, f.can.kalan, g.can.kalan])
	await oda({"patlak": 1})
	e = await dusman(80, 60)
	f = await dusman(102, 60)
	await vurulana(e, 10)
	dene(e.can.kalan == 50 and f.can.kalan < 60, "patlayıcı fişek: onuncu mermi (%d %d)" % [e.can.kalan, f.can.kalan])
	await oda({"akilli": 1, "arka": 1, "cift_namlu": 1})
	var turler := {}
	var geri := 0
	for i in 6:
		tus = Girdi.ATES
		await bekle(1)
		tus = 0
		await bekle(2)
		for n in d.aktorler.get_children():
			if n is Mermi and not n.has_meta("sayildi"):
				n.set_meta("sayildi", true)
				turler[n.veri.tur] = turler.get(n.veri.tur, 0) + 1
				geri += int(n.hiz.x < 0)
	dene(turler.get("gudumlu", 0) == 2 and geri == 2 and turler.get("duz", 0) == 12, "avcı fişek, arka namlu, çift namlu %s geri=%d" % [str(turler), geri])
	await oda({"goz3": 3})
	e = await dusman(90, 400)
	m = mermi(e)
	var uc := 0
	for i in 1000:
		uc += int(d.gucler.hasar(m, e) == 3)
	dene(uc > 240 and uc < 360, "keskin göz %d/1000" % uc)
	kosu.guc = KosuGuc.new()
	carry = {}
	kosu._guc_al(1, "cephane", kosu._rng(5))
	dene(carry.weapon != Silahlar.NORMAL and carry.seviye == 2, "cephanelik: yeni silah")
	kosu._guc_al(1, "cephane", kosu._rng(5))
	kosu._guc_al(1, "cephane", kosu._rng(5))
	dene(carry.seviye == 3, "cephanelik: en çok 3. seviye")
	dene(KosuGucler.TABLO.size() >= 24, "en az 24 güç")
	for n in 3:
		dene(KosuGucler.TABLO.values().any(func(s): return s[2] == n), "nadirlik %d" % n)


## Baskın kilidi ve dalgaları, yarış ödülü, fırtına yıldırımı, çukur.
func _odalar() -> void:
	carry = {}
	await oda({}, "baskin", 2)
	d.god_mode = true
	o.koruma = 999.0
	d.isinla(Vector2(d.meydan.arena * 16.0 + 190.0, o.global_position.y))
	await bekle(5)
	dene(d.mevzi.kilit and d.kamera.sinir_x < INF, "baskın: kilitlendi")
	for i in 2400:
		await get_tree().physics_frame
		for e in d.mevzi._ekip:
			if is_instance_valid(e) and i % 20 == 0:
				e.can.vur(99)
		if not d.mevzi.kilit:
			break
	dene(not d.mevzi.kilit and d.mevzi.dalga == d.mevzi.dalgalar and d.kamera.sinir_x == INF, "baskın: dalgalar bitince açıldı")
	await oda({}, "sure")
	dene(d.mevzi.odul and d.mevzi.kalan > 0, "yarış: süre işliyor")
	d.mevzi.kalan = 2
	await bekle(4)
	dene(not d.mevzi.odul, "yarış: süre dolunca ödül yok")
	await oda({}, "firtina")
	var e := await dusman(60, 20)
	d.mevzi._bora.append([o.global_position, 2])
	d.mevzi._bora.append([e.global_position + Vector2(0, 15), 2])
	var k: int = o.can.kalan
	await bekle(4)
	dene(o.can.kalan == k - 1 and e.can.kalan < 20, "fırtına: yıldırım oyuncuyu da düşmanı da çarpar")
	carry = {}
	kosu.oda = 2
	var kap := func(tur): return KosuKesit.kur(kosu.plan.kesit, {"tur": tur, "oda": 2, "ayna": false, "patron": "", "ad": "", "alt": ""}, kosu._rng(3))
	var say_ := func(s: Node) -> Array:
		var l := s.get_node("Enemies").get_children().map(func(n): return n.enemy_type)
		s.free()
		return [l.count("flying_capsule"), l.size()]
	var hz: Array = say_.call(kap.call("hazine"))
	var nr: Array = say_.call(kap.call("normal"))
	dene(hz[0] == nr[0] + 2 and hz[1] < nr[1], "hazine: iki sandık fazla, düşman az %s %s" % [str(hz), str(nr)])
	await oda({}, "karanlik")
	dene(d.get_children().any(func(n): return n is CanvasLayer and n.layer == -7), "karanlık: arka plan karardı")
	await oda({})
	k = o.can.kalan
	o.vur("dusme")
	dene(o.can.kalan == k - 1 and o.dm.ad in ["dogus", "oyun"], "çukur bir kalp götürür, koşuyu bitirmez")
	Ayar.oda_deger = {}
