## v5.24: KIRILIR SİPER — sabit nişancıların (taret, lazer tareti, siper
## nişancısı, nişancı) önüne konan çelik siper. Düşman mermilerini yutar;
## DAYANIM mermide dağılır, hasar arttıkça doku değişir (çatlar). Oyuncunun
## mermisi ve gövdeler ona takılmaz: yalnız DUSMAN_VURUS katmanını dinler.
## Yerlerini Dunya kendisi seçer (bölüm dosyaları değişmedi); çizimler
## araclar/grafik/v524/siper_v524.py ile üretilir.
class_name KirilirSiper
extends Area2D

const DAYANIM := 6    # dağılmadan önce yutacağı düşman mermisi sayısı
# Sağlam, çatlamış, ağır hasarlı (kalan can > 4, > 2, geri kalan).
const DOKU := [preload("res://assets/mekanik/siper_0.png"), preload("res://assets/mekanik/siper_1.png"),
	preload("res://assets/mekanik/siper_2.png")]

# v5.42: kullanıcının siper sayfası (siper_a_0..3: sağlam, delikli, çatlak, yıkık; ~42x25 px).
# `true` yapılırsa eski 22x34 üç dokulu siper geri gelir.
const ESKI_SIPER := false
const ENKAZ_KARE := 100    # yıkılınca enkaz kaç kare kalır (son 30 karede solar)

var dunya
var can := DAYANIM
var _sars := 0    # isabet sonrası kalan sarsılma karesi
var _sprite: Sprite2D
var _yeni := false       # v5.42: yeni siper dokuları kullanılıyor
var _enkaz := -1         # yıkıldıktan sonra kalan enkaz karesi (-1: yıkılmadı)
var _cs: CollisionShape2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = Katman.bit(Katman.DUSMAN_VURUS)    # yalnız düşman mermileri
	monitorable = false
	_yeni = not ESKI_SIPER and Sprites.has("siper_a_0")
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	if _yeni:
		sh.size = Vector2(30, 24)          # v5.42: yeni siper daha geniş / alçak (~42x25 px)
		cs.position = Vector2(0, -12.0)
	else:
		sh.size = Vector2(14, 31)
		cs.position = Vector2(0, -15.5)    # kök ayaklarda; kutu yukarı doğru
	cs.shape = sh
	_cs = cs
	add_child(cs)
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _yeni:
		_doku_sec()
	else:
		_sprite.texture = DOKU[0]
		_sprite.offset = Vector2(-11, -34)
	add_child(_sprite)
	z_index = 0    # v5.37: 1 idi; oyuncuyu örtüyordu (sırası Dunya'da en alta alınır)


## v5.42: kalan cana göre aşama: > 4 sağlam, 4-3 delikli, 2-1 çatlak (eski eşiklerle aynı); yıkık: enkaz.
func _doku_sec() -> void:
	var a := 3 if can <= 0 else (0 if can > 4 else (1 if can > 2 else 2))
	Sprites.show(_sprite, "siper_a_%d" % a)


func _physics_process(_delta: float) -> void:
	if _enkaz >= 0:
		# yıkık siper: çarpışması kapalı, kısa süre enkaz kalır, sonra solar
		_enkaz -= 1
		if _enkaz < 30:
			modulate.a = float(_enkaz) / 30.0
		if _enkaz <= 0:
			queue_free()
		return
	# İsabette birkaç kare yana titrer.
	if _sars > 0:
		_sars -= 1
		_sprite.position.x = 1.0 if _sars & 2 else (-1.0 if _sars > 0 else 0.0)
	# Ekran dışındayken çarpışma bakılmaz.
	if not dunya.ekranda(global_position, 24.0):
		return
	for a in get_overlapping_areas():
		if a is DusmanMermisi and not a.is_queued_for_deletion():
			Parcacik.kivilcim(a.global_position, Vector2.UP, 4, Color(0.8, 0.9, 1.0))
			a.queue_free()
			can -= 1
			_sars = 8
			dunya.ses("hit")
			if can <= 0:
				_dagil()
				return
			if _yeni:
				_doku_sec()
			else:
				_sprite.texture = DOKU[0 if can > 4 else (1 if can > 2 else 2)]


func _dagil() -> void:
	Skor.olay("siper")
	var p := global_position + Vector2(0, -16)
	Parcacik.kivilcim(p, Vector2.UP, 14, Color(0.65, 0.75, 0.9))
	Parcacik.duman(p, 4, Color(0.6, 0.65, 0.75, 0.7))
	dunya.ses("explosion")
	dunya.salla(0.1)
	if _yeni:
		# v5.42: yıkık aşama (siper_a_3) enkaz olarak kalır; artık mermi yutmaz
		_enkaz = ENKAZ_KARE
		_sprite.position.x = 0.0
		_doku_sec()
		_cs.set_deferred("disabled", true)
		set_deferred("monitoring", false)
		return
	queue_free()
