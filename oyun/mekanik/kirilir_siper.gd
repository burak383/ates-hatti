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

var dunya
var can := DAYANIM
var _sars := 0    # isabet sonrası kalan sarsılma karesi
var _sprite: Sprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = Katman.bit(Katman.DUSMAN_VURUS)    # yalnız düşman mermileri
	monitorable = false
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(14, 31)
	cs.shape = sh
	cs.position = Vector2(0, -15.5)    # kök ayaklarda; kutu yukarı doğru
	add_child(cs)
	_sprite = Sprite2D.new()
	_sprite.texture = DOKU[0]
	_sprite.centered = false
	_sprite.offset = Vector2(-11, -34)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	z_index = 0    # v5.37: 1 idi; oyuncuyu örtüyordu (sırası Dunya'da en alta alınır)


func _physics_process(_delta: float) -> void:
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
			_sprite.texture = DOKU[0 if can > 4 else (1 if can > 2 else 2)]


func _dagil() -> void:
	var p := global_position + Vector2(0, -16)
	Parcacik.kivilcim(p, Vector2.UP, 14, Color(0.65, 0.75, 0.9))
	Parcacik.duman(p, 4, Color(0.6, 0.65, 0.75, 0.7))
	dunya.ses("explosion")
	dunya.salla(0.1)
	queue_free()
