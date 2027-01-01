## Sürpriz alanı (easter egg / tuzak / yanlış yol): bölüm sahnesinin
## KÖKÜNE konan Area2D (Enemies altına değil; Dunya kökteki düğümleri
## olduğu gibi bölüme alır). İçine bir CollisionShape2D (dikdörtgen) konur,
## Inspector'dan tür seçilir.
##
##   EKSTRA_CAN  : giren oyuncuya +1 can (varsayılan tek sefer).
##   ANINDA_OLUM : değen oyuncu ölür (koruma süresindeyse koruma bitince).
##                 Oyuncu, Contra'daki gibi öldüğü yerde doğar.
##   GERI_ISINLA : ekran kararır, iki oyuncu birlikte `hedef`e taşınır,
##                 "YANLIŞ YOL!" yazısı çıkar.
##
## Alan yalnız "oyuncu girdi" der; sonucu oyuncunun ve Dunya'nın mevcut
## fonksiyonları uygular (can, vur, isinla). Online oyunda bu karar
## sunucuda verilecek.
## Test botu ANINDA_OLUM ve GERI_ISINLA alanlarından kaçınır (Hayalet).
@tool
class_name SurprizAlan
extends Area2D

enum Tur { EKSTRA_CAN, ANINDA_OLUM, GERI_ISINLA }

## Editörde alanın rengi (oyunda görünmez).
const RENK: Array[Color] = [Color(0.3, 1.0, 0.4, 0.3), Color(1.0, 0.2, 0.2, 0.3), Color(0.4, 0.6, 1.0, 0.3)]

@export var tur: Tur = Tur.EKSTRA_CAN:
	set(v):
		tur = v
		queue_redraw()
## Bir kez çalışır (EKSTRA_CAN için can çiftliği olmasın). ANINDA_OLUM'da kullanılmaz.
@export var tek_sefer := true
## GERI_ISINLA: varılacak nokta (oyuncunun ayak noktası).
@export var hedef: Marker2D
## GERI_ISINLA: ekrana çıkan yazı.
@export var yazi := "YANLIŞ YOL!"

var _kullanildi := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("surpriz_alan")
	collision_layer = 0                      # bu alanı kimse taramaz
	collision_mask = Katman.maske([Katman.OYUNCU])
	monitorable = false
	body_entered.connect(_girdi)


## Tuzak alanları her karede bakar: oyuncu koruma süresinde girip içinde
## beklerse body_entered bir daha gelmez.
func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or tur != Tur.ANINDA_OLUM:
		return
	for b in get_overlapping_bodies():
		if b is Oyuncu and (b as Oyuncu).canli():
			(b as Oyuncu).vur("tuzak", true)


func _girdi(body: Node2D) -> void:
	if _kullanildi or not body is Oyuncu:
		return
	var o := body as Oyuncu
	if not o.canli():
		return
	match tur:
		Tur.EKSTRA_CAN:
			_bitir()
			_ekstra_can(o)
		Tur.GERI_ISINLA:
			_geri_isinla(o.dunya)
		Tur.ANINDA_OLUM:
			pass                             # _physics_process halleder


func _bitir() -> void:
	if tek_sefer:
		_kullanildi = true
		set_deferred("monitoring", false)    # fizik geri çağrısında doğrudan kapatılmaz


func _ekstra_can(o: Oyuncu) -> void:
	var d = o.dunya
	o.canlar += 1
	o.can.kur(o.can.en_cok)
	d.yazi("+1 CAN", o.global_position + Vector2(0, -48), Color("7dff8a"))
	d.kivilcim(o.global_position + Vector2(0, -16), Color("7dff8a"))
	d.ses("extra_life")
	if d.hud:
		d.hud.canlar_parlasin()


func _geri_isinla(d) -> void:
	if hedef == null:
		push_warning("SurprizAlan '%s': hedef atanmamış" % name)
		return
	_kullanildi = true                       # karartma sürerken yeniden tetiklenmesin
	var katman := CanvasLayer.new()
	katman.layer = 50
	var perde := ColorRect.new()
	perde.color = Color(0, 0, 0, 0)
	perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	perde.position = Ekran.TAM.position
	perde.size = Ekran.TAM.size
	katman.add_child(perde)
	add_child(katman)
	var tw := create_tween()
	tw.tween_property(perde, "color:a", 0.85, 0.25)
	tw.tween_callback(func() -> void:
		# iki oyuncu birlikte taşınır (ikili oyunda biri geride kalmasın)
		for i in d.oyuncular.size():
			d.isinla(hedef.global_position + Vector2(18.0 * i, 0.0), d.oyuncular[i])
		if d.hud:
			d.hud.not_goster(yazi)
		d.ses("door"))
	tw.tween_property(perde, "color:a", 0.0, 0.35)
	tw.tween_callback(func() -> void:
		katman.queue_free()
		_kullanildi = tek_sefer
		if tek_sefer:
			monitoring = false)


## Test botu için: içine girilmemesi gereken alanın dünya dikdörtgeni
## (EKSTRA_CAN ve kullanılmış alanlar için boş).
func kacinilacak() -> Rect2:
	if tur == Tur.EKSTRA_CAN or (tur == Tur.GERI_ISINLA and _kullanildi):
		return Rect2()
	return kutu()


## Alanın dünya koordinatlarındaki dikdörtgeni (ilk dikdörtgen şekil).
func kutu() -> Rect2:
	for c in get_children():
		if c is CollisionShape2D and (c as CollisionShape2D).shape is RectangleShape2D:
			var cs := c as CollisionShape2D
			var b: Vector2 = (cs.shape as RectangleShape2D).size * global_scale
			return Rect2(cs.global_position - b / 2.0, b)
	return Rect2()


func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	for c in get_children():
		if c is CollisionShape2D and (c as CollisionShape2D).shape is RectangleShape2D:
			var cs := c as CollisionShape2D
			var b: Vector2 = (cs.shape as RectangleShape2D).size
			draw_rect(Rect2(cs.position - b / 2.0, b), RENK[tur])
