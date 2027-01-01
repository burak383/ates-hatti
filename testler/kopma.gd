extends Node
# 12.45: iki süreçli kopma testi. İki tarafa da aynı boş klasör ve yol verilir:
#   godot --headless --path . res://testler/kopma.tscn -- --sessiz --baslik-sayfa ana --lan-dene ev|konuk KLASOR --yol YOL [--sure 25]
# YOL: lan (ENet) | aktar (WebRTC kopar, Cloudflare aktarma sürdürür) | dogrudan (aktarma yok, WebRTC yeniden kurulur)
#      yalniz-ev | yalniz-konuk (öteki süreç ölür, kalan 30 sn sonra tek başına sürdürür)
# --gorev N bölümü seçer, --pilli o tarafı DÜŞÜK kalitede oynatır: iki tarafın görüntüsü farklıyken de fark=0 kalmalı (12.79)
# lan ve yalniz dışında Firebase öykünücüsü ve yerel worker gerekir: --firebase-test --sunucu-adres http://127.0.0.1:8787 (aktar)

const SON_ADIM := 1500
var e: Ekran
var l
var rol: String
var yol: String
var klasor: String
var ozetler := {}
var rng := RandomNumberGenerator.new()
var oyna := false

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if not OS.has_feature("editor") or not Kayit.yazma_kapali() or not a.has("--lan-dene") or not a.has("--yol"):
		get_tree().quit(2)
		return
	bitti(await calis(a))

func calis(a: PackedStringArray) -> String:
	rol = a[a.find("--lan-dene") + 1]
	klasor = a[a.find("--lan-dene") + 2]
	yol = a[a.find("--yol") + 1]
	var sure := float(a[a.find("--sure") + 1]) if a.has("--sure") else 25.0
	e = preload("res://game/ekran.tscn").instantiate()
	add_child(e)
	l = e.yerel
	await get_tree().create_timer(1).timeout
	l.ana.ilk_baslik = false
	# Makinede sıra beklenebilir: iki süreç de açılana kadar oda kurma.
	_yaz(rol + ".geldi", "1")
	if not await bekle(func(): return FileAccess.file_exists(klasor.path_join(("konuk" if rol == "ev" else "ev") + ".geldi")), 900):
		return "eş gelmedi"
	# 13.2: iki cihaz birbirinin taktıklarını görür, ortak hesap (fark=0) değişmez
	Ayar.gorunum_acik = ["gece", "iz_buz", "gv_ejder", "sl_kaplan"] if rol == "ev" else ["gul", "atl_gok", "gv_ari", "dr_altin"]
	Ayar.renk = "gece" if rol == "ev" else "gul"
	Ayar.mermi_renk = "iz_buz"
	Ayar.iz_renk = "atl_gok"
	Ayar.dron_govde = "gv_ejder" if rol == "ev" else "gv_ari"
	Ayar.dron_renk = "dr_altin"
	Ayar.silah_renk = "sl_kaplan"
	Ayar.dron_tecrube = {"gv_ejder": 300, "gv_ari": 50}
	l.ac()
	Ayar.acik_bolum = 21
	l.bolum = int(a[a.find("--gorev") + 1]) if a.has("--gorev") else 3
	Ayar.uyarlanir = false
	Ayar.pil = a.has("--pilli")
	if yol in ["lan", "yalniz-ev", "yalniz-konuk"]:
		l.yerel_ag()
		if rol == "ev":
			l.isim.text = "Bozkır"
			l.parola.text = "Deneme-235"
			l._kur()
		else:
			await get_tree().create_timer(2).timeout
			l.adres.text = "127.0.0.1"
			l._sec()
			l.secili = 2
			l.parola.text = "Deneme-235"
			l._baglan()
	elif not await bulut():
		return "oda kurulamadı: " + l.lobi.f.hata
	if not await bekle(func(): return l.durum == rol and adim() > 60, 90):
		return "oyun başlamadı: %s %s" % [l.durum, l.bilgi.text if is_instance_valid(l.bilgi) else ""]
	print("OYUN ", rol, " ", yol, " aktarım=", l.lobi.aktarim, " hd=", Ayar.hd_etkin())
	if [Gorunum.takili("r", 1), Gorunum.takili("b", 1), Gorunum.takili("z", 1), Gorunum.takili("d", 1), Gorunum.takili("v", 1), Gorunum.takili("s", 1)] != ["gece", "iz_buz", "atl_asil", "dr_asil", "gv_ejder", "sl_kaplan"]:
		return "ev sahibinin kozmetiği gelmedi: %s" % [Gorunum.ag]
	if [Gorunum.takili("r", 2), Gorunum.takili("b", 2), Gorunum.takili("z", 2), Gorunum.takili("d", 2), Gorunum.takili("v", 2), Gorunum.takili("s", 2)] != ["gul", "iz_asil", "atl_gok", "dr_altin", "gv_ari", "sl_asil"]:
		return "konuğun kozmetiği gelmedi: %s" % [Gorunum.ag]
	if [Gorunum.dron_seviyesi(1), Gorunum.dron_seviyesi(2)] != [4, 2]:
		return "dron seviyeleri gelmedi: %s" % [Gorunum.ag]
	print("KOZMETIK TAMAM ", Gorunum.gorunen(1), " ", Gorunum.gorunen(2))
	oyna = true
	await bekle(func(): return adim() >= 420, 60)
	if yol.begins_with("yalniz"):
		return await yalniz_dene(yol == "yalniz-" + rol)
	var an := Time.get_ticks_msec()
	if rol == "konuk":
		# İnternet gider: kanal kapanır, sunucuya da eşe de ulaşılamaz.
		var taban: String = l.lobi.f.taban
		Sunucu.kesik = true
		l.lobi.f.taban = "http://127.0.0.1:9"
		l.ip = "192.0.2.1"
		l.ag.close()
		await get_tree().create_timer(sure).timeout
		if not l.donuyor or l.kopma.doldu():
			return "konuk durmadı"
		Sunucu.kesik = false
		l.lobi.f.taban = taban
		l.ip = "127.0.0.1"
	else:
		if not await bekle(func(): return l.donuyor, 15):
			return "ev sahibi kopmayı görmedi"
		var kare: int = l.ana.dunya.frame
		await get_tree().create_timer(3).timeout
		await cek("kopma")
		if l.ana.dunya.frame != kare or not l.kopma.visible:
			return "ev sahibinde oyun durmadı"
	if not await bekle(func(): return not l.donuyor and adim() > 430, 45):
		return "bağlantı geri gelmedi"
	print("GERİ GELDİ ", rol, " ", snappedf((Time.get_ticks_msec() - an) / 1000.0, 0.1), " sn adım=", adim(), " aktarım=", l.lobi.aktarim)
	if rol == "konuk":
		l.mesaj.gonder(2)
	elif DisplayServer.get_name() != "headless":
		await bekle(func(): return l.mesaj._son[1] > 0, 20)
		l.mesaj._ac(true, true)
		l.mesaj.secili = 1
		await get_tree().process_frame
		await cek("mesaj")
		l.mesaj.acik = false
	if not await bekle(func(): return adim() >= SON_ADIM or l.ana.dunya.tamam, 120):
		return "oyun sürmedi, adım=%d" % adim()
	oyna = false
	Dokunmatik.bitler = 0
	if rol == "ev" and l.mesaj._son[1] <= 0:
		return "hazır mesaj gelmedi"
	_yaz(rol + ".ozet", JSON.stringify(ozetler))
	var diger := klasor.path_join(("konuk" if rol == "ev" else "ev") + ".ozet")
	if not await bekle(func(): return FileAccess.file_exists(diger), 60):
		return "eşin özeti gelmedi"
	await get_tree().create_timer(0.5).timeout
	var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(diger))
	var ortak := 0
	var fark := 0
	for k in ozetler:
		if o.has(k):
			ortak += 1
			if o[k] != ozetler[k]:
				fark += 1
				if fark == 1:
					print("İLK FARK adım=", k)
	print("ÖZET %s ortak=%d fark=%d düzeltme=%d" % [rol, ortak, fark, l.duzeltme])
	return "TAMAM" if ortak > 40 and fark == 0 else "dünya özetleri farklı"

func yalniz_dene(kalan: bool) -> String:
	if not kalan:
		print("SÜREÇ ÖLDÜ ", rol)
		OS.kill(OS.get_process_id())
		return ""
	if not await bekle(func(): return l.kopma.doldu(), 60):
		return "süre dolmadı"
	await get_tree().process_frame
	await cek("yalniz_secim")
	var d = l.ana.dunya
	var ben: int = 1 if rol == "konuk" else 0
	var kare: int = d.frame
	oyna = false
	l.kopma._dugmeler[0].pressed.emit()
	Dokunmatik.bitler = Girdi.SAG
	var x: float = d.oyuncular[ben].global_position.x
	await get_tree().create_timer(2).timeout
	print("YALNIZ ", rol, " kare=", d.frame - kare, " x=", d.oyuncular[ben].global_position.x - x, " eş oyunda=", d.oyuncular[1 - ben].oyunda())
	if d.frame < kare + 60 or d.oyuncular[1 - ben].oyunda() or (d.oyuncular[ben].canli() and absf(d.oyuncular[ben].global_position.x - x) < 4):
		return "tek başına sürmedi"
	await cek("yalniz")
	d.bolum_bitti()
	if not await bekle(func(): return l.durum == "liste", 20):
		return "görev bitmedi"
	return "TAMAM"

func adim() -> int:
	return l.giden + l.gelen

# Dünyanın özeti: oyuncular, düşmanlar, mermiler; yer, can, puan.
func ozet() -> String:
	var d = l.ana.dunya
	var v := [d.puan, d.frame, d.oyuncular.map(func(o): return [o.canlar, o.can.kalan, o.silah_no, o.dm.ad])]
	if OS.has_environment("KOPMA_DOKUM"):
		for o in d.oyuncular:
			v.append([o.girdi.simdi, o.girdi.onceki, o.girdi.hedef, o.velocity, o.tabanca._oto, o.tabanca.isi, o.tabanca.kilit, o.tabanca._mermi_sayisi(), o.oz_sure, d.donma_kare, d.donuk])
	for c in d.aktorler.get_children():
		if c is Node2D and not c.is_queued_for_deletion():
			v.append([c.get_script().resource_path if c.get_script() else c.get_class(), c.position])
	if OS.has_environment("KOPMA_DOKUM"):
		var f := FileAccess.open(klasor.path_join("%s_%04d.txt" % [rol, adim()]), FileAccess.WRITE)
		f.store_string("\n".join(v.map(func(k): return var_to_str(k))))
	return var_to_str(v).sha256_text().left(16)

func _physics_process(_dt: float) -> void:
	if l == null or not is_instance_valid(l.ana.dunya) or not (l.evde() or l.konuk()):
		return
	if (adim() % 30 == 0 or OS.has_environment("KOPMA_DOKUM")) and adim() > 0 and not ozetler.has(str(adim())):
		ozetler[str(adim())] = ozet()
	if oyna and Engine.get_physics_frames() % 9 == 0:
		Dokunmatik.bitler = [Girdi.SAG, Girdi.SAG, Girdi.SAG | Girdi.YUKARI, Girdi.SOL, Girdi.ASAGI][rng.randi() % 5] \
			| (Girdi.ZIPLA if rng.randf() < 0.3 else 0) | (Girdi.ATES if rng.randf() < 0.6 else 0)

func bulut() -> bool:
	var b = l.lobi
	await b.ac()
	if l.durum != "bulut" or b.f.uid == "":
		return false
	if rol == "ev":
		b.kur("")
		if not await bekle(func(): return b.oda != "", 20):
			return false
		_yaz("oda", b.oda)
		b.kabul = true
		return true
	if not await bekle(func(): return FileAccess.file_exists(klasor.path_join("oda")), 30):
		return false
	await get_tree().create_timer(0.3).timeout
	b.katil(FileAccess.get_file_as_string(klasor.path_join("oda")))
	return true

func bekle(kosul: Callable, sn: float) -> bool:
	var an := Time.get_ticks_msec()
	while not kosul.call() and Time.get_ticks_msec() - an < sn * 1000:
		await get_tree().process_frame
	return kosul.call()

func cek(ad: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(klasor.path_join(rol + "_" + ad + ".png"))

func _yaz(ad: String, metin: String) -> void:
	var f := FileAccess.open(klasor.path_join(ad), FileAccess.WRITE)
	f.store_string(metin)
	f.close()

func bitti(neden: String) -> void:
	# Betik hatasıyla yarıda kalan koşu boş döner: o da başarısızdır.
	print("KOPMA %s %s %s" % [yol, rol, neden if neden == "TAMAM" else "HATA " + neden])
	get_tree().quit(0 if neden == "TAMAM" else 1)
