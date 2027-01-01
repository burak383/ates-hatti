## v5 motoru: yardımcı dron (D kapsülü). Oyuncunun omzunun arkasında uçar,
## oyuncu her ateş ettiğinde aynı yöne kendi mermisini atar. Oyuncu can
## kaybedince uçup gider.
## v5.27: ÜÇ CİNS. Dron varken yeni bir D kapsülü alınca dron sıradaki
## cinse dönüşür (cins_degis): SALDIRI -> KALKAN -> AVCI -> yine SALDIRI.
##   SALDIRI  oyuncu ateş ettikçe ateş eder (ates)
##   KALKAN   oyuncunun çevresinde döner, değdiği düşman mermisini söndürür,
##            her mermiden sonra KALKAN_DINLENME kare dinlenir (soluk renk)
##   AVCI     oyuncudan bağımsız, AVCI_ARA karede bir ekrandaki en yakın
##            hedefe (AVCI_MENZIL içinde) normal mermi atar
class_name YardimciDron
extends Node2D

enum { SALDIRI, KALKAN, AVCI }
const ADLAR := ["SALDIRI DRONU", "KALKAN DRONU", "AVCI DRONU"]
# Cinse göre renk (1'in üstü: parlak / HDR'a kayar)
const RENKLER := [Color(1, 1, 1), Color(0.55, 0.95, 1.5), Color(1.5, 0.85, 0.45)]
# v5.42: kullanıcının çizdirdiği dron sayfası (dron_s_0..5 saldırı, dron_k_* kalkan, dron_a_* avcı;
# 6 kare: pervane döner, ışık yanıp söner). `true` yapılırsa eski 8 px beyaz nokta geri gelir.
const ESKI_DRON := false
const DRON_ON := ["dron_s_", "dron_k_", "dron_a_"]
const KALKAN_YARICAP := 9.0     # px, mermiyi söndürme mesafesi
const KALKAN_DINLENME := 40     # kare
const AVCI_ARA := 34            # kare, atışlar arası
const AVCI_MENZIL := 230.0      # px

var cins := SALDIRI
var _aci := 0.0       # KALKAN'ın oyuncu çevresindeki dönüş açısı
var _dinlen := 0      # KALKAN'ın kalan dinlenme karesi

var dunya
var oyuncu
var _t := 0
var _sprite: Sprite2D
var _govde: DronGovde      # 13.1: çizilmiş gövde (HD görünüm ve mağazadan alınanlar)
var gidiyor := false


func kur(d, o) -> void:
	dunya = d
	oyuncu = o
	global_position = o.global_position + Vector2(0, -58)
	_sprite = Sprites.make_sprite()
	var ton := Gorunum.ton("d", o.no)
	if ton.a > 0.0:
		_sprite.material = Gorunum.ton_malzeme(ton)
	add_child(_sprite)
	_govde = DronGovde.new(Gorunum.taktigi("v", o.no), ton, Gorunum.dron_seviyesi(o.no))
	add_child(_govde)
	d.aktorler.add_child(self)
	d.ses("power_up")
	Skor.olay("dron", cins)


func _physics_process(_delta: float) -> void:
	_t += 1
	if gidiyor:
		position += Vector2(1.5, -2.5)
		modulate.a = maxf(0.0, modulate.a - 0.03)
		if modulate.a <= 0.0:
			queue_free()
	elif oyuncu and is_instance_valid(oyuncu):
		var arka := 1.0 if oyuncu.sola else -1.0
		var hedef: Vector2 = oyuncu.global_position + Vector2(arka * 18.0, -44.0 + sin(_t * 0.08) * 3.0)
		# KALKAN oyuncunun çevresinde (24x17 px elips) döner; diğerleri omuz arkasında durur.
		if cins == KALKAN:
			_aci += 0.085
			hedef = oyuncu.global_position + Vector2(0, -18) + Vector2(cos(_aci) * 24.0, sin(_aci) * 17.0)
			global_position = global_position.lerp(hedef, 0.35)
			_kalkan()
		else:
			global_position = global_position.lerp(hedef, 0.12)
			if cins == AVCI and _t % AVCI_ARA == 0 and oyuncu.canli():
				_avla()
	var sola: bool = oyuncu != null and oyuncu.sola
	var cizilmis := Ayar.evren_modu == 64 or _govde.kimlik != "gv_gozcu"
	_govde.visible = cizilmis
	_sprite.visible = not cizilmis
	if cizilmis:
		_govde.adim(_t, sola)
		_govde.modulate = Color(0.6, 0.65, 0.7) if cins == KALKAN and _dinlen > 0 else Color.WHITE
		return
	if not ESKI_DRON and Sprites.has(DRON_ON[cins] + "0"):
		# v5.42: 6 karelik döngü (pervane + ışık). Işık hassasiyetinde (yumuşak / flaş azaltma) ışık
		# yavaş yanıp söner: kare adımı 4 -> 32 fizik karesi (<= 1 Hz ışık).
		var kayma := 5 if (Erisim.yumusak() or Erisim.flas_kademe() > 0) else 2
		Sprites.show(_sprite, "%s%d" % [DRON_ON[cins], (_t >> kayma) % 6], sola)
		_sprite.modulate = Color(0.6, 0.65, 0.7) if cins == KALKAN and _dinlen > 0 else Color.WHITE
		return
	Sprites.show(_sprite, "yardimci_%d" % ((_t >> 2) & 1), sola)
	var r: Color = RENKLER[cins]
	_sprite.modulate = r.darkened(0.45) if cins == KALKAN and _dinlen > 0 else r


# Yeni D kapsülü: dron sıradaki cinse geçer, adı yazılır.
func cins_degis(c: int) -> void:
	cins = c
	Skor.olay("dron", c)
	_dinlen = 0
	dunya.yazi(ADLAR[cins], global_position + Vector2(0, -12), Color(RENKLER[cins].r, RENKLER[cins].g, RENKLER[cins].b).lightened(0.2))
	Parcacik.kivilcim(global_position, Vector2.UP, 8, Color(0.6, 0.9, 1.0))


# Dinlenmiyorsa yarıçaptaki ilk düşman mermisini söndürür, dinlenmeye geçer.
func _kalkan() -> void:
	if _dinlen > 0:
		_dinlen -= 1
		return
	for m in get_tree().get_nodes_in_group("dusman_mermisi"):
		if not m.is_queued_for_deletion() and m.global_position.distance_to(global_position) <= KALKAN_YARICAP:
			Parcacik.kivilcim(m.global_position, Vector2.UP, 5, Color(0.6, 0.95, 1.0))
			# v5.42: kalkan baloncuğu kısa süre mermi söndüğü yerde (küçük, sönük)
			EfektKare.oynat(dunya.efektler, m.global_position, "balon", 6, 2, 0, false, Color(1, 1, 1, 0.8), 0.5)
			m.queue_free()
			dunya.ses("hit")
			_dinlen = KALKAN_DINLENME
			_govde.ates(m.global_position - global_position, oyuncu.sola)
			return


# AVCI: ekrandaki vurulabilir en yakın hedefe doğru ateş eder.
func _avla() -> void:
	var en := AVCI_MENZIL
	var yon := Vector2.ZERO
	for e in get_tree().get_nodes_in_group("hedef"):
		if not e.vurulabilir() or not dunya.ekranda(e.global_position, 0.0):
			continue
		var u: float = e.global_position.distance_to(global_position)
		if u < en:
			en = u
			yon = (e.global_position - global_position).normalized()
	if yon == Vector2.ZERO:
		return
	var m := Mermi.new()
	m.position = global_position + Vector2(0, 2)
	m.kur(dunya, oyuncu, Silahlar.al(Silahlar.NORMAL), yon, false)
	_giydir(m, yon)
	dunya.aktorler.add_child(m)


## Oyuncunun nişanı boyunca normal bir mermi.
func ates(yon: Vector2) -> void:
	if gidiyor or oyuncu == null or cins != SALDIRI:
		return
	if get_tree().get_nodes_in_group("oyuncu_mermisi_%d" % oyuncu.no).size() > 12:
		return
	var m := Mermi.new()
	m.position = global_position + Vector2(0, 2)
	m.kur(dunya, oyuncu, Silahlar.al(Silahlar.NORMAL), yon, false)
	m.add_to_group("oyuncu_mermisi_%d" % oyuncu.no)
	_giydir(m, yon)
	dunya.aktorler.add_child(m)


# Mermi gövdenin kendi resmini ve sesini alır; yolu ve hasarı aynıdır.
func _giydir(m: Mermi, yon: Vector2) -> void:
	_govde.ates(yon, oyuncu.sola)
	dunya.ses("dron_" + _govde.kimlik.substr(3))
	if _govde.visible:
		m.giydir(_govde.kimlik, _govde.namlu(oyuncu.sola) - Vector2(0, 2))


## Oyuncunun yendiği düşman takılı gövdeye yazılır; ağda ve DENE koşusunda sayılmaz.
func tecrube(n: int) -> void:
	if gidiyor or oyuncu.no != 1 or Kayit.ag_aktif or Magaza.deneme != "":
		return
	Ayar.dron_tecrube[_govde.kimlik] = mini(int(Ayar.dron_tecrube.get(_govde.kimlik, 0)) + n, DronGovde.TECRUBE[-1])
	var yeni := DronGovde.seviye_bul(_govde.kimlik)
	if yeni > _govde.seviye:
		_govde.seviye = yeni
		dunya.yazi(Dil.cevir("DRON SEVİYE %d") % yeni, global_position + Vector2(0, -16), Color("ffd45a"))
		Parcacik.kivilcim(global_position, Vector2.UP, 14, Color("ffe39a"))
		dunya.ses("power_up")


func git() -> void:
	gidiyor = true
