## v5.5 çevrimiçi sıralamanın istemcisi (sunucusu henüz yok; bkz.
## oyun/skor/PROTOKOL.md). Oyunun yanındaki kontroller.cfg'de
##     [online]
##     skor_sunucu = "https://ornek.com/ateshatti"
## yazınca etkinleşir; yazılmazsa hiçbir şey yapmaz, oyun yerel sıralamayla
## çalışır.
##
## Gönderilemeyen kayıtlar user://bekleyen.json'da bekler ve oyun her
## açıldığında (ve her yeni kayıtta) yeniden denenir - internet yokken
## oynanan oyunlar da sonra gider. Her kayıtta, alanlardan ve paylaşılan
## bir anahtardan üretilen bir imza (HMAC-SHA256) gider; sunucu bunu
## kontrol eder. (Gerçek hile koruması sunucunun işidir: Steam gibi bir
## servis ya da sunucuda oynanışın doğrulanması.)
class_name SkorSunucusu
extends Node

signal liste_geldi(mod: String, liste: Array, hata: String)

const BEKLEYEN := "user://bekleyen.json"
const ZAMAN_ASIMI := 8.0

var adres := ""
var anahtar := "ates-hatti-v5"       # sunucuyla paylaşılan imza anahtarı (kontroller.cfg ile değişir)
var oyuncu := ""
var _bekleyen: Array = []
var _gonderiyor := false


func kur(oyuncu_kimligi: String) -> void:
	oyuncu = oyuncu_kimligi
	var cfg := ConfigFile.new()
	for yol in [OS.get_executable_path().get_base_dir().path_join("kontroller.cfg"), "res://kontroller.cfg"]:
		if cfg.load(yol) == OK:
			adres = str(cfg.get_value("online", "skor_sunucu", "")).strip_edges().trim_suffix("/")
			anahtar = str(cfg.get_value("online", "anahtar", anahtar))
			break
	if FileAccess.file_exists(BEKLEYEN):
		var d = JSON.parse_string(FileAccess.get_file_as_string(BEKLEYEN))
		if d is Array:
			_bekleyen = d
	if ayarli() and not _bekleyen.is_empty():
		_sirayi_gonder.call_deferred()


func ayarli() -> bool:
	return adres.begins_with("http")


func imza(k: Dictionary) -> String:
	var alanlar := []
	for a in ["ad", "puan", "bolum", "mod", "zorluk", "surum", "tarih", "oyuncu", "kimlik"]:
		alanlar.append(str(k.get(a, "")))
	var crypto := HMACContext.new()
	crypto.start(HashingContext.HASH_SHA256, anahtar.to_utf8_buffer())
	crypto.update("|".join(alanlar).to_utf8_buffer())
	return crypto.finish().hex_encode()


func gonder(k: Dictionary) -> void:
	if not ayarli():
		return
	var g := k.duplicate()
	g["imza"] = imza(k)
	_bekleyen.append({"yol": "/skorlar", "govde": g})
	_bekleyeni_yaz()
	_sirayi_gonder()


func basarim_gonder(id: String) -> void:
	if not ayarli():
		return
	_bekleyen.append({"yol": "/basarimlar", "govde": {"oyuncu": oyuncu, "basarim": id,
		"tarih": int(Time.get_unix_time_from_system())}})
	_bekleyeni_yaz()
	_sirayi_gonder()


func _bekleyeni_yaz() -> void:
	var f := FileAccess.open(BEKLEYEN, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_bekleyen))


func _sirayi_gonder() -> void:
	if _gonderiyor or _bekleyen.is_empty() or not ayarli():
		return
	_gonderiyor = true
	var is_: Dictionary = _bekleyen[0]
	var h := HTTPRequest.new()
	h.timeout = ZAMAN_ASIMI
	add_child(h)
	h.request_completed.connect(func(sonuc, kod, _b, _g):
		h.queue_free()
		_gonderiyor = false
		if sonuc == HTTPRequest.RESULT_SUCCESS and kod >= 200 and kod < 300:
			_bekleyen.pop_front()
			_bekleyeni_yaz()
			_sirayi_gonder()
		elif kod >= 400 and kod < 500:
			# sunucu kabul etmedi (bozuk / sahte kayıt): bir daha deneme
			_bekleyen.pop_front()
			_bekleyeni_yaz()
			_sirayi_gonder())
	var err := h.request(adres + str(is_.yol), ["Content-Type: application/json"], HTTPClient.METHOD_POST,
		JSON.stringify(is_.govde))
	if err != OK:
		h.queue_free()
		_gonderiyor = false


func liste_iste(mod: String) -> void:
	if not ayarli():
		liste_geldi.emit(mod, [], "SUNUCU AYARLI DEĞİL")
		return
	var h := HTTPRequest.new()
	h.timeout = ZAMAN_ASIMI
	add_child(h)
	h.request_completed.connect(func(sonuc, kod, _b, govde: PackedByteArray):
		h.queue_free()
		if sonuc != HTTPRequest.RESULT_SUCCESS or kod != 200:
			liste_geldi.emit(mod, [], "BAĞLANILAMADI")
			return
		var d = JSON.parse_string(govde.get_string_from_utf8())
		if d is Array:
			liste_geldi.emit(mod, d, "")
		else:
			liste_geldi.emit(mod, [], "SUNUCU CEVABI BOZUK"))
	if h.request("%s/skorlar?mod=%s&limit=10" % [adres, mod]) != OK:
		h.queue_free()
		liste_geldi.emit(mod, [], "BAĞLANILAMADI")
