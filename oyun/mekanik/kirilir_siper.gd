## v5.24: KIRILIR SİPER — sabit nişancıların (taret, lazer tareti, siper
## nişancısı, nişancı) önüne konan çelik siper. Düşman mermilerini yutar;
## DAYANIM mermide dağılır, hasar arttıkça doku değişir (çatlar). Oyuncunun
## mermisi ve gövdeler ona takılmaz: yalnız DUSMAN_VURUS katmanını dinler.
## Yerlerini Dunya kendisi seçer (bölüm dosyaları değişmedi); çizimler
## araclar/grafik/v524/siper_v524.py ile üretilir.
class_name KirilirSiper
extends Area2D

const DAYANIM := 6    # dağılmadan önce yutacağı düşman mermisi sayısı

# v5.42: kullanıcının siper sayfası (siper_a_0..3: sağlam, delikli, çatlak, yıkık; ~42x25 px).
const ENKAZ_KARE := 100    # yıkılınca enkaz kaç kare kalır (son 30 karede solar)

var dunya
var depo := 3
var anahtarlar := {}
var can := DAYANIM
var _sars := 0    # isabet sonrası kalan sarsılma karesi
var _sprite: Sprite2D
var _enkaz := -1         # yıkıldıktan sonra kalan enkaz karesi (-1: yıkılmadı)
var _cs: CollisionShape2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = Katman.maske([Katman.DUSMAN_VURUS, Katman.OYUNCU_MERMI])
	monitorable = false
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(30, 24)              # v5.42: siper ~42x25 px
	cs.position = Vector2(0, -12.0)        # kök ayaklarda; kutu yukarı doğru
	cs.shape = sh
	_cs = cs
	add_child(cs)
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_doku_sec()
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
		if a is Mermi and a.monitoring and depo > 0 and not anahtarlar.has(a.get_instance_id()) and not a.is_queued_for_deletion():
			anahtarlar[a.get_instance_id()] = true
			depo -= 1
			queue_redraw()
			dunya.kivilcim(global_position + Vector2(0,-24))
			if depo == 0:
				_ac()
		if a is DusmanMermisi and not a.is_queued_for_deletion():
			Parcacik.kivilcim(a.global_position, Vector2.UP, 4, Color(0.8, 0.9, 1.0))
			a.queue_free()
			can -= 1
			_sars = 8
			dunya.ses("hit")
			if can <= 0:
				_dagil()
				return
			_doku_sec()


# Öndeki kilidi üç atışla kırmak oyuncunun kurşununu tüketmez.
func _ac() -> void:
	var yer := global_position + Vector2(0,-29)
	Parcacik.kor(yer, 6)
	dunya.ses("vent")
	dunya.puan_ekle(150)
	# Parçalanan kilit çevresindeki düşman mermilerini temizler.
	for m in get_tree().get_nodes_in_group("dusman_mermisi"):
		if m.global_position.distance_squared_to(yer)<4900:
			m.queue_free()
	dunya.yazi("+150", yer, Color("8afacb"))
	if not dunya.meydan.is_empty() or dunya.tekne != null:
		return
	var f: FizikKurucu = dunya.fizik
	var x := int(position.x) >> 4
	var y := int(position.y) >> 4
	if x < 3 or x >= f.gw-32 or y < 7:
		return
	var script_yol = preload("res://oyun/dunya/ust_gecit.gd")
	if script_yol._acik_yol(f,x-2,y) < 6:
		return
	for durak in dunya.camera_autoscroll:
		if absf(durak.x-position.x) < 104:
			return
	for yol in get_tree().get_nodes_in_group("ust_gecit"):
		if absf(yol.position.x-position.x) < 300:
			return
	var kopru = script_yol.new()
	kopru.genislik = 96
	kopru.position = position + Vector2(-40,-46)
	kopru.dunya = dunya
	kopru.kisa = true
	dunya.aktorler.add_child(kopru)


func _draw() -> void:
	if Ayar.evren == 64:
		CizHD.bulut(self,Vector2(1,0.5),19,Color("09102255"))
		if depo > 0:
			CizHD.levha(self,Rect2(-9,-32,18,12),Color("8fa6bd"),Color("36465f"),2.0)
			CizHD.levha(self,Rect2(-6.4,-29.4,12.8,7.8),Color("0b2338"),Color("123a50"),1.0,Color("06101c"),0.4)
			for i in depo:
				CizHD.levha(self,Rect2(-5+i*4,-28,3,4.6),Color("b4ffe0"),Color("38c890"),0.7,Color("0a4030"),0.3)
			for x in [-7.6,7.6]:
				CizHD.pul(self,Vector2(x,-26),0.8,Color("ffd56b"))
		return
	draw_rect(Rect2(-19,-1,40,3),Color("09102288"))
	if depo <= 0:
		return
	draw_rect(Rect2(-9,-32,18,12),Color("121d35"))
	draw_rect(Rect2(-8,-31,16,10),Color("536780"))
	draw_rect(Rect2(-7,-31,14,1),Color("cde3e8"))
	draw_rect(Rect2(-6,-29,12,7),Color("0b2338"))
	for i in depo:
		draw_rect(Rect2(-5+i*4,-28,3,4),Color("61ffbb"))
	for x in [-8,6]:
		draw_rect(Rect2(x,-28,2,2),Color("ffd56b"))


func _dagil() -> void:
	Skor.olay("siper")
	var p := global_position + Vector2(0, -16)
	Parcacik.kivilcim(p, Vector2.UP, 14, Color(0.65, 0.75, 0.9))
	Parcacik.duman(p, 4, Color(0.6, 0.65, 0.75, 0.7))
	dunya.ses("explosion")
	dunya.salla(0.1)
	# v5.42: yıkık aşama (siper_a_3) enkaz olarak kalır; artık mermi yutmaz
	_enkaz = ENKAZ_KARE
	depo = 0
	queue_redraw()
	_sprite.position.x = 0.0
	_doku_sec()
	_cs.set_deferred("disabled", true)
	set_deferred("monitoring", false)
