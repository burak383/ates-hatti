## 12.52 bölüm düzenleyicinin ekranı: bölüm listesi, harita, ayarlar, denetim, paylaşma. Durumu DuzenOturum'da durur, ekran her
## açılışta ondan kurulur. Girdi: Yakala düğümü pencere olaylarını (parmak, fare, kısayol, kol) haritaya verir; menü tuşları ve
## klavye imleci Main._read_input'tan okunur. Oyun resmi güvenli alana sığdırıldığı için düğmeler çentiğin altında kalmaz.
class_name Duzenleyici
extends Node2D

const S := preload("res://oyun/duzen/duzen_simge.gd")
const ALAN := Rect2(0, 27, 426, 163)          # haritanın göründüğü yer
const HARITA := Rect2(210, 191, 214, 23)      # küçük harita çubuğu
const PALET := Rect2(0, 215, 426, 25)
const HUCRE := 27.0                           # paletin adımı
const YAKIN := [0.5, 3.0]
const ARACLAR := ["ciz", "sil", "doldur", "sec", "damla"]
const ARAC_AD := {"ciz": "ÇİZ", "sil": "SİL", "doldur": "DOLDUR", "sec": "SEÇ VE TAŞI", "damla": "DAMLALIK"}
const BASLIK := {"liste": "BÖLÜM DÜZENLEYİCİ", "yeni": "YENİ BÖLÜM", "al": "BÖLÜM AL", "ayar": "BÖLÜM AYARLARI", "tema": "TEMA", "sorun": "DENETİM",
	"paylas": "PAYLAŞ", "sil": "BÖLÜMÜ SİL", "ad": "BÖLÜMÜN ADI", "sonuc": "SONUÇ"}
const YARDIM := [["Alttan bir nesne seç,\nsonra haritaya dokun ya da sürükle.", "ciz"],
	["İki parmakla kaydır ve yakınlaştır. Farede tekerlek,\nkolda tetikler. Alttaki çubuk bütün bölümü gösterir.", "arti"],
	["OYNA düğmeleri bölümü başından\nya da baktığın yerden dener. DURAKLAT geri getirir.", "oynat"],
	["Bölümünü baştan sona bir kez bitirince\nkodunu arkadaşlarınla paylaşabilirsin.", "paylas"]]

var o: DuzenOturum
var dugmeler: Array = []
var odak := -1                  # klavye / kolda seçili düğme (-1: harita ya da dokunmatik)
var dunya: DuzenDunya
var _kok: Node2D                # sayfanın düğümleri
var _kat: CanvasLayer           # dünya katmanı
var _fon: Sprite2D
var _isaretler: Isaretler
var _ust: Ust
var _serit: PaletSerit
var _durum_yazi: Yazi
var _mesaj: Yazi
var _mesaj_t := 0
var _denet: DuzenDenet
var _hizli: Array = []          # son denetimin sorunları
var _kucuk: ImageTexture
var _yakala: Yakala
var _alan: LineEdit
var _alan_kat: CanvasLayer
var _held := 0
var _tekrar := 0
var _t := 0
var _bas_dugme: Node2D
var _bas_yer := Vector2.ZERO
var _parmak := {}               # parmak -> ekran noktası
var _ana_parmak := -1
var _is := ""                   # süren iş: cizim, silme, doldur, sec, tasi, kaydir, harita, palet, liste, dugme
var _son_hucre := Vector2i.ZERO
var _ilk_hucre := Vector2i.ZERO
var secim := Rect2i()
var kopyala := false
var imlec := Vector2i(6, 14)
var imlec_var := false
var _liste: Array = []
var _liste_ofs := 0
var _gelen: DuzenVeri
var _gelen_hata := ""
var _yardim := -1


## Pencere olayları (SubViewport'a girdi gelmez).
class Yakala extends Node:
	var e: Duzenleyici

	func _input(olay: InputEvent) -> void:
		var ekran: Ekran = get_parent()
		if is_instance_valid(e) and not (ekran.yerel and ekran.yerel.acik) and e.olay(olay, ekran):
			get_viewport().set_input_as_handled()


## Düşman, düzenek ve eşyaların haritadaki resimleri (dünya katmanında).
class Isaretler extends Node2D:
	var e: Duzenleyici

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var v := e.o.veri
		var x0 := maxi(0, floori(e.o.kam.x / 16.0) - 8)
		var x1 := mini(v.en, ceili((e.o.kam.x + ALAN.size.x / e.o.yakin) / 16.0) + 8)
		for y in v.boy:
			for x in range(x0, x1):
				var c: String = v.zemin[y][x]
				if c != "." and (DuzenListe.tur(c) != [] or c in ["*", "!", "İ", "<", ">"]):
					S.yerinde(self, c, Vector2(x, y) * 16.0, v)
		# çıkış
		if v.bul("@").x < 0:
			var cx := v.cikis() * 16.0
			for y in range(0, v.boy * 16, 12):
				draw_line(Vector2(cx, y), Vector2(cx, y + 7), Color("7dff8a", 0.8), 1.4)


## Izgara, seçim, imleç: ekran biriminde çizilir ki çizgiler hep ince kalsın.
class Ust extends Node2D:
	var e: Duzenleyici

	func _draw() -> void:
		var v := e.o.veri
		var h := 16.0 * e.o.yakin
		var bas := e.ekran_noktasi(Vector2.ZERO)
		var son := e.ekran_noktasi(Vector2(v.en, v.boy) * 16.0)
		var sol := maxf(bas.x, 0.0)
		var ust := maxf(bas.y, ALAN.position.y)
		var sag := minf(son.x, 426.0)
		var alt := minf(son.y, ALAN.end.y)
		if h >= 10.0:
			for i in range(ceili((sol - bas.x) / h), floori((sag - bas.x) / h) + 1):
				draw_line(Vector2(bas.x + i * h, ust), Vector2(bas.x + i * h, alt), Color(0.7, 0.85, 1.0, 0.26 if i % 10 == 0 else 0.1), 0.5)
			for i in range(ceili((ust - bas.y) / h), floori((alt - bas.y) / h) + 1):
				draw_line(Vector2(sol, bas.y + i * h), Vector2(sag, bas.y + i * h), Color(0.7, 0.85, 1.0, 0.1), 0.5)
		draw_rect(Rect2(bas, son - bas), Color("86deff", 0.6), false, 1.0)
		for s in e._hizli:
			var r := _kare(Rect2i(s.x, s.y, 1, 1))
			draw_rect(r, Color("ff5a4a", 0.25))
			draw_rect(r, Color("ff5a4a"), false, 1.0)
		if e._is == "doldur":
			_cerceve(e._kutu(e._ilk_hucre, e._son_hucre), Color("ffc868"))
		elif e.secim.has_area():
			var d := e._son_hucre - e._ilk_hucre if e._is == "tasi" else Vector2i.ZERO
			_cerceve(Rect2i(e.secim.position + d, e.secim.size), Color("7fd8ff"))
		if e.imlec_var and e.odak < 0:
			_cerceve(Rect2i(e.imlec, Vector2i.ONE), Color("fff2a0"))
		draw_rect(Rect2(0, 0, 426, 27), Color(0.03, 0.05, 0.1, 0.9))
		draw_rect(Rect2(0, 190, 426, 50), Color(0.03, 0.05, 0.1, 0.94))
		# küçük harita
		draw_rect(HARITA, Color("0a1325"))
		if e._kucuk:
			var k := HARITA.size / Vector2(v.en, v.boy)
			draw_texture_rect(e._kucuk, HARITA, false)
			var g := Rect2(HARITA.position + e.o.kam / 16.0 * k, ALAN.size / e.o.yakin / 16.0 * k).intersection(HARITA)
			draw_rect(g, Color(1, 1, 1, 0.12))
			draw_rect(g, Color("fff2a0"), false, 1.0)

	func _kare(r: Rect2i) -> Rect2:
		return Rect2(e.ekran_noktasi(Vector2(r.position) * 16.0), Vector2(r.size) * 16.0 * e.o.yakin)

	func _cerceve(r: Rect2i, c: Color) -> void:
		draw_rect(_kare(r), Color(c, 0.16))
		draw_rect(_kare(r), c, false, 1.2)


## Seçili sekmenin nesneleri; yana sürüklenir.
class PaletSerit extends Node2D:
	var e: Duzenleyici

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var l: Array = DuzenListe.PALET[e.o.sekme]
		for i in l.size():
			var r := Rect2(i * HUCRE - e.o.kaydirma + 1.0, PALET.position.y + 0.5, HUCRE - 2.0, 24)
			if r.end.x < 0 or r.position.x > 426:
				continue
			var on: bool = l[i] == e.o.oge
			CizHD.levha(self, r, Color("b9522c") if on else Color("2a3853"), Color("6b2412") if on else Color("151d2e"), 2.5, Color("ffc868") if on else Color("4d6488"), 0.9)
			S.ciz(self, l[i], e.dunya, r.grow(-3.0))


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_meta("konvoy_menu", true)      # dokunmatik oyun düğmeleri gizlenir, Esc ve geri tuşu `esc`e gelir
	_fon = CizHD.fon(1, Color(0.34, 0.36, 0.46))
	var arka := CanvasLayer.new()      # dünya katmanının da arkasında
	arka.layer = -9
	arka.add_child(_fon)
	add_child(arka)
	_kok = Node2D.new()
	add_child(_kok)
	_mesaj = _yazi("", Vector2(213, 176), Color("ffe6a6"), self)
	_mesaj.hiza = Yazi.Hiza.ORTA
	_mesaj.z_index = 5
	_yakala = Yakala.new()
	_yakala.e = self
	o.ana.yerel.ekran.add_child(_yakala)
	get_window().files_dropped.connect(_dosya_birakildi)
	_held = o.ana._read_input()
	git(o.sayfa)
	if o.mesaj != "":
		mesaj(o.mesaj)
		o.mesaj = ""


func _exit_tree() -> void:
	_kaydet()
	_yakala.queue_free()
	get_window().files_dropped.disconnect(_dosya_birakildi)
	_alan_kapat()


func _yazi(s: String, p: Vector2, c := Color.WHITE, ust: Node = null) -> Yazi:
	var y := Yazi.new()
	y.text = s
	y.position = p
	y.color = c
	(ust if ust else _kok).add_child(y)
	return y


## Ortalı, `genis`e sığmazsa bölünen yazı; altındaki boş satırın y'si.
func _paragraf(s: String, x: float, y: float, genis: float, c := Color("d6cdee"), hiza := Yazi.Hiza.ORTA) -> float:
	for r in Dil.cevir(s).split("\n"):
		for l in Yazi.sar(r, genis):
			_yazi(l, Vector2(x, y), c).hiza = hiza
			y += 14.0
	return y


func _dugme(id: String, r: Rect2, ad := "", ikon := "", kirmizi := false) -> DuzenSimge.Dugme:
	var d := DuzenSimge.Dugme.new()
	d.kirmizi = kirmizi
	d.kur(id, r, ad, ikon)
	_kok.add_child(d)
	dugmeler.append(d)
	return d


func _bul(id: String) -> DuzenSimge.Dugme:
	for d in dugmeler:
		if d.id == id:
			return d
	return null


func mesaj(s: String) -> void:
	_mesaj.text = s
	_mesaj_t = 150


# --------------------------------------------------------------- sayfalar ----

func git(ad: String) -> void:
	_kaydet()
	_alan_kapat()
	o.sayfa = ad
	_is = ""
	_parmak.clear()
	_bas_dugme = null
	_yardim = -1
	if _denet:
		_denet.queue_free()
		_denet = null
	_mesaj_t = mini(_mesaj_t, 70)
	if _kat:
		_kat.queue_free()
		_kat = null
		dunya = null
	for c in _kok.get_children():
		c.queue_free()
	dugmeler.clear()
	_serit = null
	_ust = null
	_durum_yazi = null
	odak = -1
	_mesaj.position.y = 176 if ad == "harita" else 222
	_fon.modulate = Color(0.34, 0.36, 0.46)
	if ad != "harita":
		var kutu := BaslikEkrani.Kutu.new()
		kutu.boyut = Vector2(414, 188)
		kutu.position = Vector2(6, 30)
		kutu.baslik = BASLIK[ad]
		_kok.add_child(kutu)
		_yazi(BASLIK[ad], Vector2(213, 26), Color("ffe6b0")).hiza = Yazi.Hiza.ORTA
		_dugme("geri", Rect2(6, 3, 58, 23), "GERİ", "sol")
	call("_sayfa_" + ad)
	_durum()
	if not Dil.dokunmatik and ad != "harita" and ad != "ad":
		_odakla(mini(1, dugmeler.size() - 1))


func _sayfa_liste() -> void:
	_liste = DuzenDepo.liste()
	o.secili = clampi(o.secili, 0, maxi(0, _liste.size() - 1))
	_liste_ofs = clampi(_liste_ofs, maxi(0, o.secili - 4), o.secili)
	for i in range(_liste_ofs, mini(_liste.size(), _liste_ofs + 5)):
		var k: Dictionary = _liste[i]
		var d := _dugme("b%d" % i, Rect2(14, 46 + (i - _liste_ofs) * 27, 206, 25))
		d.secili = i == o.secili
		var ad := _yazi(k.veri.ad if k.veri else "BOZUK DOSYA", Vector2(52, 7), BaslikEkrani.CELIK_YAZI, d)
		ad.scale = Vector2.ONE * minf(1.0, 96.0 / maxf(1.0, Yazi.width_of(ad.text)))
		if k.veri:
			var t: Array = S.tema_resmi(k.veri.ayar.tema)
			d.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			d.cizer = func(c: CanvasItem, _r: Rect2) -> void: c.draw_texture_rect_region(t[0], Rect2(3, 3, 44, 19), Rect2(t[1].position, Vector2(t[1].size.x, t[1].size.x * 19 / 44)))
			var n := _yazi("BİTTİ" if k.bitti else "TASLAK", Vector2(200, 7), Color("8cf0a0") if k.bitti else Color("b9b4d6"), d)
			n.hiza = Yazi.Hiza.SAG
			n.scale = Vector2.ONE * minf(1.0, 46.0 / maxf(1.0, Yazi.width_of(n.text)))
	if _liste.is_empty():
		_paragraf("Henüz bölümün yok.\nYeni bir bölüm yap ya da bir arkadaşının kodunu al.", 117, 90, 196)
	elif _liste.size() > 5:
		_dugme("ust", Rect2(223, 46, 24, 64), "", "ust").pasif = _liste_ofs == 0
		_dugme("alt", Rect2(223, 115, 24, 64), "", "alt").pasif = _liste_ofs + 5 >= _liste.size()
	_dugme("yeni", Rect2(14, 186, 114, 26), "YENİ BÖLÜM", "arti", true)
	_dugme("al", Rect2(133, 186, 114, 26), "KOD İLE AL", "paylas")
	var var_mi := not _liste.is_empty()
	var saglam: bool = var_mi and _liste[o.secili].veri != null
	var isler := [["oyna", "OYNA", "oynat"], ["duzenle", "DÜZENLE", "ciz"], ["paylas", "PAYLAŞ", "paylas"], ["ad", "ADINI DEĞİŞTİR", "liste"], ["kopyala", "ÇOĞALT", "kopya"], ["sil", "SİL", "sil"]]
	for i in isler.size():
		var d := _dugme(isler[i][0], Rect2(256, 46 + i * 28, 156, 25), isler[i][1], isler[i][2])
		d.pasif = not saglam and not (var_mi and isler[i][0] == "sil")


func _sayfa_yeni() -> void:
	for i in 4:
		var v := DuzenVeri.sablon(i)
		var d := _dugme("s%d" % i, Rect2(14 + (i % 2) * 200, 46 + (i / 2) * 84, 196, 80))
		d.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var t: Array = S.tema_resmi(v.ayar.tema)
		var im := S.kucuk(v)
		d.cizer = func(c: CanvasItem, r: Rect2) -> void:
			var g := r.grow(-3)
			c.draw_texture_rect_region(t[0], g, Rect2(t[1].position, Vector2(t[1].size.x, t[1].size.x * g.size.y / g.size.x)), Color(0.6, 0.62, 0.7))
			c.draw_texture_rect(im, S._sigdir(Rect2(g.position + Vector2(4, 4), g.size - Vector2(8, 24)), Vector2(v.en, v.boy)), false)
		var y := _yazi(DuzenVeri.SABLON[i], Vector2(98, 63), Color("ffe6a6"), d)
		y.hiza = Yazi.Hiza.ORTA


func _sayfa_al() -> void:
	_dugme("pano", Rect2(14, 48, 196, 28), "PANODAN YAPIŞTIR", "kopya", true)
	_dugme("dosya_al", Rect2(216, 48, 196, 28), "DOSYADAN AÇ", "liste").pasif = not _dosya_olur()
	if _gelen:
		_onizle(_gelen, 84)
		_dugme("gelen_kaydet", Rect2(14, 186, 196, 27), "BÖLÜMLERİME EKLE", "tamam", true)
	elif _gelen_hata != "":
		_paragraf(_gelen_hata, 213, 118, 380, Color("ff9a7a"))
	else:
		_paragraf("Arkadaşının gönderdiği kodu kopyala,\nsonra PANODAN YAPIŞTIR düğmesine bas.", 213, 112, 380)


func _onizle(v: DuzenVeri, y: float) -> void:
	_yazi(v.ad, Vector2(213, y), Color("ffe6a6")).hiza = Yazi.Hiza.ORTA
	_yazi("%s  •  %s  •  %d" % [Dil.cevir(DuzenListe.TEMA[v.ayar.tema][0]), Dil.cevir(DuzenListe.ZORLUK[v.ayar.zorluk]), v.en], Vector2(213, y + 15), Color("d6cdee")).hiza = Yazi.Hiza.ORTA
	var s := Sprite2D.new()
	s.texture = S.kucuk(v)
	var r := S._sigdir(Rect2(20, y + 32, 386, 56), Vector2(v.en, v.boy))
	s.centered = false
	s.position = r.position
	s.scale = r.size / Vector2(v.en, v.boy)
	_kok.add_child(s)


func _ayar_satirlari() -> Array:
	var v := o.veri
	return [["tema", "TEMA", DuzenListe.TEMA[v.ayar.tema][0]], ["muzik", "MÜZİK", DuzenListe.muzikler()[v.ayar.muzik]], ["hava", "HAVA", DuzenListe.HAVA[v.ayar.hava]],
		["zorluk", "ZORLUK", DuzenListe.ZORLUK[v.ayar.zorluk]], ["asit", "SU", "ASİT" if v.ayar.asit else "NORMAL"],
		["ara", "ARA PATRON", DuzenListe.ARA[v.patron(true)][0]], ["patron", "PATRON", DuzenListe.PATRON[v.patron()][0]], ["en", "UZUNLUK", str(v.en)],
		["boy", "YÜKSEKLİK", str(v.boy)], ["hafif", "YERÇEKİMİ", "DÜŞÜK" if v.ayar.hafif else "NORMAL"]]


func _sayfa_ayar() -> void:
	var l := _ayar_satirlari()
	for i in l.size():
		var r := Rect2(12 + (i / 5) * 203, 46 + (i % 5) * 28, 199, 25)
		var yer := Rect2(r.position + Vector2(24, 0), r.size - Vector2(48, 0))
		if l[i][0] == "tema":
			var d := _dugme("tema", r)
			d.cizer = Callable()
		else:
			_dugme("-" + l[i][0], Rect2(r.position, Vector2(23, 25)), "", "sol")
			_dugme("+" + l[i][0], Rect2(r.end - Vector2(23, 25), Vector2(23, 25)), "", "sag")
		var ad := _yazi(l[i][1], Vector2(yer.get_center().x, r.position.y + 2), Color("9cb4d8"))
		ad.hiza = Yazi.Hiza.ORTA
		ad.scale = Vector2.ONE * 0.72
		var de := _yazi(l[i][2], Vector2(yer.get_center().x, r.position.y + 12), Color("ffe6a6"))
		de.hiza = Yazi.Hiza.ORTA
		de.scale = Vector2.ONE * minf(1.0, yer.size.x / maxf(1.0, Yazi.width_of(l[i][2])))
	_dugme("ad", Rect2(12, 188, 131, 25), "ADINI DEĞİŞTİR", "liste")
	_dugme("yardim", Rect2(147, 188, 131, 25), "YARDIM", "uyari")
	_dugme("haritaya", Rect2(282, 188, 132, 25), "TAMAM", "tamam", true)


func _sayfa_tema() -> void:
	var i := 0
	for t in DuzenListe.TEMA:
		var d := _dugme("t" + t, Rect2(13 + (i % 5) * 80, 45 + (i / 5) * 43, 78, 41))
		d.secili = t == o.veri.ayar.tema
		d.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var k: Array = S.tema_resmi(t)
		d.cizer = func(c: CanvasItem, r: Rect2) -> void:
			c.draw_texture_rect_region(k[0], Rect2(r.position + Vector2(2.5, 2.5), r.size - Vector2(5, 5)), k[1])
			c.draw_rect(Rect2(2.5, 26, r.size.x - 5, 12.5), Color(0.02, 0.03, 0.08, 0.78))
		var ad := _yazi(DuzenListe.TEMA[t][0], Vector2(39, 29), Color("ffe6a6"), d)
		ad.hiza = Yazi.Hiza.ORTA
		ad.scale = Vector2.ONE * minf(0.8, 70.0 / maxf(1.0, Yazi.width_of(ad.text)))
		i += 1


func _sayfa_ad() -> void:
	_paragraf("En çok 16 harf.", 213, 120, 380)
	_dugme("ad_rastgele", Rect2(14, 150, 196, 28), "RASTGELE AD", "yinele")
	_dugme("ad_tamam", Rect2(216, 150, 196, 28), "TAMAM", "tamam", true)
	_alan_kat = CanvasLayer.new()
	_alan_kat.layer = 60
	o.ana.yerel.ekran.add_child(_alan_kat)
	_alan = LineEdit.new()
	_alan.max_length = 16
	_alan.text = o.veri.ad
	_alan.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_alan_kat.add_child(_alan)
	var ekran: Ekran = o.ana.yerel.ekran
	var k := ekran.resim.size.x / 426.0
	_alan.add_theme_font_size_override("font_size", roundi(13 * k))
	_alan.position = ekran.resim.position + Vector2(83, 72) * k
	_alan.size = Vector2(260, 28) * k
	_alan.text_submitted.connect(func(_s: String) -> void: _bas("ad_tamam"))
	_alan.grab_focus.call_deferred()


func _alan_kapat() -> void:
	if is_instance_valid(_alan_kat):
		_alan_kat.queue_free()
	_alan_kat = null
	_alan = null


func _sayfa_sil() -> void:
	_paragraf("%s silinsin mi?\nBu geri alınamaz." % (_liste[o.secili].veri.ad if _liste[o.secili].veri else Dil.cevir("BOZUK DOSYA")), 213, 86, 380, Color("ffe6a6"))
	_dugme("vazgec", Rect2(14, 150, 196, 28), "VAZGEÇ", "sol")
	_dugme("sil_evet", Rect2(216, 150, 196, 28), "SİL", "sil", true)


func _sayfa_sonuc() -> void:
	var s := o.sonuc
	_yazi(o.oynanan.ad, Vector2(213, 58), Color("d6cdee")).hiza = Yazi.Hiza.ORTA
	var b := _yazi("BÖLÜM TAMAM!" if s.tamam else "OYUN BİTTİ", Vector2(213, 78), Color("8cf0a0") if s.tamam else Color("ff6a5a"))
	b.boyut = Yazi.BUYUK
	b.hiza = Yazi.Hiza.ORTA
	_yazi("SÜRE %s" % Meydan.sure_yazi(s.kare), Vector2(213, 108), Color("fff2a0")).hiza = Yazi.Hiza.ORTA
	_yazi("PUAN %d" % s.puan, Vector2(213, 124), Color("fff2a0")).hiza = Yazi.Hiza.ORTA
	_dugme("listeye", Rect2(14, 160, 196, 28), "BÖLÜMLERİM", "liste")
	_dugme("tekrar", Rect2(216, 160, 196, 28), "YENİDEN OYNA" if s.tamam else "DEVAM ET", "oynat", true)


## DENETİM ve PAYLAŞ sayfaları açılınca yol araması başlar; bitince sayfa sonucu gösterir.
func _denetle() -> void:
	_denet = DuzenDenet.new()
	_kok.add_child(_denet)
	_denet.bitti.connect(func() -> void: _denetim_bitti.call_deferred())
	_durum_yazi = _yazi("DENETLENİYOR", Vector2(213, 110), Color("ffe6a6"))
	_durum_yazi.hiza = Yazi.Hiza.ORTA
	_denet.denetle(o.veri)


func _sayfa_sorun() -> void:
	_denetle()


func _sayfa_paylas() -> void:
	if o.no > 0 and not DuzenDepo.bitti_mi(o.no, o.veri):
		_paragraf("Paylaşmadan önce bölümünü\nbaştan sona bir kez bitir.", 213, 90, 380, Color("ffe6a6"))
		_dugme("bastan", Rect2(115, 150, 196, 28), "BAŞTAN OYNA", "bastan", true)
	else:
		_denetle()


func _denetim_bitti() -> void:
	if _denet == null or not is_instance_valid(_durum_yazi):
		return
	_hizli = _denet.sorunlar
	_durum_yazi.queue_free()
	_durum_yazi = null
	if o.sayfa == "paylas" and _hizli.is_empty():
		var kod := o.veri.kod()
		if kod.length() > DuzenVeri.KOD_SINIRI:
			_paragraf("Bölüm kodla paylaşılamayacak kadar büyük.\nBiraz küçült.", 213, 100, 380, Color("ff9a7a"))
			return
		_onizle(o.veri, 48)
		_dugme("kod_kopyala", Rect2(14, 150, 196, 28), "KODU KOPYALA", "kopya", true)
		_dugme("dosya_yaz", Rect2(216, 150, 196, 28), "DOSYAYA KAYDET", "liste").pasif = not _dosya_olur()
		_paragraf("Kodu mesajla gönder. Arkadaşın KOD İLE AL sayfasına yapıştırır.", 213, 188, 390)
	elif _hizli.is_empty():
		_paragraf("Sorun yok. Bölüm baştan sona geçilebiliyor.", 213, 100, 380, Color("8cf0a0"))
		_dugme("haritaya", Rect2(115, 150, 196, 28), "HARİTAYA DÖN", "tamam", true)
	else:
		_sorun_listesi()


func _sorun_listesi() -> void:
	for d in dugmeler.slice(1):
		d.queue_free()
	dugmeler.resize(1)
	_liste_ofs = clampi(_liste_ofs, 0, maxi(0, _hizli.size() - 6))
	for i in range(_liste_ofs, mini(_hizli.size(), _liste_ofs + 6)):
		var s: Dictionary = _hizli[i]
		var d := _dugme("h%d" % i, Rect2(14, 46 + (i - _liste_ofs) * 28, 372, 25))
		var y := _yazi("%d. SÜTUN" % (s.x + 1), Vector2(10, 7), Color("ffb060"), d)
		y.scale = Vector2.ONE * minf(1.0, 74.0 / maxf(1.0, Yazi.width_of(y.text)))
		var m := _yazi(s.metin, Vector2(90, 7), BaslikEkrani.CELIK_YAZI, d)
		m.scale = Vector2.ONE * minf(1.0, 274.0 / maxf(1.0, Yazi.width_of(m.text)))
	if _hizli.size() > 6:
		_dugme("hust", Rect2(389, 46, 24, 80), "", "ust").pasif = _liste_ofs == 0
		_dugme("halt", Rect2(389, 130, 24, 80), "", "alt").pasif = _liste_ofs + 6 >= _hizli.size()
	if not Dil.dokunmatik:
		_odakla(1)


# ---------------------------------------------------------------- harita ----

func _sayfa_harita() -> void:
	_kat = CanvasLayer.new()
	_kat.layer = -5
	add_child(_kat)
	_dunya_kur()
	_ust = Ust.new()
	_ust.e = self
	_kok.add_child(_ust)
	_serit = PaletSerit.new()
	_serit.e = self
	_kok.add_child(_serit)
	for d in [["geri", 2, "sol"], ["gerial", 30, "geri"], ["yinele", 57, "yinele"], ["ayar", 278, "disli"], ["paylas", 305, "paylas"]]:
		_dugme(d[0], Rect2(d[1], 1, 25, 25), "", d[2])
	_dugme("sorun", Rect2(236, 1, 39, 25), "", "tamam")
	_dugme("bastan", Rect2(333, 1, 45, 25), "", "bastan", true)
	_dugme("buradan", Rect2(380, 1, 45, 25), "", "oynat", true)
	for i in ARACLAR.size():
		_dugme("a" + ARACLAR[i], Rect2(2, 30 + i * 26, 25, 25), "", ARACLAR[i])
	_dugme("yaklas", Rect2(399, 30, 25, 25), "", "arti")
	_dugme("uzaklas", Rect2(399, 56, 25, 25), "", "eksi")
	_dugme("sec_kopya", Rect2(399, 92, 25, 25), "", "kopya")
	_dugme("sec_sil", Rect2(399, 118, 25, 25), "", "sil")
	for i in 5:
		_dugme("k%d" % i, Rect2(2 + i * 41, 191, 40, 23), DuzenListe.SEKME[i])
	_durum_yazi = _yazi("", Vector2(88, 3), BaslikEkrani.CELIK_YAZI)
	_hizli = DuzenDenet.hizli(o.veri)
	_kucuk = S.kucuk(o.veri)
	if not DuzenDepo.yardim_goruldu():
		_yardim_goster(0)


func _dunya_kur() -> void:
	for c in _kat.get_children():
		c.queue_free()
	_fon.texture = CizHD.ufuk(DuzenListe.TEMA[o.veri.ayar.tema][1], 426.0 / 240.0)
	_fon.scale = Vector2(426, 240) / _fon.texture.get_size()
	_fon.modulate = Color(0.62, 0.64, 0.72)
	dunya = DuzenDunya.new()
	_kat.add_child(dunya)
	dunya.ac(o.veri)
	_isaretler = Isaretler.new()
	_isaretler.e = self
	_kat.add_child(_isaretler)
	_gor(o.kam)


func ekran_noktasi(d: Vector2) -> Vector2:
	return (d - o.kam) * o.yakin + ALAN.position


func dunya_noktasi(p: Vector2) -> Vector2:
	return (p - ALAN.position) / o.yakin + o.kam


func hucre(p: Vector2) -> Vector2i:
	return Vector2i((dunya_noktasi(p) / 16.0).floor())


## Görünen yeri değiştirir (sınırlar içinde).
func _gor(k: Vector2) -> void:
	var g := ALAN.size / o.yakin
	var b := Vector2(o.veri.en, o.veri.boy) * 16.0
	var pay := Vector2(36, 12) / o.yakin
	for i in 2:
		k[i] = clampf(k[i], -pay[i], b[i] - g[i] + pay[i]) if b[i] + pay[i] * 2.0 > g[i] else (b[i] - g[i]) * 0.5
	o.kam = k
	_kat.transform = Transform2D(0.0, Vector2.ONE * o.yakin, 0.0, ALAN.position - k * o.yakin)
	dunya.cam = k
	dunya.gor_en = g.x
	_isaretler.queue_redraw()
	if _ust:
		_ust.queue_redraw()


func _yakinlas(k: float, p: Vector2) -> void:
	var d := dunya_noktasi(p)
	o.yakin = clampf(o.yakin * k, YAKIN[0], YAKIN[1])
	_gor(d - (p - ALAN.position) / o.yakin)


## Haritadaki [x0, x1) sütunları değişti.
func _degisti(x0: int, x1: int) -> void:
	dunya.tazele(x0, x1)
	_isaretler.queue_redraw()
	_ust.queue_redraw()


func _bitir() -> void:
	if o.veri.bitir():
		_hizli = DuzenDenet.hizli(o.veri)
		_kucuk = S.kucuk(o.veri)
		o.kirli = true
	_ust.queue_redraw()
	if o.veri.uyari != "":
		Ses.play("hit")
		mesaj(o.veri.uyari)
		o.veri.uyari = ""
	_durum()


## Geri al / yinele: bölümün boyu ya da ayarı değiştiyse dünya baştan kurulur.
func _gecmis(ileri: bool) -> void:
	var a := [o.veri.en, o.veri.boy, o.veri.ayar]
	if not (o.veri.yinele() if ileri else o.veri.geri()):
		return
	o.kirli = true
	Ses.play("menu")
	if a == [o.veri.en, o.veri.boy, o.veri.ayar]:
		_degisti(0, o.veri.en)
	else:
		_dunya_kur()
	_hizli = DuzenDenet.hizli(o.veri)
	_kucuk = S.kucuk(o.veri)
	_gor(o.kam)
	_durum()


func _uygula(c: Vector2i) -> void:
	if _is == "silme":
		o.veri.sil(c.x, c.y)
	else:
		o.veri.koy(o.oge, c.x, c.y)
	_degisti(c.x - 3, c.x + 4)


func _cizgi(a: Vector2i, b: Vector2i) -> void:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i in range(1, n + 1):
		_uygula(Vector2i((Vector2(a).lerp(Vector2(b), i / float(n))).round()))


static func _kutu(a: Vector2i, b: Vector2i) -> Rect2i:
	return Rect2i(a.min(b), (a - b).abs() + Vector2i.ONE)


func _harita_bas(p: Vector2, silgi: bool) -> void:
	var c := hucre(p)
	if not Rect2i(0, 0, o.veri.en, o.veri.boy).has_point(c):
		return
	_ilk_hucre = c
	_son_hucre = c
	var arac := "sil" if silgi else o.arac
	match arac:
		"ciz", "sil":
			_is = "cizim" if arac == "ciz" else "silme"
			o.veri.basla()
			_uygula(c)
		"doldur":
			_is = "doldur"
		"sec":
			_is = "tasi" if secim.has_point(c) else "sec"
			if _is == "sec":
				secim = Rect2i(c, Vector2i.ONE)
		"damla":
			var g := o.veri.oge(c.x, c.y)
			if g != "":
				o.oge = g
				o.sekme = DuzenListe.sekme(g)
				o.kaydirma = maxf(0.0, DuzenListe.PALET[o.sekme].find(g) * HUCRE - 200.0)
				o.arac = "ciz"
				Ses.play("menu")
				_durum()
	_ust.queue_redraw()


func _harita_surukle(p: Vector2) -> void:
	var c := hucre(p)
	if c == _son_hucre:
		return
	match _is:
		"cizim":
			if o.oge.length() == 2 and o.oge != "aD" or DuzenListe.SUREKLI.contains(o.oge):
				_cizgi(_son_hucre, c)
		"silme":
			_cizgi(_son_hucre, c)
		"sec":
			secim = _kutu(_ilk_hucre, c).intersection(Rect2i(0, 0, o.veri.en, o.veri.boy))
	_son_hucre = c
	_ust.queue_redraw()


func _harita_birak() -> void:
	match _is:
		"cizim", "silme":
			_bitir()
		"doldur":
			var r := _kutu(_ilk_hucre, _son_hucre).intersection(Rect2i(0, 0, o.veri.en, o.veri.boy))
			_is = ""
			o.veri.basla()
			o.veri.doldur(r, o.oge)
			_degisti(r.position.x, r.end.x)
			_bitir()
		"tasi":
			var d := _son_hucre - _ilk_hucre
			_is = ""
			if d != Vector2i.ZERO:
				o.veri.basla()
				o.veri.tasi(secim, d, kopyala)
				_degisti(mini(secim.position.x, secim.position.x + d.x), maxi(secim.end.x, secim.end.x + d.x))
				secim = Rect2i(secim.position + d, secim.size).intersection(Rect2i(0, 0, o.veri.en, o.veri.boy))
				_bitir()
	_is = ""
	_durum()


## Görünen yerdeki ilk basılabilir hücre (BURADAN).
func _buradan() -> Vector2i:
	var ust := maxi(1, floori(o.kam.y / 16.0))
	var alt := mini(o.veri.boy - 1, floori((o.kam.y + ALAN.size.y / o.yakin) / 16.0))
	for x in range(maxi(4, ceili(o.kam.x / 16.0) + 3), mini(o.veri.en - 8, floori((o.kam.x + ALAN.size.x / o.yakin) / 16.0))):
		for y in range(alt, ust, -1):
			if (o.veri.kati(x, y) or o.veri.h(x, y) == "=") and not o.veri.kati(x, y - 1) and not o.veri.kati(x, y - 2) and not o.veri.kati(x, y - 3):
				return Vector2i(x, y - 1)
	return Vector2i(-1, -1)


func _yardim_goster(i: int) -> void:
	for d in dugmeler.filter(func(x: Node) -> bool: return x.id == "ileri"):
		dugmeler.erase(d)
		d.get_parent().queue_free()
	_yardim = i if i < YARDIM.size() else -1
	odak = -1
	if _yardim < 0:
		DuzenDepo.yardim_gorulsun()
		return
	var k := BaslikEkrani.Kutu.new()
	k.boyut = Vector2(330, 104)
	k.position = Vector2(48, 58)
	_kok.add_child(k)
	var simge := DuzenSimge.Dugme.new().kur("", Rect2(14, 20, 28, 28), "", YARDIM[i][1])
	k.add_child(simge)
	var y := 18.0
	for r in Dil.cevir(YARDIM[i][0]).split("\n"):
		for l in Yazi.sar(r, 262):
			_yazi(l, Vector2(52, y), Color("ffe6a6"), k)
			y += 14.0
	_yazi("%d / 4" % (i + 1), Vector2(16, 80), Color("9cb4d8"), k)
	var d := _dugme("ileri", Rect2(210, 72, 108, 26), "İLERİ" if i < 3 else "BAŞLA", "sag", true)
	d.reparent(k, false)


# -------------------------------------------------------------- düğmeler ----

func _durum() -> void:
	if o.sayfa != "harita":
		return
	for a in ARACLAR:
		_bul("a" + a).secili = o.arac == a
	for i in 5:
		_bul("k%d" % i).secili = o.sekme == i
	_bul("gerial").pasif = not o.veri.geri_var()
	_bul("yinele").pasif = not o.veri.ileri_var()
	for k in ["sec_kopya", "sec_sil"]:
		_bul(k).visible = o.arac == "sec" and secim.has_area()
	_bul("sec_kopya").secili = kopyala
	var s := _bul("sorun")
	s.simge = "uyari" if not _hizli.is_empty() else "tamam"
	s.kirmizi = not _hizli.is_empty()
	s.queue_redraw()
	o.kaydirma = clampf(o.kaydirma, 0.0, maxf(0.0, DuzenListe.PALET[o.sekme].size() * HUCRE - 426.0))
	_serit.queue_redraw()
	_ust.queue_redraw()
	var ad: String = DuzenListe.ad(o.oge, o.veri.ayar.tema) if o.arac in ["ciz", "doldur"] else ARAC_AD[o.arac]
	_durum_yazi.text = o.veri.ad + "\n" + Dil.cevir(ad)
	_durum_yazi.scale = Vector2.ONE * minf(0.82, 142.0 / maxf(1.0, Yazi.width_of(_durum_yazi.text)))


func _kaydet() -> void:
	if o.veri == null or o.no == 0 or not o.kirli:
		return
	o.kirli = false
	if not DuzenDepo.kaydet(o.no, o.veri) and not Kayit.yazma_kapali():
		mesaj("KAYDEDİLEMEDİ")


func _duzenle(v: DuzenVeri, no: int) -> void:
	o.veri = v
	o.no = no
	o.kam = Vector2(0, v.boy * 16.0)      # _gor sınıra çeker: zemin altta görünür
	o.yakin = 1.0
	o.kaydirma = 0.0
	secim = Rect2i()


## Yeni kayıt yeri; dolmuşsa 0 ve kısa uyarı.
func _yer_ac(v: DuzenVeri) -> int:
	var no := DuzenDepo.bos_no()
	if no == 0:
		mesaj("EN ÇOK %d BÖLÜM SAKLANIR" % DuzenDepo.SINIR)
	else:
		_duzenle(v, no)
		o.kirli = true
		_kaydet()
	return no


func _bas(id: String) -> void:
	var d := _bul(id)
	if d == null or d.pasif or not d.is_visible_in_tree():
		return
	Ses.play("menu")
	if o.sayfa == "liste" and not _liste.is_empty() and o.secili < _liste.size() and id in ["oyna", "duzenle", "paylas", "ad", "kopyala"]:
		var k: Dictionary = _liste[o.secili]
		if o.no != k.no or o.veri == null:
			_duzenle(k.veri, k.no)
	match id:
		"geri", "vazgec":
			esc()
		"yeni", "al":
			_gelen = null
			_gelen_hata = ""
			git(id)
		"oyna":
			o.oyna(o.veri, false)
		"duzenle", "haritaya":
			git("harita")
		"kopyala":
			var v := DuzenVeri.metinden(o.veri.metin())
			v.ad = DuzenVeri.ad_temizle(v.ad.left(14) + " 2")
			_yer_ac(v)
			git("liste")
		"sil", "ad", "tema", "sorun":
			if id == "ad":
				o.donus = o.sayfa
			_liste_ofs = 0 if id == "sorun" else _liste_ofs
			git(id)
		"ayar":
			git("ayar")
		"paylas":
			o.donus = o.sayfa
			git("paylas")
		"sil_evet":
			DuzenDepo.sil(_liste[o.secili].no)
			o.no = 0
			o.veri = null
			git("liste")
		"ust", "alt":
			_liste_ofs += -5 if id == "ust" else 5
			o.secili = clampi(_liste_ofs, 0, _liste.size() - 1)
			git("liste")
		"hust", "halt":
			_liste_ofs += -6 if id == "hust" else 6
			_sorun_listesi()
		"ad_rastgele":
			_alan.text = (["IRON", "RED", "LAST", "HIDDEN", "LOST", "DEEP"].pick_random() + " " + ["PASS", "FORT", "VALLEY", "BASE", "LINE", "TUNNEL"].pick_random()) if not Dil.turkce() else ["DEMİR", "KIZIL", "SON", "GİZLİ", "KAYIP", "DERİN"].pick_random() + " " + ["GEÇİT", "KALE", "VADİ", "ÜS", "HAT", "TÜNEL"].pick_random()
		"ad_tamam":
			o.veri.ad = DuzenVeri.ad_temizle(_alan.text)
			o.kirli = true
			git(o.donus)
		"listeye":
			git("liste")
		"tekrar":
			o.tekrar()
		"bastan":
			o.oyna(o.veri, true)
		"buradan":
			var c := _buradan()
			if c.x < 0:
				mesaj("BURADA BASILACAK ZEMİN YOK")
			else:
				o.oyna(o.veri, true, c)
		"gerial", "yinele":
			_gecmis(id == "yinele")
		"yaklas", "uzaklas":
			_yakinlas(1.25 if id == "yaklas" else 0.8, ALAN.get_center())
		"sec_kopya":
			kopyala = not kopyala
			mesaj("SÜRÜKLEYİNCE KOPYALANIR" if kopyala else "SÜRÜKLEYİNCE TAŞINIR")
		"sec_sil":
			o.veri.basla()
			o.veri.temizle(secim)
			_degisti(secim.position.x, secim.end.x)
			_bitir()
			secim = Rect2i()
		"yardim":
			git("harita")
			_yardim_goster(0)
		"ileri":
			_yardim_goster(_yardim + 1)
		"pano":
			_kod_al(DisplayServer.clipboard_get().left(DuzenVeri.KOD_SINIRI * 2 + 1))
		"dosya_al":
			DisplayServer.file_dialog_show(Dil.cevir("DOSYADAN AÇ"), "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, ["*.txt"], _dosya_secildi)
		"gelen_kaydet":
			if _yer_ac(_gelen):
				_gelen = null
				o.secili = DuzenDepo.liste().map(func(k: Dictionary) -> int: return k.no).find(o.no)
				git("liste")
		"kod_kopyala":
			DisplayServer.clipboard_set(o.veri.kod())
			mesaj("KOD KOPYALANDI")
			Skor.olay("duzen_paylas")
		"dosya_yaz":
			DisplayServer.file_dialog_show(Dil.cevir("DOSYAYA KAYDET"), "", o.veri.ad.to_lower().replace(" ", "_") + ".txt", false, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, ["*.txt"], _dosya_yazildi)
		_:
			_bas_numarali(id)
	_durum()


func _bas_numarali(id: String) -> void:
	var s := id.substr(1)
	match id[0]:
		"b":
			if o.secili == int(s) and _liste[o.secili].veri:
				_bas("duzenle")
				return
			o.secili = int(s)
			git("liste")
			_odakla(dugmeler.find(_bul(id)))
		"s":
			var v := DuzenVeri.sablon(int(s))
			v.ad = DuzenVeri.ad_temizle(Dil.cevir(v.ad))
			if _yer_ac(v):
				git("harita")
		"t":
			o.veri.basla()
			o.veri.ayar.tema = s
			o.kirli = o.veri.bitir() or o.kirli
			git("ayar")
		"-", "+":
			_ayar_degistir(s, 1 if id[0] == "+" else -1)
			git("ayar")
			_odakla(dugmeler.find(_bul(id)))
		"a":
			o.arac = s
			if s != "sec":
				secim = Rect2i()
		"k":
			o.sekme = int(s)
			o.kaydirma = 0.0
			if not o.oge in DuzenListe.PALET[o.sekme]:
				o.oge = DuzenListe.PALET[o.sekme][0]
			if not o.arac in ["ciz", "doldur"]:
				o.arac = "ciz"
		"h":
			var h: Dictionary = _hizli[int(s)]
			imlec = Vector2i(h.x, h.y)
			o.kam = Vector2(h.x, h.y) * 16.0 - ALAN.size / o.yakin * 0.5
			git("harita")


func _ayar_degistir(k: String, yon: int) -> void:
	var v := o.veri
	v.basla()
	match k:
		"asit", "hafif":
			v.ayar[k] = not v.ayar[k]
		"zorluk":
			v.ayar.zorluk = wrapi(v.ayar.zorluk + yon, 0, 3)
		"en":
			v.boyutla(v.en + yon * 10, v.boy)
		"boy":
			v.boyutla(v.en, DuzenVeri.BOYLAR[clampi(DuzenVeri.BOYLAR.find(v.boy) + yon, 0, DuzenVeri.BOYLAR.size() - 1)])
		"patron", "ara":
			var l: Array = (DuzenListe.ARA if k == "ara" else DuzenListe.PATRON).keys()
			v.patron_sec(l[wrapi(l.find(v.patron(k == "ara")) + yon, 0, l.size())], k == "ara")
		_:
			var l: Array = (DuzenListe.HAVA if k == "hava" else DuzenListe.muzikler()).keys()
			v.ayar[k] = l[wrapi(l.find(v.ayar[k]) + yon, 0, l.size())]
	o.kirli = v.bitir() or o.kirli


func _kod_al(kod: String) -> void:
	_gelen = DuzenVeri.koddan(kod)
	_gelen_hata = DuzenVeri.hata if _gelen == null else ""
	git("al")


func _dosya_olur() -> bool:
	return DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)


## Dosyanın içinde de yalnız paylaşım kodu vardır; aynı denetimden geçer.
func _dosya_secildi(ok: bool, yollar: PackedStringArray, _suzgec: int) -> void:
	if ok and not yollar.is_empty() and o.sayfa in ["liste", "al"]:
		_kod_al(DuzenDepo.dosya_oku(yollar[0], DuzenVeri.KOD_SINIRI * 2))


func _dosya_birakildi(yollar: PackedStringArray) -> void:
	_dosya_secildi(true, yollar, 0)


func _dosya_yazildi(ok: bool, yollar: PackedStringArray, _suzgec: int) -> void:
	if not ok or yollar.is_empty():
		return
	var f := FileAccess.open(yollar[0] if yollar[0].get_extension() != "" or yollar[0].begins_with("content:") else yollar[0] + ".txt", FileAccess.WRITE)
	if f:
		f.store_string(o.veri.kod() + "\n")
		mesaj("DOSYA KAYDEDİLDİ")
		Skor.olay("duzen_paylas")
	else:
		mesaj("KAYDEDİLEMEDİ")


## Esc, telefonun geri tuşu ve GERİ düğmesi.
func esc() -> bool:
	if _yardim >= 0:
		_yardim_goster(YARDIM.size())
		return true
	match o.sayfa:
		"liste":
			_kaydet()
			o.menuye()
		"tema":
			git("ayar")
		"ayar", "sorun":
			git("harita")
		"ad", "paylas":
			git(o.donus)
		_:
			git("liste")
	return true


func mola() -> void:      # telefon arka plana geçti
	_kaydet()


func tikla(_p: Vector2) -> bool:
	return true


# ----------------------------------------------------------------- girdi ----

func olay(e: InputEvent, ekran: Ekran) -> bool:
	if e is InputEventScreenTouch:
		imlec_var = false
		_dokun(e.index, ekran.oyun_noktasi(e.position), e.pressed and not e.canceled, false)
	elif e is InputEventScreenDrag:
		_surukle(e.index, ekran.oyun_noktasi(e.position))
	elif e is InputEventMouseMotion:
		if _alan:
			return false
		for k in [100, 101, 102]:
			if _parmak.has(k):
				_surukle(k, ekran.oyun_noktasi(e.position))
	elif e is InputEventMouseButton:
		var p := ekran.oyun_noktasi(e.position)
		if _alan and Rect2(83, 72, 260, 28).has_point(p):
			return false      # yazı alanı
		imlec_var = false
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed and o.sayfa == "harita" and _yardim < 0:
				var yon := -1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
				if PALET.has_point(p):
					o.kaydirma += yon * HUCRE * 2.0
					_durum()
				elif e.shift_pressed:
					_gor(o.kam + Vector2(yon * 48.0 / o.yakin, 0))
				else:
					_yakinlas(1.0 / 1.15 if yon > 0 else 1.15, p)
		elif e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			_dokun(100 if e.button_index == MOUSE_BUTTON_LEFT else 100 + e.button_index - 1, p, e.pressed, e.button_index == MOUSE_BUTTON_RIGHT, e.button_index == MOUSE_BUTTON_MIDDLE)
	elif e is InputEventKey and e.pressed and _alan == null and o.sayfa == "harita" and _yardim < 0:
		return _kisayol(e)
	elif e is InputEventJoypadButton and e.pressed and o.sayfa == "harita" and _yardim < 0 and e.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		_sonraki_oge(-1 if e.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
	else:
		return false
	return true


func _kisayol(e: InputEventKey) -> bool:
	if e.ctrl_pressed or e.meta_pressed:
		if e.keycode in [KEY_Z, KEY_Y]:
			_gecmis(e.keycode == KEY_Y or e.shift_pressed)
			return true
		return false
	if e.keycode >= KEY_1 and e.keycode <= KEY_5:
		_bas("a" + ARACLAR[e.keycode - KEY_1])
		return true
	match e.keycode:
		KEY_Q, KEY_E:
			_sonraki_oge(-1 if e.keycode == KEY_Q else 1)
		KEY_TAB:
			_bas("k%d" % wrapi(o.sekme + (-1 if e.shift_pressed else 1), 0, 5))
		KEY_F5, KEY_F6:
			_bas("bastan" if e.keycode == KEY_F5 else "buradan")
		KEY_PLUS, KEY_EQUAL, KEY_KP_ADD:
			_bas("yaklas")
		KEY_MINUS, KEY_KP_SUBTRACT:
			_bas("uzaklas")
		KEY_DELETE:
			_bas("sec_sil")
		_:
			return false
	return true


func _sonraki_oge(yon: int) -> void:
	var l: Array = DuzenListe.PALET[o.sekme]
	o.oge = l[wrapi(l.find(o.oge) + yon, 0, l.size())]
	if not o.arac in ["ciz", "doldur"]:
		o.arac = "ciz"
	o.kaydirma = l.find(o.oge) * HUCRE - 200.0
	Ses.play("menu")
	_durum()


func _dokun(no: int, p: Vector2, bas: bool, sag: bool, orta := false) -> void:
	if not bas:
		if not _parmak.has(no):
			return
		_parmak.erase(no)
		if _is == "kaydir":
			if _parmak.is_empty():
				_is = ""
		elif no == _ana_parmak:
			_birak(p)
		return
	if _t < 8:
		return
	_parmak[no] = p
	if _parmak.size() == 2 and o.sayfa == "harita" and _yardim < 0 and _is in ["cizim", "silme", "doldur", "sec", "tasi", ""]:
		# ikinci parmak: başlayan çizgi silinir, kaydırma ve yakınlaştırma başlar
		if _is in ["cizim", "silme"]:
			o.veri.vazgec()
			_degisti(0, o.veri.en)
		_is = "kaydir"
		return
	if _parmak.size() > 1:
		return
	_ana_parmak = no
	_bas_yer = p
	odak = -1
	_odak_ciz()
	for d in dugmeler:
		if d.is_visible_in_tree() and (_yardim < 0 or d.id == "ileri") and Rect2(d.global_position, d.boy).grow(1.0).has_point(p):
			_bas_dugme = d
			_is = "dugme"
			d.modulate = Color(1.3, 1.3, 1.3, d.modulate.a)
			return
	if o.sayfa == "liste" and p.x < 222 and p.y > 44 and p.y < 182:
		_is = "liste"
	if o.sayfa != "harita" or _yardim >= 0:
		return
	if orta:
		_is = "kaydir"
	elif HARITA.has_point(p):
		_is = "harita"
		_haritadan(p)
	elif PALET.has_point(p):
		_is = "palet"
	elif ALAN.has_point(p):
		_harita_bas(p, sag)


func _haritadan(p: Vector2) -> void:
	var k := (p - HARITA.position) / HARITA.size
	_gor(k * Vector2(o.veri.en, o.veri.boy) * 16.0 - ALAN.size / o.yakin * 0.5)


func _surukle(no: int, p: Vector2) -> void:
	if not _parmak.has(no):
		return
	var once: Vector2 = _parmak[no]
	if _is == "kaydir":
		if _parmak.size() >= 2:
			var k: Array = _parmak.keys()
			var diger: Vector2 = _parmak[k[1] if k[0] == no else k[0]]
			var m0 := (once + diger) * 0.5
			var m1 := (p + diger) * 0.5
			var d := dunya_noktasi(m0)
			o.yakin = clampf(o.yakin * maxf(4.0, p.distance_to(diger)) / maxf(4.0, once.distance_to(diger)), YAKIN[0], YAKIN[1])
			_gor(d - (m1 - ALAN.position) / o.yakin)
		else:
			_gor(o.kam - (p - once) / o.yakin)
		_parmak[no] = p
		return
	_parmak[no] = p
	if no != _ana_parmak:
		return
	match _is:
		"harita":
			_haritadan(p)
		"palet":
			o.kaydirma -= p.x - once.x
			_durum()
		"cizim", "silme", "doldur", "sec", "tasi":
			_harita_surukle(p)
		"dugme":      # listede parmak kayınca düğme değil liste oynar
			if o.sayfa == "liste" and _bas_dugme.id[0] == "b" and absf(p.y - _bas_yer.y) > 20.0 and _liste.size() > 5:
				var adim := 1 if p.y < _bas_yer.y else -1
				var parmak := _parmak.duplicate()
				_liste_ofs = clampi(_liste_ofs + adim, 0, _liste.size() - 5)
				o.secili = clampi(o.secili, _liste_ofs, _liste_ofs + 4)
				git("liste")
				_parmak = parmak
				_bas_dugme = _bul("b%d" % _liste_ofs)
				_bas_yer = Vector2(-1000, p.y)
				_is = "dugme"


func _birak(p: Vector2) -> void:
	match _is:
		"dugme":
			var d := _bas_dugme
			_bas_dugme = null
			_is = ""
			if is_instance_valid(d):
				d.modulate = Color(1, 1, 1, 0.45 if d.pasif else 1.0)
				if _bas_yer.x > -500.0 and Rect2(d.global_position, d.boy).grow(8.0).has_point(p):
					_bas(d.id)
		"palet":
			_is = ""
			if absf(p.x - _bas_yer.x) < 6.0:
				var i := floori((p.x + o.kaydirma) / HUCRE)
				var l: Array = DuzenListe.PALET[o.sekme]
				if i >= 0 and i < l.size():
					o.oge = l[i]
					if not o.arac in ["ciz", "doldur"]:
						o.arac = "ciz"
						secim = Rect2i()
					Ses.play("menu")
					_durum()
		"cizim", "silme", "doldur", "sec", "tasi":
			_harita_birak()
		_:
			_is = ""


func _odakla(i: int) -> void:
	odak = i
	_odak_ciz()


func _odak_ciz() -> void:
	for i in dugmeler.size():
		dugmeler[i].odak = i == odak


## Düğmeler arasında yön tuşuyla gezinme.
func _gez(yon: Vector2) -> void:
	var m: Vector2 = dugmeler[odak].global_position + dugmeler[odak].boy * 0.5
	var en_iyi := INF
	var yeni := odak
	for i in dugmeler.size():
		var d = dugmeler[i]
		if i == odak or d.pasif or not d.is_visible_in_tree():
			continue
		var f: Vector2 = d.global_position + d.boy * 0.5 - m
		var ileri := f.dot(yon)
		if ileri < 4.0:
			continue
		var puan := ileri + absf(f.dot(yon.orthogonal())) * 2.0
		if puan < en_iyi:
			en_iyi = puan
			yeni = i
	if yeni != odak:
		Ses.play("menu")
		_odakla(yeni)


func _physics_process(_dt: float) -> void:
	_t += 1
	if _mesaj_t > 0:
		_mesaj_t -= 1
	_mesaj.modulate.a = clampf(_mesaj_t / 20.0, 0.0, 1.0)
	if _denet and _denet.surer and _durum_yazi:
		_durum_yazi.text = "%s  %%%d" % [Dil.cevir("DENETLENİYOR"), roundi(_denet.ilerleme * 100.0)]
	# kenarda tutulan parmak haritayı kaydırır
	if _is in ["cizim", "silme", "doldur", "sec", "tasi"] and _parmak.has(_ana_parmak):
		var p: Vector2 = _parmak[_ana_parmak]
		var it := Vector2(float(p.x > 412) - float(p.x < 14), float(p.y > ALAN.end.y - 8) - float(p.y < ALAN.position.y + 8))
		if it != Vector2.ZERO and p.distance_to(_bas_yer) > 12.0:
			_gor(o.kam + it * 3.0 / o.yakin)
			_harita_surukle(p)
	var b: int = o.ana._read_input()
	if _alan or Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META):
		b = 0
	var yeni := b & ~_held
	_held = b
	if _t < 12:
		return
	var yon := Vector2i(int(b & Girdi.SAG != 0) - int(b & Girdi.SOL != 0), int(b & Girdi.ASAGI != 0) - int(b & Girdi.YUKARI != 0))
	var yonlu := yeni & (Girdi.SAG | Girdi.SOL | Girdi.ASAGI | Girdi.YUKARI) != 0
	_tekrar = 0 if yon == Vector2i.ZERO or yonlu else _tekrar + 1
	var adim := yonlu or (_tekrar > 16 and _tekrar % 3 == 0)
	if odak >= 0 or o.sayfa != "harita" or _yardim >= 0:
		_menu_tusu(yeni, yon if adim else Vector2i.ZERO)
	elif _parmak.is_empty():
		_imlec_tusu(b, yeni, yon if adim else Vector2i.ZERO)


func _menu_tusu(yeni: int, yon: Vector2i) -> void:
	if odak < 0 or odak >= dugmeler.size():
		if yeni == 0 and yon == Vector2i.ZERO:
			return
		_odakla(dugmeler.find(_bul("ileri")) if _yardim >= 0 else mini(1, dugmeler.size() - 1))
		if not (_yardim >= 0 and yeni & (Girdi.ZIPLA | Girdi.START)):
			return
	if yon != Vector2i.ZERO and _yardim < 0:
		_gez(Vector2(yon))
	elif yeni & (Girdi.ZIPLA | Girdi.START):
		_bas(dugmeler[odak].id)
	elif yeni & (Girdi.ATES | Girdi.SELECT):
		if o.sayfa == "harita" and _yardim < 0:
			_odakla(-1)      # haritaya dön
			imlec_var = true
			_ust.queue_redraw()
		else:
			esc()


## Harita imleci: yön tuşları gezdirir, ZIPLA koyar, ATEŞ siler, SELECT düğmelere geçer, START baktığın yerden oynatır.
func _imlec_tusu(b: int, yeni: int, yon: Vector2i) -> void:
	for dev in Input.get_connected_joypads():
		var z := Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT)
		if absf(z) > 0.2:
			_yakinlas(1.0 + z * 0.03, ALAN.get_center())
		var k := Vector2(Input.get_joy_axis(dev, JOY_AXIS_RIGHT_X), Input.get_joy_axis(dev, JOY_AXIS_RIGHT_Y))
		if k.length() > 0.25:
			_gor(o.kam + k * 6.0 / o.yakin)
	if yeni & Girdi.SELECT:
		_odakla(dugmeler.find(_bul("k%d" % o.sekme)))
		return
	if yeni & Girdi.START and _is == "":
		_bas("buradan")
		return
	if yon != Vector2i.ZERO:
		if not imlec_var:
			imlec = hucre(ALAN.get_center())
		imlec_var = true
		imlec = (imlec + yon).clamp(Vector2i.ZERO, Vector2i(o.veri.en - 1, o.veri.boy - 1))
		var p := ekran_noktasi(Vector2(imlec) * 16.0 + Vector2(8, 8))
		var ic := ALAN.grow_individual(-44, -20, -44, -20)
		_gor(o.kam + (p - p.clamp(ic.position, ic.end)) / o.yakin)
		if _is != "":
			_harita_surukle(ekran_noktasi(Vector2(imlec) * 16.0 + Vector2(8, 8)))
	if not imlec_var:
		return
	if yeni & (Girdi.ZIPLA | Girdi.ATES) and _is == "":
		_harita_bas(ekran_noktasi(Vector2(imlec) * 16.0 + Vector2(8, 8)), yeni & Girdi.ATES != 0)
	elif _is != "" and b & (Girdi.ZIPLA | Girdi.ATES) == 0:
		_harita_birak()
