extends Node
## 12.38: kesilmiş kuklalar (PozOrgu "kat", "ik"). Her hareketin pozu var mı, ayak yerde kayıyor mu, namlu sonlu mu?
##   godot --headless --path . --fixed-fps 60 res://testler/poz38.tscn -- --sessiz
## Pencereyle ve --cikti DOSYA.png ile: altı patron, parçaları kopmuş ve sersemlemiş hâlde.

const PATRON := {"iki_ayakli": [96, Vector2(48, 95)], "muhafiz": [200, Vector2(100, 199)], "komiser": [128, Vector2(64, 127)],
	"kovan_zihni": [208, Vector2(104, 207)], "biyo_cekirdek": [192, Vector2(96, 190)], "tohum_kovani": [176, Vector2(88, 175)],
	"kusatma_yuruteci": [154, Vector2(77, 153), "yuruyen_kovan"], "yildirim_topu": [248, Vector2(124, 246), "yorunge_lazeri"], "ilk_zihin": [208, Vector2(104, 207), "demir_zihin"]}      # üçüncüsü: iskeleti alınan patron
var hata := 0


class Hedef extends Node2D:
	var parcalar := []


func sina(kosul: bool, ne: String) -> void:
	if not kosul:
		hata += 1
		print("HATA ", ne)


## Hareketi `n` adım oynatır; basan ayakların dünyadaki en büyük kayması (birim/adım); y = 1: gövde yerde yürürken iki ayak birden havada kaldı.
func oynat(p: Node2D, s: IskeletSerit, ad: String, n: int, hiz := 0.0) -> Vector2:
	var c := s._cizim
	var yer: Array = c.v.ik.map(func(z): return c.v.poz["dur"].dogru[z[2]].y)
	var once := []
	var kayma := Vector2.ZERO
	var havada := 0
	for k in n:
		p.position.x += hiz
		s.goster(ad, 0)
		await get_tree().physics_frame
		if c._b.is_empty():
			continue
		var simdi: Array = c.v.ik.map(func(z): return c._b[z[2]].origin + Vector2(p.position.x, 0.0))
		if k > 30 and not once.is_empty():
			var basan := false
			for i in simdi.size():
				if absf(simdi[i].y - yer[i]) < 0.05 and absf(once[i].y - yer[i]) < 0.05:
					kayma.x = maxf(kayma.x, absf(simdi[i].x - once[i].x))
					basan = true
			havada = 0 if basan else havada + 1       # ayak değiştirirken en çok iki adım
			kayma.y = maxf(kayma.y, float(not simdi.is_empty() and havada > 2))
		once = simdi
		sina(s.yuzey_nokta(Vector2(50, 60)).is_finite(), ad + " nokta sonsuz")
	return kayma


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	for ad in PATRON:
		var p := Node2D.new()
		add_child(p)
		var s: IskeletSerit = IskeletSerit.olustur("res://assets/v57/patron/" + (PATRON[ad][2] if PATRON[ad].size() > 2 else ad), PATRON[ad][0], 1.0, PATRON[ad][1])
		if PATRON[ad].size() > 2:
			s.cizim_adi = ad
		s.sola = false
		p.add_child(s)
		s.goster("Idle", 0)
		var c := s._cizim
		sina(c != null, ad + " kukla yok")
		if c == null:
			continue
		for d in c.v.dizi:
			for q in c.v.dizi[d]:
				sina(c.v.poz.has(q[0]), "%s %s: %s pozu yok" % [ad, d, q[0]])
		for d in ["Idle", "Prepare", "Attack", "Sersem", "Topar", "Death"]:
			sina(c.v.dizi.has(d), "%s %s yok" % [ad, d])
		var bekle: Vector2 = await oynat(p, s, "Idle", 170)
		sina(bekle.length() < 0.02, "%s beklerken ayak oynuyor %s" % [ad, bekle])
		c.oyna("Sersem")
		await oynat(p, s, "Idle", 70)
		sina(c._ara == "" and c._oyun == "Idle", ad + " sersemlikten çıkmadı")
		var yuru := Vector2.ZERO
		if c.v.adim > 0.0:
			yuru = await oynat(p, s, "Walk", 150, 1.3)
			sina(yuru.x < 0.25 and yuru.y < 0.5, "%s yürürken ayak kayıyor %s" % [ad, yuru])
		await oynat(p, s, "Attack", 40)
		await oynat(p, s, "Death", 90)
		print("PATRON %s poz %d hareket %d ayak kayması bekle %.3f yürü %.3f" % [ad, c.v.poz.size(), c.v.dizi.size(), bekle.x, yuru.x])
		p.queue_free()
	var i := OS.get_cmdline_user_args().find("--cikti")
	if i >= 0 and DisplayServer.get_name() != "headless":
		await foto(OS.get_cmdline_user_args()[i + 1])
	print("POZ38 %d hata=%d" % [PATRON.size(), hata])
	get_tree().quit(1 if hata else 0)


func foto(yol: String) -> void:
	var hepsi: Array[Hedef] = []
	for ad in PATRON:
		var p := Hedef.new()
		for k in 3:
			var a := PatronParcasi.new("a", 100)
			p.parcalar.append(a)
			p.add_child(a)
		var s: IskeletSerit = IskeletSerit.olustur("res://assets/v57/patron/" + ad, PATRON[ad][0], 1.0, PATRON[ad][1])
		s.sola = false
		p.add_child(s)
		p.position = Vector2(140 + hepsi.size() % 3 * 270, 215 + hepsi.size() / 3 * 235)
		add_child(p)
		hepsi.append(p)
	for k in 40:
		for p in hepsi:
			(p.get_child(3) as IskeletSerit).goster("Idle", 0)
			if k == 30:
				p.parcalar[0].hp = 0
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(yol)
