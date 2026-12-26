## DEVAM ET iki süreçte: 1) 3. bölümde kontrol noktasını geç, can ver, menüye dön  2) oyunu yeniden aç, DEVAM ET.
##   XDG_DATA_HOME=BOŞ_KLASÖR godot --headless --path . --fixed-fps 60 res://testler/surdur.tscn -- --menu --sessiz --sahnesiz --adim 1|2 [--cikti KLASOR]
extends Node

var ana
var hata := 0


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var a := OS.get_cmdline_user_args()
	var ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await _bekle(40)
	ana = ekran.vp.get_child(0)
	if a[a.find("--adim") + 1] == "1":
		await _bir()
	else:
		await _iki(a[a.find("--cikti") + 1] if a.has("--cikti") else "")
	print("SURDUR adim=", a[a.find("--adim") + 1], " hata=", hata)
	get_tree().quit(int(hata > 0))


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _sina(ad: String, dogru: bool, ek = "") -> void:
	if not dogru:
		hata += 1
		print("HATA ", ad, " ", ek)


func _oynanana_kadar() -> void:
	for i in 900:
		await get_tree().physics_frame
		for k in ana.find_children("*", "KontrolEkrani", true, false):
			k.bitti.emit()
		if is_instance_valid(ana.dunya) and ana.dunya.frame > 20:
			return
	_sina("bölüm açılmadı", false)


func _bir() -> void:
	_hiz()
	_sina("yeni oyunda devam yok", ana.screen.ids[0] == "oyna", ana.screen.ids)
	Ayar.acik_bolum = 4
	Ayar.zorluk = Ayar.NORMAL
	ana._show_title()
	ana.screen.level_i = 2
	ana.screen.secim.emit("baslat")
	await _oynanana_kadar()
	var d = ana.dunya
	_sina("bölüm başı yazıldı", Surdur.al().n == 3 and Surdur.al().x < 0.0)
	d.puan += 700
	d.oldurulen = 5
	d.god_mode = true
	var bayrak: float = d._bayraklar[0].x
	d.oyuncular[0].silah_no = Silahlar.YAYILIM
	d.isinla(Vector2(bayrak + 8.0, d.fizik.zemin_y(bayrak + 8.0, 0.0) - 4.0))
	await _bekle(10)
	_sina("kontrol noktası", is_equal_approx(Surdur.al().x, bayrak), Surdur.al())
	d.oyuncular[0].canlar -= 1
	d.puan += 5000
	d.duraklat(true)
	d.mola_sec("menu")
	await _bekle(30)
	_sina("karne", int(Skor.sayac.get("t:sure", 0)) > 10 and Skor.sayac.has("t:atis"), Skor.sayac)
	_sina("menüde devam", ana.screen.ids[0] == "devam", ana.screen.ids)
	var t: Dictionary = Surdur.al().tasinan
	_sina("puan kontrol noktasındaki", t.score == t.ist.bas_puan + 700, t)
	print("YER ", Surdur.al())


func _iki(cikti: String) -> void:
	_sina("açılışta devam", ana.screen.ids[0] == "devam", ana.screen.ids)
	var k := Surdur.al().duplicate(true)
	Ayar.zorluk = Ayar.ZOR
	if cikti != "":
		await _bekle(20)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cikti.path_join("devam_menu.jpg"), 0.92)
	ana.screen._sec("devam")
	await _oynanana_kadar()
	var d = ana.dunya
	var o = d.oyuncular[0]
	_sina("bölüm", d.bolum_no == 3)
	_sina("yer", absf(o.global_position.x - k.x) < 40.0, [o.global_position.x, k.x])
	_sina("can", o.canlar + 1 == k.tasinan.lives, [o.canlar, k.tasinan.lives])
	_sina("silah", o.silah_no == Silahlar.YAYILIM)
	_sina("puan", d.puan == k.tasinan.score and d.istatistik().puan == 700, d.istatistik())
	_sina("sayılar", d.oldurulen >= 5 and d.istatistik().sure > d.frame)
	_sina("zorluk", Ayar.zorluk == Ayar.NORMAL)
	# Yedek: yer taşınır, 22-27. bölümün derecesi silinmez, bozuk yer alınmaz
	Ayar.dereceler = {25: "S"}
	Ayar.bolum_rekorlari = {25: 1234}
	var onceki := Surdur.al().duplicate(true)
	var y: Dictionary = JSON.parse_string(JSON.stringify(Yedek.topla()))
	Surdur.sil()
	Ayar.dereceler = {}
	Ayar.bolum_rekorlari = {}
	_sina("yedek", Yedek.uygula(y) and Surdur.al() == onceki and Ayar.dereceler.get(25) == "S" and Ayar.bolum_rekorlari.get(25) == 1234, Surdur.al())
	Surdur.koy({"n": 99, "x": 1.0, "tasinan": {}})
	_sina("bozuk yer", Surdur.al().is_empty())
	Surdur.yaz(onceki)
	# Aynı yerde üç kez düşen fazla kalple doğar
	d.dusmansiz = true
	o.canlar = 9
	for i in 3:
		o.koruma = 0.0
		o.can.kalan = 1
		_sina("yardım erken gelmedi", not d.takildi())
		o.vur("soldier")
		for j in 400:
			await get_tree().physics_frame
			if o.canli() and o.dm.ad == "oyun":
				break
	_sina("düşüren sayıldı", int(Skor.sayac.get("dus:soldier", 0)) == 3 and DusmanDosyasi.bas_belasi() == "ASKER", Skor.sayac)
	_sina("yardım", d.takildi() and o.can.en_cok == o._kalp_sayisi() + 1 and o.koruma > 2.0, [o.can.en_cok, o.koruma, d.olum_yerleri])
	# Her bölümün her bayrağından devam: oyuncu bayrağın katında, açıkta doğar
	for n in range(1, Hikaye.SON + 1):
		var sahne: Node = load("res://levels/bolum%d.tscn" % n).instantiate()
		var yerler: Array = sahne.find_children("*", "", true, false).filter(func(x): return str(x.get("enemy_type")) == "kontrol").map(func(x): return x.position)
		sahne.free()
		for yer in yerler:
			ana._bolumu_kapat()
			ana._clear_screen()
			ana.level_i = n - 1
			ana.resume = {"level": n - 1, "x": yer.x}
			ana._start_level()
			await _oynanana_kadar()
			ana.dunya.god_mode = true
			ana.dunya.dusmansiz = true
			for j in 200:
				await get_tree().physics_frame
				if ana.dunya.oyuncular[0].dm.ad == "oyun" and ana.dunya.oyuncular[0].is_on_floor():
					break
			var p: Vector2 = ana.dunya.oyuncular[0].global_position
			_sina("bayraktan devam %d" % n, absf(p.y - yer.y) < 70.0 and (absf(p.x - yer.x) < 40.0 or n == 8), [yer, p])
	# Bütün canlar biter: kalan hak bir azalır; hak yoksa kayıt silinir
	var haklar: int = ana.continues
	ana._game_over()
	_sina("hak", Surdur.al().haklar == haklar - 1 and Surdur.al().tasinan.is_empty(), Surdur.al())
	ana.continues = 0
	ana._game_over()
	_sina("hak bitti", Surdur.al().is_empty(), Surdur.al())


## EkranHizi.kis_dene: ağır telefonda çözünürlük 120 tutana dek iner; hız kilitliyse geri gelir.
func _hiz() -> void:
	for agir in [true, false]:
		EkranHizi.sifirla()
		for i in 20:
			var kat := 6 - EkranHizi.kis
			EkranHizi.kis_dene({6: 60.0, 5: 74.0, 4: 118.0}.get(kat, 118.0) if agir else 60.0, 120.0, kat)
		_sina("çözünürlük dengesi", EkranHizi.kis == (2 if agir else 0), [agir, EkranHizi.kis])
	EkranHizi.sifirla()
