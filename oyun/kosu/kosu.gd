## RASTGELE KOŞU: tohumdan üretilen on oda. Her odadan sonra her oyuncu üç güçten birini, sonra iki kapıdan birini seçer;
## 4. ve 7. oda ara patron, 10. oda büyük patrondur. Tek can vardır, ölünce koşu biter.
## Main yalnız `basla` çağırır; odaların sahnesini `sahne`, Dunya ayarını `hazirla`, oda sonunu `oda_bitti` verir.
## Bütün seçimler (oda, tohum) çiftinden türeyen üreteçlerle yapılır: aynı tohum ve aynı kartlar aynı koşudur.
## Test: --kosu TOHUM [--kosu-oda K] [--kosu-guc ad,ad] [--kosu-tur baskin] [--kosu-kesit SIRA: ilk odanın kesidi];
## botla: --test-botu --kosu TOHUM.
class_name Kosu
extends Node

const ODA_SAYISI := 10
const OZEL := {4: "ara", 7: "ara", 10: "buyuk"}
const UZUN := ["normal", "karanlik", "firtina", "sure"]        # ilk odadan sonra iki kesitten kurulur
const AGIRLIK := {"normal": 3.0, "baskin": 2.5, "sure": 2.0, "karanlik": 1.6, "firtina": 1.6, "hazine": 1.2}
const PATRON_CAN := {4: 0.9, 7: 1.3, 10: 1.7}

var ana                        # Main
var tohum := 0
var oda := 1
var guc := KosuGuc.new()
var plan := {}                 # girilecek oda: {tur, liste, i, kesit, ayna}
var sure := 0
var puan := 0
var oldurulen := 0
var gecilen := 0
var _kullanilan := []          # kesitlerin kimlikleri
var _bolumler := []            # son odaların bölümleri (aynı yer arka arkaya gelmesin)


func basla(t := 0) -> void:
	if t <= 0:
		var r := RandomNumberGenerator.new()
		r.randomize()
		t = r.randi_range(100000, 999999)
	tohum = t
	oda = clampi(int(ana.args.get("kosu-oda", 1)), 1, ODA_SAYISI)
	guc = KosuGuc.new()
	sure = 0
	puan = 0
	oldurulen = 0
	gecilen = 0
	_kullanilan.clear()
	_bolumler.clear()
	ana.carry = {}
	ana.resume = {}
	var istenen := Array(str(ana.args.get("kosu-guc", "")).split(",", false))
	for id in istenen.filter(func(g): return KosuGucler.TABLO.has(g)):
		_guc_al(1, id, _rng(90))
	if oda > 1 and istenen.is_empty():             # test: atlanan odaların güçleri
		for i in oda - 1:
			for no in _oyuncu():
				_guc_al(no + 1, KosuGucler.oner(guc.al[no], _rng(100 + i * 2 + no))[0], _rng(120 + i))
	elif istenen.is_empty():
		Ses.song("gecis1")
		await _guc_sec("İLK GÜCÜNÜ SEÇ", 3)
	plan = _plan(ana.args.get("kosu-tur", OZEL.get(oda, "normal")), _rng(1))
	await _odaya_gir()


func _oyuncu() -> int:
	return 2 if ana._iki_oyuncu() else 1


func _rng(ne: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([tohum, oda, ne])
	return r


# --------------------------------------------------------------- oda ----

## Kapının ardındaki oda. Kullanılmış kesit ve son üç odanın yeri yeniden gelmez.
func _plan(tur: String, rng: RandomNumberGenerator, olmasin := -1) -> Dictionary:
	var ad := tur if tur in ["ara", "buyuk"] else "oda"
	var ayna := ad == "oda" and rng.randf() < 0.4
	var l := KosuKesit.liste(ad)
	var aday := []
	for gevsek in 2:
		for i in l.size():
			var b := int(l[i].b)
			if Satin.kilitli(b) or b == olmasin or tur == "firtina" and not KosuKesit.acik_hava(l[i]) \
					or gevsek == 0 and ("%s%d" % [ad, i] in _kullanilan or b in _bolumler) \
					or ayna and l[i].has("tek") or tur == "baskin" and KosuKesit.arena(KosuKesit.satirlar(l[i], ayna).z) < 0:
				continue
			aday.append(i)
		if not aday.is_empty():
			break
	var i: int = int(ana.args["kosu-kesit"]) % l.size() if ana.args.has("kosu-kesit") else aday[rng.randi() % aday.size()]
	ana.args.erase("kosu-kesit")
	var p := {"tur": tur, "liste": ad, "i": i, "j": -1, "kesit": l[i], "ayna": ayna}
	if oda > 1 and tur in UZUN:
		var es := range(l.size()).filter(func(j): return j != i and l[j].b == l[i].b and not "oda%d" % j in _kullanilan and not (ayna and l[j].has("tek")))
		if not es.is_empty():
			p.j = es[rng.randi() % es.size()]
			p.kesit = KosuKesit.birles(l[mini(i, p.j)], l[maxi(i, p.j)])
	return p


## Sıradaki odanın iki kapısı: farklı türler (patron odasında farklı patronlar).
func kapilar() -> Array:
	var rng := _rng(2)
	if OZEL.has(oda):
		var a := _plan(OZEL[oda], rng)
		return [a, _plan(OZEL[oda], rng, int(a.kesit.b))]
	var turler := AGIRLIK.keys()
	var agirlik := PackedFloat32Array(AGIRLIK.values())
	if plan.tur == "hazine":
		agirlik[turler.find("hazine")] = 0.0
	var out := []
	for k in 2:
		var j := rng.rand_weighted(agirlik)
		agirlik[j] = 0.0
		out.append(_plan(turler[j], rng, int(out[0].kesit.b) if k > 0 else -1))
	return out


func _odaya_gir() -> void:
	var b := int(plan.kesit.b)
	_kullanilan.append("%s%d" % [plan.liste, plan.i])
	_kullanilan.append("%s%d" % [plan.liste, plan.j])
	_bolumler = (_bolumler + [b]).slice(-3)
	CizHD.ufuk_hazirla(b)
	for i in ana.levels.size():
		if ana.levels[i].n == b:
			ana.level_i = i
	await ana._karart()
	print("KOSU ODA %d/%d %s bolum=%d kesit=%s%d+%d ayna=%d tohum=%d guc=%s" % [oda, ODA_SAYISI, plan.tur, b, plan.liste, plan.i, plan.j, int(plan.ayna), tohum, str(guc.al)])
	ana._start_level()


## Zorluk derinlikle artar: bu odada Ayar.d'nin verdiği değerler.
func deger_ayarla() -> void:
	var z: Dictionary = Ayar.DEGER[Ayar.zorluk]
	var k := oda - 1
	Ayar.oda_deger = {"dusman_can": z.dusman_can * (1.0 + 0.2 * k), "patron_can": z.patron_can * PATRON_CAN.get(oda, 1.0),
		"zeka": minf(1.0, z.zeka + 0.05 * k), "ates_arasi": z.ates_arasi * (1.0 - 0.02 * k),
		"mermi_hiz": z.mermi_hiz * (1.0 + 0.015 * k) * pow(0.8, maxi(guc.kat(1, "sakin"), guc.kat(2, "sakin"))),
		"cukur_guvenli": true, "silah_kalir": true}


## Main._make_level: odanın sahnesi.
func sahne() -> Node2D:
	deger_ayarla()
	seed(hash([tohum, oda]))
	var patron: String = plan.liste if plan.liste != "oda" else ""
	return KosuKesit.kur(plan.kesit, {"tur": plan.tur, "oda": oda, "ayna": plan.ayna, "patron": patron,
		"ad": "%s %d/%d" % [Dil.cevir("ODA"), oda, ODA_SAYISI], "alt": KosuOda.TUR[plan.tur][0]}, _rng(3))


## Main._yeni_motor: kurulmamış Dunya'ya koşunun durumu verilir.
func hazirla(d: Dunya) -> void:
	var k: Dictionary = plan.kesit
	var z: Array[String] = KosuKesit.satirlar(k, plan.ayna, plan.liste if plan.liste != "oda" else "").z
	var en := maxf(1.0, k.w * 16.0 - 426.0)
	d.gucler = guc
	d.tasinan = ana.carry.duplicate()
	d.tasinan.merge({"lives": 1, "lives2": 1}, true)
	d.meydan = {"id": "kosu", "ad": "", "bas": 0, "hedef": "kosu", "sure": [0, 0, 1 << 24], "tur": plan.tur, "oda": oda,
		"tohum": hash([tohum, oda, 4]), "arena": KosuKesit.arena(z), "sinir": roundi((z[0].length() * 16 / 88.0 * 1.35 + 4.0) * 60.0),
		"ufuk": [minf(1.0, k.c[0] * 16.0 / en), clampf((k.c[1] * 16.0 - 426.0) / en, 0.0, 1.0)]}
	guc.oda_basla(d, hash([tohum, oda, 5]))


## Main._on_finished: oda temizlendi, oyuncular düştü ya da oyuncu menüye döndü.
func oda_bitti(sonuc: String) -> void:
	var d: Dunya = ana.dunya
	sure += d.frame
	puan = d.puan
	oldurulen += d.oldurulen
	print("KOSU ODA SONU %d %s sure=%d vurulma=%d oldurulen=%d kota=%d" % [oda, sonuc, d.frame, d.vurulma, d.oldurulen, d.mevzi.kota])
	if ana.bot:
		ana.denetci.bolum_bitti(d, sonuc)
	if sonuc == "menu":
		_kapat()
		return
	if sonuc != "clear":
		await _ozet(false)
		return
	gecilen = oda
	ana.carry = d.sonraki_icin()
	for o in d.oyuncular:
		var no: int = o.no
		var n := 1 + int(plan.tur in ["ara", "firtina"]) + int(guc.takimi(no, KosuGucler.CELIK))
		guc.kalp[no - 1] = mini(guc.kalp_ust(no), (o.can.kalan if o.canli() else 0) + n)
	var yaris: bool = d.mevzi.odul
	await ana._wait_frames(48)
	if oda == ODA_SAYISI:
		await _ozet(true)
		return
	await _guc_sec("GÜÇ SEÇ", {"ara": 3, "hazine": 3, "karanlik": 1}.get(plan.tur, 0))
	if yaris:
		await _guc_sec("YARIŞ ÖDÜLÜ", 0, 20)
	oda += 1
	await _kapi_sec()
	await _odaya_gir()


# ------------------------------------------------------------- seçim ----

func _ekran(s: CanvasLayer) -> int:
	s.girdi = ana._read_input
	ana._clear_screen()
	if is_instance_valid(ana.dunya):       # gösterge kendi katmanındadır, kartların üstünde kalmasın
		ana.dunya.hud.hide()
		if is_instance_valid(ana._mod_yazi):
			ana._mod_yazi.hide()
	ana.screen = s
	ana.add_child(s)
	ana.perde.ac()
	return await s.secildi


func _guc_sec(baslik: String, ender: int, ne := 10) -> void:
	for no in range(1, _oyuncu() + 1):
		var rng := _rng(ne + no)
		var al: Dictionary = guc.al[no - 1]
		var ids := KosuGucler.oner(al, rng, ender)
		if ids.is_empty():
			continue
		var s := KosuSecim.new()
		s.baslik = baslik
		var parca := PackedStringArray()
		if gecilen > 0:
			parca.append("%s %d/%d" % [Dil.cevir("ODA"), gecilen, ODA_SAYISI])
			parca.append("%s %d/%d" % [Dil.cevir("KALP"), guc.kalp[no - 1], guc.kalp_ust(no)])
		if _oyuncu() > 1:
			parca.append(Dil.cevir("%d. OYUNCU" % no))
		s.alt = "   •   ".join(parca)
		s.fon = 0 if is_instance_valid(ana.dunya) else 1 + tohum % 21
		for id in ids:
			var g: Array = KosuGucler.TABLO[id]
			var k: int = al.get(id, 0)
			var etiket := Dil.cevir(KosuGucler.NADIR[g[2]]) + ("  •  %s %d/%d" % [Dil.cevir("KAT"), k + 1, g[4]] if g[4] > 1 else "")
			s.kartlar.append({"ad": KosuGucler.ad(id), "metin": Dil.cevir(g[1]), "etiket": etiket, "renk": KosuGucler.NADIR_RENK[g[2]],
				"ciz": func(ci, p, boy): KosuGucler.simge(ci, id, p, boy), "takim": g[3], "eski": KosuGucler.kat(al, g[3])})
		if no == 2:
			s.ek_girdi = ana._read_input2
		var i := await _ekran(s)
		_guc_al(no, ids[i], rng)


func _kapi_sec() -> void:
	if ana.args.has("kosu-tur"):
		plan = _plan(OZEL.get(oda, ana.args["kosu-tur"]), _rng(2))
		return
	var l := kapilar()
	var s := KosuSecim.new()
	s.baslik = "KAPINI SEÇ"
	s.alt = "%s %d/%d" % [Dil.cevir("SIRADAKİ ODA"), oda, ODA_SAYISI]
	for p in l:
		var t: Array = KosuOda.TUR[p.tur]
		s.kartlar.append({"ad": Dil.cevir(p.kesit.ad if p.kesit.has("ad") else t[0]), "metin": Dil.cevir(t[1]), "renk": t[2],
			"etiket": Dil.cevir(KosuKesit.bolum(p.kesit).ad), "ciz": func(ci, q, boy): Hamle.goster(ci, t[3], q, boy)})
	plan = l[await _ekran(s)]


func _guc_al(no: int, id: String, rng: RandomNumberGenerator) -> void:
	var al: Dictionary = guc.al[no - 1]
	al[id] = al.get(id, 0) + 1
	if id == "levha":
		guc.kalp[no - 1] += 1
	elif id == "cephane":
		var ek := "" if no == 1 else "2"
		if int(ana.carry.get("weapon" + ek, 0)) == Silahlar.NORMAL:
			ana.carry["weapon" + ek] = rng.randi_range(1, Silahlar.tum().size() - 1)
			ana.carry["seviye" + ek] = 2
		else:
			ana.carry["seviye" + ek] = mini(3, int(ana.carry.get("seviye" + ek, 1)) + 1)


# ---------------------------------------------------------------- son ----

func _ozet(kazandi: bool) -> void:
	print("KOSU BITTI tohum=%d oda=%d gecilen=%d kazandi=%s sure=%d puan=%d dusman=%d" % [tohum, oda, gecilen, str(kazandi), sure, puan, oldurulen])
	if ana.bot:
		Ayar.oda_deger = {}
		ana._bot_bitir()
		return
	await ana._wait_frames(60 if kazandi else 20)
	# iki oda geçilmeden kredi yok: art arda ölerek toplanamasın
	var kredi := Magaza.bolum_kredisi(puan / 3) if gecilen >= 2 else 0
	ana._kredi_ver(kredi)
	var s := KosuOzet.new()
	s.kazandi = kazandi
	s.guc = guc
	s.iki = _oyuncu() > 1
	s.yeni_rekor = en_iyi_mi(kazandi)
	var en: Dictionary = Ayar.kosu_en
	s.satirlar = [["ODA", "%d/%d" % [oda, ODA_SAYISI], Color("ffe6a6")], ["SÜRE", Meydan.sure_yazi(sure), Color.WHITE], ["PUAN", str(puan), Color.WHITE],
		["DÜŞMAN", str(oldurulen), Color.WHITE], ["KREDİ", "+%d" % kredi, Color("8fe0ff")],
		["EN İYİ", "%d/%d • %d" % [en.get("oda", oda), ODA_SAYISI, en.get("puan", puan)], Color("ffb43c")], ["TOHUM", str(tohum), Color("9fb0cc")]]
	if await _ekran(s) == 0:
		ana.args.erase("kosu-oda")
		await ana._karart()
		ana._bolumu_kapat()
		await basla()
	else:
		await ana._karart()
		_kapat()


## Bu koşu saklanan en iyiyi geçtiyse yazar. Sıra: kazanma, ulaşılan oda, puan. Test koşusunda yazılmaz.
func en_iyi_mi(kazandi: bool) -> bool:
	var e: Dictionary = Ayar.kosu_en
	var eski := [int(e.get("kazandi", 0)), int(e.get("oda", 0)), int(e.get("puan", 0))]
	var iyi := gecilen > 0 and [int(kazandi), oda, puan] > eski
	if not Skor.etkin:
		return iyi
	var sayi := int(e.get("sayi", 0)) + 1
	if iyi:
		Ayar.kosu_en = {"kazandi": int(kazandi), "oda": oda, "puan": puan, "sure": sure, "tohum": tohum}
	Ayar.kosu_en["sayi"] = sayi
	Ayar.kaydet()
	return iyi


func _kapat() -> void:
	Ayar.oda_deger = {}
	ana.kosu = null
	ana._show_title("modlar")
	queue_free()
