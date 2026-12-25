extends Node2D

## Evren görünümünü değiştirmeden eşli oyunda can ve silah paylaşır.
const RENK := {8:Color("ffbc58"),16:Color("76fba7"),32:Color("65dfff")}
const BUTON := Rect2(188,38,50,22)

var d
var bag
var oyuncu := 0
var pay := [-999,-999]
var takas := 0
var rozet: CanvasLayer
var cizim: Node2D

func kur(dunya) -> void:
	d = dunya
	bag = d.get_parent().get("yerel")
	oyuncu = 1 if bag and bag.konuk() else 0
	d.add_child(self)
	if d.oyuncular.size() < 2:
		return
	rozet = CanvasLayer.new()
	rozet.layer = 8
	add_child(rozet)
	cizim = Node2D.new()
	cizim.draw.connect(_buton_ciz)
	rozet.add_child(cizim)
	if bag and bag.acik:
		cizim.position.y = 9       # çevrimiçinde üstte AĞ düğmesi durur

func tus(i: int) -> void:
	if d.tamam or d.duraklatildi or i < 0 or i > 1 or i >= d.girdiler.size():
		return
	if bag and bag.konuk():
		if i == 0 and not bag.donuyor:
			bag._yolla(1,PackedByteArray([86,1]))
		return
	if bag and bag.evde() and i != 0:
		return
	d.girdiler[i].dokunus |= 1024

# Eşi dönmeyen oyuncu tek başına sürüyor.
func _tek() -> bool:
	return bag and bag.yalniz >= 0

func girdi(e: InputEvent, ekran) -> bool:
	if d.oyuncular.size() < 2 or _tek() or d.duraklatildi or d.tamam:
		return false
	if bag and bag.acik and bag.panel and bag.panel.visible:
		return false
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_E,KEY_H]:
		tus(0 if e.keycode == KEY_E else 1)
		return true
	if e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_RIGHT_STICK:
		tus(maxi(0,Input.get_connected_joypads().find(e.device)))
		return true
	if (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		if BUTON.has_point(ekran.oyun_noktasi(e.position)-cizim.position):
			tus(0 if bag and bag.konuk() else oyuncu)
			return true
	return false

func _paylas(i: int, o) -> bool:
	if d.oyuncular.size() < 2 or d.frame - pay[i] < 120:
		return false
	var k = d.oyuncular[1-i]
	if not k.canli() or not o.canli() or o.global_position.distance_to(k.global_position) > 60:
		return false
	if o.girdi.basili(Girdi.YUKARI) and o.canlar > 1 and k.canlar < 99:
		o.canlar -= 1
		k.canlar += 1
		d.yazi("+1 CAN",k.global_position + Vector2.UP*36,RENK[16])
	elif o.girdi.basili(Girdi.ASAGI):
		var eski: int = k.silah_no
		var sv: int = k.silah_seviye
		k.silah_no = o.silah_no
		k.silah_seviye = o.silah_seviye
		o.silah_no = eski
		o.silah_seviye = sv
		d.yazi("TAKAS",k.global_position + Vector2.UP*36,RENK[8])
	else:
		return false
	pay[i] = d.frame
	takas += 1
	d.ses("powerup")
	return true

func adim() -> void:
	if d.oyuncular.size() < 2:
		return
	if is_instance_valid(rozet):
		rozet.visible = not d.duraklatildi and not d.tamam and not _tek()
	for i in d.oyuncular.size():
		if d.girdiler[i].yeni_basildi(1024):
			_paylas(i,d.oyuncular[i])

func _buton_ciz() -> void:
	# Ekran dokunmatiğinde görünen paylaşım düğmesi; herhangi bir bit/evren yazısı yok.
	cizim.draw_rect(BUTON,Color("0c1024e4"))
	cizim.draw_rect(BUTON,Color("9ad9f3"),false,5.0,1.5)
	var c := Color("d9f2ff")
	for x in [201.0,224.0]:
		cizim.draw_circle(Vector2(x,44),3.0,c)
		cizim.draw_arc(Vector2(x,57),6.0,PI,TAU,12,c,2.0,true)
	cizim.draw_line(Vector2(211,50),Vector2(215,50),Color("ffe58b"),2.0,true)
	cizim.draw_line(Vector2(213,48),Vector2(213,52),Color("ffe58b"),2.0,true)
