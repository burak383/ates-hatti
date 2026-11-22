## v5.36: İskeletli patronlarda vuruş kutuları <-> görünür çizim denetimi.
## Her patron için (iskelet.json olanlar): bekleme, yürüme, her saldırı / hazırlık pozu ve
## isabet anında çizimin GÖRÜNÜR (alfa) sınır kutusunu, bükülmüş piksellerden hesaplar;
## gövde kutusuyla ve parça / saldırı kutularıyla karşılaştırır.
##   oran   = gövde kutusu alanı / görünür alan   (hedef 0,70 - 1,10)
##   dis    = gövde kutusunun görünürden taştığı en büyük kenar payı, px (hedef <= 6)
##   ort    = görünürün gövde kutusuyla örtüşen oranı
## Kullanım (Godot penceresiz de olur, Xvfb gerekmez):
##   godot --headless --path . -s araclar/kutu_denetim.gd -- [--kutu-sabit] [--ayrinti] [--sadece ad1,ad2] [--cikti dosya]
## --kutu-sabit: eski davranış (kutular kemiklerle gitmez) -> "önce" tablosu.
extends SceneTree

const BETIKLER := "res://oyun/dusman/patron/"
const SINIR_ORAN_ALT := 0.70
const SINIR_ORAN_UST := 1.10
const SINIR_DIS := 6.0

var _ayrinti := false
var _satirlar: PackedStringArray = []
var _ozet: PackedStringArray = []
var _gecen := 0
var _toplam := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_ayrinti = "--ayrinti" in a
	var sadece: PackedStringArray = []
	var cikti := ""
	for i in a.size():
		if a[i] == "--sadece" and i + 1 < a.size():
			sadece = a[i + 1].split(",")
		if a[i] == "--cikti" and i + 1 < a.size():
			cikti = a[i + 1]
	var ev := Node2D.new()
	root.add_child(ev)
	var dosyalar: Array = []
	for f in DirAccess.get_files_at(BETIKLER):
		if not f.ends_with(".gd"):
			continue
		var kaynak := FileAccess.get_file_as_string(BETIKLER + f)
		if kaynak.contains("IskeletSerit.olustur"):
			dosyalar.append(f)
	dosyalar.sort()
	_satirlar.append("kutu_takip=%s" % str(IskeletSerit.kutu_takip))
	_satirlar.append("%-22s %-12s %-22s %-22s %6s %5s %5s %s" % ["patron", "poz", "gorunur(x,y,g,y)", "govde(x,y,g,y)", "oran", "dis", "ort", "durum"])
	for f in dosyalar:
		var ad: String = f.get_basename()
		if not sadece.is_empty() and not (ad in sadece or ad.trim_prefix("ara_").trim_prefix("boss_") in sadece):
			continue
		_patron_denetle(ev, ad)
	_satirlar.append("")
	_satirlar.append_array(_ozet)
	_satirlar.append("TOPLAM: %d poz, %d gecti (%%%d)" % [_toplam, _gecen, roundi(100.0 * _gecen / maxf(_toplam, 1))])
	var metin := "\n".join(_satirlar)
	print(metin)
	if cikti != "":
		var fa := FileAccess.open(cikti, FileAccess.WRITE)
		fa.store_string(metin + "\n")
	quit()


func _patron_denetle(ev: Node2D, ad: String) -> void:
	var sc: GDScript = load(BETIKLER + ad + ".gd")
	var p = sc.new()
	p._kur()
	var s0: Serit = p.serit
	if not p.kare_kutu.is_empty():
		_kare_denetle(p, ad)
		p.free()
		return
	if not (s0 is IskeletSerit):
		_satirlar.append("%-22s IskeletSerit degil (atlandi)" % ad)
		return
	var kare: int = s0.kare
	var kat: float = s0.kat
	var capa: Vector2 = s0.capa
	var klasor: String = s0.klasor
	var s := IskeletSerit.new(klasor, kare, kat, capa)
	s.sola = false
	ev.add_child(s)
	s.goster("Idle", 0)
	var veri: Dictionary = IskeletSerit._json_oku(klasor)
	var tex := Serit.doku(klasor, str(veri.get("kare_ad", "Idle")))
	var img: Image = tex.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var ki := int(veri.get("kare_i", 0))
	var h := mini(img.get_height(), kare)
	var parca := img.get_region(Rect2i(ki * kare, 0, kare, h))
	var adim := maxi(2, kare / 64)
	var noktalar := PackedVector2Array()
	for y in range(0, h, adim):
		for x in range(0, kare, adim):
			if parca.get_pixel(x, y).a >= 0.4:
				noktalar.append(Vector2(x + 0.5, y + 0.5))
	# --- kutular (ayağa göre, sağa bakan)
	var govde: Rect2 = p.gorunur_kutu if p.gorunur_kutu.has_area() else p.govde
	var ekler := {}      # ad -> Rect2 (ayağa göre)
	var noktalar_ek := {} # ad -> Vector2 (ayağa göre)
	if p.get("kutu") is Dictionary:
		for pp in p.kutu:
			ekler["parca:" + pp.ad] = _kare_ayak(p.kutu[pp], capa, kat)
		for pp in p.namlu:
			noktalar_ek["namlu:" + pp.ad] = (p.namlu[pp] - capa) * kat
	var sabitler := sc.get_script_constant_map()
	for k in sabitler:
		var v = sabitler[k]
		if k in ["TUFEK", "TOP_SERIT", "CEK_SERIT"] and v is Rect2:
			ekler["parca:" + k] = _kare_ayak(v, capa, kat)
		elif k in ["KALKAN", "TOP_KUTU", "CEKIRDEK", "PUNCH", "SWEEP"] and v is Rect2:
			ekler[("saldiri:" if k in ["PUNCH", "SWEEP"] else "parca:") + k] = v
		elif k in ["HAND"] and v is Vector2:
			noktalar_ek["el"] = v
		elif k == "NAMLU" and v is Vector2:
			noktalar_ek["namlu"] = (v - capa) * kat
	# TOP_SERIT / CEK_SERIT muhafizda TOP_KUTU / CEKIRDEK ile aynı yer: tekrarı at
	if ekler.has("parca:TOP_KUTU"):
		ekler.erase("parca:TOP_SERIT")
	if ekler.has("parca:CEKIRDEK"):
		ekler.erase("parca:CEK_SERIT")
	# --- pozlar
	var pozlar: Array = []   # [ad, serit_adi, sure, hiz, isabet]
	pozlar.append(["bekle0", "Idle", 0.0, 0.0, false])
	pozlar.append(["bekle1", "Idle", 0.9, 0.0, false])
	var hareket: Dictionary = veri.get("hareket", {})
	if hareket.has("yuru"):
		pozlar.append(["yuru", "Walk", 0.6, 70.0, false])
	var adlar: Array = hareket.keys()
	adlar.sort()
	for k in adlar:
		var sk := str(k)
		if sk == "saldiri" or sk.begins_with("saldiri"):
			pozlar.append([sk, "Attack" + sk.trim_prefix("saldiri"), 0.26, 0.0, false])
		elif sk == "hazirla" or sk.begins_with("hazirla"):
			pozlar.append([sk, "Prepare" + sk.trim_prefix("hazirla"), 0.5, 0.0, false])
		elif sk == "nisan":
			pozlar.append([sk, "Aim", 0.5, 0.0, false])
		elif sk == "yuru2":
			pozlar.append([sk, "WalkAttack", 0.6, 70.0, false])
	if hareket.has("isabet"):
		pozlar.append(["isabet", "Idle", 0.06, 0.0, true])
	var kotu := 0
	var en_kotu_oran := 1.0
	var oner := Rect2()
	var en_kotu_dis := 0.0
	for pz in pozlar:
		_poz_sifirla(s)
		s.goster(pz[1], 0)
		if pz[4]:
			s.set("_isabet_v", float(veri.get("isabet_itis", 30.0)))
		if pz[3] > 0.0:
			s.set("_hiz", pz[3])
		var n := int(pz[2] * 60.0)
		for i in n:
			s.call("_process", 1.0 / 60.0)
		s.set("_skin_kirli", true)
		# görünür sınır kutusu (bükülmüş pikseller)
		var mn := Vector2(INF, INF)
		var mx := Vector2(-INF, -INF)
		var bk: Array = []
		for q in noktalar:
			var d := s.yuzey_ham(q)
			bk.append(d)
			mn = mn.min(d)
			mx = mx.max(d)
		var gor := Rect2((mn - capa) * kat, (mx - mn) * kat)
		var gk := _kayik(s, govde, capa, kat)
		if pz[0] == "bekle0":
			oner = gor.grow(-2.0)
		var oran := gk.get_area() / maxf(gor.get_area(), 1.0)
		var dis := maxf(0.0, maxf(maxf(gor.position.x - gk.position.x, gor.position.y - gk.position.y),
				maxf(gk.end.x - gor.end.x, gk.end.y - gor.end.y)))
		var kesisim := gor.intersection(gk).get_area() / maxf(gor.get_area(), 1.0)
		var gecti := oran >= SINIR_ORAN_ALT and oran <= SINIR_ORAN_UST and dis <= SINIR_DIS
		_toplam += 1
		if gecti:
			_gecen += 1
		else:
			kotu += 1
		if absf(oran - 1.0) > absf(en_kotu_oran - 1.0):
			en_kotu_oran = oran
		en_kotu_dis = maxf(en_kotu_dis, dis)
		_satirlar.append("%-22s %-12s %-22s %-22s %6.2f %5.1f %5.2f %s" % [ad, pz[0], _r(gor), _r(gk), oran, dis, kesisim, "tamam" if gecti else "SORUN"])
		if _ayrinti or pz[0] in ["bekle0", "yuru"] or pz[0].begins_with("saldiri"):
			# parça / saldırı kutuları: kayık yer, dolu oranı, en yakın görünür piksele uzaklık
			for k in ekler:
				var r: Rect2 = _kayik(s, ekler[k], capa, kat)
				var dolu := 0
				var adim_alan := float(adim * adim) * kat * kat
				for d in bk:
					var f: Vector2 = (d - capa) * kat
					if r.has_point(f):
						dolu += 1
				var dolu_oran := minf(1.0, dolu * adim_alan / maxf(r.get_area(), 1.0))
				_satirlar.append("    %-22s %-10s kutu=%s dolu=%%%d" % [k, pz[0], _r(r), roundi(dolu_oran * 100.0)])
			for k in noktalar_ek:
				var nk: Vector2 = noktalar_ek[k]
				var np := _nokta_kayik(s, nk, capa, kat)
				var en := INF
				for d in bk:
					en = minf(en, ((d - capa) * kat).distance_to(np))
				_satirlar.append("    %-22s %-10s nokta=(%.0f,%.0f) gorunur_uzaklik=%.1f px" % [k, pz[0], np.x, np.y, en])
	var bd := _baskin_kemik_ozeti(s, govde, capa, kat, ekler)
	_ozet.append("%-22s govde=%s kotu_poz=%d/%d en_kotu_oran=%.2f en_kotu_dis=%.1f kemik[%s] ONER=%s" % [ad, _r(govde), kotu, pozlar.size(), en_kotu_oran, en_kotu_dis, bd, _r(oner)])
	s.queue_free()
	p.free()


## v5.42: kare animasyonlu patron: kutular.json'daki her karenin gövde kutusunu ŞERİT PNG'sinin
## görünür (alfa) sınırıyla karşılaştırır (oran / dış pay / örtüşme), saldırı kutusunun doluluğunu ve
## eski sabit gövde kutusunun (gorunur_kutu) karelerle örtüşmesini bildirir.
func _kare_denetle(p, ad: String) -> void:
	var s0: Serit = p.serit
	var kare: int = s0.kare
	var capa: Vector2 = s0.capa
	var kotu := 0
	var n := 0
	var en_kotu := 1.0
	var sabit: Rect2 = p.gorunur_kutu if p.gorunur_kutu.has_area() else p.govde
	var sabit_ort := 0.0
	var sabit_n := 0
	for anim in p.kare_kutu:
		var tex := Serit.doku(s0.klasor, anim)
		if tex == null:
			_satirlar.append("%-22s %-12s SERIT YOK" % [ad, anim])
			kotu += 1
			continue
		var img: Image = tex.get_image()
		if img.is_compressed():
			img.decompress()
		var liste: Array = p.kare_kutu[anim]
		for i in liste.size():
			var mn := Vector2(INF, INF)
			var mx := Vector2(-INF, -INF)
			var dolu: Array = []
			for y in kare:
				for x in kare:
					if img.get_pixel(i * kare + x, y).a > 0.5:
						var v := Vector2(x - capa.x, y - capa.y)
						mn = mn.min(v)
						mx = mx.max(v + Vector2.ONE)
						dolu.append(v)
			var gor := Rect2(mn, mx - mn)
			var gv = liste[i]["g"]
			var gk := Rect2(gv[0], gv[1], gv[2], gv[3])
			var oran := gk.get_area() / maxf(gor.get_area(), 1.0)
			var kes := gor.intersection(gk).get_area() / maxf(gor.get_area(), 1.0)
			var dis := maxf(0.0, maxf(maxf(gor.position.x - gk.position.x, gor.position.y - gk.position.y),
					maxf(gk.end.x - gor.end.x, gk.end.y - gor.end.y)))
			var gecti := oran >= SINIR_ORAN_ALT and oran <= SINIR_ORAN_UST and dis <= SINIR_DIS
			n += 1
			if not gecti:
				kotu += 1
			if absf(oran - 1.0) > absf(en_kotu - 1.0):
				en_kotu = oran
			var ek := ""
			var sv = liste[i]["s"]
			if sv != null:
				var sk := Rect2(sv[0], sv[1], sv[2], sv[3])
				var c := 0
				for d in dolu:
					if sk.has_point(d):
						c += 1
				ek = " saldiri=%s dolu=%%%d" % [_r(sk), roundi(100.0 * c / maxf(sk.get_area(), 1.0))]
			if anim in ["Idle", "Walk"]:
				sabit_ort += gor.intersection(sabit).get_area() / maxf(gor.get_area(), 1.0)
				sabit_n += 1
			if _ayrinti or not gecti or sv != null:
				_satirlar.append("%-22s %-10s %d gorunur=%s kutu=%s oran=%.2f dis=%.1f ort=%.2f %s%s" % [ad, anim, i, _r(gor), _r(gk), oran, dis, kes, "tamam" if gecti else "SORUN", ek])
	_toplam += n
	_gecen += n - kotu
	_ozet.append("%-22s KARE TABANLI: %d kare, kotu=%d en_kotu_oran=%.2f; sabit gorunur_kutu %s bekle/yuru ortusme ort=%.2f" % [ad, n, kotu, en_kotu, _r(sabit), sabit_ort / maxf(sabit_n, 1)])


func _poz_sifirla(s: IskeletSerit) -> void:
	for k in ["_t", "_adim", "_hiz", "_w_yuru", "_w_hava", "_w_olum", "_w_hazir", "_w_yuru2", "_sald_tut", "_isabet_h", "_isabet_v", "_olum_t"]:
		s.set(k, 0.0)
	s.set("_sald_t", 99.0)
	s.set("_durum", "Idle")
	s.set("_sald_poz", "saldiri")
	s.set("_haz_poz", "hazirla")
	s.set("_yuru_sald", false)


func _kare_ayak(r: Rect2, capa: Vector2, kat: float) -> Rect2:
	return Rect2((r.position - capa) * kat, r.size * kat)


## Ayağa göre (sağa bakan) kutunun merkezi çizimle gidince: PatronTemel.dunya_kutu ile aynı kural.
func _kayik(s: IskeletSerit, r: Rect2, capa: Vector2, kat: float) -> Rect2:
	var a := (s.yuzey_nokta(capa + r.position / kat) - capa) * kat
	var b := (s.yuzey_nokta(capa + r.end / kat) - capa) * kat
	var c := (s.yuzey_nokta(capa + r.get_center() / kat) - capa) * kat
	var boy := (b - a).abs()
	boy = Vector2(clampf(boy.x, r.size.x * 0.6, r.size.x * 1.4), clampf(boy.y, r.size.y * 0.6, r.size.y * 1.4))
	return Rect2(c - boy / 2.0, boy)


func _nokta_kayik(s: IskeletSerit, v: Vector2, capa: Vector2, kat: float) -> Vector2:
	return (s.yuzey_nokta(capa + v / kat) - capa) * kat


func _r(r: Rect2) -> String:
	return "%.0f,%.0f,%.0f,%.0f" % [r.position.x, r.position.y, r.size.x, r.size.y]


func _baskin_kemik_ozeti(s: IskeletSerit, govde: Rect2, capa: Vector2, kat: float, ekler: Dictionary) -> String:
	var parcalar: PackedStringArray = []
	parcalar.append("govde:" + s.baskin_kemik(capa + govde.get_center() / kat))
	for k in ekler:
		parcalar.append(str(k).get_slice(":", 1) + ":" + s.baskin_kemik(capa + (ekler[k] as Rect2).get_center() / kat))
	return " ".join(parcalar)
