## v5.28: ÇELİK KAPLAN — binilebilen zırhlı araç (Metal Slug'daki tank gibi).
## Bazı açık hava bölümlerinde (Dunya.ARAC_BOLUM) düz bir zemine kendiliğinden
## konur. Binmek: yanındayken AŞAĞI, ya da üstüne zıplayıp inmek. İçerideyken
## oyuncu görünmez ve vurulmaz; hasarı araç alır (CAN). Kontroller:
##   SOL/SAĞ sür · ZIPLA hopla · ATEŞ makineli (namlu YUKARI ile yukarı /
##   çapraz, AŞAĞI ile çapraz aşağı döner) · ATIL top · AŞAĞI+ZIPLA in.
## Canı bitince oyuncuyu dışarı fırlatır, kısa süre sonra patlar ve
## çevresindeki düşmanlara vurur. Ekranın altına düşerse oyuncu da düşer.
## Bot koşularında ve meydan okumalarda konmaz (Dunya.arac_etkin).
class_name ZirhliArac
extends CharacterBody2D

const DOKU := [preload("res://assets/mekanik/arac_govde_0.png"),
	preload("res://assets/mekanik/arac_govde_1.png"),
	preload("res://assets/mekanik/arac_govde_2.png")]
const KULE := preload("res://assets/mekanik/arac_kule.png")

const CAN := 16
const HIZ := 78.0
const ZIPLA := -200.0
const YERCEKIMI := 500.0
const EN_HIZLI_DUSUS := 320.0
const VULKAN_ARA := 5                # kare
const TOP_BEKLEME := 0.75            # s
const PIVOT := Vector2(-2, -29)      # namlunun döndüğü yer (sağa bakarken)
const NAMLU_BOY := 15.0
# v5.42: kullanıcının tank sayfası. Gövde (arac_h_0..5), kule (arac_kule_0..5 / hasarlıda dumanlı
# arac_hasar_kule_0..3), dönen namlu (arac_namlu, açı kodla), top alevi (arac_alev_0..3) ve patlama +
# enkaz (arac_yik_0..7) ayrı katman. `true` yapılırsa eski 48x26 gövde + 24x13 kule + kodla namlu döner.
const ESKI_ARAC := false
const PIVOT_YENI := Vector2(15, -24)   # yeni namlunun kökü (kule ön yüzü, sağa bakarken)
const NAMLU_BOY_YENI := 18.0
const ALEV_KARE := 12                  # top alevi kaç kare görünür
const ENKAZ_SURE := 110                # patlamadan sonra enkaz kare sayısı (son 20 karede solar)
const KENAR := 26.0
const TEMAS_ARA := 30                # kare: düşman gövdesi ile temas hasarı arası
const EZME_ARA := 8
const PATLAMA_SURE := 42
const PATLAMA_YARICAP := 72.0

static var ilk_not := true

var dunya
var surucu = null
var can := CAN
var sola := false
var _namlu := 0.0                    # radyan (ekran: 0 sağ, -PI/2 yukarı)
var _vulkan_t := 0
var _top_t := 0.0
var _palet := 0.0
var _temas_t := 0
var _ezme_t := 0
var _flash := 0
var _tepme := 0.0
var _olu := false
var _patla_t := 0
var _bos_t := 999                    # inişten beri geçen kare (hemen geri binmesin)
var _yakin := false                  # binebilecek biri yanında mı (ok işareti)
var _t := 0
var _alan: Area2D
var _govde: Sprite2D
var _kule: Sprite2D
var _yeni := false                   # v5.42: yeni sprite katmanları
var _pivot := PIVOT
var _boy := NAMLU_BOY
var _namlu_s: Sprite2D
var _alev_s: Sprite2D
var _alev_t := 0
var _enkaz := -1                     # patlamadan sonraki enkaz karesi (-1: henüz patlamadı)


func _ready() -> void:
	collision_layer = 0
	collision_mask = Katman.maske([Katman.ZEMIN, Katman.PLATFORM, Katman.SU_ZEMIN])
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(36, 14)
	cs.shape = sh
	cs.position = Vector2(0, -7)
	add_child(cs)
	_alan = Kutular.alan(Rect2(-22, -34, 44, 34), 0, [Katman.DUSMAN_VURUS])
	add_child(_alan)
	_kule = Sprite2D.new()
	_kule.texture = KULE
	_kule.centered = false
	_kule.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_kule)
	_govde = Sprite2D.new()
	_govde.texture = DOKU[0]
	_govde.centered = false
	_govde.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_govde)
	_yeni = not ESKI_ARAC and Sprites.has("arac_h_0") and Sprites.has("arac_kule_0") and Sprites.has("arac_namlu")
	if _yeni:
		_pivot = PIVOT_YENI
		_boy = NAMLU_BOY_YENI
		# z sırası: gövde < namlu < kule < alev (namlunun kökü kulenin arkasında kalır)
		move_child(_govde, _kule.get_index())
		_namlu_s = Sprite2D.new()
		_namlu_s.centered = false
		_namlu_s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_namlu_s)
		move_child(_namlu_s, _kule.get_index())
		_alev_s = Sprite2D.new()
		_alev_s.centered = false
		_alev_s.visible = false
		_alev_s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_alev_s)
	z_index = 1
	if OS.has_environment("ARAC_CAN"):
		can = int(OS.get_environment("ARAC_CAN"))
	_yerlestir_cizim()


func surulu() -> bool:
	return surucu != null and is_instance_valid(surucu) and surucu.dm.ad == "arac"


func _physics_process(delta: float) -> void:
	_t += 1
	if _olu:
		_olum_isle(delta)
		return
	_bos_t += 1
	if _temas_t > 0:
		_temas_t -= 1
	if _ezme_t > 0:
		_ezme_t -= 1
	if _flash > 0:
		_flash -= 1
	_top_t -= delta
	_tepme = move_toward(_tepme, 0.0, delta * 20.0)
	velocity.y = minf(velocity.y + YERCEKIMI * delta, EN_HIZLI_DUSUS)
	if surulu():
		_sur(delta)
	else:
		surucu = null
		velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
		_binis_bak()
	move_and_slide()
	if surulu():
		var cam: Vector2 = dunya.cam
		global_position.x = clampf(global_position.x, cam.x + KENAR, cam.x + Dunya.VIEW.x - KENAR)
		_isabetler()
		if dunya.tamam:
			_in(true)
	# palet: ileri giderken öne, geri giderken arkaya döner
	_palet += velocity.x * (-1.0 if sola else 1.0) * delta / (4.0 if _yeni else 2.5)
	if global_position.y - dunya.cam.y > Dunya.VIEW.y + 6.0:
		_dustu()
		return
	if not _yeni and can <= CAN / 3 and _t % 9 == 0 and dunya.ekranda(global_position, 20.0):
		Parcacik.duman(global_position + Vector2(-8.0 if not sola else 8.0, -22), 1, Color(0.25, 0.25, 0.28, 0.7))
	_yerlestir_cizim()
	queue_redraw()


# ------------------------------------------------------------ sürüş ----
func _sur(delta: float) -> void:
	var g: Girdi = surucu.girdi
	var yx := g.yatay()
	if yx != 0.0:
		sola = yx < 0.0
	velocity.x = move_toward(velocity.x, yx * HIZ, 600.0 * delta)
	var yer := is_on_floor()
	# inme: AŞAĞI + ZIPLA
	if g.basili(Girdi.ASAGI) and g.yeni_basildi(Girdi.ZIPLA):
		_in(true)
		return
	if yer and g.yeni_basildi(Girdi.ZIPLA):
		velocity.y = ZIPLA
		dunya.ses("land")
	# nişan
	var ileri := PI if sola else 0.0
	var hedef := ileri
	if g.basili(Girdi.YUKARI):
		hedef = (-PI * 0.75 if sola else -PI * 0.25) if yx != 0.0 else -PI * 0.5
	elif g.basili(Girdi.ASAGI):
		hedef = PI * 0.75 if sola else PI * 0.25
	_namlu = rotate_toward(_namlu, hedef, 14.0 * delta)
	# makineli
	_vulkan_t -= 1
	if g.basili(Girdi.ATES) and _vulkan_t <= 0:
		_vulkan_t = VULKAN_ARA
		_ates(Silahlar.al(Silahlar.HIZLI), deg_to_rad(randf_range(-3.0, 3.0)), _t % 2 == 0)
	# top
	if g.yeni_basildi(Girdi.ATIL) and _top_t <= 0.0:
		_top_t = TOP_BEKLEME
		_ates(Silahlar.al(Silahlar.ROKET), 0.0, false)
		dunya.ses("cannon")
		_tepme = 3.0
		_alev_t = ALEV_KARE
		velocity.x -= 30.0 * (1.0 if not sola else -1.0) * cos(_namlu)
		GeriBildirim.arac_topu(dunya, surucu, Vector2.from_angle(_namlu))    # v5.32
		Parcacik.duman(_namlu_ucu(), 3, Color(0.7, 0.7, 0.7, 0.6))


func _namlu_ucu() -> Vector2:
	var p := Vector2(-_pivot.x if sola else _pivot.x, _pivot.y)
	return global_position + p + Vector2.from_angle(_namlu) * (_boy - _tepme)


func _ates(v: SilahVerisi, sapma: float, sesli: bool) -> void:
	if get_tree().get_nodes_in_group("oyuncu_mermisi_%d" % surucu.no).size() >= 14:
		return
	var yon := Vector2.from_angle(_namlu + sapma)
	var m := Mermi.new()
	m.position = _namlu_ucu()
	m.kur(dunya, surucu, v, yon, false)
	m.add_to_group("oyuncu_mermisi_%d" % surucu.no)
	dunya.aktorler.add_child(m)
	dunya.atis += 1
	if sesli:
		dunya.ses(v.ses)
	HDIsik.parla(m.position, v.renk, 0.6, 6, 0.9)


# ------------------------------------------------------------ biniş ----
func _binis_bak() -> void:
	_yakin = false
	if _bos_t < 45 or dunya.tamam:
		return
	for o in dunya.oyuncular:
		if o.dm.ad != "oyun" or not o.canli():
			continue
		var d: Vector2 = o.global_position - global_position
		if absf(d.x) > 26.0 or d.y < -46.0 or d.y > 8.0:
			continue
		_yakin = true
		if ilk_not and dunya.hud:
			ilk_not = false
			dunya.hud.not_goster("ARACA BİN: AŞAĞI")
		# yanındayken AŞAĞI ya da üstüne düşerek
		var ustune: bool = o.velocity.y > 40.0 and d.y < -24.0
		if o.girdi.yeni_basildi(Girdi.ASAGI) or ustune:
			_bin(o)
			return


func _bin(o) -> void:
	surucu = o
	sola = o.sola
	_namlu = PI if sola else 0.0
	o.araca_bin(self)
	Skor.olay("kaplan")
	_yakin = false
	dunya.ses("weapon")
	dunya.yazi("ÇELİK KAPLAN", global_position + Vector2(0, -48), Color("d8e080"))
	HDIsik.parla(global_position + Vector2(0, -16), Color(1.0, 0.9, 0.5), 1.2, 30, 0.6)


func _in(zipla: bool) -> void:
	var o = surucu
	surucu = null
	_bos_t = 0
	if o != null and is_instance_valid(o) and o.dm.ad == "arac":
		o.aractan_in(zipla)


# ------------------------------------------------------------ hasar ----
func _isabetler() -> void:
	for a in _alan.get_overlapping_areas():
		if not a.has_meta("sebep") or a.is_queued_for_deletion():
			continue
		if a is DusmanMermisi:
			Parcacik.kivilcim(a.global_position, Vector2.UP, 3, Color(1.0, 0.85, 0.5))
			a.queue_free()
			_hasar(1)
		else:
			var e = a.get_parent()
			var kucuk: bool = e is Dusman and not e.patron and e.has_method("vurulabilir") and e.vurulabilir()
			if kucuk and _ezme_t <= 0:
				# küçük düşmanları ezer
				_ezme_t = EZME_ARA
				e.can.vur(3)
			if _temas_t <= 0:
				_temas_t = TEMAS_ARA
				_hasar(CAN if a.get_meta("oldurur", false) else (1 if kucuk else 2))
		if _olu:
			return


func _hasar(n: int) -> void:
	if _olu:
		return
	can -= n
	_flash = 6
	dunya.ses("hit")
	if can <= 0:
		_yikil()


func _yikil() -> void:
	_olu = true
	_patla_t = PATLAMA_SURE
	velocity.x = 0.0
	var o = surucu
	_in(true)
	if o != null and is_instance_valid(o):
		o.koruma = maxf(o.koruma, 2.0)
	dunya.ses("player_hurt")
	dunya.yazi("ARAÇ PATLIYOR!", global_position + Vector2(0, -44), Color(1.0, 0.5, 0.35))


func _olum_isle(delta: float) -> void:
	velocity.y = minf(velocity.y + YERCEKIMI * delta, EN_HIZLI_DUSUS)
	velocity.x = 0.0
	move_and_slide()
	if _enkaz >= 0:
		# v5.42: patlamadan sonra yanan enkaz kalır (arac_yik_2..7), sonra solar
		_enkaz += 1
		_yerlestir_cizim()
		if _enkaz >= ENKAZ_SURE:
			queue_free()
		return
	_patla_t -= 1
	_flash = 2 if Erisim.bit(_patla_t, 2) else 0
	if _patla_t % 6 == 0:
		Parcacik.kivilcim(global_position + Vector2(randf_range(-16, 16), randf_range(-26, -8)), Vector2.UP, 3, Color(1.0, 0.7, 0.3))
		Parcacik.duman(global_position + Vector2(0, -20), 1, Color(0.2, 0.2, 0.22, 0.8))
	_yerlestir_cizim()
	queue_redraw()
	if _patla_t > 0:
		return
	var p := global_position + Vector2(0, -14)
	dunya.patlama(p, true)
	dunya.patlama(p + Vector2(-14, 4), false)
	dunya.patlama(p + Vector2(14, -2), false)
	dunya.ses("big_explosion")
	dunya.salla(0.3)
	HDIsik.parla(p, Color(1.0, 0.6, 0.3), 2.4, 70, 0.6)
	if _yeni:
		_alan.set_deferred("monitoring", false)
		_enkaz = 0
	for e in get_tree().get_nodes_in_group("hedef"):
		if not e.vurulabilir():
			continue
		var uzak: float = e.global_position.distance_to(p)
		if e.patron:
			if uzak < PATLAMA_YARICAP + 60.0:
				e.dalga_vurur()
				e.dalga_vurur()
		elif uzak <= PATLAMA_YARICAP:
			e.can.vur(10)
	if _yeni:
		_yerlestir_cizim()
		return
	queue_free()


func _dustu() -> void:
	var o = surucu
	_in(false)
	if o != null and is_instance_valid(o):
		o.koruma = 0.0
		o.kalkan = 0.0
	queue_free()


# ------------------------------------------------------------ çizim ----
## v5.42: yeni katmanlar: gövde / kule / namlu / alev (ya da patlama + enkaz tek parça).
func _yeni_cizim(renk: Color) -> void:
	_govde.position = Vector2.ZERO
	_kule.position = Vector2.ZERO
	if _olu:
		_kule.visible = false
		_namlu_s.visible = false
		_alev_s.visible = false
		var k := 0
		var sol_a := 1.0
		if _enkaz < 0:
			k = 0 if _patla_t > 16 else 1        # dumanlı -> kıvılcım (patlamadan önce)
		else:
			k = 2 + (0 if _enkaz < 6 else (1 if _enkaz < 14 else (2 if _enkaz < 26 else (3 if _enkaz < 40 else (4 if _enkaz < 62 else 5)))))
			sol_a = clampf(float(ENKAZ_SURE - _enkaz) / 20.0, 0.0, 1.0)
		Sprites.show(_govde, "arac_yik_%d" % k, sola)
		_govde.modulate = Color(renk, sol_a)
		return
	_kule.visible = true
	var i := posmod(int(floor(_palet)), 6)
	Sprites.show(_govde, "arac_h_%d" % i, sola)
	if can <= CAN / 3 and Sprites.has("arac_hasar_kule_0"):
		Sprites.show(_kule, "arac_hasar_kule_%d" % ((_t >> 4) % 4), sola)
	else:
		Sprites.show(_kule, "arac_kule_%d" % i, sola)
	# namlu: kökte döner (sola bakınca dikey çevrilir ki baş aşağı olmasın), top atışında geri teper
	Sprites.show(_namlu_s, "arac_namlu", false, sola)
	_namlu_s.visible = true
	_namlu_s.rotation = _namlu
	var p := Vector2(-_pivot.x if sola else _pivot.x, _pivot.y)
	var yon := Vector2.from_angle(_namlu)
	_namlu_s.position = p - yon * _tepme
	# top alevi: namlu ucunda, namlu yönünde (3 kare adımıyla)
	if _alev_t > 0:
		_alev_t -= 1
		var a := clampi((ALEV_KARE - _alev_t - 1) / 3, 0, 3)
		Sprites.show(_alev_s, "arac_alev_%d" % a, false, sola)
		_alev_s.rotation = _namlu
		_alev_s.position = p + yon * (_boy - _tepme)
		_alev_s.visible = true
	else:
		_alev_s.visible = false
	_govde.modulate = renk
	_kule.modulate = renk
	_namlu_s.modulate = renk
	_alev_s.modulate = Color.WHITE


func _yerlestir_cizim() -> void:
	if _yeni:
		var r := Color.WHITE
		if _flash > 0:
			r = Erisim.parlak_renk(Color(2.0, 1.4, 1.2) if not _olu else Color(1.8, 0.6, 0.4))
		elif can <= CAN / 3:
			r = Color(0.85, 0.8, 0.75)
		_yeni_cizim(r)
		return
	_govde.texture = DOKU[posmod(int(floor(_palet)), 3)]
	_govde.flip_h = sola
	_kule.flip_h = sola
	var sars := 0.0
	if surulu() and absf(velocity.x) > 5.0 and is_on_floor():
		sars = 1.0 if (_t >> 3) & 1 else 0.0       # motor titremesi
	_govde.position = Vector2(-24, -26)
	_kule.position = Vector2(-14 if not sola else -10, -34 + sars)
	var renk := Color.WHITE
	if _flash > 0:
		renk = Erisim.parlak_renk(Color(2.0, 1.4, 1.2) if not _olu else Color(1.8, 0.6, 0.4))
	elif can <= CAN / 3:
		renk = Color(0.85, 0.8, 0.75)
	_govde.modulate = renk
	_kule.modulate = renk


func _draw() -> void:
	# namlu: kalın piksel çizgi (anahat + gövde + parlak üst kenar)
	var p := Vector2(-_pivot.x if sola else _pivot.x, _pivot.y)
	if surulu() and absf(velocity.x) > 5.0 and is_on_floor() and (_t >> 3) & 1:
		p.y += 1.0
	var yon := Vector2.from_angle(_namlu)
	var uc := p + yon * (_boy - _tepme)
	var bas := p + yon * 3.0
	var mod := _govde.modulate
	if not _yeni:
		draw_line(bas, uc, Color(0.06, 0.06, 0.1) * mod, 5.0)
		draw_line(bas, uc, Color(0.42, 0.45, 0.5) * mod, 3.0)
		draw_line(bas + Vector2(0, -0.6), uc + Vector2(0, -0.6), Color(0.72, 0.76, 0.8) * mod, 1.0)
		draw_rect(Rect2(uc - Vector2(2, 2), Vector2(4, 4)), Color(0.06, 0.06, 0.1) * mod)
		draw_rect(Rect2(uc - Vector2(1, 1), Vector2(2, 2)), Color(0.55, 0.58, 0.62) * mod)
	if _olu:
		return
	# can çubuğu (sürülürken)
	if surulu():
		var w := 30.0
		var x0 := -w / 2.0
		draw_rect(Rect2(x0 - 1, -44, w + 2, 4), Color(0.05, 0.05, 0.08, 0.85))
		var oran := float(can) / CAN
		var c := Color(0.45, 0.9, 0.35) if oran > 0.5 else (Color(1.0, 0.8, 0.25) if oran > 0.25 else Color(1.0, 0.3, 0.25))
		draw_rect(Rect2(x0, -43, roundf(w * oran), 2), c)
	# binme oku
	elif _yakin and Erisim.bit(_t, 3):
		var y := -50.0 + float((_t >> 4) & 1)
		draw_colored_polygon(PackedVector2Array([Vector2(-5, y), Vector2(5, y), Vector2(0, y + 6)]), Color(0.06, 0.06, 0.1))
		draw_colored_polygon(PackedVector2Array([Vector2(-3, y + 1), Vector2(3, y + 1), Vector2(0, y + 4)]), Color(1.0, 0.9, 0.4))
