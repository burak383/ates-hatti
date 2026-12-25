## v5 motoru (yeni motora taşındı). Test bot (v1.9.3): watches the game while TestBotu plays and writes down
## what looks wrong, with a screenshot, then writes the report
## (test_raporu/<date>/index.html and ozet.txt next to the game).
##
## Checks every frame:
##   OYUNCU DUVARA GÖMÜLDÜ    the player's body inside a wall
##   OYUNCU HARİTA DIŞINDA    outside the level, or a broken position
##   OYUNCU EKRANDA YOK       alive but off the screen for a while
##   SİLİNMEYEN DÜŞMAN        an enemy far off the screen for long, still there
##   DÜŞMAN DUVARA GÖMÜLDÜ    a running soldier stuck inside a wall
##   ÖLMEYEN DÜŞMAN           hit again and again without losing hit points
##   ÇOK FAZLA NESNE          too many enemies / bullets at once (a leak)
##   PATRON HASAR ALMIYOR     a boss on screen for a minute without damage
##   PATRON SAVAŞI ÇOK UZUN   more than two minutes
##   BÖLÜM SONU GELMEDİ       the boss is dead but the level does not end
##   YAVAŞ KARE               a game frame took longer than a frame (16 ms)
##   DOĞAR DOĞMAZ ÖLÜM        killed right after coming back
##   ZOR NOKTA                three or more deaths at the same place
##   OYUN HATASI              error lines in the game's log (godot.log)
## and what the bot itself reports: İLERLEYEMEDİ, YOL BULUNAMADI.
class_name Denetci5
extends RefCounted

const HATA := 2
const UYARI := 1
const CIDDIYET_ADI := ["BİLGİ", "UYARI", "HATA"]
const IZ_ARALIK := 12          # frames between two points of the path drawn
const OLCEK := 3               # map pixels per tile

var klasor := ""               # where the report goes (absolute path)
var surum := ""
var mod := ""                  # "ölümsüz" or "gerçek"
var hiz := 1
var sure_siniri := 20 * 60 * 60   # frames a level may take
var bolumler: Array = []
var b: Dictionary = {}         # the level being played
var bot                        # Bot (oyun/bot/bot.gd)
var ekran_var := true          # screenshots (not with --headless)
var resim_no := 0
var baslangic_ms := 0
var _sayac := {}               # per check: frames in a row, by key
var _bildirildi := {}          # findings already written (no repeats)
var _uzak := {}                # enemy id -> frames far off the screen
var _gomuk := {}               # enemy id -> frames inside a wall
var _vurus := {}               # enemy id -> [hits, hit points at the first hit]
var _patron = null
var _patron_ara := false
var _patron_hp := -1
var _patron_hp_kare := 0
var _patron_bas := 0
var _patron_olu_kare := -1
var _dogus_kare := -100000
var _onceki_durum := 0
## v3.7: per player (co-op): instance id -> [spawn frame, last state]
var _dogus := {}
## v5.37: denge ölçümü: silah no -> elde tutulan kare sayısı (bölüm başına sıfırlanır)
var _silah_kare := {}


func _init(rapor_klasoru: String, surum_: String) -> void:
	klasor = rapor_klasoru
	surum = surum_
	ekran_var = DisplayServer.get_name() != "headless"
	baslangic_ms = Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(klasor)


# -------------------------------------------------------------- levels --

func bolum_basladi(level, n: int, ad: String) -> void:
	var on := "BÖLÜM %d: " % n
	if ad.begins_with(on):
		ad = ad.substr(on.length())
	b = {"n": n, "ad": ad, "kare": 0, "sonuc": "", "olumler": [], "vurulmalar": [], "bulgular": [],
		"iz": [], "isinlar": [], "patronlar": [], "yavas": 0, "en_yavas": 0.0, "en_cok_nesne": 0,
		"fizik_farki": 0, "sim": 0, "hedef_x": 0.0, "en_dusuk_fps": 999.0, "level": level}
	bolumler.append(b)
	level.denetci = self
	_yerlesim(level)
	_sayac = {}
	_uzak = {}
	_gomuk = {}
	_vurus = {}
	_patron = null
	_patron_olu_kare = -1
	_dogus_kare = -100000
	_dogus.clear()
	_silah_kare = {}


## v5.37: denge ölçümü: bölüm bitince tek satırlık sözlük (main.gd --denge-rapor
## bunu JSON satırı olarak dosyaya ekler). `level` biten Dunya, `sonuc` "clear" ya da
## "game_over" / "sure" / "durduruldu".
func denge_satiri(level, sonuc: String) -> Dictionary:
	var ist: Dictionary = level.istatistik()
	var o = level.oyuncular[0]
	var silahlar := {}
	for k in _silah_kare:
		silahlar[Silahlar.al(int(k)).kimlik] = int(_silah_kare[k])
	var patronlar := []
	for pt in b.patronlar:
		patronlar.append({"ad": pt.ad, "ara": bool(pt.get("ara", false)), "sure": int(pt.sure), "bas": int(pt.bas), "olum": int(pt.olum), "hp": pt.hp})
	var olum_x := []
	for ol in b.olumler:
		olum_x.append({"x": int(ol.x), "y": int(ol.y), "kare": int(ol.kare), "sebep": str(ol.sebep)})
	var vurulma_x := []
	for vv in b.vurulmalar:
		vurulma_x.append(int(vv.x))
	var puan := int(ist.puan)
	return {
		"bolum": int(b.n), "ad": str(b.ad), "zorluk": Ayar.ADLAR[Ayar.zorluk], "sonuc": sonuc,
		"kare": int(level.frame), "sure": float(level.frame) / 60.0,
		"genislik": int(level.level_size.x),
		"olum": int(ist.olum), "vurulma": int(ist.vurulma), "atis": int(ist.atis), "isabet": int(ist.isabet),
		"oldurulen": int(ist.oldurulen), "dogan": int(ist.get("dogan", 0)), "puan": puan,
		"kredi": Magaza.bolum_kredisi(puan),
		"kalp_son": int(o.can.kalan), "kalp_azami": int(o._kalp_sayisi()),
		"silahlar": silahlar, "patronlar": patronlar, "olumler": olum_x, "vurulma_x": vurulma_x,
		"sim_dusen": DusenEsya.sim_say.duplicate(),
		"isinlama": b.isinlar.size(), "bulgu": b.bulgular.size(), "hedef_sure": float(ist.hedef) / 60.0,
	}


func bolum_bitti(level, sonuc: String) -> void:
	if b.is_empty():
		return
	b.sonuc = sonuc
	b.kare = level.frame
	if bot and bot.harita:
		b.sim = bot.harita.sim_sayisi
		b.hedef_x = bot.harita.hedef_x
		b.fizik_farki = bot.fizik_farki
	_zor_noktalar()
	_dar_ziplamalar()
	if b.yavas > 60:
		b.bulgular.append({"tur": "YAVAŞ KARE", "ciddiyet": UYARI,
			"aciklama": "Bu bölümde %d oyun karesi 16 ms'den uzun sürdü (en yavaşı %.0f ms); oyun takılmış gibi görünebilir." % [b.yavas, b.en_yavas],
			"x": 0.0, "y": 0.0, "kare": 0, "resim": ""})
	b.harita = _harita_resmi(level)
	b.erase("level")


func sure_doldu(level) -> bool:
	return not b.is_empty() and level.frame > sure_siniri


# ---------------------------------------------------- every frame checks --

func kare(level) -> void:
	if b.is_empty() or level == null or not is_instance_valid(level) or level.tamam:
		return
	var p = level.oyuncular[0]
	if p == null:
		return
	var f: int = level.frame
	if p.canli() and _onceki_durum != 2:
		_dogus_kare = f
	_onceki_durum = 2 if p.canli() else 1
	for o in level.oyuncular:
		var k: int = o.get_instance_id()
		var d: Array = _dogus.get(k, [-100000, 0])
		if o.canli() and d[1] != 2:
			d[0] = f
		d[1] = 2 if o.canli() else 1
		_dogus[k] = d
	if p.canli() and f % IZ_ARALIK == 0:
		b.iz.append(p.global_position)
	# v5.37: denge ölçümü: hangi silah kaç kare elde (yalnız 1. oyuncu)
	if p.canli():
		var sk: int = p.silah_no
		_silah_kare[sk] = int(_silah_kare.get(sk, 0)) + 1
	_oyuncu(level, p)
	if f % 4 == 0:
		_dusmanlar(level)
	_patron_bak(level, f)
	var us: int = level.son_kare_usec
	if us > 16000:
		b.yavas += 1
	b.en_yavas = maxf(b.en_yavas, us / 1000.0)
	if hiz == 1 and f % 60 == 0 and f > 120 and ekran_var:
		b.en_dusuk_fps = minf(b.en_dusuk_fps, Engine.get_frames_per_second())


func _say(key: String, kosul: bool) -> int:
	if not kosul:
		_sayac.erase(key)
		return 0
	_sayac[key] = int(_sayac.get(key, 0)) + 1
	return _sayac[key]


func _oyuncu(level, p) -> void:
	if not p.canli():
		return
	if is_nan(p.global_position.x) or is_nan(p.global_position.y) or is_inf(p.global_position.x) or is_inf(p.global_position.y):
		bulgu(level, "OYUNCU HARİTA DIŞINDA", HATA, "Oyuncunun konumu bozuk (NaN / sonsuz).", Vector2.ZERO)
		return
	var dis: bool = p.global_position.x < -8 or p.global_position.x > level.level_size.x + 8 or p.global_position.y < -64 \
			or p.global_position.y > level.level_size.y + 32
	if _say("dis", dis) == 20:
		bulgu(level, "OYUNCU HARİTA DIŞINDA", HATA, "Oyuncu bölümün sınırlarının dışına çıktı.", p.global_position)
	# gövdenin ortası ve dizleri (ayağın 20 ve 8 px üstü)
	var c1: int = level.col_at(p.global_position.x, p.global_position.y - 20)
	var c2: int = level.col_at(p.global_position.x, p.global_position.y - 8)
	var gomuk: bool = p.dm.ad != "atil" and (c1 == 2 or c1 == 3) and (c2 == 2 or c2 == 3)
	if _say("gomuk", gomuk) == 10:
		bulgu(level, "OYUNCU DUVARA GÖMÜLDÜ", HATA,
			"Oyuncunun gövdesi 10 kare boyunca duvarın / zeminin içinde kaldı.", p.global_position)
	var s: Vector2 = p.global_position - level.cam
	var gorunmez: bool = s.x < -16 or s.x > Dunya.VIEW.x + 16 or s.y < -48 or s.y > Dunya.VIEW.y + 8
	if _say("ekran", gorunmez) == 45:
		bulgu(level, "OYUNCU EKRANDA YOK", HATA,
			"Oyuncu yaşıyor ama 45 karedir ekranın dışında (kamera onu takip etmiyor).", p.global_position)


func _dusmanlar(level) -> void:
	var n: int = level.get_tree().get_nodes_in_group("dusman").size() + level.get_tree().get_nodes_in_group("dusman_mermisi").size()
	b.en_cok_nesne = maxi(b.en_cok_nesne, n)
	if n > 150:
		bulgu(level, "ÇOK FAZLA NESNE", UYARI,
			"Aynı anda %d düşman / mermi var; silinmeyen nesneler birikiyor olabilir." % n, level.oyuncular[0].global_position)
	var cam: Vector2 = level.cam
	for e in BotOrtak.dusmanlar(level):
		if e.olu or e.patron:
			continue
		var id: int = e.get_instance_id()
		if is_nan(e.global_position.x) or is_nan(e.global_position.y):
			bulgu(level, "DÜŞMAN KONUMU BOZUK", HATA, "%s düşmanının konumu bozuk (NaN)." % e.tur, cam,
				true, "nan_" + e.tur)
			continue
		var s: Vector2 = e.global_position - cam
		var uzak: bool = s.x < -320 or s.x > Dunya.VIEW.x + 640 or s.y > Dunya.VIEW.y + 320 or s.y < -480
		if uzak:
			_uzak[id] = int(_uzak.get(id, 0)) + 4
			if _uzak[id] == 1200:
				bulgu(level, "SİLİNMEYEN DÜŞMAN", UYARI,
					"%s ekrandan çok uzakta 20 saniyedir duruyor, silinmedi (konum %d, %d)." % [e.tur, e.global_position.x, e.global_position.y],
					e.global_position, false, "uzak_" + e.tur)
		else:
			_uzak.erase(id)
		if e.tur == "soldier" and s.x > 0 and s.x < Dunya.VIEW.x:
			var c1: int = level.col_at(e.global_position.x, e.global_position.y - 4)
			var c2: int = level.col_at(e.global_position.x, e.global_position.y + 6)
			if (c1 == 2 or c1 == 3) and (c2 == 2 or c2 == 3):
				_gomuk[id] = int(_gomuk.get(id, 0)) + 4
				if _gomuk[id] == 32:
					bulgu(level, "DÜŞMAN DUVARA GÖMÜLDÜ", UYARI, "Koşan asker duvarın içinde kaldı.", e.global_position,
						true, "gomuk_%d" % floori(e.global_position.x / 64.0))
			else:
				_gomuk.erase(id)


func _patron_bak(level, f: int) -> void:
	var pb = level.patron
	if pb != null and is_instance_valid(pb) and pb.hp > 0:
		if pb != _patron:
			_patron = pb
			_patron_olu_kare = -1      # iki aşamalı patron: yenisi doğdu
			_patron_ara = str(pb.tur).begins_with("ara_")
			_patron_hp = pb.hp
			_patron_hp_kare = f
			_patron_bas = f
			b.patronlar.append({"ad": _patron_adi(pb), "bas": f, "sure": -1, "olum": 0, "ara": _patron_ara, "hp": []})
		# v5.37: denge ölçümü: patron canı (yüzde) her saniye
		if (f - _patron_bas) % 60 == 0 and not b.patronlar.is_empty():
			b.patronlar[-1].hp.append(roundi(100.0 * pb.hp / maxf(1.0, float(pb.max_hp))))
		if pb.hp != _patron_hp:
			_patron_hp = pb.hp
			_patron_hp_kare = f
		elif f - _patron_hp_kare == 3600:
			bulgu(level, "PATRON HASAR ALMIYOR", HATA,
				"%s 60 saniyedir hiç hasar almadı (bot vuramıyor ya da zayıf noktası kapalı kalıyor)." % _patron_adi(pb),
				pb.global_position)
		if f - _patron_bas == 7200:
			bulgu(level, "PATRON SAVAŞI ÇOK UZUN", UYARI,
				"%s ile savaş 2 dakikayı geçti." % _patron_adi(pb), pb.global_position)
	elif _patron != null:
		# the boss is down
		if not b.patronlar.is_empty() and b.patronlar[-1].sure < 0:
			b.patronlar[-1].sure = f - b.patronlar[-1].bas
		var son := not _patron_ara
		_patron = null
		if son:
			_patron_olu_kare = f
	if _patron_olu_kare >= 0 and f - _patron_olu_kare == 1200:
		bulgu(level, "BÖLÜM SONU GELMEDİ", HATA,
			"Patron öldükten 20 saniye sonra bölüm hâlâ bitmedi.", level.oyuncular[0].global_position)


func _patron_adi(pb) -> String:
	if "boss_adi" in pb and str(pb.boss_adi) != "":
		return str(pb.boss_adi)
	return pb.tur


# ------------------------------------------------------------- hooks ----

## level.log_hit: the player was hit.
func oyuncu_vuruldu(level, p, sebep: String, olumcul: bool) -> void:
	if b.is_empty():
		return
	var kayit := {"kare": level.frame, "x": p.global_position.x, "y": p.global_position.y, "sebep": sebep, "olum": olumcul}
	b.vurulmalar.append(kayit)
	if olumcul:
		kayit["resim"] = _ekran_resmi(level)   # kept only if it becomes a finding
		b.olumler.append(kayit)
		if not b.patronlar.is_empty() and b.patronlar[-1].sure < 0:
			b.patronlar[-1].olum += 1
		# v3.7: the spawn of the player who was hit (it was always player 1's)
		var dk: int = _dogus.get(p.get_instance_id(), [_dogus_kare])[0]
		if level.frame - dk < 90 and sebep not in ["dusme"]:
			bulgu(level, "DOĞAR DOĞMAZ ÖLÜM", UYARI,
				"Oyuncu geri geldikten %d kare sonra öldü (%s). Doğuş yeri tehlikeli olabilir." % [level.frame - dk, sebep],
				p.global_position, true, "dogus_%d" % floori(p.global_position.x / 96.0))


## level._enemy_collisions: a player bullet hit an enemy.
func dusman_vuruldu(level, e) -> void:
	if e.patron or e.can.zirhli:
		return
	var id: int = e.get_instance_id()
	# only hits while it is well on the screen (some enemies stay shut,
	# armoured, at the screen's edge - like the egg turret - by design)
	var sx: float = e.global_position.x - level.cam.x
	if sx < 40 or sx > Dunya.VIEW.x - 40:
		_vurus.erase(id)
		return
	if not _vurus.has(id):
		_vurus[id] = [0, e.can.kalan, level.frame]
	var v: Array = _vurus[id]
	v[0] += 1
	if e.can.kalan != v[1]:
		_vurus.erase(id)
		return
	# hit for 10 seconds (a spread shot is 5 hits at once) without damage
	if v[0] >= 60 and level.frame - v[2] >= 600:
		_vurus.erase(id)
		bulgu(level, "ÖLMEYEN DÜŞMAN", HATA,
			"%s 10 saniye boyunca %d kez vuruldu ama canı hiç azalmadı." % [e.tur, v[0]], e.global_position, true, "olmez_" + e.tur)


func isinlandi(level, nereden: Vector2, nereye: Vector2, neden: String) -> void:
	if b.is_empty():
		return
	b.isinlar.append({"kare": level.frame, "a": nereden, "b": nereye, "neden": neden})


func fizik_farki(level, beklenen: Vector2, gercek: Vector2, e: Dictionary) -> void:
	if b.is_empty():
		return
	b.fizik_farki += 1


# ----------------------------------------------------------- findings ----

## Writes a finding down (once per kind and place) with a screenshot.
func bulgu(level, tur: String, ciddiyet: int, aciklama: String, konum: Vector2, resim := true, anahtar := "") -> void:
	if b.is_empty():
		return
	var key := "%d|%s|%s" % [b.n, tur, anahtar if anahtar != "" else str(floori(konum.x / 128.0))]
	if _bildirildi.has(key):
		return
	_bildirildi[key] = true
	var kayit := {"tur": tur, "ciddiyet": ciddiyet, "aciklama": aciklama, "x": konum.x, "y": konum.y,
		"kare": level.frame if level else 0, "resim": ""}
	if resim:
		kayit.resim = _ekran_resmi(level)
	b.bulgular.append(kayit)
	print("TEST BOTU [%s] bölüm %d: %s - %s (x=%d)" % [CIDDIYET_ADI[ciddiyet], b.n, tur, aciklama, konum.x])


func _ekran_resmi(level) -> String:
	if not ekran_var or level == null:
		return ""
	var img: Image = level.get_tree().root.get_texture().get_image()
	if img == null or img.is_empty():
		return ""
	var w := 854
	img.resize(w, int(w * img.get_height() / float(img.get_width())), Image.INTERPOLATE_BILINEAR)
	resim_no += 1
	var ad := "resim_%03d.png" % resim_no
	img.save_png(klasor.path_join(ad))
	return ad


## Deaths close together: a place that is too hard (or unfair).
func _zor_noktalar() -> void:
	var ol: Array = b.olumler.duplicate()
	ol.sort_custom(func(a, c): return a.x < c.x)
	var i := 0
	while i < ol.size():
		var j := i
		while j + 1 < ol.size() and ol[j + 1].x - ol[i].x < 64:
			j += 1
		if j - i + 1 >= 3:
			var sebepler := {}
			for k in range(i, j + 1):
				sebepler[ol[k].sebep] = int(sebepler.get(ol[k].sebep, 0)) + 1
			var yazi := []
			for s in sebepler:
				yazi.append("%s ×%d" % [_sebep_adi(s), sebepler[s]])
			var resim := ""
			for k in range(j, i - 1, -1):
				if str(ol[k].get("resim", "")) != "":
					resim = ol[k].resim
					break
			b.bulgular.append({"tur": "ZOR NOKTA", "ciddiyet": UYARI,
				"aciklama": "Aynı yerde %d ölüm: %s. (Resim: son ölüm anı.)" % [j - i + 1, ", ".join(yazi)],
				"x": ol[i].x, "y": ol[i].y, "kare": ol[i].kare, "resim": resim})
		i = j + 1


static func _sebep_adi(s: String) -> String:
	match s:
		"dusme": return "çukura düşme"
		"lav": return "lav"
		"asit": return "asit"
		"tuzak": return "tuzak alanı"
		"": return "bilinmiyor"
	if s.begins_with("mermi:"):
		return s.substr(6) + " mermisi"
	return s


## Enemies placed inside a wall in the level file (they could never come out).
func _yerlesim(level) -> void:
	for s in level._yerler:
		if not str(s.tur) in ["soldier", "sniper", "sandbag_sniper", "grenade_thrower"]:
			continue
		var c: int = level.col_at(s.pos.x, s.pos.y - 4)
		var c2: int = level.col_at(s.pos.x, s.pos.y - 20)
		if (c == 2 or c == 3) and (c2 == 2 or c2 == 3):
			bulgu(level, "DÜŞMAN DUVARIN İÇİNDE", UYARI,
				"Bölüm dosyasında %s duvarın içine yerleştirilmiş (sütun %d, satır %d)." % [s.tur, int(s.pos.x / 16), int(s.pos.y / 16)],
				s.pos, false, "yer_%d_%d" % [int(s.pos.x), int(s.pos.y)])


## Jumps with a very narrow take-off spot where missing kills (found while
## playing: TestBotu.dar_adaylar), when there is no other reasonable way on:
## with every move between those two floors left out the way to the end is
## gone or a lot longer.
func _dar_ziplamalar() -> void:
	if bot == null or bot.harita == null:
		return
	var h: YolHaritasi = bot.harita
	var goruldu := {}
	for d in bot.dar_adaylar:
		if not d.olumcul:
			continue
		var z1 := h.zemin(d.bas)
		var z2 := h.zemin(d.e.to)
		var key := str(z1) + str(z2)
		if goruldu.has(key):
			continue
		goruldu[key] = true
		var c1 := h.yol_maliyeti(d.bas)
		h.yasak = [[z1, z2]]
		var c2 := h.yol_maliyeti(d.bas)
		h.yasak = []
		if c2 - c1 < 600.0:
			continue   # another way is about as good
		b.bulgular.append({"tur": "DAR ZIPLAMA", "ciddiyet": UYARI,
			"aciklama": "Buradaki zıplamada kalkış yeri sadece %d piksel (yaklaşık %.2f saniyelik koşu), ıskalayan ölüyor ve başka yol yok. Boşluğu daraltmak ya da bir basamak eklemek iyi olabilir." % [d.w, d.w / Oyuncu.kosu_hizi()],
			"x": d.e.kalkis, "y": d.y, "kare": d.kare, "resim": d.resim})


# ------------------------------------------------------------ the map ----

## The whole level, small: walls, platforms, water, lava; the bot's path,
## deaths (red), hits (orange), findings (yellow), teleports (purple).
func _harita_resmi(level) -> String:
	var gw: int = level.gw
	var gh: int = level.gh
	var img := Image.create(gw * OLCEK, gh * OLCEK, false, Image.FORMAT_RGBA8)
	img.fill(Color("17121f"))
	var renk := {1: Color("c9c3d8"), 2: Color("5f5873"), 3: Color("5f5873"), 4: Color("2f6fd6")}
	if level.asit:
		renk[4] = Color("49d23c")
	for cy in gh:
		for cx in gw:
			var c: int = level.fizik.izgara[cy * gw + cx]
			var col: Color
			if level.fizik.lav[cy * gw + cx] == 1:
				col = Color("ff6a1a")
			elif c == 0:
				continue
			elif renk.has(c):
				col = renk[c]
			else:
				col = Color("7b7490")
			if c == 1:
				img.fill_rect(Rect2i(cx * OLCEK, cy * OLCEK, OLCEK, 1), col)
			else:
				img.fill_rect(Rect2i(cx * OLCEK, cy * OLCEK, OLCEK, OLCEK), col)
	var sx := float(OLCEK) / 16.0
	for pt in b.iz:
		_nokta(img, pt * sx, Color("39e6ff"), 0)
	for it in b.isinlar:
		var a: Vector2 = it.a * sx
		var c2: Vector2 = it.b * sx
		for k in 20:
			_nokta(img, a.lerp(c2, k / 19.0), Color("e05cff"), 0)
	for v in b.vurulmalar:
		if not v.olum:
			_nokta(img, Vector2(v.x, v.y) * sx, Color("ffa040"), 1)
	for v in b.olumler:
		var q := Vector2(v.x, v.y) * sx
		for d in range(-2, 3):
			_nokta(img, q + Vector2(d, d), Color("ff3040"), 0)
			_nokta(img, q + Vector2(d, -d), Color("ff3040"), 0)
	for f in b.bulgular:
		var q := Vector2(f.x, f.y) * sx
		for d in range(-3, 4):
			_nokta(img, q + Vector2(d, -3), Color("ffe14a"), 0)
			_nokta(img, q + Vector2(d, 3), Color("ffe14a"), 0)
			_nokta(img, q + Vector2(-3, d), Color("ffe14a"), 0)
			_nokta(img, q + Vector2(3, d), Color("ffe14a"), 0)
	if b.hedef_x > 0:
		for yy in gh * OLCEK:
			if yy % 4 < 2:
				_nokta(img, Vector2(b.hedef_x * sx, yy), Color("ffffff"), 0)
	var ad := "harita_bolum%d.png" % b.n
	img.save_png(klasor.path_join(ad))
	return ad


func _nokta(img: Image, q: Vector2, c: Color, r: int) -> void:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var x := int(q.x) + dx
			var y := int(q.y) + dy
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
				img.set_pixel(x, y, c)


# ----------------------------------------------------------- the log ----

## Error lines in the game's own log (user://logs/godot.log) from this run.
func _log_hatalari() -> Array:
	var yol := "user://logs/godot.log"
	if not FileAccess.file_exists(yol):
		return []
	var metin := FileAccess.get_file_as_string(yol)
	var say := {}
	var sira := []
	var satirlar := metin.split("\n")
	for i in satirlar.size():
		var l := satirlar[i].strip_edges()
		if l.begins_with("SCRIPT ERROR") or l.begins_with("ERROR:") or l.begins_with("USER ERROR") \
				or l.begins_with("USER SCRIPT ERROR"):
			var yer := ""
			if i + 1 < satirlar.size() and satirlar[i + 1].strip_edges().begins_with("at:"):
				yer = satirlar[i + 1].strip_edges()
			var k := l + " " + yer
			if not say.has(k):
				sira.append(k)
				say[k] = 0
			say[k] += 1
	var out := []
	for k in sira:
		out.append({"satir": k, "sayi": say[k], "betik": k.begins_with("SCRIPT") or k.begins_with("USER SCRIPT")})
	return out


# ------------------------------------------------------------ report ----

func rapor_yaz() -> String:
	var loglar := _log_hatalari()
	var hata := 0
	var uyari := 0
	var olum := 0
	var biten := 0
	for bb in bolumler:
		for f in bb.bulgular:
			if f.ciddiyet == HATA:
				hata += 1
			elif f.ciddiyet == UYARI:
				uyari += 1
		olum += bb.olumler.size()
		if bb.sonuc == "clear":
			biten += 1
	for l in loglar:
		if l.betik:
			hata += 1
	var sure_sn := (Time.get_ticks_msec() - baslangic_ms) / 1000
	var h := PackedStringArray()
	h.append(_html_bas())
	h.append("<header><h1>Ateş Hattı · Test Botu Raporu</h1><p class=alt>%s · %s · zorluk: %s · düşman mermisi: %s · mod: %s · hız: %dx · test süresi %d dk %d sn</p></header>" % [
		surum, Time.get_datetime_string_from_system(false, true), Ayar.ADLAR[Ayar.zorluk],
		Ayar.MERMI_HIZI_ADLARI[Ayar.mermi_hizi], mod, hiz, sure_sn / 60, sure_sn % 60])
	h.append("<section class=kartlar>")
	h.append(_kart("Biten bölüm", "%d / %d" % [biten, bolumler.size()], "iyi" if biten == bolumler.size() else "kotu"))
	h.append(_kart("Hata", str(hata), "kotu" if hata > 0 else "iyi"))
	h.append(_kart("Uyarı", str(uyari), "orta" if uyari > 0 else "iyi"))
	h.append(_kart("Ölüm (bot)", str(olum), ""))
	h.append("</section>")
	# the levels at a glance
	h.append("<section><h2>Bölümler</h2><div class=tablo><table><tr><th>Bölüm</th><th>Sonuç</th><th>Oyun süresi</th><th>Ölüm</th><th>Vurulma</th><th>Patronlar</th><th>Hata</th><th>Uyarı</th></tr>")
	for bb in bolumler:
		var hh := 0
		var uu := 0
		for f in bb.bulgular:
			if f.ciddiyet == HATA:
				hh += 1
			elif f.ciddiyet == UYARI:
				uu += 1
		var pat := []
		for pp in bb.patronlar:
			pat.append("%s: %s" % [pp.ad, _sure(pp.sure) if pp.sure >= 0 else "yenilmedi"])
		h.append("<tr><td><a href='#b%d'>%d. %s</a></td><td>%s</td><td>%s</td><td>%d</td><td>%d</td><td>%s</td><td class='%s'>%d</td><td class='%s'>%d</td></tr>" % [
			bb.n, bb.n, _e(bb.ad), _sonuc(bb.sonuc), _sure(bb.kare), bb.olumler.size(), bb.vurulmalar.size(),
			_e(", ".join(pat)) if not pat.is_empty() else "-", "kotu" if hh else "", hh, "orta" if uu else "", uu])
	h.append("</table></div></section>")
	for bb in bolumler:
		h.append(_bolum_html(bb))
	# the log
	h.append("<section><h2>Oyunun kayıt dosyasındaki hata satırları</h2>")
	if loglar.is_empty():
		h.append("<p class=iyi>Bu çalıştırmada godot.log içinde hata satırı yok.</p>")
	else:
		h.append("<p>Oyun motorunun bu çalıştırmada yazdığı hata satırları (SCRIPT ERROR = oyun kodunda hata).</p><div class=tablo><table><tr><th>Sayı</th><th>Satır</th></tr>")
		for l in loglar:
			h.append("<tr class='%s'><td>%d</td><td><code>%s</code></td></tr>" % ["kotu" if l.betik else "", l.sayi, _e(l.satir)])
		h.append("</table></div>")
	h.append("</section>")
	h.append("<section><h2>Haritadaki işaretler</h2><p class=lejant><span style='color:#39e6ff'>■</span> botun yolu &nbsp; <span style='color:#ff3040'>✕</span> ölüm &nbsp; <span style='color:#ffa040'>●</span> vurulma (ölmeden) &nbsp; <span style='color:#ffe14a'>□</span> bulgu &nbsp; <span style='color:#e05cff'>■</span> botun ışınlandığı yer (takılınca) &nbsp; ┆ patron / bölüm sonu &nbsp; <span style='color:#ff6a1a'>■</span> lav &nbsp; <span style='color:#2f6fd6'>■</span> su &nbsp; <span style='color:#49d23c'>■</span> asit</p>")
	h.append("<p class=alt>Bot ölümsüz modda oynar: ölümler sayılır ama can bitmez, böylece bölümün tamamı denenir. Bot takılırsa bunu yazar ve oyuncuyu biraz ileri taşıyıp devam eder (mor çizgi). İLERLEYEMEDİ ve YOL BULUNAMADI bulguları bazen botun kendi becerisizliğinden olabilir; resimlere bakıp karar ver.</p></section>")
	h.append("</main></body></html>")
	_resimleri_temizle()
	var yol := klasor.path_join("index.html")
	var f := FileAccess.open(yol, FileAccess.WRITE)
	if f:
		f.store_string("\n".join(h))
		f.close()
	_ozet_yaz(loglar, biten, hata, uyari, olum)
	return yol


## Screenshots taken for jumps that did not become findings: delete.
func _resimleri_temizle() -> void:
	var kullanilan := {}
	for bb in bolumler:
		for f in bb.bulgular:
			if f.resim != "":
				kullanilan[f.resim] = true
	var dir := DirAccess.open(klasor)
	if dir == null:
		return
	for ad in dir.get_files():
		if ad.begins_with("resim_") and ad.ends_with(".png") and not kullanilan.has(ad):
			dir.remove(ad)


func _bolum_html(bb: Dictionary) -> String:
	var h := PackedStringArray()
	h.append("<section id='b%d'><h2>%d. %s <span class='rozet %s'>%s</span></h2>" % [bb.n, bb.n, _e(bb.ad),
		"iyi" if bb.sonuc == "clear" else "kotu", _sonuc(bb.sonuc)])
	h.append("<p class=alt>Oyun süresi %s · ölüm %d · vurulma %d · en çok nesne %d · en yavaş kare %.1f ms%s · ışınlanma %d · bot %d hamle denedi</p>" % [
		_sure(bb.kare), bb.olumler.size(), bb.vurulmalar.size(), bb.en_cok_nesne, bb.en_yavas,
		(" · en düşük FPS %d" % int(bb.en_dusuk_fps)) if bb.en_dusuk_fps < 999 else "", bb.isinlar.size(), bb.sim])
	if bb.fizik_farki > 0:
		h.append("<p class=alt>Botun hareket kopyası %d kez gerçek oyuncudan farklı sonuç verdi (oyuncu.gd değiştiyse hayalet.gd de güncellenmeli).</p>" % bb.fizik_farki)
	if bb.has("harita"):
		h.append("<div class=harita><img src='%s' alt='bölüm haritası'></div>" % bb.harita)
	var ol := {}
	for o in bb.olumler:
		var s := _sebep_adi(o.sebep)
		ol[s] = int(ol.get(s, 0)) + 1
	if not ol.is_empty():
		var parca := []
		for s in ol:
			parca.append("%s: %d" % [_e(s), ol[s]])
		h.append("<p><b>Ölüm sebepleri:</b> %s</p>" % ", ".join(parca))
	var list: Array = bb.bulgular.duplicate()
	list.sort_custom(func(a, c): return a.ciddiyet > c.ciddiyet or (a.ciddiyet == c.ciddiyet and a.x < c.x))
	if list.is_empty():
		h.append("<p class=iyi>Bu bölümde bulgu yok.</p>")
	for f in list:
		h.append("<div class='bulgu c%d'><div class=bb><span class='rozet c%d'>%s</span> <b>%s</b> <span class=alt>sütun %d, satır %d · %s</span></div><p>%s</p>%s</div>" % [
			f.ciddiyet, f.ciddiyet, CIDDIYET_ADI[f.ciddiyet], _e(f.tur), int(f.x / 16), int(f.y / 16), _sure(f.kare),
			_e(f.aciklama), ("<a href='%s'><img class=resim src='%s' loading=lazy></a>" % [f.resim, f.resim]) if f.resim != "" else ""])
	h.append("</section>")
	return "\n".join(h)


func _ozet_yaz(loglar: Array, biten: int, hata: int, uyari: int, olum: int) -> void:
	var t := PackedStringArray()
	t.append("ATEŞ HATTI - TEST BOTU RAPORU (%s, %s)" % [surum, Time.get_datetime_string_from_system(false, true)])
	t.append("Zorluk: %s   Düşman mermisi: %s   Mod: %s   Hız: %dx" % [Ayar.ADLAR[Ayar.zorluk],
		Ayar.MERMI_HIZI_ADLARI[Ayar.mermi_hizi], mod, hiz])
	t.append("Biten bölüm: %d / %d   Hata: %d   Uyarı: %d   Ölüm: %d" % [biten, bolumler.size(), hata, uyari, olum])
	t.append("")
	for bb in bolumler:
		t.append("BÖLÜM %d: %s - %s, süre %s, ölüm %d" % [bb.n, bb.ad, _sonuc(bb.sonuc), _sure(bb.kare), bb.olumler.size()])
		for f in bb.bulgular:
			t.append("  [%s] %s (sütun %d, satır %d): %s" % [CIDDIYET_ADI[f.ciddiyet], f.tur, int(f.x / 16), int(f.y / 16), f.aciklama])
	if not loglar.is_empty():
		t.append("")
		t.append("LOG HATALARI:")
		for l in loglar:
			t.append("  %dx %s" % [l.sayi, l.satir])
	var f := FileAccess.open(klasor.path_join("ozet.txt"), FileAccess.WRITE)
	if f:
		f.store_string("\r\n".join(t) + "\r\n")
		f.close()


static func _sure(kare: int) -> String:
	var sn := kare / 60
	return "%d:%02d" % [sn / 60, sn % 60]


static func _sonuc(s: String) -> String:
	match s:
		"clear": return "BİTTİ"
		"game_over": return "OYUN BİTTİ"
		"sure": return "SÜRE DOLDU"
		"durduruldu": return "DURDURULDU"
		"": return "YARIM KALDI"
	return s


static func _e(s: String) -> String:
	return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("'", "&#39;")


func _kart(ad: String, deger: String, sinif: String) -> String:
	return "<div class='kart %s'><div class=deger>%s</div><div class=ad>%s</div></div>" % [sinif, deger, ad]


func _html_bas() -> String:
	return "<!doctype html><html lang=tr><head><meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1'>\n<title>Test Botu Raporu</title><style>\n:root{--zemin:#f6f4fa;--kart:#fff;--yazi:#1d1828;--soluk:#6b6480;--cizgi:#e2ddec;--iyi:#1f9d55;--orta:#c27c0e;--kotu:#d0312d;--bilgi:#3b6fd8}\n@media (prefers-color-scheme:dark){:root{--zemin:#14111b;--kart:#1e1a28;--yazi:#ece8f4;--soluk:#a39cb8;--cizgi:#322b42;--iyi:#3ecf7a;--orta:#f0a53a;--kotu:#ff6b61;--bilgi:#7aa2ff}}\n*{box-sizing:border-box}body{margin:0;background:var(--zemin);color:var(--yazi);font:15px/1.5 system-ui,Segoe UI,sans-serif}\nmain{max-width:1100px;margin:0 auto;padding:16px}header h1{margin:8px 0 2px;font-size:26px}.alt{color:var(--soluk);font-size:13px;margin:2px 0}\nsection{background:var(--kart);border:1px solid var(--cizgi);border-radius:10px;padding:14px 16px;margin:14px 0}\nh2{font-size:19px;margin:0 0 8px}.kartlar{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:10px;background:none;border:0;padding:0}\n.kart{background:var(--kart);border:1px solid var(--cizgi);border-radius:10px;padding:12px 14px}.kart .deger{font-size:28px;font-weight:700}.kart .ad{color:var(--soluk);font-size:13px}\n.kart.iyi .deger,.iyi{color:var(--iyi)}.kart.orta .deger,td.orta{color:var(--orta)}.kart.kotu .deger,td.kotu,tr.kotu td{color:var(--kotu)}\n.tablo{overflow-x:auto}table{border-collapse:collapse;width:100%;font-size:14px}th,td{text-align:left;padding:6px 8px;border-bottom:1px solid var(--cizgi);vertical-align:top}\nth{color:var(--soluk);font-weight:600}a{color:var(--bilgi)}code{font-size:12px;word-break:break-all}\n.harita{overflow-x:auto;background:#17121f;border-radius:6px;padding:6px;margin:8px 0}.harita img{image-rendering:pixelated;display:block;height:auto;min-width:100%}\n.rozet{display:inline-block;font-size:12px;font-weight:700;padding:1px 8px;border-radius:99px;color:#fff;background:var(--soluk)}\n.rozet.iyi{background:var(--iyi)}.rozet.kotu,.rozet.c2{background:var(--kotu)}.rozet.c1{background:var(--orta)}.rozet.c0{background:var(--bilgi)}\n.bulgu{border-left:4px solid var(--bilgi);padding:6px 10px;margin:10px 0;background:color-mix(in srgb,var(--kart) 92%,var(--yazi))}.bulgu.c2{border-color:var(--kotu)}.bulgu.c1{border-color:var(--orta)}\n.bulgu p{margin:4px 0}.resim{max-width:100%;width:520px;border-radius:6px;border:1px solid var(--cizgi);display:block;margin-top:6px}.lejant span{font-size:16px}\n</style></head><body><main>"
