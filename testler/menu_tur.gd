## Menünün bütün sayfaları: taşan yazı denetimi ve (pencereyle, --cikti KLASOR) fotoğraf. --dil XX ile o dilde.
extends Node

var hata := 0
var say := 0
var cikti := ""


func _ready() -> void:
	if not OS.has_feature("editor"):
		get_tree().quit(2)
		return
	var a := OS.get_cmdline_user_args()
	cikti = a[a.find("--cikti") + 1] if a.has("--cikti") else ""
	var ekran = preload("res://game/ekran.tscn").instantiate()
	add_child(ekran)
	await _bekle(40)
	var b = ekran.vp.get_child(0).screen
	b.pickable = 20
	b.level_i = 6
	Skor.sayac = {"dusman": 321, "patron": 14, "t:sure": 1234567, "t:olum": 41, "t:vurulma": 230, "t:atis": 9120, "t:isabet": 4410, "av:soldier": 210, "av:sniper": 64,
		"dus:sniper": 9, "dus:gaz": 4, "dus:boss_drake@3": 11, "av:kurbaga": 12, "av:turret": 30, "av:drone": 8, "id:1patron": 1460, "idh:1patron": 1}
	Ayar.acik_bolum = 21
	for i in range(b.level_adlari.size(), Hikaye.SON):
		b.level_adlari.append("BÖLÜM %d" % (i + 1))
	for sayfa in ["ana", "urun g_kamuflaj", "urun r_turkuaz", "urun b_iz_mor", "urun y_kazanc", "urun y_kalp", "urun s_sl_kaplan", "urun p_altin", "urun d_dr_altin"] + Gorunum.GOVDELER.map(func(g: Dictionary) -> String: return "urun v_" + g.id) + b.BASLIKLAR.keys():
		if " " in sayfa:
			b.urun = sayfa.get_slice(" ", 1)
		b._sayfa_kur(sayfa.get_slice(" ", 0))
		for s in maxi(1, b.sekmeler.size()):
			if s > 0:
				b._sekme_sec(s)
			for y in (b._yaprak_sayisi() if b.icerik else 1):
				if y > 0:
					b._yaprak(1)
				var kac: int = ceili(b.ids.size() / float(maxi(1, b.gor))) if not b.izgara else 1
				for k in maxi(1, kac):
					if k > 0:
						b.kaydir(b.gor)
					await _bekle(9)
					await _denetle(b, "%s_%d_%d_%d" % [sayfa, s, y, k])
	Surdur._okundu = true      # yarım kalan oyun: DEVAM ET ve YENİ OYUN
	Surdur._k = {"n": 12, "x": 1.0, "tasinan": {}}
	b._sayfa_kur("ana")
	await _bekle(9)
	await _denetle(b, "ana_devam")
	if not Dil.turkce():
		for k in Dil.eksik:
			print("EKSİK | ", k.c_escape())
	print("MENU TUR ", say, " hata=", hata)
	get_tree().quit(int(hata > 0))


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _denetle(b, ad: String) -> void:
	say += 1
	for y in b.find_children("*", "Yazi", true, false):
		if not y.is_visible_in_tree() or y.text == "":
			continue
		var k: Vector2 = y.get_global_transform().get_scale()
		var en: float = Yazi.width_of(y.text, y.boyut) * k.x
		var x: float = y.global_position.x - (en if y.hiza == Yazi.Hiza.SAG else (en * 0.5 if y.hiza == Yazi.Hiza.ORTA else 0.0))
		if x < 1.0 or x + en > 425.0:
			hata += 1
			print("TAŞTI ", ad, " | ", y.text, " | ", roundi(x), "..", roundi(x + en))
	if b.sayfa == "urun":      # sağdaki satırlar birbirine değmesin
		var sutun: Array = b.sayfa_kok.get_children().filter(func(y: Node) -> bool: return y is Yazi and y.visible and y.text != "" and y.hiza == Yazi.Hiza.SOL and y.position.x > 170.0 and y.position.y < 160.0)
		sutun.sort_custom(func(x: Yazi, y: Yazi) -> bool: return x.position.y < y.position.y)
		for i in range(1, sutun.size()):
			if sutun[i].position.y - sutun[i - 1].position.y < 13.5:
				hata += 1
				print("DEĞDİ ", ad, " | ", sutun[i - 1].text, " | ", sutun[i].text)
	for i in b.etiketler.size():      # düğmenin adı ile değeri üst üste binmesin
		var e: Yazi = b.etiketler[i]
		var d: Yazi = b.degerler[i]
		if e.visible and d.text != "" and absf(e.position.y - d.position.y) < 9.0 and e.position.x + Yazi.width_of(e.text, e.boyut) * e.scale.x > d.position.x - Yazi.width_of(d.text) - 2.0:
			hata += 1
			print("ÇAKIŞTI ", ad, " | ", e.text, " | ", d.text)
	if cikti != "" and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(cikti.path_join(ad + ".jpg"), 0.9)
