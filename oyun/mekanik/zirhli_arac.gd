## v5.28: ÇELİK KAPLAN — binilebilen zırhlı araç (Metal Slug'daki tank gibi).
## Bazı açık hava bölümlerinde (Dunya.ARAC_BOLUM) düz bir zemine kendiliğinden
## konur. Binmek: yanındayken AŞAĞI, ya da üstüne zıplayıp inmek. İçerideyken
## oyuncu görünmez ve vurulmaz; hasarı araç alır (CAN). Kontroller:
##   SOL/SAĞ sür · ZIPLA hopla · ATEŞ makineli (namlu YUKARI ile yukarı /
##   çapraz, AŞAĞI ile çapraz aşağı döner) · ATIL top · SELECT ya da AŞAĞI+ZIPLA in;
##   merdivenin önünde YUKARI: inip tırmanır.
## Canı bitince oyuncuyu dışarı fırlatır, kısa süre sonra patlar ve
## çevresindeki düşmanlara vurur. Ekranın altına düşerse oyuncu da düşer.
## Bot koşularında ve meydan okumalarda konmaz (Dunya.arac_etkin).
class_name ZirhliArac
extends CharacterBody2D

const CAN := 16
const HIZ := 78.0
const ZIPLA := -200.0
const YERCEKIMI := 500.0
const EN_HIZLI_DUSUS := 320.0
const VULKAN_ARA := 5                # kare
const TOP_BEKLEME := 0.75            # s
# v5.42: kullanıcının tank sayfası. Gövde (arac_h_0..5), kule (arac_kule_0..5 / hasarlıda dumanlı
# arac_hasar_kule_0..3), dönen namlu (arac_namlu, açı kodla), top alevi (arac_alev_0..3) ve patlama +
# enkaz (arac_yik_0..7) ayrı katman.
const PIVOT := Vector2(15, -24)   # yeni namlunun kökü (kule ön yüzü, sağa bakarken)
const NAMLU_BOY := 18.0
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
var _inen = null                     # inen oyuncu uzaklaşana kadar üstüne düşünce yeniden binmez
var _merdiven_t := 0
var _yakin := false                  # binebilecek biri yanında mı (ok işareti)
var _t := 0
var _alan: Area2D
var _govde: Sprite2D
var _palet_hd: Node2D
var _ates_fazi := -1

func _palet_ciz() -> void:
	if _olu:
		_kirilma_ciz()
		return
	var pivot := Vector2(-PIVOT.x if sola else PIVOT.x, PIVOT.y)
	_palet_hd.draw_set_transform(pivot,_namlu)
	var uc := NAMLU_BOY - _tepme
	_palet_hd.draw_rect(Rect2(-3,-2.6,uc+3,5.2),Color("101720"))
	_palet_hd.draw_rect(Rect2(-2,-1.8,uc+2,3.6),Color("587484"))
	_palet_hd.draw_rect(Rect2(-2,-1.4,uc+2,0.8),Color("b7d2dd"))
	_palet_hd.draw_rect(Rect2(uc-4,-3,4,6),Color("233745"))
	_palet_hd.draw_rect(Rect2(uc-3,-2.5,1,5),Color("6ae4fa"))
	if _ates_fazi >= 0:
		var atlas := NamluAlevi._atlas06()
		var hucre := atlas.get_size()/4.0
		var kaynak := Rect2(Vector2(_ates_fazi,2)*hucre,hucre).grow(-1)
		var g := 0.38 + 0.62*Erisim.flas_carpan()
		_palet_hd.draw_texture_rect_region(atlas,Rect2(uc-3,-13,26,26),kaynak,Color(g,g,g))
	_palet_hd.draw_set_transform(Vector2.ZERO)
	# Hareket yönü ve açısal hız eski palet mesafesinden alınır.
	var isaret := -1.0 if sola else 1.0
	for uzaklik in [-15.6,-2.2,11.5]:
		var merkez := Vector2(uzaklik*isaret,-7.7)
		for i in 4:
			var a := _palet*0.85*isaret+i*PI*0.5
			var v := Vector2.from_angle(a)
			_palet_hd.draw_line(merkez+v*1.9,merkez+v*3.6,Color("d2e1ebac"),0.65)
	if can<=CAN/3:
		_palet_hd.draw_circle(Vector2(2.5*isaret,-26),1.5,Color("ff6231") if Erisim.sakin() or _t%30<16 else Color("aa3311"))
var _kule: Sprite2D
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
	# z sırası: gövde < namlu < kule < alev (namlunun kökü kulenin arkasında kalır)
	_govde = Sprite2D.new()
	_govde.centered = false
	_govde.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_govde)
	_palet_hd = Node2D.new()
	_palet_hd.draw.connect(_palet_ciz)
	add_child(_palet_hd)
	_namlu_s = Sprite2D.new()
	_namlu_s.centered = false
	_namlu_s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_namlu_s)
	_kule = Sprite2D.new()
	_kule.centered = false
	_kule.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_kule)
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
	_palet += velocity.x * (-1.0 if sola else 1.0) * delta / 4.0
	if global_position.y - dunya.cam.y > Dunya.VIEW.y + 6.0:
		_dustu()
		return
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
	if g.yeni_basildi(Girdi.SELECT) or g.basili(Girdi.ASAGI) and g.yeni_basildi(Girdi.ZIPLA):
		_in(true)
		return
	_merdiven_t = _merdiven_t + 1 if g.basili(Girdi.YUKARI) and yx == 0.0 and not g.basili(Girdi.ATES) else 0
	if _merdiven_t >= 10:
		for dx in [0.0, -14.0, 14.0]:
			if surucu._merdiven_var(global_position + Vector2(dx, -24)):
				var o = surucu
				_in(false)
				o.global_position.x += dx
				o.dm.gec("merdiven")
				o.reset_physics_interpolation()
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
	var p := Vector2(-PIVOT.x if sola else PIVOT.x, PIVOT.y)
	return global_position + p + Vector2.from_angle(_namlu) * (NAMLU_BOY - _tepme)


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
			if o == _inen:
				_inen = null
			continue
		_yakin = true
		if ilk_not and dunya.hud:
			ilk_not = false
			dunya.hud.not_goster("ARACA BİN: AŞAĞI")
		# yanındayken AŞAĞI ya da üstüne düşerek
		var ustune: bool = o != _inen and o.velocity.y > 40.0 and d.y < -24.0
		if o.girdi.yeni_basildi(Girdi.ASAGI) or ustune:
			_bin(o)
			return


func _bin(o) -> void:
	surucu = o
	sola = o.sola
	_namlu = PI if sola else 0.0
	o.araca_bin(self)
	Skor.olay("kaplan")
	_inen = null
	if dunya.hud:
		dunya.hud.not_goster("İNMEK İÇİN MOR DÜĞMEYE DOKUN" if Dil.dokunmatik else "SELECT: ARAÇTAN İN")
	_yakin = false
	dunya.ses("weapon")
	dunya.yazi("ÇELİK KAPLAN", global_position + Vector2(0, -48), Color("d8e080"))
	HDIsik.parla(global_position + Vector2(0, -16), Color(1.0, 0.9, 0.5), 1.2, 30, 0.6)


func _in(zipla: bool) -> void:
	var o = surucu
	surucu = null
	_bos_t = 0
	_inen = o
	_merdiven_t = 0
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
		Parcacik.kivilcim(global_position + Vector2(Parcacik.rng.randf_range(-16, 16), Parcacik.rng.randf_range(-26, -8)), Vector2.UP, 3, Color(1.0, 0.7, 0.3))
		Parcacik.duman(global_position + Vector2(0, -20), 1, Color(0.2, 0.2, 0.22, 0.8))
	_yerlestir_cizim()
	queue_redraw()
	if _patla_t > 0:
		return
	var p := global_position + Vector2(0, -14)
	dunya.patlama(p, true, true)
	EfektKare.oynat(dunya.efektler, global_position + Vector2(0, 2), "fx_duman", 8, 8, 0, false, Color(1, 1, 1, 0.9), 1.4)   # v5.54: yanan enkaz dumanı
	dunya.patlama(p + Vector2(-14, 4), false)
	dunya.patlama(p + Vector2(14, -2), false)
	dunya.ses("big_explosion")
	dunya.salla(0.3)
	HDIsik.parla(p, Color(1.0, 0.6, 0.3), 2.4, 70, 0.6)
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
	_yerlestir_cizim()


func _dustu() -> void:
	var o = surucu
	_in(false)
	if o != null and is_instance_valid(o):
		o.koruma = 0.0
		o.kalkan = 0.0
	queue_free()


# ------------------------------------------------------------ çizim ----
## v5.42: yeni katmanlar: gövde / kule / namlu / alev (ya da patlama + enkaz tek parça).
func _hd_govde() -> void:
	_govde.texture = _atlas06()
	_govde.material = null
	_govde.visible = true
	_govde.region_enabled = true
	_govde.region_filter_clip_enabled = true
	_govde.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Enkazda kule üstteki 152 satırdan ayrılır. Palet temas çizgisi değişmez.
	var kes := 152 if _olu and _enkaz>=0 else 0
	_govde.region_rect = Rect2(1232,106+kes,788,484-kes)
	_govde.offset = Vector2(-394,-474+kes)
	_govde.scale = Vector2(0.0665,0.065)
	_govde.flip_h = sola
	_govde.flip_v = false
	_palet_hd.queue_redraw()


func _kirilma_ciz() -> void:
	var yon := -1.0 if sola else 1.0
	if _enkaz>=0:
		var t := minf(1.0,_enkaz/26.0)
		var yuk := 0.0 if Erisim.sakin() else 36.0*t*(1.0-t)
		_palet_hd.draw_set_transform(Vector2(-6*t*yon,-26-yuk+4*t),-0.32*t*yon,Vector2(yon,1))
		_palet_hd.draw_texture_rect_region(_atlas06(),Rect2(-26.2,-4.8,52.4,9.9),Rect2(1232,106,788,152),Color.WHITE.darkened(t*0.52))
		_palet_hd.draw_set_transform(Vector2.ZERO)
		if not Erisim.sakin() and _enkaz<26:
			for i in 7:
				var q := Vector2((i-3)*13*t,-17-((i*13)%18+10)*4*t*(1.0-t)+15*t)
				_palet_hd.draw_rect(Rect2(q,Vector2(3,2)),Color("764638") if i%2==0 else Color("f7a844"))
	var evre := clampf(1.0-float(_patla_t)/PATLAMA_SURE,0.0,1.0)
	var a := PackedVector2Array([Vector2(-7,-20),Vector2(-3,-16),Vector2(-4,-14),Vector2(3,-12),Vector2(5,-8)])
	var sicak := Color("ffbc50").lerp(Color("682619"),clampf(_enkaz/82.0,0,1))
	for j in mini(4,ceili(evre*4)):
		_palet_hd.draw_line(a[j],a[j+1],Color("1d1417"),2.5)
		_palet_hd.draw_line(a[j],a[j+1],sicak,0.9)


func _yeni_cizim(renk: Color) -> void:
	_govde.position = Vector2.ZERO
	_hd_govde()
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
		if _palet_hd.visible:
			var yanik := clampf(float(_enkaz)/ENKAZ_SURE,0,1)
			var ton := renk if _enkaz<0 else Color("87574a").lerp(Color("282532"),yanik)
			_govde.modulate = Color(ton,sol_a)
			_palet_hd.modulate = Color(1,1,1,sol_a)
			return
		Sprites.show(_govde, "arac_yik_%d" % k, sola)
		_govde.modulate = Color(renk, sol_a)
		return
	_kule.visible = true
	var i := posmod(int(floor(_palet)), 6)
	if _palet_hd.visible:
		_kule.visible = false
	else:
		Sprites.show(_govde, "arac_h_%d" % i, sola)
	if _palet_hd.visible:
		_palet_hd.modulate = renk
	elif can <= CAN / 3 and Sprites.has("arac_hasar_kule_0"):
		Sprites.show(_kule, "arac_hasar_kule_%d" % ((_t >> 4) % 4), sola)
	else:
		Sprites.show(_kule, "arac_kule_%d" % i, sola)
	if _palet_hd.visible:
		_namlu_s.hide()
		_alev_s.hide()
		_ates_fazi = clampi((ALEV_KARE-_alev_t)/3,0,3) if _alev_t > 0 else -1
		_alev_t = maxi(0,_alev_t-1)
		_govde.modulate = renk
		return
	# namlu: kökte döner (sola bakınca dikey çevrilir ki baş aşağı olmasın), top atışında geri teper
	Sprites.show(_namlu_s, "arac_namlu", false, sola)
	_namlu_s.visible = true
	_namlu_s.rotation = _namlu
	var p := Vector2(-PIVOT.x if sola else PIVOT.x, PIVOT.y)
	var yon := Vector2.from_angle(_namlu)
	_namlu_s.position = p - yon * _tepme
	# top alevi: namlu ucunda, namlu yönünde (3 kare adımıyla)
	if _alev_t > 0:
		_alev_t -= 1
		var a := clampi((ALEV_KARE - _alev_t - 1) / 3, 0, 3)
		Sprites.show(_alev_s, "arac_alev_%d" % a, false, sola)
		_alev_s.rotation = _namlu
		_alev_s.position = p + yon * (NAMLU_BOY - _tepme)
		_alev_s.visible = true
	else:
		_alev_s.visible = false
	_govde.modulate = renk
	_kule.modulate = renk
	_namlu_s.modulate = renk
	_alev_s.modulate = Color.WHITE


func _yerlestir_cizim() -> void:
	var r := Color.WHITE
	if _flash > 0:
		r = Erisim.parlak_renk(Color(2.0, 1.4, 1.2) if not _olu else Color(1.8, 0.6, 0.4))
	elif can <= CAN / 3:
		r = Color(0.85, 0.8, 0.75)
	_yeni_cizim(r)


func _draw() -> void:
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

static var _doku06: Texture2D

static func _atlas06() -> Texture2D:
	if not _doku06:
		_doku06 = load("res://assets/hd/arac06.png")
	return _doku06
