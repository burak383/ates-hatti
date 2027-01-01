## 12.39–12.41: üç kahraman. Çizimleri kare kutularında mı, yetenekler, iki oyuncu, bit görünümü geçişi.
## `-- --resim KLASOR`: her kahramanın poz sayfası.
extends Node

const HD := preload("res://oyun/oyuncu/hd_komando.gd")
const POZ := ["k8", "k0", "k3", "k9", "k10", "k11", "k12", "k13", "k14", "a2", "n4", "n16", "n20", "t0", "t1", "t4", "t5", "t8", "t10", "t12", "t14", "t15"]
var say := 0
var hata := 0


func dene(ok: bool, ne: String) -> void:
	say += 1
	if not ok:
		hata += 1
		push_error(ne)
		print("HATA ", ne)


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var a := OS.get_cmdline_user_args()
	if a.has("--resim"):
		await _sayfa(a[a.find("--resim") + 1])
		get_tree().quit()
		return
	_kareler()
	await _oyun()
	print("KAHRAMAN ", say, " hata=", hata)
	get_tree().quit(int(hata > 0))


func _poz(h: Node, ad: String, sol: bool) -> void:
	var n := int(ad.substr(1))
	match ad[0]:
		"k": h._kare(n, sol)
		"a": h._ara_poz(n, sol)
		"n": h._nisan_poz(n, sol)
		"t": h._ek_poz(n, sol)


## Her karenin çizimi kendi kutusunda olmalı (kenara taşmamalı) ve iki yöne aynalı durmalı.
func _kareler() -> void:
	var h := HD.new()
	add_child(h)
	for kim in Kahraman.LISTE:
		h.giy(kim)
		var resim := {}
		for ad: String in range(16).map(func(i): return "k%d" % i) + range(4).map(func(i): return "a%d" % i) + range(23).map(func(i): return "n%d" % i) + range(16).map(func(i): return "t%d" % i):
			_poz(h, ad, false)
			dene(h.kare == ad and h.texture.resource_path.contains(kim), "atlas %s %s" % [kim, ad])
			if not resim.has(ad[0]):
				resim[ad[0]] = h.texture.get_image()
				resim[ad[0]].decompress()
			var r := h.region_rect
			var kare: Image = resim[ad[0]].get_region(Rect2i(r))
			var dolu := kare.get_used_rect().size
			dene(dolu.x > r.size.x * 0.3 and dolu.y > r.size.y * 0.3, "boş kare %s %s" % [kim, ad])
			if ad[0] in ["k", "a"]:
				var sagda := 0
				for y in kare.get_height():
					sagda += int(kare.get_pixel(kare.get_width() - 1, y).a > 0.5)
				dene(sagda < 6, "namlu kesik %s %s (%d)" % [kim, ad, sagda])
			var x := h.offset.x
			_poz(h, ad, true)
			dene(h.flip_h and is_equal_approx(h.offset.x, -h.region_rect.size.x - x), "ayna %s %s" % [kim, ad])
	h.queue_free()


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _oyun() -> void:
	var eski := [Ayar.gorunum.duplicate(), Ayar.oyuncu_sayisi, Ayar.zorluk, Ayar.evren_modu]
	Gorunum.tum_acik = true
	Ayar.oyuncu_sayisi = 2
	Ayar.zorluk = Ayar.NORMAL
	Ayar.gorunum = ["hayalet", "mavi"]
	var ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	var ana = ekran.vp.get_child(0)
	for i in 400:
		await get_tree().physics_frame
		if is_instance_valid(ana.dunya) and ana.dunya.frame > 90:
			break
	var d = ana.dunya
	dene(is_instance_valid(d) and d.oyuncular.size() == 2, "iki oyunculu dünya")
	if hata:
		return
	var h = d.oyuncular[0]
	var m = d.oyuncular[1]
	await _hayalet(d, h, m)
	await _muhendis(d, h, m)
	await _kizil(d, h, m)
	# bit görünümü geçişi: kahraman kaybolmaz
	for mod in [16, 64]:
		Ayar.evren_modu = mod
		await _bekle(4)
		dene(h.gorunum.hd.visible, "görünüm %d" % mod)
	ekran.queue_free()
	await _bekle(3)
	Ayar.gorunum = eski[0]
	Ayar.oyuncu_sayisi = eski[1]
	Ayar.zorluk = eski[2]
	Ayar.evren_modu = eski[3]


func _hayalet(d, h, m) -> void:
	dene(h.can.en_cok == m.can.en_cok - 1 and h.can.en_cok >= 1, "Hayalet'in kalbi 1 az")
	dene(h.tabanca.veri().delici and h.tabanca.veri().isi > m.tabanca.veri().isi and h.tabanca.veri().aralik > m.tabanca.veri().aralik, "susturuculu")
	dene(m.tabanca.veri().kimlik == "normal", "Mavi tüfekte")
	h.global_position = m.global_position + Vector2(-20, 0)
	h.atil_bekleme = 0.0
	h.dm.gec("atil")
	dene(h.gorunmez > Kahraman.GIZLI_SURE and h.gizli_vurus, "atılınca görünmez")
	dene(d.en_yakin_oyuncu(h.global_position, true) == m and d.en_yakin_oyuncu(h.global_position) == h, "düşman öteki oyuncuyu görür")
	var e := Dusman.new()
	e.dunya = d
	var yer: Vector2 = h.global_position
	h.global_position.x += 40
	dene(e.hedef_noktasi(h) == yer + Vector2(0, -18), "patron son gördüğü yere bakar")
	h.global_position.x -= 40
	e.free()
	dene(Kahraman.vurus_kati(h) == 3 and Kahraman.vurus_kati(h) == 1, "yalnız ilk atış 3 kat")
	await _bekle(20)
	dene(h.gorunum.hd.modulate.a < 0.5, "görünmezken saydam")
	await _bekle(80)
	dene(h.gorunmez <= 0.0 and h.gorunum.hd.modulate.a == 1.0, "görünmezlik biter")
	h.dm.gec("atil")
	dene(h.gorunmez <= 0.0, "görünmezlik bekleme süresi")
	await _bekle(20)


## Çalışan dünyada kahraman değiştirir (oyunda bölüm başında seçilir).
func _giy(o, no: int, kim: String) -> void:
	Ayar.gorunum[no] = kim
	o.kahraman = Kahraman.bilgi(kim)
	o.can.kur(o._kalp_sayisi())
	await _bekle(2)


func _muhendis(d, h, m) -> void:
	await _giy(h, 0, "muhendis")
	dene(h.gorunum.hd.kim == "muhendis", "Mühendis'in çizimi")
	dene(h.can.en_cok == m.can.en_cok, "Mühendis'in kalbi")
	var v: SilahVerisi = h.tabanca.veri()
	dene(v.adet == 2 and v.dusus > 0.0, "ikiz perçin")
	var p := Mermi.new()
	p.kur(d, h, v, Vector2.RIGHT, false)
	dene(p.hiz.y < 0.0, "perçin önce yükselir")
	p.free()
	h.dm.gec("oyun")
	h.aktif_son = d.frame - Kahraman.bekleme("muhendis")
	h.girdi.kaynak = func(): return Girdi.SELECT | Girdi.ATIL
	await _bekle(3)
	h.girdi.kaynak = func(): return 0
	var t = h.taret
	dene(is_instance_valid(t) and h.dm.ad == "oyun", "SELECT + ATIL taret kurar, atılmaz")
	if not is_instance_valid(t):
		return
	await _bekle(30)
	dene(t.is_on_floor(), "taret yerde")
	dene(not h.aktif_saldiri("muhendis"), "taret bekleme süresi")
	var e = d.dogur("sniper", t.global_position + Vector2(90, -16))
	var atis: int = d.isabet
	var vuruldu := false
	for i in 150:
		await get_tree().physics_frame
		if d.isabet > atis or not is_instance_valid(e) or e.olu:
			vuruldu = true
			break
	dene(vuruldu, "taret en yakın düşmanı vurur")
	if is_instance_valid(e):
		e.queue_free()
	if is_instance_valid(t):
		t.t = KurulanTaret.KUR
		for i in KurulanTaret.CAN * 2:
			if is_instance_valid(t):
				d.dusman_mermisi(t.global_position + Vector2(0, -9), Vector2(0.1, 0), "sniper")
			await _bekle(6)
	dene(not is_instance_valid(t), "taretin canı biter")


func _kizil(d, h, m) -> void:
	await _giy(h, 0, "kizil")
	for e in get_tree().get_nodes_in_group("dusman"):
		e.queue_free()
	await _bekle(3)
	dene(h.can.en_cok == m.can.en_cok, "Kızıl Muhafız'ın kalbi")
	var v: SilahVerisi = h.tabanca.veri()
	dene(v.adet == 5 and v.omur * v.hiz < 180.0, "saçma kısa menzilli")
	h.dm.gec("oyun")
	h.sola = false
	var yer: Vector2 = h.global_position
	var e = d.dogur("sniper", yer + Vector2(34, -15))
	await _bekle(3)
	var can: int = e.can.kalan
	for i in 2:
		d.dusman_mermisi(yer + Vector2(26 + i * 10, -22), Vector2(-0.1, 0), "sniper")
	await _bekle(1)
	h.koruma = 3.0
	h.girdi.kaynak = func(): return Girdi.SELECT | Girdi.ATES
	await _bekle(3)
	h.girdi.kaynak = func(): return 0
	dene(d.frame - h.dipcik_son < 6, "dipçik tuşu kılıcı savurur")
	dene(not is_instance_valid(e) or e.olu or e.can.kalan <= can - Kahraman.KILIC_HASAR, "kılıç 3 kat vurur")
	await _bekle(2)
	dene(get_tree().get_nodes_in_group("dusman_mermisi").filter(func(x): return not x.is_queued_for_deletion() and x.global_position.x > yer.x and x.global_position.distance_to(yer) < 50.0).is_empty(), "kılıç mermi söndürür")
	dene(h.gorunum.hd.material.get_shader_parameter("kilic_yok"), "savururken kılıç sırtta değil")
	dene(not Kahraman.kilic(h), "kılıç bekleme süresi")
	await _bekle(30)
	dene(not h.gorunum.hd.material.get_shader_parameter("kilic_yok"), "kılıç sırta döner")
	var e2 = d.dogur("soldier", h.global_position + Vector2(40, -15))
	await _bekle(2)
	h.sola = false
	h.atil_bekleme = 0.0
	h.girdi.kaynak = func(): return Girdi.ATIL | Girdi.SAG
	await _bekle(14)
	h.girdi.kaynak = func(): return 0
	dene(not is_instance_valid(e2) or e2.olu, "atılan muhafız askeri devirir")
	h.global_position = yer
	await _bekle(20)
	# koşu hızı
	h.girdi.kaynak = func(): return Girdi.SAG
	await _bekle(2)
	dene(is_equal_approx(h.velocity.x, Oyuncu.kosu_hizi() * 0.94) or not h.is_on_floor(), "koşusu %6 yavaş")
	h.girdi.kaynak = func(): return 0
	# mağaza: sahip olan sahip kalır, kredi yetmezse alınmaz
	var acik := Ayar.gorunum_acik.duplicate()
	var kredi := Ayar.kredi
	Ayar.gorunum_acik = []
	Ayar.kredi = 0
	Gorunum.tum_acik = false
	dene(Magaza.al("g_kizil") == "yetmez" or Satin.karakterler_acik(), "kredi yetmez")
	Ayar.gorunum_acik = ["kizil"]
	dene(Magaza.al("g_kizil") == "zaten", "sahip olan sahip kalır")
	Gorunum.tum_acik = true
	Ayar.gorunum_acik = acik
	Ayar.kredi = kredi


# --------------------------------------------------------- çizim araçları --

func _sayfa(klasor: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1540, 760)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var fon := ColorRect.new()
	fon.color = Color("56687a")
	fon.size = vp.size
	vp.add_child(fon)
	for kim in Kahraman.LISTE:
		var kok := Node2D.new()
		vp.add_child(kok)
		for i in POZ.size():
			var h := HD.new()
			kok.add_child(h)
			h.giy(kim)
			_poz(h, POZ[i], i % 11 == 10)
			h.position += Vector2(24 + i % 11 * 35, 88 + i / 11 * 88)
		kok.scale = Vector2.ONE * 4.0
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(klasor.path_join("poz_%s.png" % kim))
		kok.free()
