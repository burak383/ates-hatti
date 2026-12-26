## PATRON İDMANI: listedeki her patron kendi arenasında gelir, yenilince ödülsüz biter; moladan baştan başlanır, düşüren düşman yazılır.
##   XDG_DATA_HOME=BOŞ_KLASÖR godot --headless --path . --fixed-fps 60 res://testler/idman.tscn -- --menu --sessiz --sahnesiz [--cikti KLASOR]
extends Node

var ana
var hata := 0


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var a := OS.get_cmdline_user_args()
	var cikti := a[a.find("--cikti") + 1] if a.has("--cikti") else ""
	var ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await _bekle(40)
	ana = ekran.vp.get_child(0)
	Ayar.acik_bolum = 2
	_sina("yalnız karşılaşılanlar", DusmanDosyasi.idman(true).size() == 2 and DusmanDosyasi.idman(false).size() == 2)
	Ayar.acik_bolum = DusmanDosyasi.PATRON.size()
	for sekme in 2:
		for i in ([4, 5, 25] if cikti != "" else range(DusmanDosyasi.idman(sekme == 0).size())):
			await _patron(sekme, i, cikti)
	print("IDMAN hata=", hata)
	get_tree().quit(int(hata > 0))


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _sina(ad: String, dogru: bool, ek = "") -> void:
	if not dogru:
		hata += 1
		print("HATA ", ad, " ", ek)


func _foto(klasor: String, ad: String) -> void:
	if klasor != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(klasor.path_join(ad + ".jpg"), 0.92)


func _patron(sekme: int, i: int, cikti: String) -> void:
	var s: Array = DusmanDosyasi.idman(sekme == 0)[i]
	var once := [Ayar.kredi, Ayar.madalyalar.duplicate(true)]
	ana._show_title("idman")
	ana.screen._sekme_sec(sekme)
	if cikti != "":
		await _bekle(60)
	await _foto(cikti, "sayfa%d" % sekme)
	ana.screen._sec("i_%d" % i)
	var d = null
	for k in 1500:
		await get_tree().physics_frame
		if is_instance_valid(ana.dunya) and ana.dunya.frame > 5:
			d = ana.dunya
			d.god_mode = true
			if is_instance_valid(d.patron):
				break
	if d == null or not is_instance_valid(d.patron):
		_sina("patron gelmedi", false, [s, d.oyuncular[0].global_position if d else null, d._yerler.filter(func(y): return "_uy_" in y.tur) if d else null])
		await _foto(cikti, "yok%d_%d" % [sekme, i])
		return
	var beklenen: String = DusmanDosyasi.PATRON[s[0] - 1][0 if sekme else 2]
	_sina("doğru patron", d.bolum_no == s[0] and str(d.patron.tur if "tur" in d.patron else beklenen) == beklenen, [s, d.patron.tur if "tur" in d.patron else ""])
	if i == 5:
		d.god_mode = false
		d.oyuncular[0].koruma = 0.0
		d.oyuncular[0].can.kalan = 1
		d.oyuncular[0].canlar = 1
		d.oyuncular[0].vur(beklenen + ":hucum")
		_sina("düşüren", not d.dusuren.is_empty() and d.dusuren[0] == s[2], [s, d.dusuren])
		d.duraklat(true)
		await _bekle(5)
		await _foto(cikti, "mola%d" % sekme)
		d.mola_sec("yeniden")
		await _bekle(200)
		_sina("yeniden", is_instance_valid(ana.dunya) and ana.dunya != d and ana.dunya.bolum_no == s[0])
		d = ana.dunya
		d.oyuncular[0].koruma = 0.0
		d.oyuncular[0].can.kalan = 1
		d.oyuncular[0].vur(beklenen + ":hucum")
		d.meydan_bitir(false)
		await _bekle(150)
		await _foto(cikti, "dustu%d" % sekme)
		return
	d.meydan_bitir(true)
	await _bekle(180)
	if i == 4:
		await _foto(cikti, "bitti%d" % sekme)
	_sina("süre yazıldı", int(Skor.sayac.get("id:%d%s" % [s[0], s[1]], 0)) > 0 and Skor.sayac.has("idh:%d%s" % [s[0], s[1]]) == (d.vurulma == 0 if is_instance_valid(d) else true), Skor.sayac)
	_sina("ödül yok", once == [Ayar.kredi, Ayar.madalyalar], s)
