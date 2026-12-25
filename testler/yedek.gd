extends Node
# 12.47 bulut yedek ve taşıma kodu. Kayıt dosyası yazar: ayrı veri klasörü şart. Firebase öykünücüsü ve yerel worker açıkken:
# XDG_DATA_HOME=/tmp/veri_yedek godot --headless --path . res://testler/yedek.tscn -- --sessiz --yedek-dene --firebase-test --lan-dene ev /tmp --sunucu-adres http://127.0.0.1:8787 [--cikti KLASOR]

var say := 0
var hata := 0
var l
var cikti := ""

func dene(ok: bool, ne: String) -> void:
	say += 1
	if not ok:
		hata += 1
		push_error(ne)

func cek(ad: String) -> void:
	if cikti != "":
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(cikti.path_join("kayit_" + ad + ".png"))

func bekle(kosul: Callable, sn := 30.0) -> bool:
	var an := Time.get_ticks_msec()
	while not kosul.call() and Time.get_ticks_msec() - an < sn * 1000:
		await get_tree().process_frame
	return kosul.call()

func dugme(yazi: String) -> Button:
	for b in l.panel.find_children("*", "Button", true, false):
		if b.text == yazi and not b.is_queued_for_deletion():
			return b
	return null

# Başka bir telefon: ayrı oturum dosyası, ayrı kurulum kimliği, sıfırdan ilerleme.
func telefon(ad: String, sifirla: bool) -> void:
	var b = preload("res://game/bulut830.gd").new()
	add_child(b)
	b.dosya = "user://ag_%s.json" % ad
	Sunucu.f = b
	Skor.oyuncu_kimligi = ad.md5_text()
	Yedek.durum = ""
	Yedek._son = -Yedek.ARA
	if sifirla:
		Ayar.acik_bolum = 1
		Ayar.dereceler = {}
		Ayar.kredi = 0
		Ayar.kredi_islemleri = []
		Ayar.yetenek_alinan = []
		Ayar.yetenek_takili = []
		Ayar.madalyalar = {}
		Skor._acik = {}

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if not OS.has_feature("editor") or not a.has("--yedek-dene") or not a.has("--sunucu-adres") or not OS.has_environment("XDG_DATA_HOME") or Kayit.yazma_kapali():
		get_tree().quit(2)
		return
	if a.has("--cikti"):
		cikti = a[a.find("--cikti") + 1]
	for ad in ["eski", "yeni"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ag_%s.json" % ad))
	var ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	l = ekran.yerel
	await get_tree().create_timer(0.5).timeout

	# Şifre: yalnız doğru kod açar, değişen paket açılmaz.
	var p := Yedek.sifrele("gizli ş", "ABCDEFGHJKMN")
	dene(Yedek.ac(p, "ABCDEFGHJKMN") == "gizli ş", "şifre")
	dene(Yedek.ac(p, "ABCDEFGHJKMP") == "" and Yedek.ac(p.left(20) + "A" + p.substr(21), "ABCDEFGHJKMN") == "" and Yedek.ac("", "ABCDEFGHJKMN") == "", "yanlış kod")
	dene(Yedek.duzelt(" abcd-efgh 2345 ") == "ABCDEFGH2345", "kod düzeltme")

	# Eski telefon
	telefon("eski", true)
	dene(not Yedek.hesap_var(), "hesap yok")
	await Yedek.oto()
	dene(not Yedek.hesap_var(), "hesabı olmayan oyuncu buluta bağlanmaz")
	Ayar.acik_bolum = 9
	Ayar.dereceler = {1: "S", 2: "B", 8: "A"}
	Ayar.kredi = 1240
	Ayar.kredi_islemleri = ["ios-1"]
	Ayar.yetenek_alinan = ["kalp", "dron"]
	Ayar.yetenek_takili = ["dron"]
	Ayar.madalyalar = {"tank": {"m": "A", "sure": 1800}}
	Skor._acik = {"ilk_kan": 1700000000}
	var kod := await Yedek.kod_uret()
	dene(kod.length() == 12, "kod üretildi")
	var uid: String = Sunucu.f.uid
	var eski = Sunucu.f

	# İmza: başka hesabın ya da değiştirilmiş yedek açılmaz.
	var veri := Yedek.paketle()
	dene(Yedek.coz(veri, uid).get("kredi") == 1240.0, "yedek çözülür")
	dene(Yedek.coz(veri.replace("1240", "9999"), uid).is_empty() and Yedek.coz(veri, "baska").is_empty(), "değişen yedek reddedilir")
	var hileli := Yedek.topla()
	hileli.kredi = 999999
	hileli.alinan = ["kalp", "uydurma"]
	hileli.acik_bolum = 77

	# Yeni telefon
	telefon("yeni", true)
	dene(await Yedek.kod_kullan("XXXX-XXXX-XXXX") != "" and Sunucu.f.uid == "", "yanlış kod kimlik açmaz")
	dene(await Yedek.kod_kullan(kod.left(4) + "-" + kod.substr(4).to_lower()) == "", "kod kullanıldı")
	dene(Sunucu.f.uid == uid and Sunucu.f.ad == eski.ad and Sunucu.f.kodum == eski.kodum and Sunucu.f.kodum != "", "çevrimiçi kimlik taşındı")
	dene(await Yedek.kod_kullan(kod) != "", "kod bir kez kullanılır")
	var b := await Yedek.oku()
	dene(b.get("var", false) and not b.benim and int(b.ozet.bolum) == 9, "yedek bulundu")
	dene(Yedek.uygula(b.icerik), "uygulandı")
	dene(Ayar.acik_bolum == 9 and Ayar.dereceler == {1: "S", 2: "B", 8: "A"} and Ayar.kredi == 1240 and Ayar.yetenek_takili == ["dron"]
		and Ayar.madalyalar.tank.sure == 1800 and Skor.acik("ilk_kan") and Ayar.kredi_islemleri == ["ios-1"], "kayıt geri geldi")
	var c := Kayit.cfg_yukle(Ayar.PATH)
	dene(c.get_value("magaza", "kredi") == 1240 and c.get_meta("imzali"), "diske yazıldı")
	dene((await Yedek.yaz()).hata == "cakisma" and Yedek.durum == "cakisma", "başka cihazın yedeği sormadan ezilmez")
	dene((await Yedek.yaz(true)).ok, "seçince yazılır")
	Yedek.uygula(hileli)
	dene(Ayar.kredi == Yedek.KREDI_TAVAN and Ayar.yetenek_alinan == ["kalp"] and Ayar.acik_bolum == Hikaye.SON, "sınırlar")

	# Eski telefon artık sormadan yazamaz; sayfa iki kaydı yan yana gösterir.
	telefon("eski", true)
	Ayar.acik_bolum = 4
	Ayar.kredi = 60
	Yedek._son = -Yedek.ARA
	await Yedek.oto()
	dene(Yedek.durum == "cakisma", "otomatik yedek durur")
	Yedek.durum = ""
	l.kayit.ac()
	dene(await bekle(func(): return dugme("BULUTTAKİ") != null), "seçim sayfası")
	await cek("secim")
	dugme("BULUTTAKİ").pressed.emit()
	dene(await bekle(func(): return l.bilgi.text.begins_with("Buluttaki kayıt yüklendi")), "seçim uygulandı")
	dene(Ayar.acik_bolum == 9 and Ayar.kredi == 1240, "buluttaki geldi")
	await bekle(func(): return l.bilgi.text.begins_with("Son yedek"), 8)
	await cek("sayfa")
	l.kayit._kod_uret()
	dene(await bekle(func(): return dugme("KOPYALA") != null), "kod sayfası")
	await cek("kod")
	l.kayit._kod_sor()
	await cek("kod_gir")
	l.geri()
	dene(not l.acik, "GERİ menüye döner")

	# Hesap silinince yedek de gider.
	dene(await Sunucu.f.hesap_sil() and not Yedek.hesap_var(), "hesap silindi")
	Sunucu.f = eski
	var r := await Sunucu.istek("/yedek/oku")
	dene(r.ok and not r["var"], "yedek silindi")
	print("YEDEK %d hata=%d" % [say, hata])
	get_tree().quit(1 if hata else 0)
