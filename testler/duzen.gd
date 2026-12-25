extends Node
## 12.52 bölüm düzenleyici: model, geri alma, paylaşım kodu, bozma denemeleri, denetim, dokunmatik ekran, dene ve dön, şablonları bot bitirir.
##   XDG_DATA_HOME=/tmp/veri_duzen godot --headless --path . --fixed-fps 60 res://testler/duzen.tscn -- --menu --sessiz --windowed [--pencere 852x480] [--botsuz] [--dil en]
## Pencereyle ve --cikti KLASOR ile sayfaların fotoğrafı.

var say := 0
var hata := 0
var ekran: Ekran
var ana
var e: Duzenleyici
var cikti := ""
var _a := OS.get_cmdline_user_args()


func dene(ok: bool, ne: String) -> void:
	say += 1
	if not ok:
		hata += 1
		print("BASARISIZ ", ne)


func bekle(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	cikti = _a[_a.find("--cikti") + 1] if _a.has("--cikti") else ""
	DuzenDepo.klasor = "user://duzen_test"
	for f in DirAccess.get_files_at(DuzenDepo.klasor):
		DirAccess.remove_absolute(DuzenDepo.klasor + "/" + f)
	_model()
	_bozma()
	_depo()
	ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	ana = ekran.vp.get_child(0)
	await bekle(40)
	Skor.etkin = false
	await _denetim()
	await _ekran()
	if not _a.has("--botsuz"):
		await _bot()
	for f in DirAccess.get_files_at(DuzenDepo.klasor):
		DirAccess.remove_absolute(DuzenDepo.klasor + "/" + f)
	if not Dil.turkce():
		var tr := RegEx.create_from_string("[ÇĞİÖŞÜçğıöşü]")
		for k in Dil.eksik:
			if tr.search(k):
				print("EKSİK | ", k.c_escape())
	print("DUZEN %d hata=%d" % [say, hata])
	get_tree().quit(int(hata > 0))


# ---------------------------------------------------------------- model ----

func _model() -> void:
	var v := DuzenVeri.new(80, 20)
	v.doldur(Rect2i(0, 16, 80, 4), "#")
	var ilk := v.metin()
	for i in 60:
		v.basla()
		v.koy("%", i, 10)
		dene(v.bitir(), "işlem %d" % i)
	var son := v.metin()
	for i in 60:
		v.geri()
	dene(v.metin() == ilk, "60 adım geri al")
	for i in 60:
		v.yinele()
	dene(v.metin() == son and not v.yinele(), "60 adım yinele")
	v.koy("*", 4, 15)
	v.koy("*", 9, 15)
	dene(v.bul("*") == Vector2i(9, 15) and v._say(["*"]) == 1, "başlangıç tektir")
	v.koy("&", 20, 15)
	dene(v.h(21, 14) == "&", "sandık 2x2")
	v.sil(21, 15)
	dene(v._say(["&"]) == 0, "sandık bütün silinir")
	v.doldur(Rect2i(30, 16, 5, 3), "~")
	dene(v.h(31, 16) == "~" and v.h(31, 18) == "w", "suyun yüzeyi ve derini")
	v.koy("/", 40, 15)
	dene(v.h(40, 16) == "/" and v.h(42, 15) == "#", "yokuş")
	v.koy("R", 50, 15)
	v.tasi(Rect2i(50, 15, 1, 1), Vector2i(3, -2))
	dene(v.h(53, 13) == "R" and v.h(50, 15) == ".", "taşıma")
	v.tasi(Rect2i(53, 13, 1, 1), Vector2i(4, 0), true)
	dene(v._say(["R"]) == 2, "kopyalama")
	for i in 80:
		v.koy("N", i, 4)
	dene(v.dusman_say() == DuzenVeri.DUSMAN_SINIRI and v.uyari != "", "düşman sınırı")
	for i in 80:
		v.koy("(", i, 6)
	dene(v.duzenek_say() == DuzenVeri.DUZENEK_SINIRI, "düzenek sınırı")
	v.boyutla(300, 40)
	dene(v.en == 300 and v.boy == 40 and v.h(299, 39) == "#" and v.h(53, 33) == "R", "büyütme")
	v.boyutla(20, 20)
	dene(v.en == DuzenVeri.EN_AZ and v.h(53, 13) == "R", "küçültme sınırı")
	for i in 4:
		var s := DuzenVeri.sablon(i)
		var k := DuzenVeri.koddan(s.kod())
		dene(k != null and k.metin() == s.metin(), "kod gidiş dönüş %d (%s)" % [i, DuzenVeri.hata])
		dene(s.kod().length() < 2500, "kod boyu %d" % s.kod().length())
		var kok := s.sahne()
		dene(kok != null and kok.has_node("PlayerStart"), "sahne %d" % i)
		kok.free()
	var bol := DuzenVeri.sablon(1).kod()
	dene(DuzenVeri.koddan(" " + bol.left(80) + "\n" + bol.substr(80) + "\r\n") != null, "satırlara bölünmüş kod")
	# paletin her nesnesi
	var hepsi := DuzenVeri.new(120, 20)
	hepsi.doldur(Rect2i(0, 16, 120, 4), "%")
	var x := 2
	for sekme in DuzenListe.PALET:
		for o in sekme:
			hepsi.koy(o, x % 116, 15 - 3 * (x / 116))
			x += 3
	var geri := DuzenVeri.metinden(hepsi.metin())
	dene(geri != null and geri.metin() == hepsi.metin(), "bütün palet metinden döner")
	hepsi.sahne().free()
	for o in DuzenListe.AD:
		dene(DuzenListe.ad(o, "gunbatimi") != "", "ad " + o)


func _bozma() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1252
	var kodlar := range(4).map(func(i: int) -> String: return DuzenVeri.sablon(i).kod())
	var harf := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_=+/ é\u0000"
	var gecen := 0
	var t := Time.get_ticks_msec()
	for i in 200:      # kodun kendisi bozulur
		var k: String = kodlar[i % 4]
		for j in r.randi_range(1, 6):
			var p := r.randi_range(4, k.length() - 2)
			match r.randi_range(0, 3):
				0: k[p] = harf[r.randi_range(0, harf.length() - 2)]
				1: k = k.left(p)
				2: k = k.left(p) + k.substr(p + r.randi_range(1, 30))
				3: k = k.left(p) + k.substr(r.randi_range(4, p + 1))
			if k.length() < 8:
				break
		gecen += int(k != kodlar[i % 4] and DuzenVeri.koddan(k) != null)
	dene(gecen == 0, "bozuk kod reddedilir (%d geçti)" % gecen)
	for i in 300:      # özeti doğru, içi kötü niyetli
		var m: String = DuzenVeri.sablon(i % 4).metin()
		var satir := m.split("\n")
		var p := r.randi_range(0, satir.size() - 1)
		match i % 6:
			0: satir[p] = satir[p].left(r.randi_range(0, 40))
			1: satir.insert(p, ["betik: res://game/main.gd", "tema: ../../x", "muzik: res://a", "dusman: @ = res://x.gd 0", "dusman: R = boss_gun 0", "zorluk: 99999999999999999999"][i / 6 % 6])
			2: satir[p] = satir[p].replace(".", char(r.randi_range(33, 900)))
			3: satir.append_array(satir)
			4: satir.remove_at(p)
			5: satir[p] = "@".repeat(r.randi_range(1, 400))
		var v := DuzenVeri.koddan(_paketle("\n".join(satir)))
		if v:
			dene(v.en <= DuzenVeri.EN_COK and v.boy in DuzenVeri.BOYLAR and v.dusman_say() <= DuzenVeri.DUSMAN_SINIRI and v.duzenek_say() <= DuzenVeri.DUZENEK_SINIRI
				and DuzenListe.TEMA.has(v.ayar.tema) and DuzenListe.muzikler().has(v.ayar.muzik) and DuzenListe.PATRON.has(v.ayar.patron) and v.ad.length() <= 16, "kabul edilen bölüm sınırlar içinde %d" % i)
	for s in ["betik: x", "muzik: res://a.ogg", "tema: yok", "dusman: R = boss_gun 0", "hava: firtina 0:9999999"]:
		dene(DuzenVeri.metinden(s + "\n" + DuzenVeri.sablon(1).metin()) == null, "izinsiz satır: " + s)
	dene(DuzenVeri.koddan(_paketle("a".repeat(60000))) == null, "sıkıştırma bombası")
	dene(DuzenVeri.koddan("AH1-" + "A".repeat(500000)) == null and DuzenVeri.koddan("") == null and DuzenVeri.koddan("merhaba") == null, "uzun, boş ve alakasız metin")
	dene(DuzenVeri.ad_temizle("a[b]{start}\n res://x") == "ABSTART RESX" and DuzenVeri.ad_temizle("fuck") == "BÖLÜM", "ad süzülür")
	t = Time.get_ticks_msec() - t
	dene(t < 60000, "bozma süresi")
	print("BOZMA 500 deneme %d ms" % t)


func _paketle(metin: String) -> String:
	var acik := metin.to_utf8_buffer()
	var g := PackedByteArray([0, 0])
	g.encode_u16(0, acik.size() & 0xffff)
	g.append_array(acik.compress(FileAccess.COMPRESSION_DEFLATE))
	var b := DuzenVeri._ozet4(g)
	b.append_array(g)
	return "AH1-" + Marshalls.raw_to_base64(b).replace("+", "-").replace("/", "_").rstrip("=")


func _depo() -> void:
	dene(not Kayit.yazma_kapali(), "test kayıt yazabiliyor")
	for i in DuzenDepo.SINIR:
		var v := DuzenVeri.sablon(i % 4)
		dene(DuzenDepo.kaydet(DuzenDepo.bos_no(), v), "kayıt %d" % i)
	dene(DuzenDepo.bos_no() == 0 and DuzenDepo.liste().size() == 20, "en çok 20 bölüm")
	var v1 := DuzenDepo.yukle(2)
	DuzenDepo.bitirildi(2, v1)
	dene(DuzenDepo.bitti_mi(2, v1), "bitirildi işareti")
	v1.ad = "BAŞKA AD"
	dene(DuzenDepo.bitti_mi(2, v1), "ad değişince işaret kalır")
	v1.koy("R", 40, 15)
	dene(not DuzenDepo.bitti_mi(2, v1), "harita değişince işaret düşer")
	for b in [PackedByteArray([0, 255, 13, 200]), "ad: x\n[ZEMIN]\n".to_utf8_buffer(), PackedByteArray()]:
		var f := FileAccess.open(DuzenDepo._yol(3), FileAccess.WRITE)
		f.store_buffer(b)
		f.close()
		dene(DuzenDepo.yukle(3) == null and DuzenDepo.liste().size() == 20, "bozuk dosya listede kalır, çökmez")
	for i in range(1, 21):
		DuzenDepo.sil(i)
	dene(DuzenDepo.liste().is_empty(), "silme")


# -------------------------------------------------------------- denetim ----

func _denetle(v: DuzenVeri) -> Array:
	var d := DuzenDenet.new()
	add_child(d)
	d.denetle.call_deferred(v)
	await d.bitti
	d.queue_free()
	return d.sorunlar


func _denetim() -> void:
	for i in range(1, 4):
		var t := Time.get_ticks_msec()
		var s := await _denetle(DuzenVeri.sablon(i))
		dene(s.is_empty(), "şablon %d sorunsuz %s" % [i, s])
		print("DENETIM %d %d ms" % [i, Time.get_ticks_msec() - t])
	var v := DuzenVeri.sablon(1)
	v.temizle(Rect2i(60, 0, 14, 20))
	var s := await _denetle(v)
	dene(s.any(func(k: Dictionary) -> bool: return k.metin.begins_with("BURADAN") and absi(k.x - 59) < 6), "geniş çukur bulunur %s" % [s])
	v = DuzenVeri.sablon(0)
	v.sil(4, 15)
	dene(DuzenDenet.hizli(v)[0].metin == "BAŞLANGIÇ YOK", "başlangıç denetimi")
	v = DuzenVeri.sablon(3)
	v.doldur(Rect2i(45, 15, 2, 1), "%")
	dene(DuzenDenet.hizli(v).any(func(k: Dictionary) -> bool: return k.x == 46), "patron arenası düz olmalı")
	v = DuzenVeri.new(80, 20)      # asansörle çıkılan duvar
	v.doldur(Rect2i(0, 16, 80, 4), "#")
	v.doldur(Rect2i(30, 7, 50, 9), "#")
	v._yaz(4, 15, "*")
	dene(not (await _denetle(v)).is_empty(), "yüksek duvar aşılmaz")
	v.koy("Ü", 26, 15)
	s = await _denetle(v)
	dene(s.is_empty(), "asansör yolu açar %s" % [s])


# ---------------------------------------------------------------- ekran ----

func _parmak(p: Vector2, bas: bool, no := 0) -> void:
	var o := InputEventScreenTouch.new()
	o.index = no
	o.position = ekran.resim.position + p * ekran.resim.size.x / 426.0
	o.pressed = bas
	Input.parse_input_event(o)


func _suru(p: Vector2, no := 0) -> void:
	var o := InputEventScreenDrag.new()
	o.index = no
	o.position = ekran.resim.position + p * ekran.resim.size.x / 426.0
	Input.parse_input_event(o)


func bas(id: String, n := 4) -> void:
	var d := e._bul(id)
	dene(d != null, "düğme var: " + id)
	if d == null:
		return
	_parmak(d.global_position + d.boy * 0.5, true)
	await bekle(2)
	_parmak(d.global_position + d.boy * 0.5, false)
	await bekle(n)


func _sayfa(ad: String) -> void:
	await bekle(6)
	dene(e.o.sayfa == ad.get_slice("_", 0), "sayfa " + ad + " (" + e.o.sayfa + ")")
	for d in e.dugmeler:
		dene(d.boy.x >= 22.0 and d.boy.y >= 22.0, "dokunma ölçüsü %s %s" % [ad, d.id])
		if d.is_visible_in_tree():
			dene(Rect2(0, 0, 426, 240).encloses(Rect2(d.global_position, d.boy)), "düğme ekranda %s %s" % [ad, d.id])
			for f in e.dugmeler:
				if f != d and f.is_visible_in_tree() and d.id != "ileri" and f.id != "ileri":
					dene(not Rect2(d.global_position, d.boy).intersects(Rect2(f.global_position, f.boy)), "çakışma %s %s %s" % [ad, d.id, f.id])
	for y in e.find_children("*", "Yazi", true, false):
		if y.is_visible_in_tree() and y.text != "" and not y.is_queued_for_deletion():
			var en: float = Yazi.width_of(y.text, y.boyut) * y.get_global_transform().get_scale().x
			var x: float = y.global_position.x - (en if y.hiza == Yazi.Hiza.SAG else (en * 0.5 if y.hiza == Yazi.Hiza.ORTA else 0.0))
			dene(x > 0.0 and x + en < 426.0, "yazı taşıyor %s | %s" % [ad, y.text])
	if cikti != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(cikti.path_join(ad + ".png"))


func _ac() -> void:
	for i in 240:
		await get_tree().physics_frame
		if ana.screen is Duzenleyici:
			break
	e = ana.screen
	await bekle(30)


func _ekran() -> void:
	ana._show_title("modlar")
	await bekle(20)
	ana.screen._sec("duzen")
	await _ac()
	dene(e is Duzenleyici, "menüden açılır")
	await _sayfa("liste_bos")
	await bas("yeni")
	await _sayfa("yeni")
	await bas("s1", 10)
	await _sayfa("harita_yardim")
	for i in 4:
		await bas("ileri")
	dene(e._yardim < 0 and DuzenDepo.yardim_goruldu(), "dört adımlık yardım bir kez")
	await _sayfa("harita")
	for i in 5:
		await bas("k%d" % i)
		await _sayfa("harita_%d" % i)
	# çiz, geri al, yinele
	await bas("k0")
	var v := e.o.veri
	var once := v.metin()
	var p := Vector2(210, 80)
	var c := e.hucre(p)
	_parmak(p, true)
	await bekle(2)
	_suru(p + Vector2(64, 0))
	await bekle(2)
	_parmak(p + Vector2(64, 0), false)
	await bekle(3)
	dene(v.h(c.x, c.y) == "#" and v.h(c.x + 4, c.y) == "#", "parmakla çizgi")
	dene(e.dunya.fizik.kati_mi(c.x + 2, c.y), "görünüm haritayla aynı")
	await bas("gerial")
	dene(v.metin() == once, "geri al düğmesi")
	await bas("yinele")
	dene(v.h(c.x + 2, c.y) == "#", "yinele düğmesi")
	# iki parmak: başlayan çizgi silinir, harita yakınlaşır
	once = v.metin()
	var yakin := e.o.yakin
	_parmak(Vector2(180, 140), true, 0)
	await bekle(2)
	_parmak(Vector2(240, 140), true, 1)
	await bekle(2)
	_suru(Vector2(300, 140), 1)
	await bekle(2)
	_parmak(Vector2(300, 140), false, 1)
	_parmak(Vector2(180, 140), false, 0)
	await bekle(3)
	dene(v.metin() == once and e.o.yakin > yakin * 1.5, "iki parmakla yakınlaştırma")
	e.o.yakin = 1.0
	e._gor(e.o.kam)
	# doldur, seç, taşı, damlalık
	await bas("adoldur")
	var q := Vector2(150, 60)
	c = e.hucre(q)
	_parmak(q, true)
	await bekle(2)
	_suru(q + Vector2(32, 16))
	await bekle(2)
	_parmak(q + Vector2(32, 16), false)
	await bekle(3)
	dene(v.h(c.x, c.y) == "#" and v.h(c.x + 2, c.y + 1) == "#", "dikdörtgen doldur")
	await bas("asec")
	for ad in ["sec", "tasi"]:
		_parmak(q, true)
		await bekle(2)
		_suru(q + Vector2(32, 16))
		await bekle(2)
		_parmak(q + Vector2(32, 16), false)
		await bekle(3)
	dene(v.h(c.x, c.y) == "." and v.h(c.x + 4, c.y + 2) == "#", "seç ve taşı")
	await _sayfa("harita_secim")
	await bas("adamla")
	var b := e.ekran_noktasi(Vector2(v.bul("N")) * 16.0 + Vector2(8, 8))
	e._gor(Vector2(v.bul("N")) * 16.0 - Vector2(200, 80))
	b = e.ekran_noktasi(Vector2(v.bul("N")) * 16.0 + Vector2(8, 8))
	_parmak(b, true)
	await bekle(2)
	_parmak(b, false)
	await bekle(3)
	dene(e.o.oge == "N" and e.o.arac == "ciz" and e.o.sekme == 1, "damlalık")
	# küçük harita
	_parmak(Duzenleyici.HARITA.get_center(), true)
	await bekle(2)
	_parmak(Duzenleyici.HARITA.get_center(), false)
	await bekle(2)
	dene(absf(e.o.kam.x + 213.0 - v.en * 8.0) < 20.0, "küçük harita çubuğu")
	# ayarlar
	await bas("ayar")
	await _sayfa("ayar")
	for k in ["muzik", "hava", "zorluk", "ara", "patron", "en", "boy", "asit", "hafif"]:
		var m := v.metin() + str(v.ayar)
		await bas("+" + k, 2)
		dene(v.metin() + str(v.ayar) != m, "ayar " + k)
	await bas("tema")
	await _sayfa("tema")
	for t in DuzenListe.TEMA:
		e._bas("t" + t)
		await bekle(2)
		dene(v.ayar.tema == t, "tema " + t)
		if t != "kalp":
			e.git("tema")
			await bekle(1)
	e.git("harita")
	await _sayfa("harita_tema")
	for i in 40:
		await bas("gerial", 1)
	dene(e.dunya != null and e.o.veri.ayar.tema == "gunbatimi", "ayarlar geri alınır")
	e.o.veri = DuzenVeri.sablon(1)
	e.o.veri.temizle(Rect2i(60, 0, 14, 20))
	e.o.kirli = true
	e.git("harita")
	await bekle(4)
	await bas("sorun")
	for i in 3000:
		if not e._denet.surer:
			break
		await get_tree().physics_frame
	await bekle(4)
	await _sayfa("sorun")
	await bas("h0")
	dene(e.o.sayfa == "harita" and absf(e.o.kam.x + 213.0 - 59 * 16.0) < 140.0, "soruna git")
	e.o.veri = DuzenVeri.sablon(1)
	e.o.veri.ad = "DÜZ YOL"
	e.o.kirli = true
	e.git("harita")
	await bas("paylas")
	await _sayfa("paylas_once")
	await bas("geri")
	# dene ve dön
	e._gor(Vector2(700, 60))
	var kam: Vector2 = e.o.kam
	var zorluk: int = Ayar.zorluk
	e.o.veri.ayar.zorluk = 2
	e.o.kirli = true
	var kredi: int = Ayar.kredi
	await bas("buradan")
	for i in 300:
		await get_tree().physics_frame
		if ana.dunya and ana.dunya.frame > 100:
			break
	var d = ana.dunya
	dene(d != null and ana.oyun_modu == "duzen" and Ayar.zorluk == 2 and not Skor.etkin and not Magaza.etkin, "deneme oyunu")
	dene(d.oyuncular[0].global_position.x > kam.x and d.oyuncular[0].global_position.x < kam.x + 426.0, "baktığın yerden başlar")
	d.duraklat(true)
	await _ac()
	dene(e is Duzenleyici and e.o.sayfa == "harita" and e.o.kam == kam and Ayar.zorluk == zorluk and Ayar.kredi == kredi, "duraklatınca aynı yere döner")
	await bas("bastan")
	for i in 300:
		await get_tree().physics_frame
		if ana.dunya and ana.dunya.frame > 30:
			break
	ana.dunya.bolum_bitti()
	await _ac()
	dene(DuzenDepo.bitti_mi(e.o.no, e.o.veri), "bitirince paylaşma açılır")
	await bas("paylas")
	for i in 3000:
		if e._denet == null or not e._denet.surer:
			break
		await get_tree().physics_frame
	await bekle(4)
	await _sayfa("paylas")
	var kod := e.o.veri.kod()
	await bas("geri")
	await bas("geri")
	await _sayfa("liste")
	dene(e._liste[0].bitti, "listede bitti yazar")
	await bas("kopyala")
	dene(DuzenDepo.liste().size() == 2, "çoğaltma")
	await bas("ad")
	await _sayfa("ad")
	e._alan.text = "yeni kale"
	await bas("ad_tamam")
	dene(DuzenDepo.liste()[e.o.secili].veri.ad == "YENİ KALE", "ad değiştirme")
	await bas("al")
	await _sayfa("al_bos")
	e._kod_al("AH1-bozuk")
	await _sayfa("al_hata")
	e._kod_al(kod)
	await _sayfa("al")
	await bas("gelen_kaydet")
	dene(DuzenDepo.liste().size() == 3 and not DuzenDepo.liste()[2].bitti, "gelen bölüm eklenir")
	await bas("sil")
	await _sayfa("sil")
	await bas("sil_evet")
	dene(DuzenDepo.liste().size() == 2, "onaylı silme")
	await bas("oyna")
	for i in 300:
		await get_tree().physics_frame
		if ana.dunya and ana.dunya.frame > 30:
			break
	ana.dunya.bolum_bitti()
	await _ac()
	await _sayfa("sonuc")
	# klavye: menü ve harita imleci
	await bas("listeye")
	e._duzenle(DuzenVeri.sablon(0), 0)
	e.git("harita")
	await bekle(4)
	for t in [KEY_RIGHT, KEY_Z]:
		for basili in [true, false]:
			var k := InputEventKey.new()
			k.keycode = t
			k.physical_keycode = t
			k.pressed = basili
			Input.parse_input_event(k)
			await bekle(3)
	dene(e.o.veri.oge(e.imlec.x, e.imlec.y) == e.o.oge, "klavye imleci koyar")
	e.o.no = 0
	e.git("liste")
	await bas("geri")
	await bekle(60)
	dene(ana.screen is BaslikEkrani, "menüye dönüş")


# ------------------------------------------------------------------ bot ----

func _bot() -> void:
	for i in range(1, 4):
		var bot := Bot.new(3)
		ana.duzen.no = 0
		ana.duzen.oyna(DuzenVeri.sablon(i), false)
		for k in 200:
			await get_tree().physics_frame
			if ana.dunya and ana.dunya.frame > 1:
				break
		var d = ana.dunya
		d.god_mode = true
		d.girdiler[0].kaynak = func() -> int: return bot.input(d)
		var kare := 0
		var son_x := 0.0
		while is_instance_valid(d) and not d.tamam and kare < 60 * 240:
			kare += 1
			son_x = d.oyuncular[0].global_position.x
			await get_tree().physics_frame
		dene(ana.duzen.sonuc.get("tamam", false), "bot şablon %d'i bitirir (x=%d)" % [i, son_x / 16.0])
		print("BOT %d %d kare" % [i, kare])
		await _ac()
