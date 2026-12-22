## v5.4 İKMAL SANDIĞI (eski uçan harf kapsüllerinin yerine): yerde duran
## askeri bir sandık. Üstünde içindeki silah modülünün hologramı titrer.
## Vurulup kırılınca modül fırlar (silah_kutusu.gd); aynı silahı yeniden
## almak silahı güçlendirir (seviye 2, 3).
##
## Yakınında düşmanlar varken KİLİTLİDİR (kırmızı ışık, mermi işlemez):
## çevresindeki düşmanlar temizlenince kilit açılır (yeşil).
## Bölüm dosyasındaki 1-9, 0 kapsül işaretleri bu sandıkları koyar
## (attrs bit 0-3: içindeki modül, bkz. SilahIkon.KUTU). İşaret havadaysa
## sandık altındaki zemine iner; nehirde suyun üstünde yüzer; altında zemin
## yoksa bir balona asılı durur.
extends Dusman

# v5.42: kullanıcının sandık sayfası (sandik_dus_0..5 paraşütle düşüş, sandik_ini_0..3 iniş + toz,
# sandik_ac_0..5 vurulup açılma). Yerdeki sandık paraşütle iner; vurulunca kapak fırlar, altın ışık
# yanar, modül (kendi silah ikonu) fırlar.
const DUS_SURE := 60                 # paraşütle iniş (kare)
const DUS_YUK := 84.0                # iniş başlangıç yüksekliği (px)
const INIS_ADIM := 7                 # sandik_ini_N başına kare
const AC_ADIM := [5, 10, 15, 36]     # açılma: kıvılcım / kapak açılır / kapak uçar / altın ışık (kare eşikleri; son = bitiş)
const AC_MODUL := 7                  # modül açılışın bu karesinde fırlar
const BEKCI_MENZIL := 170.0
const BEKCI_SURE := 60               # doğduktan sonra bu kadar kare yeni bekçi aranır

var tur_no := 0
var _bekciler: Array = []
var _kilitli := false
var _t := 0
var _durus := "yer"                  # yer, su, balon
var _y0 := 0.0
var _faz := 2                        # 0 paraşütle iniş, 1 toz, 2 bekleme
var _faz_t := 0
var _acilis := -1                    # vurulduktan sonraki kare (-1: kapalı)


func kur() -> void:
	tur_no = attrs & 0x0f
	puan = 300
	can.kur(3)
	# hologram da vurulur: ayakta ateş edince de kırılsın
	kutular(0, Rect2(-12, -40, 24, 42), Rect2(-1, -1, 2, 2))
	govde_kutu.monitorable = false
	anahtar = "-"
	# yere in / suya otur / balona asıl
	var y: float = dunya.fizik.zemin_y(global_position.x, global_position.y)
	if y < INF and y - global_position.y < 220.0:
		global_position.y = y
	elif dunya.nehir and dunya.nehir.su_var(global_position.x):
		_durus = "su"
		global_position.y = dunya.nehir.y + 2.0
	else:
		_durus = "balon"
	_y0 = global_position.y
	anahtar = "sandik_ac_0"
	if _durus == "yer":
		_faz = 0                     # paraşütle iner (bu sürede mermi işlemez)
		can.zirhli = true
		global_position.y = _y0 - DUS_YUK
	_bekci_ara()


func _bekci_ara() -> void:
	for e in get_tree().get_nodes_in_group("hedef"):
		if e == self or not (e is Dusman) or e.patron or e in _bekciler:
			continue
		if e.tur in ["ikmal", "flying_capsule", "weapon_item"] or e.can.zirhli:
			continue
		if e.global_position.distance_to(global_position) < BEKCI_MENZIL:
			_bekciler.append(e)
	_kilit_tazele()


func _kilit_tazele() -> void:
	_bekciler = _bekciler.filter(func(e): return is_instance_valid(e) and not e.olu)
	var k := not _bekciler.is_empty()
	if k != _kilitli:
		_kilitli = k
		if not k and _t > 0:
			dunya.ses("door")
			dunya.yazi("AÇILDI", global_position + Vector2(0, -30), Color("8ae060"))
	can.zirhli = _kilitli or _faz < 2


func davran(_delta: float) -> void:
	_t += 1
	if _t <= BEKCI_SURE and _t % 10 == 0:
		_bekci_ara()
	else:
		_kilit_tazele()
	_yeni_kare()
	match _durus:
		"su":
			global_position.y = _y0 + sin(_t * 0.07) * 1.5
		"balon":
			global_position.y = _y0 + sin(_t * 0.05) * 3.0
	queue_redraw()


## v5.42: paraşüt / toz / bekleme karesini seçer; iniş sırasında sandık yukarıdan alçalır.
func _yeni_kare() -> void:
	_faz_t += 1
	if _faz == 0:
		var e := clampf(float(_faz_t) / DUS_SURE, 0.0, 1.0)
		global_position.y = _y0 - DUS_YUK * (1.0 - e) * (1.0 - e)
		# sallanma: 0..5..0 gidip gelir (yavaş: ışık hassasiyetinde daha da yavaş)
		var adim := 4 if (Erisim.yumusak() or Erisim.flas_kademe() > 0) else 3
		var i := (_faz_t >> adim) % 10
		anahtar = "sandik_dus_%d" % (i if i < 6 else 10 - i)
		if _faz_t >= DUS_SURE:
			_faz = 1
			_faz_t = 0
			global_position.y = _y0
			dunya.ses("land")
	elif _faz == 1:
		anahtar = "sandik_ini_%d" % mini(3, _faz_t / INIS_ADIM)
		if _faz_t >= INIS_ADIM * 4:
			_faz = 2
			anahtar = _bekle_anahtar()
	else:
		anahtar = _bekle_anahtar()


## v5.43: bekleyen sandık kullanıcının bomba sandığı (esya_sandik_0..3, parıltı döngüsü; yavaş:
## döngü 48 kare, ışık hassasiyetinde 64). Kare yoksa eski sandık karesi.
func _bekle_anahtar() -> String:
	if not Sprites.has("esya_sandik_0"):
		return "sandik_ac_0"
	var adim := 16 if (Erisim.yumusak() or Erisim.flas_kademe() > 0) else 12
	return "esya_sandik_%d" % ((_t / adim) % 4)


## v5.42: açılma: kıvılcım -> kapak açılır -> kapak uçar -> altın ışık (modül bu sırada fırlar), sonra söner.
func _acilis_isle() -> void:
	_acilis += 1
	var k := 2
	if _acilis >= AC_ADIM[2]:
		k = 5
	elif _acilis >= AC_ADIM[1]:
		k = 4
	elif _acilis >= AC_ADIM[0]:
		k = 3
	anahtar = "sandik_ac_%d" % k
	if _acilis == AC_MODUL:
		dunya.dogur("weapon_item", global_position + Vector2(0, -12), tur_no)
	if _acilis >= AC_ADIM[3] - 10:
		sprite.modulate.a = clampf(float(AC_ADIM[3] - _acilis) / 10.0, 0.0, 1.0)
	if _acilis >= AC_ADIM[3]:
		queue_free()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _acilis >= 0 and not is_queued_for_deletion():
		_acilis_isle()
		queue_redraw()


func oldu() -> void:
	# v5.42: kapak açılır; modül birkaç kare sonra fırlar (_acilis_isle)
	Skor.olay("sandik")
	Parcacik.kivilcim(global_position + Vector2(0, -8), Vector2.UP, 10, Color(0.75, 0.7, 0.5))
	dunya.ses("door")
	_acilis = 0
	anahtar = "sandik_ac_2"
	queue_redraw()


func _ciz() -> void:
	super._ciz()
	if Ayar.evren == 64:
		sprite.hide()


func _sandik_hd() -> void:
	if _faz == 0:
		var sallan := 0.0 if Erisim.sakin() else 2.5 * sin(_faz_t * 0.11)
		var merkez := Vector2(sallan, -30)
		for i in [-1,1]:
			draw_line(Vector2(i*11,-14),merkez+Vector2(i*17,0),Color("ead8bb"),0.8,true)
			draw_line(Vector2(i*8,-14),merkez+Vector2(i*6,0),Color("ead8bb"),0.6,true)
		for i in 12:
			var a := PI + i * PI / 12.0
			var b := a + PI / 12.0
			var sol := merkez + Vector2.from_angle(a)*Vector2(18,12)
			var sag := merkez + Vector2.from_angle(b)*Vector2(18,12)
			draw_colored_polygon(PackedVector2Array([merkez,sol,sag]),Color("ffb74d") if i%3 else Color("ff683d"))
			draw_line(sol,sag,Color("ffe898"),0.8,true)
	if _faz == 1 and not Erisim.sakin():
		var t := _faz_t / float(INIS_ADIM*4)
		for i in [-1,1]:
			draw_circle(Vector2(i*(10+11*t),-3*t),2+2*t,Color(0.9,0.8,0.65,0.45*(1-t)))
	var acik: bool = _acilis >= AC_ADIM[0]
	var yuk := 22.0 if acik else 15.4
	if _faz == 1 and not Erisim.sakin():
		yuk -= 1.5 * maxf(0.0,1.0-_faz_t/8.0)
	var kaynak := Rect2(262,37,228,184) if acik else Rect2(11,94,228,127)
	SilahKapsul.parca(self,Rect2(-14,-yuk,28,yuk),kaynak,Color(1,1,1,sprite.modulate.a))


func _draw() -> void:
	if Ayar.evren == 64:
		_sandik_hd()
	var bilgi: Array = SilahIkon.KUTU.get(tur_no, ["normal", Color.WHITE])
	var renk: Color = bilgi[1]
	if _durus == "balon":
		var by := -40.0 + sin(_t * 0.05) * 1.0
		draw_line(Vector2(-6, -16), Vector2(0, by + 8), Color(0.2, 0.18, 0.15), 1.0)
		draw_line(Vector2(6, -16), Vector2(0, by + 8), Color(0.2, 0.18, 0.15), 1.0)
		draw_circle(Vector2(0, by), 9.0, Color(0.08, 0.06, 0.1))
		draw_circle(Vector2(0, by), 8.0, Color(0.78, 0.22, 0.18))
		draw_circle(Vector2(-3, by - 3), 2.5, Color(1.0, 0.6, 0.5))
	if _acilis >= 0 or _faz < 2:
		return             # iniş / açılma sırasında yalnız sprite (hologram ve kilit ışığı yok)
	# kilit ışığı
	var isik := Color(1.0, 0.25, 0.2) if _kilitli else Color(0.35, 1.0, 0.45)
	if not _kilitli or Erisim.bit(_t, 3) == 0:
		CizHD.blok(self,Rect2(-2, -14, 4, 2), isik)
	# içindeki modülün hologramı (titreyerek)
	if Ayar.evren == 64 or (_t >> 2) % 7 != 0:
		var hy := -30.0 + sin(_t * 0.09) * 1.5
		draw_colored_polygon(PackedVector2Array([Vector2(-3, -15), Vector2(3, -15), Vector2(10, hy + 6), Vector2(-10, hy + 6)]),
			Color(renk, 0.22))
		draw_circle(Vector2(0, hy), 8.0, Color(0.03, 0.02, 0.06, 0.6))
		draw_arc(Vector2(0, hy), 8.0, 0, TAU, 16, Color(renk, 0.8), 1.0)
		SilahIkon.ciz(self, bilgi[0], Vector2(-4.5, hy - 4.5), renk.lightened(0.2), 1.0, false)
	if _kilitli:
		Gosterge.Mini.yaz(self, "-", Vector2(-2, -24), Color(1.0, 0.3, 0.25), 1, false)


func _ekran_disi() -> bool:
	var s: Vector2 = global_position - dunya.cam
	return s.x < -16.0 or s.y >= 280.0 or s.y < -90.0
