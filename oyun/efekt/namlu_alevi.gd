## v5.35: namlu alevi. Oyuncu her atışta namlunun ucunda 1-3 karelik piksel alev
## görür: silahın rengi ve biçimine göre (tüfek yıldız, yayılım geniş yelpaze,
## roket arkaya doğru geri tepme alevi, şimşek çatallı kıvılcım...), nişan
## yönüne göre döndürülmüş. Klasik ve HD grafikte aynıdır; HD'de ayrıca kısa bir
## HDIsik ışığı yanar (Erisim kademesine göre kısılır).
## Bölüm başına tek düğüm ("NamluAlevi", Dunya.efektler'in çocuğu); aktif alev
## yokken hiç çizmez. Piksel dizileri `_cizim`de ışınlardan üretilir, resim yok.
class_name NamluAlevi
extends Node2D

## Silah kimliği -> [ışık boyu, ışık gücü, ışık süresi (kare)] (HD, HDIsik.parla)
const BOY_HD := {"normal":17.0,"hizli":14.0,"yayilim":23.0,"alev":34.0,"dusman":13.0,"sekme":16.0}
const ISIK := {
	"normal": [0.5, 0.9, 4], "hizli": [0.4, 0.7, 3], "yayilim": [0.8, 1.1, 5], "lazer": [0.5, 0.8, 4],
	"alev": [0.6, 0.9, 5], "gudumlu": [0.45, 0.8, 4], "roket": [0.9, 1.2, 6], "simsek": [0.6, 1.0, 4],
	"sekme": [0.55, 0.9, 5],
}
## Silah kimliği -> alevin süresi (kare)
const SURE := { "normal": 2, "hizli": 2, "yayilim": 3, "lazer": 2, "alev": 3, "gudumlu": 2,
	"roket": 3, "simsek": 2, "sekme": 3 }

## Dumanın (klasik grafikte de görünen) rengi
const DUMAN := Color(0.62, 0.6, 0.62, 0.85)
const DUMAN_KOYU := Color(0.38, 0.37, 0.4, 0.85)

var _aktif: Array = []       # [konum, açı, kimlik, renk, seviye, kalan kare, toplam kare]
var _rng := RandomNumberGenerator.new()    # oyunun tohumlu rastgeleliğini bozmasın


## `d` Dunya, `namlu` namlu ucu (dünya), `aci` nişan açısı (radyan), `v` silah verisi.
static func ver(d, namlu: Vector2, aci: float, v: SilahVerisi) -> void:
	if d == null or not is_instance_valid(d) or d.efektler == null:
		return
	var n: NamluAlevi = d.efektler.get_node_or_null("NamluAlevi")
	if n == null:
		n = NamluAlevi.new()
		n.name = "NamluAlevi"
		d.efektler.add_child(n)
	n._ekle(namlu, aci, v)
	_isik(namlu, v)
	if v.kimlik == "roket":
		# geri tepme alevi: arkaya doğru sıcak gaz ve duman
		var arka := -Vector2.from_angle(aci)
		Parcacik.duman(namlu + arka * 9.0, 1)
		Parcacik.kivilcim(namlu + arka * 5.0, arka, 3, v.renk)
	elif v.kimlik == "sekme":
		Parcacik.duman(namlu + Vector2.from_angle(aci) * 3.0, 1)


## v5.39: DÜŞMAN namlu alevi (taretler). Oyuncununkiyle aynı çizim düğümü; sarı-turuncu
## yıldız patlaması (ileri uzun, yanlara kısa, arkaya kıvılcım). `guc`: 1 normal, büyük taret 1.3.
## HD ışığı EKRAN FLAŞLARI / PARLAK IŞIKLAR ayarlarına uyar.
static func dusman(d, namlu: Vector2, aci: float, renk := Color(1.0, 0.55, 0.15), guc := 1.0) -> void:
	if d == null or not is_instance_valid(d) or d.efektler == null:
		return
	var n: NamluAlevi = d.efektler.get_node_or_null("NamluAlevi")
	if n == null:
		n = NamluAlevi.new()
		n.name = "NamluAlevi"
		d.efektler.add_child(n)
	var sure := 3
	if Erisim.flas_kademe() == Erisim.FLAS_KAPALI:
		sure = 2
	n._aktif.append([namlu, aci, "dusman", renk, 1, sure, sure])
	if n._aktif.size() > 8:
		n._aktif.remove_at(0)
	n.queue_redraw()
	var g: float = 0.9 * guc * (0.15 + 0.85 * Erisim.flas_carpan())
	if Erisim.yumusak():
		g *= 0.7
	HDIsik.parla(namlu, renk, 0.55 * guc, 5, g)


## HD ışığı: silaha göre; EKRAN FLAŞLARI ve PARLAK IŞIKLAR ayarlarına uyar
## (KAPALI kademede çok hafif, YUMUŞAK açıkken ayrıca kısık).
static func _isik(namlu: Vector2, v: SilahVerisi) -> void:
	var t: Array = ISIK.get(v.kimlik, ISIK["normal"])
	var guc: float = float(t[1]) * (0.15 + 0.85 * Erisim.flas_carpan())
	if Erisim.yumusak():
		guc *= 0.7
	HDIsik.parla(namlu, v.renk, float(t[0]) * (1.0 + 0.2 * (v.seviye - 1)), int(t[2]) + 2 * (v.seviye - 1), guc)


func _ekle(namlu: Vector2, aci: float, v: SilahVerisi) -> void:
	var sure: int = int(SURE.get(v.kimlik, 2))
	if Erisim.flas_kademe() == Erisim.FLAS_KAPALI:
		sure = maxi(1, sure - 1)
	_aktif.append([namlu, aci, v.kimlik, v.renk, v.seviye, sure, sure])
	if _aktif.size() > 6:
		_aktif.remove_at(0)
	queue_redraw()


func _physics_process(_delta: float) -> void:
	if _aktif.is_empty():
		return
	for i in range(_aktif.size() - 1, -1, -1):
		_aktif[i][5] -= 1
		if _aktif[i][5] <= 0:
			_aktif.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for a in _aktif:
		var kare: int = int(a[6]) - int(a[5])        # 0 = ilk kare
		if Ayar.evren == 64 and BOY_HD.has(a[2]):
			var hucre := _atlas06().get_size() / 4.0
			var alev: bool = a[2] == "alev"
			var asama := mini(3,roundi(3.0 * kare / maxi(1,int(a[6]) - 1)))
			var boy := float(BOY_HD[a[2]]) * (1.0 + 0.08 * (int(a[4]) - 1))
			var kaynak := Rect2(Vector2(asama,3 if alev else 2) * hucre + Vector2.ONE,hucre - Vector2.ONE * 2.0)
			var hedef := Rect2(-boy * (0.035 if alev else 0.12),-boy * (0.56 if alev else 0.51),boy,boy)
			var guc := 0.38 + 0.62 * Erisim.flas_carpan()
			draw_set_transform(a[0],float(a[1]))
			draw_texture_rect_region(_atlas06(),hedef,kaynak,Color(guc,guc,guc,1.0 - 0.09 * asama))
			draw_set_transform(Vector2.ZERO)
			continue
		_cizim(a[0], float(a[1]), String(a[2]), a[3], int(a[4]), kare, int(a[6]))


# Işın: `aci` yönünde (alevin kendi ekseninden sapma), `boy` pikselde, renk sırası
# sıcak çekirdekten uca doğru: o (sıcak), a (açık silah rengi), b (silah rengi), k (duman).
func _isin(m: Vector2, eksen: float, sapma_derece: float, boy: float, renk: Color, sev: float,
		kalin := false, duman := false) -> void:
	var yon := Vector2.from_angle(eksen + deg_to_rad(sapma_derece))
	var sicak := renk.lightened(0.6 * Erisim.flas_carpan())
	var acik := renk.lightened(0.05)
	var uc := int(round(boy * sev))
	for r in range(0, uc + 1):
		var c: Color
		if duman:
			c = DUMAN if r < uc - 1 else DUMAN_KOYU
		elif r <= 0:
			c = sicak
		elif r < uc - 1:
			c = acik
		else:
			c = renk
		_nokta(m + yon * float(r), c)
		if kalin and r >= 1 and r < uc:
			var yan := yon.orthogonal()
			_nokta(m + yon * float(r) + yan, c)
			_nokta(m + yon * float(r) - yan, c)


func _nokta(p: Vector2, c: Color) -> void:
	if Ayar.evren == 64:
		draw_circle(p, 0.7, c, true, -1.0, true)
	else:
		draw_rect(Rect2(p.floor(), Vector2.ONE), c)


func _cizim(m: Vector2, ea: float, kimlik: String, renk: Color, sev: int, kare: int, toplam: int) -> void:
	var s := 2.1 + 0.25 * (sev - 1)               # seviye büyüdükçe alev uzar
	var son := kare >= toplam - 1                 # son kare: küçülmüş
	var k := 0.6 if son else 1.0                  # son karede boyutlar kısalır
	match kimlik:
		"dusman":
			# v5.39: taret / düşman topu: sarı-turuncu yıldız; ileri uzun, yanlara ve arkaya kısa
			_isin(m, ea, 0.0, 5.5 * k, renk, 2.2, true)
			_isin(m, ea, 40.0, 3.0 * k, renk, 2.0)
			_isin(m, ea, -40.0, 3.0 * k, renk, 2.0)
			_isin(m, ea, 85.0, 1.8 * k, renk, 2.0)
			_isin(m, ea, -85.0, 1.8 * k, renk, 2.0)
			_isin(m, ea, 180.0, 1.2, renk, 2.0)
		"normal":
			# tüfek: iğne yıldız (ileri uzun, yanlara iki kısa)
			_isin(m, ea, 0.0, 5.0 * k, renk, s, true)
			_isin(m, ea, 55.0, 2.0 * k, renk, s)
			_isin(m, ea, -55.0, 2.0 * k, renk, s)
		"hizli":
			# makineli: kısa, ince yıldız
			_isin(m, ea, 0.0, 3.5 * k, renk, s)
			_isin(m, ea, 60.0, 1.0, renk, s)
			_isin(m, ea, -60.0, 1.0, renk, s)
		"yayilim":
			# yayılım: geniş yelpaze, kalın orta ışın
			_isin(m, ea, 0.0, 6.0 * k, renk, s, true)
			for a in [-18.0, 18.0]:
				_isin(m, ea, a, 5.0 * k, renk, s)
			for a in [-38.0, 38.0]:
				_isin(m, ea, a, 3.5 * k, renk, s)
		"lazer":
			# lazer: parlak lens haçı (ileri ve dikine), ağızda toplanan ışık
			_isin(m, ea, 0.0, 4.0 * k, renk, s)
			_isin(m, ea, 90.0, 2.0 * k, renk, s)
			_isin(m, ea, -90.0, 2.0 * k, renk, s)
			_isin(m, ea, 180.0, 1.0, renk, s)
		"alev":
			# alev silahı: titreyen, kalın alev dili (her karede rastgele)
			var j := _rng.randf_range(-14.0, 14.0)
			_isin(m, ea, j, _rng.randf_range(4.0, 6.5) * k, renk, s, true)
			_isin(m, ea, j + 22.0, _rng.randf_range(2.0, 3.5), renk, s)
			_isin(m, ea, j - 22.0, _rng.randf_range(2.0, 3.5), renk, s)
		"gudumlu":
			# güdümlü: küçük yıldız, arkada kısa itki
			_isin(m, ea, 0.0, 4.0 * k, renk, s)
			_isin(m, ea, 90.0, 1.5, renk, s)
			_isin(m, ea, -90.0, 1.5, renk, s)
			_isin(m, ea, 180.0, 2.0, renk, s, false, true)
		"roket":
			# roket: ileride büyük yıldız; ARKADA geri tepme alevi (koni) ve duman
			_isin(m, ea, 0.0, 5.0 * k, renk, s, true)
			_isin(m, ea, 50.0, 2.5, renk, s)
			_isin(m, ea, -50.0, 2.5, renk, s)
			var geri := ea + PI
			var yay := 5.0 + 3.0 * float(kare)    # koni her karede büyür ve söner
			for a in [-24.0, 0.0, 24.0]:
				_isin(m, geri, a, yay * (0.55 if a != 0.0 else 1.0) * (0.8 if son else 1.0), renk, 1.0, false, kare >= 1)
		"simsek":
			# şimşek: çatallı, her karede rastgele açılan beyaz-camgöbeği kıvılcım
			var y0 := _rng.randf_range(-20.0, 20.0)
			_isin(m, ea, y0, _rng.randf_range(3.0, 6.0) * k, renk, s)
			_isin(m, ea, y0 + _rng.randf_range(30.0, 70.0), _rng.randf_range(2.0, 4.0), renk, s)
			_isin(m, ea, y0 - _rng.randf_range(30.0, 70.0), _rng.randf_range(2.0, 4.0), renk, s)
			_nokta(m + Vector2.from_angle(ea) * 2.0, Color.WHITE.lerp(renk, 1.0 - Erisim.flas_carpan()))
		"sekme":
			# seken bomba (bomba atar): tüpten çıkan kısa alev ve genişleyen duman halkası
			_isin(m, ea, 0.0, 3.5 * k, renk, s)
			_isin(m, ea, 65.0, 1.5, renk, s)
			_isin(m, ea, -65.0, 1.5, renk, s)
			var c := m + Vector2.from_angle(ea) * (3.0 + float(kare))
			var r := 1.0 + float(kare)
			for q in 8:
				_nokta(c + Vector2.from_angle(q * TAU / 8.0) * r, DUMAN if q % 2 == 0 else DUMAN_KOYU)

static var _doku06: Texture2D

static func _atlas06() -> Texture2D:
	if not _doku06:
		_doku06 = load("res://assets/hd/efekt06.png")
	return _doku06
