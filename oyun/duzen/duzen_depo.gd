## 12.52: oyuncunun bölümleri. user://bolumler/bNN.txt bölümün metni, dizin.cfg (imzalı) hangi hâlinin bitirildiği ve yardımın
## görülüp görülmediği. Dosya adını oyun verir; paylaşılan kodda dosya adı yoktur.
class_name DuzenDepo

const SINIR := 20
static var klasor := "user://bolumler"


static func _yol(no: int) -> String:
	return "%s/b%02d.txt" % [klasor, no]


static func _dizin() -> ConfigFile:
	return Kayit.cfg_yukle(klasor + "/dizin.cfg")


static func _dizin_yaz(bolum: String, k: String, d) -> bool:
	DirAccess.make_dir_recursive_absolute(klasor)
	var c := _dizin()
	c.set_value(bolum, k, d)
	return Kayit.cfg_kaydet(c, klasor + "/dizin.cfg")


## Sınırlı okuma: beklenenden büyük dosya hiç açılmaz.
static func dosya_oku(yol: String, sinir: int) -> String:
	var f := FileAccess.open(yol, FileAccess.READ)
	if f == null or f.get_length() > sinir:
		return ""
	return f.get_buffer(f.get_length()).get_string_from_utf8()


## Bölümü okur; bozuksa son sağlam yedeği dener. İkisi de bozuksa null (liste "BOZUK DOSYA" gösterir).
static func yukle(no: int) -> DuzenVeri:
	for ek in ["", ".bak"]:
		var v := DuzenVeri.metinden(dosya_oku(_yol(no) + ek, DuzenVeri.METIN_SINIRI * 2))
		if v:
			return v
	return null


## Kayıtlı bölümler: [{no, veri (bozuksa null), bitti}].
static func liste() -> Array:
	var out := []
	var c := _dizin()
	for no in range(1, SINIR + 1):
		if FileAccess.file_exists(_yol(no)):
			var v := yukle(no)
			out.append({"no": no, "veri": v, "bitti": v != null and _bitti(c, no, v)})
	return out


static func bos_no() -> int:
	for no in range(1, SINIR + 1):
		if not FileAccess.file_exists(_yol(no)):
			return no
	return 0


static func kaydet(no: int, v: DuzenVeri) -> bool:
	if no < 1 or no > SINIR:
		return false
	DirAccess.make_dir_recursive_absolute(klasor)
	return Kayit.yaz(_yol(no), v.metin())


static func sil(no: int) -> void:
	if Kayit.yazma_kapali():
		return
	for ek in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(_yol(no) + ek):
			DirAccess.remove_absolute(_yol(no) + ek)
	_dizin_yaz("bitti", str(no), "")


static func _bitti(c: ConfigFile, no: int, v: DuzenVeri) -> bool:
	return Kayit.guvenli(c) and str(c.get_value("bitti", str(no), "")) == v.ozet()


## Bölümün şimdiki hâlini yapan baştan sona bitirdi mi (paylaşma koşulu).
static func bitti_mi(no: int, v: DuzenVeri) -> bool:
	return _bitti(_dizin(), no, v)


static func bitirildi(no: int, v: DuzenVeri) -> void:
	_dizin_yaz("bitti", str(no), v.ozet())


static func yardim_goruldu() -> bool:
	return bool(_dizin().get_value("genel", "yardim", false))


static func yardim_gorulsun() -> void:
	_dizin_yaz("genel", "yardim", true)
