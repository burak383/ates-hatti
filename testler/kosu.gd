## RASTGELE KOŞU odaları: her kesit düz ve aynalı kurulur; zemini, çıkışı ve baştan sona yolu (botun A* haritası, oyuncunun
## aynı fizikteki kopyasıyla) sınanır. Patron odalarında arena düzlüğü ve patronun türü. `-- --kesit 12` yalnız birini sınar.
extends Node

var say := 0
var hata := 0
var args := {}
var carry := {}
var bot = null


func dene(ok: bool, ne: String) -> void:
	say += 1
	if not ok:
		hata += 1
		print("HATA ", ne)


func _iki_oyuncu() -> bool:
	return false


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var veri := KosuKesit.veri()
	dene(veri.oda.size() >= 40, "en az 40 kesit")
	var temalar := {}
	for k in veri.oda:
		temalar[KosuKesit.bolum(k).tema] = true
	dene(temalar.size() == 20, "tema sayısı %d" % temalar.size())
	var a := OS.get_cmdline_user_args()
	var tek := int(a[a.find("--kesit") + 1]) if a.has("--kesit") else -1
	var baskin := 0
	for ad in ["oda", "ara", "buyuk"]:
		for i in veri[ad].size():
			if tek >= 0 and (i != tek or ad != "oda"):
				continue
			for ayna in ([false, true] if ad == "oda" and not veri[ad][i].has("tek") else [false]):
				baskin += int(await _sina(ad, i, ayna))
	var ciftler := 0
	for i in veri.oda.size():
		for j in range(i + 1, veri.oda.size()):
			if veri.oda[i].b == veri.oda[j].b and tek in [-1, i]:
				var k := KosuKesit.birles(veri.oda[i], veri.oda[j])
				ciftler += 1
				await _sina("oda", i, ciftler % 2 == 0 and not veri.oda[i].has("tek") and not veri.oda[j].has("tek"), k)
	if tek < 0:
		dene(ciftler >= 90, "çift oda %d" % ciftler)
		dene(baskin >= 40, "baskına uygun oda %d" % baskin)
		_kosular()
	print("KOSU %d hata=%d" % [say, hata])
	get_tree().quit(1 if hata else 0)


func _sina(ad: String, i: int, ayna: bool, cift := {}) -> bool:
	var k: Dictionary = KosuKesit.liste(ad)[i] if cift.is_empty() else cift
	var kim := "%s%d bölüm=%d %s%s" % [ad, i, k.b, str(k.c), " ayna" if ayna else ""]
	var kosu := Kosu.new()
	kosu.ana = self
	kosu.tohum = 5000 + i
	kosu.oda = {"oda": 6, "ara": 4, "buyuk": 10}[ad]
	kosu.plan = {"tur": "normal" if ad == "oda" else ad, "liste": ad, "i": i, "kesit": k, "ayna": ayna}
	var d := Dunya.new()
	d.bolum_no = int(k.b)
	var sahne := kosu.sahne()
	kosu.hazirla(d)
	d.kur(sahne, false, [func(): return 0])
	add_child(d)
	d.dusmansiz = true
	for f in 3:
		await get_tree().physics_frame
	var bas: float = d.fizik.zemin_y(72.0, 0.0)
	dene(bas < INF and d.fizik.kod_px(Vector2(72, bas + 2)) in [1, 2, 3], kim + ": giriş zemini")
	var patronlar: Array = d._yerler.filter(func(y): return y.tur.begins_with("boss_") or y.tur.begins_with("ara_"))
	if ad == "oda":
		dene(patronlar.is_empty(), kim + ": düz odada patron")
	else:
		dene(patronlar.size() == 1 and patronlar[0].tur.begins_with("ara_" if ad == "ara" else "boss_"), kim + ": patron " + str(patronlar))
		var x: float = patronlar[0].pos.x
		var duz := 0
		for s in range(-19, 7):
			duz += int(d.fizik.zemin_y(x + s * 16.0, patronlar[0].pos.y - 40.0) < d.level_size.y)
		dene(duz >= 20, kim + ": arena düzlüğü %d" % duz)
	if ad != "buyuk":
		dene(d.end_x > 0.0 and is_equal_approx(d.end_x, d.level_size.x - 96.0), kim + ": çıkış")
		var c: float = d.fizik.zemin_y(d.end_x + 14.0, 0.0)
		dene(c < d.level_size.y and is_equal_approx(c, d.fizik.zemin_y(d.end_x - 60.0, 0.0)), kim + ": kapının zemini")
		var h := YolHaritasi.new(d)
		h.hedef_x = d.end_x
		var yol := h.yol(h.dugum(72.0, bas))
		dene(not yol.is_empty(), kim + ": YOL BULUNAMADI")
	d.queue_free()
	kosu.free()
	await get_tree().process_frame
	Ayar.oda_deger = {}
	return ad == "oda" and KosuKesit.arena(KosuKesit.satirlar(k, ayna).z) >= 0


## Üretimin kuralları: aynı tohum aynı koşu, kesit yinelenmez, patron odaları yerinde, kapılar farklı.
func _kosular() -> void:
	var ozetler := {}
	for t in [1, 2, 3, 77, 123456]:
		var iki := []
		for tekrar in 2:
			var kosu := Kosu.new()
			kosu.ana = self
			kosu.tohum = t
			kosu.plan = kosu._plan("normal", kosu._rng(1))
			var iz := []
			for oda in range(1, Kosu.ODA_SAYISI + 1):
				kosu.oda = oda
				if oda > 1:
					var l := kosu.kapilar()
					dene(l[0].tur != l[1].tur or Kosu.OZEL.has(oda) and l[0].i != l[1].i, "tohum %d oda %d: kapılar aynı" % [t, oda])
					kosu.plan = l[t % 2]
				var kimlik := "%s%d" % [kosu.plan.liste, kosu.plan.i]
				dene(not kimlik in kosu._kullanilan, "tohum %d oda %d: kesit yinelendi" % [t, oda])
				dene(kosu.plan.liste == Kosu.OZEL.get(oda, "oda"), "tohum %d oda %d: türü" % [t, oda])
				kosu._kullanilan.append(kimlik)
				kosu._bolumler = (kosu._bolumler + [int(kosu.plan.kesit.b)]).slice(-3)
				var kart := KosuGucler.oner(kosu.guc.al[0], kosu._rng(11), 3 if Kosu.OZEL.has(oda) else 0)
				dene(kart.size() == 3 and kart[0] != kart[1] and kart[1] != kart[2] and kart[0] != kart[2], "üç farklı kart")
				kosu._guc_al(1, kart[t % 3], kosu._rng(12))
				iz.append([kosu.plan.tur, kimlik, kosu.plan.ayna, kart])
			iki.append(str(iz))
			kosu.free()
		dene(iki[0] == iki[1], "tohum %d: tekrar farklı" % t)
		ozetler[iki[0]] = true
	dene(ozetler.size() == 5, "tohumlar farklı koşu vermeli")
