## v5 test botu (--test-botu): her bölümü baştan sona oyuncunun yerine
## oynar, hataları oynamadan bulmak için (eski TestBotu).
##
## Yürümek: YolHaritasi bölüm sonuna giden yolu bulur; her hamle önce
## Hayalet (oyuncunun aynı fizik dünyasındaki kopyası) üzerinde gerçek
## oyuncunun durduğu yerden denenir, kopya doğru yere inerse yapılır.
## Dövüşmek: sürekli ateş, en yakın düşmana nişan, çok vuruş isteyenin
## önünde durur; patronlarla PatronPilotu dövüşür.
## Uzun süre ilerleyemezse Denetci'ye bildirir ve oyuncuyu yolda ileri
## taşır, bölümün kalanı da sınansın diye.
class_name Bot
extends RefCounted

const A := Girdi.ZIPLA
const B := Girdi.ATES
const UP := Girdi.YUKARI
const DOWN := Girdi.ASAGI
const LEFT := Girdi.SOL
const RIGHT := Girdi.SAG
const DASH := Girdi.ATIL
const START := Girdi.START

const TAKILMA_KARE := 1500
const DUSMAN_BEKLE := 150
const DAR_PENCERE := 16

var pilot: PatronPilotu
var denetci
var harita: YolHaritasi
var dunya = null
var t := 0
var plan: Array = []
var plan_bas := -1
var yapilan = null
var _onceki_a := false
var _onceki_b := false
var _bekle := 0
var en_iyi_kalan := INF
var son_ilerleme := 0
var yol_yok_kare := 0
var kalan := 0.0
var _dusman_bekle := {}
var fizik_farki := 0
var dar_adaylar: Array = []
var _pencere_bakildi := {}
var iz_yaz := OS.get_cmdline_user_args().has("--bot-iz")
var _frame := -1
var _last := 0
var no := 1:
	set(v):
		no = v
		if pilot:
			pilot.no = v


## v5.53: true -> botun yengeç için eğilip ateş etmesi kapalı (eski ölçümlerle karşılaştırma).
static var yengec_kapali := false
## Aynı yengeçe en çok bu kadar kare eğilip ateş eder (vurulamayan yengeçte takılmasın).
const YENGEC_BEKLE := 400
var _yengec_sure := {}
var _yengec_top := 0          # 12.28: aynı yerde yengeçlere harcanan toplam kare (yumurta kümesi durmadan yavru çıkarır)
var _yengec_x := 0.0
var _gecit_sayisi := 0


func _init(seed_value := 1) -> void:
	pilot = PatronPilotu.new(seed_value, 0.6)


func _oyuncu(d):
	return BotOrtak.oyuncu(d, no)


## main.gd için (eski TestBotu ile aynı ad).
func input(d) -> int:
	return girdi(d)


## Girdi.kaynak olarak: bu karenin tuşları.
func girdi(d) -> int:
	var f := Engine.get_physics_frames()
	if f == _frame:
		return _last
	_frame = f
	_last = _karar(d)
	var p = _oyuncu(d) if d != null and is_instance_valid(d) else null
	if p != null and harita != null and yapilan == null and p.dm.ad == "oyun" and p.is_on_floor() and not d.tamam:
		_last = _yetenek(d, p, _last)
	if p != null and p.tabanca.kilit > 0.0:
		# kilitli silah: ateşi bırak, işaret pencerenin ortasına gelince bir kez bas
		_last &= ~B
		var m: float = p.tabanca.isaret()
		var orta: float = (p.tabanca.pencere.x + p.tabanca.pencere.y) / 2.0
		if not _onceki_b and absf(m - orta) < 0.03:
			_last |= B
	_onceki_b = (_last & B) != 0
	_onceki_a = (_last & A) != 0
	return _last


## 12.39: kahramanın kendi yeteneğini tehlike yaklaşınca kullanır (insan oyuncu gibi).
func _yetenek(d, p, bits: int) -> int:
	match p.kahraman.get("kimlik"):
		"hayalet":
			if d.frame - p.gizli_son < Kahraman.GIZLI_ARA or p.atil_bekleme > 0.0 or p.suda or _onceki_a or _kiris_geliyor(d, p) or not _tehdit(d, p, 90.0):
				return bits
			for yon in ([LEFT, RIGHT] if BotOrtak.patron_var(d) else [RIGHT, LEFT]):
				var f := harita.oyuncudan(p)
				var guvenli := f.oyna([[0, yon | DASH], [1, 0]], 40) > 0 and absf(f.global_position.y - p.global_position.y) < 10.0
				var x := f.global_position.x
				var y := f.global_position.y
				harita.birak()
				if guvenli and (BotOrtak.patron_var(d) or x >= harita.hedef_x or not harita.yol(harita.dugum(x, y)).is_empty()):
					return yon | DASH
		"muhendis":
			if d.frame - p.aktif_son >= Kahraman.bekleme("muhendis") and p.girdi.simdi & DASH == 0 and _tehdit(d, p, 170.0):
				return Girdi.SELECT | DASH
		"kizil":
			if not _onceki_b and d.frame - p.dipcik_son >= Kahraman.KILIC_ARA and not p.dalgin() and _tehdit(d, p, 44.0):
				return (bits & (LEFT | RIGHT)) | Girdi.SELECT | B
			# saçma uzağa gitmez: patrona yaklaş
			if BotOrtak.patron_var(d) and p.silah_no == Silahlar.NORMAL and bits & (LEFT | RIGHT | DOWN | A | DASH) == 0:
				var fark: float = (d.patron.hedef_nokta() if d.patron.has_method("hedef_nokta") else d.patron.pos).x - p.global_position.x
				if absf(fark) > 110.0:
					return bits | (RIGHT if fark > 0.0 else LEFT)
	return bits


## `r` içinde vurulabilir düşman ya da düşman mermisi var mı?
func _tehdit(d, p, r: float) -> bool:
	var pp := BotOrtak.op(p)
	return BotOrtak.mermiler(d).any(func(m): return m.global_position.distance_to(pp) < r) \
		or BotOrtak.dusmanlar(d).any(func(e): return e.vurulabilir() and e.global_position.distance_to(pp) < r)


func _karar(d) -> int:
	t += 1
	if d == null or not is_instance_valid(d) or _oyuncu(d) == null or d.tamam:
		return START if t % 30 < 2 else 0
	if d != dunya:
		_yeni_bolum(d)
	if d.gecit_sayisi != _gecit_sayisi:
		# Açılan tek yönlü yollar eski inişleri değiştirebilir.
		_gecit_sayisi = d.gecit_sayisi
		# Denetçi önceki sıçramaların düğüm kimliğini bölüm sonuna kadar kullanır.
		for dugum in harita.dugumler.values():
			dugum.kenar = null
		harita.ceza.clear()
		plan = []
		yapilan = null
		_pencere_bakildi.clear()
	_salter_bak(d)
	var p = _oyuncu(d)
	if not p.canli():
		yapilan = null
		plan = []
		return 0
	if BotOrtak.patron_var(d):
		son_ilerleme = t
		yapilan = null
		plan = []
		return pilot.karar(d)
	if d.tekne != null and d.tekne.gidiyor(d.frame):
		son_ilerleme = t
		return _tekne_karar(d, p)
	if d.gucler and d.mevzi.dovus():          # RASTGELE KOŞU: kilitli kapı, baskın dalgaları
		son_ilerleme = t
		plan = []
		if yapilan == null or p.is_on_floor():
			yapilan = null
			return d.mevzi.bot(p, _en_yakin(d, BotOrtak.op(p)), t)
	if p.global_position.x >= harita.hedef_x:
		son_ilerleme = t
		return pilot.karar(d)
	if p.is_on_floor() and yapilan == null and _kiris_geliyor(d, p):
		son_ilerleme = t
		return DOWN | (B if t & 2 else 0)
	# v5.53: kısa boylu yengeç: ayakta ateş üstünden geçer; yakında yengeç varsa eğilip ateş eder
	if not yengec_kapali and p.is_on_floor() and yapilan == null and (_yengec_top < 900 or absf(p.global_position.x - _yengec_x) > 48.0):
		var yg = _yakin_yengec(d, p)
		if yg != null:
			var yid: int = yg.get_instance_id()
			_yengec_sure[yid] = int(_yengec_sure.get(yid, 0)) + 1
			if absf(p.global_position.x - _yengec_x) > 48.0:
				_yengec_x = p.global_position.x
				_yengec_top = 0
			_yengec_top += 1
			son_ilerleme = t
			# Yön + aşağı çapraz koşudur. Önce dön, sonra gerçekten çömel.
			var solda: bool = yg.global_position.x < p.global_position.x
			if p.sola != solda:
				return LEFT if solda else RIGHT
			return DOWN | (B if t & 2 else 0)
	if t - son_ilerleme > 360 and t % 15 == 0 and not harita.ara_hedef.is_finite() and yapilan == null and not _onceki_a and p.is_on_floor():
		_alternatif_sicra(p)
	var bits := _yuru(d, p)
	bits = _savas(d, p, bits)
	if yapilan != null and yapilan.e.tip == "tirman":
		bits = (bits & B) | int(yapilan.e.yon)
	_takilma(d, p)
	if iz_yaz and t - son_ilerleme > 600 and t % 60 == 0:
		print("BOT bekliyor dur=%s akt=%d pc=%s fizik=%s bits=%d plan0=%s p=%s v=%s bekle=%d" % [str(d.duraklatildi), d.aktorler.process_mode, str(p.can_process()), str(p.is_physics_processing()), bits, str([plan[0].tip, plan[0].get("kalkis", -1), plan[0].to]) if not plan.is_empty() else "-",
			str(p.global_position), str(p.velocity), _bekle])
	return bits


## 12.51: yolu kesen ilk kapalı kapının şalteri ara hedeftir.
func _salter_bak(d) -> void:
	var yer := Vector2.INF
	var en := INF
	for k in d.get_tree().get_nodes_in_group("salter_kapi"):
		if k.dunya == d and not k.acik and k.position.x < en:
			en = k.position.x
			yer = k.salter
	if yer != harita.ara_hedef:
		harita.ara_hedef = yer
		en_iyi_kalan = INF
		if yapilan == null:
			plan = []


func _kiris_geliyor(d, p) -> bool:
	for e in BotOrtak.dusmanlar(d):
		if e.tur != "kiris":
			continue
		if e._evre == 1 or (e._evre == 2 and e.global_position.x > p.global_position.x - 30.0):
			return true
	return false


func _yeni_bolum(d) -> void:
	dunya = d
	harita = YolHaritasi.new(d)
	harita.hedef_x = _hedef(d)
	plan = []
	yapilan = null
	en_iyi_kalan = INF
	son_ilerleme = t
	_dusman_bekle = {}
	_yengec_sure = {}
	fizik_farki = 0
	dar_adaylar = []
	_pencere_bakildi = {}


func _hedef(d) -> float:
	var bx := -1.0
	for s in d._yerler:
		if str(s.tur).begins_with("boss_") and s.tur != "boss_gun":
			bx = maxf(bx, s.pos.x)
	if bx > 0:
		return bx - 150.0
	if d.end_x > 0:
		return d.end_x
	return d.level_size.x - 48.0


# ------------------------------------------------------------- yürümek --

func _yuru(d, p) -> int:
	if yapilan != null:
		return _hamle_devam(d, p)
	if p.dm.ad == "merdiven":
		# yukarı ateş ederken merdivene tutundu: sıradaki iş tırmanmaksa sürdür
		for i in mini(2, plan.size()):
			if plan[i].tip == "tirman" and absf(plan[i].kalkis - p.global_position.x) < 8.0:
				yapilan = {"e": plan[i], "k": 0, "bas": plan_bas}
				plan = plan.slice(i)
				return plan[0].yon
		return A
	if not p.is_on_floor():
		if not plan.is_empty() and plan[0].tip == "dus":
			_dus_basladi(plan[0], plan_bas)
			return _hamle_devam(d, p)
		return _havada(d, p)
	var k := harita.dugum(p.global_position.x, p.global_position.y)
	if _hareketli_zeminde(p) and plan.is_empty() and harita.kenarlar(k).is_empty():
		# asansörde / kayan platformda, buradan hamle yok: binip bekle
		# (yer kaydedilmesin, platform başka bir yerdeyken yeniden bakılır)
		harita.dugumler.erase(k)
		son_ilerleme = t
		return 0
	if not plan.is_empty() and plan_bas != k and k == plan[0].to:
		_ilerle(k)
	if plan.is_empty() or plan_bas != k:
		var t:= Olcum.basla()
		_planla(k)
		Olcum.bitir("BOT plan", t, 1.0)
	if plan.is_empty():
		if harita.dugumler[k].x >= harita.hedef_x:
			return pilot.karar(d)
		# Hücre merkezinin altında boşluk varken oyuncunun bir ayağı hâlâ
		# kenara basabilir. Gerçek konumdan fizik ile doğrulanmış inişi dene.
		if not _onceki_a:
			_alternatif_sicra(p)
			if yapilan != null:
				return _hamle_devam(d, p)
		return _yol_yok(d, p)
	var e: Dictionary = plan[0]
	match e.tip:
		"yuru", "dus":
			return e.yon
		"tirman":
			var dxm: float = e.kalkis - p.global_position.x
			if absf(dxm) > 1.0:
				return RIGHT if dxm > 0 else LEFT
			yapilan = {"e": e, "k": 0, "bas": k}
			return e.yon
		_:
			var dx: float = e.kalkis - p.global_position.x
			if absf(dx) <= 6.0 and not _onceki_a:
				var f := harita.oyuncudan(p)
				f.ctrl = 0
				f._onceki = 0
				f.iz_tut = true
				var n := f.oyna(e.plan, 220)
				var tutar: bool = n >= 0 and harita.dugum(f.global_position.x, f.global_position.y) == e.to
				var iz: Array = f.iz.duplicate()
				harita.birak()
				if tutar:
					_pencere_bak(d, p, k, e)
					yapilan = {"e": e, "k": 0, "bas": k, "iz": iz}
					_bekle = 0
					return _hamle_devam(d, p)
			if absf(dx) > Oyuncu.kosu_hizi() / 120.0:
				var yon := RIGHT if dx > 0 else LEFT
				if not _kenardan_duser(p, yon):
					return yon
			if _onceki_a:
				return 0
			_bekle += 1
			if _bekle > 55:
				_bekle = 0
				_ceza(k, e.to, 400.0)
				plan = []
			return 0


func _hareketli_zeminde(p) -> bool:
	for i in p.get_slide_collision_count():
		var c: KinematicCollision2D = p.get_slide_collision(i)
		if c.get_normal().y < -0.5 and c.get_collider() is HareketliZemin and not c.get_collider().tur == "bant":
			return true
	return false


func _pencere_bak(d, p, k: int, e: Dictionary) -> void:
	if e.tip != "zipla" or e.atil:
		return
	var key := "%d>%d" % [k, e.to]
	if _pencere_bakildi.has(key):
		return
	_pencere_bakildi[key] = true
	var pw := harita.pencere(e, k)
	if pw.w < DAR_PENCERE:
		dar_adaylar.append({"bas": k, "e": e, "w": pw.w, "olumcul": pw.olumcul, "y": p.global_position.y,
			"kare": d.frame, "resim": denetci._ekran_resmi(d) if denetci else ""})


func _kenardan_duser(p, yon: int) -> bool:
	var f := harita.oyuncudan(p)
	f.adim(yon)
	f.adim(yon)
	var sonuc := not f.yerde() or f.olum != ""
	harita.birak()
	return sonuc


# Düğümler arasında kararsız kalındığında gerçek konumdan güvenli bir
# iniş ara. Oyuncuya yalnızca tuş gönder, takılma sayacına dokunma.
func _alternatif_sicra(p) -> void:
	# Bazı merdivenlerde bir hücre sağa savrulmak yolu kapatabiliyor.
	# Tekrar merkeze yürü ve normal tırmanma komutunu kullan.
	var ayak: Vector2 = p.global_position
	var hucre := Vector2i(floori(ayak.x / 16.0), floori((ayak.y - 7.0) / 16.0))
	for kayma in [0, -1, 1, -2, 2]:
		var aday := hucre + Vector2i(kayma, 0)
		if not dunya.fizik.merdiven.has(aday):
			continue
		var x := 16.0 * aday.x + 8.0
		if absf(ayak.x - x) > 6.0:
			if x > dunya.cam.x + 12.0:
				var yon := LEFT if x < ayak.x else RIGHT
				plan = []
				yapilan = {"e": {"tip": "merdivene_git", "yon": yon, "x": x}, "k": 0, "bas": -1}
				return
			continue
		var ust := aday.y
		while dunya.fizik.merdiven.has(Vector2i(aday.x, ust)):
			ust -= 1
		plan = []
		yapilan = {"e": {"tip": "tirman", "yon": UP, "plan": [[0, UP]],
				"to": harita.dugum(x, ust * 16.0 + FizikKurucu.YUZEY)}, "k": 0, "bas": -1}
		return
	for pl in [[[0, RIGHT | A], [1, RIGHT]], [[0, RIGHT | A], [1, RIGHT], [14, RIGHT | DASH], [15, RIGHT]],
			[[0, A], [8, RIGHT]], [[0, RIGHT | A], [1, RIGHT], [24, 0]]]:
		var f := harita.oyuncudan(p)
		var n := f.oyna(pl, 220)
		var pos := f.global_position
		harita.birak()
		if n > 0 and pos.x > p.global_position.x + 16 and pos.y < p.global_position.y + 70:
			plan = []
			yapilan = {"e": {"tip": "kurtar", "plan": pl, "to": harita.dugum(pos.x, pos.y)}, "k": 0, "bas": -1}
			return


func _havada(d, p) -> int:
	var secenek := [[[0, 0]], [[0, LEFT]], [[0, RIGHT]]]
	if not p.havada_atildi and p.atil_bekleme <= 0.0 and p.dm.ad != "atil":
		secenek.append([[0, LEFT | DASH], [1, LEFT]])
		secenek.append([[0, RIGHT | DASH], [1, RIGHT]])
	var en_iyi = null
	var en_iyi_puan := INF
	for pl in secenek:
		var f := harita.oyuncudan(p)
		var n := f.oyna(pl, 240)
		var fx := f.global_position.x
		var fy := f.global_position.y
		harita.birak()
		if n < 0:
			continue
		var puan: float = maxf(0.0, harita.hedef_x - fx) + n * 0.2
		if puan < en_iyi_puan:
			en_iyi_puan = puan
			en_iyi = {"tip": "kurtar", "plan": pl, "to": harita.dugum(fx, fy)}
	if en_iyi == null:
		return 0
	plan = []
	yapilan = {"e": en_iyi, "k": 0, "bas": -1}
	return _hamle_devam(d, p)


func _planla(k: int) -> void:
	plan = harita.yol(k)
	plan_bas = k
	if iz_yaz:
		var dd: Dictionary = harita.dugumler[k]
		print("BOT plan dugum=%d (%.1f,%.1f) kenar=%s yol=%d" % [k, dd.x, dd.y,
			str(harita.kenarlar(k).map(func(e): return [e.tip, e.to, int(e.inis.x), int(e.inis.y)])), plan.size()])
	kalan = 0.0
	for e in plan:
		kalan += e.maliyet
	if not plan.is_empty():
		yol_yok_kare = 0
		_ilerleme_bak()


func _ilerle(k: int) -> void:
	kalan -= plan[0].maliyet
	plan.pop_front()
	plan_bas = k
	_ilerleme_bak()


func _ilerleme_bak() -> void:
	if kalan < en_iyi_kalan - 8.0:
		en_iyi_kalan = kalan
		son_ilerleme = t


func _hamle_devam(d, p) -> int:
	var y: Dictionary = yapilan
	var e: Dictionary = y.e
	var bits := 0
	if e.tip == "merdivene_git":
		y.k += 1
		if y.k > 40 or absf(p.global_position.x - e.x) < 1.0:
			yapilan = null
			return 0
		return e.yon
	if e.tip == "yuru":
		yapilan = null
		return e.yon
	var j: int = y.k
	if y.has("iz") and j >= 1 and j - 1 < y.iz.size():
		var beklenen: Vector2 = y.iz[j - 1]
		if beklenen.distance_to(p.global_position) > 0.6:
			fizik_farki += 1
			if denetci:
				denetci.fizik_farki(d, beklenen, p.global_position, e)
			if iz_yaz:
				print("BOT %d FIZIK FARKI beklenen %s gercek %s (k=%d)" % [d.frame, str(beklenen), str(p.global_position), j])
			y.erase("iz")
	var plan_: Array = e.plan if e.has("plan") else []
	for s in plan_:
		if s[0] <= y.k:
			bits = s[1]
	y.k += 1
	if y.k > 2 and p.is_on_floor() and p.dm.ad == "oyun":
		var simdi := harita.dugum(p.global_position.x, p.global_position.y)
		yapilan = null
		if simdi == e.to and not plan.is_empty() and plan[0].to == e.to:
			_ilerle(simdi)
		else:
			if simdi != e.to:
				_ceza(y.bas, e.to, 250.0)
			plan = []
		return 0
	if y.k > (900 if e.tip == "tirman" else 260):
		yapilan = null
		plan = []
	return bits


func _dus_basladi(e: Dictionary, k: int) -> void:
	var plan_: Array = [[0, e.yon]]
	for h in e.hava:
		plan_.append(h)
	yapilan = {"e": {"tip": "dus", "plan": plan_, "to": e.to}, "k": 0, "bas": k}


func _ceza(a: int, b: int, c: float) -> void:
	var key := "%d>%d" % [a, b]
	harita.ceza[key] = float(harita.ceza.get(key, 0.0)) + c


func _yol_yok(d, p) -> int:
	yol_yok_kare += 1
	if yol_yok_kare == 1 and denetci:
		denetci.bulgu(d, "YOL BULUNAMADI", 2,
			"Bot buradan bölüm sonuna giden bir yol bulamadı (çıkmaz yer ya da ulaşılamayan bölge olabilir).",
			p.global_position)
	if yol_yok_kare > 240:
		_isinla(d, p, "yol bulunamadı")
		yol_yok_kare = 0
		return 0
	return pilot.karar(d)


# ----------------------------------------------------------- dövüşmek --

func _savas(d, p, bits: int) -> int:
	var basiyor_a := (bits & A) != 0
	if t & 2:
		bits |= B
	var pp := BotOrtak.op(p)
	var hedef = _en_yakin(d, pp)
	if hedef == null:
		return bits
	var fark: Vector2 = hedef.global_position - pp
	if not basiyor_a:
		if fark.y < -28:
			bits |= UP
		elif fark.y > 28 and not p.suda and (bits & (LEFT | RIGHT) or not p.is_on_floor()):
			bits |= DOWN
	if yapilan == null and p.is_on_floor() and not basiyor_a and absf(fark.y) < 40 and absf(fark.x) < 120:
		var bakiyor: bool = (not p.sola) == (fark.x > 0)
		var id: int = hedef.get_instance_id()
		var sure: int = _dusman_bekle.get(id, 0)
		if bakiyor and hedef.can.kalan > 1 and sure < DUSMAN_BEKLE:
			_dusman_bekle[id] = sure + 1
			son_ilerleme += 1
			bits &= ~(LEFT | RIGHT)
	return bits


## v5.53: önümüzdeki 100 px içindeki (aynı zeminde) canlı yengeç.
func _yakin_yengec(d, p):
	var pp: Vector2 = p.global_position
	var best = null
	var bx := 100.0
	for e in BotOrtak.dusmanlar(d):
		if e.tur != "yaratik" or int(e.get("cins")) != 0 or not e.vurulabilir():
			continue
		var dx: float = absf(e.global_position.x - pp.x)
		if dx < bx and absf(e.global_position.y - pp.y) < 28.0 and int(_yengec_sure.get(e.get_instance_id(), 0)) < YENGEC_BEKLE:
			bx = dx
			best = e
	return best


func _en_yakin(d, pp: Vector2):
	var best = null
	var bd:= 1000000000.0
	for e in BotOrtak.dusmanlar(d):
		if not e.vurulabilir() or e.has_method("al") or e.can.zirhli:
			continue
		var s: Vector2 = e.global_position - d.cam
		if s.x < 0 or s.x > Dunya.VIEW.x or s.y < -16 or s.y > Dunya.VIEW.y + 16:
			continue
		var dist: float = (e.global_position - pp).length()
		if dist < bd:
			bd = dist
			best = e
	return best


# ---------------------------------------------------------- takılmamak --

func _takilma(d, p) -> void:
	if t - son_ilerleme < TAKILMA_KARE:
		return
	if iz_yaz:
		print("BOT TAKILDI p=%s cam=%s sinir=%s yapilan=%s plan=%d durum=%s yerde=%s patron=%s" % [str(p.global_position), str(d.cam),
			str(d.kamera.sinir_x), str(yapilan.e.tip) if yapilan else "-", plan.size(), p.dm.ad, str(p.is_on_floor()), str(d.patron)])
	if denetci:
		var neden := "Harita, kamera ya da bir engel oyuncuyu durduruyor olabilir (ya da bot bu geçişi beceremiyor)."
		var sx: float = p.global_position.x - d.cam.x
		if sx >= Dunya.VIEW.x - 22:
			neden = "Oyuncu ekranın sağ kenarına dayanmış ama kamera ilerlemiyor (kamera durağı ya da kilit açılmıyor)."
		elif sx <= 22:
			neden = "Oyuncu ekranın sol kenarına dayanmış; geri dönmesi gereken bir yol olabilir (kamera geri gitmez)."
		denetci.bulgu(d, "İLERLEYEMEDİ", 2,
			"Bot burada %d saniye boyunca ilerleyemedi. %s" % [TAKILMA_KARE / 60, neden], p.global_position)
	_isinla(d, p, "takıldı")


func _isinla(d, p, neden: String) -> void:
	var to := Vector2(-1, -1)
	if plan.size() > 3:
		to = plan[mini(5, plan.size() - 1)].inis
	if to.x < 0:
		to = _sagdaki_zemin(d, p, p.global_position.x + 64.0)
	if to.x < 0:
		return
	if denetci:
		denetci.isinlandi(d, p.global_position, to, neden)
	d.isinla(to + Vector2(0, -2), p)
	yapilan = null
	plan = []
	en_iyi_kalan = INF
	son_ilerleme = t


func _sagdaki_zemin(d, p, x0: float) -> Vector2:
	var cx0 := floori(x0 / 16.0)
	var en_iyi := Vector2(-1, -1)
	var en_iyi_d:= 1000000000.0
	for cx in range(cx0, mini(cx0 + 20, d.gw)):
		for cy in range(1, d.gh):
			var c: int = d.col_at(cx * 16 + 8, cy * 16 + 8)
			var ust: int = d.col_at(cx * 16 + 8, cy * 16 - 8)
			var ust2: int = d.col_at(cx * 16 + 8, cy * 16 - 24)
			if c != 0 and not (d.asit and c == 4) and ust == 0 and ust2 == 0 \
					and d.fizik.lav[(cy - 1) * d.gw + cx] == 0:
				var pt := Vector2(cx * 16 + 8, d.fizik.zemin_y(cx * 16 + 8, cy * 16))
				var dd := absf(pt.y - p.global_position.y) + (cx - cx0) * 4.0
				if dd < en_iyi_d:
					en_iyi_d = dd
					en_iyi = pt
		if en_iyi.x >= 0 and cx > cx0 + 2:
			break
	return en_iyi


# ------------------------------------------------- v5.3: teknede ----

## Nehirde tekne yoldayken: güvertede bir yerde dur, kütüklerin üstünden
## zıpla, sarmaşıkların altına yat, alçaktakileri (mayın, bot) yatarak,
## yüksektekileri yukarı nişanla vur.
func _tekne_karar(d, p) -> int:
	var tk = d.tekne
	var v: float = tk.hiz(d.frame)
	var px: float = p.global_position.x
	var bits := 0
	if t & 2:
		bits |= B
	var yerde: bool = p.is_on_floor()
	# havadayken zıplamayı basılı tut (tam yükseklik)
	if not yerde:
		if p.velocity.y < 0.0:
			bits |= A
		return bits
	var zipla := false
	var yat := false
	for e in BotOrtak.dusmanlar(d):
		if not is_instance_valid(e):
			continue
		if e.tur == "kutuk":
			var dx: float = (e.global_position.x - 7.0) - (px + 5.0)
			var bas: float = v * 0.12 + 3.0
			if dx >= bas and dx <= bas + 9.0:
				zipla = true
		elif e.tur == "dal":
			var x0: float = e.global_position.x + 4.0
			if px + 8.0 > x0 - v * 0.35 - 6.0 and px - 8.0 < x0 + 64.0:
				yat = true
	if zipla and not yat:
		return bits | A
	if yat:
		return bits | DOWN
	# güvertede yerini koru (ortanın biraz önü)
	var hedef_x: float = tk.global_position.x + 78.0
	var hedef = _en_yakin(d, BotOrtak.op(p))
	if hedef != null:
		var fark: Vector2 = hedef.global_position - BotOrtak.op(p)
		if fark.x < -12.0 and p.sola == false:
			return bits | LEFT
		if fark.x > 12.0 and p.sola:
			return bits | RIGHT
		if fark.y > 8.0 and absf(fark.x) > 30.0:
			return bits | DOWN
		if fark.y < -28.0:
			bits |= UP
			if absf(fark.x) > absf(fark.y) * 0.6:
				bits |= (RIGHT if fark.x > 0 else LEFT)
			return bits
	if px < hedef_x - 6.0:
		bits |= RIGHT
	elif px > hedef_x + 6.0:
		bits |= LEFT
	return bits
