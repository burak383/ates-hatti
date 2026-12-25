## 12.39: kendi silahı, yeteneği ve silüeti olan kahramanlar. Listede olmayan görünümler Mavi Komando gibi oynar.
## Etkileri 60 Hz fizik adımında ve kare sayacıyla işler: çevrimiçi oyunda iki cihazda aynıdır.
class_name Kahraman
extends RefCounted

## kalp: doğuş kalbine eklenen; silah: tüfeğin yerine geçen başlangıç silahı; cubuk: can, hız, güç (5 üzerinden)
const LISTE := {
	"hayalet": {"kimlik": "hayalet", "kalp": -1, "silah": "SUSTURUCULU", "yetenek": "GÖRÜNMEZLİK", "cubuk": [2, 4, 5],
		"bilgi": "Atılınca 1,2 sn görünmez olur, ilk atışı 3 kat vurur."},
	"muhendis": {"kimlik": "muhendis", "silah": "PERÇİN", "yetenek": "TARET", "cubuk": [3, 4, 4], "ara": 1200,
		"bilgi": "Yay çizen ikiz perçin. Taret 8 sn ateş eder, 20 sn'de bir kurulur."},
	"kizil": {"kimlik": "kizil", "hiz": 0.94, "silah": "SAÇMA", "yetenek": "ENERJİ KILICI", "cubuk": [3, 3, 5],
		"bilgi": "SELECT + ATEŞ kılıç savurur, mermileri söndürür. Atılınca askerleri devirir."},
}
const VARSAYILAN := {"silah": "TÜFEK", "cubuk": [3, 4, 3]}

const GIZLI_SURE := 1.2         # s: atılma bittikten sonra
const GIZLI_ARA := 180          # kare: iki görünmezlik arası
const GIZLI_KAT := 3
const RESIM := "res://assets/hd/kahraman/"

static var _silahlar := {}


static func bilgi(id: String) -> Dictionary:
	return LISTE.get(id, VARSAYILAN)


## Özel saldırının (SELECT + ATIL) bekleme süresi, kare.
static func bekleme(id: String) -> int:
	return bilgi(id).get("ara", 720)


## Komando atlasının (HD.ATLAS) kahramana ait çizimi (araclar/grafik/hd_oto/kahraman_atlas.py).
static func atlas(id: String, ad: String) -> String:
	return RESIM + "%s_%s.png" % [id, ad] if LISTE.has(id) else "res://assets/hd/%s.png" % ad


## Konuşma, gösterge ve kart portresi; yoksa null (ortak miğferli portre boyanır).
static func portre(id: String) -> Texture2D:
	return load(RESIM + "portre_%s.webp" % id) if LISTE.has(id) else null


## Tüfeğin yerine geçen başlangıç silahı; özel silahı olmayan görünümde null.
static func silah(id: String, seviye: int) -> SilahVerisi:
	if not LISTE.has(id):
		return null
	var anahtar := "%s%d" % [id, seviye]
	if not _silahlar.has(anahtar):
		var v: SilahVerisi = Silahlar.al(Silahlar.NORMAL).duplicate()
		v.seviye = seviye
		match id:
			"hayalet":
				v.kimlik = "keskin"
				v.delici = true
				v.renk = Color("8dfff0")
				v.parlak = "oyuncu_lazer"
				v.aralik = 0.28
				v.sinir = 4
				v.hiz = 460.0
				v.hasar = 4
				v.isi = 7.0
			"muhendis":
				v.kimlik = "hizli"
				v.renk = Color("ffb84a")
				v.parlak = "oyuncu_yayilim"
				v.adet = 2
				v.yayilim = 9.0
				v.aralik = 0.17
				v.sinir = 10
				v.dusus = 190.0
				v.isi = 2.2
			"kizil":
				v.kimlik = "yayilim"
				v.renk = Color("ff7a4a")
				v.parlak = "oyuncu_yayilim"
				v.adet = 5
				v.aralik = 0.40
				v.sinir = 15
				v.hiz = 380.0
				v.omur = 0.38
				v.isi = 4.5
				v.ses = "fire_2"
		v.hasar += seviye - 1
		_silahlar[anahtar] = v
	return _silahlar[anahtar]


# ---------------------------------------------------------- HAYALET ----

## Oyuncu atıldı.
static func atildi(o) -> void:
	if o.kahraman.get("kimlik") == "hayalet" and o.dunya.frame - o.gizli_son >= GIZLI_ARA:
		o.gizli_son = o.dunya.frame
		o.gorunmez = Oyuncu.ATIL_SURE + GIZLI_SURE
		o.son_gorulen = o.global_position
		o.gizli_vurus = true
		Parcacik.duman(o.global_position + Vector2(0, -16), 3, Color(0.35, 0.95, 0.9, 0.4))


## Görünmezken ilk atışın hasar katı.
static func vurus_kati(o) -> int:
	if not o.gizli_vurus or o.gorunmez <= 0.0:
		return 1
	o.gizli_vurus = false
	return GIZLI_KAT


# ----------------------------------------------------- KIZIL MUHAFIZ ----

const KILIC_ARA := 36            # kare: iki savuruş arası
const KILIC_SURE := 6            # kare: kılıcın mermi söndürdüğü süre
const KILIC_BOY := 52.0
const KILIC_HASAR := 9           # dipçiğin 3 katı
const OMUZ_HASAR := 4
const HAFIF := Dusman.ASKER_TUR + ["uzayli", "yaratik"]


## Dipçik tuşu (SELECT + ATEŞ): önünde geniş bir yay çizen enerji kılıcı.
static func kilic(o) -> bool:
	if o.dunya.frame - o.dipcik_son < KILIC_ARA:
		return false
	o.dipcik_son = o.dunya.frame
	o.dunya.ses("dash")
	o.add_child(KilicSavur.yeni(o.sola))
	if _vur(o, 21.0, 31.0, KILIC_HASAR, []) > 0:
		o.dunya.ses("punch")
		o.dunya.salla(0.12)
	return true


## Oyuncunun önündeki dairede kalan hedefleri vurur; vurulan hedef sayısı. `sayilan`: bu atılışta vurulmuş olanlar.
static func _vur(o, uzak: float, yaricap: float, hasar: int, sayilan: Array, yalniz_hafif := false) -> int:
	var yon := Vector2.LEFT if o.sola else Vector2.RIGHT
	var bas: Vector2 = o.global_position - Vector2(0, 17)
	var sh := CircleShape2D.new()
	sh.radius = yaricap
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = sh
	q.transform = Transform2D(0.0, bas + yon * uzak)
	q.collision_mask = Katman.bit(Katman.DUSMAN_HASAR)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var uzay: PhysicsDirectSpaceState2D = o.get_world_2d().direct_space_state
	var v := Mermi.new()
	v.kur(o.dunya, o, Silahlar.al(Silahlar.NORMAL), yon, false)
	o.dunya.aktorler.add_child(v)
	var n := 0
	for s in uzay.intersect_shape(q, 24):
		var hk = s.collider.get_meta("hasar_kutusu", null)
		if hk == null or not is_instance_valid(hk) or hk in sayilan:
			continue
		sayilan.append(hk)
		var sade: bool = hk is Dusman and not hk.patron
		if yalniz_hafif and not (sade and hk.tur in HAFIF):
			continue
		if sade and not uzay.intersect_ray(PhysicsRayQueryParameters2D.create(bas, hk.global_position, Katman.bit(Katman.ZEMIN))).is_empty():
			continue
		# patronlar isabeti merminin yerinden tanır: kılıcın boyunca üç nokta denenir
		for k in [28.0, 46.0, 12.0]:
			v.global_position = bas + yon * k
			if hk.vur(hasar, v):
				n += 1
				o.zincir_artir()
				Parcacik.kivilcim(v.global_position, -yon, 6, Color("ffb070"))
				break
	v.queue_free()
	return n


## Her fizik karesi: savrulan kılıç mermi söndürür, atılan muhafız önündeki hafif düşmanı devirir.
static func adim(o) -> void:
	if o.kahraman.get("kimlik") != "kizil":
		return
	if o.dunya.frame - o.dipcik_son < KILIC_SURE:
		var bas: Vector2 = o.global_position - Vector2(0, 17)
		for m in o.get_tree().get_nodes_in_group("dusman_mermisi"):
			var fark: Vector2 = m.global_position - bas
			if not m.is_queued_for_deletion() and fark.length() < KILIC_BOY and fark.x * (-1.0 if o.sola else 1.0) > -14.0:
				Parcacik.kivilcim(m.global_position, fark.normalized(), 4, Color("ffb070"))
				m.queue_free()
				o.dunya.puan_ekle(20)
	if o.dm.ad == "atil" and _vur(o, 12.0, 14.0, OMUZ_HASAR, o.carpilan, true) > 0:
		o.dunya.ses("punch")
