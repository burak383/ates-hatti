extends Node
## Türkçe kalan ekran yazıları: ayarların bütün değerleri ve betiklerdeki metinler her dilde çevrilebiliyor mu?
##   godot --headless --path . res://testler/ceviri.tscn -- --sessiz
## Ekrana çıkmayan metinler: bu betikler ve ATLA'daki desenler.
const DISARI := ["oyun/bot/", "game/ad_suz.gd", "game/telefon_olcum.gd", "game/tus_ipucu.gd", "game/dil.gd", "game/kayit.gd", "game/satin_alma.gd"]
const HARF := "[ÇĞİÖŞÜçğıöşü]"
## Bu betikler Türkçe ile İngilizceyi yan yana taşır (Dil.iki).
const IKILI := ["game/gunluk.gd", "game/konvoy.gd", "game/menu_operasyon.gd", "game/sahne/son_frekans.gd", "oyun/oyuncu/uzmanlik.gd"]
## Yazı değil ya da çevrilmez: harf dizileri, özgün cümlenin aranan parçaları, düzenleyicinin Türkçe ad önerileri, kişi adları.
const NOTR := ["ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ0123456789-. ", "ABCÇDEFGĞHIİJKLMNOÖPQRSŞTUÜVWXYZ0123456789 -.!?", "SOĞUTMA %d/3", "< 720P >", "< 1080P >", "bırakıldı", "BÖLÜMÜM", "VADİ", "TÜNEL", "Volkan Türkman", "Burak Tüfekçi"]
var hata := 0
var _tr := RegEx.create_from_string(HARF)


func _ready() -> void:
	var metin := {}
	for id in AyarTablosu.T:
		var ilk = Ayar.get(AyarTablosu.T[id][2]) if AyarTablosu.T[id][2] else null
		metin[AyarTablosu.ad(id)] = id
		metin[AyarTablosu.aciklama(id)] = id
		if AyarTablosu.T[id].size() > 4:
			for d in AyarTablosu.T[id][4]:
				metin["< %s >" % d] = id
		elif ilk != null:
			metin[AyarTablosu.deger(id)] = id
	for l in [["TAMAMLANDI", "AÇIK", "KAPALI", "ÖZEL", "ARCADE", "MODERN", "AKILLI", "AZ", "ORTA", "GÜÇLÜ", "PİL", "OTOMATİK"], Ayar.KALITE_ADLARI, Ayar.COZUNURLUK_ADLARI, Ayar.FLAS_ADLARI, Ayar.SARSINTI_ADLARI, Ayar.MERMI_HIZI_ADLARI]:
		for d in l:
			metin["< %s >" % d] = "deger"
	var dizgi := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for y in _betikler("res://game") + _betikler("res://oyun"):
		if DISARI.any(func(d: String) -> bool: return d in y):
			continue
		var no := 0
		for satir in FileAccess.get_file_as_string(y).split("\n"):
			no += 1
			if satir.strip_edges().begins_with("#") or "print" in satir or "push_" in satir:
				continue
			for m in dizgi.search_all(satir.get_slice("      #", 0)):
				var s: String = m.get_string(1).c_unescape()
				if _tr.search(s) and s.length() > 2:
					metin[s] = "%s:%d" % [y.trim_prefix("res://"), no]
	for d in Dil.ADLAR:
		if d == "tr":
			continue
		Ayar.dil = d
		var kalan := 0
		for s in metin:
			Dil.eksik.clear()
			Dil.cevir(s)
			# parça metinler ("%s katılmak istiyor.") tabloda bütün cümleyle durur; ikili tablolar (Dil.iki) İngilizceyi kendi taşır
			if not Dil.eksik.is_empty() and not s in NOTR and not _parca(s) and not (d == "en" and _iki(metin[s])):
				kalan += 1
				print("KALAN ", d, " | ", s.c_escape(), " | ", metin[s])
		print("DİL ", d, " kalan=", kalan)
		hata += kalan + _tasan(d)
	Ayar.dil = "tr"
	hata += _tasan("tr")
	print("CEVIRI ", metin.size(), " hata=", hata)
	get_tree().quit(int(hata > 0))


## Oyun içinde tek satırda gösterilen yazılar 426 birimlik ekrana sığıyor mu?
func _tasan(d: String) -> int:
	var sinir := {}      # metin -> en çok genişlik
	for t in [preload("res://game/sahne/dosya.gd").PATRON, preload("res://game/sahne/dosya.gd").ASAMA2]:
		for k in t:
			sinir[t[k][1]] = 510      # kart 394'e küçültür
	var not_ := RegEx.create_from_string("not_goster\\(\"([^\"]+)\"")
	for y in _betikler("res://game") + _betikler("res://oyun"):
		for m in not_.search_all(FileAccess.get_file_as_string(y)):
			sinir[m.get_string(1).c_unescape()] = 400
	for k in DusmanDosyasi.DUSMAN:
		sinir[DusmanDosyasi.DUSMAN[k][1]] = 400
	for o in DusmanDosyasi.SALDIRI_OGUT:
		sinir[o] = 400
	for k in Basarimlar.TANIM:
		sinir[Basarimlar.TANIM[k].aciklama] = 420
		sinir[Basarimlar.TANIM[k].ad] = 330
	var n := 0
	for m in sinir:
		if Yazi.width_of(m) > sinir[m]:
			n += 1
			print("TAŞAN ", d, " ", Yazi.width_of(m), " | ", m, " | ", Dil.cevir(m))
	return n


func _parca(s: String) -> bool:
	for k: String in Dil._tablo:
		if s.strip_edges() in k:
			return true
	return false


func _iki(yer: String) -> bool:
	return IKILI.any(func(d: String) -> bool: return yer.begins_with(d))


func _betikler(k: String) -> Array:
	var l := []
	for f in DirAccess.get_files_at(k):
		if f.ends_with(".gd"):
			l.append(k + "/" + f)
	for a in DirAccess.get_directories_at(k):
		l += _betikler(k + "/" + a)
	return l
