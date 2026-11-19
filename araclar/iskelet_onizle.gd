## İskeletli patron önizleme aracı: bir patron klasörünün iskelet.json'unu
## yükler, oyunu açmadan bekleme / yürüme / saldırı / isabet / ölüm
## pozlarını tek bir ızgara resmine çizer (kemik yerleştirmeyi ayarlamak için).
## Kullanım (Xvfb gerekir):
##   DISPLAY=:99 godot --path . -s araclar/iskelet_onizle.gd --resolution 1280x720 -- KLASOR KARE CAPA_X CAPA_Y CIKTI.png [KAT] [SATIRLAR]
## Örnek: ... -- res://assets/v57/patron/karakoncolos 134 67 133 /tmp/o.png 1.8 saldiri,olum
extends SceneTree

var _satir: Array = []
var _cikti := ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var klasor := a[0]
	var kare := int(a[1])
	var capa := Vector2(float(a[2]), float(a[3]))
	_cikti = a[4]
	var kat := float(a[5]) if a.size() > 5 else 1.0
	root.size = Vector2i(1280, 720)
	var zemin := ColorRect.new()
	zemin.color = Color(0.2, 0.22, 0.3)
	zemin.size = Vector2(1280, 720)
	root.add_child(zemin)
	# her satır: [başlık, durum, süre listesi, isteğe bağlı isabet]
	var sutun := 5
	var yatay := 1280.0 / sutun
	var tanim := [
		["bekle", "Idle", [0.0, 0.8, 1.6, 2.4, 3.2]],
		["yuru", "Walk", [0.3, 0.6, 0.9, 1.2, 1.5]],
		["saldiri", "Attack", [0.1, 0.21, 0.3, 0.45, 0.8]],
		["isabet", "Idle", [0.05, 0.1, 0.2, 0.3, 0.4]],
		["olum", "Death", [0.2, 0.5, 0.9, 1.3, 1.8]],
	]
	if a.size() > 6:
		var secili := a[6].split(",")
		var bilinen: Array = tanim.map(func(q): return q[0])
		var yeni: Array = []
		for ad in secili:
			var ix := bilinen.find(ad)
			if ix >= 0:
				yeni.append(tanim[ix])
			elif ad.begins_with("Attack"):
				yeni.append([ad, ad, [0.1, 0.21, 0.3, 0.45, 0.8]])
			elif ad.begins_with("Prepare") or ad == "Aim":
				yeni.append([ad, ad, [0.05, 0.15, 0.3, 0.6, 1.0]])
			elif ad.begins_with("WalkAttack") or ad == "Run":
				yeni.append([ad, ad, [0.3, 0.6, 0.9, 1.2, 1.5]])
		tanim = yeni
	var satir_y := 720.0 / tanim.size()
	for r in tanim.size():
		for c in sutun:
			var ata := Node2D.new()
			ata.position = Vector2(yatay * (c + 0.5), satir_y * (r + 1) - 8.0)
			root.add_child(ata)
			var s := IskeletSerit.olustur(klasor, kare, kat, capa)
			ata.add_child(s)
			s.sola = false
			s.goster(tanim[r][1], 0)
			var hedef: float = tanim[r][2][c]
			var dt := 1.0 / 60.0
			var n := int(hedef / dt)
			if tanim[r][0] == "isabet":
				s.set("_isabet_v", 30.0)
			if tanim[r][0] == "yuru" or str(tanim[r][0]).begins_with("WalkAttack") or tanim[r][0] == "Run":
				s.set("_hiz", 70.0)
			for i in n:
				s.call("_process", dt)
			_satir.append(s)
	await process_frame
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(_cikti)
	quit()
