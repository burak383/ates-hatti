extends Node
## Koşum örnekleri testler/mobil.ps1 içinde. Gerçek ana sahneyle çalışır.
var hata := 0
var say := 0
var ekran: Ekran

func _ready() -> void:
	call_deferred("_denetle")

func dene(ok: bool, ad: String) -> void:
	say += 1
	if not ok:
		hata += 1
		print("BASARISIZ ", ad)

func _denetle() -> void:
	if not Kayit.yazma_kapali() or not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	Sprites.eksik_say = true
	ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	for i in 100:
		await get_tree().physics_frame
	var pad := ekran.dokunmatik
	var oyun = ekran.vp.get_child(0)
	var p = oyun.dunya.oyuncular[0]
	var g: Girdi = oyun.dunya.girdiler[0]
	print("EKRAN ", get_window().size, " alan ", pad._guvenli, " kayıt ", OS.get_user_data_dir().get_file())
	dene(pad._stick_acik(), "oyun modu")
	for mod in 3:
		Ayar.profil_sec(mod)
		pad._yerlestir()
		dene(Ayar.profil_uyuyor() and Ayar.hedefleme==mod and Ayar.oto_kos==(mod==1) and Ayar.hedef_ates==(mod==2),"profil %d"%mod)
		pad._bas(9,pad._kontrol.ates[0])
		dene(Input.is_action_pressed("right")==Ayar.oto_kos,"ateşte koş %d"%mod)
		pad._birak(9)
		dene(not Input.is_action_pressed("right"),"koşmayı bırak %d"%mod)
	Ayar.profil_sec(1)
	Ayar.oto_kos = false
	Ayar.yari_cap = [80,100,100]
	pad._yerlestir()
	dene(absf(pad._kontrol.ates[1]/pad._u-1.088)<0.01,"bağımsız ateş çapı")
	Ayar.yari_cap = [100,100,100]
	for boy in [60, 130, 100]:
		Ayar.dokunmatik_boyut = boy
		pad._yerlestir()
		var daireler := [ [pad._dinlenme_merkezi(), pad._stick_r] ]
		for id in pad._gorunen():
			var c: Array = pad._kontrol[id]
			var r: float = c[1]
			var konum: Vector2 = c[0]
			dene(pad._guvenli.encloses(Rect2(konum - Vector2.ONE * r, Vector2.ONE * 2.0 * r)), "alan %s, %s" % [boy,id])
			for d in daireler:
				dene(konum.distance_to(d[0]) >= r + float(d[1]), "çakışma %s, %s" % [boy,id])
			daireler.append(c)
		dene(Dokunmatik.serit.y - Dokunmatik.serit.x >= 90, "telsiz genişliği")
	var m := pad._dinlenme_merkezi()
	var v := Vector2.RIGHT * pad._stick_r
	var ates: Vector2 = pad._kontrol.ates[0]
	var zipla: Vector2 = pad._kontrol.zipla[0]
	var atil: Vector2 = pad._kontrol.atil[0]
	Ayar.sabit_kol = true
	pad._bas(0, m + v * 1.3)
	dene(Dokunmatik.bitler == Girdi.SAG, "sabit kolda dışarıdan ilk dokunuş hemen yön verir")
	pad._birak(0)
	Ayar.sabit_kol = false
	pad._bas(0, m - v * 0.70)
	dene(Dokunmatik.bitler == Girdi.SOL, "sol oka anında tepki")
	pad._surukle(0, m - v * 0.31)
	dene(Dokunmatik.bitler == Girdi.SAG, "sol oktan sağa kısa sürükleme")
	pad._birak(0)
	pad._bas(0, m)
	pad._surukle(0, m + v * 0.08)
	dene(Dokunmatik.bitler == 0, "küçük sapma")
	pad._surukle(0, m + v * 0.21)
	dene(Dokunmatik.bitler == Girdi.SAG, "orta hassasiyet")
	pad._surukle(0, m + v * 0.13)
	dene(Dokunmatik.bitler == Girdi.SAG, "sınırda titreme engeli")
	pad._bas(1, ates)
	pad._surukle(1, zipla)
	dene(Dokunmatik.bitler == Girdi.SAG | Girdi.ATES | Girdi.ZIPLA, "sağ+ateş+zıpla")
	pad._surukle(1, atil)
	dene(Dokunmatik.bitler == Girdi.SAG | Girdi.ATES | Girdi.ATIL, "sağ+ateş+atıl")
	g.yakala()
	pad._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	g.guncelle()
	dene(Dokunmatik.bitler == 0 and g.simdi == 0, "odaktan çıkınca bırak")
	pad._bas(2, zipla)
	pad._birak(2, true)
	g.guncelle()
	dene(not g.basili(Girdi.ZIPLA), "iptal edilmiş temas")
	pad._bas(2, zipla)
	pad._birak(2)
	g.guncelle()
	dene(g.yeni_basildi(Girdi.ZIPLA), "kare arası dokunuş")
	g.guncelle()
	dene(not g.basili(Girdi.ZIPLA), "bir kez algıla")
	Ayar.sabit_kol = true
	Ayar.kaydir_ates = false
	pad._bas(0, m - v * 0.7)
	pad._bas(1, ates)
	pad._surukle(1, zipla)
	dene(Dokunmatik.bitler == Girdi.SOL | Girdi.ATES, "sabit kol, kaydırma kapalı")
	pad._hepsini_birak()
	Ayar.sabit_kol = false
	Ayar.kaydir_ates = true
	pad._bas(1,ates)
	pad._surukle(1,ates+Vector2.LEFT*pad._kontrol.ates[1]*0.55)
	dene(g.hedef.x < -0.95, "bağımsız nişan")
	pad._surukle(1,zipla)
	dene(g.hedef.x < -0.95 and Input.is_action_pressed("jump"),"zıplarken nişanı koru")
	pad._surukle(1,ates)
	dene(g.hedef==Vector2.ZERO,"ateşe dönüş")
	pad._surukle(1,ates+Vector2.LEFT*pad._kontrol.ates[1]*0.55)
	pad._surukle(1,ates+Vector2.LEFT*pad._kontrol.ates[1]*0.25)
	dene(g.hedef.x < -0.95,"parmak titremesinde yönü tut")
	pad._surukle(1,ates+Vector2.LEFT*pad._kontrol.ates[1]*0.10)
	dene(g.hedef==Vector2.ZERO,"merkeze dönünce bırak")
	pad._birak(1)
	dene(g.hedef == Vector2.ZERO, "nişanı bırak")
	Ayar.oto_kos = true
	pad._bas(0,m)
	pad._bas(1,ates)
	pad._birak(0,true)
	dene(not Input.is_action_pressed("right"),"iptalde otomatik koşma")
	pad._birak(1)
	Ayar.oto_kos = false
	dene(is_equal_approx(Oyuncu.kosu_hizi(), 88.0) and Oyuncu.hava_hizi()==82.0, "seri")
	Ayar.seri_kosu = false
	dene(is_equal_approx(Oyuncu.kosu_hizi(), 60.0), "klasik")
	Ayar.seri_kosu = true
	_isabet(pad)
	var x: float = p.global_position.x
	var kareler := {}
	var pozlar := {}
	var ayrik := 0
	var hd_kare := {}
	var kayip := 0
	var havada := false
	var atildi := false
	pad._bas(0, m + v * 0.65)
	for i in 116:
		match i:
			30: pad._bas(1, ates)
			44: pad._surukle(1, zipla)
			57: pad._surukle(1, atil)
			69: pad._birak(1)
			87: pad._surukle(0, m - v * 0.75)
		await get_tree().physics_frame
		kareler[p.gorunum.son_anahtar] = true
		if p.gorunum.alt_govde.visible:
			ayrik += 1
			var a: Sprite2D = p.gorunum.alt_govde
			var u: Sprite2D = p.gorunum.sprite
			if a.texture != u.texture or u.region_rect.end.y != a.region_rect.position.y or a.region_rect.end.y != a.texture.get_height():
				kayip += 1
		if p.gorunum.hd and p.gorunum.hd.visible:
			var fig:Sprite2D=p.gorunum.hd
			if fig.texture==null or not Rect2(Vector2.ZERO,fig.texture.get_size()).encloses(fig.region_rect) or fig.modulate.a<.9:
				kayip+=1
			hd_kare[fig.region_rect]=true
		elif not p.gorunum.sprite.visible or p.gorunum.sprite.texture == null:
			kayip += 1
		if p.dm.ad == "atil":
			atildi = true
			pozlar[p.gorunum.son_anahtar] = true
		if not p.is_on_floor() and p.zipliyor:
			havada = true
	pad._birak(0)
	dene(p.global_position.x > x + 30.0, "konum değişti")
	dene(pozlar.size() == 5, "beş atılma pozu")
	dene(havada and atildi and p.sola, "zıplama, atılma ve dönüş")
	dene(hd_kare.size()>=6,"HD atlasında altı farklı görünür poz")
	dene(kareler.size() >= 6 and kayip == 0 and Sprites.eksik.is_empty(), "görünür animasyon")
	if OS.get_cmdline_user_args().has("kizil"):
		dene(pozlar.keys().all(func(k): return k.begins_with("km_atil_")), "özgün Kızıl atılma kareleri")
		for i in 4:
			dene(Sprites.has("km_tirman_%d" % i), "Kızıl tırmanma karesi %s" % i)
	oyun.dunya.duraklat(true)
	await get_tree().physics_frame
	for id in ["ac", "sol"]:
		_panel_tikla(pad,id)
	dene(pad._duzen and pad._solak() and pad._dinlenme_merkezi().x > pad._guvenli.get_center().x, "solak")
	for id in ["ates","zipla","atil"]:
		var bas: Vector2 = pad._kontrol[id][0]
		var kay := Vector2(-0.24 if id=="ates" else 0.40, -0.25 if id!="zipla" else -0.12)*pad._u
		pad._bas(1,bas)
		pad._surukle(1,bas+kay)
		pad._birak(1)
		dene((bas+kay).distance_to(pad._kontrol[id][0])<0.1, "taşı "+id)
	var son: Vector2 = pad._kontrol.ates[0]
	pad._bas(2,son)
	pad._surukle(2,pad._kontrol.atil[0])
	dene(son.is_equal_approx(pad._kontrol.ates[0]), "çakışma engeli")
	pad._surukle(2,Vector2.ZERO)
	pad._birak(2)
	dene(son.is_equal_approx(pad._kontrol.ates[0]), "alan dışı")
	_panel_tikla(pad,"dene")
	pad._bas(0,pad._dinlenme_merkezi()+v*0.7)
	pad._bas(1,son)
	pad._surukle(1,pad._kontrol.zipla[0])
	dene(pad._prova_ates and pad._dokunus[1].id=="zipla" and pad._kol_yonu == Girdi.SAG and Dokunmatik.bitler == 0 and not Input.is_action_pressed("fire"), "oyuna sızmayan prova")
	_panel_tikla(pad,"kaydet")
	pad._yerlestir()
	dene(not pad._duzen and Ayar.solak and Ayar.dugme_yerleri.size()==3 and son.is_equal_approx(pad._kontrol.ates[0]), "kaydedilen düzen")
	dene(Dokunmatik.serit.y-Dokunmatik.serit.x>=90, "solak telsiz")
	for id in ["ac","sifir","iptal"]:
		_panel_tikla(pad,id)
	dene(son.is_equal_approx(pad._kontrol.ates[0]), "iptal geri aldı")
	oyun.dunya.duraklat(false)
	pad._bas(2,son)
	pad._bas(3,pad._dinlenme_merkezi()-v*0.72)
	dene(Dokunmatik.bitler == (Girdi.ATES|Girdi.SOL), "sol elle ateş ve sağ elle sol yön")
	pad._hepsini_birak()
	oyun.dunya.duraklat(true)
	for id in ["ac","sifir","sol","kaydet"]:
		_panel_tikla(pad,id)
	dene(not Ayar.solak and Ayar.dugme_yerleri.is_empty() and ates.is_equal_approx(pad._kontrol.ates[0]), "varsayılan")
	oyun.dunya.duraklat(false)
	print("ANIMASYON ", kareler.keys(), " görünmeyen ", kayip, " eksik ", Sprites.eksik)
	if OS.get_cmdline_user_args().has("--kredi-denet"):
		var bakiye := Ayar.kredi
		Satin._tuketim("kredi_500", "yerel-test")
		dene(Ayar.kredi == bakiye and not "yerel-test" in Ayar.kredi_islemleri, "yazma engelinde iade")
		var once := Satin.acik
		dene(not Satin._sahip("tam_surum", not once) and Satin.acik == once, "kalıcı üründe yazma engeli")
		Satin._sahte = true
		Satin._tuketim("kredi_500","  ")
		dene(Ayar.kredi==bakiye,"boş işlem kimliği reddedildi")
		Satin._tuketim("kredi_500", "yerel-test")
		Satin._tuketim("kredi_500", "yerel-test")
		dene(Ayar.kredi == bakiye + 500, "tekrarlanan kimlik tek teslimat")
	print("MOBIL ", say - hata, "/", say, " hata=", hata)
	get_tree().quit(1 if hata else 0)


## 12.37: parmak hatası dağılımıyla 3000 dokunuş. Hata: basılan düğme istenen değil ya da hiç düğme yok.
func _isabet(pad: Dokunmatik) -> void:
	var ates: Array = pad._kontrol.ates
	var dis: Vector2 = ates[0] + Vector2(ates[1] + pad._u * 0.45, 0)
	dene(pad._hangi(dis, false) == "" and pad._hangi(dis, true) == "ates", "yakına düşen parmak")
	dene(pad._hangi(pad._dinlenme_merkezi() + Vector2(pad._stick_r * 1.1, 0), true) == "", "yön kolunun yanı düğme değil")
	pad._kayma.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1237
	var hata_ := [0, 0]
	for i in 3000:
		var id: String = Dokunmatik.EYLEMLER[i % 3]
		var c: Array = pad._kontrol[id]
		# baş parmak hep aynı yöne (alta ve içe) biraz kaçık basar
		var nokta: Vector2 = c[0] + Vector2(rng.randfn(-0.30, 0.42), rng.randfn(0.25, 0.42)) * pad._u
		if pad._guvenli.has_point(nokta):
			hata_[1] += int(pad._hangi(nokta, true) != id)
			var eski := ""
			var en := INF
			for k in Dokunmatik.EYLEMLER:
				var d: float = nokta.distance_to(pad._kontrol[k][0])
				if d <= pad._kontrol[k][1] * 1.2 and d < en:
					en = d
					eski = k
			hata_[0] += int(eski != id)
	print("DOKUNUS HATASI binde eski ", hata_[0] / 3.0, " yeni ", hata_[1] / 3.0)
	dene(hata_[1] < hata_[0] * 0.5 and hata_[1] < 30, "kaçan dokunuş binde 10'un altında")
	pad._dpi = 264      # tablet: 1024x768 pencere 98 x 74 mm
	pad._yerlestir()
	dene(pad._u <= 8.5 * 264 / 25.4 + 0.1, "tablette düğme sınırı")
	pad._dpi = 0
	pad._yerlestir()


func _panel_tikla(pad: Dokunmatik, id: String) -> void:
	pad._bas(8,pad._panel()[id].get_center())
	pad._birak(8)
