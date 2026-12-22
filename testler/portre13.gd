extends Node
const P = preload("res://game/sahne/portre13.gd")
var say := 0
var hata := 0

func dene(k:bool) -> void:
	say += 1
	if not k:
		hata += 1
		push_error("portre kontrolü %d" % say)

func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var eski := Ayar.gorunum.duplicate()
	var once := Gorunum.tum_acik
	Gorunum.tum_acik = true
	Ayar.evren = 64
	for a in Gorunum.LISTE:
		Ayar.gorunum[0] = a.id
		var rol := "KIZIL" if a.id=="kizil" else "MAVİ"
		dene(P.kim(rol,false)==a.id)
		for b in Gorunum.LISTE:
			Ayar.gorunum[1] = b.id
			var bir := P.kim("KIZIL",true)
			var iki := P.kim("MAVİ",true)
			dene((bir==a.id and iki==b.id) or (bir==b.id and iki==a.id))
			dene(P.ad("MAVİ",true)!=P.ad("KIZIL",true))
	for rol in P.YUZ:
		var tex := P.doku(rol)
		dene(tex.get_width()>=256 and tex.get_height()>=256)
		dene(Rect2(Vector2.ZERO,tex.atlas.get_size()).encloses(tex.region))
	for n in range(1,22):
		for kip in ["giris","cikis"]:
			for s in TelsizKutusu.bolum_satirlari(n,kip,true):
				if s.kim!="":
					dene(s.portre is AtlasTexture)
	Gorunum.tum_acik = once
	Ayar.gorunum = eski
	print("PORTRE13 ",say," hata=",hata)
	get_tree().quit(int(hata>0))
