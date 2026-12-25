extends Node
# 12.43 günün koşusu: rastgele tuşlarla bir koşu yapılır (test botu değil: onun hayaletleri fizik dünyasına karışır), kayıt aynı oyunda yeniden oynatılır ve aynı puanı, aynı dünyayı verir.
# godot --headless --fixed-fps 60 --path . res://testler/gun_kosu.tscn -- --sessiz [--kosu-gun N] [--kosu-adim 2400] [--kosu-yaz DOSYA]

var say := 0
var hata := 0
var ana
var rng := RandomNumberGenerator.new()
var basili := Girdi.SAG
var son_dokum := ""
var izler: Array = []

func dene(ok: bool, ne: String) -> void:
	say += 1
	if not ok:
		hata += 1
		push_error(ne)

func arg(ad: String, yoksa: String) -> String:
	var a := OS.get_cmdline_user_args()
	var i := a.find(ad)
	return a[i + 1] if i >= 0 else yoksa

# Dünyanın özeti: bütün aktörlerin yeri, canı ve puan.
func ozet(d) -> String:
	var v := [d.puan, d.frame, d.oyuncular[0].canlar]
	for c in d.aktorler.get_children():
		if c is Node2D and not c.is_queued_for_deletion():
			v.append([c.get_script().resource_path if c.get_script() else c.get_class(), c.position])
	son_dokum = var_to_str(v)
	return son_dokum.sha256_text()

# Koşan, takılınca zıplayan, ateş eden, ara sıra geri dönen acemi oyuncu. Fizik dünyasına hiçbir şey eklemez.
func tuslar() -> int:
	var d = ana.dunya
	if rng.randf() < 0.05:
		basili = [Girdi.SAG, Girdi.SAG, Girdi.SAG | Girdi.YUKARI, Girdi.SOL, Girdi.ASAGI, Girdi.YUKARI][rng.randi() % 6]
	var zip: bool = rng.randf() < (0.5 if d != null and d.oyuncular[0].is_on_wall() else 0.08)
	return basili | (Girdi.ZIPLA if zip else 0) | (Girdi.ATES if rng.randf() < 0.6 else 0) | (Girdi.ATIL if rng.randf() < 0.02 else 0)

func kos(k: GununKosusu, adim: int, mola: bool) -> Dictionary:
	var son := ""
	var son_mola := 0
	while k.dunya == null:
		await get_tree().physics_frame
	dene(Ayar.zorluk == Ayar.NORMAL and not Magaza.etkin and Kayit.yazma_kapali() and Ayar.oyuncu_sayisi == 1, "ortak kurallar")
	while is_instance_valid(k.dunya) and not k.dunya.tamam:
		await get_tree().physics_frame
		if OS.has_environment("KOSU_DOKUM") and is_instance_valid(k.dunya) and not k.dunya.duraklatildi:
			ozet(k.dunya)
			izler.append("%d %s v=%s dm=%s" % [k.kare, son_dokum, k.dunya.oyuncular[0].velocity, k.dunya.oyuncular[0].dm.ad])
		if mola and k.kare > son_mola + 60 + k.kare % 7 and not k.dunya.duraklatildi:
			# Mola ve arka plana geçiş kaydı bozmaz: uzunluğu değişen onlarca mola, tekrarda hiçbiri yok.
			await get_tree().process_frame      # gerçekte de girdi ve bildirimle, iki adım arasında gelir
			son_mola = k.kare
			k.dunya.duraklat(true)
			for i in 1 + k.kare % 5:
				await get_tree().process_frame
			dene(k.kare == son_mola and k.dunya.duraklatildi, "molada kayıt durur")
			k.dunya.mola_bitir(false)
		if not k.izleme and k.kare >= adim:
			son = ozet(k.dunya)
			k.dunya.meydan_bitir(false, "test")
		elif k.izleme and k.kare * 6 >= k._adimlar.size() and son == "":
			son = ozet(k.dunya)
	if son == "":                      # adım dolmadan can bitti
		son = ozet(k.dunya)
	var s: Dictionary = await k.bitti
	s["ozet"] = son
	if OS.has_environment("KOSU_DOKUM"):
		var f := FileAccess.open("%s_%d.txt" % [OS.get_environment("KOSU_DOKUM"), say], FileAccess.WRITE)
		f.store_string("\n".join(izler))
		izler.clear()
	return s

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	ana = ekran.vp.get_child(0)
	await get_tree().physics_frame
	var gun := int(arg("--kosu-gun", "20811"))
	var adim := int(arg("--kosu-adim", "2400"))
	var zorluk := Ayar.zorluk
	var k := GununKosusu.baslat(ana, gun, int(arg("--kosu-tohum", str(123456 + gun))))
	k.kaynak = tuslar
	var s := await kos(k, adim, true)
	dene(Ayar.zorluk == zorluk and not Kayit.ag_aktif, "ayarlar geri geldi")
	dene(s.puan > 0 and s.kayit.size() < GununKosusu.EN_COK_KAYIT, "kayıt")
	print("KOSU bölüm=%d puan=%d kare=%d kayıt=%d bayt bitirdi=%s ozet=%s" % [k.bas.bolum if is_instance_valid(k) else GununKosusu.coz(s.kayit).bas.bolum, s.puan, s.kare, s.kayit.size(), s.bitirdi, s.ozet.left(12)])
	var yol := arg("--kosu-yaz", "")
	if yol != "":
		var f := FileAccess.open(yol, FileAccess.WRITE)
		f.store_buffer(s.kayit)
		f.close()
	# Hileli puan: başlıktaki puan değişince tekrar tutmaz.
	var c := GununKosusu.coz(s.kayit)
	dene(not c.is_empty(), "kayıt çözülür")
	for tur in 2:
		if tur == 1:
			c.bas.puan += 1000
		var t := GununKosusu.izle(ana, GununKosusu.kodla(c.bas, c.adimlar))
		dene(t != null, "tekrar açılır")
		if t == null:
			break
		t.kaynak = func(): return 0
		var r := await kos(t, adim, false)
		print("TEKRAR puan=%d kare=%d tutuyor=%s ilk_fark=%d ozet=%s" % [r.puan, r.kare, r.tutuyor, r.ilk_fark, r.ozet.left(12)])
		dene(r.tutuyor == (tur == 0), "puan yalnız gerçek kayıtta tutar")
		dene(r.ozet == s.ozet and r.puan == s.puan, "dünya özeti aynı")
	c.bas.silah = "L" if c.bas.silah != "L" else "Y"
	dene(GununKosusu.izle(ana, GununKosusu.kodla(c.bas, c.adimlar)) == null, "başka silahla kayıt reddedilir")
	dene(GununKosusu.izle(ana, "bozuk".to_utf8_buffer()) == null, "bozuk kayıt reddedilir")
	print("KOSU %d hata=%d" % [say, hata])
	get_tree().quit(1 if hata else 0)
