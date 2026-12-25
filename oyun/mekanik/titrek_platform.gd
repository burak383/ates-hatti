## Titrek platform: yan yana "titrek" karolardan bir sıra. Bir süre katı
## durur, uyarı olarak yanıp söner, sonra bir an kaybolur (içinden düşülür).
## 12.51 ÇÖKEN KÖPRÜ ("coken: 40:110" başlığındaki sütunlar): sıra basılana kadar sağlamdır; basılınca titrer, çöker ve çöküş
## sağdaki sıraya yürür. Biri ölünce köprü yerine gelir: doğan oyuncu boşluğa inmez.
class_name TitrekPlatform
extends StaticBody2D

const DONGU := 260
const YOK := 70
const UYARI := 50
const COK := 78                  # basıldıktan sonra katı kaldığı kare
const COK_YAYIL := 70            # çöküşün komşuya geçmesi
const COK_YOK := 170

var dunya
var hucreler: Array = []          # Vector2i
var atlas := Vector2i.ZERO
var evre := 0
var _sekil: CollisionShape2D
var _kati := true
var coken := false
var sonraki: TitrekPlatform      # sağdaki sıra
var _bas := -1                   # çökmenin başladığı kare


func kur(d, h: Array) -> void:
	dunya = d
	add_to_group("titrek")
	hucreler = h
	hucreler.sort_custom(func(a, b): return a.x < b.x)
	var bas: Vector2i = hucreler[0]
	atlas = dunya.tiles.get_cell_atlas_coords(bas)
	evre = (bas.x * 37 + bas.y * 11) % DONGU
	collision_layer = Katman.bit(Katman.PLATFORM)
	collision_mask = 0
	_sekil = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(hucreler.size() * 16, 6)
	_sekil.shape = r
	_sekil.position = Vector2(bas.x * 16 + hucreler.size() * 8, bas.y * 16 + FizikKurucu.YUZEY + 3)
	_sekil.one_way_collision = true
	_sekil.one_way_collision_margin = 4.0
	add_child(_sekil)


## Bu karede katı mı (test botunun hayaleti ileriyi böyle görür).
func kati_mi(kare: int) -> bool:
	if coken:
		return _bas < 0 or kare < _bas + COK or kare >= _bas + COK + COK_YOK
	return (kare + evre) % DONGU < DONGU - YOK


## Şimdiki duruma döndür (hayalet bir şeyi denedikten sonra).
func gercege_don() -> void:
	_sekil.disabled = not _kati


## Oyuncu yeniden doğdu (Oyuncu._dogus_yap): köprü yerine gelir.
func onar() -> void:
	_bas = -1


## Köprünün bu karedeki işi; çizilsin mi döner.
func _cok() -> bool:
	var k: int = dunya.frame
	var sol: float = hucreler[0].x * 16.0
	var yuzey: float = hucreler[0].y * 16.0 + FizikKurucu.YUZEY
	var orta := Vector2(sol + hucreler.size() * 8.0, yuzey)
	for o in dunya.oyuncular:
		if _bas < 0 and o.canli() and o.is_on_floor() and absf(o.global_position.y - yuzey) < 5.0 and o.global_position.x > sol - 5.0 \
				and o.global_position.x < sol + hucreler.size() * 16.0 + 5.0:
			_bas = k
			dunya.yonlu_ses("punch", orta.x)
	if _bas < 0:
		return true
	if k == _bas + COK_YAYIL and sonraki and sonraki._bas < 0:
		sonraki._bas = k
	if k >= _bas + COK + COK_YOK:
		_bas = -1
		return true
	if k < _bas + COK:
		if k % 5 == 0:
			Parcacik.duman(orta + Vector2((k * 7 % 32 - 16) * hucreler.size() * 0.4, 4), 1)
		return Erisim.sakin() or Erisim.bit(k, 1) == 0 or k < _bas + COK - 22
	if k == _bas + COK:
		dunya.yonlu_ses("explosion", orta.x)
		dunya.salla(6 / 60.0)
		for i in hucreler.size():
			Parcacik.parca(Vector2(sol + 8.0 + i * 16.0, yuzey + 4.0), Vector2.DOWN, 5, Parcacik.PALET_SICAK, 1.1)
			Parcacik.duman(Vector2(sol + 8.0 + i * 16.0, yuzey + 6.0), 1)
	return false


func _physics_process(_delta: float) -> void:
	var k: int = (dunya.frame + evre) % DONGU
	var kati := k < DONGU - YOK
	var gorunur := kati and not (k >= DONGU - YOK - UYARI and Erisim.bit(k, 2) == 1)
	if coken:
		gorunur = _cok()
		kati = kati_mi(dunya.frame)
	if kati != _kati:
		_kati = kati
		_sekil.set_deferred("disabled", not kati)
	for c in hucreler:
		if gorunur:
			if dunya.tiles.get_cell_source_id(c) == -1:
				dunya.tiles.set_cell(c, 0, atlas)
		elif dunya.tiles.get_cell_source_id(c) != -1:
			dunya.tiles.erase_cell(c)
