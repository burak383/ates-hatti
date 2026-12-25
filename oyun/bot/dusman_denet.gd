## v5.20: DÜŞMAN DENETİMİ — test botu koşarken (--dusman-denet DOSYA) her
## fizik karesinde ekrandaki düşmanlara bakıp görsel / mantık hatalarını bir
## CSV'ye yazar (yaz()). Aranan sorunlar: gömülü ya da suda düşman, sandığın
## içinde düşman, çizimin altı ile zemin arasında fark (havada / gömülü
## çizim), ekranın ortasında yoktan beliren düşman, kalabalık ve ani doğum,
## 2 sn kıpırdamadan duran yürüyen düşman, ekran kenarında takılan, üst üste
## binenler; ayrıca kamera ve oyuncu sıçramaları ve eksik animasyon kareleri.
## Aynı sorun tekrar tekrar yazılmasın diye _bildirildi anahtarı kullanılır.
## `ana` Main'dir (ana.dunya o anki bölüm).
class_name DusmanDenet
extends Node

# Bu türler yerde yürür: kıpırdamadan durmaları ("takili") sorun sayılır.
const YURUYENLER := ["soldier", "yaratik", "uzayli", "orumcek_bot", "grenade_thrower"]
var ana
var dosya := ""
var satirlar: Array[String] = []
var _izler := { }            # düşman kimliği -> [son konum, kıpırdamama karesi, kenarda kare]
var _bildirildi := { }       # aynı bildirimi iki kez yazmamak için
var _dogumlar: Array[int] = []    # son 60 karedeki doğum kareleri
var _gorulen := { }
var _bolum := -1
var _atlas_img: Image
var _alt_onbellek := { }     # doku -> çizimin en alttaki dolu satırı (ayak farkı için)
var _cam_onceki := Vector2.INF
var _oyuncu_onceki := { }
# Havada durması normal olanlar: ayak farkı denetiminden muaf.
const UCANLAR := ["drone", "jetpack", "flying_capsule", "weapon_item", "akbaba", "ucan", "yarasa", "ari", "balon", "mayin", "nehir_mayini", "sinek"]
var en_cok := { }            # bölüm -> [ekranda en çok düşman, hangi karede, 1 sn'de en çok doğum]


func _physics_process(_delta: float) -> void:
	var d = ana.dunya if ana else null
	if d == null or not is_instance_valid(d) or d.tamam:
		return
	if d.bolum_no != _bolum:
		_bolum = d.bolum_no
		_izler.clear()
		_bildirildi.clear()
		_dogumlar.clear()
		_gorulen.clear()
		_cam_onceki = Vector2.INF
		_oyuncu_onceki.clear()
		en_cok[_bolum] = [0, 0, 0]
	var f: int = d.frame
	Sprites.eksik_say = true    # eksik kareler Sprites'ta sayılsın (yaz() döker)

	# Kamera ya da oyuncu bir karede çok sıçradıysa bildir (v5.20: ekran kaymasın).
	if _cam_onceki != Vector2.INF and d.cam.distance_to(_cam_onceki) > 8.0:
		_bildir(d, "kamera_sicrama", null, "%.0f px" % d.cam.distance_to(_cam_onceki), 30)
	_cam_onceki = d.cam
	for o in d.oyuncular:
		var op: Vector2 = o.global_position
		var onc = _oyuncu_onceki.get(o.no)
		if onc != null and op.distance_to(onc[0]) > 14.0 and o.canli() and onc[1] == "oyun" and o.dm.ad == "oyun" and o.koruma < 1.0:
			_bildir(d, "oyuncu_sicrama", null, "%.0f px oyuncu %d" % [op.distance_to(onc[0]), o.no], 30)
		_oyuncu_onceki[o.no] = [op, o.dm.ad]
	var ekrandakiler := []
	for e in d.get_tree().get_nodes_in_group("dusman"):
		# Patronlar ve platform gibi davranan mekanikler denetlenmez.
		if not (e is Dusman) or e.olu or e.patron:
			continue
		if e.tur in DusmanKatalogu.YOLLAR and e.tur in ["asansor", "yatay_platform", "bant", "pres"]:
			continue
		var id: int = e.get_instance_id()
		# İlk görülüşte: doğum sayacına ekle; ekranın ortasında doğduysa bildir
		# (kenardan girmeyen düşman oyuncuya "yoktan var olmuş" görünür).
		if not _gorulen.has(id):
			_gorulen[id] = true
			if not e.tur in ["flying_capsule", "weapon_item", "grenade", "kaya_tasi", "shockwave", "tank_mermisi", "akbaba_fuze", "patron_hamle", "kiris", "dal", "kutuk", "nehir_mayini", "zehir_gazi", "elektrik_zemin", "gaz_bacasi", "alev_jeti", "kulube"]:
				_dogumlar.append(f)

				var ep: Vector2 = e.global_position - d.cam
				if f > 30 and ep.x > 28.0 and ep.x < Dunya.VIEW.x - 28.0 and ep.y > 8.0 and ep.y < Dunya.VIEW.y - 8.0 and e.sprite.visible:
					_bildir(d, "ekranda_belirdi", e, "ekran x=%d y=%d" % [int(ep.x), int(ep.y)], 0)
		if not d.ekranda(e.global_position, -4.0):
			continue
		if e.tur in ["flying_capsule", "weapon_item", "grenade", "kaya_tasi", "shockwave", "tank_mermisi", "akbaba_fuze", "patron_hamle", "kiris", "dal", "kutuk", "nehir_mayini", "zehir_gazi", "elektrik_zemin", "gaz_bacasi", "alev_jeti", "kulube", "soldier_generator", "grenade_generator"]:
			continue
		ekrandakiler.append(e)
	while not _dogumlar.is_empty() and _dogumlar[0] < f - 60:
		_dogumlar.remove_at(0)
	# Kalabalık / ani doğum eşikleri v5.19'daki doğma sınırlarıyla (ekranda
	# en çok 5, 9 karede bir doğum) uyumlu olmalı.
	var ec: Array = en_cok[_bolum]
	if ekrandakiler.size() > ec[0]:
		ec[0] = ekrandakiler.size()
		ec[1] = f
	ec[2] = maxi(ec[2], _dogumlar.size())
	if ekrandakiler.size() >= 7:
		_bildir(d, "kalabalik", ekrandakiler[0], "ekranda %d düşman" % ekrandakiler.size(), 120)
	if _dogumlar.size() >= 5:
		_bildir(d, "ani_dogum", ekrandakiler[0] if not ekrandakiler.is_empty() else null, "1 sn'de %d doğum" % _dogumlar.size(), 120)
	# Aşağıdakiler pahalı (ışın, doku okuma): 6 karede bir bakılır.
	if f % 6 != 0:
		return
	var sandiklar := []
	for e in d.get_tree().get_nodes_in_group("dusman"):
		if e is Dusman and e.tur == "flying_capsule" and not e.olu:
			sandiklar.append(e)
	for e in ekrandakiler:
		var p: Vector2 = e.global_position
		var id: int = e.get_instance_id()

		# Gömülü: gövdenin hemen üstündeki nokta katı karoda.
		if d.fizik.kati_mi(floori(p.x) >> 4, floori(p.y - 10.0) >> 4):
			_bildir(d, "gomulu", e, "", 0)

		var k: int = d.col_at(p.x, p.y - 3.0)
		if k == 4 and not e.tur in ["dalgic", "su_alti", "balik"]:
			_bildir(d, "suda", e, "kod 4", 0)
		for s in sandiklar:
			if absf(s.global_position.x - p.x) < 14.0 and absf(s.global_position.y - p.y) < 20.0:
				_bildir(d, "sandikta", e, "", 0)

		# Ayak farkı yalnız duran düşmanda ölçülür (yürürken çizim oynar).
		if iz_duruyor(e) and not _ucan(e.tur) and e.tur != "sandbag_sniper":
			var fark := _ayak_farki(d, e)
			if fark != INF and (fark > 3.5 or fark < -4.5):
				_bildir2(d, "ayak:%s:%d" % [e.tur, roundi(fark)], "ayak_farki", e, "%+.0f px (artı: havada) y=%.1f kod=%x yerde=%s zy=%.1f" % [fark, e.global_position.y, e.kod, str(e.is_on_floor()), d.fizik.zemin_y(e.global_position.x, e.global_position.y - 9.0)])
		# İz: 1,5 px'ten az oynadıysa "kıpırdamıyor" sayacı, ekran kenarının
		# 10 px içindeyse "kenarda" sayacı her bakışta 6 kare artar.
		var iz: Array = _izler.get(id, [p, 0, 0])
		if p.distance_to(iz[0]) < 1.5:
			iz[1] += 6
		else:
			iz[1] = 0
		var cam: Vector2 = d.cam
		iz[2] = iz[2] + 6 if (p.x < cam.x + 10.0 or p.x > cam.x + Dunya.VIEW.x - 10.0) else 0
		iz[0] = p
		_izler[id] = iz
		if iz[1] >= 120 and e.tur in YURUYENLER:
			_bildir(d, "takili", e, "2 sn kıpırdamadı", 0)
		if iz[2] >= 90:
			_bildir(d, "kenarda", e, "ekran kenarında", 0)
	for i in ekrandakiler.size():
		for j in range(i + 1, ekrandakiler.size()):
			var a = ekrandakiler[i]
			var b = ekrandakiler[j]
			if a.global_position.distance_to(b.global_position) < 5.0:
				_bildir(d, "ust_uste", a, b.tur, 0)


# Düşman en az 12 karedir (0,2 sn) yerinden oynamadıysa duruyor sayılır.
func iz_duruyor(e) -> bool:
	var iz = _izler.get(e.get_instance_id())
	return iz != null and iz[1] >= 12


func _ucan(tur: String) -> bool:
	for u in UCANLAR:
		if tur.contains(u):
			return true
	return false

# Çizimin en alttaki dolu pikseli ile altındaki zemin arasındaki fark (px).
# Artı: çizim havada, eksi: zemine gömülü. Dokunun alt satırı bir kez
# bulunup önbelleğe alınır; zemin, aşağı atılan bir ışınla aranır.
func _ayak_farki(d, e) -> float:
	var s: Sprite2D = e.sprite
	if s == null or not s.visible or s.texture == null:
		return INF
	var anahtar = s.texture.get_instance_id()
	var alt: float
	if s.region_enabled:
		anahtar = str(s.region_rect)
	if _alt_onbellek.has(anahtar):
		alt = _alt_onbellek[anahtar]
	else:
		var img: Image
		if s.region_enabled:
			if _atlas_img == null:
				_atlas_img = s.texture.get_image()
			img = _atlas_img.get_region(Rect2i(s.region_rect))
		else:
			img = s.texture.get_image()
		var u := img.get_used_rect()
		alt = float(u.position.y + u.size.y)
		if not s.region_enabled:      # HD dokular oyun ölçüsünden büyüktür
			alt *= float(s.texture.get_height()) / maxf(1.0, img.get_height())
		_alt_onbellek[anahtar] = alt
	var cizim_alt: float = s.global_position.y + s.offset.y + alt
	var uzay: PhysicsDirectSpaceState2D = d.get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(Vector2(e.global_position.x, cizim_alt - 14.0),
		Vector2(e.global_position.x, cizim_alt + 40.0), Katman.maske([Katman.ZEMIN, Katman.PLATFORM]))
	var r := uzay.intersect_ray(q)
	if r.is_empty():
		return INF
	return float(r.position.y) - cizim_alt


# Bildirim satırı: bölüm, kare, tür, düşman, sütun, satır (karo), ek bilgi.
# _bildir2 anahtarı çağıran verir (ör. türe göre bir kez); _bildir ise
# düşman başına ya da `tekrar` karede bir kez yazar (0 = düşman başına bir).
func _bildir2(d, anahtar: String, tur: String, e, ek: String) -> void:
	if _bildirildi.has(anahtar):
		return
	_bildirildi[anahtar] = true
	var p: Vector2 = e.global_position
	satirlar.append("%d,%d,%s,%s,%d,%d,%s" % [d.bolum_no, d.frame, tur, e.tur, int(p.x) >> 4, int(p.y) >> 4, ek])


func _bildir(d, tur: String, e, ek: String, tekrar: int) -> void:
	var anahtar := "%s:%d" % [tur, e.get_instance_id() if e else 0]
	if tekrar > 0:
		anahtar = "%s:%d" % [tur, d.frame / tekrar]
	if _bildirildi.has(anahtar):
		return
	_bildirildi[anahtar] = true
	var p: Vector2 = e.global_position if e else d.cam
	satirlar.append("%d,%d,%s,%s,%d,%d,%s" % [d.bolum_no, d.frame, tur, e.tur if e else "-", int(p.x) >> 4, int(p.y) >> 4, ek])


# Koşu bitince çağrılır: satırlar, eksik kareler ve bölüm özetleri (OZET).
func yaz() -> void:
	var f := FileAccess.open(dosya, FileAccess.WRITE)
	f.store_line("bolum,kare,tur,dusman,sutun,satir,ek")
	for s in satirlar:
		f.store_line(s)
	for k in Sprites.eksik:
		f.store_line("0,0,eksik_kare,%s,0,0,%d kez" % [k, Sprites.eksik[k]])
	for b in en_cok:
		f.store_line("%d,%d,OZET,ekranda_en_cok=%d,1sn_dogum_en_cok=%d,," % [b, en_cok[b][1], en_cok[b][0], en_cok[b][2]])
	f.close()
