## Asker kapısı: görünmez bir kapı; ekrana girince oyuncuya doğru ikişer
## asker gönderir, sonra bir süre bekler.
## v5.19: ekrandaki kalabalık sınırına uyar (Dunya.kalabalik_izni, ikişer
## asker birden çıkmaz). v5.20: kapı ekranın içindeyse asker yoktan var
## olmaz; önce kızıl bir ışınlanma sütunu iner, asker onun içinden çıkar.
extends Dusman

var _acik := false
var _bekle := 1
var _tur_kalan := 1
var _isinlandi := false    # ışınlanma sütunu çıktı, asker sıradaki karede doğacak


func kur() -> void:
	can.zirhli = true
	global_position.x -= 4.0


# Komutan yalnız hazır bir dalgayı öne alır. Doğuş ışını atlanmaz.
func cagir() -> bool:
	if not _acik or _isinlandi or _bekle<=32 or dunya.patron!=null:
		return false
	_bekle = 24
	return true


func davran(_delta: float) -> void:
	if not _acik:
		if global_position.x - dunya.cam.x < Dunya.VIEW.x - 24.0:
			_acik = true
		return
	_bekle -= 1
	if _bekle > 0:
		return
	var o = en_yakin_oyuncu()
	var saga: bool = o != null and o.global_position.x > global_position.x
	if o == null or absf(o.global_position.x - global_position.x) >= 42.0:
		# Ekran kalabalıksa sırayı beklet (her karede yeniden dene).
		if not dunya.kalabalik_izni():
			_bekle = 1
			return
		# Işın indikten sonra da kontrol et. Araya devriye girmiş olabilir.
		if dunya.yol_dolu(self,1.0,36) or dunya.yol_dolu(self,-1.0,36):
			_isinlandi = false
			_bekle = 12
			return
		# Kapı görünür alandaysa (kenardan 20 px içeride) önce ışın indir,
		# 16 kare sonra asker çıksın.
		if not _isinlandi and dunya.ekranda(global_position, -20.0):
			_isinlandi = true
			_bekle = 16
			var e := OyuncuGorunum.DogusIsini.new()
			e.position = global_position + Vector2(0, 15)
			e.ust = dunya.cam.y - global_position.y - 24.0    # ışının tepesi ekranın üstünde
			e.renk = Color(1.0, 0.35, 0.3)
			dunya.efektler.add_child(e)
			dunya.ses("dogus")
			return
		_isinlandi = false
		# 129 = 0x81: kapıdan çıktı (bit 7) + sağa koşar (bit 0).
		if dunya.dogur("soldier", global_position, 129 if saga else 128):
			dunya.kalabalik_dogdu()
	_bekle = 0x20
	_tur_kalan -= 1
	if _tur_kalan < 0:
		_tur_kalan = 1
		_bekle = ates_arasi(0x80)
