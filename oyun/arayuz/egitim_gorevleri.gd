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
	["silah", "İKMAL SANDIĞINI KIR, SİLAH AL", "ATEŞ"],
	["sogut", "ISINAN SİLAHI SOĞUT", "KİLİTLENİNCE YEŞİLDE ATEŞ"],
]
const PUAN := 100
const DOKUN_IPUCU := {
	"ilerle": "KOLU SAĞA İT", "zipla": "SARI OKA DOKUN", "ates": "KIRMIZI ŞİMŞEK",
	"atil": "MAVİ ÇİFT OK", "yat": "KOLU AŞAĞI ÇEK", "yukari": "KOL YUKARI + ŞİMŞEK",
	"silah": "SANDIĞA ATEŞ ET", "sogut": "YEŞİLDE ŞİMŞEĞE DOKUN"
}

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


func kur(d) -> void:
	dunya = d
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
	if simdi < 0:
		bitis = 240
		Ayar.egitim_bitti = true
		Ayar.kaydet()
		dunya.hud.show_note("TEMEL EĞİTİM TAMAM! İYİ ŞANSLAR, ASKER")
		dunya.ses("extra_life")


func _physics_process(_delta: float) -> void:
	if dunya == null or dunya.duraklatildi or dunya.tamam:
		visible = false
		return
	dunya.hud.not_y = 88.0 if simdi >= 0 else 52.0   # notes go under the panel
	t += 1
	if Dil.dokunmatik and simdi >= 0 and tik == 0 and GOREVLER[simdi][0] == "turbo":
		_sonraki()
	if simdi >= 0 or tik > 0:
		_bak()
	# v3.7: no capsule in sight for long: drop the weapon task (no points)
	if simdi >= 0 and tik == 0 and (GOREVLER[simdi][0] in ["silah", "sogut"] or (Dil.dokunmatik and GOREVLER[simdi][0] in ["yat", "atil", "yukari"])):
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
			queue_free()
	_guncelle()
	queue_redraw()


func _bak() -> void:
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
	_yazi.text = g[1]
	_tus.text = DOKUN_IPUCU.get(g[0], g[2]) if Dil.dokunmatik else g[2]
	if Dil.dokunmatik:
		# Başlık ile aynı anda üç panel açma. Görevler ilk kareden itibaren sayılır.
		visible = t >= 82 and dunya.patron == null and not dunya.duraklatildi
		_ilerleme.visible = false
		_yazi.position = Vector2(12, 40)
		_tus.position = Vector2(12, 53)
		_yazi.color = Color("98ffd6") if tik > 0 else Color("f3f6ff")
		_tus.color = Color("ffcc75")
		return
	_ilerleme.text = "EĞİTİM %d/%d" % [yapildi.size(), GOREVLER.size()]
	var y := _y0()
	_ilerleme.position = Vector2(10, y + 2)
	_yazi.position = Vector2(26, y + 15)
	_tus.position = Vector2(26, y + 28)
	_yazi.color = Color("9aff8a") if tik > 0 else Color("fff2a0")


## Under the HUD; slides in when a new task comes.
func _y0() -> float:
	return 34.0


func _draw() -> void:
	if simdi < 0:
		return
	var y := _y0()
	var w := 34.0 + maxf(Yazi.width_of(_yazi.text), Yazi.width_of(_tus.text))
	if Dil.dokunmatik:
		var gen := maxf(100.0, w - 15.0)
		var c := Color("77e7e4") if tik > 0 else Color("ffbd63")
		draw_rect(Rect2(4, 37, gen, 31), Color(0.024, 0.039, 0.094, 0.80))
		draw_rect(Rect2(4, 37, 2, 31), c)
		var toplam := GOREVLER.size() - 1
		var adim := floorf((gen - 12) / toplam)
		var j := 0
		for e in GOREVLER:
			if e[0] == "turbo":
				continue
			draw_rect(Rect2(12 + adim * j, 65, adim - 2, 2), Color("62e4cd") if yapildi.has(e[0]) else Color("47516c"))
			j += 1
		return
	w = maxf(w, 176.0)
	# panel: dark, a warm stripe on the left
	draw_rect(Rect2(4, y, w, 44), Color(0.02, 0.01, 0.06, 0.7))
	draw_rect(Rect2(4, y, 2, 44), Color(1.0, 0.75, 0.35))
	draw_rect(Rect2(4, y, w, 1), Color(1.0, 0.85, 0.55, 0.6))
	draw_rect(Rect2(4, y + 43, w, 1), Color(0.55, 0.3, 0.2, 0.6))
	# progress pips
	for i in GOREVLER.size():
		var dolu := yapildi.has(GOREVLER[i][0])
		draw_rect(Rect2(w - 8 * GOREVLER.size() + i * 8, y + 5, 6, 4),
			Color("4ac850") if dolu else Color(0.25, 0.18, 0.32))
	# the box to tick
	var kx := 11.0
	var ky := y + 18
	draw_rect(Rect2(kx - 1, ky - 1, 11, 11), Color(0.03, 0.01, 0.06))
	draw_rect(Rect2(kx, ky, 9, 9), Color(0.2, 0.14, 0.3))
	if tik > 0:
		var c := Color("9aff8a")
		for i in 3:
			draw_rect(Rect2(kx + 1 + i, ky + 4 + i, 1, 2), c)
		for i in 5:
			draw_rect(Rect2(kx + 4 + i, ky + 6 - i, 1, 2), c)
	elif (t >> 4) & 1:
		draw_rect(Rect2(kx + 3, ky + 3, 3, 3), Color(1.0, 0.85, 0.5, 0.6))
