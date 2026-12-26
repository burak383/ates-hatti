## 12.63 DEVAM ET: hikâyede kalınan yer (bölüm, son kontrol noktası, can, silah, puan). Bölüm başlayınca, kontrol
## noktasında, bölüm bitince ve oyundan çıkarken yazılır (Main). Dosya imzalıdır; telefonda elle değiştirilmişi sayılmaz.
class_name Surdur

const YOL := "user://surdur.cfg"
static var _k := {}
static var _okundu := false


static func al() -> Dictionary:
	if not _okundu:
		_okundu = true
		if not Kayit.yazma_kapali():
			var cfg := Kayit.cfg_yukle(YOL)
			var d = cfg.get_value("oyun", "yer", {}) if Kayit.guvenli(cfg) else {}
			if _gecerli(d):
				_k = d
	return _k


static func _gecerli(d) -> bool:
	return d is Dictionary and d.get("n") is int and d.get("x") is float and d.get("tasinan") is Dictionary and d.n in range(1, Hikaye.SON + 1) \
		and ["haklar", "zorluk", "kisi"].all(func(a): return d.get(a) is int) and d.get("devamli") is bool and d.get("tek_vurus") is bool


## Yedekten gelen yer (Yedek.uygula).
static func koy(d) -> void:
	yaz(d if _gecerli(d) else {})


static func yaz(d: Dictionary) -> void:
	_okundu = true
	_k = d
	var cfg := ConfigFile.new()
	cfg.set_value("oyun", "yer", d)
	Kayit.cfg_kaydet(cfg, YOL)


static func sil() -> void:
	if not al().is_empty():
		yaz({})


## Çıkarken: yer, puan ve sayılar son kontrol noktasındaki gibi kalır, giden canlar geri gelmez.
static func ayril(simdi: Dictionary) -> void:
	var d := al()
	if d.is_empty():
		return
	var t: Dictionary = d.tasinan
	for a in simdi:
		if a.begins_with("lives"):
			simdi[a] = clampi(simdi[a], 1, maxi(1, t.get(a, simdi[a])))
	simdi.score = t.get("score", 0)
	if t.has("ist"):
		simdi.ist = t.ist
	d.tasinan = simdi
	yaz(d)
