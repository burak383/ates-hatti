extends Node

var hata := 0
var say := 0

func dene(ok: bool) -> void:
	say += 1
	if not ok:
		hata += 1
		push_error("Renk kontrolü %d" % say)

func _ready() -> void:
	var hd := preload("res://oyun/oyuncu/hd_komando.gd").new()
	add_child(hd)
	var ilk = Ayar.gorunum[0]
	var o := {"no":1, "dm":{"ad":"merdiven","kare":0}, "merdiven_adim":6,
		"tabanca":{"geri_tepme":0}, "sola":false, "suda":false, "dunya":{"frame":6}}
	for kim in ["mavi","kizil","mavi"]:
		Ayar.gorunum[0] = kim
		for durum in ["merdiven","yerde_olu","oyun"]:
			o.dm.ad = durum
			o.suda = durum == "oyun"
			hd.pose(o,"",false,0,Color(1.6,1.3,0.6))
			dene(hd.kim == Gorunum.secili(1))
			dene(hd.material.get_shader_parameter("ton") == Gorunum.KIYAFET[Gorunum.renk(hd.kim)].ton)
			dene(hd.modulate.s < 0.001 and hd.modulate.a == 1.0)
			dene(hd.visible and hd.texture == hd.ek)
	Ayar.gorunum[0] = ilk
	print("RENK13 ",say," hata=",hata)
	get_tree().quit(int(hata>0))
