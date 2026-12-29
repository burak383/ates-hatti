## 12.79: eğitim bölümlerin içinde değil, ilk oyundan önce açılan düşmansız alanda (Main oyun_modu "egitim");
## bütün görevler bitince alan kapanır, seçilen bölüm başlar. Mola menüsünden atlanabilir.
## 12.36: soğutma ve sektirme oynayarak öğretilir: görevin yanında gösteri (Tanitim) döner, alıştırma mermisi can yakmaz.
## v3.6: training tasks for a new player: short tasks shown one by one
## under the HUD ("ZIPLA  Z / A"...), each ticked off as soon as the player
## does it (in any order), with a sound and a little score. When all are
## done: "TEMEL EĞİTİM TAMAM!" and they do not come again (AYARLAR >
## EĞİTİM turns them back on). Both players' moves count in co-op.
## v5 motoru: eğitim görevleri (eski game/egitim.gd), oyuncuyu Dunya'dan okur.
class_name EgitimGorevleri
extends Node2D

## [id, task, buttons]
const GOREVLER := [
	["ilerle", "İLERLE", "> / SOL ÇUBUK"],
	["zipla", "ZIPLA", "Z / A"],
	["ates", "ATEŞ ET", "X / X"],
	["yukari", "YUKARI NİŞAN AL", "YUKARI + ATEŞ"],
	["yat", "YERE YAT", "{asagi}"],
	["turbo", "TURBO ATEŞ", "V / B (BASILI)"],
	["atil", "ATIL, MERMİDEN KAÇ", "C / LB-RB"],
	["sektir", "MERMİYİ GERİ GÖNDER", "DEĞERKEN C / LB-RB"],
	["sogut", "SİLAHI ISIT", "ATEŞİ BASILI TUT"],
	["silah", "İKMAL SANDIĞINI KIR, SİLAH AL", "ATEŞ"],
]
const PUAN := 100
const DOKUN_IPUCU := {
	"ilerle": "KOLU SAĞA İT", "zipla": "SARI OKA DOKUN", "ates": "TÜFEKLİ DÜĞME",
	"atil": "MAVİ ÇİFT OK", "yat": "KOLU AŞAĞI ÇEK", "yukari": "KOL YUKARI + ATEŞ",
	"silah": "SANDIĞA ATEŞ ET", "sogut": "ATEŞİ BASILI TUT", "sektir": "MERMİ DEĞERKEN MAVİ ÇİFT OK"
}
## Dokunmatikte parlayan denetim
const VURGU := {"ilerle": "stick", "zipla": "zipla", "ates": "ates", "yukari": "stick", "yat": "stick", "turbo": "ates", "atil": "atil",
	"sektir": "atil", "sogut": "ates", "silah": "ates"}
## Silah kilitlenince soğutma görevinin yazısı değişir: [görev, tuş, dokunmatik]
const SOGUT := ["ŞİMDİ SOĞUT", "İŞARET YEŞİLE GELİNCE ATEŞ", "YEŞİLDE ATEŞE DOKUN"]
const ALISTIRMA := 200        # alıştırma mermileri arası (kare)
const BOY := Vector2(140, 29)
const KUCUK := 0.8            # yazı ve gösteri küçültmesi
const GOSTERI := Vector2(118, 46) * 0.63

var dunya
var yapildi := {}
var simdi := 0                # index of the task on show
var t := 0
var tik := 0                  # frames of the tick animation (a task just done)
var bitis := 0                # frames of the "all done" banner
var _bas_x := -1.0
var _yat := 0
var _ates0 := 0
var _bekleme := 0             # v3.7: frames the current task has been waiting
const SILAH_SURE := 2400      # the weapon task gives way after 40 s (no capsule came)
var _yazi: Yazi
var _tus: Yazi
var _ilerleme: Yazi
var _gosteri: Tanitim          # soğutma ve sektirme görevinin yanındaki gösteri


## Düz, tehlikesiz alan: sonunda ikmal sandığı.
static func alan() -> Node2D:
	return preload("res://oyun/dunya/yan_hat.gd").zemin("gunbatimi", "bolum1", "EĞİTİM", 44, [[17, 9, 5]],
		[[1, 11, "h"], [9, 11, "b"], [13, 11, "y"], [24, 11, "o"], [28, 11, "a"], [34, 11, "2"], [40, 11, "y"]], -1)


func kur(d) -> void:
	dunya = d
	dunya.end_x = 0.0      # alan sağ kenardan değil görevler bitince kapanır
	var lv = d
	_ates0 = lv.atis
	_yazi = _yeni_yazi(Color("fff2a0"))
	_tus = _yeni_yazi(Color("ffc868"))
	_ilerleme = _yeni_yazi(Color(0.75, 0.68, 0.9))
	_sonraki()


func _yeni_yazi(c: Color) -> Yazi:
	var y := Yazi.new()
	y.color = c
	add_child(y)
	return y


func _sonraki() -> void:
	simdi = -1
	for i in GOREVLER.size():
		if GOREVLER[i][0] == "turbo" and Dil.dokunmatik and not yapildi.has("turbo"):
			yapildi["turbo"] = true      # v5.53: dokunmatikte turbo düğmesi yok; görev sessizce geçilir
		if not yapildi.has(GOREVLER[i][0]):
			simdi = i
			break
	var ad: String = GOREVLER[simdi][0] if simdi >= 0 else ""
	for p in dunya.oyuncular:
		p.tabanca.alistirma = ad == "sogut"
	Dokunmatik.vurgu = VURGU.get(ad, "")
	if _gosteri:
		_gosteri.queue_free()
		_gosteri = null
	if ad in ["sogut", "sektir"]:
		_gosteri = Tanitim.new(ad, Rect2(4 + BOY.x, _y0(), 118, 46))
		_gosteri.scale = Vector2.ONE * 0.63
		_gosteri.kim = Gorunum.secili(1)
		add_child(_gosteri)
	if simdi < 0:
		bitis = 90
		Ayar.egitim_bitti = true
		Ayar.kaydet()
		dunya.hud.show_note("TEMEL EĞİTİM TAMAM! İYİ ŞANSLAR, ASKER")
		dunya.ses("extra_life")


func _physics_process(_delta: float) -> void:
	if dunya == null or dunya.duraklatildi or dunya.tamam:
		visible = false
		return
	dunya.hud.not_y = _y0() + 40.0 if simdi >= 0 else 52.0   # notes go under the panel
	t += 1
	if Dil.dokunmatik and simdi >= 0 and tik == 0 and GOREVLER[simdi][0] == "turbo":
		_sonraki()
	if simdi >= 0 or tik > 0:
		_bak()
	# v3.7: no capsule in sight for long: drop the weapon task (no points)
	if simdi >= 0 and tik == 0 and (GOREVLER[simdi][0] in ["silah", "sogut", "sektir"] or (Dil.dokunmatik and GOREVLER[simdi][0] in ["yat", "atil", "yukari"])):
		_bekleme += 1
		# v5.62: dokunmatikte yat / atıl / yukarı görevi 25 sn'de takılı kalırsa sessizce geçilir
		if Dil.dokunmatik and GOREVLER[simdi][0] in ["yat", "atil", "yukari"]:
			if _bekleme > 1500:
				yapildi[GOREVLER[simdi][0]] = true
				_bekleme = 0
				_sonraki()
		elif _bekleme > SILAH_SURE * (2 if GOREVLER[simdi][0] == "sogut" else 1) \
				or (GOREVLER[simdi][0] == "sogut" and not Ayar.isi_sistemi):
			yapildi[GOREVLER[simdi][0]] = true
			_bekleme = 0
			_sonraki()
	else:
		_bekleme = 0
	if tik > 0:
		tik -= 1
		if tik == 0:
			_sonraki()
	if bitis > 0:
		bitis -= 1
		if bitis == 0:
			dunya.bolum_bitti()
			queue_free()
			return
	_guncelle()
	queue_redraw()


func _exit_tree() -> void:
	Dokunmatik.vurgu = ""


## Sektirme görevi: ağır bir mermi önden gelir. Can yakmaz, atılmanın her anında geri döner.
func _alistirma() -> void:
	var o = dunya.oyuncular[0]
	if t % ALISTIRMA != 60 or not o.canli() or not o.is_on_floor():
		return
	var yon := -1.0 if o.sola else 1.0
	var m: DusmanMermisi = dunya.dusman_mermisi(o.global_position + Vector2(yon * 170.0, -19.0), Vector2(-yon * 84.0, 0.0), "alistirma")
	if m:
		m.set_meta("alistirma", true)


func _bak() -> void:
	if simdi >= 0 and tik == 0 and GOREVLER[simdi][0] == "sektir":
		_alistirma()
	for p in dunya.oyuncular:
		if not p.canli():
			continue
		var g: Girdi = p.girdi
		if _bas_x < 0:
			_bas_x = p.global_position.x
		if p.global_position.x - _bas_x > 64:
			_yap("ilerle")
		if p.zipliyor and not p.is_on_floor():
			_yap("zipla")
		if g.basili(Girdi.TURBO) and g.basili(Girdi.ATES):
			_yap("turbo")
		if p.dm.ad == "atil":
			_yap("atil")
		if p.silah_no != Silahlar.NORMAL or p.hizli:
			_yap("silah")
		if p.tabanca.bosaltti:
			_yap("sogut")
		if p.sektirdi:
			_yap("sektir")
		if g.basili(Girdi.YUKARI) and (g.yeni_basildi(Girdi.ATES) or (Ayar.otomatik_ates and g.basili(Girdi.ATES))):
			_yap("yukari")
		# v5.62: dokunmatikte joystick'i tam aşağı tutmak zor (hafif yana kayınca yatay girdi "yat"ı
		# bozuyordu, görev hiç bitmiyordu): ASAĞI yerdeyken 12 kare basılı tutmak yeter.
		var yatti: bool = p.yatiyor() or (Dil.dokunmatik and p.dm.ad == "oyun" and p.is_on_floor() \
				and not p.suda and g.basili(Girdi.ASAGI))
		if yatti:
			_yat += 1
			if _yat > 12:
				_yap("yat")
		else:
			_yat = 0
	if dunya.atis > _ates0:
		_yap("ates")


func _yap(id: String) -> void:
	if yapildi.has(id):
		return
	yapildi[id] = true
	dunya.puan_ekle(PUAN)
	if simdi >= 0 and GOREVLER[simdi][0] == id:
		tik = 50
		dunya.ses("task")
		dunya.yazi("GÖREV TAMAM +%d" % PUAN, dunya.oyuncular[0].global_position + Vector2(0, -54), Color("9aff8a"))


func _guncelle() -> void:
	visible = not dunya.duraklatildi and dunya.patron == null
	var gorunur := simdi >= 0
	_yazi.visible = gorunur
	_tus.visible = gorunur
	_ilerleme.visible = gorunur
	if not gorunur:
		return
	var g: Array = GOREVLER[simdi]
	var kilitli: bool = g[0] == "sogut" and dunya.oyuncular.any(func(p) -> bool: return p.tabanca.kilit > 0.0)
	_yazi.text = SOGUT[0] if kilitli else g[1]
	_tus.text = (SOGUT[2] if kilitli else DOKUN_IPUCU.get(g[0], g[2])) if Dil.dokunmatik else (SOGUT[1] if kilitli else g[2])
	if Dil.dokunmatik:      # bölüm adıyla aynı anda açılmaz
		visible = visible and t >= 82
	_ilerleme.text = "%d/%d" % [yapildi.size(), GOREVLER.size()]
	var y := _y0()
	_ilerleme.position = Vector2(BOY.x - 3, y + 2)
	_ilerleme.hiza = Yazi.Hiza.SAG
	_ilerleme.scale = Vector2.ONE * KUCUK
	_yazi.position = Vector2(20, y + 2)
	_tus.position = Vector2(20, y + 12)
	_yazi.scale = Vector2.ONE * minf(KUCUK, (BOY.x - 46.0) / maxf(1.0, Yazi.width_of(_yazi.text)))
	_tus.scale = Vector2.ONE * minf(KUCUK, (BOY.x - 24.0) / maxf(1.0, Yazi.width_of(_tus.text)))
	_yazi.color = Color("9aff8a") if tik > 0 else Color("fff2d0")


## Under the HUD; slides in when a new task comes.
func _y0() -> float:
	return 46.0


func _draw() -> void:
	if simdi < 0:
		return
	var y := _y0()
	var en := BOY.x + (GOSTERI.x + 4.0 if _gosteri else 0.0)
	CizHD.levha(self, Rect2(4, y, en, BOY.y), Color(0.10, 0.15, 0.25, 0.92), Color(0.03, 0.05, 0.11, 0.92), 4.0, Color("ffb45a"), 0.8)
	# ilerleme: her göreve bir göz
	var w := (BOY.x - 16.0) / GOREVLER.size()
	for i in GOREVLER.size():
		draw_rect(Rect2(12 + i * w, y + 24, w - 2.0, 2), Color("5fe08a") if yapildi.has(GOREVLER[i][0]) else (Color("ffb45a") if i == simdi else Color("33425f")))
	# yapılınca tik
	var c := Vector2(12, y + 11)
	HudHD.daire(self, c, 4.8, Color("ffb45a") if tik == 0 else Color("5fe08a"))
	HudHD.daire(self, c, 4.0, Color("16203a"))
	if tik > 0:
		HudHD.cizgi(self, PackedVector2Array([c + Vector2(-2.4, 0), c + Vector2(-0.5, 2.1), c + Vector2(2.7, -2.3)]), Color("8affa8"), 1.4)
	elif Erisim.bit(t, 4) == 0:
		HudHD.daire(self, c, 1.7, Color("ffd79a"))
