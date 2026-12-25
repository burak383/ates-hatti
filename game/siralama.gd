## 12.43: GÜNÜN KOŞUSU sayfası ve dünya sıralaması (ÖZEL MODLAR > GÜNÜN KOŞUSU). BaslikEkrani'nin üstünde açılır.
## Liste her gün 00:00 UTC'de yenilenir; dünün ilk üçü İZLE ile yeniden oynatılır (kayıt gün kapanınca açılır).
extends Node2D

signal ayril(g: Dictionary)        # {}: geri; {"gun","tohum","bilet"}: koş; {"kayit","ad","kim"}: izle

const MAVI := Color("77e6ec")
const SARI := Color("ffd38a")
const GRI := Color("abbeda")
const YESIL := Color("8cf0a0")
const SOL := Rect2(10, 28, 150, 166)
const SAG := Rect2(168, 28, 248, 166)
const KOS := Rect2(17, 163, 136, 24)
const GERI := Rect2(10, 201, 92, 24)
const YUKARI := Rect2(300, 201, 54, 24)
const ASAGI := Rect2(362, 201, 54, 24)
const SEKME := ["DÜNYA", "ARKADAŞLAR", "KENDİM", "DÜN"]
const SATIR := 9
const HATA := {"yapilandirilmadi": "Sıralama henüz açılmadı.", "yok": "Sıralama henüz açılmadı.", "bilet_eski": "Koşu çok uzun sürdü, listeye yazılmadı.",
	"yavas": "Çok hızlı. Biraz sonra tekrar dene.", "": "Bağlantı yok. İnternetini kontrol et."}
static var bekleyen := {}          # gönderilemeyen son koşu (oyun açıkken yeniden denenir)

var son := {}                      # biten koşu ya da tekrar (GununKosusu.sonuc)
var v := {}                        # bugünün listesi
var dun := {}
var durum := "Yükleniyor…"
var not_ := ""                     # son koşunun satırı
var not_renk := SARI
var sekme := 0
var secili := -1                   # -1: KOŞ düğmesi, 0..: satır
var ofs := 0
var mesgul := false
var kapali := {}                   # engellenen oyuncular
var dostlar: Array = []
var _yazilar: Array[Yazi] = []
var _n := 0
var _t := 0


func _ready() -> void:
	z_index = 12
	var fon := CizHD.fon(1, Color(0.3, 0.34, 0.46))
	fon.show_behind_parent = true
	add_child(fon)
	if son.get("izleme", false) and not son.get("vazgecti", true):
		not_ = "KAYIT DOĞRULANDI" if son.tutuyor else "KAYIT BU CİHAZDA TUTMADI"
		not_renk = YESIL if son.tutuyor else SARI
	elif son.has("kayit") and not son.vazgecti:
		not_ = "PUAN %d" % son.puan
		if son.bilet != "":
			bekleyen = son
	_ciz()
	_yukle()


func _yukle() -> void:
	mesgul = true
	durum = "Yükleniyor…"
	_ciz()
	if son.get("izleme", false) and not son.get("tutuyor", true) and not son.get("vazgecti", true):
		await Sunucu.istek("/kosu/itiraz", {"gun": son.gun, "kim": son.kim})
	if Sunucu.f != null and await Sunucu.f.nabiz():
		if not bekleyen.is_empty():
			await _gonder()
		for yol in ["links/", "blocks/"]:
			var d = await Sunucu.f.oku(yol + Sunucu.f.uid)
			if d is Dictionary and yol == "links/":
				dostlar = d.keys()
			elif d is Dictionary:
				kapali = d
		v = await Sunucu.istek("/kosu/liste", {"kimler": dostlar.slice(0, 100)})
	if not is_inside_tree():
		return
	if not v.get("ok", false):
		durum = HATA.get(v.get("hata", ""), HATA[""])
		v = {}
	else:
		durum = ""
	mesgul = false
	_ciz()


func _gonder() -> void:
	not_ = "PUAN %d • GÖNDERİLİYOR…" % bekleyen.puan
	_ciz()
	var r := await Sunucu.istek("/kosu/sonuc", {"bilet": bekleyen.bilet, "puan": bekleyen.puan, "kare": bekleyen.kare,
		"kayit": Marshalls.raw_to_base64(bekleyen.kayit)})
	if r.ok:
		PlatformSkor.puan(int(bekleyen.puan))
		not_ = "PUAN %d • %d. SIRA" % [bekleyen.puan, r.sira] if r.puan == bekleyen.puan else "PUAN %d • EN İYİN %d" % [bekleyen.puan, r.puan]
		not_renk = YESIL
	elif r.hata == "bilet_kullanildi":        # önceki gönderim ulaşmış, cevabı gelmemişti
		not_ = "PUAN %d" % bekleyen.puan
	else:
		not_ = "PUAN %d • LİSTEYE YAZILAMADI" % bekleyen.puan
		not_renk = SARI
	if r.ok or r.kod >= 400 and r.kod < 500 and r.kod != 429:
		bekleyen = {}


func _liste() -> Array:
	var k: Array = (dun.get("dunya", []) if sekme == 3 else v.get(["dunya", "arkadas", "cevre"][sekme], []))
	return k.filter(func(s): return not kapali.has(s.kim))


func _sekme_sec(i: int) -> void:
	sekme = wrapi(i, 0, SEKME.size())
	secili = -1
	ofs = 0
	Ses.play("menu")
	_ciz()
	if sekme == 3 and dun.is_empty() and v.has("bugun") and not mesgul:
		mesgul = true
		durum = "Yükleniyor…"
		_ciz()
		dun = await Sunucu.istek("/kosu/liste", {"gun": int(v.bugun) - 1})
		mesgul = false
		durum = "" if dun.ok else HATA.get(dun.hata, HATA[""])
		if is_inside_tree():
			_ciz()


## Dünün ilk üçü izlenebilir.
func _izlenir(i: int) -> bool:
	return sekme == 3 and i >= 0 and i < _liste().size() and int(_liste()[i].sira) <= 3


func _sec(i: int) -> void:
	if mesgul:
		return
	if i >= 0:
		if _izlenir(i):
			_izle(_liste()[i])
		return
	if v.is_empty():
		_yukle()
		return
	mesgul = true
	_ciz()
	# Hak bittiyse ya da bilet alınamazsa koşu antrenmandır, listeye yazılmaz.
	var b := await Sunucu.istek("/kosu/bilet") if int(v.hak) > 0 else {"ok": true, "gun": v.bugun, "tohum": v.tohum, "bilet": ""}
	mesgul = false
	if not is_inside_tree():
		return
	if not b.ok:
		not_ = HATA.get(b.hata, HATA[""])
		not_renk = SARI
		_ciz()
		return
	Ses.play("start")
	ayril.emit({"gun": int(b.gun), "tohum": int(b.tohum), "bilet": str(b.bilet)})


func _izle(s: Dictionary) -> void:
	mesgul = true
	durum = "Yükleniyor…"
	_ciz()
	var r := await Sunucu.istek("/kosu/kayit", {"gun": dun.gun, "kim": s.kim})
	mesgul = false
	durum = ""
	if not is_inside_tree():
		return
	var kayit := Marshalls.base64_to_raw(str(r.get("kayit", "")))
	var c := GununKosusu.coz(kayit) if r.ok else {}
	# Başlıktaki puan değil listedeki puan sınanır.
	if c.is_empty() or c.bas.surum != preload("res://game/yerel.gd").SURUM or int(c.bas.puan) != int(s.puan):
		not_ = HATA[""] if not r.ok else "BU KAYIT BAŞKA SÜRÜMDEN"
		not_renk = SARI
		_ciz()
		return
	ayril.emit({"kayit": kayit, "ad": AdSuz.goster(s.ad), "kim": s.kim})


func tus(b: int) -> void:
	if b & (Girdi.ATES | Girdi.SELECT):
		ayril.emit({})
	elif b & (Girdi.SOL | Girdi.SAG):
		_sekme_sec(sekme + (1 if b & Girdi.SAG else -1))
	elif b & (Girdi.YUKARI | Girdi.ASAGI):
		secili = clampi(secili + (1 if b & Girdi.ASAGI else -1), -1, _liste().size() - 1)
		ofs = clampi(ofs, maxi(0, secili - SATIR + 1), maxi(0, secili)) if secili >= 0 else 0
		Ses.play("menu")
		_ciz()
	elif b & (Girdi.ZIPLA | Girdi.START):
		_sec(secili)


func tikla(p: Vector2) -> void:
	if GERI.has_point(p):
		ayril.emit({})
	elif KOS.has_point(p):
		_sec(-1)
	elif YUKARI.has_point(p) or ASAGI.has_point(p):
		ofs = clampi(ofs + (SATIR if ASAGI.has_point(p) else -SATIR), 0, maxi(0, _liste().size() - SATIR))
		secili = -1
		_ciz()
	else:
		for i in 4:
			if _sekme_yeri(i).has_point(p):
				_sekme_sec(i)
				return
		for i in SATIR:
			if _satir_yeri(i).has_point(p) and ofs + i < _liste().size():
				secili = ofs + i
				_ciz()
				if _izlenir(secili):
					_sec(secili)


func _physics_process(_dt: float) -> void:
	_t += 1
	if _t % 60 == 0 and v.has("kalan_sn"):
		v.kalan_sn = maxf(0, float(v.kalan_sn) - 1)
		_ciz()


# ------------------------------------------------------------------- çizim --

func _sekme_yeri(i: int) -> Rect2:
	return Rect2(SAG.position.x + 4 + i * 60.5, SAG.position.y + 6, 58, 19)


func _satir_yeri(i: int) -> Rect2:
	return Rect2(SAG.position.x + 5, SAG.position.y + 29 + i * 15, SAG.size.x - 10, 14)


func _y(t: String, x: float, y: float, c := Color.WHITE, w := 400.0, hiza := Yazi.Hiza.ORTA) -> void:
	if _n >= _yazilar.size():
		var yeni := Yazi.new()
		add_child(yeni)
		_yazilar.append(yeni)
	var a := _yazilar[_n]
	_n += 1
	a.show()
	a.hiza = hiza
	a.text = t
	a.color = c
	var k := minf(1.0, w / maxi(1, Yazi.width_of(a.text)))
	a.scale = Vector2.ONE * k
	a.position = Vector2(x, y + (1.0 - k) * 5.0)      # küçülen yazı satır ortasında kalsın


func _ciz() -> void:
	_n = 0
	for a in _yazilar:
		a.hide()
	_y("GÜNÜN KOŞUSU", 14, 10, MAVI, 200, Yazi.Hiza.SOL)
	if v.has("kalan_sn"):
		var k := int(v.kalan_sn)
		_y("YENİ KOŞU %s" % ("%d:%02d:%02d" % [k / 3600, k / 60 % 60, k % 60]), 412, 10, GRI, 200, Yazi.Hiza.SAG)
	var ox := SOL.get_center().x
	if not v.is_empty():
		var p := GununKosusu.plan(int(v.bugun), int(v.tohum))
		_y(Hikaye.bolum_adi(p.bolum), ox, 38, SARI, 134)
		_y("BÖLÜM %d" % p.bolum, ox, 53, Color.WHITE, 134)
		for s in Silahlar.tum():
			if s.harf == p.silah:
				_y("%s %d" % [Dil.cevir(Silahlar.ADLAR[s.kimlik]), p.seviye], ox, 71, MAVI, 134)
		_y(str(Gorunum.bul(p.kisi).ad), ox, 85, MAVI, 134)
		_y("3 CAN • NORMAL • 8 DK", ox, 99, GRI, 134)
		_y("EN İYİN %d • %d. SIRA" % [v.ben.puan, v.ben.sira] if v.ben is Dictionary else "BUGÜN PUANIN YOK", ox, 119, Color.WHITE, 134)
		_y("%d HAKKIN KALDI" % v.hak if int(v.hak) > 0 else "HAKLARIN BİTTİ, ANTRENMAN YAP", ox, 133, GRI, 134)
	elif not mesgul:
		_y("Herkes aynı bölüm, aynı silah.", ox, 60, GRI, 134)
		_y("Tek liste, eşit koşullar.", ox, 75, GRI, 134)
	_y(not_, ox, 148, not_renk, 138)
	_y("BEKLE…" if mesgul else ("YENİDEN DENE" if v.is_empty() else ("KOŞ" if int(v.hak) > 0 else "ANTRENMAN")), KOS.get_center().x, KOS.position.y + 7, Color.WHITE, 110)
	for i in 4:
		_y(SEKME[i], _sekme_yeri(i).get_center().x, _sekme_yeri(i).position.y + 5, SARI if i == sekme else GRI, 52)
	var l := _liste()
	var ben: String = Sunucu.f.uid if Sunucu.f != null else ""
	for i in mini(SATIR, l.size() - ofs):
		var s: Dictionary = l[ofs + i]
		var r := _satir_yeri(i)
		var c := SARI if s.kim == ben else (Color.WHITE if int(s.sira) <= 3 else GRI)
		_y("%d" % s.sira, r.position.x + 24, r.position.y + 2, c, 22, Yazi.Hiza.SAG)
		_y(AdSuz.goster(s.ad), r.position.x + 32, r.position.y + 2, c, 98, Yazi.Hiza.SOL)
		_y(("İNCELENİYOR" if int(s.durum) == 2 else ("İZLE" if _izlenir(ofs + i) else ("ONAYLI" if int(s.durum) == 1 else ""))), r.position.x + 160, r.position.y + 2,
			MAVI if _izlenir(ofs + i) else YESIL, 46)
		_y("%d" % s.puan, r.end.x - 5, r.position.y + 2, c, 60, Yazi.Hiza.SAG)
	if l.is_empty() or durum != "":
		_y(durum if durum != "" else ["Bugün ilk puanı sen yaz.", "Arkadaşların bugün koşmadı.", "Koş, sıranı burada gör.", "Dün kimse koşmadı."][sekme],
			SAG.get_center().x, 104, GRI, 230)
	_y("GERİ", GERI.get_center().x, GERI.position.y + 7)
	_y("%d OYUNCU" % (dun if sekme == 3 else v).get("toplam", 0), 201, GERI.position.y + 7, GRI, 160)
	queue_redraw()


func _draw() -> void:
	var L := BaslikEkrani.Cizim
	draw_rect(Rect2(0, 0, 426, 240), Color(0.02, 0.04, 0.09, 0.45))
	for r in [SOL, SAG]:
		CizHD.levha(self, r, Color("16263ff2"), Color("0a1426f2"), 4, Color("3c6b81"), 0.8)
	L.ciz(self, "secili" if secili < 0 else "yarim", KOS)
	L.ciz(self, "yarim", GERI)
	for i in 4:
		var r := _sekme_yeri(i)
		CizHD.levha(self, r, Color("8c3324") if i == sekme else Color("22395a"), Color("5b1d16") if i == sekme else Color("14233c"), 2.5, SARI if i == sekme else Color("3c6b81"), 0.6)
	var l := _liste()
	for i in mini(SATIR, l.size() - ofs):
		var on := ofs + i == secili
		CizHD.levha(self, _satir_yeri(i), Color("7a2d20") if on else Color("1c3350" if i % 2 == 0 else "172b46"), Color("55190f") if on else Color("12233a"), 2, SARI if on else Color.TRANSPARENT, 0.6)
	if l.size() > SATIR:
		for r: Rect2 in [YUKARI, ASAGI]:
			var yon := 3.0 if r == ASAGI else -3.0
			CizHD.levha(self, r, Color("22395a"), Color("14233c"), 3, Color("3c6b81"), 0.6)
			HudHD.cizgi(self, PackedVector2Array([r.get_center() + Vector2(-7, -yon), r.get_center() + Vector2(0, yon), r.get_center() + Vector2(7, -yon)]), SARI, 1.8)
