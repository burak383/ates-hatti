## v5.56: ipucu simgeleri sayfası (Xvfb gerekir). Her stil için bir PNG: DIZIN/tus_<stil>.png
##   godot --path . --rendering-driver opengl3 --resolution 1280x720 res://araclar/tus_sayfa.tscn -- DIZIN
extends Node

const SATIRLAR := [
	"> / SOL ÇUBUK", "Z / A", "X / X", "YUKARI + ATEŞ", "{asagi}", "V / B (BASILI)", "C / LB-RB",
	"KAÇIŞ: C / LB-RB = ATIL", "START'A BAS", "START: DEVAM     SELECT: ANA MENÜ",
	"A: İLERİ   START: ATLA", "SELECT: SİLAH DEĞİŞTİR", "SELECT BASILI TUT: AŞIRI YÜKLEME",
	"ZIPLA / ATEŞ: HIZLANDIR", "HAZIR!  BAŞLAMAK İÇİN START YA DA A",
]
var dizin := "/tmp"
var adim := 0
var kok: Node2D
var stiller := ["klavye", "xbox", "ps", "switch"]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		dizin = a[0]


func _process(_d: float) -> void:
	adim += 1
	var faz := adim % 6
	var n := adim / 6
	if faz == 1 and n < stiller.size():
		if kok != null:
			kok.queue_free()
		TusIpucu.stil_ayarla_test(stiller[n])
		kok = Node2D.new()
		kok.scale = Vector2(3, 3)
		add_child(kok)
		var bg := ColorRect.new()
		bg.color = Color(0.1, 0.08, 0.18)
		bg.size = Vector2(426, 240)
		kok.add_child(bg)
		var bas := Yazi.new()
		bas.text = stiller[n].to_upper()
		bas.color = Color("ffc060")
		bas.position = Vector2(8, 4)
		kok.add_child(bas)
		for i in SATIRLAR.size():
			var y := Yazi.new()
			y.text = SATIRLAR[i]
			y.color = Color("fff2a0")
			y.position = Vector2(8, 20 + i * 14)
			kok.add_child(y)
	if faz == 4 and n < stiller.size():
		get_tree().root.get_texture().get_image().save_png("%s/tus_%s.png" % [dizin, stiller[n]])
	if n >= stiller.size():
		get_tree().quit()
